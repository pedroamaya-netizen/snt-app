// Cliente HTTP de Apacuana para el core simulado. Imita ApacuanaHttp.java del core-facturador:
//   POST /auth/login → GET /customer/documentspref → POST /register/initial (file-<UUID>) →
//   GET /onboardingclient/entryapi/:id → POST /register/certificate (Bearer sessionid).
// Se activa con APACUANA_BASE_URL (p. ej. http://localhost:8091, la Apacuana simulada de ~/seniat/apacuana-mock).
// Regla del core: los archivos solo se reenvían; aquí no se guardan. Del archivo queda nombre, tipo, tamaño y SHA-256.

import { createHash } from 'node:crypto'
import { execFileSync } from 'node:child_process'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'

const API = '/services/api'
const sha256 = (b) => createHash('sha256').update(b).digest('hex')

export class ErrorApacuana extends Error {
  constructor(status, codigo, mensaje) {
    super(mensaje)
    Object.assign(this, { status, codigo })
  }
}

export function crearClienteApacuana({ baseUrl, apiKey, tipoNatural = 1, tipoJuridica = 5, log = console.log }) {
  let secret = null
  let secretVence = 0
  const catalogo = new Map()

  async function llamar(accion, method, ruta, { headers = {}, body, reintento = true } = {}) {
    const s = await secretKey()
    const t0 = Date.now()
    let r
    try {
      r = await fetch(baseUrl + API + ruta, { method, headers: { 'apacuana-api-key': apiKey, 'apacuana-secret-key': s, ...headers }, body })
    } catch (e) {
      log(`[apacuana] ${accion} ${method} ${ruta} → SIN_CONEXION (${e.message})`)
      throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', 'No se pudo conectar con Apacuana.')
    }
    const json = await r.json().catch(() => ({}))
    // Bitácora como FiltroBitacora: sin llaves, sin archivos, sin sessionid.
    log(`[apacuana] ${accion} ${method} ${ruta} → ${r.status} (${Date.now() - t0} ms)`)
    if (r.status === 401 && reintento) {
      secret = null
      return llamar(accion, method, ruta, { headers, body, reintento: false })
    }
    if (!r.ok || json.success === false) {
      const detalle = [json.msg, json.detail].filter(Boolean).join(': ') || `HTTP ${r.status}`
      if (r.status >= 500) throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', `Apacuana no respondió bien (${detalle}).`)
      throw new ErrorApacuana(422, 'PROVEEDOR_RECHAZO_SOLICITUD', `Apacuana rechazó la solicitud: ${detalle}.`)
    }
    return json
  }

  async function secretKey() {
    if (secret && Date.now() < secretVence) return secret
    let r
    try {
      r = await fetch(`${baseUrl}${API}/auth/login`, { method: 'POST', headers: { 'apacuana-api-key': apiKey } })
    } catch {
      throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', 'No se pudo conectar con Apacuana para el login.')
    }
    const j = await r.json().catch(() => ({}))
    log(`[apacuana] AUTH_LOGIN POST /auth/login → ${r.status}`)
    if (!r.ok || !j.token) throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', 'Apacuana rechazó el login del integrador: revise APACUANA_API_KEY.')
    secret = j.token
    secretVence = Date.now() + 23 * 3600e3
    return secret
  }

  async function exigidos(tipo) {
    if (!catalogo.has(tipo)) {
      const j = await llamar('CATALOGO_RECAUDOS', 'GET', `/customer/documentspref?typeuser=${tipo}`)
      catalogo.set(tipo, [...j.records, ...j.companyrecords])
    }
    return catalogo.get(tipo)
  }

  /**
   * POST /register/initial. `recaudos`: [{ clase: 'IDENTIDAD'|'RIF', nombre, tipo, datos: Buffer }].
   * @returns {{ id: string, sessionid: string, archivos: {campo,nombre,tipo,tamano,sha256}[] }}
   */
  async function registrar(p, recaudos) {
    const tipo = p.juridica ? tipoJuridica : tipoNatural
    const lista = await exigidos(tipo)
    const [kinddoc, doc] = [p.cedula.slice(0, 1), p.cedula.replace(/\D/g, '')]
    const telefono = String(p.telefono ?? '').replace(/\D/g, '')
    const campos = {
      typeuser: String(tipo), name: p.nombres, lastname: p.apellidos, kinddoc, doc,
      birthdate: p.fechaNacimiento ? p.fechaNacimiento.split('-').reverse().join('/') : '', gender: '', email: p.correo ?? '',
      kindrif: p.rif.slice(0, 1), rif: p.rif.slice(1, -1), kindphone: telefono.slice(0, 4), phone: telefono.slice(4),
      address: p.domicilio ?? '',
    }
    const form = new FormData()
    for (const [k, v] of Object.entries(campos)) form.append(k, v)
    const enviados = []
    const faltan = []
    for (const e of lista) {
      if (e.faceliveness) continue // la fe de vida la captura el SDK con el customerId
      const clase = /identidad/i.test(e.name) ? 'IDENTIDAD' : /R\.?I\.?F/i.test(e.name) && !e.extracompany ? 'RIF' : null
      const r = recaudos.find((x) => x.clase === clase)
      if (!r) { faltan.push(e.name); continue }
      form.append(`file-${e.id}`, new Blob([r.datos], { type: r.tipo }), r.nombre)
      enviados.push({ campo: `file-${e.id}`, nombre: r.nombre, tipo: r.tipo, tamano: r.datos.length, sha256: sha256(r.datos) })
    }
    if (faltan.length) throw new ErrorApacuana(422, 'RECAUDOS_INCOMPLETOS', `Faltan recaudos que exige Apacuana: ${faltan.join(', ')}.`)
    const j = await llamar('REGISTRO_INICIAL', 'POST', '/register/initial', { body: form })
    if (!j.id || !j.sessionid) throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', 'Apacuana registró la solicitud sin devolver id o sessionid.')
    return { id: j.id, sessionid: j.sessionid, archivos: enviados }
  }

  /** GET /onboardingclient/entryapi/:id → { verificacion: PENDIENTE|EN_REVISION|APROBADO|RECHAZADO, puedeEmitir, observacion } */
  async function consultar(id) {
    const j = await llamar('CONSULTA_ESTATUS', 'GET', `/onboardingclient/entryapi/${encodeURIComponent(id)}`)
    const vs = j.entry?.verificationstatus
    const t = String(typeof vs === 'object' ? vs?.dsc ?? '' : vs ?? '').toLowerCase()
    const verificacion = t.startsWith('aprob') ? 'APROBADO' : t.startsWith('rechaz') ? 'RECHAZADO' : t.includes('revis') ? 'EN_REVISION' : 'PENDIENTE'
    return { verificacion, puedeEmitir: j.entry?.certificatestatus?.cangenerate === true, observacion: j.entry?.observation ?? null }
  }

  /** POST /register/certificate con un CSR de la llave del comercio (en el mock, una llave desechable de openssl). */
  async function emitir(sessionid, sujeto) {
    const csr = csrDesechable(sujeto)
    const j = await llamar('EMISION_CERTIFICADO', 'POST', '/register/certificate', {
      headers: { authorization: `Bearer ${sessionid}`, 'content-type': 'application/json' },
      body: JSON.stringify({ csr }),
    })
    if (!j.cert) throw new ErrorApacuana(503, 'PROVEEDOR_NO_DISPONIBLE', 'Apacuana no devolvió el certificado.')
    return { certifiedid: j.certifiedid, sha256: sha256(Buffer.from(j.cert, 'base64')) }
  }

  return { registrar, consultar, emitir }
}

function csrDesechable({ cn, serial }) {
  const t = fs.mkdtempSync(path.join(os.tmpdir(), 'csr-'))
  try {
    execFileSync('openssl', ['req', '-new', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:P-256', '-nodes', '-keyout', path.join(t, 'k'), '-out', path.join(t, 'r'), '-subj', `/CN=${cn.replace(/[/=]/g, ' ')}/serialNumber=${serial}/C=VE`], { stdio: 'ignore' })
    return fs.readFileSync(path.join(t, 'r'), 'utf8')
  } finally {
    fs.rmSync(t, { recursive: true, force: true })
  }
}

/** Comprobante de RIF del padrón (PDF mínimo válido): en el core real lo trae core-backend. */
export function comprobanteRifPdf(rif, nombre) {
  const texto = `Comprobante de RIF ${rif} - ${nombre} (padron simulado)`.replace(/[()\\]/g, '')
  const stream = `BT /F1 12 Tf 40 780 Td (${texto}) Tj ET`
  const objs = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    `<< /Length ${stream.length} >>\nstream\n${stream}\nendstream`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ]
  let pdf = '%PDF-1.4\n'
  const offs = []
  objs.forEach((o, i) => { offs.push(pdf.length); pdf += `${i + 1} 0 obj\n${o}\nendobj\n` })
  const xref = pdf.length
  pdf += `xref\n0 ${objs.length + 1}\n0000000000 65535 f \n${offs.map((o) => `${String(o).padStart(10, '0')} 00000 n \n`).join('')}`
  pdf += `trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`
  return Buffer.from(pdf, 'latin1')
}
