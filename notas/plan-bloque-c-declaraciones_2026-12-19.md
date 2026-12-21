# Bloque C: declaraciones en la app Dart. Plan por fases (19/12/2026)

**Estado: solo plan. No se escribió código.** Cada fase espera la aprobación del usuario y, donde dice «core», que Guillermo/Teo confirmen el endpoint. Sin procesos aduaneros (autoliquidación fuera).

## 1. Lo que la app ya tiene y se reutiliza

| Pieza | Dónde | Sirve para |
| --- | --- | --- |
| Resumen del período de IVA (`PeriodSummary`: débito, crédito, cuota, excedentes, retenciones, saldo a pagar) y `book_declaration_card.dart` | Libros | Base de la planilla de la forma 99030 |
| TXT de la forma 35 (`form35Txt`, retenciones por período y quincena) | Retenciones | Declaración de retenciones de IVA |
| Comprobantes de retención de IVA (emitidos y recibidos), firma `RETENCION_IVA` | Retenciones | IVA proveedor / retenciones |
| Lectura de declaraciones en el estado de cuenta (`tax_declaration_rules.dart`, agrupa filas por documento) | `core/tax_account` | Mostrar la declaración ya presentada y su pago |
| Firma con certificado del teléfono o clave (`SignSheet`) | Facturación | Firmar y presentar |

La app **no calcula impuestos por su cuenta**: muestra lo que el core calcula y pide firmar. Todo lo de abajo asume ese reparto.

## 2. Fases propuestas (de menor a mayor riesgo)

| Fase | Qué incluye | Core necesario (propuesta de contrato) | Se prueba en la demo | Riesgo |
| --- | --- | --- | --- | --- |
| **C1. IVA, forma 99030 (planilla)** | Pantalla «Declaración de IVA» del período: ventas y compras por alícuota, crédito fiscal, retenciones descontadas, excedentes, saldo a pagar. Solo lectura. | `GET` de la planilla del período con las casillas ya calculadas (hoy el resumen sale de `forma30` del libro). | Sí: la demo ya devuelve `forma30`; se ampliaría a casillas. | Bajo |
| **C2. IVA, presentar** | Firmar y presentar la 99030; ver el comprobante y el pago pendiente. Sustitutiva si el período ya cerró (`afterClosing`). | `POST` presentar (firma + llave de idempotencia), estado de la declaración, sustitutiva. Cierre del período (hoy el core no lo tiene). | Sí, con mock del core | Medio: cierre de período y sustitutivas |
| **C3. Retenciones de IVA e IVA proveedor** | Declarar las retenciones de la quincena (forma 35) y el IVA que me retuvieron como proveedor. | Presentar el TXT/el detalle de la forma 35; planilla del proveedor. | Parcial: TXT ya existe | Medio |
| **C4. IGTF, forma 99021** | Planilla del IGTF percibido en el mes (la app ya muestra el IGTF del Reporte X) y presentación. | Planilla y presentación; base y tasa por moneda (ver nota técnica §8.4). | Sí, con mock | Medio: depende de multimoneda |
| **C5. ISLR** | Retención de ISLR (nota técnica §8.3) y luego declaración definitiva y estimada, persona natural y jurídica. | Endpoint de retención ISLR; planillas de renta; UT del core. | Con mock | Alto: reglas por tipo de persona |
| **C6. Otros tributos** | DPP 99019, envite y azar 99022, enajenación 99033, tasas e impuestos 99016, JBIF. | Un contrato por forma; el core hoy no los expone a la app. | Con mock | Alto: muchas formas, poco uso en móvil |

Orden sugerido: **C1 → C2 → C3**, que se apoyan en lo que ya hay; C4 y C5 dependen de acuerdos de §8.3/§8.4; C6 al final y solo las formas que Tributos considere de uso móvil.

## 3. Para cada fase, antes de escribir código

1. Avisar qué archivos se tocan y qué se acuerda con Guillermo/Teo.
2. Rama propia desde `flujo-unico` (`declaracion-iva-planilla`, etc.) y parche en `parches-pedro/`.
3. Mock en `seniatapp-demo/servidor` si el core aún no lo tiene.
4. Al cerrar: pruebas, `analyze` limpio y verificación en el mockup del teléfono.

## 4. Decisión que necesito

¿Aprueba **C1** (planilla de IVA de solo lectura)? Es la que menos depende del core y la base de las demás.
