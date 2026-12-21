solo: dev

### Cambios
- En el detalle y en el PDF de una orden de entrega o una guía de despacho, el dato **Factura**
  dice de dónde sale el documento: «Entrega de la factura Nº…» en la orden, «Facturada en la
  factura Nº…» en la guía ya facturada, «Pendiente: la factura debe indicar el número y la fecha
  de este documento» en la guía sin facturar y «No aplica (traslado interno, sin venta)» en la
  orden sin factura.
- El aviso de mes cerrado de una guía ya no cita un artículo del reglamento.
- Al elegir el motivo **Otro** en una guía, la ayuda advierte que regalar mercancía (muestras
  gratuitas) no se ampara con este documento.

### Qué probar
1. Abrir una orden de entrega de una factura: el dato **Factura** dice «Entrega de la factura
   Nº…» con el número de control y la fecha. Descargar el PDF: dice lo mismo.
2. Abrir una guía pendiente de facturar: dice «Pendiente: la factura debe indicar…». Facturarla
   y volver: dice «Facturada en la factura Nº… del…».
3. Abrir un traslado interno: dice «No aplica (traslado interno, sin venta)».
