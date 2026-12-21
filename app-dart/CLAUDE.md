# CLAUDE.md — Reglas del proyecto SeniatApp

Este archivo es la fuente de verdad para cualquier persona o agente que escriba código en este
repositorio. Si algo acá contradice un hábito propio, manda este archivo.

- **App:** SeniatApp
- **Bundle / application id base:** `com.dlink.seniat`
- **Plataformas:** Android e iOS **únicamente**. No agregar web, macOS, Linux ni Windows.
- **Equipo:** un solo desarrollador. La regla que gobierna todo: **simplicidad mantenible antes que
  ceremonia arquitectónica**.
- **Idioma:** documentación y comentarios en español. Código, identificadores, nombres de archivo,
  ramas y mensajes de commit en inglés.

---

## 1. Toolchain

Flutter se maneja **siempre** con [fvm](https://fvm.app). La versión está fijada en `.fvmrc`.

```bash
fvm flutter <cmd>     # nunca `flutter` pelado
fvm dart <cmd>        # nunca `dart` pelado
```

Versión fijada: **Flutter 3.47.0** (stable) · Dart 3.13.0.

Si ves un comando sin `fvm` en un script, un hook o el README, es un bug.

**Excepción, en CI:** `.gitlab-ci.yml` no instala fvm (agregaría minutos sin aportar nada: no hay
varios SDK que alternar) y llama a los targets del Makefile con `FLUTTER=flutter DART=dart`. Lo que
**sí** se respeta es la fuente de verdad: `tool/ci/flutter_sdk.sh` lee la versión de `.fvmrc` y
clona ese Flutter. No hay ninguna versión hardcodeada. Si cambiás `.fvmrc`, el CI cambia con él.

---

## 2. Versiones de paquetes — LEER ANTES DE ACTUALIZAR

⚠️ **No corras `fvm flutter pub upgrade --major-versions` a ciegas.** Este set de versiones está
elegido a mano porque el ecosistema de codegen tiene un conflicto real en la cadena de `analyzer`:

- `freezed` 3.2.5 (última estable) exige `analyzer >=9.0.0 <11.0.0`
- `riverpod_generator` 4.0.8 (última) exige `analyzer ^13.0.0`
- → **no resuelven juntos.** La única forma de tener ambos "al día" es `freezed 4.0.0-dev.3`,
  un prerelease, y se decidió no meter prereleases en un proyecto productivo.

Cadena de pins que se deriva de eso:
`riverpod_generator 4.0.3` → pinea `riverpod_annotation 4.0.2` → pinea `riverpod 3.2.1` →
topa `flutter_riverpod` en `3.3.1`.

| Paquete | Versión | Por qué está clavado ahí |
|---|---|---|
| `flutter_riverpod` | ^3.3.1 | tope impuesto por `riverpod 3.2.1` |
| `riverpod_annotation` | 4.0.2 | **pin exacto**: lo exige `riverpod_generator 4.0.3` |
| `riverpod_generator` | 4.0.3 | **pin exacto**: última que acepta `analyzer ^9` |
| `freezed` | ^3.2.5 | última estable; exige `analyzer <11` |
| `freezed_annotation` | ^3.1.0 | par de `freezed` 3.2.5 |
| `json_serializable` | ^6.13.0 | 6.13.1+ exige `analyzer >=10` → rompe |
| `json_annotation` | ^4.11.0 | `json_serializable 6.13.0` exige `<4.12.0` |
| `build_runner` | ^2.15.1 | 2.16.0 exige `analyzer >=13.3` → rompe |
| `dio` | ^5.11.0 | |
| `retrofit` / `retrofit_generator` | ^4.10.0 / ^10.2.8 | |
| `go_router` | ^17.5.0 | |
| `flutter_secure_storage` | ^11.0.0 | |
| `very_good_analysis` | ^10.3.0 | |
| `mocktail` | ^1.0.5 | |
| `camera` | ^0.12.0+2 | preview en vivo de prueba de vida y foto facial |
| `image_picker` | ^1.2.3 | solo galeria/archivos; las capturas van por `camera` |
| `biometric_signature` | 13.3.0 | **pin exacto**: llave P-256 del ingreso biométrico en Secure Enclave / Keystore, detrás de `DeviceKeyService` (`core/device/device_key_service.dart`). Aprobado por Ezequiel el 2026-11-24. Un solo autor: código nativo revisado a mano (sin red ni logs; solo `USE_BIOMETRIC`). Trae `Package.swift` en `ios/`. En Android arrastra `androidx.biometric 1.4.0-alpha05`, que gana sobre la de `local_auth` |
| `local_auth` | ^3.0.2 | biometria nativa. API 3.x: parametros planos, no `AuthenticationOptions` |
| `permission_handler` | ^13.0.1 | permisos de camara, galeria, notificaciones y enlace a Ajustes |
| `crypto` | ^3.0.6 | firma HMAC-SHA256 de `external-bridge-service`. Ya era transitiva |
| `device_info_plus` | ^13.3.0 | modelo y sistema del telefono para el `device` del `signin` (sesiones activas y aviso de dispositivo nuevo), detrás de `DeviceIdentityService` (`core/device/device_identity_service.dart`). Aprobado por Ezequiel el 2026-11-26. No depende de `analyzer`; trae `Package.swift` en `ios/`. Sin permisos de Android |
| `package_info_plus` | ^10.2.2 | version de la app para el mismo `device`. Aprobado por Ezequiel el 2026-11-26. No depende de `analyzer`; trae `Package.swift` en `ios/` |
| `flutter_localizations` | SDK | textos de Material en español (calendario, "Cancelar"). Viene con Flutter: fija `intl` y no toca `analyzer`. El idioma se fija en `es_VE` en `SeniatApp` |
| `firebase_core` / `firebase_messaging` | ^4.15.0 / ^16.7.0 | push notifications (FCM; APNs en iOS via FCM). No dependen de `analyzer`. Traen `Package.swift` |
| `firebase_remote_config` | ^6.7.0 | versión mínima forzada (`core/app_update/`, ver `docs/features/app-update.md`). Aprobado por Ezequiel el 2026-12-04. Es del mismo lanzamiento que `firebase_core` 4.15.0: la 7.x exige `firebase_core` 5. No depende de `analyzer`; trae `Package.swift` en `ios/`. Sin permisos de Android |
| `firebase_analytics` | ^12.6.0 | medición de uso (GA4), detrás de `AnalyticsService` (`core/analytics/`, ver `docs/features/analytics.md`). Pedido por SENIAT; aprobado por Ezequiel el 2026-12-08. Es del mismo lanzamiento que `firebase_core` 4.15.0: la 12.6.1 exige `firebase_core` 4.15.1 y la 13.x, `firebase_core` 5. No depende de `analyzer`; trae `Package.swift` en `ios/`. Trae los permisos `AD_ID` y `ACCESS_ADSERVICES_*`, que el manifest quita; sin componentes exportados |
| `pdf` | ^3.13.1 | comprobante de RIF en PDF. Dart puro, sin código nativo; no depende de `analyzer` |
| `printing` | ^5.15.1 | muestra en pantalla el mismo PDF de facturas, notas y proformas (`Printing.raster`, detrás de `PdfRasterizer`), para que la vista nunca difiera del PDF descargado. Aprobado por Teófilo el 2026-12-03. Mismo autor que `pdf`; no depende de `analyzer`; solo agrega `pdf_widget_wrapper`. Trae `Package.swift` en `ios/`. En Android no pide permisos y su componente no es exportado |
| `share_plus` | ^13.3.1 | hoja de compartir del sistema para "Descargar" (detrás de `FileShareService`). Trae `Package.swift` |
| `url_launcher` | ^6.3.3 | abre los enlaces `https` de los avisos del carrusel de Inicio (detrás de `ExternalLinkService`). Aprobado por Ezequiel el 2026-11-15. No depende de `analyzer`; `url_launcher_ios` trae `Package.swift` |
| `flutter_svg` | ^2.3.0 | pinta los iconos Lucide 0.487 del diseno (`AppIcon`, ver `tool/lucide_icons.py`). Dart puro, sin codigo nativo; trae `vector_graphics*` y no toca `analyzer` |
| `shared_preferences` | ^2.5.6 | marca «ya vio la bienvenida», detrás de `DeviceFlags` (`core/storage/device_flags.dart`). Aprobado por Ezequiel el 2026-11-20: en iOS el Keychain sobrevive a la desinstalación y la marca tiene que borrarse con la app. Nada sensible va ahí. No depende de `analyzer`; `shared_preferences_foundation` trae `Package.swift` en `darwin/` |
| `video_player` | ^2.14.1 | reproductor de los videos de ayuda (`assets/videos/ayuda/`). Aprobado por Ezequiel el 2026-11-22. No depende de `analyzer`; `video_player_avfoundation` trae `Package.swift` en `darwin/`. Exige Flutter >= 3.47.0 (iOS) |

Resolución efectiva verificada: **`analyzer 9.0.0`**, `riverpod 3.2.1`.

**Para subir versiones:** verificá primero en pub.dev la restricción de `analyzer` de *cada*
paquete de codegen y comprobá que la intersección no sea vacía. Después actualizá esta tabla en el
mismo commit. Nunca inventes números de versión ni asumas los que recordás: consultá pub.dev.

> **BCS es la unica excepcion a Swift Package Manager.** El SDK nativo 2.0.0 se instala como pod
> local y obliga a la integracion mixta SwiftPM + CocoaPods para iOS. Los otros plugins nativos
> conservan `Package.swift`. Para cualquier plugin nuevo, verificar soporte SwiftPM antes de agregarlo con
> `find ~/.pub-cache/hosted/pub.dev/<paquete>-<version> -name Package.swift`.
> Ojo: `local_auth_darwin` lo tiene en `darwin/`, no en `ios/` (`sharedDarwinSource: true`).

### Paquetes prohibidos

- **`get_it`** y cualquier otro service locator: la inyección de dependencias la resuelve **Riverpod**.
- **`dartz`, `fpdart`** o cualquier librería de `Either`: usamos `sealed class Result<T>` propio.
- Cualquier paquete que no esté en la tabla de arriba: **proponer y esperar confirmación antes de
  agregarlo**, justificando por qué no alcanza lo que ya está.

### API actual (no escribir código de versiones viejas)

- **freezed 3**: `@freezed abstract class X with _$X` para data classes;
  `@freezed sealed class X with _$X` para uniones. La sintaxis `@freezed class X with _$X` de
  freezed 2 ya no aplica.
- **Riverpod 3 con codegen**:
  ```dart
  @riverpod
  class AuthNotifier extends _$AuthNotifier {
    @override
    Future<AuthState> build() async { ... }
  }
  ```
  `Ref` **ya no es genérico**: se usa `Ref`, no `AuthNotifierRef`. `StateNotifier` está
  descontinuado — no usarlo.

---

## 3. Arquitectura

Clean Architecture liviana, **feature-first**.

```
lib/
  core/
    config/          # AppConfig (lee dart-define), flavors
    error/           # Failure (sealed), Result<T> (sealed)
    network/         # dio client, interceptors, mapeo de errores
    preferences/     # AppPreferences (flags no sensibles) sobre secure storage y DeviceFlags
    router/          # go_router + guards
    storage/         # wrapper de secure storage
    theme/           # ThemeData claro. No hay tema oscuro todavia
  features/
    <feature>/
      data/          # dtos, datasources, repository_impl
      domain/        # entities, repository abstracto
      presentation/  # screens, widgets, notifiers
  bootstrap.dart
  main_dev.dart
  main_staging.dart
  main_prod.dart
```

### Reglas no negociables

1. **`domain` es Dart puro.** No importa nada de `data`, nada de `package:flutter`, nada de `dio`,
   nada de Riverpod. Si necesitás importar Flutter en `domain`, el modelo está mal ubicado.
2. **Los DTO viven solo en `data`** y reflejan el JSON del backend tal cual es (nombres incluidos).
   Las **entities viven en `domain`** y reflejan el modelo de negocio.
3. **El mapeo DTO → entity ocurre en `data`**, típicamente en el `repository_impl` o en una extensión
   `toEntity()` sobre el DTO. **Nunca en la UI**, nunca en un notifier.
4. **Las excepciones de `dio` no salen de `data`.** Ningún `DioException` puede escapar hacia
   `domain` o `presentation`. La traducción a `Failure` pasa por un solo lugar: `ErrorInterceptor`.
5. **No crear clases `UseCase` que solo deleguen al repositorio.** Los notifiers de Riverpod llaman
   al repositorio directo. Un use case se justifica **solo** cuando combina varias fuentes o tiene
   lógica de negocio propia; en ese caso, documentá en el header del archivo por qué existe.
6. **Nada de dependencias entre features.** Si dos features necesitan lo mismo, sube a `core/`.
7. **`core/` no importa `features/`, con dos excepciones nombradas.** La infraestructura
   (`core/network`, `core/error`, `core/storage`, `core/session`, `core/config`, `core/theme`) no
   conoce ninguna feature: cuando necesita algo de una, lo declara como abstraccion y se lo inyectan
   (es el caso de `SessionRevoker`). Las dos excepciones son **puntos de composicion**, y son
   excepciones porque su trabajo es justamente ensamblar:
   - `bootstrap.dart`, que arma el `ProviderContainer` y cablea los overrides;
   - `core/router/app_router.dart`, que tiene que conocer las pantallas para poder rutearlas.

   Si te encontras importando una feature desde cualquier otro archivo de `core/`, la dependencia
   va al reves: define la abstraccion en `core` e inyectala desde `bootstrap.dart`.

### Interfaz de usuario

Las reglas completas están en **[docs/design-system.md](docs/design-system.md)**. Lo que no se
negocia:

1. **Ningún widget de pantalla define un color, un tamaño de fuente o un radio literal.** Todo sale
   de `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius` y `AppSizes`. Un `Color(0xFF...)` en una
   pantalla es lo que hace que después el modo oscuro se vea roto y que cambiar la marca sea una
   cacería de hexadecimales.
2. **Las pantallas usan los componentes de `core/widgets/`**, no `FilledButton` ni `TextFormField`
   crudos. Si te falta una variante, se agrega al componente; así no aparecen diferencias de 2px
   entre pantallas hechas en semanas distintas.
3. **Un componente se crea cuando lo necesitan dos pantallas**, no antes. Lo específico de una
   feature vive en `features/<feature>/presentation/widgets/` y se promueve a `core/` cuando aparece
   el segundo uso.
4. **Las pantallas no navegan solas.** Reciben callbacks y el router decide los destinos. Eso las
   hace montables en un test sin router y mantiene el mapa de navegación en un solo archivo.
5. **El texto que lee el usuario lleva acentos.** Los comentarios del código están en ASCII, pero
   "Iniciar sesión" y "contraseña" son contenido: sin acento son un error de ortografía visible en la
   app. Se puede chequear con `grep -rnE "'[^']*(sesion|contrasena|conexion)" lib`.
6. **Toda pantalla tiene que sobrevivir a tipografía grande y a un teléfono chico.** El contenido va
   dentro de un scroll y las filas de texto usan `Wrap` o `Flexible`. Hay tests que lo verifican con
   `textScaleFactor` 1.6 y 320px de ancho.
7. **El diseño manda: es el prototipo v3 en `../SeniatApp-03-11/src/app/v3`** (rediseño de
   2026-11-03, spec `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`). Las pantallas
   existentes se rediseñan en su lugar, no se duplican; las que el diseño no trae se adaptan a su
   lenguaje. Lo que el diseño pide y el backend no da se simula y se anota en
   [docs/redesign-v3-backend-gaps.md](docs/redesign-v3-backend-gaps.md). El PDF del comprobante de
   RIF queda como está: lo cuida `tax_id_receipt_frozen_test.dart`. Ver
   [docs/design-system.md](docs/design-system.md).

### Errores

```dart
sealed class Failure { ... }
// NetworkFailure, ServerFailure, UnauthorizedFailure, ValidationFailure, UnknownFailure

sealed class Result<T> { ... }
// Success<T>, Error<T>
```

Se consumen con **pattern matching** de Dart 3 (`switch` exhaustivo). Sin `Either` externo, sin
`fold()`, sin `dartz`. Si agregás una variante de `Failure`, el compilador te va a señalar todos los
`switch` que hay que completar: eso es intencional, completalos.

`mapDioException` (en `core/error/error_mapper.dart`) es el **único** lugar donde se interpreta una
excepción de `dio`. El `ErrorInterceptor` la adjunta al `DioException`, y la capa `data` la recupera
con `failureFrom(e)`. Si te encontrás mirando un `statusCode` fuera de ese archivo, algo se rompió.

### Capa de red

**El contrato de un endpoint no se deduce ni se inventa.** Antes de escribir un DTO o un
`DataSource`, leer **[docs/backend-api.md](docs/backend-api.md)**: ahí está dónde publica el equipo
de backend la documentación (una colección Bruno en
https://seniat-api-docs-documentation.vercel.app/, que hay que extraer del HTML para leerla bien), la URL
del ambiente dev, y las diferencias reales entre lo documentado y lo desplegado — entre ellas que
**hay dos formatos de error distintos** según responda el gateway o el servicio.

El orden de los interceptors importa y está documentado en `buildDio`:
`Auth → Retry → Logging (solo debug) → Error`.

- **No hay refresh: el token es opaco** (backend, 2026-12-04). Un 401 cierra la sesión; cinco 401
  simultáneos comparten un único `forceLogout`. Hay un test que lo cubre, verificado por mutación.
- **`signin-switch` y `signin-back` invalidan el token anterior al responder.** Van dentro de
  `SessionController.rotatingToken` y marcados con `AuthInterceptor.rotatesFlag`; mientras dura la
  rotación, el resto de las requests espera el token nuevo. Una rotación nueva tiene que seguir el
  mismo camino, o sus requests vecinas cierran la sesión.
- **Cada respuesta con sesión viva trae el tiempo que le queda** (`X-Session-*`). `AuthInterceptor`
  lo pasa a `SessionExpiry`, y `SessionExpiryWatcher` avisa, cierra al vencer y explica el cierre
  (ver «Vencimiento de la sesión» en `docs/features/auth.md`). Un `Dio` nuevo con sesión tiene que
  recibir el `sessionExpiry` en `buildDio`, o sus respuestas no cuentan.
- **`POST /api/auth/logout` usa `buildBareDio()`**, nunca el cliente con `AuthInterceptor`: si no,
  su 401 dispararía el `forceLogout` que vuelve a llamarlo.
- **`RetryInterceptor` no reintenta POST por defecto.** Un POST repetido puede duplicar una
  operación de negocio. Si un endpoint POST es seguro de repetir, marcalo explícitamente con
  `RetryInterceptor.idempotentFlag` en `Options.extra`. Al revés, un `PUT` que **no** es inocuo de
  repetir —las escrituras del padrón auditan y renuevan el certificado en cada intento— se marca con
  `RetryInterceptor.noRetryFlag`, que gana sobre todo lo demás.
- **Nada navega a `/login` a mano ante un 401.** El interceptor llama a
  `SessionController.forceLogout()` y el router reacciona por `refreshListenable`.

---

## 4. Flavors y configuración

Tres flavors: `dev`, `staging`, `prod`.

- La configuración entra por `--dart-define-from-file` con un JSON por flavor en `config/`.
- **`config/*.json` está gitignorado.** Solo se versiona `config/dev.example.json`.
- Se lee **únicamente** desde `lib/core/config/app_config.dart`. Ningún otro archivo llama a
  `String.fromEnvironment` — si necesitás un valor nuevo, agregalo a `AppConfig`.
- `AppConfig.validate()` corre en `bootstrap()` y rechaza URL vacía, URL no-`https` y flavor
  desconocido. Falla al arrancar a propósito: un config mal inyectado tiene que doler ahí y no en
  el primer request.
- **`AppConfig.useFakeAuth` cruza el valor del JSON con el flavor**: aunque alguien ponga
  `USE_FAKE_AUTH: true` en `staging.json` o `prod.json`, devuelve `false`. Un login falso fuera de
  `dev` sería un agujero de seguridad y no puede depender de que el JSON esté bien escrito.
- Cada flavor tiene su propio application id / bundle id (`.dev`, `.staging`, prod sin sufijo) y su
  propio nombre visible, para tener las tres instaladas a la vez.
- **Android usa Kotlin DSL** (`android/app/build.gradle.kts`). Es lo que genera Flutter 3.47; no
  convertir a Groovy. El nombre visible sale de `resValue("string", "app_name", ...)` por flavor,
  y el manifest usa `@string/app_name`.
- iOS usa build configurations `<Debug|Release|Profile>-<flavor>` (nomenclatura que Flutter exige)
  + un scheme compartido por flavor. Los cambios al `project.pbxproj` se hacen con
  **`make ios-flavors`** (script `tool/ios_flavors.rb`), **no** a mano en Xcode. El script es
  idempotente: reaplicalo después de un `flutter create`, de agregar un target o de una migración
  de Xcode. El nombre visible sale de `DISPLAY_NAME`, que el `Info.plist` referencia como
  `$(DISPLAY_NAME)`.

- **Cada flavor tiene su propio proyecto Firebase** (`app-contribuyente-dev`,
  `app-contribuyente-staging`, `app-contribuyente`), para que una prueba nunca le llegue a un
  usuario real. La configuracion es nativa, no Dart: Android lee `android/app/src/<flavor>/google-services.json`
  (plugin `com.google.gms.google-services`) e iOS copia `ios/config/<flavor>/GoogleService-Info.plist`
  dentro del `.app` con la fase **Copy Firebase config**, que crea `make ios-flavors` y que corta el
  build si falta el flavor o si el `BUNDLE_ID` del plist no coincide con el del build. Estos archivos
  no son secretos (identifican el proyecto, no autorizan a enviar) y se versionan: el CI los necesita
  para compilar. Lo que **si** es secreto —la llave `.p8` de APNs y el JSON de cuenta de servicio
  `*-firebase-adminsdk-*.json`— no entra nunca al repo.
- **Las API keys de Firebase están restringidas** desde el 2026-12-14 (SEG-APP-005-01): en Android,
  paquete + SHA-1; en iOS, bundle id; y en las dos, solo las APIs de los SDK que usa la app. Un
  `flutter run` en Android firma con la llave debug de cada máquina: si su SHA-1 no está en la key
  del ambiente, la app abre pero no recibe push ni Remote Config (403 de Firebase Installations).
  Ante ese síntoma, o cuando alguien empieza a trabajar en el repo, seguí
  [docs/firebase-api-keys.md](docs/firebase-api-keys.md). Un SDK de Firebase nuevo puede necesitar
  sumar APIs a las seis keys, y una publicación en Play, la SHA-1 de Play App Signing.

Identidad de cada flavor, verificada en los artefactos:

| Flavor | Application id / bundle id | Nombre visible |
|---|---|---|
| `dev` | `com.dlink.seniat.dev` | SeniatApp |
| `staging` | `com.dlink.seniat.staging` | SeniatApp |
| `prod` | `com.dlink.seniat` | SeniatApp |

---

## 5. Seguridad

- **Cero secretos hardcodeados y cero secretos en archivos versionados.** Todo lo sensible vive en
  el backend. Si algo parece necesitar una API key en el cliente, la respuesta es un endpoint en el
  backend.
- **Los tokens van exclusivamente en `flutter_secure_storage`** (Keychain en iOS,
  EncryptedSharedPreferences en Android). **Nunca** en `SharedPreferences`, nunca en un archivo,
  nunca en memoria estática global.
- **El `Authorization` se redacta en los logs.** El `LoggingInterceptor` corre solo en debug.
- Android: `usesCleartextTraffic="false"`. iOS: **sin excepciones de ATS**. No agregar
  `NSAllowsArbitraryLoads` ni para "probar rápido".
- Release siempre con `--obfuscate --split-debug-info`. Los símbolos van a `build/symbols` en
  los `build-apk-staging` y `build-apk-prod` sueltos, y a
  `../releases/app-contribuyente-mobile/v<version>/symbols/<flavor>/` en las entregas a QA.
- **El código de demostración no puede llegar al binario de release.** Fakes, credenciales demo,
  atajos de emulador y textos "Demo: ..." van detrás de una **constante** que el compilador AOT
  resuelve: `AppConfig.useFakeAuth` (const), `AppConfig.demoCodeIncluded` o `kDebugMode`, siempre
  **primero** en la condición (`AppConfig.demoCodeIncluded && ref.watch(...)`). Un getter o un
  provider solo apagan la rama, pero sus textos quedan en `libapp.so`, y el pentest de 2026-11 los
  encontró con `strings`. Se verifica sobre el APK release, no con tests: ver
  [docs/security-hardening-2026-11.md](docs/security-hardening-2026-11.md).
  Cualquier referencia al código demo fuera de esa constante lo retiene, y una comparación
  también cuenta: `x == OnboardingDemoSource.newUserFullName` sin la constante delante dejó
  «Mariana Salas» en el binario. Un repositorio simulado que todo ambiente construye retiene
  la clase completa, con sus datos. En release se le da otra implementación
  (`UnavailableAccountRecoveryRepository`).
- **Los APK release se compilan desde una ruta neutra**, `/private/tmp/seniatapp-build/app`
  (`NEUTRAL_BUILD_DIR` en el `Makefile`). Desde el repo, `libapp.so` lleva la ruta absoluta del
  `dart_plugin_registrant.dart`, con el usuario y el nombre del proveedor, y Flutter 3.47 no tiene
  opción para quitarla (SEG-MOV-010-01). No compiles un APK de entrega fuera de esos targets. iOS
  sigue compilando desde el repo.
- **Cada entrega pasa por `tool/check_release_artifact.py`** (SEG-APP-009-02, 005-04 y 008-02): lo
  corren los targets de compilación y de subida del `Makefile`, y cortan si el binario trae
  textos demo, artefactos de depuración, un dex que no pasó por R8, otro flavor, la API de otro
  ambiente, la firma debug o una firma que no esté en la lista de `signing-certs.json`.
  Si agregas un texto demo nuevo, súmalo a `FORBIDDEN_EVERYWHERE` en ese script; si agregas un
  componente exportado sin permiso, el chequeo lo va a frenar a propósito.
- **Firma oficial en `android/app/signing-certs.json`** (SEG-APP-003-03): lista de huellas SHA-256
  por flavor. La usan el verificador de entregas y la app en ejecución, que sin sesión bloquea el
  ingreso, «Activa tu cuenta» y la recuperación de clave y de datos si la firma no está en la lista
  (`official` es lo único que habilita; `unofficial` y `unknown` bloquean igual). La huella de Play
  App Signing se agrega antes de la primera publicación de cada flavor en Play (`docs/releases.md`).
- **Chequeos del entorno de ejecución** (SEG-APP-003-01). Cuatro señales nativas
  (`EnvironmentSignals.kt`, `EnvironmentSignals.swift`) y un veredicto en Dart
  (`lib/core/device/environment_signal.dart`, `environment_check.dart`, aviso en
  `lib/core/widgets/environment_notice.dart`): hooking → `SEG-01`, depurador → `SEG-02` (se ignora
  en `kDebugMode`), emulador → `SEG-03` (solo en prod) y root/jailbreak → aviso una vez por
  ejecución, que la persona puede aceptar. Una falla de consulta nunca bloquea: la consulta nativa
  tiene tope de 2 s y, si vence, cuenta como sin señal. Un bloqueo detectado se queda hasta que
  se cierra la app. Los marcadores de hooking comparan solo el nombre de archivo mapeado
  (`/proc/self/maps`, imágenes de dyld), nunca la ruta completa, porque las rutas de instalación
  llevan base64 aleatorio. **El punto único es `environmentCheckProvider.notifier
  .checkBeforeSensitive()`**: toda operación sensible nueva lo llama antes de empezar (la tabla de
  la spec, `docs/superpowers/specs/2026-12-14-runtime-environment-checks-design.md`, lista los
  llamadores). Hoy lo llaman `AuthNotifier.login` y `loginWithBiometrics`, el guard de los
  botones de entrada del login (`_EntryCheck` en `app_router.dart`), la captura de la prueba de
  vida (`liveness_screens.dart`), `enrollBiometrics` (las pantallas de biometría de
  `onboarding_routes.dart` y `account_recovery_routes.dart` se lo pasan como `checkEnvironment`),
  `link_phone_screen`,
  `biometric_access_screen`, `conversionAuthorization` en
  `device_signer.dart`, `_deviceCsr` en `certificate_request_notifier.dart` y
  `ContactChangeFlow.submitValue` y `resend`. El veredicto real depende de la atestación en el
  servidor (#25); esta capa solo sube el costo del ataque.
- **Los componentes nativos de un SDK se revisan en el manifest fusionado**
  (`aapt2 dump xmltree --file AndroidManifest.xml <apk>`). `FaceVerifyActivity` de BCS llegaba
  exportada desde su AAR y se pisa con `tools:replace="android:exported"`.
- **Certificate pinning:** no está implementado todavía. El punto de engarce está documentado y
  comentado en la capa de red y en el README. Cuando se implemente, va ahí, no dispersado.
- **La validación de permisos y autorización es responsabilidad del backend.** La app puede ocultar
  UI por rol como comodidad de UX, pero **nunca** se asume que eso es un control de seguridad.

---

## 6. Documentación obligatoria por feature

**Toda feature nueva o modificada de forma sustantiva exige las cuatro cosas.** Un PR que no las
tenga está incompleto y no se mergea:

1. **`docs/features/<feature>.md`**, siguiendo `docs/features/_template.md`. Como mínimo: qué
   resuelve, endpoints que consume con su contrato, entities y DTO involucrados, estados del
   notifier, rutas que agrega, decisiones de diseño tomadas y qué quedó afuera a propósito.
2. **Dartdoc (`///`) en todo miembro público.** No es opcional: `public_member_api_docs` está
   activo en el linter y `fvm flutter analyze` falla sin eso. Documentá el *por qué*, no reescribas
   el nombre del método en prosa.
3. **Entrada en el índice de features del `README.md`**, con link al doc.
4. **Tests**: al menos el notifier con repositorio mockeado (mocktail) y el mapeo de DTO → entity.

Si tocás una decisión que ya estaba documentada, **actualizá el doc en el mismo commit**. Un doc que
miente es peor que no tener doc.

---

## 7. Trampas conocidas de este proyecto

Cosas que ya nos mordieron. No las re-descubras:

- **No existe `lib/main.dart`.** Los entrypoints son `lib/main_<flavor>.dart`, así que
  `fvm flutter run` **siempre** necesita `-t lib/main_<flavor>.dart`. Un `flutter run` pelado falla.
- **`compileSdk` está fijado en 37 a mano** en `android/app/build.gradle.kts`, no en
  `flutter.compileSdkVersion` (que da 36): `flutter_secure_storage 11.0.0` exige API 37+.
  AGP 9.1.0 avisa que su máximo "recomendado" es 36; es solo un warning, compila y corre.
- **Escribiendo comentarios en español, no empieces una línea de comentario con la palabra
  "Todo"**: la regla `flutter_style_todos` la lee como un `TODO` mal formateado y `analyze` falla.
  Reformulá la frase.
- **El bloque `exclude` de plataformas en `analysis_options.yaml` lo reescribe `flutter analyze`**
  en cada corrida, incluyendo plataformas que no usamos. No lo edites a mano: se revierte solo.
- **`lines_longer_than_80_chars` está activo** y aplica también a los dartdoc. Cortá las líneas.
- **iOS necesita `ios/Runner/Runner.entitlements` con `keychain-access-groups`.** Sin eso,
  `flutter_secure_storage` falla en runtime con `errSecMissingEntitlement (-34018)` y la app
  arranca en **pantalla negra**, sin error de compilación. Lo aplica `make ios-flavors` a las 12
  build configurations. Si alguna vez volvés a ver pantalla negra en iOS, mirá esto primero.
- **`flutter_secure_storage` 11 eliminó `AndroidOptions(encryptedSharedPreferences:)`.** El default
  actual (AES-GCM + KeyStore) es más fuerte; no hay nada que configurar en Android.
- **`build_runner` 2.15 eliminó `--delete-conflicting-outputs`.** Pasarlo solo genera un warning.
- **Al mover un archivo con `part`, borrá sus generados en vez de moverlos.** Un `.g.dart` o
  `.freezed.dart` movido con `git mv` es una salida que el build no reconoce, y `build_runner` se
  queda esperando un "y/n" por stdin **sin imprimir nada**: desde una terminal no interactiva
  parece colgado para siempre. Borralos y dejá que se regeneren.
- **`make gen` avisa que el analyzer (3.11) es más viejo que el SDK (3.13).** Es consecuencia del
  pin de `analyzer 9.0.0`; es un warning esperado, no un problema.
- **`riverpod_generator` le saca el sufijo `Notifier` al nombre de la clase.** `class AuthNotifier`
  genera `authProvider`, **no** `authNotifierProvider`.
- **Riverpod 3 reintenta providers fallidos por defecto, sin límite.** Backoff de 200ms a 6,4s,
  ante *cualquier* error. En un provider que pega a la red eso significa golpear la red para siempre
  en segundo plano, y cada reintento dispara además los 3 intentos del `RetryInterceptor`.
  Desactivalo con `@Riverpod(retry: _noAutoRetry)` en todo provider que haga I/O, y ofrecé
  recuperación explícita.
- **Si el `build()` de un `AsyncNotifier` lanza y el retry automático está activo, `.future` nunca
  completa.** Un test que haga `await container.read(provider.future)` se cuelga hasta el timeout.
- **`Failure` no extiende `Exception` a propósito.** Para los casos donde hay que lanzarlo (el
  `build()` de un `AsyncNotifier`) existe `FailureException`; para leerlo, `failureOf(error)`.
- **`Result` define `Error<T>`, que se llama igual que `Error` de `dart:core`.** Compila porque el
  import explícito gana sobre el implícito de `dart:core`, pero si en algún archivo necesitás el
  `Error` de `dart:core`, vas a tener que importarlo con prefijo.
- **AGP 9 desactiva `resValues` por default.** Sin `buildFeatures { resValues = true }` en
  `android/app/build.gradle.kts` el build falla con *"Product Flavor dev contains custom resource
  values, but the feature is disabled"*. Ya está puesto; no lo saques.
- **iOS usa SwiftPM y CocoaPods de forma mixta por BCS.** Solo el pod local `bcssdk` va por
  CocoaPods; el resto conserva SwiftPM. El `Podfile` incluye las configuraciones
  de los tres flavors. Ejecutar `make ios-pods` tras `make ios-flavors` o al actualizar binarios.
  No editar los archivos generados de `ios/Pods/`.
- **iOS no puede declarar la app en español**: ni `CFBundleLocalizations`, ni una carpeta
  `es.lproj`, ni `CFBundleDevelopmentRegion`. El SDK BCS 2.0.0 elige la cámara frontal quedándose
  con la que *empieza* con `"Front"` en `AVCaptureDevice.localizedName`, y iOS traduce ese nombre
  al idioma que resuelve la app. Declarada en español, un teléfono en español llama a la cámara
  "Cámara frontal", el SDK no configura ninguna y cada captura falla al instante; el SDK la
  reintenta por recursión sin límite y la app **se cae por desbordamiento de pila** con el óvalo
  gris en pantalla. No pasa por el callback: Flutter no ve ningún error. Con el teléfono en inglés
  funciona, así que en el equipo de quien desarrolla puede pasar inadvertido. El español de las
  pantallas lo fija Flutter (`locale` en `SeniatApp`); el costo es que los textos nativos de iOS
  dentro de la app, como el menú Copiar/Pegar, salen en inglés. Lo cuida
  `test/core/device/bcs_ios_localization_test.dart`. Se queda así hasta que Erroba cambie el SDK.
- **`MainActivity` extiende `FlutterFragmentActivity`, no `FlutterActivity`.** Lo exige
  `local_auth` para poder mostrar el dialogo biometrico. Con `FlutterActivity` el proyecto compila
  igual y la autenticacion **falla en runtime**, que es el peor tipo de error: no aparece hasta que
  alguien toca el boton.
- **En iOS, pedir un permiso sin su clave de descripcion en `Info.plist` CRASHEA la app**, no lo
  deniega. Estan declaradas `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` y
  `NSFaceIDUsageDescription`. Si agregas una capacidad nativa nueva, su descripcion va primero.
- **`camera_android_camerax` no compila con AGP 9 sin un workaround**, que ya esta en
  `android/build.gradle.kts`. `camera-core` expone `CallbackToFutureAdapter` en una anotacion de
  tipo pero declara `concurrent-futures` con `<scope>runtime</scope>`, asi que la clase no llega al
  classpath de compilacion y javac corta con *"Cannot attach type annotations"*. No saques ese
  bloque `subprojects`.
- **El ingreso con biometria no se prueba en el simulador.** La llave vive en el Secure Enclave o
  el Keystore con biometria, que el simulador no tiene: ahi `DeviceKeyService` responde
  «no disponible» y el login no ofrece el enlace. Se prueba en un telefono fisico contra dev. Y la
  llave **se invalida si se agrega o cambia una huella o un rostro** (D2 del diseno): tras tocar la
  biometria en Ajustes, el siguiente ingreso avisa y pide la clave. No es un bug. Ver
  [docs/features/biometric-signin.md](docs/features/biometric-signin.md).
- **`local_auth` 3.x cambio la firma de `authenticate`.** Ya no recibe `options:
  AuthenticationOptions(...)`: los parametros son planos (`biometricOnly`,
  `persistAcrossBackgrounding`), y lanza `LocalAuthException`, no `PlatformException`. El codigo de
  ejemplo de la version 2 que anda dando vueltas no compila.
- **`Positioned` tiene que ser hijo directo de un `Stack`.** Meter un `LayoutBuilder` en el medio
  falla con *"Incorrect use of ParentDataWidget"* — solo en runtime, no al analizar. Si necesitas
  medir para posicionar, el `LayoutBuilder` va **envolviendo** al `Stack`.
- **El splash y el login son una sola animación partida en dos rutas.** El login con `playIntro`
  dibuja debajo el último cuadro del splash (`SplashBackdrop`) y sigue la misma línea de tiempo
  (`AccessTimeline`). Si tocás los tiempos o las posiciones de una de las dos, el cambio de ruta se
  ve: van juntas en `core/widgets/access_stage.dart`.
- **Una pantalla empujada sin barra inferior necesita `SafeArea(top: false)` alrededor de su
  lista.** Desde Android 15 la app se dibuja de borde a borde y la barra de navegacion del sistema
  queda encima del contenido. Un `ListView(padding: ...)` explicito anula el inset que Flutter
  agregaria solo, asi que el final de la lista queda tapado; en iOS no se nota y en el emulador
  tampoco si usa navegacion por gestos. Las pestañas del shell no lo necesitan: el `Scaffold` de
  `HomeShell` tiene `bottomNavigationBar` y le quita ese inset al cuerpo. `CompanyScaffold` ya lo
  trae. Lo verifica `expectListsClearNavigationBar` (`test/support/navigation_bar.dart`) en el
  grupo `responsive` de cada feature.
- **El encabezado de `OnboardingScaffold` va dentro del scroll, no fijo.** Con tipografia al 160% en
  320px, un encabezado de cuatro lineas no deja alto para el cuerpo y la pantalla desborda. Si
  agregas un scaffold parecido en otra feature, copiá esa estructura.
- **Un `go` a una ruta cuya pagina sigue en la pila reutiliza esa pagina con su estado.** go_router
  identifica cada pagina por su patron (`ValueKey(matchedPath)`): `initState` no vuelve a correr y
  una pantalla que se quedo en un error sigue ahi. Paso con "Cambiar correo" en la apertura del
  expediente. Para forzar un intento nuevo, cambia un query param (`OnboardingRoutes.retryPath`) y
  usalo como clave del widget (`attemptKey`). Un test que entra directo con `go` a la pantalla de
  arriba no lo detecta: hay que armar la pila real.
- **Una ruta con un parametro sin resolver igual matchea, y eso es peor que fallar.** Si armas la
  URL interpolando un patron que todavia tiene `:algo`, go_router matchea igual y el parametro toma
  el valor literal `":algo"`. No hay error ni pantalla en blanco: la app sigue andando por el camino
  equivocado. En el onboarding paso justo eso y el sintoma aparecio cinco pantallas despues. Por eso
  `OnboardingRoutes.pathFor` es el unico constructor de URLs del flujo y termina con un `assert`.
- **`freezed` 3.2.5 genera codigo que NO COMPILA si una clase tiene un campo de coleccion.**
  Emite `_X({required final List<T> xs}) : _xs = xs;` —para envolver la lista en una vista inmutable—
  y el compilador rechaza ese `final` en el parametro. **El analyzer no lo marca**: el error aparece
  recien al correr los tests, como un fallo de compilacion en el `.freezed.dart`. No hay workaround
  con esta version (se arregla en `freezed` 4.0.0-dev, y no metemos prereleases). Las clases con
  `List` o `Set` se escriben a mano con `@immutable`: es el caso de `PersonalDashboard`,
  `CompanyDashboard`, `NotificationSetupState`, y en auth la entity `User` y el DTO
  `MeResponseDto`, los dos por el campo `roles`. Las que no tienen colecciones siguen usando freezed
  sin problema.
- **Un `POST` sin `Content-Type: application/json` hace que el backend responda 500.** No 400 ni
  415: el gateway devuelve su `problem+json` generico y parece una caida del servidor. El cliente de
  la app lo fija en `BaseOptions` (`buildDio` / `buildBareDio`), asi que en la app no pasa. Pasa al
  escribir un test o un script con un `Dio()` pelado, que **no** manda esa cabecera: el sintoma
  acusa al backend de un fallo que es del cliente. Por eso `test/live/auth_api_live_test.dart`
  construye su cliente con `buildBareDio` y no a mano.
- **Con `forceErrorText` puesto, `Form.validate()` devuelve `false` para siempre.** Flutter
  **saltea** la validacion de ese campo mientras el valor no sea nulo. Un formulario que corta el
  envio con `if (!validate()) return;` y pinta el error del backend con `forceErrorText` queda
  **trabado**: no vuelve a enviar, el estado nunca cambia, y el error nunca se va. Paso en el login
  y el sintoma desde la app es "escribo otra clave y no pasa nada". La regla: **todo error externo
  tiene que poder descartarse**. El login lo hace en dos lugares —`onChanged` de cada campo, y al
  empezar el envio— y `AuthNotifier.dismissError()` es quien lo borra.
  Ojo con el enganche: va en `onChanged`, que solo dispara por edicion del usuario, y **no** en un
  listener del `TextEditingController`, que tambien reaccionaria al `clear()` que la propia pantalla
  hace tras cada envio y borraria el error recien llegado.
- **`pumpAndSettle` nunca termina si la pantalla muestra un
  `CircularProgressIndicator`.** Es una animacion indefinida: el arbol no queda "en reposo" jamas y
  el test muere por timeout, con un stack que apunta al `pumpAndSettle` y no dice nada de la causa.
  En pantallas con spinner —prueba de vida, cualquier estado de carga— hay que avanzar el reloj a
  pasos fijos (`for (...) await tester.pump(const Duration(milliseconds: 500));`), que ademas deja
  correr los `Future.delayed` de un polling.
- **`AppTextField` pinta los errores con `forceErrorText` + `errorBuilder`, no con
  `decoration.errorText`.** `InputDecoration.error` y `errorText` son excluyentes, asi que si el
  widget pasara el error externo por la decoracion, el error del `validator` tomaria otro camino y
  solo uno de los dos llevaria icono. Efecto secundario buscado: `forceErrorText` gana sobre el
  `validator`, que es lo correcto para el login.
- **El `refreshListenable` del router es un `Listenable.merge`, no el `SessionController` solo.**
  El guard decide con la sesion **y** con el flag de notificaciones de `AppPreferences`; si escuchara
  uno solo, responder el alta de notificaciones no movería al usuario. Si agregas otra condicion al
  guard, su fuente tiene que entrar a ese merge.
- **`LinearProgressIndicator.semanticsValue` tiene que ser parseable como numero.** Flutter valida
  `value`, `minValue` y `maxValue` con un assert; pasarle `"100 por ciento"` revienta en runtime —y
  el sintoma aparece en un test de otra pantalla, porque el assert salta al construir la semantica—.
  El sistema operativo ya lo anuncia como porcentaje por el rol del widget.
- **La barra inferior del Inicio puede quedarse sin pestaña seleccionada.** El shell tiene cuatro
  ramas y el perfil de empresa oculta la de Documentos: si el usuario esta parado ahi y cambia de
  perfil, ninguna pestaña matchea y no hay forma de volver. `HomeShell` lo detecta y salta a la rama
  0 en un `addPostFrameCallback` —no durante el build, que no esta permitido—. Hay test.
- **`@Headers` de retrofit choca con `Headers` de dio.** Un `@RestApi` que usa `@Headers(...)` e
  importa `package:dio/dio.dart` sin mas no compila: *"'Headers' is imported from both..."*, y
  `make gen` falla sin generar el `.g.dart`. Se importa dio con `hide Headers`, como en
  `core/taxpayer/taxpayer_api.dart`.
- **Un metodo de retrofit que devuelve `Future<Map<String, dynamic>>` genera codigo que NO
  COMPILA.** `retrofit_generator` 10 emite `dynamic.fromJson(v as Map<String, dynamic>)` para cada
  valor del mapa. Como los `.g.dart` estan excluidos del analisis, `analyze` da 0 issues y el error
  recien aparece al compilar los tests. Para recibir el JSON crudo se declara `Future<dynamic>` y
  se castea en la fuente, como en `core/tax_account/tax_account_api.dart`.
- **Un cambio de identidad (`signin-switch`/`signin-back`) no pasa por `unauthenticated`.**
  `SessionController.switchIdentity` guarda el token nuevo y notifica con la sesion todavia
  `authenticated`, asi que el router no redirige. Lo que se recarga lo hace porque observa la
  identidad (`sessionTaxpayerProvider`): todo repositorio que dependa de quien es el contribuyente
  tiene que observarla. Una cache que viva fuera de Riverpod (como `ApiTaxpayerProfileSource`) tiene
  que mirar `SessionController.identityEpoch`, no solo `status`. Y el perfil activo **no se
  elige**: se deriva de la identidad y se cambia con `profileSwitchProvider.select`.
- **El 403 llega como `UnauthorizedFailure`, igual que el 401.** `mapDioException` no los
  distingue. Un 401 ya cerro la sesion cuando llega al llamador (el `AuthInterceptor` hace
  `forceLogout` antes de propagar); un 403 no. Si vas a callar un `UnauthorizedFailure` porque "la
  sesion se cayo", mira `SessionController.status` y no solo el tipo, o te vas a tragar un
  "no tenes permiso" que el usuario necesita ver.
- **Cerrar la sesión dentro de `/activate` no saca al usuario de ahí.** Esas rutas son públicas,
  así que el guard las deja pasar con o sin sesión: un `logout` desde el onboarding deja al usuario
  parado en el checklist, sin sesión. Por eso `leavePendingOnboarding` navega a mano después del
  logout. Y en los tests, ojo con `pumpAndSettle` sobre "Recuperando tu cuenta": avanza sola al
  checklist con un timer, así que para mirar a dónde llevó el guard alcanza con un `pump()`.
- **En iOS, desinstalar la app borra el permiso de notificaciones pero NO el Keychain.** Desde el
  2026-12-14 `InstallGuard` (`core/storage/install_guard.dart`) lo vacía en el primer arranque de
  una instalación nueva, junto con la llave del ingreso biométrico. La reconoce porque falta la
  marca `seniatapp-instalada` de `DeviceFlags`, y la de la bienvenida separa una actualización (no
  borra) de una reinstalación. Una clave nueva del almacenamiento seguro no necesita nada más; una
  marca nueva de `DeviceFlags` que pruebe una instalación previa se suma a
  `previousInstallMarkers`. `bootstrap()` además reconcilia el alta de avisos con el permiso real del
  sistema. Ojo al probar:
  `flutter install` **desinstala** antes de instalar (cambia el token de FCM y borra el permiso);
  para instalar encima, `xcrun devicectl device install app --device <id> build/ios/iphoneos/Runner.app`.
- **Una build debug de iOS no arranca sin `flutter run` conectado.** Para probar una notificacion
  con la app cerrada hace falta una build `--profile`.
- **Un `force stop` en Android bloquea los mensajes FCM** hasta que el usuario vuelva a abrir la app.
  Es del sistema, no un bug: para probar "app cerrada", `adb shell am kill <paquete>` con la app en
  segundo plano.
- **Riverpod 3 rechaza que un provider lea a otro que depende de el, aunque sea en un callback.** El
  router no puede leer `pushNavigatorProvider`; el splash arma su propio `PushNavigator`.
- **Los builds Android `--profile`, y los `--release` sin `key.properties`, se firman con la clave
  debug**, así que la app muestra «Esta copia de SeniatApp no es oficial» y bloquea ingreso,
  activación y recuperación. Es lo esperado (solo `kDebugMode` lo saltea): usa un build debug o la
  upload key real.
- **Un build iOS Release o Profile lanzado desde Xcode o lldb muestra `SEG-02`**: el depurador
  prende `P_TRACED`. Es lo esperado; solo los builds debug ignoran el depurador. Para probar sin
  el aviso, instala el build y ábrelo desde el icono.
- **El emulador `google_apis` (no el `playstore`) tiene `su` y `ro.debuggable=1`, pero la app no
  los ve**: en Android 15, SELinux le niega a una app leer esa propiedad
  (`userdebug_or_eng_prop`) y ver `/system/xbin/su` (`su_exec`). Así que ahí **no** sale el aviso
  de root, y no es un bug. Para probarlo: `adb root` y `adb shell setenforce 0` en ese emulador,
  y abrir la app de nuevo (verificado el 2026-12-14 con API 35). `SEG-03` en prod sí sale en
  cualquier imagen. Un build de staging o prod captura la pantalla en negro (`FLAG_SECURE`): para
  leerla, `adb shell uiautomator dump`.
- **Un widget test que llega a una operación sensible** (ingreso, los botones de entrada del login,
  prueba de vida, enrolar biometría, firma del dispositivo, solicitud de certificado, cambio de
  contacto) tiene que sobrescribir `runtimeEnvironmentServiceProvider` y
  `environmentPrompterProvider` con `FakeRuntimeEnvironment` y `FakeEnvironmentPrompter` de
  `test/support/fake_runtime_environment.dart`. Si no, se cuelga: bajo el tiempo falso de
  `testWidgets` el tope de 2 s del canal real nunca vence si el reloj no avanza.
- **No corras `flutter run` sin `--flavor` y sin `--dart-define-from-file`.** Sin el flavor no hay
  application id válido en Android; sin el dart-define, `AppConfig.validate()` corta el arranque
  con un `StateError` explicando qué falta. Usá los targets del `Makefile`.

## 8. Calidad

- `analysis_options.yaml` extiende `very_good_analysis`. **`fvm flutter analyze` tiene que dar 0
  issues** — no se mergea con warnings.
- **Todo `ignore` lleva un comentario que lo justifica** (lo exige la regla `document_ignores`). Un
  `// ignore:` sin explicación es deuda invisible.
- Los archivos generados (`*.g.dart`, `*.freezed.dart`) están excluidos del análisis y **no se
  editan a mano nunca**. Si el generado está mal, se arregla la fuente o el `build.yaml`.
- **El código generado se versiona.** Así un clone recién bajado compila sin correr el generador. La
  contrapartida es ruido en los diffs, y que puede quedar desactualizado: por eso el CI regenera y
  falla si lo commiteado no coincide. Si el CI te dice eso, corré `make gen` y commiteá el resultado.
- `sort_pub_dependencies` está activo: `pubspec.yaml` en orden alfabético.
- `fvm dart format` antes de commitear (lo fuerza el hook de pre-commit).

### Hooks y CI

- **`pre-commit`**: formato + `flutter analyze`. Solo cosas que corren en segundos.
- **`pre-push`**: `make test`, sin los tests `live` (fallan sin la config de dev). Los tests **no**
  van en pre-commit a propósito: si el hook tarda,
  uno empieza a usar `--no-verify`, y un hook que se saltea no protege nada.
- **CI de GitLab (`.gitlab-ci.yml`) en cada MR y en cada push a `dev`**: codegen al día, formato,
  análisis, tests de `tool/`, tests y build de APK debug del flavor `dev`. La lógica está en
  `tool/ci/`; el YAML solo arma el entorno. En los MR, los `verify-*` (codegen, formato, análisis y
  tests) no corren en cada push: esperan al botón manual `run-verify`, y sin él el MR no se fusiona.
- **`nota-qa`, solo en los MR**: un MR con commits `feat`, `fix` o `perf` trae su nota para QA en
  `changelog.d/` (ver `changelog.d/README.md`), y todas las notas tienen que estar bien escritas. La
  etiqueta `sin-nota-qa` lo exime. Los cambios de CI, herramientas o docs van con `ci:`, `build:`,
  `chore:` o `docs:`: un `feat(ci)` pide nota y sube la versión menor sin que QA vea nada.
- `make ci` corre localmente lo mismo, salvo la comparación del código generado. Usalo antes de
  abrir un MR.
- El build de CI necesita `--flavor dev -t lib/main_dev.dart` y el `--dart-define-from-file`: no hay
  `lib/main.dart`, y con `productFlavors` definidos un `build apk` pelado no resuelve tarea de
  Gradle. Además el CI **copia `config/dev.example.json` a `config/dev.json`**, porque los
  config reales están gitignoreados.
- El APK solo compila en runners x86_64 (aapt2 no existe para Linux arm64). En un runner aarch64
  `build-apk-dev` sale con 77 y queda en amarillo, sin bloquear el MR. El tag lo da
  `ANDROID_RUNNER_TAG` (variable de CI/CD del proyecto, no protegida, `seniat-amd64` cuando el runner amd64 exista).
- **`gitleaks` y `trivy-deps` en cada MR y push a `dev`** (plantillas de `infra/ci-templates`):
  secretos en los commits y vulnerabilidades HIGH/CRITICAL con parche en pub/CocoaPods/SwiftPM.
  Bloquean. Un falso positivo de gitleaks va en `.gitleaksignore` por huella, con comentario; una
  vulnerabilidad aceptada, en `.trivyignore` con su motivo. Nunca commitear un secreto «para
  probar»: aunque se borre después, queda en el historial.

---

## 9. Comandos

```bash
make bootstrap    # copia los config faltantes desde el example, pub get, codegen
make run-dev      # corre el flavor dev
make gen          # build_runner build
make test         # flutter test --exclude-tags live
make analyze      # flutter analyze
make icons        # regenera los iconos de app de Android e iOS
```

Regenerar código después de tocar cualquier clase con `@freezed`, `@JsonSerializable`, `@riverpod`
o `@RestApi`:

```bash
make gen
```

**Versiones y publicación:** activar la skill `release` en `.claude/skills/release/SKILL.md`
(Claude Code) o `.agents/skills/release/SKILL.md` (Codex) y seguir
[docs/releases.md](docs/releases.md), fuente única del procedimiento. La `version:` del
`pubspec.yaml`, la sección de `CHANGELOG.md` y el tag `vX.Y.Z+N` los crea
`tool/release/cut_release.py` con las notas de `changelog.d/`; nunca a mano. El recorrido de un
cambio de la rama a QA, para el equipo, está en [docs/flujo-de-trabajo.md](docs/flujo-de-trabajo.md).
La guía cubre dev/staging, selección de plataformas, comprobación de accesos y recuperación de
fallos; también identifica lo que falta para producción. Respetar destinos y autorizaciones
vigentes del usuario: «solo staging» no incluye distribuir dev. Mantener las dos entradas de la
skill idénticas y concentrar los cambios del proceso en la guía compartida.

---

## Reparto con Codex

Yo entiendo el problema, planeo, decido la arquitectura y reviso lo que vuelve.

La construcción repetitiva, los refactors grandes y los errores atorados van a Codex. El pase lo
hago yo con el subagente `codex:codex-rescue`, por mi cuenta, sin esperar a que Ezequiel lo pida.

Nada de lo que vuelve de Codex se da por bueno sin mi revisión. A Ezequiel le cuento qué le pedí y
qué volvió.

Si Codex falla dos veces en la misma tarea, esa tarea regresa a mí. No se insiste una tercera vez.
