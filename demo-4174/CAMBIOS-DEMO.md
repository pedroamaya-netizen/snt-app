# Cambios al demo de Guillermo (hechos por Pedro, 2026-12-18)

Base: paquete `paquete-app-2026-12-16.zip` (commit «Demo de Guillermo tal cual»). Solo se tocó `servidor/`; la app compilada (`web/`) no se modificó.
Uso interno: no compartir ni subir (misma regla que el paquete).

| Archivo | Cambio |
|---|---|
| `servidor/facturador.mjs` | Nueva `libroDelCore()`: libro de ventas y de compras con el contrato REAL del core (`/api/v1/me/libros/ventas\|compras`): un renglón por alícuota, total y exento en el primero, NC en negativo, retención por asiento, bloques contribuyente / no contribuyente, resumen por alícuota y Forma 30. El mock no emite la alícuota adicional (16 % + 15 %): esa columna va en cero. |
| `servidor/gateway.mjs` | Alias `GET /api/invoicing/books/sales` y `/books/purchases?periodo=AAAAMM` → `libroDelCore` (422 con `PERIODO_INVALIDO`, 400 sin período). Atiende antes el catálogo. |
| `servidor/facturador.mjs` (2) | Nueva `retencionesDelCore()`: retenciones con el contrato real que lee la app. Estado por documento recibido (PENDIENTE / EMITIDO / NO_APLICA / ESPERA_FACTURA), emisión con PIN o firma del teléfono (PIN malo → `PIN_INVALIDO`; repetir la misma factura devuelve el mismo comprobante), lista EMITIDOS / RECIBIDOS, comprobante por id, XML y TXT de la forma 35 por período y quincena. Solo el agente (contribuyente especial) emite; la cuenta personal sigue en 422 `NO_ES_AGENTE_RETENCION`. |
| `servidor/gateway.mjs` (2) | Enruta `/api/invoicing/withholdings/**` a `retencionesDelCore` y el logo a `logo.mjs`, antes de `despachos.apoyo`. |
| `servidor/logo.mjs` (nuevo) | Logo de las facturas (Personalización): GET imagen o 404 `LOGO_NO_CONFIGURADO`, PUT multipart `logo` (PNG, JPG o WebP hasta 2 MB), DELETE. En memoria, uno por RIF. |
| `servidor/server.mjs` | `GET /api/home/carousel` con dos tarjetas (ISLR vencida, IVA por vencer) con códigos y rutas internas del contrato. |
| `servidor/catalogo.mjs` (nuevo) | Mi catálogo con 3 secciones, 6 productos (alícuotas G, R, A, E), 1 combo, y altas / cambios / bajas / uso en memoria. Los ejemplos salen de snt-app-V2. Un catálogo por RIF; se reinicia con el servidor. **18-dic:** cada producto puede llevar `precio` (sin IVA, dos decimales) y `moneda` (VES, USD o EUR); la demo los valida (400 si el precio no es > 0 o la moneda no es una de las tres), los guarda y los devuelve. Campo nuevo respecto al core real: por acordar con Guillermo y Teo. |
| `servidor/despachos.mjs` | 18-dic: el transporte acepta `marca`, `modelo`, `numeroTransporte`, `licencia` y `contacto` (opcionales, hasta 50 caracteres), los devuelve y los pone en el XML firmado; los despachos de ejemplo los traen. Campos nuevos respecto al core real: por acordar con Guillermo y Teo. No impone una sola guía por factura (eso lo hace la app, provisional). |

## Verificado en el mockup (versión 0.30.0)
- Libros → Octubre 2026: Ventas 26 asientos, Compras 9, «Ver el cálculo» cuadra (277.516,00 − 67.154,72 = 210.361,28 − 35.790,00 = 174.571,28). Diciembre: vacío correcto.
- Mi catálogo: lista con sección, alícuota (Exento, 8 %, 16 %, 16 % + 15 %) y combo.

## Verificado por API (curl, puerto 5230)
- Cuenta de empresa (usuario que empieza por `j`, Manufacturas Aragua): 29 documentos recibidos (14 EMITIDO, 11 PENDIENTE, 3 ESPERA_FACTURA, 1 NO_APLICA); 14 comprobantes emitidos; emitir con PIN `Fact#2026x` da el comprobante y su XML; repetir devuelve 200 con el mismo.
- Cuenta personal: `withholdings/documents` 422 (no es agente); `rol=RECIBIDOS` 7 comprobantes.
- TXT forma 35: `retenciones-202610-q1.txt` con tabuladores.
- Logo: PUT 200 `{tipo}`, GET 200 image/png, DELETE 204, GET 404.
- Carrusel: 2 tarjetas.

## Pendiente
Ver retenciones y logo dentro del mockup con la cuenta de empresa (cerrar sesión e entrar como `jperez`) y recorrer el paso 2 de Nueva factura. Sin alícuota adicional ni divisas en el core simulado.

## Cómo correrlo
`PORT=5231 node servidor/server.mjs` y abrir `http://localhost:5231/telefono.html` (la app compilada llama a su mismo origen).

## 18-dic (tarde): alícuota adicional «A» al emitir
`servidor/facturador.mjs`: `ALICUOTAS` suma `A` (16 % + 15 % = 31 %); `calcularTotales` devuelve `baseAdicional` / `ivaAdicional` (el IVA completo del 31 %, como lo parte la app) y los suma a `ivaTotal` y `subtotal`; el XML lleva `BaseAdicional` / `IvaAdicional`. Antes la demo respondía 400 «Revise los campos indicados» (`items[n].alicuota debe ser G, R o E`) al firmar una factura con «16 % + 15 %». Los libros y la Forma 30 de la demo todavía no desglosan la A.


## 18-dic (noche): pago mixto
`servidor/facturador.mjs`: `formaPago: 'MIXTO'` (medios de bolívares y de divisas). Exige `tasaBcv` y `montoDivisas` (dólares, > 0; si cubre todo el total la app ya lo rechaza). El IGTF 3 % se calcula solo sobre `montoDivisas × tasaBcv` (US$ 2 × 939,3233 → Bs. 56,36). `montoDivisas` queda en el documento y pasa de la proforma a la factura al convertirla (`convertirProforma` y `ejecutarConversion`). Antes la demo respondía 400 «Revise los campos indicados» (`formaPago debe ser BOLIVARES o DIVISAS`). Verificado en el mockup: Bs. 4.000 + IVA 640 + IGTF 56,36 = Bs. 4.696,36, factura emitida.

## 18-dic (noche): medio de pago y banco, y factura general
`servidor/facturador.mjs`: con `medioPago` en la solicitud, los medios que piden banco («Transferencia bancaria», «Pago móvil», «Punto de venta», «Transferencia en divisas») exigen `banco` (422 `BANCO_REQUERIDO`); sin `medioPago` se acepta el primero de la forma, como antes. El XML lleva el nodo `Banco` junto a `Medio`. Los datos de ejemplo ponen «Banesco» si falta. Además, `clienteGeneral: true` (la factura general de la app, sin receptor) se convierte en el cliente de RIF `-1`; antes la demo respondía 400 «receptor no debe ser nulo». Verificado en el mockup: factura general en Divisas con Banco Mercantil, Bs. 23,90; el API devuelve `medioPago` y `banco`. La vista del PDF no carga en la web compilada (pasa también con facturas viejas).

## 18-dic (noche): cantidades con decimales
`servidor/facturador.mjs`: la `cantidad` de cada renglón admite hasta 6 decimales y no más de 99999 (`items[n].cantidad admite hasta 6 decimales` / `no puede pasar de 99999`). El monto de la línea ya se calculaba con `r2` (half-up).

## 19-dic: promociones y regalos como línea en negativo
`servidor/facturador.mjs`: `promociones[]` en proformas, conversión y emisión directa (`descripcion`, `monto` con IVA, `lineaRegalo`). Validación en `campos` (400): descripción vacía, monto ≤ 0, `lineaRegalo` que no es una línea y suma por línea mayor que el bien con su IVA. `calcularTotales(..., promociones)` no toca base ni IVA: devuelve `promociones` y `totalNeto`, y `total` ya sale sin ellas (el IGTF se calcula sobre ese total). El documento guarda `promociones`, pasan de la proforma a la factura y el XML lleva el grupo `Promociones` y el nodo `Promociones` en los totales. El `descuento` por línea del 10/12 ya no se usa.
