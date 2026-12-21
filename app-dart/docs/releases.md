# Publicar versiones de SeniatApp

Guía operativa compartida por Codex y Claude Code. Es la fuente única del proceso de
release; las skills de `.agents/skills/release/` y `.claude/skills/release/` remiten
a este archivo. Leer también `AGENTS.md`, `CLAUDE.md` y los targets del `Makefile`
antes de ejecutar una entrega. Los comandos siguientes parten de la raíz de
`app-contribuyente-mobile`. El recorrido de un cambio desde su rama hasta QA, para el
equipo, está en [flujo de trabajo](flujo-de-trabajo.md).

## Modo de entrega

Hay dos modos, y el corte (número, CHANGELOG, commit y tag) es el mismo script en los
dos: [`tool/release/cut_release.py`](../tool/release/cut_release.py).

| Modo | Cuándo aplica | Android | iOS |
|---|---|---|---|
| **Mac** | Mientras `.gitlab-ci.yml` no tenga el job `cortar-version` | Este documento, [Procedimiento de QA](#procedimiento-de-qa) | Igual |
| **GitLab** | Cuando `.gitlab-ci.yml` tiene `cortar-version` (hito 2 de la fase 2 del CI) | [Entregas desde GitLab](#entregas-desde-gitlab) | [iOS de un tag existente](#ios-de-un-tag-existente) |

Comprobarlo al empezar cada entrega con `grep -q '^cortar-version:' .gitlab-ci.yml`.
En modo GitLab no se compila ni se sube Android desde el Mac salvo una emergencia que
el usuario pida explícitamente.

Las notas de cada cambio las escribe su MR en `changelog.d/`
([reglas](../changelog.d/README.md)). El CHANGELOG y las notas de Firebase se generan
desde ahí: no se redactan a mano en la entrega.

## Alcance de la petición

- Una entrega a QA sin entorno indicado usa `dev`; sin plataforma indicada incluye
  Android e iOS. Añadir `staging` cuando el usuario lo pida. Si pide **solo staging**
  o **solo una plataforma**, ejecutar únicamente esa combinación.
- El commit de entrega y su tag se crean siempre en `dev`; `staging` y `main`
  solo reciben commits ya taggeados (ver [Ramas](#ramas)).
- «Preparar» o «compilar» deja los artefactos listos. «Subir» o «distribuir» incluye
  los destinos solicitados. Aplicar las autorizaciones que el usuario ya dio;
  identificar por separado si incluyen push de rama/tag y envío a testers.
- Si falta autorización para una acción externa, preparar primero los binarios
  verificados y las notas concretas; pedir únicamente la autorización pendiente.
  No volver a pedir una aprobación ya concedida para el mismo alcance.
- Una revisión o actualización de esta documentación no autoriza una publicación.

## Ramas

Desde el 2026-11-30 cada ambiente tiene su rama (decisión de Ezequiel). La rama
dice qué código tiene cada ambiente; el flavor, contra qué servidor corre.

| Rama | Qué contiene | Cómo avanza |
|---|---|---|
| `dev` | El trabajo diario y las entregas de dev | Commits normales y `chore(release)` con su tag |
| `staging` | Lo último entregado a QA en staging | Solo fast-forward a un commit taggeado de `dev` |
| `main` | Lo publicado en producción (pendiente) | Solo fast-forward desde `staging` |

- `staging` y `main` **no reciben commits propios**: ni versión, ni CHANGELOG, ni
  arreglos. Así nunca divergen de `dev` y no hay que traer nada de vuelta. Un
  arreglo urgente para staging se hace en `dev` con su propia entrega.
- Antes de cada entrega con staging, comprobar que `origin/staging` sea ancestro
  del commit a entregar (`git merge-base --is-ancestor origin/staging HEAD`). Si
  no lo es, alguien escribió en `staging`: resolverlo con el usuario, sin forzar.
- Una entrega de dev y staging en la misma petición usa el mismo commit y el mismo
  tag para los dos flavors, como siempre.
- Promover a staging algo ya entregado en dev (sin código nuevo) no crea versión:
  se compila el flavor `staging` desde ese tag (`git checkout vX.Y.Z+N`, árbol
  limpio) y se avanza `staging` hasta él.
- Ninguna operación usa `--force` sobre `dev`, `staging` ni `main`.

## Entornos y destinos

| Flavor | Application id / bundle id | iOS para QA | Android para QA |
|---|---|---|---|
| `dev` | `com.dlink.seniat.dev` | TestFlight, app SeniatApp | Firebase `app-contribuyente-dev`, grupo `qa` |
| `staging` | `com.dlink.seniat.staging` | TestFlight, app SeniatApp Staging | Firebase `app-contribuyente-staging`, grupo `qa` |
| `prod` | `com.dlink.seniat` | Flujo de producción pendiente de completar | Flujo de producción pendiente de completar |

Staging apunta al servidor de QA de SENIAT (`apiq.seniat.gob.ve`), accesible desde
Venezuela o mediante la VPN autorizada. Los datos y cuentas de dev pueden no existir
en staging. Cada flavor se compila con su configuración; renombrar un binario de
dev no lo convierte en staging.

Staging también se publica en Play (pista interna): el procedimiento de la huella de Play App
Signing de §Producción aplica a su primera subida a Play.

## Comprobaciones antes de una entrega

Revalidar en cada ejecución. La existencia de archivos, un archive anterior o una
sesión guardada no demuestra que los accesos sigan vigentes. No fijar en la skill
el último build, el estado del árbol ni el resultado de una consulta al llavero.

| Comprobación | Evidencia necesaria |
|---|---|
| Código | `git fetch origin` exitoso; rama `dev` limpia, sin atrasos ni divergencia; con staging incluido, `origin/staging` ancestro del commit a entregar |
| Herramientas | FVM con el SDK de `.fvmrc`; Android SDK/JDK para Android; Xcode seleccionado y macOS para iOS |
| Configuración | `config/<flavor>.json` válido, con el flavor correcto, HTTPS y sin login falso ni demo |
| Android | `android/key.properties` completo, keystore referenciado accesible y firma del APK verificada |
| iOS | Cuenta de Xcode con acceso al equipo configurado en `ios/ExportOptions-upload.plist`, certificado/clave privada y perfil para el bundle solicitado |
| Firebase Android | CLI autenticada y permisos de App Distribution para el proyecto y grupo correspondientes |
| Número de build | Mayor build real de TestFlight de las apps incluidas y de otros destinos donde pueda haber subidas externas |
| Backend staging | Acceso desde Venezuela/VPN para las pruebas que necesiten el servidor |

Configuración local y dependencias:

- `python3 tool/check_qa_config.py dev` y/o `staging` valida los requisitos de QA sin
  imprimir secretos. Los targets de entrega también lo ejecutan.
- Para QA hacen falta `API_BASE_URL`, `HMAC_CLIENT_ID`,
  `HMAC_CLIENT_SECRET_SAIME` y `BCS_ENVIRONMENT`; `USE_FAKE_AUTH` y `DEMO_MODE` deben
  estar desactivados y `FLAVOR` debe coincidir.
  El script comprueba presencia, flavor y flags; complementar con las reglas de
  `AppConfig.validate()`: URL con `https://` y ambiente BCS con formato de etiqueta
  de dominio, sin esquema ni puntos. El script no valida esos dos formatos.
- Firebase Android: `android/app/src/<flavor>/google-services.json`. Firebase iOS:
  `ios/config/<flavor>/GoogleService-Info.plist`. Comprobar correspondencia con el
  paquete/bundle y proyecto de destino. No confundirlos con llaves de servicio.
- El SDK nativo BCS necesita el AAR de `android/app/libs/`, el pod local
  `ios/bcssdk/` y el plugin declarado en `pubspec.yaml`. Ante dependencias faltantes,
  seguir `README.md`; no migrar el resto de plugins iOS a CocoaPods.
- Usar `make ios-pods` si hay que instalar BCS y `make ios-flavors` si hay que
  reaplicar schemes/configurations. Si esto modifica archivos versionados,
  resolverlos antes del commit que se va a distribuir.
- Para diagnosticar firma iOS: `xcodebuild -version` y
  `security find-identity -v -p codesigning`. Cero identidades desde una sesión
  restringida no prueba que la cuenta de Apple carezca de certificados: comprobar
  acceso/desbloqueo del llavero, cuenta de Xcode y provisioning. No crear ni revocar
  certificados como respuesta automática.
- Para Firebase, comprobar la sesión con `firebase login:list` y el acceso de solo
  lectura con `firebase apps:list --project <proyecto>`. Evitar mostrar correos,
  tokens o JSON de autenticación en el informe. Reautenticar solo si hace falta.
- Los config reales, keystores, contraseñas y claves de servicio no se versionan
  ni se copian a las notas. Aprovechar la configuración local existente.

Si falta algo, indicar exactamente qué y continuar las partes independientes que
se puedan preparar. No solicitar credenciales que ya estén configuradas ni inferir
permisos vigentes a partir del historial de entregas.

## Número de versión

`pubspec.yaml` contiene `X.Y.Z+N`. El mismo commit usa el mismo número en todas las
plataformas y flavors incluidos. La versión describe el código; el flavor, el
entorno. No cambiar la versión en un commit aislado fuera de este proceso.

El número lo calcula el corte (`tool/release/versioning.py`), no se elige a mano:

| Commits desde el último tag, excluyendo `chore(release)` | Versión antes de producción |
|---|---|
| Algún `feat` | `0.(Y+1).0` |
| Algún `fix` o `perf`, sin `feat` | `0.Y.(Z+1)` |
| Solo cambios internos (`ci`, `chore`, `docs`, `refactor`, `test`…) | El corte se niega: QA no verá novedades. Si el usuario lo pide igualmente, `--force` (o `FORZAR=1` en GitLab) da `0.Y.(Z+1)` |
| Ninguno | No hay entrega. Recompilar una versión ya cortada no crea otra: ver [iOS de un tag existente](#ios-de-un-tag-existente) |

`N` es el mayor entre el build del pubspec y el de todos los tags `v*`, más uno. En
modo Mac, antes de compilar, comparar además `N` con el build más alto de TestFlight
de las apps incluidas: si el remoto ya tiene ese `N` o uno mayor, deshacer el corte
local (ver [Recuperación de errores](#recuperación-de-errores)) y resolverlo con el
usuario. No asumir que el último tag coincide con la última subida externa.

Comunicar el número y su motivo. Un número distinto del calculado es una excepción
que decide el usuario y que se anota en la entrega. La primera salida a producción
requiere indicación del usuario y será `1.0.0`; la tabla `0.x` no define el
versionado posterior de producción.

## Procedimiento de QA

### 1. Estado y alcance

```bash
git fetch origin
git status --short --branch
git describe --tags --abbrev=0 --match 'v*'
git log <tag>..HEAD --no-merges --format='%h %s'
ls changelog.d/
```

Las notas que van a salir son los archivos de `changelog.d/` (salvo `README.md` y
`_template.md`). Si hay commits `feat`/`fix` sin nota, avisar antes de cortar: esos
cambios no aparecerán en el CHANGELOG.

Si la entrega incluye staging, además:

```bash
git merge-base --is-ancestor origin/staging HEAD && echo ok
```

Estar en `dev`, sin cambios versionados ni archivos sin seguimiento. Preservar el
trabajo ajeno; no hacer stash, commit, descarte ni cambio de rama automático para
forzar este requisito. Resolver el alcance de esos cambios con el usuario.

Si falla fetch, falta un tag o la rama está atrasada/divergida, resolverlo antes
de cortar la entrega. Si está adelantada, comunicar qué commits saldrían en el
push. Registrar plataformas, flavors y destinos autorizados.

### 2. Calidad

Ejecutar en este orden; cualquier fallo impide publicar:

```bash
fvm dart format --output=none --set-exit-if-changed lib test
fvm flutter analyze
make test
make gen
git status --porcelain
```

Análisis con cero issues y estado final vacío. `make test` excluye los tests
`live`; `fvm flutter test` sin ese filtro no es equivalente. Si codegen modifica
archivos, resolver y validar esos cambios antes de continuar. Una entrega urgente
conserva estos controles.

### 3. Cortar: versión, CHANGELOG, commit y tag

El corte local usa el mismo script que el job de GitLab, sin empujar nada. El commit
y el tag llevan la identidad de Git de quien corta (en GitLab, la del bot):

```bash
RELEASE_BOT_NAME="$(git config user.name)" RELEASE_BOT_EMAIL="$(git config user.email)" \
python3 tool/release/cut_release.py --no-push \
  --user <usuario de GitLab de quien corta> --user-name "<su nombre>" \
  --allowlist tool/release/cortan.txt --expected-sha "$(git rev-parse origin/dev)"
```

El script comprueba que el usuario esté en `cortan.txt` y que `HEAD` sea la punta de
`origin/dev`. Después calcula el número, junta `changelog.d/` en la sección nueva del
CHANGELOG (fecha de Caracas), borra esos archivos, cambia la `version:` del pubspec,
hace el commit `chore(release): vX.Y.Z+N` (cuerpo `Cut-by: <usuario>`) y el tag
anotado con la sección. Si no hay nada visible para QA, se niega: `--force` solo si el
usuario lo pide.

Mostrar el número, la sección generada (`git show --stat HEAD` y la sección del
CHANGELOG) y qué probar. Si la sección no sirve (faltan notas, una nota está mal),
deshacer el corte local y corregir las notas en `dev` antes de volver a cortar; no se
edita el CHANGELOG de la versión a mano. Datos de prueba personales van solo en las
notas privadas, nunca en `changelog.d/` ni en el CHANGELOG.

### 4. Compilar y verificar

Ejecutar solo las filas solicitadas, desde el commit de entrega y con árbol limpio:

| Flavor | iOS | Android |
|---|---|---|
| `dev` | `make build-ipa-dev` | `make build-apk-dev-release` |
| `staging` | `make build-ipa-staging` | `make build-apk-staging-release` |

Los artefactos quedan en `../releases/app-contribuyente-mobile/vX.Y.Z+N/`:

- `SeniatApp-<flavor>-vX.Y.Z+N.ipa` y su `.xcarchive` para iOS.
- `SeniatApp-<flavor>-vX.Y.Z+N.apk` para Android.
- `symbols/<flavor>/` para los símbolos de esa entrega. En Android incluye
  `mapping.txt`, el mapa de R8: las clases Java/Kotlin salen renombradas y un stack
  trace nativo se lee con
  `~/Library/Android/sdk/cmdline-tools/latest/bin/retrace symbols/<flavor>/mapping.txt <stacktrace.txt>`.

Los APK no se compilan en el repo, sino en una copia del árbol de trabajo en
`/private/tmp/seniatapp-build/app` (`NEUTRAL_BUILD_DIR` en el `Makefile`). Así
`libapp.so` no lleva la ruta de esta máquina (SEG-MOV-010-01 del pentest). La
primera compilación ahí es completa. Nunca corras dos builds de APK a la vez: se
pisarían en la misma copia. Para revisar un APK, usa `strings` sobre su `libapp.so`.
La única ruta `file://` que debe aparecer es la de `/private/tmp/seniatapp-build`.
iOS todavía compila desde el repo.

Si se cambia `RELEASES_DIR`, usar el mismo valor en builds, notas y subidas.
Mantener binarios, archives, símbolos y notas fuera del repositorio. Conservar los
símbolos exactos: los de otro flavor/build no sirven para simbolizar un crash.

Verificar una vez por flavor y plataforma construida. Sustituir `F` y `R`:

```bash
F=staging
R='../releases/app-contribuyente-mobile/vX.Y.Z+N'
/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties' \
  "$R/SeniatApp-$F-vX.Y.Z+N.xcarchive/Info.plist"
```

Para Android, localizar el directorio de build-tools instalado en el SDK y asignarlo
a `BT`; no asumir que el SDK vive en una ruta fija:

```bash
APK="$R/SeniatApp-$F-vX.Y.Z+N.apk"
"$BT/aapt2" dump badging "$APK"
"$BT/apksigner" verify --print-certs "$APK"
git status --porcelain
```

Comprobar bundle/package de la tabla, `X.Y.Z`, build/versionCode `N`, firma válida
de Android que no diga `Android Debug` y árbol limpio. No entregar un APK debug ni
reutilizar algo que ya estaba en `build/`. No taggear ni subir si falla una
compilación o verificación.

Los controles de artefacto de `CLAUDE.md`, sección 5, los corre
`tool/check_release_artifact.py`. Lo llaman los targets de compilación de arriba al
terminar, y `distribute-apk-*` y `upload-ipa-*` otra vez antes de subir. Revisa:
- textos demo y los de «Saltar verificación» fuera de dev, en `libapp.so` o en
  `App.framework/App`;
- `DebugProbesKt.bin` y `kotlin-tooling-metadata.json`;
- que cada `classes*.dex` haya pasado por R8 en modo release, por el marcador
  `~~R8{"backend":"dex","compilation-mode":"release",…}` que R8 deja en el dex
  (SEG-APP-008-02), y que `symbols/<flavor>/mapping.txt` sea el de ese APK: su
  `pg_map_id` tiene que coincidir con el del dex, y alguna clase de
  `com.dlink.seniat` tiene que aparecer renombrada (con `-dontobfuscate` R8 igual
  marca el dex);
- paquete o bundle id y versión del flavor;
- que el binario apunte a la API de su ambiente;
- el manifest fusionado: componentes exportados sin permiso (incluida
  `FaceVerifyActivity`), `allowBackup`, `debuggable` y tráfico sin cifrar;
- la firma con la clave debug.

El informe queda junto al binario, en `<artefacto>.check.txt`. Si el target corta
con `Resultado: NO APTO`, no se entrega ni se sube: se corrige la causa y se vuelve
a compilar, nunca se salta el chequeo. En iOS, `/Users/` y `3DLINK` salen como aviso
mientras el IPA se siga compilando desde el repo. Para revisar un binario suelto:
`python3 tool/check_release_artifact.py --flavor F --version X.Y.Z+N <apk|xcarchive>`.
La evidencia original está en
[endurecimiento de seguridad](security-hardening-2026-11.md).

### 5. Textos de QA

El tag ya lo creó el corte. Las notas de Firebase se generan desde el CHANGELOG, solo
para los flavors solicitados:

```bash
R='../releases/app-contribuyente-mobile/vX.Y.Z+N'
python3 tool/release/qa_notes.py --flavor dev --tag vX.Y.Z+N --out "$R/notas-qa.txt"
python3 tool/release/qa_notes.py --flavor staging --tag vX.Y.Z+N \
  --previous-tag "$(git describe --tags --abbrev=0 --match 'v*' origin/staging)" \
  --out "$R/notas-qa-staging.txt"
```

Las de staging juntan todas las versiones desde la que tenía staging y quitan lo
marcado `solo: dev`. Firebase envía esas notas a los testers del grupo `qa`. Preparar
además «Qué probar» para TestFlight en texto plano a partir de esas notas, con menos
de 4000 caracteres; contar con `wc -m`. Si hay que resumir, conservar el detalle en
las notas de QA. Los datos de prueba autorizados van solo por el canal privado.

### 6. Subir iOS

Mostrar las notas concretas y comprobar qué acciones externas están autorizadas.
Si ya lo están, continuar. Ejecutar solo los flavors con iOS solicitado:

```bash
make upload-ipa-dev
make upload-ipa-staging
```

Cada comando sube el archive preservado de ese flavor con la cuenta de Xcode y
`ios/ExportOptions-upload.plist`. Verificar `Upload succeeded` y
`** EXPORT SUCCEEDED **`. No usar Organizer: los archives de dev y staging tienen
el mismo nombre visible y es fácil seleccionar el incorrecto. Los avisos
`Upload Symbols Failed` de `bcssdk` y `MegaMatcherIdClient` son conocidos porque
esos frameworks llegan sin dSYM; no sustituyen la comprobación de éxito global.

Si se entrega solo Android, omitir este paso. Si iOS está incluido y falla, no
hacer push ni continuar distribuyendo como si la entrega completa hubiese salido.
Informar qué parte se completó y conservar sus evidencias.

### 7. Push

Con autorización de push vigente, hacerlo después de todas las subidas iOS
solicitadas exitosas; en una entrega solo Android, después de verificar builds,
tag y notas:

```bash
# Solo dev:
git push --atomic --follow-tags origin dev
# Con staging (el mismo commit avanza las dos ramas a la vez):
git push --atomic --follow-tags origin dev HEAD:staging
git fetch origin && git branch -f staging origin/staging
git ls-remote --heads --tags origin
```

`HEAD:staging` es un fast-forward: si el remoto lo rechaza por no serlo, no
forzar; ver [Ramas](#ramas). En una promoción a staging sin entrega nueva, el
push es `git push origin vX.Y.Z+N^{commit}:refs/heads/staging`.

Comprobar que aparece el tag y, con staging, que `origin/staging` apunta al
commit entregado. `--follow-tags` incluye otros tags anotados alcanzables
pendientes: inspeccionarlos antes del push y comunicar si exceden la entrega.
Si el usuario autorizó solo binarios, conservar rama/tag locales y continuar solo
las distribuciones autorizadas, informando que el push queda pendiente.

Si origin avanzó y rechaza el push, no rebasear ni mover el commit del binario
publicado; resolver con el usuario. Un fallo del hook se investiga; no usar
`--no-verify` sin autorización explícita.

### 8. Distribuir Android

Para cada flavor Android solicitado y autorizado:

```bash
make distribute-apk-dev
make distribute-apk-staging
```

Los targets toman el app id de `google-services.json`, el proyecto del Makefile y
el archivo de notas correspondiente. Verificar éxito y enlace de consola del
release. Compartir ese enlace, no una URL de descarga directa ni el APK por chat.
Si falta un tester, gestionar su incorporación al grupo `qa` solo cuando esté
autorizada. No usar Firebase para distribuir el IPA de TestFlight.

### 9. Cerrar la entrega

Informar por flavor y plataforma el número, commit/tag, resultado de subida, rutas
de artefactos/símbolos/notas y enlaces de consola disponibles. Distinguir «subido»
de «procesado y disponible para testers».

El flujo actual automatiza la subida de iOS, pero no la asignación final a testers.
Comprobar el procesamiento de Apple y completar «Qué probar», cifrado si se solicita
y asignación al grupo con una herramienta/acceso disponible y autorizado. Si no
se dispone de él, dejar el texto listo e indicar exactamente qué debe completar
el usuario. No afirmar que el build ya está disponible solo porque terminó upload.

## Entregas desde GitLab

Aplica cuando `.gitlab-ci.yml` tiene el job `cortar-version` (hito 2). Android sale
entero de GitLab; el agente no tiene acceso a la API de GitLab, así que los botones los
toca una persona y el agente comprueba el resultado en Git.

| Paso | Dónde | Quién |
|---|---|---|
| Cortar | Pipeline más reciente de `dev` → job `cortar-version` (▶). Para cortar sin `feat`/`fix`/`perf`, variable `FORZAR=1` | Los usuarios de `tool/release/cortan.txt` |
| APK de dev a Firebase | Pipeline del tag: `apk-dev` → `distribuir-dev`, automáticos. Entorno `qa-dev` | Nadie |
| Promover a staging | Pipeline del tag → job `promover-staging` (▶) | Los usuarios de `tool/release/promueven-staging.txt` |
| APK de staging a Firebase | `apk-staging` → `distribuir-staging`, automáticos. Entorno `qa-staging` | Nadie |
| iOS | Mac, [iOS de un tag existente](#ios-de-un-tag-existente) | Ezequiel |

Cuando el usuario pide una versión en este modo:

1. Hacer las comprobaciones de [Estado y alcance](#1-estado-y-alcance) (sin compilar
   Android) e informar qué número saldría y con qué notas
   (`python3 tool/release/cut_release.py --no-push …` en un clon temporal da el número
   y la sección sin tocar el repo).
2. Pedir que corten desde el pipeline del **último commit** de `dev`: un pipeline viejo
   falla con «dev avanzó desde este pipeline».
3. Comprobar con `git fetch --tags origin` que existen el commit `chore(release)` y el
   tag, y seguir con iOS si está incluido.
4. Para staging, pedir el ▶ de `promover-staging` en el pipeline de ese tag y comprobar
   después que `origin/staging` apunta al tag.

Los binarios, símbolos y notas quedan como artefactos del pipeline del tag, sin
vencimiento.

## iOS de un tag existente

Compila y sube iOS de una versión ya cortada, sin commit ni tag nuevos. Sirve en modo
GitLab y para promover a staging en modo Mac:

```bash
git fetch --tags origin
git switch --detach vX.Y.Z+N       # árbol limpio
make build-ipa-<flavor>
make upload-ipa-<flavor>
git switch dev
```

Para staging, además de compilar, la rama `staging` tiene que avanzar hasta ese tag
(en modo GitLab lo hace `promover-staging`; en modo Mac, ver [Push](#7-push)).

## Recuperación de errores

- **Corte local que no sirve** (sección incompleta, número que ya está en TestFlight),
  **solo si no se empujó ni se subió nada**: `git tag -d vX.Y.Z+N` y
  `git reset --hard origin/dev` deshacen el corte; corregir la causa y volver a cortar.
- **El corte en GitLab dice «dev avanzó desde este pipeline»:** cortar desde el
  pipeline del último commit de `dev`. No se creó nada.
- **El commit `chore(release)` llegó a `dev` y el tag no** (permiso de tags, red): ese
  commit no tiene pipeline propio (va con `ci.skip`). Lanzar uno a mano sobre `dev`
  («Run pipeline») y tocar otra vez `cortar-version`: el script reconoce el corte a
  medias y solo completa el tag, sin cortar otra versión. Solo lo hace si el commit es
  un corte legítimo (solo CHANGELOG, la versión del pubspec y notas borradas, con el
  build siguiente).
- **`promover-staging` dice que staging no es ancestro del tag:** alguien escribió en
  `staging` o ya está en una versión más nueva. Resolverlo con el usuario, sin forzar.
- **Un tag no se mueve nunca**, ni para corregir: la corrección es una versión nueva.

- **Sesión Firebase vencida:** solicitar al usuario `firebase login --reauth` si la
  autenticación interactiva requiere su participación. Reintentar solo la operación
  pendiente, dentro del alcance autorizado; no rehacer una entrega ya subida.
- **Firma/perfil/app iOS ausente:** comprobar bundle id, equipo y capabilities.
  Para staging se necesita `com.dlink.seniat.staging` con Push Notifications y la
  app en App Store Connect (SKU documentado: `app-seniat-staging`). Una app nueva
  o cambios de certificados requieren su alcance propio; no crearlos por suposición.
- **Número rechazado por Apple antes de cualquier subida exitosa** (TestFlight ya
  tiene ese `N` por una subida fuera de este proceso): solo si el commit y el tag
  siguen locales y ningún binario se publicó, deshacer el corte local. Con el usuario,
  subir en `dev` el build del pubspec al máximo remoto (commit
  `chore: align build number with TestFlight`, que solo cambia el `+N` de `version:`)
  y volver a cortar: el corte toma el mayor entre pubspec y tags, más uno. Recompilar
  todas las combinaciones solicitadas. Conservar identificada la carpeta rechazada
  como no distribuida.
- **Fallo después de una subida exitosa o push:** conservar el commit, tag y
  binarios publicados. No enmendar, mover tags ni sobrescribirlos. Registrar el
  resultado parcial; si hace falta otro build, preparar una nueva entrega con
  número creciente y explicar el alcance antes de distribuir. Definir si la nueva
  entrega incluye solo los destinos pendientes o repite todas las combinaciones
  solicitadas; resolver esa decisión si no consta en la autorización. Todas las
  combinaciones de la nueva entrega usan su nuevo commit y número. Los binarios
  exitosos anteriores conservan su identidad y no cuentan como subidas del nuevo
  número. Reintentar el mismo artefacto pendiente no requiere una nueva entrega
  cuando el error no obliga a cambiarlo.
- **Fallo de Firebase después del push:** conservar Git y los artefactos, mostrar
  el error y reintentar el destino pendiente. No duplicar las subidas exitosas.

## Formato del CHANGELOG y notas

Los dos se generan; ninguno se escribe a mano en la entrega.

- **Contenido:** las notas de `changelog.d/`, con las reglas de
  [changelog.d/README.md](../changelog.d/README.md): subsecciones Novedades, Cambios,
  Correcciones, Qué probar y Problemas conocidos; nombres de pantallas y botones, no
  clases ni endpoints; un arreglo de algo que QA nunca vio fallar es parte de la
  novedad; nada de datos de prueba personales.
- **Sección del CHANGELOG:** la escribe `render_section` en
  `tool/release/changelog.py`: título `## [X.Y.Z+N] - AAAA-MM-DD`, tres líneas de
  cabecera (entrega, nombres de binario, quién cortó) y las subsecciones con
  contenido, en orden fijo. «Qué probar» se renumera; lo marcado `solo: dev` termina en
  _(solo dev)_. Sin notas: «Sin cambios visibles para QA.». Las secciones anteriores a
  0.30.0 se escribieron a mano y tienen otra cabecera.
- **Notas de Firebase:** las arma `tool/release/qa_notes.py` en texto plano: cabecera
  de instalación por ambiente (con el aviso de VPN en staging), el contenido sin marcas
  de Markdown y el pie para reportar. Los datos de prueba autorizados se mandan aparte,
  por el canal privado de QA.

## Producción: preparación pendiente

El flavor `prod` existe, pero esta guía no describe todavía una publicación de
producción completa. Una petición de producción requiere preparar lo siguiente
antes de ejecutar acciones externas:

1. Confirmar plataforma, destino (pruebas en tienda o lanzamiento público), versión,
   canal y alcance del rollout. No interpretar `--flavor prod` como aprobación para
   publicar al público.
2. Validar `config/prod.json`: URL HTTPS del backend correcto y credenciales HMAC
   requeridas por `AppConfig.validate()`. `BCS_ENVIRONMENT` vacío **sí está permitido
   en prod** y usa el default del SDK; confirmar correspondencia con el backend.
   `tool/check_qa_config.py` exige ese campo y es un validador de QA, no de prod.
3. Android: confirmar app y permisos de Play Console, firma y upload key, build
   máximo remoto y requisitos actuales de la tienda. El Makefile solo ofrece
   `build-apk-prod`: faltan target de AAB y flujo de subida/publicación a Google
   Play. Un APK compilado no acredita una publicación en la tienda.
   **Firma (SEG-APP-003-03).** Play App Signing vuelve a firmar con otra llave, así que lo que
   baja el usuario lleva una huella que la app no conoce y se bloquearía. Antes de la primera
   publicación de cada flavor: (a) subir el AAB como borrador sin publicar, en ninguna pista;
   (b) copiar la huella SHA-256 de Play Console (Integridad de la app → Firma de apps) a
   `android/app/signing-certs.json`; (c) recompilar y subir ese AAB nuevo como borrador, en lugar
   del primero (el primero no trae la huella de Play y se bloquearía); (d) descargar de Play
   Console (App bundle explorer) el «APK universal firmado» del borrador nuevo y comprobarlo:
   `tool/check_release_artifact.py --flavor <flavor> --version <X.Y.Z+N>` sobre ese APK tiene que
   dar APTO (o `apksigner verify --print-certs` muestra la huella de Play que está en
   `signing-certs.json`), y al instalarlo en el emulador SeniatQA no aparece «Esta copia de
   SeniatApp no es oficial»; (e) recién entonces publicar ese borrador. Si se usa el «Uso
   compartido interno de apps», que firma con otra llave, su huella también se agrega. Las
   entregas directas por Firebase App Distribution siguen con la upload key, que se queda en la
   lista. Por el camino del Makefile, `check_release_artifact.py` nunca ve el APK que firma Google
   (por eso el paso (d)). El futuro target de AAB debe
   negarse a subir staging o prod si la lista de ese flavor no tiene, además de la upload key, la
   huella de Play.
   **API key de Firebase (SEG-APP-005-01).** En el mismo paso (b), la **SHA-1** de Play App
   Signing se agrega a la key Android del proyecto de Firebase de ese flavor. Sin ella, la app que
   baja de Play no recibe push ni Remote Config. Ver
   [firebase-api-keys.md](firebase-api-keys.md).
4. iOS: confirmar app `com.dlink.seniat`, equipo, firma, capabilities, acceso a App
   Store Connect y metadatos/revisión requeridos. Faltan targets `build-ipa-prod`
   y `upload-ipa-prod`, y el flujo de envío a revisión/lanzamiento público.
5. Rama: producción sale de `main`, que avanza solo por fast-forward desde
   `staging` hasta un commit taggeado que QA ya probó en staging. El 2026-11-30
   `main` seguía en `feat: primera version`, ancestro de `staging`.
6. Definir archivo de binarios, archives y símbolos de prod, notas y verificaciones
   equivalentes a QA. Probar simbolización de punta a punta con una traza controlada
   si no existe evidencia; generar símbolos no demuestra que resuelvan el crash.

Consultar documentación oficial vigente al implementar el flujo de tienda. No
presentar targets pendientes como existentes ni trasladar credenciales de dev a
prod. Si el usuario solicita completar producción, preparar los cambios concretos
y resolver los datos/accesos faltantes; esta actualización documental no añade
esa automatización.
