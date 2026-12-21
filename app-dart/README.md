# SeniatApp

Aplicación móvil para **Android e iOS** en Flutter. Clean Architecture liviana organizada
feature-first, tres flavors que pueden convivir instalados en el mismo dispositivo, y un backend REST
con autenticación JWT.

| | |
|---|---|
| **Flutter** | 3.47.0 (stable), fijado en `.fvmrc` |
| **Dart** | 3.13.0 |
| **Plataformas** | Android 8.0+ (minSdk 26, compileSdk 37) e iOS |
| **Estado + DI** | Riverpod con code generation |
| **Navegación** | go_router con guard de autenticación |
| **Red** | dio + retrofit |
| **Modelos** | freezed + json_serializable |
| **Almacenamiento seguro** | flutter_secure_storage |

**Documentación relacionada**

| Documento | Para qué |
|---|---|
| **[CLAUDE.md](CLAUDE.md)** | Reglas del proyecto. Manda sobre cualquier costumbre personal |
| **[AGENTS.md](AGENTS.md)** | Instrucciones de entrada para agentes, incluido Codex |
| **[docs/releases.md](docs/releases.md)** | Procedimiento único de versiones, builds y publicación para Codex y Claude Code |
| **[docs/design-system.md](docs/design-system.md)** | Colores, tipografía, componentes. Leelo antes de escribir UI |
| **[docs/backend-api.md](docs/backend-api.md)** | Dónde está la documentación de los endpoints y qué responde el ambiente dev. Leelo antes de integrar cualquier API |
| **[docs/features/](docs/features/)** | Un documento por feature |

---

## Índice

1. [Requisitos previos](#1-requisitos-previos)
2. [Levantar el proyecto desde cero](#2-levantar-el-proyecto-desde-cero)
3. [Correr la app](#3-correr-la-app)
4. [Los tres ambientes](#4-los-tres-ambientes)
5. [Trabajar sin backend](#5-trabajar-sin-backend)
6. [Generación de código](#6-generación-de-código)
7. [Comandos disponibles](#7-comandos-disponibles)
8. [Estructura del proyecto](#8-estructura-del-proyecto)
9. [Cómo agregar una feature](#9-cómo-agregar-una-feature)
10. [Tests](#10-tests)
11. [Hooks y CI](#11-hooks-y-ci)
12. [Builds de release](#12-builds-de-release)
13. [Seguridad](#13-seguridad)
14. [Problemas frecuentes](#14-problemas-frecuentes)

---

## 1. Requisitos previos

Se necesita **macOS** para compilar iOS. Android funciona en cualquier sistema.

| Herramienta | Versión | Cómo instalar |
|---|---|---|
| [Homebrew](https://brew.sh) | — | `/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"` |
| [fvm](https://fvm.app) | 4.x | `brew install fvm` |
| [lefthook](https://lefthook.dev) | 2.x | `brew install lefthook` |
| Xcode | 26.x | App Store. Después: `sudo xcode-select --install` |
| CocoaPods | reciente | `brew install cocoapods`; necesario para el SDK BCS en iOS |
| Android Studio | reciente | Con **Android SDK 37** y un emulador creado |
| JDK | 17 | El que trae Android Studio alcanza |

**No instales Flutter a mano.** Lo maneja fvm, y la versión está fijada en `.fvmrc` para que todo el
equipo compile con la misma.

Verificá el entorno cuando termines:

```bash
fvm flutter doctor
```

---

## 2. Levantar el proyecto desde cero

Los cinco pasos, desde el clone hasta la app corriendo.

### Paso 1 — Clonar

```bash
git clone <url-del-repo>
cd seniat
```

### Paso 2 — Instalar el SDK de Flutter fijado

```bash
fvm install
```

Lee la versión de `.fvmrc` y descarga ese Flutter en `~/fvm/versions`. **La primera vez baja ~1,3 GB
y tarda unos minutos.** Solo pasa una vez por versión, no por proyecto.

### Paso 3 — Bootstrap

```bash
make bootstrap
```

Hace cuatro cosas, en este orden:

1. **Crea los `config/<flavor>.json` que falten** a partir de `config/dev.example.json`, con el
   `FLAVOR` y el `USE_FAKE_AUTH` correspondientes a cada uno. Estos archivos están gitignoreados
   porque pueden tener URLs internas, así que un clone nuevo no los trae.
2. `flutter pub get` — baja los paquetes.
3. `make gen` — corre el generador de código.
4. `lefthook install` — instala los hooks de git.

> **Corregí la `API_BASE_URL` de `config/staging.json` y `config/prod.json` antes de usarlos.** El
> bootstrap no puede adivinarlas, así que las deja apuntando a la de dev y te avisa por consola.

### Paso 4 — Configurar los flavors de iOS

Solo si vas a compilar iOS:

```bash
make ios-flavors
make ios-pods
```

Escribe en `Runner.xcodeproj` las build configurations por flavor, los schemes compartidos y el
archivo de entitlements. Es idempotente: correlo de nuevo sin miedo.

`make ios-pods` instala el SDK BCS iOS local. Requiere CocoaPods y la licencia de Xcode aceptada
(`sudo xcodebuild -license`); se repite al actualizar dependencias nativas.

El SDK BCS 2.0.0 exige **Android 8.0 o superior (API 26)**. No se fuerza la instalación en
versiones anteriores porque la verificación facial podría fallar en tiempo de ejecución.

> **Este paso no es opcional en iOS.** Sin el entitlements de Keychain,
> `flutter_secure_storage` falla en runtime y **la app arranca en pantalla negra**, sin error de
> compilación.

### Paso 5 — Registrar tu llave debug en Firebase (Android)

Las API keys de Firebase solo aceptan la app firmada con una huella autorizada. Un `flutter run`
firma con tu llave debug, que es distinta en cada máquina. Sacá su SHA-1 y pasásela a Ezequiel
para que la agregue en dev (y en staging, si vas a depurar contra staging):

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android | grep SHA1
```

Sin esto la app abre igual, pero no recibe push ni Remote Config. Detalle en
[docs/firebase-api-keys.md](docs/firebase-api-keys.md). En iOS no hace falta.

### Paso 6 — Correr

```bash
make run-dev
```

Con la configuración por defecto la app funciona **sin backend**: mirá
[Trabajar sin backend](#5-trabajar-sin-backend).

### Verificar que todo quedó bien

```bash
make ci
```

Corre lo mismo que el CI: formato, análisis, tests y un build de APK. Si esto pasa, tu entorno está
listo.

---

## 3. Correr la app

**No existe `lib/main.dart`.** Cada flavor tiene su propio entrypoint, así que todo comando de `run`
necesita tres cosas: `--flavor`, `-t` y `--dart-define-from-file`. Los atajos del `Makefile` ya las
incluyen.

### Elegir el dispositivo

```bash
fvm flutter devices                        # ver qué hay disponible
fvm flutter emulators                      # ver emuladores de Android
fvm flutter emulators --launch Pixel_9     # arrancar uno
open -a Simulator                          # arrancar el simulador de iOS
```

### Android

```bash
make run-dev                               # usa el único dispositivo disponible
```

Con varios dispositivos conectados hay que decir cuál:

```bash
fvm flutter run -d emulator-5554 --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file config/dev.json
```

Instalar un APK ya compilado:

```bash
make build-apk-dev
adb install -r build/app/outputs/flutter-apk/app-dev-debug.apk
```

### iOS

El comando es **el mismo**; lo que cambia es el destino:

```bash
fvm flutter run -d "iPhone 17 Pro" --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file config/dev.json
```

Para compilar sin correr:

```bash
make build-ios-dev      # simulador, sin firmar
```

Para abrir el proyecto en Xcode:

```bash
open ios/Runner.xcworkspace
```

En Xcode elegí el **scheme del flavor** (`dev`, `staging` o `prod`), no `Runner`.

> **iOS usa Swift Package Manager y CocoaPods juntos.** Los plugins conservan SwiftPM; el SDK BCS
> 2.0.0 es un pod local. El `Podfile` ya contempla los tres flavors. Usá `make ios-pods` en vez de
> editarlo a mano.

---

## 4. Los tres ambientes

| Flavor | Application id / bundle id | Nombre visible | Config |
|---|---|---|---|
| `dev` | `com.dlink.seniat.dev` | SeniatApp | `config/dev.json` |
| `staging` | `com.dlink.seniat.staging` | SeniatApp | `config/staging.json` |
| `prod` | `com.dlink.seniat` | SeniatApp | `config/prod.json` |

Los tres pueden estar **instalados a la vez** en el mismo dispositivo, con nombres e íconos
distinguibles.

```bash
make run-dev
make run-staging
make run-prod
```

### Cómo funciona la configuración

Cada flavor lee su JSON con `--dart-define-from-file`. Las claves disponibles:

| Clave | Tipo | Qué hace |
|---|---|---|
| `FLAVOR` | string | `dev`, `staging` o `prod` |
| `API_BASE_URL` | string | URL base de la API. **Debe ser `https://`** |
| `BCS_TRANSACTION_CODE` | string | Código temporal para probar BCS; solo se lee en dev/debug |
| `BCS_ENVIRONMENT` | string | Ambiente del SDK BCS (`setEnvironment`). `staging` en dev y staging; vacío en prod usa el default del SDK. Solo el nombre, sin URL |
| `USE_FAKE_AUTH` | bool | Usa el backend falso de autenticación |
| `FACTURACION` | bool | Muestra el módulo de facturación (`/facturas`). Apagada por defecto; para probarlo contra el core, `true` |
| `INVOICING_API_BASE_URL` | string | Solo dev, opcional: otra base para la facturación (el mock local, `http://localhost:8090`). Vacía (lo normal): va por `API_BASE_URL`, el api-gateway |
| `INVOICING_API_KEY` | string | Solo dev, opcional: llave del mock local (`local-dev`) |
| `HMAC_CLIENT_SECRET_SAIME` | string | Secreto HMAC del alta con SAIME. En local: `HMAC_SAIME_INTEGRATION_SECRET` de `core-backend/.env`. No se versiona |
| `APACUANA_LIVENESS` | string | Solo dev: `local` muestra la selfie de la solicitud del certificado y la descarta (el core no la usa); `simulated` usa la Apacuana simulada; vacía, sin paso de selfie |

Se leen **únicamente** desde [`AppConfig`](lib/core/config/app_config.dart). Si necesitás un valor
nuevo, agregalo ahí y no llames a `String.fromEnvironment` desde otro archivo.

`AppConfig.validate()` corre al arrancar y **falla temprano** si la URL falta o no es https, con un
mensaje que dice qué comando te faltó.

### Agregar una clave de configuración

1. Agregala a `config/dev.example.json` y a tus `config/*.json` locales.
2. Exponela en `AppConfig` con su `fromEnvironment`.
3. Si es sensible o depende del ambiente, documentala en la tabla de arriba.

---

## 5. Trabajar sin backend

`config/dev.example.json` viene con `USE_FAKE_AUTH: true`, que activa un datasource de autenticación
en memoria. Con eso `make run-dev` funciona sin API:

- **Correo:** cualquiera con formato válido.
- **Contraseña:** `password`. Cualquier otra devuelve el mismo 401 que devolvería el backend real.

El fake lanza `DioException` igual que retrofit, así que el camino de error que probás en desarrollo
es el mismo que corre en producción.

**La bandera se cruza con el flavor**, así que `USE_FAKE_AUTH` **no puede activarse fuera de `dev`**
aunque alguien la ponga en `staging.json` o `prod.json`. Un login falso en producción sería un
agujero de seguridad y no puede depender de que un archivo esté bien escrito.

---

## 6. Generación de código

El proyecto usa `build_runner` para freezed, json_serializable, retrofit y riverpod.

```bash
make gen        # una vez
make watch      # queda escuchando mientras desarrollás
```

**Corré `make gen` después de tocar** cualquier clase con `@freezed`, `@JsonSerializable`,
`@riverpod` o `@RestApi`.

El código generado (`*.g.dart`, `*.freezed.dart`) **se versiona**: así un clone recién bajado compila
sin correr el generador, y el CI puede verificar que lo commiteado coincida con lo que produce el
generador. **No lo edites a mano nunca**; si el generado está mal, se arregla la fuente.

Vas a ver este aviso en cada corrida, y es **esperado**:

```
SDK language version 3.13.0 is newer than `analyzer` language version 3.11.0
```

Es consecuencia de que `analyzer` está fijado en 9.0.0. El motivo está en la sección 2 de
[CLAUDE.md](CLAUDE.md): `freezed` y `riverpod_generator` tienen un conflicto real de versiones y este
set está elegido a mano. **No corras `pub upgrade --major-versions`** sin leer eso primero.

---

## 7. Comandos disponibles

```bash
make            # lista todos los targets
```

| Comando | Qué hace |
|---|---|
| `make bootstrap` | Prepara un clone nuevo: config, paquetes, codegen y hooks |
| `make run-dev` / `run-staging` / `run-prod` | Corre el flavor |
| `make gen` / `watch` | Generación de código |
| `make analyze` | Analizador estático. **Debe dar 0 issues** |
| `make format` | Formatea `lib/` y `test/` |
| `make test` | Tests |
| `make ci` | Lo mismo que el CI, salvo la comparación del código generado (para eso, `make gen` y `git status`). Usalo antes de abrir un MR |
| `make build-apk-dev` | APK debug |
| `make build-apk-staging` / `build-apk-prod` | APK release ofuscado |
| `make build-ipa-dev` / `build-apk-dev-release` | Builds de una entrega a QA (ver sección 12) |
| `make build-ipa-staging` / `build-apk-staging-release` | Lo mismo, contra el servidor de QA de SENIAT (ver sección 12) |
| `make upload-ipa-dev` / `upload-ipa-staging` | Sube a TestFlight el archive de esa entrega (ver sección 12) |
| `make distribute-apk-dev` / `distribute-apk-staging` | Sube el APK de QA a Firebase App Distribution (ver sección 12) |
| `make build-ios-dev` | Build de iOS para simulador |
| `make ios-flavors` | Reaplica los flavors en `Runner.xcodeproj` |
| `make ios-pods` | Instala BCS y su plugin Flutter para iOS |
| `make icons` | Instala los iconos de app de Android e iOS desde el paquete del diseñador |
| `make clean` | Limpia artefactos de build |

### Iconos de aplicación

Los instala **`make icons`** (script `tool/app_icons.sh`) desde el paquete del diseñador en
`assets/icono/1 - Icono` (isotipo sobre blanco, 2026-12-04). El paquete ya trae cada tamaño
exportado, así que el script los **copia** en vez de redimensionar un maestro, y verifica lo que
rompe recién en el teléfono o al subir: los tamaños de Android, los de iOS contra `Contents.json` y
que ningún icono de iOS tenga canal alfa. Esa carpeta no se empaqueta en la app: `pubspec.yaml`
declara los assets archivo por archivo.

No se usa `flutter_launcher_icons`: copiar veinte PNG no justifica una dependencia nueva según la
tabla de paquetes de `CLAUDE.md`. El script es idempotente — reaplicalo después de cambiar el
paquete del diseñador o de un `flutter create` que haya repuesto los iconos por defecto de Flutter.

| Destino | Qué |
|---|---|
| `mipmap-*/ic_launcher.png` | Icono heredado, 48dp (Android 7 y anteriores) — lo copia el script |
| `mipmap-*/ic_launcher_foreground.png` | Capa de frente del adaptativo, 108dp — lo copia el script |
| `mipmap-anydpi-v26/ic_launcher.xml` | Icono adaptativo: fondo blanco + capa de frente a lienzo completo |
| `values/ic_launcher_background.xml` | `#FFFFFF` del fondo y `notification_accent` (`#20234F`) |
| `drawable/ic_stat_notification.xml` | Icono de la barra de estado: los trazos de `isotipo-seniat.svg` en blanco |
| `AppIcon.appiconset/Icon-App-*.png` | Las 15 imágenes de las ranuras de `Contents.json` — lo copia el script |

Tres cosas que no son obvias:

- **El icono adaptativo no es opcional.** Sin `mipmap-anydpi-v26`, Android 8+ mete el PNG cuadrado
  dentro de un círculo blanco y queda un icono chico con un halo que no es de la marca.
- **El acento de las notificaciones no es el fondo del icono.** Antes compartían color; con el
  fondo blanco, el acento desaparecería sobre la notificación. Por eso existe `notification_accent`.
- **No hay capa `<monochrome>`** (el icono temático de Android 13). Esa capa tinta el drawable por
  su canal alfa, y en un solo color las tres S del isotipo se funden en una mancha. Se decidió no
  ofrecerlo (2026-12-04): con iconos temáticos activados, la app se sigue viendo a color. El icono
  de la notificación sí es esa silueta, porque Android no ofrece alternativa.

Todos usan `fvm` por debajo. **Si escribís un comando de Flutter a mano, ponele `fvm` adelante**, o
vas a compilar con otra versión del SDK.

---

## 8. Estructura del proyecto

```
lib/
  core/                        # transversal a todas las features
    config/                    # AppConfig: único lector de los --dart-define. Flavor
    error/                     # Failure (sealed), Result<T> (sealed), mapeo de DioException
    network/                   # cliente dio + los 4 interceptors
    preferences/               # AppPreferences: flags no sensibles que el guard necesita
    router/                    # go_router, rutas y el guard de autenticación
    session/                   # AuthTokens, TokenStore, SessionController
    storage/                   # envoltorio de flutter_secure_storage
    theme/                     # colores, tipografía, espaciados, ThemeData
    widgets/                   # componentes reutilizables (AppButton, AppTextField, …)
    providers.dart             # providers de core
  features/
    welcome/presentation/      # arranque animado (splash) y bienvenida
    auth/                      # vertical slice de referencia
      data/                    # dtos + mapeo, retrofit AuthApi, datasources, repository_impl
      domain/                  # entities y repositorio abstracto (Dart puro)
      presentation/            # notifier, estado y pantallas
    onboarding/                # activación de la cuenta digital, sus cuatro caminos
    notifications/             # alta de avisos, una vez tras el primer login
    home/                      # Inicio: persona natural y jurídica, con perfil activo
  bootstrap.dart               # arranque común: valida config, arma el container, monta la app
  main_dev.dart                # un entrypoint por flavor, todos delegan en bootstrap()
  main_staging.dart
  main_prod.dart

assets/
  logos/                         # Variantes oficiales de la marca SENIAT
  fonts/Georama/               # se empaquetan solo los pesos declarados en pubspec.yaml
config/                        # un JSON por flavor. Solo dev.example.json se versiona
docs/                          # sistema de diseño, integración con el backend y un documento por feature
test/                          # espeja la estructura de lib/
tool/ios_flavors.rb            # configura los flavors de iOS de forma reproducible
```

### Las reglas de dependencia que importan

- **`domain` no importa nada**: ni `data`, ni Flutter, ni `dio`, ni Riverpod. Es Dart puro.
- **Los DTO viven solo en `data`** y reflejan el JSON del backend. Las **entities viven en `domain`**
  y reflejan el negocio. El mapeo ocurre en `data`, **nunca en la UI**.
- **Las excepciones de `dio` no salen de `data`.** Se traducen a `Failure` en un único lugar.
- **`core` no importa `features`**, salvo dos puntos de composición cuyo trabajo es ensamblar:
  `bootstrap.dart` y `core/router/app_router.dart`. Cuando la infraestructura necesita algo de una
  feature, lo declara como abstracción y se lo inyectan.
- **Sin clases `UseCase` que solo deleguen** al repositorio: los notifiers lo llaman directo.

### Índice de features

Toda feature debe estar documentada. Ver la regla en
[CLAUDE.md](CLAUDE.md#6-documentación-obligatoria-por-feature).

| Feature | Documento | Estado |
|---|---|---|
| Arranque y bienvenida | [docs/features/welcome.md](docs/features/welcome.md) | Rediseñado (2026-11). Splash animado; sin sesión, la **bienvenida v5 «En perspectiva»** una vez por teléfono (marca en `shared_preferences`, se vuelve a ver desde la Ayuda) y después el login. Las piezas de la pantalla salen al frente y vuelven, y flotan las fichas. «Activar» abre «¿Cómo has usado el SENIAT hasta hoy?», la entrada de la activación con sus cuatro caminos |
| Medición de uso | [docs/features/analytics.md](docs/features/analytics.md) | **Google Analytics 4 por Firebase** (2026-12-08, fase 1). Registra las pantallas vistas con el patrón de la ruta, nunca la URL (que puede llevar RIF o id). Solo staging y prod; dev nunca manda nada. Sin ID de publicidad, IDFV ni anuncios personalizados. Eventos de negocio pendientes de la lista acordada; falta verlo en DebugView |
| Versión mínima forzada | [docs/features/app-update.md](docs/features/app-update.md) | **Con Firebase Remote Config** (2026-12-04). `min_supported_build` bloquea los builds menores con «Actualiza la app», desde cualquier ruta; `update_url` es la página del botón. Lee la copia del teléfono antes del primer frame y la consola al arrancar y al volver a primer plano. Nunca bloquea por un error. Requisito del corte al token opaco |
| Autenticación | [docs/features/auth.md](docs/features/auth.md) | **Integrada contra el backend de dev.** Flujo de captcha + signin verificados contra el ambiente real. `/api/auth/me` publica la identidad del contribuyente como estado de sesión. **Onboarding obligatorio:** con `onboarding: false` el login lleva al flujo de activación y no deja usar la app hasta completarlo. Token opaco sin refresh (2026-12-04): la sesión vence tras 30 min sin actividad o a las 8 h, y un 401 expulsa al login |
| Onboarding | [docs/features/onboarding.md](docs/features/onboarding.md) | **Prueba de vida integrada con SAIME** (transacción real + SDK de BCS + consulta del resultado), con «Saltar verificación» solo en el flavor dev. **El onboarding pendiente de quien ya tenía cuenta es el recorrido de la reactivación** desde el 2026-11-11 (ver Recuperación de acceso): sin copia de cédula ni foto facial, y termina en el Inicio o vuelve a la empresa por la que entró. En "Soy nuevo": **la cédula se identifica antes de abrir la sesión** (`01-identificacion`) y quien ya está inscrito en el RIF se bloquea en el paso 1 con salida al login; tras la prueba de vida, **apertura del expediente temporal en el padrón** con los datos de SAIME (búsqueda + `POST /inscripciones`); "Confirma tus datos" solo como respaldo en dev. En persona jurídica (`onboarding/legal`, desde el 2026-10-29): **primero la persona, después la empresa**. Camino A: usuario y clave de la empresa sin abrir sesión, cédula, login personal, su onboarding si le falta, confirmación, vínculo y **activación de la empresa**. Camino B: RIF en SAREN sin mostrar la empresa, cédula entre sus personas, login personal, chequeo del padrón, su onboarding, y recién ahí **los datos de la empresa** (precargados de SAREN), su dirección y su actividad hasta el CIIU; **inscripción** con espera, vínculo y activación. Los dos terminan en «¡Empresa activada!» y el cambio a la empresa (que en dev falla hasta que backend corrija `signin-switch`). Entrar con el usuario de una empresa siempre pregunta quién ingresa: una cuenta J/G no lee el `onboarding` de `/me`. Activación de cuenta digital en sus cuatro caminos: persona natural (usuario existente, por la reactivación / registro nuevo) y persona jurídica (empresa con usuario / activación por RIF). Cámara y biometría reales; el paso de biometría registra el equipo para entrar con huella o rostro |
| Captcha por riesgo | [docs/features/risk-based-captcha.md](docs/features/risk-based-captcha.md) | **Integrado contra `auth-service`** (2026-11-24). El captcha aparece solo cuando el backend lo pide en el login, «Olvidé mi contraseña», «Soy nuevo» y la reactivación; «Recuperar mis datos» lo pide siempre. `signin` e `identify` probados contra dev; `process/new-person`, no |
| Tres intentos por código | [docs/features/contact-otp-attempts.md](docs/features/contact-otp-attempts.md) | **Integrado contra `auth-service`** (2026-11-24), en onboarding, reactivación y «Recuperar mis datos». El código de correo o teléfono admite tres intentos y la pantalla dice cuántos quedan. Falta probarlo en dev con una cédula de prueba |
| Ingreso con biometría | [docs/features/biometric-signin.md](docs/features/biometric-signin.md) | **Integrado contra `auth-service/biometria`** (2026-11-24). Llave P-256 del teléfono en Secure Enclave / Keystore, registrada con la clave; entra con un reto firmado y **sobrevive a «Cerrar sesión»**. Se activa en Perfil y al final de «Soy nuevo», la recuperación y la reactivación. Se invalida si cambia la biometría del teléfono; un login con clave de otra persona la borra. Falta probarlo en un teléfono físico |
| Notificaciones | [docs/features/notifications.md](docs/features/notifications.md) | Integrada. Centro y campana sobre `notifications-service` (bandeja paginada con buscador y filtros, marcar visto, tiempo real por SSE; desde 2026-11-17, sin desplegar en backend), alta de avisos tras el primer login con permiso real, y preferencias por categoría que piden el permiso al encenderse. Push con FCM (Android e iOS) probado en dispositivo; el token todavía no se registra en el backend |
| Recuperación de acceso | [docs/features/recovery.md](docs/features/recovery.md) | **Los dos enlaces del login llaman al backend real, cada uno con su flujo.** «Recuperar mis datos» (`/api/recovery/*`): cédula + captcha, rostro con el SAIME, código al correo y al teléfono (confirmarlos o cambiarlos), clave nueva que abre la sesión, domicilio y biometría; es el mismo recorrido de la reactivación («Ya tenía usuario del SENIAT», `/api/onboarding/process`), del **onboarding pendiente tras el login** (cédula de la sesión fija + captcha, al Inicio al terminar) y del acceso empresarial de las cédulas de prueba, que sigue simulado. «Olvidé mi contraseña» (`/api/user/password-recovery/*`): documento + captcha, código a un destino enmascarado y clave nueva con reglas fuertes; es también el «Cambiar clave» del Perfil, con el RIF de la sesión fijo y vuelta al Perfil |
| SAIME caído | [docs/features/saime-down.md](docs/features/saime-down.md) | **Sin ruta, espera a backend (Plane APLICACION-84).** Diseño del 14/12: si el SAIME no responde en «Activa tu cuenta», foto del frente de la cédula y rostro pendiente para después. Hecha la pantalla «Sube una foto de tu cédula»: la cámara toma la foto sola cuando lee la cédula escrita, o se sube de la galería (JPG o PNG, hasta 5 MB) |
| Inicio | [docs/features/home.md](docs/features/home.md) | Identidad real, **situación tributaria real** (comprobante RIF vigente o vencido, resumen de compromisos y agente de retención; el estado del RIF en el encabezado) y **"Mis próximas fechas" con los compromisos reales de la Cartelera** (los tres primeros, con monto mientras el backend no mande vencimiento) y **"Mis declaraciones" con las presentadas en el último año** (del estado de cuenta, agrupadas por documento, con "Pago pendiente" / "Pagada" / "Presentada"); **el carrusel con las tarjetas de `GET /api/home/carousel`** (obligaciones vencidas y por vencer, «al día» e informaciones, con el color de cada tipo y sin demo); el resto del contenido, de demostración. El selector de perfil va siempre al lado del nombre, salvo con tipografía grande. El tipo de cuenta decide la vista: persona natural al Inicio personal, empresa (ordinaria o especial) a su propio Inicio de empresa. El selector se conserva en la vista empresarial y se limita a los perfiles válidos. Pastilla de contribuyente especial |
| Cartelera | [docs/features/portfolio.md](docs/features/portfolio.md) | **Cartelera real desde `GET /api/obligaciones/cartelera`** (2026-11-15): por pagar y pagadas de los últimos y próximos 30 días, para la persona y la empresa de la sesión. Mi Cartelera Fiscal —requerimientos, soportes y cumplimiento— en demo · **Calendario** compartido PN/PJ sobre `GET /api/obligaciones/calendario` |
| Estado de cuenta | [docs/features/account_statement.md](docs/features/account_statement.md) | **Integrada contra `tax-account-service`** en ambos perfiles: Transacciones y Compromisos (la empresa además No conciliados), con resumen, meses, buscador, chips de impuesto y período de hasta un año. Reemplaza a «Mis pagos» (diseño del 21/11) |
| Perfil | [docs/features/profile.md](docs/features/profile.md) | Identidad desde `tax-payer`, Domicilios y **Actualizar RIF** (solo el domicilio) con el `PUT` real, biometría real, Mis empresas de la sesión y «Cambiar clave» con `PUT /api/user/password`. Desde el 2026-11-10 sin lo simulado: ni foto, ni 2FA, ni sesiones, ni otras direcciones; Verificar identidad se ve deshabilitado. Desde el 2026-11-11, Editar perfil cambia el correo y el teléfono principal con código al dato nuevo (auth-service). |
| Credenciales | [docs/features/credentials.md](docs/features/credentials.md) | Comprobante de RIF ("Datos personales y RIF") del perfil propio desde `tax-payer`, con el mismo formato del comprobante de la web en pantalla y en su descarga en PDF armado en el teléfono con el formato y el QR de verificación del comprobante de la web; el de otras empresas y el certificado electrónico en demo |
| Atención al contribuyente | [docs/features/support.md](docs/features/support.md) | Ayuda, soporte y Oficinas del SENIAT. Chat, reportes y asesor tributario siguen en el código, ocultos y simulados; las consultas ciudadanas se borraron el 2026-11-22. |
| Facturación | [docs/features/invoicing.md](docs/features/invoicing.md) | Oculta tras `FACTURACION`. Contra el core-facturador por el api-gateway: inicio, documentos, certificado (servidor y teléfono), nueva factura, proforma, Facturar con QR, Mi código, notas de crédito (con tipo de ajuste y motivo libre) y débito, comprobantes de retención de IVA (emisión, PDF, forma 35), Mi catálogo (sugerencias, combos) la alícuota adicional A (16 % + 15 %, con su IVA desglosado) promociones y regalos como descuento por ítem, moneda de referencia del equivalente, logo del emisor en el PDF (Personalización), indicadores de lo emitido, aviso por correo al receptor y seguimiento del documento, la leyenda del emisor formal, y órdenes de entrega y guías de despacho (también por QR de la web, con la guía citada en la proforma); la factura se firma con la llave del teléfono o con la clave del certificado |
| Empresa | [docs/features/company.md](docs/features/company.md) | Espacio de trabajo empresarial: tareas, pagos, firmas, estructura societaria, expediente, personas y accesos, actividad y trazabilidad, con permisos por rol. Reales: accionistas (del SAREN desde el 2026-12-07), personas y accesos, **establecimientos** (sede y sucursales de `addresses/me`, y alta de sucursales) y, desde el 2026-11-17, el **expediente societario** (`companies/me/corporate-record`) |

Plantilla para features nuevas: [docs/features/_template.md](docs/features/_template.md).

---

## 9. Cómo agregar una feature

1. **Estructura**: `features/<nombre>/{data,domain,presentation}/`.
2. **`domain` primero**: entities y el repositorio abstracto, en Dart puro.
3. **`data`**: DTO con freezed, cliente retrofit, datasource y el `repository_impl` que traduce
   `DioException` a `Failure` y devuelve `Result`.
4. **`presentation`**: notifier con `@riverpod` y las pantallas, usando los componentes de
   `core/widgets/`.
5. **Ruta** en `core/router/routes.dart`. Si es pública, agregala a `Routes.publicRoutes`; lo que no
   esté ahí queda protegido por defecto.
6. **`make gen`** después de tocar clases anotadas.
7. **Los cuatro entregables obligatorios** (sin ellos el PR está incompleto):
   - `docs/features/<nombre>.md` según la plantilla
   - dartdoc (`///`) en todo miembro público — `public_member_api_docs` está activo y `analyze` falla
     sin eso
   - entrada en el índice de features de este README
   - tests
8. **Nota para QA** en `changelog.d/` si el MR trae un `feat`, `fix` o `perf`
   ([cómo escribirla](changelog.d/README.md)). El recorrido completo, de la rama a QA, está en
   [docs/flujo-de-trabajo.md](docs/flujo-de-trabajo.md).

Para la parte visual, seguí [docs/design-system.md](docs/design-system.md).

---

## 10. Tests

```bash
make test
fvm flutter test test/features/auth          # una carpeta
fvm flutter test --name "AppButton"          # por nombre
```

La carpeta `test/` espeja `lib/`. Qué hay cubierto hoy:

| Área | Qué verifica |
|---|---|
| `core/error/` | Mapeo de `DioException` a cada variante de `Failure` |
| `core/network/` | 401 concurrentes, espera a la rotación de `signin-switch`; política de reintentos |
| `core/session/` | Persistencia de tokens y transiciones de sesión |
| `core/router/` | El guard: rutas públicas, protegidas, login y logout |
| `core/widgets/` | Componentes: variantes, estados y regresiones |
| `features/auth/` | Repositorio, notifier con mocktail, widget test del login |
| `features/welcome/` | El arranque y la bienvenida: láminas, salidas, marca de vista, movimiento reducido y letra grande |

### Al escribir tests de layout

Cargá la fuente real, si no medís algo que no pasa en el dispositivo:

```dart
import '../../../support/load_app_fonts.dart';

void main() {
  setUpAll(loadAppFonts);
  // ...
}
```

Sin eso Flutter usa una fuente de reemplazo con otras métricas: con ella, el iPhone 17 Pro parecía
necesitar 89px más de los que realmente necesita.

---

## 11. Hooks y CI

`lefthook install` (parte de `make bootstrap`) deja instalados:

| Hook | Corre | Por qué ahí |
|---|---|---|
| `pre-commit` | `dart format --set-exit-if-changed` + `flutter analyze` | Segundos. Si tardara más, uno empieza a usar `--no-verify` y el hook deja de proteger |
| `pre-push` | `make test` (sin los tests `live`) | Antes de compartir código, no en cada commit |

[`.gitlab-ci.yml`](.gitlab-ci.yml) corre en GitLab en cada merge request y en cada push a `dev`.
Sus jobs arrancan a la vez, salvo los `verify-*`, que en los MR esperan a `run-verify`:

| Job | Qué hace |
|---|---|
| `run-verify` | Solo en los MR: botón manual que arranca los `verify-*`. Apretarlo cuando el MR está listo, y otra vez tras cada push nuevo (cada push es un pipeline nuevo); sin eso el pipeline queda bloqueado y el MR no se puede fusionar |
| `verify-codegen` | Código generado al día |
| `verify-lint` | Formato, análisis y tests de `tool/`. Muestra todos sus fallos de una vez |
| `verify-test` | Tests (sin los `live`), repartidos en tres jobs paralelos (`verify-test 1/3` a `3/3`) |
| `nota-qa` | Solo en los MR: exige la nota para QA en `changelog.d/` si hay commits `feat`, `fix` o `perf`, y que todas las notas estén bien escritas. La etiqueta `sin-nota-qa` la exime (después, «Run pipeline»: «Retry» no ve la etiqueta) |
| `build-apk-dev` | APK debug del flavor `dev`: atrapa lo que rompe Gradle, el manifest o un plugin nativo |
| `gitleaks` | Secretos en los commits del MR o del push a `dev` (plantilla compartida de ST, `infra/ci-templates`). Bloquea; las excepciones revisadas van en `.gitleaksignore` por huella |
| `trivy-deps` | Vulnerabilidades HIGH/CRITICAL con versión corregida en `pubspec.lock`, `ios/Podfile.lock` y los `Package.resolved` de SwiftPM. Bloquea; el informe completo queda en `trivy-deps.json`. Gradle no entra (sin lockfiles) |

Si el CI dice que el código generado está desactualizado, corré `make gen` y commiteá el resultado.

- **La lógica vive en [`tool/ci/`](tool/ci/)** y llama a los mismos targets del Makefile, sin `fvm`.
  Para reproducir un job en un contenedor, ver el encabezado de
  [`tool/ci/flutter_sdk.sh`](tool/ci/flutter_sdk.sh).
- **Flutter sale de `.fvmrc`.** La imagen (`ghcr.io/cirruslabs/flutter`) trae JDK y Android SDK, pero
  no Flutter 3.47.0: el job clona esa versión y la deja en la caché de GitLab (`.ci/`).
- **El APK solo compila en runners x86_64.** Los runners `seniat` son aarch64, y ahí
  `build-apk-dev` termina en amarillo («no se compiló») sin bloquear el MR. El job usa el tag de
  `ANDROID_RUNNER_TAG`: cuando el runner amd64 del proyecto (tag `seniat-amd64`) esté online, la
  variable de CI/CD del proyecto `ANDROID_RUNNER_TAG=seniat-amd64` (no protegida: si no, los MR
  siguen en `seniat`) lo manda ahí.
- **Todavía no saca entregas.** Las versiones de QA siguen saliendo del Mac con los targets del
  Makefile, pero el corte (número, CHANGELOG, commit y tag) ya usa los scripts de
  [`tool/release/`](tool/release/) que va a usar el CI. Los jobs de entrega (cortar, APK, Firebase y
  promover a staging) llegan con el hito 2 de la fase 2 ([docs/flujo-de-trabajo.md](docs/flujo-de-trabajo.md),
  [docs/releases.md](docs/releases.md)).

---

## 12. Builds de release

```bash
make build-apk-staging
make build-apk-prod
```

Ambos corren con `--obfuscate --split-debug-info=build/symbols` y
`--extra-gen-snapshot-options=--strip`. Ese último flag no es opcional: sin él Flutter advierte que
el `.so` queda con información DWARF sin ofuscar, lo que debilita el `--obfuscate`. Los archivos de
`build/symbols/` conservan su `debug_info`, así que `flutter symbolize` sigue funcionando.

**Guardá el contenido de `build/symbols/` junto a cada build que publiques.** Sin esos símbolos los
stack traces de crashes en producción son ilegibles, y son específicos de cada build: los de una
versión no sirven para otra. El directorio está gitignoreado a propósito.

### Entregas a QA

Seguir [docs/releases.md](docs/releases.md), la fuente única del proceso para Codex y Claude
Code. Las skills locales de entrada son [`.agents/skills/release/SKILL.md`](.agents/skills/release/SKILL.md)
y [`.claude/skills/release/SKILL.md`](.claude/skills/release/SKILL.md); ambas remiten a esa guía.
Cada entrega sale del commit con tag `vX.Y.Z+N`, su sección en [CHANGELOG.md](CHANGELOG.md) y
el mismo número para todas las plataformas y flavors incluidos. Los crea
[`tool/release/cut_release.py`](tool/release/cut_release.py) con las notas de `changelog.d/`, y las
notas de Firebase salen de [`tool/release/qa_notes.py`](tool/release/qa_notes.py).
**La `version:` del `pubspec.yaml` y el CHANGELOG no se cambian a mano fuera de ese proceso.**

Sin entorno indicado, QA usa dev; sin plataforma indicada, Android e iOS. Se incluye staging
cuando se pide; una entrega **solo staging** no distribuye dev. Los builds salen del Makefile,
con el target y config del flavor, y se conservan junto a sus símbolos:

```bash
make build-ipa-dev           # archive + IPA, release y ofuscados
make upload-ipa-dev          # sube ese archive a TestFlight con la cuenta de Xcode
make build-apk-dev-release   # APK firmado con la upload key; corta si falta android/key.properties
make distribute-apk-dev      # sube ese APK a Firebase App Distribution, grupo qa
```

Para el flavor `staging`, que apunta al servidor de QA de SENIAT (`apiq.seniat.gob.ve`), son los
mismos cuatro targets con `staging` en el nombre. Staging es otra app en App Store Connect
(`com.dlink.seniat.staging`) y otro proyecto de Firebase (`app-contribuyente-staging`), con su
propio grupo `qa`, y sus notas van en `notas-qa-staging.txt`. La subida a TestFlight no se hace
desde el Organizer: ahí los archives de dev y de staging se llaman igual («SeniatApp X.Y.Z (N)»), y
es fácil mandar uno a la app del otro. `upload-ipa-<flavor>` usa `ios/ExportOptions-upload.plist`
y, si ese build ya está en App Store Connect, Apple lo rechaza sin pisar nada. Ese servidor solo responde desde
Venezuela o desde la VPN: fuera de ahí la app abre, pero ningún request llega.

iOS llega a QA por TestFlight y Android por **Firebase App Distribution** (proyecto
`app-contribuyente-dev`, grupo `qa`). No se usa Firebase para iOS porque exige builds *ad hoc* con
el UDID de cada iPhone registrado. `distribute-apk-dev` usa la Firebase CLI con tu sesión
(`firebase login`) y toma como notas del release el `notas-qa.txt` que `qa_notes.py` deja junto al
APK.

Todos son release y ofuscados, y guardan el IPA (con su `.xcarchive`, que es lo que sube
`upload-ipa-<flavor>`) o el APK en `../releases/app-contribuyente-mobile/v<version>/`, fuera del repo, para
que `make clean` no se los lleve. Los símbolos van en `symbols/<flavor>/` dentro de esa carpeta:
los de un flavor no sirven para el otro. La carpeta se cambia con `RELEASES_DIR=...`. Antes de
compilar, `tool/check_qa_config.py` corta si `config/<flavor>.json` trae `USE_FAKE_AUTH` o
`DEMO_MODE` en `true`, si su `FLAVOR` es otro o si le falta algo que `AppConfig` exige al arrancar
(URL, HMAC, ambiente de BCS): `make bootstrap` lo crea con login falso y sin secreto, y una entrega a
QA no puede llevar login falso ni cerrarse al abrir.

### Firma, accesos y producción

Android usa la upload key cuando existe `android/key.properties`; sin ese archivo Gradle
cae a la firma debug. Los targets `build-apk-<flavor>-release` de QA impiden esa ausencia y
la guía exige verificar el certificado del APK resultante. No versionar el keystore ni sus claves.

Antes de cada entrega se comprueban configuración, sesión Firebase, cuenta de Xcode, firma,
perfiles, acceso a Git y build remoto máximo; una entrega anterior no acredita que sigan vigentes.
La subida a TestFlight no implica que Apple haya terminado de procesarla ni asignado testers.

El flavor prod existe y `make build-apk-prod` compila un APK, pero faltan el flujo AAB/Google
Play y los targets de IPA/subida de prod. Los requisitos y pendientes de producción están en
[docs/releases.md](docs/releases.md). La misma guía explica la comprobación de simbolización;
generar archivos de símbolos no demuestra que resuelvan una traza real.

---

## 13. Seguridad

Lo que ya está resuelto:

- **Cero secretos en el repositorio.** Los `config/*.json` están gitignoreados; solo se versiona el
  `.example`. Si algo parece necesitar una API key en el cliente, la respuesta es un endpoint en el
  backend.
- **Los tokens viven solo en `flutter_secure_storage`** (Keychain en iOS, AES-GCM con Android
  KeyStore). Nunca en `SharedPreferences`, nunca en un archivo, nunca en un log.
- **El header `Authorization` se redacta en los logs**, y el interceptor de logging solo se registra
  en debug.
- **Todo el tráfico es https.** Android con `usesCleartextTraffic="false"`; iOS **sin excepciones de
  ATS**. `AppConfig.validate()` además rechaza al arrancar cualquier `API_BASE_URL` que no sea https.
  No agregues excepciones "para probar rápido".
- **El token de sesión es opaco y no se renueva**: un 401 cierra la sesión, una sola vez aunque
  lleguen varios, y durante un `signin-switch` las requests esperan el token nuevo en vez de salir
  con el que el servidor acaba de invalidar.
- **Los releases van ofuscados**, con los símbolos fuera del repositorio.
- **Las API keys de Firebase están restringidas** a la app oficial (paquete + SHA-1 en Android,
  bundle id en iOS) y a las APIs que usa la app. Valores y procedimiento en
  [docs/firebase-api-keys.md](docs/firebase-api-keys.md).

### La validación de permisos es responsabilidad del backend

La app puede ocultar o deshabilitar UI según el rol del usuario, y eso está bien como comodidad de
UX. **Pero eso no es un control de seguridad.** Un cliente móvil es código en manos del usuario: se
puede inspeccionar, modificar y reemplazar. Cada endpoint debe validar por su cuenta que quien llama
tiene permiso para lo que pide, sin asumir nada de lo que la app haya mostrado u ocultado.

### Certificate pinning: no implementado

Está **documentado pero no activo**. El punto de engarce es el `HttpClientAdapter` en
[`lib/core/network/dio_client.dart`](lib/core/network/dio_client.dart), donde hay un boceto
comentado.

Dos cosas a resolver antes de implementarlo:

1. **Hay que pinear los dos clientes**, `buildDio()` y `buildBareDio()`. Si se pinea solo el
   principal, el logout queda como agujero: es tráfico autenticado saliendo sin pinning.
2. **Hay que resolver la rotación primero.** Pinear un único certificado deja la app inutilizable
   —y sin forma de arreglarla remotamente— el día que el backend lo renueve. Lo habitual es pinear la
   clave pública (SPKI), incluir al menos un pin de respaldo, y definir una fecha de caducidad del
   pin junto al equipo que administra el certificado.

---

## 14. Problemas frecuentes

| Síntoma | Causa y solución |
|---|---|
| **La app arranca en pantalla negra en iOS** | Falta el entitlements de Keychain. Corré `make ios-flavors` |
| `Target file "lib/main.dart" not found` | No existe: usá `-t lib/main_dev.dart` o los targets del `Makefile` |
| `StateError: API_BASE_URL vacía...` | Falta `--dart-define-from-file config/<flavor>.json` |
| `config/dev.json: no such file` | Corré `make bootstrap` |
| En Android no llegan las push ni Remote Config; logcat muestra 403 / `PERMISSION_DENIED` de Firebase Installations | La SHA-1 de tu llave debug no está en la API key de ese ambiente. Ver [docs/firebase-api-keys.md](docs/firebase-api-keys.md) |
| `Product Flavor dev contains custom resource values, but the feature is disabled` | Falta `buildFeatures { resValues = true }` en `build.gradle.kts`. Ya está puesto; no lo saques |
| `Dependency ':flutter_secure_storage' requires ... version 37` | `compileSdk` tiene que ser 37. Ya está fijado a mano |
| El CI dice que el código generado está desactualizado | `make gen` y commiteá el resultado |
| `flutter analyze` se queja de un miembro sin documentar | `public_member_api_docs` está activo: todo miembro público lleva `///` |
| El linter marca un `TODO` que no escribiste | `flutter_style_todos` lee la palabra española **"Todo"** al inicio de un comentario como un TODO mal formateado. Reformulá la frase |
| `pumpAndSettle timed out` en un test | Hay un `CircularProgressIndicator` en pantalla: usá `pump()` |
| Un provider no existe con el nombre esperado | `riverpod_generator` le saca el sufijo `Notifier`: `AuthNotifier` genera `authProvider` |
| Cambié versiones y `pub get` falla | Leé la sección 2 de [CLAUDE.md](CLAUDE.md): hay un conflicto real de `analyzer` entre `freezed` y `riverpod_generator` |
