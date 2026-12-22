// Capa «gateway» del mock (18-nov-2026): las rutas del contrato NUEVO del módulo de facturación, donde el RIF sale del
// JWT (claim `userRif`) y no de la URL ni del cuerpo. Contrato: core-backend, rama feature/integration_core_facturador,
// docs/api-docs/invoicing/ (01-modulo … 12-acuse-documento). Más GET /api/taxpayers/billing-parties/{rif} (tax-payer real).
//
// Es una capa de alias: reescribe la petición al manejador que ya existe en facturador.mjs (`/api/v1/...`) inyectando el
// RIF del token, y devuelve lo que ese manejador devuelve. Las rutas `/api/invoicing/**` NO se reenvían en modo proxy
// (FACTURADOR_URL): el core real ya está detrás del gateway con JWT; el proxy sigue siendo solo para `/api/v1`.
import { buscarContribuyente, datosPadron, directorio, listar, libroDelCore, forma99030Del, declaracionIvaDel, presentarDeclaracionIva, declaracionRetencionesDel, presentarDeclaracionRetenciones, declaracionIgtfDel, presentarDeclaracionIgtf, retencionIslrDe, calculoRetencionIslr, emitirRetencionIslr, declaracionDppDel, calcularDeclaracionDpp, presentarDeclaracionDpp, opcionesRentaDel, iniciarRenta, guardarRenta, presentarRenta, retencionesDelCore, ReglaNegocio, problem } from './facturador.mjs'
import { salesBook, purchaseBook } from './libros-ejemplo.mjs'
import { libroPdf } from './libros-pdf.mjs'
import * as despachos from './despachos.mjs'
import * as catalogo from './catalogo.mjs'
import * as logo from './logo.mjs'

const normalizar = (rif) => String(rif ?? '').replace(/-/g, '').trim().toUpperCase()
const RIF_TOKEN_RE = /^[VEJGPC]\d{7,10}$/
const RIF_PADRON_RE = /^[VEJPGC]\d{9}$/
const TIPOS_DOCUMENTO = ['FACTURA', 'NOTA_CREDITO', 'NOTA_DEBITO', 'PROFORMA', 'ORDEN_ENTREGA', 'GUIA_DESPACHO']
const ROLES = ['EMITIDOS', 'RECIBIDOS']
const NO_STORE = { 'Cache-Control': 'no-store' }

/**
 * RIF del contribuyente que llama, leído de los claims del JWT (sin verificar la firma: el mock emite tokens alg:none).
 * Orden: `userRif` (el de auth-service y el del login del mock), `rif`, `sub`. Sin token utilizable (p. ej. el modo de
 * autenticación falsa de la app, que no manda ninguno): env MOCK_RIF_POR_DEFECTO o, si no, el RIF del login del mock
 * (V123456789, Mariana). Siempre sin guiones y en mayúsculas.
 */
export function rifDeToken(claims, porDefecto = process.env.MOCK_RIF_POR_DEFECTO || 'V123456789') {
  for (const candidato of [claims?.userRif, claims?.rif, claims?.sub]) {
    const rif = normalizar(candidato)
    if (RIF_TOKEN_RE.test(rif)) return rif
  }
  return normalizar(porDefecto)
}

export const esRutaGateway = (path) => path.startsWith('/api/invoicing/') || path.startsWith('/api/taxpayers/billing-parties/')

const problema = (status, titulo, codigo, detalle, instance, extra = {}) => ({
  status, type: 'application/problem+json', headers: NO_STORE,
  json: { type: 'about:blank', title: titulo, status, detail: detalle, instance, codigo, ...extra },
})
const noEncontrado = (detalle, instance) => problema(404, 'No encontrado', 'NO_ENCONTRADO', detalle, instance)
const invalida = (campos, instance) => problema(400, 'Solicitud inválida', 'SOLICITUD_INVALIDA', 'Revise los campos indicados.', instance, { campos })

/** Un documento es visible para su emisor y, salvo las proformas (sin valor fiscal), para su receptor. */
function visiblePara(doc, rif) {
  if (normalizar(doc.emisor.rif) === rif) return true
  return doc.tipo !== 'PROFORMA' && normalizar(doc.receptor.rif) === rif
}

function listarDocumentos(store, rif, query) {
  const instance = '/api/v1/me/documentos'
  const rol = query.get('rol')
  const tipo = query.get('tipo')
  const campos = {}
  if (rol !== null && !ROLES.includes(rol)) campos.rol = `debe ser ${ROLES.join(' o ')}`
  if (tipo !== null && !TIPOS_DOCUMENTO.includes(tipo)) campos.tipo = `debe ser uno de ${TIPOS_DOCUMENTO.join(', ')}`
  if (Object.keys(campos).length) return invalida(campos, instance)
  const emitidos = () => listar(store, { emisorRif: rif, tipo })
  const recibidos = () => listar(store, { receptorRif: rif, tipo })
  let docs
  if (rol === 'EMITIDOS') docs = emitidos()
  else if (rol === 'RECIBIDOS') docs = recibidos()
  else {
    // Sin rol: los dos, sin repetir el que el contribuyente se emitió a sí mismo.
    docs = [...new Map([...emitidos(), ...recibidos()].map((d) => [d.id, d])).values()]
      .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))
  }
  return { status: 200, json: docs, headers: NO_STORE }
}

// --- GET /api/taxpayers/billing-parties/{rif} ---
// Se compone con el directorio semilla del mock (el de GET /api/v1/contribuyentes/{rif}). Las tres cuentas del login
// traen su domicilio estructurado en server.mjs (`direccionDe`); al resto se le deduce de la dirección en texto: la
// ciudad y el estado son los dos últimos trozos y municipio y parroquia quedan en null. Los códigos de ciudad y estado
// deducidos son inventados (posición en el directorio); el core real trae los del padrón.
const PERSONALIDAD = {
  V: { code: '1', description: 'PERSONA NATURAL VENEZOLANA' },
  E: { code: '2', description: 'PERSONA NATURAL EXTRANJERA' },
  P: { code: '4', description: 'PERSONA NATURAL PASAPORTE' },
  J: { code: '3', description: 'PERSONA JURIDICA' },
  G: { code: '5', description: 'ORGANISMO GUBERNAMENTAL' },
  C: { code: '3', description: 'PERSONA JURIDICA' },
}

const trozos = (domicilio) => String(domicilio ?? '').split(',').map((t) => t.trim()).filter(Boolean)
const espaciado = (texto) => String(texto ?? '').replace(/[.,]/g, ' ').replace(/\s+/g, ' ').trim()
const codigoPor = (descripcion, pos) => ({
  code: String([...new Set(directorio().map((d) => trozos(d.domicilio).at(pos)).filter(Boolean))].sort().indexOf(descripcion) + 1),
  description: descripcion,
})

function direccionFiscal(ficha, direccionDe) {
  const e = direccionDe?.(ficha.rif)
  if (e) {
    const cat = (x) => (x ? { code: x.code, description: x.description } : null)
    return {
      line: espaciado([e.roadType?.description, e.buildingType?.description, e.premisesType?.description, e.sectorType?.description, e.city?.description, e.state?.description].filter(Boolean).join(' ')),
      postalCode: e.postalCode || null,
      city: cat(e.city), municipality: cat(e.municipality), parish: cat(e.parish), state: cat(e.state),
    }
  }
  const t = trozos(ficha.domicilio)
  if (t.length < 3) return t.length ? { line: espaciado(ficha.domicilio), postalCode: null, city: null, municipality: null, parish: null, state: null } : null
  return {
    line: espaciado(ficha.domicilio),
    postalCode: null,
    city: codigoPor(t.at(-2), -2),
    municipality: null,
    parish: null,
    state: codigoPor(t.at(-1), -1),
  }
}

export function parteFacturacion(rifPedido, { direccionDe } = {}) {
  const rif = String(rifPedido ?? '')
  const error = (status, error, code, message) => ({
    status, headers: NO_STORE,
    json: { message, status, error, code, timestamp: new Date().toISOString() },
  })
  if (!RIF_PADRON_RE.test(rif)) return error(400, 'Bad Request', 'TAXPAYER_RIF_INVALID', 'El RIF debe ser una letra (V, E, J, P, G o C) seguida de nueve dígitos, sin guiones.')
  const indice = directorio().findIndex((d) => normalizar(d.rif) === rif)
  if (indice === -1) return error(404, 'Not Found', 'TAXPAYER_NOT_FOUND', `No se encontró un contribuyente con el RIF ${rif}.`)
  const ficha = buscarContribuyente(rif)
  const natural = /^[VEP]/.test(rif)
  return {
    status: 200, headers: NO_STORE,
    json: {
      taxpayerId: 1000 + indice,
      rif,
      personhood: PERSONALIDAD[rif[0]],
      namePrefix: null,
      name: ficha.nombre,
      nationalId: natural ? datosPadron(rif).cedula.replace(/\D/g, '') : null,
      fiscalAddress: direccionFiscal(ficha, direccionDe),
      phone: ficha.telefono ? ficha.telefono.replace(/\D/g, '') : null,
      email: ficha.correo ?? null,
    },
  }
}

/**
 * Resuelve una petición del gateway. Devuelve `{ respuesta }` (ya resuelta aquí) o `{ path, body, instance }`: la misma
 * petición reescrita a la ruta `/api/v1/...` equivalente, con el RIF del token puesto, para el manejador del facturador
 * (que debe llamarse sin claims y con la X-API-Key: no aplican los permisos de persona del prototipo).
 */
export function resolver(store, { method, path, query, body, headers = {} }, claims, { direccionDe } = {}) {
  const rif = rifDeToken(claims)
  // Mi catálogo con ejemplos y altas/cambios/bajas en memoria (catalogo.mjs); antes que el catálogo vacío de despachos.apoyo.
  const cat = catalogo.manejar(store, { method, path, body }, rif)
  if (cat) return { respuesta: cat }
  // Logo de las facturas (Personalización), en memoria (logo.mjs).
  const lg = logo.manejar(store, { method, path, body }, rif)
  if (lg) return { respuesta: lg }
  // Retenciones con el contrato real del core (estados, emitir, lista, XML, TXT de la forma 35).
  const ret = retencionesDelCore(store, { method, path, query, body }, rif)
  if (ret) return { respuesta: ret }
  // Demo OE/GD flujo unico: contrato nuevo de despachos (despachos.mjs).
  const desp = despachos.manejar(store, { method, path, query, body, headers }, rif)
  if (desp) return { respuesta: desp }
  // Demo OE/GD: tasa BCV y retenciones con el contrato del gateway real (lo que la web y la app piden en el flujo).
  const ap = despachos.apoyo(store, { method, path, query }, rif)
  if (ap) return { respuesta: ap }
  const de = (path, instance, cuerpo = body) => ({ path, body: cuerpo, instance })
  const objeto = (x) => (x && typeof x === 'object' && !Array.isArray(x) ? x : null)
  let m

  if ((m = path.match(/^\/api\/taxpayers\/billing-parties\/([^/]+)$/))) {
    if (method !== 'GET') return { respuesta: noEncontrado(`No existe ${method} ${path}.`, path) }
    return { respuesta: parteFacturacion(decodeURIComponent(m[1]), { direccionDe }) }
  }

  if (method === 'GET' && path === '/api/invoicing/module') return de(`/api/v1/contribuyentes/${rif}/modulo-facturacion`, '/api/v1/me/modulo-facturacion')
  if (method === 'GET' && path === '/api/invoicing/certificate') return de(`/api/v1/certificados/${rif}`, '/api/v1/me/certificado')
  if (method === 'POST' && path === '/api/invoicing/certificate/sync') return de(`/api/v1/certificados/${rif}/sincronizacion`, '/api/v1/me/certificado/sincronizacion')

  if (method === 'POST' && path === '/api/invoicing/certificate/requests') {
    // Solo cuentan `datos` (con el RIF del token, sin `solicitante` ni `empresa`: así es el alta con el padrón) y `cedula`.
    const datos = objeto(body?.datos)
    const cuerpo = body?.__multipart
      ? {
          __multipart: true,
          ...(body.datos === undefined ? {} : { datos: datos ? (({ solicitante, empresa, ...resto }) => ({ ...resto, rif }))(datos) : body.datos }),
          __archivos: (body.__archivos ?? []).filter((a) => a.campo === 'cedula'),
        }
      : body
    return de('/api/v1/certificados/solicitudes', '/api/v1/me/certificado/solicitudes', cuerpo)
  }

  if (method === 'POST' && path === '/api/invoicing/proformas') {
    const cita = despachos.citar(store, rif, body)
    if (cita.problema) return { respuesta: cita.problema }
    const { despachoReferido, guiaReferida, ...resto } = objeto(body) ?? {}
    const cuerpo = objeto(body) ? { ...resto, emisor: { ...objeto(body.emisor), rif } } : body
    return { ...de('/api/v1/proformas', '/api/v1/me/proformas', cuerpo), cita: cita.ref }
  }

  if (method === 'POST' && (m = path.match(/^\/api\/invoicing\/proformas\/([\w-]+)\/conversion$/))) {
    const doc = store.docs.get(m[1])
    if (doc && normalizar(doc.emisor.rif) !== rif) return { respuesta: noEncontrado('El documento no existe.', `/api/v1/me/proformas/${m[1]}/conversion`) }
    return de(`/api/v1/proformas/${m[1]}/conversion`, `/api/v1/me/proformas/${m[1]}/conversion`)
  }

  if (method === 'POST' && (m = path.match(/^\/api\/invoicing\/invoices\/([\w-]+)\/(credit|debit)-notes$/))) {
    const sufijo = m[2] === 'credit' ? 'notas-credito' : 'notas-debito'
    const doc = store.docs.get(m[1])
    if (doc && normalizar(doc.emisor.rif) !== rif) return { respuesta: noEncontrado('La factura no existe.', `/api/v1/me/facturas/${m[1]}/${sufijo}`) }
    return de(`/api/v1/facturas/${m[1]}/${sufijo}`, `/api/v1/me/facturas/${m[1]}/${sufijo}`, objeto(body) ? { ...body, emisorRif: rif } : body)
  }

  // Orden de entrega y guía de despacho (plan móvil M3, 06-dic-2026): el mismo esquema que las notas.
  if (method === 'POST' && (m = path.match(/^\/api\/invoicing\/invoices\/([\w-]+)\/(delivery-orders|dispatch-guides)$/))) {
    const sufijo = m[2] === 'delivery-orders' ? 'ordenes-entrega' : 'guias-despacho'
    const doc = store.docs.get(m[1])
    if (doc && normalizar(doc.emisor.rif) !== rif) return { respuesta: noEncontrado('La factura no existe.', `/api/v1/me/facturas/${m[1]}/${sufijo}`) }
    return de(`/api/v1/facturas/${m[1]}/${sufijo}`, `/api/v1/me/facturas/${m[1]}/${sufijo}`, objeto(body) ? { ...body, emisorRif: rif } : body)
  }

  // Paso 2 del plan del 07-dic: la orden y la guía sin factura (el RIF del emisor es el del token) y los borradores del QR.
  if (method === 'POST' && (m = path.match(/^\/api\/invoicing\/(delivery-orders|dispatch-guides)$/))) {
    const sufijo = m[1] === 'delivery-orders' ? 'ordenes-entrega' : 'guias-despacho'
    return de(`/api/v1/${sufijo}`, `/api/v1/me/${sufijo}`, objeto(body) ? { ...body, emisorRif: rif } : body)
  }
  if (method === 'POST' && path === '/api/invoicing/dispatch-drafts') {
    return de('/api/v1/borradores-despacho', '/api/v1/me/borradores-despacho', objeto(body) ? { ...body, emisorRif: rif } : body)
  }
  if ((m = path.match(/^\/api\/invoicing\/dispatch-drafts\/([\w-]+)(\/issuance)?$/))) {
    const instance = `/api/v1/me/borradores-despacho/${m[1]}${m[2] ? '/emision' : ''}`
    // Un borrador de otro contribuyente es indistinguible de uno que no existe.
    const b = store.borradores?.get(m[1])
    if (!b || b.emisorRif !== rif) return { respuesta: noEncontrado('El borrador no existe.', instance) }
    if (method === 'GET' && !m[2]) return de(`/api/v1/borradores-despacho/${m[1]}`, instance)
    if (method === 'POST' && m[2]) return de(`/api/v1/borradores-despacho/${m[1]}/emision`, instance, { ...(objeto(body) ?? {}), emisorRif: rif })
    return { respuesta: noEncontrado(`No existe ${method} ${path}.`, path) }
  }

  if (method === 'GET' && path === '/api/invoicing/documents') return { respuesta: listarDocumentos(store, rif, query) }

  if (method === 'GET' && (m = path.match(/^\/api\/invoicing\/documents\/([\w-]+)(?:\/(xml|acknowledgement))?$/))) {
    const sufijo = m[2] === 'acknowledgement' ? 'acuse' : m[2]
    const instance = `/api/v1/me/documentos/${m[1]}${sufijo ? `/${sufijo}` : ''}`
    const doc = store.docs.get(m[1])
    // Un documento de otro contribuyente es indistinguible de uno que no existe.
    if (doc && !visiblePara(doc, rif)) return { respuesta: noEncontrado('El documento no existe.', instance) }
    return de(`/api/v1/documentos/${m[1]}${sufijo ? `/${sufijo}` : ''}`, instance)
  }

  // Libros de ventas y de compras con el contrato real del core (GET /api/v1/me/libros/ventas|compras).
  // PDF del libro: período completo, con los mismos datos (reales o de ejemplo) que ve la pantalla.
  if (method === 'GET' && (m = path.match(/^\/api\/invoicing\/books\/(sales|purchases)\/pdf$/))) {
    const ventas = m[1] === 'sales'
    const instance = `/api/v1/me/libros/${ventas ? 'ventas' : 'compras'}/pdf`
    try {
      const periodo = query.get('periodo')
      if (!periodo) return { respuesta: invalida({ periodo: 'es obligatorio (AAAAMM)' }, instance) }
      let libro = libroDelCore(store, rif, ventas ? 'VENTAS' : 'COMPRAS', periodo)
      if (!libro.renglones.length) libro = { ...(ventas ? salesBook : purchaseBook)(libro.rif, periodo), ejemplo: true }
      const nombre = `libro-${ventas ? 'ventas' : 'compras'}-${periodo}${libro.ejemplo ? '-EJEMPLO' : ''}.pdf`
      return { respuesta: { status: 200, type: 'application/pdf', body: libroPdf(libro, ventas, periodo), headers: { ...NO_STORE, 'content-disposition': `attachment; filename="${nombre}"` } } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  if (method === 'GET' && (m = path.match(/^\/api\/invoicing\/books\/(sales|purchases)$/))) {
    const instance = `/api/v1/me/libros/${m[1] === 'sales' ? 'ventas' : 'compras'}`
    try {
      const periodo = query.get('periodo')
      if (!periodo) return { respuesta: invalida({ periodo: 'es obligatorio (AAAAMM)' }, instance) }
      let libro = libroDelCore(store, rif, m[1] === 'sales' ? 'VENTAS' : 'COMPRAS', periodo)
      // Mes sin documentos: el mismo ejemplo de la Web (mock/books.mjs), marcado para que la app avise que no son reales.
      if (!libro.renglones.length) libro = { ...(m[1] === 'sales' ? salesBook : purchaseBook)(libro.rif, periodo), ejemplo: true }
      return { respuesta: { status: 200, json: libro, headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Períodos de los libros y cierre del mes (propuesta A4, 19-dic): el RIF sale del token y se reescribe a la ruta del core
  // (/api/v1/libros/{rif}/periodos...), la que ya tiene. En el gateway real sería /api/v1/me/libros/periodos[...].
  if (method === 'GET' && path === '/api/invoicing/books/periods') return de(`/api/v1/libros/${rif}/periodos`, '/api/v1/me/libros/periodos')
  if ((m = path.match(/^\/api\/invoicing\/books\/periods\/([^/]+)(\/close)?$/))) {
    if (method === 'GET' && !m[2]) return de(`/api/v1/libros/${rif}/periodos/${m[1]}`, `/api/v1/me/libros/periodos/${m[1]}`)
    if (method === 'POST' && m[2]) return de(`/api/v1/libros/${rif}/periodos/${m[1]}/cierre`, `/api/v1/me/libros/periodos/${m[1]}/cierre`)
  }

  // Declaración de IVA del mes (propuesta C2, 19-dic): estado y presentación firmada.
  if (path === '/api/invoicing/declarations/vat' && (method === 'GET' || method === 'POST')) {
    const instance = '/api/v1/me/declaraciones/iva'
    try {
      if (method === 'POST') return { respuesta: { status: 201, json: presentarDeclaracionIva(store, rif, body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
      const periodo = query.get('periodo')
      if (!periodo) return { respuesta: invalida({ periodo: 'es obligatorio (AAAAMM)' }, instance) }
      return { respuesta: { status: 200, json: declaracionIvaDel(store, rif, periodo), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Forma 35, retenciones de IVA por quincena (propuesta C3, 19-dic): estado y presentación firmada. Solo agentes.
  if (path === '/api/invoicing/declarations/withholdings' && (method === 'GET' || method === 'POST')) {
    const instance = '/api/v1/me/declaraciones/retenciones'
    try {
      if (method === 'POST') return { respuesta: { status: 201, json: presentarDeclaracionRetenciones(store, rif, body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
      const periodo = query.get('periodo')
      const quincena = query.get('quincena')
      if (!periodo || !quincena) return { respuesta: invalida({ ...(periodo ? {} : { periodo: 'es obligatorio (AAAAMM)' }), ...(quincena ? {} : { quincena: 'es obligatoria (1 o 2)' }) }, instance) }
      return { respuesta: { status: 200, json: declaracionRetencionesDel(store, rif, periodo, quincena), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Renta (ISLR), definitiva y estimada (propuesta C5b, 19-dic): opciones, borrador recalculado por el core y presentación firmada.
  if ((m = path.match(/^\/api\/invoicing\/declarations\/islr(?:\/(options)|\/([A-Za-z0-9-]+)\/(items|register))?$/))) {
    const instance = '/api/v1/me/declaraciones/islr' + (m[1] ? '/opciones' : m[2] ? `/${m[2]}/${m[3]}` : '')
    try {
      if (method === 'GET' && m[1]) return { respuesta: { status: 200, json: opcionesRentaDel(store, rif), headers: NO_STORE } }
      if (method === 'POST' && !m[1] && !m[2]) return { respuesta: { status: 200, json: iniciarRenta(store, rif, body ?? {}), headers: NO_STORE } }
      if (method === 'PUT' && m[3] === 'items') return { respuesta: { status: 200, json: guardarRenta(store, rif, m[2], body ?? {}), headers: NO_STORE } }
      if (method === 'POST' && m[3] === 'register') return { respuesta: { status: 201, json: presentarRenta(store, rif, m[2], body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Aporte DPP, forma 99019 (propuesta C6, 19-dic): estado del mes, cálculo del core y presentación firmada.
  if ((m = path.match(/^\/api\/invoicing\/declarations\/dpp(\/calculation)?$/))) {
    const instance = '/api/v1/me/declaraciones/dpp' + (m[1] ? '/calculo' : '')
    try {
      if (method === 'POST' && m[1]) return { respuesta: { status: 200, json: calcularDeclaracionDpp(store, rif, body ?? {}), headers: NO_STORE } }
      if (method === 'POST') return { respuesta: { status: 201, json: presentarDeclaracionDpp(store, rif, body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
      if (method === 'GET' && !m[1]) {
        const periodo = query.get('periodo')
        if (!periodo) return { respuesta: invalida({ periodo: 'es obligatorio (AAAAMM)' }, instance) }
        return { respuesta: { status: 200, json: declaracionDppDel(store, rif, periodo), headers: NO_STORE } }
      }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Retención de ISLR sobre un documento recibido (propuesta C5, 19-dic): estado, cálculo del core y comprobante firmado.
  if ((m = path.match(/^\/api\/invoicing\/withholdings\/islr(?:\/documents\/([\w-]+)(\/calculation)?)?$/))) {
    const instance = '/api/v1/me/retenciones/islr'
    try {
      if (method === 'POST' && !m[1]) return { respuesta: { status: 201, json: emitirRetencionIslr(store, rif, body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
      if (method === 'GET' && m[1] && !m[2]) return { respuesta: { status: 200, json: retencionIslrDe(store, rif, m[1]), headers: NO_STORE } }
      if (method === 'GET' && m[1] && m[2]) return { respuesta: { status: 200, json: calculoRetencionIslr(store, rif, m[1], query.get('concepto'), query.get('porcentaje')), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Forma 99021, IGTF por quincena (propuesta C4, 19-dic): planilla y presentación firmada. Solo quien percibe IGTF.
  if (path === '/api/invoicing/declarations/igtf' && (method === 'GET' || method === 'POST')) {
    const instance = '/api/v1/me/declaraciones/igtf'
    try {
      if (method === 'POST') return { respuesta: { status: 201, json: presentarDeclaracionIgtf(store, rif, body ?? {}, headers['idempotency-key'], new Date()), headers: NO_STORE } }
      const periodo = query.get('periodo')
      const quincena = query.get('quincena')
      if (!periodo || !quincena) return { respuesta: invalida({ ...(periodo ? {} : { periodo: 'es obligatorio (AAAAMM)' }), ...(quincena ? {} : { quincena: 'es obligatoria (1 o 2)' }) }, instance) }
      return { respuesta: { status: 200, json: declaracionIgtfDel(store, rif, periodo, quincena), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  // Planilla de la forma 99030 (propuesta C1, 19-dic): las casillas de la declaración de IVA del mes.
  if (method === 'GET' && path === '/api/invoicing/books/forma-99030') {
    const instance = '/api/v1/me/libros/forma-99030'
    try {
      const periodo = query.get('periodo')
      if (!periodo) return { respuesta: invalida({ periodo: 'es obligatorio (AAAAMM)' }, instance) }
      return { respuesta: { status: 200, json: forma99030Del(store, rif, periodo), headers: NO_STORE } }
    } catch (e) {
      if (e instanceof ReglaNegocio) return { respuesta: problem(e, instance) }
      throw e
    }
  }

  return { respuesta: noEncontrado(`No existe ${method} ${path}.`, path) }
}

/** Respuesta del manejador del facturador ya adaptada al borde: no-store, sin el Location del `/api/v1` y con la instancia del core. */
export function finalizar(resp, instance) {
  const { Location, ...headers } = resp.headers ?? {}
  const salida = { ...resp, headers: { ...headers, ...NO_STORE } }
  if (instance && salida.json && typeof salida.json === 'object' && 'instance' in salida.json) salida.json = { ...salida.json, instance }
  return salida
}
