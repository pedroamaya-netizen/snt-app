# Integridad de la firma en Android (SEG-APP-003-03) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que la app Android sepa si la firma con la que se instaló es una oficial de su flavor y,
si no lo es, bloquee el login y los flujos previos a la sesión con un aviso. Además, que ninguna
entrega salga con una firma fuera de la lista.

**Architecture:**
- La lista de huellas vive en `android/app/signing-certs.json`. Gradle la inyecta en cada flavor y
  `tool/check_release_artifact.py` la exige al entregar.
- Kotlin lee los certificados del paquete instalado y responde `official`, `unofficial` o
  `unknown` por el canal `com.dlink.seniat/runtime`.
- `bootstrap()` resuelve el veredicto una vez, antes del primer frame, y lo guarda en un provider.
  Lo consultan el guard del router (para `/activate`, `/forgot-password` y `/forgot-info` sin
  sesión) y `LoginScreen`.

**Tech Stack:** Kotlin (`PackageManager`, `MessageDigest`), Gradle Kotlin DSL
(`groovy.json.JsonSlurper`), Dart con Riverpod 3 y codegen, go_router 17, y Python 3 (stdlib,
`unittest`).

**Spec:** `docs/superpowers/specs/2026-12-03-app-signature-integrity-design.md`

## Global Constraints

- Huella oficial actual (upload key): `af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb`.
  Va en `dev`, `staging` y `prod`.
- Solo `official` habilita lo sensible. `unofficial` y `unknown` bloquean igual.
- En `kDebugMode` y en iOS el veredicto es siempre `official`.
- No se toca una sesión abierta: el bloqueo de rutas solo aplica con `SessionStatus.unauthenticated`.
- Sin paquetes nuevos (CLAUDE.md §2). `minSdk` 26: `GET_SIGNATURES` en las API 26 y 27,
  `GET_SIGNING_CERTIFICATES` desde la 28.
- Textos exactos del aviso:
  - título: «Esta copia de SeniatApp no es oficial»;
  - cuerpo: «Por tu seguridad, no puedes iniciar sesión, activar tu cuenta ni recuperar tus datos
    desde aquí. Descarga SeniatApp desde la tienda oficial.»;
  - botón de la pantalla: «Volver».
- Comentarios en español sin tildes; textos de usuario con tildes. Identificadores y commits en
  inglés, con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Commits en `dev` del repo principal (no en un worktree, por la memoria
  `worktree-hook-breaks-fvm`). Tras tocar un `@riverpod`, `make gen` antes de commitear.
- No hacer push ni tocar Plane sin la aprobación de Ezequiel.

## Review Focus

1. **Onboarding pendiente con sesión y firma no oficial.** El guard lleva a
   `AccountRecoveryRoutes.pendingLookup` (bajo `/forgot-info`), y eso no se bloquea. Test en
   Task 4.
2. **«Activa tu cuenta» desde el login y «Activar» desde la bienvenida** (`openActivationRequest`),
   con firma no oficial. Se abre la pantalla del aviso, no la activación, y «Volver» regresa al
   login. Tests en Task 4.
3. **Login en la vista con huella vinculada** (`_LoginView.linked`) **con autoarranque de la
   biometría** (`biometricAutoPromptProvider`). Con firma no oficial no debe aparecer el diálogo
   biométrico. Test en Task 5.
4. **`unknown` tiene que bloquear igual que `unofficial`** en el router y en el login. Los tests de
   las Tasks 4 y 5 corren con los dos valores.
5. **Una huella escrita en mayúsculas o con `:` en `signing-certs.json`.** Se normaliza igual en
   Gradle, en Kotlin y en Python. Test en Task 1; Gradle y Kotlin la normalizan con la misma regla.

---

### Task 1: Lista de huellas y regla de firma en el chequeo de entregas

**Files:**
- Create: `android/app/signing-certs.json`
- Modify: `tool/check_release_artifact.py`: `check_signature`, `check_apk` y `main`
- Test: `tool/test_check_release_artifact.py`

**Interfaces:**
- Produces:
  - `android/app/signing-certs.json`: `{"dev": [...], "staging": [...], "prod": [...]}`, con
    huellas SHA-256 en hex.
  - `normalize_cert(value: str) -> str`: minúsculas, sin `:` ni espacios.
  - `load_signing_certs(path: Path) -> dict[str, set[str]]`
  - `check_signature(returncode, output, allowed: set[str]) -> list[Finding]`
- La ruta por defecto se resuelve relativa al script
  (`Path(__file__).resolve().parent.parent / "android/app/signing-certs.json"`), no al cwd.
  `main` acepta `--signing-certs <ruta>` para los tests.

- [ ] **Step 1: Crear `signing-certs.json`** con la huella de Global Constraints en los tres
  flavors.

- [ ] **Step 2: Tests que fallan.** Están en la clase que hoy tiene
  `test_debug_signature_fails`. Usan la salida real de `apksigner`, con la línea
  `Signer #1 certificate SHA-256 digest: <hex>`.
  - `test_official_cert_passes`: la huella oficial con `allowed={oficial}` → `[]`.
  - `test_foreign_cert_fails`: otra huella → 1 error. El mensaje contiene la huella encontrada y
    `signing-certs.json`.
  - `test_cert_normalization`: `normalize_cert("AF:11:90…")` es igual a `"af1190…"`.
  - `test_load_signing_certs_missing_flavor_fails`: un JSON sin `prod` → `ValueError` que nombra
    `prod`.
  - `test_any_signer_in_list_passes`: con dos firmantes en la salida, alcanza con que uno esté en
    la lista. Es el caso de la rotación de llave.
  - En `CliTest`, `make_apk` / `run_main` reciben la huella oficial en un JSON temporal, para que
    `test_clean_fake_apk_passes` siga en verde. Test nuevo: `test_fake_apk_with_foreign_cert_fails`
    → código 1.

- [ ] **Step 3:** `python3 -m unittest discover -s tool -p 'test_*.py' 2>&1 | tail -5` → FAIL en los
  tests nuevos; los anteriores siguen pasando.

- [ ] **Step 4: Implementar.** `check_signature` conserva sus dos errores de hoy (apksigner falló o
  la firma es debug) y suma este: ninguna `SHA-256 digest` del output está en `allowed`.
  `check_apk` recibe `allowed` del flavor. `main` carga el JSON y corta con un error claro si falta
  el flavor.

- [ ] **Step 5:** El mismo comando → `OK`.

- [ ] **Step 6: Probar con un APK real.**
  - `python3 tool/check_release_artifact.py --flavor dev --version 0.25.0+36 ../releases/app-contribuyente-mobile/v0.25.0+36/SeniatApp-dev-v0.25.0+36.apk --mapping ../releases/app-contribuyente-mobile/v0.25.0+36/symbols/dev/mapping.txt`
    → `Resultado: APTO`.
  - Después, una copia de ese APK en el scratchpad, firmada de nuevo con un keystore descartable
    (`keytool -genkeypair … -keystore <scratch>/foreign.jks`, luego `apksigner sign --ks …`).
    Sobre esa copia → `NO APTO`, con la huella ajena en el informe.
  - Borrar los `.check.txt` que queden.

- [ ] **Step 7: Commit.**
  `feat(release): require an allow-listed signing certificate in every APK`.

---

### Task 2: Veredicto nativo en Android

**Files:**
- Modify: `android/app/build.gradle.kts`, en `productFlavors`.
- Create: `android/app/src/main/kotlin/com/dlink/seniat/SigningCertificateCheck.kt`
- Modify: `android/app/src/main/kotlin/com/dlink/seniat/MainActivity.kt`: el `RUNTIME_CHANNEL`
  suma el método `"signingStatus"`.

**Interfaces:**
- Consumes: `android/app/signing-certs.json` (Task 1).
- Produces:
  - recurso `@string/allowed_signing_certs` por flavor, con huellas normalizadas separadas por coma;
  - `SigningCertificateCheck.status(context: Context): String` → `"official"`, `"unofficial"` o
    `"unknown"`;
  - `SigningCertificateCheck.statusFor(certs: List<ByteArray>, allowed: Set<String>): String`, una
    función pura;
  - en el canal `com.dlink.seniat/runtime`, el método `signingStatus`, sin argumentos, que devuelve
    ese `String`.

- [ ] **Step 1: Gradle.** Leer el JSON con `groovy.json.JsonSlurper` y, en cada flavor,
  `resValue("string", "allowed_signing_certs", …)`. Se normaliza con la misma regla que
  `normalize_cert`. Si al flavor le falta la lista o está vacía, el build se corta con `error("…")`
  y un mensaje que nombra el flavor y el archivo.

- [ ] **Step 2: `SigningCertificateCheck`.**
  - En la API 28 o más, `GET_SIGNING_CERTIFICATES`: con varios firmantes, `apkContentsSigners`;
    con uno, `signingCertificateHistory`.
  - En la 26 y la 27, `GET_SIGNATURES`.
  - SHA-256 de `Signature.toByteArray()` en hex minúscula.
  - `"official"` si alguna huella está en `allowed`.
  - Cualquier excepción, o `allowed` vacío, da `"unknown"`.
  - No escribe nada en el log.

- [ ] **Step 3: Canal.** `"signingStatus" -> result.success(SigningCertificateCheck.status(this))`
  junto a `isEmulator`.

- [ ] **Step 4: Verificar el recurso.**
  `fvm flutter build apk --debug --flavor dev -t lib/main_dev.dart --dart-define-from-file config/dev.json`,
  luego `aapt2 dump resources <apk> | grep -A1 allowed_signing_certs` → aparece la huella oficial.
  Quitar `prod` de una copia temporal del JSON y compilar ese flavor → el build falla con el
  mensaje. Restaurar el JSON.

- [ ] **Step 5: Commit.**
  `feat(android): report whether the installed signing certificate is allow-listed`.

---

### Task 3: Veredicto en Dart, resuelto en el arranque

**Files:**
- Modify: `lib/core/device/runtime_environment_service.dart`
- Modify: `lib/core/device/device_providers.dart` (+ `make gen`)
- Modify: `lib/bootstrap.dart`
- Modify: todo `implements RuntimeEnvironmentService` en `test/`. Buscar con
  `grep -rln "RuntimeEnvironmentService" test`.
- Test: `test/core/device/runtime_environment_service_test.dart` (nuevo) y
  `test/bootstrap_test.dart`

**Interfaces:**
- Consumes: el método de canal `signingStatus` (Task 2).
- Produces:
  - `enum AppSignatureStatus { official, unofficial, unknown }` en
    `runtime_environment_service.dart`, con el getter `bool get allowsSensitive => this == official`;
  - `RuntimeEnvironmentService.signatureStatus() -> Future<AppSignatureStatus>`;
  - provider `appSignatureProvider`, un `@Riverpod(keepAlive: true) class AppSignature`:
    - `build()` devuelve `kDebugMode ? AppSignatureStatus.official : AppSignatureStatus.unknown`.
      Así un release donde el arranque no lo resolvió falla cerrado, y los tests (debug) siguen
      como hoy;
    - `void resolve(AppSignatureStatus status)`;
  - `Future<void> resolveAppSignature(ProviderContainer container)` en `bootstrap.dart`, marcada
    `@visibleForTesting`. Lee el servicio de `runtimeEnvironmentServiceProvider` y llama a
    `resolve`.

- [ ] **Step 1: Tests que fallan.**
  - Con `TestDefaultBinaryMessengerBinding` sobre el canal `com.dlink.seniat/runtime`:
    `'official'`, `'unofficial'` y `'unknown'` mapean a su valor; un valor raro y un
    `PlatformException` dan `unknown`.
  - En `kDebugMode`, `PlatformRuntimeEnvironmentService.signatureStatus()` devuelve `official`
    **sin invocar el canal**. El handler del canal registra las llamadas: cero.
    - Consecuencia: el mapeo del valor del canal se prueba en una función pura
      `@visibleForTesting AppSignatureStatus parseSignatureStatus(Object? raw)`.
  - En `bootstrap_test.dart`: `resolveAppSignature` con un fake de servicio que responde
    `unofficial` deja `container.read(appSignatureProvider)` en `unofficial`. Con un fake que
    lanza, queda en `unknown`.

- [ ] **Step 2:** `fvm flutter test test/core/device/runtime_environment_service_test.dart test/bootstrap_test.dart`
  → FAIL de compilación o de assertion.

- [ ] **Step 3: Implementar.**
  - El servicio: `if (kDebugMode || !Platform.isAndroid) return official;`, con `kDebugMode`
    primero para que el AOT elimine la rama.
  - El provider y `resolveAppSignature`.
  - En `bootstrap()`, `await resolveAppSignature(container)` después de crear el container y antes
    de `runApp`, en el mismo `Future.wait` de las lecturas iniciales.
  - Ajustar los fakes existentes: devuelven `official`.
  - `make gen`.

- [ ] **Step 4:** El mismo comando → PASS. `make analyze` → 0 issues.

- [ ] **Step 5: Commit.**
  `feat(device): resolve the app signature verdict before the first frame`.

---

### Task 4: Bloqueo de rutas y pantalla del aviso

**Files:**
- Modify: `lib/core/router/routes.dart`: `static const unofficialApp = '/copia-no-oficial';`,
  agregada a `publicRoutes`.
- Create: `lib/features/auth/presentation/widgets/unofficial_app_notice.dart`
- Create: `lib/features/auth/presentation/screens/unofficial_app_screen.dart`
- Modify: `lib/core/router/app_router.dart`: el parámetro del guard, el `GoRoute` nuevo y la
  lectura del provider.
- Test: `test/core/router/app_router_test.dart` (grupo nuevo `firma no oficial`) y
  `test/features/auth/presentation/unofficial_app_screen_test.dart`

**Interfaces:**
- Consumes: `appSignatureProvider` y `AppSignatureStatus.allowsSensitive` (Task 3).
- Produces:
  - `UnofficialAppNotice({super.key})`: tarjeta con el título y el cuerpo de Global Constraints.
    Usa solo `AppColors`, `AppTypography` y `AppSpacing`.
  - `UnofficialAppScreen({super.key, required VoidCallback onBack})`: el aviso dentro del scaffold
    interno de la app, más el botón «Volver».
  - `_guard(..., required AppSignatureStatus signature)`. El router lo lee una vez con
    `ref.read(appSignatureProvider)`: ya está resuelto antes de `runApp`, así que no entra al
    `refreshListenable`.

- [ ] **Step 1: Tests que fallan.** `_pumpApp` gana `AppSignatureStatus signature = official`, que
  hace override de `appSignatureProvider`. Cada caso corre con `unofficial` y con `unknown`.
  - Sin sesión, `go(Routes.activate)`, `go(Routes.forgotPassword)` y `go(Routes.forgotInfo)`, y una
    subruta de cada uno → la ubicación es `Routes.unofficialApp` y se ve el título del aviso.
  - Desde el login, tocar «Activa tu cuenta» → se ve el aviso; «Volver» → `Routes.login`.
  - Desde la bienvenida, «Activar» (`openActivationRequest`) → el aviso, no la activación.
  - Con sesión y onboarding pendiente (`pendingWithSession: true`) → llega a
    `AccountRecoveryRoutes.pendingLookup` igual que con `official`.
  - Con sesión completa → `Routes.home`, sin aviso.
  - Con `official`, los tests de hoy de activación y recuperación siguen en verde, sin cambios.
  - `unofficial_app_screen_test.dart`: los textos exactos; «Volver» llama a `onBack`; el responsive
    con `textScaleFactor` 1.6 y 320 px, sin overflow, según el patrón de la carpeta.

- [ ] **Step 2:** `fvm flutter test test/core/router/app_router_test.dart test/features/auth/presentation/unofficial_app_screen_test.dart`
  → FAIL.

- [ ] **Step 3: Implementar.**
  - En la rama `SessionStatus.unauthenticated` del guard: si `!signature.allowsSensitive` y la
    ubicación es `Routes.activate`, `Routes.forgotPassword` o `Routes.forgotInfo` (o empieza con
    alguno seguido de `/`), devolver `Routes.unofficialApp`.
  - El `GoRoute` de `Routes.unofficialApp` construye `UnofficialAppScreen`, con
    `onBack: context.canPop() ? context.pop : () => context.go(Routes.login)`.

- [ ] **Step 4:** El mismo comando → PASS. `make analyze` → 0 issues.

- [ ] **Step 5: Commit.**
  `feat(auth): block activation and recovery on an unofficial build`.

---

### Task 5: Login bloqueado con firma no oficial

**Files:**
- Modify: `lib/features/auth/presentation/screens/login_screen.dart`
- Test: el test existente de `LoginScreen`. Buscarlo con
  `grep -rln "LoginScreen(" test/features/auth`.

**Interfaces:**
- Consumes: `appSignatureProvider` (Task 3) y `UnofficialAppNotice` (Task 4).

- [ ] **Step 1: Tests que fallan.** Con override de `appSignatureProvider` a `unofficial` y a
  `unknown`:
  - se ve `UnofficialAppNotice` dentro de la tarjeta del login;
  - con usuario y clave escritos, «Iniciar sesión» está deshabilitado (`onPressed == null`) y no se
    llama a `signIn` del repositorio mockeado;
  - en la vista con huella vinculada, el botón de huella está deshabilitado. Con
    `biometricAutoPromptProvider` activo, no se llama a `BiometricService.authenticate` ni a
    `DeviceKeyService.sign`: verificar con `verifyNever`;
  - con `official`, todo igual que hoy (los tests existentes, sin cambios);
  - el responsive con el aviso visible (1.6 y 320 px).

- [ ] **Step 2:** `fvm flutter test <test del login>` → FAIL.

- [ ] **Step 3: Implementar.**
  - `final blocked = !ref.watch(appSignatureProvider).allowsSensitive;`
  - `blocked` entra en `_canSubmit` y en la habilitación del botón de huella.
  - `_submit` y `_submitWithBiometrics` vuelven de entrada si `blocked`, como defensa extra.
  - El autoarranque de la biometría no corre si `blocked`.
  - El aviso va arriba del formulario, dentro de la tarjeta.

- [ ] **Step 4:** El mismo comando → PASS, `make analyze` → 0 issues y `make test` → verde.

- [ ] **Step 5: Commit.** `feat(auth): disable sign-in on an unofficial build`.

---

### Task 6: Prueba de cierre en el emulador y documentación

**Files:**
- Modify: `docs/security-pendientes.md`. Sección nueva «M11 · Firma de la app (SEG-APP-003-03)»
  con el estado, y la fila MOV-003 de la tabla. Incluye el aviso al equipo de certificación: para
  repetir el pentest, Frida con root o parchear el chequeo; no hay huella de ensayo.
- Modify: `CLAUDE.md` §5: una viñeta sobre `signing-certs.json`, el bloqueo, y que la huella de
  Play App Signing entra antes de la primera publicación.
- Modify: `docs/releases.md` §Producción: el procedimiento del spec (AAB en borrador → copiar la
  huella → recompilar → publicar), la nota del «Uso compartido interno de apps», y que el futuro
  target de AAB debe exigir la huella de Play.

- [ ] **Step 1: Compilar.**
  `make build-apk-dev-release RELEASES_DIR=/private/tmp/claude-501/s/692522340908/scratchpad/sig-check`
  → `Resultado: APTO`.

- [ ] **Step 2: Probar el APK oficial en SeniatQA** (desinstalar antes, por la firma distinta).
  Con la cuenta de dev de Ezequiel, el login entra. «Activa tu cuenta», «¿Olvidaste tu
  contraseña?» y «Recuperar mis datos» abren su primera pantalla. Sin aviso en ningún lado.

- [ ] **Step 3: Probar el mismo APK firmado con la llave descartable de la Task 1.** Desinstalar e
  instalar.
  - El login muestra el aviso, y «Iniciar sesión» queda deshabilitado con usuario y clave escritos.
  - Los tres accesos llevan a «Esta copia de SeniatApp no es oficial».
  - Guardar capturas en el scratchpad.
  - `tool/check_release_artifact.py --flavor dev …` sobre ese APK → `NO APTO`, con la huella
    ajena.

- [ ] **Step 4: Dejar el emulador como estaba.** Desinstalar la copia y reinstalar el APK oficial.

- [ ] **Step 5:** `make test-tools && make ci 2>&1 | tail -3` → exit 0 en los dos.

- [ ] **Step 6: Commit.** `docs(security): document the signing allow-list (SEG-APP-003-03)`.

- [ ] **Step 7: Cierre (solo con la aprobación de Ezequiel).**
  - Push de `dev`.
  - Comentario de evidencia en STVULNERAC-26: el diff, el APTO/NO APTO y las capturas del paso 3.
  - Pasar #26 a Done.
  - Actualizar la memoria `pentest-2026-11-hardening`.
