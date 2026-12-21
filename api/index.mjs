// Vercel: la API simulada de la demo (el mismo servidor de demo-4174/servidor) como función serverless.
// La web compilada (demo-4174/web) se sirve como archivos estáticos; ver vercel.json.
process.env.VERCEL ??= '1'
const { default: manejador } = await import('../demo-4174/servidor/server.mjs')
export default manejador
