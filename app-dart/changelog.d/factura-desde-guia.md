solo: dev

### Novedades
- **Facturar esta guía**: en el detalle de una guía de despacho pendiente de facturar, el botón
  abre la factura nueva con el cliente (el destinatario de la guía) y un producto por línea de la
  guía; solo falta poner los precios. La factura cita la guía.
- Al emitir una factura que cita una guía (también al convertir una proforma con guía), la guía
  pasa sola a **Facturada**. Si no se pudo, sigue **Pendiente de facturar** y se puede usar
  **Registrar factura** como antes.
- Si la guía salió en un mes ya cerrado, el detalle lo avisa y pide marcar «Entiendo el riesgo y
  quiero facturar igualmente» antes de facturar o registrar la factura.

### Cambios
- En la mercancía de una guía o una orden de entrega, la **Unidad** se elige de una lista
  (Unidad, Caja, Bulto, Paquete, Docena, Par, Kilogramo, Tonelada, Litro, Metro cúbico).

### Qué probar
1. Crear una guía de despacho y abrirla: debe ofrecer **Facturar esta guía** y, debajo,
   **Registrar factura**.
2. Tocar **Facturar esta guía**: el cliente aparece buscado solo, el aviso dice qué guía cita y
   en los productos están las líneas de la guía con su cantidad. Poner precios, cobrar y firmar.
3. Volver a la guía: debe estar **Facturada** sin haber tocado **Registrar factura**.
4. Crear una proforma que cite una guía y convertirla en factura: la guía también pasa a
   **Facturada**.
5. Abrir una guía pendiente emitida en un mes anterior: aparece el aviso del mes cerrado y los
   botones quedan apagados hasta marcar la casilla.
6. En **Nueva guía de despacho**, paso de la mercancía: la unidad arranca en «UND · Unidad» y se
   puede elegir otra de la lista.

### Problemas conocidos
- Una línea de la guía con decimales (por ejemplo 2,5) llega a la factura sin cantidad: la
  factura solo acepta cantidades enteras y hay que escribirla.
