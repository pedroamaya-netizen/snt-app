// Logo de las facturas (Personalización) del demo: `/api/invoicing/customization/logo` (core: `/api/v1/me/personalizacion/logo`).
// GET devuelve la imagen o 404 LOGO_NO_CONFIGURADO; PUT recibe multipart (`logo`) PNG, JPG o WebP de hasta 2 MB; DELETE lo quita.
// Se guarda en memoria, un logo por RIF (se pierde al reiniciar el servidor).
const NO_STORE = { 'Cache-Control': 'no-store' }
const INSTANCE = '/api/v1/me/personalizacion/logo'
const problema = (status, codigo, detalle) => ({
  status, type: 'application/problem+json', headers: NO_STORE,
  json: { type: 'about:blank', title: status === 404 ? 'No encontrado' : 'Solicitud inválida', status, detail: detalle, instance: INSTANCE, codigo },
})

function tipoDe(b) {
  if (b.length > 6 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'image/png'
  if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'image/jpeg'
  if (b.length > 12 && b.toString('latin1', 0, 4) === 'RIFF' && b.toString('latin1', 8, 12) === 'WEBP') return 'image/webp'
  return null
}

export function manejar(store, { method, path, body }, rif) {
  if (path !== '/api/invoicing/customization/logo') return null
  store.logos ??= new Map()
  if (method === 'GET') {
    const l = store.logos.get(rif)
    if (!l) return problema(404, 'LOGO_NO_CONFIGURADO', 'Este contribuyente no tiene un logo configurado.')
    return { status: 200, type: l.tipo, body: l.bytes, headers: NO_STORE }
  }
  if (method === 'PUT') {
    const archivo = body?.__archivos?.find((a) => a.campo === 'logo')
    const bytes = archivo?.datos
    if (!bytes?.length) return problema(400, 'LOGO_VACIO', 'Falta la imagen del logo.')
    if (bytes.length > 2 * 1024 * 1024) return problema(422, 'LOGO_MUY_PESADO', 'El logo pesa más de 2 MB.')
    const tipo = tipoDe(bytes)
    if (!tipo) return problema(422, 'LOGO_FORMATO_INVALIDO', 'El logo debe ser una imagen PNG, JPG o WebP.')
    store.logos.set(rif, { bytes: Buffer.from(bytes), tipo })
    return { status: 200, json: { tipo }, headers: NO_STORE }
  }
  if (method === 'DELETE') {
    store.logos.delete(rif)
    return { status: 204, body: '', headers: NO_STORE }
  }
  return null
}
