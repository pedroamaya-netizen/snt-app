// Mi catálogo del demo, con el contrato del core (`/api/v1/me/catalogo/**` detrás de `/api/invoicing/catalog/**`).
// Guillermo lo dejaba vacío («en la demo la factura se escribe a mano»); aquí arranca con los ítems de ejemplo de
// snt-app-V2 y acepta altas, cambios y bajas en memoria (se reinician con el servidor). Un catálogo por RIF.
// Alícuotas: G 16 %, R 8 %, A 16 % + 15 %, E exento. Cada producto puede guardar `precio` (sin IVA, dos decimales) y `moneda` (VES, USD o EUR); no lleva existencias.
import { randomUUID } from 'node:crypto'

const NO_STORE = { 'Cache-Control': 'no-store' }
const ALICUOTAS = ['G', 'R', 'A', 'E']
const MONEDAS = ['VES', 'USD', 'EUR']

const problema = (status, codigo, detalle, instance, extra = {}) => ({
  status, type: 'application/problem+json', headers: NO_STORE,
  json: { type: 'about:blank', title: status === 404 ? 'No encontrado' : 'Solicitud inválida', status, detail: detalle, instance, codigo, ...extra },
})
const ok = (json, status = 200) => ({ status, json, headers: NO_STORE })

function semilla() {
  const sec = (nombre, orden) => ({ id: randomUUID(), nombre, orden })
  const libros = sec('Libros y publicaciones', 1)
  const alimentos = sec('Alimentos de primera necesidad', 2)
  const relojes = sec('Relojes', 3)
  const prod = (nombre, alicuota, seccion = null, codigo = null, usos = 0, precio = null, moneda = 'VES') => ({
    id: randomUUID(), nombre, alicuota, seccionId: seccion?.id ?? null, codigo, usos, ultimoUso: null,
    ...(precio == null ? {} : { precio, moneda }),
  })
  // Precios de V2: la resma en bolívares, el libro y el diseño en dólares, el transporte en bolívares, el reloj en euros.
  const resma = prod('Resma de papel carta', 'G', null, 'PAP-001', 12, 2500, 'VES')
  const libro = prod('Libro técnico impreso', 'E', libros, 'LIB-001', 4, 40, 'USD')
  const diseno = prod('Servicio de diseño', 'G', null, null, 9, 300, 'USD')
  const transporte = prod('Servicio de transporte', 'R', null, null, 6, 30000, 'VES')
  const reloj = prod('Reloj de lujo', 'A', relojes, 'REL-001', 1, 5000, 'EUR')
  const arroz = prod('Arroz 1 kg', 'E', alimentos, 'ALI-001', 20)
  return {
    secciones: [libros, alimentos, relojes],
    productos: [resma, libro, diseno, transporte, reloj, arroz],
    combos: [{
      id: randomUUID(), nombre: 'Kit de oficina', seccionId: null, usos: 2,
      componentes: [{ productoId: resma.id, cantidad: 5 }, { productoId: diseno.id, cantidad: 1 }],
    }],
  }
}

const almacen = (store, rif) => {
  store.catalogos ??= new Map()
  if (!store.catalogos.has(rif)) store.catalogos.set(rif, semilla())
  return store.catalogos.get(rif)
}

const nombreValido = (b) => typeof b?.nombre === 'string' && b.nombre.trim().length > 0 && b.nombre.trim().length <= 120

/** `{status, json, headers}` si la ruta es del catálogo; `null` si no. */
const plegar = (s) => String(s ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').trim().toLowerCase()

/** Importación masiva (contrato del core): valida todo y, si una fila está mal, no importa nada (422 IMPORTACION_INVALIDA). */
function importar(cat, body, instance) {
  const filas = Array.isArray(body?.filas) ? body.filas : []
  const modo = body?.duplicados === 'AGREGAR' ? 'AGREGAR' : 'ACTUALIZAR'
  if (!filas.length || filas.length > 2000) return problema(400, 'SOLICITUD_INVALIDA', 'Importa entre 1 y 2.000 productos por archivo.', instance)
  const malas = []
  for (const f of filas) {
    const nombre = String(f?.nombre ?? '').trim()
    if (nombre.length < 2 || nombre.length > 120) malas.push({ fila: f?.fila, problema: 'El nombre debe tener entre 2 y 120 caracteres.' })
    else if (!ALICUOTAS.includes(f?.alicuota)) malas.push({ fila: f?.fila, problema: 'La alícuota debe ser G, R, A o E.' })
    else if (String(f?.codigo ?? '').length > 40) malas.push({ fila: f?.fila, problema: 'El código pasa de 40 caracteres.' })
  }
  if (malas.length) return problema(422, 'IMPORTACION_INVALIDA', 'Hay filas con observaciones; no se importó nada.', instance, { filas: malas })
  let creados = 0
  let actualizados = 0
  for (const f of filas) {
    const nombreSeccion = String(f.seccion ?? '').trim()
    let seccionId = null
    if (nombreSeccion) {
      let s = cat.secciones.find((x) => plegar(x.nombre) === plegar(nombreSeccion))
      if (!s) { s = { id: randomUUID(), nombre: nombreSeccion, orden: cat.secciones.length + 1 }; cat.secciones.push(s) }
      seccionId = s.id
    }
    const nombre = f.nombre.trim()
    const codigo = f.codigo?.toString().trim() || null
    const igual = cat.productos.find((p) => p.seccionId === seccionId && plegar(p.nombre) === plegar(nombre))
    if (igual && modo === 'ACTUALIZAR') { igual.alicuota = f.alicuota; igual.codigo = codigo; actualizados += 1; continue }
    cat.productos.push({ id: randomUUID(), nombre, alicuota: f.alicuota, seccionId, codigo, usos: 0, ultimoUso: null })
    creados += 1
  }
  return ok({ creados, actualizados })
}

export function manejar(store, { method, path, body }, rif) {
  const m = path.match(/^\/api\/invoicing\/catalog(?:\/(sections|products|combos|usage|import)(?:\/([\w-]+))?)?$/)
  if (!m) return null
  const [, clase, id] = m
  const instance = path.replace('/api/invoicing/catalog', '/api/v1/me/catalogo')
  const cat = almacen(store, rif)

  if (!clase) return method === 'GET' ? ok(cat) : null

  if (clase === 'import') {
    if (method !== 'POST') return null
    return importar(cat, body, instance)
  }

  if (clase === 'usage') {
    if (method !== 'POST') return null
    const ahora = new Date().toISOString()
    for (const pid of body?.productos ?? []) {
      const p = cat.productos.find((x) => x.id === pid)
      if (p) { p.usos += 1; p.ultimoUso = ahora }
    }
    for (const cid of body?.combos ?? []) {
      const c = cat.combos.find((x) => x.id === cid)
      if (c) c.usos += 1
    }
    return { status: 204, body: '', headers: NO_STORE }
  }

  const lista = cat[clase === 'sections' ? 'secciones' : clase === 'products' ? 'productos' : 'combos']
  const idx = id ? lista.findIndex((x) => x.id === id) : -1
  if (id && idx < 0) return problema(404, 'NO_ENCONTRADO', 'Ese elemento de tu catálogo no existe.', instance)

  if (method === 'DELETE' && id) {
    const borrado = lista.splice(idx, 1)[0]
    if (clase === 'sections') {
      for (const x of [...cat.productos, ...cat.combos]) if (x.seccionId === borrado.id) x.seccionId = null
    }
    if (clase === 'products') {
      for (const c of cat.combos) c.componentes = c.componentes.filter((k) => k.productoId !== borrado.id)
    }
    return { status: 204, body: '', headers: NO_STORE }
  }

  if (method !== 'POST' && !(method === 'PUT' && id)) return null
  if (!nombreValido(body)) return problema(400, 'SOLICITUD_INVALIDA', 'El nombre es obligatorio (hasta 120 caracteres).', instance)
  const nombre = body.nombre.trim()

  if (clase === 'sections') {
    const igual = cat.secciones.find((s) => s.nombre.toLowerCase() === nombre.toLowerCase() && s.id !== id)
    if (igual) return problema(409, 'SECCION_DUPLICADA', 'Ya tienes una sección con ese nombre.', instance, { seccionId: igual.id })
    if (id) { lista[idx].nombre = nombre; return ok(lista[idx]) }
    const nueva = { id: randomUUID(), nombre, orden: cat.secciones.length + 1 }
    cat.secciones.push(nueva)
    return ok(nueva, 201)
  }

  const seccionId = body.seccionId ?? null
  if (seccionId && !cat.secciones.some((s) => s.id === seccionId)) return problema(404, 'SECCION_NO_ENCONTRADA', 'Esa sección no existe.', instance)

  if (clase === 'products') {
    if (!ALICUOTAS.includes(body.alicuota)) return problema(400, 'SOLICITUD_INVALIDA', 'La alícuota debe ser G, R, A o E.', instance)
    const tienePrecio = body.precio != null
    if (tienePrecio && !(typeof body.precio === 'number' && body.precio > 0)) {
      return problema(400, 'SOLICITUD_INVALIDA', 'El precio debe ser un número mayor que cero.', instance)
    }
    if (tienePrecio && !MONEDAS.includes(body.moneda)) {
      return problema(400, 'SOLICITUD_INVALIDA', 'La moneda del precio debe ser VES, USD o EUR.', instance)
    }
    const datos = { nombre, alicuota: body.alicuota, seccionId, codigo: body.codigo?.toString().trim() || null }
    if (tienePrecio) { datos.precio = Math.round(body.precio * 100) / 100; datos.moneda = body.moneda }
    if (id) {
      // Sin precio en el cuerpo, el producto lo deja de guardar.
      if (!tienePrecio) { delete lista[idx].precio; delete lista[idx].moneda }
      Object.assign(lista[idx], datos)
      return ok(lista[idx])
    }
    const nuevo = { id: randomUUID(), ...datos, usos: 0, ultimoUso: null }
    cat.productos.push(nuevo)
    return ok(nuevo, 201)
  }

  // combos
  const comps = Array.isArray(body.componentes) ? body.componentes : []
  if (!comps.length || comps.some((c) => !cat.productos.some((p) => p.id === c.productoId) || !(Number(c.cantidad) > 0))) {
    return problema(400, 'SOLICITUD_INVALIDA', 'Un combo lleva al menos un producto de tu catálogo y cantidades mayores que cero.', instance)
  }
  const datos = { nombre, seccionId, componentes: comps.map((c) => ({ productoId: c.productoId, cantidad: Number(c.cantidad) })) }
  if (id) { Object.assign(lista[idx], datos); return ok(lista[idx]) }
  const nuevo = { id: randomUUID(), ...datos, usos: 0 }
  cat.combos.push(nuevo)
  return ok(nuevo, 201)
}
