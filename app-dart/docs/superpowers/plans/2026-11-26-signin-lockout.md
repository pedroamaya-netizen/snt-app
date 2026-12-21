# Bloqueo temporal de `signin` (423) — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la app muestre el 423 `USER_ACCOUNT_LOCKED` de `signin` como un aviso con cuenta
regresiva sobre el formulario y no deje enviar hasta que termine, en el login principal y en el del
onboarding/empresa.

**Architecture:** el mapper traduce el 423 a `RateLimitedFailure` con `retryAfter`. `AuthNotifier`
lo registra en un notifier `keepAlive` de `core/` (`SignInLockout`), que guarda usuario y hora de
fin, y es la única fuente del bloqueo para las dos pantallas. Un banner compartido
(`SignInLockBanner`) pinta la cuenta regresiva con un reloj inyectable. La vista de pantalla
completa «Cuenta bloqueada» desaparece.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, mocktail.

**Spec:** `../docs/2026-11-25-bloqueo-temporal-signin.md` (raíz del workspace SENIAT); contrato
igual en Bruno `core-backend` `origin/develop:docs/api-docs/auth-service/signin.yml`.

## Global Constraints

- Decisiones de Ezequiel (2026-11-26): **texto propio en tuteo** con cuenta regresiva, y **aviso
  sobre el formulario**, no pantalla completa.
- Decidir por `code` (`USER_ACCOUNT_LOCKED`), nunca por el texto del servidor.
- Duración: cabecera `retry-after` (segundos, relativa) primero; si falta, `retryAvailableAt`
  (ISO-8601 con offset) contra la hora del teléfono; si falta todo, 5 minutos.
- El bloqueo es por usuario **tal como se escribió, recortado y con su caja** (`exicol` ≠ `EXICOL`):
  la misma clave que ya usa `_username` del login.
- Sin desbloqueo anticipado: ningún texto ofrece desbloquear por correo, teléfono ni recuperación.
- La biometría (`/api/auth/biometric/*`) no se bloquea: su enlace sigue habilitado.
- El 423 no trae `captchaRequired`; el captcha se sigue descartando tras el `signin` (ya lo hace
  `AuthNotifier.login`) y `CaptchaGate` no cambia.
- Reglas de CLAUDE.md: `statusCode` y cabeceras solo se leen en `core/error/error_mapper.dart`;
  `core/` no importa `features/`; dartdoc en todo miembro público; `make gen` tras tocar un
  `@riverpod`; textos con acentos; commits en inglés con `LEFTHOOK=0` solo si el hook rompe fvm.
- Copia fija:
  - Failure: `Tu cuenta está bloqueada temporalmente. Espera unos minutos e intenta de nuevo.`
  - Banner, título: `Cuenta bloqueada temporalmente`
  - Banner, mensaje: `Hubo demasiados intentos fallidos. Podrás intentar de nuevo en m:ss.`
    (`4:32`, `0:07`; minutos sin cero a la izquierda, segundos con dos cifras).

## Review Focus

1. **La app vuelve del segundo plano con el bloqueo vencido.** En iOS los timers se suspenden: la
   cuenta se calcula contra la hora de fin, no restando segundos. Test en Task 2
   (`remaining` con el reloj adelantado sin disparar timers).
2. **Cambia el usuario escrito durante el bloqueo.** Otro usuario tiene su propio contador: el botón
   vuelve a habilitarse y el banner desaparece; al volver al usuario bloqueado, regresan. Tests en
   Task 3 y Task 4.
3. **Sale del login (a «Olvidé mi contraseña») y vuelve.** `dismissError()` borra el error pero el
   bloqueo sigue, porque vive en `SignInLockout`. Test en Task 3.
4. **Cabeceras raras.** `retry-after: "0"`, negativo, no numérico o con fecha HTTP → se ignora y se
   prueba `retryAvailableAt`; un `retryAvailableAt` ya pasado → `null`. Tests en Task 1.
5. **El bloqueo vence con el error todavía en el estado.** El `AsyncError` del 423 no reaparece
   como banner genérico al terminar la cuenta. Test en Task 3.

---

### Task 1: el 423 llega como `RateLimitedFailure` con `retryAfter`

**Files:**
- Modify: `lib/core/error/failure.dart` (`RateLimitedFailure`)
- Modify: `lib/core/error/error_mapper.dart` (`_mapStatusCode`, nuevo `_retryAfter`)
- Create: `lib/core/session/sign_in_lockout.dart` (solo las constantes en esta tarea)
- Modify: `lib/features/auth/data/auth_repository_impl.dart` (`_loginFailure`, doc del método)
- Test: `test/core/error/error_mapper_test.dart`, `test/features/auth/data/auth_repository_impl_test.dart`

**Interfaces:**
- Produces:
  - `RateLimitedFailure({..., Duration? retryAfter})` con el campo `final Duration? retryAfter`
    (`null` = el servidor no dijo cuánto).
  - `abstract final class SignInLockoutCodes { static const locked = 'USER_ACCOUNT_LOCKED';
    static const fallback = Duration(minutes: 5); static const message = '<copia del failure>'; }`
    en `lib/core/session/sign_in_lockout.dart`.

- [ ] **Step 1: tests del mapper** en `error_mapper_test.dart`, grupo nuevo `'423 bloqueo de signin'`:
  - `423 con retry-after: 300 → RateLimitedFailure, code USER_ACCOUNT_LOCKED, retryAfter 300 s`
  - `sin cabecera usa retryAvailableAt` → con `retryAvailableAt` = ahora + 120 s, `retryAfter`
    entre 118 y 120 s.
  - `retry-after inválido ("0", "-5", "abc", "Wed, 21 Oct 2026 07:28:00 GMT") cae a retryAvailableAt`
  - `retryAvailableAt pasado o ilegible y sin cabecera → retryAfter null`
  - `el 429 también lee retry-after` (mismo campo, mismo parser).
- [ ] **Step 2:** `fvm flutter test test/core/error/error_mapper_test.dart` → FAIL (`retryAfter` no existe).
- [ ] **Step 3:** agregar `retryAfter` a `RateLimitedFailure` y mapear `423 || 429` a
  `RateLimitedFailure(..., retryAfter: _retryAfter(response))`. `_retryAfter`: entero positivo de
  `response.headers.value('retry-after')`; si no, `DateTime.tryParse(data['retryAvailableAt'])
  .difference(DateTime.now())` si es positivo; si no, `null`.
- [ ] **Step 4:** el mismo comando → PASS.
- [ ] **Step 5: tests del repositorio** en `auth_repository_impl_test.dart`:
  - `423 USER_ACCOUNT_LOCKED → RateLimitedFailure con el texto propio y retryAfter de la cabecera`
    (`message == SignInLockoutCodes.message`, `code == 'USER_ACCOUNT_LOCKED'`,
    `captchaRequired == false`).
  - `423 sin duración legible → retryAfter == SignInLockoutCodes.fallback`.
- [ ] **Step 6:** `fvm flutter test test/features/auth/data/auth_repository_impl_test.dart` → FAIL.
- [ ] **Step 7:** en `_loginFailure`, un `case SignInLockoutCodes.locked` antes de `TOO_MANY_ATTEMPTS`
  que devuelve `RateLimitedFailure(message: SignInLockoutCodes.message, retryAfter:
  (mapped as RateLimitedFailure).retryAfter ?? SignInLockoutCodes.fallback, code: code, cause:
  exception)`. Actualizar el dartdoc del método (423 nuevo; `TOO_MANY_ATTEMPTS` ya no llega por
  `signin` desde 2026-11-25, la rama queda por si el padrón vuelve a mandarlo).
- [ ] **Step 8:** los dos archivos de test → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 9: commit** `feat(auth): map the sign-in 423 lockout with its retry delay`

### Task 2: `SignInLockout`, el estado del bloqueo

**Files:**
- Modify: `lib/core/session/sign_in_lockout.dart`
- Modify: `lib/features/auth/presentation/auth_notifier.dart` (`login`)
- Test: `test/core/session/sign_in_lockout_test.dart` (nuevo), `test/features/auth/presentation/auth_notifier_test.dart`

**Interfaces:**
- Consumes: `RateLimitedFailure.retryAfter`, `SignInLockoutCodes` (Task 1).
- Produces:
  - `@Riverpod(keepAlive: true) DateTime Function() signInClock(Ref ref) => DateTime.now;`
    → `signInClockProvider`, que los tests sobreescriben con `overrideWithValue`.
  - `@immutable class SignInLock { const SignInLock({required String username, required DateTime until}); bool isFor(String username); Duration remaining(DateTime now); }`
    `remaining` nunca es negativo.
  - `@Riverpod(keepAlive: true) class SignInLockout` → `signInLockoutProvider`, estado `SignInLock?`.
    Métodos: `void lock(String username, Duration retryAfter)`, `void clear()`,
    `bool isLocked(String username)`. Un `Timer` hasta `until` pone el estado en `null`;
    `isLocked` compara contra `signInClock` para cubrir el timer atrasado por suspensión.

- [ ] **Step 1: tests** en `sign_in_lockout_test.dart` (con `ProviderContainer`, reloj sobreescrito,
  `fakeAsync`):
  - `lock guarda usuario y fin = ahora + retryAfter`
  - `isLocked distingue mayúsculas: "exicol" bloqueado, "EXICOL" no`
  - `el estado vuelve a null al vencer el timer`
  - `remaining usa la hora de fin: reloj +4 min sin disparar timers → queda 1 min`
  - `isLocked false si el reloj ya pasó el fin aunque el timer no haya corrido`
  - `un lock nuevo reemplaza al anterior y reinicia el timer`; `clear() cancela el timer`.
- [ ] **Step 2:** `fvm flutter test test/core/session/sign_in_lockout_test.dart` → FAIL.
- [ ] **Step 3:** implementar en `sign_in_lockout.dart`; `make gen`.
- [ ] **Step 4:** el mismo comando → PASS.
- [ ] **Step 5: tests del notifier** en `auth_notifier_test.dart`:
  - `un 423 bloquea al usuario escrito con su retryAfter`
  - `un 429 sin code USER_ACCOUNT_LOCKED no bloquea`
  - `un login exitoso limpia el bloqueo`
  - `tras el 423 se pide otro captcha` (el desafío se renueva una vez, como con cualquier error).
- [ ] **Step 6:** `fvm flutter test test/features/auth/presentation/auth_notifier_test.dart` → FAIL.
- [ ] **Step 7:** en `AuthNotifier.login`, en `Error(:final failure)`, si
  `failure case RateLimitedFailure(code: SignInLockoutCodes.locked, :final retryAfter)` →
  `ref.read(signInLockoutProvider.notifier).lock(username, retryAfter ?? SignInLockoutCodes.fallback)`;
  en `Success` → `clear()`. `make gen` si cambia el hash (ver memoria «make ci no ve el hash»).
- [ ] **Step 8:** los dos archivos → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 9: commit** `feat(auth): keep the sign-in lockout per username`

### Task 3: banner con cuenta regresiva en el login principal

**Files:**
- Create: `lib/core/widgets/sign_in_lock_banner.dart`
- Modify: `lib/features/auth/presentation/screens/login_screen.dart`
- Test: `test/core/widgets/sign_in_lock_banner_test.dart` (nuevo), `test/features/auth/presentation/login_screen_test.dart`

**Interfaces:**
- Consumes: `signInLockoutProvider`, `signInClockProvider`, `SignInLock`, `SignInLockoutCodes` (Task 2).
- Produces: `class SignInLockBanner extends ConsumerStatefulWidget { const SignInLockBanner({super.key, required SignInLock lock}); }`
  con `Key('sign_in_lock_banner')`. Pinta `InfoBanner.error` con la copia fija y un
  `Timer.periodic` de 1 s que recalcula `lock.remaining(ref.read(signInClockProvider)())`.

- [ ] **Step 1: tests del banner**: `muestra "Podrás intentar de nuevo en 4:32."` con el reloj a
  4:32 del fin; `avanza: reloj +1 s y pump(1 s) → 4:31`; `formato 0:07`.
- [ ] **Step 2:** `fvm flutter test test/core/widgets/sign_in_lock_banner_test.dart` → FAIL.
- [ ] **Step 3:** implementar el banner.
- [ ] **Step 4:** el mismo comando → PASS.
- [ ] **Step 5: tests del login**, reemplazando `'el 429 del servidor muestra "Cuenta bloqueada"'`:
  - `el 423 muestra el banner sobre el formulario y deshabilita "Iniciar sesión"` (el formulario
    sigue visible; no aparecen `Cuenta bloqueada` ni `Desbloquear mi cuenta`).
  - `el enlace de biometría sigue habilitado durante el bloqueo` (con biometría configurada).
  - `cambiar el usuario habilita el envío y oculta el banner; volver al bloqueado los restituye`.
  - `al vencer, el banner se va, el botón se habilita y no aparece el texto del failure`
    (reloj al fin + `pump(1 s)`).
  - `el bloqueo sobrevive a abrir y volver de "Olvidé mi contraseña"`.
  - `un 429 genérico sale en el banner de error, no a pantalla completa`.
  - Mantener `'sin el 429 del servidor no hay bloqueo...'` cambiando su texto al 423.
- [ ] **Step 6:** `fvm flutter test test/features/auth/presentation/login_screen_test.dart` → FAIL.
- [ ] **Step 7:** en `LoginScreen`:
  - quitar `_LoginView.blocked`, la rama `RateLimitedFailure` de `_onAuthChanged`, `onUnblock` y su
    vista; `_FullScreenState` queda solo para «Sin conexión»;
  - `_lock` = `ref.watch(signInLockoutProvider)` si `isFor(_username)`; con lock, el
    `SignInLockBanner` va donde hoy va el `InfoBanner.error` genérico;
  - `_canSubmit` exige además `!isLocked(_username)`; `ref.listen(signInLockoutProvider, ...)` llama
    a `_refreshCanSubmit`;
  - `_showsBanner` excluye `failure.code == SignInLockoutCodes.locked`;
  - actualizar el dartdoc de la clase («La cuenta bloqueada sale solo con el 429»).
- [ ] **Step 8:** el mismo comando → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 9: commit** `feat(auth): show the sign-in lockout countdown above the login form`

### Task 4: el mismo bloqueo en el login de onboarding y de empresa

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`
- Modify: `lib/core/router/onboarding_routes.dart` (≈ línea 760-805)
- Test: `test/features/onboarding/presentation/existing_person_v3_test.dart` (o el que ya cubre `OnboardingLoginScreen`; buscar `onboarding_login_error`)

**Interfaces:**
- Consumes: `SignInLock`, `SignInLockBanner`, `signInLockoutProvider` (Tasks 2-3).
- Produces: `OnboardingLoginScreen` cambia `bool accountBlocked` por `SignInLock? signInLock`.

- [ ] **Step 1: tests**:
  - `con un bloqueo del usuario escrito muestra el banner y deshabilita el envío` (no aparece
    `Contacta al SENIAT o recupera tu acceso`).
  - `otro usuario escrito no queda bloqueado`.
  - Desde la ruta: `un 423 de signin pinta el banner y no el errorMessage`.
- [ ] **Step 2:** correr el archivo de test → FAIL.
- [ ] **Step 3:** la pantalla compara `signInLock?.isFor(_userController.text.trim())`; con lock pinta
  `SignInLockBanner` en lugar del `InfoBanner` «Cuenta bloqueada temporalmente» y `_canSubmit` da
  `false`. La ruta pasa `ref.watch(signInLockoutProvider)` y saca el 423 de `errorMessage`.
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(onboarding): apply the sign-in lockout to the onboarding login`

### Task 5: documentación y cierre

**Files:**
- Modify: `docs/features/auth.md` (tabla de endpoints, línea 27; decisión «Cuenta bloqueada, solo
  con el 429», 442-445; «Fuera de alcance», 523-524; sección de tests)
- Modify: `docs/redesign-v3-backend-gaps.md` (fila de la línea 50)
- Modify: `docs/backend-pendientes.md` (fila P1 · B-29 de la línea 112: bloqueo hecho el
  2026-11-25 con 423 sin `unlockVia` y sin desbloqueo; queda abierto solo el desbloqueo, y la
  pregunta de los contadores por RIF o caja distinta)

- [ ] **Step 1:** actualizar los tres docs con lo de arriba, citando
  `../docs/2026-11-25-bloqueo-temporal-signin.md` y los commits de backend `d539c8d7`…`3d98c724`.
- [ ] **Step 2:** `make ci` → formato, análisis, tests y codegen al día, todo verde.
- [ ] **Step 3: commit** `docs(auth): document the sign-in lockout`
- [ ] **Step 4 (manual, en dev):** 4 claves erradas con el mismo usuario → banner en 5:00 bajando y
  botón deshabilitado; clave correcta durante el bloqueo no se puede enviar; reinicio con
  `reset-de-pruebas` o esperar 5 min → vuelve a habilitarse y pide captcha. Necesita que el cambio
  esté desplegado en dev (sin verificar).
