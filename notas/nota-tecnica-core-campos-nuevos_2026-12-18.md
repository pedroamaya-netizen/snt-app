# Nota técnica para Guillermo y Teo: campos nuevos que el core debe aceptar

Fecha: 18-dic-2026 · Autor: Pedro · Uso interno: no compartir ni subir (misma regla que el paquete).

La app (cliente delgado) ya los manda o los lee **como opcionales**. Ningún documento anterior se rompe:
sin el campo, todo se ve y se calcula como antes. Cada sección dice qué rama de la app lo trae, qué debe
responder el core y qué hay que decidir entre los tres. Esta nota crece con cada bloque; las secciones
nuevas se añaden al final.

## 1. Catálogo con precio y moneda (rama `catalogo-precio`)

**Pedido.** Cada producto del catálogo guarda su precio sin IVA y la moneda en que se fija, para facturar
más rápido que con el modo express.

| Endpoint | Campo nuevo | Tipo | Regla |
|---|---|---|---|
| `POST` / `PUT /api/invoicing/catalog/products[/{id}]` | `precio` | número, 2 decimales | opcional; `> 0` si viaja |
| idem | `moneda` | `VES` \| `USD` \| `EUR` | viaja junto con `precio`; sin `precio`, ninguno de los dos |
| `GET /api/invoicing/catalog` (productos y combos) | `precio`, `moneda` | igual | los productos de antes no lo traen |

- Sin `moneda`, la app toma bolívares. Una moneda desconocida también se trata como bolívares.
- La factura **siempre** se calcula en bolívares. La app pasa un precio en divisas a bolívares con la tasa
  BCV vigente de esa moneda (`/exchange-rates`) al elegir el producto; sin tasa, deja el precio vacío.
- **Decidir con el core:** si `precio` debe validarse contra `moneda` (por ejemplo, tope de decimales) y si
  el combo también lleva precio (hoy no).

## 2. Transporte de la guía de despacho (rama `documentos-reglas`)

**Pedido (reunión del 18-dic).** Vehículo y conductor en tres líneas cada uno, en el formulario, en la hoja
y en el PDF.

`POST /api/invoicing/dispatches` y las respuestas de `GET`: el objeto `transporte` suma **cinco campos
opcionales** (texto, máx. 50 caracteres, sin saltos de línea ni caracteres de control).

| Campo | Línea en el documento |
|---|---|
| `vehiculo` (ya existe) | Vehículo: 1.ª línea |
| `marca`, `modelo` | Vehículo: 2.ª línea |
| `placa` (ya existe), `numeroTransporte` | Vehículo: 3.ª línea |
| `conductorNombre` (ya existe) | Conductor: 1.ª línea |
| `conductorCedula` (ya existe), `licencia` | Conductor: 2.ª línea (identificación y tipo de licencia) |
| `contacto` | Conductor: 3.ª línea (nro. de contacto) |

- **Decidir con Guillermo y Teo (importante):** el texto que firma el teléfono
  (`dispatchSigningIntent`, versión v2) hoy incluye `placa`, `vehiculo`, `conductorCedula` y
  `conductorNombre`. La app **no** agregó los cinco campos nuevos a ese texto: quedarían sin firmar. Si el
  core los quiere firmados, hay que cambiar el texto canónico a la vez en los dos lados (versión v3).
- El XML del documento debería llevarlos como `<Marca>`, `<Modelo>`, `<NumeroTransporte>`, `<Licencia>` y
  `<Contacto>` dentro de `<Transporte>` (el demo ya lo hace).
- «Nro Conductor» de la lista del día se implementó como **«Nro. de contacto»** (`contacto`), igual que
  V2. Confirmar el nombre.

## 3. Una sola guía de despacho por factura (provisional)

La app no deja emitir otra guía mientras la factura tenga una vigente (la anulada no cuenta; las órdenes de
entrega no entran en la cuenta). Es solo del cliente. **Si Tributos confirma la regla, el core debería
imponerla** (`422`, por ejemplo `GUIA_YA_EMITIDA`) para que no dependa de la app. Teo la valida con
Tributos y quizá con Lima.

## 4. Lo que el demo tuvo que aprender (el core real ya lo hace, por favor confirmar)

El demo de Guillermo rechazaba con `400 SOLICITUD_INVALIDA` («Revise los campos indicados») dos casos que
la app manda y que suponemos que el core real sí acepta:

| Caso | Lo que manda la app | Lo que hacía el demo |
|---|---|---|
| Alícuota adicional | ítem con `alicuota: "A"` (16 % + 15 % = 31 %); totales `baseAdicional`, `ivaAdicional` | solo G, R, E |
| Pago mixto | `formaPago: "MIXTO"`, `montoDivisas` (dólares), `tasaBcv` | solo `BOLIVARES` y `DIVISAS` |

Ya los soporta `seniatapp-demo/servidor/facturador.mjs` (commits del 18-dic). Confirmar que el core real
usa las mismas reglas: IGTF 3 % **solo** sobre `montoDivisas × tasaBcv` en el pago mixto, y
`ivaAdicional` como el IVA completo del 31 % sobre `baseAdicional`.

---

## 5. Medio de pago y banco (NO van, decisión del 19/12)

**Cambio de plan:** «Medio de pago» (transferencia, pago móvil, punto de venta, efectivo, en divisas) y «Banco» **no forman parte del producto**. La rama `medio-pago-banco` del 18/12 queda **descartada** (su parche se movió a `parches-pedro/_descartados/`) y se reemplaza por `sin-medio-pago`.

| Qué | Estado |
| --- | --- |
| Paso de pago, resumen y «Revisa antes de firmar», detalle, notas de crédito y débito, PDF | Sin medio ni banco |
| JSON a `POST /api/invoicing/proformas` | Ya no lleva `medioPago` ni `banco` |
| Respuesta del core | La app ya no lee `medioPago` ni `banco` aunque el core los mande |
| Se mantiene | Forma de pago (Bolívares / Divisas / Mixto), condición (Contado / Crédito y días), monto en divisas del mixto, IGTF |

**A confirmar con Guillermo y Teo:** que el core **no exija** `medioPago` ni `banco`. Según el core de `develop` que se leyó el 30/11, sin `medioPago` el core usa el medio por defecto de la forma y no pide banco; si en el core actual es obligatorio, hay que acordar cómo se quita. El XML firmado de la demo ya no lleva los nodos `Medio` y `Banco`.

No se tocó «Pagar por internet» (planilla y lista de bancos del Estado de cuenta y Compromisos de pago): es el pago de impuestos, no la factura.

## 6. Cantidades con decimales (18/12)

La cantidad de cada ítem de la factura y la proforma admite **hasta 6 decimales** (hasta ahora la app solo mandaba enteros de 1 a 99999).

| Dato | Detalle |
| --- | --- |
| `items[n].cantidad` | número mayor que 0, hasta 6 decimales y no más de 99999. Entera viaja como `2`; con decimales como `2.5` o `0.000001`. |
| Monto de la línea | cantidad × precio, redondeado **half-up al céntimo** (ejemplo: 1,005 × Bs. 1,00 = Bs. 1,01). |
| IVA y totales | sin cambios: se redondea por alícuota sobre la base de cada una. |

**A acordar con Guillermo y Teo**

1. Que el core acepte `cantidad` con hasta 6 decimales en proformas, facturas y conversión (hoy la demo lo acepta; el core real hay que confirmarlo).
2. Que el XML firmado escriba la cantidad con esa precisión y que el PDF del core haga lo mismo.
3. Que el redondeo de cada línea sea el mismo (half-up al céntimo sobre cantidad × precio): la app lo calcula para la vista previa y debe coincidir con lo que firma el core.
4. **Notas de crédito y débito**: la app las mantiene con cantidades enteras. Si una factura tiene una línea con 1,5 unidades, ¿la nota puede devolver 0,5? Si sí, el core debe aceptarlo y el texto que firma el teléfono (`item=<largo>:<descripción>|<cantidad>|<precio>|<alícuota>`) tendría que fijar cómo se escribe la cantidad decimal.
5. Facturas que citan una orden o guía: la cantidad se copia exacta (hasta 6 decimales); hay que confirmar que `FACTURA_NO_COINCIDE_DESPACHO` compare con esa misma precisión.

---

## 7. Promociones y regalos como línea en negativo (18/12)

Cambia lo que se decidió el 10/12 (descuento por línea). La app y la web hacen lo mismo: el bien regalado va como un **ítem normal, con su IVA**, y la promoción es una **línea en negativo** que rebaja lo que se paga **sin tocar la base imponible ni el IVA**.

**Entrada** (`POST /proformas`, conversión y emisión directa): los ítems ya **no** llevan `descuento` ni `descuentoDescripcion`; las promociones viajan aparte:

```json
"promociones": [
  { "descripcion": "Promoción / Regalo: Silla", "monto": 116.00, "lineaRegalo": 1 }
]
```

| Dato | Detalle |
| --- | --- |
| `promociones[n].descripcion` | texto con que sale en la factura, obligatorio, hasta 250 caracteres |
| `promociones[n].monto` | mayor que 0, **con IVA**, hasta 2 decimales |
| `promociones[n].lineaRegalo` | número de la línea (desde 1) del bien regalado |
| Tope | la suma de las promociones de una línea no pasa del monto del bien **más su IVA** (G 16 %, R 8 %, A 31 %; el exento no tiene IVA) |
| Sin promociones | la lista no viaja |

**Respuesta:** el documento trae `promociones[]` y en `totales` el nuevo campo `promociones` (suma, nunca más que base + IVA) y `totalNeto`. Base, subtotal e IVA **no se rebajan**. En la demo `totales.total` es igual a `totalNeto` (ya sin las promociones); el IGTF se calcula sobre ese total.

**A acordar con Guillermo y Teo**

1. Que el core adopte `promociones[]` como la web (hoy la web ya lo manda así) y **deje de usar** `descuento` por línea para la factura nueva (la app sigue leyendo los documentos viejos que lo traen).
2. Qué campo es el total neto: en la demo `total` ya viene rebajado y `totalNeto` lo repite; la app lee `totalNeto` y, si no está, `total`. Confirmar cuál queda en el core y en el libro de ventas (¿el libro usa base + IVA o el neto?).
3. Códigos de error nuevos. La demo usa `PROMOCION_*` dentro de `campos` (400): descripción vacía, monto ≤ 0, `lineaRegalo` que no es una línea, monto que supera el bien con su IVA. Confirmar nombres reales.
4. Que salgan en el **XML firmado**: en la demo, un grupo `Promociones` con `Promocion lineaRegalo="n"` (`Descripcion`, `Monto`) y el nodo `Promociones` en los totales.
5. **Anulación y notas**: una nota no lleva promociones. La app **no anula desde el QR** una factura que las trae (los ítems sumarían más que lo pagado) y manda a hacer una nota de crédito sobre el monto pagado. ¿Cómo debe anular el core una factura con promociones (copiarlas en la nota, o aceptar una nota con `promociones`)?
6. Contribuyente **formal**: no tiene IVA; el tope sería el monto sin IVA. La app hoy no distingue tipo de contribuyente en esta regla; confirmar si el core la valida.

---

## 8. Bloque B: lo de V2 que la app no tenía (19/12)

Siete de los nueve puntos se hicieron **sin tocar el core** (cada uno en su rama, con parche en `parches-pedro/`). Dos necesitan al core antes de escribir código en la app (8.2 y 8.3).

### 8.1 Hecho, sin cambios en el core (pendientes de validar con Tributos / Teo)

| Rama | Qué hace | Por acordar |
| --- | --- | --- |
| `alicuota-sugerida` | Al escribir un ítem sugiere la alícuota por tipo de bien y umbral en UT (relojes y joyas 100 UT, vehículos 3.000, motocicletas 1.000; embarcaciones, aeronaves y armas adicional; alimentos, medicamentos y libros exentos). UT = Bs. 43,00 fija en la app. | Que Tributos valide las reglas (son las de la web y V2) y que el core **publique la UT vigente** (cambia por providencia). Que el core también las haga cumplir. |
| `reporte-x` | En el resumen del mes, el IVA por alícuota (exento, 8 %, 16 %, 16 % + 15 % partido), notas de crédito restan, y conteo de facturas · NC · ND, más IGTF. Sale de los documentos ya cargados. | Tributos: el 28/11 se quitó el IVA de esa tarjeta hasta confirmar si va ahí y si va desglosado por alícuota. |
| `plazo-comprobante-iva` | Plazo de entrega del comprobante de retención de IVA: 2 días hábiles después de la quincena del documento; aviso antes de firmar y marca «emitido fuera de plazo». Orientativo (no considera feriados). | Que el core publique o valide el plazo (feriados). Hoy no hay código de error. |
| `nc-saldo-rebajas` | Barra de saldo por acreditar en la nota de crédito; un motivo que habla de descuento, rebaja o bonificación no pasa. | Que el core también rechace la rebaja posterior por el tipo de ajuste (el texto se burla cambiando la palabra). |
| `borrador-local` | Guardar, retomar y descartar un borrador de factura o proforma en el teléfono (almacenamiento seguro). | Nada del core: no existe fuera del teléfono. |

### 8.2 Libros con todas las columnas legales y resúmenes (V2 punto 6): **ya estaba en la app**

El libro de la app ya trae todas las columnas (exento, exonerado, no sujeto, base e IVA por alícuota, 16 % + 15 % partido, retenido), los resúmenes de los arts. 72 y 74 y el CSV con neutralización de fórmulas (`neutralizeFormula`). No hay nada que migrar. Lo que sí le falta frente a la web es el **cierre del período** y el `.xlsx` real (Bloque A).

### 8.3 Retención de ISLR (V2 punto 3): **necesita el core**

La app hoy solo emite el **comprobante de retención de IVA** (`POST /api/invoicing/withholdings`, texto firmado `RETENCION_IVA`). La web tampoco tiene ISLR: V2 lo calcula y lo guarda localmente. Para hacerlo en la app, con la regla fiscal en el core, haría falta:

1. `POST /api/invoicing/withholdings/islr` con `{ beneficiario (RIF, nombre, domicilio, tipo de persona PNR/PNNR/PJD/PJND), concepto (053 honorarios, 055 contratistas, 071 fletes, otro), porcentaje (1, 2, 3, 5), documento retenido (número, control, fecha, base) }`.
2. Que el **core calcule** `retenido = base × % − sustraendo`, con `sustraendo = 83,3334 UT × tarifa` solo para persona natural residente al 1 % o 3 % (Decreto 1.808), y devuelva base, bruto, sustraendo, retenido y la numeración `AAAAMM-000000`.
3. Texto firmado `RETENCION_ISLR` (intención, igual que `RETENCION_IVA`), comprobante PDF/XML y listado emitidos/recibidos.
4. La UT vigente como dato del core (la misma de 8.1).

Con eso la app sería solo pantalla (formulario, vista previa del cálculo que devuelve el core, firma). **No se escribió código**: sin endpoint, la app tendría que calcular un impuesto por su cuenta, contra la regla de cliente delgado. La demo (`seniatapp-demo`) puede simularlo en el mismo servidor cuando Guillermo/Teo confirmen el formato.

### 8.4 Varias monedas en el pago mixto y factura en divisa (V2 punto 5): **necesita el core**

Hoy el core conoce una sola divisa de pago (`montoDivisas`, en dólares) y la tasa BCV del día; la moneda de referencia (USD/EUR) solo se muestra. V2 permite pagar mezclando Bs., USD, EUR, CNY, TRY y RUB y facturar en divisa convertida a Bs. a la tasa BCV. Haría falta:

1. `pagos[]` en vez de `montoDivisas`: `[{ moneda, monto, tasa }]`, con la tasa **que fija el core** (no la que escribe el teléfono) y la fecha valor.
2. Qué monedas pagan IGTF (el 3 % aplica a divisas; el euro y las otras, confirmar) y sobre qué base.
3. La moneda del documento (`moneda`, `tasaCambio`) en el XML firmado y el PDF, y cómo se anula/nota en esa moneda.
4. Las tasas de cada moneda (`GET /exchange-rates` ya trae varias; confirmar que están todas).

**No se escribió código** por lo mismo que 8.3. Se puede hacer el mock en la demo en cuanto se acuerde el formato.

## 9. Planilla de IVA, forma 99030 (C1, 19/12): **necesita el core**

La app ya muestra, en Libros, la planilla de IVA con sus 48 conceptos y casillas, **solo para consultar** (no se presenta nada). La app no calcula: lee los montos del core. Falta que el core los publique.

**Endpoint propuesto (por acordar con Guillermo y Teo):**

`GET /api/invoicing/books/forma-99030?periodo=AAAAMM` → `{ "periodo": "202610", "casillas": { "42": 1982850.00, "43": 317256.00, "90": 174571.28, ... } }`

1. Montos en **bolívares**, la clave es el número de casilla como texto (40, 41, 42, 43, 442, 452, 443, 453, 46, 47, 48, 80, 49 en débitos; 30, 31, 32, 312, 322, 313, 323, 33, 34, 332, 342, 333, 343, 35, 36, 70, 37, 71, 20, 21, 81, 38, 82, 39 en créditos; 53, 60, 22, 51, 24, 78, 54, 66, 72, 73, 74, 55, 67, 56, 57, 68, 75, 76, 77, 58, 69, 90 en liquidación). Lo que no se manda, la app lo muestra en 0.
2. **Las mismas cuentas de la web** (casilla 39 = 71 + 20 − 21 − 81 + 38 − 82; 53/60 según débitos contra créditos; 90 = lo que se paga) y que coincidan con el resumen de los libros del mismo mes.
3. Los arrastres (casillas 20 y 54, del período anterior) los pone el core.
4. Sin período o con formato malo: 422 con el mismo problema+json de los libros. Mientras el core no lo tenga responde 404 y la app **oculta** la planilla (no muestra error).

La demo (`seniatapp-demo/servidor`, `forma99030Del` en `facturador.mjs` y la ruta en `gateway.mjs`) lo arma desde los mismos renglones de los libros: en octubre la casilla 90 da Bs. 174.571,28, igual al «Saldo a pagar» del resumen. Parche de la app: `parches-pedro/declaracion-iva-planilla`.

## 10. Presentar la declaración de IVA (C2, 19/12): **necesita el core**

La app ya deja **presentar la declaración de IVA del mes** (y una sustitutiva) desde Libros, con la hoja de firma de siempre. La app no decide nada fiscal: lo que se puede o no lo dice el core. Falta que lo publique.

**Contrato propuesto (por acordar con Guillermo y Teo):**

1. `GET /api/invoicing/declarations/vat?periodo=AAAAMM` → `{ periodo, declaracion?, puedePresentar, puedeSustituir, motivo? }`. `declaracion` trae `{ id, periodo, estado, montoAPagar, fechaPresentacion, numeroPlanilla?, sustitutiva }` con estado `EN_PROCESO`, `PENDIENTE_PAGO`, `PAGADA`, `SIN_PAGO` o `ANULADA` (los de la web). Con 404 la app oculta la tarjeta.
2. `POST` al mismo path con `Idempotency-Key`: `{ periodo, montoAPagar (Bs.), sustitutiva, pin | firmaDispositivo }` → la declaración presentada (201). Un reintento con la misma llave devuelve la misma.
3. **Texto que firma el teléfono** (UTF-8, sin salto final): `DECLARACION_IVA\nforma=99030\nperiodo=AAAAMM\nmonto=<céntimos>\nsustitutiva=<true|false>\nllave=<Idempotency-Key>`. El core lo reconstruye igual para verificar la firma, como con `RETENCION_IVA`.
4. **Reglas que decide el core:** mes terminado (`PERIODO_NO_TERMINADO`), una sola vigente (`DECLARACION_YA_PRESENTADA`), que el monto firmado sea el de los libros (`MONTO_DESACTUALIZADO`, para no presentar otra cifra), sustitutiva solo si hay original y hubo cambios, y qué pasa con la anterior (la demo la deja `ANULADA`). Si hay cierre de período en el core, aquí se ata.
5. Certificado activo (`CERTIFICADO_REQUERIDO`) y los errores de firma de siempre (`PIN_INVALIDO`, `PIN_BLOQUEADO`).

**Preguntas abiertas:** número de planilla (¿lo asigna el core?), si la presentación genera comprobante PDF/XML (hoy la app muestra estado, planilla y fecha), y si «sustituir» pide motivo. El pago de la planilla no se toca (sigue en «Pagar por internet»).

La demo (`declaracionIvaDel` y `presentarDeclaracionIva` en `facturador.mjs`, rutas en `gateway.mjs`) lo implementa así: octubre se presenta con Bs. 174.571,28 «Pendiente de pago»; diciembre dice «El mes todavía no termina». Parche de la app: `parches-pedro/declaracion-iva-presentar`, **apilado sobre** `declaracion-iva-planilla` (aplicar primero ese).

## 11. Retenciones de IVA, forma 35, por quincena (C3, 19/12): **necesita el core**

La app deja al **agente de retención** presentar la forma 35 de una quincena desde Libros → Compras, debajo del TXT. Muestra cuántos comprobantes entran y cuánto retenido, y firma con la hoja de siempre. Lo que te retuvieron **como proveedor** no necesita declaración aparte: ya va en la planilla 99030 (casillas 54, 66 y 55, ver §9) y en el libro de ventas.

**Contrato propuesto (por acordar con Guillermo y Teo):**

1. `GET /api/invoicing/declarations/withholdings?periodo=AAAAMM&quincena=1|2` → `{ periodo, quincena, comprobantes, totalRetenido (Bs.), declaracion?, puedePresentar, puedeSustituir, motivo? }`. La `declaracion` tiene la misma forma que la del IVA (§10). Solo agentes: si no, `NO_ES_AGENTE_RETENCION` y la tarjeta no se ve. Con 404 tampoco.
2. `POST` al mismo path con `Idempotency-Key`: `{ periodo, quincena, comprobantes, montoRetenido (Bs.), sustitutiva, pin | firmaDispositivo }` → la declaración presentada (201).
3. **Texto que firma el teléfono:** `DECLARACION_RETENCIONES\nforma=35\nperiodo=AAAAMM\nquincena=<1|2>\ncomprobantes=<n>\nmonto=<céntimos>\nsustitutiva=<true|false>\nllave=<Idempotency-Key>`.
4. **Reglas que decide el core:** quincena terminada (`QUINCENA_NO_TERMINADA`), que haya comprobantes (`SIN_COMPROBANTES`), una sola vigente (`DECLARACION_YA_PRESENTADA`), que las cifras firmadas sean las de hoy (`MONTO_DESACTUALIZADO`), y sustitutiva solo si hay original y cambió algo.

**Preguntas abiertas:** si el TXT que ya descarga la app debe subirse con la presentación (hoy el core lo arma aparte), si hay que declarar quincenas sin comprobantes («declaración en cero»), y qué hace el core con una nota de crédito de otra quincena (el TXT ya avisa que el portal la rechaza).

La demo (`declaracionRetencionesDel` y `presentarDeclaracionRetenciones` en `facturador.mjs`, rutas en `gateway.mjs`) lo implementa: octubre 1.ª quincena, 14 comprobantes, Bs. 148.179,78; la 2.ª no tiene comprobantes; diciembre «todavía no termina». Parche de la app: `parches-pedro/declaracion-retenciones`, **apilado sobre** `declaracion-iva-presentar` (orden: planilla → presentar → retenciones).

## 12. IGTF, forma 99021, por quincena (C4, 19/12): **necesita el core**

La app muestra en Libros → Ventas la planilla del IGTF de la quincena (conceptos, alícuota, operaciones, base imponible e impuesto a pagar) y deja presentarla con firma, o presentar una complementaria. Los números **los arma el core** con las facturas emitidas con pago en divisas; la app no calcula ni la tasa ni la base.

**Contrato propuesto (por acordar con Guillermo y Teo):**

1. `GET /api/invoicing/declarations/igtf?periodo=AAAAMM&quincena=1|2` → `{ periodo, quincena, items: [{ descripcion, alicuota, cantidadOperaciones, baseImponible }], impuesto, declaracion?, puedePresentar, puedeComplementar, motivo? }`. Si la cuenta no percibe IGTF: `NO_PERCIBE_IGTF`; con 404 la tarjeta se oculta.
2. `POST` al mismo path con `Idempotency-Key`: `{ periodo, quincena, cantidadOperaciones, impuesto (Bs.), complementaria, pin | firmaDispositivo }` → la declaración presentada (201), misma forma que la del IVA (§10).
3. **Texto que firma el teléfono:** `DECLARACION_IGTF\nforma=99021\nperiodo=AAAAMM\nquincena=<1|2>\noperaciones=<n>\nimpuesto=<céntimos>\ncomplementaria=<true|false>\nllave=<Idempotency-Key>`.
4. **Reglas que decide el core:** quincena terminada (`QUINCENA_NO_TERMINADA`), que haya operaciones (`SIN_OPERACIONES`), una sola vigente (`DECLARACION_YA_PRESENTADA`), cifras firmadas = cifras de hoy (`MONTO_DESACTUALIZADO`), complementaria solo con original y cambios.

**Preguntas abiertas:** qué monedas pagan IGTF y a qué tasa (hoy la demo toma 3 % para todo lo cobrado en divisas); cómo entran las notas de crédito y las facturas anuladas; quién percibe (¿solo contribuyentes especiales designados?); si el pago del IGTF sigue por la planilla como el IVA.

La demo (`declaracionIgtfDel` y `presentarDeclaracionIgtf` en `facturador.mjs`, ruta en `gateway.mjs`) lo implementa: octubre 1.ª quincena, 2 operaciones, Bs. 7.331,34; 2.ª quincena, 2 operaciones, Bs. 2.538,60. Parche: `parches-pedro/declaracion-igtf`, **apilado sobre** `declaracion-retenciones` (orden: planilla → presentar → retenciones → IGTF).

## 13. Retención de ISLR sobre un documento recibido (C5, 19/12): **necesita el core**

Esto retoma el punto 8.3 con una pantalla ya hecha: en una factura **recibida** aparece «Retención de ISLR» (solo si el core la ofrece para ese documento). El contribuyente elige concepto y porcentaje, ve el cálculo **que devuelve el core** y firma. La app no calcula nada ni decide quién retiene.

**Contrato propuesto (por acordar con Guillermo y Teo):**

1. `GET /api/invoicing/withholdings/islr/documents/{id}` → `{ documentoId, estado: PENDIENTE|EMITIDO|NO_APLICA, documento: { numero }, beneficiario: { rif, nombre }, conceptos: [{ codigo, descripcion, porcentajes }], comprobante?, motivo? }`. Si la cuenta no está designada: `NO_ES_AGENTE_RETENCION_ISLR`; con 404 no hay botón.
2. `GET .../documents/{id}/calculation?concepto=&porcentaje=` → `{ base, porcentaje, bruto, sustraendo, retenido }` (Bs.). La base es el subtotal sin IVA; el **sustraendo** (83,3334 UT × %, solo persona natural residente al 1 % o 3 %) y la UT los pone el core.
3. `POST /api/invoicing/withholdings/islr` con `Idempotency-Key`: `{ documentoId, concepto, porcentaje, retenido (Bs.), pin | firmaDispositivo }` → `{ id, numero (AAAAMM-000000), fechaEmision, concepto, beneficiario, base, porcentaje, bruto, sustraendo, retenido }`.
4. **Texto que firma el teléfono:** `RETENCION_ISLR\ndocumento=<id>\nconcepto=<código>\nporcentaje=<n>\nretenido=<céntimos>\nllave=<Idempotency-Key>`.
5. **Códigos que la app explica:** `RETENCION_YA_EMITIDA`, `MONTO_DESACTUALIZADO`, `CONCEPTO_NO_VALIDO`.

**Preguntas abiertas:** quién es agente de retención de ISLR (la demo deja a cualquiera con documentos recibidos); la lista de conceptos y porcentajes del Decreto 1.808 (la demo ofrece 053, 055 y 071); tipo de persona del proveedor (la demo lo saca de la letra del RIF; el core debería usar el padrón); **PDF/XML del comprobante**, listado de emitidos y recibidos y la vista del proveedor (no están en esta fase); y si el comprobante de ISLR entra en alguna declaración (informativa de retenciones).

**Fuera de esta fase (C5b):** la **declaración definitiva y estimada de renta** (persona natural y jurídica, ~22 renglones de ingresos, costos, rentas exentas, ajuste por inflación, compensaciones y sustitutiva). Es una planilla grande que el core tendría que publicar por tipo de persona; propongo hacerla solo cuando haya contrato.

La demo (`retencionIslrDe`, `calculoRetencionIslr` y `emitirRetencionIslr` en `facturador.mjs`, rutas en `gateway.mjs`) lo implementa con UT de Bs. 43: Editorial Carabobo, factura 000006, base Bs. 26.750,00 al 2 % por contratistas = Bs. 535,00; persona natural al 3 % de Bs. 10.000 = Bs. 300 − sustraendo 107,50 = Bs. 192,50. Parche: `parches-pedro/retencion-islr`, **apilado sobre** `declaracion-igtf` (orden: planilla → presentar → retenciones → IGTF → ISLR). Lo único que toca código existente fuera de archivos nuevos es el botón en la pantalla del documento y una ruta.

## 14. Aporte DPP, forma 99019 (C6, 19/12): **necesita el core**

La web declara el Impuesto para la Protección de las Pensiones cada mes (`/api/dpp/declarations`). En la app es la pantalla **Facturación → Aporte DPP**. Todo es propuesta: si el core no responde (404), el acceso no aparece.

| Método y ruta (propuesta) | Qué hace |
|---|---|
| `GET /api/invoicing/declarations/dpp?periodo=AAAAMM` | Estado del mes: `{ periodo, declaracion?, puedePresentar, extemporanea, motivo? }`. `declaracion` es la misma vista que la del IVA (`id`, `estado`, `montoAPagar`, `numeroPlanilla`…). |
| `POST /api/invoicing/declarations/dpp/calculation` | `{ periodo, numeroEmpleados, sueldosDeclarados? }` → `{ moneda, salarioMinimoDivisa, tasaCambio, numeroEmpleados, baseMinima, sueldosDeclarados?, baseImponible, alicuota, impuesto, motivo? }`. Base mínima = salario mínimo en divisa × tasa del último día del mes × empleados; base imponible = la mayor entre esa y los sueldos; impuesto = base × alícuota. `motivo` si no se puede presentar con esas cifras (por ejemplo, impuesto menor a Bs. 1). |
| `POST /api/invoicing/declarations/dpp` + `Idempotency-Key` | `{ periodo, numeroEmpleados, sueldosDeclarados?, impuesto, pin \| firmaDispositivo }` → 201 con la declaración. |

**Texto que firma el teléfono:** `DECLARACION_DPP\nforma=99019\nperiodo=<AAAAMM>\nempleados=<n>\nsueldos=<céntimos o vacío>\nimpuesto=<céntimos>\nllave=<Idempotency-Key>`.

**Errores que la app explica:** `MES_NO_TERMINADO`, `IMPUESTO_MENOR_AL_MINIMO`, `MONTO_DESACTUALIZADO` (el cálculo cambió: la app recarga y pide recalcular), `DECLARACION_YA_PRESENTADA`, más los de la firma de siempre.

**A acordar con Guillermo/Teo:** (1) las rutas y los nombres; (2) si el core solo ofrece el servicio a quien tiene nómina (la demo lo deja a todos); (3) de dónde sale la alícuota y el salario mínimo (la app solo los muestra); (4) la planilla de pago y el certificado, que en la web son documentos aparte: la app hoy muestra solo el número de planilla.

**Lo que NO entra en C6 y por qué:** 99016 «Tasas e impuestos» es aduanero (la app no tiene procesos de aduanas); enajenación de inmuebles (99033), envite y azar (99022) y la vista JBIF (solo lectura de bienes y parientes) son pesados o de poco uso en teléfono: Tributos decide.

La demo (`declaracionDppDel`, `calcularDeclaracionDpp` y `presentarDeclaracionDpp` en `facturador.mjs`, ruta en `gateway.mjs`) usa salario mínimo USD 130, tasa 62,41 y alícuota 9 %: 3 empleados en noviembre dan base Bs. 24.339,90 e impuesto Bs. 2.190,59 → planilla `99019-202611-000001`. Parche: `parches-pedro/declaracion-dpp`, **apilado sobre** `retencion-islr` (orden: planilla → presentar → retenciones → IGTF → ISLR → DPP). Toca código existente solo en el hub de Facturación (un acceso opcional) y una ruta.

## 15. Renta (ISLR): declaración definitiva y estimada (C5b, 19/12): **necesita el core**

La web arma la planilla de renta en nueve pasos con unas cuarenta casillas y **suma los totales en el navegador**. La app no puede repetir eso (el core decide las reglas fiscales), así que la propuesta es una planilla genérica: el core manda apartados y casillas, dice cuáles se escriben y recalcula todo en cada guardado. Es la misma idea para persona natural y jurídica, definitiva y estimada. Si el core no responde (404), el acceso «Renta (ISLR)» no aparece.

| Método y ruta (propuesta) | Qué hace |
|---|---|
| `GET /api/invoicing/declarations/islr/options` | `{ opciones: [{ ejercicio, forma: DEFINITIVA\|ESTIMADA, puedeIniciar, extemporanea?, declaracion?, motivo? }] }`. |
| `POST /api/invoicing/declarations/islr` | `{ ejercicio, forma }` → borrador (inicia o retoma el que ya hay). |
| `PUT /api/invoicing/declarations/islr/{id}/items` | `{ items: { "101": 3000.5 } }` → el borrador recalculado. |
| `POST /api/invoicing/declarations/islr/{id}/register` + `Idempotency-Key` | `{ totalAPagar, pin \| firmaDispositivo }` → 201 con la declaración (misma vista que IVA). |

**Borrador:** `{ id, ejercicio, forma, secciones: [{ id, titulo, casillas: [{ numero, etiqueta, valor, editable, ayuda? }] }], totalAPagar, credito, puedeRegistrar, motivo? }`. Los montos van en bolívares. La app muestra las casillas en el orden que lleguen y pinta como campo de monto las `editable`.

**Texto que firma el teléfono:** `DECLARACION_ISLR\nforma=<DEFINITIVA|ESTIMADA>\nejercicio=<año>\ndeclaracion=<id>\ntotal=<céntimos>\nllave=<Idempotency-Key>`.

**Errores que la app explica:** `EJERCICIO_NO_DECLARABLE`, `DECLARACION_INCOMPLETA`, `MONTO_DESACTUALIZADO`, `DECLARACION_YA_PRESENTADA`, más los de la firma de siempre.

**A acordar con Guillermo/Teo:** (1) rutas y nombres; (2) si el core puede exponer la planilla de la web como esta lista de casillas, con el cálculo del lado del servidor (hoy lo hace el navegador); (3) cómo se piden los datos que la web pregunta al iniciar (residente, escenario, hidrocarburos, año anterior): lo ideal es que el core los deduzca o los mande como casillas; (4) si el servidor autocompleta las casillas de la definitiva anterior y las retenciones recibidas.

**Fuera de C5b:** sustitutivas (y por fiscalización), compensaciones, dividendos, planilla de pago por porciones, y los catálogos de la jurídica. Tributos decide cuáles se necesitan en el teléfono.

La demo (`opcionesRentaDel`, `iniciarRenta`, `guardarRenta` y `presentarRenta` en `facturador.mjs`, rutas en `gateway.mjs`) usa UT de Bs. 43 y la Tarifa N.º 1 de persona natural (la jurídica, 34 % fijo): enriquecimiento Bs. 300.000 − desgravámenes 20.000 = 280.000 gravable → impuesto Bs. 57.575 − rebaja personal 430 = 57.145 − retenciones 10.000 = **Bs. 47.145** → planilla `99025-2025-000001`. Son tarifas orientativas para probar el flujo, no para declarar. Parche: `parches-pedro/renta-islr`, **apilado sobre** `declaracion-dpp` (orden: planilla → presentar → retenciones → IGTF → ISLR → DPP → renta).

## 16. Importar mi catálogo desde un CSV (A1, 19/12): el contrato YA está publicado
Rama `catalogo-importar`. La app lee un CSV del teléfono (selector de archivos) y manda las filas a
`POST /api/invoicing/catalog/import`; el core valida y responde cuántas importó, cuántas omitió y por qué.
La app no valida precios ni IVA. Solo CSV (como la web). Se agregó `file_picker` (aprobado). Confirmar: tope de filas
por llamada y si importar sobrescribe un producto con el mismo código.

## 17. Excel de los libros (A2, 19/12): no necesita el core
Rama `libros-xlsx`. El botón Excel arma el `.xlsx` en el teléfono (OOXML sobre `archive`, aprobado), con montos como número
y fila de totales. Validado abriéndolo en Excel. Alternativa si prefieren que lo arme el core: `GET …/books/{libro}/xlsx`,
como el PDF.

## 18. Roles y permisos de la facturación (A3, 19/12): **confirmar con el core**
Rama `roles-facturacion`. La app lee `GET /api/v1/accesos/mi-acceso` (estado ACTIVO/PENDIENTE/RECHAZADO, rol y 6 permisos:
VER_FACTURAS, CREAR_FACTURAS, EMITIR_NOTAS, GENERAR_RETENCIONES, ADMINISTRAR_CERTIFICADO, GESTIONAR_PERSONAS) y `POST …/solicitud`
para volver a pedir acceso. Oculta o atenúa lo que el rol no incluye (UX; el core valida y responde 403
`PERMISO_DENEGADO` / `ACCESO_EN_ESPERA`). Si el core no responde (404/501) la app no restringe nada.
Por acordar: que la ruta esté en el gateway con el JWT de la app; si anular una factura sigue exigiendo EMITIR_NOTAS.
Fuera: la gestión de «Personas y accesos».

## 19. Períodos de los libros y cierre del mes (A4, 19/12): **necesita el gateway**
Rama `libros-cierre`. El core ya tiene `/api/v1/libros/{rif}/periodos[/{AAAAMM}[/cierre]]`. La app los pide por rutas del gateway
PROPUESTAS: `GET /api/invoicing/books/periods`, `GET …/periods/{AAAAMM}`, `POST …/periods/{AAAAMM}/close` (RIF del token; sin
reintento automático). Con 404/501 vuelve a calcular los meses en el teléfono y no muestra «Cerrar el mes». Las reglas
(PERIODO_EN_CURSO, PERIODO_SIN_MOVIMIENTO, PERIODO_YA_CERRADO) son del core. Por acordar: publicar las tres rutas; si cerrar exige
permiso propio o firma; si el mes en curso puede cerrarse.

## 20. Despachos: tipo de vehículo, licencia y documento con letra
**Qué necesita el core**
Rama `despachos-vehiculo-documento` (encima de `documentos-reglas`). `transporte` suma `tipoVehiculo` (MOTO, AUTOMOVIL, CAMIONETA, VAN, CAMION_LIGERO, CAMION, GANDOLA); la app lo exige y lo manda junto con `licencia` (2DA, 3RA, 4TA, 5TA) tomada de esa tabla. Regla recibida el 16/12/2026 (Ley de Transporte Terrestre, art. 67 y su Reglamento); la cita está sin verificar contra la Gaceta. Por acordar con Guillermo y Teo: que el core valide el tipo (TIPO_VEHICULO_INVALIDO), fije él la licencia y devuelva ambos campos; si el tipo es obligatorio en el core; y confirmar la tabla de grados con Tributario. El campo libre de licencia ya no está en la app. Además, el RIF o cédula del destinatario y la cédula del conductor se piden con letra (V, E, J, P, G, C) como en Facturación: el destinatario viaja como RIF (la cédula V/E se convierte a su RIF de 9 dígitos) y la cédula del conductor como letra más dígitos (V12345678).
