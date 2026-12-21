# Feature: home

Pantalla principal después de iniciar sesión, en sus dos versiones: persona natural y persona
jurídica, según el rediseño v3 (fase 5, 2026-11-04). **Sin datos de demostración (2026-11-23)**:
nombre, RIF y empresas vinculadas salen del backend, desde el 2026-11-15 las tarjetas de «De
interés» y «Tu empresa hoy» salen de `GET /api/home/carousel` (ver «Carrusel de Inicio»), y las
tareas de la empresa son las reales de `companies/me/tasks`. `HomeRepositoryImpl` ya no lee la
plantilla de `HomeDemoSource`: sin identidad es un error, y los contadores del panel que nadie pinta
van vacíos. El rol con el que se ve la empresa todavía no llega del backend (B-01): se ofrece todo y
el servidor responde 403 si no corresponde. Lo que falta en el backend está en
[redesign-v3-backend-gaps.md](../redesign-v3-backend-gaps.md). La fiscalización no se implementa
(Ezequiel, 2026-11-04).

## Rediseño v3 (fase 5)

- **Inicio personal** (`home`): saludo con el RIF, sin estado (el RIF no vence: DECISIONES §3 del diseño del 21/11), el carrusel «De interés»
  (gira cada 5,2 s, se pausa 8 s al tocarlo) y los accesos del diseño del 21/11 (desde el
  2026-11-22): Mi RIF, Estado de cuenta y, con empresas, «Mis empresas · Accesos y solicitudes», que
  abre Empresas (`/perfil/empresas`). Sin Cartelera, que repite la pestaña. Cierra
  «Facturación electrónica · Próximamente» (`QuickAccessComingSoon`, borde punteado): con tres
  accesos ocupa el cuarto lugar de la grilla; sin empresas, una fila a todo el ancho. Con
  `FACTURACION` encendida (diseño del 30/11), «Facturación electrónica · Emite y recibe facturas»
  entra en la grilla como un acceso más, en ese mismo lugar: los cuatro se ven sin hacer scroll. Sin tarjetas
  (`cards: []`, desde el contrato del 2026-11-25) el Inicio no muestra «De interés»: la tarjeta de
  respaldo «Sin informaciones» ya no existe (Ezequiel, 2026-11-26, sigue escondiendo la sección).
- **Inicio de empresa** (`home-empresa`): razón social y RIF reales, el rol provisional (siempre
  administrador hasta B-01: el enlace «Demo: cambiar de rol» se quitó el 2026-11-13),
  «Tu empresa hoy», «Mis tareas en esta empresa» con las dos primeras de Mis tareas
  (`CompanyTasksPreview`, de la feature `company`, que el router le pasa a `HomeScreen` en
  `companyTasks`; sin tareas, «Sin tareas pendientes / Cuando haya algo por hacer en esta empresa,
  aparecerá aquí.») y cuatro accesos (diseño del 21/11, desde el 2026-11-22): Mi RIF, Estado de
  cuenta, «Personas y accesos · Solicitudes y usuarios» para quien gestiona accesos o «Cartelera
  fiscal · Declaradas y pagadas» para los demás, y «Mi expediente · Actas y documentos del SAREN»;
  debajo, «Facturación electrónica · Próximamente» a todo el ancho (con `FACTURACION`, la fila
  destacada que la abre: la grilla ya tiene cuatro). Desde el 2026-12-07 el permiso sale de
  `/companies/me/session` (T1): «Personas y accesos» para quien puede aprobar solicitudes o invitar
  (`APPROVE_ACCESS_REQUESTS` o `INVITE_USERS`), y la Cartelera fiscal mientras la sesión carga o si
  falla. Antes salía del rol simulado, que con sesión real era siempre administrador.
- **«Volver a donde estaba»** (INI-11, desde el 2026-11-22): al cambiar de pestaña con la barra, el
  título de la nueva (`TabTitle`, de `core/widgets`) lleva una flecha que vuelve a la anterior.
  `HomeShell` recuerda de dónde vino y a cuál llegó (`TabReturnScope`); la olvida al usarla, al
  salir de esa pestaña o al cambiar de perfil, para que tras «Cambiando a…» no quede una flecha a la
  empresa anterior. Llegar a una pestaña sin la barra (un acceso rápido) no la muestra.
- **Encabezado de las pestañas**: campana con los no leídos y el avatar. La campana cuenta los
  avisos con `viewedAt` nulo de `GET /api/notifications` (`unreadNotificationsProvider`, en
  `core/notifications`; desde el 2026-11-14), no un dato del panel. El avatar **siempre** abre la
  hoja «Cambiar de perfil», también sin empresas (diseño del 21/11).
- **Hoja «Cambiar de perfil»** (`showProfileSwitchSheet`, desde el 2026-11-22): reemplaza a la
  pantalla `/perfiles` («Seleccionar perfil»), que el diseño del 21/11 eliminó. Al 90 % del alto:
  - arriba, fijos, el perfil personal («Perfil personal» o «En uso, perfil personal») y, con 6 o
    más empresas, el buscador «Busca por nombre o RIF» (sin acentos, con el RIF con o sin
    guiones; lo encontrado en negrita y el RIF solo si se lo buscó). Con más de 10, el foco va al
    buscador al abrir;
  - la lista crece con la cantidad: «Mi empresa» con una, «Mis empresas» de 2 a 5, «Todas» en
    orden alfabético desde 6 y con títulos por letra fijos desde 20. Se construye a demanda, así
    que cientos de empresas no pesan. Sin resultados: «Prueba con otro nombre o con el RIF» y
    **Vincular otra empresa**;
  - cada fila (`CompanyRow`, core) lleva el avatar gris con las iniciales (azul solo la que está
    en uso), el nombre en hasta dos líneas y debajo solo el rol, sin RIF ni chevron. El rol es
    uno: el cargo de menor código mapeado al diseño (`companyRoleLabel`: Socio → Accionista,
    Autorizado uso internet → Autorizado; los demás con su nombre);
  - al pie, en cualquier perfil, **Solicitudes e invitaciones** con el número en rojo y la frase
    de lo que espera (abre Mis empresas › Solicitudes) y **Vincular otra empresa**. Es
    `CompanyRequestsActions` (`core/profile`), la misma pieza que Perfil › Mis empresas.
  Elegir un perfil cierra la hoja y pide el cambio a `profileSwitchProvider`, el único camino.
  Sin favoritas (Ezequiel, 2026-11-22), sin el número de pendientes por empresa ni los filtros
  «Todas / Con pendientes»: backend no da los pendientes (EMP-11).
- **Pantallas de paso**: «Cambiando a …» con solo el nombre (1,6 s; sin el RIF desde el 2026-11-22)
  al cambiar de perfil; si la app no conoce el nombre de la empresa, «Cambiando a la empresa» y no su
  RIF (2026-11-26: **ninguna pantalla de carga muestra un RIF**); «Preparando su inicio, {nombre}» (1,4 s) al entrar al Inicio desde el login, el alta o la
  activación; «Preparando el inicio de la empresa» al terminar un acceso empresarial. Nunca se ven
  las dos seguidas. Con las animaciones reducidas del sistema no se muestra la de entrada.
- **Servicios** (`/home/servicios`): la lista de la persona o el menú de la empresa, según el perfil.
  En la de la persona, «Documentos» trae solo «Cartelera fiscal · Por pagar y pagadas», que abre la
  pestaña Cartelera: desde el 2026-11-22 sin «Mi expediente», que es de la empresa (diseño del 21/11),
  y con la bajada de lo que la Cartelera muestra hoy (Ezequiel mantuvo «Por pagar / Pagadas»). El
  wallet fiscal, que era de demostración, se quitó el 2026-11-10. «Ayuda y comunicación» trae solo el
  Asesor tributario, apagado desde el 2026-11-17 (`ServicesScreen.helpSectionEnabled`); las consultas
  públicas se borraron el 2026-11-22 (ver [support.md](support.md)).
  Las notificaciones siguen en la campana del encabezado. Desde el mismo día el de la empresa
  (`CompanyMoreScreen`) se ve igual, con una sección «Empresa» más: las dos dibujan con
  `ServicesMenu` de `core/widgets`. Ver [company.md](company.md).

### Carrusel de Inicio (2026-11-15)

Las tarjetas de «De interés» (persona) y «Tu empresa hoy» (empresa) son las de
`GET /api/home/carousel` (`tax-account-service`), contrato en `../docs/home-carousel-mobile.md`,
actualizado por `../docs/2026-11-25-carrusel-y-calendario.md` (`code`, `actionLabel`, `cards: []`
y la tarjeta de pagos sin conciliar).
**Decisión de Ezequiel: solo lo que manda backend.** Se quitaron los avisos de demo, la próxima
obligación que se armaba con el calendario (`NextObligationRepository`) y el aviso local de
solicitud de acceso pendiente.

- **La app no filtra, no ordena ni arma textos.** Pinta `title` y `description` tal cual, en el
  orden recibido: vencidas, por vencer, «al día» o «Pagos sin conciliar» (solo con token de
  empresa; nunca vienen las dos), y avisos. Sin nada que mostrar llega `cards: []` y no se pinta
  el carrusel. `code` se lee pero no decide nada: el destino sale de `link`.
- **El contribuyente sale del token.** En el perfil personal, las de la persona; en el de una
  empresa, las de la empresa, porque al perfil de empresa siempre se entra con `signin-switch` y el
  token es de la empresa (`sub` de la empresa; el carrusel acepta titular y delegado). Verificado en
  `origin/develop` el 2026-11-15: lo que backend cargue para la empresa aparece sin cambiar la app.
  No hay perfil de empresa con el token de la persona salvo en tests (`debugProfile`).
- **Cuándo se pide.** `HomeCarouselNotifier` (sin `keepAlive`, sin reintento automático) lo pide al
  montar el Inicio, al cambiar de identidad y al volver a la pestaña Inicio desde otra
  (`HomeShell` lo invalida: la rama sigue montada). Nada se guarda: el contrato pide tarjetas
  frescas en cada entrada. Volver de una pantalla apilada encima (Estado de cuenta) no lo vuelve a pedir.
- **Botón.** Solo si la tarjeta trae un enlace que la app sabe abrir. `INTERNAL` usa el catálogo de
  `HomeCardDto.internalRoutes` (15 rutas, la lista que se le pasó a backend en
  `../docs/rutas-internas-carrusel.md`); una ruta desconocida deja la tarjeta sin botón. `EXTERNAL`
  exige `https` con host y se abre con `ExternalLinkService` (`url_launcher`): en iOS dentro de la
  app, en Android en el navegador; si no abre, «No pudimos abrir el enlace.». El texto del botón es
  el `actionLabel` del backend (desde el 2026-11-26; un aviso trae el suyo, como «Conocer más»). Si
  falta, lo pone la app según el destino («Ver calendario», «Ver estado de cuenta», «Ver más»). Un
  `actionLabel` sin enlace que la app sepa abrir no da botón. Sin botón, la tarjeta conserva la
  altura común.
- **Errores.** Un 503 muestra una sola tarjeta «Resumen no disponible» con el `message` del servicio
  (`ServerFailure.serverMessage`) y «Reintentar», sin reintentar solo: el servicio ya esperó hasta
  13,5 s. Cualquier otro error (500, otros 5xx, 403 de funcionario, sin red, contrato roto) oculta el
  carrusel y el Inicio sigue (Ezequiel, 2026-11-15). Mientras carga la primera vez, en su lugar va
  `TodayCarouselSkeleton` (desde el 2026-11-17): la forma de un aviso en gris, con los mismos márgenes,
  para que al llegar los avisos el resto del Inicio no salte. Si falla o llega vacío, se va.
- **Carga del Inicio (desde el 2026-11-17).** Mientras se resuelve la identidad o llega el panel, el
  Inicio muestra `HomeSkeleton` (saludo, carrusel y accesos rápidos en gris, latiendo) en vez del
  cargador a pantalla completa. Sirve para los dos perfiles: todavía no se sabe cuál toca.
- **`USE_FAKE_AUTH`**: `EmptyHomeCarouselRepository`, sin tarjetas y sin carrusel. No se inventan.

### Tonos del carrusel por estatus (2026-11-29)

Diseño del 29/11 (`PILDORA` y `PanelTono` en `v3/kit.tsx`, rama `facturacion-app` de
`snt-desing`). Antes cada estatus teñía la tarjeta entera (opción B «Tinte», 12/11); a Daniel le
pareció «mucho color para ser del SENIAT». **Ahora todas las tarjetas son el panel azul de marca**
(`BrandPanelTone.brand`: `#1A1F53`, la luz azul de la esquina y las tres S), con el texto blanco al
75 % y el botón blanco con texto azul 900. **El estatus lo dice solo la píldora**, sólida y en su
color. El estatus sigue saliendo del `type` del backend (`HomeCardStatus`); un `type` desconocido es
`INFORMATION`.

| `type` | Estatus | Píldora | Fondo | Texto e ícono |
|---|---|---|---|---|
| `ALERT` | `risk` | «Atención» (triángulo) | rojo SENIAT `#C12037` | blanco |
| `WARNING` | `due` | «Por vencer» (reloj) | amarillo SENIAT `#FFC60A` | azul 900 |
| `SUCCESS` | `achievement` | «Buenas noticias» (check) | verde lima `#9FE870` | verde bosque `#163300` |
| `INFORMATION` | `info` | «Para tu información» (i) | azul claro `#DCE2FF` | azul 900 |

- La píldora mide 28 de alto, lleva el ícono en un círculo de 20 (el color del texto al 10–20 %),
  un borde de luz arriba y una sombra que la despega del azul. Así el aviso no depende solo del
  color. El lector de pantalla oye «1 de 4, Atención».
- `TodayNotice.tag` cambia el texto de la píldora sin cambiar el tono (lo usa «Recomendado»).
- `HomeCardStatus` (dominio) se traduce a `TodayNoticeTone` (widget) en
  `presentation/widgets/home_card_tone.dart`: `core` no conoce el dominio del Inicio.

### RIF no activo (2026-12-02)

Desde tax-payer del 2026-11-30 (`../docs/2026-11-30-otras-direcciones-y-situacion-rif.md`),
`profile/me` trae `situation` (`{code, description}` del padrón, puede ser `null`) y `rifActive`
(`true` solo con `00` o `18`). El diseño no muestra «RIF activo» en Inicio: un estado que siempre dice
lo mismo no informa, y un problema real se avisa en el carrusel. Por eso:

- Con `rifActive: false`, el carrusel de los dos Inicios lleva **antes que todo** un aviso de la app:
  píldora roja «Atención», «Tu RIF no está activo» y «Acude a tu oficina del SENIAT para
  regularizarlo.» **Sin botón**: la app no tiene un trámite que lo resuelva (decisión de Ezequiel,
  2026-12-02).
- **La situación del padrón no se muestra** (QA, 2026-12-07): es un control interno. Hasta ese día
  el aviso decía «Situación en el SENIAT: *glosa*.»; ahora la app ni siquiera lee `situation`.
- Con `true`, o si el campo **no viene** (un tax-payer anterior), no sale nada: no saber no es «no
  activo». Si `profile/me` falla, el panel sale igual, sin el aviso.
- Viaja en `PersonalDashboard.isRifInactive` y `CompanyDashboard.isRifInactive` (`bool`). El panel
  de empresa ahora lee `profile/me` (con la sesión de la empresa es el de la empresa); la caché de
  `TaxpayerProfileSource` evita otra llamada. Sale aunque el carrusel del backend falle.

### Invitación a la biometría (2026-11-30)

Desde el 30/11 la biometría es opcional (Daniel: «puede que no quiera exponer su huella»). Mientras
no esté activa en este teléfono, el carrusel de los dos Inicios lleva **primero** un aviso de la
app, no del backend: píldora amarilla «Recomendado», «Entra con tu huella» (o «rostro» en iPhone),
«Sin escribir tu clave.» y **Activar**, que abre Perfil › Autenticación biométrica
(`HomeDestination.biometricAccess`).

- Lo decide `biometricInviteProvider` (`core/biometric`), con `BiometricSignin.shouldInvite`: no hay
  registro de la cuenta de la sesión en este teléfono **y** el teléfono tiene huella o rostro
  registrados. Solo mira lo local, sin llamar al backend en cada Inicio. Sin biometría en el
  teléfono no se invita: «Activar» no tendría nada que hacer.
- Sale aunque el carrusel del backend esté cargando o falle.
- Se invalida al activar la biometría (Perfil, vinculación del teléfono) y al cambiar la clave.
- No está en el catálogo de rutas del backend (`HomeCardDto.internalRoutes`): es un destino de la
  app.

## Qué resuelve

Le dice al contribuyente, al abrir la app, qué tiene resuelto y qué le falta —su RIF, sus
documentos, sus vencimientos— y le da los cuatro o cinco accesos que usa todos los días. Un mismo
usuario puede operar como persona natural o en nombre de una de sus empresas, y el panel cambia
completo según eso.

## Endpoints que consume

**No hay endpoints de dashboard.** Lo que consume hoy (los compromisos y las declaraciones reales
salieron del Inicio con el v3: viven en Cartelera, Calendario y Declaraciones):

| Método | Path | Para qué |
|---|---|---|
| `GET` | `/api/auth/me` | Tipo de cuenta (vía `sessionTaxpayerProvider`): decide perfil, vista y pastilla. Además, vía `sessionLinksProvider`, las **empresas vinculadas** (claim `empresas`) y el **origen** de un switch |
| `POST` | `/api/auth/signin/switch`, `/api/auth/signin/back` | Indirecto: el selector pide el cambio a `profileSwitchProvider`, que lo resuelve auth. Ver [auth.md](auth.md) |
| `GET` | `/api/taxpayers/profile/me` | Nombre, correo y teléfono del Inicio personal. El Inicio de empresa ya no lo pide: `certificateExpiry` solo servía para el «RIF activo», que el diseño del 21/11 quitó. Si falla, el Inicio se muestra igual con la sesión |
| `GET` | `/api/types/contribuitor` | Texto de la pastilla del especial. Nunca bloquea: si falla, "Contribuyente especial" |
| `GET` | `/api/home/carousel` | Tarjetas del carrusel (`{ cards: [{ title, description, type, link, linkType, code, actionLabel }] }`), con `Accept-Language: es`. Sin parámetros: el contribuyente sale del token. 503 con `message` → tarjeta con «Reintentar»; otro error → sin carrusel. Ver «Carrusel de Inicio» |

Contrato de dashboard que se había previsto en el diseño, **no implementado**:

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/home/personal` | — (Bearer) | `{ firstName, fullName, taxId, accountStatus, situation[], documentsUpToDate, documentsTotal, email, phone, identitySource, companies[] }` | `situation[]` es `{ text, tone }` con `tone` en `ok\|warning\|pending` |
| `GET` | `/home/company/{rif}` | — (Bearer) | `{ legalName, rif, status, personName, personRole, todayLabel, summary[], obligationsPending, documentsUpToDate, documentsTotal, tasks[], deadlines[], unreadNotifications }` | 403 si el RIF no está vinculado al usuario |

Cuando existan, se agrega un `ApiHomeRepository` junto a `DemoHomeRepository` y
`homeRepositoryProvider` elige según el flavor, igual que hace `authRemoteDataSource`. Ninguna
pantalla cambia.

## Modelo de datos

- **DTO**: no hay propios. Los compromisos llegan como `PaymentCommitmentDto` y las declaraciones
  como `AccountTransactionDto`, que viven en `core/tax_account/` porque los comparten la Cartelera,
  el Estado de cuenta y el Inicio.
- **Entities** (`domain/entities/`):
  - `StatusLine`, `LinkedCompany`, `DashboardTask` — freezed, con igualdad por
    valor. `DashboardTask` quedó solo para las tareas de la empresa.
  - `TaxFiling` — freezed, en `dashboard_shared.dart`. Una declaración presentada: id, título,
    `detail` (la segunda línea, ya formateada) y `status`, un `FilingStatus` que trae su rótulo y su
    tono: "Pago pendiente" (ámbar), "Pagada" y "Presentada" (verde). Ya no tiene fecha, acción ni
    responsable: los traía la demo y el backend no los da.
  - `UpcomingCommitment` — freezed. Un compromiso de "Mis próximas fechas": id (el de la ruta de
    detalle, igual que en la Cartelera), título, `isOverdue`, `dueDate` y `amount` ya formateados.
    No reusa `TaxObligation`, que es de `portfolio`.
  - `PortfolioNotice` — `@immutable`, compartida por las dos versiones del Inicio. Nació en la
    empresarial (`CompanyPortfolioNotice`) y subió a `dashboard_shared.dart` al aparecer el segundo
    uso, en la Cartelera personal.
  - `PersonalDashboard`, `CompanyDashboard` — **escritas a mano** (ver decisiones).
  - `ActiveProfile` (`sealed`) con `PersonalProfile` y `CompanyProfileSelection(rif)` — **vive en
    `core/profile/`**, no en esta feature. Ver decisiones.
- **Campos derivados**, calculados en la entity y no en la UI:
  `PersonalDashboard.compliance` / `.isFullyCompliant`, `CompanyDashboard.documentsLabel`,
  `UpcomingCommitment.headline` (la fecha si la hay; si no, el monto; si no, "Sin fecha") y
  `.statusLabel` ("Vencido" / "Pendiente").
- **Sin estado del RIF.** `RifCertificate` y su mapper salieron el 2026-11-21: el diseño final
  prohíbe «RIF activo», «vigente» y «vencido» del RIF (el RIF no vence; solo se actualizan sus
  datos).
- **Las líneas de la situación** salen de `domain/situation_lines.dart`: `situationLines` las
  ordena (RIF, compromisos, agente de retención) y `commitmentsLine` resume los compromisos. La de
  compromisos según el estado del provider —cargando, error o datos— la resuelve
  `presentation/commitments_status_line.dart`. Las entities ya no traen líneas de situación:
  `accountStatus`, `situation`, `summary` y `pendingActions` salieron con la demo.
- **Mapeo de compromisos** (`data/upcoming_commitment_mapper.dart`): orden, id, título y vencido
  salen de `core/tax_account/payment_commitment_rules.dart`, las mismas reglas que usa la
  Cartelera. Así el Inicio muestra lo mismo que ella y en el mismo orden.
- **Mapeo de declaraciones** (`data/tax_filing_mapper.dart`): agrupar, ordenar, titular y decidir
  el estado es de `core/tax_account/tax_declaration_rules.dart` (`declarationsFrom`); el mapper solo escribe la segunda línea: "Bs. 38,72 por pagar", "Bs. 1.500,00
  pagados", "Crédito a favor Bs. 43,84" o "Sin monto a pagar".
- **Mapeo**: `HomeDemoSource` construye las plantillas, y es el único archivo de la feature con datos
  inventados. `HomeRepositoryImpl` les superpone la identidad real: en el personal, nombre, saludo
  ("VÍCTOR JOSÉ" → "Hola, Víctor"), RIF, correo y teléfono; en la empresa propia,
  razón social y RIF, sin persona (`personName` y
  `personRole` en `null`), más `isSpecial`, `regimeLabel` e `isWithholdingAgent`. Una empresa
  ajena no consulta el perfil.
- **Catálogo** (`data/contributor_types_*.dart`): `ContributorTypeDto` y una fuente que guarda la
  tabla la primera vez y nunca lanza.

## Estados

`HomeNotifier` es un `AsyncNotifier<HomeDashboard>` que **observa `activeProfileProvider`**.
"Mis próximas fechas" tiene su propio `UpcomingCommitmentsNotifier`
(`AsyncNotifier<List<UpcomingCommitment>>`), que también observa el perfil activo.

| Estado | UI | Transiciones |
|---|---|---|
| cargando | spinner centrado | al montar y en cada cambio de perfil |
| datos, personal | `PersonalHomeView` | `PersonalHomeData` |
| datos, empresa | `CompanyHomeView` | `CompanyHomeData` |
| error | mensaje + "Reintentar" + "Cerrar sesión" | cualquier `Failure`; `ref.invalidate` reintenta |

Estados de "Mis próximas fechas", dentro de la sección (`UpcomingCommitmentsSection`):

| Estado | UI |
|---|---|
| cargando | indicador dentro de la sección; el resto del Inicio ya se ve |
| con compromisos | los tres primeros, con monto (o fecha) y "Vencido" / "Pendiente"; tocar uno abre `/obligacion/:id` |
| sin compromisos | la sección sigue, con "No tienes compromisos pendientes." |
| error | "No pudimos cargar tus compromisos." + "Reintentar", que invalida solo este provider |

Detalles que no son obvios:

- **Cambiar de perfil reconstruye el provider**, así que la vista nueva entra por su estado de carga.
  Es deliberado: mostrar por un frame los datos del perfil anterior es de los errores más confusos
  que puede ver alguien con dos empresas.
- **En el Inicio empresarial el selector siempre permanece visible.** Las empresas salen de la
  sesión (`HomeRepository.linkedCompanies()`, síncrono), no de una consulta aparte: el panel de
  empresa ya no pide el personal para armar la hoja.
- **La hoja ofrece primero la "cuenta de casa"**, que es a donde se vuelve:
  - origen persona (switch desde una persona natural): la opción personal, con el subtítulo
    "Volver a tu perfil personal";
  - origen empresa (switch desde una cuenta jurídica): esa empresa, como "Cuenta principal";
  - sin switch, en una cuenta jurídica propia: su empresa, como "Cuenta principal". Nunca un perfil
    personal inventado.

  Debajo van las empresas vinculadas, sin la cuenta de casa, con sus relaciones como subtítulo
  ("Directivo · Socio").
- **Elegir una opción no cambia el perfil directamente**: pide el cambio a
  `profileSwitchProvider.select`, que hace el `signin-switch`/`signin-back`. Mientras vuela, el
  `ProfileSwitchOverlay` bloquea la app; si sale bien, el router vuelve al Inicio y el panel se
  recarga porque cambió la identidad.
- **El botón de volver del error de empresa** solo aparece si la sesión viene de un switch, y dice
  "Volver a <origen>".
- **El reintento automático de Riverpod está desactivado** (`_noAutoRetry`) en los tres providers,
  por la misma razón que en `AuthNotifier`. Hay tests que lo verifican para los compromisos y las
  declaraciones.
- **Los compromisos y las declaraciones se piden en paralelo con el panel**: `HomeScreen` observa
  los tres providers apenas la identidad está lista, y no espera a que el panel termine.
- **Mientras recargan, las secciones muestran la carga y no el valor anterior.** Riverpod 3
  conserva el valor previo al recargar (tras un error, o al cambiar de perfil), y mostrarlo sería
  pintar datos de otro perfil.
- **Cerrar sesión está disponible en el encabezado de ambos perfiles.** El botón dispara el callback
  que recibe `HomeScreen`; el notifier limpia la sesión y el guard lleva al login sin que la
  vista conozca rutas.

La maquetación vigente se contrastó directamente con `App SENIAT DEMO v 1.0.0/src/app/App.tsx`:

- El Home personal conserva encabezado, situación tributaria, tres accesos, Cartelera e identidad;
  esta última muestra domicilio, certificado y el acceso al perfil. Cierra con Consultas ciudadanas.
- El Home empresarial usa el encabezado compacto de la demo y ordena: resumen diario, indicadores,
  accesos, tareas, próximas fechas, declaraciones y Cartelera Fiscal. Personas y accesos y
  Actividad reciente se quitaron el 2026-10-26: eran demo sin endpoint.
- Los valores exclusivos de demostración siguen centralizados en `HomeDemoSource`; las vistas no
  inventan contribuyentes ni empresas.
- En ambos perfiles el encabezado queda fuera del `SingleChildScrollView`: permanece fijo y solo se
  desplazan las secciones claras situadas debajo. La barra inferior continúa fija en `HomeShell`.
- En el encabezado personal, el selector se monta solo cuando `companies` tiene al menos una
  empresa. Cuando aparece, comparte con la campana el borde derecho del contenido y la tarjeta de
  situación en la composición horizontal del diseño. **Va siempre en la misma línea que el nombre**
  (pedido de Ezequiel, 2026-10-24), en los dos Inicios: el nombre usa las líneas que necesite —una
  razón social larga ocupa dos o tres— y la línea "RIF … · Vigente" se achica lo justo para entrar,
  hasta un **75 %** (`_RenderIdentityRow.minIdLineScale`). Con letra normal eso cubre todos los
  teléfonos desde 360 pt (a 390 se achica un 1 %, a 375 un 10 %, a 360 un 20 %). Solo si ni así
  entra —tipografía grande del sistema, o 320 pt— el selector baja a una segunda línea **sin dejar
  el borde derecho**: achicar más dejaría ilegible la letra de quien la pidió grande. Por eso el
  encabezado no usa `Wrap`, que deja al inicio al hijo que baja solo, sino un layout propio
  (`_IdentityRow`, en `dashboard_hero.dart`), que mide por separado el nombre, la línea del RIF y
  el selector.
- En persona natural, desplazarse hacia abajo colapsa con `AnimatedSize` la tarjeta “Mi situación
  tributaria”; nombre, RIF y selector de perfil permanecen visibles. Al desplazarse hacia arriba la
  tarjeta reaparece. Con reducción de movimiento, el cambio es inmediato.

## Rutas

El Inicio es un `StatefulShellRoute.indexedStack` de cinco ramas, una por pestaña, iguales en los
dos perfiles. Lo que cambia con el perfil es el contenido de Inicio y Servicios.

| Rama | Ruta | Pestaña | Pantalla |
|---|---|---|---|
| 0 | `/home` | Inicio | `HomeScreen` |
| 1 | `/home/cartelera` | Cartelera | `PortfolioScreen` |
| 2 | `/home/calendario` | Calendario | `CalendarScreen` |
| 3 | `/home/servicios` | Servicios | `ServicesScreen` o `CompanyMoreScreen` |
| 4 | `/home/perfil` | Perfil | `ProfileScreen` |

Fuera del shell: `/empresa/tareas`. `/perfiles` se borró el 2026-11-22: «Cambiar de perfil» es una hoja. `/empresa/estado` («Estado de la empresa», con datos de demo iguales para toda empresa) se borró el 2026-11-21. Todas requieren
sesión. La facturación sale de la barra: `/facturas` solo existe con `FACTURACION` en `true`.

## Decisiones de diseño

**El Home no importa `features/auth`.** La regla 6 de CLAUDE.md lo prohíbe, y las dos cosas que
parecían necesitarlo se resolvieron de otra forma: el nombre del usuario sale del propio dashboard
—que además es lo realista— y el cierre de sesión entra como callback que cablea `app_router.dart`,
uno de los dos puntos de composición autorizados.

**Cerrar sesión usa el botón circular del hero.** Es una acción global disponible en persona natural
y jurídica, junto a Avisos. Reutiliza `HeroIconButton`, conserva el área táctil mínima y comunica su
propósito con tooltip y semántica, sin sumar una variante visual que no exista en el sistema.

**`ActiveProfile` vive en `core/profile/`, no en esta feature.** Lo leen la Cartelera, el
Centro de notificaciones y el espacio de empresa; la regla 6 de CLAUDE.md prohíbe que
una feature importe a otra. Conceptualmente es estado de sesión, del mismo rango que
`SessionController`, y no un detalle de la pantalla de Inicio.

**El perfil activo se deriva de la identidad, no se elige** (desde 2026-10-05). Antes, elegir una
empresa era un cambio local: la sesión seguía siendo de la persona y el panel de empresa era demo
con otro nombre. Ahora cambiar de perfil es cambiar de identidad con `signin-switch`, y
`ActiveProfileNotifier` solo refleja quién dice `/me` que es: una cuenta jurídica —propia o la
empresa a la que se cambió— opera en su empresa, una persona en su perfil personal. El logout lo
devuelve a personal porque la identidad pasa a `null`. Para los tests de pantallas existe el setter
`debugProfile`, marcado `@visibleForTesting`.

**Las ramas se comparten entre perfiles.** Cartelera (rama 1) y Servicios (rama 3) cambian de
contenido según el perfil pero son la misma rama. La demo hace lo mismo: redirige la cartelera
empresarial a la personal. Duplicarlas por perfil sumaría ramas para mostrar las mismas cinco, y
la pestaña perdería su estado al cambiar de perfil.

**`LinkedCompany` no reusa `CompanyProfile` de `onboarding`.** Son features distintas, y la forma que
necesita un panel de inicio —razón social, RIF, estado, rol de la persona— no es la del expediente de
registro mercantil, que tiene tomo, folio y protocolo. El RIF de la empresa de demo se repite a
conciencia en los dos demo sources para que las dos features cuenten la misma historia.

**Perfil activo en un notifier, no dos rutas.** Se evaluó `/home` + `/home/empresa/:rif`: duplicaría
el shell y la barra inferior, y el comp presenta el cambio como un cambio de contexto dentro del
mismo lugar, no como navegar a otra pantalla.

**Seis ramas siempre, ítems variables.** La alternativa era un `IndexedStack` interno sin rutas:
más simple, pero sin deep links ni estado por pestaña. Con ramas fijas, la pestaña de Cartelera
conserva su estado al cambiar de perfil.

### Antes del v3: el rediseño del Inicio de empresa (2026-09-24)

El Inicio de empresa se rearmó con **las piezas del personal**. `DashboardLayout` (nuevo, en
`presentation/widgets/`) es el esqueleto común: hero acotado a dos tercios de la pantalla y tarjeta
que se pliega al bajar. Encima van `DashboardHero`, `SituationCard` ("Tu empresa hoy" + "Ver
obligaciones urgentes"), `QuickActionGrid` (Mi RIF · Mi Cartelera · Mi Calendario · Estado de cuenta),
`TaskCard`, `DeadlineRow`, `FilingRow`, `PortfolioCard`, y lo propio de la
empresa: las tareas. Personas y accesos y Actividad reciente salieron el 2026-10-26 (ver
[company.md](company.md)).

- **Salieron** el encabezado propio, el titular "N acciones pendientes", las dos métricas y los
  botones de datos de la empresa y de cerrar sesión del encabezado. El cierre vive en Perfil.
- **No hay chip "Perfil personal" ni flecha de volver.** Una persona que opera una empresa vuelve
  a su perfil desde su propio selector. Una cuenta jurídica también conserva el selector, pero la
  hoja muestra solo su empresa activa porque no existe un perfil personal al cual cambiar.
- **La pastilla "Contribuyente especial"** ocupa el lugar del *eyebrow* del hero.
- **`FilingRow` sumaba `actionLabel`**: un enlace ("Revisar y firmar") en lugar de la pastilla y
  la fecha, y la segunda línea era el responsable. **Salió el 2026-10-24** con las declaraciones
  reales: no hay flujo de firma, ni fecha, ni el backend dice quién la presentó.
- **`DeadlineRow` lleva los colores de la Cartelera** (desde el 2026-10-24): rojo si el compromiso
  está vencido y ámbar si está pendiente, como el borde ALTA / MEDIA de `ObligationCard`. Antes
  tenía tres tonos de demo.

**El Inicio sigue el estado de la identidad de la sesión.** `sessionTaxpayerStatusProvider` tiene
cuatro valores —`signedOut`, `resolving`, `failed`, `ready`— y `HomeScreen` muestra su estado de
carga mientras resuelve (al arrancar y en cada login) y el error con "Reintentar" si
`/api/auth/me` falló, en vez del panel personal de demo o de un spinner eterno.

**La identidad se calcula con el estado de la sesión, no con el `.value` de auth.** Riverpod 3
conserva el valor anterior de un `AsyncValue` mientras carga o falla: tras una expulsión por 401,
`authProvider` seguía diciendo `AuthAuthenticated` con el usuario anterior, y la cuenta siguiente
podía heredar su identidad. `authTaxpayerStatusProvider` decide primero por la sesión, después por
`isLoading` / `hasError`, y la identidad solo se expone en `ready`. Hay test con el `AuthNotifier`
real.

**Una cuenta de empresa no sale de su empresa.** `ActiveProfileNotifier.selectPersonal` y
`selectCompany` con otro RIF no hacen nada si la identidad es jurídica. El selector solo ofrece su
propia empresa, y el guard también protege cualquier intento que llegue desde otro punto de la app.

### Antes del v3: el rediseño del Inicio personal

**El orden del scroll es la decisión principal.** Primero los accesos rápidos, después las fechas,
después las declaraciones, después la Cartelera y al final las empresas vinculadas.

**La tarjeta de fiscalización se borró (2026-10-26).** `AuditAlertCard` no se montaba desde el
rediseño, y el backend no expone fiscalizaciones. El 2026-11-04 Ezequiel retiró la fiscalización del
alcance del rediseño. `AppButton.error` nació para esa tarjeta y hoy no lo usa ninguna pantalla; se
conserva porque es el botón `peligro` que el prototipo pide para acciones como «Revocar acceso».

## Antes del v3: lo que se completó sobre los comps

Las dos capturas están cortadas al pie. Lo siguiente **no** está en el diseño y se inventó para que
las secciones no queden a medias; se ajusta cuando llegue el comp completo:

| Dónde | Qué se agregó |
|---|---|
| Persona jurídica | Cartelera Fiscal, que sigue a Próximas fechas |
| Persona natural, cartelera | El caso "quedan N documentos por actualizar", que se usa cuando no hay avisos concretos que listar |
| Persona natural, empresas vinculadas | El plural. El diseño muestra una sola empresa; la tarjeta suma las tareas pendientes de todas y oculta el aviso cuando no hay ninguna |

Además, el comp del login usa `vgonzalez12345678` como usuario de ejemplo y el del Inicio muestra a
Mariana Salas. La inconsistencia está en las maquetas; se resolvió del lado del nombre, que es el que
se ve en pantalla.

**El tipo de cuenta decide el Inicio.** Una persona natural ve `PersonalHomeView`. Una cuenta
jurídica —que entró con su propia cuenta o a la que se cambió con `signin-switch`— ve
`CompanyHomeView` de **su** RIF. Una cuenta jurídica propia también tiene selector con sus empresas
vinculadas, pero no ofrece perfil personal ni botón de volver. Solo `tipoContribuyente == '10'` es
especial; `00`, `11`, `12` y cualquier código desconocido van al ordinario.

**Quién opera la empresa.** El chip del Inicio de empresa nombra al origen del switch ("José"); con
origen empresa, o sin switch, muestra la razón social.

**Qué Inicio se muestra lo decide el código del token, nunca el catálogo.** El catálogo solo pone el
texto de la pastilla, con mayúscula inicial ("CONTRIBUYENTE ESPECIAL" → "Contribuyente especial").

## Fuera de alcance

- **El resto del contenido real del panel**: la Cartelera personal sigue en demo. Lo que
  hay en la documentación de backend para cada una está en [backend-api.md § 5](../backend-api.md).
- **Fechas límite para declarar y declaraciones por presentar** ("ISLR personal · 30/09/2026"):
  ningún endpoint expone el calendario de obligaciones.
- **Declaraciones como consulta**: la feature `declarations` (`/declaraciones`) se borró el
  2026-11-21 con sus entradas y el destino `declaraciones` del carrusel. El diseño final la quitó:
  repetía Estado de cuenta y Cartelera fiscal.
- **Cambiarse a una persona natural relacionada** (los RIF `V`/`E` del claim `empresas`): no
  tienen panel de empresa. El selector solo ofrece `J` y `G`.
- **Estado real de cada empresa vinculada**: el claim no lo trae, y la fila dice "Vinculada".
- **Un Inicio propio para el régimen simplificado (`11`) o el código `12`.**

- **Las seis pestañas que no son el Inicio** ya están maquetadas, cada una en su feature. Ver el
  índice del README.
- **Los destinos de los accesos rápidos** (Mi RIF, Más servicios…): mismo criterio. El
  enum `HomeDestination` los enumera para que agregar uno rompa la compilación hasta que alguien
  decida a dónde va.
- **Refresco automático del panel.** El dashboard se pide al montar la pantalla; no hay polling ni
  pull-to-refresh.
- **Vaciar las pilas de las otras pestañas tras un cambio de identidad.** Se vuelve al Inicio con
  `go(Routes.home)`; las demás pestañas conservan su pila, pero sus pantallas observan la identidad
  y se recargan con la nueva.

Al reabrir la app dentro de una empresa, la sesión **sigue en la empresa**: el token guardado es el
de la empresa, `/me` trae el origen y el Inicio ofrece volver.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/home/data/contributor_types_source_test.dart` | El catálogo: descripción por código, caché, fallo sin lanzar y reintento |
| `test/core/profile/active_profile_notifier_test.dart` | El perfil por identidad (natural, empresa, cambio de cuenta), que una identidad nueva rehaga el perfil aunque se haya forzado otro, y que la identidad `null` del logout lo devuelva a personal |
| `test/core/profile/session_links_test.dart` | Empresas del claim filtradas a J/G y agrupadas; exclusión de la cuenta de origen; el origen y su snapshot |
| `test/core/profile/profile_switch_notifier_test.dart` | Switch con el RIF crudo, rótulo en vuelo, doble toque ignorado, back desde persona y desde empresa, fallo con reintento, **el 403 visible**, el 401 silencioso y el switcher sin cablear |
| `test/core/widgets/profile_switch_overlay_test.dart` | Bloqueo en vuelo, mensaje y descarte del error, reintento solo ante red/servidor, navegación una sola vez tras el éxito, 320px al 160 % |
| `test/core/tax_account/payment_commitment_rules_test.dart` | Las reglas que comparte con la Cartelera: id y sus respaldos, título, vencido, orden con empates y períodos ilegibles, índice original |
| `test/core/tax_account/tax_declaration_rules_test.dart` | La respuesta real de dev: 8 filas que son 6 declaraciones, en orden y con título por impuesto, el pago pendiente, el crédito sin conciliar que no lo es, el crédito negativo en absoluto y el cero conciliado. Además pagada, una porción pendiente sobre otra pagada, situación desconocida, lo que no es declaración (por código y por texto), el mismo número en dos impuestos, la agrupación por documento de origen y sin ningún id, el desempate, el período ilegible, el título sin datos y `lastYearWindow` |
| `test/features/home/data/tax_filing_mapper_test.dart` | El ejemplo publicado, la segunda línea de cada estado (lo que falta, lo pagado, el crédito) y el rótulo y tono de `FilingStatus` |
| `test/features/home/data/upcoming_commitment_mapper_test.dart` | El ejemplo publicado: orden e ids de la Cartelera, título, monto, vencido y sin fecha; una fecha que llega; sin monto ni situación; lista vacía |
| `test/features/home/domain/upcoming_commitment_test.dart` | `headline` (fecha, monto, "Sin fecha") y `statusLabel` |
| `test/features/home/domain/situation_lines_test.dart` | El resumen de compromisos en sus cuatro casos, con singular y plural, y el orden de las líneas sin y con comprobante |
| `test/features/home/data/home_repository_impl_test.dart` | El comprobante RIF: de su perfil para la persona y para la empresa propia (con agente de retención), vencido pasada la fecha, sin perfil no hay comprobante, y la empresa ajena no consulta el perfil. Los compromisos: reales para la persona y la empresa propia, lista vacía que no es error, el error que llega como `Error`, la empresa ajena en demo sin consultar la cuenta, y los ids de demo. Las declaraciones: reales y agrupadas para la persona y la empresa propia, el rango del último año que se pide, lista vacía que no es error, el error, la empresa ajena en demo sin consultar, y los tres estados de la demo. `HomeRepositoryImpl` para las tres cuentas (natural, ordinaria, especial), el Inicio sin `tax-payer`, la pastilla con catálogo y con catálogo caído, las empresas vinculadas desde la sesión (sin la cuenta de casa, ni la de origen tras un switch) y la delegación sin identidad. Además, los valores del comp, el RIF ajeno que devuelve `Error`, y los campos derivados incluido el 0 de 0 que no divide por cero |
| `test/features/home/data/home_carousel_repository_impl_test.dart` | Los ejemplos del contrato del 2026-11-25 en orden (con `code` y `actionLabel`), «al día» sin botón, backend anterior sin los campos nuevos, valores en blanco, `cards: []`, el tono de cada `type` (y el desconocido), las 15 rutas internas, ruta desconocida, enlaces externos inválidos, `linkType` a medias, campos faltantes, 503 con `serverMessage`, 500 sin él, el 403 de funcionario, respuestas mal formadas y el repositorio vacío |
| `test/features/home/presentation/widgets/home_card_notice_test.dart` | El botón usa el `actionLabel` del backend, cae al texto de la app si falta, y sin enlace no hay botón aunque llegue el texto |
| `test/core/widgets/today_carousel_test.dart` | Además del giro y los puntos: un aviso sin enlace no lleva botón y mide lo mismo que uno con botón |
| `test/features/home/presentation/home_notifier_test.dart` | Repositorio mockeado: los dos perfiles, el cambio entre ellos, los dos caminos de error, la cuenta jurídica con sus empresas, y el nombre de quien opera según el origen del switch. Los compromisos y las declaraciones: los del perfil activo, que se vuelvan a pedir al cambiar de perfil, y que un fallo quede en error **sin reintento automático**; `HomeCarouselNotifier`: sin sesión no pide nada, con sesión trae las tarjetas, el error sin reintento automático e invalidar lo vuelve a pedir |
| `test/features/home/presentation/personal_home_test.dart` y `company_home_test.dart` | El carrusel con las tarjetas del backend en orden, el color de cada tipo, botón solo con enlace, enlace interno a su pantalla, externo por `ExternalLinkService` y su aviso si no abre, sin tarjetas no hay carrusel, las tarjetas de la empresa no cambian con el rol; el 503 con su `message` y «Reintentar» (que vuelve a pedirlo), el 503 sin `message` con texto genérico, y 500, 502, 403, sin red y contrato roto sin carrusel |
| `test/features/home/presentation/home_screens_test.dart` | La cuenta de empresa con selector limitado a su propia empresa y sin volver, la pastilla y su 320px al 160 %; los textos de las dos vistas; en la personal, los tres accesos rápidos, el aviso concreto de la cartelera y la ausencia del logout; selector de perfil (pide el cambio, vuelve al perfil personal, ofrece la empresa de origen como cuenta principal), el botón de volver solo tras un switch, error con reintento, `HomeShell.tabsFor` y 320px con tipografía al 160%. "Mis próximas fechas": los tres primeros con monto y estado, la sección vacía, el error con reintento que no tira el Inicio, la carga sin frenar el resto, el toque que abre el detalle, la empresa, y el error en 320px al 160%. "Mis declaraciones": las tres más recientes con estado y segunda línea, sin las filas de demo, la sección vacía, el error con reintento, la carga sin frenar el resto, la empresa sin acciones ni "Nueva declaración", y filas y error en 320px al 160%; `FilingRow` con su pastilla en ámbar o verde. Situación tributaria: las líneas reales en las dos tarjetas y la ausencia de las de demo, "Vigente" en el encabezado, "Vencido" en ámbar, sin comprobante ningún estado, y la línea de compromisos mientras carga y si falla. El selector al lado del nombre a 390 y 360 (con el RIF achicado hasta el 75 %) y en la empresa a 402, 390 y 360 (razón social en varias líneas), y abajo a 342 y con tipografía al 130 % |
| `test/core/router/app_router_test.dart` | Que el Inicio ya no ofrezca cerrar sesión, la misma barra de cuatro pestañas en los dos perfiles, sin Facturación ni Más, cambio de rama, rama huérfana desde Perfil y desde Más, y las pestañas más el panel en 320px de ancho; volver a Inicio desde otra pestaña vuelve a pedir el carrusel y tocar Inicio estando en Inicio no |

**Lo que no cubren:** la apariencia (no hay golden tests en el proyecto), el comportamiento con
muchas empresas vinculadas —el demo source tiene una— y el scroll real de la hoja de perfiles.

Dos cosas que costaron y conviene no re-descubrir: `currentConfiguration.uri` **no se mueve con un
`push`** —se queda en la última navegación declarativa—, así que los tests de ruta leen
`.last.matchedLocation`; y `await`ear el future de `context.push` cuelga el test para siempre,
porque ese future recién completa cuando la ruta se cierra.
