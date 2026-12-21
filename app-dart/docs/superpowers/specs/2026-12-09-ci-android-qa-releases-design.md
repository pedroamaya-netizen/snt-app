# Fase 2 del CI: entregas de Android a QA desde GitLab

Fecha: 2026-12-09. Estado: para aprobación (con la revisión de un builder incorporada).

Fase 1 (MR !19): `.gitlab-ci.yml` con `verify` y `build-apk-dev` en cada MR y en cada push a `dev`.
Este documento diseña la fase 2. Las fases siguientes son iOS en CI (3) y producción (4).

## Intención

Hoy una versión de QA sale del Mac de Ezequiel, con la skill `release` y los targets del
`Makefile` ([docs/releases.md](../../releases.md)). Funciona y es rigurosa, pero depende de una
persona y de una máquina: las llaves de firma, la sesión de Firebase y la configuración viven ahí.

La fase 2 mueve a GitLab el corte de la versión y la entrega de Android, para que **cualquiera del
equipo con permiso** saque una entrega a QA con un clic, sin depender de nadie, y para que cada
entrega deje registro: qué commit, quién la cortó, qué binario y con qué símbolos.

## Decisiones tomadas por Ezequiel

1. **Quién corta:** cualquiera del equipo con permiso, no solo Ezequiel. Por eso el corte de versión
   (número, CHANGELOG, commit y tag) vive en GitLab, no solo el build.
2. **Notas para QA:** las escribe cada MR, quien conoce el cambio. Al cortar, se juntan en la sección
   de la versión. No se generan desde los commits (están en inglés y son técnicos).
3. **Mecánica del corte (opción A):** un job manual en el pipeline de `dev` calcula la versión, hace
   el commit `chore(release)` y el tag directamente en `dev`, con un token de bot. El tag dispara el
   build y la distribución.
4. **Todo entra a `dev` por MR, también lo de Ezequiel.** Se acaban los commits directos a `dev`:
   rama → MR → pipeline en verde → merge.
5. **Equipo de entregas:** cortan versión todos los del equipo (Ezequiel, Guillermo y Teo);
   promueve a staging solo Ezequiel.

## Objetivos

- Un botón en el pipeline de `dev` que corta `vX.Y.Z+N` de un commit con `verify` en verde.
- El pipeline del tag compila, revisa y distribuye el APK de dev a Firebase App Distribution sin
  intervención.
- Un segundo botón en el pipeline del tag promueve esa versión a staging: avanza la rama `staging`,
  compila el APK de staging, lo revisa y lo distribuye.
- Cada MR con cambios visibles trae su nota para QA, y el CI lo exige.
- Binarios, símbolos (`mapping.txt` y `--split-debug-info`), informes de chequeo y notas quedan
  guardados en GitLab por versión.
- Los mismos controles que hoy: `check_qa_config.py`, compilación en ruta neutra, firma con la upload
  key, `check_release_artifact.py` antes de guardar y otra vez antes de subir.

## No objetivos

- iOS en CI (fase 3). Mientras tanto, el IPA de un tag cortado en GitLab lo compila y sube Ezequiel
  desde su Mac, **sin crear otra versión** (ver «iOS mientras tanto»).
- Producción, Google Play, AAB y Crashlytics (fase 4).
- Generar notas automáticamente desde los commits.
- Agregar testers a Firebase o gestionar grupos.

## Anti-objetivos

Cosas que harían fracasar la fase aunque técnicamente funcione:

- Que un secreto (keystore, config con el secreto HMAC, cuenta de servicio, token de bot) llegue a un
  pipeline de MR o a una rama que no sea `dev`, `staging`, `main` o un tag `v*`.
- Que se corte una versión de un commit sin `verify` en verde.
- Mover o reescribir un tag, o hacer `--force` sobre `dev`, `staging` o `main`.
- Un APK firmado con la clave debug, o con rastros de la máquina que compila.
- Datos de prueba personales (cédulas, usuarios, claves) en el CHANGELOG o en las notas de Firebase.
- Que dos entregas se pisen (dos cortes a la vez, dos distribuciones del mismo flavor a la vez).

## Restricciones

- **Runners `seniat`:** compartidos con el backend y otros proyectos de la instancia, con 2 huecos,
  poco disco y mezcla de aarch64 y amd64. `aapt2` solo existe para Linux x86_64. **Los jobs de
  entrega requieren un runner amd64 identificado por tag** (pedido a DevOps); sin él, la fase 2 no
  se puede habilitar. Un job de entrega en aarch64 falla en rojo (no en amarillo como en la fase 1).
- **Ramas protegidas:** el pipeline del MR !19 creó su caché con sufijo `-protected`, así que hoy
  alguna regla protege ramas que no son `dev/staging/main` (probablemente un comodín). Hasta que
  DevOps lo corrija, las variables protegidas llegarían a cualquier rama: **no se cargan secretos
  antes de eso**.
- **Imagen:** `ghcr.io/cirruslabs/flutter:3.44.0` + Flutter de `.fvmrc` instalado en el job (fase 1).
  Los jobs de entrega **no usan caché** (ni SDK, ni pub, ni Gradle): instalan todo de cero. Una caché
  la puede escribir cualquier MR, y estos jobs firman.
- **Ruta neutra (SEG-MOV-010-01):** `libapp.so` lleva la ruta absoluta de compilación. En GitLab el
  repo se clona en `/builds/3dlinkweb/...`, que trae el nombre del proveedor. El build se hace desde
  una copia en una ruta neutra, como en el Mac. `check_release_artifact.py` busca `3DLINK` solo en
  mayúsculas: se amplía para que la ruta `/builds/` y `3dlinkweb` también cuenten.
- **Notas en español, commits en inglés** (AGENTS.md). Las notas no llevan nombres de clases,
  providers, endpoints ni hashes.
- **GitLab Community Edition** (confirmado el 2026-12-09 en `git.3dlinkweb.com/help`). Las ramas y
  los tags protegidos se limitan **solo por rol** (Developer, Maintainer), no por persona ni grupo.
  La versión exacta está por confirmar con DevOps (un comentario del backoffice menciona 16.0.5): no
  usar funciones posteriores sin confirmarlo.
- **Todo entra a `dev` por MR** (decisión 4), con merge commit (el método que usa hoy el equipo).
  Nadie empuja directo salvo el bot del corte.

## Enfoques considerados

- **A. El botón commitea y taggea en `dev`** (elegido). Igual al flujo actual, ejecutado por GitLab.
  Un clic. Requiere un token de bot autorizado a empujar a `dev` protegida. La revisión de las notas
  ocurre en cada MR, así que no se pierde control.
- **B. Versión por MR.** El botón abre un MR `release/vX.Y.Z+N`; al fusionarlo nacen tag y builds.
  Más revisión, pero dos pasos y un pipeline de MR de espera por entrega, y el tag igual necesita
  token. Descartado: la revisión extra duplica la que ya ocurre en cada MR.
- **C. Sin commit de versión** (número calculado del tag al compilar). Descartado: el CHANGELOG nunca
  se renombraría y se perdería el historial de qué recibió QA.

## Diseño

### Flujo

```
MR (feature) ── verify, build-apk-dev, nota-qa ──► merge a dev
                                                     │
pipeline de dev ── verify ──► [cortar-version] (manual)
                                 calcula X.Y.Z+N, junta las notas en CHANGELOG,
                                 commit chore(release) + tag vX.Y.Z+N (bot)
                                                     │
pipeline del tag vX.Y.Z+N ── apk-dev ──► distribuir-dev (automático)
                          └─ [promover-staging] (manual)
                                 avanza staging hasta el tag ──► apk-staging ──► distribuir-staging
```

### 1. Notas por MR: fragmentos en `changelog.d/`

Llamada del diseño, para corregir: en lugar de editar una sección «Sin publicar» dentro del
`CHANGELOG.md`, cada MR agrega **un archivo propio** en `changelog.d/`. Varias MRs editando las
mismas líneas del CHANGELOG chocan en cada merge; un archivo por MR no choca nunca. El resultado para
QA es el mismo.

- Nombre: `changelog.d/<rama-o-tema>.md`, por ejemplo `changelog.d/factura-general-mixto.md`.
- Contenido: Markdown con las mismas subsecciones de releases.md (`### Novedades`, `### Cambios`,
  `### Correcciones`, `### Qué probar`, `### Problemas conocidos`), solo las que apliquen.
- **Solo dev:** si el cambio solo existe en dev (por ejemplo, detrás de `FACTURACION`, que solo
  está encendida en `config/dev.json`), el fragmento empieza con la línea `solo: dev`. Al cortar,
  cada ítem de ese fragmento sale en el CHANGELOG con el sufijo fijo ` _(solo dev)_`, y las notas de
  staging omiten esos ítems. Llamada del diseño: la marca va por fragmento (un MR, una función), no
  por ítem, porque es más fácil de validar y de no olvidar; `check_mr_note.py` la valida.
- `changelog.d/README.md` explica el formato con un ejemplo; `changelog.d/_template.md` es la
  plantilla. Ninguno de los dos se junta en el CHANGELOG.

**Control en el MR (`nota-qa`):** falla si el MR trae algún commit `feat` o `fix` (sin contar
`chore(release)`) y no agrega ni modifica un archivo en `changelog.d/`. Pasa si todos los commits son
`chore`, `docs`, `test`, `refactor`, `ci`, `build` o `style`. Escape: la etiqueta de MR
`sin-nota-qa` (para un `fix` que QA nunca vio, por ejemplo), visible en el MR. Valida también que
cada fragmento nuevo use solo las subsecciones permitidas.

### 2. Cortar la versión (`cortar-version`)

Job manual en los pipelines de push a `dev`, con `needs: [verify-codegen, verify-lint, verify-test]`
(`verify` se partió en esos tres jobs el 2026-12-10): solo se puede apretar si pasaron en ese commit.

**Quién tiene permiso.** En CE los permisos van por rol, así que quién corta y quién promueve son
listas versionadas, un usuario de GitLab por línea (el mismo patrón que `pro-releasers.txt` del
backend); cambiarlas es un MR más:
- `tool/release/cortan.txt`: Ezequiel, Guillermo y Teo (decisión 5).
- `tool/release/promueven-staging.txt`: solo Ezequiel.

`cortar-version` y `promover-staging` empiezan comprobando que `GITLAB_USER_LOGIN` esté en su lista;
si no, fallan sin tocar nada. Los usuarios exactos de GitLab se completan al implementar.

Encima de la lista, GitLab exige su propio permiso para correr un job manual:
- en `dev` (cortar), poder fusionar en `dev`: Developer o más;
- en el pipeline de un tag protegido (promover), poder crear ese tag: los tags `v*` se protegen con
  «allowed to create: Maintainers», así que **quien promueve a staging tiene que ser Maintainer**,
  además de estar en su lista (Ezequiel). Guillermo y Teo, para cortar, alcanzan con Developer.
  Consecuencia aceptada: un Maintainer podría crear un tag `v*` a mano;
  la regla es no hacerlo, y ese tag igual pasaría por el mismo build y los mismos chequeos.

Pasos (script `tool/release/cut_release.py`, Python solo stdlib, con tests en `tool/`):

1. Comprueba que `CI_COMMIT_SHA` sea la punta actual de `origin/dev`. Si `dev` avanzó, falla:
   «corta desde el pipeline del último commit».
2. Calcula la versión con la tabla de releases.md, sobre los commits desde el último tag `v*`
   (excluyendo `chore(release)` y los merge commits: con merge commit, los commits de cada MR llegan
   a `dev` con su tipo; si algún día se usa squash, cuenta el título del squash y `nota-qa` tendría
   que validar el título del MR): algún `feat` → `0.(Y+1).0`; algún `fix`/`perf` → `0.Y.(Z+1)`;
   ninguno → falla («nada que entregar»), salvo que se lance con la variable `FORZAR=1`, que da
   `0.Y.(Z+1)` y lo anota. `N` = mayor entre el build del pubspec y el de los tags, más uno. Desde la
   fase 2 los tags son la fuente del número: nadie sube un build sin tag.
3. Junta los fragmentos de `changelog.d/` en una sección nueva al inicio del CHANGELOG
   (debajo de la introducción), con el formato de releases.md y fecha en `America/Caracas`:
   ```
   ## [X.Y.Z+N] - AAAA-MM-DD

   Entregada a dev al cortarla; a staging, cuando se promueve (ver «Registro de entregas»).
   Android: `SeniatApp-<flavor>-vX.Y.Z+N.apk`. iOS: el mismo número, subido desde el Mac.
   Cortada por: <nombre de quien apretó el botón>.

   ### Novedades
   - (las de todos los fragmentos, en orden de nombre de archivo)
   ...
   ```
   Si no hay fragmentos y se forzó, la sección dice «Sin cambios visibles para QA».
4. Borra los fragmentos juntados y actualiza `version:` en `pubspec.yaml`.
5. Commit `chore(release): vX.Y.Z+N` con autor el bot y `Cut-by: <usuario de GitLab>` en el cuerpo;
   tag anotado `vX.Y.Z+N` con la sección (`--cleanup=verbatim`, como hoy).
6. `git push origin HEAD:dev -o ci.skip` y después `git push origin vX.Y.Z+N`. El primer push no
   dispara pipeline (el tag sí). Si `dev` avanzó entre los pasos 1 y 6, el push se rechaza: el job
   falla sin haber creado nada remoto y se vuelve a cortar.

`resource_group: release` para que dos cortes no corran a la vez.

### 3. Pipeline del tag: dev

Corre solo en tags `v*` (protegidos). Jobs:

- **`apk-dev`**: en el runner amd64. Materializa los secretos (ver «Secretos»), instala Flutter sin
  caché, corre `make build-apk-dev-release` con `FLUTTER=flutter DART=dart`,
  `RELEASES_DIR=$CI_PROJECT_DIR/entrega` y `NEUTRAL_BUILD_ROOT=/tmp/seniatapp-build`. El target ya
  corre `check_qa_config.py`, compila en la ruta neutra, guarda `mapping.txt` y corre
  `check_release_artifact.py`. Además verifica la firma (`apksigner verify --print-certs` no dice
  `Android Debug`). Artefactos: el APK, `symbols/dev/`, el `.check.txt` y las notas generadas.
- **`distribuir-dev`**: automático, `needs: [apk-dev]`. Arma `notas-qa.txt` desde la sección del tag
  con la cabecera de instalación de releases.md, vuelve a correr `check_release_artifact.py`
  (lo hace el target) y corre `make distribute-apk-dev` con la cuenta de servicio de Firebase.
  `resource_group: firebase-dev`. Deja el enlace de consola en el log.

### 4. Promover a staging

Job manual **`promover-staging`** en el pipeline del tag (mismos permisos que el corte):

1. Comprueba que `origin/staging` sea ancestro del tag. Si no, falla: alguien escribió en `staging`;
   se resuelve a mano, sin forzar.
2. `git push origin vX.Y.Z+N^{commit}:refs/heads/staging -o ci.skip` (fast-forward).
3. Dispara `apk-staging` y `distribuir-staging`, iguales a los de dev con `config/staging.json`, el
   proyecto `app-contribuyente-staging` y `resource_group: firebase-staging`.

**Notas de staging:** staging puede haberse saltado entregas de dev. `notas-qa-staging.txt` junta
las secciones del CHANGELOG desde el tag que tenía `staging` (exclusive) hasta este (inclusive), con
la cabecera de staging (aviso de VPN incluido).

Promover un tag viejo (sin código nuevo) es el mismo job sobre el pipeline de ese tag.

### Registro de entregas

Llamada del diseño: el registro de qué recibió cada ambiente vive en GitLab, no en el CHANGELOG
(los tags no se mueven y `staging` no admite commits propios).
- Los jobs `distribuir-dev` y `distribuir-staging` declaran `environment: qa-dev` y `qa-staging`.
  La página de Entornos de GitLab muestra qué tag tiene cada ambiente y su historial, con quién lo
  lanzó.
- La rama `staging` apunta siempre al último tag promovido (`git describe staging`).
- El CHANGELOG dice qué trae cada versión; no qué ambientes la recibieron.

### 5. Secretos

Variables de CI/CD del proyecto, todas **protegidas** (solo `dev`, `staging`, `main` y tags `v*`) y
de tipo archivo cuando son archivos. Ninguna llega a un pipeline de MR.

| Variable | Tipo | Contenido |
|---|---|---|
| `ANDROID_UPLOAD_KEYSTORE` | archivo (base64) | el `.jks` de la upload key |
| `ANDROID_KEY_PROPERTIES` | archivo | `key.properties` sin `storeFile`; el job agrega la ruta del keystore |
| `APP_CONFIG_DEV` | archivo | `config/dev.json` de entrega |
| `APP_CONFIG_STAGING` | archivo | `config/staging.json` de entrega |
| `FIREBASE_SA_DEV` | archivo | cuenta de servicio con rol de App Distribution en `app-contribuyente-dev` |
| `FIREBASE_SA_STAGING` | archivo | ídem en `app-contribuyente-staging` |
| `RELEASE_BOT_*` | según el mecanismo | credencial del bot: tiene que poder empujar a `dev` y `staging` (donde nadie más empuja) y crear tags `v*`. En CE eso suele ser una deploy key con escritura habilitada en «allowed to push» de las dos ramas, más un token de proyecto con rol Maintainer para los tags. Lo define DevOps |

Los archivos se escriben con permisos 600 y se borran al terminar el job (`after_script`). El
keystore nunca va al directorio del proyecto que se sube como artefacto.

### 6. Artefactos y retención

Los artefactos de los jobs de tag se guardan **sin vencimiento** (`expire_in: never`): sin los
símbolos exactos de cada versión, un crash de esa versión no se puede leer. Tamaño estimado por
versión y flavor: APK ~60-90 MB más símbolos ~?? MB (a medir en la primera entrega). Confirmar con
DevOps que el almacenamiento de artefactos lo admite.

### 7. iOS mientras tanto

Un tag cortado en GitLab trae el número que también debe usar iOS. Ezequiel, desde su Mac, compila y
sube el IPA de ese tag con la skill `release` en un modo nuevo, «iOS de un tag existente»: hace
checkout del tag, `make build-ipa-<flavor>` y `make upload-ipa-<flavor>`, sin commit ni tag nuevo.
La skill y releases.md se actualizan con ese modo, y con que las entregas de Android ya no salen del
Mac (salvo emergencia documentada).

### 8. Cambios en el repo

- `.gitlab-ci.yml`: jobs `nota-qa`, `cortar-version`, `apk-dev`, `distribuir-dev`,
  `promover-staging`, `apk-staging`, `distribuir-staging`; reglas de workflow para tags `v*`.
- `tool/release/` (nuevo): `cut_release.py`, `qa_notes.py` (arma las notas de Firebase desde el
  CHANGELOG), `check_mr_note.py`; tests junto al resto de `tool/` (corren en `make test-tools`).
- `tool/ci/`: script para materializar secretos y limpiar.
- `Makefile`: `NEUTRAL_BUILD_ROOT ?=` (hoy `:=`) para poder cambiarla en Linux; los targets de
  distribución no cambian (la Firebase CLI toma `GOOGLE_APPLICATION_CREDENTIALS`).
- `tool/check_release_artifact.py`: rastros de máquina también `/builds/` y `3dlinkweb`
  (sin distinguir mayúsculas).
- `changelog.d/` (nuevo) con `README.md` y `_template.md`.
- `tool/release/cortan.txt` y `tool/release/promueven-staging.txt` (nuevos).
- `docs/releases.md`, la skill `release` (Codex y Claude), `README.md` §11 y `CLAUDE.md`: el
  nuevo flujo, los fragmentos y el modo «iOS de un tag existente».

## Prerrequisitos de DevOps

La fase 2 no se habilita hasta tener:

1. Runner amd64 con tag propio (por ejemplo `seniat-amd64`), idealmente **dedicado** a este
   proyecto o al menos sin Docker privilegiado: los jobs de entrega manejan la llave de firma.
2. Solo `dev`, `staging` y `main` protegidas (sin comodines); tags `v*` protegidos con «allowed to
   create: Maintainers» (más el bot).
3. `dev`: «allowed to merge» Developers + Maintainers, «allowed to push» nadie salvo el bot.
   `staging` y `main`: «allowed to merge» y «allowed to push» nadie salvo el bot.
4. La credencial del bot (deploy key y/o token de proyecto, lo que CE permita para empujar a ramas
   protegidas y crear tags) y las variables de la sección 5 cargadas.
5. Retención de artefactos sin vencimiento para tags, y espacio para ello.
6. Confirmar la versión de GitLab y de GitLab Runner.

Lo que no es de DevOps: las cuentas de servicio de Firebase las crea quien administra los dos
proyectos de Firebase (rol de App Distribution), y Ezequiel carga el keystore y los config.

## Lo que queda al builder

- Cómo se instala la Firebase CLI en el job (versión fijada; imagen de Node aparte o instalación en
  la de Flutter) y si la imagen tiene `rsync` y `python3` (si no, instalarlos o ajustar
  `sync_neutral`).
- El formato exacto del mensaje de error de cada falla, y el texto de `changelog.d/README.md`.
- Medir el tamaño de los artefactos en la primera entrega y completarlo arriba.
- El orden de implementación: lo natural es `nota-qa` y `changelog.d/` primero (sirven aunque el resto
  espere a DevOps), después el corte, después los jobs de tag.
