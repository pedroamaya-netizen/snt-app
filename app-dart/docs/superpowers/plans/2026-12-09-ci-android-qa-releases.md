# Fase 2 del CI: entregas de Android a QA desde GitLab — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que cualquiera del equipo corte una versión de QA con un botón en GitLab, y que el tag compile, revise y distribuya los APK de dev y staging sin pasar por el Mac de Ezequiel.

**Architecture:** la lógica vive en scripts de Python (solo stdlib) bajo `tool/release/`, con tests `tool/test_release_*.py` que corren en `make test-tools`; `.gitlab-ci.yml` solo arma el entorno y llama a esos scripts y a los targets existentes del `Makefile`. Dos hitos: el **hito 1** (tareas 1-7) no necesita nada de DevOps y se fusiona apenas esté; el **hito 2** (tareas 8-9) se habilita cuando DevOps entregue runner amd64, ramas protegidas y bot.

**Tech Stack:** GitLab CI (Community Edition), Python 3 stdlib (`unittest`), Bash, `make`, Flutter 3.47.0 (de `.fvmrc`), Firebase CLI.

**Spec:** [docs/superpowers/specs/2026-12-09-ci-android-qa-releases-design.md](../specs/2026-12-09-ci-android-qa-releases-design.md)

## Global Constraints

- Python solo stdlib; tests con `unittest`, archivos `tool/test_release_<modulo>.py` que agregan `tool/release` al `sys.path` (como `tool/test_check_release_artifact.py`). `make test-tools` los descubre.
- Identificadores, archivos, ramas y commits en inglés; comentarios y mensajes al usuario en español. Los comentarios de los scripts van sin tildes (como los existentes); los textos que ve QA, con tildes.
- Fecha de una versión: hora de Venezuela, `timezone(timedelta(hours=-4))` (sin horario de verano desde 2016; no depende de `tzdata` en la imagen).
- Nunca `--force`, nunca mover ni reescribir un tag, nunca commits propios en `staging`.
- Ningún secreto en archivos versionados, en logs ni en artefactos.
- Formato de sección del CHANGELOG y subsecciones: las de `docs/releases.md` («Formato del CHANGELOG y notas»): `Novedades`, `Cambios`, `Correcciones`, `Qué probar`, `Problemas conocidos`, en ese orden.
- Sufijo fijo de lo que solo existe en dev: ` _(solo dev)_`.
- Rama de trabajo: `ci/phase-2-releases`, sacada de `dev` después de fusionar !19 (CI fase 1) y !20 (diseño). Todo entra a `dev` por MR.

## Review Focus

1. **Un MR que solo borra o renombra un fragmento, o solo toca `changelog.d/README.md` o `_template.md`**: no cuenta como nota. Test en la tarea 2.
2. **Varios fragmentos con «Qué probar» numerado y con ítems de varias líneas**: al juntarlos, la numeración queda corrida (1, 2, 3…) y las líneas de continuación siguen pegadas a su ítem. Test en la tarea 4.
3. **`dev` avanza entre el inicio del job de corte y el push**: el push de la rama se rechaza y el tag no llega al remoto (el tag se empuja después de la rama). Test en la tarea 5.
4. **Primera promoción con `staging` en un commit sin tag `v*`, o promoción de un tag que ya es la punta de `staging`**: la primera junta solo la sección del tag; la segunda falla con «staging ya está en vX». Test en la tarea 6.
5. **Commits `feat` que llegan sin fragmento** (por la etiqueta `sin-nota-qa`): el corte igual sale y la sección dice «Sin cambios visibles para QA». Test en la tarea 4.

---

## Hito 1 — sin dependencias de DevOps

### Task 1: Fragmentos de notas (`changelog.d/`)

**Files:**
- Create: `changelog.d/README.md`, `changelog.d/_template.md`, `tool/release/fragments.py`
- Test: `tool/test_release_fragments.py`

**Interfaces:**
- Produces: `SUBSECTIONS: tuple[str, ...]` (los cinco títulos, en orden); `IGNORED: frozenset[str] = {"README.md", "_template.md"}`;
  `@dataclass Fragment(name: str, dev_only: bool, items: dict[str, list[str]])` (cada ítem es el texto completo, con sus líneas de continuación);
  `parse_fragment(name: str, text: str) -> Fragment` (lanza `FragmentError(str)` con el nombre del archivo en el mensaje);
  `load_fragments(directory: Path) -> list[Fragment]` (orden por nombre de archivo, ignora `IGNORED`).

- [ ] **Step 1: Write the failing tests** — `test_parses_subsections_in_order`, `test_dev_only_header` (primera línea `solo: dev` → `dev_only=True`), `test_continuation_lines_stay_with_item` (una línea que empieza con espacios se pega al ítem anterior), `test_numbered_items` (`1. …` cuenta como ítem), `test_rejects_unknown_subsection` (`### Otros` → `FragmentError` que nombra el archivo), `test_rejects_text_before_first_subsection`, `test_rejects_empty_fragment`, `test_load_ignores_readme_and_template`.
- [ ] **Step 2: Run to verify they fail** — `python3 -m unittest tool/test_release_fragments.py -v` → FAIL (módulo inexistente).
- [ ] **Step 3: Implement `tool/release/fragments.py`** con las interfaces de arriba. Un ítem empieza con `- ` o con `<n>. `; las líneas en blanco entre ítems se ignoran.
- [ ] **Step 4: Write `changelog.d/README.md` y `_template.md`.** El README explica en español: un archivo por MR, nombre en kebab-case por tema, las cinco subsecciones permitidas, `solo: dev`, la etiqueta `sin-nota-qa` y un ejemplo completo. La plantilla trae las cinco subsecciones vacías, con un comentario HTML que explica que se borran las que no aplican.
- [ ] **Step 5: Run to verify they pass** — mismo comando → OK; `make test-tools` → OK.
- [ ] **Step 6: Commit** — `feat(ci): parse QA note fragments from changelog.d`.

### Task 2: Control `nota-qa` en los MR

**Files:**
- Create: `tool/release/check_mr_note.py`
- Modify: `.gitlab-ci.yml` (job nuevo)
- Test: `tool/test_release_check_mr_note.py`

**Interfaces:**
- Consumes: `parse_fragment`, `IGNORED`, `FragmentError` (tarea 1).
- Produces: `commit_type(subject: str) -> str | None` (tipo convencional en minúsculas; `None` si el asunto no es convencional);
  `needs_note(subjects: list[str]) -> bool` (`True` si hay algún `feat`, `fix` o `perf`, sin contar `chore(release)`);
  `check(subjects: list[str], changes: list[tuple[str, str]], labels: set[str], read: Callable[[str], str]) -> list[str]` (errores; vacía = pasa). `changes` son pares `(estado, ruta)` de `git diff --name-status`; `read` lee un archivo del árbol.
  CLI: `check_mr_note.py --base <sha>`: obtiene asuntos con `git log --no-merges --format=%s <base>..HEAD`, cambios con `git diff --name-status <base>...HEAD`, etiquetas de `CI_MERGE_REQUEST_LABELS` (separadas por coma); sale con 1 e imprime los errores si los hay.

- [ ] **Step 1: Write the failing tests**
  - `test_feat_without_fragment_fails` → un error que dice qué falta y menciona `changelog.d/README.md` y la etiqueta `sin-nota-qa`.
  - `test_feat_with_added_fragment_passes` (estado `A`) y `test_feat_with_modified_fragment_passes` (estado `M`).
  - `test_deleted_or_renamed_fragment_does_not_count` (estados `D` y `R100`) — Review Focus 1.
  - `test_readme_or_template_does_not_count` — Review Focus 1.
  - `test_only_internal_types_pass_without_fragment` (`chore`, `docs`, `test`, `refactor`, `ci`, `build`, `style`).
  - `test_release_commit_is_ignored` (`chore(release): v0.30.0+41` no obliga a nada).
  - `test_label_skips_the_requirement` (`sin-nota-qa`).
  - `test_invalid_fragment_reports_parse_error` (aunque el MR tenga la etiqueta).
  - `test_breaking_marker_counts_as_feat` (`feat!: …`, `fix(x)!: …`).
- [ ] **Step 2: Run to verify they fail** — `python3 -m unittest tool/test_release_check_mr_note.py -v`.
- [ ] **Step 3: Implement `tool/release/check_mr_note.py`.**
- [ ] **Step 4: Run to verify they pass**; `make test-tools` → OK.
- [ ] **Step 5: Add job `nota-qa` to `.gitlab-ci.yml`**: `stage: verify`, solo `merge_request_event`, `variables: GIT_DEPTH: "0"` (necesita la base del MR), sin caché, `script: python3 tool/release/check_mr_note.py --base "$CI_MERGE_REQUEST_DIFF_BASE_SHA"`. Bloqueante (sin `allow_failure`).
- [ ] **Step 6: Verify the YAML parses** — `python3 -c 'import yaml; yaml.safe_load(open(".gitlab-ci.yml"))'` → sin error.
- [ ] **Step 7: Commit** — `feat(ci): require a QA note fragment on MRs with feat or fix`.

### Task 3: Cálculo de la versión

**Files:**
- Create: `tool/release/versioning.py`
- Test: `tool/test_release_versioning.py`

**Interfaces:**
- Consumes: `commit_type` (tarea 2).
- Produces: `@dataclass(frozen=True) Version(major: int, minor: int, patch: int, build: int)` con `__str__` → `"X.Y.Z+N"` y `tag` → `"vX.Y.Z+N"`; `parse_version(text: str) -> Version` (acepta `X.Y.Z+N` y `vX.Y.Z+N`);
  `next_version(current: Version, max_tag_build: int, subjects: list[str], force: bool) -> Version` (lanza `NothingToRelease(str)`).

- [ ] **Step 1: Write the failing tests** (tabla de `docs/releases.md`)
  - `test_feat_bumps_minor`: `0.29.0+40` + `["feat(x): a", "fix: b"]` → `0.30.0+41`.
  - `test_fix_bumps_patch`: `["fix: b"]` → `0.29.1+41`; `test_perf_bumps_patch`.
  - `test_breaking_is_minor_before_1_0`: `["feat!: a"]` → `0.30.0+41`.
  - `test_internal_only_raises_unless_forced`: `["chore: a", "docs: b"]` → `NothingToRelease`; con `force=True` → `0.29.1+41`.
  - `test_no_commits_raises_unless_forced`.
  - `test_release_commits_are_ignored`: `["chore(release): v0.29.0+40"]` → `NothingToRelease`.
  - `test_build_takes_max_of_pubspec_and_tags`: pubspec `+40`, `max_tag_build=45` → `N=46`.
  - `test_non_conventional_subject_counts_as_internal` (`"Update file"`).
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement `tool/release/versioning.py`.**
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit** — `feat(ci): compute the next release version from commits`.

### Task 4: Sección del CHANGELOG desde los fragmentos

**Files:**
- Create: `tool/release/changelog.py`
- Test: `tool/test_release_changelog.py`

**Interfaces:**
- Consumes: `Fragment`, `SUBSECTIONS` (tarea 1); `Version` (tarea 3).
- Produces: `DEV_ONLY_SUFFIX = " _(solo dev)_"`;
  `render_section(version: Version, date: str, cut_by: str, fragments: list[Fragment]) -> str`;
  `insert_section(changelog: str, section: str) -> str` (la inserta antes del primer `## [`; lanza `ChangelogError` si ya existe `## [X.Y.Z+N]`);
  `section_for(changelog: str, version: Version) -> str` (la sección completa de esa versión, sin el título `## […]`; `ChangelogError` si no está);
  `sections_between(changelog: str, after: Version | None, upto: Version) -> list[tuple[Version, str]]` (de la más nueva a la más vieja; `after` exclusive, `upto` inclusive; `after=None` → solo `upto`).

- [ ] **Step 1: Write the failing tests**
  - `test_section_header`: título `## [0.30.0+41] - 2026-12-10` y las tres líneas de la spec (§2, paso 3), con «Cortada por: <nombre>».
  - `test_merges_subsections_in_fixed_order` aunque los fragmentos las traigan en otro orden.
  - `test_renumbers_que_probar_across_fragments` (dos fragmentos con `1.` y `1.`/`2.` → `1.`, `2.`, `3.`) — Review Focus 2.
  - `test_continuation_lines_kept` — Review Focus 2.
  - `test_dev_only_fragment_items_get_suffix` (en la última línea del ítem).
  - `test_no_fragments_says_no_visible_changes`: el cuerpo es `Sin cambios visibles para QA.` — Review Focus 5.
  - `test_insert_goes_before_latest_version`, contra las primeras 20 líneas reales del `CHANGELOG.md` como fixture: la introducción queda igual.
  - `test_insert_rejects_existing_version`.
  - `test_sections_between`: con tres versiones, `after=v1, upto=v3` → `[v3, v2]`; `after=None` → `[v3]`.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement `tool/release/changelog.py`.**
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit** — `feat(ci): build the release CHANGELOG section from fragments`.

### Task 5: Cortar la versión (`cut_release.py`)

**Files:**
- Create: `tool/release/cut_release.py`, `tool/release/cortan.txt`, `tool/release/promueven-staging.txt`, `tool/release/gitutil.py`
- Test: `tool/test_release_cut.py`

**Interfaces:**
- Consumes: tareas 1, 3 y 4.
- Produces:
  - `gitutil.py`: `git(repo: Path, *args: str) -> str` (corre `git -C repo …`, lanza `GitError` con el stderr); `load_allowlist(path: Path) -> set[str]` (una persona por línea, ignora vacías y `#`); `require_user(user: str, allowlist: Path, action: str) -> None` (lanza `NotAllowed`).
  - `cut_release.py`: `cut(repo: Path, user: str, user_name: str, allowlist: Path, expected_sha: str, today: str, force: bool, push: bool, before_push: Callable[[], None] | None = None) -> Version`. `before_push` es solo para tests: se llama justo antes del primer push. CLI con esos mismos argumentos (`--repo`, `--user`, `--user-name`, `--allowlist`, `--expected-sha`, `--force`, `--no-push`); `today` se calcula con la hora de Venezuela. Al terminar escribe `release.env` con `RELEASE_TAG=vX.Y.Z+N` (lo leen los jobs siguientes como dotenv).
  - Pasos de `cut`, en orden (spec §2): permiso → `git fetch origin dev --tags` → `origin/dev` == `expected_sha` → versión (asuntos de `git log --no-merges --format=%s <último tag>..HEAD`, sin `chore(release)`; `max_tag_build` de `git tag -l 'v*'`) → el tag no existe → fragmentos → CHANGELOG → borrar fragmentos (`git rm`) → `version:` del pubspec → commit `chore(release): vX.Y.Z+N` con cuerpo `Cut-by: <user>` → tag anotado con la sección (`--cleanup=verbatim`) → si `push`: `git push origin HEAD:refs/heads/dev -o ci.skip` y después `git push origin <tag>`.
  - Autor del commit: `RELEASE_BOT_NAME` / `RELEASE_BOT_EMAIL` del entorno (por defecto `SeniatApp Release Bot` / `release-bot@noreply`).
- [ ] **Step 1: Write the failing tests**, con un remoto desnudo y un clon en `tempfile.TemporaryDirectory()` (pubspec mínimo, CHANGELOG mínimo, un tag `v0.29.0+40`, commits `feat`/`fix` y un fragmento):
  - `test_cut_creates_commit_tag_and_pushes`: en el remoto, `dev` en el commit nuevo y el tag `v0.30.0+41` existe; el pubspec dice `0.30.0+41`; `changelog.d/` sin el fragmento y con `README.md` intacto; el cuerpo del commit tiene `Cut-by: ana`.
  - `test_user_not_in_allowlist_changes_nothing`.
  - `test_stale_pipeline_sha_fails` (`expected_sha` ≠ punta de `origin/dev`).
  - `test_dev_moves_before_push_leaves_no_remote_tag`: `before_push` empuja otro commit a `dev` desde un segundo clon → `GitError`; el remoto no tiene el tag — Review Focus 3.
  - `test_existing_tag_fails_before_touching_files`.
  - `test_nothing_to_release_without_force`.
  - `test_no_push_leaves_remote_untouched`.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement `gitutil.py` y `cut_release.py`;** escribir `cortan.txt` (Ezequiel, Guillermo, Teo) y `promueven-staging.txt` (Ezequiel) con un comentario de cabecera y los usuarios de GitLab. Si no se conocen todavía, dejar `# TODO(usuario GitLab): …` y avisarlo en el MR: el job falla cerrado hasta completarlo.
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit** — `feat(ci): cut a release from the dev pipeline`.

### Task 6: Promover a staging y notas para QA

**Files:**
- Create: `tool/release/promote_staging.py`, `tool/release/qa_notes.py`
- Test: `tool/test_release_promote.py`, `tool/test_release_qa_notes.py`

**Interfaces:**
- Consumes: `gitutil` (tarea 5), `changelog.section_for` / `sections_between` / `DEV_ONLY_SUFFIX` (tarea 4), `parse_version` (tarea 3).
- Produces:
  - `promote(repo: Path, user: str, allowlist: Path, tag: str, push: bool) -> str | None`. Comprueba permiso, que `origin/staging` sea ancestro del tag y que no sea ya el tag; devuelve el tag `v*` que tenía `staging` antes (`git describe --tags --abbrev=0 --match 'v*' origin/staging`, o `None` si no tiene); si `push`, `git push origin <tag>^{commit}:refs/heads/staging -o ci.skip`. La CLI escribe `staging.env` con `PREVIOUS_STAGING_TAG=…` (vacío si `None`).
  - `qa_notes(changelog: str, flavor: str, tag: str, previous_tag: str | None) -> str`. Para `dev`: cabecera de dev + `section_for(tag)`. Para `staging`: cabecera de staging + `sections_between(previous, tag)`, cada una con su número, **sin** los ítems que terminan en `DEV_ONLY_SUFFIX`, y sin las subsecciones que quedan vacías. Cabeceras y pie: las plantillas de «Formato del CHANGELOG y notas» de `docs/releases.md`, con iOS como «mismo número en TestFlight, lo sube Ezequiel» y sin datos de prueba. CLI: `qa_notes.py --flavor … --tag … [--previous-tag …] --out notas.txt`.
- [ ] **Step 1: Write the failing tests**
  - `test_promote_fast_forwards_staging_and_reports_previous`.
  - `test_promote_refuses_when_staging_diverged` (commit propio en `staging`).
  - `test_promote_refuses_when_already_there` — Review Focus 4.
  - `test_first_promotion_without_previous_tag` → `None` — Review Focus 4.
  - `test_promote_user_not_allowed`.
  - `test_dev_notes_have_header_and_section`.
  - `test_staging_notes_join_skipped_versions` (de `+41` a `+43` con `+42` en el medio).
  - `test_staging_notes_drop_dev_only_items_and_empty_subsections`.
  - `test_staging_header_mentions_vpn`.
- [ ] **Step 2: Run to verify they fail.**
- [ ] **Step 3: Implement `promote_staging.py` y `qa_notes.py`.**
- [ ] **Step 4: Run to verify they pass.**
- [ ] **Step 5: Commit** — `feat(ci): promote a release to staging and build QA notes`.

### Task 7: Chequeo de binarios y ruta neutra en Linux

**Files:**
- Modify: `tool/check_release_artifact.py:66-69` (`BUILD_MACHINE`) y `scan_binary` (`:78-96`)
- Modify: `Makefile` (`NEUTRAL_BUILD_ROOT := …` → `?=`)
- Test: `tool/test_check_release_artifact.py`

**Interfaces:**
- Produces: `BUILD_MACHINE = ("/Users/", "3DLINK", "/builds/")`, comparación sin distinguir mayúsculas (así `3dlinkweb` también cuenta). Mismo nivel que hoy: error en Android, aviso en iOS.
- [ ] **Step 1: Write the failing tests** — `test_gitlab_build_path_is_an_error_on_android` (`b"/builds/3dlinkweb/seniat/app/lib/main.dart"`), `test_vendor_name_any_case_is_an_error` (`b"3dlinkweb"`), `test_neutral_path_is_clean` (`b"/tmp/seniatapp-build/app/lib/x.dart"` sin hallazgos).
- [ ] **Step 2: Run to verify they fail** — `python3 -m unittest tool/test_check_release_artifact.py -v`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run to verify they pass**; correr además el chequeo sobre el APK real de la última entrega: `python3 tool/check_release_artifact.py --flavor dev --version 0.29.0+40 --mapping ../releases/app-contribuyente-mobile/v0.29.0+40/symbols/dev/mapping.txt ../releases/app-contribuyente-mobile/v0.29.0+40/SeniatApp-dev-v0.29.0+40.apk` → `APTO` (nada nuevo en un binario de la ruta neutra del Mac).
- [ ] **Step 5: Change `NEUTRAL_BUILD_ROOT` to `?=`** y comprobar `make -n build-apk-dev-release NEUTRAL_BUILD_ROOT=/tmp/seniatapp-build | grep seniatapp-build`.
- [ ] **Step 6: Commit** — `fix(ci): flag GitLab build paths in release binaries`.

**Cierre del hito 1:** `make ci`, `make test-tools`, MR a `dev` con su fragmento (es `feat`). Al fusionar, avisar al equipo que desde ese momento los MR con `feat` o `fix` necesitan nota (enlace a `changelog.d/README.md`).

---

## Hito 2 — después de DevOps

Prerrequisitos (spec, «Prerrequisitos de DevOps»): runner amd64 con tag, solo `dev`/`staging`/`main` protegidas, tags `v*` protegidos, credencial del bot, variables de la spec §5 cargadas y retención de artefactos. No empezar la tarea 8 sin ellos.

### Task 8: Jobs de entrega en `.gitlab-ci.yml`

**Files:**
- Create: `tool/ci/release_secrets.sh` (escribe y borra los secretos), `tool/ci/install_firebase.sh`
- Modify: `.gitlab-ci.yml`

**Interfaces:**
- Consumes: `cut_release.py`, `promote_staging.py`, `qa_notes.py` (CLI y archivos `release.env`/`staging.env`), targets `build-apk-<flavor>-release` y `distribute-apk-<flavor>` del Makefile.
- Produces: jobs `cortar-version`, `apk-dev`, `distribuir-dev`, `promover-staging`, `apk-staging`, `distribuir-staging`.
- [ ] **Step 1: `tool/ci/release_secrets.sh <flavor>`**: con `umask 077` escribe `android/key.properties` (contenido de `ANDROID_KEY_PROPERTIES` más `storeFile=` apuntando al keystore decodificado de `ANDROID_UPLOAD_KEYSTORE`, fuera del proyecto, en `$(mktemp -d)`) y `config/<flavor>.json` desde `APP_CONFIG_<FLAVOR>`; `release_secrets.sh --clean` los borra. Nunca hace `echo` del contenido.
- [ ] **Step 2: `tool/ci/install_firebase.sh`**: instala una versión fijada de la Firebase CLI con su checksum verificado (el builder elige el método: binario standalone para linux-x64 o npm con versión fija).
- [ ] **Step 3: Workflow**: agregar `- if: '$CI_COMMIT_TAG =~ /^v\d+\.\d+\.\d+\+\d+$/'` a `workflow:rules`. Los jobs de la fase 1 no corren en tags (`rules: - if: $CI_COMMIT_TAG` → `when: never`).
- [ ] **Step 4: Jobs** (spec §2-§4), todos con `tags: [<tag amd64 de DevOps>]`, **sin `cache`**, `interruptible: false` y con la guarda de arquitectura que sale con 1 (no 77):
  - `cortar-version`: pipeline de push a `dev` **o lanzado a mano sobre `dev`** (`$CI_PIPELINE_SOURCE == "web"`: así se retoma un corte cuyo tag no llegó, porque el `chore(release)` va con `ci.skip` y no tiene pipeline propio), `when: manual`, `needs: [verify]`, `resource_group: release`, `GIT_DEPTH: "0"`; configura el remoto con la credencial del bot y corre `cut_release.py --user "$GITLAB_USER_LOGIN" --user-name "$GITLAB_USER_NAME" --allowlist tool/release/cortan.txt --expected-sha "$CI_COMMIT_SHA"` (`FORZAR=1` → `--force`).
  - `apk-dev` (tag): `release_secrets.sh dev`, `source tool/ci/flutter_sdk.sh` con `CI_FLUTTER_DIR=/tmp/flutter`, `make FLUTTER=flutter DART=dart RELEASES_DIR=$CI_PROJECT_DIR/entrega NEUTRAL_BUILD_ROOT=/tmp/seniatapp-build build-apk-dev-release`, `apksigner verify --print-certs` sin `Android Debug`; `qa_notes.py --flavor dev --tag $CI_COMMIT_TAG --out entrega/v<ver>/notas-qa.txt`; `after_script: release_secrets.sh --clean`. Artefactos: `entrega/`, `expire_in: never`.
  - `distribuir-dev` (tag): `needs: [apk-dev]`, `resource_group: firebase-dev`, `environment: qa-dev`; `install_firebase.sh`, `GOOGLE_APPLICATION_CREDENTIALS=$FIREBASE_SA_DEV`, `make … distribute-apk-dev` (repite el chequeo del binario).
  - `promover-staging` (tag): `when: manual`, `resource_group: release`, `GIT_DEPTH: "0"` (el script igual completa un clon superficial); `promote_staging.py --user "$GITLAB_USER_LOGIN" --allowlist tool/release/promueven-staging.txt --tag "$CI_COMMIT_TAG"`; artefacto dotenv `staging.env`.
  - `apk-staging` / `distribuir-staging`: iguales a los de dev con `staging`, `needs: [promover-staging]`, notas con `--previous-tag "$PREVIOUS_STAGING_TAG"`, `FIREBASE_SA_STAGING`, `resource_group: firebase-staging`, `environment: qa-staging`.
- [ ] **Step 5: Validate** — YAML parsea; `bash -n` de los scripts; en un clon de prueba, `release_secrets.sh` con variables falsas escribe los archivos con permisos 600 y `--clean` los borra.
- [ ] **Step 6: Primera entrega real, con Ezequiel** (prueba de aceptación): cortar desde el pipeline de `dev`, revisar en los logs la versión, el commit y el tag del bot, `APTO` en el chequeo del binario, el APK en Firebase con las notas, y el entorno `qa-dev`. Después, promover a staging y revisar lo mismo. Anotar el tamaño de los artefactos en la spec (§6).
- [ ] **Step 7: Commit** — `feat(ci): build and distribute Android QA releases from tags`.

### Task 9: Documentación del flujo nuevo

**Files:**
- Modify: `docs/releases.md`, `.claude/skills/release/SKILL.md`, `.agents/skills/release/SKILL.md` (idénticos), `README.md` §11, `CLAUDE.md` («Hooks y CI»)

- [ ] **Step 1: `docs/releases.md`**: el procedimiento de Android pasa a ser «cortar desde GitLab» (quién, dónde está el botón, qué hace, cómo promover, cómo recuperar un corte fallido: si el push de `dev` falló no quedó nada remoto y se vuelve a cortar; si el tag ya existe, nunca se mueve); el número sale de los tags; las notas salen de `changelog.d/`; nuevo modo «iOS de un tag existente» (`git checkout vX.Y.Z+N`, `make build-ipa-<flavor>`, `make upload-ipa-<flavor>`, sin commit ni tag); los targets locales de Android quedan solo para emergencias documentadas. Quitar de la guía lo que ya no aplica (CHANGELOG redactado a mano en el corte).
- [ ] **Step 2: Skills `release`**: una línea que remite al flujo de GitLab para Android y al modo «iOS de un tag existente»; los dos archivos idénticos (`diff` vacío).
- [ ] **Step 3: README §11 y CLAUDE.md**: los jobs nuevos y el control `nota-qa`.
- [ ] **Step 4: Commit** — `docs(ci): document Android releases from GitLab`.
