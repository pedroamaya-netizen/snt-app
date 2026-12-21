# "Olvidé mi contraseña" con su flujo propio — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "Olvidé mi contraseña" recorre `/api/user/password-recovery/*` contra el servidor real, y
"Cambiar mi clave" de "Olvidé mi información" llama a `/api/user/recovery/credentials`. Ya no queda
ninguna simulación.

**Architecture:** el flujo nuevo tiene repositorio, API, DTOs, fake y notifier propios dentro de
`lib/features/recovery`. Reutiliza las pantallas, `RecoveryReply`/`RecoveryRejection`/`RecoveryEnd`,
el documento, el canal y las preguntas. El manejo de errores de red (`_guard`) y el paso del captcha
se extraen para que los compartan los dos notifiers. `recovery_routes.dart` arma dos recorridos
distintos.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit/dio, freezed 3.2.5, go_router,
mocktail.

**Spec:** [docs/superpowers/specs/2026-10-23-password-recovery-design.md](../specs/2026-10-23-password-recovery-design.md)

## Global Constraints

- `fvm flutter` / `fvm dart` siempre. `make gen` después de tocar `@freezed`, `@JsonSerializable`,
  `@riverpod` o `@RestApi`.
- freezed 3.2.5 **no compila** clases con `List`: esas se escriben a mano con `@immutable`.
- `domain` es Dart puro. Los DTO viven en `data`, y el mapeo a entity también.
- Comentarios y dartdoc en español y en ASCII. Texto visible con acentos y en tú. Líneas de 80
  caracteres como máximo, dartdoc incluido. Todo miembro público lleva `///`.
- Endpoints públicos: `@Extra({AuthInterceptor.skipAuthFlag: true, RetryInterceptor.noRetryFlag: true})`.
- Un provider que hace I/O lleva `retry: _noAutoRetry`.
- Reglas fuertes: de 8 a 16 caracteres; solo `[A-Za-z0-9_*+-]`; una minúscula, una mayúscula, un
  dígito y uno de `_ * - +`.
- Reglas de `credentials`: `PortalPasswordRule` (8 a 10, minúsculas y dígitos, empieza por letra).
- Sin barrera por flavor (D9). Commits directo en `dev` (D8), con
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
- Cada fase cierra con `fvm flutter analyze` → `No issues found!` y `make test` en verde, con la
  salida real, y **se para para revisión**.

## Review Focus

1. **Doble toque en "Enviar código" o "Reenviar"** gasta dos envíos de 4. Las pantallas ya bloquean
   mientras esperan; el test de la Task 8 lo fija para el método con destinos.
2. **Volver con el gesto del sistema** (Android atrás, deslizar en iOS) en preguntas o clave nueva:
   tiene que pedir confirmación igual que la flecha. Test en la Task 9 con `handlePopRoute`.
3. **"Cambiar método" cuando ya no quedan reenvíos:** el servidor responde "máximo de códigos" desde
   la pantalla de método y eso termina en "Pediste demasiados códigos". Test en la Task 7.
4. **Un medio sin destino** (`maskedPhone: null`): el SMS no se puede tocar y el correo viene
   elegido. Tests en las Tasks 3 (mapeo de `null`) y 8 (pantalla).
5. **El 500 de bases divergidas** no puede quedar como "intenta de nuevo": reintentar choca con
   "igual a la actual". Test en la Task 3 (repositorio) y en la Task 7 (fin "canal asistido").

---

## Fase 1 — Datos

### Task 1: `guardRecoveryCall` compartido y los rechazos nuevos

**Files:**
- Create: `lib/features/recovery/data/recovery_call_guard.dart`
- Modify: `lib/features/recovery/data/api_recovery_repository.dart` (sale `_guard`, `_isTimeout`,
  `_serverMessage` y `deliveryUncertainMessage`)
- Modify: `lib/features/recovery/domain/recovery_reply.dart`
- Modify: `lib/features/recovery/data/recovery_rejections.dart`
- Test: `test/features/recovery/data/recovery_rejections_test.dart`,
  `test/features/recovery/domain/recovery_reply_test.dart`,
  `test/features/recovery/data/api_recovery_repository_test.dart`

**Interfaces:**
- Produces:
  - `Future<RecoveryReply<T>> guardRecoveryCall<T>(Future<T> Function() operation, {RecoveryRejected<Never>? onTimeout, RecoveryRejection? forbidden})`. Es el `_guard` de hoy, sin cambios de comportamiento.
  - `const recoveryDeliveryUncertainMessage = 'Puede que el código haya llegado. Si no, pide otro.';`
  - `RecoveryRejection` suma `documentNotFound`, `channelMismatch`, `cannotVerifyIdentity`,
    `passwordRules`, `passwordMismatch`, `credentialsDiverged`, `updateFailed` y `userNotOwned`.
    `passwordResetUnavailable` se queda hasta la Task 2, que quita su único uso y el valor.
  - `RecoveryRejection.end`: `cannotVerifyIdentity` y `credentialsDiverged` → `RecoveryEnd.assistedChannel`.

- [ ] **Step 1: Tests de reconocimiento con los textos reales.** En `recovery_rejections_test.dart`,
  un caso por fila, con `recognizeRejection(status:, message:)`:

```dart
const cases = <(int, String, RecoveryRejection)>[
  (404, 'Documento no encontrado.', RecoveryRejection.documentNotFound),
  (400, 'La recuperación de contraseña no es válida o ya venció. Comience de nuevo.', RecoveryRejection.sessionExpired),
  (400, 'El permiso para cambiar la contraseña no es válido o ya venció. Comience de nuevo.', RecoveryRejection.sessionExpired),
  (429, 'Ya solicitó el máximo de códigos para esta recuperación. Comience de nuevo.', RecoveryRejection.tooManyCodes),
  (400, 'El código no se envió por ese canal. Ingrese el último código que recibió.', RecoveryRejection.channelMismatch),
  (429, 'Demasiados intentos con el código. La recuperación de contraseña falló; comience de nuevo.', RecoveryRejection.tooManyAttempts),
  (400, 'No es posible validar su identidad por esta vía. Diríjase al canal asistido.', RecoveryRejection.cannotVerifyIdentity),
  (400, 'Las respuestas no son correctas. Le quedan 2 intentos.', RecoveryRejection.wrongAnswers),
  (429, 'Respuestas inválidas. La recuperación de contraseña falló; comience de nuevo.', RecoveryRejection.tooManyAttempts),
  (400, 'La contraseña debe tener al menos 8 caracteres.', RecoveryRejection.passwordRules),
  (400, 'La contraseña puede tener como máximo 16 caracteres.', RecoveryRejection.passwordRules),
  (400, 'La contraseña solo admite letras sin acentos, números y los caracteres especiales _ * - +.', RecoveryRejection.passwordRules),
  (400, 'La contraseña debe incluir al menos una letra mayúscula.', RecoveryRejection.passwordRules),
  (400, 'La contraseña y su confirmación no coinciden.', RecoveryRejection.passwordMismatch),
  (500, 'No se pudo completar el cambio de contraseña. Diríjase al canal asistido.', RecoveryRejection.credentialsDiverged),
  (400, 'La clave es muy corta, debe tener mínimo 8 y máximo 10 caracteres en minúscula, comenzar con una letra, tener al menos un caracter numérico, sin caracteres especiales.', RecoveryRejection.passwordRules),
  (400, 'La clave posee caracteres inválidos, debe tener mínimo 8 y máximo 10 caracteres en minúscula, comenzar con una letra, tener al menos un caracter numérico, sin caracteres especiales.', RecoveryRejection.passwordRules),
  (400, 'La clave no posee números, debe tener mínimo 8 y máximo 10 caracteres en minúscula, comenzar con una letra, tener al menos un caracter numérico, sin caracteres especiales.', RecoveryRejection.passwordRules),
  (400, 'No se pudieron actualizar sus datos de acceso. Intente nuevamente.', RecoveryRejection.updateFailed),
  (400, 'El usuario seleccionado no pertenece a este contribuyente.', RecoveryRejection.userNotOwned),
];
```

  Los casos que ya existen siguen pasando sin cambios. En `recovery_reply_test.dart`:
  `cannotVerifyIdentity.end` y `credentialsDiverged.end` → `assistedChannel`, y los otros siete
  nuevos → `null`.

- [ ] **Step 2: Correr y ver que fallan.**
  `fvm flutter test test/features/recovery/data/recovery_rejections_test.dart test/features/recovery/domain/recovery_reply_test.dart`
  → FAIL: los valores nuevos del enum no existen.

- [ ] **Step 3: Implementar.**
  - Enum y `end` en `recovery_reply.dart`.
  - En `recognizeRejection`:
    - `sessionExpired` acepta también `'no es valido o ya vencio'`.
    - `tooManyAttempts` acepta también `'respuestas invalidas'`.
    - `tooManyCodes` acepta también `'maximo de codigos'`.
    - `wrongAnswers` acepta también `'las respuestas no son correctas'`.
    - Ramas nuevas:
      - `404 'documento no encontrado'`;
      - `400 'no se envio por ese canal'`;
      - `400 'no es posible validar su identidad'`;
      - `400 'la contrasena debe' | 'la contrasena puede tener' | 'la contrasena solo admite' | 'la clave es muy' | 'la clave posee' | 'la clave no posee'`;
      - `400 'no coinciden'`;
      - `500 'no se pudo completar el cambio'`;
      - `400 'no se pudieron actualizar sus datos'`;
      - `400 'no pertenece a este contribuyente'`.
  - Mover `_guard` a `guardRecoveryCall`, en el archivo nuevo, y hacer que `ApiRecoveryRepository`
    lo use. Las referencias de los tests a `ApiRecoveryRepository.deliveryUncertainMessage` pasan a
    `recoveryDeliveryUncertainMessage`.
  - El `switch` de `RecoveryFlow._outcome` no cambia: los rechazos nuevos sin `end` quedan en
    `RecoveryStay`.

- [ ] **Step 4: Correr y ver que pasan.**
  `fvm flutter test test/features/recovery/` → All tests passed.

- [ ] **Step 5: Commit** `refactor(recovery): share the call guard and recognize the password recovery rejections`.

### Task 2: "Cambiar mi clave" llama a `credentials`

**Files:**
- Modify: `lib/features/recovery/data/dtos/recovery_dtos.dart`, `recovery_api.dart`,
  `api_recovery_repository.dart`, `fake_recovery_repository.dart`
- Modify: `lib/features/recovery/presentation/recovery_providers.dart`
- Modify: `lib/core/router/recovery_routes.dart` (solo sale `bannerMessage` de la pantalla `done`)
- Test: `test/features/recovery/data/api_recovery_repository_test.dart`,
  `fake_recovery_repository_test.dart`, `test/core/router/recovery_routes_test.dart`

**Interfaces:**
- Consumes: `guardRecoveryCall` (Task 1).
- Produces:
  - `CredentialsRequestDto({required String recoveryToken, required String username, required String password})` (freezed, `toJson`).
  - `RecoveryApi.resetCredentials(@Body() CredentialsRequestDto body) → Future<void>`, en `POST /api/user/recovery/credentials`.
  - `ApiRecoveryRepository(RecoveryApi api)`: sin `passwordResetSimulated`.
  - `FakeRecoveryRepository.demoRepeatedPassword = 'abc12345'`: la constante pasa del repositorio real al fake.

- [ ] **Step 1: Tests.**
  - `resetPassword sends the chosen account to credentials`: con `verify`, `api.resetCredentials`
    recibe `CredentialsRequestDto(recoveryToken: 't', username: 'jperez', password: 'abc12345')`
    y la respuesta es `RecoveryOk`.
  - `a repeated password is a correctable rejection`: 400 "La clave nueva no puede ser igual a la
    actual." → `RecoveryRejected(sameAsCurrent, ese texto)`.
  - Se borran los tests de la simulación (éxito sin red, "no disponible").
  - En las rutas, el recorrido "Cambiar mi clave" ya no espera el texto "Simulación".

- [ ] **Step 2:** `fvm flutter test test/features/recovery/data/api_recovery_repository_test.dart` → FAIL (`resetCredentials` no existe).

- [ ] **Step 3: Implementar** el DTO, el método de retrofit (con el `@Extra` de siempre) y
  `resetPassword` con `guardRecoveryCall`. Después: `make gen`; el provider sin el segundo
  argumento; `FakeRecoveryRepository.resetPassword` con su propia constante; sale
  `RecoveryRejection.passwordResetUnavailable` (y su caso en `recovery_reply_test.dart`); y sale `bannerMessage`
  de `done`, junto con el import de `AppConfig` si queda sin uso. Se borra el
  `TODO(ezequiel)` y el dartdoc de `RecoveryApi` deja de decir "No esta el paso 5".

- [ ] **Step 4:** `fvm flutter test test/features/recovery/ test/core/router/recovery_routes_test.dart` → All tests passed.

- [ ] **Step 5: Commit** `feat(recovery): change the password of a recovered account for real`.

### Task 3: datos del flujo de contraseña

**Files:**
- Create: `lib/features/recovery/domain/password_recovery_repository.dart`
- Create: `lib/features/recovery/domain/entities/password_recovery_start.dart`,
  `code_delivery.dart` y `password_reset_ticket.dart` (freezed: no tienen listas)
- Create: `lib/features/recovery/data/dtos/password_recovery_dtos.dart`
- Create: `lib/features/recovery/data/password_recovery_api.dart`
- Create: `lib/features/recovery/data/api_password_recovery_repository.dart`
- Create: `lib/features/recovery/data/fake_password_recovery_repository.dart`
- Modify: `lib/features/recovery/presentation/recovery_providers.dart`
- Test: `test/features/recovery/data/password_recovery_dtos_test.dart`,
  `api_password_recovery_repository_test.dart` y `fake_password_recovery_repository_test.dart`

**Interfaces:**
- Consumes: `guardRecoveryCall`, `recoveryDeliveryUncertainMessage` (Task 1); `IdentifyRequestDto`,
  `OtpRequestDto`, `AnswersRequestDto`, `AnswerDto` y `SecurityQuestionDto` de `recovery_dtos.dart`
  (mismas formas).
- Produces:

```dart
// domain
PasswordRecoveryStart({required String token, String? maskedEmail, String? maskedPhone})
CodeDelivery({required RecoveryChannel channel, required String destination,
  DateTime? expiresAt, int? resendsLeft, DateTime? resendAvailableAt})
PasswordResetTicket({required String token, DateTime? expiresAt})

abstract interface class PasswordRecoveryRepository {
  Future<RecoveryReply<PasswordRecoveryStart>> identify({required RecoveryDocument document, required String captchaToken});
  Future<RecoveryReply<CodeDelivery>> sendCode({required String token, required RecoveryChannel channel});
  Future<RecoveryReply<List<SecurityQuestion>>> verifyCode({required String token, required RecoveryChannel channel, required String code});
  Future<RecoveryReply<PasswordResetTicket>> answer({required String token, required Map<int, String> answers});
  Future<RecoveryReply<void>> changePassword({required String resetToken, required String password});
}

// data
PasswordRecoveryStartedDto {recoveryToken, String? maskedEmail, String? maskedPhone, String? expiresAt}
PasswordCodeSentDto {channel, maskedDestination, String? expiresAt, int? attemptsLeft, int? resendsLeft, String? resendAvailableAt}
PasswordCodeValidateRequestDto {recoveryToken, channel, code}
PasswordRecoveryQuestionsDto {List<SecurityQuestionDto> questions, String? source, int? attemptsLeft}  // a mano
PasswordResetTicketDto {passwordResetToken, String? expiresAt}
PasswordChangeRequestDto {passwordResetToken, password, passwordConfirmation}

PasswordRecoveryApi: identify, sendOtp, validateOtp, answers, changePassword (-> Future<void>)
  en /api/user/password-recovery/{identify, otp, otp/validate, answers, password}

ApiPasswordRecoveryRepository(PasswordRecoveryApi api)
FakePasswordRecoveryRepository({Duration delay = const Duration(milliseconds: 400)})

// providers
passwordRecoveryApiProvider, passwordRecoveryRepositoryProvider (fake con USE_FAKE_AUTH)
```

- [ ] **Step 1: Tests de DTO.**
  - `identify maps null contacts`: `{'recoveryToken':'q3v0','maskedEmail':'vic********@gmail.com','maskedPhone':null,'expiresAt':'2026-10-23T13:15:00Z'}`
    → `PasswordRecoveryStart(token: 'q3v0', maskedEmail: 'vic********@gmail.com', maskedPhone: null)`.
  - `code sent maps resends`: el ejemplo de la doc → `CodeDelivery(channel: email, destination: 'vic********@gmail.com', resendsLeft: 3, ...)`
    con `expiresAt` y `resendAvailableAt` parseados.
  - `questions keep the server order`: dos preguntas, ids 5 y 3, en ese orden.
  - Un canal desconocido se lee como SMS, igual que hoy.

- [ ] **Step 2: Tests de repositorio** (API mockeada, mismo patrón que
  `api_recovery_repository_test.dart`):
  - `changePassword sends the confirmation equal to the password`: con `verify`,
    `PasswordChangeRequestDto(passwordResetToken: 'r', password: 'Abc_1234', passwordConfirmation: 'Abc_1234')`.
  - `verifyCode sends the channel code`: `PasswordCodeValidateRequestDto(recoveryToken: 't', channel: 'SMS', code: '123456')`.
  - `identify sends the document as given`: `documentType: '1'`, `documentNumber: '12345678'`.
  - `a diverged write keeps the server text`: 500 con el mensaje → `RecoveryRejected(credentialsDiverged, texto)`.
  - `a send that times out may have arrived`: `receiveTimeout` en `sendOtp` →
    `RecoveryRejected(deliveryUncertain, recoveryDeliveryUncertainMessage)`.
  - `an unknown document is not found`: 404 "Documento no encontrado." → `documentNotFound`.

- [ ] **Step 3: Tests del fake.** Estos valores quedan fijos y se documentan en la Task 10:

| Dato | Valor |
|---|---|
| Recorre todo, dos destinos | `V12345678` → `val********@correo.com` / `0414*****67` |
| Solo correo | `V00000002` (teléfono `null`) |
| Sin destinos | `V00000003` → `noContact` con el texto real |
| Vence al responder | `V00000001` → `sessionExpired` con "La recuperación de contraseña no es válida o ya venció. Comience de nuevo." |
| Otro documento | `documentNotFound`, "Documento no encontrado." |
| Código | `123456`; otro → `wrongCode`, "El código es incorrecto. Le quedan 2 intentos." |
| Envíos | el primero responde `resendsLeft: 3` y cada reenvío resta 1; pedir con 0 → `tooManyCodes` "Ya solicitó el máximo de códigos para esta recuperación. Comience de nuevo." |
| Preguntas | `SecurityQuestion(id: 5, text: 'Ingrese su fecha de Nacimiento (dd/mm/aaaa)')` y `SecurityQuestion(id: 3, text: 'Ingrese el ano de inscripcion de su RIF (aaaa)')` |
| Respuestas | `{5: '01/01/1990', 3: '2010'}`; si fallan → `wrongAnswers` "Las respuestas no son correctas. Le quedan 2 intentos." |
| Clave repetida | `Abc_1234` → `sameAsCurrent` |

  Los envíos se cuentan por token, así que un token nuevo empieza de cero.

- [ ] **Step 4:** `fvm flutter test test/features/recovery/data/` → FAIL (no existen los archivos).

- [ ] **Step 5: Implementar.**
  - Los DTO freezed con `fromJson`; `PasswordRecoveryQuestionsDto` a mano, como `IdentifyResponseDto`.
  - Las extensiones `toEntity()` en el archivo de DTO.
  - El repositorio, con `guardRecoveryCall`. `sendCode` pasa
    `onTimeout: RecoveryRejected(deliveryUncertain, recoveryDeliveryUncertainMessage)`.
  - El fake y los providers.
  - Después: `make gen`.

- [ ] **Step 6:** `fvm flutter test test/features/recovery/` → All tests passed.

- [ ] **Step 7: Commit** `feat(recovery): add the password recovery data layer`.

### Task 4: sondas en vivo y cierre de la fase 1

**Files:**
- Modify: `test/live/recovery_api_live_test.dart`

- [ ] **Step 1:** agregar sondas con tokens inventados. **Ninguna abre una sesión ni manda un
  código.**
  - `PasswordRecoveryApi.sendOtp`, `validateOtp` y `answers` con `recoveryToken: 'sonda-inexistente'`
    → `recognizeRejection` da `sessionExpired`.
  - `changePassword` con `passwordResetToken: 'sonda-inexistente'` → `sessionExpired`.
  - `RecoveryApi.resetCredentials` con `recoveryToken: 'sonda-inexistente'` → `sessionExpired`.

- [ ] **Step 2:** `fvm flutter test --tags live test/live/recovery_api_live_test.dart` → All tests passed.

- [ ] **Step 3:** `fvm flutter analyze` → `No issues found!` y `make test` → All tests passed. Pegar
  la salida real.

- [ ] **Step 4: Commit** `test(recovery): probe the password recovery endpoints on dev`. **Parar
  para revisión de la fase 1.**

## Fase 2 — Estado y pantallas

### Task 5: reglas fuertes en `core/widgets`

**Files:**
- Create: `lib/core/widgets/strong_password_rules.dart`
- Modify: `lib/core/widgets/password_rules_checklist.dart`
- Test: `test/core/widgets/strong_password_rules_test.dart`

**Interfaces:**
- Produces:
  - `enum StrongPasswordRule { length, lowercase, uppercase, digit, special, allowedCharsOnly }`,
    con `label`, `isSatisfiedBy(String)` y `static allSatisfiedBy(String)`.
  - `PasswordRulesChecklist.strong({required String password})`.
  - Textos:
    - `'Entre 8 y 16 caracteres'`
    - `'Al menos una minúscula'`
    - `'Al menos una mayúscula'`
    - `'Al menos un número'`
    - `'Al menos uno de estos: _ * - +'`
    - `'Solo letras sin acentos, números y _ * - +'`

- [ ] **Step 1: Tests.**
  - `allSatisfiedBy` es `true` para `'Abcdef1_'` (8), `'Abcdefgh1_Abcdef'` (16) y para cada uno de
    `'Abcdef1*'`, `'Abcdef1-'` y `'Abcdef1+'`.
  - Es `false` para `'Abcde1_'` (7), `'Abcdefgh1_Abcdefg'` (17), `'abcdef1_'`, `'ABCDEF1_'`,
    `'Abcdefg_'`, `'Abcdefg1'`, `'Abcdef1@'`, `'Abcdef1#'`, `'Abcdéf1_'`, `'Abcñef1_'` y
    `'Abc def1_'`.
  - `allowedCharsOnly` es `false` con la cadena vacía, igual que `PortalPasswordRule`.
  - Un test de widget: `PasswordRulesChecklist.strong(password: 'Abcdef1_')` muestra los seis
    textos.

- [ ] **Step 2:** `fvm flutter test test/core/widgets/strong_password_rules_test.dart` → FAIL.

- [ ] **Step 3: Implementar.** El bool privado `_portal` del checklist pasa a un enum privado de tres
  valores. `PasswordRulesChecklist()` y `.portal()` siguen igual por fuera.

- [ ] **Step 4:** `fvm flutter test test/core/widgets/` → All tests passed.

- [ ] **Step 5: Commit** `feat(core): add the strong password rules`.

### Task 6: paso de identificación compartido

**Files:**
- Create: `lib/features/recovery/presentation/recovery_identify_step.dart`
- Modify: `lib/features/recovery/presentation/recovery_outcome.dart`,
  `recovery_flow_notifier.dart`
- Test: `test/features/recovery/presentation/recovery_flow_notifier_test.dart` (solo cambian las
  referencias a los textos)

**Interfaces:**
- Produces:

```dart
abstract final class RecoveryIdentifyStep {
  static const companyMessage = ...;        // los cinco textos que hoy son
  static const wrongCaptchaMessage = ...;   // static de RecoveryFlow, sin
  static const captchaExpiredMessage = ...; // cambiar una letra
  static const missingCaptchaMessage = ...;
  static const invalidDocumentMessage = ...;

  /// Documento, empresa y captcha; despues [call] con el documento como
  /// viaja; refresca el captcha; un rechazo de captcha queda en la pantalla.
  static Future<RecoveryOutcome> run<T>(
    Ref ref, {
    required RecoveryDocumentType type,
    required String number,
    required String captchaCode,
    required Future<RecoveryReply<T>> Function(RecoveryDocument document, String captchaToken) call,
    required RecoveryOutcome Function(RecoveryReply<T> reply) resolve,
  });
}

/// En recovery_outcome.dart: el `_outcome` de hoy.
RecoveryOutcome recoveryOutcomeOf<T>(RecoveryReply<T> reply, void Function(T value) onOk);
```

- [ ] **Step 1:** cambiar en el test del notifier `RecoveryFlow.xxxMessage` →
  `RecoveryIdentifyStep.xxxMessage`. Correr → FAIL de compilación.
- [ ] **Step 2:** extraer `run` y `recoveryOutcomeOf` desde `RecoveryFlow.identify` y `_outcome`,
  sin cambiar el comportamiento. `RecoveryFlow.identify` queda como una llamada a `run`.
- [ ] **Step 3:** `fvm flutter test test/features/recovery/ test/core/router/recovery_routes_test.dart` → All tests passed.
- [ ] **Step 4: Commit** `refactor(recovery): share the identify step between flows`.

### Task 7: `PasswordRecoveryFlow`

**Files:**
- Create: `lib/features/recovery/presentation/password_recovery_flow_state.dart` (a mano, por la
  lista)
- Create: `lib/features/recovery/presentation/password_recovery_flow_notifier.dart`
- Test: `test/features/recovery/presentation/password_recovery_flow_notifier_test.dart`

**Interfaces:**
- Consumes: `PasswordRecoveryRepository`, `passwordRecoveryRepositoryProvider` (Task 3);
  `RecoveryIdentifyStep.run`, `recoveryOutcomeOf` (Task 6).
- Produces:

```dart
class PasswordRecoveryFlowState {
  const PasswordRecoveryFlowState({this.token, this.maskedEmail, this.maskedPhone,
    this.delivery, this.questions = const [], this.resetToken});
  final String? token, maskedEmail, maskedPhone, resetToken;
  final CodeDelivery? delivery;
  final List<SecurityQuestion> questions;
  PasswordRecoveryFlowState copyWith({...});  // == y hashCode con listEquals
}

@Riverpod(keepAlive: true, retry: _noAutoRetry)
class PasswordRecoveryFlow extends _$PasswordRecoveryFlow {   // passwordRecoveryFlowProvider
  static const noResendsLeftMessage =
      'Ya pediste todos los códigos de esta recuperación. Usa el último que te llegó.';
  void start();
  void reset();
  Future<RecoveryOutcome> identify({required RecoveryDocumentType type, required String number, required String captchaCode});
  Future<RecoveryOutcome> sendCode(RecoveryChannel channel);   // desde la pantalla de método
  Future<RecoveryOutcome> resendCode();                        // desde la del codigo
  Future<RecoveryOutcome> verifyCode(String code);
  Future<RecoveryOutcome> answer(Map<int, String> answers);
  Future<RecoveryOutcome> changePassword(String password);
}
```

- [ ] **Step 1: Tests** (repositorio mockeado, el mismo armado de captcha que
  `recovery_flow_notifier_test.dart`):
  - `a company RIF stays without calling`: `J123456789` → `RecoveryStay(RecoveryIdentifyStep.companyMessage)`;
    `verifyNever(() => repository.identify(...))`.
  - `identify keeps the token and both masks`, y el captcha se refrescó una vez.
  - `identify without any contact ends at the assisted channel`: `RecoveryRejected(noContact, m)` →
    `RecoveryStop(RecoveryEnd.assistedChannel, m)`.
  - `verifyCode uses the channel of the last send`: `sendCode(email)` y después `sendCode(sms)`;
    `verifyCode('123456')` llama con `channel: RecoveryChannel.sms`.
  - `resendCode without resends left stays without calling`: entrega con `resendsLeft: 0` →
    `RecoveryStay(noResendsLeftMessage, reason: RecoveryRejection.tooManyCodes)` y una sola llamada
    a `sendCode`.
  - `resendCode at the cap stays`: el servidor responde `tooManyCodes` → `RecoveryStay`, **no**
    `RecoveryStop`.
  - `sendCode at the cap ends`: el mismo rechazo desde `sendCode` →
    `RecoveryStop(RecoveryEnd.tooManyCodes, m)`. Es Review Focus 3.
  - `answer trims and keeps the reset token`: `{5: ' 01/01/1990 '}` llega como `{5: '01/01/1990'}`
    y queda `resetToken: 'r'`.
  - `changePassword uses the reset token`: llama con `resetToken: 'r'`.
  - `a diverged write ends at the assisted channel`: `credentialsDiverged` →
    `RecoveryStop(assistedChannel, m)`. Es Review Focus 5.
  - `reset forgets the reset token`: después de `reset()`, el estado es
    `const PasswordRecoveryFlowState()`.

- [ ] **Step 2:** `fvm flutter test test/features/recovery/presentation/password_recovery_flow_notifier_test.dart` → FAIL.
- [ ] **Step 3: Implementar.** Después: `make gen`.
- [ ] **Step 4:** el mismo comando → All tests passed.
- [ ] **Step 5: Commit** `feat(recovery): add the password recovery flow state`.

### Task 8: pantallas

**Files:**
- Modify: `lib/features/recovery/presentation/screens/recovery_channel_screen.dart`
- Modify: `lib/features/recovery/presentation/screens/recovery_new_password_screen.dart`
- Modify: `lib/features/recovery/presentation/widgets/recovery_choice_card.dart` (si hace falta para
  verse deshabilitada)
- Create: `lib/features/recovery/presentation/widgets/recovery_exit_dialog.dart`
- Test: `test/features/recovery/presentation/recovery_screens_test.dart`

**Interfaces:**
- Produces:
  - `RecoveryChannelScreen({..., ({String? email, String? phone})? destinations})`.
    - Con `null` se ve como hoy.
    - Con un registro, cada tarjeta muestra su destino, o si no hay:
      - `'No tienes un correo registrado.'` (correo);
      - `'No tienes un celular registrado.'` (SMS).
    - Una tarjeta sin destino no se puede tocar. Con un solo destino, viene elegida.
  - `RecoveryNewPasswordScreen({RecoveredAccount? account, bool strongRules = false, ...})`.
    - Sin cuenta no hay tarjeta.
    - Con `strongRules`, el botón sigue a `StrongPasswordRule.allSatisfiedBy` y la checklist es
      `.strong`.
  - `Future<bool> confirmRecoveryExit(BuildContext context)`: `AlertDialog`.
    - Título `'¿Salir de la recuperación?'`.
    - Contenido `'Tendrás que empezar de nuevo, con un captcha y un código nuevos.'`.
    - Botones `'Cancelar'` (`Key('recovery_exit_cancel')`, devuelve `false`) y `'Salir'`
      (`Key('recovery_exit_confirm')`, devuelve `true`).
    - Cerrar el diálogo de otra forma devuelve `false`.

- [ ] **Step 1: Tests.**
  - `channel with one destination disables the other`: `(email: 'val********@correo.com', phone: null)`.
    - Se ve el correo.
    - Tocar la tarjeta SMS no la elige.
    - "Enviar código" está habilitado sin tocar nada.
  - `channel sends once on a double tap with destinations`: dos taps seguidos → `onSubmit` llamado una
    vez. Es Review Focus 1.
  - `strong rules reject a portal password`: con `strongRules: true`, `'abc12345'` en los dos campos
    → "Aceptar" deshabilitado; `'Abc_1234'` → habilitado.
  - `new password without an account has no account card`.
  - `strong new password fits 320 px at 160 %`: sin excepciones de overflow (el mismo helper que ya
    usa el archivo).
  - `exit dialog returns the choice`: "Cancelar" → `false`, "Salir" → `true`.

- [ ] **Step 2:** `fvm flutter test test/features/recovery/presentation/recovery_screens_test.dart` → FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4:** el mismo comando → All tests passed.
- [ ] **Step 5: Commit** `feat(recovery): show the masked destinations and the strong password rules`.

### Task 9: las dos rutas y el login

**Files:**
- Modify: `lib/core/router/recovery_routes.dart`
- Modify: `lib/core/router/app_router.dart:150-158`
- Modify: `lib/features/recovery/presentation/recovery_flow_notifier.dart` y
  `recovery_flow_state.dart` (solo si `mode` queda sin uso)
- Test: `test/core/router/recovery_routes_test.dart`

**Interfaces:**
- Consumes: `passwordRecoveryFlowProvider` (Task 7); `confirmRecoveryExit` y los parámetros nuevos
  de las pantallas (Task 8).
- Produces: `RecoveryRoutes.build()` registra el recorrido de información como hoy, sin la variante
  "Elige tu cuenta", y el de contraseña en este orden:
  1. `root(password)`: identificar → `channel`;
  2. `channel(password)`: `destinations` del estado → `code`;
  3. `code(password)`: `verifyCode` → `questions`; `onResend` → `resendCode`;
  4. `questions(password)` → `password`;
  5. `password(password)`: `strongRules: true`, sin cuenta → `done`;
  6. `done(password)`;
  7. `endedPattern(password)`.

  En `questions` y `password` de contraseña:
  - `onBack` y un `PopScope(canPop: false)` llaman a `confirmRecoveryExit`;
  - con `true`, llaman a `_finishAtLogin` sin usuario.

  `done(password)`:
  - mensaje `'Tu contraseña se actualizó. Ya puedes iniciar sesión con tu nueva clave.'`;
  - vuelve al login sin usuario.

  `_finishAtLogin` y el reinicio de `_endScreen` limpian o arrancan el notifier del modo (`RecoveryFlow`
  para información, `PasswordRecoveryFlow` para contraseña). El enlace del login arranca
  `passwordRecoveryFlowProvider.notifier.start()`.

- [ ] **Step 1: Tests** (la app real con la pila de verdad; `passwordRecoveryRepositoryProvider`
  sobrescrito con `FakePasswordRecoveryRepository(delay: Duration.zero)`):
  - `password recovery ends at the login without a username`:
    1. `login_forgot_password`, `V12345678` y captcha;
    2. elegir correo, enviar y escribir `123456`;
    3. responder `01/01/1990` y `2010`;
    4. clave `'Abc_1235'` dos veces y "Aceptar";
    5. "Contraseña actualizada", "Volver al inicio de sesión";
    6. el login queda arriba con el campo de usuario vacío.
  - `the resend runs out and the last code still works`:
    1. enviar por correo;
    2. tres reenvíos, con `pump(const Duration(seconds: 61))` entre cada uno;
    3. el cuarto muestra `noResendsLeftMessage`;
    4. `123456` sigue llevando a las preguntas.
  - `an email-only taxpayer cannot pick SMS`: `V00000002` → la tarjeta SMS muestra "No tienes un
    celular registrado." y no se elige.
  - `expired answers restart with a new captcha`: `V00000001` → "Tu recuperación venció" → "Comenzar
    de nuevo" → la identificación de contraseña, con `_FakeCaptcha.refreshCount` aumentado.
  - `back on the questions asks before leaving`:
    1. la flecha abre el diálogo;
    2. "Cancelar" deja las preguntas con lo escrito;
    3. `tester.binding.handlePopRoute()` vuelve a abrir el diálogo;
    4. "Salir" deja el login arriba.

    Es Review Focus 2.
  - `back on the new password asks before leaving`: lo mismo en la clave nueva, con "Salir".
  - El test de hoy "Cambiar mi clave" desde información sigue pasando y vuelve con el usuario
    escrito. El test de contraseña con dos cuentas **se borra**: ese recorrido ya no existe.

- [ ] **Step 2:** `fvm flutter test test/core/router/recovery_routes_test.dart` → FAIL.
- [ ] **Step 3: Implementar.** `_flow(mode)` pasa a `_infoFlow()` y `_passwordFlow()`. Comparten
  `_follow`, `_endScreen`, `_finishAtLogin` y la construcción de la pantalla del código (con un
  `onSubmit`/`onResend` por flujo).
- [ ] **Step 4:** `fvm flutter analyze` → `No issues found!` y `make test` → All tests passed. Pegar
  la salida real.
- [ ] **Step 5: Commit** `feat(recovery): route forgot password through its own backend flow`.
  **Parar para revisión de la fase 2.**

## Fase 3 — Cierre

### Task 10: documentación

**Files:**
- Modify: `docs/features/recovery.md`
- Modify: `docs/backend-api.md`
- Modify: `docs/superpowers/specs/2026-10-22-access-recovery-design.md` (nota al comienzo)
- Modify: `README.md` (solo si cambia el título o el link de la feature)

- [ ] **Step 1: `recovery.md`.**
  - Estado: los dos flujos son reales.
  - Tabla de endpoints de cada flujo.
  - El orden nuevo de "Olvidé mi contraseña" y las dos políticas de clave.
  - Estados de `PasswordRecoveryFlow`.
  - Rutas: sale `accounts` de contraseña.
  - D10 (volver con confirmación).
  - La tabla del fake de la Task 3 y la clave repetida de cada fake.
  - Tests.
  - Sale «El paso 5 simulado».
- [ ] **Step 2: `backend-api.md`.** Sección «Recuperación de clave» con el contrato y los topes, y los
  avisos del spec §9. En «Recuperación de datos», `credentials` deja de figurar como pendiente.
- [ ] **Step 3: Nota en el spec anterior.** Al comienzo, que el paso 5 simulado y el recorrido de
  contraseña quedaron reemplazados por `2026-10-23-password-recovery-design.md`.
- [ ] **Step 4: Comprobar los textos visibles.**
  `grep -rnE "'[^']*(sesion|contrasena|conexion)" lib/features/recovery lib/core/router/recovery_routes.dart`
  → sin resultados.
- [ ] **Step 5: Commit** `docs(recovery): document the password recovery flow`.

### Task 11: recorrido en el simulador y prueba de `identify`

- [ ] **Step 1: Recorrido en el simulador.** Los dos enlaces con `USE_FAKE_AUTH`, con capturas de cada
  pantalla del flujo de contraseña, el canal deshabilitado y el diálogo de salida. Es el método de
  la memoria "Recorrer la app en el simulador": `flutter_test` en vivo + `xcrun simctl io booted
  screenshot`.
- [ ] **Step 2: Sonda manual de `identify` contra dev.**
  1. Bajar un captcha y leer la imagen.
  2. Verificarlo.
  3. Llamar a `POST /api/user/password-recovery/identify` con `documentType: "1"` y un documento que
     no exista.
  4. Esperado: 404 "Documento no encontrado.". Gasta un captcha y nada más.
- [ ] **Step 3: Recorrido real.** **Solo si Ezequiel lo autoriza en ese momento, y con su propia
  cédula:**
  1. una vez completo contra dev;
  2. él dicta el código que le llega;
  3. la clave nueva cumple las reglas fuertes;
  4. al final se comprueba el login con la clave nueva.
- [ ] **Step 4:** reportar con capturas y salida real. **Fin.**
