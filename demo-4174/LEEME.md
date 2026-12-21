# Demo local de SeniatApp: órdenes de entrega y guías de despacho

Es **la app real** (la de Android e iOS) compilada para abrirse en el navegador, con datos de demostración, como el
prototipo de Vercel. Trae el último trabajo de órdenes de entrega y guías de despacho. Corre en tu computadora: no se
conecta a ningún servidor y no sale a internet.

## Cómo abrirla

1. Necesitas **Node.js 18 o superior** (https://nodejs.org).
2. Descomprime el zip.
3. Abre el arranque:
   - **Windows:** doble clic en `iniciar.bat`.
   - **Mac:** doble clic en `iniciar.command`. La primera vez, si macOS lo bloquea: clic derecho → Abrir.
   - **Linux:** `sh iniciar.command`.
4. Se abre el navegador en http://localhost:4174/telefono.html, con la app dentro de un marco de teléfono. La primera
   carga tarda unos segundos.

La app espera el puerto **4174**: si otro programa lo usa, ciérralo antes. Para apagarla, cierra la ventana negra
del servidor. Al volver a abrirla, los documentos vuelven al inicio.

## Cómo entrar

- El login ya trae la cuenta de demostración: toca **«Iniciar sesión»**.
- En «Mantente al día» puedes tocar **«Ahora no»**.
- Si ofrece **activar la huella**, puedes activarla: pide la clave de la cuenta demo (`Seniat2025*`) y queda simulada.
- Cuando pida la **clave de firma**, es `Fact#2026x`. La biometría y la llave del teléfono se dan por confirmadas.

## Recorrido sugerido

En **Inicio → Facturación electrónica → Despachos**:

1. **El listado:** seis documentos de ejemplo (guía de venta pendiente, orden de una factura, reparación, traslado
   entregado, orden anulada…).
2. **El detalle:** estado en tres datos (vigencia, facturación y entrega), precio y peso por línea, PDF.
3. **Emitir:** «Nueva guía de despacho» → motivo, destinatario, transporte → líneas con peso (obligatorio si la unidad
   no es de medida) y precio según el motivo → «Firmar y emitir».
4. **Marcar entregada** con confirmación y 15 segundos para deshacer, y **Anular** con motivo.
5. **Facturar esta orden o guía:** la factura llega con las mismas líneas y cantidades; los precios se pueden editar.
6. **Desde una factura:** abre una factura emitida → «Despacho de la mercancía» → «Crear orden de entrega» o
   «Crear guía de despacho».
7. **Traslado interno:** en Despachos, «Traslado interno (orden sin factura)».

## Límites de la demo

- Es una simulación: los datos imitan al core de facturación, pero no es el sistema real.
- Lo que depende del teléfono (cámara, prueba de vida, notificaciones, abrir el PDF en otra app) no funciona o se
  simula en el navegador.
- El foco es facturación y despacho; otras secciones pueden verse vacías.

## Versión del 15-dic-2026 (noche): servidor alineado con el core

- **Número de control `00-########`** (prefijo, guion y 8 dígitos, una sola serie por emisor), como el core. Antes
  salía sin prefijo (`00000052`).
- **El XML ya no sale vacío:** «Descargar XML» trae el documento con sus líneas, precios, pesos, totales y, si nace de
  una factura, la referencia a ella (sin la firma del HSM).
- **Las reglas del servidor son las del core**, no solo las de la pantalla:
  - más de 500 líneas → 400; RIF mal formado → `RIF_INVALIDO`;
  - saltos de línea o textos de más de 250 caracteres → `DESPACHO_TEXTO_INVALIDO`;
  - la unidad se normaliza (« caja » → `CAJA`) y el RIF del destinatario se guarda sin guiones;
  - con factura, la descripción y el precio se toman de la factura (lo que mande el cliente se ignora);
  - precio: `PRECIO_REQUERIDO` en la venta, `PRECIO_INCOMPLETO` en los demás motivos, `PRECIO_NO_APLICA` en el
    traslado entre almacenes;
  - marcar entregada dos veces → `DESPACHO_YA_ENTREGADO`;
  - al convertir una proforma se vuelve a revisar el despacho citado (si se anuló o se facturó mientras tanto, se
    rechaza sin gastar la clave).
- **Idempotencia:** con la misma `Idempotency-Key` responde el documento original (200), sin comparar el cuerpo,
  igual que el core.
- **Rutas del gateway que faltaban en el flujo:** tasa BCV (`exchange-rate`, `exchange-rates`: ya se puede ver el
  equivalente y cobrar en divisas), catálogo (vacío), seguimiento del documento, y retenciones (la cuenta demo no es
  agente: responde `NO_ES_AGENTE_RETENCION`, como el core).
- **Siguen fuera de la demo** (existen en el core real): libros de compra y venta, comprobantes de retención y logo.
- **Pantallas corregidas en las ramas reales** (web, app y core) y recompiladas aquí:
  - app, «Despachos»: «Nueva orden de entrega» y «Nueva guía de despacho» (las dos, con o sin factura y con
    cualquier motivo); el texto ya no dice «no llevan precios»; la orden sin factura ya no arranca como traslado
    interno: el motivo se elige, como en la web;
  - web y app: una orden o guía anulada dice «Facturación: No se factura», «Entrega: No se entrega» y «Factura: No
    aplica (documento anulado)», en vez de «Pendiente por facturar»;
  - web: sin doble punto en «… C.A..» ni en «… p. m..»;
  - core y demo: una factura anulada con nota de crédito ya no ampara una orden o guía nueva → `FACTURA_ANULADA`.

## Ver la app con otro rol (roles de la facturación)

La app pide «Mi acceso» (`GET /api/v1/accesos/mi-acceso`) al abrir Facturación. En el demo entra la cuenta de siempre
como titular con todos los permisos. Para verla con otro rol, antes de iniciar sesión (o volviendo a iniciarla):

```
curl -X POST http://localhost:4174/api/v1/__prototipo/acceso -H "Content-Type: application/json" -H "X-API-Key: local-dev" -d "{\"rol\":\"SOLO_VISUALIZACION\"}"
```

Roles: `SOLO_VISUALIZACION`, `FACTURADOR`, `ADMINISTRADOR`, `PENDIENTE` (acceso en espera), `RECHAZADO`; `NINGUNO` vuelve a lo normal.
