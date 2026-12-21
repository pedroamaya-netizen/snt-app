# Revisión automática del binario de cada entrega — plan de implementación

> **Para agentes:** SUB-SKILL REQUERIDA: usar superpowers:subagent-driven-development (recomendado) o superpowers:executing-plans para implementar este plan tarea por tarea. Los pasos usan casillas (`- [ ]`) para el seguimiento.

**Objetivo:** que ninguna entrega (APK o archive de iOS) se compile como entregable ni se suba a Firebase App Distribution o a TestFlight si el binario tiene restos de depuración o de demo, no es del flavor del canal de destino, apunta a la API de otro ambiente o está firmado con la clave debug.

**Arquitectura:** un script de Python solo con la biblioteca estándar, `tool/check_release_artifact.py`, con el mismo estilo que `tool/check_qa_config.py`. Lee el `.apk` (un zip) o el `.xcarchive` (una carpeta) y busca textos prohibidos en `libapp.so` o en `App.framework/App`. En Android revisa además el manifest y la firma con `aapt2` y `apksigner` del SDK. Escribe un informe `<artefacto>.check.txt` junto al artefacto y sale con 1 si encuentra algún error. Lo llaman los targets del `Makefile` que generan entregas y los que las suben. La lógica son funciones puras que se prueban con `unittest`. Las herramientas externas entran por un parámetro `run_tool`, así que en los tests se reemplazan por stubs.

**Tecnología:** Python 3 (stdlib: `zipfile`, `plistlib`, `subprocess`, `unittest`), Android build-tools (`aapt2`, `apksigner`) y GNU Make.

**Spec:** tickets de Plane STVULNERAC-45 (SEG-APP-009-02) y STVULNERAC-35 (SEG-APP-005-04). Contexto: `docs/security-pendientes.md` §M9 y `docs/security-hardening-2026-11.md` §2 (punto 21) y §4–5.

## Restricciones globales

- Solo stdlib de Python. No se agregan paquetes: CLAUDE.md §2 lo prohíbe sin aprobación, y `pytest` no está instalado.
- Mensajes del script y comentarios en español; identificadores, nombres de archivo y commits en inglés (CLAUDE.md).
- Ids por flavor: `dev` → `com.dlink.seniat.dev`, `staging` → `com.dlink.seniat.staging`, `prod` → `com.dlink.seniat`.
- Textos prohibidos en todo flavor: `Seniat2025`, `v123456783`, `cualquier captcha`, `bypass de emulador`, `entorno comprobado`, `emulatorLivenessBypassEnabledProvider`, `Demo: usuario`, `msalas1985`, `Mariana Salas`, `Demo: use`.
- Textos permitidos **solo en dev**: `force-identity-verified`, `test-support`, `Saltar verificaci`.
- Rastros de la máquina de compilación: `/Users/` y `3DLINK`. Son **error en Android** (SEG-APP-010-01 está cerrado) y **aviso en iOS**: el IPA todavía se compila desde el repo y hoy los contiene (`/Users/` 1 y `3DLINK` 2 en v0.25.0+36).
- Entradas de depuración prohibidas en el APK: `DebugProbesKt.bin` y `kotlin-tooling-metadata.json`.
- Componentes que pueden estar exportados sin permiso: solo `com.dlink.seniat.MainActivity`.
- **No** se busca el secreto HMAC: hoy entra por `--dart-define` y está en todo binario por diseño. Se agrega cuando backend cierre B2 (`docs/security-pendientes.md`).
- El host de la API sale de `API_BASE_URL` en `config/<flavor>.json`. Ningún valor de esos archivos, salvo el host, se imprime ni se escribe en el informe.

## Lo que hay que vigilar en la revisión

1. **El informe filtra un secreto.** El script lee `config/*.json`, que incluye `HMAC_CLIENT_SECRET_SAIME`. Debe usar solo el host de `API_BASE_URL`. Test: el informe de un caso con el secreto en el config no contiene el secreto (Tarea 3).
2. **No hay `config/<flavor>.json` del flavor esperado.** No se puede comprobar el endpoint, y eso es un **error**, no un aviso que pasa en silencio. Si falta el config de otro flavor, solo se anota (Tarea 2).
3. **Un APK sin `lib/*/libapp.so`** (un build sin AOT o mal empaquetado) no puede pasar por «no encontré textos prohibidos» (Tarea 2).
4. **No hay build-tools del SDK.** El script debe cortar con un mensaje claro, no seguir sin revisar el manifest ni la firma (Tarea 3).
5. **El host de un flavor contenido en el de otro** (por ejemplo, un host vacío o igual). Un host vacío o igual al esperado no cuenta como «host de otro ambiente» (Tarea 2).

---

### Task 1: Reglas sobre el binario y el contenido del APK

**Archivos:**
- Crear: `tool/check_release_artifact.py`
- Crear: `tool/test_check_release_artifact.py`

**Interfaces:**
- Produce:
  - `Finding = NamedTuple("Finding", [("level", str), ("message", str)])`, con `level` igual a `"error"` o `"warning"`.
  - `EXPECTED_IDS: dict[str, str]`, `FORBIDDEN_EVERYWHERE`, `DEV_ONLY`, `BUILD_MACHINE`, `DEBUG_ENTRIES` y `EXPORT_ALLOWED`: tuplas con los valores de las restricciones globales.
  - `scan_binary(data: bytes, flavor: str, platform: str, label: str) -> list[Finding]`. `platform` es `"android"` o `"ios"`; `label` es la ruta interna que se cita en el mensaje (por ejemplo `lib/arm64-v8a/libapp.so`).
  - `check_apk_entries(names: list[str]) -> list[Finding]`.

- [ ] **Paso 1: Escribir los tests que fallan** (`unittest.TestCase`, clase `BinaryRulesTest`)
  - `test_demo_credentials_fail_in_every_flavor`: `scan_binary(b"x Seniat2025* y", "dev", "android", "lib")` da 1 error cuyo mensaje contiene `Seniat2025`.
  - `test_dev_only_texts_pass_in_dev`: `scan_binary(b"force-identity-verified test-support", "dev", "android", "lib")` da `[]`.
  - `test_dev_only_texts_fail_outside_dev`: el mismo binario con `"staging"` da 2 errores.
  - `test_build_machine_path_is_error_on_android`: `b"/Users/ezequiel/3DLINK"` en `"android"` da 2 errores.
  - `test_build_machine_path_is_warning_on_ios`: el mismo en `"ios"` da 2 findings, los dos `warning`.
  - `test_debug_entries_fail`: `check_apk_entries(["lib/arm64-v8a/libapp.so", "DebugProbesKt.bin", "kotlin-tooling-metadata.json"])` da 2 errores. Es el caso artificial que pide STVULNERAC-45.
  - `test_apk_without_libapp_fails`: `check_apk_entries(["classes.dex"])` da 1 error que menciona `libapp.so`.
  - `test_clean_apk_entries_pass`: `check_apk_entries(["lib/arm64-v8a/libapp.so", "classes.dex"])` da `[]`.

- [ ] **Paso 2: Correr los tests y ver que fallan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `ModuleNotFoundError` / `ImportError` de `check_release_artifact`.

- [ ] **Paso 3: Implementar las constantes, `Finding`, `scan_binary` y `check_apk_entries`**
  La búsqueda es por bytes UTF-8 (`text.encode() in data`), igual que `grep -aF`. Para comparar las entradas se usa el nombre base (`PurePosixPath(name).name`). El test importa el módulo agregando `tool/` a `sys.path`, porque `tool/` no es un paquete.

- [ ] **Paso 4: Correr los tests y ver que pasan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `OK` (8 tests).

- [ ] **Paso 5: Commit**
  ```bash
  git add tool/check_release_artifact.py tool/test_check_release_artifact.py
  git commit -m "feat(release): add binary rules for the release artifact check"
  ```

### Task 2: Endpoint, manifest, badging, firma e iOS

**Archivos:**
- Modificar: `tool/check_release_artifact.py`
- Modificar: `tool/test_check_release_artifact.py`

**Interfaces:**
- Consume: `Finding` y las constantes de la Tarea 1.
- Produce:
  - `load_api_hosts(config_dir: Path) -> dict[str, str]`: `{flavor: host}` solo de los `config/<flavor>.json` que existen. Usa `urllib.parse.urlparse(API_BASE_URL).netloc`.
  - `check_endpoint(data: bytes, flavor: str, hosts: dict[str, str]) -> list[Finding]`.
  - `check_badging(text: str, flavor: str, version: str) -> list[Finding]`: `version` es `"X.Y.Z+N"`.
  - `check_manifest(xmltree: str) -> list[Finding]`.
  - `check_signature(returncode: int, output: str) -> list[Finding]`.
  - `check_ios_plists(archive_info: dict, app_info: dict, flavor: str, version: str) -> list[Finding]`.

- [ ] **Paso 1: Escribir los tests que fallan** (clase `MetadataRulesTest`)
  - `test_endpoint_of_own_flavor_passes`: `check_endpoint(b"https://apiq.seniat.gob.ve/api", "staging", {"staging": "apiq.seniat.gob.ve", "dev": "d1swf0axwk3b0j.cloudfront.net"})` da `[]`.
  - `test_endpoint_of_other_flavor_fails`: un binario con los dos hosts, flavor `staging`, da 1 error que nombra `dev`.
  - `test_missing_own_endpoint_fails`: un binario sin `apiq.seniat.gob.ve` da 1 error.
  - `test_missing_own_config_is_error`: `hosts` sin la clave `staging` da 1 error («no se puede verificar»).
  - `test_empty_or_equal_host_is_ignored`: `{"staging": "a.b", "prod": "", "dev": "a.b"}` con `b"a.b"` da `[]`.
  - `test_load_api_hosts_reads_only_host` (con `tempfile.TemporaryDirectory`): un `staging.json` con `API_BASE_URL` `https://apiq.seniat.gob.ve/api` y `HMAC_CLIENT_SECRET_SAIME` `"s3cr3t"` da `{"staging": "apiq.seniat.gob.ve"}`.
  - `test_badging_wrong_package_fails` (caso de STVULNERAC-35: APK de dev en el canal de staging): el texto `package: name='com.dlink.seniat.dev' versionCode='36' versionName='0.25.0'` con `"staging"` y `"0.25.0+36"` da 1 error.
  - `test_badging_wrong_version_fails`: el mismo texto con `"dev"` y `"0.26.0+37"` da 2 errores (`versionName` y `versionCode`).
  - `test_badging_debuggable_fails`: el texto correcto más la línea `application-debuggable` da 1 error.
  - `test_manifest_real_shape_passes`: fixture con el formato real de `aapt2 dump xmltree` (abajo) da `[]`.
  - `test_manifest_exported_without_permission_fails`: el fixture con `FaceVerifyActivity` en `exported(0x01010010)=true` da 1 error que la nombra.
  - `test_manifest_allow_backup_true_fails` y `test_manifest_cleartext_true_fails`: 1 error cada uno.
  - `test_debug_signature_fails`: `check_signature(0, "Signer #1 certificate DN: C=US, O=Android, CN=Android Debug")` da 1 error.
  - `test_unverified_signature_fails`: `check_signature(1, "DOES NOT VERIFY")` da 1 error.
  - `test_ios_bundle_and_version`: `archive_info = {"ApplicationProperties": {"CFBundleIdentifier": "com.dlink.seniat.dev", "CFBundleShortVersionString": "0.25.0", "CFBundleVersion": "36"}}` con `"staging"` y `"0.25.0+36"` da 1 error (bundle).
  - `test_ios_arbitrary_loads_fails`: `app_info = {"NSAppTransportSecurity": {"NSAllowsArbitraryLoads": True}}` da 1 error.

  Fixture del manifest (formato real de v0.25.0+36, recortado):
  ```text
      E: application (line=40)
        A: http://schemas.android.com/apk/res/android:allowBackup(0x01010280)=false
        A: http://schemas.android.com/apk/res/android:usesCleartextTraffic(0x010104ec)=false
          E: activity (line=100)
            A: http://schemas.android.com/apk/res/android:name(0x01010003)="com.dlink.seniat.MainActivity" (Raw: "com.dlink.seniat.MainActivity")
            A: http://schemas.android.com/apk/res/android:exported(0x01010010)=true
              E: intent-filter (line=120)
          E: activity (line=136)
            A: http://schemas.android.com/apk/res/android:name(0x01010003)="net.erroba.bcssdk.FaceVerifyActivity" (Raw: "net.erroba.bcssdk.FaceVerifyActivity")
            A: http://schemas.android.com/apk/res/android:exported(0x01010010)=false
          E: receiver (line=182)
            A: http://schemas.android.com/apk/res/android:name(0x01010003)="com.google.firebase.iid.FirebaseInstanceIdReceiver" (Raw: "com.google.firebase.iid.FirebaseInstanceIdReceiver")
            A: http://schemas.android.com/apk/res/android:permission(0x01010006)="com.google.android.c2dm.permission.SEND" (Raw: "com.google.android.c2dm.permission.SEND")
            A: http://schemas.android.com/apk/res/android:exported(0x01010010)=true
  ```

- [ ] **Paso 2: Correr los tests y ver que fallan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `AttributeError` por las funciones nuevas.

- [ ] **Paso 3: Implementar las seis funciones**
  - **Manifest:** los atributos de un componente (`activity`, `activity-alias`, `service`, `receiver`, `provider`) son las líneas `A:` que siguen a su `E:` hasta la siguiente línea `E:` de cualquier tipo. Solo cuenta `exported` explícito en `true`: con targetSdk 31 o más, Gradle exige declararlo. `allowBackup` tiene que estar y valer `false`. `usesCleartextTraffic` o `debuggable` en `true` son error.
  - **Badging:** la versión se toma de `versionName` y `versionCode`; `version.split("+")` da los dos valores esperados.
  - **Endpoint:** si el binario contiene el host de otro flavor, el error nombra ese flavor y su host. El host no es un secreto.

- [ ] **Paso 4: Correr los tests y ver que pasan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `OK` (8 + 17 tests).

- [ ] **Paso 5: Commit**
  ```bash
  git add tool/check_release_artifact.py tool/test_check_release_artifact.py
  git commit -m "feat(release): check manifest, signature, endpoint and iOS plists"
  ```

### Task 3: CLI, informe y prueba contra binarios reales

**Archivos:**
- Modificar: `tool/check_release_artifact.py`
- Modificar: `tool/test_check_release_artifact.py`

**Interfaces:**
- Consume: todas las funciones de las Tareas 1 y 2.
- Produce:
  - `find_build_tools(env: Mapping[str, str], home: Path) -> Path`: busca en `ANDROID_HOME`, después en `ANDROID_SDK_ROOT` y después en `~/Library/Android/sdk`, y elige la versión más alta de `build-tools/` que tenga `aapt2` y `apksigner`. Si no encuentra ninguna, `SystemExit` con el mensaje «Faltan los build-tools del SDK de Android (aapt2 y apksigner)».
  - `check_apk(apk: Path, flavor: str, version: str, hosts: dict[str, str], run_tool: Callable[[list[str]], tuple[int, str]]) -> list[Finding]`.
  - `check_xcarchive(archive: Path, flavor: str, version: str, hosts: dict[str, str]) -> list[Finding]`: lee `Info.plist`, `Products/Applications/Runner.app/Info.plist` y `.../Frameworks/App.framework/App`.
  - `render_report(artifact: Path, flavor: str, version: str, findings: list[Finding]) -> str`.
  - `main(argv: list[str], run_tool=…, env=os.environ, home=Path.home(), config_dir=Path("config")) -> int`. Uso: `check_release_artifact.py --flavor {dev,staging,prod} --version X.Y.Z+N <artefacto.apk|artefacto.xcarchive>`. Escribe `<artefacto>.check.txt`, imprime el informe y devuelve 1 si hay algún `error`.

- [ ] **Paso 1: Escribir los tests que fallan** (clase `CliTest`, con APKs falsos hechos con `zipfile` en un `TemporaryDirectory` y `run_tool` stub que devuelve el badging, el xmltree del fixture y una firma válida)
  - `test_fake_apk_with_debug_probes_fails`: un APK con `lib/arm64-v8a/libapp.so` (que contiene el host de staging) y `DebugProbesKt.bin` hace que `main` devuelva 1, y el `.check.txt` contiene `DebugProbesKt.bin`.
  - `test_clean_fake_apk_passes`: el mismo APK sin `DebugProbesKt.bin` devuelve 0, y el informe dice `Resultado: APTO`.
  - `test_report_never_contains_config_secret`: con un `staging.json` que tiene `HMAC_CLIENT_SECRET_SAIME` `"s3cr3t-valor"`, ni el informe ni la salida estándar contienen `s3cr3t-valor`.
  - `test_missing_build_tools_exits`: `find_build_tools({}, Path(tmp))` lanza `SystemExit` con `aapt2` en el mensaje.
  - `test_unknown_artifact_type_exits`: `main` con un `.zip` termina con `SystemExit`.

- [ ] **Paso 2: Correr los tests y ver que fallan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `AttributeError` por `main`, `check_apk` y `find_build_tools`.

- [ ] **Paso 3: Implementar `find_build_tools`, `check_apk`, `check_xcarchive`, `render_report` y `main`**
  El `run_tool` por defecto es `subprocess.run(args, capture_output=True, text=True)` y devuelve `(returncode, stdout + stderr)`. `check_apk` corre `scan_binary` y `check_endpoint` sobre cada `lib/*/libapp.so`, y quita los mensajes repetidos. El informe lista primero los errores, después los avisos y al final `Resultado: APTO` o `Resultado: NO APTO (<n> errores)`.

- [ ] **Paso 4: Correr los tests y ver que pasan**
  Correr: `python3 -m unittest discover -s tool -p 'test_*.py' -v`
  Esperado: `OK` (30 tests).

- [ ] **Paso 5: Probar con binarios reales** (los resultados esperados salen de la calibración del 2026-12-02)
  ```bash
  R=../releases/app-contribuyente-mobile
  python3 tool/check_release_artifact.py --flavor dev --version 0.25.0+36 "$R/v0.25.0+36/SeniatApp-dev-v0.25.0+36.apk"
  python3 tool/check_release_artifact.py --flavor dev --version 0.25.0+36 "$R/v0.25.0+36/SeniatApp-dev-v0.25.0+36.xcarchive"
  python3 tool/check_release_artifact.py --flavor staging --version 0.7.0+17 "$R/v0.7.0+17/SeniatApp-staging-v0.7.0+17.apk"
  python3 tool/check_release_artifact.py --flavor staging --version 0.25.0+36 "$R/v0.25.0+36/SeniatApp-dev-v0.25.0+36.apk"
  ```
  Esperado, en ese orden:
  1. APK de dev: `APTO`, exit 0.
  2. Archive de dev: `APTO` con 2 avisos (`/Users/` y `3DLINK`).
  3. Staging v0.7.0, el que vio el pentest: `NO APTO`, con al menos `Seniat2025`, `FaceVerifyActivity` exportada, `DebugProbesKt.bin` y `kotlin-tooling-metadata.json`.
  4. APK de dev en el canal de staging: `NO APTO`, con el paquete equivocado (`com.dlink.seniat.dev`), los textos de solo dev, el host de dev y la falta del host de staging.

  Copiar los cuatro informes a la carpeta de evidencia del ticket. Si el caso 1 o el 2 no da `APTO`, corregir la regla antes de seguir: no se relaja la regla en el Makefile.

- [ ] **Paso 6: Commit**
  ```bash
  git add tool/check_release_artifact.py tool/test_check_release_artifact.py
  git commit -m "feat(release): add the release artifact check CLI and report"
  ```

### Task 4: Conectar el chequeo a las entregas y documentarlo

**Archivos:**
- Modificar: `Makefile` (targets `build-apk-dev-release`, `build-apk-staging-release`, `distribute-apk-dev`, `distribute-apk-staging`, `build-ipa-dev`, `build-ipa-staging`, `upload-ipa-dev`, `upload-ipa-staging`, `ci` y un `test-tools` nuevo, más `.PHONY`)
- Modificar: `lefthook.yml` (pre-push)
- Modificar: `docs/releases.md` §4; `docs/security-pendientes.md` §M9 y P1-proc; `CLAUDE.md` §5; `.gitignore` (solo si `*.check.txt` pudiera caer dentro del repo)

**Interfaces:**
- Consume: la CLI de la Tarea 3.
- Produce: `CHECK_ARTIFACT = python3 tool/check_release_artifact.py --version $(APP_VERSION)` en el Makefile y el target `test-tools`.

- [ ] **Paso 1: Agregar `CHECK_ARTIFACT` y llamarlo** con `--flavor <f>` y la ruta del artefacto en `$(RELEASE_DIR)`:
  - en `build-apk-*-release`, después del `cp`;
  - en `build-ipa-*`, después de copiar el `.xcarchive`;
  - en `distribute-apk-*`, antes de `firebase appdistribution:distribute`;
  - en `upload-ipa-*`, antes de `xcodebuild -exportArchive`.

  Los targets de subida vuelven a revisar porque es el último punto antes de que el binario salga de la máquina, y así queda cubierto un APK copiado a mano en el lugar equivocado (STVULNERAC-35).
- [ ] **Paso 2: Agregar `test-tools`** (`python3 -m unittest discover -s tool -p 'test_*.py'`). Llamarlo desde `ci`, antes de `test`, y desde un comando `tools` en el pre-push de `lefthook.yml`.
- [ ] **Paso 3: Probar el corte**
  Correr: `make distribute-apk-staging APP_VERSION=0.25.0+36 RELEASES_DIR=<tmp>`, con una copia del APK de dev renombrada como `SeniatApp-staging-v0.25.0+36.apk` y un `notas-qa-staging.txt` vacío en `<tmp>/v0.25.0+36/`.
  Esperado: el target falla en el chequeo con `NO APTO` y **no** llama a `firebase`. Verificarlo en la salida: no aparece ninguna línea de `appdistribution`.
- [ ] **Paso 4: Correr `make test-tools` y `make ci`**
  Esperado: `OK`, `flutter analyze` sin issues y los tests de Flutter en verde.
- [ ] **Paso 5: Actualizar la documentación**
  - En `docs/releases.md` §4, la verificación manual con `strings` y `aapt2 dump xmltree` pasa a ser el informe `.check.txt`. Se mantiene la revisión manual de `PlistBuddy` y `apksigner --print-certs` solo como lectura del informe.
  - `security-pendientes.md` M9: Estado.
  - `CLAUDE.md` §5: una línea sobre el chequeo.

  En `security-pendientes.md` ya hay cambios previos sin commitear. Hay que mirarlos con `git diff` antes de tocar el archivo, y commitear solo los de esta tarea (`git add -p`).
- [ ] **Paso 6: Commit**
  ```bash
  git add Makefile lefthook.yml CLAUDE.md docs/releases.md
  git add -p docs/security-pendientes.md
  git commit -m "build(release): gate builds and uploads on the artifact check"
  ```

### Task 5: Evidencia en Plane (con el visto bueno de Ezequiel)

- [ ] **Paso 1:** comentar en STVULNERAC-45 y STVULNERAC-35 los commits, los 4 informes de la Tarea 3 y la salida del corte de la Tarea 4.
- [ ] **Paso 2:** pasarlos a Done solo si Ezequiel lo aprueba. En el comentario queda anotado que el pipeline de GitLab no existe todavía: el chequeo corre en los targets locales, que hoy son el único camino de entrega.

---

## Fuera de alcance (a propósito)

- **CI en GitLab.** El repo tiene `.github/workflows/ci.yml`, que no corre en GitLab. Pasarlo a `.gitlab-ci.yml` depende de que haya runners, así que va en un ticket aparte. Las entregas se compilan y firman en local, así que el control está donde hoy se genera el binario.
- **Buscar el secreto HMAC:** espera a B2.
- **`build-apk-staging` y `build-apk-prod` sueltos:** no son entregas, y sin `key.properties` salen firmados con la clave debug.
- **Ruta neutra en iOS:** cuando exista, `BUILD_MACHINE` pasa a ser error también en iOS.
