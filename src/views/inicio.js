/* Inicio: resumen estilo Reporte X del mes, con el IVA desglosado por alícuota (16 %, 15 % adicional, 8 %, exento). */
import { esc, ico, nombrePeriodo, periodoDe, sumaMes, BADGES, fechaCorta, bsNeg } from '../ui.js';
import * as F from '../lib/fiscal.js';

export const bloqueReporteX = X => `<div class="card"><h2>Reporte X · ${esc(nombrePeriodo(X.periodo))}</h2>
  <p class="sub" style="margin:0 0 6px">Lectura del período: no cierra ni reinicia contadores. El IVA va separado por alícuota.</p>
  <table class="tabla"><thead><tr><th>Alícuota</th><th class="d">Base</th><th class="d">IVA</th></tr></thead><tbody>
    ${X.alicuotas.map(a => `<tr><td>${esc(a.etiqueta)}${a.detalle ? `<br><span class="sub">16 %: Bs. ${F.fmt(a.detalle.iva16)} · 15 % adic.: Bs. ${F.fmt(a.detalle.adicional15)}</span>` : ''}</td><td class="d num">${bsNeg(a.base)}</td><td class="d num">${a.clave === 'E' ? '—' : bsNeg(a.iva)}</td></tr>`).join('')}
  </tbody></table>
  <div class="fila total"><span class="k">IVA del período</span><span class="v num">${bsNeg(X.ivaTotal)}</span></div>
  <div class="fila"><span class="k">Facturas · NC · ND</span><span class="v num">${X.documentos.facturas} · ${X.documentos.notasCredito} · ${X.documentos.notasDebito}</span></div>
  ${X.totales.igtf ? `<div class="fila"><span class="k">IGTF percibido</span><span class="v num">${bsNeg(X.totales.igtf)}</span></div>` : ''}</div>`;

export default {
  tab: 'inicio',
  titulo: app => app.store.perfil.nombre,
  html(app) {
    const per = periodoDe(new Date(app.hoy().getTime() - 4 * 3600e3).toISOString()), X = F.reporteX(app.store.docs, per);
    const ultimos = [...app.store.docs].reverse().slice(0, 4);
    return `<div class="card" style="background:var(--azul-900);color:#fff"><div class="sub" style="color:#c9d6f4">Contribuyente ${esc(F.TIPOS[app.store.perfil.tipo].nombre)}</div>
        <div style="font-size:18px;font-weight:800;margin:2px 0">${esc(app.store.perfil.nombre)}</div><div class="rif" style="color:#c9d6f4">${esc(app.store.perfil.rif)}</div></div>
      <div class="acciones dos" style="margin-bottom:12px">
        <button type="button" class="btn" data-ir="#/facturar">${ico('nueva')} Nueva factura</button>
        <button type="button" class="btn sec2" data-ir="#/libros">${ico('libro')} Libro de ventas</button></div>
      ${bloqueReporteX(X)}
      <div class="sec">Últimos documentos</div>
      ${ultimos.length ? ultimos.map(d => `<button type="button" class="item-doc" data-ir="#/doc/${d.id}"><span class="t">${esc(d.receptor.nombre)}</span><span class="m num">${bsNeg((d.tipo === 'NOTA_CREDITO' ? -1 : 1) * d.totales.totalPagar)}</span><span class="s"><span class="nro">${esc(d.numero)}</span> · ${fechaCorta(d.fechaEmision)}</span><span class="b">${BADGES[d.tipo]}</span></button>`).join('')
        : '<div class="card vacio">Aún no has emitido documentos. Pulsa «Nueva factura».</div>'}`;
  },
};
