// PDF del libro de compras o ventas para la demo local (en el core real lo genera el facturador).
// Siempre el período completo, en hojas apaisadas, con el aviso de que es de demostración.
const MESES = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre']
const num = (n) => n.toLocaleString('de-DE', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
const texto = (s) => String(s ?? '').replace(/[^\x20-\xff]/g, '-').replace(/[()\\]/g, '\\$&')

// [título, x, ancho en letras, alineado a la derecha]
const COLUMNAS = [
  ['N°', 30, 4], ['Fecha', 52, 10], ['RIF', 100, 12], ['Nombre o razón social', 152, 28], ['Tipo', 278, 3],
  ['N° documento', 300, 9], ['N° control', 350, 11], ['Doc. afect.', 405, 9],
  ['Exento', 500, 0, true], ['Base', 560, 0, true], ['IVA', 612, 0, true], ['IVA retenido', 668, 0, true], ['Total', 732, 0, true],
  ['Comprobante', 740, 14],
]

/** Un asiento por documento: suma sus líneas por alícuota; la nota de crédito resta y la anulada va en cero. */
function asientos(libro, ventas) {
  const por = new Map()
  for (const r of libro.renglones) {
    // El ejemplo trae montos positivos y el signo lo da el tipo; el libro real ya trae la nota de crédito en negativo.
    const abs = (v) => (r.anulada ? 0 : r.tipoDocumento ? (r.tipoDocumento === 'NC' ? -1 : 1) * Math.abs(v ?? 0) : (v ?? 0))
    let a = por.get(r.documentoId)
    if (!a) {
      por.set(r.documentoId, (a = { r, exento: 0, base: 0, iva: 0, retenido: 0, total: 0 }))
    }
    a.exento += abs(r.exentas) + abs(r.exoneradasNoSujetas) + abs(r.exoneradas) + abs(r.noSujetas) + abs(r.sinDerechoCredito) + abs(r.exportacion)
    a.base += abs(r.baseImponible)
    a.iva += abs(r.impuesto)
    a.retenido += abs(r.ivaRetenido)
    a.total += abs(ventas ? r.totalVentasConIva : r.totalComprasConIva)
  }
  return [...por.values()]
}

export function libroPdf(libro, ventas, periodo) {
  const filas = asientos(libro, ventas)
  const anio = periodo.slice(0, 4)
  const titulo = `Libro de ${ventas ? 'ventas' : 'compras'} - ${MESES[Number(periodo.slice(4)) - 1]} ${anio}`
  const aviso = libro.ejemplo ? 'DATOS DE EJEMPLO - no son documentos reales' : 'DEMO LOCAL - sin validez fiscal'
  const celda = (t, [, x, max, derecha], y, negrita) => {
    let s = String(t ?? '')
    if (max) s = s.slice(0, max)
    // Ancho aproximado de Helvetica a 6 pt, para alinear los montos a la derecha.
    const izq = derecha ? x - s.length * 3.2 : x
    return `BT /${negrita ? 'F2' : 'F1'} 6 Tf ${izq.toFixed(1)} ${y} Td (${texto(s)}) Tj ET\n`
  }
  const suma = (k) => filas.reduce((n, a) => n + a[k], 0)
  const porPagina = 48
  const paginas = Math.max(1, Math.ceil(filas.length / porPagina))
  const hojas = []
  for (let p = 0; p < paginas; p++) {
    let c = `BT /F2 12 Tf 30 570 Td (${texto(titulo)}) Tj ET\n`
    c += `BT /F1 8 Tf 30 556 Td (${texto(`RIF ${libro.rif}   ${libro.nombre ?? ''}   ${filas.length} documentos   Página ${p + 1} de ${paginas}`)}) Tj ET\n`
    c += `BT /F2 8 Tf 30 544 Td (${texto(aviso)}) Tj ET\n`
    COLUMNAS.forEach((col) => { c += celda(col[0], [col[0], col[1], 0, col[3]], 526, true) })
    c += '30 522 m 812 522 l S\n'
    let y = 512
    for (const a of filas.slice(p * porPagina, (p + 1) * porPagina)) {
      const r = a.r
      const [aa, mm, dd] = r.fecha.split('-')
      const valores = [
        r.numeroOperacion, `${dd}/${mm}/${aa}`, r.rif === '-1' ? '-' : r.rif, r.anulada ? `ANULADA - ${r.nombre}` : r.nombre, r.tipoDocumento ?? (r.numeroNotaCredito ? 'NC' : r.numeroNotaDebito ? 'ND' : 'FAC'),
        r.numeroNotaCredito ?? r.numeroNotaDebito ?? r.numeroReporteZ ?? r.numeroPlanillaImportacion ?? r.numeroFactura, r.numeroControl, r.numeroDocumentoAfectado,
        num(a.exento), num(a.base), num(a.iva), num(a.retenido), num(a.total), r.numeroComprobanteRetencion,
      ]
      valores.forEach((v, i) => { c += celda(v, COLUMNAS[i], y) })
      y -= 9.5
    }
    if (p === paginas - 1) {
      c += `30 ${y + 6} m 812 ${y + 6} l S\n`
      c += celda('Totales del período', ['', 152, 0], y - 3, true)
      ;['exento', 'base', 'iva', 'retenido', 'total'].forEach((k, i) => { c += celda(num(suma(k)), COLUMNAS[8 + i], y - 3, true) })
    }
    hojas.push(c)
  }

  const objs = ['<< /Type /Catalog /Pages 2 0 R >>', '', '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>', '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>']
  const hijos = []
  for (const c of hojas) {
    hijos.push(`${objs.length + 1} 0 R`)
    objs.push(`<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595] /Contents ${objs.length + 2} 0 R /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> >>`)
    objs.push(`<< /Length ${Buffer.byteLength(c, 'latin1')} >>\nstream\n${c}endstream`)
  }
  objs[1] = `<< /Type /Pages /Kids [${hijos.join(' ')}] /Count ${hijos.length} >>`
  let pdf = '%PDF-1.4\n'
  const offs = []
  objs.forEach((o, i) => { offs.push(pdf.length); pdf += `${i + 1} 0 obj\n${o}\nendobj\n` })
  const xref = pdf.length
  pdf += `xref\n0 ${objs.length + 1}\n0000000000 65535 f \n${offs.map((o) => `${String(o).padStart(10, '0')} 00000 n \n`).join('')}`
  pdf += `trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF\n`
  return Buffer.from(pdf, 'latin1')
}
