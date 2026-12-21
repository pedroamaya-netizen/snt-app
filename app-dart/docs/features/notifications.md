# Feature: notifications

Alta de notificaciones ("Mantente al día"), la quinta captura de
`design seniat/Iniciar Sesion/`. Se muestra **una sola vez**, después del primer inicio de sesión.

## Qué resuelve

Le pregunta al contribuyente qué avisos quiere recibir antes de que le llegue el primero, y pide el
permiso del sistema en ese momento y no en un arranque cualquiera. Pedir el permiso sin contexto es
la forma más segura de que lo nieguen.

## Endpoints que consume

Ninguno todavía. Se pide el permiso del sistema y se guardan las preferencias localmente. La entrega
de notificaciones push existe (ver "Ampliación: notificaciones push" al final), pero el token del
dispositivo todavía no se registra en el backend: no hay endpoint que lo reciba.

## Modelo de datos

- **DTO**: no hay.
- **Entity** (`domain/entities/notification_category.dart`): `NotificationCategory`, un enum con los
  cuatro interruptores de Preferencias del diseño del 21/11 (Obligaciones y vencimientos, Seguridad
  de la cuenta, Comunicaciones oficiales, Campañas informativas y educativas; INI-32) y, para cada
  uno, su `title`, `description` e `icon`. Hasta el 2026-11-23 eran cinco: `education` pasó a
  `campaigns` y un `education` guardado se ignora.
- **Persistencia**: `AppPreferences` (en `core/preferences/`) guarda el flag de respondido y el set de
  categorías **por el nombre del enum**. Una clave desconocida se ignora al leer, así que agregar o
  quitar una categoría no invalida lo que ya está guardado.

> ⚠️ Renombrar un valor del enum invalida la preferencia de los usuarios que la tenían. Si hace falta
> renombrar, se mantiene el nombre viejo en la persistencia.

## Estados

`NotificationSetupNotifier` es un `Notifier<NotificationSetupState>` síncrono.

| Estado | UI | Transiciones |
|---|---|---|
| inicial | sin pedido de permiso | `build()` |
| enviando | spinner en "Activar notificaciones" | `activate()` mientras el diálogo del sistema está abierto |
| concedido | la pantalla se cierra sola | el guard ve el flag y manda al Inicio |
| denegado | aviso ámbar "puedes intentarlo de nuevo" | `PermissionOutcome.denied` |
| bloqueado | aviso ámbar + "Abrir Ajustes" | `PermissionOutcome.permanentlyDenied` |

- **«Activar» enciende todas** (DECISIONES §8, INI-30, desde el 2026-11-23). Cada una se apaga
  después en Preferencias. Antes guardaba solo las dos recomendadas.
- **Un permiso denegado NO marca la pantalla como respondida.** Marcarlo dejaría al usuario fuera de
  la pantalla sin haber activado nada y sin entender por qué.
- **"Ahora no" sí la marca**, con el set vacío. Si no lo hiciera, la pantalla volvería en el siguiente
  arranque y no habría forma de entrar a la app. El diseño las deja encendidas, pero sin el permiso
  del sistema no llega nada al teléfono: Preferencias mostraría interruptores encendidos que no
  avisan, y con categorías guardadas `reconcileNotificationPermission` volvería a mostrar el alta en
  cada arranque. Encender una en Preferencias pide el permiso.

## Rutas

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/notifications/setup` | `NotificationSetupScreen` | sí |

**Cómo aparece y cómo se va, sin que la pantalla navegue:** el `redirect` del router manda a esta
ruta a cualquier usuario con sesión y `hasAnsweredNotifications == false`. Al responder, el flag pasa
a `true`, `AppPreferences` notifica, el `refreshListenable` —que es
`Listenable.merge([session, preferences])`— re-evalúa el guard y el usuario sale al Inicio.

Las rutas públicas siguen siendo alcanzables con el alta pendiente: abrir "Privacidad" desde el pie
no debe desviar a nadie a esta pantalla.

## Decisiones de diseño

**La decisión de cuándo mostrarla vive en el guard, no en la pantalla.** En este proyecto las
pantallas no navegan. La alternativa —que la propia pantalla se cerrara— rompía esa regla y además
habría necesitado saber a dónde ir.

**El flag se restaura en `bootstrap()`, antes del primer frame.** Un guard de `go_router` es
síncrono: si el flag se leyera al vuelo, la pantalla aparecería un frame después del Inicio.

**Las preferencias van a `SecureStorage`, no a `SharedPreferences`.** Nada de lo que se guarda es un
secreto, así que `SharedPreferences` sería el lugar natural; pero agregarlo es agregar un paquete y
las reglas del proyecto piden aprobarlo antes. Guardar un flag en el cajón blindado cuesta un viaje
al Keychain y evita la dependencia. Si algún día entra `SharedPreferences` por otro motivo, esto se
muda y ninguna pantalla se entera, porque todas leen a través de `AppPreferences`.

**Denegado y bloqueado se tratan distinto.** Con `denied` tiene sentido reintentar; con
`permanentlyDenied` el sistema ya no muestra el diálogo y ofrecer "reintentar" sería un botón que no
hace nada. La única salida real son los Ajustes, y ahí va el botón.

**Las filas se muestran, no se marcan (rediseño v3, 2026-11-03).** La pantalla es el
`notif-consent` del prototipo: campana, «Mantente al día» (INI-29), la lista fija `CONSENTIMIENTO`
del diseño con cinco categorías (las dos primeras con «Recomendado»), la nota «Rechazarlas no
bloquea ninguna función» y los tres botones. Es solo informativa: la lista vive en la pantalla y no
es `NotificationCategory`. «Activar notificaciones» enciende las cuatro de Preferencias. El prototipo trae una sexta categoría («Encuestas y
consultas públicas») que el backend no tiene: no se muestra y figura en
[el listado para backend](../redesign-v3-backend-gaps.md). Antes, cada fila era una tarjeta
seleccionable.

**El estado está escrito a mano**: hasta el 2026-11-23 tenía un `Set` de categorías marcadas, y
`freezed` 3.2.5 genera código inválido para colecciones (ver CLAUDE.md). Hoy solo lleva el
desenlace del permiso y si se está pidiendo.

**«Configurar qué recibir» abre las preferencias**, como el prototipo. El guard deja pasar
`/notificaciones/preferencias` con el alta pendiente, y elegir una categoría ahí cuenta como
respuesta. Mientras las preferencias estén a la vista, el guard no saca a la persona, aunque se
vuelva a evaluar con `/notifications/setup`, la URI declarativa de debajo. Al volver, va al Inicio.

## Fuera de alcance

- **Volver a preguntar.** Una vez respondida, la pantalla no vuelve, salvo un caso: ver "El permiso
  que se pierde al reinstalar" en la ampliación de push.

## Tests

`test/features/notifications/presentation/notification_setup_test.dart`, con un
`PermissionService` falso:

- `activate()` con permiso concedido: persiste las cuatro categorías y marca respondido.
- Permiso denegado: expone el desenlace y **no** marca respondido.
- Permiso bloqueado: expone el desenlace, y la pantalla ofrece "Abrir Ajustes" y lo llama.
- `skip()`: marca respondido con el set vacío y **no** abre el diálogo del sistema.
- La pantalla dice «Mantente al día», lista las cinco del diseño con dos "Recomendado", y entra en
  320px al 160%.

El guard está cubierto en `test/core/router/app_router_test.dart`.

**Lo que no cubren:** el diálogo real del sistema operativo, y `openAppSettings()` de
`permission_handler`, que solo se puede verificar en un dispositivo.

---

# Ampliación: Centro de notificaciones

El alta inicial documentada arriba sigue igual. Esta sección cubre el Centro de avisos y la pantalla
de preferencias, maquetados a partir de `Notificaciones` y `NotifPrefs` del prototipo v3
(`grupos/servicios.tsx`). **Desde el 2026-11-17 el Centro usa `notifications-service`**: bandeja
paginada con filtros del servidor, marcar como visto y tiempo real por SSE. No queda ningún aviso de
demostración.

## Qué resuelve

El Centro es la bandeja de avisos del titular del token: la de la persona, o la compartida de la
empresa con un token de `signin-switch`. La pantalla de preferencias es donde se cambia lo que se
eligió en el alta, sin tener que reinstalar la app.

## Endpoints que consume

Contrato completo en `../docs/notificaciones-mobile.md`. Todos por el gateway, con el JWT en el
header (nunca en la URL, tampoco en el stream):

| Método | Ruta | En la app |
|---|---|---|
| GET | `/api/notifications?page&size&unread&category&q` | Una página de la bandeja (`size` 20). Los filtros los aplica el servidor antes de paginar |
| GET | `/api/notifications/unread-count` | `{"count": n}`: la campana y el encabezado del Centro |
| PATCH | `/api/notifications/{id}/viewed` | Al abrir un aviso sin leer |
| PATCH | `/api/notifications/viewed` | «Marcar todas» |
| GET | `/api/notifications/stream` | SSE: avisos nuevos en tiempo real |

Cada aviso trae los siete campos de antes más cuatro nuevos, todos tolerados como ausentes (el mock
de auth-service que responde hasta el despliegue no los manda):

| Campo | Nulo | En la app |
|---|---|---|
| `id` | no | `InboxNotification.id`, como texto: es lo que viaja en el `notificationId` de un push |
| `title`, `description` | no | Fila (descripción a 2 líneas) y hoja completa |
| `type` | no | Catálogo **abierto** (`INFORMATIVA`, `SOLICITUD`, `SEGURIDAD`, `OFICIAL`). `SEGURIDAD` lleva el escudo; cualquier otro, el icono de `icon`. Todos sobre la pieza sólida azul (ver Decisiones) |
| `icon` | sí | `info` → icono de información; `null` o desconocido → campana |
| `createdAt` | no | Grupo de fecha y hora relativa («Hace 2 h», «Ayer, 9:41») |
| `viewedAt` | sí | `null` = sin leer: punto rojo y negrita |
| `category` | sí | Catálogo abierto. Solo decide los filtros; la hoja ya no lo muestra (diseño 14/12). `FISCALIZACION` y `CONSULTAS` dicen «Aviso» si se nombran: la app no ofrece ninguna de las dos (INI-39) |
| `target` | sí | Pantalla destino (`NotificationTarget`). Uno desconocido se ignora |
| `detail` | sí | Párrafo extra en la hoja |
| `source` | sí | Se lee pero no se muestra: la línea de remitente salió con el diseño del 14/12 |

Errores: se decide por el status y nunca se muestra el `detail` de un `problem+json`.

| Status | Qué pasa en la app |
|---|---|
| 401 | El `AuthInterceptor` refresca o cierra la sesión, y el router lleva al login |
| 403 | Estado de error con «Iniciar sesión de nuevo». En el stream, se deja de reconectar |
| 5xx / sin red | Estado de error con «Reintentar»; en una página siguiente, aviso y «Reintentar» al final, sin perder lo cargado |
| Cuerpo con otra forma | Error de contrato: «La respuesta del servidor no tiene el formato esperado.» |
| `unread-count` falla | La campana dice 0 (pasa contra el mock de auth-service, que no lo tiene) |
| Marcar falla | Uno: vuelve a verse sin leer. Todas: aviso «No pudimos marcar tus notificaciones» |

## SSE: el stream en tiempo real

SSE (Server-Sent Events) es una respuesta HTTP normal que el servidor no cierra: va escribiendo
eventos de texto (`event:`, `id:`, `data:`, `retry:`) separados por una línea en blanco. No es un
websocket ni depende de HTTP/2: va en un solo sentido, del servidor a la app, y marcar como visto
sigue siendo un `PATCH`. No hace falta ningún paquete: `dio` lee la respuesta como stream
(`ResponseType.stream`) y `decodeSse` (`core/notifications/sse_decoder.dart`) la parte en eventos
según la especificación de HTML.

`NotificationsLive` (provider `keepAlive`) mantiene la conexión:

- **Abierta mientras haya sesión y la app esté en primer plano.** `NotificationsLiveScope`, montado
  en `bootstrap.dart`, escucha el ciclo de vida (`AppLifecycleListener`) y escribe
  `appForegroundProvider`. `inactive` (centro de control, llamada) no la corta.
- **Cada cambio de sesión, de identidad o de primer plano abre una conexión nueva sin
  `Last-Event-ID`.** El servidor responde `resync` y la app recarga la bandeja y el contador por
  REST: es la línea base que pide el contrato.
- **Reconecta sola** cuando el servidor cierra (máximo 30 minutos) o la red falla, con
  `Last-Event-ID` y la espera de `retry:` (5 s si no vino). Tras fallos seguidos espera el doble cada
  vez, hasta 5 minutos: contra el mock de dev (sin `/stream`) no martilla el gateway.
- **No reconecta** tras `session-closed` (sesión cerrada en el servidor), un 401/403, ni tras
  `replaced` (un sexto stream de la misma sesión desalojó a este). En `replaced` vuelve a conectar
  solo cuando la persona abre el Centro (`resume`).
- **Descarta repetidos por `id`**: el servidor reenvía algunos al reconectar. Recuerda los últimos
  500.
- **Cada aviso nuevo** se publica en `liveArrivalsProvider`, y las bandejas abiertas lo suman arriba
  si pasa su filtro; el contador se vuelve a pedir medio segundo después del último.
- **Una conexión sin ningún byte en 45 s se da por muerta** (el latido `:hb` llega cada 20 s). Lo
  vigila `dio` con un `receiveTimeout` propio del stream: el de la app (20 s) aplica también entre
  trozos de una respuesta en stream y la cortaría con cada latido.
- Un aviso del stream que no se puede leer no corta la conexión: se trata como `resync`.

## Piezas

El buzón vive en **`lib/core/notifications/`** y no en la feature: lo leen el Centro, la campana del
Inicio y el listener de push, y una feature no puede importar otra.

- `NotificationsApi` — retrofit: lista, contador y los dos `PATCH`. Devuelve `dynamic`.
- `NotificationDto` — escrito a mano y estricto con los campos obligatorios; los cuatro nuevos son
  opcionales y un texto en blanco cuenta como ausente.
- `InboxNotification` — freezed, Dart puro, con `isRead` derivado de `viewedAt`.
- `InboxFilter` — `unreadOnly`, `category` y `query` (recortada y a lo sumo 100 caracteres). Es la
  clave de la bandeja; `matches` imita al servidor para los avisos del stream.
- `InboxPage` — lo cargado, la página siguiente, si hay más y el error de la última.
- `NotificationsSource` — `ApiNotificationsSource` (nunca lanza) y `EmptyNotificationsSource`, solo
  con `USE_FAKE_AUTH`.
- `NotificationsStream` — `DioNotificationsStream` abre el stream y traduce cada evento a una
  `LiveSignal`.
- `NotificationTarget` — el vocabulario de `target`. Qué ruta abre cada uno lo decide
  `NotificationsRoutes.targetRoute`, según el perfil activo.

En la feature quedan la pantalla, la hoja, el buscador y los filtros (`inbox_filters.dart`),
`NotificationsLiveScope` y `notification_format.dart` (grupo de fecha, hora relativa, nombres de
categoría e icono).

## Estados

- `unreadNotificationCountProvider` — `AsyncNotifier<int>` con `unread-count`, `keepAlive`, sin
  reintento automático. `unreadNotificationsProvider` lo baja a un `int` (0 mientras no se sabe).
  Abrir un aviso le resta uno y «Marcar todas» lo deja en cero sin volver a preguntar.
- `notificationInboxProvider(filter)` — `AsyncNotifier<InboxPage>` por filtro, `autoDispose`:
  `loadMore`, `markViewed` (se ve leído enseguida y se revierte si el servidor no lo acepta) y
  `markAllViewed`.
- `notificationsLiveProvider` — `LiveStatus`: `idle`, `connecting`, `open`, `waiting`, `closed`,
  `replaced`, `failed`.

Los tres **observan la identidad de la sesión**: otro perfil, otra cuenta o el cierre de sesión los
vuelve a pedir. Sin sesión no piden nada. El Centro vuelve a pedir el contador al entrar, y un push
con la app abierta recarga contador y bandeja (`PushForegroundListener`).

## Rutas

| Ruta | Pantalla |
|---|---|
| `/notificaciones` | `NotificationCenterScreen`. Con `?aviso=<id>` abre la hoja de ese aviso |
| `/notificaciones/preferencias` | `NotificationPreferencesScreen` |
| `/empresa/personas?vista=solicitudes` | Personas y accesos abierta en Solicitudes: el destino de `COMPANY_ACCESS_REQUESTS` |
| `/empresa/personas` | Personas y accesos: `MY_COMPANIES` y `COMPANY_INVITATIONS` con el perfil de empresa |
| `/perfil/empresas?vista=requests` | Empresas en Solicitudes: `COMPANY_INVITATIONS` con el perfil de persona |
| `/perfil/domicilio` | Domicilio fiscal: `TAX_ADDRESS`, en los dos perfiles |
| `/perfil/seguridad/sesiones` | Dispositivos y sesiones: `ACTIVE_SESSIONS` (aviso de dispositivo nuevo) y `SECURITY`, en los dos perfiles |
| `/facturas?pestana=recibidas` | Facturas en Recibidas: `RECEIVED_INVOICES`, en los dos perfiles. Solo con `FACTURACION` |
| `/facturas` | Facturas en Emitidas: `RECEIVED_WITHHOLDINGS`, en los dos perfiles. Solo con `FACTURACION` |

## Decisiones de diseño

- **Filtros del diseño, en el servidor.** Buscador, «Sin leer» y las categorías Obligaciones,
  Seguridad, Empresas y Educativo, como en el prototipo, sin «Facturación» ni «Consultas» (fuera de
  esta entrega). Las demás categorías del backend se ven en la lista sin filtro propio (decidido con
  Ezequiel el 2026-11-17). Cada cambio pide otra bandeja: con paginación, filtrar en el teléfono solo
  vería lo ya cargado. El buscador espera 400 ms tras la última tecla.
- **El buscador del servidor no ignora acentos**: «declaracion» no encuentra «Declaración». El
  prototipo sí los ignoraba. Si molesta, es un pedido a backend.
- **«N resultados» solo cuando ya no hay más páginas**: la lista no trae total. Antes de eso la línea
  solo ofrece «Limpiar filtros».
- **Abrir un aviso lo marca como visto**, como en el prototipo. Desde el diseño del 14/12 la hoja no
  tiene «Marcar como leída» (INI-37 la había dejado solo para cerrar) ni «Guardar comunicación»: la
  única acción es «Ir a la pantalla», y sin destino la hoja va sin pie.
- **La hoja es simple** (diseño 14/12): solo el título en negrita, el texto en peso normal y el
  detalle. Sin la línea de categoría, hora y remitente.
- **La pieza de cada aviso es sólida**, como las alertas del portal. El diseño la pinta con el tono
  del aviso (azul, verde, amarillo o rojo), pero backend no manda el tono: todas van en azul, y las
  de `SEGURIDAD` con el escudo (Ezequiel, 2026-12-14). El campo `tone` está pedido en APLICACION-84,
  punto 6.
- **Vacíos del diseño** (INI-38): sin avisos, «Sin notificaciones» / «No hay mensajes en esta
  categoría.»; con filtros, solo «No hay notificaciones con estos filtros» y **Limpiar filtros**.
- **«Ir a la pantalla» solo si la app tiene esa pantalla para el perfil activo.** Quedan sin destino
  las firmas pendientes (firmar está apagado, INI-39), el propio aviso, lo de empresa con el perfil
  de persona y el expediente de la persona. `OBLIGATION_DETAIL` no dice qué obligación es: abre la
  Cartelera.
- **Los avisos de tax-payer del 2026-11-26** (`../docs/app-notifications-mobile.md`: invitaciones,
  solicitud aprobada o rechazada, domicilio fiscal) no traen endpoints nuevos, solo `target`:
  - `COMPANY_INVITATIONS` (invitación recibida o cancelada, solicitud rechazada) abre Empresas en
    Solicitudes, donde están «Invitaciones recibidas» y «Solicitudes enviadas». Con el perfil de
    empresa, Personas y accesos.
  - `MY_COMPANIES` sigue abriendo Empresas con el perfil de persona (solicitud aprobada). En la
    bandeja de la empresa llega con una invitación aceptada o rechazada, y ahí abre Personas y accesos:
    una lista de empresas no tiene sentido dentro de una empresa (Ezequiel, 2026-11-26).
  - `TAX_ADDRESS` (nuevo) abre el domicilio fiscal de quien tiene la sesión, persona o empresa.
  - No llegan mientras Kafka siga apagado en tax-payer (`backend-pendientes.md`, 15.8).
- **Los avisos de core-facturador (2026-12-16)**, factura o nota recibida y retención de IVA recibida,
  abren la lista y no el documento, porque el contrato no trae su id; el texto del aviso dice el número.
  La retención abre Emitidas: el proveedor ve el comprobante desde la factura que emitió.
- **Las páginas se piden al acercarse al final** (a 400 px), sin botón «Cargar más».
- **«Marcar todas» tiene tope de ancho** en el encabezado: con la letra al 160 % en 320 px pasa a dos
  líneas en vez de empujar el título.
- **El grupo de fecha se calcula de `createdAt`** contra la fecha local del teléfono: Hoy, Ayer, Esta
  semana (hasta 6 días) y Anteriores. La pantalla recibe `clock` para que los tests fijen la hora.
- **El detalle es una hoja**. Un push
  llega con `?aviso=<id>`, que abre la hoja si el aviso está en la primera página; si no, «No
  encontramos ese aviso.».
- **Nada se guarda en el dispositivo.** Las respuestas llegan con `no-store` porque son datos
  personales.
- **Las preferencias escriben directo en `AppPreferences`, sin notifier propio**, con
  `ListenableBuilder` (el provider devuelve el `ChangeNotifier`). Siguen usando
  `NotificationCategory`, que no es la categoría de un aviso del Centro.
- **Preferencias como el diseño del 21/11** (INI-31 a INI-33): arriba, «Todas las notificaciones
  llegan a tu bandeja de **Notificaciones**. Aquí eliges cuáles te avisan también en el teléfono.», y
  los cuatro interruptores. Sin «N de 5 activas», sin el aviso de todas apagadas y sin la nota de
  seguridad en «usted».

## Fuera de alcance

- **Push con Firebase**: backend no lo envía todavía (el emisor es un NoOp).
- **Que las preferencias filtren lo que manda el backend**: las categorías de las preferencias no
  coinciden con las del Centro.
- **Probarlo en dev**: el servicio no estaba desplegado al integrarlo (2026-11-17). Solo en dev
  llegan avisos (por Kafka): onboarding de persona terminado, empresa activada y solicitud de acceso
  a una empresa.

## Tests de la ampliación

| Archivo | Qué cubre |
|---|---|
| `test/core/notifications/notifications_source_test.dart` | El mapeo con y sin los campos nuevos, valores desconocidos, los parámetros de la lista (sin filtros, con filtros, `q` recortada), el contador, los `PATCH`, 5xx/403/404 y el error de contrato |
| `test/core/notifications/sse_decoder_test.dart` | El lector de SSE: `retry`, eventos partidos entre trozos de red, una letra con acento partida, CRLF, `data` de varias líneas, eventos sin `data` y el `id` por evento |
| `test/core/notifications/notifications_stream_test.dart` | Los headers (`Accept`, `Last-Event-ID`), cada evento del servicio, el aviso ilegible, el 403, la conexión muerta y que cancelar corte la conexión |
| `test/core/notifications/notifications_live_test.dart` | Cuándo conecta, `resync`, avisos nuevos y repetidos, el filtro, la reconexión con `Last-Event-ID`, la espera creciente, 401/403, `session-closed`, `replaced` con `resume`, segundo plano y cierre de sesión |
| `test/core/notifications/notification_inbox_test.dart` | Paginación, error de una página, filtros del servidor, marcar uno (y revertir), marcar todas, sin sesión, el contador que falla, y `InboxFilter` |
| `test/core/router/notifications_routes_test.dart` | La ruta de cada `target` según el perfil |
| `test/features/notifications/presentation/notification_center_test.dart` | La pantalla: contador, grupos, abrir marca, la pieza sólida azul, la hoja sin línea de contexto ni «Marcar como leída» ni «Guardar comunicación», el detalle, «Ir a la pantalla», «Marcar todas» (y su fallo), filtros, buscador, vacío con filtros, paginación al hacer scroll, avisos del stream, 5xx, 403, `initialNotificationId`, preferencias, y 320 px con tipografía al 160 % |
| `test/features/notifications/presentation/push_foreground_listener_test.dart` | Que un push con la app abierta recargue contador y bandeja |
| `test/features/home/presentation/personal_home_test.dart` | Que la campana muestre el contador |

---

# Ampliación: notificaciones push

Entrega real con Firebase Cloud Messaging en Android e iOS (en iOS, FCM entrega a través de APNs).
Cada flavor tiene su proyecto Firebase; la configuración nativa está en la sección de flavors de
CLAUDE.md.

## Qué resuelve

Que el aviso llegue aunque la app esté cerrada, y que tocarlo lleve al aviso y no solo a la app.

## Contrato del mensaje

Lo que el backend tiene que mandar en el mensaje de FCM:

| Campo | Dónde | Qué hace la app |
|---|---|---|
| `notification.title` / `notification.body` | bloque `notification` | El sistema lo muestra con la app cerrada o en segundo plano; con la app abierta, el título va al SnackBar |
| `notificationId` | bloque `data`, string | Tocar la notificación abre el Centro con la hoja del aviso (`/notificaciones?aviso=<id>`). Sin él, o vacío, abre el Centro |

La clave `notificationId` está fijada en `PushMessage.idKey`. **El payload no lleva datos fiscales**:
pasa por Google y Apple y se ve en la pantalla bloqueada. El detalle se pide autenticado.

## Piezas

| Archivo | Rol |
|---|---|
| `core/push/push_service.dart` | Abstracción, y `DisabledPushService` para cuando Firebase no arranca |
| `core/push/firebase_push_service.dart` | Implementación sobre `firebase_messaging` y el mapeo `RemoteMessage → PushMessage` |
| `core/push/push_providers.dart` | `pushServiceProvider` y `pushLaunchProvider` (la notificación que abrió la app) |
| `core/router/app_router.dart` | `PushNavigator`: decide a dónde lleva una notificación tocada |
| `features/notifications/presentation/widgets/push_foreground_listener.dart` | SnackBar con la app abierta, y recarga del Centro |

## Los tres caminos

| Estado de la app | Qué muestra | Qué pasa al tocar |
|---|---|---|
| Abierta | SnackBar con el título; "Ver" solo si se puede abrir el aviso | "Ver" apila el aviso |
| En segundo plano | Notificación del sistema | `onMessageOpenedApp` → apila el aviso sobre donde estaba |
| Cerrada | Notificación del sistema | `getInitialMessage` en `bootstrap()`; el splash la abre al terminar, con el Inicio debajo |

Probados los tres en un iPhone 14 Pro Max (iOS 26.6) y en un emulador Android 17 con Google Play.

## Decisiones de diseño

**Un aviso solo se abre con una sesión lista**: iniciada, con el onboarding terminado y "Mantente al
día" respondida (`PushNavigator.canOpen`). Si no, el guard sacaría al usuario de donde estaba —a mitad
del login, del onboarding—. El aviso no se pierde: queda en el Centro. La notificación de arranque se
descarta en ese caso en vez de abrirse después del login, cuando ya sería una navegación que nadie
pidió.

**Con la app abierta, SnackBar y no notificación del sistema.** Ni Android ni iOS muestran nada con la
app en primer plano. Mostrarlo como notificación del sistema exigiría `flutter_local_notifications`;
el usuario ya está mirando la app.

**Encender una categoría en Preferencias pide el permiso del sistema**, y solo se guarda si queda
concedido. Es el único camino de vuelta para quien eligió "Ahora no": antes la pantalla guardaba el
interruptor sin pedirlo, y el usuario creía haber activado avisos que nunca le iban a llegar.

**El permiso que se pierde al reinstalar.** En iOS, desinstalar borra el permiso del sistema pero no
el Keychain, donde vive "ya respondió". Al arrancar, `AppPreferences.reconcileNotificationPermission`
vuelve a mostrar "Mantente al día" si el usuario había activado categorías y el sistema dice que el
permiso nunca se pidió. A quien eligió "Ahora no" no se le vuelve a preguntar.

**`PushNavigator` no se lee desde el router.** Depende del router, y Riverpod 3 rechaza el ciclo aunque
la lectura sea dentro de un callback. Por eso el splash arma su propio `PushNavigator` y `SeniatApp`
crea el provider con `ref.listen` desde el primer frame: si nadie lo creara, un toque con la app en
segundo plano no llevaría a ningún lado, sin error.

## Fuera de alcance

- **Registrar el token en el backend.** Hoy solo se escribe en el log de debug (`[push] token: …`). Va
  cuando exista el endpoint de dispositivos.
- **Borrar el token al cerrar sesión**, por lo mismo.
- **Huawei sin Google Play Services**: no recibe FCM.
- **Avisos de otro perfil.** El Centro pide confirmar el cambio de perfil antes de abrir un aviso de
  otro perfil; desde una notificación push el aviso se abre directo. Queda pendiente decidir si push
  tiene que pasar por la misma confirmación.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/core/push/push_test.dart` | El mapeo de `RemoteMessage`, el push deshabilitado sin Firebase y que la notificación de arranque se entregue una vez |
| `test/core/router/app_router_test.dart` (grupo "notificaciones push") | Abrir el aviso o el Centro, no sacar al usuario sin sesión, no saltear el alta ni el onboarding, y la notificación de arranque tras el splash con el Inicio debajo |
| `test/features/notifications/presentation/push_foreground_listener_test.dart` | El SnackBar, "Ver" solo con sesión lista, y la recarga del Centro |
| `test/features/notifications/presentation/notification_center_test.dart` | Preferencias: encender pide el permiso, rechazado no guarda, bloqueado ofrece Ajustes, apagar no pide nada |
| `test/core/preferences/app_preferences_test.dart` | Volver a preguntar tras perder el permiso, y no insistir en los otros casos |
| `test/bootstrap_test.dart` | Que `SeniatApp` cree el navegador de push desde el arranque |

**Lo que no cubren**: la entrega real de FCM/APNs y los diálogos del sistema. Eso se verificó a mano
en dispositivo.
