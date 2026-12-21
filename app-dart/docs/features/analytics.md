# Feature: Medición de uso (Google Analytics)

## Que resuelve

Saber cómo se usa la app —qué pantallas se ven, en qué orden y dónde se abandona un flujo— sin
mandar a Google ningún dato que identifique a la persona. Usa Google Analytics 4 a través de
Firebase Analytics, sobre el mismo proyecto Firebase de cada flavor que ya usan el push y la
versión mínima.

Fase 1 (2026-12-08): solo **pantallas vistas**. Los eventos de negocio (ingreso, onboarding
terminado, activación de empresa…) llegan cuando se acuerde la lista.

## Endpoints que consume

No aplica: no hay backend propio. El SDK de Firebase manda los datos directo a Google.

## Modelo de datos

No hay DTO ni entities. Lo que sale hacia Google:

| Dato | Ejemplo | De dónde sale |
|---|---|---|
| `screen_view` con `firebase_screen` y `firebase_screen_class` | `/empresa/personas/:id` | `ScreenTracker`, con el **patrón** de la ruta |
| Eventos automáticos de Firebase | `first_open`, `session_start`, `app_update`, `os_update` | el SDK, sin código nuestro |
| Datos del dispositivo que el SDK agrega solo | modelo, sistema, versión de la app, país por IP | el SDK |

Lo que **no** sale, a propósito:

- **La URL real de la pantalla.** Hay rutas con un id en el camino (`/empresa/personas/:id`) y con
  el RIF en la query (`/empresa/sin-activar?rif=…`); se manda el patrón (`/empresa/personas/:id`,
  `/empresa/sin-activar`), que sale de las rutas declaradas y nunca trae un dato del usuario. Lo cubre `screen_tracker_test.dart`, verificado por mutación.
- **Cédula, RIF, correo, usuario o nombre.** No hay `setUserId` ni `setUserProperty`.
  `AnalyticsService` no tiene un `logEvent(nombre, params)` libre: cada dato nuevo es un método con
  nombre propio, revisado al agregarlo.
- **Identificadores de publicidad.** Ni el ID de publicidad de Android ni el IDFV de iOS, sin
  personalización de anuncios. Los permisos `AD_ID` y `ACCESS_ADSERVICES_*` se quitan del manifest.

## Encendido por flavor

| Flavor | ¿Manda datos? | Proyecto Firebase |
|---|---|---|
| `dev` | **No, nunca** | `app-contribuyente-dev` |
| `staging` | Sí | `app-contribuyente-staging` |
| `prod` | Sí | `app-contribuyente` |

El apagado tiene dos mitades, y hacen falta las dos:

1. **Nativa:** `firebase_analytics_collection_enabled=false` (manifest de Android) y
   `FIREBASE_ANALYTICS_COLLECTION_ENABLED=NO` (`Info.plist`). La recolección arranca apagada en los
   tres flavors, también en el instante antes de que corra Dart.
2. **Dart:** `AppConfig.analyticsEnabled` es `const` y vale `true` solo si el `FLAVOR` del JSON es
   `staging` o `prod` **y** coincide con el flavor nativo (`--flavor`). `bootstrap()` llama a
   `AnalyticsService.start()` antes del primer frame, que hace
   `setAnalyticsCollectionEnabled(AppConfig.analyticsEnabled)`. Ese valor queda guardado en el
   teléfono y gana sobre el manifest, por eso en `dev` se llama con `false` y no se omite.

Si Firebase no se inicializó, `analyticsServiceProvider` da `DisabledAnalyticsService` y nada se
manda; la app funciona igual.

## Estados

No hay notifier ni UI. El servicio no tiene estado propio más allá de la última pantalla
registrada en `ScreenTracker` (para no repetirla).

## Rutas

No agrega rutas. Mide todas las del router, públicas y con sesión.

## Configuración nativa

`android/app/src/main/AndroidManifest.xml`:

| Clave / permiso | Valor | Por qué |
|---|---|---|
| `firebase_analytics_collection_enabled` | `false` | apagado nativo; Dart lo enciende en staging y prod |
| `google_analytics_adid_collection_enabled` | `false` | sin ID de publicidad |
| `google_analytics_default_allow_ad_personalization_signals` | `false` | sin anuncios personalizados |
| `google_analytics_automatic_screen_reporting_enabled` | `false` | en Flutter toda pantalla sería `MainActivity` |
| `com.google.android.gms.permission.AD_ID` | `tools:node="remove"` | llega por Firebase; no se usa |
| `android.permission.ACCESS_ADSERVICES_AD_ID` / `_ATTRIBUTION` | `tools:node="remove"` | Privacy Sandbox; no se usa |

`ios/Runner/Info.plist`: `FIREBASE_ANALYTICS_COLLECTION_ENABLED`,
`FirebaseAutomaticScreenReportingEnabled`, `GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS`
y `GOOGLE_ANALYTICS_IDFV_COLLECTION_ENABLED`, las cuatro en `NO`.

Verificado en los artefactos el 2026-12-08: manifest fusionado del APK `dev` (`aapt2 dump
xmltree`) sin `AD_ID` ni `ACCESS_ADSERVICES_*`, sin componentes exportados nuevos; `Info.plist` del
`.app` de simulador con las cuatro claves en `false`.

## Decisiones de diseno

- **Escuchar al `routerDelegate` y no un `FirebaseAnalyticsObserver`.** El observer se cuelga de
  un `Navigator`: no ve los `go` del guard ni las pestañas del Inicio, que viven en navegadores
  anidados del `StatefulShellRoute`. El delegate ve todo, igual que el `trackEntry` del router.
- **El patrón y no la ubicación.** `RouteMatchList.fullPath` da el patrón; para una pantalla
  apilada con `push` se toma el de su `ImperativeRouteMatch`. Una ruta inexistente (pantalla de
  error de go_router) no se mide.
- **`screenClass` igual al nombre.** Sin ella Firebase pone `Flutter` / `FlutterViewController` y
  todas las pantallas se ven iguales en el informe de clases.
- **Sin `logEvent` genérico.** Ver «Modelo de datos».
- **`dev` apagado en vez de un proyecto aparte para pruebas.** Para ver eventos en vivo se usa
  una build de `staging` con DebugView (abajo).
- **IDFA en iOS.** El plugin, por SwiftPM, enlaza el producto `FirebaseAnalytics`, que puede leer
  el IDFA. La app no pide permiso de rastreo (ATT), así que iOS le devuelve ceros. Usar
  `FirebaseAnalyticsCore` (sin IDFA) exige la variable de entorno `FIREBASE_ANALYTICS_WITHOUT_ADID`
  en cada build —Xcode, `make`, CI—, y un build sin ella volvería al producto completo sin avisar.
  Queda como decisión pendiente si App Review lo objeta.

## Ver los eventos en vivo (DebugView)

Con una build de **staging** (dev no manda nada):

- Android: `adb shell setprop debug.firebase.analytics.app com.dlink.seniat.staging`, abrir la app;
  para apagarlo, `adb shell setprop debug.firebase.analytics.app .none.`.
- iOS: en el scheme de staging, argumento de arranque `-FIRDebugEnabled`.

Los eventos aparecen en *Firebase → app-contribuyente-staging → Analytics → DebugView*. Los
informes normales tardan hasta 24 h.

## Fuera de alcance

- Eventos de negocio: esperan la lista acordada (fase 2).
- Consentimiento dentro de la app y texto de la política de privacidad: decisión de SENIAT.
- Formularios de privacidad de App Store Connect y Google Play: se actualizan antes de la primera
  entrega que encienda la medición en una tienda.
- Crashlytics: es otro paquete y otra decisión.

## Tests

- `test/core/analytics/screen_tracker_test.dart`: patrón en vez de RIF, id y query (verificado
  por mutación: con `uri` en lugar de `fullPath` fallan dos tests), `push`/`pop`, pestañas del
  shell, sin repetidos y sin rutas de error.
- `test/core/analytics/analytics_service_test.dart`: `start` enciende o apaga según el flavor,
  apagado no registra, un error de Firebase no sale del servicio, sin Firebase el provider da el
  servicio apagado.
- `test/core/config/app_config_test.dart`: `analyticsEnabled` es `false` sin flavor nativo.

No cubren: que Google reciba los datos (se ve en DebugView), ni el comportamiento nativo de las
claves del manifest y el `Info.plist` (se verificaron en los artefactos, no en tests).
