# Ingreso con biometría por llave del dispositivo — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** reemplazar la «huella» que copia el JWT por un acceso real por dispositivo: llave P-256 en
el Secure Enclave / Keystore, registrada con la clave, que firma un reto para abrir sesión aun
después de «Cerrar sesión».

**Architecture:** todo lo compartido vive en `lib/core/biometric/` (login, Perfil, onboarding y
recuperación lo usan, y las features no se importan entre sí). `DeviceKeyService`
(`core/device/`) envuelve el plugin; `BiometricRepository` habla con los cinco endpoints;
`BiometricCredentialStore` guarda `credentialId` + `username`; `BiometricSignin` orquesta los tres
(registrar, entrar, desactivar, olvidar) y es el único que conocen las pantallas y notifiers.
`PendingBiometricPassword` sostiene en memoria la clave recién escrita en los flujos de alta.

**Tech Stack:** Flutter 3.47.0 (fvm), Riverpod 3 codegen, retrofit/dio, freezed 3,
`biometric_signature` 13.3.0, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-24-biometric-signin-design.md` (leerlo antes de cada
fase). Contrato del backend: `git -C ../core-backend show
origin/develop:docs/api-docs/auth-service/biometria/<archivo>.yml`.

## Global Constraints

- `fvm flutter` / `fvm dart` siempre; nunca `pub upgrade`. `biometric_signature: 13.3.0` (pin exacto).
- Llave: alias `seniat_biometric_signin`, `SignatureType.ecdsa`, `enforceBiometric: true`,
  `setInvalidatedByBiometricEnrollment: true`, `useDeviceCredentials: false`,
  `enableDecryption: false`; firma con `allowDeviceCredentials: false`, `SignatureFormat.base64`,
  `KeyFormat.base64`.
- Mensaje a firmar: `'seniat-biometric-v1\n$challengeId\n$credentialId\n$nonce'`.
- `deviceName`: `Platform.isIOS ? 'iPhone' : 'Android'` (sin dependencia nueva; pendiente de que
  Ezequiel apruebe algo mejor).
- Nunca se guarda la clave en disco/Keychain; `PendingBiometricPassword` vive 10 minutos como
  máximo.
- `domain`/entities en Dart puro; DTO solo en `data`/`core/biometric/*_dtos.dart`; nada de
  `DioException` fuera del repositorio; los `code` del backend se leen de `Failure.code`.
- Endpoints públicos (`challenge`, `signin`) con `AuthInterceptor.skipAuthFlag`; ningún POST se
  marca idempotente.
- Textos al usuario con acentos; comentarios en ASCII; `lines_longer_than_80_chars`; dartdoc en
  todo miembro público.
- Tras tocar `@riverpod`, `@freezed` o `@RestApi`: `make gen`. Antes de cada commit: `make ci` en
  verde.
- Commits en inglés, terminados en `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Parada al cierre de cada fase** para que Ezequiel revise, con la salida real de `make ci`.

## Review Focus

1. **Login de empresa/operador (camino A) en un teléfono con la biometría de la persona:** no debe
   borrar su llave (D3 solo aplica al login general). Test en la Tarea 6.
2. **401 de `biometric/signin` o `challenge`:** no puede disparar `forceLogout` ni el refresh del
   `AuthInterceptor`. Test en la Tarea 2.
3. **Llave creada y registro rechazado** (clave incorrecta, 409, sin red): la llave local se
   borra; el login no ofrece un botón que no abre nada. Test en la Tarea 4.
4. **Clave en memoria:** se vacía al usarla, al «Ahora no», al cerrar sesión, al reiniciar el
   flujo y a los 10 minutos. Test en las Tareas 4 y 8.
5. **Perfil con el registro local revocado en el servidor** (se activó en otro teléfono): la
   pantalla muestra «inactiva», borra lo local y avisa del otro equipo. Test en la Tarea 5.

---

## Fase 1 — Base

### Task 1: dependencia y `DeviceKeyService`

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock`, `CLAUDE.md` (fila nueva en la tabla §2)
- Create: `lib/core/device/device_key_service.dart`
- Modify: `lib/core/device/device_providers.dart` (+ `.g.dart`)
- Test: `test/core/device/device_key_service_test.dart`

**Interfaces:**
- Produces:
  ```dart
  sealed class DeviceKeyResult<T> {}
  final class DeviceKeyDone<T> extends DeviceKeyResult<T> { final T value; }
  final class DeviceKeyCancelled<T> extends DeviceKeyResult<T> {}
  final class DeviceKeyInvalidated<T> extends DeviceKeyResult<T> {}
  final class DeviceKeyUnavailable<T> extends DeviceKeyResult<T> {}
  final class DeviceKeyFailed<T> extends DeviceKeyResult<T> { final String message; }

  abstract interface class DeviceKeyService {
    /// Llave publica SPKI DER en base64.
    Future<DeviceKeyResult<String>> createKey({required String reason});
    /// Firma DER en base64 de [message] (UTF-8).
    Future<DeviceKeyResult<String>> sign(String message, {required String reason});
    Future<void> deleteKey();
  }
  class PluginDeviceKeyService implements DeviceKeyService {
    PluginDeviceKeyService({BiometricSignature? plugin});
    static const keyAlias = 'seniat_biometric_signin';
  }
  // device_providers.dart
  @Riverpod(keepAlive: true) DeviceKeyService deviceKeyService(Ref ref);
  ```
- Mapeo de `BiometricError`: `success` → `Done`; `userCanceled`, `systemCanceled` → `Cancelled`;
  `keyInvalidated`, `keyNotFound` → `Invalidated`; `notAvailable`, `notEnrolled`, `notSupported`,
  `securityUpdateRequired` → `Unavailable`; `lockedOut`, `lockedOutPermanent` → `Failed('La
  biometría está bloqueada por demasiados intentos. Ingresa con tu clave.')`; el resto → `Failed`
  con un texto genérico en español. `createKey` borra antes la llave del alias (una sola llave).

- [ ] **Step 1: revisar el código nativo del paquete y agregarlo**

Revisar `ios/biometric_signature/Sources/` y `android/src/main/kotlin/` de 13.3.0 en
`~/.pub-cache` (sin red saliente inesperada, sin logs de datos). Confirmado al planear: iOS exporta
SPKI (`subjectPublicKeyInfo`) y firma `.ecdsaSignatureMessageX962SHA256` (DER); Android usa
`SHA256withECDSA` y encabezado SPKI. Agregar `biometric_signature: 13.3.0` en orden alfabético,
`fvm flutter pub get`, verificar `analyzer 9.0.0` en `pubspec.lock` y `Package.swift`
(`find ~/.pub-cache/hosted/pub.dev/biometric_signature-13.3.0 -name Package.swift`). Fila en
CLAUDE.md: «llave del ingreso biométrico (Secure Enclave/Keystore). Aprobado por Ezequiel el
2026-11-24. Trae `Package.swift` en `ios/`».

- [ ] **Step 2: tests que fallan** (plugin mockeado con mocktail)

```dart
test('createKey borra la llave previa, crea EC con invalidacion y devuelve la publica', ...);
  // verify deleteKeys(keyAlias: 'seniat_biometric_signin') antes de createKeys;
  // captured config: signatureType ecdsa, enforceBiometric true,
  // setInvalidatedByBiometricEnrollment true, useDeviceCredentials false
  // resultado: DeviceKeyDone('MFkw...')
test('sign firma el mensaje con el alias y devuelve la firma base64', ...);
test('userCanceled y systemCanceled son DeviceKeyCancelled', ...);
test('keyInvalidated y keyNotFound son DeviceKeyInvalidated', ...);
test('notEnrolled es DeviceKeyUnavailable', ...);
test('lockedOut es DeviceKeyFailed con el texto de bloqueo', ...);
test('una excepcion del plugin es DeviceKeyFailed, no se propaga', ...);
```

- [ ] **Step 3:** `fvm flutter test test/core/device/device_key_service_test.dart` → FAIL.
- [ ] **Step 4:** implementar en `lib/core/device/device_key_service.dart` y el provider; `make gen`.
- [ ] **Step 5:** mismo comando → PASS.
- [ ] **Step 6:** `make ci` y commit `feat(biometric): wrap the device key in DeviceKeyService`.

### Task 2: API, DTO, entities y repositorio

**Files:**
- Create: `lib/core/biometric/biometric_api.dart`, `biometric_dtos.dart`,
  `biometric_credential.dart`, `biometric_errors.dart`, `biometric_repository.dart`
  (interfaz + `ApiBiometricRepository` + `FakeBiometricRepository`),
  `biometric_providers.dart` (+ generados)
- Test: `test/core/biometric/biometric_repository_test.dart`,
  `test/core/biometric/biometric_api_test.dart`

**Interfaces:**
- Produces:
  ```dart
  // biometric_credential.dart (Dart puro)
  final class BiometricCredential { String id; String? deviceName; bool blocked;
    DateTime createdAt; DateTime? lastUsedAt; }
  final class BiometricChallenge { String id; String nonce; }
  // biometric_errors.dart
  abstract final class BiometricErrors {
    static const signinDenied = 'BIOMETRIC_SIGNIN_DENIED';
    static const wrongPassword = 'USER_INCORRECT_PASSWORD';
    static const switchedSession = 'BIOMETRIC_SWITCHED_SESSION';
    static const credentialNotFound = 'BIOMETRIC_CREDENTIAL_NOT_FOUND';
  }
  // biometric_repository.dart
  abstract interface class BiometricRepository {
    Future<Result<BiometricCredential>> register({required String publicKey,
      required String deviceName, required String password});
    Future<Result<BiometricChallenge>> challenge(String credentialId);
    Future<Result<AuthTokens>> signIn({required String credentialId,
      required String challengeId, required String signature});
    Future<Result<List<BiometricCredential>>> credentials();
    Future<Result<void>> revoke(String credentialId);
  }
  // biometric_providers.dart
  @Riverpod(keepAlive: true) BiometricRepository biometricRepository(Ref ref);
  // AppConfig.useFakeAuth (primero en la condicion) → FakeBiometricRepository
  ```
- DTO (freezed, JSON tal cual): `BiometricRegisterRequestDto{publicKey, deviceName, password}`,
  `BiometricCredentialDto{credentialId, deviceName?, status, createdAt, lastUsedAt?}`,
  `BiometricChallengeRequestDto{credentialId}`,
  `BiometricChallengeDto{challengeId, nonce, expiresAt}`,
  `BiometricSignInRequestDto{credentialId, challengeId, signature}`,
  `BiometricSignInResponseDto{token}`. `status == 'BLOCKED'` → `blocked: true`.
- API: `POST /api/auth/biometric/credentials`, `POST .../challenge` y `POST .../signin` con
  `@Extra({AuthInterceptor.skipAuthFlag: true})`, `GET .../credentials` (devuelve
  `List<BiometricCredentialDto>`), `DELETE .../credentials/{id}`.
- Fake: registro en memoria; `signIn` devuelve el token demo de `FakeAuthRemoteDataSource`; nada
  de esto fuera de `AppConfig.useFakeAuth`.

- [ ] **Step 1: tests que fallan**

```dart
test('register mapea el 201 a BiometricCredential', ...);       // id, deviceName, blocked false
test('BLOCKED se mapea a blocked: true', ...);
test('signIn devuelve AuthTokens(accessToken: token)', ...);
test('USER_INCORRECT_PASSWORD llega como Failure con ese code', ...);
test('BIOMETRIC_SIGNIN_DENIED llega como UnauthorizedFailure con ese code', ...);
test('revoke 204 es Success', ...);
// biometric_api_test.dart, como session_active_api_test.dart:
test('challenge y signin salen sin Authorization y un 401 no llama forceLogout', ...);
```

- [ ] **Step 2:** `fvm flutter test test/core/biometric/` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** mismo comando → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(biometric): add the biometric credentials API`.

### Task 3: registro local y limpieza del mecanismo viejo

**Files:**
- Create: `lib/core/biometric/biometric_credential_store.dart`
- Modify: `lib/core/biometric/biometric_providers.dart`, `lib/bootstrap.dart`
- Test: `test/core/biometric/biometric_credential_store_test.dart`

**Interfaces:**
- Produces:
  ```dart
  final class BiometricDeviceRecord { String credentialId; String username; }
  class BiometricCredentialStore {
    const BiometricCredentialStore(SecureStorage storage);
    static const recordKey = 'auth.biometric_device';      // JSON {credentialId, username}
    static const legacyTokenKey = 'auth.biometric_token';  // la copia del JWT
    Future<BiometricDeviceRecord?> read();  // JSON roto → null y se borra
    Future<void> save(BiometricDeviceRecord record);
    Future<void> clear();
    Future<void> clearLegacyToken();
  }
  @Riverpod(keepAlive: true) BiometricCredentialStore biometricCredentialStore(Ref ref);
  ```
- `bootstrap()` llama a `clearLegacyToken()` sin bloquear el arranque si falla (try/catch).

- [ ] **Step 1: tests que fallan:** `save` + `read` devuelven el mismo registro; `clear` deja
  `null`; un valor que no es JSON da `null` y borra la clave; `clearLegacyToken` borra
  `auth.biometric_token` y no toca `auth.biometric_device`.
- [ ] **Step 2:** `fvm flutter test test/core/biometric/biometric_credential_store_test.dart` → FAIL.
- [ ] **Step 3:** implementar; cablear en `bootstrap.dart`; `make gen`.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(biometric): store the device record and drop the token copy`.

### Task 4: `BiometricSignin` y `PendingBiometricPassword`

**Files:**
- Create: `lib/core/biometric/biometric_signin.dart`,
  `lib/core/biometric/pending_biometric_password.dart`
- Modify: `lib/core/biometric/biometric_providers.dart`
- Test: `test/core/biometric/biometric_signin_test.dart`,
  `test/core/biometric/pending_biometric_password_test.dart`

**Interfaces:**
- Consumes: Tareas 1–3; `BiometricService.availability()` (`core/device/biometric_service.dart`).
- Produces:
  ```dart
  sealed class BiometricEnrollOutcome {}
  final class BiometricEnrolled extends BiometricEnrollOutcome { BiometricCredential credential; }
  final class BiometricEnrollCancelled extends BiometricEnrollOutcome {}
  final class BiometricEnrollUnavailable extends BiometricEnrollOutcome {}
  final class BiometricEnrollRejected extends BiometricEnrollOutcome { Failure failure; }

  sealed class BiometricUnlockOutcome {}
  final class BiometricUnlocked extends BiometricUnlockOutcome { AuthTokens tokens; String username; }
  final class BiometricUnlockCancelled extends BiometricUnlockOutcome {}
  /// Llave invalidada o rechazada por el backend: lo local ya se borro.
  final class BiometricUnlockRevoked extends BiometricUnlockOutcome { String message; }
  final class BiometricUnlockFailed extends BiometricUnlockOutcome { Failure failure; }

  class BiometricSignin {
    BiometricSignin({required DeviceKeyService keys, required BiometricRepository repository,
      required BiometricCredentialStore store, required BiometricService biometrics,
      String Function()? deviceName});
    static const enrollReason = 'Confirma tu identidad para activar el acceso biométrico';
    static const unlockReason = 'Confirma tu identidad para entrar a SeniatApp';
    static const changedMessage = 'La biometría de tu teléfono cambió. Ingresa con tu '
        'usuario y tu clave y vuelve a activarla en Perfil.';
    Future<BiometricDeviceRecord?> record();
    Future<bool> canUnlock();   // registro + availability == available
    Future<BiometricEnrollOutcome> enroll({required String username, required String password});
    Future<BiometricUnlockOutcome> unlock();
    Future<Result<void>> deactivate();   // DELETE; 204 o 404 → forgetLocal
    Future<void> forgetLocal();          // deleteKey + store.clear, nunca lanza
    Future<void> keepOnlyFor(String username); // D3, compara sin mayusculas
  }
  @Riverpod(keepAlive: true) BiometricSignin biometricSignin(Ref ref);

  class PendingBiometricPassword {
    PendingBiometricPassword({Duration lifetime = const Duration(minutes: 10)});
    void hold(String password);  // reemplaza y reinicia el timer
    String? take();              // devuelve y vacia
    void clear();
  }
  @Riverpod(keepAlive: true) PendingBiometricPassword pendingBiometricPassword(Ref ref);
  ```
- `unlock()`: sin registro → `Failed`; `challenge` → `sign(mensaje)` → `signIn`. `Invalidated` →
  `forgetLocal` + `Revoked(changedMessage)`; `Cancelled` → `Cancelled`; `signIn` con
  `BiometricErrors.signinDenied` → `forgetLocal` + `Revoked(failure.message)`; otro fallo →
  `Failed` sin borrar.
- `enroll()`: availability distinta de `available` → `Unavailable`; `createKey` cancelado →
  `Cancelled`; `register` falla → `deleteKey` + `Rejected(failure)`; éxito → `store.save`.

- [ ] **Step 1: tests que fallan** (mocks de las cuatro dependencias)

```dart
test('enroll sin biometria registrada no crea llave', ...);
test('enroll registra la llave publica con la clave y guarda credentialId + username', ...);
test('enroll con clave incorrecta borra la llave y devuelve Rejected con el code', ...);
test('enroll cancelado no llama al backend', ...);
test('unlock firma seniat-biometric-v1\\nchallengeId\\ncredentialId\\nnonce', ...);
test('unlock con llave invalidada borra lo local y devuelve changedMessage', ...);
test('unlock con BIOMETRIC_SIGNIN_DENIED borra lo local', ...);
test('unlock sin red conserva lo local', ...);
test('deactivate con 404 tambien borra lo local', ...);
test('deactivate sin red no borra nada', ...);
test('keepOnlyFor otro usuario borra; mismo usuario con otras mayusculas conserva', ...);
// pending_biometric_password_test.dart (fakeAsync)
test('take devuelve la clave una sola vez', ...);
test('la clave se vacia sola a los 10 minutos', ...);
```

- [ ] **Step 2:** `fvm flutter test test/core/biometric/` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(biometric): orchestrate enrollment, unlock and revocation`.

**— Parada de fase 1: mostrar `make ci` y el diff a Ezequiel. —**

---

## Fase 2 — Activación en Perfil y Seguridad

### Task 5: hoja de clave, notifier y pantallas de Perfil

**Files:**
- Create: `lib/core/widgets/biometric_password_sheet.dart`
- Modify: `lib/features/profile/presentation/profile_notifier.dart` (+ `.g.dart`),
  `screens/biometric_access_screen.dart`, `screens/security_screen.dart`,
  `screens/profile_screen.dart`, `lib/core/router/profile_routes.dart`
- Test: `test/features/profile/presentation/profile_screens_test.dart`,
  `test/core/widgets/biometric_password_sheet_test.dart`

**Interfaces:**
- Consumes: `BiometricSignin`, `BiometricEnrollOutcome`, `BiometricErrors` (Tarea 4).
- Produces:
  ```dart
  /// Pide la clave y llama a [enroll]. Sigue abierta con el error en un
  /// Rejected por USER_INCORRECT_PASSWORD; cierra con cualquier otro desenlace.
  /// Cerrarla a mano es BiometricEnrollCancelled.
  Future<BiometricEnrollOutcome> showBiometricPasswordSheet(BuildContext context, {
    required Future<BiometricEnrollOutcome> Function(String password) enroll});

  @immutable class BiometricAccessState {
    final bool active; final BiometricCredential? device; final BiometricCredential? otherDevice;
  }
  // BiometricAccessNotifier: Future<BiometricAccessState> build();
  //   Future<BiometricEnrollOutcome> enable(String password);
  //   Future<Result<void>> disable();
  ```
- Hoja: título «Confirma tu clave», texto «Para activar la biometría en este teléfono, escribe tu
  clave de SeniatApp.», botón «Activar»; usa `AppTextField`/`AppButton`.
- `build()`: con sesión de empresa (`sessionLinksProvider.origin != null`) no llama al backend y
  `active` = hay registro local. Sin empresa: `credentials()`; si el registro local no está en la
  lista → `forgetLocal()` e inactiva; `otherDevice` = equipo activo con otro id; si falla la red,
  `active` = hay registro local.
- `enable` con empresa devuelve `Rejected` sin llamar al backend; usa `sessionUsernameProvider`.
- Pantalla inactiva con `otherDevice`: «Tu biometría está activa en {deviceName}. Si la activas
  aquí, se apagará allá.» (`InfoBanner`). Activa: nombre del equipo y «Último uso: …».
- «Desactivar» con error → `showAppToast(context, failure.message)`.
- `profile_routes.dart` «Cambiar clave»: en `Success` y si el registro local es del
  `sessionUsername`, `forgetLocal()`.

- [ ] **Step 1: tests que fallan** (en `profile_screens_test.dart`, con `BiometricSignin` mockeado)
  - Activar abre la hoja; clave incorrecta muestra el mensaje del backend y la hoja sigue.
  - Activación exitosa → toast «Biometría configurada correctamente».
  - Registro local que el servidor ya no lista → pantalla inactiva y `forgetLocal` llamado.
  - Equipo activo en otro teléfono → aviso con su nombre.
  - Sesión de empresa → mensaje actual, sin `credentials()`.
  - Desactivar sin red → toast y sigue activa.
  - Cambiar clave con éxito → `forgetLocal` llamado.
- [ ] **Step 2:** `fvm flutter test test/features/profile/ test/core/widgets/biometric_password_sheet_test.dart` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS (incluido el grupo `responsive` a 1.6 y 320 px).
- [ ] **Step 5:** `make ci`; commit `feat(profile): activate biometrics with the device key`.

**— Parada de fase 2. —**

---

## Fase 3 — Entrada

### Task 6: `AuthNotifier` y sesión

**Files:**
- Modify: `lib/features/auth/presentation/auth_notifier.dart` (+ `.g.dart`),
  `lib/features/auth/presentation/auth_providers.dart`,
  `lib/core/session/session_controller.dart`, `lib/core/providers.dart` (+ `.g.dart`)
- Delete: `lib/core/session/biometric_session_store.dart`,
  `test/core/session/biometric_session_store_test.dart`
- Test: `test/features/auth/presentation/auth_notifier_test.dart`,
  `test/core/session/session_controller_test.dart`

**Interfaces:**
- Consumes: `BiometricSignin`, `BiometricUnlockOutcome`, `PendingBiometricPassword`.
- Produces:
  ```dart
  Future<bool> login({..., bool claimsDevice = false}); // true solo desde LoginScreen
  Future<String?> biometricUsername(); // usuario del registro si canUnlock(); si no, null
  Future<bool> loginWithBiometrics({ConfirmSessionReplace? confirmReplace});
  ```
- `loginWithBiometrics`: `confirmReplace` con el `username` del registro (como `login`) →
  `unlock()` → `Unlocked` va por `_completeLogin(tokens, username)` (usa `replace`);
  `Cancelled` → estado sin error; `Revoked(message)` →
  `AsyncError(UnauthorizedFailure(message: message))`; `Failed(failure)` → `AsyncError(failure)`.
- `_completeLogin`: con `claimsDevice` y éxito → `keepOnlyFor(user.username)`. `_remember` solo
  guarda o borra el usuario recordado. `logout` vacía `PendingBiometricPassword`.
- `SessionController`: se quita `biometricStore` y `_clearBiometrics`; logout no toca la biometría.
- Se borran `canUnlockWithBiometrics`, `expiredBiometricsMessage` y todo uso de
  `BiometricSessionStore` (incluidos `onboarding_routes.dart` y `account_recovery_routes.dart`: ahí
  quedan provisoriamente sin registrar hasta la Tarea 8).

- [ ] **Step 1: tests que fallan / actualizados**
  - `loginWithBiometrics` exitoso abre sesión con `replace` y `/me`.
  - Cancelar deja `AsyncData(unauthenticated)` sin error.
  - `Revoked` deja `UnauthorizedFailure` con `changedMessage`.
  - Sesión abierta y la persona no confirma → no llama a `unlock`.
  - `login(claimsDevice: true)` de otro usuario → `keepOnlyFor` con el usuario de `/me`.
  - `login` sin `claimsDevice` (camino A) → no llama a `keepOnlyFor`.
  - `logout` del `SessionController` ya no borra nada de la biometría.
  - `rememberUser: false` ya no toca la biometría.
- [ ] **Step 2:** `fvm flutter test test/features/auth/ test/core/session/` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(auth): sign in with the device key`.

### Task 7: `LoginScreen`, aviso al arrancar y cambio de clave olvidada

**Files:**
- Modify: `lib/features/auth/presentation/screens/login_screen.dart`,
  `lib/features/auth/presentation/auth_providers.dart` (+ `.g.dart`),
  `lib/core/router/recovery_routes.dart`
- Test: `test/features/auth/presentation/login_screen_test.dart`,
  `test/core/router/app_router_test.dart`

**Interfaces:**
- Produces:
  ```dart
  @Riverpod(keepAlive: true)
  class BiometricAutoPrompt extends _$BiometricAutoPrompt {
    bool build() => false;   // true = ya se lanzo en este proceso
    void markUsed();
  }
  ```
- Al montar: `biometricUsername()`; si hay, precarga el campo y muestra «Entrar con biometría».
  Si `BiometricAutoPrompt` es `false`, lo marca y lanza `_submitWithBiometrics()` cuando termina la
  animación de entrada (si la hay). Nunca en un segundo montaje del proceso.
- `_submitWithBiometrics` pasa `confirmReplace: () => confirmActiveSessionReplace(context)`.
- Después de cualquier error biométrico se vuelve a consultar `biometricUsername()` (el botón
  desaparece si se borró lo local).
- `_submit` pasa `claimsDevice: true`.
- `recovery_routes.dart`: cuando `changePassword` termina con éxito y no es modo empresa →
  `forgetLocal()`.

- [ ] **Step 1: tests que fallan**
  - Primer montaje con registro → aviso lanzado una vez; segundo montaje (tras logout) → no.
  - Cancelar el aviso → formulario sin error.
  - Rechazo → mensaje en el banner y el botón desaparece.
  - Login con clave envía `claimsDevice: true`.
  - Recuperar la clave (persona) → `forgetLocal`; modo empresa → no.
- [ ] **Step 2:** `fvm flutter test test/features/auth/presentation/login_screen_test.dart test/core/router/` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(auth): offer biometric sign-in on the login screen`.

**— Parada de fase 3. —**

---

## Fase 4 — Onboarding y recuperación

### Task 8: paso de biometría con la clave del flujo o la hoja

**Files:**
- Create: `lib/core/biometric/enroll_biometrics.dart`
- Modify: `lib/features/onboarding/presentation/screens/biometrics_screen.dart`,
  `lib/core/router/onboarding_routes.dart`, `lib/core/router/account_recovery_routes.dart`,
  `lib/features/onboarding/presentation/onboarding_notifier.dart` (reset),
  el notifier del flujo de `account_recovery` (reset)
- Test: `test/features/onboarding/presentation/biometrics_screen_test.dart` (crear o ampliar),
  `test/core/biometric/enroll_biometrics_test.dart`, tests de rutas existentes

**Interfaces:**
- Consumes: `BiometricSignin.enroll`, `PendingBiometricPassword`, `showBiometricPasswordSheet`.
- Produces:
  ```dart
  /// Usa la clave retenida si la hay; si no, abre la hoja.
  Future<BiometricEnrollOutcome> enrollBiometrics(BuildContext context, {
    required BiometricSignin signin, required PendingBiometricPassword held,
    required String username});
  // BiometricsScreen: nuevo parametro requerido
  final Future<BiometricEnrollOutcome> Function() activate;
  ```
- `BiometricsScreen`: `Enrolled` → animación actual y `onFinished(true)`; `Cancelled` → texto de
  error actual; `Unavailable` → `onFinished(false)`; `Rejected` → «No pudimos activar la
  biometría. Puedes activarla después desde Perfil.» y el botón secundario termina con
  `onFinished(false)`.
- Se llena `held.hold(password)`:
  - `onboarding_routes.dart` `_createAccount`: tras `adoptSession` exitoso.
  - `onboarding_routes.dart`, `onSubmit` del `OnboardingLoginScreen`: tras el login, solo en la
    rama que empuja `OnboardingRoutes.biometrics`.
  - `account_recovery_routes.dart` `_savePassword`: con éxito, `flow.hasSession` y
    `pending == null` (recuperación, no reactivación).
- Se vacía `held.clear()`: en el `onFinished` de los dos `_biometricsScreen`, en el `reset()` del
  onboarding y del flujo de recuperación.
- Usuario para `enroll`: el de la sesión (`sessionUsernameProvider`); en «Soy nuevo»,
  `createdUsername`.

- [ ] **Step 1: tests que fallan**
  - Con clave retenida → `enroll` con esa clave, sin hoja, y queda vacía.
  - Sin clave retenida (reactivación) → hoja.
  - `Rejected` → mensaje de Perfil y salida con `onFinished(false)`.
  - «Ahora no» vacía la clave retenida.
  - `_savePassword` de reactivación no retiene nada; el de recuperación sí.
- [ ] **Step 2:** `fvm flutter test test/features/onboarding/ test/core/biometric/ test/core/router/` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** `make ci`; commit `feat(onboarding): register the device key at the end of the flows`.

**— Parada de fase 4. —**

---

## Fase 5 — Documentación y prueba real

### Task 9: docs y prueba en teléfono

**Files:**
- Create: `docs/features/biometric-signin.md` (desde `docs/features/_template.md`)
- Modify: `README.md` (índice), `docs/backend-api.md` (cinco endpoints y códigos),
  `docs/backend-pendientes.md` → `docs/backend-pendientes-resueltos.md` (B-29),
  `CLAUDE.md` §7 (trampa: la llave se invalida al cambiar la biometría; el simulador no sirve)

- [ ] **Step 1:** escribir los docs con el contrato, los estados y las decisiones D1–D4 y las mías.
- [ ] **Step 2:** `make ci` → verde.
- [ ] **Step 3:** prueba contra dev en un Android físico (o iPhone por TestFlight): activar en
  Perfil, cerrar sesión, entrar con biometría, agregar una huella en Ajustes → mensaje de cambio,
  activar en un segundo teléfono → el primero rechaza, desactivar, «Soy nuevo» hasta el paso de
  biometría. Pegar resultados reales a Ezequiel.
- [ ] **Step 4:** commit `docs(biometric): document device-key sign-in`.

**— Parada final. —**
