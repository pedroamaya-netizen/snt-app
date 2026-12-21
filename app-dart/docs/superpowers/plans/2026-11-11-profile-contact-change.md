# Cambiar correo y teléfono desde Editar perfil — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Editar perfil vuelve a cambiar el correo y el teléfono principal (móvil), con código al
dato nuevo, sobre `/api/user/contact-change/*` de auth-service.

**Architecture:** `profile/data` habla con auth-service y traduce sus rechazos por estado y texto,
como `features/recovery/data/recovery_call_guard.dart`. Un notifier de flujo en
`profile/presentation` lleva los dos pasos y devuelve resultados que el router traduce a
`OtpCheck`. Las pantallas de dato y código son las del onboarding, armadas en
`core/router/profile_routes.dart` como ya hace `recovery_routes.dart`.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit + dio, freezed 3, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-11-profile-contact-change-design.md`

## Global Constraints

- `fvm flutter` / `fvm dart` siempre; `make gen` tras tocar `@riverpod`, `@RestApi`, `@freezed`,
  `@JsonSerializable` (y antes de commitear si se tocó un notifier).
- `features/profile` no importa `features/onboarding` ni `features/recovery`; solo
  `core/router/*` puede conocer las dos.
- Las tres llamadas a contact-change van con `@Extra({RetryInterceptor.noRetryFlag: true})`.
- Se muestra el `message` del servidor tal cual. Textos propios, exactos:
  - `'Ese ya es su correo actual.'`
  - `'Ese ya es su teléfono actual.'`
  - Nota de 48 h: `'Después de este cambio no podrá cambiar su correo, su teléfono ni su domicilio durante 48 horas.'`
  - Avisos de éxito: `'Correo actualizado'` / `'Teléfono actualizado'`
  - Nota de Editar perfil: `'El nombre, la cédula y el RIF vienen del SAIME y del SENIAT; no se cambian desde aquí.'`
- Teléfono: solo móvil venezolano, 11 dígitos que empiezan por `04`; nunca `secondary-phone`.
- Dartdoc en todo miembro público, líneas ≤ 80, comentarios en español ASCII, textos de UI con
  acentos. `fvm flutter analyze` con 0 issues.
- Commits en inglés, con la línea `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
  Rama `dev`, sin push.
- Al cerrar cada tarea: pegar la salida real de los tests y parar para revisión de Ezequiel.

## Review Focus

1. Un teléfono que el `/otp` da por `UNCHANGED` pero no es el `primaryPhone` mostrado → se guarda
   sin código; si es el mismo (aunque uno venga `+58414…` y el otro `0414…`) → error en el campo.
   Test en Task 2.
2. Llega el 409 de la ventana después de escribir el código → vuelve a Editar perfil con el texto
   del servidor, sin quedarse en la pantalla del código. Tests en Task 2 y Task 4.
3. El 503 «Diríjase al canal asistido» o el 500 de escritura → se ve su texto, no el genérico de
   `ServerFailure`. Test en Task 1.
4. El 403 de rol o de sesión cambiada en el paso 1 → texto del servidor bajo el campo, sin cerrar
   la sesión ni tragarse el error. Test en Task 2.
5. 320 px con tipografía al 160 % en Editar perfil y en la pantalla del dato con la nota de 48 h.
   Test en Task 3 y Task 4.

---

### Task 1: Datos de cambio de contacto

**Files:**
- Create: `lib/features/profile/domain/contact_change.dart` (entities y contrato)
- Create: `lib/features/profile/data/contact_change_api.dart` (+ `.g.dart` generado)
- Create: `lib/features/profile/data/contact_change_dtos.dart` (+ generados)
- Create: `lib/features/profile/data/contact_change_rejections.dart`
- Create: `lib/features/profile/data/contact_change_repository_impl.dart`
- Modify: `lib/features/profile/presentation/profile_providers.dart` (provider nuevo)
- Test: `test/features/profile/data/contact_change_rejections_test.dart`
- Test: `test/features/profile/data/contact_change_repository_impl_test.dart`

**Interfaces:**
- Produces (dominio, Dart puro, `contact_change.dart`):
  ```dart
  enum ContactKind { email, phone }

  /// Contacto vigente de la cuenta (`GET /api/user/contact/me`).
  final class AccountContact {
    const AccountContact({this.email, this.primaryPhone});
    final String? email;
    final String? primaryPhone;
  }

  sealed class ContactCodeRequest {}
  final class ContactCodeSent extends ContactCodeRequest {
    const ContactCodeSent({required this.verificationId,
      required this.maskedDestination, this.expiresAt});
    final String verificationId;
    final String maskedDestination;
    final DateTime? expiresAt;
  }
  final class ContactUnchanged extends ContactCodeRequest {}

  /// Que hacer con un rechazo al guardar.
  enum ContactChangeRejection { retryCode, newCode, retrySave, stop, invalid }

  sealed class ContactChangeReply<T> {}
  final class ContactChangeOk<T> extends ContactChangeReply<T> { final T value; }
  final class ContactChangeRejected<T> extends ContactChangeReply<T> {
    final ContactChangeRejection reason; final String message; }
  final class ContactChangeFailed<T> extends ContactChangeReply<T> {
    final Failure failure; }

  abstract interface class ContactChangeRepository {
    Future<Result<AccountContact>> contact();
    Future<ContactChangeReply<ContactCodeRequest>> requestCode(
      ContactKind kind, String value);
    /// [verificationId] y [code] van nulos solo en el telefono que ya es
    /// destino SMS (sin codigo).
    Future<ContactChangeReply<void>> save(ContactKind kind, String value,
      {String? verificationId, String? code});
  }
  ```
- Produces (`profile_providers.dart`): `contactChangeRepositoryProvider`
  (`@Riverpod(keepAlive: true)`), `ApiContactChangeRepository(ContactChangeApi(ref.watch(dioProvider)))`;
  con `AppConfig.useFakeAuth`, `DemoContactChangeRepository` (código `123456`, contacto de demo).
- API (`contact_change_api.dart`): `POST /api/user/contact-change/otp`,
  `PUT /api/user/contact-change/email`, `PUT /api/user/contact-change/primary-phone`,
  `GET /api/user/contact/me`. DTO con los nombres del JSON: `{channel, destination}`;
  `{result, verificationId, channel, maskedDestination, expiresAt, attemptsLeft}`;
  `{email, verificationId, code}`; `{phone, verificationId, code}`;
  `{email, primaryPhone, secondaryPhone}`. `channel` = `EMAIL` para correo, `SMS` para teléfono.

- [ ] **Step 1: Tests del clasificador** — `recognizeContactChangeRejection({required int? status, required String? message})`
  en `contact_change_rejections.dart`, que compara en minúsculas y sin acentos, como
  `features/recovery/data/recovery_rejections.dart`. Un test por frase de la colección:
  ```dart
  // retryCode
  (400, 'El código es incorrecto. Intentos restantes: 2.'),
  (400, 'El código ingresado no tiene un formato válido. Verifíquelo e intente de nuevo.'),
  // newCode
  (400, 'El código venció o ya no es válido. Solicite uno nuevo.'),
  (400, 'El código no corresponde al dato de contacto que intenta registrar.'),
  (400, 'Debe validar el nuevo dato de contacto con el código que se le envió.'),
  (429, 'Se agotaron los intentos con este código. Solicite uno nuevo.'),
  (429, 'Se solicitaron demasiados códigos. Intente de nuevo más tarde.'),
  (500, 'No se pudieron guardar sus datos de contacto. Intente nuevamente.'),
  // retrySave
  (503, 'El servicio de verificación no está disponible por ahora. Intente de nuevo más tarde.'),
  // stop
  (409, 'Ya actualizó sus datos recientemente. Podrá modificarlos nuevamente a partir del 13/11/2026 a las 10:15.'),
  (409, 'Ese dato de contacto ya está asociado a otro contribuyente.'),
  (404, 'No es posible guardar su número de teléfono porque su cuenta no tiene una dirección registrada.'),
  // invalid (cualquier otro 400/403 con message: formato del dato, dominio desechable, rol)
  (400, 'No se aceptan correos de dominios temporales. Use una dirección personal o de trabajo.'),
  (403, 'Su tipo de cuenta no puede cambiar los datos de contacto.'),
  ```
  Y: `(503, null)` → `null`; `(null, 'x')` → `null`.
  Regla para el implementador: el 429 siempre `newCode`, cualquier 409 `stop`, cualquier 503
  `retrySave`, cualquier 500 con `message` `newCode`; en 400 se mira el texto en el orden de
  arriba y lo que no reconoce es `invalid`.

- [ ] **Step 2: Correr y ver que fallan**
  Run: `fvm flutter test test/features/profile/data/contact_change_rejections_test.dart`
  Expected: FAIL (no compila: no existe la función).

- [ ] **Step 3: Implementar el clasificador, el dominio, los DTO y la API; `make gen`.**

- [ ] **Step 4: Tests del repositorio** (`_MockApi` con mocktail, `DioException` armado como en
  `test/features/profile/data/password_change_repository_impl_test.dart`):
  - `requestCode(email, 'a@b.com')` envía `{channel: EMAIL, destination: a@b.com}`; `SENT` →
    `ContactChangeOk(ContactCodeSent(verificationId: '3401', maskedDestination: '***********@example.com', expiresAt: DateTime.parse('2026-11-06T10:20:30.123456789Z')))`.
  - `requestCode(phone, '04141234567')` envía `channel: SMS`; `{result: UNCHANGED}` →
    `ContactChangeOk(ContactUnchanged)`.
  - `save(email, 'a@b.com', verificationId: '3401', code: '123456')` envía
    `{email, verificationId, code}` a `changeEmail`; `save(phone, ...)` a `changePrimaryPhone`
    con `{phone, verificationId, code}`; `save(phone, '04141234567')` sin código envía
    `{phone: '04141234567'}` sin las otras claves.
  - 503 con `message` → `ContactChangeRejected(retrySave, <ese texto>)`; 503 sin cuerpo →
    `ContactChangeFailed(isA<ServerFailure>())`; 409 de ventana → `stop` con el texto que trae
    la fecha.
  - `contact()` mapea `{email, primaryPhone: '+584140516499', secondaryPhone: null}`.
  - Un `fromJson` que revienta → `ContactChangeFailed(isA<UnknownFailure>())`, no excepción.

- [ ] **Step 5: Implementar `ApiContactChangeRepository` y `DemoContactChangeRepository`.** El
  guard atrapa `DioException`, lee `statusCode` y `message` del cuerpo crudo, usa
  `recognizeContactChangeRejection` y cae en `failureFrom(e)`; atrapa también `Object` (contrato
  cambiado) como en `recovery_call_guard.dart`. El `toJson` de los PUT omite nulos.

- [ ] **Step 6: Correr**
  Run: `fvm flutter test test/features/profile/data/`
  Expected: PASS, todos.

- [ ] **Step 7: `make gen && fvm flutter analyze` (0 issues) y commit**
  `feat(profile): add the auth-service contact change data layer`

### Task 2: Flujo de cambio de contacto

**Files:**
- Create: `lib/features/profile/presentation/contact_change_flow.dart` (+ `.g.dart`)
- Modify: `lib/features/profile/presentation/profile_notifier.dart` (provider del contacto)
- Test: `test/features/profile/presentation/contact_change_flow_test.dart`

**Interfaces:**
- Consumes: `ContactChangeRepository`, `contactChangeRepositoryProvider` (Task 1);
  `profileProvider`, `taxpayerProfileSourceProvider`.
- Produces:
  ```dart
  /// Contacto vigente; `null` si `contact/me` fallo (la pantalla cae a profileProvider).
  @Riverpod(retry: _noAutoRetry)
  Future<AccountContact?> accountContact(Ref ref);

  sealed class ContactChangeOutcome {}
  final class ContactChangeAskCode extends ContactChangeOutcome {}   // ir al paso del codigo
  final class ContactChangeSaved extends ContactChangeOutcome {}     // volver a Editar perfil
  final class ContactChangeStay extends ContactChangeOutcome {       // quedarse con el texto
    const ContactChangeStay(this.message, {this.needsNewCode = false}); }
  final class ContactChangeRetry extends ContactChangeOutcome {      // mismo codigo
    const ContactChangeRetry(this.message); }
  final class ContactChangeStop extends ContactChangeOutcome {       // volver con el texto
    const ContactChangeStop(this.message); }

  final class ContactChangeState {   // @immutable a mano o freezed sin colecciones
    final ContactKind? kind; final String? value; final String? verificationId;
    final String? maskedDestination; final DateTime? expiresAt; }

  @Riverpod(retry: _noAutoRetry)
  class ContactChangeFlow extends _$ContactChangeFlow {
    ContactChangeState build();
    void start(ContactKind kind);
    Future<ContactChangeOutcome> submitValue(String value);
    Future<ContactChangeOutcome> submitCode(String code);
    Future<ContactChangeOutcome> resend();
  }
  ```
  `resend()` devuelve `ContactChangeAskCode` (estado con el envío nuevo) o `ContactChangeStay`.

- [ ] **Step 1: Tests del notifier** (repositorio mockeado, `ProviderContainer` con override):
  - `submitValue` correo con `SENT` → `ContactChangeAskCode` y el estado guarda
    `verificationId` y `maskedDestination`.
  - correo con `UNCHANGED` → `ContactChangeStay('Ese ya es su correo actual.')` y
    `verifyNever(save)`.
  - teléfono `04140516499` con `UNCHANGED` y `accountContact.primaryPhone == '+584140516499'` →
    `ContactChangeStay('Ese ya es su teléfono actual.')`, `verifyNever(save)`.
  - teléfono `04241112233` con `UNCHANGED` y principal `+584140516499` →
    `save(phone, '04241112233')` sin código, y con `Ok` → `ContactChangeSaved`.
  - `submitValue` con `ContactChangeRejected(invalid, '<403 de rol>')` →
    `ContactChangeStay('<403 de rol>')`.
  - `submitCode('123456')` → `save(kind, value, verificationId: '3401', code: '123456')`;
    `Ok` → `ContactChangeSaved` e invalidación: `accountContactProvider` y `profileProvider`
    se vuelven a pedir y se llamó `TaxpayerProfileSource.invalidate()`.
  - mapeo de rechazos en `submitCode`: `retryCode` → `Stay(msg)`; `newCode` →
    `Stay(msg, needsNewCode: true)`; `retrySave` → `Retry(msg)`; `stop` → `Stop(msg)`;
    `invalid` → `Stay(msg)`; `ContactChangeFailed(f)` → `Retry(f.message)`.
  - `resend()` llama `requestCode(kind, value)` con el valor guardado; `SENT` actualiza
    `verificationId` y `expiresAt` y devuelve `AskCode`; un rechazo devuelve `Stay(msg)`.
- [ ] **Step 2: Correr y ver que fallan.**
  Run: `fvm flutter test test/features/profile/presentation/contact_change_flow_test.dart`
  Expected: FAIL (no compila).
- [ ] **Step 3: Implementar.** Normalizar teléfonos a dígitos y `58XXXXXXXXXX` (12 dígitos) →
  `0XXXXXXXXXX` antes de comparar. `start` limpia el estado. `make gen`.
- [ ] **Step 4: Correr.** Expected: PASS.
- [ ] **Step 5: `make gen && fvm flutter analyze` y commit**
  `feat(profile): add the contact change flow`

### Task 3: Editar perfil con filas tocables

**Files:**
- Modify: `lib/features/profile/presentation/screens/edit_profile_screen.dart`
- Test: `test/features/profile/presentation/profile_screens_test.dart`

**Interfaces:**
- Consumes: `accountContactProvider` (Task 2).
- Produces: `EditProfileScreen({super.key, this.onBack, this.onEditEmail, this.onEditPhone})`,
  los dos `VoidCallback?`.

- [ ] **Step 1: Tests** (reemplazan «Editar perfil sin edición de contactos»):
  - con `accountContact` = `AccountContact(email: 'nuevo@correo.com', primaryPhone: '+584141234567')`
    las filas `edit_profile_email` / `edit_profile_phone` muestran esos valores y al tocarlas
    llaman `onEditEmail` / `onEditPhone`.
  - con `accountContact` = `null`, muestran `profile.email` / `profile.phone`.
  - el banner dice exactamente la nota de Editar perfil de Global Constraints; no aparece
    «Por ahora el correo y el teléfono tampoco se cambian desde aquí».
  - 320 px con `textScaleFactor` 1.6 sin overflow (helper que ya usa el archivo).
- [ ] **Step 2: Correr y ver que fallan.**
  Run: `fvm flutter test test/features/profile/presentation/profile_screens_test.dart`
- [ ] **Step 3: Implementar.** El teléfono se muestra con el formato que ya usa el mapper del
  perfil (`TaxpayerFormat` / `PhoneMaskFormatter`), no `+58…` crudo. Actualizar el dartdoc de la
  clase.
- [ ] **Step 4: Correr.** Expected: PASS.
- [ ] **Step 5: Commit** `feat(profile): make the contact rows of edit profile tappable`

### Task 4: Rutas y nota de 48 h

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
  (`ContactInputScreen` gana `final String? note;`, un `InfoBanner.info` antes del botón)
- Modify: `lib/core/router/profile_routes.dart`
- Test: `test/core/router/profile_routes_test.dart` (crear si no existe; si existe un test de
  rutas de perfil en `test/core/router/app_router_test.dart`, sumarlo ahí)
- Test: el test de `ContactInputScreen` que ya exista en `test/features/onboarding/`

**Interfaces:**
- Consumes: `ContactChangeFlow`, `ContactChangeOutcome` (Task 2); `EditProfileScreen` callbacks
  (Task 3); `ContactInputScreen`, `OtpVerificationScreen`, `ContactChannel`, `OtpCheck` del
  onboarding.
- Produces: `ProfileRoutes.editEmail = '/perfil/editar/correo'`,
  `ProfileRoutes.editPhone = '/perfil/editar/telefono'`,
  `ProfileRoutes.editEmailCode = '/perfil/editar/correo/codigo'`,
  `ProfileRoutes.editPhoneCode = '/perfil/editar/telefono/codigo'`.

- [ ] **Step 1: Test de `ContactInputScreen`:** con `note: 'X'` se ve `X` encima del botón
  `contact_send_code_button`; sin `note`, nada nuevo. 320 px y 160 % con la nota de 48 h.
- [ ] **Step 2: Tests de rutas** (pila real: Perfil → Editar perfil → correo, como pide
  CLAUDE.md §7 sobre `go`):
  - tocar «Correo» abre la pantalla del dato con la nota de 48 h exacta.
  - `submitValue` → `AskCode` empuja la pantalla del código con el destino enmascarado.
  - `submitCode` → `Saved` deja la pila en Editar perfil y muestra `'Correo actualizado'`.
  - `submitCode` → `Stop(msg)` deja la pila en Editar perfil y muestra `msg` como aviso de error.
  - teléfono: `submitValue` → `Saved` (sin código) vuelve directo con `'Teléfono actualizado'`.
- [ ] **Step 3: Correr y ver que fallan.**
- [ ] **Step 4: Implementar.** `ProcessStep(name: 'Editar perfil', step: 1, total: 1)`. Dato:
  `ContactInputScreen(channel: ContactChannel.email|phone, note: <nota 48 h>, onSubmit: …)`, que
  devuelve `null` tras navegar o el `message` del `Stay`. Código: `OtpVerificationScreen` con
  `showsStep: false`, `resendCooldown: const Duration(seconds: 60)`, `expiresAt` del estado,
  `onChangeDestination: context.pop`; traducción `Saved → OtpAccepted` (tras volver),
  `Stay → OtpRejected(msg, needsNewCode: …)`, `Retry → OtpSaveFailed(msg)`,
  `Stop → OtpAccepted` (tras volver con el aviso de error). Volver a Editar perfil sacando las
  páginas de contacto de la pila (no con `go`, que reconstruye la pila). El aviso con el toast que
  ya usa Perfil (`core/widgets/app_toast.dart`). `onEditEmail`/`onEditPhone` llaman
  `flow.start(kind)` y empujan la ruta.
- [ ] **Step 5: Correr** `fvm flutter test test/core/router/ test/features/onboarding/ test/features/profile/`.
  Expected: PASS.
- [ ] **Step 6: `make gen && fvm flutter analyze` y commit**
  `feat(profile): route email and phone changes through contact-change`

### Task 5: Quitar las escrituras retiradas

**Files:**
- Modify: `lib/core/taxpayer/taxpayer_update_api.dart` (fuera `phones()`, `updatePhones`,
  `updateEmail`), `taxpayer_update_dtos.dart` (fuera `TaxpayerPhonesDto`,
  `UpdatePhonesRequestDto`, `UpdateEmailRequestDto`, `UpdateEmailResponseDto`),
  `taxpayer_update_repository.dart` y `_impl.dart` (fuera `updateEmail`, `updatePrimaryPhone`,
  también en el fake/demo).
- Modify: `lib/features/profile/domain/entities/rif_update.dart` (`RifUpdateField` solo
  `address`; `RifUpdate` sin correo ni teléfono), `rif_update_notifier.dart`,
  `screens/rif_update_screen.dart`.
- Modify tests: `test/core/taxpayer/taxpayer_update_repository_impl_test.dart`,
  `test/features/profile/presentation/rif_update_notifier_test.dart`,
  `rif_update_screen_test.dart`, `profile_screens_test.dart`, y los fakes de
  `TaxpayerUpdateRepository` en `test/core/router/account_recovery_routes_test.dart`,
  `test/core/router/app_router_test.dart`,
  `test/features/recovery/presentation/account_recovery_flow_notifier_test.dart`,
  `test/features/onboarding/presentation/onboarding_notifier_test.dart`; y
  `test/live/taxpayer_update_live_test.dart` si llama a lo quitado.

- [ ] **Step 1: Quitar** y `make gen`.
- [ ] **Step 2:** `grep -rnE "updateEmail|updatePrimaryPhone|updatePhones|phones/me|email/me" lib test`
  Expected: sin resultados fuera de comentarios que expliquen el retiro.
- [ ] **Step 3:** `fvm flutter analyze` (0 issues) y `make test`. Expected: PASS. Los tests del
  asistente siguen probando el domicilio (escritura, 409 de 48 h, «Actualización enviada»).
- [ ] **Step 4: Commit** `refactor(taxpayer): drop the retired email and phone writes`

### Task 6: Documentación, test en vivo y cierre

**Files:**
- Modify: `docs/features/profile.md`, `docs/backend-api.md`, `docs/backend-pendientes.md`,
  `docs/redesign-v3-backend-gaps.md`, `README.md` (índice, si cambia la línea de profile).
- Create: `test/live/contact_change_live_test.dart`
- Add: `docs/superpowers/specs/2026-11-11-profile-contact-change-design.md` y este plan.

- [ ] **Step 1: Test en vivo** (con `buildBareDio`, signin como en
  `test/live/auth_api_live_test.dart`): `GET /api/user/contact/me` → 200 con las tres claves;
  `requestCode(email, <su correo actual>)` → `ContactUnchanged`. No envía nada.
  Run: `fvm flutter test test/live/contact_change_live_test.dart` (lo corre Ezequiel o yo con la
  config de dev; necesita el usuario y el captcha, ver cómo lo resuelve el test existente).
- [ ] **Step 2: Docs.** `profile.md`: tabla de endpoints con los cuatro nuevos y sin
  `email/me`/`phones/me`; rutas nuevas; estados de `ContactChangeFlow`; decisiones (solo
  principal móvil, nota de 48 h, `UNCHANGED` de teléfono, `contact/me` como fuente, rechazos por
  texto); quitar de «Lo que se quitó» la fila de editar correo y teléfono.
  `backend-pendientes.md`: pedir un campo `code` en los errores de contact-change y que `/otp`
  revise la ventana de 48 h. `redesign-v3-backend-gaps.md`: cerrar el punto de Editar perfil.
- [ ] **Step 3: `make ci`.** Expected: verde. Pegar el resumen (cantidad de tests).
- [ ] **Step 4: Commit** `docs(profile): document the contact change` (incluye spec y plan).
- [ ] **Step 5: Prueba en el simulador.** Recorrer Editar perfil → Correo hasta la pantalla del
  código **sin escribirlo** (no gasta la ventana). El cambio real completo solo si Ezequiel lo
  autoriza en ese momento; con él, comprobar si la pestaña Perfil muestra el dato nuevo.
