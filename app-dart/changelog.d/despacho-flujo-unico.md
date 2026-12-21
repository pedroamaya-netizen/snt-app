solo: dev

### Novedades
- **Orden de entrega y guía de despacho siguen el mismo flujo**: en el asistente se elige el tipo
  de documento, el motivo se pide siempre y, desde una factura, se puede crear una orden o una
  guía (**Crear orden de entrega** / **Crear guía de despacho** en «Despacho de la mercancía»,
  que ahora lista las dos).
- **Precios y peso**: en una venta sin factura cada línea lleva su precio unitario (referencial,
  sin IVA); en un traslado entre almacenes no; en los demás motivos se elige con **Incluir
  precios**. Con factura, los precios se copian de ella. Cada línea pide su peso, salvo en KG,
  TON, LT y M3; KG y TON lo precargan. El detalle y el PDF muestran precio, subtotal, total
  referencial y peso total.
- **Anular**: una orden o guía vigente y sin entregar se anula con un motivo obligatorio. La
  anulada muestra la fecha y el motivo, también en el PDF.
- **Facturar esta orden** y **Facturar esta guía**: la factura copia las líneas del documento
  (descripción y cantidad fijas) con sus precios, que se pueden cambiar.

### Cambios
- **Registrar factura** desaparece: al emitir la factura que cita el documento, queda registrada
  sola.
- **Marcar entregada** pide confirmación y muestra «Marcada como entregada · Deshacer» durante
  15 segundos antes de enviarse.
- El estado del documento se ve en tres datos: vigencia, facturación y entrega.
- La factura que cita un despacho dice «Ref. Orden de entrega Nº…» o «Ref. Guía de despacho Nº…».

### Qué probar
1. Despachos → nuevo: elegir **Orden de entrega**, motivo **Venta**, destinatario y transporte;
   en las líneas, **Incluir precios** está marcado y fijo. Escribir precio y peso y emitir: el
   detalle muestra el total referencial y el peso total.
2. Con motivo **Traslado entre almacenes** no aparece **Incluir precios**; con **Consignación** se
   puede marcar o no.
3. En una línea con unidad UND, dejar el peso vacío: pide el peso. Cambiar a KG: precarga 1.
4. Abrir la orden de venta pendiente: **Facturar esta orden** abre la factura con sus líneas fijas
   y precios precargados. Emitirla y volver: la orden dice «Facturada».
5. **Marcar entregada** → confirmar → tocar **Deshacer** antes de 15 s: no queda entregada. Repetir
   sin deshacer: a los 15 s queda entregada y ya no ofrece **Anular**.
6. **Anular** una guía pendiente: sin motivo no deja; con motivo queda anulada con fecha y motivo.
7. Desde el detalle de una factura emitida, **Crear guía de despacho**: el asistente arranca en
   guía con motivo Venta.

### Problemas conocidos
- Una orden o guía con una cantidad con decimales no se puede facturar desde la app: lo dice un
  aviso en la factura.
- Necesita el core con el flujo único desplegado; con el core actual, **Anular** falla.
