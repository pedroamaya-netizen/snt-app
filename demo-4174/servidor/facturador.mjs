// Facturación electrónica simulada, fiel al contrato v2 del core-facturador de Teo:
// la colección `facturador-fase-inicial.postman_collection.json` (21 requests) y las
// respuestas reales de `facturador-flujo-completo.html` (corrida del 29-oct-2026).
// Totales y numeración siguen la especificación de la fase 1 (§6 y §7).
//
// Todo en memoria: al reiniciar el mock (o POST /__mock/reset) vuelve a los datos semilla.
// Lo que no sale de esas fuentes está marcado con «supuesto» y resumido en README.md.

import {
  createHash, createSign, generateKeyPairSync, randomBytes, randomUUID, scryptSync, timingSafeEqual,
} from 'node:crypto'
import { mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const ALICUOTAS = {
  G: { etiqueta: '16 % (general)', tasa: 0.16 },
  R: { etiqueta: '8 % (reducida)', tasa: 0.08 },
  E: { etiqueta: 'Exento (E)', tasa: 0 },
  // Alícuota adicional (16 % general + 15 % suntuario = 31 %): la app la manda como «A» (18-dic: antes la demo la rechazaba).
  A: { etiqueta: '16 % + 15 % (adicional)', tasa: 0.31 },
}
const TIPOS = { FACTURA: 'Factura', NOTA_CREDITO: 'Nota de crédito', NOTA_DEBITO: 'Nota de débito', PROFORMA: 'Proforma', ORDEN_ENTREGA: 'Orden de entrega', GUIA_DESPACHO: 'Guía de despacho' }
// Orden de entrega y guía de despacho (extensión del 04-dic-2026, ver «Despachos» más abajo): número propio por tipo y
// el mismo control que la factura (10-dic, como el core 0e1a0e4), sin precios ni IVA, fuera del libro de ventas.
const TIPOS_DESPACHO = ['ORDEN_ENTREGA', 'GUIA_DESPACHO']
const esDespacho = (d) => TIPOS_DESPACHO.includes(d?.tipo)
const LEYENDA_SIN_CREDITO = 'Sin derecho a crédito fiscal'
// Formas de pago que acepta el facturador. Medio de pago y banco no forman parte del producto (19-dic): no se piden ni se devuelven.
// Pago mixto (18-dic): una parte en bolívares y otra en divisas; el IGTF solo grava la parte en divisas (`montoDivisas`, en dólares).
const FORMAS_PAGO = { BOLIVARES: true, DIVISAS: true, MIXTO: true }
const MOTIVOS = {
  NOTA_CREDITO: ['Error en el precio (facturé de más)', 'Devolución de bienes o servicios', 'Descuento posterior', 'Anulación de la operación'],
  NOTA_DEBITO: ['Error en el precio (facturé de menos)', 'Servicios o ítems no incluidos', 'Intereses o cargos adicionales'],
}
const RIF_RE = /^[VEJGPC]-?\d{6,9}-?\d$/
const QR_BASE = 'https://declaraciones.seniat.gob.ve/verificar-factura'
const MAX_INTENTOS = 5
const BLOQUEO_MS = 15 * 60e3
// Un año, como el certificado que emitió el staging de Apacuana el 08-11-2026 (la ApacuanaSimulada del core usa dos).
const VALIDEZ_CERT_MS = 365 * 86400e3
// MOCK_APACUANA=aprueba: la sincronización aprueba sola, como la Apacuana simulada del core (su colección lo espera).
// Por defecto el trámite espera, como el staging real (revisión a mano), hasta un botón DEMO.
const APACUANA_APRUEBA = process.env.MOCK_APACUANA === 'aprueba'
export const API_KEY = process.env.MOCK_API_KEY ?? 'local-dev'

// HALF_UP a 2 decimales. El épsilon relativo corrige el error binario (3 × 3.335 = 10.004999… → 10.01).
export function r2(x) {
  const v = Number(x) * 100
  return Math.round(v + Math.abs(v) * 1e-13) / 100
}

export function calcularTotales(items, preciosIncluyenIva, pagoEnDivisas, baseIgtfMixtoBs = null, promociones = []) {
  const bruto = { G: 0, R: 0, E: 0, A: 0 }
  const base = { G: 0, R: 0, E: 0, A: 0 }
  for (const it of items) {
    const monto = r2(it.cantidad * it.precio)
    const { tasa } = ALICUOTAS[it.alicuota]
    bruto[it.alicuota] += monto
    base[it.alicuota] += preciosIncluyenIva && tasa > 0 ? monto / (1 + tasa) : monto
  }
  const iva = {}
  for (const a of ['G', 'R', 'E', 'A']) {
    base[a] = r2(base[a])
    const { tasa } = ALICUOTAS[a]
    iva[a] = preciosIncluyenIva && tasa > 0 ? r2(r2(bruto[a]) - base[a]) : r2(base[a] * tasa)
  }
  const ivaTotal = r2(iva.G + iva.R + iva.A)
  const subtotal = r2(base.G + base.R + base.E + base.A)
  const bruto2 = r2(subtotal + ivaTotal)
  // Promociones y regalos como líneas en negativo (18-dic, como la web): rebajan el total, no la base ni el IVA, y nunca
  // más que lo que se paga. `total` ya sale sin ellas (`totalNeto` es el mismo monto, con el nombre que usa la web).
  const promos = r2(Math.min(promociones.reduce((s, p) => s + Number(p.monto), 0), bruto2))
  const total = r2(bruto2 - promos)
  const igtf = baseIgtfMixtoBs != null ? r2(baseIgtfMixtoBs * 0.03) : pagoEnDivisas ? r2(total * 0.03) : 0
  return {
    baseGeneral: base.G, baseReducida: base.R, montoExento: base.E,
    ...(base.A > 0 ? { baseAdicional: base.A, ivaAdicional: iva.A } : {}),
    ivaGeneral: iva.G, ivaReducida: iva.R, ivaTotal, subtotal,
    ...(promos > 0 ? { promociones: promos, totalNeto: total } : {}),
    total, igtf, totalPagar: r2(total + igtf),
  }
}

const rifKey = (rif) => String(rif ?? '').trim().toUpperCase().replace(/-/g, '')
const vacio = (v) => v === undefined || v === null || String(v).trim() === ''
const sha256 = (s) => createHash('sha256').update(s).digest()

function caracasIso(date) {
  return new Date(date.getTime() - 4 * 3600e3).toISOString().replace(/\.\d{3}Z$/, '-04:00')
}

class ReglaNegocio extends Error {
  constructor(status, codigo, mensaje, extra = {}) {
    super(mensaje)
    Object.assign(this, { status, codigo, extra })
  }
}
const regla = (codigo, mensaje, extra) => new ReglaNegocio(422, codigo, mensaje, extra)
// Demo OE/GD flujo unico: lo que usa despachos.mjs.
export { ReglaNegocio, problem, verificarPin, certificadoActivo, siguienteNumero, caracasIso, rifKey, ALICUOTAS }
const noEncontrado = (mensaje) => new ReglaNegocio(404, 'NO_ENCONTRADO', mensaje)
function siHayCampos(campos) {
  if (Object.keys(campos).length) throw new ReglaNegocio(400, 'SOLICITUD_INVALIDA', 'Revise los campos indicados.', { campos })
}

export function crearStore() {
  return {
    docs: new Map(), seq: new Map(), idem: new Map(), certs: new Map(), llaves: new Map(),
    xml: new Map(), acuses: new Map(), bitacora: [],
    // Extensión del prototipo (ver la sección del final): solicitudes de certificado y firmas por QR.
    solicitudes: new Map(), firmas: new Map(),
    // Paso 2 del plan del 07-dic: borradores de orden y guía que la web guarda y la app firma leyendo su id en el QR.
    borradores: new Map(),
    // Llave demo del acuse del SENIAT: EC P-256, como la del core desde el 04-nov.
    seniat: generateKeyPairSync('ec', { namedCurve: 'P-256' }),
  }
}

function siguiente(store, clave) {
  const n = (store.seq.get(clave) ?? 0) + 1
  store.seq.set(clave, n)
  return n
}

// Ley de IVA (G.O. 6.507) art. 57.2, como el core desde 03ade5f (12-nov): el número de control tiene 8 dígitos desde
// 00000001, una secuencia propia por emisor (<RIF>|CONTROL) independiente del número, y se reinicia al pasar de 99999999.
// Como el core desde 0e1a0e4 (09-dic): el número de documento es un correlativo por emisor y por tipo (<RIF>|FACTURA,
// <RIF>|NOTA_CREDITO, …; aquí también <RIF>|ORDEN_ENTREGA y <RIF>|GUIA_DESPACHO); el de control sigue siendo uno solo.
function siguienteNumero(store, emisorRif, clase) {
  const num = String(siguiente(store, `${rifKey(emisorRif)}|${clase}`)).padStart(6, '0')
  if (clase === 'PROFORMA') return { numero: `PF-${num}`, numeroControl: null }
  const control = ((siguiente(store, `${rifKey(emisorRif)}|CONTROL`) - 1) % 99_999_999) + 1
  // Como el core (NumeroControl.formatear): prefijo 00, guion y 8 dígitos, una sola serie por emisor.
  return { numero: num, numeroControl: `00-${String(control).padStart(8, '0')}` }
}

function validarRif(rif) {
  if (!RIF_RE.test(String(rif ?? '').trim().toUpperCase())) throw regla('RIF_INVALIDO', `El RIF "${rif ?? ''}" no tiene un formato válido.`)
}

function bitacora(store, operacion, resultado, rif, at = new Date()) {
  store.bitacora.push({ operacion, resultado, rif, fecha: caracasIso(at) })
}

// --- Certificado y PIN ---

// Teo guarda la huella del PIN con Argon2id; Node no lo trae sin dependencias, así que aquí es scrypt.
const huellaPin = (pin, sal) => scryptSync(String(pin), sal, 32)

// Core ce460ee (ReglasPin, 17-nov): la clave nueva tiene de 8 a 64 caracteres, al menos una mayúscula, una minúscula,
// un número y un símbolo de # $ * !; solo letras sin acento, números y esos símbolos; sin 3 iguales seguidos (aaa)
// ni 4 consecutivos de números o letras en cualquier sentido (1234, 4321, abcd). Solo aplica al crear la clave.
export const MENSAJE_PIN_DEBIL = 'La clave debe tener de 8 a 64 caracteres, con al menos una mayúscula, una minúscula, un número y un símbolo (# $ * !). Solo se admiten letras sin acentos, números y esos símbolos, sin repeticiones (aaa) ni secuencias (1234, abcd).'

function tieneRepeticion(pin) {
  const s = pin.toLowerCase()
  let racha = 1
  for (let i = 1; i < s.length; i++) {
    racha = s[i] === s[i - 1] ? racha + 1 : 1
    if (racha >= 3) return true
  }
  return false
}

function tieneSecuencia(pin) {
  const s = pin.toLowerCase()
  const digito = (c) => c >= '0' && c <= '9'
  const alnum = (c) => /[a-z0-9]/.test(c)
  let asc = 1
  let desc = 1
  for (let i = 1; i < s.length; i++) {
    const a = s[i - 1]
    const b = s[i]
    const mismoTipo = digito(a) === digito(b) && alnum(a) && alnum(b)
    const paso = b.charCodeAt(0) - a.charCodeAt(0)
    asc = mismoTipo && paso === 1 ? asc + 1 : 1
    desc = mismoTipo && paso === -1 ? desc + 1 : 1
    if (asc >= 4 || desc >= 4) return true
  }
  return false
}

export function pinDebil(pin) {
  return !(
    typeof pin === 'string' && pin.length >= 8 && pin.length <= 64 && /^[A-Za-z0-9#$*!]+$/.test(pin) &&
    /[A-Z]/.test(pin) && /[a-z]/.test(pin) && /[0-9]/.test(pin) && /[#$*!]/.test(pin) &&
    !tieneRepeticion(pin) && !tieneSecuencia(pin)
  )
}

function vistaCertificado(c) {
  const { rif, serie, titular, correo, emitidoPor, validoDesde, validoHasta, estado, huellaCertificado } = c
  // Core 2561f83: mientras está EN_TRAMITE trae el customerId (id del registro en Apacuana) para retomar la SDK.
  const customerId = estado === 'EN_TRAMITE' ? (c.tramite?.referencia ?? null) : null
  return { rif, serie, titular, correo, emitidoPor, validoDesde, validoHasta, estado, customerId, huellaCertificado }
}

export function crearCertificado(store, sol, at = new Date(), serie) {
  const campos = {}
  for (const k of ['rif', 'nombre', 'pin', 'pinConfirmacion']) if (vacio(sol?.[k])) campos[k] = 'no debe estar vacío'
  if (sol?.aceptaCustodia === undefined || sol?.aceptaCustodia === null) campos.aceptaCustodia = 'no debe ser nulo'
  siHayCampos(campos)
  validarRif(sol.rif)
  const rif = String(sol.rif).trim().toUpperCase()
  // El orden de ReglasAlta del core: PIN débil, PIN que no coincide, custodia y certificado ya existente.
  const pin = String(sol.pin)
  if (pinDebil(pin)) throw regla('PIN_DEBIL', MENSAJE_PIN_DEBIL)
  if (pin !== String(sol.pinConfirmacion)) throw regla('PIN_NO_COINCIDE', 'La clave y su confirmación no coinciden.')
  if (sol.aceptaCustodia !== true) throw regla('CUSTODIA_NO_ACEPTADA', 'Para generar el certificado debe aceptar la custodia de su llave por el SENIAT.')
  const previo = store.certs.get(rifKey(rif))
  if (previo && ['ACTIVO', 'EN_TRAMITE'].includes(previo.estado)) {
    throw regla('CERTIFICADO_YA_EXISTE', `Ya existe un certificado en trámite o activo para el RIF ${rif}.`)
  }
  // Apacuana está simulada (también en el core real): emite al instante y la llave «entra» al HSM.
  const llave = llaveComercio()
  const sal = randomBytes(16)
  const c = {
    rif,
    serie: serie ?? `FE-${at.getFullYear()}-${randomBytes(4).toString('hex').toUpperCase()}`,
    titular: String(sol.nombre).trim(),
    correo: sol.correo ?? null,
    emitidoPor: 'Apacuana',
    validoDesde: caracasIso(at),
    validoHasta: caracasIso(new Date(at.getTime() + VALIDEZ_CERT_MS)),
    estado: 'ACTIVO',
    huellaCertificado: sha256(llave.publicKey.export({ type: 'spki', format: 'der' })).toString('hex').toUpperCase(),
    sal,
    pinHash: huellaPin(pin, sal),
    intentosFallidos: 0,
    bloqueadoHasta: null,
  }
  store.certs.set(rifKey(rif), c)
  store.llaves.set(rifKey(rif), llave)
  bitacora(store, 'IMPORTAR_LLAVE', 'OK', rif, at)
  return vistaCertificado(c)
}

const bloqueado = (c, at) => c.bloqueadoHasta && new Date(c.bloqueadoHasta) > at

// AccionModulo.disponibles del core (c99a973): en trámite no hay nada; vencido o revocado se sigue consultando lo emitido.
const ACCIONES = {
  NINGUNO: ['GENERAR_CERTIFICADO'],
  RECHAZADO: ['GENERAR_CERTIFICADO'],
  EN_TRAMITE: [],
  ACTIVO: ['CREAR_PROFORMA', 'VER_EMITIDAS', 'VER_RECIBIDAS', 'VER_CERTIFICADO'],
  VENCIDO: ['GENERAR_CERTIFICADO', 'VER_EMITIDAS', 'VER_RECIBIDAS'],
  REVOCADO: ['GENERAR_CERTIFICADO', 'VER_EMITIDAS', 'VER_RECIBIDAS'],
}

export function estadoModulo(store, rif, at = new Date()) {
  validarRif(rif)
  const c = store.certs.get(rifKey(rif))
  const activo = c?.estado === 'ACTIVO'
  // Extensión del prototipo: una solicitud enviada desde la app deja el certificado EN_TRAMITE.
  const sol = activo ? null : solicitudVigente(store, rif)
  // Certificado.estadoEn(ahora): un ACTIVO cuya validez pasó se informa VENCIDO.
  const vencido = activo && c.validoHasta && new Date(c.validoHasta) < at
  const estado = sol?.estado === 'EN_REVISION' ? 'EN_TRAMITE' : vencido ? 'VENCIDO' : (c?.estado ?? 'NINGUNO')
  return {
    rif: String(rif).trim().toUpperCase(),
    ...(sol ? { solicitud: vistaSolicitud(sol) } : {}),
    certificado: {
      estado,
      serie: c?.serie ?? null,
      validoHasta: c?.validoHasta ?? null,
      bloqueadoHasta: c && bloqueado(c, at) ? c.bloqueadoHasta : null,
    },
    accionesDisponibles: ACCIONES[estado] ?? ['GENERAR_CERTIFICADO'],
  }
}

function certificadoActivo(store, rif, at) {
  const c = store.certs.get(rifKey(rif))
  if (!c || c.estado !== 'ACTIVO' || new Date(c.validoHasta) < at) {
    throw regla('CERTIFICADO_REQUERIDO', `El emisor ${String(rif).trim().toUpperCase()} debe tener un certificado activo para facturar.`)
  }
  return c
}

// Se llama antes de numerar: un PIN incorrecto no consume número.
function verificarPin(store, c, pin, at) {
  if (bloqueado(c, at)) {
    throw new ReglaNegocio(423, 'PIN_BLOQUEADO', `La firma está bloqueada por intentos fallidos hasta ${c.bloqueadoHasta}.`, { bloqueadoHasta: c.bloqueadoHasta })
  }
  const ok = typeof pin === 'string' && pin.length > 0 && pin.length <= 64 && timingSafeEqual(huellaPin(pin, c.sal), c.pinHash)
  if (ok) {
    c.intentosFallidos = 0
    c.bloqueadoHasta = null
    return
  }
  c.intentosFallidos += 1
  bitacora(store, 'FIRMA_DOCUMENTO', 'PIN_INVALIDO', c.rif, at)
  if (c.intentosFallidos >= MAX_INTENTOS) {
    c.intentosFallidos = 0
    c.bloqueadoHasta = caracasIso(new Date(at.getTime() + BLOQUEO_MS))
    throw new ReglaNegocio(423, 'PIN_BLOQUEADO', `Demasiados intentos fallidos. La firma queda bloqueada hasta ${c.bloqueadoHasta}.`, { bloqueadoHasta: c.bloqueadoHasta })
  }
  const quedan = MAX_INTENTOS - c.intentosFallidos
  throw regla('PIN_INVALIDO', `El PIN no es correcto. Le ${quedan === 1 ? 'queda 1 intento' : `quedan ${quedan} intentos`}.`, { intentosRestantes: quedan })
}

// --- XML y firma XMLDSig enveloped (exc-c14n + ECDSA P-256 / SHA-256, como el core desde el 04-nov) ---
// El XML se escribe ya en forma canónica (sin espacios, etiquetas de cierre explícitas,
// atributos en orden), así que el digest se calcula sobre el mismo texto.
// Diferencia con el core real: KeyInfo lleva la llave pública (ECKeyValue de XMLDSig 1.1) y no un X509Certificate.
// La firma va en el formato de XMLDSig para ECDSA: r‖s de 32 bytes cada uno (no DER).

const DS = 'http://www.w3.org/2000/09/xmldsig#'
const C14N = 'http://www.w3.org/2001/10/xml-exc-c14n#'
const escTxt = (s) => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/\r/g, '&#xD;')
const nodo = (nombre, v) => (v === null || v === undefined ? '' : `<${nombre}>${escTxt(v)}</${nombre}>`)
const grupo = (nombre, contenido) => `<${nombre}>${contenido}</${nombre}>`
const dec = (n) => Number(n).toFixed(2)

// La orden de entrega y la guía de despacho del modelo (notas/2026-12-04-prototipo-documentos-fiscales.html): sin `Pago`
// ni `Totales`; renglones con descripción y cantidad; los nodos Entrega, Traslado, Transporte y Carga son la propuesta.
function xmlDespachoSinFirma(d) {
  if (d.tipoOperacion) return xmlDespachoUnificadoSinFirma(d)
  const ref = d.referencia
  const tr = d.transporte
  const encabezado = [
    nodo('Tipo', d.tipo), nodo('Numero', d.numero), nodo('NumeroControl', d.numeroControl),
    nodo('FechaEmision', d.fechaEmision), nodo('LugarEmision', d.lugarEmision),
    grupo('Emisor', nodo('Rif', d.emisor.rif) + nodo('Nombre', d.emisor.nombre) + nodo('Domicilio', d.emisor.domicilio)),
    grupo('Receptor', nodo('Rif', d.receptor.rif) + nodo('Nombre', d.receptor.nombre) + nodo('Telefono', d.receptor.telefono)),
    ref ? grupo('Referencia', nodo('Tipo', ref.tipo) + nodo('Numero', ref.numero) + nodo('NumeroControl', ref.numeroControl) + nodo('Fecha', ref.fechaEmision)) : '',
    d.trasladoInterno ? nodo('TrasladoInterno', 'true') : '',
    d.entrega ? grupo('Entrega', nodo('Lugar', d.entrega.lugar) + nodo('Motivo', d.entrega.motivo)) : '',
    d.traslado ? grupo('Traslado', nodo('AlmacenOrigen', d.traslado.almacenOrigen) + nodo('AlmacenDestino', d.traslado.almacenDestino) + nodo('Motivo', d.traslado.motivo)) : '',
    tr ? grupo('Transporte',
      grupo('Vehiculo', nodo('Tipo', tr.vehiculo.tipo) + nodo('NumeroTransporte', tr.vehiculo.numeroTransporte) + nodo('Placa', tr.vehiculo.placa))
      + grupo('Conductor', nodo('Nombre', tr.conductor.nombre) + nodo('TipoLicencia', tr.conductor.tipoLicencia) + nodo('Identificacion', tr.conductor.identificacion) + nodo('Contacto', tr.conductor.contacto))
      + grupo('Transportista', nodo('Rif', tr.transportista.rif) + nodo('Nombre', tr.transportista.nombre) + nodo('Direccion', tr.transportista.direccion))) : '',
  ].join('')
  const detalle = d.items.map((it) => `<Linea numero="${it.linea}">${nodo('Descripcion', it.descripcion)}${nodo('Cantidad', it.cantidad)}${nodo('Unidad', it.unidad)}</Linea>`).join('')
  const carga = d.carga ? grupo('Carga', nodo('PesoTotalKg', dec(d.carga.pesoTotalKg)) + nodo('TipoProducto', d.carga.tipoProducto) + nodo('DescripcionServicio', d.carga.descripcionServicio)) : ''
  return `<DocumentoFiscal xmlns="urn:seniat:snfe:demo:v0" Id="DFE-${d.id}" version="0.1">`
    + `${grupo('Encabezado', encabezado)}${grupo('Detalle', detalle)}${carga}${grupo('Leyendas', nodo('Leyenda', LEYENDA_SIN_CREDITO))}</DocumentoFiscal>`
}

const dec3 = (n) => Number(n).toFixed(3)

/** El grupo Transporte, igual en los dos XML de despacho. */
const xmlTransporte = (tr) => (tr ? grupo('Transporte',
  grupo('Vehiculo', nodo('Tipo', tr.vehiculo.tipo) + nodo('NumeroTransporte', tr.vehiculo.numeroTransporte) + nodo('Placa', tr.vehiculo.placa))
  + grupo('Conductor', nodo('Nombre', tr.conductor.nombre) + nodo('TipoLicencia', tr.conductor.tipoLicencia) + nodo('Identificacion', tr.conductor.identificacion) + nodo('Contacto', tr.conductor.contacto))
  + grupo('Transportista', nodo('Rif', tr.transportista.rif) + nodo('Nombre', tr.transportista.nombre) + nodo('Direccion', tr.transportista.direccion))) : '')

/**
 * La orden o la guía del flujo unificado (10-dic, plan 6.2-6.4; propuesta para el core): TipoOperacion, Motivo con su
 * código, renglones con Unidad, PesoUnitarioKg y PesoKg, y en la venta Precio, Monto y un Total sin IVA (P4). El peso
 * total va a 3 decimales. Sin Pago.
 */
function xmlDespachoUnificadoSinFirma(d) {
  const venta = d.tipoOperacion === 'VENTA'
  const m = d.motivo
  const encabezado = [
    nodo('Tipo', d.tipo), nodo('Numero', d.numero), nodo('NumeroControl', d.numeroControl),
    nodo('FechaEmision', d.fechaEmision), nodo('LugarEmision', d.lugarEmision),
    grupo('Emisor', nodo('Rif', d.emisor.rif) + nodo('Nombre', d.emisor.nombre) + nodo('Domicilio', d.emisor.domicilio)),
    grupo('Receptor', nodo('Rif', d.receptor.rif) + nodo('Nombre', d.receptor.nombre) + nodo('Telefono', d.receptor.telefono)),
    nodo('TipoOperacion', d.tipoOperacion),
    `<Motivo codigo="${escTxt(m.codigo)}">${escTxt(textoMotivo(m))}</Motivo>`,
    d.entrega ? grupo('Entrega', nodo('Lugar', d.entrega.lugar)) : '',
    d.traslado ? grupo('Traslado', nodo('AlmacenOrigen', d.traslado.almacenOrigen) + nodo('AlmacenDestino', d.traslado.almacenDestino)) : '',
    xmlTransporte(d.transporte),
  ].join('')
  const detalle = d.items.map((it) => `<Linea numero="${it.linea}">${nodo('Descripcion', it.descripcion)}${nodo('Cantidad', it.cantidad)}${nodo('Unidad', it.unidad)}`
    + `${nodo('PesoUnitarioKg', it.pesoUnitarioKg === null ? null : dec3(it.pesoUnitarioKg))}${nodo('PesoKg', dec3(it.pesoKg))}`
    + `${venta ? nodo('Precio', dec(it.precio)) + nodo('Monto', dec(it.monto)) : ''}</Linea>`).join('')
  const carga = grupo('Carga', nodo('PesoTotalKg', dec3(d.carga.pesoTotalKg)) + nodo('TipoProducto', d.carga.tipoProducto) + nodo('DescripcionServicio', d.carga.descripcionServicio))
  const totales = venta ? grupo('Totales', nodo('Total', dec(d.totales.total))) : ''
  return `<DocumentoFiscal xmlns="urn:seniat:snfe:demo:v0" Id="DFE-${d.id}" version="0.1">`
    + `${grupo('Encabezado', encabezado)}${grupo('Detalle', detalle)}${carga}${totales}${grupo('Leyendas', nodo('Leyenda', LEYENDA_SIN_CREDITO))}</DocumentoFiscal>`
}

/** El origen de la factura (LIVA art. 55): el gemelo de la Referencia de las notas, con número de control, fecha y motivo. */
const xmlOrigen = (o) => grupo('Origen', nodo('Tipo', o.tipo) + nodo('Numero', o.numero) + nodo('NumeroControl', o.numeroControl)
  + nodo('Fecha', o.fechaEmision) + nodo('Total', o.total === null || o.total === undefined ? null : dec(o.total))
  + (o.motivo ? (o.motivo.codigo ? `<Motivo codigo="${escTxt(o.motivo.codigo)}">${escTxt(textoMotivo(o.motivo))}</Motivo>` : nodo('Motivo', textoMotivo(o.motivo))) : ''))

function xmlSinFirma(d) {
  if (esDespacho(d)) return xmlDespachoSinFirma(d)
  const t = d.totales
  const encabezado = [
    nodo('Tipo', d.tipo), nodo('Numero', d.numero), nodo('NumeroControl', d.numeroControl),
    nodo('FechaEmision', d.fechaEmision), nodo('LugarEmision', d.lugarEmision),
    grupo('Emisor', nodo('Rif', d.emisor.rif) + nodo('Nombre', d.emisor.nombre) + nodo('Domicilio', d.emisor.domicilio)),
    grupo('Receptor', nodo('Rif', d.receptor.rif) + nodo('Nombre', d.receptor.nombre) + nodo('Especial', d.receptor.especial)),
    grupo('Pago', nodo('Forma', d.formaPago) + nodo('Condicion', d.condicionPago)
      + nodo('DiasCredito', d.diasCredito) + nodo('TasaBcv', d.tasaBcv)),
    d.proformaNumero ? nodo('ProformaOrigen', d.proformaNumero) : '',
    d.origen ? xmlOrigen(d.origen) : '',
    d.referencia ? grupo('Referencia', nodo('Tipo', d.referencia.tipo) + nodo('Numero', d.referencia.numero)
      + nodo('NumeroControl', d.referencia.numeroControl) + nodo('FechaEmision', d.referencia.fechaEmision)) : '',
    nodo('Motivo', d.motivo),
    nodo('VenceEl', d.venceEl),
  ].join('')
  const detalle = d.items.map((it) => `<Linea numero="${it.linea}">${nodo('Descripcion', it.descripcion)}${nodo('Cantidad', it.cantidad)}`
    + `${nodo('Precio', it.precio)}${nodo('Alicuota', it.alicuota)}${nodo('Monto', dec(it.monto))}</Linea>`).join('')
  const promociones = (d.promociones ?? []).map((p) => `<Promocion lineaRegalo="${p.lineaRegalo}">${nodo('Descripcion', p.descripcion)}${nodo('Monto', dec(p.monto))}</Promocion>`).join('')
  const totales = [
    ['BaseGeneral', t.baseGeneral], ['BaseReducida', t.baseReducida], ['MontoExento', t.montoExento],
    ['IvaGeneral', t.ivaGeneral], ['IvaReducida', t.ivaReducida], ['IvaTotal', t.ivaTotal], ['Subtotal', t.subtotal],
    ...(t.baseAdicional ? [['BaseAdicional', t.baseAdicional], ['IvaAdicional', t.ivaAdicional]] : []),
    ...(t.promociones ? [['Promociones', t.promociones]] : []),
    ['Total', t.total], ['Igtf', t.igtf], ['TotalPagar', t.totalPagar],
  ].map(([k, v]) => nodo(k, dec(v))).join('')
  return `<DocumentoFiscal xmlns="urn:seniat:snfe:demo:v0" Id="DFE-${d.id}" version="0.1">`
    + `${grupo('Encabezado', encabezado)}${grupo('Detalle', detalle)}${promociones ? grupo('Promociones', promociones) : ''}${grupo('Totales', totales)}</DocumentoFiscal>`
}

export const ECDSA_SHA256 = 'http://www.w3.org/2001/04/xmldsig-more#ecdsa-sha256'
const DSIG11 = 'http://www.w3.org/2009/xmldsig11#'
/** La llave de firma del comercio, generada «en el HSM»: EC P-256 (AlgoritmoFirma del core). */
const llaveComercio = () => generateKeyPairSync('ec', { namedCurve: 'P-256' })

const signedInfo = (digest, nsDecl) => `<ds:SignedInfo${nsDecl}>`
  + `<ds:CanonicalizationMethod Algorithm="${C14N}"></ds:CanonicalizationMethod>`
  + `<ds:SignatureMethod Algorithm="${ECDSA_SHA256}"></ds:SignatureMethod>`
  + '<ds:Reference URI=""><ds:Transforms>'
  + `<ds:Transform Algorithm="${DS}enveloped-signature"></ds:Transform><ds:Transform Algorithm="${C14N}"></ds:Transform>`
  + '</ds:Transforms><ds:DigestMethod Algorithm="http://www.w3.org/2001/04/xmlenc#sha256"></ds:DigestMethod>'
  + `<ds:DigestValue>${digest}</ds:DigestValue></ds:Reference></ds:SignedInfo>`


/** Devuelve { xml, signedInfoCanonico, firma } para que verificar.mjs pueda comprobar la firma. */
export function firmarXml(sinFirma, llave, serie) {
  const digest = sha256(sinFirma).toString('base64')
  const canonico = signedInfo(digest, ` xmlns:ds="${DS}"`)
  const firma = createSign('SHA256').update(canonico).sign({ key: llave.privateKey, dsaEncoding: 'ieee-p1363' }, 'base64')
  const { x, y } = llave.publicKey.export({ format: 'jwk' })
  const punto = Buffer.concat([Buffer.from([4]), Buffer.from(x, 'base64url'), Buffer.from(y, 'base64url')]).toString('base64')
  const signature = `<ds:Signature xmlns:ds="${DS}">${signedInfo(digest, '')}<ds:SignatureValue>${firma}</ds:SignatureValue>`
    + `<ds:KeyInfo><ds:KeyName>${escTxt(serie)}</ds:KeyName><ds:KeyValue><dsig11:ECKeyValue xmlns:dsig11="${DSIG11}">`
    + '<dsig11:NamedCurve URI="urn:oid:1.2.840.10045.3.1.7"></dsig11:NamedCurve>'
    + `<dsig11:PublicKey>${punto}</dsig11:PublicKey></dsig11:ECKeyValue></ds:KeyValue></ds:KeyInfo></ds:Signature>`
  const xml = '<?xml version="1.0" encoding="UTF-8"?>' + sinFirma.replace(/<\/DocumentoFiscal>$/, `${signature}</DocumentoFiscal>`)
  return { xml, signedInfoCanonico: canonico, firma }
}

// --- Documentos ---

function validarSolicitud(sol) {
  const campos = {}
  for (const parte of ['emisor', 'receptor']) {
    if (!sol?.[parte] || typeof sol[parte] !== 'object') { campos[parte] = 'no debe ser nulo'; continue }
    for (const k of ['rif', 'nombre']) if (vacio(sol[parte][k])) campos[`${parte}.${k}`] = 'no debe estar vacío'
  }
  validarItemsCampos(sol?.items, campos)
  validarPromociones(sol, campos)
  if (vacio(sol?.formaPago)) campos.formaPago = 'no debe ser nulo'
  else if (!FORMAS_PAGO[sol.formaPago]) campos.formaPago = 'debe ser BOLIVARES, DIVISAS o MIXTO'
  siHayCampos(campos)
}

/**
 * Promociones y regalos como líneas en negativo (18-dic; propuesta para el core, igual a la web): `promociones[]` con
 * `descripcion`, `monto` (con IVA) y `lineaRegalo` (la línea del bien, desde 1). El bien va como un ítem normal; el monto
 * de las promociones de una línea no pasa del monto del bien más su IVA.
 */
function validarPromociones(sol, campos) {
  const lista = sol?.promociones
  if (lista === undefined || lista === null) return
  if (!Array.isArray(lista)) { campos.promociones = 'debe ser una lista'; return }
  const items = Array.isArray(sol.items) ? sol.items : []
  const usado = new Map()
  lista.forEach((p, i) => {
    if (vacio(p?.descripcion)) campos[`promociones[${i}].descripcion`] = 'no debe estar vacío'
    else if (String(p.descripcion).trim().length > 250) campos[`promociones[${i}].descripcion`] = 'no puede pasar de 250 caracteres'
    if (!(Number(p?.monto) > 0)) { campos[`promociones[${i}].monto`] = 'debe ser mayor que 0'; return }
    const linea = Number(p?.lineaRegalo)
    const it = items[linea - 1]
    if (!Number.isInteger(linea) || !it) { campos[`promociones[${i}].lineaRegalo`] = 'debe ser la línea de un ítem'; return }
    const monto = r2(Number(it.cantidad) * Number(it.precio))
    const tope = r2(monto + r2(monto * (ALICUOTAS[it.alicuota]?.tasa ?? 0)))
    const suma = r2((usado.get(linea) ?? 0) + Number(p.monto))
    usado.set(linea, suma)
    if (suma > tope) campos[`promociones[${i}].monto`] = `no puede superar el precio del bien con su IVA (${tope.toFixed(2)})`
  })
}

const limpiarPromociones = (lista) => (Array.isArray(lista) ? lista : []).map((p) => ({
  descripcion: String(p.descripcion).trim(), monto: r2(Number(p.monto)), lineaRegalo: Number(p.lineaRegalo),
}))

function validarItemsCampos(items, campos) {
  if (!Array.isArray(items) || items.length === 0) { campos.items = 'no debe estar vacío'; return }
  items.forEach((it, i) => {
    if (vacio(it?.descripcion)) campos[`items[${i}].descripcion`] = 'no debe estar vacío'
    if (!(Number(it?.cantidad) > 0)) campos[`items[${i}].cantidad`] = 'debe ser mayor que 0'
    // Cantidades con decimales (18-dic): hasta 6, no más de 99999 por renglón.
    else if (Math.abs(Number(it.cantidad) * 1e6 - Math.round(Number(it.cantidad) * 1e6)) > 1e-4) campos[`items[${i}].cantidad`] = 'admite hasta 6 decimales'
    else if (Number(it.cantidad) > 99999) campos[`items[${i}].cantidad`] = 'no puede pasar de 99999'
    if (!(Number(it?.precio) > 0)) campos[`items[${i}].precio`] = 'debe ser mayor que 0'
    if (!ALICUOTAS[it?.alicuota]) campos[`items[${i}].alicuota`] = 'debe ser G, R, A o E'
  })
}

const limpiarItems = (items) => items.map((it, i) => ({
  linea: i + 1, descripcion: String(it.descripcion).trim(), cantidad: Number(it.cantidad), precio: Number(it.precio), alicuota: it.alicuota,
}))

function validarPago(sol) {
  const { formaPago } = sol
  if (formaPago !== 'BOLIVARES' && !(Number(sol.tasaBcv) > 0)) throw regla('TASA_BCV_REQUERIDA', 'Para pagar en divisas indique la tasa BCV del día.')
  if (formaPago === 'MIXTO' && !(Number(sol.montoDivisas) > 0)) throw regla('MONTO_DIVISAS_REQUERIDO', 'Para un pago mixto indique cuánto se paga en divisas (montoDivisas, en dólares).')
  const condicionPago = sol.condicionPago ?? 'CONTADO'
  if (condicionPago === 'CREDITO' && !(Number(sol.diasCredito) > 0)) throw regla('DIAS_CREDITO_REQUERIDOS', 'Para una venta a crédito indique los días de crédito.')
  return {
    formaPago, condicionPago, diasCredito: condicionPago === 'CREDITO' ? Number(sol.diasCredito) : null,
    ...(formaPago === 'MIXTO' ? { montoDivisas: r2(Number(sol.montoDivisas)) } : {}),
  }
}

function parte(p, especial) {
  return { rif: String(p.rif).trim().toUpperCase(), nombre: String(p.nombre).trim(), domicilio: p.domicilio ?? null, correo: p.correo ?? null, telefono: p.telefono ?? null, especial }
}

// Arma un documento sin guardarlo todavía. `at` permite fechar los datos semilla en el pasado.
// `numeracion` ({numero, numeroControl}) es solo de la contingencia: conserva el número y el control del papel y no
// consume las series del emisor.
function armar(store, { tipo, base, items, pago, at, extra = {}, numeracion = null }) {
  // Ley de IVA art. 57.3 (core 03ade5f): sin el domicilio fiscal del emisor no se emite proforma, factura ni nota.
  if (vacio(base.emisor?.domicilio)) {
    throw regla('DOMICILIO_EMISOR_REQUERIDO', 'Debe indicar el domicilio fiscal del emisor (Ley de IVA, art. 57, numeral 3).')
  }
  const fiscal = tipo !== 'PROFORMA'
  const { numero, numeroControl } = numeracion ?? siguienteNumero(store, base.emisor.rif, tipo)
  const lineas = items.map((it) => ({ ...it, alicuotaEtiqueta: ALICUOTAS[it.alicuota].etiqueta, monto: r2(it.cantidad * it.precio) }))
  const promociones = limpiarPromociones(base.promociones)
  const totales = calcularTotales(items, Boolean(base.preciosIncluyenIva), pago.formaPago === 'DIVISAS',
    pago.formaPago === 'MIXTO' ? r2(pago.montoDivisas * Number(base.tasaBcv)) : null, promociones)
  const tasaBcv = base.tasaBcv ?? null
  const vigenciaDias = fiscal ? null : (Number(base.vigenciaDias) || 15)
  return {
    id: randomUUID(),
    tipo,
    tipoEtiqueta: TIPOS[tipo],
    numero,
    numeroControl,
    leyendaControl: numeroControl ? `Nº de Control ${numeroControl}` : null,
    estado: fiscal ? 'EMITIDO' : 'PROFORMA_VIGENTE',
    fechaEmision: caracasIso(at),
    lugarEmision: base.lugarEmision ?? 'Caracas',
    emisor: base.emisor,
    receptor: base.receptor,
    items: lineas,
    ...(promociones.length ? { promociones } : {}),
    preciosIncluyenIva: Boolean(base.preciosIncluyenIva),
    ...pago,
    tasaBcv,
    equivalenteDivisas: tasaBcv ? r2(totales.totalPagar / tasaBcv) : null,
    vigenciaDias,
    venceEl: vigenciaDias ? caracasIso(new Date(at.getTime() + vigenciaDias * 86400e3)) : null,
    totales,
    referencia: null,
    motivo: null,
    proformaId: null,
    facturaId: null,
    origen: null,
    firma: null,
    huella: null,
    qrUrl: null,
    acuse: null,
    // Solo la factura de contingencia (registrada con la foto del talonario) lo lleva con datos; el resto, null.
    contingencia: null,
    // Demo OE/GD: la orden o guia que cita la proforma pasa a la factura al convertirla.
    guiaReferida: base.guiaReferida ?? null,
    ...extra,
  }
}

function guardarProforma(store, doc) {
  const xml = '<?xml version="1.0" encoding="UTF-8"?>' + xmlSinFirma(doc)
  doc.huella = sha256(xml).toString('hex').toUpperCase()
  store.xml.set(doc.id, xml)
  store.docs.set(doc.id, doc)
  return doc
}

// Firma en el «HSM», guarda y emite el acuse firmado con la llave del SENIAT.
function firmarYGuardar(store, doc, cert, at, metodo = 'PIN') {
  const proformaNumero = doc.proformaId ? store.docs.get(doc.proformaId).numero : null
  doc.firma = { certificado: cert.serie, firmante: cert.titular, metodo, fecha: caracasIso(at) }
  const { xml } = firmarXml(xmlSinFirma({ ...doc, proformaNumero }), store.llaves.get(rifKey(cert.rif)), cert.serie)
  bitacora(store, 'FIRMA_DOCUMENTO', 'OK', cert.rif, at)
  doc.huella = sha256(xml).toString('hex').toUpperCase()
  doc.qrUrl = `${QR_BASE}?control=${encodeURIComponent(doc.numeroControl)}&rif=${encodeURIComponent(doc.emisor.rif)}`
  const anio = new Date(at.getTime() - 4 * 3600e3).getUTCFullYear()
  const id = `AC-${anio}-${String(siguiente(store, `ACUSE|${anio}`)).padStart(9, '0')}`
  const fechaRecepcion = caracasIso(at)
  const cuerpo = {
    id, huellaDocumento: doc.huella, fechaRecepcion, estado: 'ACEPTADO', observaciones: [],
    versionReglas: 'demo-2026.10', canal: 'WEB', emisorRif: doc.emisor.rif, tipo: doc.tipo, numero: doc.numero,
  }
  const contenido = JSON.stringify(cuerpo)
  const firmaSeniat = createSign('SHA256').update(contenido).sign(store.seniat.privateKey, 'base64')
  bitacora(store, 'FIRMA_ACUSE', 'OK', 'SENIAT', at)
  store.acuses.set(doc.id, {
    id, documentoId: doc.id, huellaDocumento: doc.huella, fechaRecepcion, estado: 'ACEPTADO',
    observaciones: '[]', versionReglas: cuerpo.versionReglas, canal: 'WEB', contenido, firmaSeniat,
  })
  doc.acuse = { id, estado: 'ACEPTADO', fechaRecepcion, huellaDocumento: doc.huella }
  store.xml.set(doc.id, xml)
  store.docs.set(doc.id, doc)
  return doc
}

function conIdempotencia(store, emisorRif, key, crear) {
  if (key) {
    const previo = store.idem.get(`${rifKey(emisorRif)}|${key}`)
    if (previo) return { doc: store.docs.get(previo), nuevo: false }
  }
  const doc = crear()
  if (key) store.idem.set(`${rifKey(emisorRif)}|${key}`, doc.id)
  return { doc, nuevo: true }
}

// Factura general (18-dic): la app manda `clienteGeneral: true` en vez del receptor, y el core lo fija como el cliente de RIF -1.
const CLIENTE_GENERAL = { rif: '-1', nombre: 'Cliente', domicilio: null, telefono: null, correo: null, especial: false }

export function crearProforma(store, sol, key, at = new Date()) {
  if (sol?.clienteGeneral === true) sol = { ...sol, receptor: CLIENTE_GENERAL }
  validarSolicitud(sol)
  return conIdempotencia(store, sol.emisor.rif, key, () => {
    validarRif(sol.emisor.rif)
    if (sol.receptor.rif !== '-1') validarRif(sol.receptor.rif)
    const pago = validarPago(sol)
    const origen = origenValido(store, sol, sol.emisor.rif)
    certificadoActivo(store, sol.emisor.rif, at)
    const base = {
      emisor: parte(sol.emisor, null),
      receptor: parte(sol.receptor, sol.receptor.especial ?? false),
      lugarEmision: sol.lugarEmision,
      preciosIncluyenIva: sol.preciosIncluyenIva,
      tasaBcv: sol.tasaBcv,
      vigenciaDias: sol.vigenciaDias,
      promociones: sol.promociones,
    }
    return guardarProforma(store, armar(store, { tipo: 'PROFORMA', base, items: limpiarItems(sol.items), pago, at, extra: { origen } }))
  })
}

export function convertirProforma(store, id, sol, key, at = new Date()) {
  const pf = store.docs.get(id)
  if (!pf) throw noEncontrado('El documento no existe.')
  if (vacio(sol?.pin)) siHayCampos({ pin: 'no debe estar vacío' })
  return conIdempotencia(store, pf.emisor.rif, key, () => {
    if (pf.tipo !== 'PROFORMA') throw regla('NO_ES_PROFORMA', 'Solo se puede convertir una proforma.')
    if (pf.estado === 'PROFORMA_CONVERTIDA') throw regla('PROFORMA_YA_CONVERTIDA', 'Esta proforma ya se convirtió en factura.')
    if (new Date(pf.venceEl) < at) throw regla('PROFORMA_VENCIDA', 'La proforma está vencida.')
    origenDeProforma(store, pf, at)
    const cert = certificadoActivo(store, pf.emisor.rif, at)
    verificarPin(store, cert, sol.pin, at)
    const { formaPago, condicionPago, diasCredito, montoDivisas } = pf
    const items = pf.items.map(({ linea, descripcion, cantidad, precio, alicuota }) => ({ linea, descripcion, cantidad, precio, alicuota }))
    const factura = armar(store, {
      tipo: 'FACTURA', base: pf, items, pago: { formaPago, condicionPago, diasCredito, ...(montoDivisas != null ? { montoDivisas } : {}) }, at, extra: { proformaId: pf.id, origen: pf.origen ?? null },
    })
    firmarYGuardar(store, factura, cert, at)
    marcarFacturada(store, factura)
    pf.estado = 'PROFORMA_CONVERTIDA'
    pf.facturaId = factura.id
    return factura
  })
}

export function emitirNota(store, facturaId, tipo, sol, key, at = new Date()) {
  const fac = store.docs.get(facturaId)
  if (!fac) throw noEncontrado('La factura no existe.')
  const campos = {}
  if (vacio(sol?.emisorRif)) campos.emisorRif = 'no debe estar vacío'
  if (vacio(sol?.motivo)) campos.motivo = 'no debe estar vacío'
  if (vacio(sol?.pin)) campos.pin = 'no debe estar vacío'
  validarItemsCampos(sol?.items, campos)
  siHayCampos(campos)
  return conIdempotencia(store, fac.emisor.rif, key, () => {
    if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'Las notas solo se emiten sobre una factura.')
    if (rifKey(sol.emisorRif) !== rifKey(fac.emisor.rif)) throw regla('EMISOR_DISTINTO', 'Solo el emisor de la factura puede emitir notas sobre ella.')
    const nombre = TIPOS[tipo].toLowerCase()
    if (!MOTIVOS[tipo].includes(sol.motivo)) throw regla('MOTIVO_INVALIDO', `El motivo no es válido para una ${nombre}. Motivos válidos: ${MOTIVOS[tipo].join('; ')}.`)
    const items = limpiarItems(sol.items)
    if (tipo === 'NOTA_CREDITO') {
      const acreditado = [...store.docs.values()]
        .filter((d) => d.tipo === 'NOTA_CREDITO' && d.referencia?.id === fac.id)
        .reduce((s, d) => s + d.totales.total, 0)
      const saldo = r2(fac.totales.total - acreditado)
      const nuevo = calcularTotales(items, Boolean(sol.preciosIncluyenIva), false).total
      if (nuevo > saldo) {
        throw regla('NOTA_CREDITO_EXCEDE_SALDO', `El total de la nota de crédito (${nuevo.toFixed(2)}) supera el saldo disponible de la factura ${fac.numero} (${saldo.toFixed(2)}).`)
      }
    }
    // Las reglas van antes que el PIN para no gastar intentos en una nota que se rechazaría igual.
    const cert = certificadoActivo(store, fac.emisor.rif, at)
    verificarPin(store, cert, sol.pin, at)
    const nota = armar(store, {
      tipo,
      base: { emisor: fac.emisor, receptor: fac.receptor, lugarEmision: fac.lugarEmision, preciosIncluyenIva: sol.preciosIncluyenIva, tasaBcv: fac.tasaBcv },
      items,
      pago: { formaPago: 'BOLIVARES', condicionPago: 'CONTADO', diasCredito: null },
      at,
      extra: {
        motivo: sol.motivo,
        referencia: { id: fac.id, tipo: fac.tipo, numero: fac.numero, numeroControl: fac.numeroControl, fechaEmision: fac.fechaEmision },
      },
    })
    return firmarYGuardar(store, nota, cert, at)
  })
}

// Supuesto: el receptor no ve proformas (no tienen valor fiscal).
export function listar(store, { emisorRif, receptorRif, tipo }) {
  if (!emisorRif && !receptorRif) throw regla('FILTRO_REQUERIDO', 'Indique el RIF del emisor o del receptor para listar documentos.')
  const [campo, rif] = emisorRif ? ['emisor', emisorRif] : ['receptor', receptorRif]
  return [...store.docs.values()]
    .filter((d) => rifKey(d[campo].rif) === rifKey(rif) && (!tipo || d.tipo === tipo) && (campo === 'emisor' || d.tipo !== 'PROFORMA'))
    .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))
}

// --- HTTP ---

const TITULOS = { 400: 'Solicitud inválida', 401: 'No autorizado', 404: 'No encontrado', 422: 'Regla de facturación no cumplida', 423: 'Firma bloqueada' }

function problem(e, instance) {
  if (!(e instanceof ReglaNegocio)) throw e
  const title = e.codigo === 'PIN_INVALIDO' ? 'PIN incorrecto' : TITULOS[e.status]
  return { status: e.status, type: 'application/problem+json', json: { type: 'about:blank', title, status: e.status, detail: e.message, instance, codigo: e.codigo, ...e.extra } }
}

const creado = ({ doc, nuevo }) => ({ status: nuevo ? 201 : 200, json: doc })

// El core real solo acepta X-API-Key. El mock acepta también el JWT de su propio login
// para que la web pueda llamar sin conocer la llave.
function autorizado(headers, claims) {
  return headers['x-api-key'] === API_KEY || Boolean(claims?.userRif)
}

/** Devuelve la respuesta si la ruta es de facturación, o null si no le corresponde. */
export function manejar(store, { method, path, query, body, headers, claims }) {
  if (!path.startsWith('/api/v1/')) return null
  const key = headers['idempotency-key']
  let m
  try {
    if (method === 'GET' && path === '/api/v1/ping') {
      return {
        status: 200,
        json: {
          service: 'facturador', status: 'UP', message: 'Facturador arriba (mock local)',
          database: { status: 'UP', connected: true, message: 'Datos en memoria del mock', latencyMs: 0 },
          timestamp: new Date().toISOString(),
        },
      }
    }
    if (!autorizado(headers, claims)) {
      throw new ReglaNegocio(401, 'NO_AUTORIZADO', 'Falta el encabezado X-API-Key o no es válido.')
    }
    if (method === 'GET' && (m = path.match(/^\/api\/v1\/contribuyentes\/([^/]+)\/modulo-facturacion$/))) {
      return { status: 200, json: estadoModulo(store, decodeURIComponent(m[1])) }
    }
    // Supuesto: la colección no trae cómo se consulta el certificado (acción VER_CERTIFICADO).
    // La ruta real del core es GET /certificados/{rif} (CertificadoController, visto el 10-nov); la de contribuyentes era
    // un supuesto del mock y se mantiene como alias.
    if (method === 'GET' && (m = path.match(/^\/api\/v1\/(?:certificados\/([^/]+)|contribuyentes\/([^/]+)\/certificado)$/))) {
      // Como CertificadoService.vigente: solo el certificado en trámite o activo; revocado, vencido o rechazado → 404.
      return { status: 200, json: vistaCertificado(certificadoVigente(store, decodeURIComponent(m[1] ?? m[2]))) }
    }
    // Alta inmediata simulada de v2 (JSON). El alta real con Apacuana es POST /certificados/solicitudes (multipart).
    if (method === 'POST' && path === '/api/v1/certificados' && body?.__multipart) {
      throw new ReglaNegocio(415, 'TIPO_NO_SOPORTADO', 'Content-Type multipart/form-data no soportado: este endpoint recibe JSON.')
    }
    if (method === 'POST' && path === '/api/v1/certificados') return { status: 201, json: crearCertificado(store, body) }
    if (method === 'GET' && path === '/api/v1/documentos') {
      return { status: 200, json: listar(store, { emisorRif: query.get('emisorRif'), receptorRif: query.get('receptorRif'), tipo: query.get('tipo') }) }
    }
    if (method === 'GET' && (m = path.match(/^\/api\/v1\/documentos\/([\w-]+)(?:\/(xml|acuse))?$/))) {
      const doc = store.docs.get(m[1])
      if (!doc) throw noEncontrado('El documento no existe.')
      if (m[2] === 'xml') return { status: 200, type: 'application/xml', body: store.xml.get(doc.id) }
      if (m[2] === 'acuse') {
        const acuse = store.acuses.get(doc.id)
        if (!acuse) throw noEncontrado('El documento no tiene acuse: las proformas no se acusan.')
        return { status: 200, json: acuse }
      }
      return { status: 200, json: doc }
    }
    if (method === 'POST' && path === '/api/v1/proformas') return creado(crearProforma(store, body, key))
    if (method === 'POST' && (m = path.match(/^\/api\/v1\/proformas\/([\w-]+)\/conversion$/))) return creado(convertirProforma(store, m[1], body, key))
    if (method === 'POST' && (m = path.match(/^\/api\/v1\/facturas\/([\w-]+)\/notas-(credito|debito)$/))) {
      return creado(emitirNota(store, m[1], m[2] === 'credito' ? 'NOTA_CREDITO' : 'NOTA_DEBITO', body, key))
    }
    if (method === 'POST' && (m = path.match(/^\/api\/v1\/facturas\/([\w-]+)\/(ordenes-entrega|guias-despacho)$/))) {
      return creado(emitirDespacho(store, m[1], m[2] === 'ordenes-entrega' ? 'ORDEN_ENTREGA' : 'GUIA_DESPACHO', body, key))
    }
    // Paso 2 del plan del 07-dic: la orden y la guía sin factura, y sus borradores para el QR.
    if (method === 'POST' && (m = path.match(/^\/api\/v1\/(ordenes-entrega|guias-despacho)$/))) {
      exigirPermiso(store, claims, body?.emisorRif, 'CREAR_FACTURAS')
      return creado(emitirDespachoSuelto(store, m[1] === 'ordenes-entrega' ? 'ORDEN_ENTREGA' : 'GUIA_DESPACHO', body, key))
    }
    if (method === 'POST' && path === '/api/v1/borradores-despacho') {
      exigirPermiso(store, claims, body?.emisorRif, 'CREAR_FACTURAS')
      return { status: 201, json: vistaBorrador(store, crearBorradorDespacho(store, body)) }
    }
    if ((m = path.match(/^\/api\/v1\/borradores-despacho\/([\w-]+)(\/emision)?$/))) {
      const b = borradorDespacho(store, m[1], m[2] ? body?.emisorRif : query.get('emisorRif'))
      exigirPermiso(store, claims, b.emisorRif, m[2] ? 'CREAR_FACTURAS' : 'VER_FACTURAS')
      if (method === 'GET' && !m[2]) return { status: 200, json: vistaBorrador(store, b) }
      if (method === 'POST' && m[2]) {
        const r = emitirBorradorDespacho(store, b, body)
        return { status: r.nuevo ? 201 : 200, json: r.doc }
      }
    }
    const ext = manejarPrototipo(store, { method, path, query, body, headers, claims })
    if (ext) return ext
    // Incluye POST /api/v1/facturas: la emisión directa ya no existe en v2.
    throw noEncontrado(`No existe ${method} ${path}.`)
  } catch (e) {
    return problem(e, path)
  }
}

// --- Datos semilla: el guion de la demo más movimiento extra para que las listas tengan vida ---
// Todo nace de una proforma, como en v2. Clave de todos los certificados semilla: Fact#2026x (la de la colección, core ce460ee).
export const PIN_SEMILLA = 'Fact#2026x'

export function sembrar(store) {
  const MARIANA = { rif: 'V-12345678-9', nombre: 'MARIANA ALEJANDRA SALAS ROJAS', domicilio: 'Los Palos Grandes, Caracas', correo: 'mariana@example.test', telefono: '0414-5550000' }
  const ARAGUA = { rif: 'J-40123456-7', nombre: 'MANUFACTURAS ARAGUA C.A.', domicilio: 'Zona Industrial San Vicente, Maracay, Aragua', correo: 'compras@manufacturasaragua.test', telefono: '0243-5550000', especial: true }
  const LARA = { rif: 'J-41234567-0', nombre: 'INVERSIONES LARA 2020, C.A.', domicilio: 'Av. Lara, Barquisimeto', correo: 'admin@inverlara.test', telefono: null, especial: false }
  const ORIENTE = { rif: 'J-30987654-1', nombre: 'COMERCIAL ORIENTE C.A.', domicilio: 'Av. 5 de Julio, Puerto La Cruz', correo: null, telefono: '0281-5550000', especial: false }
  const PAPELERIA = { rif: 'J-29876543-2', nombre: 'PAPELERÍA CENTRAL C.A.', domicilio: 'Av. Urdaneta, Caracas', correo: 'ventas@papeleriacentral.test', telefono: null }
  const NUBE = { rif: 'J-50123456-7', nombre: 'SERVICIOS DIGITALES NUBE, C.A.', domicilio: 'Chacao, Caracas', correo: 'facturas@nube.test', telefono: null }
  const d = (s) => new Date(s)
  const cert = (p, at, serie) => crearCertificado(store, {
    rif: p.rif, nombre: p.nombre, correo: p.correo, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true,
  }, d(at), serie)
  cert(MARIANA, '2026-09-01T14:00:00Z', 'FE-2026-9C41D7E2')
  cert(PAPELERIA, '2026-08-15T14:00:00Z')
  cert(NUBE, '2026-08-20T14:00:00Z')

  // Proforma en `pfEl` y, si hay `facEl`, conversión con PIN en esa fecha.
  const facturar = (sol, pfEl, facEl) => {
    const pf = crearProforma(store, sol, null, d(pfEl)).doc
    return facEl ? convertirProforma(store, pf.id, { pin: PIN_SEMILLA }, null, d(facEl)).doc : pf
  }
  const nota = (fac, tipo, motivo, items, at) => emitirNota(store, fac.id, tipo, { emisorRif: fac.emisor.rif, motivo, items, pin: PIN_SEMILLA }, null, d(at))

  // El guion: proforma → factura 000001, factura a crédito en divisas 000002 y sus notas 000003 y 000004.
  facturar({ emisor: MARIANA, receptor: ARAGUA, items: [{ descripcion: 'Rediseño del portal de clientes', cantidad: 1, precio: 180000, alicuota: 'G' }], formaPago: 'BOLIVARES' },
    '2026-10-01T13:00:00Z', '2026-10-02T15:30:00Z')
  const f2 = facturar({
    emisor: MARIANA, receptor: ARAGUA,
    items: [
      { descripcion: 'Honorarios profesionales por servicios de diseño UX/UI', cantidad: 1, precio: 140000, alicuota: 'G' },
      { descripcion: 'Taller de capacitación en diseño de producto (exento)', cantidad: 2, precio: 15000, alicuota: 'E' },
    ],
    formaPago: 'DIVISAS', condicionPago: 'CREDITO', diasCredito: 15, tasaBcv: 650,
  }, '2026-10-05T19:00:00Z', '2026-10-06T14:15:00Z')
  nota(f2, 'NOTA_CREDITO', 'Descuento posterior', [{ descripcion: 'Descuento posterior por entrega anticipada', cantidad: 1, precio: 10000, alicuota: 'G' }], '2026-10-09T16:00:00Z')
  nota(f2, 'NOTA_DEBITO', 'Intereses o cargos adicionales', [{ descripcion: 'Intereses por mora (5 días)', cantidad: 1, precio: 2500, alicuota: 'G' }], '2026-10-12T12:00:00Z')
  // Extra de Mariana: precio con IVA incluido, alícuotas mixtas y una proforma vigente.
  facturar({
    emisor: MARIANA, receptor: LARA,
    items: [{ descripcion: 'Consultoría de experiencia de usuario (8 h)', cantidad: 8, precio: 4640, alicuota: 'G' }],
    preciosIncluyenIva: true, formaPago: 'BOLIVARES',
  }, '2026-10-14T15:00:00Z', '2026-10-14T18:20:00Z')
  facturar({
    emisor: MARIANA, receptor: ORIENTE, lugarEmision: 'Puerto La Cruz',
    items: [
      { descripcion: 'Kit de material didáctico impreso', cantidad: 20, precio: 850, alicuota: 'R' },
      { descripcion: 'Licencia anual de herramienta de prototipado', cantidad: 3, precio: 12000, alicuota: 'G' },
      { descripcion: 'Libro "Diseño centrado en las personas"', cantidad: 5, precio: 1900, alicuota: 'E' },
    ],
    formaPago: 'DIVISAS', tasaBcv: 655.4,
  }, '2026-10-19T20:00:00Z', '2026-10-20T13:45:00Z')
  facturar({
    emisor: MARIANA, receptor: LARA,
    items: [{ descripcion: 'Auditoría de accesibilidad del sitio web', cantidad: 1, precio: 95000, alicuota: 'G' }],
    formaPago: 'BOLIVARES', vigenciaDias: 15,
  }, '2026-10-26T15:00:00Z')

  // Recibidas por Mariana, emitidas por proveedores con su propio certificado.
  facturar({
    emisor: PAPELERIA, receptor: { ...MARIANA, especial: false },
    items: [
      { descripcion: 'Resma de papel carta 75 g', cantidad: 10, precio: 520, alicuota: 'G' },
      { descripcion: 'Cuadernos de notas', cantidad: 12, precio: 180, alicuota: 'E' },
    ],
    formaPago: 'BOLIVARES',
  }, '2026-10-03T19:00:00Z', '2026-10-03T19:10:00Z')
  facturar({
    emisor: NUBE, receptor: { ...MARIANA, especial: false },
    items: [{ descripcion: 'Suscripción mensual de alojamiento en la nube (octubre)', cantidad: 1, precio: 32500, alicuota: 'G' }],
    formaPago: 'DIVISAS', tasaBcv: 650,
  }, '2026-10-05T11:00:00Z', '2026-10-05T12:00:00Z')
  // Manufacturas Aragua no tiene certificado a propósito: su módulo solo ofrece «Generar certificado».
}

// =====================================================================================
// EXTENSIÓN DEL PROTOTIPO (Figma «Facturacion», capturas del 03-nov-2026).
// NO es del contrato de Teo: lo que pide el diseño y el core todavía no tiene.
// Excepción: el alta con Apacuana y su sincronización SÍ son del core (c99a973) y viven aquí solo para pasar por el
// permiso de la persona:
//     POST /api/v1/certificados/solicitudes (multipart: `datos` JSON + identidad, rif, feDeVida, actaConstitutiva,
//          representanteLegal, rifEmpresa)  → 202 CertificadoResponse EN_TRAMITE
//     POST /api/v1/certificados/{rif}/sincronizacion → CertificadoResponse (ACTIVO / RECHAZADO / sigue EN_TRAMITE)
//   - DEMO de Apacuana: POST /api/v1/certificados/{rif}/simulacion-aprobacion | simulacion-rechazo → sincroniza en el acto
//   - Directorio:  GET  /api/v1/contribuyentes/{rif}                → datos del receptor por RIF
//   - Certificado por QR (Figma): POST /api/v1/certificados/solicitudes-app {rif} → QR para la app (ESPERANDO_APP)
//                  GET  /api/v1/certificados/solicitudes-app/{id}
//                  POST /api/v1/certificados/solicitudes-app/{id}/confirmacion-app      → EN_REVISION: la app móvil, tras leer el QR,
//                       crear la clave y vincular la biometría ({ biometriaVinculada: true }). La clave nunca sale del teléfono.
//                  POST /api/v1/certificados/solicitudes-app/{id}/simulacion-app        → igual, DEMO desde la web (sin app)
//                  POST /api/v1/certificados/solicitudes-app/{id}/simulacion-aprobacion → certificado ACTIVO
//                  POST /api/v1/contribuyentes/{rif}/certificado/revocacion → REVOCADO (el core no tiene revocación)
//   - Firma QR:    POST /api/v1/firmas {operacion, solicitud}  → PENDIENTE + código QR + resumen
//                    EMITIR_FACTURA (solicitud de factura) · EMITIR_NOTA_CREDITO / EMITIR_NOTA_DEBITO
//                    {facturaId, emisorRif, motivo, items} · ANULAR_FACTURA {facturaId, emisorRif,
//                    codigoMotivo, detalle} · ENVIAR_PROFORMA / CONVERTIR_PROFORMA {proformaId, emisorRif}
//                  GET  /api/v1/firmas/{id} · DELETE /api/v1/firmas/{id} (cancelar)
//                  POST /api/v1/firmas/{id}/simulacion-confirmacion → firma con «biometría» y ejecuta
//                  POST /api/v1/firmas/{id}/confirmacion-pin {pin}   → firma con el PIN (certificado del portal) y ejecuta
//   - Proforma:    PUT  /api/v1/proformas/{id}  → edita una proforma guardada sin enviar
//   - Primer ingreso (registro con biometría en la app, grupo 1):
//                  GET  /api/v1/contribuyentes/{rif}/primer-ingreso            → estado del registro y datos
//                  POST /api/v1/contribuyentes/{rif}/primer-ingreso/datos {confirmados: true}
//                  POST /api/v1/contribuyentes/{rif}/primer-ingreso/biometria  → QR nuevo (ESPERANDO_ESCANEO)
//                  POST .../primer-ingreso/biometria/simulacion-escaneo {appInstalada} → EN_APP o SIN_APP
//                  POST .../primer-ingreso/biometria/simulacion-instalacion    → SIN_APP → EN_APP
//                  POST .../primer-ingreso/biometria/simulacion-identificacion → EN_APP → COMPLETADA
//                  POST /api/v1/contribuyentes/{rif}/primer-ingreso/cierre     → registro COMPLETADO
//                  POST /api/v1/__prototipo/primer-ingreso/{rif}/reinicio      → DEMO: vuelve a PENDIENTE
//   - Retenciones del IVA (agente de retención, grupo 8):
//                  GET  /api/v1/retenciones/facturas?agenteRif=…   → facturas recibidas y su estado de retención
//                  GET  /api/v1/retenciones/facturas/{facturaId}  → el estado de una factura (detalle)
//                  POST /api/v1/firmas EMITIR_RETENCIONES {agenteRif, facturaIds, porcentaje} → un QR para el lote
//                  GET  /api/v1/retenciones/lotes/{id}             → el lote firmado con sus comprobantes
//                  GET  /api/v1/retenciones/comprobantes/{id}      → un comprobante
//                  GET  /api/v1/retenciones/comprobantes?agenteRif=… | ?proveedorRif=… [&periodo=AAAAMM]
//   - Libros de compra y venta y cierre del período (grupo 7):
//                  GET  /api/v1/libros/{rif}/ventas?periodo=AAAAMM   → asientos, totales y estado del período
//                  GET  /api/v1/libros/{rif}/compras?periodo=AAAAMM
//                  GET  /api/v1/libros/{rif}/periodos                → períodos del selector (estado, terminado)
//                  GET  /api/v1/libros/{rif}/periodos/{AAAAMM}       → «Lo que declaras»: resumen, estado y lo declarado
//                  POST /api/v1/libros/{rif}/periodos/{AAAAMM}/cierre → cierra el período y guarda el resumen
//   - Personas y accesos de una empresa (grupo 9):
//                  GET  /api/v1/accesos/mi-acceso                    → quién entra, su estado, rol y permisos (lo usa la web)
//                  POST /api/v1/accesos/mi-acceso/solicitud          → vuelve a pedir acceso tras un rechazo
//                  GET  /api/v1/personas/{cedula o RIF}              → nombre de una persona para invitarla
//                  GET  /api/v1/empresas/{rif}/accesos               → personas con acceso y solicitudes pendientes
//                  POST /api/v1/empresas/{rif}/accesos/solicitudes/{id}/aprobacion {rol, permisos}
//                  POST /api/v1/empresas/{rif}/accesos/solicitudes/{id}/rechazo
//                  POST /api/v1/empresas/{rif}/accesos/invitaciones {documento, correo, rol, permisos}
//                  PUT  /api/v1/empresas/{rif}/accesos/personas/{documento} {rol, permisos}
//                  DELETE /api/v1/empresas/{rif}/accesos/personas/{documento}
//                  Cabecera DEMO `X-Prototipo-Como: representante-legal` → actúa como el representante legal.
//   - Contingencia (A1, 16-nov: facturas de papel que se registran después con la foto; el OCR es simulado y la foto NO se guarda):
//                  GET  /api/v1/contingencias/muestras/{clara|dificil}?emisorRif=…  → { id, nombre, svg, sha256, lectura }
//                  POST /api/v1/contingencias/lecturas {emisorRif, foto: {nombre, tamano, sha256}, muestra?} → { lectura, duplicado }
//                  POST /api/v1/firmas REGISTRAR_CONTINGENCIA {emisorRif, numero, control, fecha, receptor, items, foto, …}
//                       (se confirma con confirmacion-pin o simulacion-confirmacion, como ANULAR_FACTURA)
//                  GET  /api/v1/contingencias?emisorRif=…                           → facturas de contingencia del emisor
//     Con el JWT del login, las escrituras de esta extensión y POST /firmas exigen el permiso de la persona (403).
// Las rutas `simulacion-*` hacen de botón DEMO: en producción las dispara la app SENIAT.
// La emisión directa (sin proforma) sale del diseño; v2 la quitó. Está aquí para el prototipo.
// =====================================================================================

const DIRECTORIO = [
  { rif: 'V-12345678-9', nombre: 'MARIANA ALEJANDRA SALAS ROJAS', domicilio: 'AV. FRANCISCO DE MIRANDA, EDIF. TORRE DEMO, PISO 5, OFICINA 5-A, LOS PALOS GRANDES, CHACAO, MIRANDA', telefono: '(0414) 555-0000', correo: 'mariana@example.test', especial: false },
  { rif: 'J-40123456-7', nombre: 'MANUFACTURAS ARAGUA C.A.', domicilio: 'AV. INTERCOMUNAL TURMERO, GALPÓN 12, ZONA INDUSTRIAL SAN VICENTE, MARACAY, ARAGUA', telefono: '(0243) 555-0000', correo: 'compras@manufacturasaragua.test', especial: true },
  { rif: 'J-41234567-0', nombre: 'INVERSIONES LARA 2020, C.A.', domicilio: 'AV. LARA, CC CARDENALITO, LOCAL 3, BARQUISIMETO, LARA', telefono: null, correo: 'admin@inverlara.test', especial: false },
  { rif: 'J-30987654-1', nombre: 'COMERCIAL ORIENTE C.A.', domicilio: 'AV. 5 DE JULIO, EDIF. ORIENTE, PB, PUERTO LA CRUZ, ANZOÁTEGUI', telefono: '(0281) 555-0000', correo: null, especial: false },
  { rif: 'J-30456789-1', nombre: 'COMERCIAL LOS ANDES C.A.', domicilio: 'AV. LAS AMÉRICAS, CC LAS TAPIAS, LOCAL 4, MÉRIDA, MÉRIDA', telefono: '(0274) 555-9215', correo: 'facturacion@comerciallosandes.example.test', especial: false },
  { rif: 'V-10234567-0', nombre: 'CARLOS ENRIQUE DÍAZ RODRÍGUEZ', domicilio: 'CALLE 72, EDIF. LAGO, APTO 4-B, MARACAIBO, ZULIA', telefono: '(0424) 555-1188', correo: 'carlos.diaz@example.test', especial: false },
  { rif: 'J-20234567-2', nombre: 'EMPRESA JURÍDICA S.A.', domicilio: 'AV. URDANETA, TORRE FINANCIERA PISO 8, LOCAL 8-B, EL SILENCIO, LIBERTADOR, DISTRITO CAPITAL', telefono: '(0212) 555-8517', correo: 'facturacion@empresajuridica.example.test', especial: true },
  // Sesión de demostración de la app (A1, 16-nov): el login falso V000000010 «MARIANA SALAS» y su empresa J000000022.
  // Van al final a propósito: `sembrarPrototipo` usa DIRECTORIO.slice(1, 7) como clientes y los índices 0, 1 y 6 de arriba.
  { rif: 'V-00000001-0', nombre: 'MARIANA SALAS', domicilio: 'BELLAS ARTES, AV. SUR 2 BELLORAL PISO 4, LOCAL 73B, LA CANDELARIA, LIBERTADOR, DISTRITO CAPITAL', telefono: '(0414) 555-0123', correo: 'mariana.salas@ejemplo.test', especial: false },
  { rif: 'J-00000002-2', nombre: 'INVERSIONES ORINOCO DIGITAL, C.A.', domicilio: 'AV. LAS AMÉRICAS, CC LAS TAPIAS, LOCAL 7, MÉRIDA, MÉRIDA', telefono: '(0274) 555-4417', correo: 'facturacion@inversionesorinocodigital.example.test', especial: true },
]

/** El directorio semilla, solo para lectura (lo usa gateway.mjs para billing-parties). */
export const directorio = () => DIRECTORIO

export function buscarContribuyente(rif) {
  validarRif(rif)
  const c = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(rif))
  if (!c) throw noEncontrado(`No encontramos un contribuyente con el RIF ${String(rif).trim().toUpperCase()}.`)
  return c
}

const QR_APP = 'seniat://app'
const VIGENCIA_FIRMA_MS = 5 * 60e3

function solicitudVigente(store, rif) {
  const s = store.solicitudes.get(rifKey(rif))
  return s && ['ESPERANDO_APP', 'EN_REVISION'].includes(s.estado) ? s : null
}

// Solicitud por QR para la app (extensión del prototipo, el camino del Figma). La del portal no tiene solicitud propia:
// es el certificado EN_TRAMITE del core.
function vistaSolicitud(s) {
  const { id, rif, estado, codigoQr, creadaEl, enviadaEl, aprobadaEl } = s
  return { id, rif, estado, codigoQr, creadaEl, enviadaEl, aprobadaEl, canal: 'APP' }
}

// --- Alta del certificado con Apacuana: contrato REAL del core (c99a973, 10-nov) ---
// POST /api/v1/certificados/solicitudes, multipart: una parte `datos` (JSON) y un archivo por recaudo con nombre fijo.
// → 202 CertificadoResponse EN_TRAMITE, sin llave. Apacuana revisa a mano (AR/AC, puede tardar días); el core consulta
// su estatus cada 15 min o con POST /certificados/{rif}/sincronizacion y pasa a ACTIVO (genera la llave en el HSM,
// emite e instala) o a RECHAZADO. El core no guarda ni devuelve el motivo del rechazo.
// Reglas en el orden del core: validación del DTO (400) → ReglasAlta (RIF, PIN, custodia, ya existe) → datos de la
// empresa y RIF del representante (J, G, C) → Apacuana (recaudos que exige, 422 PROVEEDOR_RECHAZO_SOLICITUD).
// Supuesto del mock: el formato y el tamaño de cada recaudo los rechaza Apacuana (tamaños de persona natural medidos en
// staging; los de persona jurídica son supuestos). El core no los mira.
const EXT_IMAGEN = ['jpg', 'jpeg', 'png']
const EXT_DOC = ['pdf', ...EXT_IMAGEN]
const RECAUDOS = {
  identidad: { tipo: 'IDENTIDAD', nombre: 'Documento de identidad', tamanoMaxMb: 4, extensiones: EXT_DOC },
  rif: { tipo: 'RIF', nombre: 'RIF', tamanoMaxMb: 6, extensiones: EXT_DOC },
  feDeVida: { tipo: 'FE_DE_VIDA', nombre: 'Fe de vida', tamanoMaxMb: 50, extensiones: EXT_IMAGEN },
  actaConstitutiva: { tipo: 'ACTA_CONSTITUTIVA', nombre: 'Acta constitutiva', tamanoMaxMb: 10, extensiones: ['pdf'] },
  representanteLegal: { tipo: 'REPRESENTANTE_LEGAL', nombre: 'Documento del representante legal', tamanoMaxMb: 10, extensiones: ['pdf'] },
  rifEmpresa: { tipo: 'RIF_EMPRESA', nombre: 'RIF de la empresa', tamanoMaxMb: 6, extensiones: EXT_DOC },
}
// Los que exigía staging el 06-11 para los tipos 1 (natural) y 5 (jurídica): AutoridadSimulada.NATURAL / JURIDICA.
const EXIGIDOS = {
  NATURAL: ['identidad', 'rif', 'feDeVida'],
  JURIDICA: ['identidad', 'rif', 'feDeVida', 'actaConstitutiva', 'representanteLegal', 'rifEmpresa'],
}
const esJuridica = (rif) => /^[JGC]/i.test(String(rif).trim())
const FECHA_RE = /^\d{4}-\d{2}-\d{2}$/
const fechaValida = (v) => FECHA_RE.test(String(v)) && !Number.isNaN(new Date(`${v}T00:00:00Z`).getTime())

/** Bean Validation de SolicitudAltaRequest: los mismos campos y límites, con la ruta del campo como en Spring. */
function validarDatosAlta(d) {
  const campos = {}
  const texto = (ruta, v, max, obligatorio = true) => {
    if (vacio(v)) { if (obligatorio) campos[ruta] = 'no debe estar vacío'; return }
    if (String(v).length > max) campos[ruta] = `el tamaño debe estar entre 0 y ${max}`
  }
  const direccion = (ruta, x) => {
    if (x === undefined || x === null || typeof x !== 'object') { campos[ruta] = 'no debe ser nulo'; return }
    texto(`${ruta}.estado`, x.estado, 60)
    texto(`${ruta}.municipio`, x.municipio, 60)
    texto(`${ruta}.parroquia`, x.parroquia, 60)
    texto(`${ruta}.detalle`, x.detalle, 250)
  }
  texto('rif', d.rif, 15)
  texto('pin', d.pin, 16)
  texto('pinConfirmacion', d.pinConfirmacion, 16)
  if (d.aceptaCustodia === undefined || d.aceptaCustodia === null) campos.aceptaCustodia = 'no debe ser nulo'
  const s = d.solicitante
  if (!s || typeof s !== 'object') campos.solicitante = 'no debe ser nulo'
  else {
    texto('solicitante.nombre', s.nombre, 60)
    texto('solicitante.apellido', s.apellido, 60)
    if (vacio(s.cedula)) campos['solicitante.cedula'] = 'no debe estar vacío'
    else if (!/^[VEve]-?\d{6,9}$/.test(String(s.cedula))) campos['solicitante.cedula'] = 'debe tener el formato V12345678'
    if (vacio(s.fechaNacimiento)) campos['solicitante.fechaNacimiento'] = 'no debe ser nulo'
    else if (!fechaValida(s.fechaNacimiento)) campos['solicitante.fechaNacimiento'] = 'debe ser una fecha AAAA-MM-DD'
    if (vacio(s.sexo)) campos['solicitante.sexo'] = 'no debe estar vacío'
    else if (!/^[MF]$/.test(String(s.sexo))) campos['solicitante.sexo'] = 'debe ser M o F'
    if (vacio(s.correo)) campos['solicitante.correo'] = 'no debe estar vacío'
    else if (!/^[^@\s]+@[^@\s]+$/.test(String(s.correo))) campos['solicitante.correo'] = 'debe ser una dirección de correo electrónico con formato correcto'
    else texto('solicitante.correo', s.correo, 100)
    texto('solicitante.rif', s.rif, 15, false)
    texto('solicitante.telefono', s.telefono, 20)
    direccion('solicitante.direccion', s.direccion)
  }
  const e = d.empresa
  if (e !== undefined && e !== null) {
    texto('empresa.razonSocial', e.razonSocial, 150)
    texto('empresa.telefono', e.telefono, 20, false)
    direccion('empresa.direccion', e.direccion)
    texto('empresa.registroMercantil', e.registroMercantil, 150, false)
    texto('empresa.numeroRegistro', e.numeroRegistro, 40, false)
    if (!vacio(e.fechaRegistro) && !fechaValida(e.fechaRegistro)) campos['empresa.fechaRegistro'] = 'debe ser una fecha AAAA-MM-DD'
  }
  siHayCampos(campos)
}

/** La parte `datos` tiene que llegar como application/json (@RequestPart): si llega como texto, Spring responde 415. */
function datosDeAlta(body) {
  if (!body?.__multipart) throw new ReglaNegocio(415, 'TIPO_NO_SOPORTADO', 'La solicitud debe ser multipart/form-data.')
  const d = body.datos
  if (d === undefined) throw new ReglaNegocio(400, 'SOLICITUD_INVALIDA', 'Falta la parte «datos» de la solicitud.')
  if (typeof d !== 'object' || d === null) {
    throw new ReglaNegocio(415, 'TIPO_NO_SOPORTADO', 'La parte «datos» debe enviarse con Content-Type application/json.')
  }
  return d
}


// --- Alta con el padrón: contrato del core desde 2561f83 (12-nov, docs/GUIA_INTEGRACION_FRONT.md §4) ---
// `datos` trae solo {rif, pin, pinConfirmacion, aceptaCustodia} y el archivo `cedula`; el resto del solicitante y el
// comprobante de RIF salen del padrón (simulado: DIRECTORIO). Se registra en Apacuana SIN la Fé de vida y responde
// 202 EN_TRAMITE con el `customerId` (id del registro en Apacuana), que la SDK de Apacuana usa para capturarla.
// Orden del core: ReglasAlta (RIF, PIN, custodia, ya existe) → CEDULA_REQUERIDA → padrón → Apacuana.
function registrarAltaConPadron(store, body, d, at, claims) {
  const campos = {}
  for (const k of ['rif', 'pin', 'pinConfirmacion']) if (vacio(d[k])) campos[k] = 'no debe estar vacío'
  if (d.aceptaCustodia === undefined || d.aceptaCustodia === null) campos.aceptaCustodia = 'no debe ser nulo'
  siHayCampos(campos)
  validarRif(d.rif)
  const rif = String(d.rif).trim().toUpperCase()
  const pin = String(d.pin)
  if (pinDebil(pin)) throw regla('PIN_DEBIL', MENSAJE_PIN_DEBIL)
  if (pin !== String(d.pinConfirmacion)) throw regla('PIN_NO_COINCIDE', 'La clave y su confirmación no coinciden.')
  if (!(d.aceptaCustodia === true || d.aceptaCustodia === 'true')) {
    throw regla('CUSTODIA_NO_ACEPTADA', 'Para generar el certificado debe aceptar la custodia de su llave por el SENIAT.')
  }
  const previo = store.certs.get(rifKey(rif))
  if (previo && ['ACTIVO', 'EN_TRAMITE'].includes(previo.estado)) {
    throw regla('CERTIFICADO_YA_EXISTE', `Ya existe un certificado en trámite o activo para el RIF ${rifKey(rif)}.`)
  }
  // core 895e66f: la cédula enviada se valida por su firma y reemplaza a la guardada; sin cédula se usa la del
  // expediente (por ejemplo, en una nueva solicitud tras un RECHAZADO).
  const enviada = (body.__archivos ?? []).find((a) => a.campo === 'cedula' && a.tamano > 0)
  if (enviada?.datos && !formatoDocumento(enviada.datos)) {
    throw regla('CEDULA_FORMATO_INVALIDO', 'La cédula debe ser un archivo PDF, PNG o JPEG.')
  }
  const guardada = enviada ? null : (store.expediente ??= new Map()).get(rifKey(rif))
  if (!enviada && !guardada) throw regla('CEDULA_REQUERIDA', 'Debe adjuntar el documento de la cédula.')
  // Extensión del prototipo, igual que en el alta anterior: con la sesión de una persona, el primer ingreso va antes.
  if (claims) exigirRegistroBiometrico(store, rif)
  // Antes de llamar a Apacuana: si falla, el contribuyente no tiene que volver a subirla.
  if (enviada?.datos) guardarCedula(store, rif, enviada)
  const cedula = enviada ?? { nombre: guardada.nombreArchivo, tamano: guardada.tamanoBytes }

  // Apacuana simulada: formato y tamaño de la cédula (4 MB en staging). El comprobante de RIF lo pone el padrón.
  const r = RECAUDOS.identidad
  const ext = String(cedula.nombre).split('.').pop().toLowerCase()
  if (!r.extensiones.includes(ext)) throw new ReglaNegocio(422, 'PROVEEDOR_RECHAZO_SOLICITUD', `«${r.nombre}» debe ser ${r.extensiones.join(', ').toUpperCase()}.`)
  if (cedula.tamano > r.tamanoMaxMb * 1024 * 1024) throw new ReglaNegocio(422, 'PROVEEDOR_RECHAZO_SOLICITUD', `«${r.nombre}» pesa más de ${r.tamanoMaxMb} MB.`)
  const ficha = DIRECTORIO.find((x) => rifKey(x.rif) === rifKey(rif))
  return abrirTramite(store, {
    rif,
    titular: ficha?.nombre ?? `CONTRIBUYENTE DE PRUEBA ${rifKey(rif)}`,
    correo: ficha?.correo ?? `pruebas+${rifKey(rif).toLowerCase()}@facturador.test`,
    pin,
    recaudos: [
      { tipo: r.tipo, archivo: cedula.nombre, tamano: cedula.tamano },
      { tipo: RECAUDOS.rif.tipo, archivo: `comprobante-rif-${rifKey(rif)}.pdf (padrón)`, tamano: null },
    ],
    // La Fé de vida la captura la SDK de Apacuana con el customerId; el mock no la ve llegar.
    feDeVida: 'PENDIENTE_SDK',
  }, at)
}

export function registrarAlta(store, body, at = new Date(), claims = null) {
  const d = datosDeAlta(body)
  // Sin `solicitante` es el contrato nuevo (padrón). Con él, el anterior (c99a973): lo usa todavía el formulario de
  // portal del clon web (CertificatePortalForm), que manda todos los datos y los recaudos con la Fé de vida.
  if (d.solicitante === undefined) return registrarAltaConPadron(store, body, d, at, claims)
  validarDatosAlta(d)
  // ReglasAlta, en su orden.
  validarRif(d.rif)
  const rif = String(d.rif).trim().toUpperCase()
  const pin = String(d.pin)
  if (pinDebil(pin)) throw regla('PIN_DEBIL', MENSAJE_PIN_DEBIL)
  if (pin !== String(d.pinConfirmacion)) throw regla('PIN_NO_COINCIDE', 'La clave y su confirmación no coinciden.')
  if (!(d.aceptaCustodia === true || d.aceptaCustodia === 'true')) {
    throw regla('CUSTODIA_NO_ACEPTADA', 'Para generar el certificado debe aceptar la custodia de su llave por el SENIAT.')
  }
  const previo = store.certs.get(rifKey(rif))
  if (previo && ['ACTIVO', 'EN_TRAMITE'].includes(previo.estado)) {
    throw regla('CERTIFICADO_YA_EXISTE', `Ya existe un certificado en trámite o activo para el RIF ${rifKey(rif)}.`)
  }
  // SolicitudCertificadoService.completar: el tipo sale del RIF emisor, no de lo que mande el cliente.
  const juridica = esJuridica(rif)
  if (juridica) {
    if (!d.empresa) throw regla('DATOS_EMPRESA_REQUERIDOS', 'Para un RIF jurídico se requieren los datos de la empresa y de su representante legal.')
    if (vacio(d.solicitante.rif)) throw regla('RIF_REPRESENTANTE_REQUERIDO', 'Falta el RIF personal del representante legal.')
    if (!RIF_RE.test(String(d.solicitante.rif).trim().toUpperCase())) {
      throw regla('RIF_INVALIDO', 'El RIF del representante legal no tiene un formato válido (ejemplo: V123456789 o V-12345678-9).')
    }
  }
  // Extensión del prototipo: con la sesión de una persona (JWT), el primer ingreso (biometría en la app) va antes que
  // cualquier certificado. Con solo la X-API-Key (el contrato del core, la colección de Teo) no se exige.
  if (claims) exigirRegistroBiometrico(store, rif)

  // Apacuana simulada: exige los recaudos de su tipo de usuario y revisa el formato y el tamaño.
  const archivos = (body.__archivos ?? []).filter((a) => RECAUDOS[a.campo] && a.tamano > 0)
  const exigidos = EXIGIDOS[juridica ? 'JURIDICA' : 'NATURAL']
  const faltantes = exigidos.filter((campo) => !archivos.some((a) => a.campo === campo))
  const rechazo = (mensaje) => new ReglaNegocio(422, 'PROVEEDOR_RECHAZO_SOLICITUD', mensaje)
  // AutoridadSimulada y ApacuanaHttp: RECAUDOS_INCOMPLETOS (422) antes de llamar a Apacuana.
  if (faltantes.length) throw regla('RECAUDOS_INCOMPLETOS', `Faltan recaudos que exige Apacuana: [${faltantes.map((c) => RECAUDOS[c].tipo).join(', ')}].`)
  const recaudos = archivos.map((a) => {
    const r = RECAUDOS[a.campo]
    const ext = String(a.nombre).split('.').pop().toLowerCase()
    if (!r.extensiones.includes(ext)) throw rechazo(`«${r.nombre}» debe ser ${r.extensiones.join(', ').toUpperCase()}.`)
    if (a.tamano > r.tamanoMaxMb * 1024 * 1024) throw rechazo(`«${r.nombre}» pesa más de ${r.tamanoMaxMb} MB.`)
    // Solo metadatos: el mock no guarda el contenido (la fe de vida es un dato biométrico).
    return { tipo: r.tipo, archivo: a.nombre, tamano: a.tamano }
  })

  const s = d.solicitante
  return abrirTramite(store, {
    rif,
    titular: juridica ? String(d.empresa.razonSocial).trim() : `${String(s.nombre).trim()} ${String(s.apellido).trim()}`.trim(),
    correo: String(s.correo).trim(),
    pin,
    recaudos,
  }, at)
}

/** Guarda el certificado EN_TRAMITE y su trámite en Apacuana. `tramite.referencia` es el customerId. */
function abrirTramite(store, { rif, titular, correo, pin, recaudos, feDeVida = null }, at) {
  const sal = randomBytes(16)
  const c = {
    rif,
    serie: null,
    titular,
    correo,
    emitidoPor: 'Apacuana',
    validoDesde: null,
    validoHasta: null,
    estado: 'EN_TRAMITE',
    huellaCertificado: null,
    sal,
    pinHash: huellaPin(pin, sal),
    intentosFallidos: 0,
    bloqueadoHasta: null,
    // fe_tramite_certificado: la referencia de Apacuana y su verificación. `veredicto` es la decisión DEMO pendiente.
    tramite: { referencia: randomUUID(), verificacion: 'PENDIENTE', veredicto: null, recaudos, feDeVida, creadoEl: caracasIso(at), ultimaConsultaEl: null },
  }
  store.certs.set(rifKey(rif), c)
  store.llaves.delete(rifKey(rif))
  // Una solicitud por QR (extensión) que quedara abierta deja de contar: ya hay un trámite.
  store.solicitudes.delete(rifKey(rif))
  return vistaCertificado(c)
}

function certificadoVigente(store, rif) {
  validarRif(rif)
  const c = store.certs.get(rifKey(rif))
  if (!c || !['EN_TRAMITE', 'ACTIVO'].includes(c.estado)) {
    throw noEncontrado(`El RIF ${rifKey(rif)} no tiene un certificado en trámite o activo.`)
  }
  return c
}

/** Emite el certificado aprobado: la llave «nace» en el HSM y la validez es la de Apacuana (un año). */
function activarTramite(store, c, at) {
  const llave = llaveComercio()
  Object.assign(c, {
    serie: `FE-${at.getFullYear()}-${randomBytes(4).toString('hex').toUpperCase()}`,
    validoDesde: caracasIso(at),
    validoHasta: caracasIso(new Date(at.getTime() + VALIDEZ_CERT_MS)),
    estado: 'ACTIVO',
    huellaCertificado: sha256(llave.publicKey.export({ type: 'spki', format: 'der' })).toString('hex').toUpperCase(),
  })
  store.llaves.set(rifKey(c.rif), llave)
  bitacora(store, 'GENERAR_LLAVE', 'OK', c.rif, at)
}

/** POST /certificados/{rif}/sincronizacion: consulta a Apacuana ya. En el mock, Apacuana decide con los botones DEMO. */
export function sincronizarCertificado(store, rif, at = new Date()) {
  const c = certificadoVigente(store, rif)
  if (c.estado === 'EN_TRAMITE' && c.tramite) {
    c.tramite.ultimaConsultaEl = caracasIso(at)
    if (c.tramite.veredicto === 'APROBADO') {
      c.tramite.verificacion = 'APROBADO'
      activarTramite(store, c, at)
    } else if (c.tramite.veredicto === 'RECHAZADO') {
      c.tramite.verificacion = 'RECHAZADO'
      c.estado = 'RECHAZADO'
    } else if (APACUANA_APRUEBA) {
      // Como la AutoridadSimulada del core (APACUANA_CLIENTE=SIMULADO): aprueba en la primera consulta.
      c.tramite.verificacion = 'APROBADO'
      activarTramite(store, c, at)
    } else {
      c.tramite.verificacion = 'EN_REVISION'
    }
  }
  return vistaCertificado(c)
}

/** DEMO: el operador de Apacuana aprueba o rechaza, y el core sincroniza en el acto. */
function simularVeredicto(store, rif, veredicto, at = new Date()) {
  const c = certificadoVigente(store, rif)
  if (c.estado !== 'EN_TRAMITE' || !c.tramite) throw regla('CERTIFICADO_NO_EN_TRAMITE', 'Solo se aprueba o rechaza un certificado en trámite.')
  c.tramite.veredicto = veredicto
  return sincronizarCertificado(store, rif, at)
}

function solicitarCertificado(store, sol, at = new Date()) {
  if (vacio(sol?.rif)) siHayCampos({ rif: 'no debe estar vacío' })
  validarRif(sol.rif)
  const c = store.certs.get(rifKey(sol.rif))
  if (['ACTIVO', 'EN_TRAMITE'].includes(c?.estado)) throw regla('CERTIFICADO_YA_EXISTE', `Ya existe un certificado en trámite o activo para el RIF ${sol.rif}.`)
  const previa = solicitudVigente(store, sol.rif)
  if (previa) return previa
  const id = randomUUID()
  const s = { id, rif: String(sol.rif).trim().toUpperCase(), estado: 'ESPERANDO_APP', codigoQr: `${QR_APP}/certificado?solicitud=${id}`, creadaEl: caracasIso(at), enviadaEl: null, aprobadaEl: null }
  store.solicitudes.set(rifKey(sol.rif), s)
  return s
}

function solicitudPorId(store, id) {
  const s = [...store.solicitudes.values()].find((x) => x.id === id)
  if (!s) throw noEncontrado('La solicitud no existe.')
  return s
}

function simularApp(store, id, at = new Date()) {
  const s = solicitudPorId(store, id)
  if (s.estado !== 'ESPERANDO_APP') throw regla('SOLICITUD_NO_ESPERA_APP', 'La solicitud ya se envió desde la app.')
  exigirRegistroBiometrico(store, s.rif)
  s.estado = 'EN_REVISION'
  s.enviadaEl = caracasIso(at)
  return s
}

// Recaudos que la app manda al confirmar (Teo, 11-nov: cédula → clave → selfie). Mismos nombres de parte que el alta
// real del core; el RIF no lo manda la app (lo pone el backend, endpoint de Víctor).
const RECAUDOS_APP = ['identidad', 'feDeVida']

/**
 * La app móvil confirma la solicitud del QR, multipart como el alta del core: `datos` (JSON {biometriaVinculada}) +
 * `identidad` (foto de la cédula) + `feDeVida` (selfie). La clave del certificado se queda en el teléfono.
 */
function confirmarDesdeApp(store, id, body, at = new Date()) {
  if (!body?.__multipart) throw new ReglaNegocio(415, 'TIPO_NO_SOPORTADO', 'La confirmación debe ser multipart/form-data.')
  if (body.datos?.biometriaVinculada !== true) {
    throw regla('BIOMETRIA_NO_VINCULADA', 'La clave del certificado tiene que quedar protegida con la biometría del teléfono.')
  }
  const archivos = (body.__archivos ?? []).filter((a) => RECAUDOS_APP.includes(a.campo) && a.tamano > 0)
  const faltantes = RECAUDOS_APP.filter((campo) => !archivos.some((a) => a.campo === campo))
  if (faltantes.length) throw regla('RECAUDOS_INCOMPLETOS', `Faltan recaudos que exige Apacuana: [${faltantes.map((c) => RECAUDOS[c].tipo).join(', ')}].`)
  const recaudos = archivos.map((a) => {
    const r = RECAUDOS[a.campo]
    const ext = String(a.nombre).split('.').pop().toLowerCase()
    if (!EXT_IMAGEN.includes(ext)) throw new ReglaNegocio(422, 'PROVEEDOR_RECHAZO_SOLICITUD', `«${r.nombre}» debe ser una foto JPG o PNG.`)
    if (a.tamano > r.tamanoMaxMb * 1024 * 1024) throw new ReglaNegocio(422, 'PROVEEDOR_RECHAZO_SOLICITUD', `«${r.nombre}» pesa más de ${r.tamanoMaxMb} MB.`)
    // Solo metadatos: el mock no guarda las fotos (la fe de vida es un dato biométrico).
    return { tipo: r.tipo, archivo: a.nombre, tamano: a.tamano }
  })
  const s = simularApp(store, id, at)
  s.canalConfirmacion = 'APP_MOVIL'
  s.recaudos = recaudos
  return s
}

function simularAprobacion(store, id, at = new Date()) {
  const s = solicitudPorId(store, id)
  if (s.estado !== 'EN_REVISION') throw regla('SOLICITUD_NO_EN_REVISION', 'Solo se aprueba una solicitud en revisión.')
  const nombre = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(s.rif))?.nombre ?? s.rif
  if (store.certs.get(rifKey(s.rif))) store.certs.delete(rifKey(s.rif))
  // En la app no hay PIN (firma con biometría): el certificado lleva el PIN semilla solo para el contrato v2.
  crearCertificado(store, { rif: s.rif, nombre, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true }, at)
  s.estado = 'APROBADA'
  s.aprobadaEl = caracasIso(at)
  return { solicitud: vistaSolicitud(s), certificado: vistaCertificado(store.certs.get(rifKey(s.rif))) }
}

function revocarCertificado(store, rif, at = new Date()) {
  const c = store.certs.get(rifKey(rif))
  if (!c || c.estado !== 'ACTIVO') throw regla('CERTIFICADO_NO_ACTIVO', 'Solo se puede revocar un certificado activo.')
  c.estado = 'REVOCADO'
  bitacora(store, 'REVOCAR_CERTIFICADO', 'OK', c.rif, at)
  return vistaCertificado(c)
}

function vistaFirma(f) {
  const { id, operacion, estado, codigoQr, creadaEl, venceEl, resumen, certificado, documentoId } = f
  const firmante = f.autorizado ? { nombre: f.autorizado.nombre, enNombreDe: certificado.titular } : null
  return { id, operacion, estado, codigoQr, creadaEl, venceEl, resumen, certificado, documentoId, firmante, metodo: f.metodo ?? (f.estado === 'CONFIRMADA' ? 'BIOMETRIA_APP' : null) }
}

function firmaVencida(f, at) {
  if (f.estado === 'PENDIENTE' && new Date(f.venceEl) < at) f.estado = 'VENCIDA'
  return f
}

// --- Operaciones que se firman con la app (grupos 3, 4 y 5 del Figma) ---
// Cada una tiene `preparar` (valida y arma el `resumen` del modal; se repite al confirmar, porque entre
// medias la factura pudo anularse o la proforma convertirse) y `ejecutar` (emite o cambia el documento,
// firmado con `BIOMETRIA_APP` en lugar de PIN). Todas menos EMITIR_FACTURA piden `emisorRif` en la
// `solicitud`, como las notas del contrato v2: solo el emisor del documento puede operar sobre él.

// Supuesto: los códigos y textos salen del Figma (pantalla 21); la providencia no está en las fuentes.
export const MOTIVOS_ANULACION = {
  '01': 'Error, con factura que la sustituye',
  '02': 'Error, sin factura que la sustituya',
  '03': 'La operación no se realizó',
  '04': 'Emisión duplicada',
}
const MOTIVO_NC_ANULACION = 'Anulación de la operación'

const resumenDe = (tipo, doc, totalPagar, referenciaNumero = null) => ({
  tipo, receptorNombre: doc.receptor.nombre, receptorRif: doc.receptor.rif, totalPagar, referenciaNumero,
})

function exigirCampos(datos, claves, campos = {}) {
  for (const k of claves) if (vacio(datos?.[k])) campos[k] = 'no debe estar vacío'
  return campos
}

function exigirEmisor(datos, doc) {
  if (rifKey(datos.emisorRif) !== rifKey(doc.emisor.rif)) {
    const nombre = doc.tipo === 'PROFORMA' ? 'la proforma' : 'la factura'
    throw regla('EMISOR_DISTINTO', `Solo el emisor de ${nombre} puede operar sobre ella.`)
  }
}

const refDe = (fac) => ({ id: fac.id, tipo: fac.tipo, numero: fac.numero, numeroControl: fac.numeroControl, fechaEmision: fac.fechaEmision })

// La factura sobre la que se emite una nota o que se anula. Supuesto: una factura anulada ya no admite notas.
function facturaDelEmisor(store, datos) {
  const fac = store.docs.get(datos.facturaId)
  if (!fac) throw noEncontrado('La factura no existe.')
  if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'Las notas y la anulación solo se hacen sobre una factura.')
  exigirEmisor(datos, fac)
  if (fac.estado === 'ANULADO') throw regla('FACTURA_ANULADA', `La factura ${fac.numero} está anulada: ya no admite notas ni otra anulación.`)
  return fac
}

// Mismas reglas que `emitirNota` (motivo, saldo de la NC, emisor), sin PIN.
function prepararNota(tipo) {
  return (store, datos) => {
    const campos = exigirCampos(datos, ['facturaId', 'emisorRif', 'motivo'])
    validarItemsCampos(datos?.items, campos)
    siHayCampos(campos)
    const fac = facturaDelEmisor(store, datos)
    const nombre = TIPOS[tipo].toLowerCase()
    if (!MOTIVOS[tipo].includes(datos.motivo)) throw regla('MOTIVO_INVALIDO', `El motivo no es válido para una ${nombre}. Motivos válidos: ${MOTIVOS[tipo].join('; ')}.`)
    const items = limpiarItems(datos.items)
    const total = calcularTotales(items, Boolean(datos.preciosIncluyenIva), false).total
    if (tipo === 'NOTA_CREDITO') {
      const acreditado = [...store.docs.values()]
        .filter((d) => d.tipo === 'NOTA_CREDITO' && d.referencia?.id === fac.id)
        .reduce((s, d) => s + d.totales.total, 0)
      const saldo = r2(fac.totales.total - acreditado)
      if (total > saldo) {
        throw regla('NOTA_CREDITO_EXCEDE_SALDO', `El total de la nota de crédito (${total.toFixed(2)}) supera el saldo disponible de la factura ${fac.numero} (${saldo.toFixed(2)}).`)
      }
    }
    return { emisorRif: fac.emisor.rif, resumen: resumenDe(tipo, fac, total, fac.numero), fac, items }
  }
}

function ejecutarNota(tipo) {
  return (store, { fac, items }, datos, cert, at) => firmarYGuardar(store, armar(store, {
    tipo,
    base: { emisor: fac.emisor, receptor: fac.receptor, lugarEmision: fac.lugarEmision, preciosIncluyenIva: datos.preciosIncluyenIva, tasaBcv: fac.tasaBcv },
    items,
    pago: { formaPago: 'BOLIVARES', condicionPago: 'CONTADO', diasCredito: null },
    at,
    extra: { motivo: datos.motivo, referencia: refDe(fac) },
  }), cert, at, 'BIOMETRIA_APP')
}

// Supuestos de la anulación: hasta un mes de calendario después de la emisión (texto del Figma) y
// solo si la factura no tiene notas, porque la NC de la anulación va por el total.
function prepararAnulacion(store, datos, at) {
  const campos = exigirCampos(datos, ['facturaId', 'emisorRif', 'codigoMotivo', 'detalle'])
  if (!campos.codigoMotivo && !MOTIVOS_ANULACION[datos.codigoMotivo]) campos.codigoMotivo = 'debe ser 01, 02, 03 o 04'
  siHayCampos(campos)
  const fac = facturaDelEmisor(store, datos)
  // Supuesto del grupo 8: el comprador ya retuvo sobre ella; anularla dejaría el comprobante sin factura.
  if (fac.retencion) {
    throw regla('FACTURA_CON_RETENCION', `La factura ${fac.numero} tiene un comprobante de retención emitido (Nº ${fac.retencion.numero}): no se puede anular; corrígela con una nota.`)
  }
  const limite = new Date(fac.fechaEmision)
  limite.setUTCMonth(limite.getUTCMonth() + 1)
  if (at > limite) {
    throw regla('PLAZO_ANULACION_VENCIDO', `La factura ${fac.numero} se emitió hace más de un mes: ya no se puede anular. Ajústela con una nota de crédito.`)
  }
  // Supuesto (decisión 5 abierta): la orden de entrega y la guía no tienen anulación directa todavía, así que la factura
  // que las respalda no se anula mientras existan.
  const despachos = [...store.docs.values()].filter((d) => esDespacho(d) && d.referencia?.id === fac.id && d.estado !== 'ANULADO')
  if (despachos.length) {
    const lista = despachos.map((d) => `${TIPOS[d.tipo].toLowerCase()} Nº ${d.numero}`).join(' y ')
    throw regla('FACTURA_CON_DESPACHO', `La factura ${fac.numero} tiene emitida la ${lista}: no se puede anular mientras existan.`)
  }
  const notas = [...store.docs.values()].filter((d) => d.referencia?.id === fac.id)
  if (notas.length) {
    throw regla('FACTURA_CON_NOTAS', `La factura ${fac.numero} ya tiene notas (${notas.map((d) => d.numero).join(', ')}): ajústela con otra nota en lugar de anularla.`)
  }
  return { emisorRif: fac.emisor.rif, resumen: resumenDe('ANULACION', fac, fac.totales.total, fac.numero), fac }
}

function ejecutarAnulacion(store, { fac }, datos, cert, at) {
  const items = limpiarItems(fac.items)
  const nota = firmarYGuardar(store, armar(store, {
    tipo: 'NOTA_CREDITO',
    base: { emisor: fac.emisor, receptor: fac.receptor, lugarEmision: fac.lugarEmision, preciosIncluyenIva: fac.preciosIncluyenIva, tasaBcv: fac.tasaBcv },
    items,
    pago: { formaPago: 'BOLIVARES', condicionPago: 'CONTADO', diasCredito: null },
    at,
    extra: { motivo: MOTIVO_NC_ANULACION, referencia: refDe(fac) },
  }), cert, at, 'BIOMETRIA_APP')
  fac.estado = 'ANULADO'
  store.alAnularFactura?.(fac)
  // Supuesto (paso 2 del plan del 07-dic): anulada la factura, su orden o su guía vuelve a quedar sin facturar.
  const origenFac = fac.origen && store.docs.get(fac.origen.id)
  if (origenFac?.facturadaEn?.id === fac.id) origenFac.facturadaEn = null
  fac.anulacion = {
    codigo: datos.codigoMotivo, motivo: MOTIVOS_ANULACION[datos.codigoMotivo], detalle: String(datos.detalle).trim(),
    fecha: caracasIso(at), por: cert.titular, notaCreditoId: nota.id, notaCreditoNumero: nota.numero,
  }
  bitacora(store, 'ANULAR_FACTURA', 'OK', fac.emisor.rif, at)
  return fac
}

function proformaDelEmisor(store, datos, at) {
  siHayCampos(exigirCampos(datos, ['proformaId', 'emisorRif']))
  const pf = store.docs.get(datos.proformaId)
  if (!pf) throw noEncontrado('La proforma no existe.')
  if (pf.tipo !== 'PROFORMA') throw regla('NO_ES_PROFORMA', 'La operación solo se hace sobre una proforma.')
  exigirEmisor(datos, pf)
  if (pf.estado === 'PROFORMA_CONVERTIDA') throw regla('PROFORMA_YA_CONVERTIDA', 'Esta proforma ya se convirtió en factura.')
  if (new Date(pf.venceEl) < at) throw regla('PROFORMA_VENCIDA', 'La proforma está vencida.')
  return pf
}

function prepararEnvio(store, datos, at) {
  const pf = proformaDelEmisor(store, datos, at)
  if (pf.firma) throw regla('PROFORMA_YA_ENVIADA', `La proforma ${pf.numero} ya se firmó y se envió al cliente.`)
  return { emisorRif: pf.emisor.rif, resumen: resumenDe('PROFORMA', pf, pf.totales.totalPagar, pf.numero), pf }
}

// La proforma se firma (XMLDSig, como las facturas) pero no se acusa ni lleva número de control.
function ejecutarEnvio(store, { pf }, datos, cert, at) {
  const { xml } = firmarXml(xmlSinFirma(pf), store.llaves.get(rifKey(cert.rif)), cert.serie)
  pf.firma = { certificado: cert.serie, firmante: cert.titular, metodo: 'BIOMETRIA_APP', fecha: caracasIso(at) }
  pf.huella = sha256(xml).toString('hex').toUpperCase()
  pf.enviadaEl = caracasIso(at)
  store.xml.set(pf.id, xml)
  bitacora(store, 'FIRMA_DOCUMENTO', 'OK', cert.rif, at)
  return pf
}

function prepararConversion(store, datos, at) {
  const pf = proformaDelEmisor(store, datos, at)
  origenDeProforma(store, pf, at)
  return { emisorRif: pf.emisor.rif, resumen: resumenDe('FACTURA', pf, pf.totales.totalPagar, pf.numero), pf }
}

// Lo mismo que `convertirProforma`, firmado con la app en vez de con PIN.
function ejecutarConversion(store, { pf }, datos, cert, at) {
  const { formaPago, condicionPago, diasCredito, montoDivisas } = pf
  const items = pf.items.map(({ linea, descripcion, cantidad, precio, alicuota }) => ({ linea, descripcion, cantidad, precio, alicuota }))
  const factura = armar(store, {
    tipo: 'FACTURA', base: pf, items, pago: { formaPago, condicionPago, diasCredito, ...(montoDivisas != null ? { montoDivisas } : {}) }, at, extra: { proformaId: pf.id, origen: pf.origen ?? null },
  })
  firmarYGuardar(store, factura, cert, at, 'BIOMETRIA_APP')
  marcarFacturada(store, factura)
  pf.estado = 'PROFORMA_CONVERTIDA'
  pf.facturaId = factura.id
  return factura
}

// --- Despachos: orden de entrega y guía de despacho (extensión del 04-dic-2026) ---
// Decisiones de Teo: número propio por tipo y el mismo control que la factura (10-dic, core 0e1a0e4), sin IVA ni libro de ventas, leyenda «Sin derecho
// a crédito fiscal», firma con la app como las notas, y nacen de una factura emitida. Decisiones del usuario (04-dic):
// una de cada tipo por factura (1:1) con todos sus renglones y cantidades, sin precios. El permiso es el de facturar
// (CREAR_FACTURAS), provisional hasta la decisión 9. Las mismas reglas que valida la web (services/dispatchDocuments.ts).

const PLACA_RE = /^(?=.*[A-Z])(?=.*\d)[A-Z0-9]{6,7}$/
const LICENCIAS = ['2.º grado', '3.º grado', '4.º grado', '5.º grado']
const CEDULA_RE = /^[VE]-?\d{1,8}$/

// --- Unificación de la orden y la guía (10-dic-2026, notas/2026-12-09-unificacion-oe-gd/PLAN-UNIFICACION-OE-GD.md) ---
// Los dos catálogos viven SOLO aquí (D4: «Otras causas» es provisional y la lista puede cambiar). Los mismos códigos van
// en la web (services/measureUnits.ts, services/dispatchReasons.ts) y en la app (domain/measure_units.dart,
// domain/dispatch_reasons.dart).

/** Unidades de medida (códigos UN/CEFACT Rec. 20, plan 6.3). Con una de PESO el peso sale de la cantidad (D3). */
export const UNIDADES = {
  KGM: { etiqueta: 'Kilogramo (kg)', clase: 'PESO', factorKg: 1 },
  GRM: { etiqueta: 'Gramo (g)', clase: 'PESO', factorKg: 0.001 },
  TNE: { etiqueta: 'Tonelada (t)', clase: 'PESO', factorKg: 1000 },
  LBR: { etiqueta: 'Libra (lb)', clase: 'PESO', factorKg: 0.45359237 },
  H87: { etiqueta: 'Unidad (pieza)', clase: 'CONTEO', factorKg: null },
  XBX: { etiqueta: 'Caja', clase: 'CONTEO', factorKg: null },
  XPK: { etiqueta: 'Bulto / paquete', clase: 'CONTEO', factorKg: null },
  XSA: { etiqueta: 'Saco', clase: 'CONTEO', factorKg: null },
  LTR: { etiqueta: 'Litro (L)', clase: 'VOLUMEN', factorKg: null },
  MTQ: { etiqueta: 'Metro cúbico (m³)', clase: 'VOLUMEN', factorKg: null },
  MTR: { etiqueta: 'Metro (m)', clase: 'LONGITUD', factorKg: null },
}

/**
 * Motivos del traslado (Providencia 00093, art. 16; plan 4.4), según la operación (D2). `etiqueta` es la de la lista en
 * pantalla; `texto`, la que va en el documento. «Otras causas» exige `detalle` (D4).
 */
export const MOTIVOS_DESPACHO = {
  VENTA: [
    { codigo: 'VENTA', etiqueta: 'Venta (se factura en el mismo mes)', texto: 'Venta' },
    { codigo: 'OTRAS_CAUSAS', etiqueta: 'Otras causas (especificar)', texto: 'Otras causas' },
  ],
  TRASLADO_INTERNO: [
    { codigo: 'TRASLADO_DEPOSITO_PROPIO', etiqueta: 'Traslado a depósito, almacén o bodega propio', texto: 'Traslado a depósito, almacén o bodega propio' },
    { codigo: 'TRASLADO_DISTRIBUCION', etiqueta: 'Traslado para su distribución', texto: 'Traslado para su distribución' },
    { codigo: 'REPARACION', etiqueta: 'Reparación (en instalaciones propias)', texto: 'Reparación' },
    { codigo: 'OTRAS_CAUSAS', etiqueta: 'Otras causas (especificar)', texto: 'Otras causas' },
  ],
}
const MAX_DETALLE_MOTIVO = 60

const r3 = (x) => Math.round((Number(x) + Number.EPSILON) * 1000) / 1000
const decimalesDe = (v) => { const s = String(v).trim(); const i = s.indexOf('.'); return i < 0 ? 0 : s.length - i - 1 }
/** Un número positivo con a lo sumo `max` decimales (acepta el texto "12.50" del contrato). */
const positivoCon = (v, max) => v !== null && v !== undefined && String(v).trim() !== '' && Number(v) > 0 && decimalesDe(v) <= max

/**
 * D2: es TRASLADO_INTERNO solo cuando el receptor es el mismo emisor (RIF igual, con o sin guiones); si no, VENTA.
 * `trasladoInterno: true` (el contrato viejo) se acepta como «el receptor es el emisor». El servidor no confía en el
 * cliente: si manda `tipoOperacion` y no cuadra con los RIF, 422 TIPO_OPERACION_INCONSISTENTE.
 */
function tipoOperacionDe(sol) {
  const mismoRif = sol?.receptor && typeof sol.receptor === 'object' && !vacio(sol.receptor.rif) && rifKey(sol.receptor.rif) === rifKey(sol.emisorRif)
  return sol?.trasladoInterno === true || mismoRif ? 'TRASLADO_INTERNO' : 'VENTA'
}

function operacionDespacho(sol) {
  const op = tipoOperacionDe(sol)
  if (sol.trasladoInterno === true && sol.receptor && typeof sol.receptor === 'object' && !vacio(sol.receptor.rif) && rifKey(sol.receptor.rif) !== rifKey(sol.emisorRif)) {
    throw regla('TIPO_OPERACION_INCONSISTENTE', 'Con trasladoInterno el receptor tiene que ser el mismo emisor.')
  }
  if (!vacio(sol.tipoOperacion) && sol.tipoOperacion !== op) {
    throw regla('TIPO_OPERACION_INCONSISTENTE', `Con esos RIF la operación es ${op === 'VENTA' ? 'una venta' : 'un traslado interno'} (${op}), no ${sol.tipoOperacion}.`)
  }
  return op
}

/** Las reglas de negocio de los renglones (422), con la operación ya deducida. */
function reglasRenglonesDespacho(items, op) {
  items.forEach((it, i) => {
    const u = UNIDADES[String(it.unidad).trim().toUpperCase()]
    if (!u) throw regla('UNIDAD_INVALIDA', `Renglón ${i + 1}: la unidad «${it.unidad}» no está en el catálogo (${Object.keys(UNIDADES).join(', ')}).`)
    if (u.clase !== 'PESO' && vacio(it.pesoUnitarioKg)) {
      throw regla('PESO_UNITARIO_REQUERIDO', `Renglón ${i + 1}: con «${u.etiqueta}» hay que indicar el peso de una unidad, en kg.`)
    }
    if (op === 'VENTA' && vacio(it.precioUnitario)) {
      throw regla('PRECIO_REQUERIDO', `Renglón ${i + 1}: en una venta el precio unitario es obligatorio y mayor que 0.`)
    }
  })
}

/** El motivo del catálogo (422 si no es de la operación o si «Otras causas» viene sin explicar). */
function motivoDespacho(m, op) {
  const def = MOTIVOS_DESPACHO[op].find((x) => x.codigo === String(m.codigo).trim().toUpperCase())
  if (!def) {
    const validos = MOTIVOS_DESPACHO[op].map((x) => x.codigo).join(', ')
    throw regla('MOTIVO_INVALIDO', `El motivo «${m.codigo}» no corresponde a ${op === 'VENTA' ? 'una venta' : 'un traslado interno'}: ${validos}.`)
  }
  const detalle = def.codigo === 'OTRAS_CAUSAS' ? textoLimpio(m.detalle) : null
  if (def.codigo === 'OTRAS_CAUSAS' && !detalle) throw regla('DETALLE_MOTIVO_REQUERIDO', `Con «Otras causas» hay que explicar el motivo (hasta ${MAX_DETALLE_MOTIVO} caracteres).`)
  return { codigo: def.codigo, etiqueta: def.texto, detalle }
}

/** El motivo como texto, para el documento («Otras causas: Exhibición en feria»). Los viejos ya eran texto. */
const textoMotivo = (m) => (m === null || m === undefined ? null : typeof m === 'string' ? m : m.detalle ? `${m.etiqueta}: ${m.detalle}` : m.etiqueta)

/** El peso de un renglón en kg (D3): de la cantidad si la unidad es de peso; si no, cantidad × peso de una unidad. */
export function pesoRenglonKg({ cantidad, unidad, pesoUnitarioKg }) {
  const u = UNIDADES[unidad]
  return r3(Number(cantidad) * (u.clase === 'PESO' ? u.factorKg : Number(pesoUnitarioKg)))
}

/** El peso total de la carga: la suma de los renglones, a 3 decimales. Nunca lo escribe el cliente. */
export const pesoTotalKg = (renglones) => r3(renglones.reduce((s, it) => s + pesoRenglonKg(it), 0))

/**
 * Los datos de la orden o la guía. `nuevo` (el flujo sin factura, desde el 10-dic): el motivo va aparte, en
 * `motivo {codigo, detalle}`, y el peso total ya no se pide. Sin `nuevo` (el camino viejo sobre la factura): como antes.
 */
function datosDespachoInvalidos(tipo, datos, { nuevo = false } = {}) {
  const campos = {}
  if (nuevo) {
    const m = datos?.motivo
    if (!m || typeof m !== 'object' || vacio(m.codigo)) campos['motivo.codigo'] = 'no debe estar vacío'
    else if (!vacio(m.detalle) && String(m.detalle).trim().length > MAX_DETALLE_MOTIVO) campos['motivo.detalle'] = `debe tener ${MAX_DETALLE_MOTIVO} caracteres o menos`
  } else if (!(Number(datos?.carga?.pesoTotalKg) > 0)) {
    // 07-dic: la orden lleva la carga de la guía (peso obligatorio) en lugar del recuadro «Recibí conforme».
    campos['carga.pesoTotalKg'] = 'debe ser mayor que 0'
  }
  if (tipo === 'ORDEN_ENTREGA') {
    for (const k of nuevo ? ['lugar'] : ['lugar', 'motivo']) if (vacio(datos?.entrega?.[k])) campos[`entrega.${k}`] = 'no debe estar vacío'
    return campos
  }
  const { traslado, transporte } = datos ?? {}
  for (const k of nuevo ? ['almacenOrigen', 'almacenDestino'] : ['almacenOrigen', 'almacenDestino', 'motivo']) if (vacio(traslado?.[k])) campos[`traslado.${k}`] = 'no debe estar vacío'
  for (const k of ['tipo', 'placa']) if (vacio(transporte?.vehiculo?.[k])) campos[`transporte.vehiculo.${k}`] = 'no debe estar vacío'
  for (const k of ['nombre', 'tipoLicencia', 'identificacion']) if (vacio(transporte?.conductor?.[k])) campos[`transporte.conductor.${k}`] = 'no debe estar vacío'
  for (const k of ['rif', 'nombre', 'direccion']) if (vacio(transporte?.transportista?.[k])) campos[`transporte.transportista.${k}`] = 'no debe estar vacío'
  const placa = String(transporte?.vehiculo?.placa ?? '').toUpperCase().replace(/[\s-]/g, '')
  if (!campos['transporte.vehiculo.placa'] && !PLACA_RE.test(placa)) campos['transporte.vehiculo.placa'] = 'debe tener 6 o 7 letras y números'
  if (!campos['transporte.conductor.tipoLicencia'] && !LICENCIAS.includes(transporte.conductor.tipoLicencia)) campos['transporte.conductor.tipoLicencia'] = `debe ser ${LICENCIAS.join(', ')}`
  if (!campos['transporte.conductor.identificacion'] && !CEDULA_RE.test(String(transporte.conductor.identificacion).trim().toUpperCase())) campos['transporte.conductor.identificacion'] = 'debe ser una cédula V o E'
  if (!campos['transporte.transportista.rif'] && !RIF_RE.test(String(transporte.transportista.rif).trim().toUpperCase()) && !CEDULA_RE.test(String(transporte.transportista.rif).trim().toUpperCase())) {
    campos['transporte.transportista.rif'] = 'debe ser un RIF o una cédula'
  }
  return campos
}

function prepararDespacho(tipo) {
  return (store, datos, at = new Date()) => {
    if (datos?.borradorId !== undefined) return prepararDesdeBorrador(store, tipo, datos, at)
    if (datos?.facturaId === undefined) {
      prepararDespachoSuelto(tipo, datos)
      return { emisorRif: datos.emisorRif, resumen: resumenDespachoSuelto(tipo, datos) }
    }
    const campos = exigirCampos(datos, ['facturaId', 'emisorRif'])
    Object.assign(campos, datosDespachoInvalidos(tipo, datos))
    siHayCampos(campos)
    const nombre = TIPOS[tipo].toLowerCase()
    const fac = store.docs.get(datos.facturaId)
    if (!fac) throw noEncontrado('La factura no existe.')
    if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', `La ${nombre} solo se emite sobre una factura.`)
    exigirEmisor(datos, fac)
    if (fac.estado === 'ANULADO') throw regla('FACTURA_ANULADA', `La factura ${fac.numero} está anulada: no admite una ${nombre}.`)
    const previa = [...store.docs.values()].find((d) => d.tipo === tipo && d.referencia?.id === fac.id && d.estado !== 'ANULADO')
    if (previa) throw regla('DESPACHO_YA_EMITIDO', `La factura ${fac.numero} ya tiene su ${nombre} (Nº ${previa.numero}).`)
    return { emisorRif: fac.emisor.rif, resumen: resumenDe(tipo, fac, 0, fac.numero), fac }
  }
}

const textoLimpio = (v) => (vacio(v) ? null : String(v).trim())

/**
 * Los datos editables tal como los guarda el documento (los nombres de los nodos del XML del modelo). En el flujo nuevo
 * (`calculado`) el peso total es el calculado y `entrega.motivo` / `traslado.motivo` llevan el texto del motivo del
 * catálogo, para que lo sigan leyendo los clientes de antes.
 */
function datosDespacho(tipo, datos, calculado = null) {
  const carga = datos.carga ?? {}
  const peso = calculado ? calculado.pesoTotalKg : r2(Number(carga.pesoTotalKg))
  const cargaLimpia = { pesoTotalKg: peso, tipoProducto: textoLimpio(carga.tipoProducto), descripcionServicio: textoLimpio(carga.descripcionServicio) }
  const motivo = (texto) => (calculado ? calculado.motivoTexto : textoLimpio(texto))
  if (tipo === 'ORDEN_ENTREGA') return { entrega: { lugar: textoLimpio(datos.entrega.lugar), motivo: motivo(datos.entrega.motivo) }, carga: cargaLimpia }
  const { traslado, transporte: t } = datos
  return {
    traslado: { almacenOrigen: textoLimpio(traslado.almacenOrigen), almacenDestino: textoLimpio(traslado.almacenDestino), motivo: motivo(traslado.motivo) },
    transporte: {
      vehiculo: { tipo: textoLimpio(t.vehiculo.tipo), numeroTransporte: textoLimpio(t.vehiculo.numeroTransporte), placa: String(t.vehiculo.placa).toUpperCase().replace(/[\s-]/g, '') },
      conductor: { nombre: textoLimpio(t.conductor.nombre), tipoLicencia: t.conductor.tipoLicencia, identificacion: textoLimpio(t.conductor.identificacion).toUpperCase(), contacto: textoLimpio(t.conductor.contacto) },
      transportista: { rif: textoLimpio(t.transportista.rif).toUpperCase(), nombre: textoLimpio(t.transportista.nombre), direccion: textoLimpio(t.transportista.direccion) },
    },
    carga: cargaLimpia,
  }
}

/** Arma la orden o la guía sobre la factura: sus renglones con cantidad y descripción, sin precios ni totales. */
function armarDespacho(store, tipo, fac, datos, at) {
  const { formaPago, condicionPago, diasCredito } = fac
  const doc = armar(store, {
    tipo,
    base: { emisor: fac.emisor, receptor: fac.receptor, lugarEmision: fac.lugarEmision },
    items: fac.items.map(({ linea, descripcion, cantidad }) => ({ linea, descripcion, cantidad, precio: 0, alicuota: 'E' })),
    pago: { formaPago, condicionPago, diasCredito },
    at,
    extra: { referencia: refDe(fac), ...datosDespacho(tipo, datos) },
  })
  doc.items = doc.items.map(({ linea, descripcion, cantidad }) => ({ linea, descripcion, cantidad, precio: 0, alicuota: 'E', alicuotaEtiqueta: 'Sin precio', monto: 0 }))
  return doc
}

function ejecutarDespacho(tipo) {
  return (store, prep, datos, cert, at) => {
    if (prep.fac) return firmarYGuardar(store, armarDespacho(store, tipo, prep.fac, datos, at), cert, at, 'BIOMETRIA_APP')
    const b = prep.borrador
    const doc = firmarYGuardar(store, armarDespachoSuelto(store, tipo, b ? b.datos : datos, at, b ? { borradorId: b.id } : {}), cert, at, 'BIOMETRIA_APP')
    if (b) b.documentoId = doc.id
    return doc
  }
}

/**
 * POST /api/v1/facturas/{id}/ordenes-entrega | guias-despacho (anexo A del plan web; plan móvil M3, 06-dic-2026).
 * Cuerpo: los datos del despacho (`entrega`, o `traslado` + `transporte` + `carga`), `emisorRif` (lo pone el gateway) y
 * la firma: `pin` o `firmaDispositivo`. Supuesto del mock: la firma del teléfono no se verifica (el core la verificará
 * contra el texto de `dispatchSigningIntent` de la app); solo se exige que venga. Las reglas son las de `prepararDespacho`,
 * dentro de la idempotencia: repetir la misma `Idempotency-Key` devuelve el mismo documento y no choca con
 * `DESPACHO_YA_EMITIDO`.
 */
export function emitirDespacho(store, facturaId, tipo, sol, key, at = new Date()) {
  const fac = store.docs.get(facturaId)
  if (!fac) throw noEncontrado('La factura no existe.')
  const campos = { ...exigirCampos(sol, ['emisorRif']), ...datosDespachoInvalidos(tipo, sol) }
  const conPin = !vacio(sol?.pin)
  if (!conPin && vacio(sol?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  return conIdempotencia(store, fac.emisor.rif, key, () => {
    prepararDespacho(tipo)(store, { ...sol, facturaId })
    // Las reglas van antes que el PIN para no gastar intentos en un documento que se rechazaría igual.
    const cert = certificadoActivo(store, fac.emisor.rif, at)
    if (conPin) verificarPin(store, cert, sol.pin, at)
    return firmarYGuardar(store, armarDespacho(store, tipo, fac, sol, at), cert, at, conPin ? 'PIN' : 'DISPOSITIVO')
  })
}

// --- La orden y la guía sin factura (paso 2 del plan del 07-dic: notas/prompts/2026-12-07-despacho-primero-PLAN.md) ---
// Decisiones del usuario (07-dic):
//   P1 reemplaza el camino «sobre la factura». Ese camino (emitirDespacho, POST .../facturas/{id}/ordenes-entrega y su
//      semilla) sigue aquí solo hasta que la web y la app cambien de camino (pasos 3 y 5); después se quita.
//   P2 la factura que sale de una orden o una guía conserva su receptor, su descripción y su cantidad.
//   P3 uno a uno: una factura sale de un solo documento, y cada documento se factura una sola vez.
//   P4 la web guarda un borrador y el QR de la app lleva solo su id (seniat://app/despacho?b=<id>).
//   P6 la guía puede ser un traslado entre almacenes del emisor: el receptor es el emisor y no se factura.
// Número propio por tipo y control compartido con la factura, sin IVA ni libro de ventas, como el camino anterior.

const VIGENCIA_BORRADOR_MS = 24 * 3600e3

/** Lo estructural de los renglones (400). Las reglas de unidad, peso y precio van después, con la operación (422). */
function itemsDespachoInvalidos(items, campos) {
  if (!Array.isArray(items) || items.length === 0) { campos.items = 'no debe estar vacío'; return }
  items.forEach((it, i) => {
    if (vacio(it?.descripcion)) campos[`items[${i}].descripcion`] = 'no debe estar vacío'
    // Hasta 3 decimales: 2,5 kg o 0,125 t (plan 6.3).
    if (!positivoCon(it?.cantidad, 3)) campos[`items[${i}].cantidad`] = 'debe ser mayor que 0, con 3 decimales o menos'
    if (vacio(it?.unidad)) campos[`items[${i}].unidad`] = 'no debe estar vacío'
    if (!vacio(it?.pesoUnitarioKg) && !positivoCon(it.pesoUnitarioKg, 3)) campos[`items[${i}].pesoUnitarioKg`] = 'debe ser mayor que 0, con 3 decimales o menos'
    if (!vacio(it?.precioUnitario) && !positivoCon(it.precioUnitario, 2)) campos[`items[${i}].precioUnitario`] = 'debe ser mayor que 0, con 2 decimales o menos'
  })
}

/** Los campos de una orden o una guía sin factura: emisor, receptor (salvo el traslado interno), renglones y despacho. */
function despachoSueltoInvalido(tipo, sol) {
  const campos = exigirCampos(sol, ['emisorRif'])
  const emisor = sol?.emisor
  if (!emisor || typeof emisor !== 'object') campos.emisor = 'no debe ser nulo'
  else for (const k of ['nombre', 'domicilio']) if (vacio(emisor[k])) campos[`emisor.${k}`] = 'no debe estar vacío'
  // 10-dic: el traslado interno vale para la orden y la guía (D2). `trasladoInterno` es el contrato viejo.
  if (sol?.trasladoInterno !== undefined && sol?.trasladoInterno !== null && typeof sol.trasladoInterno !== 'boolean') campos.trasladoInterno = 'debe ser true o false'
  if (sol?.trasladoInterno !== true) {
    if (!sol?.receptor || typeof sol.receptor !== 'object') campos.receptor = 'no debe ser nulo'
    else for (const k of ['rif', 'nombre']) if (vacio(sol.receptor[k])) campos[`receptor.${k}`] = 'no debe estar vacío'
  }
  if (!vacio(sol?.tipoOperacion) && !['VENTA', 'TRASLADO_INTERNO'].includes(sol.tipoOperacion)) campos.tipoOperacion = 'debe ser VENTA o TRASLADO_INTERNO'
  itemsDespachoInvalidos(sol?.items, campos)
  return { ...campos, ...datosDespachoInvalidos(tipo, sol, { nuevo: true }) }
}

/** Valida todo (400 y luego 422) y devuelve la operación deducida y el motivo del catálogo. */
function prepararDespachoSuelto(tipo, sol) {
  siHayCampos(despachoSueltoInvalido(tipo, sol))
  validarRif(sol.emisorRif)
  if (sol.trasladoInterno !== true) validarRif(sol.receptor.rif)
  const op = operacionDespacho(sol)
  reglasRenglonesDespacho(sol.items, op)
  return { op, motivo: motivoDespacho(sol.motivo, op) }
}

/**
 * Los renglones como los guarda el documento: unidad del catálogo, peso por unidad (solo si la unidad no es de peso),
 * peso del renglón y, en la venta, el precio (sin IVA: P4). En el traslado interno el precio no se guarda aunque venga.
 */
function itemsDespacho(items, op) {
  return items.map((it, i) => {
    const unidad = String(it.unidad).trim().toUpperCase()
    const u = UNIDADES[unidad]
    const cantidad = Number(it.cantidad)
    const pesoUnitarioKg = u.clase === 'PESO' ? null : r3(Number(it.pesoUnitarioKg))
    const precio = op === 'VENTA' ? r2(Number(it.precioUnitario)) : 0
    return {
      linea: i + 1, descripcion: String(it.descripcion).trim(), cantidad, unidad, unidadEtiqueta: u.etiqueta,
      pesoUnitarioKg, pesoKg: pesoRenglonKg({ cantidad, unidad, pesoUnitarioKg }), precio,
    }
  })
}

const resumenDespachoSuelto = (tipo, sol) => {
  const op = tipoOperacionDe(sol)
  const receptor = op === 'TRASLADO_INTERNO' ? { ...sol.emisor, rif: sol.emisorRif } : sol.receptor
  const total = op === 'VENTA' ? r2(sol.items.reduce((s, it) => s + r2(Number(it.cantidad) * Number(it.precioUnitario)), 0)) : 0
  return resumenDe(tipo, { receptor: { nombre: String(receptor.nombre).trim(), rif: String(receptor.rif).trim().toUpperCase() } }, total)
}

/**
 * Arma la orden o la guía sin factura. Venta: con precio, total por renglón y total general, sin IVA (P4). Traslado
 * interno: sin precios. El peso total y la operación los calcula el servidor; sin pago.
 */
function armarDespachoSuelto(store, tipo, sol, at, extra = {}) {
  const { op, motivo } = prepararDespachoSuelto(tipo, sol)
  const emisor = parte({ ...sol.emisor, rif: sol.emisorRif }, null)
  const interno = op === 'TRASLADO_INTERNO'
  const receptor = interno ? { ...emisor } : parte(sol.receptor, sol.receptor.especial ?? false)
  const items = itemsDespacho(sol.items, op)
  const calculado = { pesoTotalKg: r3(items.reduce((s, it) => s + it.pesoKg, 0)), motivoTexto: textoMotivo(motivo) }
  const doc = armar(store, {
    tipo,
    base: { emisor, receptor, lugarEmision: sol.lugarEmision },
    items: items.map((it) => ({ ...it, alicuota: 'E' })),
    pago: { formaPago: null, condicionPago: null, diasCredito: null },
    at,
    extra: {
      ...datosDespacho(tipo, sol, calculado),
      tipoOperacion: op,
      motivo,
      // Se conserva para los clientes de antes; desde el 10-dic vale también para la orden.
      trasladoInterno: interno,
      // Se llena al facturar: { id, numero, fechaEmision } de la factura.
      facturadaEn: null,
      borradorId: null,
      ...extra,
    },
  })
  doc.items = items.map((it) => ({
    ...it, alicuota: 'E', alicuotaEtiqueta: interno ? 'Sin precio' : 'Sin IVA', monto: interno ? 0 : r2(it.cantidad * it.precio),
  }))
  return doc
}

/**
 * POST /api/v1/ordenes-entrega | guias-despacho (gateway: POST /api/invoicing/delivery-orders | dispatch-guides).
 * Cuerpo (contrato del 10-dic, plan 10.3): `emisorRif` (lo pone el gateway), `emisor` (nombre y domicilio, como en la
 * proforma), `receptor` (el mismo emisor si es un traslado interno; `trasladoInterno: true` también vale), `items`
 * ({descripcion, cantidad, unidad, pesoUnitarioKg?, precioUnitario?}), `motivo` ({codigo, detalle}), los datos del
 * despacho (`entrega`, o `traslado` + `transporte`), `carga` ({tipoProducto, descripcionServicio}: el peso lo calcula el
 * servidor), `lugarEmision` y la firma: `pin` o `firmaDispositivo`. Con la misma `Idempotency-Key`, el mismo documento.
 */
export function emitirDespachoSuelto(store, tipo, sol, key, at = new Date()) {
  const conPin = !vacio(sol?.pin)
  const campos = despachoSueltoInvalido(tipo, sol)
  if (!conPin && vacio(sol?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  return conIdempotencia(store, sol.emisorRif, key, () => {
    prepararDespachoSuelto(tipo, sol)
    // Las reglas van antes que el PIN para no gastar intentos en un documento que se rechazaría igual.
    const cert = certificadoActivo(store, sol.emisorRif, at)
    if (conPin) verificarPin(store, cert, sol.pin, at)
    return firmarYGuardar(store, armarDespachoSuelto(store, tipo, sol, at), cert, at, conPin ? 'PIN' : 'DISPOSITIVO')
  })
}

// --- Borradores (P4): la web los guarda y el QR de la app lleva solo su id ---

/**
 * POST /api/v1/borradores-despacho (gateway: POST /api/invoicing/dispatch-drafts). Cuerpo: `tipo` (ORDEN_ENTREGA o
 * GUIA_DESPACHO) y lo mismo que la emisión, sin la firma. Se valida entero al guardarlo, para que la app no descargue
 * un documento que el servidor rechazaría. Vence a las 24 horas (supuesto).
 */
export function crearBorradorDespacho(store, sol, at = new Date()) {
  if (!TIPOS_DESPACHO.includes(sol?.tipo)) siHayCampos({ ...despachoSueltoInvalido('ORDEN_ENTREGA', sol ?? {}), tipo: 'debe ser ORDEN_ENTREGA o GUIA_DESPACHO' })
  prepararDespachoSuelto(sol.tipo, sol)
  certificadoActivo(store, sol.emisorRif, at)
  const { pin, firmaDispositivo, ...datos } = sol
  const b = {
    id: randomUUID(), tipo: sol.tipo, emisorRif: rifKey(sol.emisorRif), datos,
    creadoEl: caracasIso(at), venceEl: caracasIso(new Date(at.getTime() + VIGENCIA_BORRADOR_MS)), documentoId: null,
  }
  store.borradores.set(b.id, b)
  return b
}

/** El borrador con su estado: PENDIENTE, EMITIDO (con el documento) o VENCIDO. Es lo que la web consulta mientras espera. */
export function vistaBorrador(store, b, at = new Date()) {
  const doc = b.documentoId ? store.docs.get(b.documentoId) : null
  const estado = doc ? 'EMITIDO' : new Date(b.venceEl) < at ? 'VENCIDO' : 'PENDIENTE'
  const documento = doc ? { id: doc.id, tipo: doc.tipo, numero: doc.numero, numeroControl: doc.numeroControl } : null
  return { ...b.datos, id: b.id, tipo: b.tipo, estado, creadoEl: b.creadoEl, venceEl: b.venceEl, documento }
}

/** El borrador, solo para su emisor: uno de otro contribuyente es indistinguible de uno que no existe. */
export function borradorDespacho(store, id, emisorRif) {
  const b = store.borradores.get(id)
  if (!b || (!vacio(emisorRif) && rifKey(emisorRif) !== b.emisorRif)) throw noEncontrado('El borrador no existe.')
  return b
}

function borradorPendiente(b, tipo, at) {
  if (tipo && b.tipo !== tipo) throw regla('BORRADOR_OTRO_TIPO', `El borrador es de una ${TIPOS[b.tipo].toLowerCase()}.`)
  if (new Date(b.venceEl) < at) throw regla('BORRADOR_VENCIDO', 'El borrador venció: vuelve a armar el documento.')
  prepararDespachoSuelto(b.tipo, b.datos)
}

/**
 * POST /api/v1/borradores-despacho/{id}/emision (gateway: POST /api/invoicing/dispatch-drafts/{id}/issuance). Cuerpo:
 * `emisorRif` y la firma (`pin` o `firmaDispositivo`). Un borrador da un solo documento: si ya se emitió, devuelve el
 * mismo (200), así que un QR leído dos veces no duplica nada.
 */
export function emitirBorradorDespacho(store, b, sol, at = new Date()) {
  if (b.documentoId) return { doc: store.docs.get(b.documentoId), nuevo: false }
  const conPin = !vacio(sol?.pin)
  if (!conPin && vacio(sol?.firmaDispositivo)) siHayCampos({ firma: 'debe venir pin o firmaDispositivo' })
  borradorPendiente(b, null, at)
  const cert = certificadoActivo(store, b.emisorRif, at)
  if (conPin) verificarPin(store, cert, sol.pin, at)
  const doc = firmarYGuardar(store, armarDespachoSuelto(store, b.tipo, b.datos, at, { borradorId: b.id }), cert, at, conPin ? 'PIN' : 'DISPOSITIVO')
  b.documentoId = doc.id
  return { doc, nuevo: true }
}

/** /firmas con `borradorId`: el botón DEMO de la web confirma el borrador como si lo firmara la app. */
function prepararDesdeBorrador(store, tipo, datos, at) {
  siHayCampos(exigirCampos(datos, ['borradorId', 'emisorRif']))
  const b = borradorDespacho(store, datos.borradorId, datos.emisorRif)
  if (b.documentoId) throw regla('BORRADOR_YA_EMITIDO', 'Este borrador ya se emitió.')
  borradorPendiente(b, tipo, at)
  return { emisorRif: b.datos.emisorRif, resumen: resumenDespachoSuelto(tipo, b.datos), borrador: b }
}

// --- La factura que sale de una orden o una guía (P2 y P3) ---

const conMayuscula = (t) => t.charAt(0).toUpperCase() + t.slice(1)

/**
 * El origen tal como lo lleva la factura (o la proforma): el gemelo de la «factura afectada» de las notas (plan 6.5).
 * `total` solo en la venta con precio; `motivo` es {codigo, etiqueta, detalle} o, en los documentos de antes del 10-dic,
 * {codigo: null, etiqueta: <el texto de entonces>, detalle: null}.
 */
function origenDe(d) {
  const motivoViejo = d.entrega?.motivo ?? d.traslado?.motivo ?? null
  return {
    tipo: d.tipo, id: d.id, numero: d.numero, numeroControl: d.numeroControl, fechaEmision: d.fechaEmision,
    total: d.tipoOperacion === 'VENTA' ? d.totales.total : null,
    motivo: d.motivo ? { ...d.motivo } : motivoViejo ? { codigo: null, etiqueta: motivoViejo, detalle: null } : null,
  }
}

/** El período de imposición (mes y año, hora de Caracas) de una fecha ISO o de un instante. */
const mesFiscalDe = (fecha) => (typeof fecha === 'string' ? fecha : caracasIso(fecha)).slice(0, 7)

/**
 * Comprueba `origen` ({ id }) de una proforma o una factura: una orden o una guía del mismo emisor, sin anular, que no
 * sea un traslado interno ni esté facturada, con el mismo receptor y los mismos renglones (descripción, cantidad y, si
 * la factura la manda, unidad; en el mismo orden). El precio no se compara (P3 sin confirmar). Con `facturaEl` (al
 * emitir la factura, no al guardar la proforma) exige el mismo período de imposición (00093 art. 14; H-10).
 * Devuelve el origen completo (`origenDe`) o null si no hay origen.
 */
function origenValido(store, sol, emisorRif, facturaEl = null) {
  const o = sol?.origen
  if (o === undefined || o === null) return null
  if (typeof o !== 'object' || vacio(o.id)) siHayCampos({ 'origen.id': 'no debe estar vacío' })
  const d = store.docs.get(o.id)
  if (!d || !esDespacho(d) || rifKey(d.emisor.rif) !== rifKey(emisorRif)) {
    throw regla('ORIGEN_INVALIDO', 'El documento de origen no existe o no es una orden de entrega ni una guía de despacho del emisor.')
  }
  const nombre = `la ${TIPOS[d.tipo].toLowerCase()} Nº ${d.numero}`
  if (d.estado === 'ANULADO') throw regla('ORIGEN_ANULADO', `${conMayuscula(nombre)} está anulada.`)
  if (d.trasladoInterno) throw regla('ORIGEN_TRASLADO_INTERNO', `${conMayuscula(nombre)} es un traslado entre almacenes del emisor: no se factura.`)
  // Las del camino anterior ya nacieron de una factura.
  const facturada = d.facturadaEn ?? (d.referencia ? { numero: d.referencia.numero } : null)
  if (facturada) throw regla('ORIGEN_YA_FACTURADO', `${conMayuscula(nombre)} ya se facturó en la Nº ${facturada.numero}.`)
  if (rifKey(sol.receptor?.rif) !== rifKey(d.receptor.rif)) throw regla('ORIGEN_NO_COINCIDE', `El receptor de la factura no es el de ${nombre}.`)
  const items = Array.isArray(sol.items) ? sol.items : []
  const iguales = items.length === d.items.length
    && items.every((it, i) => String(it.descripcion).trim() === d.items[i].descripcion && Number(it.cantidad) === d.items[i].cantidad
      && (vacio(it.unidad) || vacio(d.items[i].unidad) || String(it.unidad).trim().toUpperCase() === String(d.items[i].unidad).toUpperCase()))
  if (!iguales) {
    throw regla('ORIGEN_NO_COINCIDE', `Los renglones de la factura deben ser los de ${nombre}: la misma descripción, la misma cantidad y la misma unidad, en el mismo orden.`)
  }
  if (facturaEl && mesFiscalDe(facturaEl) !== mesFiscalDe(d.fechaEmision)) {
    const [anio, mes] = mesFiscalDe(d.fechaEmision).split('-')
    throw regla('ORIGEN_FUERA_DE_PERIODO', `${conMayuscula(nombre)} es de ${mes}-${anio}: su factura tenía que emitirse en ese mismo mes (Providencia 00093, art. 14).`)
  }
  return origenDe(d)
}

/** Antes de convertir: la orden o la guía pudo facturarse o anularse mientras la proforma esperaba, o cambió el mes. */
function origenDeProforma(store, pf, at) {
  store.antesDeFacturar?.(pf)
  if (pf.origen) origenValido(store, { origen: pf.origen, receptor: pf.receptor, items: pf.items }, pf.emisor.rif, at)
}

function marcarFacturada(store, factura) {
  store.alFacturar?.(factura)
  if (!factura.origen) return
  const d = store.docs.get(factura.origen.id)
  d.facturadaEn = { id: factura.id, numero: factura.numero, fechaEmision: factura.fechaEmision }
}

const OPERACIONES_FIRMA = {
  // Emisión directa, sin proforma (la del diseño; v2 la quitó).
  EMITIR_FACTURA: {
    preparar(store, datos, at = new Date()) {
      validarSolicitud(datos)
      validarRif(datos.emisor.rif)
      validarRif(datos.receptor.rif)
      validarPago(datos)
      const totales = calcularTotales(limpiarItems(datos.items), Boolean(datos.preciosIncluyenIva), datos.formaPago === 'DIVISAS',
        datos.formaPago === 'MIXTO' ? r2(Number(datos.montoDivisas) * Number(datos.tasaBcv)) : null, limpiarPromociones(datos.promociones))
      const receptor = { nombre: String(datos.receptor.nombre).trim(), rif: String(datos.receptor.rif).trim().toUpperCase() }
      const origen = origenValido(store, datos, datos.emisor.rif, at)
      return { emisorRif: datos.emisor.rif, resumen: resumenDe('FACTURA', { receptor }, totales.totalPagar), origen }
    },
    ejecutar(store, prep, sol, cert, at) {
      const base = {
        emisor: parte(sol.emisor, null),
        receptor: parte(sol.receptor, sol.receptor.especial ?? false),
        lugarEmision: sol.lugarEmision,
        preciosIncluyenIva: sol.preciosIncluyenIva,
        tasaBcv: sol.tasaBcv,
        promociones: sol.promociones,
      }
      const factura = armar(store, { tipo: 'FACTURA', base, items: limpiarItems(sol.items), pago: validarPago(sol), at, extra: { origen: prep.origen ?? null } })
      firmarYGuardar(store, factura, cert, at, 'BIOMETRIA_APP')
      marcarFacturada(store, factura)
      return factura
    },
  },
  EMITIR_NOTA_CREDITO: { preparar: prepararNota('NOTA_CREDITO'), ejecutar: ejecutarNota('NOTA_CREDITO') },
  EMITIR_NOTA_DEBITO: { preparar: prepararNota('NOTA_DEBITO'), ejecutar: ejecutarNota('NOTA_DEBITO') },
  ANULAR_FACTURA: { preparar: prepararAnulacion, ejecutar: ejecutarAnulacion },
  ENVIAR_PROFORMA: { preparar: prepararEnvio, ejecutar: ejecutarEnvio },
  CONVERTIR_PROFORMA: { preparar: prepararConversion, ejecutar: ejecutarConversion },
  EMITIR_ORDEN_ENTREGA: { preparar: prepararDespacho('ORDEN_ENTREGA'), ejecutar: ejecutarDespacho('ORDEN_ENTREGA') },
  EMITIR_GUIA_DESPACHO: { preparar: prepararDespacho('GUIA_DESPACHO'), ejecutar: ejecutarDespacho('GUIA_DESPACHO') },
  // Factura de papel registrada con la foto del talonario (A1, 16-nov): ver «Contingencia» más abajo.
  REGISTRAR_CONTINGENCIA: { preparar: prepararContingencia, ejecutar: ejecutarContingencia },
}

function iniciarFirma(store, sol, at = new Date(), claims = null) {
  const op = OPERACIONES_FIRMA[sol?.operacion]
  if (!op) throw regla('OPERACION_NO_SOPORTADA', `Operaciones que se firman con la app: ${Object.keys(OPERACIONES_FIRMA).join(', ')}.`)
  const datos = sol.solicitud
  if (sol.operacion !== 'EMITIR_FACTURA' && (!datos || typeof datos !== 'object')) siHayCampos({ solicitud: 'no debe ser nulo' })
  // Primero el acceso, con el RIF del cuerpo: quien no tiene permiso recibe 403 y no averigua qué existe.
  exigirPermiso(store, claims, rifDeFirma(sol.operacion, datos), PERMISO_DE_OPERACION[sol.operacion])
  const { emisorRif, resumen } = op.preparar(store, datos, at)
  exigirPermiso(store, claims, emisorRif, PERMISO_DE_OPERACION[sol.operacion])
  const cert = certificadoActivo(store, emisorRif, at)
  exigirRegistroBiometrico(store, emisorRif)
  const id = randomUUID()
  const f = {
    id, operacion: sol.operacion, estado: 'PENDIENTE', codigoQr: `${QR_APP}/firma?id=${id}`,
    creadaEl: caracasIso(at), venceEl: caracasIso(new Date(at.getTime() + VIGENCIA_FIRMA_MS)),
    resumen,
    certificado: { serie: cert.serie, titular: cert.titular },
    documentoId: null, datos,
    autorizado: personaFirmante(store, claims, emisorRif),
    emisorRif,
    iniciadaPor: claims?.userRif ? { rif: actorDe(claims).rif, documento: actorDe(claims).documento } : null,
  }
  store.firmas.set(id, f)
  return f
}

function firmaPorId(store, id, at = new Date()) {
  const f = store.firmas.get(id)
  if (!f) throw noEncontrado('La solicitud de firma no existe.')
  return firmaVencida(f, at)
}

function confirmarFirma(store, id, at = new Date(), claims = null) {
  const f = firmaPorId(store, id, at)
  if (f.estado !== 'PENDIENTE') throw regla('FIRMA_NO_PENDIENTE', `La solicitud de firma está ${f.estado.toLowerCase()}.`)
  const op = OPERACIONES_FIRMA[f.operacion]
  const prep = op.preparar(store, f.datos, at)
  // El permiso pudo retirarse mientras el QR esperaba.
  exigirPermiso(store, claims, prep.emisorRif, PERMISO_DE_OPERACION[f.operacion])
  const cert = certificadoActivo(store, prep.emisorRif, at)
  exigirRegistroBiometrico(store, prep.emisorRif)
  // ANULAR_FACTURA devuelve la factura anulada (su `anulacion` lleva la NC); el resto, el documento nuevo o firmado.
  const doc = op.ejecutar(store, prep, f.datos, cert, at)
  marcarFirmante(store, f, doc)
  f.estado = 'CONFIRMADA'
  f.documentoId = doc.id
  return f
}

// --- Firma con PIN (9-nov): el certificado pedido por el portal (flujo Apacuana) tiene la llave en el HSM y se
// firma con el PIN, como en el contrato v2. Misma firma abierta con POST /firmas (resumen para el modal) y, en vez
// de la app, POST /firmas/{id}/confirmacion-pin {pin}: el PIN se comprueba con la regla de v2 (intentos y bloqueo,
// antes de ejecutar: un PIN mal no consume número) y se ejecuta igual que con la app, con `metodo: PIN`.
function confirmarFirmaConPin(store, id, body, at = new Date(), claims = null) {
  if (vacio(body?.pin)) siHayCampos({ pin: 'no debe estar vacío' })
  const f = firmaPorId(store, id, at)
  if (f.estado !== 'PENDIENTE') throw regla('FIRMA_NO_PENDIENTE', `La solicitud de firma está ${f.estado.toLowerCase()}.`)
  const prep = OPERACIONES_FIRMA[f.operacion].preparar(store, f.datos, at)
  exigirPermiso(store, claims, prep.emisorRif, PERMISO_DE_OPERACION[f.operacion])
  verificarPin(store, certificadoActivo(store, prep.emisorRif, at), String(body.pin), at)
  confirmarFirma(store, id, at, claims)
  const doc = store.docs.get(f.documentoId) ?? almacenRetenciones(store).lotes.get(f.documentoId)
  const conPin = (firma) => firma && Object.assign(firma, { metodo: 'PIN' })
  if (doc?.comprobanteIds) doc.comprobanteIds.forEach((cid) => conPin(almacenRetenciones(store).comprobantes.get(cid)?.firma))
  else if (doc) {
    conPin(doc.firma)
    if (doc.anulacion?.notaCreditoId) conPin(store.docs.get(doc.anulacion.notaCreditoId)?.firma)
  }
  f.metodo = 'PIN'
  return f
}

// --- Edición mínima de una proforma guardada sin enviar (botón «Editar», pantalla 30) ---
// PUT /api/v1/proformas/{id} con el mismo cuerpo que POST /api/v1/proformas. Conserva id y número;
// la fecha y la vigencia se recalculan desde la edición (supuesto). Una proforma firmada (enviada)
// o convertida ya no se edita.
export function editarProforma(store, id, sol, at = new Date()) {
  const pf = store.docs.get(id)
  if (!pf) throw noEncontrado('La proforma no existe.')
  if (pf.tipo !== 'PROFORMA') throw regla('NO_ES_PROFORMA', 'Solo se edita una proforma.')
  validarSolicitud(sol)
  validarRif(sol.emisor.rif)
  validarRif(sol.receptor.rif)
  if (rifKey(sol.emisor.rif) !== rifKey(pf.emisor.rif)) throw regla('EMISOR_DISTINTO', 'Solo el emisor de la proforma puede editarla.')
  if (pf.estado === 'PROFORMA_CONVERTIDA') throw regla('PROFORMA_YA_CONVERTIDA', 'Esta proforma ya se convirtió en factura.')
  if (pf.firma) throw regla('PROFORMA_YA_ENVIADA', 'La proforma ya se firmó y se envió al cliente: no se puede editar.')
  const pago = validarPago(sol)
  // La proforma que sale de una orden o una guía no cambia de origen: sus renglones tienen que seguir coincidiendo.
  const origen = pf.origen ? origenValido(store, { ...sol, origen: pf.origen }, pf.emisor.rif) : null
  certificadoActivo(store, sol.emisor.rif, at)
  const base = {
    emisor: parte(sol.emisor, null),
    receptor: parte(sol.receptor, sol.receptor.especial ?? false),
    lugarEmision: sol.lugarEmision,
    preciosIncluyenIva: sol.preciosIncluyenIva,
    tasaBcv: sol.tasaBcv,
    vigenciaDias: sol.vigenciaDias,
    promociones: sol.promociones,
  }
  const nueva = armar(store, { tipo: 'PROFORMA', base, items: limpiarItems(sol.items), pago, at, extra: { origen } })
  // `armar` tomó un número nuevo de la serie PF-: se devuelve (es el último) y la proforma conserva el suyo.
  const clave = `${rifKey(pf.emisor.rif)}|PROFORMA`
  store.seq.set(clave, store.seq.get(clave) - 1)
  Object.assign(nueva, { id: pf.id, numero: pf.numero })
  return guardarProforma(store, nueva)
}

function cancelarFirma(store, id, at = new Date(), claims = null) {
  const f = firmaPorId(store, id, at)
  exigirCancelar(store, f, claims)
  if (f.estado === 'PENDIENTE') f.estado = 'CANCELADA'
  return f
}

// --- Primer ingreso: registro con identificación biométrica en la app (grupo 1, pantallas 01–05) ---
// Antes de facturar, la persona verifica sus datos (los del directorio, traídos con la cédula) y se
// identifica con biometría en la app SENIAT. Esa identificación es la que después confirma las firmas
// (pantalla 02: «Con ella confirmarás tus firmas») y la que reutiliza la app al crear la clave del
// certificado (pantalla 08): sin registro COMPLETADO no se firma con la app ni se envía la solicitud
// del certificado (REGISTRO_BIOMETRICO_PENDIENTE). Supuestos del prototipo:
//   - El estado vive por RIF; un RIF sin registro está PENDIENTE. La semilla deja registradas a Mariana
//     y a Manufacturas Aragua para no romper los recorridos de los otros grupos.
//   - Cédula, nombres, apellidos y nacimiento son los del perfil del mock (server.mjs); correo y domicilio
//     fiscal, los del directorio, que son los que salen en las facturas.
//   - Cada POST .../biometria abre un QR nuevo (lo usa «Volver» tras «sin la app»); una ya completada se conserva.
//   - La persona jurídica no trae cédula ni nacimiento (el Figma solo dibuja a la persona natural).
const DATOS_PERSONALES = {
  V123456789: { nombres: 'MARIANA ALEJANDRA', apellidos: 'SALAS ROJAS', cedula: 'V-12345678', fechaNacimiento: '1990-03-21' },
  V102345670: { nombres: 'CARLOS ENRIQUE', apellidos: 'DÍAZ RODRÍGUEZ', cedula: 'V-10234567', fechaNacimiento: '1978-06-02' },
}

/** Ficha del padrón para el registro en Apacuana (CamposRegistro del core). Solo personas naturales del directorio. */
export function datosPadron(rif) {
  const c = buscarContribuyente(rif)
  const p = DATOS_PERSONALES[rifKey(c.rif)]
  const [nombre, ...resto] = c.nombre.split(' ')
  return {
    rif: rifKey(c.rif),
    juridica: /^[JGC]/.test(rifKey(c.rif)),
    nombres: p?.nombres ?? nombre,
    apellidos: p?.apellidos ?? resto.join(' '),
    cedula: p?.cedula ?? c.rif.replace(/-\d$/, ''),
    fechaNacimiento: p?.fechaNacimiento ?? null,
    correo: c.correo,
    telefono: c.telefono,
    domicilio: c.domicilio,
  }
}

// --- Expediente del contribuyente (core 895e66f, V5__expediente_archivo) ---
// El archivo va a disco (EXPEDIENTE_DIR, por defecto ./.expediente) y en memoria solo queda la fila de
// fe_expediente_archivo: metadatos, SHA-256 y la clave opaca. Una cédula vigente por RIF.
const EXPEDIENTE_DIR = process.env.EXPEDIENTE_DIR
  || join(dirname(fileURLToPath(import.meta.url)), '.expediente')
const FIRMAS = [
  ['application/pdf', [0x25, 0x50, 0x44, 0x46, 0x2d]],
  ['image/png', [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]],
  ['image/jpeg', [0xff, 0xd8, 0xff]],
]
/** FormatoDocumento.detectar: el tipo sale de los primeros bytes, no del nombre ni del tipo declarado. */
export function formatoDocumento(bytes) {
  return FIRMAS.find(([, f]) => bytes.length >= f.length && f.every((b, i) => bytes[i] === b))?.[0] ?? null
}

function guardarCedula(store, rif, archivo) {
  store.expediente ??= new Map()
  const previa = store.expediente.get(rifKey(rif))
  const uuid = randomUUID()
  const clave = `documentos/${uuid.slice(0, 2)}/${uuid.slice(2, 4)}/${uuid}`
  try {
    mkdirSync(join(EXPEDIENTE_DIR, dirname(clave)), { recursive: true })
    writeFileSync(join(EXPEDIENTE_DIR, clave), archivo.datos)
  } catch (e) {
    throw new ReglaNegocio(503, 'EXPEDIENTE_NO_DISPONIBLE', 'No se pudo guardar o leer el documento. Intente de nuevo más tarde.')
  }
  if (previa) rmSync(join(EXPEDIENTE_DIR, previa.claveAlmacen), { force: true })
  const ahora = new Date().toISOString()
  store.expediente.set(rifKey(rif), {
    id: previa?.id ?? randomUUID(), rif: rifKey(rif), tipo: 'CEDULA', nombreArchivo: archivo.nombre,
    tipoContenido: formatoDocumento(archivo.datos), tamanoBytes: archivo.datos.length,
    sha256: createHash('sha256').update(archivo.datos).digest('hex'), claveAlmacen: clave, backendAlmacen: 'FS',
    creadoEn: previa?.creadoEn ?? ahora, modificadoEn: previa ? ahora : null,
  })
}

/** La cédula vigente del RIF con su contenido (para reenviarla a Apacuana), o null. */
export function cedulaDeExpediente(store, rif) {
  const m = store.expediente?.get(rifKey(rif))
  if (!m) return null
  try {
    return { nombre: m.nombreArchivo, tipo: m.tipoContenido, datos: readFileSync(join(EXPEDIENTE_DIR, m.claveAlmacen)) }
  } catch {
    throw new ReglaNegocio(503, 'EXPEDIENTE_NO_DISPONIBLE', 'No se pudo guardar o leer el documento. Intente de nuevo más tarde.')
  }
}

/** Borra los archivos del expediente: el store vive en memoria y al reiniciar no quedan filas que los apunten. */
export function limpiarExpediente() {
  rmSync(EXPEDIENTE_DIR, { recursive: true, force: true })
}

/** Certificado en trámite por RIF (lo usa el cliente de Apacuana de server.mjs para anotar la referencia). */
export function certificadoDe(store, rif) {
  return store.certs.get(rifKey(rif)) ?? null
}

/** Deshace un alta que Apacuana no aceptó: el core no guarda el trámite si el registro falla. */
export function deshacerAlta(store, rif) {
  store.certs.delete(rifKey(rif))
}

function registroDe(store, rif) {
  const c = buscarContribuyente(rif)
  store.primerIngreso ??= new Map()
  let r = store.primerIngreso.get(rifKey(c.rif))
  if (!r) {
    r = { rif: c.rif, estado: 'PENDIENTE', datosConfirmadosEl: null, biometria: null, completadoEl: null }
    store.primerIngreso.set(rifKey(c.rif), r)
  }
  return { r, c }
}

function vistaRegistro({ r, c }) {
  const juridica = c.rif.startsWith('J') || c.rif.startsWith('G')
  const p = DATOS_PERSONALES[rifKey(c.rif)]
  return {
    rif: r.rif,
    estado: r.estado,
    datos: {
      tipoPersona: juridica ? 'JURIDICA' : 'NATURAL',
      nombres: juridica ? null : (p?.nombres ?? c.nombre),
      razonSocial: juridica ? c.nombre : null,
      apellidos: juridica ? null : (p?.apellidos ?? null),
      cedula: juridica ? null : (p?.cedula ?? c.rif.replace(/-\d$/, '')),
      rif: c.rif,
      fechaNacimiento: juridica ? null : (p?.fechaNacimiento ?? null),
      correo: c.correo,
      domicilioFiscal: c.domicilio,
    },
    datosConfirmados: Boolean(r.datosConfirmadosEl),
    datosConfirmadosEl: r.datosConfirmadosEl,
    biometria: r.biometria ? { ...r.biometria } : null,
    completadoEl: r.completadoEl,
  }
}

function registroAbierto(store, rif) {
  const reg = registroDe(store, rif)
  if (reg.r.estado === 'COMPLETADO') throw regla('REGISTRO_YA_COMPLETADO', 'Tu registro ya está completo.')
  return reg
}

function confirmarDatosRegistro(store, rif, sol, at = new Date()) {
  const reg = registroAbierto(store, rif)
  if (sol?.confirmados !== true) throw regla('DATOS_NO_CONFIRMADOS', 'Confirma que tus datos y tu domicilio fiscal son correctos.')
  reg.r.datosConfirmadosEl ??= caracasIso(at)
  return reg
}

function solicitarBiometria(store, rif, at = new Date()) {
  const reg = registroAbierto(store, rif)
  if (!reg.r.datosConfirmadosEl) throw regla('DATOS_NO_CONFIRMADOS', 'Primero confirma tus datos y tu domicilio fiscal.')
  if (reg.r.biometria?.estado === 'COMPLETADA') return reg
  const id = randomUUID()
  reg.r.biometria = { id, estado: 'ESPERANDO_ESCANEO', codigoQr: `${QR_APP}/biometria?registro=${id}`, creadaEl: caracasIso(at), completadaEl: null }
  return reg
}

function biometriaEn(store, rif, estados) {
  const reg = registroAbierto(store, rif)
  const b = reg.r.biometria
  if (!b) throw regla('BIOMETRIA_NO_SOLICITADA', 'Primero muestra el código QR de la identificación biométrica.')
  if (!estados.includes(b.estado)) {
    throw regla('BIOMETRIA_ESTADO_INVALIDO', `La identificación biométrica está en ${b.estado}; se esperaba ${estados.join(' o ')}.`)
  }
  return reg
}

function simularEscaneoBiometria(store, rif, sol) {
  const reg = biometriaEn(store, rif, ['ESPERANDO_ESCANEO', 'SIN_APP'])
  reg.r.biometria.estado = sol?.appInstalada === false ? 'SIN_APP' : 'EN_APP'
  return reg
}

function simularInstalacionApp(store, rif) {
  const reg = biometriaEn(store, rif, ['SIN_APP'])
  reg.r.biometria.estado = 'EN_APP'
  return reg
}

function simularIdentificacion(store, rif, at = new Date()) {
  const reg = biometriaEn(store, rif, ['EN_APP'])
  Object.assign(reg.r.biometria, { estado: 'COMPLETADA', completadaEl: caracasIso(at) })
  return reg
}

function cerrarRegistro(store, rif, at = new Date()) {
  const reg = registroAbierto(store, rif)
  if (!reg.r.datosConfirmadosEl) throw regla('DATOS_NO_CONFIRMADOS', 'Primero confirma tus datos y tu domicilio fiscal.')
  if (reg.r.biometria?.estado !== 'COMPLETADA') throw regla('BIOMETRIA_PENDIENTE', 'Completa la identificación biométrica en la app SENIAT.')
  Object.assign(reg.r, { estado: 'COMPLETADO', completadoEl: caracasIso(at) })
  bitacora(store, 'PRIMER_INGRESO', 'OK', reg.r.rif, at)
  return reg
}

/** DEMO: deja el registro como recién llegado, para enseñar el flujo otra vez. */
function reiniciarRegistro(store, rif) {
  const reg = registroDe(store, rif)
  Object.assign(reg.r, { estado: 'PENDIENTE', datosConfirmadosEl: null, biometria: null, completadoEl: null })
  return reg
}

/** Marca el registro como hecho (semilla): datos confirmados y biometría completada a la hora `at`. */
function registrarSemilla(store, rif, at) {
  const reg = registroDe(store, rif)
  const iso = caracasIso(at)
  const id = `semilla-${rifKey(rif)}`
  Object.assign(reg.r, {
    estado: 'COMPLETADO', datosConfirmadosEl: iso, completadoEl: iso,
    biometria: { id, estado: 'COMPLETADA', codigoQr: `${QR_APP}/biometria?registro=${id}`, creadaEl: iso, completadaEl: iso },
  })
}

/** Las firmas con la app (y la clave del certificado) se confirman con la biometría del registro. */
function exigirRegistroBiometrico(store, rif) {
  const r = store.primerIngreso?.get(rifKey(rif))
  if (r?.estado !== 'COMPLETADO') {
    throw regla('REGISTRO_BIOMETRICO_PENDIENTE', `El contribuyente ${String(rif).trim().toUpperCase()} debe completar su registro con identificación biométrica en la app.`)
  }
}

function manejarPrimerIngreso(store, { method, path, body }) {
  let m
  if ((m = path.match(/^\/api\/v1\/__prototipo\/primer-ingreso\/([^/]+)\/reinicio$/))) {
    return method === 'POST' ? reiniciarRegistro(store, decodeURIComponent(m[1])) : null
  }
  if (!(m = path.match(/^\/api\/v1\/contribuyentes\/([^/]+)\/primer-ingreso(\/.*)?$/))) return null
  const rif = decodeURIComponent(m[1])
  const sub = m[2] ?? ''
  if (method === 'GET' && sub === '') return registroDe(store, rif)
  if (method !== 'POST') return null
  if (sub === '/datos') return confirmarDatosRegistro(store, rif, body)
  if (sub === '/biometria') return solicitarBiometria(store, rif)
  if (sub === '/biometria/simulacion-escaneo') return simularEscaneoBiometria(store, rif, body)
  if (sub === '/biometria/simulacion-instalacion') return simularInstalacionApp(store, rif)
  if (sub === '/biometria/simulacion-identificacion') return simularIdentificacion(store, rif)
  if (sub === '/cierre') return cerrarRegistro(store, rif)
  return null
}

function manejarPrototipo(store, { method, path, query, body, headers = {}, claims = null }) {
  let m
  const ok = (json, status = 200) => ({ status, json })
  const accesos = manejarAccesos(store, { method, path, body, headers, claims })
  if (accesos) return accesos
  exigirPermisoDeRuta(store, { method, path, query, body, claims })
  const registro = manejarPrimerIngreso(store, { method, path, body })
  if (registro) return ok(vistaRegistro(registro))
  const retenciones = manejarRetenciones(store, { method, path, query })
  if (retenciones) return ok(retenciones)
  const libros = manejarLibros(store, { method, path, query })
  if (libros) return libros
  const contingencias = manejarContingencias(store, { method, path, query, body })
  if (contingencias) return ok(contingencias)
  if (method === 'POST' && (m = path.match(/^\/api\/v1\/contribuyentes\/([^/]+)\/certificado\/revocacion$/))) return ok(revocarCertificado(store, decodeURIComponent(m[1])))
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/contribuyentes\/([^/]+)$/))) return ok(buscarContribuyente(decodeURIComponent(m[1])))
  // Contrato real (c99a973): alta con Apacuana y sincronización. Pasan por aquí para el permiso de la persona (JWT).
  if (method === 'POST' && path === '/api/v1/certificados/solicitudes') {
    const c = registrarAlta(store, body, new Date(), claims)
    return { status: 202, json: c, headers: { Location: `/api/v1/certificados/${rifKey(c.rif)}` } }
  }
  if (method === 'POST' && (m = path.match(/^\/api\/v1\/certificados\/([^/]+)\/(sincronizacion|simulacion-aprobacion|simulacion-rechazo)$/)) && m[1] !== 'solicitudes-app') {
    const rif = decodeURIComponent(m[1])
    if (m[2] === 'sincronizacion') return ok(sincronizarCertificado(store, rif))
    return ok(simularVeredicto(store, rif, m[2] === 'simulacion-aprobacion' ? 'APROBADO' : 'RECHAZADO'))
  }
  // Extensión: solicitud por QR para la app (Figma).
  if (method === 'POST' && path === '/api/v1/certificados/solicitudes-app') return ok(vistaSolicitud(solicitarCertificado(store, body)), 201)
  if ((m = path.match(/^\/api\/v1\/certificados\/solicitudes-app\/([\w-]+)(?:\/(confirmacion-app|simulacion-app|simulacion-aprobacion))?$/))) {
    if (method === 'GET' && !m[2]) {
      // La app muestra a nombre de quién es el certificado antes de crear la clave.
      const s = solicitudPorId(store, m[1])
      const titular = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(s.rif))?.nombre ?? null
      return ok({ ...vistaSolicitud(s), titular })
    }
    if (method === 'POST' && m[2] === 'confirmacion-app') return ok(vistaSolicitud(confirmarDesdeApp(store, m[1], body)))
    if (method === 'POST' && m[2] === 'simulacion-app') return ok(vistaSolicitud(simularApp(store, m[1])))
    if (method === 'POST' && m[2] === 'simulacion-aprobacion') return ok(simularAprobacion(store, m[1]))
  }
  if (method === 'PUT' && (m = path.match(/^\/api\/v1\/proformas\/([\w-]+)$/))) return ok(editarProforma(store, m[1], body))
  if (method === 'POST' && path === '/api/v1/firmas') return ok(vistaFirma(iniciarFirma(store, body, new Date(), claims)), 201)
  if ((m = path.match(/^\/api\/v1\/firmas\/([\w-]+)(?:\/(simulacion-confirmacion|confirmacion-pin))?$/))) {
    if (method === 'GET' && !m[2]) return ok(vistaFirma(firmaPorId(store, m[1])))
    if (method === 'DELETE' && !m[2]) return ok(vistaFirma(cancelarFirma(store, m[1], new Date(), claims)))
    if (method === 'POST' && m[2] === 'confirmacion-pin') return ok(vistaFirma(confirmarFirmaConPin(store, m[1], body, new Date(), claims)))
    if (method === 'POST' && m[2]) return ok(vistaFirma(confirmarFirma(store, m[1], new Date(), claims)))
  }
  return null
}

// --- Semilla del prototipo (grupo 6: facturas emitidas, recibidas y detalle) ---
// Volumen para que los KPIs y la paginación tengan vida. Se llama desde server.mjs después de
// `sembrar` (al arrancar y en POST /__mock/reset), nunca desde `sembrar`: así verificar.mjs y la
// colección de Teo ven la misma semilla de siempre. Todo es determinista (sin Math.random).
// Supuestos del prototipo:
//   - Las emitidas de Mariana van del 2-sep al 30-oct (su certificado nace el 1-sep). Cada tipo
//     tiene su serie (10-dic), así que las facturas siguen a las de `sembrar` y no
//     van en orden de fecha con aquellos seis.
//   - El estado ANULADO lo pone esta semilla a mano: el contrato v2 todavía no tiene anulación.
//     La factura anulada queda compensada por una NC «Anulación de la operación» por el total.
export function sembrarPrototipo(store) {
  const MARIANA = DIRECTORIO[0]
  const CLIENTES = DIRECTORIO.slice(1, 7)
  const PROVEEDORES = [
    { rif: 'J-30234876-9', nombre: 'SEGUROS LA FORTALEZA C.A.', domicilio: 'AV. URDANETA, TORRE FINANCIERA PISO 8, LOCAL 8-B, EL SILENCIO, LIBERTADOR, DISTRITO CAPITAL', telefono: '(0212) 555-5656', correo: 'facturacion@seguroslafortaleza.example.test' },
    { rif: 'J-40345678-9', nombre: 'EDITORIAL CARABOBO C.A.', domicilio: 'AV. BOLÍVAR NORTE, EDIF. CARABOBO, PISO 2, VALENCIA, CARABOBO', telefono: '(0241) 555-3412', correo: 'ventas@editorialcarabobo.example.test' },
    { rif: 'J-41987321-5', nombre: 'SOLUCIONES LOGÍSTICAS ANDINAS C.A.', domicilio: 'ZONA INDUSTRIAL LOS CURRITOS, GALPÓN 7, MÉRIDA, MÉRIDA', telefono: '(0274) 555-7710', correo: 'cobranzas@logisticasandinas.example.test' },
    { rif: 'J-40987123-7', nombre: 'INMOBILIARIA LOS PRÓCERES C.A.', domicilio: 'AV. LOS PRÓCERES, CC LOS PRÓCERES, NIVEL 1, LOCAL 14, SAN BERNARDINO, CARACAS', telefono: '(0212) 555-2290', correo: 'administracion@losproceres.example.test' },
  ]
  const HORA = 3600e3
  const DIA = 24 * HORA
  const conPin = { pin: PIN_SEMILLA }

  PROVEEDORES.forEach((p, i) => crearCertificado(store, {
    rif: p.rif, nombre: p.nombre, correo: p.correo, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true,
  }, new Date(Date.UTC(2026, 6, 10 + i, 14))))

  // Proforma a la hora `at` y conversión con PIN 40 minutos después.
  const facturar = (sol, at) => {
    const pf = crearProforma(store, sol, null, at).doc
    return convertirProforma(store, pf.id, conPin, null, new Date(at.getTime() + 40 * 60e3)).doc
  }
  const nota = (fac, tipo, motivo, items, at) => emitirNota(store, fac.id, tipo, { emisorRif: fac.emisor.rif, motivo, items, ...conPin }, null, at)
  const despues = (doc, horas) => new Date(new Date(doc.fechaEmision).getTime() + horas * HORA)
  const pago = (i, divisasCada) => {
    if (i % divisasCada === 0) return { formaPago: 'DIVISAS' }
    return { formaPago: 'BOLIVARES' }
  }

  // Emitidas por Mariana: 34 facturas del 2-sep al 30-oct, una cada 42 horas; cada séptima, en divisas.
  const SERVICIOS = [
    { descripcion: 'Honorarios profesionales por servicios de diseño UX/UI', precio: 140000, alicuota: 'G' },
    { descripcion: 'Diseño de identidad visual', precio: 96500, alicuota: 'G' },
    { descripcion: 'Prototipo navegable de aplicación móvil', precio: 118250, alicuota: 'G' },
    { descripcion: 'Investigación con usuarios (entrevistas y síntesis)', precio: 74800, alicuota: 'G' },
    { descripcion: 'Taller de capacitación en diseño de producto (exento)', precio: 15000, alicuota: 'E' },
    { descripcion: 'Kit de material didáctico impreso', precio: 1850, alicuota: 'R' },
    { descripcion: 'Auditoría de accesibilidad del sitio web', precio: 62300, alicuota: 'G' },
    { descripcion: 'Sistema de diseño: componentes y documentación', precio: 151900, alicuota: 'G' },
  ]
  const emitidas = []
  for (let i = 0; i < 34; i++) {
    const at = new Date(Date.UTC(2026, 8, 2, 13 + (i % 6), (i * 7) % 60) + i * 42 * HORA)
    const principal = SERVICIOS[i % SERVICIOS.length]
    const items = [{ ...principal, cantidad: principal.alicuota === 'R' ? 10 + (i % 5) : 1 + (i % 3 === 2 ? 1 : 0) }]
    if (i % 4 === 1) items.push({ ...SERVICIOS[4], cantidad: 1 + (i % 2) })
    const receptor = CLIENTES[i % CLIENTES.length]
    emitidas.push(facturar({ emisor: MARIANA, receptor, items, lugarEmision: 'Caracas', tasaBcv: 650, ...pago(i, 7) }, at))
  }
  nota(emitidas[4], 'NOTA_CREDITO', 'Descuento posterior', [{ descripcion: 'Descuento por pronto pago', cantidad: 1, precio: 9500, alicuota: 'G' }], despues(emitidas[4], 50))
  nota(emitidas[11], 'NOTA_DEBITO', 'Servicios o ítems no incluidos', [{ descripcion: 'Iteración adicional de pantallas', cantidad: 1, precio: 22000, alicuota: 'G' }], despues(emitidas[11], 30))
  nota(emitidas[19], 'NOTA_CREDITO', 'Error en el precio (facturé de más)', [{ descripcion: 'Ajuste del precio facturado', cantidad: 1, precio: 12400, alicuota: 'G' }], despues(emitidas[19], 26))
  nota(emitidas[26], 'NOTA_DEBITO', 'Intereses o cargos adicionales', [{ descripcion: 'Intereses por mora (10 días)', cantidad: 1, precio: 4100, alicuota: 'G' }], despues(emitidas[26], 75))
  // La anulada: emitida por error y compensada el mismo día con una NC por el total. Estado a mano (supuesto).
  const anulada = emitidas[32]
  const itemsAnulada = anulada.items.map(({ descripcion, cantidad, precio, alicuota }) => ({ descripcion, cantidad, precio, alicuota }))
  const ncAnulacion = nota(anulada, 'NOTA_CREDITO', 'Anulación de la operación', itemsAnulada, despues(anulada, 3)).doc
  anulada.estado = 'ANULADO'
  // El mismo registro que deja ANULAR_FACTURA (grupo 4), para que el detalle muestre la sección «Anulación».
  anulada.anulacion = {
    codigo: '04', motivo: MOTIVOS_ANULACION['04'], detalle: 'Se emitió dos veces la misma factura por un error al cargarla.',
    fecha: ncAnulacion.fechaEmision, por: store.certs.get(rifKey(MARIANA.rif)).titular, notaCreditoId: ncAnulacion.id, notaCreditoNumero: ncAnulacion.numero,
  }
  // Una proforma vigente más (vence a mediados de noviembre).
  crearProforma(store, {
    emisor: MARIANA, receptor: CLIENTES[3], items: [{ ...SERVICIOS[7], cantidad: 1 }], formaPago: 'BOLIVARES', tasaBcv: 650, vigenciaDias: 20,
  }, null, new Date(Date.UTC(2026, 9, 28, 15)))

  // Recibidas por Mariana: 22 facturas de 4 proveedores, del 3-ago al 28-oct; cada cuarta, en divisas (lleva IGTF).
  const COMPRAS = [
    [{ descripcion: 'Póliza de responsabilidad civil profesional (cuota)', precio: 38799, alicuota: 'G' }, { descripcion: 'Gastos de emisión de póliza', precio: 9048, alicuota: 'G' }],
    [{ descripcion: 'Libros técnicos de diseño', precio: 4200, alicuota: 'E' }, { descripcion: 'Impresión de portafolio', precio: 18350, alicuota: 'G' }],
    [{ descripcion: 'Envío de material a clientes', precio: 26457, alicuota: 'G' }],
    [{ descripcion: 'Alquiler de oficina compartida', precio: 38799, alicuota: 'G' }, { descripcion: 'Mantenimiento de equipo de computación', precio: 26457, alicuota: 'G' }],
  ]
  const recibidas = []
  for (let i = 0; i < 22; i++) {
    const at = new Date(Date.UTC(2026, 7, 3, 13 + (i % 5), (i * 11) % 60) + Math.round(i * 4.05 * DIA))
    const p = i % PROVEEDORES.length
    const items = COMPRAS[p].map((it, k) => ({ ...it, cantidad: 1 + ((i + k) % 3 === 0 ? 1 : 0) }))
    recibidas.push(facturar({
      emisor: PROVEEDORES[p], receptor: { ...MARIANA, especial: false }, items, lugarEmision: 'Caracas', tasaBcv: 650, ...pago(i + 3, 4),
    }, at))
  }
  nota(recibidas[5], 'NOTA_CREDITO', 'Devolución de bienes o servicios', [{ descripcion: 'Devolución de libros con defecto', cantidad: 1, precio: 4200, alicuota: 'E' }], despues(recibidas[5], 48))
  nota(recibidas[14], 'NOTA_DEBITO', 'Intereses o cargos adicionales', [{ descripcion: 'Recargo por envío urgente', cantidad: 1, precio: 3500, alicuota: 'G' }], despues(recibidas[14], 20))
  // Primer ingreso (grupo 1): las dos cuentas del login ya hicieron su registro con biometría. Para
  // enseñar el flujo: POST /api/v1/__prototipo/primer-ingreso/{rif}/reinicio.
  registrarSemilla(store, MARIANA.rif, new Date(Date.UTC(2026, 7, 1, 13)))
  registrarSemilla(store, 'J-40123456-7', new Date(Date.UTC(2026, 7, 1, 14)))
  const retenciones = sembrarRetenciones(store, { facturar, emitidas })
  const libros = sembrarLibros(store)
  const accesos = sembrarAccesos(store)
  // Al final, para no mover la numeración de lo sembrado antes.
  const despachos = sembrarDespachos(store, { facturar })
  return { emitidas: emitidas.length, recibidas: recibidas.length, ...retenciones, ...libros, ...accesos, ...despachos }
}

/**
 * Orden de entrega y guía de despacho (04-dic-2026), con los datos del modelo que revisa Celia: Manufacturas Aragua
 * (usuario `jaragua`) factura a Distribuidora Central del Centro y emite sobre esa factura su orden de entrega y su guía.
 * Otra factura del día anterior queda sin ninguna, para recorrer los asistentes.
 */
function sembrarDespachos(store, { facturar }) {
  const ARAGUA = DIRECTORIO[1]
  const DISTRIBUIDORA = {
    rif: 'J-30987654-2', nombre: 'DISTRIBUIDORA CENTRAL DEL CENTRO, C.A.',
    domicilio: 'CALLE 4, ZONA INDUSTRIAL LA YAGUARA, GALPÓN 9, CARACAS, DISTRITO CAPITAL', telefono: '0212-471-8890',
    correo: 'compras@distribuidoracentral.example.test', especial: false,
  }
  const g = (descripcion, cantidad, precio, alicuota = 'G') => ({ descripcion, cantidad, precio, alicuota })
  const credito = { formaPago: 'BOLIVARES', condicionPago: 'CREDITO', diasCredito: 30 }
  // Primero la del 3-dic (sin despachos), para que la del 4-dic, su orden y su guía queden seguidas en la serie.
  facturar({
    emisor: ARAGUA, receptor: DISTRIBUIDORA, lugarEmision: 'Maracay, estado Aragua', tasaBcv: 935.4819, ...credito,
    items: [g('Envase industrial PET 20 L, sellado', 15, 18500), g('Tapa hermética de polipropileno (paquete de 100)', 10, 9200)],
  }, new Date(Date.UTC(2026, 11, 3, 15, 30)))
  // 08:15 de Caracas (12:15 UTC); la conversión con PIN la emite 40 minutos después.
  const factura = facturar({
    emisor: ARAGUA, receptor: DISTRIBUIDORA, lugarEmision: 'Maracay, estado Aragua', tasaBcv: 935.4819, ...credito,
    items: [
      g('Envase industrial PET 20 L, sellado', 40, 18500),
      g('Tapa hermética de polipropileno (paquete de 100)', 25, 9200),
      g('Harina de maíz precocida 1 kg (bulto de 20)', 30, 21400, 'E'),
      g('Aceite vegetal 18 L', 12, 42800, 'R'),
      g('Detergente en polvo (saco de 12,5 kg)', 60, 15300),
      g('Rollo de película stretch 18" × 1.500 pies', 20, 11750),
    ],
  }, new Date(Date.UTC(2026, 11, 4, 12, 15)))

  const emitir = (tipo, datos, at) => {
    const op = OPERACIONES_FIRMA[`EMITIR_${tipo}`]
    const sol = { facturaId: factura.id, emisorRif: ARAGUA.rif, ...datos }
    return op.ejecutar(store, op.preparar(store, sol, at), sol, certificadoActivo(store, ARAGUA.rif, at), at)
  }
  const orden = emitir('ORDEN_ENTREGA', {
    entrega: { lugar: 'Almacén Principal, San Vicente I (Maracay) · retira el cliente', motivo: 'Entrega de mercancía vendida, retirada por el cliente en planta' },
    carga: { pesoTotalKg: 1274.5, tipoProducto: 'Mercancía seca y alimentos envasados', descripcionServicio: 'Retiro en planta por el cliente' },
  }, new Date(Date.UTC(2026, 11, 4, 13, 40, 5)))
  const guia = emitir('GUIA_DESPACHO', {
    traslado: { almacenOrigen: 'Almacén Principal, San Vicente I (Maracay)', almacenDestino: 'Depósito Central, La Yaguara (Caracas)', motivo: 'Despacho de mercancía vendida' },
    transporte: {
      vehiculo: { tipo: 'Camión', numeroTransporte: null, placa: 'A42BC8K' },
      conductor: { nombre: 'Carlos Eduardo Méndez', tipoLicencia: '5.º grado', identificacion: 'V-18452910', contacto: '0414-555-8219' },
      transportista: { rif: 'J-41209876-5', nombre: 'TRANSPORTE Y LOGÍSTICA LOS VALLES, C.A.', direccion: 'Av. Intercomunal Turmero-Maracay, Galpón 4, estado Aragua' },
    },
    carga: { pesoTotalKg: 1274.5, tipoProducto: 'Mercancía seca y alimentos envasados', descripcionServicio: 'Traslado terrestre puerta a puerta, Maracay–Caracas' },
  }, new Date(Date.UTC(2026, 11, 4, 14, 30, 44)))
  // 07-dic: otra como la del 4-dic, con muchos renglones y sin orden ni guía, para probar los asistentes y el PDF largo.
  // Va al final de la serie para no mover los números de arriba.
  const otra = facturar({
    emisor: ARAGUA, receptor: DISTRIBUIDORA, lugarEmision: 'Maracay, estado Aragua', tasaBcv: 935.4819, ...credito,
    items: [
      g('Envase industrial PET 20 L, sellado', 35, 18500),
      g('Tapa hermética de polipropileno (paquete de 100)', 20, 9200),
      g('Harina de maíz precocida 1 kg (bulto de 20)', 45, 21400, 'E'),
      g('Arroz blanco tipo I 1 kg (bulto de 24)', 30, 19800, 'E'),
      g('Aceite vegetal 18 L', 15, 42800, 'R'),
      g('Detergente en polvo (saco de 12,5 kg)', 50, 15300),
      g('Rollo de película stretch 18" × 1.500 pies', 25, 11750),
      g('Caja de cartón corrugado 40 × 30 × 30 cm (paquete de 25)', 18, 8600),
    ],
  }, new Date(Date.UTC(2026, 11, 5, 13, 0)))

  // Paso 2 del plan del 07-dic: la orden y la guía primero, la factura después. Van al final de la serie.
  const suelto = (tipo, datos, at) => emitirDespachoSuelto(store, tipo, {
    emisorRif: ARAGUA.rif, emisor: ARAGUA, receptor: DISTRIBUIDORA, lugarEmision: 'Maracay, estado Aragua', pin: PIN_SEMILLA, ...datos,
  }, null, at).doc
  // 10-dic (unificación): unidad del catálogo, peso de una unidad si no es de peso, precio en la venta y motivo del
  // catálogo. El peso total lo calcula el mock (la suma de los renglones), así que no se siembra.
  const r = (descripcion, cantidad, unidad, pesoUnitarioKg, precioUnitario = null) => ({ descripcion, cantidad, unidad, pesoUnitarioKg, precioUnitario })
  const VENTA = { codigo: 'VENTA', detalle: null }
  const TRANSPORTE = {
    vehiculo: { tipo: 'Camión', numeroTransporte: null, placa: 'A42BC8K' },
    conductor: { nombre: 'Carlos Eduardo Méndez', tipoLicencia: '5.º grado', identificacion: 'V-18452910', contacto: '0414-555-8219' },
    transportista: { rif: 'J-41209876-5', nombre: 'TRANSPORTE Y LOGÍSTICA LOS VALLES, C.A.', direccion: 'Av. Intercomunal Turmero-Maracay, Galpón 4, estado Aragua' },
  }
  // Una orden de venta del 5-dic ya facturada el mismo día: la factura conserva sus renglones y les pone la alícuota.
  // Peso: 20 × 1,2 + 8 × 16,5 + 30 × 12,5 = 531 kg.
  const ordenFacturada = suelto('ORDEN_ENTREGA', {
    items: [r('Envase industrial PET 20 L, sellado', 20, 'H87', 1.2, 18500), r('Aceite vegetal 18 L', 8, 'H87', 16.5, 42800), r('Detergente en polvo (saco de 12,5 kg)', 30, 'XSA', 12.5, 15300)],
    motivo: VENTA,
    entrega: { lugar: 'Depósito Central, La Yaguara (Caracas)' },
    carga: { tipoProducto: 'Envases, aceite y detergente', descripcionServicio: null },
  }, new Date(Date.UTC(2026, 11, 5, 15, 10)))
  const facturaDeOrden = facturar({
    emisor: ARAGUA, receptor: DISTRIBUIDORA, lugarEmision: 'Maracay, estado Aragua', tasaBcv: 935.4819, ...credito,
    origen: { id: ordenFacturada.id },
    items: [g('Envase industrial PET 20 L, sellado', 20, 18500), g('Aceite vegetal 18 L', 8, 42800, 'R'), g('Detergente en polvo (saco de 12,5 kg)', 30, 15300)],
  }, new Date(Date.UTC(2026, 11, 5, 18, 0)))
  // Sin facturar: una orden y una guía de venta del 6-dic. La orden lleva un renglón en kg (su peso sale de la cantidad).
  // Peso de la orden: 40 × 20 + 25 × 24 + 12 × 1,5 + 10 × 2,3 + 250 = 1.691 kg. De la guía: 30 × 9 + 50 × 1,2 = 330 kg.
  const ordenSinFacturar = suelto('ORDEN_ENTREGA', {
    items: [
      r('Harina de maíz precocida 1 kg (bulto de 20)', 40, 'XPK', 20, 21400), r('Arroz blanco tipo I 1 kg (bulto de 24)', 25, 'XPK', 24, 19800),
      r('Tapa hermética de polipropileno (paquete de 100)', 12, 'XPK', 1.5, 9200), r('Rollo de película stretch 18" × 1.500 pies', 10, 'H87', 2.3, 11750),
      r('Azúcar refinada a granel', 250, 'KGM', null, 1350),
    ],
    motivo: VENTA,
    entrega: { lugar: 'Almacén Principal, San Vicente I (Maracay) · retira el cliente' },
    carga: { tipoProducto: 'Alimentos envasados y empaques', descripcionServicio: 'Retiro en planta por el cliente' },
  }, new Date(Date.UTC(2026, 11, 6, 13, 20)))
  const guiaSinFacturar = suelto('GUIA_DESPACHO', {
    items: [r('Caja de cartón corrugado 40 × 30 × 30 cm (paquete de 25)', 30, 'XPK', 9, 8600), r('Envase industrial PET 20 L, sellado', 50, 'H87', 1.2, 18500)],
    motivo: VENTA,
    traslado: { almacenOrigen: 'Almacén Principal, San Vicente I (Maracay)', almacenDestino: 'Depósito Central, La Yaguara (Caracas)' },
    transporte: TRANSPORTE,
    carga: { tipoProducto: 'Empaques', descripcionServicio: 'Traslado terrestre puerta a puerta, Maracay–Caracas' },
  }, new Date(Date.UTC(2026, 11, 6, 14, 5)))
  // Un traslado entre almacenes propios (D2): el receptor es Aragua, sin precios, y no se factura. Va con el
  // `trasladoInterno: true` de antes para que la compatibilidad quede sembrada. Peso: 60 × 16,5 + 40 × 12,5 = 1.490 kg.
  const trasladoInterno = suelto('GUIA_DESPACHO', {
    receptor: undefined, trasladoInterno: true,
    items: [r('Aceite vegetal 18 L', 60, 'H87', 16.5), r('Detergente en polvo (saco de 12,5 kg)', 40, 'XSA', 12.5)],
    motivo: { codigo: 'TRASLADO_DEPOSITO_PROPIO', detalle: null },
    traslado: { almacenOrigen: 'Almacén Principal, San Vicente I (Maracay)', almacenDestino: 'Almacén de tránsito, Valencia (Carabobo)' },
    transporte: TRANSPORTE,
    carga: { tipoProducto: 'Aceite y detergente', descripcionServicio: 'Traslado interno, sin venta' },
  }, new Date(Date.UTC(2026, 11, 6, 16, 45)))
  return {
    despachos: {
      factura: factura.numero, ordenEntrega: orden.numero, guiaDespacho: guia.numero, facturaSinDespachos: otra.numero,
      ordenFacturada: ordenFacturada.numero, facturaDeOrden: facturaDeOrden.numero,
      ordenSinFacturar: ordenSinFacturar.numero, guiaSinFacturar: guiaSinFacturar.numero, trasladoInterno: trasladoInterno.numero,
    },
  }
}

// --- Semilla de la sesión de demostración de la app (A1, 16-nov-2026) ---
// El login falso de la app es V000000010 «MARIANA SALAS» (persona natural) con la empresa J000000022 «INVERSIONES ORINOCO
// DIGITAL, C.A.»: hasta hoy sus RIF no tenían certificado ni documentos. Se llama desde server.mjs DESPUÉS de
// `sembrarPrototipo` (al arrancar y en POST /__mock/reset): la numeración de lo ya sembrado no cambia. Sin Math.random.
// Para cada RIF: certificado ACTIVO (clave Fact#2026x), registro con biometría, 4 facturas emitidas (una en divisas con IGTF),
// una nota de crédito, una de débito, una proforma vigente y 4 facturas recibidas de proveedores ya sembrados.
// INVERSIONES ORINOCO DIGITAL además tiene registrada una factura de contingencia (la 000450), para ver el aviso de duplicado.
export function sembrarSesionApp(store) {
  const dir = (rif) => DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(rif))
  const PN = dir('V-00000001-0')
  const ORINOCO = dir('J-00000002-2')
  const PAPELERIA = { rif: 'J-29876543-2', nombre: 'PAPELERÍA CENTRAL C.A.', domicilio: 'Av. Urdaneta, Caracas', correo: 'ventas@papeleriacentral.test', telefono: null }
  const NUBE = { rif: 'J-50123456-7', nombre: 'SERVICIOS DIGITALES NUBE, C.A.', domicilio: 'Chacao, Caracas', correo: 'facturas@nube.test', telefono: null }
  const SEGUROS = { rif: 'J-30234876-9', nombre: 'SEGUROS LA FORTALEZA C.A.', domicilio: 'AV. URDANETA, TORRE FINANCIERA PISO 8, LOCAL 8-B, EL SILENCIO, LIBERTADOR, DISTRITO CAPITAL', telefono: '(0212) 555-5656', correo: 'facturacion@seguroslafortaleza.example.test' }
  const EDITORIAL = { rif: 'J-40345678-9', nombre: 'EDITORIAL CARABOBO C.A.', domicilio: 'AV. BOLÍVAR NORTE, EDIF. CARABOBO, PISO 2, VALENCIA, CARABOBO', telefono: '(0241) 555-3412', correo: 'ventas@editorialcarabobo.example.test' }
  const LOGISTICA = { rif: 'J-41987321-5', nombre: 'SOLUCIONES LOGÍSTICAS ANDINAS C.A.', domicilio: 'ZONA INDUSTRIAL LOS CURRITOS, GALPÓN 7, MÉRIDA, MÉRIDA', telefono: '(0274) 555-7710', correo: 'cobranzas@logisticasandinas.example.test' }
  const ANDES = dir('J-30456789-1')
  const LARA = dir('J-41234567-0')
  const ORIENTE = dir('J-30987654-1')
  const ARAGUA = dir('J-40123456-7')
  const CARLOS = dir('V-10234567-0')
  // Fecha UTC de un día de oct/nov de 2026 (las 14:00 UTC son las 10:00 de Caracas)
  const u = (mes, dia, h = 14, min = 0) => new Date(Date.UTC(2026, mes - 1, dia, h, min))
  const conPin = { pin: PIN_SEMILLA }

  crearCertificado(store, { rif: PN.rif, nombre: PN.nombre, correo: PN.correo, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true }, u(10, 1, 14), 'FE-2026-5A1C0D91')
  crearCertificado(store, { rif: ORINOCO.rif, nombre: ORINOCO.nombre, correo: ORINOCO.correo, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true }, u(10, 1, 15), 'FE-2026-C37E80B4')
  // Sin registro con biometría la app no puede firmar con QR: las dos cuentas ya lo hicieron.
  registrarSemilla(store, PN.rif, u(10, 1, 13))
  registrarSemilla(store, ORINOCO.rif, u(10, 1, 13, 30))

  const facturar = (sol, at) => {
    const pf = crearProforma(store, sol, null, at).doc
    return convertirProforma(store, pf.id, conPin, null, new Date(at.getTime() + 40 * 60e3)).doc
  }
  const nota = (fac, tipo, motivo, items, at) => emitirNota(store, fac.id, tipo, { emisorRif: fac.emisor.rif, motivo, items, ...conPin }, null, at).doc
  const g = (descripcion, cantidad, precio, alicuota = 'G') => ({ descripcion, cantidad, precio, alicuota })
  const divisas = { formaPago: 'DIVISAS', tasaBcv: 650 }

  // Emitidas por la persona natural (Mariana Salas)
  const pn1 = facturar({ emisor: PN, receptor: ANDES, items: [g('Honorarios profesionales por servicios de diseño UX/UI — fase 3', 1, 100000)], formaPago: 'BOLIVARES', lugarEmision: 'Caracas' }, u(10, 6))
  facturar({ emisor: PN, receptor: CARLOS, items: [g('Diseño de identidad visual', 1, 60000), g('Taller de capacitación en diseño de producto (exento)', 2, 15000, 'E')], ...divisas, lugarEmision: 'Caracas' }, u(10, 13))
  const pn3 = facturar({ emisor: PN, receptor: LARA, items: [g('Auditoría de accesibilidad del sitio web', 1, 85000)], formaPago: 'BOLIVARES' }, u(10, 22))
  facturar({ emisor: PN, receptor: ORIENTE, items: [g('Kit de material didáctico impreso', 20, 850, 'R'), g('Licencia anual de herramienta de prototipado', 2, 12000)], formaPago: 'BOLIVARES' }, u(11, 4))
  nota(pn1, 'NOTA_CREDITO', 'Descuento posterior', [g('Descuento por pronto pago', 1, 8500)], u(10, 15, 16))
  nota(pn3, 'NOTA_DEBITO', 'Servicios o ítems no incluidos', [g('Revisión adicional de pantallas', 1, 12000)], u(10, 30, 16))
  crearProforma(store, { emisor: PN, receptor: ANDES, items: [g('Sistema de diseño: componentes y documentación', 1, 151900)], formaPago: 'BOLIVARES', vigenciaDias: 20 }, null, u(11, 10, 15))
  // Recibidas por la persona natural
  facturar({ emisor: PAPELERIA, receptor: { ...PN, especial: false }, items: [g('Resma de papel carta 75 g', 10, 520), g('Cuadernos de notas', 12, 180, 'E')], formaPago: 'BOLIVARES' }, u(10, 8, 16))
  facturar({ emisor: NUBE, receptor: { ...PN, especial: false }, items: [g('Suscripción mensual de alojamiento en la nube (octubre)', 1, 32500)], ...divisas }, u(10, 17, 15))
  facturar({ emisor: SEGUROS, receptor: { ...PN, especial: false }, items: [g('Póliza de responsabilidad civil profesional (cuota)', 1, 38799), g('Gastos de emisión de póliza', 1, 9048)], formaPago: 'BOLIVARES' }, u(10, 27, 17))
  facturar({ emisor: EDITORIAL, receptor: { ...PN, especial: false }, items: [g('Libros técnicos de diseño', 2, 4200, 'E'), g('Impresión de portafolio', 1, 18350)], formaPago: 'BOLIVARES' }, u(11, 5, 16))

  // Emitidas por la empresa (Inversiones Orinoco Digital, sujeto pasivo especial)
  const or1 = facturar({ emisor: ORINOCO, receptor: ARAGUA, items: [g('Desarrollo de módulo de integración con pasarela de pagos', 1, 240000), g('Soporte técnico mensual', 3, 18000)], formaPago: 'BOLIVARES', lugarEmision: 'Mérida' }, u(10, 5))
  const or2 = facturar({ emisor: ORINOCO, receptor: LARA, items: [g('Licencia anual de plataforma de facturación', 4, 36500), g('Capacitación al personal (exento)', 1, 22000, 'E')], ...divisas, condicionPago: 'CREDITO', diasCredito: 15, lugarEmision: 'Mérida' }, u(10, 12))
  facturar({ emisor: ORINOCO, receptor: ORIENTE, items: [g('Mantenimiento de servidores', 2, 54000)], formaPago: 'BOLIVARES', lugarEmision: 'Mérida' }, u(10, 26))
  facturar({ emisor: ORINOCO, receptor: CARLOS, items: [g('Consultoría de arquitectura de software (8 h)', 8, 7250)], formaPago: 'BOLIVARES', lugarEmision: 'Mérida' }, u(11, 6))
  nota(or2, 'NOTA_CREDITO', 'Devolución de bienes o servicios', [g('Devolución de una licencia sin activar', 1, 36500)], u(10, 20, 16))
  nota(or1, 'NOTA_DEBITO', 'Intereses o cargos adicionales', [g('Intereses por mora (5 días)', 1, 6200)], u(10, 28, 16))
  crearProforma(store, { emisor: ORINOCO, receptor: ARAGUA, items: [g('Renovación del contrato de soporte técnico (trimestre)', 1, 162000)], formaPago: 'BOLIVARES', vigenciaDias: 20 }, null, u(11, 12, 15))
  // Recibidas por la empresa
  facturar({ emisor: PAPELERIA, receptor: ORINOCO, items: [g('Resma de papel carta 75 g', 25, 520), g('Cuadernos de notas', 30, 180, 'E')], formaPago: 'BOLIVARES' }, u(10, 9, 16))
  facturar({ emisor: NUBE, receptor: ORINOCO, items: [g('Suscripción mensual de alojamiento en la nube (octubre)', 2, 32500)], ...divisas }, u(10, 18, 15))
  facturar({ emisor: SEGUROS, receptor: ORINOCO, items: [g('Póliza de responsabilidad civil empresarial (cuota)', 1, 64000), g('Gastos de emisión de póliza', 1, 9048)], formaPago: 'BOLIVARES' }, u(10, 29, 17))
  facturar({ emisor: LOGISTICA, receptor: ORINOCO, items: [g('Envío de equipos a clientes', 1, 26457)], formaPago: 'BOLIVARES' }, u(11, 7, 16))

  // La contingencia de la empresa: la hoja 000450 del talonario, emitida el 19-oct por un corte de luz y registrada el 21-oct.
  const itemsPapel = [g('Honorarios profesionales por servicios de diseño — jornada de taller presencial', 1, 25000)]
  const svg = fotoTalonario({ emisor: ORINOCO, receptor: LARA, numero: '000450', control: '00-000450', fecha: '2026-10-19', items: itemsPapel })
  const datos = {
    emisorRif: ORINOCO.rif, numero: '000450', control: '00-000450', fecha: '2026-10-19', motivo: 'sin-luz', corregidos: 0,
    receptor: { rif: LARA.rif, nombre: LARA.nombre, domicilio: LARA.domicilio }, items: itemsPapel,
    foto: { nombre: 'factura-000450.jpg', tamano: Buffer.byteLength(svg), sha256: sha256Hex(svg) },
  }
  const at = u(10, 21, 13, 30)
  ejecutarContingencia(store, prepararContingencia(store, datos, at), datos, certificadoActivo(store, ORINOCO.rif, at), at)
}

// --- Contingencia (A1, 16-nov-2026): facturas emitidas a mano en el talonario y registradas después con una foto ---
// Espejo de seniatapp-facturacion/src/app/facturacion/contingencia.ts. La foto NUNCA se guarda aquí (como la fe de vida):
// del archivo solo viven {nombre, tamano, sha256}. El OCR es simulado: las fotos de ejemplo («clara» y «dificil», un SVG
// de una hoja de talonario) traen su lectura preparada, y cualquier otra foto se lee como ilegible.
// El registro conserva el número, el control y la fecha del papel: no consume las series del emisor.

const UMBRAL_CONFIANZA = 0.85
const MUESTRAS = ['clara', 'dificil']
const MOTIVOS_CONTINGENCIA = ['sin-luz', 'sin-sistema', 'otro']
const TASA_BCV_PAPEL = 650 // TASA_BCV_DEMO del prototipo, cuando el papel es en divisas y no se indica otra

const soloDigitos = (t) => String(t ?? '').replace(/\D/g, '')
const sha256Hex = (s) => sha256(s).toString('hex')

/** «451» → «000451» */
export function normalizarNumero(t) {
  const d = soloDigitos(t).slice(0, 8)
  return d ? d.padStart(6, '0') : ''
}

/** «451», «00-451» o «00-000451» → «00-000451» (el control preimpreso del talonario) */
export function normalizarControl(t) {
  const limpio = String(t ?? '').trim().replace(/\s+/g, '')
  const m = limpio.match(/^(\d{2})-(\d{1,8})$/)
  if (m) return `${m[1]}-${m[2].padStart(6, '0')}`
  const d = soloDigitos(limpio).slice(0, 8)
  return d ? `00-${d.padStart(6, '0')}` : ''
}

const controlValido = (c) => /^\d{2}-\d{6,8}$/.test(c)

/** AAAA-MM-DD que existe en el calendario */
function fechaReal(f) {
  if (!FECHA_RE.test(String(f))) return false
  const d = new Date(`${f}T12:00:00-04:00`)
  return !Number.isNaN(d.getTime()) && caracasIso(d).slice(0, 10) === f
}

const montoVE = (n) => {
  const [e, d] = r2(n).toFixed(2).split('.')
  return `${e.replace(/\B(?=(\d{3})+(?!\d))/g, '.')},${d}`
}

// El emisor de la foto y del registro: el directorio, o —si no está— sus propios documentos.
function emisorDeContingencia(store, rif) {
  validarRif(rif)
  const c = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(rif))
  if (c) return c
  const doc = [...store.docs.values()].find((d) => rifKey(d.emisor.rif) === rifKey(rif))
  if (doc) return doc.emisor
  throw noEncontrado(`No encontramos un contribuyente con el RIF ${String(rif).trim().toUpperCase()}.`)
}

/**
 * ¿Esa factura de papel ya está? Entre TODOS los documentos fiscales del emisor (también los electrónicos): la misma foto,
 * el mismo número de control (los dígitos, así «00-000451» choca con el control electrónico 00000451) o el mismo número
 * de factura entre las contingencias.
 */
function buscarDuplicadoContingencia(store, emisorRif, { sha, control, numero }) {
  const propios = [...store.docs.values()].filter((d) => d.tipo !== 'PROFORMA' && rifKey(d.emisor.rif) === rifKey(emisorRif))
  if (sha) {
    const doc = propios.find((d) => d.contingencia?.foto?.sha256 === sha)
    if (doc) return { doc, motivo: 'foto' }
  }
  if (control && controlValido(control)) {
    const dig = soloDigitos(control)
    const doc = propios.find((d) => d.numeroControl && soloDigitos(d.numeroControl) === dig)
    if (doc) return { doc, motivo: 'control' }
  }
  if (numero) {
    const doc = propios.find((d) => d.contingencia && d.numero === numero)
    if (doc) return { doc, motivo: 'numero' }
  }
  return null
}

const ctEsc = (t) => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;')
const ctCorta = (t, n) => (t.length > n ? `${t.slice(0, n - 1)}…` : t)

/** Parte un texto en hasta `lineas` renglones de `ancho` caracteres como máximo */
function ctPartir(texto, ancho, lineas) {
  const palabras = texto.split(/\s+/)
  const out = []
  let actual = ''
  for (const p of palabras) {
    if ((`${actual} ${p}`).trim().length > ancho) { out.push(actual); actual = p } else actual = `${actual} ${p}`.trim()
  }
  if (actual) out.push(actual)
  return out.slice(0, lineas).map((l, i, a) => (i === a.length - 1 && out.length > lineas ? ctCorta(l, ancho) : l))
}

/** Dibuja la hoja de un talonario con letra a mano. Devuelve el SVG tal cual (no un data URL). */
function fotoTalonario(d) {
  const t = calcularTotales(d.items, false, false)
  const mano = `font-family="'Segoe Script','Lucida Handwriting','Bradley Hand ITC','Brush Script MT',cursive" fill="#1d3a9e"`
  const girar = (x, y, g) => `transform="rotate(${g} ${x} ${y})"`
  const filas = d.items.slice(0, 6).map((it, i) => {
    const y = 336 + i * 30
    return `
      <text x="70" y="${y}" font-size="13" ${mano} ${girar(70, y, -1)}>${it.cantidad}</text>
      <text x="112" y="${y}" font-size="11" ${mano} ${girar(112, y, -0.6)}>${ctEsc(ctCorta(it.descripcion, 29))}</text>
      <text x="398" y="${y}" font-size="12.5" text-anchor="end" ${mano}>${montoVE(it.precio)}</text>
      <text x="538" y="${y}" font-size="12.5" text-anchor="end" ${mano}>${montoVE(it.precio * it.cantidad)}</text>`
  }).join('')
  const lineas = Array.from({ length: 7 }, (_, i) => `<line x1="52" y1="${346 + i * 30}" x2="548" y2="${346 + i * 30}" stroke="#cfc8b6" stroke-width="0.8"/>`).join('')
  const dom = ctPartir(String(d.emisor.domicilio ?? ''), 58, 2)
  const rot = d.dificil ? 2.4 : -1.2
  const ddmmaaaa = d.fecha.split('-').reverse().join('/')

  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 780" width="600" height="780">
  <defs>
    <linearGradient id="mesa" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#b9b0a4"/><stop offset="1" stop-color="#8f877b"/></linearGradient>
    <linearGradient id="som" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#000" stop-opacity="0.28"/><stop offset="0.55" stop-color="#000" stop-opacity="0"/></linearGradient>
    <filter id="sombra" x="-10%" y="-10%" width="120%" height="125%"><feDropShadow dx="0" dy="7" stdDeviation="9" flood-color="#000" flood-opacity="0.38"/></filter>
    <filter id="borroso"><feGaussianBlur stdDeviation="0.75"/></filter>
  </defs>
  <rect width="600" height="780" fill="url(#mesa)"/>
  <g transform="rotate(${rot} 300 390)">
    <rect x="40" y="30" width="520" height="720" fill="#fbf8f0" filter="url(#sombra)"/>
    <g ${d.dificil ? 'filter="url(#borroso)"' : ''}>
      <text x="62" y="68" font-family="Georgia,serif" font-size="15" font-weight="700" fill="#222">${ctEsc(ctCorta(d.emisor.nombre, 34))}</text>
      <text x="62" y="86" font-family="Arial,sans-serif" font-size="11" font-weight="700" fill="#222">RIF: ${ctEsc(d.emisor.rif)}</text>
      ${dom.map((l, i) => `<text x="62" y="${101 + i * 11}" font-family="Arial,sans-serif" font-size="8.5" fill="#444">${ctEsc(l)}</text>`).join('')}
      <text x="538" y="64" text-anchor="end" font-family="Arial,sans-serif" font-size="26" font-weight="800" fill="#222" letter-spacing="2">FACTURA</text>
      <text x="538" y="92" text-anchor="end" font-family="Arial,sans-serif" font-size="17" font-weight="800" fill="#b3261e">N° ${ctEsc(d.numero)}</text>
      <text x="538" y="110" text-anchor="end" font-family="Arial,sans-serif" font-size="8.5" fill="#555">N° DE CONTROL</text>
      <text x="538" y="125" text-anchor="end" font-family="Arial,sans-serif" font-size="13" font-weight="800" fill="#b3261e">${ctEsc(d.control)}</text>
      <line x1="52" y1="140" x2="548" y2="140" stroke="#222" stroke-width="1.2"/>

      <text x="62" y="165" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">FECHA:</text>
      <text x="108" y="165" font-size="14" ${mano} ${girar(108, 165, -1)}>${ddmmaaaa}</text>
      <text x="62" y="192" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">SEÑOR(ES):</text>
      <text x="128" y="192" font-size="13" ${mano} ${girar(128, 192, -0.7)}>${ctEsc(ctCorta(d.receptor.nombre, 40))}</text>
      <text x="62" y="218" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">RIF:</text>
      <text x="92" y="218" font-size="14" ${mano} ${girar(92, 218, -0.8)}>${ctEsc(d.receptor.rif)}</text>
      <text x="62" y="244" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">DOMICILIO FISCAL:</text>
      <text x="160" y="244" font-size="10.5" ${mano} ${girar(160, 244, -0.5)}>${ctEsc(ctCorta(String(d.receptor.domicilio ?? ''), 48))}</text>
      <text x="62" y="270" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">CONDICIONES DE PAGO:   CONTADO ☒    CRÉDITO ☐</text>

      <rect x="52" y="288" width="496" height="24" fill="#efe9da"/>
      <text x="62" y="304" font-family="Arial,sans-serif" font-size="8.5" font-weight="800" fill="#333">CANT.</text>
      <text x="112" y="304" font-family="Arial,sans-serif" font-size="8.5" font-weight="800" fill="#333">CONCEPTO O DESCRIPCIÓN</text>
      <text x="398" y="304" text-anchor="end" font-family="Arial,sans-serif" font-size="8.5" font-weight="800" fill="#333">PRECIO UNIT.</text>
      <text x="538" y="304" text-anchor="end" font-family="Arial,sans-serif" font-size="8.5" font-weight="800" fill="#333">MONTO (Bs.)</text>
      ${lineas}
      <line x1="102" y1="288" x2="102" y2="526" stroke="#cfc8b6" stroke-width="0.8"/>
      <line x1="310" y1="288" x2="310" y2="526" stroke="#cfc8b6" stroke-width="0.8"/>
      <line x1="406" y1="288" x2="406" y2="526" stroke="#cfc8b6" stroke-width="0.8"/>
      <rect x="52" y="288" width="496" height="238" fill="none" stroke="#9d957f" stroke-width="1"/>
      ${filas}

      <text x="330" y="560" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">BASE IMPONIBLE</text>
      <text x="538" y="560" text-anchor="end" font-size="13" ${mano}>${montoVE(t.subtotal)}</text>
      <text x="330" y="588" font-family="Arial,sans-serif" font-size="9.5" font-weight="700" fill="#333">I.V.A. 16 %</text>
      <text x="538" y="588" text-anchor="end" font-size="13" ${mano}>${montoVE(t.ivaTotal)}</text>
      <rect x="320" y="600" width="228" height="30" fill="none" stroke="#222" stroke-width="1.2"/>
      <text x="330" y="620" font-family="Arial,sans-serif" font-size="10.5" font-weight="800" fill="#222">TOTAL A PAGAR</text>
      <text x="538" y="621" text-anchor="end" font-size="15" font-weight="700" ${mano}>${montoVE(t.totalPagar)}</text>

      <text x="62" y="660" font-family="Arial,sans-serif" font-size="8.5" font-weight="700" fill="#333">FIRMA AUTORIZADA / SELLO</text>
      <path d="M70 690 c14 -26 24 8 36 -10 s16 -22 28 -2 s14 14 30 -6" fill="none" stroke="#1d3a9e" stroke-width="1.6" stroke-linecap="round"/>
      <line x1="62" y1="700" x2="250" y2="700" stroke="#666" stroke-width="0.8"/>
      <text x="300" y="734" text-anchor="middle" font-family="Arial,sans-serif" font-size="7.5" fill="#8a8575">ORIGINAL: CLIENTE · Talonario de facturas, imprenta autorizada (ejemplo del prototipo)</text>
    </g>
    ${d.dificil ? '<rect x="40" y="30" width="520" height="720" fill="url(#som)"/>' : ''}
  </g>
</svg>`
}

const sinConfianza = (valor) => ({ valor, confianza: 0 })

/** El OCR no pudo leer la foto: todo se escribe a mano, mirándola */
function lecturaIlegible() {
  return {
    legible: false, numero: sinConfianza(''), control: sinConfianza(''), fecha: sinConfianza(''), rifReceptor: sinConfianza(''),
    nombreReceptor: sinConfianza(''), rifEmisor: sinConfianza(''), nombreEmisor: sinConfianza(''), items: [], totalPapel: sinConfianza(0),
    umbralConfianza: UMBRAL_CONFIANZA,
  }
}

/**
 * La foto de ejemplo de este emisor y lo que el OCR «leyó» de ella (muestraTalonario del prototipo).
 *  · clara: se lee casi todo con buena certeza (hoja libre desde la 451).
 *  · dificil: el OCR dudó del control, del RIF del cliente, de la fecha y de un precio mal leído (hoja libre desde la 453).
 * Cada vez trae la siguiente hoja libre del talonario del emisor: se puede probar tantas veces como haga falta.
 */
function muestraTalonario(store, id, emisor) {
  const dificil = id === 'dificil'
  const candidatos = ['J-41234567-0', 'J-30987654-1', 'J-30456789-1', 'V-10234567-0']
    .map((r) => DIRECTORIO.find((d) => d.rif === r))
    .filter((d) => rifKey(d.rif) !== rifKey(emisor.rif))
  const receptor = dificil ? candidatos[1] : candidatos[0]
  let n = dificil ? 453 : 451
  const n6 = (k) => String(k).padStart(6, '0')
  while (buscarDuplicadoContingencia(store, emisor.rif, { numero: n6(n), control: `00-${n6(n)}` })) n++
  const numero = n6(n)
  const item = (descripcion, cantidad, precio) => ({ descripcion, cantidad, precio, alicuota: 'G' })
  const datos = dificil
    ? { numero, control: `00-${numero}`, fecha: '2026-10-27', dificil: true, items: [item('Mantenimiento de equipos de oficina', 2, 18500), item('Repuestos y materiales', 1, 54200)] }
    : { numero, control: `00-${numero}`, fecha: '2026-10-26', items: [item('Honorarios por diseño UX/UI — taller de identidad visual', 1, 85000), item('Asesoría de usabilidad (2 sesiones)', 2, 12500)] }
  const svg = fotoTalonario({ ...datos, emisor, receptor })
  const total = calcularTotales(datos.items, false, false).totalPagar
  const lectura = dificil
    ? {
        legible: true,
        numero: { valor: numero, confianza: 0.91 },
        control: { valor: `00-${n6(n + 7)}`, confianza: 0.64 },
        fecha: { valor: datos.fecha, confianza: 0.79 },
        // El OCR «lee mal» el RIF: cambia el último dígito
        rifReceptor: { valor: receptor.rif.slice(0, -1) + String((Number(receptor.rif.slice(-1)) + 4) % 10), confianza: 0.61 },
        nombreReceptor: { valor: receptor.nombre, confianza: 0.83 },
        rifEmisor: { valor: emisor.rif, confianza: 0.95 },
        nombreEmisor: { valor: emisor.nombre, confianza: 0.94 },
        items: [{ ...datos.items[0], confianza: 0.9 }, { ...datos.items[1], precio: 5420, confianza: 0.58 }],
        totalPapel: { valor: total, confianza: 0.93 },
      }
    : {
        legible: true,
        numero: { valor: numero, confianza: 0.98 },
        control: { valor: datos.control, confianza: 0.97 },
        fecha: { valor: datos.fecha, confianza: 0.96 },
        rifReceptor: { valor: receptor.rif, confianza: 0.95 },
        nombreReceptor: { valor: receptor.nombre, confianza: 0.92 },
        rifEmisor: { valor: emisor.rif, confianza: 0.97 },
        nombreEmisor: { valor: emisor.nombre, confianza: 0.95 },
        items: datos.items.map((it, i) => ({ ...it, confianza: i === 0 ? 0.94 : 0.91 })),
        totalPapel: { valor: total, confianza: 0.96 },
      }
  return {
    id,
    nombre: `Foto de ejemplo (${dificil ? 'letra difícil' : 'clara'})`,
    svg,
    sha256: sha256Hex(svg),
    lectura: { ...lectura, umbralConfianza: UMBRAL_CONFIANZA },
  }
}

/** La foto de un registro ya hecho como si se volviera a subir: sirve para ver el aviso de duplicado (fotoDeRegistro) */
function lecturaDeRegistro(doc) {
  return {
    legible: true,
    numero: { valor: doc.numero, confianza: 0.97 },
    control: { valor: doc.numeroControl, confianza: 0.97 },
    fecha: { valor: doc.contingencia.fechaPapel, confianza: 0.96 },
    rifReceptor: { valor: doc.receptor.rif, confianza: 0.95 },
    nombreReceptor: { valor: doc.receptor.nombre, confianza: 0.92 },
    rifEmisor: { valor: doc.emisor.rif, confianza: 0.95 },
    nombreEmisor: { valor: doc.emisor.nombre, confianza: 0.94 },
    items: doc.items.map(({ descripcion, cantidad, precio, alicuota }) => ({ descripcion, cantidad, precio, alicuota, confianza: 0.93 })),
    totalPapel: { valor: doc.totales.totalPagar, confianza: 0.95 },
    umbralConfianza: UMBRAL_CONFIANZA,
  }
}

/** POST /contingencias/lecturas: lo que «leyó» el OCR de la foto y si esa factura ya estaba registrada. */
function leerFotoContingencia(store, body) {
  const campos = {}
  if (vacio(body?.emisorRif)) campos.emisorRif = 'no debe estar vacío'
  if (!body?.foto || typeof body.foto !== 'object') campos.foto = 'no debe ser nulo'
  else if (vacio(body.foto.sha256)) campos['foto.sha256'] = 'no debe estar vacío'
  if (!vacio(body?.muestra) && !MUESTRAS.includes(body.muestra)) campos.muestra = 'debe ser clara o dificil'
  siHayCampos(campos)
  const emisor = emisorDeContingencia(store, body.emisorRif)
  const sha = String(body.foto.sha256).trim().toLowerCase()
  const muestras = Object.fromEntries(MUESTRAS.map((id) => [id, muestraTalonario(store, id, emisor)]))
  const deMuestra = !vacio(body.muestra) ? muestras[body.muestra] : MUESTRAS.map((id) => muestras[id]).find((m) => m.sha256 === sha)
  if (deMuestra) return { lectura: deMuestra.lectura, duplicado: null }
  const previo = buscarDuplicadoContingencia(store, emisor.rif, { sha })
  if (previo) return { lectura: lecturaDeRegistro(previo.doc), duplicado: { motivo: 'foto', documentoId: previo.doc.id, numero: previo.doc.numero } }
  return { lectura: lecturaIlegible(), duplicado: null }
}

function listarContingencias(store, emisorRif) {
  if (vacio(emisorRif)) throw regla('FILTRO_REQUERIDO', 'Indique el RIF del emisor para listar sus facturas de contingencia.')
  validarRif(emisorRif)
  return [...store.docs.values()]
    .filter((d) => d.contingencia && rifKey(d.emisor.rif) === rifKey(emisorRif))
    .reverse() // en el mismo segundo, el último registrado primero
    .sort((a, b) => b.contingencia.registradaEl.localeCompare(a.contingencia.registradaEl))
}

function manejarContingencias(store, { method, path, query, body }) {
  let m
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/contingencias\/muestras\/([^/]+)$/))) {
    if (!MUESTRAS.includes(m[1])) throw noEncontrado(`No existe la foto de ejemplo "${decodeURIComponent(m[1])}": use clara o dificil.`)
    const rif = query?.get('emisorRif')
    if (vacio(rif)) siHayCampos({ emisorRif: 'no debe estar vacío' })
    return muestraTalonario(store, m[1], emisorDeContingencia(store, rif))
  }
  if (method === 'GET' && path === '/api/v1/contingencias') return listarContingencias(store, query?.get('emisorRif'))
  if (method === 'POST' && path === '/api/v1/contingencias/lecturas') return leerFotoContingencia(store, body)
  return null
}

// Firma REGISTRAR_CONTINGENCIA. Reglas del prototipo (ContingenciaNueva.tsx y contingencia.ts):
//   · número a 6 dígitos y control «00-000451»; el control debe cumplir ^\d{2}-\d{6,8}$ (CONTROL_INVALIDO);
//   · la fecha es AAAA-MM-DD y no puede ser futura (FECHA_INVALIDA); el atraso (más de un mes, período ya cerrado) solo avisa;
//   · el receptor con RIF válido, al menos un ítem, y el total que dice el papel (si se manda) debe cuadrar (TOTAL_NO_CUADRA);
//   · no se registra dos veces: por la foto, por el control (también contra las electrónicas) o por el número de factura.
function prepararContingencia(store, datos, at = new Date()) {
  const campos = exigirCampos(datos, ['emisorRif', 'numero', 'control', 'fecha'])
  for (const k of ['rif', 'nombre']) if (vacio(datos?.receptor?.[k])) campos[`receptor.${k}`] = 'no debe estar vacío'
  const f = datos?.foto
  if (!f || typeof f !== 'object') campos.foto = 'no debe ser nulo'
  else {
    if (vacio(f.nombre)) campos['foto.nombre'] = 'no debe estar vacío'
    if (!/^[0-9a-f]{64}$/i.test(String(f.sha256 ?? ''))) campos['foto.sha256'] = 'debe ser el SHA-256 de la foto en hexadecimal (64 caracteres)'
    if (!(Number(f.tamano) > 0)) campos['foto.tamano'] = 'debe ser mayor que 0'
  }
  if (!vacio(datos?.motivo) && !MOTIVOS_CONTINGENCIA.includes(datos.motivo)) campos.motivo = 'debe ser sin-luz, sin-sistema u otro'
  if (!vacio(datos?.corregidos) && !(Number.isInteger(Number(datos.corregidos)) && Number(datos.corregidos) >= 0)) campos.corregidos = 'debe ser un entero mayor o igual que 0'
  const formaPago = datos?.formaPago ?? 'BOLIVARES'
  if (!FORMAS_PAGO[formaPago]) campos.formaPago = 'debe ser BOLIVARES o DIVISAS'
  const condicionPago = datos?.condicionPago ?? 'CONTADO'
  if (!['CONTADO', 'CREDITO'].includes(condicionPago)) campos.condicionPago = 'debe ser CONTADO o CREDITO'
  siHayCampos(campos)

  const emisor = emisorDeContingencia(store, datos.emisorRif)
  const numero = normalizarNumero(datos.numero)
  if (!numero) throw regla('NUMERO_INVALIDO', 'El número de la factura debe llevar dígitos, por ejemplo 000451.')
  const control = normalizarControl(datos.control)
  if (!controlValido(control)) throw regla('CONTROL_INVALIDO', `El número de control "${String(datos.control).trim()}" no es válido: escríbalo completo, por ejemplo 00-000451.`)
  const fecha = String(datos.fecha).trim()
  if (!fechaReal(fecha)) throw regla('FECHA_INVALIDA', `La fecha "${fecha}" no es válida: use AAAA-MM-DD.`)
  if (fecha > caracasIso(at).slice(0, 10)) throw regla('FECHA_INVALIDA', 'La fecha de la factura no puede ser futura.')
  validarRif(datos.receptor.rif)
  if (!Array.isArray(datos.items) || datos.items.length === 0) throw regla('SIN_ITEMS', 'Indique al menos un ítem de la factura.')
  const camposItems = {}
  validarItemsCampos(datos.items, camposItems)
  siHayCampos(camposItems)

  const items = limpiarItems(datos.items)
  const divisas = formaPago === 'DIVISAS'
  const totales = calcularTotales(items, false, divisas)
  if (datos.totalPapel !== undefined && datos.totalPapel !== null && Math.abs(totales.totalPagar - Number(datos.totalPapel)) >= 0.01) {
    throw regla('TOTAL_NO_CUADRA', `No cuadra: los ítems suman ${totales.totalPagar.toFixed(2)} y el papel dice ${Number(datos.totalPapel).toFixed(2)}.`)
  }
  const sha = String(f.sha256).toLowerCase()
  const dup = buscarDuplicadoContingencia(store, emisor.rif, { sha, control, numero })
  if (dup) {
    const que = { foto: 'Esa foto ya está registrada', control: 'Ese número de control ya está registrado', numero: 'Ese número de factura ya está registrado' }[dup.motivo]
    throw regla('CONTINGENCIA_DUPLICADA', `${que} como la factura Nº ${dup.doc.numero}${dup.doc.contingencia ? `, registrada el ${dup.doc.contingencia.registradaEl.slice(0, 10)}` : ', emitida en el sistema'}. No se registra dos veces.`, { motivo: dup.motivo, documentoId: dup.doc.id })
  }
  const dir = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(datos.receptor.rif))
  const receptor = {
    rif: datos.receptor.rif, nombre: datos.receptor.nombre, domicilio: datos.receptor.domicilio ?? dir?.domicilio ?? null,
    correo: dir?.correo ?? null, telefono: dir?.telefono ?? null, especial: dir?.especial ?? false,
  }
  const pago = {
    formaPago, condicionPago, diasCredito: condicionPago === 'CREDITO' ? (Number(datos.diasCredito) || 30) : null,
  }
  const resumen = {
    ...resumenDe('CONTINGENCIA', { receptor: { nombre: String(receptor.nombre).trim(), rif: String(receptor.rif).trim().toUpperCase() } }, totales.totalPagar),
    emisorRif: emisor.rif, emisorNombre: emisor.nombre, numero, numeroControl: control, fechaPapel: fecha,
  }
  return {
    emisorRif: emisor.rif, resumen, emisor, receptor, items, pago, numero, control, fecha, sha, divisas,
    tasaBcv: divisas ? (Number(datos.tasaBcv) > 0 ? Number(datos.tasaBcv) : TASA_BCV_PAPEL) : null,
  }
}

function ejecutarContingencia(store, prep, datos, cert, at) {
  const papel = new Date(`${prep.fecha}T12:00:00-04:00`)
  const doc = armar(store, {
    tipo: 'FACTURA',
    base: {
      emisor: parte(prep.emisor, null), receptor: parte(prep.receptor, prep.receptor.especial), lugarEmision: datos.lugarEmision,
      preciosIncluyenIva: false, tasaBcv: prep.tasaBcv,
    },
    items: prep.items,
    pago: prep.pago,
    // Fecha de emisión: el mediodía del papel. Número y control: los del papel (no gastan la serie electrónica).
    at: papel,
    numeracion: { numero: prep.numero, numeroControl: prep.control },
    extra: {
      contingencia: {
        fechaPapel: prep.fecha, registradaEl: caracasIso(at), motivo: datos.motivo ?? null,
        foto: { nombre: String(datos.foto.nombre).trim(), tamano: Number(datos.foto.tamano), sha256: prep.sha },
        corregidos: Number(datos.corregidos) || 0,
      },
    },
  })
  // La firma, el acuse y la huella son de hoy: la factura se emitió en papel el día del talonario, se registra ahora.
  firmarYGuardar(store, doc, cert, at, 'BIOMETRIA_APP')
  bitacora(store, 'REGISTRAR_CONTINGENCIA', 'OK', doc.emisor.rif, at)
  return doc
}

// --- Retenciones del IVA: el comprador agente de retención (grupo 8 del Figma, pantallas 38–43) ---
// Reglas (guía de IVA, notas/guias-iva-apacuana.html):
//   - Solo retiene el agente de retención: aquí, un contribuyente `especial` del DIRECTORIO, sobre las facturas
//     que RECIBE. El proveedor no hace nada: recibe el comprobante (y la notificación).
//   - Se retiene sobre el IVA (no sobre el total): 75 % general o 100 % (casos de la norma). El IVA es el NETO de la
//     factura con sus notas al emitir el comprobante (factura + ND − NC, sin la NC de una anulación). Una nota posterior
//     no lo recalcula: la factura queda `porRevisar` (la retención adicional por ND y la revisión por NC quedan fuera).
//   - Una factura con comprobante no se anula (FACTURA_CON_RETENCION): se corrige con una nota.
//   - Número de 14 caracteres AAAAMM + secuencial de 8 dígitos, del período (Caracas) en que se emite.
//     Supuesto: el secuencial es uno por agente y no se reinicia cada mes.
//   - No se retiene dos veces la misma factura ni una anulada (NO_APLICA). Decisión del usuario: se sigue el Figma y las
//     exentas o sin IVA también quedan PENDIENTE y llevan comprobante por Bs. 0,00 (pantallas 39 y 41).
//   - Supuesto: el comprobante se emite sobre facturas; sus notas solo cuentan para el IVA neto.
//   - Se firma en lote con un solo QR (`POST /api/v1/firmas` EMITIR_RETENCIONES) y la biometría del registro.
//     El comprobante se firma con la llave del agente (ECDSA SHA-256 sobre su JSON); no lleva XML ni acuse.
// La factura retenida gana `retencion` {comprobanteId, numero, porcentaje, montoRetenido, fechaEmision, agenteRif}
// (como `anulacion`), y el comprobante queda accesible para los libros (grupo 7) desde el agente y desde el proveedor.
const PORCENTAJES_RETENCION = [75, 100]
export const RECORDATORIO_RETENCION_HORAS = 24
const QR_RETENCION = 'https://declaraciones.seniat.gob.ve/verificar-retencion'

function almacenRetenciones(store) {
  store.retenciones ??= { comprobantes: new Map(), lotes: new Map() }
  return store.retenciones
}

function agenteDeRetencion(rif) {
  validarRif(rif)
  const c = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(rif))
  if (!c?.especial) {
    throw regla('NO_ES_AGENTE_RETENCION', `El RIF ${String(rif).trim().toUpperCase()} no es agente de retención del IVA: solo retiene el contribuyente especial designado.`)
  }
  return c
}

// Las notas de la factura (ND suman, NC restan). La NC de una anulación no cuenta: la factura anulada no se retiene.
function notasDe(store, fac) {
  return [...store.docs.values()]
    .filter((d) => (d.tipo === 'NOTA_DEBITO' || d.tipo === 'NOTA_CREDITO') && d.referencia?.id === fac.id && d.motivo !== MOTIVO_NC_ANULACION)
    .sort((a, b) => a.fechaEmision.localeCompare(b.fechaEmision))
}

/** IVA neto de la factura con sus notas hasta `hasta` (ISO; todas si no se indica): factura + ND − NC. */
function ivaNetoDe(store, fac, hasta = null) {
  const notas = notasDe(store, fac).filter((n) => !hasta || n.fechaEmision <= hasta)
  const ivaNotas = r2(notas.reduce((s, n) => s + (n.tipo === 'NOTA_DEBITO' ? 1 : -1) * n.totales.ivaTotal, 0))
  return { ivaNotas, ivaNeto: r2(fac.totales.ivaTotal + ivaNotas), notas }
}

// Decisión del usuario: se sigue el Figma y una factura sin IVA neto también lleva comprobante, por Bs. 0,00.
const retener = (iva, porcentaje) => r2(Math.max(0, iva) * porcentaje / 100)

/** Notas emitidas después del comprobante: no se recalcula, la retención queda «por revisar». */
const notasPosteriores = (store, fac) => (fac.retencion ? notasDe(store, fac).filter((n) => n.fechaEmision > fac.retencion.fechaEmision) : [])

function estadoRetencion(store, fac) {
  if (fac.estado === 'ANULADO') return { estado: 'NO_APLICA', motivo: 'FACTURA_ANULADA' }
  if (fac.retencion) return { estado: 'EMITIDA', motivo: null }
  return { estado: 'PENDIENTE', motivo: null }
}

function vistaFacturaRetencion(store, fac) {
  const agente = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(fac.receptor.rif))
  const { estado, motivo } = agente?.especial ? estadoRetencion(store, fac) : { estado: 'NO_APLICA', motivo: 'RECEPTOR_NO_AGENTE' }
  const { ivaNotas, ivaNeto } = ivaNetoDe(store, fac)
  const posteriores = notasPosteriores(store, fac)
  return {
    facturaId: fac.id, numero: fac.numero, numeroControl: fac.numeroControl, fechaEmision: fac.fechaEmision,
    emisor: { rif: fac.emisor.rif, nombre: fac.emisor.nombre }, receptorRif: fac.receptor.rif,
    total: fac.totales.total, ivaTotal: fac.totales.ivaTotal, ivaNotas, ivaNeto,
    estado, motivoNoAplica: motivo, comprobante: fac.retencion ?? null,
    porRevisar: posteriores.length > 0, notasPosteriores: posteriores.map((n) => ({ id: n.id, tipo: n.tipo, numero: n.numero, fechaEmision: n.fechaEmision })),
  }
}

/** El estado de una factura (para el detalle, del agente o del proveedor). Supuesto: sin control de partes, como el resto del mock. */
function retencionDeFactura(store, id) {
  const fac = store.docs.get(id)
  if (!fac) throw noEncontrado('La factura no existe.')
  if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'La retención del IVA se consulta sobre una factura.')
  return vistaFacturaRetencion(store, fac)
}

/** Las facturas que recibió el agente, la más reciente primero, con su estado de retención. */
function listarRetencionesAgente(store, agenteRif) {
  if (vacio(agenteRif)) throw regla('FILTRO_REQUERIDO', 'Indique el RIF del agente de retención (agenteRif).')
  const agente = agenteDeRetencion(agenteRif)
  const facturas = [...store.docs.values()]
    .filter((d) => d.tipo === 'FACTURA' && rifKey(d.receptor.rif) === rifKey(agente.rif))
    .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))
    .map((fac) => vistaFacturaRetencion(store, fac))
  return {
    agenteRif: agente.rif, agenteNombre: agente.nombre, porcentajes: PORCENTAJES_RETENCION,
    recordatorioCadaHoras: RECORDATORIO_RETENCION_HORAS,
    pendientes: facturas.filter((f) => f.estado === 'PENDIENTE').length,
    facturas,
  }
}

function prepararRetenciones(store, datos) {
  const campos = exigirCampos(datos, ['agenteRif', 'porcentaje'])
  if (!Array.isArray(datos?.facturaIds) || datos.facturaIds.length === 0) campos.facturaIds = 'debe traer al menos una factura'
  siHayCampos(campos)
  const porcentaje = Number(datos.porcentaje)
  if (!PORCENTAJES_RETENCION.includes(porcentaje)) throw regla('PORCENTAJE_INVALIDO', 'El porcentaje de retención solo puede ser 75 (general) o 100.')
  const agente = agenteDeRetencion(datos.agenteRif)
  const facturas = [...new Set(datos.facturaIds)].map((id) => {
    const fac = store.docs.get(id)
    if (!fac) throw noEncontrado(`La factura ${id} no existe.`)
    const de = `La factura ${fac.numero} de ${fac.emisor.nombre}`
    if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'El comprobante de retención solo se emite sobre una factura.')
    if (rifKey(fac.receptor.rif) !== rifKey(agente.rif)) throw regla('RECEPTOR_DISTINTO', `${de} no la recibió ${agente.nombre}: solo retiene quien compra.`)
    if (fac.retencion) throw regla('RETENCION_YA_EMITIDA', `${de} ya tiene el comprobante de retención Nº ${fac.retencion.numero}.`)
    if (fac.estado === 'ANULADO') throw regla('FACTURA_ANULADA', `${de} está anulada: no se retiene.`)
    return fac
  })
  const ivaTotal = r2(facturas.reduce((s, f) => s + ivaNetoDe(store, f).ivaNeto, 0))
  const totalRetenido = r2(facturas.reduce((s, f) => s + retener(ivaNetoDe(store, f).ivaNeto, porcentaje), 0))
  return {
    emisorRif: agente.rif, agente, facturas, porcentaje,
    resumen: { tipo: 'RETENCIONES', receptorNombre: agente.nombre, receptorRif: agente.rif, totalPagar: totalRetenido, cantidad: facturas.length, porcentaje, ivaTotal },
  }
}

function emitirComprobante(store, { agente, fac, porcentaje, cert, at, loteId, metodo }) {
  const local = new Date(at.getTime() - 4 * 3600e3)
  const anio = local.getUTCFullYear()
  const mes = local.getUTCMonth() + 1
  const secuencial = siguiente(store, `${rifKey(agente.rif)}|RETENCION_IVA`)
  const t = fac.totales
  const fecha = caracasIso(at)
  // Sobre el IVA neto en el momento de emitirlo: las notas posteriores no lo cambian (quedan «por revisar»).
  const { ivaNotas, ivaNeto, notas } = ivaNetoDe(store, fac, fecha)
  const retenido = retener(ivaNeto, porcentaje)
  const comprobante = {
    id: randomUUID(),
    tipo: 'COMPROBANTE_RETENCION_IVA',
    numero: `${anio}${String(mes).padStart(2, '0')}${String(secuencial).padStart(8, '0')}`,
    fechaEmision: fecha,
    periodo: { anio, mes },
    porcentaje,
    agente: { rif: agente.rif, nombre: agente.nombre, domicilio: agente.domicilio, telefono: agente.telefono, correo: agente.correo, especial: true },
    proveedor: { ...fac.emisor },
    factura: {
      id: fac.id, numero: fac.numero, numeroControl: fac.numeroControl, fechaEmision: fac.fechaEmision,
      totalCompra: t.total, comprasExentas: t.montoExento, baseImponible: r2(t.baseGeneral + t.baseReducida),
      alicuotas: [['G', t.baseGeneral, t.ivaGeneral], ['R', t.baseReducida, t.ivaReducida]]
        .filter(([, base]) => base > 0)
        .map(([alicuota, base, iva]) => ({ alicuota, tasa: ALICUOTAS[alicuota].tasa * 100, base, iva })),
      ivaTotal: t.ivaTotal,
      notas: notas.map((n) => ({ id: n.id, tipo: n.tipo, numero: n.numero, fechaEmision: n.fechaEmision, iva: n.totales.ivaTotal })),
      ivaNotas,
      ivaNeto,
    },
    montoRetenido: retenido,
    ivaAPagarProveedor: r2(Math.max(0, ivaNeto) - retenido),
    loteId,
    notificacion: { proveedorRif: fac.emisor.rif, correo: fac.emisor.correo ?? null, fecha },
  }
  const contenido = JSON.stringify(comprobante)
  comprobante.firma = { certificado: cert.serie, firmante: cert.titular, metodo, fecha }
  comprobante.firmaDigital = createSign('SHA256').update(contenido).sign(store.llaves.get(rifKey(cert.rif)).privateKey, 'base64')
  comprobante.huella = sha256(contenido).toString('hex').toUpperCase()
  comprobante.qrUrl = `${QR_RETENCION}?numero=${comprobante.numero}&rif=${encodeURIComponent(agente.rif)}`
  almacenRetenciones(store).comprobantes.set(comprobante.id, comprobante)
  fac.retencion = { comprobanteId: comprobante.id, numero: comprobante.numero, porcentaje, montoRetenido: retenido, fechaEmision: fecha, agenteRif: agente.rif }
  bitacora(store, 'FIRMA_RETENCION', 'OK', agente.rif, at)
  return comprobante
}

function ejecutarRetenciones(store, { agente, facturas, porcentaje }, datos, cert, at, metodo = 'BIOMETRIA_APP') {
  const id = randomUUID()
  const comprobantes = facturas.map((fac) => emitirComprobante(store, { agente, fac, porcentaje, cert, at, loteId: id, metodo }))
  const lote = {
    id, agenteRif: agente.rif, porcentaje, fecha: caracasIso(at), cantidad: comprobantes.length,
    ivaTotal: r2(comprobantes.reduce((s, c) => s + c.factura.ivaNeto, 0)),
    totalRetenido: r2(comprobantes.reduce((s, c) => s + c.montoRetenido, 0)),
    comprobanteIds: comprobantes.map((c) => c.id),
  }
  almacenRetenciones(store).lotes.set(id, lote)
  return lote
}

OPERACIONES_FIRMA.EMITIR_RETENCIONES = { preparar: prepararRetenciones, ejecutar: ejecutarRetenciones }

// eslint-disable-next-line no-unused-vars
const resumenComprobante = ({ firmaDigital, ...resto }) => resto

function vistaLote(store, lote) {
  const { comprobantes } = almacenRetenciones(store)
  return { ...lote, comprobantes: lote.comprobanteIds.map((id) => resumenComprobante(comprobantes.get(id))) }
}

/** Comprobantes emitidos por un agente o recibidos por un proveedor, el más reciente primero; `periodo` AAAAMM opcional. */
function listarComprobantes(store, { agenteRif, proveedorRif, periodo }) {
  if (vacio(agenteRif) && vacio(proveedorRif)) throw regla('FILTRO_REQUERIDO', 'Indique el RIF del agente (agenteRif) o del proveedor (proveedorRif).')
  if (!vacio(periodo) && !/^\d{6}$/.test(periodo)) throw regla('PERIODO_INVALIDO', 'El período va como AAAAMM, por ejemplo 202610.')
  return [...almacenRetenciones(store).comprobantes.values()]
    .filter((c) => (vacio(agenteRif) || rifKey(c.agente.rif) === rifKey(agenteRif))
      && (vacio(proveedorRif) || rifKey(c.proveedor.rif) === rifKey(proveedorRif))
      && (vacio(periodo) || `${c.periodo.anio}${String(c.periodo.mes).padStart(2, '0')}` === periodo))
    .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision) || b.numero.localeCompare(a.numero))
    .map(resumenComprobante)
}

function manejarRetenciones(store, { method, path, query }) {
  if (method !== 'GET' || !path.startsWith('/api/v1/retenciones/')) return null
  let m
  if (path === '/api/v1/retenciones/facturas') return listarRetencionesAgente(store, query?.get('agenteRif'))
  if ((m = path.match(/^\/api\/v1\/retenciones\/facturas\/([\w-]+)$/))) return retencionDeFactura(store, m[1])
  if (path === '/api/v1/retenciones/comprobantes') {
    return listarComprobantes(store, { agenteRif: query?.get('agenteRif'), proveedorRif: query?.get('proveedorRif'), periodo: query?.get('periodo') })
  }
  if ((m = path.match(/^\/api\/v1\/retenciones\/comprobantes\/([\w-]+)$/))) {
    const c = almacenRetenciones(store).comprobantes.get(m[1])
    if (!c) throw noEncontrado('El comprobante de retención no existe.')
    return resumenComprobante(c)
  }
  if ((m = path.match(/^\/api\/v1\/retenciones\/lotes\/([\w-]+)$/))) {
    const lote = almacenRetenciones(store).lotes.get(m[1])
    if (!lote) throw noEncontrado('El lote de comprobantes no existe.')
    return vistaLote(store, lote)
  }
  return null
}

/**
 * Retenciones con el contrato REAL del core que lee la app (`/api/v1/me/retenciones/**` detrás de
 * `/api/invoicing/withholdings/**`): estado por documento recibido, emisión con PIN o firma del teléfono, lista de
 * comprobantes del agente o del proveedor, uno solo, su XML y el TXT de la forma 35. Se arma sobre los comprobantes
 * del mock (uno por factura; las notas posteriores quedan «por revisar» dentro del comprobante de su factura).
 * Devuelve `{status, json|body, type, headers}` o `null` si la ruta no es de esta familia.
 */
export function retencionesDelCore(store, { method, path, query, body }, rif, at = new Date()) {
  const m = path.match(/^\/api\/invoicing\/withholdings(?:\/(documents|txt)|\/([\w-]+)(?:\/(xml))?)?$/)
  if (!m) return null
  const [, fijo, id, sufijo] = m
  const instance = path.replace('/api/invoicing/withholdings', '/api/v1/me/retenciones')
  const NO_STORE = { 'Cache-Control': 'no-store' }
  const err = (e) => ({ ...problem(e, instance), headers: NO_STORE })
  const comprobantes = almacenRetenciones(store).comprobantes
  const pct = (n) => String(n).padStart(2, '0')
  const vista = (c) => {
    const f = c.factura
    const lineas = f.alicuotas.map((a) => ({
      alicuota: a.alicuota, baseImponible: a.base, porcentajeAlicuota: a.tasa, impuesto: a.iva, retenido: r2(a.iva * c.porcentaje / 100),
    }))
    return {
      id: c.id, numero: c.numero, fechaEmision: c.fechaEmision, fechaEntrega: c.notificacion?.fecha ?? null,
      agente: { rif: c.agente.rif, nombre: c.agente.nombre }, proveedor: { rif: c.proveedor.rif, nombre: c.proveedor.nombre },
      documentoId: f.id, tipoDocumento: '01', numeroDocumento: f.numero, numeroControl: f.numeroControl ?? null,
      fechaDocumento: f.fechaEmision.slice(0, 10), facturaAfectada: null, comprobanteAfectado: null,
      totalDocumento: f.totalCompra, montoExento: f.comprasExentas, porcentaje: c.porcentaje,
      lineas, impuestoTotal: f.ivaNeto, retenidoTotal: c.montoRetenido,
      huella: c.huella, metodoFirma: c.firma.metodo, serieCertificado: c.firma.certificado,
      numeroControlComprobante: `00-${c.numero.slice(-8)}`, qrUrl: c.qrUrl,
      rangoControl: { desde: `00-${c.numero.slice(-8)}`, hasta: `00-${c.numero.slice(-8)}`, generadoEn: c.fechaEmision },
      leyendas: ['Este comprobante se emite conforme a la Providencia Administrativa SNAT/2025/000054.'],
    }
  }
  try {
    const agente = () => agenteDeRetencion(rif)

    if (method === 'GET' && fijo === 'documents') {
      agente()
      const docs = [...store.docs.values()]
        .filter((d) => ['FACTURA', 'NOTA_DEBITO', 'NOTA_CREDITO'].includes(d.tipo) && rifKey(d.receptor.rif) === rifKey(rif))
        .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))
        .map((d) => {
          if (d.tipo === 'FACTURA') {
            if (d.estado === 'ANULADO') return { documentoId: d.id, estado: 'NO_APLICA' }
            if (d.retencion) return { documentoId: d.id, estado: 'EMITIDO', comprobanteId: d.retencion.comprobanteId, numeroComprobante: d.retencion.numero }
            return { documentoId: d.id, estado: 'PENDIENTE' }
          }
          const fac = d.referencia ? store.docs.get(d.referencia.id) : null
          // El comprobante de la factura ya recoge la nota; sin comprobante, la nota espera a su factura.
          return { documentoId: d.id, estado: fac?.retencion ? 'NO_APLICA' : 'ESPERA_FACTURA' }
        })
      return { status: 200, json: docs, headers: NO_STORE }
    }

    if (method === 'GET' && fijo === 'txt') {
      agente()
      const periodo = query?.get('periodo')
      if (!/^\d{6}$/.test(String(periodo ?? '')) || Number(periodo.slice(4)) < 1 || Number(periodo.slice(4)) > 12) {
        throw regla('PERIODO_INVALIDO', 'El período va como AAAAMM, por ejemplo 202610.')
      }
      const q = query?.get('quincena')
      if (q && q !== '1' && q !== '2') throw regla('QUINCENA_INVALIDA', 'La quincena es 1 (del 1 al 15) o 2 (del 16 al fin de mes).')
      // Forma 35: una línea por comprobante, separada por tabuladores.
      const filas = [...comprobantes.values()]
        .filter((c) => rifKey(c.agente.rif) === rifKey(rif) && `${c.periodo.anio}${pct(c.periodo.mes)}` === periodo)
        .filter((c) => !q || (q === '1') === (Number(c.fechaEmision.slice(8, 10)) <= 15))
        .sort((a, b) => a.fechaEmision.localeCompare(b.fechaEmision))
        .map((c) => [
          rifKey(c.agente.rif), periodo, c.fechaEmision.slice(0, 10), 'C', '01', rifKey(c.proveedor.rif), c.factura.numero.replace(/\D/g, ''),
          (c.factura.numeroControl ?? '').replace(/\D/g, ''), c.factura.totalCompra.toFixed(2), c.factura.baseImponible.toFixed(2),
          c.montoRetenido.toFixed(2), '0', c.numero, c.factura.comprasExentas.toFixed(2), String(c.factura.alicuotas[0]?.tasa ?? 0), '0',
        ].join('\t'))
      return {
        status: 200, type: 'text/plain; charset=utf-8', body: filas.join('\r\n') + (filas.length ? '\r\n' : ''),
        headers: { ...NO_STORE, 'Content-Disposition': `attachment; filename="retenciones-${periodo}${q ? `-q${q}` : ''}.txt"` },
      }
    }

    if (method === 'GET' && !fijo && !id) {
      const rol = query?.get('rol')
      if (rol !== 'EMITIDOS' && rol !== 'RECIBIDOS') throw regla('FILTRO_REQUERIDO', 'Indique el rol: EMITIDOS o RECIBIDOS.')
      if (rol === 'EMITIDOS') agente()
      const parte = rol === 'EMITIDOS' ? 'agente' : 'proveedor'
      const lista = [...comprobantes.values()]
        .filter((c) => rifKey(c[parte].rif) === rifKey(rif))
        .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision) || b.numero.localeCompare(a.numero))
        .map(vista)
      return { status: 200, json: lista, headers: NO_STORE }
    }

    if (method === 'GET' && id) {
      const c = comprobantes.get(id)
      if (!c || (rifKey(c.agente.rif) !== rifKey(rif) && rifKey(c.proveedor.rif) !== rifKey(rif))) throw new ReglaNegocio(404, 'NO_ENCONTRADO', 'El comprobante de retención no existe.')
      if (sufijo === 'xml') {
        const v = vista(c)
        const xml = `<?xml version="1.0" encoding="UTF-8"?>\n<ComprobanteRetencionIVA numero="${v.numero}" fechaEmision="${v.fechaEmision}">\n`
          + `  <Agente rif="${v.agente.rif}" nombre="${v.agente.nombre}"/>\n  <Proveedor rif="${v.proveedor.rif}" nombre="${v.proveedor.nombre}"/>\n`
          + `  <Documento tipo="${v.tipoDocumento}" numero="${v.numeroDocumento}" control="${v.numeroControl ?? ''}" fecha="${v.fechaDocumento}" total="${v.totalDocumento.toFixed(2)}"/>\n`
          + v.lineas.map((l) => `  <Linea alicuota="${l.alicuota}" porcentaje="${l.porcentajeAlicuota}" base="${l.baseImponible.toFixed(2)}" impuesto="${l.impuesto.toFixed(2)}" retenido="${l.retenido.toFixed(2)}"/>\n`).join('')
          + `  <Totales porcentajeRetencion="${v.porcentaje}" impuesto="${v.impuestoTotal.toFixed(2)}" retenido="${v.retenidoTotal.toFixed(2)}"/>\n`
          + `  <Firma metodo="${v.metodoFirma}" certificado="${v.serieCertificado}" huella="${v.huella}"/>\n</ComprobanteRetencionIVA>\n`
        return { status: 200, type: 'application/xml; charset=utf-8', body: xml, headers: NO_STORE }
      }
      return { status: 200, json: vista(c), headers: NO_STORE }
    }

    if (method === 'POST' && !fijo && !id) {
      const ag = agente()
      const campos = {}
      if (vacio(body?.documentoId)) campos.documentoId = 'es obligatorio'
      const conPin = !vacio(body?.pin)
      if (!conPin && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
      if (body?.porcentaje != null && ![75, 100].includes(Number(body.porcentaje))) campos.porcentaje = 'solo 75 o 100'
      siHayCampos(campos)
      const fac = store.docs.get(body.documentoId)
      if (!fac || rifKey(fac.receptor.rif) !== rifKey(ag.rif)) throw new ReglaNegocio(404, 'NO_ENCONTRADO', 'El documento no existe.')
      if (fac.tipo !== 'FACTURA') throw regla('ESPERA_FACTURA', 'El comprobante se emite sobre la factura: la nota queda incluida en el de su factura.')
      if (fac.estado === 'ANULADO') throw regla('FACTURA_ANULADA', `La factura ${fac.numero} está anulada: no se retiene.`)
      if (fac.retencion) {
        // El documento ya tiene su comprobante: se devuelve el mismo (idempotente).
        return { status: 200, json: vista(comprobantes.get(fac.retencion.comprobanteId)), headers: NO_STORE }
      }
      const cert = certificadoActivo(store, ag.rif, at)
      if (conPin) verificarPin(store, cert, body.pin, at)
      // El core decide 75 % o 100 % por el padrón (la demo: 75 %); el agente solo puede subir a 100.
      const porcentaje = Number(body.porcentaje ?? 75)
      const c = emitirComprobante(store, { agente: ag, fac, porcentaje, cert, at, loteId: null, metodo: conPin ? 'PIN' : 'BIOMETRIA_APP' })
      return { status: 201, json: vista(c), headers: { ...NO_STORE, Location: `/api/invoicing/withholdings/${c.id}` } }
    }
  } catch (e) {
    return err(e)
  }
  return null
}

// Semilla del grupo 8. Manufacturas Aragua (agente) gana certificado y 16 compras a 6 proveedores (sep–oct), que se
// suman a las 8 facturas que ya le emitió Mariana. Los comprobantes de septiembre salen el 1-oct y los de los primeros
// días de octubre el 8-oct; el resto queda pendiente. EMPRESA JURÍDICA S.A. (especial) también le retiene a Mariana,
// para que ella tenga comprobantes recibidos (libro de ventas, grupo 7). Todo determinista.
function sembrarRetenciones(store, { facturar, emitidas }) {
  const ARAGUA = DIRECTORIO[1]
  const EMPRESA = DIRECTORIO[6]
  const VALENCIA = { rif: 'J-40871234-2', nombre: 'CONSULTORES ASOCIADOS VALENCIA C.A.', domicilio: 'AV. BOLÍVAR NORTE, CC LA GRANJA, LOCAL 12, VALENCIA, CARABOBO', telefono: '(0241) 555-5267', correo: 'facturacion@consultoresasociadosvalencia.example.test' }
  const CARIBE = { rif: 'J-40123987-6', nombre: 'TECNOLOGÍA Y SISTEMAS CARIBE C.A.', domicilio: 'AV. PRINCIPAL DE LOS RUICES, EDIF. CARIBE, PISO 3, LOS RUICES, CARACAS, MIRANDA', telefono: '(0212) 555-4410', correo: 'ventas@sistemascaribe.example.test' }
  const MARQUES = { rif: 'J-30765432-1', nombre: 'FERRETERÍA EL MARQUÉS C.A.', domicilio: 'AV. BOLÍVAR, LOCAL 5, CENTRO, MARACAY, ARAGUA', telefono: '(0243) 555-7788', correo: 'ventas@ferreteriaelmarques.example.test' }
  const EDITORIAL = { rif: 'J-40345678-9', nombre: 'EDITORIAL CARABOBO C.A.', domicilio: 'AV. BOLÍVAR NORTE, EDIF. CARABOBO, PISO 2, VALENCIA, CARABOBO', telefono: '(0241) 555-3412', correo: 'ventas@editorialcarabobo.example.test' }
  const ANDINAS = { rif: 'J-41987321-5', nombre: 'SOLUCIONES LOGÍSTICAS ANDINAS C.A.', domicilio: 'ZONA INDUSTRIAL LOS CURRITOS, GALPÓN 7, MÉRIDA, MÉRIDA', telefono: '(0274) 555-7710', correo: 'cobranzas@logisticasandinas.example.test' }
  const FORTALEZA = { rif: 'J-30234876-9', nombre: 'SEGUROS LA FORTALEZA C.A.', domicilio: 'AV. URDANETA, TORRE FINANCIERA PISO 8, LOCAL 8-B, EL SILENCIO, LIBERTADOR, DISTRITO CAPITAL', telefono: '(0212) 555-5656', correo: 'facturacion@seguroslafortaleza.example.test' }
  const certificar = (p, at, serie) => crearCertificado(store, {
    rif: p.rif, nombre: p.nombre, correo: p.correo, pin: PIN_SEMILLA, pinConfirmacion: PIN_SEMILLA, aceptaCustodia: true,
  }, at, serie)
  ;[VALENCIA, CARIBE, MARQUES].forEach((p, i) => certificar(p, new Date(Date.UTC(2026, 6, 20 + i, 14))))
  certificar(ARAGUA, new Date(Date.UTC(2026, 7, 20, 14)), 'FE-2026-474E4A5F')
  certificar(EMPRESA, new Date(Date.UTC(2026, 7, 21, 14)), 'FE-2026-2B7C10D4')

  const COMPRAS = [
    [VALENCIA, [{ descripcion: 'Servicio de vigilancia', precio: 57027, alicuota: 'G' }, { descripcion: 'Servicio de limpieza', precio: 23617, alicuota: 'G' }]],
    [CARIBE, [{ descripcion: 'Licencias de software de gestión (anual)', precio: 88450, alicuota: 'G' }, { descripcion: 'Soporte técnico mensual', precio: 21380, alicuota: 'G' }]],
    [MARQUES, [{ descripcion: 'Herramientas y repuestos', precio: 42115.5, alicuota: 'G' }, { descripcion: 'Tornillería y fijaciones', precio: 9870, alicuota: 'G' }]],
    [EDITORIAL, [{ descripcion: 'Manuales técnicos impresos', precio: 12600, alicuota: 'E' }]],
    [ANDINAS, [{ descripcion: 'Flete Maracay–Valencia', precio: 31250, alicuota: 'G' }, { descripcion: 'Seguro de carga', precio: 4800, alicuota: 'G' }]],
    [FORTALEZA, [{ descripcion: 'Póliza de seguro de la planta (cuota)', precio: 61540, alicuota: 'G' }]],
  ]
  const receptor = { ...ARAGUA, especial: true }
  for (let i = 0; i < 16; i++) {
    const [emisor, base] = COMPRAS[i % COMPRAS.length]
    const items = base.map((it, k) => ({ ...it, cantidad: 1 + ((i + k) % 4 === 0 ? 1 : 0) }))
    // La editorial vende libros (exentos); su última factura trae además un servicio gravado.
    if (emisor === EDITORIAL && i > 10) items.push({ descripcion: 'Encuadernación de manuales', cantidad: 1, precio: 7400, alicuota: 'G' })
    const pago = i % 5 === 4
      ? { formaPago: 'DIVISAS' }
      : { formaPago: 'BOLIVARES' }
    const at = new Date(Date.UTC(2026, 8, 3, 13 + (i % 6), (i * 13) % 60) + Math.round(i * 3.6 * 24) * 3600e3)
    facturar({ emisor, receptor, items, lugarEmision: i % 2 ? 'Valencia' : 'Maracay', tasaBcv: 650, ...pago }, at)
  }

  // Comprobantes ya emitidos, firmados con la app como los del flujo real (sin pasar por el QR).
  const lote = (agente, filtro, porcentaje, at) => {
    const facturas = [...store.docs.values()]
      .filter((d) => d.tipo === 'FACTURA' && rifKey(d.receptor.rif) === rifKey(agente.rif) && estadoRetencion(store, d).estado === 'PENDIENTE' && filtro(d))
      .sort((a, b) => a.fechaEmision.localeCompare(b.fechaEmision))
    if (!facturas.length) return null
    return ejecutarRetenciones(store, { agente, facturas, porcentaje }, null, store.certs.get(rifKey(agente.rif)), at)
  }
  const antes = (iso) => (d) => d.fechaEmision < iso
  const lotes = [
    lote(ARAGUA, antes('2026-10-01'), 75, new Date(Date.UTC(2026, 9, 1, 14, 20))),
    lote(ARAGUA, antes('2026-10-05'), 75, new Date(Date.UTC(2026, 9, 8, 15, 5))),
  ]
  // Una NC posterior al comprobante (20-oct) sobre la primera compra a Valencia: su retención queda «por revisar».
  const primeraValencia = [...store.docs.values()]
    .filter((d) => d.tipo === 'FACTURA' && rifKey(d.emisor.rif) === rifKey(VALENCIA.rif) && rifKey(d.receptor.rif) === rifKey(ARAGUA.rif))
    .sort((a, b) => a.fechaEmision.localeCompare(b.fechaEmision))[0]
  emitirNota(store, primeraValencia.id, 'NOTA_CREDITO', {
    emisorRif: VALENCIA.rif, motivo: 'Descuento posterior', items: [{ descripcion: 'Descuento por servicio de vigilancia incompleto', cantidad: 1, precio: 5700, alicuota: 'G' }], pin: PIN_SEMILLA,
  }, null, new Date(Date.UTC(2026, 9, 20, 15)))
  // Empresa Jurídica: la primera factura de Mariana al 75 % y la segunda al 100 % (supuesto: el portal se lo indicó).
  const deMarianaAEmpresa = emitidas.filter((d) => rifKey(d.receptor.rif) === rifKey(EMPRESA.rif))
  if (deMarianaAEmpresa.length >= 2) {
    lotes.push(lote(EMPRESA, (d) => d.id === deMarianaAEmpresa[0].id, 75, new Date(Date.UTC(2026, 9, 2, 13, 30))))
    lotes.push(lote(EMPRESA, (d) => d.id === deMarianaAEmpresa[1].id, 100, new Date(Date.UTC(2026, 9, 2, 13, 35))))
  }
  return { comprobantes: almacenRetenciones(store).comprobantes.size, lotesRetencion: lotes.filter(Boolean).length }
}

// --- Libros de compra y venta y cierre del período (grupo 7 del Figma, pantallas 35–37) ---
// Reglas (guía de IVA, notas/guias-iva-apacuana.html; Reglamento de la Ley del IVA, arts. 72 y 73; Ley del IVA, art. 38):
//   - Decisión: los libros se calculan en el mock al vuelo, a partir de los documentos y los comprobantes de retención
//     (no hay asientos guardados): así nunca se descuadran con lo emitido y el cierre guarda el resumen del servidor.
//   - Libro de ventas: facturas y notas EMITIDAS por el RIF, por fecha de emisión, más los comprobantes de retención que
//     le ENTREGARON como proveedor (por la fecha del comprobante).
//   - Libro de compras: facturas y notas RECIBIDAS, por fecha de recepción (en el canal digital se recibe al emitirse:
//     el mock usa la fecha de emisión), más los comprobantes que EMITIÓ como agente (las retenciones practicadas).
//   - Las proformas no entran. Las notas de crédito restan (montos negativos) y las de débito suman.
//   - Una factura anulada se queda en su período con sus montos, marcada `anulada`, y la NC «Anulación de la operación»
//     la compensa (Figma 22: «En los libros queda marcada "Anulada", junto a su nota»). Nada se borra.
//   - Columnas por alícuota: exento, exonerado, no sujeto, base e IVA 16 %, base e IVA 8 % e IVA retenido. El core solo
//     tiene G, R y E: exonerado y no sujeto quedan en 0. El IGTF no entra (grava el pago, no la venta): el total con
//     IVA es `totales.total`, no `totalPagar`.
//   - Resumen («Lo que declaras»): cuota = débito − crédito − crédito a favor del mes anterior. Si sale negativa, la cuota
//     es 0 y el excedente pasa al mes siguiente. Luego se descuentan, hasta la cuota, las retenciones del mes (los
//     comprobantes del libro de ventas) y las de meses anteriores; las que sobran pasan al mes siguiente.
//     Saldo a pagar = cuota − retenciones descontadas.
//   - Arrastre: del mes anterior cerrado, lo que guardó su cierre; si no está cerrado, lo que dicen hoy sus libros
//     (hacia atrás hasta el primer mes con movimiento).
//   - Cierre: solo de un período terminado (PERIODO_EN_CURSO), con movimiento (PERIODO_SIN_MOVIMIENTO: anterior al
//     primero del RIF) y una vez (PERIODO_YA_CERRADO); guarda el resumen (`declarado`) con lo registrado hasta ese
//     momento. Lo que se registre después en un período cerrado (acuse posterior al cierre, p. ej. una factura de
//     contingencia) sale `posteriorAlCierre`, cambia el resumen de hoy y el período pide una declaración sustitutiva.
//   - Supuesto: no se exige cerrar los meses en orden.
const LIBROS = { ventas: 'VENTAS', compras: 'COMPRAS' }
const COLUMNAS_LIBRO = ['total', 'exento', 'exonerado', 'noSujeto', 'base16', 'iva16', 'base8', 'iva8', 'retenido']

function almacenLibros(store) {
  store.libros ??= { cierres: new Map() }
  return store.libros
}

const periodoDe = (iso) => `${iso.slice(0, 4)}${iso.slice(5, 7)}`
const cierreKey = (rif, periodo) => `${rifKey(rif)}|${periodo}`
const cierreDe = (store, rif, periodo) => almacenLibros(store).cierres.get(cierreKey(rif, periodo)) ?? null

function periodoAnterior(periodo) {
  const anio = Number(periodo.slice(0, 4))
  const mes = Number(periodo.slice(4))
  return mes === 1 ? `${anio - 1}12` : `${anio}${String(mes - 1).padStart(2, '0')}`
}

function validarPeriodo(periodo) {
  const mes = Number(String(periodo ?? '').slice(4))
  if (!/^\d{6}$/.test(String(periodo ?? '')) || mes < 1 || mes > 12) throw regla('PERIODO_INVALIDO', 'El período va como AAAAMM, por ejemplo 202610.')
  return String(periodo)
}

const sinCeroNegativo = (x) => r2(x) || 0
const montosVacios = () => Object.fromEntries(COLUMNAS_LIBRO.map((c) => [c, 0]))

function montosDocumento(d) {
  const t = d.totales
  const s = d.tipo === 'NOTA_CREDITO' ? -1 : 1
  return {
    ...montosVacios(),
    total: sinCeroNegativo(s * t.total), exento: sinCeroNegativo(s * t.montoExento),
    base16: sinCeroNegativo(s * t.baseGeneral), iva16: sinCeroNegativo(s * t.ivaGeneral),
    base8: sinCeroNegativo(s * t.baseReducida), iva8: sinCeroNegativo(s * t.ivaReducida),
  }
}

const marcarPosterior = (cierre, registradoEl) => Boolean(cierre && registradoEl > cierre.cerradoEl)

/** Los asientos de un libro y período, por fecha (el Nº es el orden en el libro). */
function asientosDe(store, rif, libro, periodo) {
  const cierre = cierreDe(store, rif, periodo)
  const [campo, otro] = libro === 'VENTAS' ? ['emisor', 'receptor'] : ['receptor', 'emisor']
  // Lista cerrada: la orden de entrega y la guía comparten el control de la factura pero no van al libro.
  const docs = [...store.docs.values()]
    .filter((d) => ['FACTURA', 'NOTA_CREDITO', 'NOTA_DEBITO'].includes(d.tipo) && rifKey(d[campo].rif) === rifKey(rif) && periodoDe(d.fechaEmision) === periodo)
    .map((d) => {
      const registradoEl = d.registradoEl ?? d.acuse?.fechaRecepcion ?? d.fechaEmision
      return {
        id: d.id, clase: 'DOCUMENTO', tipo: d.tipo, numero: d.numero, numeroControl: d.numeroControl, fecha: d.fechaEmision, registradoEl,
        contraparte: { rif: d[otro].rif, nombre: d[otro].nombre },
        afecta: d.referencia ? { id: d.referencia.id, numero: d.referencia.numero } : null,
        anulada: d.estado === 'ANULADO', notaDeAnulacion: d.tipo === 'NOTA_CREDITO' && d.motivo === MOTIVO_NC_ANULACION,
        posteriorAlCierre: marcarPosterior(cierre, registradoEl),
        montos: montosDocumento(d),
      }
    })
  // En ventas, los comprobantes que recibió como proveedor; en compras, los que emitió como agente.
  const [parte, contra] = libro === 'VENTAS' ? ['proveedor', 'agente'] : ['agente', 'proveedor']
  const comprobantes = [...almacenRetenciones(store).comprobantes.values()]
    .filter((c) => rifKey(c[parte].rif) === rifKey(rif) && periodoDe(c.fechaEmision) === periodo)
    .map((c) => ({
      id: c.id, clase: 'COMPROBANTE_RETENCION', tipo: 'COMPROBANTE_RETENCION', numero: c.numero, numeroControl: null,
      fecha: c.fechaEmision, registradoEl: c.fechaEmision,
      contraparte: { rif: c[contra].rif, nombre: c[contra].nombre },
      afecta: { id: c.factura.id, numero: c.factura.numero },
      anulada: false, notaDeAnulacion: false,
      posteriorAlCierre: marcarPosterior(cierre, c.fechaEmision),
      montos: { ...montosVacios(), retenido: c.montoRetenido },
    }))
  return [...docs, ...comprobantes]
    .sort((a, b) => a.fecha.localeCompare(b.fecha) || a.numero.localeCompare(b.numero))
    .map((a, i) => ({ n: i + 1, ...a }))
}

const totalesDe = (asientos) => Object.fromEntries(COLUMNAS_LIBRO.map((c) => [c, sinCeroNegativo(asientos.reduce((s, a) => s + a.montos[c], 0))]))

/** El primer período con movimiento del RIF (documentos o comprobantes), para acotar el arrastre. */
function primerPeriodo(store, rif) {
  const fechas = [
    ...[...store.docs.values()].filter((d) => d.tipo !== 'PROFORMA' && (rifKey(d.emisor.rif) === rifKey(rif) || rifKey(d.receptor.rif) === rifKey(rif))).map((d) => d.fechaEmision),
    ...[...almacenRetenciones(store).comprobantes.values()].filter((c) => rifKey(c.agente.rif) === rifKey(rif) || rifKey(c.proveedor.rif) === rifKey(rif)).map((c) => c.fechaEmision),
  ]
  return fechas.length ? periodoDe(fechas.sort()[0]) : null
}

// `hasta` (ISO): solo lo registrado hasta esa fecha. El cierre lo usa para que lo declarado no lleve lo que llegue después.
function calcularResumen(store, rif, periodo, primero, hasta = null) {
  const registrado = (a) => !hasta || a.registradoEl <= hasta
  const ventas = asientosDe(store, rif, 'VENTAS', periodo).filter(registrado)
  const compras = asientosDe(store, rif, 'COMPRAS', periodo).filter(registrado)
  const tv = totalesDe(ventas)
  const tc = totalesDe(compras)
  const previo = periodoAnterior(periodo)
  let arrastre = { excedenteCredito: 0, excedenteRetenciones: 0 }
  if (primero && previo >= primero) arrastre = cierreDe(store, rif, previo)?.resumen ?? calcularResumen(store, rif, previo, primero)
  const debitoFiscal = r2(tv.iva16 + tv.iva8)
  const creditoFiscal = r2(tc.iva16 + tc.iva8)
  const creditoMesAnterior = arrastre.excedenteCredito
  const neto = r2(debitoFiscal - creditoFiscal - creditoMesAnterior)
  const cuota = sinCeroNegativo(Math.max(0, neto))
  const retencionesMes = tv.retenido
  const retencionesAnteriores = arrastre.excedenteRetenciones
  const disponibles = r2(retencionesMes + retencionesAnteriores)
  const retencionesDescontadas = r2(Math.min(cuota, disponibles))
  return {
    debitoFiscal, creditoFiscal, creditoMesAnterior, cuota, excedenteCredito: sinCeroNegativo(Math.max(0, -neto)),
    retencionesMes, retencionesAnteriores, retencionesDescontadas, excedenteRetenciones: r2(disponibles - retencionesDescontadas),
    saldoAPagar: r2(cuota - retencionesDescontadas),
    asientos: { ventas: ventas.length, compras: compras.length },
  }
}

const periodoTerminado = (periodo, at) => periodo < periodoDe(caracasIso(at))

function vistaPeriodo(store, rif, periodo, at = new Date()) {
  validarRif(rif)
  validarPeriodo(periodo)
  const cierre = cierreDe(store, rif, periodo)
  const resumen = calcularResumen(store, rif, periodo, primerPeriodo(store, rif))
  const posteriores = [...asientosDe(store, rif, 'VENTAS', periodo), ...asientosDe(store, rif, 'COMPRAS', periodo)].filter((a) => a.posteriorAlCierre).length
  return {
    rif: String(rif).trim().toUpperCase(), periodo, estado: cierre ? 'CERRADO' : 'ABIERTO', terminado: periodoTerminado(periodo, at),
    cerradoEl: cierre?.cerradoEl ?? null, posterioresAlCierre: posteriores, requiereSustitutiva: posteriores > 0,
    resumen, declarado: cierre?.resumen ?? null,
  }
}

function vistaLibro(store, rif, libro, periodo) {
  validarRif(rif)
  validarPeriodo(periodo)
  const asientos = asientosDe(store, rif, libro, periodo)
  const cierre = cierreDe(store, rif, periodo)
  return {
    rif: String(rif).trim().toUpperCase(), libro, periodo, estado: cierre ? 'CERRADO' : 'ABIERTO', cerradoEl: cierre?.cerradoEl ?? null,
    cantidad: asientos.length, totales: totalesDe(asientos), asientos,
  }
}

/**
 * Libro de ventas o de compras con el contrato REAL del core (`GET /api/v1/me/libros/ventas|compras`), el que lee la app
 * del teléfono (SalesBookDto / PurchasesBookDto): un renglón por alícuota de cada documento, con el total y el exento solo
 * en el primero; las notas de crédito en negativo. Se arma con los documentos del store; el mock no emite la alícuota
 * adicional (16 % + 15 %), así que esa columna va en cero.
 */
/**
 * Las casillas de la forma 99030 (declaración de IVA) del período, con las mismas cuentas de la web.
 * Contrato propuesto (19-dic) para GET /api/invoicing/books/forma-99030?periodo=AAAAMM: { rif, periodo, casillas: { "42": 1000.5, ... } }
 * con los montos en bolívares. Las casillas que este facturador no llena (exportación, importaciones, prorrata,
 * sustitutivas, percepciones) van en 0. Solo consulta: presentar la declaración es otra fase.
 */
export function forma99030Del(store, rif, periodo) {
  validarRif(rif)
  validarPeriodo(periodo)
  // Se arma con los mismos renglones que los libros del core (libroDelCore): la planilla y los libros nunca se contradicen.
  const totalesDeLibro = (libro) => {
    const rows = libroDelCore(store, rif, libro, periodo).renglones
    const de = (a, campo) => r2(rows.filter((r) => r.alicuota === a).reduce((x, r) => x + r[campo], 0))
    return {
      exento: r2(rows.reduce((x, r) => x + r.exentas, 0)), exonerado: 0, noSujeto: 0,
      base16: de(16, 'baseImponible'), iva16: de(16, 'impuesto'), base8: de(8, 'baseImponible'), iva8: de(8, 'impuesto'),
      retenido: r2(rows.reduce((x, r) => x + r.ivaRetenido, 0)),
    }
  }
  const tv = totalesDeLibro('VENTAS')
  const tc = totalesDeLibro('COMPRAS')
  const previo = periodoAnterior(periodo)
  const primero = primerPeriodo(store, rif)
  const arrastre = primero && previo >= primero
    ? (cierreDe(store, rif, previo)?.resumen ?? calcularResumen(store, rif, previo, primero))
    : { excedenteCredito: 0, excedenteRetenciones: 0 }
  const sinIva = (t) => r2(t.exento + t.exonerado + t.noSujeto)
  const c = {}
  // Débitos fiscales (ventas).
  c[40] = sinIva(tv); c[41] = 0
  c[42] = tv.base16; c[43] = tv.iva16; c[442] = 0; c[452] = 0; c[443] = tv.base8; c[453] = tv.iva8
  c[46] = r2(c[40] + c[41] + c[42] + c[442] + c[443]); c[47] = r2(c[43] + c[452] + c[453])
  c[48] = 0; c[80] = 0; c[49] = r2(c[47] + c[48] - c[80])
  // Créditos fiscales (compras).
  c[30] = sinIva(tc); c[31] = 0; c[32] = 0; c[312] = 0; c[322] = 0; c[313] = 0; c[323] = 0
  c[33] = tc.base16; c[34] = tc.iva16; c[332] = 0; c[342] = 0; c[333] = tc.base8; c[343] = tc.iva8
  c[35] = r2(c[30] + c[31] + c[312] + c[313] + c[33] + c[332] + c[333])
  c[36] = r2(c[32] + c[322] + c[323] + c[34] + c[342] + c[343])
  c[70] = c[36]; c[37] = 0; c[71] = r2(c[70] + c[37])
  c[20] = arrastre.excedenteCredito; c[21] = 0; c[81] = 0; c[38] = 0; c[82] = 0
  c[39] = r2(c[71] + c[20] - c[21] - c[81] + c[38] - c[82])
  // Cuota, retenciones y total a pagar.
  c[53] = Math.max(r2(c[49] - c[39]), 0); c[60] = Math.max(r2(c[39] - c[49]), 0)
  c[22] = 0; c[51] = 0; c[24] = 0
  c[78] = Math.max(r2(c[53] - (c[22] + c[51] + c[24])), 0)
  c[54] = arrastre.excedenteRetenciones; c[66] = tv.retenido; c[72] = 0; c[73] = 0
  c[74] = r2(c[54] + c[66] + c[72] - c[73] - c[51])
  c[55] = Math.min(c[74], c[78]); c[67] = Math.max(r2(c[74] - c[55]), 0); c[56] = Math.max(r2(c[78] - c[55]), 0)
  c[57] = 0; c[68] = 0; c[75] = 0; c[76] = 0; c[77] = 0; c[58] = 0; c[69] = 0
  c[90] = Math.max(r2(c[56] - c[58]), 0)
  return { rif: String(rif).trim().toUpperCase(), periodo, casillas: Object.fromEntries(Object.entries(c).map(([k, v]) => [k, sinCeroNegativo(v)])) }
}

const almacenDeclaraciones = (store) => (store.declaraciones ??= { lista: new Map(), idem: new Map(), seq: 0 })
const declaracionKey = (rif, periodo) => `${rifKey(rif)}|${periodo}`

/** La declaración que vale hoy del mes: la última que no quedó anulada. */
function declaracionVigente(store, rif, periodo) {
  const lista = almacenDeclaraciones(store).lista.get(declaracionKey(rif, periodo)) ?? []
  return [...lista].reverse().find((d) => d.estado !== 'ANULADA') ?? null
}

const vistaDeclaracion = (d) => ({
  id: d.id, periodo: d.periodo, forma: d.forma ?? '99030', estado: d.estado, montoAPagar: d.montoAPagar,
  fechaPresentacion: d.fechaPresentacion, numeroPlanilla: d.numeroPlanilla, sustitutiva: d.sustitutiva,
})

const mesTerminado = (periodo, at) => periodo < periodoDe(caracasIso(at))

/**
 * Declaración de IVA del mes (propuesta C2, 19-dic): lo que el core diría de ella.
 * GET /api/invoicing/declarations/vat?periodo=AAAAMM → { periodo, declaracion, puedePresentar, puedeSustituir, motivo }.
 * Las reglas (mes terminado, ya presentada, hay cambios que sustituir) las decide este "core", no la app.
 */
export function declaracionIvaDel(store, rif, periodo, at = new Date()) {
  validarRif(rif)
  validarPeriodo(periodo)
  const vigente = declaracionVigente(store, rif, periodo)
  const terminado = mesTerminado(periodo, at)
  const actual = forma99030Del(store, rif, periodo).casillas[90]
  return {
    periodo,
    declaracion: vigente ? vistaDeclaracion(vigente) : null,
    puedePresentar: terminado && !vigente,
    puedeSustituir: terminado && !!vigente && r2(actual) !== r2(vigente.montoAPagar),
    motivo: terminado ? null : 'El mes todavía no termina: la declaración de IVA se presenta cuando cierra.',
  }
}

/**
 * POST /api/invoicing/declarations/vat. Cuerpo: { periodo, montoAPagar (lo que se vio y firmó), sustitutiva, pin | firmaDispositivo }.
 * Con Idempotency-Key repite la misma declaración. Rechaza: mes sin terminar, ya presentada, monto distinto al de los libros
 * (MONTO_DESACTUALIZADO) y sustitutiva sin cambios. Una sustitutiva deja anulada la anterior.
 */
export function presentarDeclaracionIva(store, rif, body, key, at = new Date()) {
  validarRif(rif)
  const campos = {}
  if (!/^\d{6}$/.test(String(body?.periodo ?? ''))) campos.periodo = 'es obligatorio (AAAAMM)'
  if (typeof body?.montoAPagar !== 'number') campos.montoAPagar = 'es obligatorio'
  const conPin = !vacio(body?.pin)
  if (!conPin && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const periodo = validarPeriodo(body.periodo)
  const almacen = almacenDeclaraciones(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  // Como el core: con la misma Idempotency-Key responde la declaración ya presentada, sin comparar el cuerpo.
  if (llave && almacen.idem.has(llave)) return vistaDeclaracion(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La declaración firmada con el teléfono necesita la cabecera Idempotency-Key.')
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  if (!mesTerminado(periodo, at)) throw regla('PERIODO_NO_TERMINADO', 'El mes todavía no termina: la declaración de IVA se presenta cuando cierra.')
  const vigente = declaracionVigente(store, rif, periodo)
  const sustitutiva = body.sustitutiva === true
  if (vigente && !sustitutiva) throw regla('DECLARACION_YA_PRESENTADA', 'Este mes ya tiene una declaración presentada.')
  if (!vigente && sustitutiva) throw regla('SIN_DECLARACION_ORIGINAL', 'No hay una declaración presentada que sustituir.')
  const actual = forma99030Del(store, rif, periodo).casillas[90]
  if (r2(body.montoAPagar) !== r2(actual)) throw regla('MONTO_DESACTUALIZADO', 'El total a pagar cambió: vuelve a abrir la planilla y revísalo.')
  if (vigente && r2(actual) === r2(vigente.montoAPagar)) throw regla('SUSTITUTIVA_SIN_CAMBIOS', 'Los libros no cambiaron desde la declaración presentada.')
  if (vigente) vigente.estado = 'ANULADA'
  almacen.seq += 1
  const d = {
    id: randomUUID(), periodo, estado: actual > 0 ? 'PENDIENTE_PAGO' : 'SIN_PAGO', montoAPagar: r2(actual),
    fechaPresentacion: caracasIso(at), numeroPlanilla: `99030-${periodo}-${String(almacen.seq).padStart(6, '0')}`, sustitutiva,
  }
  const k = declaracionKey(rif, periodo)
  almacen.lista.set(k, [...(almacen.lista.get(k) ?? []), d])
  if (llave) almacen.idem.set(llave, d)
  store.bitacora.push({ operacion: 'DECLARACION_IVA', resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaDeclaracion(d)
}

/** Los comprobantes que el agente emitió en la quincena (1 = del 1 al 15, 2 = del 16 al fin), como el TXT de la forma 35. */
function comprobantesDeQuincena(store, rif, periodo, quincena) {
  return [...almacenRetenciones(store).comprobantes.values()]
    .filter((c) => rifKey(c.agente.rif) === rifKey(rif) && `${c.periodo.anio}${String(c.periodo.mes).padStart(2, '0')}` === periodo)
    .filter((c) => (quincena === 1) === (Number(c.fechaEmision.slice(8, 10)) <= 15))
}

function validarQuincena(q) {
  const n = Number(q)
  if (n !== 1 && n !== 2) throw regla('QUINCENA_INVALIDA', 'La quincena es 1 (del 1 al 15) o 2 (del 16 al fin de mes).')
  return n
}

/** La quincena ya pasó: la 1.ª termina el día 15; la 2.ª, con el mes. */
function quincenaTerminada(periodo, quincena, at) {
  const hoy = caracasIso(at)
  const actual = periodoDe(hoy)
  if (periodo !== actual) return periodo < actual
  return quincena === 1 && Number(hoy.slice(8, 10)) > 15
}

const claveQuincena = (periodo, quincena) => `${periodo}-q${quincena}`

/**
 * Forma 35 (retenciones de IVA) de una quincena (propuesta C3, 19-dic): lo que el core diría de ella, solo para agentes.
 * GET /api/invoicing/declarations/withholdings?periodo=AAAAMM&quincena=1|2
 *   → { periodo, quincena, comprobantes, totalRetenido, declaracion, puedePresentar, puedeSustituir, motivo }.
 */
export function declaracionRetencionesDel(store, rif, periodo, quincena, at = new Date()) {
  agenteDeRetencion(rif)
  validarPeriodo(periodo)
  const q = validarQuincena(quincena)
  const lista = comprobantesDeQuincena(store, rif, periodo, q)
  const total = r2(lista.reduce((x, c) => x + c.montoRetenido, 0))
  const vigente = declaracionVigente(store, rif, claveQuincena(periodo, q))
  const terminada = quincenaTerminada(periodo, q, at)
  const cambio = !!vigente && (vigente.comprobantes !== lista.length || r2(vigente.montoAPagar) !== total)
  let motivo = null
  if (!terminada) motivo = 'La quincena todavía no termina: la forma 35 se presenta cuando cierra.'
  else if (!lista.length && !vigente) motivo = 'No hay comprobantes de retención en esta quincena.'
  return {
    periodo, quincena: q, comprobantes: lista.length, totalRetenido: total,
    declaracion: vigente ? vistaDeclaracion(vigente) : null,
    puedePresentar: terminada && !vigente && lista.length > 0,
    puedeSustituir: terminada && cambio,
    motivo,
  }
}

/**
 * POST /api/invoicing/declarations/withholdings. Cuerpo: { periodo, quincena, comprobantes, montoRetenido, sustitutiva, pin | firmaDispositivo }.
 * Con Idempotency-Key repite la misma declaración. Rechaza: quincena sin terminar, sin comprobantes, ya presentada, cifras distintas
 * a las de hoy (MONTO_DESACTUALIZADO) y sustitutiva sin cambios. Una sustitutiva deja anulada la anterior.
 */
export function presentarDeclaracionRetenciones(store, rif, body, key, at = new Date()) {
  agenteDeRetencion(rif)
  const campos = {}
  if (!/^\d{6}$/.test(String(body?.periodo ?? ''))) campos.periodo = 'es obligatorio (AAAAMM)'
  if (![1, 2].includes(Number(body?.quincena))) campos.quincena = 'es 1 o 2'
  if (typeof body?.montoRetenido !== 'number') campos.montoRetenido = 'es obligatorio'
  if (!Number.isInteger(body?.comprobantes)) campos.comprobantes = 'es obligatorio'
  const conPin = !vacio(body?.pin)
  if (!conPin && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const periodo = validarPeriodo(body.periodo)
  const q = validarQuincena(body.quincena)
  const almacen = almacenDeclaraciones(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  if (llave && almacen.idem.has(llave)) return vistaDeclaracion(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La declaración firmada con el teléfono necesita la cabecera Idempotency-Key.')
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  if (!quincenaTerminada(periodo, q, at)) throw regla('QUINCENA_NO_TERMINADA', 'La quincena todavía no termina: la forma 35 se presenta cuando cierra.')
  const lista = comprobantesDeQuincena(store, rif, periodo, q)
  if (!lista.length) throw regla('SIN_COMPROBANTES', 'No hay comprobantes de retención en esta quincena.')
  const total = r2(lista.reduce((x, c) => x + c.montoRetenido, 0))
  const clave = claveQuincena(periodo, q)
  const vigente = declaracionVigente(store, rif, clave)
  const sustitutiva = body.sustitutiva === true
  if (vigente && !sustitutiva) throw regla('DECLARACION_YA_PRESENTADA', 'Esta quincena ya tiene una forma 35 presentada.')
  if (!vigente && sustitutiva) throw regla('SIN_DECLARACION_ORIGINAL', 'No hay una forma 35 presentada que sustituir.')
  if (body.comprobantes !== lista.length || r2(body.montoRetenido) !== total) throw regla('MONTO_DESACTUALIZADO', 'Los comprobantes de la quincena cambiaron: vuelve a abrirla y revísalos.')
  if (vigente && vigente.comprobantes === lista.length && r2(vigente.montoAPagar) === total) throw regla('SUSTITUTIVA_SIN_CAMBIOS', 'Los comprobantes no cambiaron desde la forma 35 presentada.')
  if (vigente) vigente.estado = 'ANULADA'
  almacen.seq += 1
  const d = {
    id: randomUUID(), periodo, estado: total > 0 ? 'PENDIENTE_PAGO' : 'SIN_PAGO', montoAPagar: total, comprobantes: lista.length, forma: '35',
    fechaPresentacion: caracasIso(at), numeroPlanilla: `35-${periodo}-${q}-${String(almacen.seq).padStart(6, '0')}`, sustitutiva,
  }
  const k = declaracionKey(rif, clave)
  almacen.lista.set(k, [...(almacen.lista.get(k) ?? []), d])
  if (llave) almacen.idem.set(llave, d)
  store.bitacora.push({ operacion: 'DECLARACION_RETENCIONES', resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaDeclaracion(d)
}

/** Las facturas del contribuyente con IGTF cobrado (pago en divisas), en la quincena. Una factura anulada no cuenta. */
function facturasConIgtf(store, rif, periodo, quincena) {
  return [...store.docs.values()].filter((d) => d.tipo === 'FACTURA' && d.estado !== 'ANULADO' && rifKey(d.emisor.rif) === rifKey(rif)
    && d.totales?.igtf > 0 && periodoDe(d.fechaEmision) === periodo && (quincena === 1) === (Number(d.fechaEmision.slice(8, 10)) <= 15))
}

/** Quien nunca cobró IGTF no es perceptor en la demo (el core real lo decide por la designación del contribuyente). */
function percibeIgtf(store, rif) {
  return [...store.docs.values()].some((d) => d.tipo === 'FACTURA' && rifKey(d.emisor.rif) === rifKey(rif) && d.totales?.igtf > 0)
}

function planillaIgtf(store, rif, periodo, quincena) {
  const lista = facturasConIgtf(store, rif, periodo, quincena)
  const impuesto = r2(lista.reduce((x, d) => x + d.totales.igtf, 0))
  const items = lista.length
    ? [{ descripcion: 'Pagos en divisas', alicuota: 3, cantidadOperaciones: lista.length, baseImponible: r2(lista.reduce((x, d) => x + d.totales.igtf / 0.03, 0)) }]
    : []
  return { operaciones: lista.length, impuesto, items }
}

/**
 * Forma 99021 (IGTF) de una quincena (propuesta C4, 19-dic): la planilla que el core armaría con las facturas emitidas.
 * GET /api/invoicing/declarations/igtf?periodo=AAAAMM&quincena=1|2
 *   → { periodo, quincena, items: [{ descripcion, alicuota, cantidadOperaciones, baseImponible }], impuesto, declaracion,
 *       puedePresentar, puedeComplementar, motivo }. Las notas de crédito no restan en la demo.
 */
export function declaracionIgtfDel(store, rif, periodo, quincena, at = new Date()) {
  validarRif(rif)
  validarPeriodo(periodo)
  const q = validarQuincena(quincena)
  if (!percibeIgtf(store, rif)) throw regla('NO_PERCIBE_IGTF', 'El contribuyente no percibe el impuesto a las grandes transacciones financieras.')
  const p = planillaIgtf(store, rif, periodo, q)
  const vigente = declaracionVigente(store, rif, `igtf-${claveQuincena(periodo, q)}`)
  const terminada = quincenaTerminada(periodo, q, at)
  const cambio = !!vigente && (vigente.comprobantes !== p.operaciones || r2(vigente.montoAPagar) !== p.impuesto)
  let motivo = null
  if (!terminada) motivo = 'La quincena todavía no termina: el IGTF se declara cuando cierra.'
  else if (!p.operaciones && !vigente) motivo = 'No hay operaciones con IGTF en esta quincena.'
  return {
    periodo, quincena: q, items: p.items, impuesto: p.impuesto,
    declaracion: vigente ? vistaDeclaracion(vigente) : null,
    puedePresentar: terminada && !vigente && p.operaciones > 0,
    puedeComplementar: terminada && cambio,
    motivo,
  }
}

/**
 * POST /api/invoicing/declarations/igtf. Cuerpo: { periodo, quincena, cantidadOperaciones, impuesto, complementaria, pin | firmaDispositivo }.
 * Con Idempotency-Key repite la misma declaración. Rechaza: quincena sin terminar, sin operaciones, ya presentada, cifras distintas
 * a las de hoy (MONTO_DESACTUALIZADO) y complementaria sin cambios. Una complementaria deja anulada la anterior.
 */
export function presentarDeclaracionIgtf(store, rif, body, key, at = new Date()) {
  validarRif(rif)
  const campos = {}
  if (!/^\d{6}$/.test(String(body?.periodo ?? ''))) campos.periodo = 'es obligatorio (AAAAMM)'
  if (![1, 2].includes(Number(body?.quincena))) campos.quincena = 'es 1 o 2'
  if (typeof body?.impuesto !== 'number') campos.impuesto = 'es obligatorio'
  if (!Number.isInteger(body?.cantidadOperaciones)) campos.cantidadOperaciones = 'es obligatorio'
  const conPin = !vacio(body?.pin)
  if (!conPin && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const periodo = validarPeriodo(body.periodo)
  const q = validarQuincena(body.quincena)
  if (!percibeIgtf(store, rif)) throw regla('NO_PERCIBE_IGTF', 'El contribuyente no percibe el impuesto a las grandes transacciones financieras.')
  const almacen = almacenDeclaraciones(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  if (llave && almacen.idem.has(llave)) return vistaDeclaracion(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La declaración firmada con el teléfono necesita la cabecera Idempotency-Key.')
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  if (!quincenaTerminada(periodo, q, at)) throw regla('QUINCENA_NO_TERMINADA', 'La quincena todavía no termina: el IGTF se declara cuando cierra.')
  const p = planillaIgtf(store, rif, periodo, q)
  if (!p.operaciones) throw regla('SIN_OPERACIONES', 'No hay operaciones con IGTF en esta quincena.')
  const clave = `igtf-${claveQuincena(periodo, q)}`
  const vigente = declaracionVigente(store, rif, clave)
  const complementaria = body.complementaria === true
  if (vigente && !complementaria) throw regla('DECLARACION_YA_PRESENTADA', 'Esta quincena ya tiene una declaración del IGTF presentada.')
  if (!vigente && complementaria) throw regla('SIN_DECLARACION_ORIGINAL', 'No hay una declaración presentada que complementar.')
  if (body.cantidadOperaciones !== p.operaciones || r2(body.impuesto) !== p.impuesto) throw regla('MONTO_DESACTUALIZADO', 'Las facturas de la quincena cambiaron: vuelve a abrirla y revísalas.')
  if (vigente && vigente.comprobantes === p.operaciones && r2(vigente.montoAPagar) === p.impuesto) throw regla('SUSTITUTIVA_SIN_CAMBIOS', 'Las facturas no cambiaron desde la declaración presentada.')
  if (vigente) vigente.estado = 'ANULADA'
  almacen.seq += 1
  const d = {
    id: randomUUID(), periodo, estado: p.impuesto > 0 ? 'PENDIENTE_PAGO' : 'SIN_PAGO', montoAPagar: p.impuesto, comprobantes: p.operaciones, forma: '99021',
    fechaPresentacion: caracasIso(at), numeroPlanilla: `99021-${periodo}-${q}-${String(almacen.seq).padStart(6, '0')}`, sustitutiva: complementaria,
  }
  const k = declaracionKey(rif, clave)
  almacen.lista.set(k, [...(almacen.lista.get(k) ?? []), d])
  if (llave) almacen.idem.set(llave, d)
  store.bitacora.push({ operacion: 'DECLARACION_IGTF', resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaDeclaracion(d)
}

// --- Retención de ISLR (propuesta C5, 19-dic): el comprador retiene sobre un documento recibido. Decreto 1.808. ---
// GET  /api/invoicing/withholdings/islr/documents/{id}                       → estado, beneficiario, conceptos, comprobante
// GET  /api/invoicing/withholdings/islr/documents/{id}/calculation?concepto=&porcentaje= → base, %, bruto, sustraendo, retenido
// POST /api/invoicing/withholdings/islr { documentoId, concepto, porcentaje, retenido, pin | firmaDispositivo } + Idempotency-Key
// El core decide: quién retiene (la demo deja a cualquier contribuyente con documentos recibidos; el real, por designación), la base (el
// subtotal sin IVA), el sustraendo (83,3334 UT × % solo persona natural residente al 1 % o 3 %) y la numeración AAAAMM-000000.
const UT_BS = 43
const CONCEPTOS_ISLR = [
  { codigo: '053', descripcion: 'Honorarios profesionales', porcentajes: [1, 3, 5] },
  { codigo: '055', descripcion: 'Servicios de contratistas', porcentajes: [1, 2] },
  { codigo: '071', descripcion: 'Fletes', porcentajes: [1, 3] },
]

function almacenIslr(store) {
  store.islr ??= { comprobantes: new Map(), porDocumento: new Map(), idem: new Map(), seq: 0 }
  return store.islr
}

/** Persona del beneficiario según la letra del RIF: V/E natural residente, J/G jurídica domiciliada, P natural no residente. */
const personaIslr = (rif) => ({ V: 'PNR', E: 'PNR', J: 'PJD', G: 'PJD', P: 'PNNR' })[rifKey(rif)[0]] ?? 'PJD'

function documentoParaIslr(store, rif, id) {
  const d = store.docs.get(id)
  if (!d || rifKey(d.receptor?.rif) !== rifKey(rif) || d.tipo === 'PROFORMA') throw noEncontrado('El documento no existe.')
  return d
}

function calculoIslr(doc, concepto, porcentaje) {
  const c = CONCEPTOS_ISLR.find((x) => x.codigo === String(concepto))
  if (!c || !c.porcentajes.includes(Number(porcentaje))) throw regla('CONCEPTO_NO_VALIDO', 'Ese concepto o porcentaje no está permitido.')
  const pct = Number(porcentaje)
  const base = r2(doc.totales?.subtotal ?? 0)
  const bruto = r2(base * pct / 100)
  const sustraendo = personaIslr(doc.emisor.rif) === 'PNR' && (pct === 1 || pct === 3) ? r2(UT_BS * 83.3334 * pct / 100) : 0
  return { concepto: c, base, porcentaje: pct, bruto, sustraendo, retenido: bruto > sustraendo ? r2(bruto - sustraendo) : 0 }
}

const vistaComprobanteIslr = (c) => ({
  id: c.id, numero: c.numero, fechaEmision: c.fechaEmision, concepto: { codigo: c.concepto.codigo, descripcion: c.concepto.descripcion },
  beneficiario: c.beneficiario, base: c.base, porcentaje: c.porcentaje, bruto: c.bruto, sustraendo: c.sustraendo, retenido: c.retenido,
})

export function retencionIslrDe(store, rif, documentoId) {
  validarRif(rif)
  const d = documentoParaIslr(store, rif, documentoId)
  const emitido = almacenIslr(store).porDocumento.get(d.id)
  const aplica = d.estado !== 'ANULADO' && d.tipo === 'FACTURA' && (d.totales?.subtotal ?? 0) > 0
  return {
    documentoId: d.id,
    documento: { numero: d.numero, fecha: d.fechaEmision, base: d.totales?.subtotal ?? 0 },
    estado: emitido ? 'EMITIDO' : aplica ? 'PENDIENTE' : 'NO_APLICA',
    beneficiario: { rif: d.emisor.rif, nombre: d.emisor.nombre },
    conceptos: CONCEPTOS_ISLR,
    comprobante: emitido ? vistaComprobanteIslr(emitido) : null,
    motivo: aplica || emitido ? null : 'Solo las facturas emitidas con base imponible llevan retención de ISLR.',
  }
}

export function calculoRetencionIslr(store, rif, documentoId, concepto, porcentaje) {
  validarRif(rif)
  const c = calculoIslr(documentoParaIslr(store, rif, documentoId), concepto, porcentaje)
  return { base: c.base, porcentaje: c.porcentaje, bruto: c.bruto, sustraendo: c.sustraendo, retenido: c.retenido }
}

export function emitirRetencionIslr(store, rif, body, key, at = new Date()) {
  validarRif(rif)
  const campos = {}
  if (vacio(body?.documentoId)) campos.documentoId = 'es obligatorio'
  if (vacio(body?.concepto)) campos.concepto = 'es obligatorio'
  if (!Number.isInteger(body?.porcentaje)) campos.porcentaje = 'es obligatorio'
  if (typeof body?.retenido !== 'number') campos.retenido = 'es obligatorio'
  if (vacio(body?.pin) && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const almacen = almacenIslr(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  if (llave && almacen.idem.has(llave)) return vistaComprobanteIslr(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'El comprobante firmado con el teléfono necesita la cabecera Idempotency-Key.')
  const doc = documentoParaIslr(store, rif, body.documentoId)
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  if (retencionIslrDe(store, rif, doc.id).estado === 'EMITIDO') throw regla('RETENCION_YA_EMITIDA', 'Este documento ya tiene un comprobante de retención de ISLR.')
  if (retencionIslrDe(store, rif, doc.id).estado === 'NO_APLICA') throw regla('SIN_RETENCION', 'Este documento no lleva retención de ISLR.')
  const c = calculoIslr(doc, body.concepto, body.porcentaje)
  if (r2(body.retenido) !== c.retenido) throw regla('MONTO_DESACTUALIZADO', 'El cálculo cambió: vuelve a elegir el concepto y revísalo.')
  if (c.retenido <= 0) throw regla('SIN_MONTO_A_RETENER', 'Con este concepto y porcentaje el sustraendo cubre la retención.')
  almacen.seq += 1
  const periodo = caracasIso(at).slice(0, 7).replace('-', '')
  const comprobante = {
    id: randomUUID(), numero: `${periodo}-${String(almacen.seq).padStart(6, '0')}`, fechaEmision: caracasIso(at), concepto: c.concepto,
    beneficiario: { rif: doc.emisor.rif, nombre: doc.emisor.nombre }, base: c.base, porcentaje: c.porcentaje, bruto: c.bruto, sustraendo: c.sustraendo, retenido: c.retenido,
  }
  almacen.comprobantes.set(comprobante.id, comprobante)
  almacen.porDocumento.set(doc.id, comprobante)
  if (llave) almacen.idem.set(llave, comprobante)
  store.bitacora.push({ operacion: 'RETENCION_ISLR', resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaComprobanteIslr(comprobante)
}

// --- Aporte DPP, forma 99019 (propuesta C6, 19-dic): Impuesto para la Protección de las Pensiones, mensual. ---
// GET  /api/invoicing/declarations/dpp?periodo=AAAAMM                 → { periodo, declaracion, puedePresentar, extemporanea, motivo }
// POST /api/invoicing/declarations/dpp/calculation { periodo, numeroEmpleados, sueldosDeclarados? }
//        → { moneda, salarioMinimoDivisa, tasaCambio, numeroEmpleados, baseMinima, sueldosDeclarados, baseImponible, alicuota, impuesto, motivo }
// POST /api/invoicing/declarations/dpp { periodo, numeroEmpleados, sueldosDeclarados?, impuesto, pin | firmaDispositivo } + Idempotency-Key
// El core decide: base mínima = salario mínimo en divisa × tasa del último día del mes × empleados; base imponible = la mayor entre esa
// y los sueldos declarados; impuesto = base × alícuota; mínimo Bs. 1. La demo deja a cualquiera declarar (el core real, a quien tenga nómina).
const DPP_SALARIO_MINIMO_DIVISA = 130
const DPP_TASA = 62.41
const DPP_ALICUOTA = 9

function dppTerminado(periodo, at) {
  return periodo < periodoDe(caracasIso(at))
}

/** Extemporánea si ya pasó el día 15 del mes siguiente (plazo orientativo de la demo). */
function dppExtemporaneo(periodo, at) {
  const hoy = caracasIso(at)
  const sig = Number(periodo.slice(4)) === 12 ? `${Number(periodo.slice(0, 4)) + 1}01` : String(Number(periodo) + 1)
  const actual = periodoDe(hoy)
  return actual > sig || (actual === sig && Number(hoy.slice(8, 10)) > 15)
}

function calculoDpp(periodo, empleados, sueldos) {
  if (!Number.isInteger(empleados) || empleados <= 0) throw regla('EMPLEADOS_INVALIDOS', 'El número de empleados debe ser mayor que cero.')
  const baseMinima = r2(DPP_SALARIO_MINIMO_DIVISA * DPP_TASA * empleados)
  const declarados = typeof sueldos === 'number' && sueldos > 0 ? r2(sueldos) : null
  const baseImponible = Math.max(baseMinima, declarados ?? 0)
  const impuesto = r2(baseImponible * DPP_ALICUOTA / 100)
  return {
    moneda: 'USD', salarioMinimoDivisa: DPP_SALARIO_MINIMO_DIVISA, tasaCambio: DPP_TASA, numeroEmpleados: empleados, baseMinima,
    sueldosDeclarados: declarados, baseImponible, alicuota: DPP_ALICUOTA, impuesto,
    motivo: impuesto < 1 ? 'El monto a pagar debe ser al menos Bs. 1 para registrar la declaración.' : null,
  }
}

export function declaracionDppDel(store, rif, periodo, at = new Date()) {
  validarRif(rif)
  validarPeriodo(periodo)
  const vigente = declaracionVigente(store, rif, `dpp-${periodo}`)
  const terminado = dppTerminado(periodo, at)
  return {
    periodo, declaracion: vigente ? vistaDeclaracion(vigente) : null,
    puedePresentar: terminado && !vigente,
    extemporanea: !vigente && terminado && dppExtemporaneo(periodo, at),
    motivo: terminado ? null : 'El mes todavía no termina: el aporte se declara cuando cierra.',
  }
}

export function calcularDeclaracionDpp(store, rif, body) {
  validarRif(rif)
  validarPeriodo(body?.periodo)
  return calculoDpp(body?.periodo, body?.numeroEmpleados, body?.sueldosDeclarados)
}

export function presentarDeclaracionDpp(store, rif, body, key, at = new Date()) {
  validarRif(rif)
  const campos = {}
  if (!/^\d{6}$/.test(String(body?.periodo ?? ''))) campos.periodo = 'es obligatorio (AAAAMM)'
  if (!Number.isInteger(body?.numeroEmpleados)) campos.numeroEmpleados = 'es obligatorio'
  if (typeof body?.impuesto !== 'number') campos.impuesto = 'es obligatorio'
  if (vacio(body?.pin) && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const periodo = validarPeriodo(body.periodo)
  const almacen = almacenDeclaraciones(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  if (llave && almacen.idem.has(llave)) return vistaDeclaracion(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La declaración firmada con el teléfono necesita la cabecera Idempotency-Key.')
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  if (!dppTerminado(periodo, at)) throw regla('MES_NO_TERMINADO', 'El mes todavía no termina: el aporte se declara cuando cierra.')
  const clave = `dpp-${periodo}`
  if (declaracionVigente(store, rif, clave)) throw regla('DECLARACION_YA_PRESENTADA', 'Ese mes ya tiene la declaración presentada.')
  const c = calculoDpp(periodo, body.numeroEmpleados, body.sueldosDeclarados)
  if (c.impuesto < 1) throw regla('IMPUESTO_MENOR_AL_MINIMO', c.motivo)
  if (r2(body.impuesto) !== c.impuesto) throw regla('MONTO_DESACTUALIZADO', 'El cálculo cambió: vuelve a calcular y revísalo.')
  almacen.seq += 1
  const d = {
    id: randomUUID(), periodo, estado: 'PENDIENTE_PAGO', montoAPagar: c.impuesto, forma: '99019', fechaPresentacion: caracasIso(at),
    numeroPlanilla: `99019-${periodo}-${String(almacen.seq).padStart(6, '0')}`, sustitutiva: false,
  }
  const k = declaracionKey(rif, clave)
  almacen.lista.set(k, [...(almacen.lista.get(k) ?? []), d])
  if (llave) almacen.idem.set(llave, d)
  store.bitacora.push({ operacion: 'DECLARACION_DPP', resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaDeclaracion(d)
}

// --- Renta (ISLR): declaración definitiva y estimada (propuesta C5b, 19-dic) ---
// El core manda la planilla entera (apartados y casillas, cuáles se escriben) y la recalcula; la app solo muestra y firma.
// GET  /api/invoicing/declarations/islr/options          → { opciones: [{ ejercicio, forma, puedeIniciar, extemporanea, declaracion?, motivo? }] }
// POST /api/invoicing/declarations/islr { ejercicio, forma } → borrador (inicia o retoma)
// PUT  /api/invoicing/declarations/islr/{id}/items { items: { "101": 1234.5 } } → borrador recalculado
// POST /api/invoicing/declarations/islr/{id}/register { totalAPagar, pin | firmaDispositivo } + Idempotency-Key → declaración presentada
// Las tarifas son orientativas (UT de la demo): persona natural, Tarifa N.º 1; jurídica, Tarifa N.º 2 simplificada.
const TARIFA1 = [[1000, 0.06, 0], [1500, 0.09, 30], [2000, 0.12, 75], [2500, 0.16, 155], [3000, 0.20, 255], [4000, 0.24, 375], [6000, 0.29, 575], [Infinity, 0.34, 875]]
const FORMAS_RENTA = ['DEFINITIVA', 'ESTIMADA']
const almacenRenta = (store) => (store.rentaBorradores ??= { porId: new Map(), porClave: new Map() })
const claveRenta = (rif, ejercicio, forma) => `${rifKey(rif)}|islr-${forma}-${ejercicio}`

function impuestoTarifa(rif, enriquecimiento) {
  if (enriquecimiento <= 0) return 0
  if (esJuridica(rif)) return r2(enriquecimiento * 0.34)
  const ut = enriquecimiento / UT_BS
  const [, pct, sustraendo] = TARIFA1.find(([tope]) => ut <= tope)
  return r2((ut * pct - sustraendo) * UT_BS)
}

function opcionesRenta(store, rif, at = new Date()) {
  validarRif(rif)
  const anio = Number(caracasIso(at).slice(0, 4))
  const vista = (ejercicio, forma) => {
    const d = declaracionVigente(store, rif, `islr-${forma}-${ejercicio}`)
    return d ? vistaDeclaracion({ ...d, periodo: String(ejercicio) }) : null
  }
  const opcion = (ejercicio, forma, puedeIniciar, motivo, extemporanea = false) => {
    const declaracion = vista(ejercicio, forma)
    return { ejercicio, forma, puedeIniciar: puedeIniciar && !declaracion, extemporanea: !declaracion && extemporanea, declaracion, motivo: declaracion || puedeIniciar ? null : motivo }
  }
  return {
    opciones: [
      opcion(anio - 1, 'DEFINITIVA', true, null, true),
      opcion(anio, 'ESTIMADA', true, null),
      opcion(anio, 'DEFINITIVA', false, `El ejercicio ${anio} todavía no termina: la definitiva se declara el año siguiente.`),
    ],
  }
}

/** La planilla (apartados y casillas) del borrador, con todo recalculado. */
function planillaRenta(rif, b) {
  const v = b.valores
  const g = (n) => r2(Number(v[n]) || 0)
  const juridica = esJuridica(rif)
  const gravable = Math.max(0, r2(g(101) - g(102) - g(103)))
  const tarifa = impuestoTarifa(rif, gravable)
  const rebajaPersonal = juridica || gravable <= 0 ? 0 : r2(10 * UT_BS)
  const liquidable = Math.max(0, r2(tarifa - rebajaPersonal - g(203)))
  const pagado = r2(g(301) + g(302))
  const aPagar = Math.max(0, r2(liquidable - pagado))
  const credito = Math.max(0, r2(pagado - liquidable))
  const rotulo = b.forma === 'ESTIMADA' ? 'estimado' : 'neto'
  const c = (numero, etiqueta, valor, editable = false, ayuda) => ({ numero, etiqueta, valor, editable, ...(ayuda ? { ayuda } : {}) })
  return {
    id: b.id, ejercicio: b.ejercicio, forma: b.forma,
    secciones: [
      { id: 'A', titulo: 'A. Enriquecimiento', casillas: [
        c('101', `Enriquecimiento ${rotulo} territorial`, g(101), true),
        c('102', 'Pérdidas de años anteriores', g(102), true),
        c('103', 'Desgravámenes', g(103), true, 'Solo personas naturales residentes.'),
        c('104', 'Enriquecimiento gravable', gravable),
      ] },
      { id: 'B', titulo: 'B. Impuesto', casillas: [
        c('201', juridica ? 'Impuesto según Tarifa N.º 2' : 'Impuesto según Tarifa N.º 1', tarifa),
        c('202', 'Rebaja personal (10 U.T.)', rebajaPersonal),
        c('203', 'Otras rebajas (cargas familiares y otras)', g(203), true),
        c('204', 'Impuesto liquidable del ejercicio', liquidable),
      ] },
      { id: 'C', titulo: 'C. Retenciones y anticipos', casillas: [
        c('301', 'Retenciones de ISLR que te hicieron', g(301), true),
        c('302', 'Anticipos pagados (incluye estimada)', g(302), true),
        c('303', 'Total de retenciones y anticipos', pagado),
      ] },
    ],
    totalAPagar: aPagar, credito,
    puedeRegistrar: g(101) > 0,
    motivo: g(101) > 0 ? null : 'Escribe el enriquecimiento de la casilla 101 y calcula.',
  }
}

function validarRenta(body) {
  const ejercicio = body?.ejercicio
  if (!Number.isInteger(ejercicio) || !FORMAS_RENTA.includes(body?.forma)) {
    throw regla('SOLICITUD_INVALIDA', 'Indica el ejercicio y la forma (DEFINITIVA o ESTIMADA).')
  }
  return { ejercicio, forma: body.forma }
}

export function opcionesRentaDel(store, rif, at = new Date()) {
  return opcionesRenta(store, rif, at)
}

export function iniciarRenta(store, rif, body, at = new Date()) {
  const { ejercicio, forma } = validarRenta(body)
  const opcion = opcionesRenta(store, rif, at).opciones.find((o) => o.ejercicio === ejercicio && o.forma === forma)
  const almacen = almacenRenta(store)
  const clave = claveRenta(rif, ejercicio, forma)
  const existente = almacen.porClave.get(clave)
  if (existente && opcion?.puedeIniciar) return planillaRenta(rif, existente)
  if (declaracionVigente(store, rif, `islr-${forma}-${ejercicio}`)) throw regla('DECLARACION_YA_PRESENTADA', 'Ese ejercicio ya tiene la declaración presentada.')
  if (!opcion?.puedeIniciar) throw regla('EJERCICIO_NO_DECLARABLE', opcion?.motivo ?? 'Ese ejercicio no se puede declarar.')
  const b = { id: randomUUID(), ejercicio, forma, valores: {} }
  almacen.porId.set(b.id, { ...b, rif: rifKey(rif) })
  almacen.porClave.set(clave, almacen.porId.get(b.id))
  return planillaRenta(rif, almacen.porId.get(b.id))
}

function borradorRenta(store, rif, id) {
  validarRif(rif)
  const b = almacenRenta(store).porId.get(String(id))
  if (!b || b.rif !== rifKey(rif)) throw regla('DECLARACION_NO_ENCONTRADA', 'No encontramos esa declaración.')
  return b
}

export function guardarRenta(store, rif, id, body) {
  const b = borradorRenta(store, rif, id)
  const editables = new Set(['101', '102', '103', '203', '301', '302'])
  for (const [numero, valor] of Object.entries(body?.items ?? {})) {
    if (!editables.has(numero)) throw regla('CASILLA_NO_EDITABLE', `La casilla ${numero} no se escribe: la calcula el SENIAT.`)
    if (typeof valor !== 'number' || !(valor >= 0)) throw regla('SOLICITUD_INVALIDA', `La casilla ${numero} debe ser un monto.`)
    b.valores[numero] = r2(valor)
  }
  return planillaRenta(rif, b)
}

export function presentarRenta(store, rif, id, body, key, at = new Date()) {
  const campos = {}
  if (typeof body?.totalAPagar !== 'number') campos.totalAPagar = 'es obligatorio'
  if (vacio(body?.pin) && vacio(body?.firmaDispositivo)) campos.firma = 'debe venir pin o firmaDispositivo'
  siHayCampos(campos)
  const almacen = almacenDeclaraciones(store)
  const llave = key ? `${rifKey(rif)}|${key}` : null
  if (llave && almacen.idem.has(llave)) return vistaDeclaracion(almacen.idem.get(llave))
  if (body.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La declaración firmada con el teléfono necesita la cabecera Idempotency-Key.')
  const b = borradorRenta(store, rif, id)
  const cert = certificadoActivo(store, rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  const clave = `islr-${b.forma}-${b.ejercicio}`
  if (declaracionVigente(store, rif, clave)) throw regla('DECLARACION_YA_PRESENTADA', 'Ese ejercicio ya tiene la declaración presentada.')
  const p = planillaRenta(rif, b)
  if (!p.puedeRegistrar) throw regla('DECLARACION_INCOMPLETA', p.motivo)
  if (r2(body.totalAPagar) !== p.totalAPagar) throw regla('MONTO_DESACTUALIZADO', 'Las cifras cambiaron: calcula de nuevo y revísalo.')
  almacen.seq += 1
  const d = {
    id: randomUUID(), periodo: clave, estado: p.totalAPagar > 0 ? 'PENDIENTE_PAGO' : 'SIN_PAGO', montoAPagar: p.totalAPagar,
    forma: b.forma === 'ESTIMADA' ? '99026' : '99025', fechaPresentacion: caracasIso(at),
    numeroPlanilla: `${b.forma === 'ESTIMADA' ? '99026' : '99025'}-${b.ejercicio}-${String(almacen.seq).padStart(6, '0')}`, sustitutiva: false,
  }
  const k = declaracionKey(rif, clave)
  almacen.lista.set(k, [...(almacen.lista.get(k) ?? []), d])
  if (llave) almacen.idem.set(llave, d)
  almacenRenta(store).porClave.delete(claveRenta(rif, b.ejercicio, b.forma))
  store.bitacora.push({ operacion: `DECLARACION_ISLR_${b.forma}`, resultado: 'OK', rif, fecha: caracasIso(at) })
  return vistaDeclaracion({ ...d, periodo: String(b.ejercicio) })
}

export function libroDelCore(store, rif, libro, periodo) {
  validarRif(rif)
  validarPeriodo(periodo)
  const ventas = libro === 'VENTAS'
  const [campo, otro] = ventas ? ['emisor', 'receptor'] : ['receptor', 'emisor']
  const rifNorm = rifKey(rif)
  const comprobantes = [...almacenRetenciones(store).comprobantes.values()]
  const docs = [...store.docs.values()]
    .filter((d) => ['FACTURA', 'NOTA_CREDITO', 'NOTA_DEBITO'].includes(d.tipo) && rifKey(d[campo].rif) === rifNorm && periodoDe(d.fechaEmision) === periodo)
    .sort((a, b) => a.fechaEmision.localeCompare(b.fechaEmision) || a.numero.localeCompare(b.numero))
  const totalCol = ventas ? 'totalVentasConIva' : 'totalComprasConIva'
  const renglones = []
  // Anulada y su NC «Anulación» en el mismo mes: las dos van en cero (si la NC restara, el total la descontaría sin
  // haberla sumado). Si la NC es de otro mes, cada una conserva sus montos en el suyo y se compensan entre meses.
  const esAnulacion = (d) => d.tipo === 'NOTA_CREDITO' && d.motivo === MOTIVO_NC_ANULACION
  const notasDeAnulacion = new Map([...store.docs.values()].filter(esAnulacion).map((n) => [n.referencia?.id, n]))
  const seAnulaEnSuMes = (f) => {
    const n = notasDeAnulacion.get(f?.id)
    return f?.estado === 'ANULADO' && (!n || periodoDe(n.fechaEmision) === periodoDe(f.fechaEmision))
  }
  docs.forEach((d, i) => {
    const enCero = seAnulaEnSuMes(d) || (esAnulacion(d) && seAnulaEnSuMes(store.docs.get(d.referencia?.id)))
    const s = enCero ? 0 : d.tipo === 'NOTA_CREDITO' ? -1 : 1
    const t = d.totales
    const lineas = []
    if (t.baseGeneral) lineas.push({ alicuota: 16, base: r2(s * t.baseGeneral), iva: r2(s * t.ivaGeneral) })
    if (t.baseReducida) lineas.push({ alicuota: 8, base: r2(s * t.baseReducida), iva: r2(s * t.ivaReducida) })
    if (!lineas.length) lineas.push({ alicuota: null, base: 0, iva: 0 })
    const ret = comprobantes.filter((c) => c.factura.id === d.id)
    const retenido = r2(ret.reduce((x, c) => x + c.montoRetenido, 0))
    lineas.forEach((l, k) => {
      const primero = k === 0
      renglones.push({
        documentoId: d.id, numeroOperacion: i + 1, fecha: d.fechaEmision.slice(0, 10),
        rif: d[otro].rif, nombre: d[otro].nombre, numeroControl: d.numeroControl ?? null,
        numeroFactura: d.tipo === 'FACTURA' ? d.numero : (d.referencia?.numero ?? null),
        numeroNotaCredito: d.tipo === 'NOTA_CREDITO' ? d.numero : null,
        numeroNotaDebito: d.tipo === 'NOTA_DEBITO' ? d.numero : null,
        numeroDocumentoAfectado: d.referencia?.numero ?? null,
        tipoTransaccion: { codigo: d.tipo === 'NOTA_CREDITO' && d.motivo === MOTIVO_NC_ANULACION ? '03' : '01' },
        [totalCol]: primero ? r2(s * t.total) : 0,
        exentas: primero ? r2(s * t.montoExento) : 0,
        ...(ventas ? { exoneradasNoSujetas: 0 } : { exoneradas: 0, noSujetas: 0 }),
        alicuota: l.alicuota, alicuotaEtiqueta: l.alicuota === 16 ? '16 %' : l.alicuota === 8 ? '8 %' : null,
        baseImponible: l.base, impuesto: l.iva,
        ivaRetenido: primero ? retenido : 0,
        numeroComprobanteRetencion: primero && ret[0] ? ret[0].numero : null,
        [ventas ? 'fechaComprobanteRetencion' : 'fechaAplicacionRetencion']: primero && ret[0] ? ret[0].fechaEmision.slice(0, 10) : null,
        // Interno de la demo para armar los bloques; el contrato real no lo trae.
        _tipo: d.tipo, _contribuyente: /^[JGC]/i.test(d[otro].rif),
      })
    })
  })
  const suma = (rows, f) => r2(rows.reduce((x, r) => x + (f(r) ?? 0), 0))
  const porAlicuota = (a) => renglones.filter((r) => r.alicuota === a)
  const base = (a) => suma(porAlicuota(a), (r) => r.baseImponible)
  const iva = (a) => suma(porAlicuota(a), (r) => r.impuesto)
  const limpio = renglones.map(({ _tipo, _contribuyente, ...r }) => r)
  const cuerpo = { rif: String(rif).trim().toUpperCase(), periodo: { codigo: periodo }, documentos: docs.length, renglones: limpio }
  if (!ventas) {
    const credito = r2(iva(16) + iva(8))
    return {
      ...cuerpo,
      totales: { totalComprasConIva: suma(renglones, (r) => r.totalComprasConIva), exentas: suma(renglones, (r) => r.exentas), exoneradas: 0, noSujetas: 0, ivaRetenido: suma(renglones, (r) => r.ivaRetenido) },
      resumen: {
        internasGeneral: { baseImponible: base(16), creditoFiscal: iva(16) }, internasReducida: { baseImponible: base(8), creditoFiscal: iva(8) },
        internasGeneralAdicional: { baseImponible: 0, creditoFiscal: 0 }, internasGeneralAdicionalDesglose: { ivaGeneralSobreAdicional: 0, ivaAdicional15: 0 },
        totalCreditosDeducibles: credito,
      },
    }
  }
  const bloque = (rows) => ({
    totalVentasConIva: suma(rows, (r) => r.totalVentasConIva), exentas: suma(rows, (r) => r.exentas), exoneradasNoSujetas: 0, ivaRetenido: suma(rows, (r) => r.ivaRetenido),
  })
  const linea = (rows) => ({ baseImponible: suma(rows, (r) => r.baseImponible), impuesto: suma(rows, (r) => r.impuesto) })
  const movimientos = (rows, a) => {
    const de = (tipo) => linea(rows.filter((r) => r.alicuota === a && r._tipo === tipo))
    const f = de('FACTURA'), nd = de('NOTA_DEBITO'), nc = de('NOTA_CREDITO')
    return { facturas: f, notasDebito: nd, notasCredito: nc, neto: { baseImponible: r2(f.baseImponible + nd.baseImponible + nc.baseImponible), impuesto: r2(f.impuesto + nd.impuesto + nc.impuesto) } }
  }
  const exento = (rows) => {
    const de = (tipo) => ({ baseImponible: suma(rows.filter((r) => r._tipo === tipo), (r) => r.exentas), impuesto: 0 })
    const f = de('FACTURA'), nd = de('NOTA_DEBITO'), nc = de('NOTA_CREDITO')
    return { facturas: f, notasDebito: nd, notasCredito: nc, neto: { baseImponible: r2(f.baseImponible + nd.baseImponible + nc.baseImponible), impuesto: 0 } }
  }
  const forma = (rows) => ({
    general: movimientos(rows, 16), reducida: movimientos(rows, 8), adicional: movimientos(rows, 31), exento: exento(rows),
    debitoFiscal: suma(rows, (r) => r.impuesto), ivaRetenido: suma(rows, (r) => r.ivaRetenido),
  })
  return {
    ...cuerpo,
    totales: {
      contribuyente: bloque(renglones.filter((r) => r._contribuyente)), noContribuyente: bloque(renglones.filter((r) => !r._contribuyente)),
      totalVentasConIva: suma(renglones, (r) => r.totalVentasConIva), ivaRetenido: suma(renglones, (r) => r.ivaRetenido),
    },
    resumen: {
      alicuotaGeneral: { baseImponible: base(16), debitoFiscal: iva(16) }, alicuotaReducida: { baseImponible: base(8), debitoFiscal: iva(8) },
      alicuotaGeneralAdicional: { baseImponible: 0, debitoFiscal: 0 }, alicuotaGeneralAdicionalDesglose: { ivaGeneralSobreAdicional: 0, ivaAdicional15: 0 },
      debitoFiscalTotal: r2(iva(16) + iva(8)), ivaRetenido: suma(renglones, (r) => r.ivaRetenido),
    },
    forma30: {
      contribuyentes: forma(renglones.filter((r) => r._contribuyente)), noContribuyentes: forma(renglones.filter((r) => !r._contribuyente)), total: forma(renglones),
    },
  }
}

/** Los períodos del selector: del primero con movimiento al mes en curso, el más reciente primero. */
function listarPeriodos(store, rif, at = new Date()) {
  validarRif(rif)
  const actual = periodoDe(caracasIso(at))
  const desde = primerPeriodo(store, rif) ?? actual
  const periodos = []
  for (let p = actual; p >= desde && periodos.length < 24; p = periodoAnterior(p)) {
    const cierre = cierreDe(store, rif, p)
    periodos.push({ periodo: p, estado: cierre ? 'CERRADO' : 'ABIERTO', terminado: periodoTerminado(p, at), cerradoEl: cierre?.cerradoEl ?? null })
  }
  return periodos
}

function cerrarPeriodo(store, rif, periodo, at = new Date()) {
  validarRif(rif)
  validarPeriodo(periodo)
  if (!periodoTerminado(periodo, at)) throw regla('PERIODO_EN_CURSO', `El período ${periodo.slice(4)}/${periodo.slice(0, 4)} no ha terminado: se cierra cuando lo declares.`)
  if (cierreDe(store, rif, periodo)) throw regla('PERIODO_YA_CERRADO', `El período ${periodo.slice(4)}/${periodo.slice(0, 4)} ya está cerrado.`)
  const primero = primerPeriodo(store, rif)
  if (!primero || periodo < primero) {
    throw regla('PERIODO_SIN_MOVIMIENTO', primero
      ? `El período ${periodo.slice(4)}/${periodo.slice(0, 4)} es anterior al primero con movimiento (${primero.slice(4)}/${primero.slice(0, 4)}): no hay nada que cerrar.`
      : 'Este RIF todavía no tiene movimiento en los libros: no hay nada que cerrar.')
  }
  const cerradoEl = caracasIso(at)
  const resumen = calcularResumen(store, rif, periodo, primero, cerradoEl)
  almacenLibros(store).cierres.set(cierreKey(rif, periodo), { rif: String(rif).trim().toUpperCase(), periodo, cerradoEl, resumen })
  bitacora(store, 'CIERRE_PERIODO_IVA', 'OK', rif, at)
  return vistaPeriodo(store, rif, periodo, at)
}

function manejarLibros(store, { method, path, query }) {
  if (!path.startsWith('/api/v1/libros/')) return null
  let m
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/libros\/([^/]+)\/(ventas|compras)$/))) {
    if (vacio(query?.get('periodo'))) throw regla('FILTRO_REQUERIDO', 'Indique el período (periodo=AAAAMM).')
    return { status: 200, json: vistaLibro(store, decodeURIComponent(m[1]), LIBROS[m[2]], query.get('periodo')) }
  }
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/libros\/([^/]+)\/periodos$/))) return { status: 200, json: listarPeriodos(store, decodeURIComponent(m[1])) }
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/libros\/([^/]+)\/periodos\/([^/]+)$/))) return { status: 200, json: vistaPeriodo(store, decodeURIComponent(m[1]), m[2]) }
  if (method === 'POST' && (m = path.match(/^\/api\/v1\/libros\/([^/]+)\/periodos\/([^/]+)\/cierre$/))) return { status: 201, json: cerrarPeriodo(store, decodeURIComponent(m[1]), m[2]) }
  return null
}

// Semilla del grupo 7: agosto y septiembre cerrados para Mariana y Aragua (el 10 del mes siguiente). Aragua solo compra:
// su crédito fiscal de septiembre queda a su favor y pasa a octubre. Una factura de Mariana de septiembre llega al
// SENIAT después del cierre (supuesto: contingencia transmitida tarde): sale marcada y septiembre pide sustitutiva.
function sembrarLibros(store) {
  const MARIANA = DIRECTORIO[0].rif
  const ARAGUA = DIRECTORIO[1].rif
  const tardia = [...store.docs.values()]
    .filter((d) => d.tipo === 'FACTURA' && d.emisor.rif === MARIANA && periodoDe(d.fechaEmision) === '202609' && d.receptor.rif === 'J-41234567-0')
    .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))[0]
  // `registradoEl` a mano (como `estado: ANULADO`): el acuse firmado no se toca. Llega el 12-oct, después del cierre
  // del 10-oct: lo declarado no la lleva y lo de hoy sí.
  if (tardia) tardia.registradoEl = caracasIso(new Date(Date.UTC(2026, 9, 12, 15)))
  const cierres = []
  for (const rif of [MARIANA, ARAGUA]) {
    const primero = primerPeriodo(store, rif)
    for (const [periodo, at] of [['202608', Date.UTC(2026, 8, 10, 14)], ['202609', Date.UTC(2026, 9, 10, 14)]]) {
      if (primero && periodo >= primero) cierres.push(cerrarPeriodo(store, rif, periodo, new Date(at)))
    }
  }
  return { periodosCerrados: cierres.length, posterioresAlCierre: tardia ? 1 : 0 }
}

// --- Personas y accesos de una empresa (grupo 9 del Figma, pantallas 44–48) ---
// Reglas (Figma 44–48; especificación fase 1: «el portal ya verificó al usuario y sus permisos (Facturador,
// Administrador)»; DEC-06 y B-21: la bitácora identifica a la persona que firma):
//   - Cada persona jurídica tiene un representante legal (fijo: siempre con todos los permisos; no se cambia ni se quita)
//     y personas con un rol: un conjunto predefinido de los 6 permisos, o «Personalizado» (uno por uno, al menos uno).
//   - Quien entra con el usuario de la empresa sin ser su representante ni tener acceso queda EN ESPERA: se crea una
//     solicitud y no puede hacer nada en facturación hasta que el representante (o un Administrador con «Gestionar
//     personas y accesos») la apruebe con un rol.
//   - Nadie cambia ni quita su propio acceso. Como el representante es fijo, la empresa nunca se queda sin quien gestione.
//   - Con el JWT del login, POST /firmas (según la operación) y las escrituras de la extensión exigen el permiso. Con la
//     X-API-Key (integración, verificar*.mjs, Postman) no hay persona y no se exige nada. El contrato v2 no cambia.
//   - La firma de la empresa la hace la persona autorizada: `firma.firmante` es su nombre y `firma.enNombreDe`, la empresa.
// Identidad del login (server.mjs): el usuario que empieza por una de estas letras entra con el usuario de la empresa
// como esa persona; el resto entra como Mariana, persona natural (titular: todos los permisos sobre su RIF).

export const PERMISOS = ['VER_FACTURAS', 'CREAR_FACTURAS', 'EMITIR_NOTAS', 'GENERAR_RETENCIONES', 'ADMINISTRAR_CERTIFICADO', 'GESTIONAR_PERSONAS']
const ETIQUETA_PERMISO = {
  VER_FACTURAS: 'Ver facturas',
  CREAR_FACTURAS: 'Crear y firmar facturas',
  EMITIR_NOTAS: 'Emitir notas de crédito y débito',
  GENERAR_RETENCIONES: 'Generar comprobantes de retención',
  ADMINISTRAR_CERTIFICADO: 'Administrar el certificado',
  GESTIONAR_PERSONAS: 'Gestionar personas y accesos',
}
export const ROLES = {
  SOLO_VISUALIZACION: ['VER_FACTURAS'],
  FACTURADOR: ['VER_FACTURAS', 'CREAR_FACTURAS', 'EMITIR_NOTAS', 'GENERAR_RETENCIONES'],
  ADMINISTRADOR: [...PERMISOS],
}
const PERMISO_DE_OPERACION = {
  EMITIR_FACTURA: 'CREAR_FACTURAS',
  ENVIAR_PROFORMA: 'CREAR_FACTURAS',
  CONVERTIR_PROFORMA: 'CREAR_FACTURAS',
  REGISTRAR_CONTINGENCIA: 'CREAR_FACTURAS',
  // Provisional (decisión 9 abierta): el mismo permiso con que se emite la factura.
  EMITIR_ORDEN_ENTREGA: 'CREAR_FACTURAS',
  EMITIR_GUIA_DESPACHO: 'CREAR_FACTURAS',
  EMITIR_NOTA_CREDITO: 'EMITIR_NOTAS',
  EMITIR_NOTA_DEBITO: 'EMITIR_NOTAS',
  ANULAR_FACTURA: 'EMITIR_NOTAS',
  EMITIR_RETENCIONES: 'GENERAR_RETENCIONES',
}
TITULOS[403] = 'Acceso denegado'

// Semilla de personas (cédula → nombre y correo). Las del DIRECTORIO con RIF V/E también se encuentran.
const PERSONAS = [
  { documento: 'V-12345678', nombre: 'MARIANA ALEJANDRA SALAS ROJAS', correo: 'mariana.salas@example.test' },
  { documento: 'V-15123456', nombre: 'ISEL TORRES ROJAS', correo: 'isel.torres@example.test' },
  { documento: 'V-16234567', nombre: 'SOFÍA MÉNDEZ PAREDES', correo: 'sofia.mendez@example.test' },
  { documento: 'V-18345678', nombre: 'BEATRIZ RAMÍREZ COLMENARES', correo: 'beatriz.ramirez@example.test' },
  { documento: 'V-9876543', nombre: 'RICARDO VILLALOBOS PEÑA', correo: 'ricardo.villalobos@example.test' },
  { documento: 'V-17456789', nombre: 'ANDRÉS RIVAS MONTILLA', correo: 'andres.rivas@example.test' },
  { documento: 'E-84123456', nombre: 'LUISA FERNÁNDEZ OCHOA', correo: 'luisa.fernandez@example.test' },
]

export const LOGINS_EMPRESA = [
  { prefijo: 'j', rif: 'J-40123456-7', documento: 'V-12345678' },
  { prefijo: 'i', rif: 'J-40123456-7', documento: 'V-15123456' },
  { prefijo: 's', rif: 'J-40123456-7', documento: 'V-16234567' },
  { prefijo: 'b', rif: 'J-30456789-1', documento: 'V-18345678' },
]

/** La empresa y la persona con las que entra un usuario del login, o null (Mariana, persona natural). */
export function loginEmpresa(usuario) {
  const u = String(usuario ?? '').trim().toLowerCase()
  return LOGINS_EMPRESA.find((l) => u.startsWith(l.prefijo)) ?? null
}

/** «V-18.345.678», «v18345678» o el RIF «V-18345678-9» / «V183456789» → «V-18345678». null si no es de una persona. */
export function normalizarDocumento(valor) {
  const s = String(valor ?? '').trim().toUpperCase().replace(/[\s.]/g, '')
  const rif = s.match(/^([VE])-?(\d{6,8})-(\d)$/) ?? s.match(/^([VE])(\d{8})(\d)$/)
  if (rif) return `${rif[1]}-${Number(rif[2])}`
  const cedula = s.match(/^([VE])-?(\d{6,8})$/)
  return cedula ? `${cedula[1]}-${Number(cedula[2])}` : null
}

export function buscarPersona(documento) {
  const doc = normalizarDocumento(documento)
  if (!doc) {
    if (/^[JGPC]/i.test(String(documento ?? '').trim())) throw regla('DOCUMENTO_NO_ES_PERSONA', 'Ese RIF es de una empresa: invita a una persona con su cédula o su RIF personal (V o E).')
    throw regla('DOCUMENTO_INVALIDO', `«${documento ?? ''}» no es una cédula ni un RIF personal válido. Ej.: V-18.345.678.`)
  }
  const p = PERSONAS.find((x) => x.documento === doc)
  if (p) return { ...p }
  const d = DIRECTORIO.find((x) => /^[VE]/.test(x.rif) && normalizarDocumento(x.rif) === doc)
  if (d) return { documento: doc, nombre: d.nombre, correo: d.correo }
  throw noEncontrado(`No encontramos a una persona con la cédula ${doc}.`)
}

const almacenAccesos = (store) => (store.accesos ??= new Map())
const registroAccesos = (store, rif) => almacenAccesos(store).get(rifKey(rif)) ?? null

function crearRegistro(store, rif, representante, at) {
  const empresa = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(rif))
  const rep = buscarPersona(representante)
  const reg = { rif: empresa.rif, razonSocial: empresa.nombre, representante: rep.documento, personas: new Map(), solicitudes: new Map() }
  reg.personas.set(rep.documento, { ...rep, rol: 'ADMINISTRADOR', permisos: [...PERMISOS], estado: 'ACTIVO', representanteLegal: true, desde: caracasIso(at), invitadaEl: null })
  almacenAccesos(store).set(rifKey(rif), reg)
  return reg
}

/** El rol que corresponde a unos permisos: el predefinido que coincide exactamente, o PERSONALIZADO. */
export function rolDe(permisos) {
  const set = new Set(permisos)
  const rol = Object.entries(ROLES).find(([, p]) => p.length === set.size && p.every((x) => set.has(x)))
  return rol ? rol[0] : 'PERSONALIZADO'
}

/** Valida {rol, permisos}: un rol predefinido trae sus permisos; PERSONALIZADO, los elegidos (al menos uno). */
function validarRol(sol) {
  const rol = String(sol?.rol ?? '').trim().toUpperCase()
  if (ROLES[rol]) return { rol, permisos: [...ROLES[rol]] }
  if (rol !== 'PERSONALIZADO') siHayCampos({ rol: 'debe ser SOLO_VISUALIZACION, FACTURADOR, ADMINISTRADOR o PERSONALIZADO' })
  if (!Array.isArray(sol.permisos) || sol.permisos.length === 0) siHayCampos({ permisos: 'elige al menos un permiso' })
  const raros = sol.permisos.filter((p) => !PERMISOS.includes(p))
  if (raros.length) siHayCampos({ permisos: `permisos desconocidos: ${raros.join(', ')}` })
  const permisos = PERMISOS.filter((p) => sol.permisos.includes(p))
  return { rol: rolDe(permisos), permisos }
}

const nombreRep = (reg) => reg.personas.get(reg.representante).nombre
const vistaPersona = ({ documento, nombre, correo, rol, permisos, estado, representanteLegal, desde, invitadaEl }) =>
  ({ documento, nombre, correo, rol, permisos: [...permisos], estado, representanteLegal, desde, invitadaEl })
const vistaSolicitudAcceso = ({ id, documento, nombre, correo, solicitadaEl, estado }) =>
  ({ id, documento, nombre, correo, solicitadaEl, estado, motivo: 'NO_ES_REPRESENTANTE_LEGAL' })

function vistaRegistroAccesos(reg) {
  const personas = [...reg.personas.values()]
    .sort((a, b) => Number(b.representanteLegal) - Number(a.representanteLegal) || a.nombre.localeCompare(b.nombre))
  const solicitudes = [...reg.solicitudes.values()].filter((s) => s.estado === 'PENDIENTE').sort((a, b) => a.solicitadaEl.localeCompare(b.solicitadaEl))
  return {
    rif: reg.rif, razonSocial: reg.razonSocial,
    representanteLegal: { documento: reg.representante, nombre: nombreRep(reg) },
    personas: personas.map(vistaPersona),
    solicitudes: solicitudes.map(vistaSolicitudAcceso),
  }
}

/** La persona del JWT ({rif, documento}), o null con la X-API-Key. Un JWT sin persona es el titular del RIF. */
function actorDe(claims) {
  if (!claims?.userRif) return null
  const login = loginEmpresa(claims.username)
  const documento = login && rifKey(login.rif) === rifKey(claims.userRif) ? login.documento : null
  return { rif: claims.userRif, documento }
}

function solicitarAcceso(reg, persona, at) {
  const previa = [...reg.solicitudes.values()].find((s) => s.documento === persona.documento && s.estado === 'PENDIENTE')
  if (previa) return previa
  const s = { id: randomUUID(), documento: persona.documento, nombre: persona.nombre, correo: persona.correo, solicitadaEl: caracasIso(at), estado: 'PENDIENTE' }
  reg.solicitudes.set(s.id, s)
  return s
}

/**
 * «Mi acceso» (lo pide la web al entrar): quién es, su estado en la empresa del login, su rol y sus permisos. Si entra
 * con el usuario de una empresa en la que no tiene acceso, deja una solicitud al representante (pantalla 48). Una
 * invitación pasa a ACTIVO la primera vez que la persona entra.
 */
function miAcceso(store, claims, at = new Date()) {
  const actor = actorDe(claims)
  if (!actor) throw new ReglaNegocio(401, 'NO_AUTORIZADO', '«Mi acceso» necesita el JWT del login.')
  const reg = registroAccesos(store, actor.rif)
  const empresa = DIRECTORIO.find((d) => rifKey(d.rif) === rifKey(actor.rif))
  const juridica = /^[JGC]/i.test(String(actor.rif).trim())
  const titular = {
    rif: empresa?.rif ?? actor.rif, razonSocial: empresa?.nombre ?? null, tipoPersona: juridica ? 'JURIDICA' : 'NATURAL',
    persona: null, estado: 'ACTIVO', representanteLegal: true, rol: 'TITULAR', permisos: [...PERMISOS], representante: null, solicitud: null,
  }
  // DEMO: «Ver como» otro rol (POST /api/v1/__prototipo/acceso): cualquiera que entre ve ese acceso.
  if (store.accesoDemo) {
    const d = store.accesoDemo
    return { ...titular, estado: d.estado, representanteLegal: false, rol: d.rol, permisos: [...d.permisos], representante: { nombre: 'ANA PÉREZ (demo)' }, solicitud: null }
  }
  if (!reg) return titular
  const documento = actor.documento ?? reg.representante
  const persona = buscarPersona(documento)
  const base = { ...titular, rif: reg.rif, razonSocial: reg.razonSocial, persona, representante: { nombre: nombreRep(reg) } }
  const p = reg.personas.get(documento)
  if (p) {
    if (p.estado === 'INVITADA') Object.assign(p, { estado: 'ACTIVO', desde: caracasIso(at) })
    return { ...base, representanteLegal: p.representanteLegal, rol: p.representanteLegal ? 'REPRESENTANTE_LEGAL' : p.rol, permisos: [...p.permisos] }
  }
  const ultima = [...reg.solicitudes.values()].filter((s) => s.documento === documento).at(-1)
  const s = ultima?.estado === 'RECHAZADA' ? ultima : solicitarAcceso(reg, persona, at)
  return { ...base, estado: s.estado === 'RECHAZADA' ? 'RECHAZADO' : 'PENDIENTE', representanteLegal: false, rol: null, permisos: [], solicitud: vistaSolicitudAcceso(s) }
}

function volverASolicitar(store, claims, at = new Date()) {
  if (store.accesoDemo?.estado === 'RECHAZADO') store.accesoDemo = { estado: 'PENDIENTE', rol: null, permisos: [] }
  if (store.accesoDemo) return miAcceso(store, claims, at)
  const actor = actorDe(claims)
  const reg = actor && registroAccesos(store, actor.rif)
  if (!reg || !actor.documento) throw regla('SIN_SOLICITUD', 'Tu usuario no necesita pedir acceso a esta empresa.')
  if (reg.personas.has(actor.documento)) throw regla('ACCESO_YA_APROBADO', 'Ya tienes acceso a esta empresa.')
  solicitarAcceso(reg, buscarPersona(actor.documento), at)
  return miAcceso(store, claims, at)
}

/** Lanza 403 si la persona del JWT no puede operar sobre `rif` (acceso en espera o sin `permiso`). */
function exigirPermiso(store, claims, rif, permiso) {
  const actor = actorDe(claims)
  if (!actor) return
  if (store.accesoDemo) {
    const d = store.accesoDemo
    if (d.estado !== 'ACTIVO') throw new ReglaNegocio(403, 'ACCESO_EN_ESPERA', 'Tu acceso a la empresa está en espera: el representante legal todavía no lo aprueba.')
    if (permiso && !d.permisos.includes(permiso)) {
      throw new ReglaNegocio(403, 'PERMISO_DENEGADO', `Tu rol en la empresa no incluye «${ETIQUETA_PERMISO[permiso]}». Pídeselo a quien gestiona las personas y accesos de la empresa.`)
    }
    return
  }
  exigirMismaEmpresa(actor, rif)
  const reg = registroAccesos(store, actor.rif)
  if (!reg) return
  const p = reg.personas.get(actor.documento ?? reg.representante)
  if (!p || p.estado !== 'ACTIVO') {
    throw new ReglaNegocio(403, 'ACCESO_EN_ESPERA', `Tu acceso a ${reg.razonSocial} está en espera: ${nombreRep(reg)} todavía no lo aprueba.`)
  }
  if (permiso && !p.permisos.includes(permiso)) {
    throw new ReglaNegocio(403, 'PERMISO_DENEGADO', `Tu rol en ${reg.razonSocial} no incluye «${ETIQUETA_PERMISO[permiso]}». Pídeselo a quien gestiona las personas y accesos de la empresa.`)
  }
}

/** Con el JWT solo se opera sobre la empresa (o el RIF propio, en PN) del login. Sin RIF se toma el de la sesión. */
function exigirMismaEmpresa(actor, rif) {
  if (!vacio(rif) && rifKey(actor.rif) !== rifKey(rif)) {
    throw new ReglaNegocio(403, 'EMPRESA_DISTINTA', `Entraste con el RIF ${String(actor.rif).toUpperCase()}: no puedes operar ni consultar por ${String(rif).trim().toUpperCase()}.`)
  }
}

/** Partes de un documento o comprobante: la persona del JWT tiene que ser una de ellas. */
function parteDe(actor, rifs) {
  const propio = rifs.find((r) => r && rifKey(r) === rifKey(actor.rif))
  if (!propio) throw new ReglaNegocio(403, 'EMPRESA_DISTINTA', 'Solo las partes pueden consultarlo.')
  return propio
}

/**
 * Las rutas de la extensión que no pasan por POST /firmas ni por /accesos. Escrituras: el permiso de la operación.
 * Lecturas (retenciones, libros): acceso activo con «Ver facturas» a la empresa consultada. El primer ingreso, solo el
 * del propio RIF. Con la X-API-Key no se limita nada.
 */
function exigirPermisoDeRuta(store, { method, path, query, body, claims }) {
  const actor = actorDe(claims)
  if (!actor) return
  let m
  const exigir = (rif, permiso) => exigirPermiso(store, claims, rif ?? actor.rif, permiso)
  if ((m = path.match(/^\/api\/v1\/(?:__prototipo\/primer-ingreso|contribuyentes)\/([^/]+)\/(?:primer-ingreso(?:\/.*)?|reinicio)$/))) {
    return exigirMismaEmpresa(actor, decodeURIComponent(m[1]))
  }
  if (method === 'GET') {
    if (path === '/api/v1/retenciones/facturas') return exigir(query?.get('agenteRif'), 'VER_FACTURAS')
    if ((m = path.match(/^\/api\/v1\/retenciones\/facturas\/([\w-]+)$/))) {
      const fac = store.docs.get(m[1])
      return fac ? exigir(parteDe(actor, [fac.emisor.rif, fac.receptor.rif]), 'VER_FACTURAS') : exigir(null, 'VER_FACTURAS')
    }
    if (path === '/api/v1/retenciones/comprobantes') {
      exigirMismaEmpresa(actor, query?.get('agenteRif'))
      return exigir(query?.get('proveedorRif'), 'VER_FACTURAS')
    }
    if ((m = path.match(/^\/api\/v1\/retenciones\/comprobantes\/([\w-]+)$/))) {
      const c = almacenRetenciones(store).comprobantes.get(m[1])
      return c ? exigir(parteDe(actor, [c.agente.rif, c.proveedor.rif]), 'VER_FACTURAS') : exigir(null, 'VER_FACTURAS')
    }
    if ((m = path.match(/^\/api\/v1\/retenciones\/lotes\/([\w-]+)$/))) return exigir(almacenRetenciones(store).lotes.get(m[1])?.agenteRif, 'VER_FACTURAS')
    if ((m = path.match(/^\/api\/v1\/libros\/([^/]+)\//))) return exigir(decodeURIComponent(m[1]), 'VER_FACTURAS')
    if (path === '/api/v1/contingencias') return exigir(query?.get('emisorRif'), 'VER_FACTURAS')
    if (path.startsWith('/api/v1/contingencias/muestras/')) return exigir(query?.get('emisorRif'), 'CREAR_FACTURAS')
    return
  }
  if (method === 'POST' && path === '/api/v1/contingencias/lecturas') return exigir(body?.emisorRif, 'CREAR_FACTURAS')
  if (method === 'POST' && path === '/api/v1/certificados/solicitudes') {
    return exigir(body?.datos && typeof body.datos === 'object' ? body.datos.rif : null, 'ADMINISTRAR_CERTIFICADO')
  }
  if (method === 'POST' && path === '/api/v1/certificados/solicitudes-app') return exigir(body?.rif, 'ADMINISTRAR_CERTIFICADO')
  if ((m = path.match(/^\/api\/v1\/certificados\/solicitudes-app\/([\w-]+)\/(simulacion-|confirmacion-app)/))) {
    return exigir([...store.solicitudes.values()].find((x) => x.id === m[1])?.rif, 'ADMINISTRAR_CERTIFICADO')
  }
  // Consultar el estatus no cambia nada que la persona decida: basta con el acceso a la empresa.
  if ((m = path.match(/^\/api\/v1\/certificados\/([^/]+)\/sincronizacion$/))) return exigir(decodeURIComponent(m[1]), null)
  if ((m = path.match(/^\/api\/v1\/certificados\/([^/]+)\/simulacion-/))) return exigir(decodeURIComponent(m[1]), 'ADMINISTRAR_CERTIFICADO')
  if ((m = path.match(/^\/api\/v1\/contribuyentes\/([^/]+)\/certificado\/revocacion$/))) return exigir(decodeURIComponent(m[1]), 'ADMINISTRAR_CERTIFICADO')
  if (method === 'PUT' && (m = path.match(/^\/api\/v1\/proformas\/([\w-]+)$/))) {
    return exigir(store.docs.get(m[1])?.emisor.rif ?? body?.emisor?.rif, 'CREAR_FACTURAS')
  }
  // Cerrar el período no es de ninguno de los 6 permisos: basta con tener el acceso activo.
  if ((m = path.match(/^\/api\/v1\/libros\/([^/]+)\/periodos\/[^/]+\/cierre$/))) return exigir(decodeURIComponent(m[1]), null)
}

/** El RIF sobre el que opera una firma, leído del cuerpo antes de validarlo (para no revelar nada a quien no tiene permiso). */
function rifDeFirma(operacion, datos) {
  if (operacion === 'EMITIR_FACTURA') return datos?.emisor?.rif
  if (operacion === 'EMITIR_RETENCIONES') return datos?.agenteRif
  return datos?.emisorRif
}

/** Solo cancela la firma quien la inició; si se inició sin persona (API key), alguien de la empresa con el permiso. */
function exigirCancelar(store, f, claims) {
  const actor = actorDe(claims)
  if (!actor) return
  if (f.iniciadaPor) {
    if (rifKey(f.iniciadaPor.rif) !== rifKey(actor.rif) || f.iniciadaPor.documento !== actor.documento) {
      throw new ReglaNegocio(403, 'FIRMA_AJENA', 'Solo puede cancelar la firma quien la inició.')
    }
    return
  }
  exigirPermiso(store, claims, f.emisorRif, PERMISO_DE_OPERACION[f.operacion])
}

/** La persona que firma en nombre de una empresa con registro de accesos; null para una persona natural o con API key. */
function personaFirmante(store, claims, rif) {
  const actor = actorDe(claims)
  if (!actor || rifKey(actor.rif) !== rifKey(rif)) return null
  const reg = registroAccesos(store, rif)
  if (!reg) return null
  const p = reg.personas.get(actor.documento ?? reg.representante)
  return p ? { documento: p.documento, nombre: p.nombre } : null
}

/** Firma de la empresa por la persona autorizada: «MARIANA … (por MANUFACTURAS ARAGUA C.A.)» en documento, NC o comprobantes. */
function marcarFirmante(store, f, doc) {
  const a = f.autorizado
  if (!a) return
  const aplicar = (firma) => {
    if (firma && !firma.enNombreDe) Object.assign(firma, { enNombreDe: firma.firmante, firmante: a.nombre, autorizado: a.documento })
  }
  if (doc.comprobanteIds) {
    const { comprobantes } = almacenRetenciones(store)
    doc.comprobanteIds.forEach((id) => aplicar(comprobantes.get(id)?.firma))
    return
  }
  aplicar(doc.firma)
  if (doc.anulacion && f.operacion === 'ANULAR_FACTURA') {
    Object.assign(doc.anulacion, { enNombreDe: doc.anulacion.por, por: a.nombre })
    aplicar(store.docs.get(doc.anulacion.notaCreditoId)?.firma)
  }
}

/** Quien gestiona las personas de `rif`: el representante (o la cabecera DEMO), o un Administrador con el permiso. */
function gestorDe(store, rif, claims, headers) {
  const actor = actorDe(claims)
  if (actor) exigirMismaEmpresa(actor, rif)
  const reg = registroAccesos(store, rif)
  if (!reg) throw noEncontrado(`${String(rif).trim().toUpperCase()} no tiene personas y accesos registrados.`)
  if (headers?.['x-prototipo-como'] === 'representante-legal') {
    // DEMO de la pantalla 48: solo quien tiene su solicitud PENDIENTE en esta empresa, y solo para ver y aprobar la suya.
    const propia = actor?.documento && !reg.personas.has(actor.documento)
      ? [...reg.solicitudes.values()].filter((s) => s.documento === actor.documento).at(-1)
      : null
    if (propia?.estado !== 'PENDIENTE') {
      throw new ReglaNegocio(403, 'DEMO_NO_DISPONIBLE', 'El DEMO «Ver como el representante legal» es solo para quien espera la aprobación de su propio acceso.')
    }
    return { reg, gestor: reg.personas.get(reg.representante), demo: propia }
  }
  if (!actor) return { reg, gestor: null, demo: null }
  const p = reg.personas.get(actor.documento ?? reg.representante)
  if (!p || p.estado !== 'ACTIVO' || !p.permisos.includes('GESTIONAR_PERSONAS')) {
    throw new ReglaNegocio(403, 'PERMISO_DENEGADO', `Solo ${nombreRep(reg)} (representante legal) o quien tenga «Gestionar personas y accesos» puede ver y cambiar los accesos de ${reg.razonSocial}.`)
  }
  return { reg, gestor: p, demo: null }
}

/** Lo que ve el DEMO: el representante y la solicitud propia, nada de las demás personas. */
function vistaDemo(reg, propia) {
  const vista = vistaRegistroAccesos(reg)
  return { ...vista, personas: vista.personas.filter((p) => p.representanteLegal), solicitudes: vista.solicitudes.filter((s) => s.id === propia.id) }
}

function personaGestionable(reg, gestor, documento) {
  const p = reg.personas.get(normalizarDocumento(documento) ?? documento)
  if (!p) throw noEncontrado('Esa persona no tiene acceso a la empresa.')
  if (p.representanteLegal) throw regla('REPRESENTANTE_LEGAL_FIJO', `${p.nombre} es el representante legal: tiene todos los permisos y no se le pueden cambiar ni quitar.`)
  if (gestor && gestor.documento === p.documento) throw regla('ACCESO_PROPIO', 'No puedes cambiar ni quitar tu propio acceso: pídeselo al representante legal.')
  return p
}

const CORREO_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/

function invitarPersona(reg, sol, at) {
  const campos = exigirCampos(sol, ['documento', 'correo', 'rol'])
  if (!campos.correo && !CORREO_RE.test(String(sol.correo).trim())) campos.correo = 'no es un correo válido'
  siHayCampos(campos)
  const { rol, permisos } = validarRol(sol)
  const persona = buscarPersona(sol.documento)
  if (reg.personas.has(persona.documento)) throw regla('PERSONA_YA_TIENE_ACCESO', `${persona.nombre} ya tiene acceso a ${reg.razonSocial}.`)
  if ([...reg.solicitudes.values()].some((s) => s.documento === persona.documento && s.estado === 'PENDIENTE')) {
    throw regla('SOLICITUD_PENDIENTE', `${persona.nombre} ya pidió acceso: apruébalo desde «Solicitudes de acceso».`)
  }
  const p = { ...persona, correo: String(sol.correo).trim(), rol, permisos, estado: 'INVITADA', representanteLegal: false, desde: null, invitadaEl: caracasIso(at) }
  reg.personas.set(p.documento, p)
  return p
}

function manejarAccesos(store, { method, path, body, headers, claims }) {
  let m
  const ok = (json, status = 200) => ({ status, json })
  const at = new Date()
  // DEMO (solo el prototipo): ver la app con el acceso de otro rol. Cuerpo {rol}: SOLO_VISUALIZACION | FACTURADOR |
  // ADMINISTRADOR | PENDIENTE | RECHAZADO | NINGUNO (vuelve a lo normal).
  if (path === '/api/v1/__prototipo/acceso' && (method === 'POST' || method === 'GET')) {
    if (method === 'POST') {
      const rol = String(body?.rol ?? '').trim().toUpperCase()
      if (rol === 'NINGUNO' || rol === '') delete store.accesoDemo
      else if (ROLES[rol]) store.accesoDemo = { estado: 'ACTIVO', rol, permisos: [...ROLES[rol]] }
      else if (rol === 'PENDIENTE' || rol === 'RECHAZADO') store.accesoDemo = { estado: rol, rol: null, permisos: [] }
      else siHayCampos({ rol: 'debe ser SOLO_VISUALIZACION, FACTURADOR, ADMINISTRADOR, PENDIENTE, RECHAZADO o NINGUNO' })
    }
    return ok({ accesoDemo: store.accesoDemo ? { estado: store.accesoDemo.estado, rol: store.accesoDemo.rol } : null })
  }
  if (method === 'GET' && path === '/api/v1/accesos/mi-acceso') return ok(miAcceso(store, claims, at))
  if (method === 'POST' && path === '/api/v1/accesos/mi-acceso/solicitud') return ok(volverASolicitar(store, claims, at), 201)
  if (method === 'GET' && (m = path.match(/^\/api\/v1\/personas\/([^/]+)$/))) {
    // Solo para quien gestiona las personas de la empresa de su login.
    if (claims?.userRif) gestorDe(store, actorDe(claims).rif, claims, {})
    return ok(buscarPersona(decodeURIComponent(m[1])))
  }
  if (!(m = path.match(/^\/api\/v1\/empresas\/([^/]+)\/accesos(\/.*)?$/))) return null
  const { reg, gestor, demo } = gestorDe(store, decodeURIComponent(m[1]), claims, headers)
  const sub = m[2] ?? ''
  if (demo && !(method === 'GET' && sub === '') && !(method === 'POST' && sub === `/solicitudes/${demo.id}/aprobacion`)) {
    throw new ReglaNegocio(403, 'DEMO_NO_DISPONIBLE', 'Con el DEMO solo se ve y se aprueba la solicitud propia.')
  }
  const vista = () => (demo ? vistaDemo(reg, demo) : vistaRegistroAccesos(reg))
  if (method === 'GET' && sub === '') return ok(vista())
  if (method === 'POST' && sub === '/invitaciones') return ok(vistaPersona(invitarPersona(reg, body, at)), 201)
  if (method === 'POST' && (m = sub.match(/^\/solicitudes\/([\w-]+)\/(aprobacion|rechazo)$/))) {
    const s = reg.solicitudes.get(m[1])
    if (!s) throw noEncontrado('La solicitud de acceso no existe.')
    if (s.estado !== 'PENDIENTE') throw regla('SOLICITUD_NO_PENDIENTE', `La solicitud de ${s.nombre} ya está ${s.estado.toLowerCase()}.`)
    if (m[2] === 'rechazo') {
      Object.assign(s, { estado: 'RECHAZADA', resueltaEl: caracasIso(at), resueltaPor: gestor?.documento ?? null })
      return ok(vistaRegistroAccesos(reg))
    }
    const { rol, permisos } = validarRol(body)
    reg.personas.set(s.documento, {
      documento: s.documento, nombre: s.nombre, correo: s.correo, rol, permisos, estado: 'ACTIVO', representanteLegal: false, desde: caracasIso(at), invitadaEl: null,
    })
    // Supuesto: la persona recibe la notificación «Aprobaron tu acceso» (el mock no la envía).
    Object.assign(s, { estado: 'APROBADA', resueltaEl: caracasIso(at), resueltaPor: gestor?.documento ?? null })
    return ok(vista())
  }
  if ((m = sub.match(/^\/personas\/([^/]+)$/))) {
    const p = personaGestionable(reg, gestor, decodeURIComponent(m[1]))
    if (method === 'PUT') {
      Object.assign(p, validarRol(body))
      return ok(vistaPersona(p))
    }
    if (method === 'DELETE') {
      reg.personas.delete(p.documento)
      return ok(vistaRegistroAccesos(reg))
    }
  }
  return null
}

// Semilla: Manufacturas Aragua (representante: Mariana) con una Facturadora, una persona de solo visualización y la
// solicitud de Beatriz (Figma 44); Comercial Los Andes (representante: Ricardo), donde Beatriz entra en espera (Figma 48).
function sembrarAccesos(store) {
  const aragua = crearRegistro(store, 'J-40123456-7', 'V-12345678', new Date(Date.UTC(2026, 7, 1, 13)))
  const alta = (reg, documento, rol, at) => {
    const p = buscarPersona(documento)
    reg.personas.set(p.documento, { ...p, rol, permisos: [...ROLES[rol]], estado: 'ACTIVO', representanteLegal: false, desde: caracasIso(at), invitadaEl: null })
  }
  alta(aragua, 'V-15123456', 'FACTURADOR', new Date(Date.UTC(2026, 7, 25, 14)))
  alta(aragua, 'V-16234567', 'SOLO_VISUALIZACION', new Date(Date.UTC(2026, 8, 10, 15)))
  solicitarAcceso(aragua, buscarPersona('V-18345678'), new Date(Date.UTC(2026, 9, 14, 21, 45)))
  crearRegistro(store, 'J-30456789-1', 'V-9876543', new Date(Date.UTC(2026, 7, 5, 13)))
  // Los Andes también hizo su registro con biometría: tras aprobar a Beatriz entra directa al módulo.
  registrarSemilla(store, 'J-30456789-1', new Date(Date.UTC(2026, 7, 5, 13)))
  return { empresasConAccesos: almacenAccesos(store).size }
}
