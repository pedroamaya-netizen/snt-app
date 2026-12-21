# Feature: account_statement

Estado de cuenta: el módulo **Consultas › Estado de cuenta** del portal web llevado a la app, con las
mismas vistas y los mismos datos. Reemplaza a «Mis pagos» desde el diseño del 21/11/2026
(`diseños/SeniatApp 2/src/app/v3/grupos/estado-cuenta.tsx`, DECISIONES §6). **Integrado contra
`tax-account-service`** en los dos perfiles; la cuenta la determina el token de la sesión.

## Que resuelve

Responde «¿qué movimientos tiene mi cuenta, qué debo y qué pagué que todavía no se aplicó?» sin
salir de la app, resuelto para el teléfono:

- **Transacciones** (persona y empresa): todos los movimientos del período, agrupados por mes con
  su total.
- **Compromisos** (persona y empresa): lo que hay por pagar, por vencimiento y con la urgencia en
  color. Desde el 2026-12-07, el detalle ofrece **Pagar por internet** (ver abajo).
- **No conciliados** (solo empresa, como el portal): pagos que el banco registró y que el SENIAT
  aún no asocia a una declaración.

Arriba de cada vista va un resumen (el monto a todo el ancho y cuántos son, con los vencidos en
rojo), el buscador y los chips de impuesto.

## Endpoints que consume

Vía `core/tax_account/` (`TaxAccountSource`), que comparte con la Cartelera. Contrato y rarezas en
[backend-api.md § 4](../backend-api.md).

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/api/estado-cuenta/transacciones` | `fechaDesde`, `fechaHasta` (ISO), `page`, `size=200` | página de `TransaccionCuentaDto` | Todas las filas. El backend rechaza más de un año (`DATE_RANGE_TOO_LONG`) y fechas futuras |
| `GET` | `/api/compromisos` | `page`, `size=200` | página de `CompromisoPagoDto` | Sin fechas: lo vivo (`origen=PENDIENTES`) |
| `GET` | `/api/estado-cuenta/no-conciliados` | `fechaDesde`, `fechaHasta`, `page`, `size=200` | página de `PartidaNoConciliadaDto` | Solo en la empresa. Exige las fechas aunque el diseño no filtre esta vista: va con los últimos 12 meses. Desde T6 trae `codigoBanco` y `nombreBanco` (los dos `null` si el pago no tiene banco) |
| `GET` | `/api/compromisos/pago-electronico` | `idCompromiso` | `{idCompromiso, forma, planilla, monto, fechaVencimiento, bancos: [{nombre, logo, url}]}` | T6. La planilla de un compromiso y los 8 bancos recaudadores. 404 `PAYMENT_COMMITMENT_SLIP_NOT_FOUND`. No exige `PAY_ONLINE`: no paga nada |
| `GET` | `/api/catalogos/impuestos` | — | lista de `{codigo, descripcion}` | La lista completa del portal (31), para el filtro de la empresa. Llega en mayúsculas: la app muestra los textos del diseño por código (`tax_catalog_labels.dart`) |

Ninguno lleva identificador. Los tres listados aceptan `codImpuesto`, pero la app filtra el impuesto
en el teléfono: así los chips de selección múltiple y la búsqueda no vuelven a consultar. El período
es lo único que pide de nuevo.

## Modelo de datos

- **DTO** (`core/tax_account/tax_account_dtos.dart`): `AccountTransactionDto`,
  `PaymentCommitmentDto`, `UnreconciledPaymentDto`, `TaxCatalogEntryDto`, y `ElectronicPaymentDto`
  con `CollectingBankDto` (a mano, por la lista).
- **Entities** (`domain/entities/account_entries.dart`): `AccountTransaction`, `PaymentCommitment`
  (con `commitmentId`), `UnreconciledPayment` (con `bank`), `TaxCatalogEntry`, y `PaymentSlip` con
  sus `CollectingBank`. Escritas a mano.
- **Filtros** (`domain/statement_filters.dart`, Dart puro): `StatementFilters` (chips, código del
  portal, período y fechas), con la ventana que se consulta, los avisos de las fechas y la cuenta
  de filtros activos; `matchesStatementQuery` busca sin mayúsculas ni acentos.
- **Mapeo** (`data/account_statement_repository_impl.dart`):
  - título armado por la app: `taxLabelFor` + período («IVA de marzo 2025», «ISLR estimada de
    diciembre 2025»). La `descripcionTransaccion` del backend es texto del cursor y no se usa;
  - tipo de documento con acentos («Declaracion» → «Declaración»);
  - grupo con `TaxGroup.of`, que suma **IGTF** (códigos 20, 21 y 20B);
  - transacciones de la más reciente a la más antigua y compromisos del vencimiento más cercano;
    lo que no trae fecha va al final;
  - el banco del pago sin conciliar, legible con `formatBankName` («BANCO NACIONAL DE CREDITO C.A.»
    → «Banco Nacional de Credito C.A.»): sin los acentos que el padrón no trae;
  - de la planilla solo quedan los bancos con nombre y página `https` con host: lo demás no se
    podría abrir.

## Estados

Cinco providers con codegen, sin reintento automático (`retry: _noAutoRetry`) y auto-dispose:
`accountTransactionsProvider(from:, to:)`, `paymentCommitmentsProvider`,
`unreconciledPaymentsProvider(from:, to:)`, `statementTaxCatalogProvider` y
`paymentSlipProvider(commitmentId)`, que pide la planilla al abrir la hoja y la descarta al cerrarla.
Todos menos el catálogo observan `activeProfileProvider`. Cada vista se carga al abrirla.

`canPayOnlineProvider` dice si quien mira paga: la persona, siempre; en una empresa, solo con
`PAY_ONLINE` de `/companies/me/session` (el 01, el 07 y la cuenta de la empresa). Falla cerrado:
mientras carga la sesión, o si falla, `false`.

| Estado | UI |
|---|---|
| cargando | segmento, buscador y chips, y el cargador de las tres S |
| datos | resumen + filas (Transacciones por mes) |
| vacío sin filtros | Transacciones: «Sin transacciones en este período». Compromisos: «Estás al día». No conciliados: «Todos tus pagos están conciliados» (texto del diseño) |
| vacío con filtros | «Prueba con otros filtros» con **Limpiar filtros** |
| error | «No pudimos cargar tu estado de cuenta», el mensaje del servidor y **Reintentar** |

Los filtros y la búsqueda son estado de la pantalla. La hoja «Filtrar estado de cuenta» los cambia en
vivo y **Ver N resultados** solo cierra; la cuenta la hace la misma pantalla.

## Rutas

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/estado-cuenta` | `AccountStatementScreen`, para la persona y la empresa | sí (default del guard) |
| `/estado-cuenta?vista=compromisos` | La misma, en Compromisos | sí |
| `/estado-cuenta?vista=no-conciliados` | La misma, en No conciliados (la persona cae en Transacciones) | sí |
| `/estado-cuenta/detalle` | `AccountEntryDetailScreen`, con el detalle en `extra` (sin él, vuelve) | sí |

Llegan: Inicio › Accesos rápidos (persona y empresa), Servicios › Mi RIF y pagos (persona y empresa),
**Pagadas** de la Cartelera, las tareas de empresa de Pagos, Retenciones y Declaraciones, las
notificaciones `PAYMENTS` y `COMPANY_PAYMENTS`, y el carrusel con `pagos` (el enlace viejo),
`estado-cuenta`, `estado-cuenta/compromisos` y `estado-cuenta/no-conciliados`. `/pagos` y
`/empresa/pagos` ya no existen.

## Decisiones de diseno

- **Todas las transacciones, como el portal.** «Mis pagos» filtraba los débitos conciliados con
  monto y mezclaba los no conciliados también en la persona. El diseño muestra las tres vistas por
  separado (2026-11-22).
- **Pagar por internet (T6, decisión de Ezequiel del 2026-12-07).** El 22/11 se dejó fuera hasta
  tener un enlace con la planilla (EDC-26). T6 trajo `pago-electronico`, pero la `url` de cada banco
  es su página de inicio, sin la planilla, y Ezequiel decidió hacerlo así:
  - El detalle de un compromiso con `idCompromiso` lleva **Pagar por internet** al pie, si quien
    mira paga (`canPayOnlineProvider`).
  - La hoja «Pagar por internet» pide la planilla y muestra Compromiso, Planilla y Monto (el de la
    planilla manda sobre el de la lista), el texto «Elige tu banco y paga en su banca en línea con el
    número de planilla. Al abrirlo, lo copiamos para que lo pegues.» y los bancos con el icono
    `landmark`, sin los logos (vienen del portal del SENIAT y el diseño no los usa).
  - Al elegir un banco, la app copia la planilla, cierra la hoja y abre la página con
    `ExternalLinkService`: «Te llevamos a {banco}». Si no se abre: «No pudimos abrir la página de
    {banco}», y la planilla ya quedó copiada.
  - Un fallo al pedir la planilla se queda en la hoja con **Reintentar**; sin bancos lo dice.
  - Textos del diseño según el permiso: «Págalos por internet: abre uno y toca «Pagar por
    internet»…» en Compromisos y «Toca «Pagar por internet», elige tu banco…» en el detalle; sin
    permiso, «Los paga por internet el representante legal…». `pago-electronico` no exige
    `PAY_ONLINE`: ocultar el botón es solo un filtro de la app.
  - Nunca se manda a la gente a la taquilla.
- **Sin Descargar ni Compartir** (DECISIONES §7): el documento es la planilla del portal y el backend
  no la entrega en PDF (EDC-24). La app no arma uno propio.
- **No conciliados con banco** (T6, desde el 2026-12-07): la fila dice «Pagado el {fecha}, {banco}»,
  como el diseño, y el detalle suma «Banco» y muestra el número de documento como «Referencia», que
  es lo que backend dice que es. Sin banco, la fila dice solo la fecha.
- **Sin fecha de operación**: el ejemplo publicado la trae `null`. Esas transacciones van juntas al
  final, en «Sin fecha de operación», y su fila dice solo el tipo.
- **Período**: 3, 6 o 12 meses (de entrada) o fechas de hasta un año, con los tres avisos del portal.
  Con un aviso, la consulta vuelve a 12 meses en vez de pedir algo que el backend rechaza.

## Fuera de alcance

- Un enlace al banco con la planilla ya cargada (EDC-26): backend da la página de inicio.
- Los logos de los bancos (EDC-28): llegan, pero el diseño pinta un icono.
- El PDF de la planilla (EDC-24).
- El aviso del carrusel que abre No conciliados: la app ya sabe abrirlo; falta que backend lo emita
  (EDC-07).

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/account_statement/data/account_statement_repository_impl_test.dart` | Todas las filas, títulos, columnas y acentos, orden, IGTF, la fecha de pago, el banco, el `commitmentId`, la planilla con solo los bancos `https` y la lista del portal |
| `test/features/account_statement/domain/statement_filters_test.dart` | Ventanas, los tres avisos, chips, código del portal, limpiar y la búsqueda sin acentos |
| `test/features/account_statement/presentation/account_statement_providers_test.dart` | Los providers con el repositorio mockeado y sin reintento automático; la planilla y `canPayOnline` (persona, empresa con y sin `PAY_ONLINE`, sesión que falla) |
| `test/features/account_statement/presentation/account_statement_screen_test.dart` | Vistas por perfil, resumen, meses, chips, búsqueda, hoja de filtros, compromisos con urgencia y sus textos según el permiso, el pago en el detalle (con y sin id o permiso), no conciliados con banco y referencia, detalles, vacíos, error y tamaños |
| `test/features/account_statement/presentation/pay_online_sheet_test.dart` | Sin pago no hay botón; la hoja pide la planilla y lista los bancos; elegir uno copia la planilla, abre la página y avisa; no poder abrirla; fallo con Reintentar; sin bancos |
| `test/core/tax_account/tax_account_source_test.dart`, `tax_account_format_test.dart` | `pago-electronico` por `idCompromiso`, bancos que no son objeto, fallo del servicio y el ejemplo del fake; `formatBankName` |
