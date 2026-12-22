// Datos de demostración para /api/invoicing/books/{sales,purchases}.
// Solo se usan con `npm run demo`. Los totales y el resumen se calculan a partir de los renglones
// para que todo cuadre como lo haría el backend.
//
// Campos que el backend real todavía NO envía por renglón y que el prototipo propone (ver README):
//   ventas:  contribuyente (bool), exportacion (monto), tipoDocumento ('FAC'|'ND'|'NC'|'RZ'),
//            numeroReporteZ, facturaDesde, facturaHasta
//   compras: tipoDocumento ('FAC'|'ND'|'NC'|'IMP'), importacion (bool), numeroPlanillaImportacion,
//            sinDerechoCredito (monto)

const r2 = n => Math.round(n * 100) / 100;
// Redondea a 2 decimales todos los números de un objeto (recorre objetos y listas; deja intactos textos, null, etc.).
const fix = o => Array.isArray(o) ? o.map(fix)
  : o && typeof o === 'object' ? Object.fromEntries(Object.entries(o).map(([k, v]) => [k, fix(v)]))
  : typeof o === 'number' ? r2(o) : o;
const TT = {
  '01': { codigo: '01', descripcion: 'Registro' },
  '02': { codigo: '02', descripcion: 'Complemento' },
  '03': { codigo: '03', descripcion: 'Anulación' },
  '04': { codigo: '04', descripcion: 'Ajuste' },
};

// Cada documento: datos comunes + líneas por alícuota. Montos SIEMPRE positivos (el signo lo pone el tipo).
const SALES = [
  { dia: 3, tipo: 'FAC', num: '00000001', control: '00-00000001', rif: 'J401234567', nombre: 'Distribuidora Ávila, C.A.', contribuyente: true,
    ret: { num: '20261100000012', dia: 5, monto: 120 }, lineas: [{ alic: 16, base: 1000 }] },
  { dia: 5, tipo: 'FAC', num: '00000002', control: '00-00000002', rif: '-1', nombre: 'Consumidor final', contribuyente: false,
    exentas: 50, lineas: [{ alic: 16, base: 200 }] },
  { dia: 8, tipo: 'FAC', num: '00000003', control: '00-00000003', rif: 'J309876543', nombre: 'Joyería Caracas, C.A.', contribuyente: true,
    lineas: [{ alic: 31, base: 500 }] },
  { dia: 10, tipo: 'FAC', num: '00000004', control: '00-00000004', rif: 'V123456789', nombre: 'María Pérez', contribuyente: false,
    lineas: [{ alic: 8, base: 300 }] },
  { dia: 12, tipo: 'NC', num: '00000001', control: '00-00000005', afecta: '00000001', tt: '04', rif: 'J401234567', nombre: 'Distribuidora Ávila, C.A.', contribuyente: true,
    lineas: [{ alic: 16, base: 100 }] },
  { dia: 15, tipo: 'ND', num: '00000001', control: '00-00000006', afecta: '00000004', rif: 'V123456789', nombre: 'María Pérez', contribuyente: false,
    lineas: [{ alic: 16, base: 50 }] },
  { dia: 20, tipo: 'FAC', num: '00000005', control: '00-00000007', rif: 'J298765432', nombre: 'Andes Trading LLC (exportación)', contribuyente: true,
    exportacion: 2000, lineas: [] },
  { dia: 25, tipo: 'FAC', num: '00000006', control: '00-00000008', rif: 'J501112223', nombre: 'Servicios Integrales Delta, C.A.', contribuyente: true,
    exentas: 20, ret: { num: '20261100000031', dia: 27, monto: 54 }, lineas: [{ alic: 16, base: 400 }, { alic: 8, base: 100 }] },
  { dia: 30, tipo: 'RZ', num: '0045', rif: '', nombre: 'Consumidor final (Reporte Z)', contribuyente: false,
    z: { desde: '00000101', hasta: '00000180' }, exentas: 80, lineas: [{ alic: 16, base: 1500 }] },
];

const PURCHASES = [
  { dia: 2, tipo: 'FAC', num: 'A-000123', control: '00-00012345', rif: 'J299998881', nombre: 'Papelería Central, C.A.',
    ret: { num: '20261100000001', dia: 4, monto: 30 }, lineas: [{ alic: 16, base: 250 }] },
  { dia: 6, tipo: 'IMP', num: 'C-2026-00456', rif: 'G200003030', nombre: 'Aduana Principal de La Guaira', importacion: true,
    lineas: [{ alic: 16, base: 3000 }] },
  { dia: 9, tipo: 'FAC', num: 'B-000045', control: '00-00067890', rif: 'J312345678', nombre: 'Electro Hogar, C.A.',
    exentas: 120, lineas: [{ alic: 16, base: 800 }] },
  { dia: 14, tipo: 'NC', num: 'NC-000010', control: '00-00067901', afecta: 'B-000045', tt: '04', rif: 'J312345678', nombre: 'Electro Hogar, C.A.',
    lineas: [{ alic: 16, base: 100 }] },
  { dia: 18, tipo: 'FAC', num: '000789', control: '00-00000789', rif: 'V155556660', nombre: 'Taller Mecánico Rodríguez',
    sinDerecho: 450, lineas: [] },
  { dia: 22, tipo: 'ND', num: 'ND-000003', control: '00-00012399', afecta: 'A-000123', rif: 'J299998881', nombre: 'Papelería Central, C.A.',
    lineas: [{ alic: 16, base: 50 }] },
  { dia: 27, tipo: 'FAC', num: '0001122', control: '00-00001122', rif: 'J407778889', nombre: 'Licores del Este, C.A.',
    ret: { num: '20261100000002', dia: 28, monto: 139.5 }, lineas: [{ alic: 31, base: 600 }] },
];


// ---- Volumen de prueba: ~300 documentos mezclados por libro (facturas, NC, ND, anuladas, retenciones de 14 dígitos, reportes Z) ----
// Determinista (misma lista en cada carga) y en orden cronológico; se mezcla con los casos especiales de arriba.
function generar(libro, total) {
  let seed = libro === 'v' ? 7 : 13;
  const rnd = () => (seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648;
  const pick = a => a[Math.floor(rnd() * a.length)];
  const clientes = libro === 'v'
    ? [['J401234567', 'Distribuidora Ávila, C.A.', true], ['J309876543', 'Joyería Caracas, C.A.', true], ['J501112223', 'Servicios Integrales Delta, C.A.', true],
       ['J298765432', 'Inversiones Nohemí RJ, C.A.', true], ['J312345678', 'Ferretería El Tornillo, C.A.', true], ['V123456789', 'María Pérez', false],
       ['V155556660', 'José Rodríguez', false], ['V201234567', 'Luisa Fernández', false], ['-1', 'Consumidor final', false]]
    : [['J299998881', 'Papelería Central, C.A.', true], ['J312345678', 'Electro Hogar, C.A.', true], ['J407778889', 'Licores del Este, C.A.', true],
       ['J501234560', 'Alimentos Polar Distribución, C.A.', true], ['J308765430', 'Transporte Los Andes, C.A.', true], ['V155556660', 'Taller Mecánico Rodríguez', false]];
  const docs = [], facs = [];
  let nFac = 100, nNc = 100, nNd = 100, ctl = 1000, sec = 100;
  for (let k = 0; k < total; k++) {
    const dia = 1 + Math.floor(k * 28 / total), x = rnd();
    const [rif, nombre, contrib] = pick(clientes);
    const ctrl = '00-' + String(++ctl).padStart(8, '0');
    const base = Math.round((50 + rnd() * 2500) * 100) / 100;
    const alic = pick([16, 16, 16, 16, 8, 31]);
    const lineas = rnd() < 0.2 ? [{ alic: 16, base }, { alic: 8, base: Math.round(base / 3 * 100) / 100 }] : [{ alic, base }];
    const exentas = rnd() < 0.15 ? Math.round(rnd() * 300 * 100) / 100 : 0;
    if (x < 0.03) { // factura anulada: conserva su lugar y su número, en cero
      docs.push({ dia, tipo: 'FAC', num: String(nFac++).padStart(8, '0'), control: ctrl, rif, nombre, contribuyente: contrib, anulada: true, lineas: [] });
    } else if (x < 0.07 && facs.length) { // nota de crédito: resta y apunta a una factura anterior
      const f = pick(facs);
      docs.push({ dia, tipo: 'NC', num: String(nNc++).padStart(8, '0'), control: ctrl, afecta: f.num, tt: '04', rif: f.rif, nombre: f.nombre, contribuyente: f.contribuyente,
        lineas: [{ alic: 16, base: Math.round(base / 4 * 100) / 100 }] });
    } else if (x < 0.09 && facs.length) { // nota de débito: suma y apunta a una factura anterior
      const f = pick(facs);
      docs.push({ dia, tipo: 'ND', num: String(nNd++).padStart(8, '0'), control: ctrl, afecta: f.num, rif: f.rif, nombre: f.nombre, contribuyente: f.contribuyente,
        lineas: [{ alic: 16, base: Math.round(base / 6 * 100) / 100 }] });
    } else {
      const d = { dia, tipo: 'FAC', num: String(nFac++).padStart(8, '0'), control: ctrl, rif, nombre, contribuyente: contrib, exentas: exentas || undefined, lineas };
      if (contrib && rnd() < 0.3) { // retención: comprobante AAAAMMSSSSSSSS (14 dígitos)
        const iva = lineas.reduce((a, l) => a + l.base * l.alic / 100, 0);
        d.ret = { sec: String(++sec).padStart(8, '0'), dia: Math.min(28, dia + 2), monto: Math.round(iva * 0.75 * 100) / 100 };
      }
      docs.push(d); facs.push(d);
    }
  }
  return docs;
}
SALES.push(...generar('v', 300));
PURCHASES.push(...generar('c', 300));
SALES.sort((a, b) => a.dia - b.dia);
PURCHASES.sort((a, b) => a.dia - b.dia);

const fecha = (periodo, dia) => `${periodo.slice(0, 4)}-${periodo.slice(4)}-${String(dia).padStart(2, '0')}`;
const sign = tipo => (tipo === 'NC' ? -1 : 1);

function salesRows(periodo) {
  const rows = [];
  SALES.forEach((d, i) => {
    const docId = `demo-v-${i + 1}`;
    const extra = { exentas: d.exentas ?? 0, exportacion: d.exportacion ?? 0, ret: d.ret?.monto ?? 0 };
    const lineas = d.lineas.length ? d.lineas : [{ alic: null, base: 0 }];
    const retNum = d.ret ? (d.ret.num ?? periodo + d.ret.sec) : null;
    lineas.forEach((l, j) => {
      const impuesto = l.alic ? r2(l.base * l.alic / 100) : 0;
      const first = j === 0;
      const exentas = first ? extra.exentas : 0, exportacion = first ? extra.exportacion : 0;
      rows.push({
        numeroOperacion: i + 1, documentoId: docId, fecha: fecha(periodo, d.dia), rif: d.rif, nombre: d.nombre,
        tipoDocumento: d.tipo, contribuyente: d.contribuyente,
        numeroFactura: d.tipo === 'FAC' ? d.num : null, numeroNotaCredito: d.tipo === 'NC' ? d.num : null,
        numeroNotaDebito: d.tipo === 'ND' ? d.num : null, numeroReporteZ: d.tipo === 'RZ' ? d.num : null,
        facturaDesde: d.z?.desde ?? null, facturaHasta: d.z?.hasta ?? null,
        numeroControl: d.control ?? null, numeroDocumentoAfectado: d.afecta ?? null, tipoTransaccion: TT[d.tt ?? '01'],
        totalVentasConIva: r2(l.base + impuesto + exentas + exportacion), exentas, exoneradasNoSujetas: 0, exportacion,
        baseImponible: l.base, alicuota: l.alic, impuesto,
        ivaRetenido: first ? extra.ret : 0,
        numeroComprobanteRetencion: retNum, anulada: !!d.anulada, fechaComprobanteRetencion: d.ret ? fecha(periodo, d.ret.dia) : null,
      });
    });
  });
  return rows;
}

function purchaseRows(periodo) {
  const rows = [];
  PURCHASES.forEach((d, i) => {
    const docId = `demo-c-${i + 1}`;
    const lineas = d.lineas.length ? d.lineas : [{ alic: null, base: 0 }];
    const retNum = d.ret ? (d.ret.num ?? periodo + d.ret.sec) : null;
    lineas.forEach((l, j) => {
      const impuesto = l.alic ? r2(l.base * l.alic / 100) : 0;
      const first = j === 0;
      const exentas = first ? d.exentas ?? 0 : 0, sinDerecho = first ? d.sinDerecho ?? 0 : 0;
      rows.push({
        numeroOperacion: i + 1, documentoId: docId, fecha: fecha(periodo, d.dia), rif: d.rif, nombre: d.nombre,
        tipoDocumento: d.tipo, importacion: !!d.importacion, numeroPlanillaImportacion: d.importacion ? d.num : null,
        numeroFactura: ['FAC', 'IMP'].includes(d.tipo) ? d.num : null, numeroNotaCredito: d.tipo === 'NC' ? d.num : null,
        numeroNotaDebito: d.tipo === 'ND' ? d.num : null,
        numeroControl: d.control ?? null, numeroDocumentoAfectado: d.afecta ?? null, tipoTransaccion: TT[d.tt ?? '01'],
        totalComprasConIva: r2(l.base + impuesto + exentas + sinDerecho), exentas, exoneradas: 0, noSujetas: 0,
        sinDerechoCredito: sinDerecho, baseImponible: l.base, alicuota: l.alic, impuesto,
        ivaRetenido: first ? d.ret?.monto ?? 0 : 0,
        numeroComprobanteRetencion: retNum, anulada: !!d.anulada, fechaAplicacionRetencion: d.ret ? fecha(periodo, d.ret.dia) : null,
      });
    });
  });
  return rows;
}

const tipoDe = r => r.tipoDocumento;
const etiqueta = p => {
  const m = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
  return `${m[Number(p.slice(4)) - 1]} - ${p.slice(0, 4)}`;
};

export function salesBook(rif, periodo) {
  const renglones = salesRows(periodo);
  const grupo = () => ({ exentas: 0, exoneradasNoSujetas: 0, baseImponible: 0, impuesto: 0 });
  const tot = { totalVentasConIva: 0, contribuyente: grupo(), noContribuyente: grupo(), exportaciones: 0, ivaRetenido: 0 };
  const alic = { 16: [0, 0], 8: [0, 0], 31: [0, 0] };
  for (const r of renglones) {
    const s = sign(tipoDe(r));
    const g = r.contribuyente ? tot.contribuyente : tot.noContribuyente;
    tot.totalVentasConIva += s * r.totalVentasConIva;
    g.exentas += s * r.exentas; g.baseImponible += s * r.baseImponible; g.impuesto += s * r.impuesto;
    tot.exportaciones += s * r.exportacion; tot.ivaRetenido += r.ivaRetenido;
    if (r.alicuota) { alic[r.alicuota][0] += s * r.baseImponible; alic[r.alicuota][1] += s * r.impuesto; }
  }
  const par = a => ({ baseImponible: r2(a[0]), debitoFiscal: r2(a[1]) });
  return fix({
    rif, nombre: null, periodo: { codigo: periodo, etiqueta: etiqueta(periodo) }, emitidoEl: new Date().toISOString(),
    documentos: SALES.length, renglones, totales: tot,
    resumen: {
      ventasInternasNoGravadas: tot.contribuyente.exentas + tot.noContribuyente.exentas,
      ventasExportacion: tot.exportaciones,
      alicuotaGeneral: par(alic[16]), alicuotaReducida: par(alic[8]), alicuotaGeneralAdicional: par(alic[31]),
      debitoFiscalTotal: alic[16][1] + alic[8][1] + alic[31][1], ivaRetenido: tot.ivaRetenido, ajusteDebitosAnteriores: 0,
    },
  });
}

export function purchaseBook(rif, periodo) {
  const renglones = purchaseRows(periodo);
  const tot = { totalComprasConIva: 0, comprasSinDerechoCredito: 0, exentas: 0, exoneradas: 0, noSujetas: 0, baseImponible: 0, impuesto: 0, ivaRetenido: 0 };
  const imp = { 16: [0, 0], 8: [0, 0], 31: [0, 0] }, int = { 16: [0, 0], 8: [0, 0], 31: [0, 0] };
  for (const r of renglones) {
    const s = sign(tipoDe(r));
    tot.totalComprasConIva += s * r.totalComprasConIva; tot.comprasSinDerechoCredito += s * r.sinDerechoCredito;
    tot.exentas += s * r.exentas; tot.baseImponible += s * r.baseImponible; tot.impuesto += s * r.impuesto; tot.ivaRetenido += r.ivaRetenido;
    if (r.alicuota) { const t = r.importacion ? imp : int; t[r.alicuota][0] += s * r.baseImponible; t[r.alicuota][1] += s * r.impuesto; }
  }
  const par = a => ({ baseImponible: r2(a[0]), creditoFiscal: r2(a[1]) });
  const credito = [imp, int].reduce((s, t) => s + t[16][1] + t[8][1] + t[31][1], 0);
  return fix({
    rif, nombre: null, periodo: { codigo: periodo, etiqueta: etiqueta(periodo) }, emitidoEl: new Date().toISOString(),
    documentos: PURCHASES.length, renglones, totales: tot,
    resumen: {
      importacionGeneral: par(imp[16]), importacionGeneralAdicional: par(imp[31]), importacionReducida: par(imp[8]), importacionExentasExoneradas: 0,
      internasGeneral: par(int[16]), internasGeneralAdicional: par(int[31]), internasReducida: par(int[8]),
      internasExentas: tot.exentas, exoneradas: 0, noSujetas: 0, sinDerechoCredito: tot.comprasSinDerechoCredito,
      totalGeneral: tot.totalComprasConIva, creditosTotalmenteDeducibles: credito, creditosParcialmenteDeducibles: 0,
      totalCreditosDeducibles: credito, ivaRetenidoVendedor: tot.ivaRetenido, ivaRetenidoImportacion: 0, ajusteCreditosAnteriores: 0,
    },
  });
}
