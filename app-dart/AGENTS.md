# AGENTS.md — Guía para agentes del proyecto SeniatApp

Este archivo aplica a todo el repositorio. Su objetivo es dar a cualquier agente
el contexto operativo mínimo para hacer cambios seguros y coherentes sin volver
a descubrir las decisiones del proyecto.

## 1. Fuentes de verdad y orden de lectura

Antes de modificar código, leer en este orden:

1. `AGENTS.md` para el flujo de trabajo de agentes.
2. `CLAUDE.md` para las reglas técnicas completas y las trampas conocidas.
3. `README.md` para instalación, comandos, flavors, builds y operación diaria.
4. `docs/design-system.md` antes de tocar cualquier UI.
5. `docs/backend-api.md` antes de integrar cualquier endpoint: dónde publica el
   backend su documentación, la URL del ambiente dev y las diferencias entre lo
   documentado y lo desplegado.
6. `docs/features/<feature>.md` antes de tocar una feature existente.
7. Los specs o planes relevantes en `docs/superpowers/` y las imágenes fuente
   bajo `design seniat/` cuando el trabajo dependa de una maqueta.

Para sacar, compilar o subir una versión, activar la skill `release` local en
`.agents/skills/release/SKILL.md` (Codex) o
`.claude/skills/release/SKILL.md` (Claude Code) y leer
[docs/releases.md](docs/releases.md) antes de cambiar la versión o generar una
entrega. Ambas entradas consultan esa única guía; no mantener dos procedimientos.

`CLAUDE.md` es la especificación técnica detallada del repositorio. No duplicar
allí o aquí documentación extensa de una feature: mantenerla en
`docs/features/`. Si una decisión documentada cambia, actualizar su documento en
el mismo cambio.

## 2. Contexto del producto

- Aplicación móvil Flutter para contribuyentes del SENIAT.
- Solo Android e iOS. No agregar web, macOS, Linux ni Windows.
- Flutter `3.47.0` y Dart `3.13.0`, fijados en `.fvmrc`.
- Un único desarrollador: preferir simplicidad mantenible sobre capas o
  abstracciones ceremoniales.
- Documentación y comentarios en español. Código, identificadores, archivos,
  ramas y commits en inglés.
- Los textos visibles al usuario van en español correcto, con acentos.

Stack principal:

- Riverpod 3 con generación de código para estado e inyección.
- `go_router` para navegación y guards.
- `dio` + `retrofit` para red.
- `freezed` + `json_serializable` para modelos compatibles.
- `flutter_secure_storage` para tokens y preferencias actuales.
- `mocktail` y `flutter_test` para pruebas.

## 3. Antes de editar

1. Ejecutar `git status --short` y preservar todos los cambios ajenos. El
   worktree puede estar sucio; no restaurar, borrar ni reformatear trabajo que no
   pertenece a la tarea.
2. Leer el documento de la feature y los archivos vecinos. Buscar patrones
   existentes antes de crear una abstracción o componente nuevo.
3. Si hay una maqueta, inspeccionar la imagen correspondiente en
   `design seniat/`; no inferir medidas o contenido solo por el nombre.
4. Identificar si el cambio afecta archivos generados, rutas, configuración
   nativa, seguridad o documentación.
5. Hacer el cambio mínimo que resuelva el objetivo. No agregar dependencias ni
   ampliar el alcance sin aprobación.

No editar manualmente archivos `*.g.dart` ni `*.freezed.dart`. Sí se versionan,
pero siempre se regeneran desde sus fuentes.

## 4. Comandos obligatorios

En desarrollo local, Flutter y Dart se invocan siempre mediante FVM:

```bash
fvm flutter <command>
fvm dart <command>
```

Usar preferentemente los targets del `Makefile`:

```bash
make bootstrap   # config local, dependencias, codegen y hooks
make gen         # build_runner
make format      # formatea lib/ y test/
make analyze     # análisis; debe terminar con 0 issues
make test        # suite completa
make ci          # formato, análisis, tests y APK dev
make run-dev     # flavor dev con target y config correctos
```

No existe `lib/main.dart`. Para ejecutar o compilar manualmente siempre indicar
las tres piezas del flavor:

```bash
fvm flutter run --flavor dev -t lib/main_dev.dart \
  --dart-define-from-file config/dev.json
```

Tras modificar `@riverpod`, `@freezed`, `@JsonSerializable` o `@RestApi`, correr
`make gen` e incluir los generados actualizados. `build_runner 2.15` ya no
necesita `--delete-conflicting-outputs`.

Validación proporcional al cambio:

- Formato: `make format` o `fvm dart format <archivos>`.
- Cambio localizado: tests específicos y `make analyze`.
- Cambio transversal, de navegación, codegen, dependencias o plataforma:
  `make test` como mínimo.
- Antes de entregar una feature o cambio de alto riesgo: `make ci` si el entorno
  permite el build Android.

Informar con claridad qué se ejecutó, qué pasó y qué no se pudo ejecutar.

## 5. Arquitectura y dependencias

La estructura es Clean Architecture liviana y feature-first:

```text
lib/
  core/
    config/ error/ network/ preferences/ router/ session/ storage/
    device/ theme/ widgets/
  features/<feature>/
    data/
    domain/
    presentation/
  bootstrap.dart
  main_dev.dart
  main_staging.dart
  main_prod.dart
```

Reglas:

- `domain` es Dart puro: no importa Flutter, Dio, Riverpod ni `data`.
- DTOs viven en `data` y reflejan el contrato JSON. Entities viven en `domain`
  y reflejan el negocio.
- DTO → entity se transforma en `data`, nunca en UI o notifiers.
- Ningún `DioException` sale de `data`. Se convierte a `Failure` mediante el
  mecanismo central de `core/error/`.
- Los notifiers llaman al repositorio directamente. Crear un use case solo si
  combina fuentes o contiene lógica de negocio propia; documentar el motivo.
- No crear dependencias entre features. Elevar lo realmente compartido a
  `core/`.
- `core/` no importa features, salvo los puntos de composición explícitos:
  `bootstrap.dart` y `core/router/app_router.dart`.
- Riverpod es el contenedor de dependencias. No usar `get_it` ni otro service
  locator.
- Usar `Result<T>` y `Failure` propios con `switch` exhaustivo. No agregar
  `Either`, `dartz`, `fpdart` ni `fold()` alternativos.

Al agregar una variante de `Failure`, completar todos los pattern matches. No
interpretar códigos HTTP fuera de `core/error/error_mapper.dart`.

## 6. Riverpod, estado y sesión

- Usar la API actual de Riverpod 3 con codegen. `Ref` no es genérico y
  `StateNotifier` está descontinuado en este proyecto.
- El generador elimina el sufijo `Notifier`: `AuthNotifier` genera
  `authProvider`.
- Todo provider cuyo `build()` haga I/O debe desactivar el retry automático
  ilimitado con el patrón `_noAutoRetry` existente y ofrecer recuperación
  explícita.
- `SessionController` posee tokens y estado de sesión; los notifiers poseen el
  estado que pinta su feature. Ninguno navega.
- Un 401 no provoca navegación manual. La capa de red fuerza logout y el router
  reacciona mediante `refreshListenable`.
- El router escucha sesión y preferencias. Si un nuevo guard depende de otra
  fuente observable, incorporarla al mecanismo de refresco.

## 7. Red y seguridad

Mantener el orden de interceptores documentado en `buildDio`:

```text
Auth → Retry → Logging (solo debug) → Error
```

- No hay refresh: el token es opaco. Un 401 cierra la sesión una sola vez aunque lleguen varios;
  durante `signin-switch`/`signin-back` (`SessionController.rotatingToken`) las requests esperan el
  token nuevo.
- `POST /api/auth/logout` usa `buildBareDio()`, nunca el cliente autenticado.
- No reintentar POST salvo que esté marcado explícitamente como idempotente.
- No registrar `Authorization`; el logger solo corre en debug.
- Tokens exclusivamente en `flutter_secure_storage`.
- Cero secretos o API keys en código o archivos versionados.
- Solo HTTPS. No permitir cleartext en Android ni excepciones ATS en iOS.
- La autorización real siempre se valida en backend; ocultar UI no es un
  control de seguridad.
- Releases con ofuscación y símbolos separados, mediante los targets del
  `Makefile`.

## 8. Flavors y configuración

Hay tres flavors coexistentes:

| Flavor | Id | Nombre |
|---|---|---|
| `dev` | `com.dlink.seniat.dev` | SeniatApp |
| `staging` | `com.dlink.seniat.staging` | SeniatApp |
| `prod` | `com.dlink.seniat` | SeniatApp |

- `config/*.json` es local y está ignorado; solo se versiona
  `config/dev.example.json`.
- Leer valores de entorno únicamente desde `AppConfig`.
- `USE_FAKE_AUTH` solo puede resultar activo en `dev`.
- Android usa Kotlin DSL y `compileSdk = 37`; no convertir a Groovy ni volver al
  valor de Flutter.
- iOS usa Swift Package Manager para los plugins compatibles. La unica
  excepcion es el SDK nativo BCS 2.0.0, que entra como pod local. Usar
  `make ios-pods`; no migrar los demas plugins a CocoaPods ni agregar pods
  ajenos a BCS.
- Cambios de configurations o schemes iOS se aplican con
  `make ios-flavors`, no editando el proyecto a mano.
- Un plugin nativo nuevo requiere confirmar soporte `Package.swift`, permisos y
  textos de uso de iOS antes de integrarlo.

## 9. UI, diseño y accesibilidad

Leer `docs/design-system.md` antes de escribir UI.

- Usar tokens de `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius` y
  `AppSizes`. No introducir hexadecimales, tamaños tipográficos o radios
  literales en pantallas.
- Reusar `core/widgets/` en lugar de controles Material crudos. Extender el
  componente existente cuando falte una variante coherente.
- Un widget específico vive en la feature. Promoverlo a `core/` cuando una
  segunda feature realmente lo necesite.
- Las pantallas reciben callbacks; el router decide destinos. No llamar
  `context.go`, `context.push` o equivalentes desde una pantalla de feature.
- Mantener contenido desplazable y filas flexibles para 320 px de ancho y
  tipografía al 160 %, salvo excepciones expresamente documentadas.
- El diseño es el prototipo v3 en `../SeniatApp-03-11/src/app/v3`: las pantallas
  se rediseñan en su lugar. El PDF del comprobante de RIF no se toca. Lo que el
  backend no da se simula y va a `docs/redesign-v3-backend-gaps.md`.
- Mantener áreas táctiles, semántica, contraste y textos accesibles. Las
  ilustraciones decorativas deben excluirse de semántica cuando el contenido ya
  expresa su significado.
- No inventar dark mode desde una maqueta clara: seguir la política documentada
  en el sistema de diseño.
- No hay golden tests actualmente; comparar manualmente con las imágenes cuando
  la fidelidad visual sea parte del cambio.

## 10. Modelos y generación

- Freezed 3 usa `@freezed abstract class` para data classes y
  `@freezed sealed class` para uniones.
- Con el set actual, Freezed 3.2.5 genera código inválido para clases con campos
  `List` o `Set`. Escribir esas clases a mano con `@immutable`, siguiendo
  `PersonalDashboard`, `CompanyDashboard` o `NotificationSetupState`.
- No actualizar paquetes de codegen a ciegas. Existe un conflicto real entre
  las restricciones de `analyzer` de Freezed y Riverpod.
- Antes de cambiar versiones, consultar compatibilidades actuales y actualizar
  la tabla de pins en `CLAUDE.md` en el mismo cambio.
- No agregar ningún paquete sin proponerlo y obtener aprobación. Primero
  demostrar por qué el SDK o las dependencias existentes no alcanzan.

## 11. Navegación

- Las rutas y guards se centralizan en `core/router/`.
- Toda ruta no declarada pública se considera protegida por defecto.
- Para onboarding, construir URLs únicamente con
  `OnboardingRoutes.pathFor`; una ruta con parámetros sin resolver puede
  matchear silenciosamente en `go_router`.
- El Home es un `StatefulShellRoute.indexedStack` de cuatro ramas. El perfil de
  empresa oculta Documentos; preservar la corrección que devuelve a la rama 0
  si la rama activa deja de existir en la barra.
- Usar `PendingDesignScreen` para destinos cableados cuyo diseño aún no existe,
  siguiendo los patrones actuales.

## 12. Pruebas

Ubicar tests reflejando `lib/` bajo `test/`.

- Repositorios: éxito, traducción de fallos y DTO → entity.
- Notifiers: transiciones principales, errores, reintentos y efectos sobre
  sesión o persistencia.
- Router: guards, rutas nuevas, callbacks y cambios de perfil/rama.
- Widgets: contenido, interacción y estados relevantes.
- Pantallas: incluir resiliencia a 320 px y `textScaleFactor` 1.6 cuando aplique.
- Tests de medidas tipográficas deben cargar la fuente real mediante
  `test/support/load_app_fonts.dart`.
- Reemplazar hardware, almacenamiento y red mediante providers, fakes o
  `mocktail`; no hacer I/O real en tests unitarios o de widgets.
- Registrar `addTearDown(container.dispose)` para cada `ProviderContainer` de
  prueba.
- Cubrir exhaustivamente enums y rutas derivadas cuando agregar un valor deba
  obligar a tomar una decisión de navegación o UI.

## 13. Documentación de features

Una feature nueva o una modificación sustantiva requiere:

1. `docs/features/<feature>.md` siguiendo `_template.md`.
2. Dartdoc `///` para cada miembro público; explicar el porqué.
3. Entrada o actualización en el índice de features del `README.md`.
4. Tests acordes a la capa modificada.

El documento debe cubrir propósito, endpoints y contratos, entities/DTOs,
estados, rutas, decisiones, fuera de alcance y pruebas. Si no hay backend o DTO,
decirlo explícitamente en lugar de crear capas vacías.

## 14. Calidad y entrega

- Las entregas móviles siguen [docs/releases.md](docs/releases.md): alcance por
  entorno/plataforma, accesos vigentes, controles, versión, notas, builds, tag y
  distribución. Reutilizar las autorizaciones ya dadas para el mismo alcance.
- No cambiar `version:` en un commit aislado ni reutilizar binarios de otro flavor.
  Un pedido solo para staging no incluye dev. La rama de release sigue siendo
  `dev`. Producción requiere completar el flujo documentado como pendiente.
- `fvm flutter analyze` debe terminar con 0 issues.
- `lines_longer_than_80_chars` aplica también a Dartdoc.
- Todo `ignore` necesita un comentario justificativo.
- No editar el bloque de plataformas excluidas en `analysis_options.yaml`; lo
  mantiene Flutter.
- No iniciar una línea de comentario en español con `Todo`, porque el linter la
  interpreta como un TODO inválido.
- Mantener `pubspec.yaml` ordenado alfabéticamente.
- No corregir problemas ajenos ni hacer refactors oportunistas durante una
  tarea localizada.
- Al finalizar, revisar `git diff --check`, el diff completo y `git status` para
  confirmar que solo se cambió lo previsto.
- La entrega debe resumir archivos cambiados, comportamiento logrado, pruebas
  ejecutadas y cualquier limitación pendiente.

## 15. Trampas nativas importantes

- iOS necesita `Runner.entitlements` con Keychain; sin ello secure storage puede
  producir pantalla negra. Reaplicar con `make ios-flavors`.
- `MainActivity` debe extender `FlutterFragmentActivity` para `local_auth`.
- En iOS, pedir permisos sin su clave y descripción en `Info.plist` causa crash.
- No retirar el workaround de `camera_android_camerax` en
  `android/build.gradle.kts` sin verificar que la dependencia ya corrigió el
  problema con AGP 9.
- `local_auth` 3 usa parámetros planos y `LocalAuthException`; no copiar API de
  versiones 2.x.
- `Positioned` debe ser hijo directo de `Stack`.
- `LinearProgressIndicator.semanticsValue` debe ser parseable como número.
- `AppTextField` unifica errores externos y de validator mediante
  `forceErrorText` + `errorBuilder`; preservar ese camino.

Ante cualquier contradicción o duda, detener la expansión del cambio, releer
`CLAUDE.md` y el documento de la feature, y elegir la solución más pequeña que
respete las decisiones ya probadas.
