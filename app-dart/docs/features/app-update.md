# Feature: versión mínima forzada

## Qué resuelve

Deja fuera de uso las versiones de la app que ya no funcionan contra el backend. La primera vez es el
corte al token opaco (`../docs/CAMBIOS_CLIENTES_WEB_MOVIL.md` en la raíz del workspace): ese día se
sube el mínimo en la consola de Firebase y las versiones anteriores muestran «Actualiza la app» en
vez de fallar en el login. Sirve igual para cualquier corte futuro.

Pedido de backend: el mecanismo tiene que estar publicado **antes** del corte. Solo protege a las
versiones que ya lo traen: una instalada sin él no se puede forzar.

## Endpoints que consume

No consume endpoints del backend. Lee **Firebase Remote Config** del proyecto de cada flavor
(`app-contribuyente-dev`, `app-contribuyente-staging`, `app-contribuyente`):

| Clave | Tipo | Default | Qué hace |
|---|---|---|---|
| `min_supported_build` | Número | `0` | Build más bajo que puede usarse: el `+N` del `pubspec.yaml` (v0.26.0+37 es el 37). Un build **menor** queda bloqueado; uno igual entra. `0` o negativo no bloquea nada |
| `update_url` | Texto | `''` | Página del botón «Actualizar»: la tienda, TestFlight o Play interno. Solo `https` con host; cualquier otra cosa se toma como ausente y la pantalla no muestra botón |

Un mínimo distinto para iOS y Android se hace con las **condiciones de plataforma** de la consola
sobre la misma clave, no con dos claves.

Paquete: `firebase_remote_config` 6.7.0, del mismo lanzamiento que `firebase_core` 4.15.0 y
`firebase_messaging` 16.7.0 (la 7.x exige `firebase_core` 5). Aprobado por Ezequiel el 2026-12-04.

## Modelo de datos

- **`UpdatePolicy`** (`core/app_update/update_policy.dart`, Dart puro): `minimumBuild` y `updateUrl`.
  `blocks(installedBuild)` es la regla: bloquea si el build instalado es menor; sin build conocido no
  bloquea.
- **`UpdatePolicySource`** (`core/app_update/update_policy_source.dart`): `cached()` devuelve lo que el
  teléfono ya tiene, sin red; `fetch()` descarga y activa. `RemoteConfigUpdatePolicySource` la
  implementa sobre Remote Config y fija una sola vez los ajustes (`fetchTimeout` 15 s; intervalo mínimo
  de 5 min en `dev`, 30 en `staging` y `prod`) y los defaults. `DisabledUpdatePolicySource` es la
  de un teléfono donde Firebase no arrancó: no bloquea.
- **Build instalado**: `PackageInfo.fromPlatform().buildNumber` (`installedBuildProvider`).

## Estados

`UpdateGate` (`core/app_update/update_gate.dart`) es un `ChangeNotifier` que el router suma a su
`refreshListenable`, como `SessionController`.

| Estado | UI | Transiciones |
|---|---|---|
| Sin bloqueo | La app normal | Pasa a bloqueada si `restore` o `refresh` traen un mínimo mayor al build instalado |
| Bloqueada | «Actualiza la app» desde cualquier ruta, con sesión o sin ella | Vuelve a la app si la consola baja el mínimo: al login, o al Inicio con sesión |

Cuándo se consulta:
1. **`restore()`** en `bootstrap()`, antes del primer frame y en paralelo con la sesión: aplica la
   copia del teléfono, sin red, con tope de 3 s. Una versión ya bloqueada no ve ni un instante del
   login.
2. **`refresh()`** después de `runApp`, sin esperarlo, y en cada vuelta a primer plano
   (`appForegroundProvider`). Dos llamados a la vez comparten la descarga.

**Nunca bloquea por un error.** Si la consola falla se conserva lo que se sabía; si no se puede leer
el build, no se bloquea. Una versión bloqueada sigue bloqueada sin red, porque Remote Config guarda
la copia en el teléfono.

## Rutas

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/actualizar` (`Routes.updateRequired`) | `UpdateRequiredScreen` | No |

El guard (`_guard` en `app_router.dart`) la resuelve antes que la sesión, el onboarding y las
notificaciones. El splash termina su animación: su callback navega y ese destino cae en la
pantalla. La pantalla no tiene «Volver» y bloquea el gesto del sistema (`PopScope`). «Actualizar»
abre `update_url` con `ExternalLinkService`.

## Decisiones de diseño

- **Remote Config y no un endpoint del backend** (Ezequiel, 2026-12-04): lo controla el equipo de la
  app desde la consola, cada flavor con su proyecto, y no depende de que backend lo exponga.
- **Número de build y no nombre de versión** (Ezequiel, 2026-12-04): sube en cada entrega, es igual
  en las dos plataformas y distingue dos builds de la misma versión (`0.26.0+37` y `+38`).
- **Página desde la consola** (Ezequiel, 2026-12-04): sirve para TestFlight, Play interno y la tienda
  pública sin publicar otra versión. Sin ella, el texto pide actualizar desde la tienda.
- **Fallar abierto**: si no se sabe, se deja pasar. Bloquear a todos por una consola caída sería
  peor, y una versión vieja que se cuela igual la rechaza el backend.
- **La sesión no se cierra** al bloquear: no hace falta, y al bajar el mínimo la persona sigue donde
  estaba.
- **Sin escucha en tiempo real** (`onConfigUpdated`): alcanza con el arranque y cada vuelta a primer
  plano, y no deja una conexión abierta.

## Fuera de alcance

- Aviso de actualización **opcional** («hay una versión nueva»): solo existe el bloqueo.
- Abrir la tienda con el id de cada plataforma: lo da `update_url`.
- Mensajes editables desde la consola.

## Cómo se usa el día de un corte

1. Publicar en las tiendas la versión que funciona con el backend nuevo.
2. En la consola de Firebase del flavor, Remote Config: `min_supported_build` = su build, y
   `update_url` con la página de la tienda. Publicar los cambios.
3. Las apps abiertas lo toman al volver a primer plano, y las demás al abrirse, dentro del
   intervalo mínimo (30 min en `staging` y `prod`).

## Tests

- `test/core/app_update/update_gate_test.dart`: la regla de `UpdatePolicy`, `restore` y `refresh`,
  la consola caída, el build ilegible, que no avise sin cambios, la descarga compartida y el tope de
  `restore`.
- `test/core/app_update/remote_config_update_policy_source_test.dart`: lectura de las claves con
  Remote Config mockeado, URL que no es `https`, mínimo negativo, ajustes una sola vez y reintento
  si fallan.
- `test/features/app_update/update_required_screen_test.dart`: textos con y sin página, el gesto de
  volver y 320 px con texto al 160 %.
- `test/core/router/app_router_test.dart`, grupo «version minima (Remote Config)»: bloqueo sin y con
  sesión, apertura de la página, subir y bajar el mínimo con la app abierta, build igual al mínimo.

No cubren: Remote Config real (se prueba en el teléfono cambiando la consola de `dev`), ni la vuelta
a primer plano de punta a punta.
