# Feature: portfolio

La Cartelera: las obligaciones tributarias del perfil activo y la Cartelera Fiscal con sus
requerimientos obligatorios. Maquetada a partir de `App SENIAT PN y PJ v3`
(`CarteleraScreen`, `MiCarteleraFiscal`, `CarteleraReqDetalle` y `ObligacionDetalle`) y rediseñada
en la fase 6A con el prototipo v3.
**La Cartelera del contribuyente que inició sesión es real** desde el 2026-11-15:
`GET /api/obligaciones/cartelera`, tanto para una persona como para una empresa (también la que
entró con `signin-switch`). Una empresa vinculada a una persona sin cambiar de identidad y Mi
Cartelera Fiscal en los dos perfiles siguen saliendo de `PortfolioDemoSource`.

## Qué resuelve

Responde dos preguntas distintas. La primera es *qué tengo que pagar y qué pagué*: la pestaña
Cartelera, con **Por pagar** (lo que vence en los próximos 30 días o venció en los últimos 30) y
**Pagadas** (lo pagado en los últimos 30). La segunda es *cómo estoy ante un tercero*: Mi Cartelera
Fiscal, el expediente que un banco o un cliente puede pedir, con su porcentaje de cumplimiento y sus
soportes. Desde el diseño del 12/11 la pestaña ya no la enlaza; se llega desde el asesor tributario, que está oculto desde el 2026-11-17: mientras siga así, ningún menú la abre.

Un mismo usuario ve dos carteleras completamente distintas según opere como persona natural o en
nombre de una empresa, y esa separación es el requisito central de la v10.

También resuelve el **Calendario** (pestaña de la rama 4), que es la misma pantalla para persona
natural y empresa: cuadrícula mensual, compromisos del día y próximos compromisos. Desde el
2026-11-06 lee **su propia fuente**, `GET /api/obligaciones/calendario`: lo que vence hasta dentro
de 12 meses y, desde el 2026-11-26, lo pasado de IVA e ISLR de los últimos 12 meses (con `desde`). La Cartelera y el Calendario nombran igual cada obligación: las dos usan
`core/tax_account/obligation_naming.dart`. Ver «El Calendario lee el calendario oficial».

## Endpoints que consume

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/api/obligaciones/cartelera` | — | `{rif, cubiertoHasta, porPagar[], pagadas[]}` (`porPagar` se llamó `declaradas` hasta `22f506cc`; la app lee las dos) | **Cartelera**, perfil propio, personal o empresa. Sin parámetros: el contribuyente es el `sub` del token. `no-store`; hasta 10 por lista, ya ordenadas. Guía de backend en `../docs/cartelera-del-contribuyente.md` y resumen en [backend-api.md § 4](../backend-api.md). **404 en dev el 2026-11-15**: sin desplegar |
| `GET` | `/api/obligaciones/calendario` | `desde` (`yyyy-MM-dd`) | `{cubiertoHasta, obligaciones[]}`, cada una con `vencida` | **Calendario**, perfil propio. El contribuyente es el `sub` del token. `desde` = día 1 del mes de hace 12 meses (el backend acepta hasta 24). Contrato en [backend-api.md § 4](../backend-api.md) y `../docs/2026-11-25-carrusel-y-calendario.md` |

Vía `core/tax_account/` (`TaxAccountSource`), compartido con el Estado de cuenta; con `USE_FAKE_AUTH` la fuente
devuelve los ejemplos publicados por backend. Contrato y rarezas en
[backend-api.md § 4](../backend-api.md), sección `tax-account-service`.

**Una empresa que inició sesión consulta el mismo servicio que una persona natural.** El token
determina el contribuyente y el mapeo y el manejo de errores son los mismos. Una empresa vinculada
sin `signin-switch` no lo consulta: la app solo conoce su RIF y con el token de la persona el
backend devolvería la cartelera personal. Esa variante es un error, no la demo (2026-11-23), hasta
que backend la resuelva (§ 5 de backend-api.md). La regla es `isSessionAccount` (`core/profile/profile_context.dart`), la
misma del Inicio y de Mis declaraciones.

**Mi Cartelera Fiscal** (requerimientos, soportes y certificado) no tiene endpoint: desde el
2026-11-23 sus rutas (`/home/cartelera/requerimientos`, `/cartelera/requisito/:id` y
`/cartelera/certificado`) **solo existen con `USE_FAKE_AUTH`**, y el repositorio real la devuelve sin
requerimientos. No tenía entrada desde el diseño del 12/11.

## Modelo de datos

- **DTO**: `TaxBillboardDto`, `BillboardDueDto` y `BillboardPaidDto`
  (`core/tax_account/billboard_dtos.dart`), con los nombres del backend y escritos a mano porque
  llevan listas.
- **Entities** (`domain/entities/`):
  - `TaxBillboard` (`due`, `paid`, `coveredUntil`, `coveredUntilLabel`) y `PaidObligation`, a mano.
    `TaxBillboard.isIncompleteFrom(hoy)` dice si el calendario oficial no cubre los 30 días de la
    ventana; `PaidObligation.summary` arma «Pagado el …, Bs. …» o «Declarada y pagada el …».
  - `TaxObligation` — freezed. Enums `ObligationKind`, `ObligationPriority`, `ObligationStatus`
    (`overdue`, «Vencida», desde el 2026-11-15). `deadline` y `daysLeft` son opcionales;
    `situation` y `document` los usa la demo.
  - `TaxPortfolio`, `PortfolioRequirement`, `RequirementDocument`, `RequirementDetail` —
    **escritas a mano** con `@immutable`, porque llevan colecciones y `freezed` 3.2.5 genera para
    ellas código que no compila. Ver la sección 7 de CLAUDE.md.
  - `RequirementStatus`, con `isUpToDate` derivado.
  - `CalendarDay`: un día sin hora ni zona horaria, con constructor `const`. Está escrita a mano
    porque es trivial y porque las listas demo son `static const`, cosa que `DateTime` no permite.
  - `TaxObligation.dueDate` (`CalendarDay?`): la fecha límite para ubicar la obligación en el
    calendario. Convive con `deadline` (texto) para no tocar la Cartelera. En los compromisos
    reales hoy es `null`, porque `fechaVencimiento` llega `null`.
- **`ObligationCalendar`** (`domain/obligation_calendar.dart`) es Dart puro y da:
  - los compromisos de un día y cuántos son;
  - el primer día con compromisos de un mes;
  - los próximos desde hoy, en orden estable;
  - los que no tienen fecha.
- **Campos derivados**, calculados en la entity y nunca en la UI:
  `TaxObligation.deadlineLabel` / `.deadlineText` / `.dueLine` / `.isImminent` (`null` o `false`
  sin fecha; `dueLine` dice «Venció el …, hace N días» o «ayer»); `PortfolioRequirement.isTaxId`;
  `TaxPortfolio.compliance`, `.fulfilled`, `.applicable`, `.notApplicable`, `.documentsUpToDate`,
  `.documentsTotal`.
- **Mapeo** de la cartelera (`data/billboard_mapper.dart`):
  - título «{impuesto} — Período {mes} {año}» con `obligationDisplayTitle`, el mismo del Calendario
    (`nombre` no se muestra: llega en mayúsculas y con el código); el 35 es «Retenciones de IVA»;
  - id: el `id` opaco del servicio (`OBLIGACION-28-202611-2`, desde `5e925fdb`); sin él,
    `cartelera-{impuesto}-{periodo}-{porcion}-{fechaVencimiento}`;
  - `VENCIDA` → `ObligationStatus.overdue` y prioridad alta para el color; `PROXIMA` toma `ALTA`,
    `MEDIA` o `BAJA`;
  - `montoEstimado` es lo que falta de una declaración ya presentada: `isAmountEstimate: false`;
  - un `DECLARACION` nunca lleva monto, aunque llegara uno;
  - se conserva el orden del backend y se descarta un elemento sin fecha legible;
  - `billboardFailure` deja el texto del servicio y solo completa el 403 del gateway, el 504 y el
    texto de un 5xx (ver Decisiones).
- `PortfolioDemoSource` sigue construyendo las entities de la demo. Es el único archivo de la
  feature con datos inventados.

### Por qué `RequirementDetail` es un par y no un `Map`

La demo guarda los detalles en un objeto con claves camelCase y las des-camelCasea en la vista para
mostrarlas, lo que produce rótulos como "estado pago". Con un par explícito, el rótulo se escribe una
vez y bien, en el demo source.

## Estados

Dos `AsyncNotifier`, los dos observando `activeProfileProvider`:

| Provider | Qué trae | Quién lo usa |
|---|---|---|
| `billboardProvider` | `TaxBillboard` | `PortfolioScreen`, `ObligationDetailScreen` |
| `taxPortfolioProvider` | `TaxPortfolio` | `TaxPortfolioScreen`, `RequirementDetailScreen` |

| Estado | UI |
|---|---|
| cargando | spinner centrado, con el encabezado ya visible |
| datos | Por pagar y Pagadas, cada una con su vacío; el aviso de cobertura si hace falta |
| error | mensaje; «Reintentar» (`ref.invalidate`) solo ante red, servidor o formato. Sin permiso, sin registro o con datos faltantes no se ofrece: la respuesta sería la misma |

Detalles que no son obvios:

- **Son dos providers y no uno.** Abrir la Cartelera no debe cargar los requerimientos y sus
  soportes: son dos pantallas y quien mira la lista no siempre entra a la otra. Hay un test que lo
  verifica con `verifyNever`.
- **El reintento automático de Riverpod está desactivado** (`_noAutoRetry`), por la misma razón que
  en `HomeNotifier`.
- **Las pantallas de detalle resuelven su elemento por id desde el provider**, en vez de recibirlo
  por parámetro. Así funcionan igual cuando se llega por un enlace directo: el provider carga la
  lista y la búsqueda encuentra el elemento. Si no está, muestran un mensaje, no una pantalla en
  blanco.

## Rutas

| Ruta | Pantalla | Dónde vive |
|---|---|---|
| `/home/cartelera` | `PortfolioScreen` | rama 1 del shell, con barra inferior |
| `/home/cartelera/requerimientos` | `TaxPortfolioScreen` | **hija** de la rama 1: conserva la barra |
| `/cartelera/requisito/:id` | `RequirementDetailScreen` | empujada sobre el navigator raíz |
| `/obligacion/:id` | `ObligationDetailScreen` | ídem |
| `/home/calendario` | `CalendarScreen` | rama 4 del shell, la misma en los dos perfiles |

**Mi Cartelera Fiscal cuelga de la pestaña y se abre con `go`, no con `push`.** Las dos mitades son
necesarias y cada una arregla un síntoma distinto:

- Colgarla de la rama es lo que hace que la barra inferior siga dibujándose. Antes vivía en la raíz
  y la barra desaparecía entera: estando ahí no había forma de saber en qué pestaña estabas ni de
  cambiar a otra.
- Abrirla con `go` es lo que hace que la barra marque **Cartelera**. `push` sobre una ruta del shell
  la dibuja con la barra puesta pero deja activa la pestaña anterior, así que entrando desde el menú
  de la empresa o desde un aviso se veía "Mi Cartelera Fiscal" con *Más* o *Inicio* marcado abajo.
  La regla vive en `_openRoute` de `app_router.dart`, que la aplica a todo lo que cuelgue de
  `/home`. Hay un test.

Los dos detalles siguen en la raíz, sin barra, como el resto de las pantallas de detalle de la app.

Las URL con parámetro se arman **siempre** con `PortfolioRoutes.requirementPath` y
`PortfolioRoutes.obligationPath`, que terminan en un `assert`. Interpolar el patrón a mano deja un
`:id` literal que go_router matchea igual, sin error visible.

## Decisiones de diseño

### Cartelera con `/api/obligaciones/cartelera` (2026-11-15)

Reemplaza a `/api/compromisos` en la pestaña y sigue el diseño del 12/11 (`grupos/servicios.tsx`,
`Cartelera`). Decisiones de Ezequiel del 2026-11-15:

- **Las mismas dos secciones para persona y empresa.** El diseño de la persona (RIF, último IVA y
  último ISLR) no tiene endpoint: este mira 30 días y no trae el RIF.
- **«Por pagar» y no «Declaradas».** El servicio llama `declaradas` a obligaciones sin pagar, incluso
  sin declarar; el título del diseño diría «presentada» de algo vencido. Etiquetas: «Vencida» en
  rojo, «Próxima» (`ALTA`) en azul y «Pendiente» (`MEDIA` y `BAJA`) en ámbar, como el Calendario.
- **Errores con el texto del servicio, en «usted».** Primero se decidió reescribirlos en «tú»; ese
  mismo día, cuando backend confirmó que sus mensajes siguen en «usted» y pidió mostrarlos tal cual,
  Ezequiel eligió mostrarlos. Solo se completa lo que el servicio no dice (403 del gateway sin
  cuerpo propio, 504, texto de un 5xx). El 422 ya nombra los datos que faltan.
- **`code` en los errores** (`Failure.code`, desde el 2026-11-15): `BOARD_NOT_AUTHORIZED`,
  `TAXPAYER_NOT_IN_REGISTRY`, `BOARD_REGISTRY_INCOMPLETE` (con `faltantes`), `DATABASE_ERROR`,
  `INTERNAL_ERROR`. La pantalla decide «Reintentar» por el tipo de fallo, que ya coincide.
- **Sin «Mi cartelera» en la pestaña.** El diseño del 12/11 quitó el resumen y el botón; la pantalla
  sigue y se llega desde el asesor tributario.
- Una fila de **Pagadas** abre el Estado de cuenta en Transacciones (como el diseño); una de **Por pagar**, el detalle de la
  obligación. El acceso al **Calendario** va al final y no depende de que la cartelera cargue.
- **Aviso de cobertura**: si `cubiertoHasta` es `null` o no llega a los 30 días de la ventana, un
  aviso azul dice que puede faltar algo, como pide la guía.
- El **detalle** de una vencida no muestra prioridad (el servicio no le da) ni recordatorio.
- El **fake** (`USE_FAKE_AUTH`) devuelve el ejemplo de la guía con dos cambios: suma el `PAGO` del
  IVA que la guía menciona y pasa la `DECLARACION` al impuesto 35, porque un `PAGO` oculta la
  `DECLARACION` del mismo impuesto y período.
- **Quedó fuera:** volver a pedir al regresar a la pestaña (la rama del shell queda montada; se
  pide al abrir la app o al reintentar), el detalle de un pago (solo los pagados tienen id y no se
  expone) y paginar (el servicio trae 10 por lista).

### Rediseño v3 (fase 6A, 2026-11-04)

Las cinco pantallas siguen al prototipo v3 (`grupos/servicios.tsx`): la Cartelera y el Calendario
sobre `AppTabScaffold`, Mi cartelera, el requerimiento y la obligación sobre `InternalScaffold`. Las
rutas no cambiaron. Lo que se decidió (Ezequiel aprobó el plan el 2026-11-04):

Lo de la Cartelera de esta sección —encabezado con pendientes, resumen, categorías y tarjeta— quedó
reemplazado el 2026-11-15 (sección anterior). Se conserva como historia.

- **Encabezado de la Cartelera:** «Cartelera fiscal» con el mes actual y la cantidad real de
  pendientes («Noviembre 2026, 3 pendientes»), en vez del «Julio 2025» fijo del prototipo. En el
  perfil de empresa, una línea más con la razón social y el RIF, que salen de Mi cartelera
  (`ownerName`, `ownerTaxId`). El Calendario muestra esa línea en los dos perfiles, como el prototipo.
- **El resumen cuenta documentos, no requerimientos:** los soportes al día sobre el total, el
  porcentaje y el primer aviso de lo que falta. En la demo da «4 de 5» y «8 de 10», como el prototipo
  y el Inicio (lo fija `portfolio_demo_source_test`). Mi cartelera sigue midiendo requerimientos: un
  requerimiento se cumple entero, así que la empresa tiene 8 de 10 soportes y 2 de 4 requerimientos.
  Si Mi cartelera no carga, el resumen no aparece y la pestaña sigue.
- **Categorías del prototipo en los dos perfiles** (`ObligationCategory`): Todas, Declaraciones, RIF,
  Documentos, Retenciones e Incentivos, en un `CatalogSelectField`. Un compromiso de IVA, ISLR u otro
  impuesto sale de una declaración y va en Declaraciones; una retención, en Retenciones. Reemplaza a
  `ObligationKind.filtersFor`, que cambiaba los chips según lo que se miraba.
- **Tarjeta de obligación:** pieza y etiqueta de prioridad (alta en rojo, media en ámbar, baja en
  azul), «Vence el 30/09/2026, en 12 días» («mañana», «hoy», «Venció el…»), el beneficio en verde y
  el monto al pie. Sin fecha (los compromisos reales), la segunda línea es la situación del SENIAT.
- **Las filas de ejemplo de «Declaraciones»** del prototipo («ISLR personal 2026», «Actividad
  económica») no se muestran: quedarían al lado de las obligaciones reales como si lo fueran.
- **Mi cartelera:** tarjeta de cumplimiento con leyenda, «N requerimientos obligatorios» con
  «Exportar» y «Compartir» debajo, tarjetas por grupo con «Disponible» y «Vigente», y la tarjeta del
  certificado. **El RIF no vence:** el requerimiento del grupo 1 dice «Disponible» donde los demás
  dicen «Vigente», y no lleva la pieza «Vigente».
- **«Generar certificado QR»** solo con el 100 %. Abre `ComplianceCertificateScreen`, con el QR, las
  fechas (hoy y tres meses) y el PDF. La cartelera de demostración nunca llega al 100 %, así que hoy no
  se abre desde la app, igual que en el prototipo. Un enlace directo sin el 100 % no lo muestra.
- **Detalle de la obligación:** antetítulo con el tipo, descripción, «Detalles», el beneficio en una
  alerta verde. **«Resolver ahora» no aparece en una declaración ni en un
  compromiso de pago**: declarar y pagar no se portan (Ezequiel, 2026-11-04). **Desde el 2026-11-10
  no aparece en ninguna**: abría el wallet fiscal, que era de demostración y se quitó.
- **Calendario:** desde el 2026-11-23 abre en el mes y el día del primer compromiso no vencido
  (`ObligationCalendar.firstPendingDay`; los pagados no cuentan) y, sin ninguno, en hoy. Es el
  diseño del 21/11 (INI-20, decisión de Ezequiel del 2026-11-22) y reemplaza el «abrir en hoy» del
  2026-11-19. Debajo de «Compromisos del día» va siempre «Próximos compromisos», sin los del día
  elegido, así nada aparece dos veces (INI-21). Las etiquetas cambiaron el 2026-11-06 (ver «El Calendario lee el calendario
  oficial»). La selección automática sigue al día al volver a la app; una elegida a mano no. Se
  quitó la nota de demostración (decisión 11 del plan) y con ella `ObligationCalendar.isDemo`.
- **Descargar y compartir** son las acciones del kit (`DownloadLink`, `DownloadButton`, `ShareLink`,
  `ShareButton`): el PDF de una página del prototipo por la hoja del sistema, y el texto por la misma
  hoja. **Sin recordatorio desde el 2026-11-21**: `ReminderCard` decía «Te avisaremos 3 días antes» y
  nunca avisaba (solo se guardaba en memoria). El componente se borró el 2026-11-23 (simulado); está
  en el historial de git para cuando haya servicio (B-32 de `docs/diseno-21-11-analisis.md`).
- **Con sesión y sin identidad no hay demo en Mi cartelera:** si `/api/auth/me` no llegó o falló, el
  repositorio devuelve el error de identidad y no la titular de ejemplo. La Cartelera y el Calendario
  siguen, sin resumen y sin la línea del nombre.
- **La demo pasó al trato de usted** (y en el diseño del 12/11, al tuteo, como toda la app), y la
  obligación personal que decía que el RIF vence ahora es
  «Actualización de datos del RIF» (id `actualizacion-rif`).

### El Calendario lee el calendario oficial (2026-11-06)

Backend publicó `GET /api/obligaciones/calendario` y el Calendario pasó a leerlo
(`obligationScheduleProvider`, `PortfolioRepository.schedule`). Decisiones de Ezequiel:

- **Solo el Calendario y el aviso del Inicio** lo usan. La Cartelera sigue con las deudas de
  `/api/compromisos`: son dos preguntas distintas, qué debo y qué me toca.
- **Etiquetas:** «Pagado» (verde) si `pagado`; «Vencido» (rojo) si `vencida`; «Próximo» (azul) con
  prioridad `ALTA`, que es vencer en 7 días o menos; «Pendiente» (ámbar) con `MEDIA` o `BAJA`. En ese
  orden: una vencida llega con `ALTA` y sin la regla saldría «Próximo». `vencida` la decide el backend,
  no el reloj del teléfono.
- **Lo pasado (2026-11-26).** `PortfolioRepositoryImpl.schedule` pide con `desde` el día 1 del mes de
  hace 12 meses (`calendarLookbackMonths`); 12 y no 24 por si el reloj del teléfono atrasa, que con 24
  justos daría `CALENDAR_FROM_OUT_OF_RANGE`. Lo pasado solo trae IVA e ISLR (30, 28 y 29), pagados o
  vencidos: los meses anteriores se ven incompletos a propósito (decisión de Ezequiel, 2026-11-26).
  `ObligationSchedule.coveredFrom` guarda ese día y la flecha «Mes anterior» se apaga en su mes. El
  Calendario sigue abriendo en el primer pendiente desde hoy y «Próximos compromisos» empieza hoy, así
  que las vencidas solo se ven al ir a su día. Antes no había «Vencido»: el calendario empezaba hoy.
- **Las filas no se tocan**: el calendario no tiene un detalle propio. Llevan «Vence el…» y el monto
  cuando el backend lo informa (solo IVA e ISLR estimada).
- **Al final, hasta dónde llega el calendario oficial** (`cubiertoHasta`). Más allá de esa fecha que no
  haya obligaciones no significa que no las haya.
- El título y la etiqueta salen de `core/tax_account/obligation_calendar_rules.dart`, que comparte el
  aviso del Inicio («IVA de octubre 2026 vence el 16/11/2026»).
- Una **empresa vinculada** sigue en la demo, por la misma razón que sus obligaciones: con el token de la
  persona el backend devolvería el calendario personal.
- **Se vuelve a pedir (2026-12-07).** QA declaró con monto a pagar y la declaración no aparecía: la
  pestaña vive en el `IndexedStack` del shell, su provider nunca se descartaba y el calendario se
  quedaba con la primera carga hasta cerrar la app. Ahora `CalendarScreen` lo invalida en tres
  casos: al **tirar hacia abajo** (`AppTabScaffold.onRefresh`, con `AlwaysScrollableScrollPhysics`
  para que se pueda tirar con poco contenido), al **volver a la pestaña** y al **volver la app a
  primer plano** con la pestaña a la vista. Si está a la vista lo dice el `TickerMode` que go_router
  apaga en las ramas ocultas, así que también cuenta llegar por un enlace y no solo por la barra.
  - Al volver la app se usa `AppLifecycleListener.onShow` y no `onResume`: Face ID, el centro de
    control o un permiso pasan por `inactive` sin ocultar la app.
  - En otra pestaña, volver la app no invalida: Riverpod 3 pausa la suscripción de un widget con el
    `TickerMode` apagado y guardaría la invalidación para cuando se vea, y entrar a la pestaña ya
    recarga. Las dos juntas eran dos pedidos seguidos (hay un test que lo cuida).
  - Mientras recarga se sigue viendo lo anterior (`invalidate` deja `AsyncData` con `isLoading`). Si
    la recarga falla, sale el error con «Reintentar», igual que en la primera carga.
  - Que una declaración traiga monto depende del backend: el calendario solo lo agrega a IVA e ISLR
    estimada (28, 29 y 30, `ConciliacionCompromisos.ENRIQUECIBLES`). Otro impuesto aparece sin monto.

**El Calendario vive en `portfolio` y no en una feature propia.** Nació como otra vista de las mismas
obligaciones y sigue compartiendo el repositorio y la decisión real/demo. Una feature aparte tendría
tres salidas, todas malas:
- importar `portfolio`, que la regla 6 prohíbe;
- mover el repositorio a `core/`;
- duplicar el mapeo y la decisión real/demo.

Desde el 2026-11-06 tiene su notifier (`ObligationScheduleNotifier`), porque su fuente ya no es la de
la Cartelera. Una sección vacía («No tiene compromisos para esta fecha.») es una tarjeta con la pieza
verde, como en el prototipo.

**Los compromisos sin fecha cerraban «Próximos compromisos»** mientras el Calendario leía
`/api/compromisos`, que no trae fechas. El calendario oficial siempre las trae: una obligación sin
fecha legible se descarta en el mapeo, y la sección de sin fecha queda vacía.

**Solo la cuadrícula limita la escala de texto (1,3).** A 320px una celda mide unos 33px útiles, y
al 160% no entran el número, "Hoy" y el punto. El resto de la pantalla escala sin límite.

**La cuadrícula reemplazó a la agenda de empresa.** Antes, la pestaña mostraba una agenda (lista)
para la empresa y un placeholder para la persona. El diseño del 2026-10-06 pide la cuadrícula
mensual en los dos perfiles, con un punto por día y el detalle debajo.

**La cuenta de una empresa usa la plantilla de empresa a su nombre.** Una empresa que entra con su
propia cuenta opera con su RIF real, que la demo no conoce. `PortfolioRepositoryImpl` recibe la identidad de sesión:
para el perfil propio —el personal, o la empresa con el RIF de la sesión— pide la plantilla de la
demo y le pone el titular y el RIF reales (`ownerName`, `ownerTaxId`). Otro RIF, o sin identidad, es la demo de siempre. Sin esto, la pestaña respondía "No
encontramos esa empresa entre tus perfiles".


**La separación de espacios ocurre en `data`, no en la UI.** `PortfolioRepository` recibe el
`ActiveProfile` y devuelve el conjunto de ese perfil. Si la firma tomara un `String` suelto, nada
impediría que una pantalla personal pidiera la cartelera de una empresa y la mostrara con rótulos
personales; y filtrar en la vista dejaría el dato del otro perfil cargado en memoria, a un `if` de
distancia de aparecer donde no debe.

**Los compromisos de pago reemplazaron la lista de demo del contribuyente de la sesión** hasta el
2026-11-15, cuando la Cartelera pasó a `/api/obligaciones/cartelera`. Se conserva como historia.
Adaptaciones al diseño de entonces, porque el backend no mandaba lo que la tarjeta pedía:

| Diseño | Compromiso |
|---|---|
| "Vence: 22/07/2025 · ¡Mañana!" | La situación del SENIAT. `fechaVencimiento` llega `null` |
| Pastilla ALTA / MEDIA / BAJA | **ALTA si la situación dice "vencid", MEDIA si no.** ⚠️ Lee texto libre: no hay código de situación. Pedido a backend |
| Beneficio | No se muestra: no existe |
| "Monto estimado" | "Monto": es la deuda registrada, no un estimado |
| Categoría del compromiso | Declaraciones (IVA, ISLR, otros) o Retenciones, según la tabla `TaxGroup` que comparte con el Estado de cuenta (IGTF cae en «otros») |
| Orden por urgencia | Por período, del más antiguo al más reciente |

**El detalle de un compromiso no ofrece acciones.** Resolverlo es pagar (planilla, código de barras
bancario), que no existe en el backend; sin vencimiento no hay a qué atar un recordatorio. Suma las
filas Documento y Situación.

**"Retención" pasó a "Retenciones"**, que es como lo rotulan los dos diseños (Cartelera y Mis
Pagos). Cambia también en la demo de empresa.

**Los números de la empresa de demo siguen amarrados a los de `HomeDemoSource`.** La empresa
vinculada ficticia tiene 8 de 10 soportes al día, la licencia municipal vence el 10/08/2026 y hay
tres obligaciones pendientes. La persona natural tiene 3 de 3 soportes y una cédula por actualizar.

**Las obligaciones personales de la demo ya no se muestran en la app** —el perfil personal usa la
cartelera real—, pero `DemoPortfolioRepository` las sigue sirviendo y los tests de pantalla las usan.
Lo que sigue describe esa demo.

**⚠️ Las obligaciones personales de la demo son las cinco del comp de maquetado, y rompen la regla de
separación de espacios.** Incluyen un IVA, una retención y un acta de asamblea, que le corresponden
a la empresa vinculada y no a un RIF personal sin actividad económica. Están así porque el comp las
pide para poder maquetar la lista completa —los tres colores de borde, con y sin monto, con y sin
beneficio— sin cambiar de perfil. Consecuencias que hay que revertir antes de conectar el backend:

| Qué | Estado |
|---|---|
| `PortfolioDemoSource.personalObligations` | 5 items con fechas de **2025**; el resto de la demo vive en 2026 |
| El Inicio y la Cartelera personal | Ya **no** cuentan lo mismo: el panel sigue anunciando el ISLR de 2026 |
| Test `el perfil personal no recibe obligaciones de la empresa` | La comprobación por `kind` quedó suspendida; solo verifica que no se cuelen los **ids** de la empresa |

**El cumplimiento cuenta requerimientos; el contador de documentos cuenta soportes.** Son dos
métricas distintas y por eso se rotulan distinto: la empresa está al 50% de cumplimiento (dos de
cuatro grupos aplicables vigentes) y a la vez tiene 8 de 10 documentos al día. Un documento que vence
pronto sigue contando como al día — es lo que permite pintar el aviso ámbar sin bajar el contador.

**`profileContextLabel` sale del `ActiveProfile` y no carga nada.** Lo que se puede decir sin
consultar al backend es la etiqueta del espacio y, en empresa, el RIF. El nombre del titular llega
con los datos de cada pantalla. Cuando el indicador de contexto se generalice a pantallas que no
cargan al titular, la forma correcta es una abstracción `ProfileDirectory` declarada en `core` e
inyectada desde `bootstrap.dart`, igual que se hace con `SessionRevoker`.

## Lo que se completó sobre la demo

| Dónde | Qué cambió |
|---|---|
| Subtítulo de la Cartelera | El prototipo dice «Julio 2025». Va el mes actual y la cantidad real de pendientes |
| Resumen de la Cartelera | Cifras fijas en el prototipo; acá salen de Mi cartelera |
| Cartelera personal | La demo muestra actas, licencias y RIF de empresa en el espacio personal. La v10 lo prohíbe, así que el conjunto personal se rehízo |
| Descargar, Exportar y Compartir | El PDF de una página del prototipo y el texto, por la hoja del sistema |
| Certificado QR | Solo con el 100 %. Simulado: el número es fijo y nadie verifica el enlace |
| Recordatorio | Oculto desde el 2026-11-21: no avisaba |

## Fuera de alcance

- **Emitir el certificado de verdad**: la pantalla es simulada.
- **Avisar de verdad un recordatorio**: no hay servicio de recordatorios en el backend.
- **Declarar y pagar** desde la obligación: no se portan (Ezequiel, 2026-11-04).
- **Refresco automático**: la lista se pide al montar. No hay polling ni pull-to-refresh.
- **Cartelera de una empresa vinculada sin `signin-switch`**: sigue en demo (ver Endpoints).
- **Pagar una obligación**, su planilla y el código de barras: no están en `tax-account-service`.
- **Mover las fechas de las obligaciones demo.** Las personales son de 2025 y las de empresa de
  agosto de 2026. En modo demo, el Calendario abre en hoy si no hay compromisos por venir, y a ellas
  se llega navegando hacia atrás. Moverlas desalinearía los `daysLeft` fijos de la Cartelera.
- **Los compromisos de pago** (`/api/compromisos`): la fuente sigue en `core/tax_account/` pero la
  Cartelera ya no la usa.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/portfolio/data/portfolio_repository_impl_test.dart` | Que la persona y la empresa autenticada reciban su cartelera real, que los errores lleguen como `Error` (el 422 con el texto del servicio» con su lista), que una empresa vinculada siga en demo **sin consultar** la cuenta, el aislamiento entre perfiles, el RIF ajeno y los campos derivados, incluido «Venció el …, hace N días» |
| `test/features/portfolio/data/billboard_mapper_test.dart` | El ejemplo de la guía: cobertura, orden, vencida y próxima, prioridades, porción, descartes sin fecha, el monto del `PAGO` y nunca el de la `DECLARACION`, `isIncompleteFrom` y los textos de cada error |
| `test/core/tax_account/tax_account_source_test.dart` | También la cartelera: lectura, listas vacías, fallo y formato inválido |
| `test/core/tax_account/payment_commitment_rules_test.dart` | Las reglas compartidas con el Inicio: id y sus respaldos, título, vencido sin distinguir mayúsculas ni género, orden con empates y períodos ilegibles, y que el índice de respaldo sea la posición original |
| `test/features/portfolio/presentation/portfolio_notifier_test.dart` | Repositorio mockeado: los dos perfiles, el cambio entre ellos, el error, que el logout devuelva la lista al perfil personal, y que los dos providers sean independientes |
| `test/features/portfolio/presentation/portfolio_screens_test.dart` | Cartelera: encabezado, Por pagar (orden, estado, plazo y monto), Pagadas (monto y declaración), vacíos, aviso de cobertura, empresa de la sesión y vinculada, «Reintentar» solo cuando sirve, callbacks. Mi cartelera: leyenda, «Disponible» del RIF, aviso, certificado bajo y al 100 %, Exportar y Compartir. Requerimiento: detalles, documentos, PDF, «no aplica». Obligación: filas, beneficio, sin «Resolver ahora» ni recordatorio; la vencida real sin prioridad. 320px al 160% y la barra de navegación |

| `test/features/portfolio/data/portfolio_demo_source_test.dart` | Que cada obligación demo lleve `dueDate` igual a su `deadline` |
| `test/features/portfolio/domain/calendar_day_test.dart` | `of` ignora la hora, igualdad, orden, día de la semana, `monthStart` cruzando años, bisiestos |
| `test/features/portfolio/domain/obligation_calendar_test.dart` | Varios compromisos en un día, conteo, primer día del mes, próximos estables, primer compromiso no vencido (sin vencidas ni pagadas) y sin fecha |
| `test/features/portfolio/presentation/calendar_month_card_test.dart` | Semana que empieza el lunes, un punto por día, semántica ("5 de agosto, 2 compromisos"), "Hoy", tap, mes de seis semanas, 320px al 160% |
| `test/features/portfolio/presentation/calendar_screen_test.dart` | Abre en el primer compromiso no vencido (un pagado no decide), próximos siempre y sin los del día, nombre y RIF, día vacío, estados de cada fila, sin compromisos, selección, próximos sin vencidas, navegación de meses, sin fecha en próximos y fuera de la grilla, sin nota demo, cambio de perfil, vuelta a la app, error, «Vencido» en rojo en un día pasado (y no en próximos), la flecha apagada en el primer mes pedido y 320px al 160% |

**Lo que no cubren:** la apariencia (no hay golden tests en el proyecto) y el scroll real de listas
largas — el demo source tiene entre dos y seis elementos por lista.
