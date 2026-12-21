// Órdenes de entrega y guías de despacho con el contrato del flujo único (core-facturador, rama
// feature/fe_despacho-flujo-unico, docs/DESPACHOS_FLUJO_UNICO.md y guía del front §14.5). Solo para la demo local:
// simula en memoria las rutas del gateway `/api/invoicing/dispatches/**` y `/api/invoicing/documents/{id}/dispatches`
// con las mismas reglas que el core (U1-U24 de notas/2026-12-14-oe-gd-flujo-unico/DECISIONES.md).
import { randomUUID, createHash } from 'node:crypto'
import {
  ReglaNegocio, problem, verificarPin, certificadoActivo, siguienteNumero, caracasIso, rifKey, ALICUOTAS, buscarContribuyente,
} from './facturador.mjs'

const NO_STORE = { 'Cache-Control': 'no-store' }
const TIPOS = { ORDEN_ENTREGA: 'Orden de entrega', GUIA_DESPACHO: 'Guía de despacho' }
const MOTIVOS = {
  VENTA: 'Venta', CONSIGNACION: 'Consignación', TRASLADO_ALMACENES: 'Traslado entre almacenes',
  REPARACION: 'Reparación', DEVOLUCION: 'Devolución', OTRO: 'Otro',
}
const UNIDADES = ['UND', 'CAJA', 'BULTO', 'PAQ', 'DOC', 'PAR', 'KG', 'TON', 'LT', 'M3']
const UNIDADES_MEDIDA = ['KG', 'TON', 'LT', 'M3']

const r2 = (x) => Math.round((Number(x) + Number.EPSILON) * 100) / 100
const r3 = (x) => Math.round((Number(x) + Number.EPSILON) * 1000) / 1000
const decimales = (v) => { const s = String(v); const i = s.indexOf('.'); return i < 0 ? 0 : s.length - i - 1 }
const vacio = (v) => v === undefined || v === null || String(v).trim() === ''
const regla = (codigo, mensaje, extra) => new ReglaNegocio(422, codigo, mensaje, extra)
const noEncontrado = (id) => new ReglaNegocio(404, 'NO_ENCONTRADO', `No existe la orden de entrega o guía de despacho ${id}.`)
const invalida = (campos) => new ReglaNegocio(400, 'SOLICITUD_INVALIDA', 'Revise los campos indicados.', { campos })

const despachos = (store) => (store.despachos ??= new Map())

/** El estado de antes, derivado (compatibilidad §14.5). */
const estadoDerivado = (d) => (d.entregadaEn ? 'ENTREGADA' : d.facturacion === 'PENDIENTE' ? 'PENDIENTE_FACTURAR' : 'FACTURADA')

/** El despacho tal como lo devuelve el core (`DespachoResponse`). */
export function vista(d) {
  const conPeso = d.lineas.some((l) => l.pesoKg !== null)
  return {
    ...d,
    estado: estadoDerivado(d),
    totalReferencial: d.conPrecios ? r2(d.lineas.reduce((s, l) => s + (l.subtotal ?? 0), 0)) : null,
    pesoTotalKg: conPeso ? r3(d.lineas.reduce((s, l) => s + (l.pesoKg ?? 0), 0)) : null,
  }
}

const refFactura = (f) => ({ id: f.id, numero: f.numero, numeroControl: f.numeroControl, fechaEmision: f.fechaEmision })
const refCita = (d) => ({ id: d.id, numero: d.numero, numeroControl: d.numeroControl, fechaEmision: d.fechaEmision, tipo: d.tipo })
/** Como el core (15/12): la factura anulada con nota de crédito no ampara un despacho nuevo ni se registra en uno. */
function exigirFacturaSinAnular(fac) {
  if (fac.estado === 'ANULADO') throw regla('FACTURA_ANULADA', `La factura Nº ${fac.numero} está anulada con una nota de crédito: no ampara despachos.`)
}

const facturaVigente = (store, f) => f && store.docs.get(f.id)?.estado !== 'ANULADO'

/** Lo entregado por línea de una factura: suma las órdenes y guías vigentes que nacieron de ella (U16). */
function entregado(store, facturaId) {
  const porLinea = new Map()
  for (const d of despachos(store).values()) {
    if (d.vigencia === 'ANULADA') continue
    // La que nació de la factura dice su línea; la que la factura cita es 1:1, en el mismo orden.
    if (d.origenFactura === facturaId) for (const l of d.lineas) porLinea.set(l.lineaFactura, (porLinea.get(l.lineaFactura) ?? 0) + l.cantidad)
    else if (!d.origenFactura && d.factura?.id === facturaId) d.lineas.forEach((l, i) => porLinea.set(i + 1, (porLinea.get(i + 1) ?? 0) + l.cantidad))
  }
  return porLinea
}

// --- Validaciones como las del core (ReglasDespacho, DespachoService y MiDespachoRequest) ---

const MAX_TEXTO = 250
const MAX_LINEAS = 500
const RIF_FORMATO = /^[VEJGPC]\d{7,10}$/
// Character.isISOControl de Java: U+0000-U+001F y U+007F-U+009F (incluye saltos de linea y tabuladores).
// eslint-disable-next-line no-control-regex
const CONTROL_RE = /[\u0000-\u001f\u007f-\u009f]/

/** `ReglasDespacho.opcional`: sin saltos de línea ni caracteres de control, recortado y hasta `max` caracteres. */
function opcional(campo, v, max = MAX_TEXTO) {
  if (vacio(v)) return null
  const s = String(v)
  if (CONTROL_RE.test(s)) throw regla('DESPACHO_TEXTO_INVALIDO', `El campo ${campo} no admite saltos de línea ni caracteres de control.`)
  const limpio = s.trim()
  if (limpio.length > max) throw regla('DESPACHO_TEXTO_INVALIDO', `El campo ${campo} admite como máximo ${max} caracteres.`)
  return limpio
}

/** `ReglasDespacho.obligatorio`. */
function obligatorio(campo, v, max, codigo, mensaje) {
  const limpio = opcional(campo, v, max)
  if (limpio === null) throw regla(codigo, mensaje)
  return limpio
}

/** `Rif.validar`: sin guiones ni espacios y en mayúsculas (así lo guarda y lo devuelve el core). */
function rifValido(v, rol) {
  const n = String(v ?? '').replace(/[\s-]/g, '').toUpperCase()
  if (!RIF_FORMATO.test(n)) throw regla('RIF_INVALIDO', `El RIF del ${rol} no tiene un formato válido (ejemplo: V123456789 o V-12345678-9).`)
  return n
}

/** `ReglasDespacho.unidad`: sin espacios y en mayúsculas (« caja » → CAJA, «m 3» → M3), de la lista. */
function unidadDe(v) {
  const u = obligatorio('lineas.unidad', v, 20, 'UNIDAD_REQUERIDA', 'Indique la unidad de cada bien (p. ej. UND, KG, CAJA).')
  const n = u.replace(/\s+/g, '').toUpperCase()
  if (!UNIDADES.includes(n)) throw regla('UNIDAD_INVALIDA', `La unidad «${u}» no es válida. Use una de: ${UNIDADES.join(', ')}.`)
  return n
}

const numero = (v) => (vacio(v) ? null : Number(v))

/** `ReglasDespacho.cantidad`: mayor que cero, hasta 6 decimales. */
function cantidadDe(v) {
  const n = numero(v)
  if (n === null || !(n > 0) || decimales(v) > 6) throw regla('CANTIDAD_INVALIDA', 'Cada línea lleva una cantidad mayor que cero, con 6 decimales como máximo.')
  return n
}

/** `ReglasDespacho.peso`: mayor que cero, hasta 3 decimales; nulo si no viene. */
function pesoDe(campo, v) {
  const n = numero(v)
  if (n === null) return null
  if (!(n > 0) || decimales(v) > 3) throw regla('PESO_INVALIDO', `El campo ${campo} debe ser mayor que cero, con 3 decimales como máximo.`)
  return n
}

/** `ReglasDespacho.precio`: mayor que cero, hasta 2 decimales; nulo si no viene. */
function precioDe(v) {
  const n = numero(v)
  if (n === null) return null
  if (!(n > 0) || decimales(v) > 2) throw regla('PRECIO_INVALIDO', 'El precio unitario debe ser mayor que cero, con 2 decimales como máximo.')
  return n
}

/** `ReglasDespacho.exigirPrecios` (solo sin factura), con el interruptor de precio obligatorio encendido. */
function exigirPrecios(motivo, conPrecios, lineas) {
  const conPrecio = lineas.filter((l) => l.precioUnitario !== null).length
  if (motivo === 'TRASLADO_ALMACENES') {
    if (conPrecios || conPrecio > 0) throw regla('PRECIO_NO_APLICA', 'El traslado entre almacenes no lleva precios.')
    return
  }
  if (motivo === 'VENTA') {
    if (!conPrecios || conPrecio < lineas.length) throw regla('PRECIO_REQUERIDO', 'En una venta indique el precio unitario de todas las líneas (conPrecios = true).')
    return
  }
  if (conPrecios ? conPrecio < lineas.length : conPrecio > 0) {
    throw regla('PRECIO_INCOMPLETO', conPrecios ? 'Con precios, indique el precio unitario de todas las líneas.' : 'Sin precios (conPrecios = false), ninguna línea lleva precio unitario.')
  }
}

/** `ReglasDespacho.precioReferencial`: unitario neto, sin IVA y tras el descuento del ítem, a 2 decimales. */
function precioReferencial(fac, it) {
  const tasa = ALICUOTAS[it.alicuota]?.tasa ?? 0
  let neto = r2(it.cantidad * it.precio) - (Number(it.descuento) || 0)
  if (fac.preciosIncluyenIva && tasa > 0) neto = neto / (1 + tasa)
  return r2(neto / it.cantidad)
}

/** `ReglasDespacho.motivo`: con factura siempre VENTA; sin factura obligatorio (la orden, por compatibilidad, es traslado). */
function motivoDe(tipo, conFactura, motivo) {
  if (!vacio(motivo) && !MOTIVOS[motivo]) throw invalida({ motivo: 'valor no válido' })
  if (conFactura) {
    if (!vacio(motivo) && motivo !== 'VENTA') throw regla('MOTIVO_DESPACHO_INVALIDO', 'El despacho de una factura tiene motivo «Venta».')
    return 'VENTA'
  }
  if (!vacio(motivo)) return motivo
  if (tipo === 'ORDEN_ENTREGA') return 'TRASLADO_ALMACENES'
  throw regla('MOTIVO_DESPACHO_REQUERIDO', `Indique el motivo del traslado de la ${TIPOS[tipo].toLowerCase()}.`)
}

/** Valida y arma un despacho nuevo en el orden en que lo hace el core. Lanza `ReglaNegocio`. */
function armar(store, rif, body, at) {
  // Lo que el core rechaza al leer el JSON (MiDespachoRequest): 400 SOLICITUD_INVALIDA.
  const campos = {}
  if (!vacio(body?.tipo) && !TIPOS[body.tipo]) campos.tipo = 'valor no válido'
  if (!Array.isArray(body?.lineas) || body.lineas.length === 0) campos.lineas = 'no debe estar vacío'
  else if (body.lineas.length > MAX_LINEAS) campos.lineas = `el tamaño debe estar entre 1 y ${MAX_LINEAS}`
  if (!body?.transporte || typeof body.transporte !== 'object') campos.transporte = 'no debe ser nulo'
  if (Object.keys(campos).length) throw invalida(campos)

  const tipo = body.tipo
  if (!TIPOS[tipo]) throw regla('TIPO_DESPACHO_REQUERIDO', 'Indique el tipo: ORDEN_ENTREGA o GUIA_DESPACHO.')

  // La factura de la que nace: del mismo emisor (si no, 404) y factura (no proforma ni nota).
  let fac = null
  if (!vacio(body.facturaId)) {
    fac = store.docs.get(body.facturaId)
    if (!fac || rifKey(fac.emisor.rif) !== rif) throw new ReglaNegocio(404, 'NO_ENCONTRADO', `No existe la factura ${body.facturaId}.`)
    if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'Solo se amparan o se registran facturas emitidas.')
    exigirFacturaSinAnular(fac)
  }
  const conFactura = fac !== null
  const motivo = motivoDe(tipo, conFactura, body.motivo)
  const motivoDescripcion = opcional('motivoDescripcion', body.motivoDescripcion)
  if (motivo === 'OTRO' && motivoDescripcion === null) throw regla('MOTIVO_DESCRIPCION_REQUERIDA', 'Con el motivo «Otro» describa el motivo del traslado.')

  // Emisor: el de la solicitud o, si no viene y hay factura, el de la factura. El RIF siempre es el del token.
  let emisor
  if (vacio(body.emisor?.nombre) && conFactura) emisor = { rif, nombre: fac.emisor.nombre, domicilio: fac.emisor.domicilio ?? null }
  else {
    emisor = {
      rif,
      nombre: obligatorio('emisor.nombre', body.emisor?.nombre, 150, 'EMISOR_REQUERIDO', 'Indique el nombre o razón social del emisor.'),
      domicilio: obligatorio('emisor.domicilio', body.emisor?.domicilio, 250, 'DOMICILIO_EMISOR_REQUERIDO', 'Indique el domicilio fiscal del emisor.'),
    }
  }

  // Destinatario: el de la solicitud; si no viene, el receptor de la factura o, en el traslado entre almacenes, el emisor.
  let destinatario
  const d0 = body.destinatario
  if (vacio(d0?.rif) && vacio(d0?.nombre)) {
    if (conFactura) destinatario = { rif: rifKey(fac.receptor.rif), nombre: fac.receptor.nombre }
    else if (motivo === 'TRASLADO_ALMACENES') destinatario = { rif: emisor.rif, nombre: emisor.nombre }
    else throw regla('DESTINATARIO_REQUERIDO', 'Indique el RIF y el nombre de quien recibe la mercancía.')
  } else {
    destinatario = {
      rif: rifValido(d0.rif, 'destinatario'),
      nombre: obligatorio('destinatario.nombre', d0.nombre, 150, 'DESTINATARIO_REQUERIDO', 'Indique el RIF y el nombre de quien recibe la mercancía.'),
    }
  }

  const direccionDestino = obligatorio('direccionDestino', body.direccionDestino, MAX_TEXTO, 'DIRECCION_DESTINO_REQUERIDA', 'Indique la dirección de destino.')
  const hoy = caracasIso(at).slice(0, 10)
  const fechaTraslado = vacio(body.fechaTraslado) ? hoy : String(body.fechaTraslado)
  if (fechaTraslado < hoy) throw regla('FECHA_TRASLADO_INVALIDA', `La fecha del traslado no puede ser anterior a la de emisión (${hoy}).`)

  const mensajeTransporte = 'Indique el transporte: placa, cédula y nombre del conductor.'
  const tr = body.transporte
  // Regla recibida el 16/12/2026 (cita sin verificar contra la Gaceta): el tipo de vehículo fija la licencia que se exige.
  const TIPOS_VEHICULO = { MOTO: '2DA', AUTOMOVIL: '3RA', CAMIONETA: '3RA', VAN: '3RA', CAMION_LIGERO: '4TA', CAMION: '5TA', GANDOLA: '5TA' }
  const tipoVehiculo = vacio(tr.tipoVehiculo) ? null : String(tr.tipoVehiculo)
  if (tipoVehiculo && !(tipoVehiculo in TIPOS_VEHICULO)) throw regla('TIPO_VEHICULO_INVALIDO', 'El tipo de vehículo no es válido.')
  const transporte = {
    placa: obligatorio('transporte.placa', tr.placa, 15, 'TRANSPORTE_REQUERIDO', mensajeTransporte),
    vehiculo: opcional('transporte.vehiculo', tr.vehiculo, 100),
    tipoVehiculo,
    marca: opcional('transporte.marca', tr.marca, 50),
    modelo: opcional('transporte.modelo', tr.modelo, 50),
    numeroTransporte: opcional('transporte.numeroTransporte', tr.numeroTransporte, 50),
    conductorCedula: obligatorio('transporte.conductorCedula', tr.conductorCedula, 15, 'TRANSPORTE_REQUERIDO', mensajeTransporte),
    conductorNombre: obligatorio('transporte.conductorNombre', tr.conductorNombre, 150, 'TRANSPORTE_REQUERIDO', mensajeTransporte),
    licencia: tipoVehiculo ? TIPOS_VEHICULO[tipoVehiculo] : opcional('transporte.licencia', tr.licencia, 50),
    contacto: opcional('transporte.contacto', tr.contacto, 50),
  }

  // Líneas, en el orden del core: línea de factura, unidad, descripción, pesos, peso exigido, precio, cantidad.
  let lineas = body.lineas.map((l, i) => {
    if (!conFactura && !vacio(l?.lineaFactura)) throw regla('LINEA_FACTURA_NO_APLICA', 'Solo el despacho de una factura indica líneas de factura.')
    const unidad = unidadDe(l?.unidad)
    const descripcion = conFactura
      ? opcional('lineas.descripcion', l?.descripcion) ?? ''
      : obligatorio('lineas.descripcion', l?.descripcion, MAX_TEXTO, 'DESCRIPCION_REQUERIDA', 'Describa cada bien trasladado.')
    const pesoUnitarioKg = pesoDe('lineas.pesoUnitarioKg', l?.pesoUnitarioKg)
    const pesoTotalKg = pesoDe('lineas.pesoTotalKg', l?.pesoTotalKg)
    if (!UNIDADES_MEDIDA.includes(unidad) && pesoUnitarioKg === null && pesoTotalKg === null) {
      throw regla('PESO_REQUERIDO', `La línea ${i + 1} (unidad ${unidad}) debe indicar el peso unitario o el peso total en kilogramos.`)
    }
    const precioUnitario = conFactura ? null : precioDe(l?.precioUnitario)
    const cantidad = cantidadDe(l?.cantidad)
    return { linea: i + 1, lineaFactura: conFactura ? numero(l?.lineaFactura) : null, cantidad, unidad, descripcion, precioUnitario, pesoUnitarioKg, pesoTotalKg }
  })
  // Con factura, `conPrecios` y los precios del cliente se ignoran (ni se validan): se copian de la factura.
  if (!conFactura) exigirPrecios(motivo, body.conPrecios === true, lineas)
  if (conFactura) lineas = lineasDeFactura(store, fac, lineas)

  lineas = lineas.map((l) => {
    const pesoKg = l.pesoTotalKg ?? (l.pesoUnitarioKg !== null ? r3(l.cantidad * l.pesoUnitarioKg) : null)
    return { ...l, subtotal: l.precioUnitario === null ? null : r2(l.cantidad * l.precioUnitario), pesoKg }
  })

  const facturacion = conFactura ? 'FACTURADA' : motivo === 'VENTA' ? 'PENDIENTE' : 'NO_APLICA'
  // `conPrecios` se deriva de las líneas, como `Despacho.conPrecios()` del core.
  return { tipo, fac, motivo, emisor, destinatario, conPrecios: lineas.some((l) => l.precioUnitario !== null), lineas, facturacion, direccionDestino, motivoDescripcion, fechaTraslado, transporte }
}

/** `PendienteEntrega.verificar` + copia de descripción y precio de la factura (U17). */
function lineasDeFactura(store, fac, pedidas) {
  const ya = entregado(store, fac.id)
  const vistas = new Set()
  return pedidas.map((l) => {
    if (l.lineaFactura === null) throw regla('LINEA_FACTURA_REQUERIDA', 'Cada línea del despacho de una factura indica la línea de la factura que despacha.')
    const it = fac.items.find((x) => x.linea === l.lineaFactura)
    if (!it) throw regla('LINEA_FACTURA_INEXISTENTE', `La factura no tiene la línea ${l.lineaFactura}.`)
    if (vistas.has(it.linea)) throw regla('LINEA_FACTURA_REPETIDA', `La línea ${it.linea} de la factura aparece más de una vez en el despacho.`)
    vistas.add(it.linea)
    const pendiente = r3(it.cantidad - (ya.get(it.linea) ?? 0))
    if (l.cantidad > pendiente) {
      throw regla('ENTREGA_EXCEDE_PENDIENTE', `La línea ${it.linea} («${it.descripcion}») tiene pendiente ${pendiente} de ${it.cantidad} facturado; no se pueden despachar ${l.cantidad}.`)
    }
    return { ...l, descripcion: it.descripcion, precioUnitario: precioReferencial(fac, it) }
  })
}

function emitir(store, rif, body, key, at) {
  const lista = despachos(store)
  const llave = key ? `${rif}|${key}` : null
  // Como el core: con la misma Idempotency-Key responde el despacho ya emitido, sin comparar el cuerpo.
  if (llave && store.idemDespachos?.has(llave)) return { status: 200, json: vista(lista.get(store.idemDespachos.get(llave))) }
  const a = armar(store, rif, body, at)
  const cert = certificadoActivo(store, a.emisor.rif, at)
  if (!body.firmaDispositivo) verificarPin(store, cert, body.pin, at)
  const { numero: num, numeroControl } = siguienteNumero(store, a.emisor.rif, a.tipo)
  const fecha = caracasIso(at)
  const d = {
    id: randomUUID(), tipo: a.tipo, tipoEtiqueta: TIPOS[a.tipo], numero: num, numeroControl,
    leyendaControl: `Nº de Control ${numeroControl}`, rangoControl: null,
    vigencia: 'EMITIDA', facturacion: a.facturacion, anuladaEn: null, motivoAnulacion: null,
    fechaEmision: fecha, fechaTraslado: a.fechaTraslado, emisor: a.emisor, destinatario: a.destinatario,
    direccionDestino: a.direccionDestino, motivo: a.motivo, motivoEtiqueta: MOTIVOS[a.motivo], motivoDescripcion: a.motivoDescripcion,
    transporte: a.transporte, lineas: a.lineas, conPrecios: a.conPrecios,
    factura: a.fac ? refFactura(a.fac) : null, facturadaEn: a.fac ? fecha : null, entregadaEn: null,
    origenFactura: a.fac?.id ?? null,
    firma: { certificado: cert.serie, firmante: cert.titular, metodo: body.firmaDispositivo ? 'BIOMETRIA_APP' : 'PIN', fecha },
    huella: null, leyendas: ['Sin derecho a crédito fiscal'],
  }
  d.huella = createHash('sha256').update(xml(d)).digest('hex').toUpperCase()
  lista.set(d.id, d)
  if (llave) (store.idemDespachos ??= new Map()).set(llave, d.id)
  return { status: 201, json: vista(d) }
}

/** Para leer: el emisor o el destinatario (como `obtener` del core). */
function visible(store, rif, id) {
  const d = despachos(store).get(id)
  if (!d || (rifKey(d.emisor.rif) !== rif && rifKey(d.destinatario.rif) !== rif)) throw noEncontrado(id)
  return d
}

/** Para cambiarlo (entregar, anular, registrar factura): solo el emisor (`propio` del core). */
function propio(store, rif, id) {
  const d = despachos(store).get(id)
  if (!d || rifKey(d.emisor.rif) !== rif) throw noEncontrado(id)
  return d
}

const nombreDe = (d) => TIPOS[d.tipo].toLowerCase()

function exigirVigente(d) {
  if (d.vigencia === 'ANULADA') throw regla('DESPACHO_ANULADO', `La ${nombreDe(d)} Nº ${d.numero} está anulada.`)
}

/** `Despacho.exigirFacturable`. */
function exigirFacturable(d) {
  if (d.vigencia === 'ANULADA') throw regla('DESPACHO_NO_FACTURABLE', `La ${nombreDe(d)} Nº ${d.numero} está anulada: no se puede facturar.`)
  if (d.facturacion === 'FACTURADA') {
    throw regla('DESPACHO_YA_FACTURADO', `La ${nombreDe(d)} Nº ${d.numero}${d.factura ? ` ya está facturada con la factura Nº ${d.factura.numero}.` : ' ya no está pendiente de facturar.'}`)
  }
  if (d.facturacion === 'NO_APLICA') throw regla('DESPACHO_NO_FACTURABLE', `La ${nombreDe(d)} Nº ${d.numero} no ampara una venta (motivo «${MOTIVOS[d.motivo]}»): no se factura desde ella.`)
}

/** `Despacho.exigirCoincidencia`: mismas líneas, por posición, con la misma descripción (sin mayúsculas) y cantidad. */
function exigirCoincidencia(d, items) {
  const citado = `la ${nombreDe(d)} Nº ${d.numero}`
  const normal = (s) => String(s ?? '').trim().toLowerCase()
  if (items.length !== d.lineas.length) {
    throw regla('FACTURA_NO_COINCIDE_DESPACHO', `La factura tiene ${items.length} ${items.length === 1 ? 'línea' : 'líneas'} y ${citado} tiene ${d.lineas.length}: deben coincidir una a una, con la misma descripción y la misma cantidad.`)
  }
  d.lineas.forEach((l, i) => {
    const it = items[i]
    if (normal(it.descripcion) !== normal(l.descripcion)) {
      throw regla('FACTURA_NO_COINCIDE_DESPACHO', `La línea ${i + 1} de la factura no coincide con ${citado}: la descripción es «${String(it.descripcion ?? '').trim()}» y en el despacho es «${l.descripcion}».`)
    }
    if (Number(it.cantidad) !== l.cantidad) {
      throw regla('FACTURA_NO_COINCIDE_DESPACHO', `La línea ${i + 1} de la factura no coincide con ${citado}: la cantidad es ${Number(it.cantidad)} y en el despacho es ${l.cantidad}.`)
    }
  })
}

/** `Despacho.registrarFactura` (POST …/invoice con una factura que no lo vinculó al emitirse). */
function vincular(d, fac, at) {
  exigirVigente(d)
  if (d.facturacion === 'FACTURADA') {
    throw regla('GUIA_YA_FACTURADA', `La ${nombreDe(d)} Nº ${d.numero}${d.factura ? ` ya tiene la factura Nº ${d.factura.numero}.` : ' ya no está pendiente de facturar.'}`)
  }
  exigirFacturable(d)
  d.facturacion = 'FACTURADA'
  d.factura = refFactura(fac)
  d.facturadaEn = fac.fechaEmision ?? caracasIso(at)
  return d
}

/** El XML del despacho con los elementos de `documento-despacho.xsd` (sin la firma XMLDSig del HSM). */
function xml(d) {
  const esc = (s) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
  const n = (tag, v) => (v === null || v === undefined || v === '' ? '' : `<${tag}>${esc(v)}</${tag}>`)
  const conPeso = d.lineas.filter((l) => l.pesoKg !== null)
  const total = d.conPrecios ? r2(d.lineas.reduce((s, l) => s + (l.subtotal ?? 0), 0)) : null
  const peso = conPeso.length ? r3(conPeso.reduce((s, l) => s + l.pesoKg, 0)) : null
  const lineas = d.lineas.map((l) => '<LineaDespacho>' + n('Numero', l.linea) + n('LineaFactura', l.lineaFactura) + n('Cantidad', l.cantidad)
    + n('Unidad', l.unidad) + n('Descripcion', l.descripcion)
    + (l.precioUnitario !== null ? n('PrecioUnitario', l.precioUnitario.toFixed(2)) + n('Subtotal', (l.subtotal ?? 0).toFixed(2)) : '')
    + (l.pesoUnitarioKg !== null ? n('PesoUnitarioKg', l.pesoUnitarioKg.toFixed(3)) : '')
    + (l.pesoTotalKg !== null ? n('PesoTotalKg', l.pesoTotalKg.toFixed(3)) : '')
    + (l.pesoKg !== null ? n('PesoKg', l.pesoKg.toFixed(3)) : '') + '</LineaDespacho>').join('')
  const totales = total !== null || peso !== null
    ? '<Totales>' + (total !== null ? n('TotalReferencial', total.toFixed(2)) : '') + (peso !== null ? n('PesoTotalKg', peso.toFixed(3)) : '') + '</Totales>'
    : ''
  const ref = d.factura && d.origenFactura
    ? '<Referencia>' + n('Tipo', 'FACTURA') + n('Numero', d.factura.numero) + n('NumeroControl', d.factura.numeroControl) + n('FechaEmision', d.factura.fechaEmision) + '</Referencia>'
    : ''
  const tr = d.transporte
  return '<?xml version="1.0" encoding="UTF-8"?><DocumentoDespacho version="1.0">'
    + '<Encabezado>' + n('Tipo', d.tipo) + n('Numero', d.numero) + n('NumeroControl', d.numeroControl) + n('FechaEmision', d.fechaEmision) + n('FechaTraslado', d.fechaTraslado) + '</Encabezado>'
    + '<Emisor>' + n('RIF', d.emisor.rif) + n('Nombre', d.emisor.nombre) + n('Domicilio', d.emisor.domicilio) + '</Emisor>'
    + '<Destinatario>' + n('RIF', d.destinatario.rif) + n('Nombre', d.destinatario.nombre) + n('Direccion', d.direccionDestino) + '</Destinatario>'
    + '<Motivo>' + n('Codigo', d.motivo) + n('Descripcion', d.motivoDescripcion) + '</Motivo>'
    + '<Transporte>' + n('Placa', tr.placa) + n('Vehiculo', tr.vehiculo) + n('TipoVehiculo', tr.tipoVehiculo) + n('Marca', tr.marca) + n('Modelo', tr.modelo) + n('NumeroTransporte', tr.numeroTransporte) + n('ConductorCedula', tr.conductorCedula) + n('ConductorNombre', tr.conductorNombre) + n('Licencia', tr.licencia) + n('Contacto', tr.contacto) + '</Transporte>'
    + ref + '<Detalle>' + lineas + '</Detalle>' + totales
    + '<!-- Demo local: sin la firma XMLDSig del HSM --></DocumentoDespacho>'
}

function entregasDeFactura(store, rif, id) {
  const fac = store.docs.get(id)
  if (!fac || fac.tipo !== 'FACTURA' || rifKey(fac.emisor.rif) !== rif) throw new ReglaNegocio(404, 'NO_ENCONTRADO', 'La factura no existe.')
  const ya = entregado(store, id)
  const lineas = fac.items.map((it) => {
    const e = r3(ya.get(it.linea) ?? 0)
    return { linea: it.linea, descripcion: it.descripcion, facturado: it.cantidad, entregado: e, pendiente: r3(Math.max(0, it.cantidad - e)) }
  })
  const ordenes = [...despachos(store).values()]
    .filter((d) => d.origenFactura === id || d.factura?.id === id)
    .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision)).map(vista)
  const totalE = lineas.reduce((s, l) => s + l.entregado, 0)
  const estado = totalE === 0 ? 'SIN_ENTREGAS' : lineas.every((l) => l.pendiente === 0) ? 'COMPLETA' : 'PARCIAL'
  return { facturaId: fac.id, numero: fac.numero, numeroControl: fac.numeroControl, estado, lineas, ordenes }
}

/** Atiende una ruta del gateway de despachos, o devuelve null si no le toca. `rif`: el del token, sin guiones. */
export function manejar(store, { method, path, query, body, headers }, rif, at = new Date()) {
  let m
  const instance = path.replace('/api/invoicing/dispatches', '/api/v1/me/despachos').replace(/\/api\/invoicing\/documents\/([^/]+)\/dispatches/, '/api/v1/me/documentos/$1/despachos')
  const ok = (json, status = 200) => ({ status, json, headers: NO_STORE })
  try {
    if ((m = path.match(/^\/api\/invoicing\/documents\/([^/]+)\/dispatches$/)) && method === 'GET') return ok(entregasDeFactura(store, rif, m[1]))
    if (!path.startsWith('/api/invoicing/dispatches')) return null
    if (path === '/api/invoicing/dispatches') {
      if (method === 'GET') {
        const tipo = query.get('tipo'); const estado = query.get('estado'); const fac = query.get('facturacion')
        const lista = [...despachos(store).values()]
          .filter((d) => rifKey(d.emisor.rif) === rif)
          .filter((d) => !tipo || d.tipo === tipo)
          .filter((d) => !fac || d.facturacion === fac)
          .filter((d) => !estado || estadoDerivado(d) === estado)
          .sort((a, b) => b.fechaEmision.localeCompare(a.fechaEmision))
        return ok(lista.map(vista))
      }
      if (method === 'POST') {
        const key = headers['idempotency-key']
        // Como el core: la Idempotency-Key es obligatoria con la firma del teléfono (va dentro de lo que se firma).
        if (body?.firmaDispositivo && !key) throw regla('IDEMPOTENCY_KEY_REQUERIDA', 'La orden o guía firmada con el teléfono necesita la cabecera Idempotency-Key.')
        const r = emitir(store, rif, body ?? {}, key, at)
        return { ...r, headers: NO_STORE }
      }
    }
    if (!(m = path.match(/^\/api\/invoicing\/dispatches\/([^/]+)(?:\/(xml|delivery|void|invoice))?$/))) return null
    const id = decodeURIComponent(m[1])
    const accion = m[2]
    if (method === 'GET' && !accion) return ok(vista(visible(store, rif, id)))
    if (method === 'GET' && accion === 'xml') return { status: 200, type: 'application/xml', body: xml(visible(store, rif, id)), headers: NO_STORE }
    if (method === 'POST' && accion === 'delivery') {
      // `Despacho.marcarEntregada`: el anulado no; el ya entregado tampoco (DESPACHO_YA_ENTREGADO).
      const d = propio(store, rif, id)
      exigirVigente(d)
      if (d.entregadaEn) throw regla('DESPACHO_YA_ENTREGADO', `La ${nombreDe(d)} Nº ${d.numero} ya está entregada.`)
      d.entregadaEn = caracasIso(at)
      return ok(vista(d))
    }
    if (method === 'POST' && accion === 'void') {
      // `Despacho.anular`: motivo, anulado, entregado, facturado por cita con factura vigente, en ese orden.
      const d = propio(store, rif, id)
      const motivo = obligatorio('motivo', body?.motivo, 250, 'MOTIVO_ANULACION_REQUERIDO', 'Indique el motivo de la anulación.')
      exigirVigente(d)
      if (d.entregadaEn) throw regla('DESPACHO_ENTREGADO', `La ${nombreDe(d)} Nº ${d.numero} ya está entregada: no se puede anular. Lo que regrese va con otro despacho de devolución.`)
      if (!d.origenFactura && d.facturacion === 'FACTURADA' && facturaVigente(store, d.factura)) {
        throw regla('DESPACHO_FACTURADO', `La ${nombreDe(d)} Nº ${d.numero} ya está facturada${d.factura ? ` con la factura Nº ${d.factura.numero}` : ''}: anule primero la factura con una nota de crédito.`)
      }
      d.vigencia = 'ANULADA'
      d.anuladaEn = caracasIso(at)
      d.motivoAnulacion = motivo
      return ok(vista(d))
    }
    if (method === 'POST' && accion === 'invoice') {
      // `registrarFactura`: solo para facturas que citaron el despacho y no lo vincularon; idempotente si ya lo hizo.
      const d = propio(store, rif, id)
      const fac = store.docs.get(body?.facturaId)
      if (!fac || rifKey(fac.emisor.rif) !== rif) throw new ReglaNegocio(404, 'NO_ENCONTRADO', `No existe la factura ${body?.facturaId ?? ''}.`)
      if (fac.tipo !== 'FACTURA') throw regla('REFERENCIA_NO_ES_FACTURA', 'Solo se amparan o se registran facturas emitidas.')
      if (fac.guiaReferida?.id !== d.id) {
        throw regla('FACTURA_NO_CITA_GUIA', `La factura Nº ${fac.numero} no cita la ${nombreDe(d)} Nº ${d.numero}: la factura debe citar el despacho. Emítala desde una proforma con despachoReferido.`)
      }
      if (!d.origenFactura && d.factura?.id === fac.id) return ok(vista(d))
      exigirFacturaSinAnular(fac)
      return ok(vista(vincular(d, fac, at)))
    }
    return { status: 404, json: { title: 'No encontrado', status: 404, codigo: 'NO_ENCONTRADO', detail: `No existe ${method} ${path}.`, instance }, headers: NO_STORE }
  } catch (e) {
    const p = problem(e, instance)
    return { ...p, headers: NO_STORE }
  }
}

// --- Enganches con el facturador (proforma, conversión y anulación de la factura) ---

/** El despacho que cita una proforma: propio (si no, 404), facturable y 1:1 con sus líneas. Lanza `ReglaNegocio`. */
function despachoCitable(store, rif, id, items) {
  const d = despachos(store).get(id)
  if (!d || rifKey(d.emisor.rif) !== rif) throw noEncontrado(id)
  exigirFacturable(d)
  exigirCoincidencia(d, items)
  return d
}

/**
 * La proforma cita un despacho (`despachoReferido` o `guiaReferida`; si llegan los dos, con el mismo id). Devuelve el
 * problema o la referencia que se guarda en la proforma.
 */
export function citar(store, rif, body) {
  const a = body?.despachoReferido ?? null
  const b = body?.guiaReferida ?? null
  if (a && b && a !== b) {
    return { problema: problem(invalida({ despachoReferidoCoherente: 'guiaReferida y despachoReferido son el mismo campo: si se envían los dos, deben coincidir' }), '/api/v1/me/proformas') }
  }
  const id = a ?? b
  if (!id) return { ref: null }
  try {
    return { ref: refCita(despachoCitable(store, rif, id, body.items ?? [])) }
  } catch (e) {
    return { problema: problem(e, '/api/v1/me/proformas') }
  }
}

/**
 * Al convertir la proforma, antes de pedir el PIN: el despacho que cita pudo facturarse o anularse mientras la proforma
 * esperaba (el core lo valida otra vez antes de autorizar; así no se gasta el PIN ni un número).
 */
export function antesDeFacturar(store, proforma) {
  const ref = proforma.guiaReferida
  if (ref?.id) despachoCitable(store, rifKey(proforma.emisor.rif), ref.id, proforma.items ?? [])
}

/** Se llama al emitir una factura: vincula el despacho que cita, en la misma operación (pieza 5). */
export function alFacturar(store, factura, at = new Date()) {
  const ref = factura.guiaReferida
  const d = ref && despachos(store).get(ref.id)
  if (!d || d.origenFactura) return
  if (d.facturacion === 'PENDIENTE' && d.vigencia === 'EMITIDA') vincular(d, factura, at)
}

/** Se llama al anular una factura: el despacho que la citaba vuelve a PENDIENTE (U21); los que nacieron de ella se quedan. */
export function alAnularFactura(store, factura) {
  for (const d of despachos(store).values()) {
    if (!d.origenFactura && d.factura?.id === factura.id) {
      d.facturacion = 'PENDIENTE'
      d.factura = null
      d.facturadaEn = null
    }
  }
}

// --- Rutas de apoyo del gateway real que la web y la app piden en el flujo (fuera de despacho) ---

// Tasas de ejemplo de la colección del gateway (13-tasa-bcv y 34-tasas-bcv), con la fecha valor de hoy.
const TASAS_DEMO = [
  { moneda: 'USD', nombre: 'Dólar estadounidense', tasa: 939.3233 },
  { moneda: 'EUR', nombre: 'Euro', tasa: 1014.0371 },
  { moneda: 'CNY', nombre: 'Yuan chino', tasa: 140.6446 },
  { moneda: 'TRY', nombre: 'Lira turca', tasa: 18.3834 },
  { moneda: 'RUB', nombre: 'Rublo ruso', tasa: 11.4028 },
]

/**
 * `GET /api/invoicing/exchange-rate[?moneda=]`, `GET /api/invoicing/exchange-rates` y
 * `GET /api/invoicing/withholdings/documents` con el contrato del core. Devuelve null si la ruta no es de estas.
 */
export function apoyo(store, { method, path, query }, rif, at = new Date()) {
  if (method !== 'GET') return null
  const fechaValor = caracasIso(at).slice(0, 10)
  const consultadaEn = caracasIso(at)
  const conFecha = (t) => ({ ...t, fechaValor, fuente: 'bcv', consultadaEn })
  if (path === '/api/invoicing/exchange-rates') return { status: 200, json: TASAS_DEMO.map(conFecha), headers: NO_STORE }
  if (path === '/api/invoicing/exchange-rate') {
    const moneda = (query.get('moneda') || 'USD').toUpperCase()
    const t = TASAS_DEMO.find((x) => x.moneda === moneda)
    if (!t) return problem(regla('MONEDA_NO_SOPORTADA', `La moneda ${moneda} no es una de las que publica el BCV (USD, EUR, CNY, TRY, RUB).`), '/api/v1/tasas-bcv/vigente')
    return { status: 200, json: conFecha(t), headers: NO_STORE }
  }
  // Catálogo vacío (14-catalogo, «200 - catálogo vacío»): en la demo la factura se escribe a mano.
  if (path === '/api/invoicing/catalog') return { status: 200, json: { secciones: [], productos: [], combos: [] }, headers: NO_STORE }
  // Seguimiento (38-seguimiento-documento): lo ven el emisor y el receptor; EMITIDO y el aviso al receptor; la proforma, sin eventos.
  const m = path.match(/^\/api\/invoicing\/documents\/([^/]+)\/tracking$/)
  if (m) {
    const doc = store.docs.get(m[1])
    const instance = `/api/v1/me/documentos/${m[1]}/seguimiento`
    if (!doc || (rifKey(doc.emisor.rif) !== rif && rifKey(doc.receptor?.rif) !== rif)) {
      return { ...problem(new ReglaNegocio(404, 'NO_ENCONTRADO', `No existe un documento con id ${m[1]}.`), instance), headers: NO_STORE }
    }
    const nulos = { destino: null, intentos: null, comprobanteId: null, numeroComprobante: null }
    const correo = doc.receptor?.correo ?? null
    const eventos = doc.tipo === 'PROFORMA' ? [] : [
      { tipo: 'EMITIDO', estado: 'HECHO', fecha: doc.fechaEmision, ...nulos },
      correo
        ? { tipo: 'AVISO_RECEPTOR', estado: 'ENVIADO', fecha: doc.fechaEmision, ...nulos, destino: String(correo).replace(/^(.).*@/, '$1***@'), intentos: 1 }
        : { tipo: 'AVISO_RECEPTOR', estado: 'SIN_CORREO', fecha: null, ...nulos },
    ]
    return { status: 200, json: { documentoId: doc.id, eventos }, headers: NO_STORE }
  }
  if (path === '/api/invoicing/withholdings/documents') {
    // La cuenta de la demo (persona natural) no es agente de retención: el core responde 422 NO_ES_AGENTE_RETENCION.
    return { ...problem(regla('NO_ES_AGENTE_RETENCION', 'El contribuyente no es agente de retención de IVA.'), '/api/v1/me/retenciones/documentos'), headers: NO_STORE }
  }
  return null
}

/** Datos de demostración: los mismos casos que el prototipo de Vercel, con el contrato nuevo. */
export function sembrar(store, rifMariana, at = new Date()) {
  const rif = rifKey(rifMariana)
  const facs = [...store.docs.values()].filter((d) => d.tipo === 'FACTURA' && rifKey(d.emisor.rif) === rif && d.estado !== 'ANULADO')
  const emisor = { nombre: 'MARIANA ALEJANDRA SALAS ROJAS', domicilio: 'Los Palos Grandes, Caracas' }
  const transporte = {
    placa: 'AB123CD', vehiculo: 'Camión NPR blanco', marca: 'Chevrolet', modelo: 'NPR', numeroTransporte: 'TR-0045',
    tipoVehiculo: 'CAMION', conductorCedula: 'V-14567890', conductorNombre: 'Pedro Pérez', licencia: '5TA', contacto: '0414-1234567',
  }
  const crear = (body, cuando) => {
    const r = emitir(store, rif, { ...body, firmaDispositivo: 'demo' }, null, cuando)
    return despachos(store).get(r.json.id)
  }
  const hace = (dias) => new Date(at.getTime() - dias * 86400e3)
  // 1. Guía de venta pendiente de facturar: 10 sillas con precio y peso (como la GD 00000003 del Vercel).
  crear({
    tipo: 'GUIA_DESPACHO', motivo: 'VENTA', emisor, destinatario: { rif: 'J-30456789-1', nombre: 'COMERCIAL LOS ANDES C.A.' },
    direccionDestino: 'Av. Las Américas, Mérida', transporte, conPrecios: true,
    lineas: [{ cantidad: 10, unidad: 'UND', descripcion: 'Silla plástica blanca', precioUnitario: 1500, pesoUnitarioKg: 7.5 }],
  }, hace(1))
  // 2. Orden de venta pendiente: cajas de harina, con precio y peso total de báscula.
  crear({
    tipo: 'ORDEN_ENTREGA', motivo: 'VENTA', emisor, destinatario: { rif: 'J-41234567-0', nombre: 'INVERSIONES LARA 2020, C.A.' },
    direccionDestino: 'Av. Lara, Barquisimeto', transporte, conPrecios: true,
    lineas: [
      { cantidad: 4, unidad: 'CAJA', descripcion: 'Harina de maíz (caja de 20 kg)', precioUnitario: 620, pesoTotalKg: 81.2 },
      { cantidad: 2, unidad: 'BULTO', descripcion: 'Arroz blanco (bulto de 24 kg)', precioUnitario: 840, pesoUnitarioKg: 24 },
    ],
  }, hace(2))
  // 3. Traslado entre almacenes: sin precio ni destinatario, ya entregado.
  const t = crear({
    tipo: 'GUIA_DESPACHO', motivo: 'TRASLADO_ALMACENES', emisor, direccionDestino: 'Galpón 2, Zona Industrial La Yaguara, Caracas', transporte,
    lineas: [{ cantidad: 12, unidad: 'CAJA', descripcion: 'Resmas de papel carta', pesoUnitarioKg: 25 }, { cantidad: 150, unidad: 'KG', descripcion: 'Material de embalaje', pesoUnitarioKg: 1 }],
  }, hace(5))
  t.entregadaEn = caracasIso(hace(4))
  // 4. Reparación, sin precios.
  crear({
    tipo: 'ORDEN_ENTREGA', motivo: 'REPARACION', emisor, destinatario: { rif: 'J-29876543-2', nombre: 'PAPELERÍA CENTRAL C.A.' },
    direccionDestino: 'Av. Urdaneta, Caracas', transporte,
    lineas: [{ cantidad: 1, unidad: 'UND', descripcion: 'Impresora láser para reparación', pesoTotalKg: 18.4 }],
  }, hace(3))
  // 5. Una orden anulada, con su motivo.
  const anulada = crear({
    tipo: 'ORDEN_ENTREGA', motivo: 'CONSIGNACION', emisor, destinatario: { rif: 'J-30987654-1', nombre: 'COMERCIAL ORIENTE C.A.' },
    direccionDestino: 'Av. 5 de Julio, Puerto La Cruz', transporte,
    lineas: [{ cantidad: 20, unidad: 'PAQ', descripcion: 'Cuadernos de 100 hojas (paquete de 10)', pesoUnitarioKg: 3.2 }],
  }, hace(6))
  Object.assign(anulada, { vigencia: 'ANULADA', anuladaEn: caracasIso(hace(6)), motivoAnulacion: 'El cliente canceló el pedido antes del traslado.' })
  // 6. Orden que nace de una factura emitida, entrega parcial de su primera línea.
  const fac = facs.find((f) => f.items.length >= 1)
  if (fac) {
    const it = fac.items[0]
    crear({
      tipo: 'ORDEN_ENTREGA', facturaId: fac.id, direccionDestino: fac.receptor.domicilio ?? 'Dirección del cliente', transporte,
      lineas: [{ lineaFactura: it.linea, cantidad: it.cantidad > 1 ? Math.floor(it.cantidad / 2) || it.cantidad : it.cantidad, unidad: 'UND', pesoTotalKg: 2 }],
    }, hace(1))
  }
}
