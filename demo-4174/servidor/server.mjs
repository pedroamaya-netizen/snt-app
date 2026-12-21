// API simulada LOCAL para app-contribuyente-web. Sin dependencias, sin red externa.
// Sustituye al api-gateway (localhost:8080) mientras no tengamos el backend real en local.
// Uso: node server.mjs   (PORT=8080 por defecto). Detalles en README.md.

import http from 'node:http'
import { randomUUID } from 'node:crypto'
import * as facturador from './facturador.mjs'
import * as gateway from './gateway.mjs'
import * as despachos from './despachos.mjs'
import { crearClienteApacuana, comprobanteRifPdf, ErrorApacuana } from './apacuana-cliente.mjs'

const PORT = Number(process.env.PORT ?? 8080)

// --- Demo OE/GD: archivos de la web compilada, con la ruta de la SPA cayendo en index.html ---
import { existsSync, readFileSync, statSync } from 'node:fs'
import { dirname, extname, join, normalize } from 'node:path'
import { fileURLToPath } from 'node:url'
const DEMO_WEB = process.env.DEMO_WEB ?? join(dirname(fileURLToPath(import.meta.url)), '..', 'web')
const TIPOS_MIME = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.css': 'text/css', '.svg': 'image/svg+xml', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.woff': 'font/woff', '.woff2': 'font/woff2', '.json': 'application/json', '.ico': 'image/x-icon', '.mp4': 'video/mp4', '.pdf': 'application/pdf', '.ttf': 'font/ttf', '.wasm': 'application/wasm', '.mjs': 'text/javascript', '.otf': 'font/otf', '.frag': 'application/octet-stream', '.bin': 'application/octet-stream' }
function servirWeb(res, ruta) {
  if (!existsSync(join(DEMO_WEB, 'index.html'))) return false
  const pedido = normalize(decodeURIComponent(ruta)).replace(/^([/\\])+/, '')
  let archivo = join(DEMO_WEB, pedido)
  if (!archivo.startsWith(DEMO_WEB) || !existsSync(archivo) || statSync(archivo).isDirectory()) archivo = join(DEMO_WEB, 'index.html')
  const tipo = TIPOS_MIME[extname(archivo).toLowerCase()] ?? 'application/octet-stream'
  const cache = archivo.includes(`${join('assets', '')}`) ? 'public, max-age=31536000, immutable' : 'no-cache'
  res.writeHead(200, { 'Content-Type': tipo, 'Cache-Control': cache })
  res.end(readFileSync(archivo))
  return true
}

const b64url = (obj) => Buffer.from(JSON.stringify(obj)).toString('base64url')

function makeJwt(claims) {
  const now = Math.floor(Date.now() / 1000)
  const payload = { iss: 'local-mock', sub: claims.userRif, iat: now, exp: now + 8 * 3600, ...claims }
  return `${b64url({ alg: 'none', typ: 'JWT' })}.${b64url(payload)}.local-mock-signature`
}

function decodeJwt(req) {
  // Token opaco (Teo, 08-dic): la web ya no manda Authorization, el navegador manda la cookie HttpOnly de la sesion.
  const cookie = (req.headers.cookie ?? '').match(/(?:^|;\s*)SESION_MOCK=([^;]+)/)?.[1]
  const token = (req.headers.authorization ?? '').replace(/^Bearer\s+/i, '') || cookie || ''
  try {
    return JSON.parse(Buffer.from(token.split('.')[1], 'base64url').toString())
  } catch {
    return null
  }
}

// Los mismos protagonistas del guion de demo de la especificación del facturador.
const ACCOUNTS = {
  natural: {
    rif: 'V123456789',
    nationalId: '12345678',
    firstName: 'MARIANA ALEJANDRA',
    lastName: 'SALAS ROJAS',
    personhood: { code: '1', description: 'PERSONA NATURAL VENEZOLANA' },
    nationality: { code: 'V', description: 'VENEZOLANA' },
    birthDate: '1990-03-21',
    sex: { code: 'F', description: 'FEMENINO' },
    maritalStatus: { code: 'S', description: 'SOLTERO(A)' },
    profession: { code: '001', description: 'DISEÑADORA' },
    companyClass: 'NO APLICA',
    email: 'mariana@example.test',
  },
  juridica: {
    rif: 'J401234567',
    lastName: 'MANUFACTURAS ARAGUA C.A.',
    personhood: { code: '3', description: 'PERSONA JURIDICA' },
    companyClass: 'COMPAÑIA ANONIMA',
    email: 'compras@manufacturasaragua.test',
  },
  // Grupo 9: la empresa con la que entra Beatriz (usuario `b…`) y queda en espera (Figma 48).
  andes: {
    rif: 'J304567891',
    lastName: 'COMERCIAL LOS ANDES C.A.',
    personhood: { code: '3', description: 'PERSONA JURIDICA' },
    companyClass: 'COMPAÑIA ANONIMA',
    email: 'facturacion@comerciallosandes.example.test',
  },
}
const accountOf = (rif) => Object.keys(ACCOUNTS).find((k) => ACCOUNTS[k].rif === String(rif ?? '').replace(/-/g, '').toUpperCase())
const kindOf = (claims) => accountOf(claims?.userRif) ?? (claims?.personalidad === '3' ? 'juridica' : 'natural')

function profileFor(kind) {
  const juridica = kind !== 'natural'
  const aragua = kind === 'juridica'
  return {
    ...ACCOUNTS[kind],
    activityType: { code: '01', description: aragua ? 'INDUSTRIAL' : juridica ? 'COMERCIAL' : 'SERVICIOS' },
    fiscalYearEnd: '2000-12-31',
    certificateIssuedOn: '2026-01-15',
    certificateExpiry: '2029-01-15',
    fiscalAddress: kind === 'andes'
      ? {
          addressType: { code: '1', description: 'DOMICILIO FISCAL' },
          roadType: { code: '1', description: 'AVENIDA LAS AMERICAS' },
          buildingType: { code: '1', description: 'CC LAS TAPIAS' },
          premisesType: { code: '1', description: 'LOCAL 4' },
          sectorType: { code: '1', description: 'LAS TAPIAS' },
          city: { code: '1', description: 'MERIDA' },
          parish: { code: '1', description: 'MARIANO PICON SALAS' },
          municipality: { code: '1', description: 'LIBERTADOR' },
          state: { code: '1', description: 'MERIDA' },
          reference: 'FRENTE AL CENTRO COMERCIAL',
          postalCode: '5101',
          primaryPhone: '02745559215',
          secondaryPhone: '',
        }
      : juridica
      ? {
          addressType: { code: '1', description: 'DOMICILIO FISCAL' },
          roadType: { code: '1', description: 'AVENIDA INTERCOMUNAL TURMERO' },
          buildingType: { code: '1', description: 'GALPON 12' },
          premisesType: null,
          sectorType: { code: '1', description: 'ZONA INDUSTRIAL SAN VICENTE' },
          city: { code: '1', description: 'MARACAY' },
          parish: { code: '1', description: 'LOS TACARIGUAS' },
          municipality: { code: '1', description: 'GIRARDOT' },
          state: { code: '1', description: 'ARAGUA' },
          reference: 'DIAGONAL A LA ESTACION DE SERVICIO',
          postalCode: '2103',
          primaryPhone: '02435550000',
          secondaryPhone: '',
        }
      : {
          addressType: { code: '1', description: 'DOMICILIO FISCAL' },
          roadType: { code: '1', description: 'AVENIDA FRANCISCO DE MIRANDA' },
          buildingType: { code: '1', description: 'EDIFICIO TORRE DEMO' },
          premisesType: { code: '1', description: 'PISO 5 OFICINA 5-A' },
          sectorType: { code: '1', description: 'LOS PALOS GRANDES' },
          city: { code: '1', description: 'CARACAS' },
          parish: { code: '1', description: 'CHACAO' },
          municipality: { code: '1', description: 'CHACAO' },
          state: { code: '1', description: 'MIRANDA' },
          reference: 'FRENTE A LA PLAZA',
          postalCode: '1060',
          primaryPhone: '04145550000',
          secondaryPhone: '',
        },
    shareholders: [],
    personalSignatures: [],
    taxObligations: [
      { code: '01', description: 'IMPUESTO SOBRE LA RENTA', startDate: '2015-01-01' },
      { code: '02', description: 'IMPUESTO AL VALOR AGREGADO', startDate: '2015-01-01' },
    ],
    registrationDate: '2015-01-01',
    lastUpdatedOn: '2026-01-15',
    certificateNumber: 'LOCAL-000001',
    authorizedSignature: 'LOCALFIRMA01',
    taxpayerType: aragua ? { id: '10', description: 'ESPECIAL' } : { id: '00', description: 'ORDINARIO' },
    vatClass: { id: '00', description: 'ORDINARIO' },
    vatWithholdingAgent: aragua,
    adscriptionOffice: kind === 'andes' ? 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGION LOS ANDES' : juridica ? 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGION CENTRAL' : 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS REGION CAPITAL',
    economicActivity: kind === 'andes' ? '4719 - VENTA AL POR MENOR EN COMERCIOS NO ESPECIALIZADOS' : juridica ? '2220 - FABRICACION DE PRODUCTOS DE PLASTICO' : '7410 - ACTIVIDADES ESPECIALIZADAS DE DISEÑO',
    economicSector: kind === 'andes' ? 'G - COMERCIO AL POR MAYOR Y AL POR MENOR' : juridica ? 'C - INDUSTRIAS MANUFACTURERAS' : 'M - ACTIVIDADES PROFESIONALES, CIENTIFICAS Y TECNICAS',
  }
}

const catalogo = (nombres) => nombres.map((descripcion, i) => ({ codigo: String(i + 1).padStart(2, '0'), descripcion }))

const captchaSvg = `<svg xmlns="http://www.w3.org/2000/svg" width="160" height="50"><rect width="100%" height="100%" fill="#eef1f8"/><text x="50%" y="55%" dominant-baseline="middle" text-anchor="middle" font-family="monospace" font-size="20" fill="#2c3e8f">LOCAL</text></svg>`

let store = facturador.crearStore()
facturador.sembrar(store)
facturador.sembrarPrototipo(store)
facturador.sembrarSesionApp(store)
prepararDemoDespachos(store)

// Demo OE/GD flujo unico: quita los despachos del modelo viejo, engancha el vinculo con la factura y siembra los nuevos.
function prepararDemoDespachos(s) {
  for (const [id, d] of s.docs) if (d.tipo === 'ORDEN_ENTREGA' || d.tipo === 'GUIA_DESPACHO') s.docs.delete(id)
  s.antesDeFacturar = (proforma) => despachos.antesDeFacturar(s, proforma)
  s.alFacturar = (factura) => despachos.alFacturar(s, factura)
  s.alAnularFactura = (factura) => despachos.alAnularFactura(s, factura)
  despachos.sembrar(s, 'V123456789')
}

const routes = {
  // Carrusel de Inicio (tax-account-service): avisos de la Cartelera del demo, con los códigos y las rutas internas del contrato.
  'GET /api/home/carousel': () => ({ json: { cards: [
    { title: 'ISLR estimada vencida', description: 'El período de octubre 2026 venció el 15/10/2026. Págalo para evitar intereses.', type: 'ALERT', code: 'OBLIGATION_OVERDUE', link: 'cartelera', linkType: 'INTERNAL', actionLabel: 'Ver cartelera' },
    { title: 'El IVA de octubre vence pronto', description: 'Vence el 10/11/2026. Revisa tus libros de compra y venta antes de declarar.', type: 'WARNING', code: 'OBLIGATION_DUE_SOON', link: 'calendario-obligaciones', linkType: 'INTERNAL', actionLabel: 'Ver calendario' },
  ] } }),
  'GET /api/captcha/token': () => ({ type: 'text/plain', body: randomUUID() }),
  'GET /api/captcha': () => ({ type: 'image/svg+xml', body: captchaSvg }),
  'POST /api/captcha': () => ({ json: true }),

  // Lista blanca de la produccion controlada (Teo, 04-dic): como dev, con WHITELIST_ENABLED=false, siempre invita.
  'POST /api/auth/whitelist/check': () => ({ json: { authorized: true } }),

  'POST /api/auth/signin': ({ body }) => {
    // `j…`, `i…` y `s…` entran con el usuario de Manufacturas Aragua (Mariana, Isel o Sofía); `b…`, con el de Comercial
    // Los Andes (Beatriz, en espera). La persona sale de `username` (facturador.loginEmpresa): el JWT no cambia de forma.
    const login = facturador.loginEmpresa(body?.user)
    const kind = (login && accountOf(login.rif)) ?? 'natural'
    const account = ACCOUNTS[kind]
    const token = makeJwt({
      userRif: account.rif,
      personalidad: account.personhood.code,
      tipoContribuyente: kind === 'juridica' ? '10' : '00',
      username: body?.user ?? 'demo',
      empresas: [],
    })
    return { json: { token }, headers: { 'Set-Cookie': `SESION_MOCK=${token}; HttpOnly; Path=/; SameSite=Lax` } }
  },

  // Token opaco (Teo, 08-dic): la web ya no lee el JWT, pide los datos de la cuenta a /me.
  'GET /api/auth/me': ({ claims }) => ({
    json: {
      subject: claims?.sub ?? null,
      userRif: claims?.userRif ?? null,
      origen: claims?.origen ?? null,
      origenUsername: claims?.origenUsername ?? null,
      idContribuyenteRelacion: claims?.idContribuyenteRelacion ?? null,
      roles: claims?.roles ?? [],
      empresas: claims?.empresas ?? [],
      tipoContribuyente: claims?.tipoContribuyente ?? null,
      personalidad: claims?.personalidad ?? null,
    },
  }),
  'POST /api/auth/logout': () => ({ json: { ok: true }, headers: { 'Set-Cookie': 'SESION_MOCK=; HttpOnly; Path=/; Max-Age=0' } }),

  'GET /api/taxpayers/profile/me': ({ claims }) => ({ json: profileFor(kindOf(claims)) }),
  'GET /api/types/contribuitor': () => ({
    json: [
      { codigoTipoContribuyente: '00', descripcionTipoContribuyente: 'ORDINARIO' },
      { codigoTipoContribuyente: '10', descripcionTipoContribuyente: 'ESPECIAL' },
    ],
  }),
  'GET /api/types/society': () => ({
    json: [{ codigoTipoSociedad: 'CA', descripcionTipoSociedad: 'COMPAÑIA ANONIMA', indHabilitado: 'HABILITADO' }],
  }),
  'GET /api/taxpayers/family-dependents/me': () => ({ json: [] }),

  // Para que la demo no llene la consola de 404 (9-nov): los pide la web real desde el perfil y el panel de inicio.
  // Catálogos de ejemplo (códigos inventados salvo «01» = calle, el visto en vivo); el calendario, vacío.
  'GET /api/v1/catalogos/tipos-vialidad': () => ({ json: catalogo(['CALLE', 'AVENIDA', 'CARRERA', 'TRANSVERSAL', 'VEREDA', 'CALLEJÓN', 'AUTOPISTA', 'CARRETERA']) }),
  'GET /api/v1/catalogos/tipos-edificacion': () => ({ json: catalogo(['EDIFICIO', 'CENTRO COMERCIAL', 'QUINTA', 'CASA', 'GALPÓN', 'TORRE']) }),
  'GET /api/v1/catalogos/tipos-local': () => ({ json: catalogo(['LOCAL', 'OFICINA', 'APARTAMENTO', 'PISO', 'NIVEL']) }),
  'GET /api/v1/catalogos/tipos-sector': () => ({ json: catalogo(['URBANIZACIÓN', 'SECTOR', 'BARRIO', 'ZONA INDUSTRIAL', 'CASERÍO']) }),
  'GET /api/obligaciones/calendario': () => ({ json: { cubiertoHasta: null, obligaciones: [] } }),

  // Volcado de TODO el estado en memoria, para la prueba de residencia de datos (verificar-residencia-datos.mjs).
  // Los Buffer salen en base64 a propósito: si alguno fuera la cédula o la selfie, el verificador lo detecta.
  'GET /__mock/volcado': () => ({
    json: JSON.parse(JSON.stringify(store, function (k, v) {
      const crudo = this[k]
      if (crudo instanceof Map) return Object.fromEntries(crudo)
      if (crudo instanceof Set) return [...crudo]
      if (Buffer.isBuffer(crudo) || crudo instanceof Uint8Array) return { buffer: Buffer.from(crudo).toString('base64') }
      if (crudo?.constructor?.name === 'KeyObject') return '[KeyObject]'
      return v
    })),
  }),
  'POST /__mock/reset': () => {
    facturador.limpiarExpediente()
    store = facturador.crearStore()
    facturador.sembrar(store)
    facturador.sembrarPrototipo(store)
    facturador.sembrarSesionApp(store)
    prepararDemoDespachos(store)
    return { json: { ok: true, documentos: store.docs.size } }
  },
}

/**
 * multipart/form-data → { __multipart: true, ...campos, __archivos: [{ campo, nombre, tipo, tamano }] }.
 * Del archivo solo interesan nombre, tipo y tamaño: el mock no guarda el contenido (la fe de vida es un dato biométrico).
 */
function leerMultipart(buffer, contentType) {
  const boundary = /boundary=(?:"([^"]+)"|([^;]+))/i.exec(contentType)
  if (!boundary) return null
  const separador = Buffer.from(`--${boundary[1] ?? boundary[2]}`)
  const cuerpo = { __multipart: true, __archivos: [] }
  let inicio = buffer.indexOf(separador)
  while (inicio !== -1) {
    const siguiente = buffer.indexOf(separador, inicio + separador.length)
    if (siguiente === -1) break
    const parte = buffer.subarray(inicio + separador.length + 2, siguiente - 2) // sin el \r\n de cada lado
    const finCabeceras = parte.indexOf('\r\n\r\n')
    if (finCabeceras !== -1) {
      const cabeceras = parte.subarray(0, finCabeceras).toString('utf8')
      const datos = parte.subarray(finCabeceras + 4)
      const campo = /name="([^"]*)"/i.exec(cabeceras)?.[1]
      const archivo = /filename="([^"]*)"/i.exec(cabeceras)?.[1]
      const tipoParte = /content-type:\s*(.+)/i.exec(cabeceras)?.[1]?.trim() ?? null
      // Una parte JSON (@RequestPart del core, p. ej. `datos`): el navegador la manda como Blob, con filename="blob".
      if (campo && tipoParte && /^application\/json/i.test(tipoParte)) {
        try { cuerpo[campo] = JSON.parse(datos.toString('utf8')) } catch { cuerpo[campo] = datos.toString('utf8') }
      } else if (campo && archivo !== undefined) {
        const a = { campo, nombre: archivo, tipo: tipoParte, tamano: datos.length }
        // Los bytes van aparte (no enumerables): solo los usa el cliente de Apacuana para reenviarlos; nunca se guardan.
        Object.defineProperty(a, 'datos', { value: datos, enumerable: false })
        cuerpo.__archivos.push(a)
      } else if (campo) {
        cuerpo[campo] = datos.toString('utf8')
      }
    }
    inicio = siguiente
  }
  return cuerpo
}

// --- Modo proxy: el core-facturador real detrás del mock ---
// Con FACTURADOR_URL, las rutas que el core ya tiene (c99a973) van a él con la X-API-Key puesta aquí (nunca llega al
// navegador); el resto (extensiones del prototipo y rutas del portal) sigue local. Así la web no cambia entre mock y core.
const FACTURADOR_URL = (process.env.FACTURADOR_URL ?? '').replace(/\/$/, '')
const FACTURADOR_API_KEY = process.env.FACTURADOR_API_KEY ?? ''
const RUTAS_CORE = [
  ['GET', /^\/api\/v1\/ping$/],
  ['GET', /^\/api\/v1\/contribuyentes\/[^/]+\/modulo-facturacion$/],
  ['POST', /^\/api\/v1\/certificados$/],
  ['GET', /^\/api\/v1\/certificados\/(?!solicitudes-app$)[^/]+$/],
  ['POST', /^\/api\/v1\/certificados\/solicitudes$/],
  ['POST', /^\/api\/v1\/certificados\/(?!solicitudes-app\/)[^/]+\/sincronizacion$/],
  ['GET', /^\/api\/v1\/documentos$/],
  ['GET', /^\/api\/v1\/documentos\/[\w-]+(?:\/(?:xml|acuse))?$/],
  ['POST', /^\/api\/v1\/proformas$/],
  ['POST', /^\/api\/v1\/proformas\/[\w-]+\/conversion$/],
  ['POST', /^\/api\/v1\/facturas\/[\w-]+\/notas-(?:credito|debito)$/],
]
export const esRutaCore = (method, path) => RUTAS_CORE.some(([m, re]) => m === method && re.test(path))

async function reenviarAlCore(req, url, buffer) {
  const headers = { 'X-API-Key': FACTURADOR_API_KEY }
  for (const h of ['content-type', 'idempotency-key', 'accept', 'authorization']) if (req.headers[h]) headers[h] = req.headers[h]
  const r = await fetch(`${FACTURADOR_URL}${url.pathname}${url.search}`, {
    method: req.method, headers, body: ['GET', 'HEAD'].includes(req.method) ? undefined : buffer,
  })
  const extra = r.headers.get('location') ? { Location: r.headers.get('location') } : {}
  return { status: r.status, type: r.headers.get('content-type') ?? 'application/json', body: Buffer.from(await r.arrayBuffer()), headers: extra }
}

// --- Apacuana por HTTP (opcional): APACUANA_BASE_URL apunta a la Apacuana simulada (~/seniat/apacuana-mock) ---
// Sin la variable, el facturador simula a Apacuana por dentro como siempre (los verificar*.mjs no cambian).
const APACUANA_BASE_URL = (process.env.APACUANA_BASE_URL ?? '').replace(/\/$/, '')
const apacuana = APACUANA_BASE_URL
  ? crearClienteApacuana({ baseUrl: APACUANA_BASE_URL, apiKey: process.env.APACUANA_API_KEY ?? 'local-apikey' })
  : null
const SONDEO_MS = Number(process.env.APACUANA_SONDEO_MS ?? 3000)

const problema = (status, codigo, detalle) => ({
  status, type: 'application/problem+json',
  json: { type: 'about:blank', title: status === 422 ? 'Regla de facturación no cumplida' : 'Proveedor no disponible', status, detail: detalle, codigo, instance: '/api/v1/certificados/solicitudes' },
})

/** El alta ya pasó las reglas del facturador: ahora se registra en Apacuana (como SolicitudCertificadoService). */
async function registrarEnApacuana(fac, body) {
  const rif = fac.json.rif
  // La cédula enviada o, si no vino, la del expediente (el core ya la guardó antes de llegar aquí).
  const cedula = (body.__archivos ?? []).find((a) => a.campo === 'cedula' && a.tamano > 0)
    ?? facturador.cedulaDeExpediente(store, rif)
  try {
    const p = facturador.datosPadron(rif)
    const r = await apacuana.registrar(p, [
      { clase: 'IDENTIDAD', nombre: cedula.nombre, tipo: cedula.tipo ?? 'image/jpeg', datos: cedula.datos },
      { clase: 'RIF', nombre: `comprobante-rif-${p.rif}.pdf`, tipo: 'application/pdf', datos: comprobanteRifPdf(p.rif, `${p.nombres} ${p.apellidos}`) },
    ])
    const c = facturador.certificadoDe(store, rif)
    // fe_tramite_certificado: referencia + token de emisión. Los recaudos, solo con metadatos y huella.
    Object.assign(c.tramite, { referencia: r.id, tokenEmision: r.sessionid, proveedor: 'APACUANA_HTTP', recaudos: r.archivos, feDeVida: 'PENDIENTE_SDK' })
    return { ...fac, json: { ...fac.json, customerId: r.id } }
  } catch (e) {
    facturador.deshacerAlta(store, rif)
    if (e instanceof ErrorApacuana) return problema(e.status, e.codigo, e.message)
    throw e
  }
}

/** Sondeo de entryapi/:id para los trámites abiertos (el core real lo hace cada 15 min). */
async function sondearApacuana(soloRif = null) {
  for (const c of store.certs.values()) {
    if (c.estado !== 'EN_TRAMITE' || c.tramite?.proveedor !== 'APACUANA_HTTP') continue
    if (soloRif && c.rif.replace(/-/g, '').toUpperCase() !== soloRif.replace(/-/g, '').toUpperCase()) continue
    try {
      const e = await apacuana.consultar(c.tramite.referencia)
      if (e.verificacion === 'APROBADO' && e.puedeEmitir) {
        const emitido = await apacuana.emitir(c.tramite.tokenEmision, { cn: c.titular, serial: c.rif.replace(/-/g, '') })
        Object.assign(c.tramite, { veredicto: 'APROBADO', certifiedid: emitido.certifiedid })
        facturador.sincronizarCertificado(store, c.rif)
        console.log(`[apacuana] ${c.rif} APROBADO → certificado ${emitido.certifiedid}; estado ${c.estado}`)
      } else if (e.verificacion === 'RECHAZADO') {
        Object.assign(c.tramite, { veredicto: 'RECHAZADO', motivo: e.observacion })
        facturador.sincronizarCertificado(store, c.rif)
        console.log(`[apacuana] ${c.rif} RECHAZADO (${e.observacion ?? 'sin motivo'})`)
      } else if (c.tramite.verificacion !== e.verificacion) {
        c.tramite.verificacion = e.verificacion
      }
    } catch (err) {
      console.log(`[apacuana] sondeo de ${c.rif} falló: ${err.message}`)
    }
  }
}
let sondeando = false
if (apacuana) {
  setInterval(async () => {
    if (sondeando) return
    sondeando = true
    try { await sondearApacuana() } finally { sondeando = false }
  }, SONDEO_MS).unref()
}

function send(res, status, type, body, extra = {}) {
  res.writeHead(status, {
    ...extra,
    'Content-Type': type,
    // La web de Teo va con credenciales (withCredentials, 08-dic): con eso el navegador no acepta `*`.
    'Access-Control-Allow-Origin': res.req?.headers.origin ?? '*',
    'Access-Control-Allow-Credentials': 'true',
    Vary: 'Origin',
    'Access-Control-Allow-Headers': 'Authorization, Content-Type, Idempotency-Key, X-API-Key, X-Prototipo-Como',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
    'Access-Control-Expose-Headers': 'Location',
  })
  res.end(body)
}

const servidor = http
  .createServer((req, res) => {
    const trozos = []
    req.on('data', (chunk) => trozos.push(chunk))
    req.on('end', async () => {
      if (req.method === 'OPTIONS') return send(res, 204, 'text/plain', '')

      const url = new URL(req.url, 'http://localhost')
      let path = url.pathname
      // Demo OE/GD: la misma dirección sirve la web compilada (carpeta DEMO_WEB, por defecto ../web) y la API simulada.
      if ((req.method === 'GET' || req.method === 'HEAD') && !path.startsWith('/api/') && !path.startsWith('/__') && servirWeb(res, path)) return
      const buffer = Buffer.concat(trozos)
      if (FACTURADOR_URL && esRutaCore(req.method, path)) {
        try {
          const r = await reenviarAlCore(req, url, buffer)
          console.log(`${r.status} ${req.method} ${url.pathname}${url.search} → core`)
          return send(res, r.status, r.type, r.body, r.headers)
        } catch (e) {
          console.log(`502 ${req.method} ${url.pathname} → core: ${e.message}`)
          return send(res, 502, 'application/problem+json', JSON.stringify({ title: 'Core no disponible', status: 502, detail: `No se pudo contactar al core-facturador en ${FACTURADOR_URL}.`, codigo: 'CORE_NO_DISPONIBLE' }))
        }
      }
      const tipo = req.headers['content-type'] ?? ''
      let body = null
      if (/^multipart\/form-data/i.test(tipo)) body = leerMultipart(buffer, tipo)
      else try { body = buffer.length ? JSON.parse(buffer.toString('utf8')) : null } catch { /* cuerpo no JSON */ }
      const claims = decodeJwt(req)

      // Demo OE/GD: el botón «Firmar como la app SENIAT (demo)» convierte la proforma como lo haría el teléfono.
      const demoFirma = req.method === 'POST' && path.match(/^\/__demo\/firmar-proforma\/([\w-]+)$/)
      if (demoFirma) {
        try {
          const r = facturador.convertirProforma(store, demoFirma[1], { pin: facturador.PIN_SEMILLA }, `demo-${demoFirma[1]}`)
          console.log(`200 POST ${path} (demo: factura ${r.doc.numero})`)
          return send(res, 200, 'application/json', JSON.stringify(r.doc))
        } catch (e) {
          console.log(`422 POST ${path} (demo): ${e.message}`)
          return send(res, 422, 'application/problem+json', JSON.stringify({ title: 'No se pudo firmar', status: 422, detail: e.message, codigo: e.codigo ?? 'DEMO' }))
        }
      }

      // Rutas del gateway (18-nov): el RIF sale del JWT. Se reescriben a la ruta /api/v1 equivalente y siguen el camino de
      // siempre, pero sin claims (sin permisos de persona del prototipo) y con la X-API-Key del mock. Nunca van al proxy.
      let gw = null
      let claimsFac = claims
      let headersFac = req.headers
      if (gateway.esRutaGateway(path)) {
        const direccionDe = (rif) => { const k = accountOf(rif); return k ? profileFor(k).fiscalAddress : null }
        gw = gateway.resolver(store, { method: req.method, path, query: url.searchParams, body, headers: req.headers }, claims, { direccionDe })
        if (gw.respuesta) {
          const r = gateway.finalizar(gw.respuesta)
          console.log(`${r.status} ${req.method} ${url.pathname}${url.search} (gateway)`)
          // El XML del despacho viene en `body` (texto), no en `json`.
          const cuerpo = r.body !== undefined ? r.body : JSON.stringify(r.json)
          return send(res, r.status, r.type ?? 'application/json', cuerpo, r.headers)
        }
        path = gw.path
        body = gw.body
        claimsFac = null
        headersFac = { ...req.headers, 'x-api-key': facturador.API_KEY }
      }

      // Las rutas propias del portal van antes: `/api/v1/catalogos/*` no es del facturador, aunque comparta el prefijo.
      const sinc = apacuana && req.method === 'POST' && path.match(/^\/api\/v1\/certificados\/([^/]+)\/sincronizacion$/)
      if (sinc && sinc[1] !== 'solicitudes-app') await sondearApacuana(decodeURIComponent(sinc[1]))
      // «Mi acceso» (roles de la facturación): la app del demo entra con la sesión simulada (sin JWT ni X-API-Key). Sin claims se
      // responde para la cuenta demo (natural); con el interruptor /api/v1/__prototipo/acceso se ve como otro rol.
      if (!claimsFac && path.startsWith('/api/v1/accesos/mi-acceso')) {
        const natural = ACCOUNTS.natural
        claimsFac = { sub: natural.rif, userRif: natural.rif, personalidad: natural.personhood.code, tipoContribuyente: '00', username: 'msalas1985', empresas: [] }
      }
      let fac = routes[`${req.method} ${path}`] ? null : facturador.manejar(store, { method: req.method, path, query: url.searchParams, body, headers: headersFac, claims: claimsFac })
      const altaNueva = apacuana && fac?.status === 202 && req.method === 'POST' && path === '/api/v1/certificados/solicitudes' && body?.datos?.solicitante === undefined
      if (altaNueva) fac = await registrarEnApacuana(fac, body)
      if (fac) {
        if (gw?.cita && fac.json && fac.status < 300) fac.json.guiaReferida = gw.cita
        if (gw) fac = gateway.finalizar(fac, gw.instance)
        console.log(`${fac.status} ${req.method} ${url.pathname}${url.search}`)
        return send(res, fac.status, fac.type ?? 'application/json', fac.body ?? (fac.json === undefined ? '' : JSON.stringify(fac.json)), fac.headers)
      }

      const handler = routes[`${req.method} ${path}`]
      if (!handler) {
        // 404 legible (con CORS) a propósito: un fallo de red haría que la web cierre la sesión.
        console.log(`404 ${req.method} ${path}`)
        return send(res, 404, 'application/json', JSON.stringify({ message: `Mock local: ${req.method} ${path} no implementado` }))
      }

      const out = handler({ body, claims, req })
      console.log(`200 ${req.method} ${path}`)
      if ('json' in out) return send(res, 200, 'application/json', JSON.stringify(out.json), out.headers)
      return send(res, 200, out.type, out.body, out.headers)
    })
  })

// En Vercel no se escucha un puerto: api/[...path].mjs llama al manejador de este servidor.
export const alIniciar = () => {
    facturador.limpiarExpediente()
    console.log(`mock local escuchando en http://localhost:${PORT} (${store.docs.size} documentos semilla, X-API-Key: ${facturador.API_KEY})`)
    if (FACTURADOR_URL) {
      console.log(`modo PROXY: las ${RUTAS_CORE.length} rutas del core-facturador van a ${FACTURADOR_URL}${FACTURADOR_API_KEY ? ' con su X-API-Key' : ' SIN X-API-Key (FACTURADOR_API_KEY vacía)'}.`)
      console.log('  Límite: las extensiones del prototipo (firmas por QR, anulación, retenciones, libros, accesos, primer ingreso,')
      console.log('  directorio, revocación) siguen en el mock y leen SUS datos, no los documentos ni certificados del core.')
    } else console.log('modo MOCK: todo el facturador simulado aquí (FACTURADOR_URL vacía).')
    if (apacuana) console.log(`Apacuana por HTTP en ${APACUANA_BASE_URL} (sondeo cada ${SONDEO_MS} ms).`)
}

if (process.env.VERCEL) alIniciar()
else servidor.listen(PORT, process.env.HOST ?? '127.0.0.1', alIniciar)

/** Manejador para funciones serverless (Vercel). */
export default (req, res) => servidor.emit('request', req, res)
