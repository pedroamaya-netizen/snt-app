# "Olvidé mi contraseña" y "Olvidé mi información" — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dos enlaces nuevos en el login. "Olvidé mi información" recorre contra dev los pasos 1 a 4
de `/api/user/recovery/*` y termina mostrando las cuentas. "Olvidé mi contraseña" tiene todas sus
pantallas, con el paso 5 simulado.

**Architecture:** Feature nueva `lib/features/recovery/` (data, domain y presentation). El
repositorio devuelve `RecoveryReply<T>`, un sealed propio que separa "el backend rechazó el paso
por un motivo conocido" de "falló". Un notifier `keepAlive` guarda el flujo. `core/router/recovery_routes.dart`
compone las pantallas propias con dos del onboarding que ya existen: `OtpVerificationScreen` y
`StepResultScreen`. Lo hace como Perfil, desde el router, que es el punto de composición.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit + dio, freezed 3.2.5,
go_router 17, mocktail.

**Spec:** `docs/superpowers/specs/2026-10-22-access-recovery-design.md` (commit `3fa815a`). Hay que
leerlo junto con este plan: las tablas de §4 (recorrido) y §6 (errores) son la referencia de
comportamiento.

## Global Constraints

- Siempre `fvm flutter` / `fvm dart`. Nada de paquetes nuevos. Nada de `pub upgrade`.
- `core-backend` es solo lectura.
- Código, nombres y commits en inglés. Comentarios en español y en ASCII, sin empezar una línea con
  "Todo". Los textos visibles llevan acentos y van en **tú**.
- Dartdoc en todo miembro público. Líneas de 80 columnas como máximo. `fvm flutter analyze` en 0
  issues.
- **freezed 3.2.5 no compila con campos `List`/`Set`**: esas clases se escriben a mano con
  `@immutable`.
- Todo provider con I/O lleva `@Riverpod(retry: _noAutoRetry)`.
- Los cinco endpoints son POST públicos: `@Extra({AuthInterceptor.skipAuthFlag: true,
  RetryInterceptor.noRetryFlag: true})`.
- Reglas de la clave del padrón: `^[a-z][a-z0-9]{7,9}$` **y** al menos un dígito
  (`PortalPasswordRule`).
- Empresas: con tipo RIF y letra `J`, `G` o `C` no se llama al backend.
- Prueba en vivo **solo de los pasos 1 y 2**. **Nunca se llama al paso 3 con un token real.**
- **El paso 5 no se conecta al servidor.** Se simula solo en el flavor `dev`. En staging y prod
  responde "Esta función todavía no está disponible."
- Host de dev para la recuperación: `https://d1swf0axwk3b0j.cloudfront.net` (el de
  `config/dev.json`). El host `d3jucipic6395b` responde 503 en el envío de códigos.
- Cada fase termina con `fvm flutter analyze` y `make test` en verde, con la salida real, y **se para
  para que Ezequiel revise** antes de seguir.

## Review Focus

Casos que la spec implica y que ningún test cubriría si no se agregan a propósito. Cada uno tiene su
test en la tarea indicada.

1. **Doble toque en "Buscar" o "Enviar código"**: dispararía dos captchas consumidos o dos SMS. El
   botón queda deshabilitado mientras espera y el repositorio se llama una sola vez (Tareas 10 y 11).
2. **Volver del código a "Cambiar método" y pedir por el otro canal**: la validación tiene que usar
   el `verificationId` del **último** envío, no el del primero (Tarea 8).
3. **Salir a mitad de un flujo y entrar por el otro botón**: no puede quedar el token ni las cuentas
   de antes. `start(mode)` limpia todo (Tarea 8).
4. **Falla de red en el paso 1 después de verificar el captcha**: el captcha se refresca igual. Si
   no, la pantalla queda con un desafío ya consumido y cada reintento falla con "captcha" (Tarea 8).
5. **Ocho preguntas a 320 px y tipografía al 160 %**: la pantalla scrollea, "Validar" se alcanza y
   las respuestas con espacios en los extremos se mandan recortadas (Tareas 8 y 10).

---

## Fase 1 — Datos

### Task 1: Tipos de dominio

**Files:**
- Create: `lib/features/recovery/domain/entities/recovery_mode.dart`
- Create: `lib/features/recovery/domain/entities/recovery_document.dart`
- Create: `lib/features/recovery/domain/entities/security_question.dart`
- Create: `lib/features/recovery/domain/entities/recovery_challenge.dart`
- Create: `lib/features/recovery/domain/entities/recovery_channel.dart`
- Create: `lib/features/recovery/domain/entities/otp_delivery.dart`
- Create: `lib/features/recovery/domain/entities/recovered_account.dart`
- Create: `lib/features/recovery/domain/recovery_reply.dart`
- Create: `lib/features/recovery/domain/recovery_repository.dart`
- Test: `test/features/recovery/domain/recovery_reply_test.dart`

**Interfaces:**
- Produces (Dart puro, sin Flutter):
  - `enum RecoveryMode { password, info }`
  - `enum RecoveryDocumentType { cedula('1'), rif('2'); final String code; }`
  - `RecoveryDocument({required RecoveryDocumentType type, required String number})`, con freezed.
  - `SecurityQuestion({required int id, required String text})`, con freezed.
  - `RecoveryChallenge({required String token, required List<SecurityQuestion> questions})`, a mano
    con `@immutable`.
  - `enum RecoveryChannel { email('EMAIL'), sms('SMS'); final String code; }`
  - `OtpDelivery({required String verificationId, required RecoveryChannel channel, required String
    destination, DateTime? expiresAt})`, con freezed.
  - `RecoveredAccount({required String username, required String fullName, required String email,
    required String role})`, con freezed.
  - `sealed class RecoveryReply<T>`, con tres variantes:
    - `RecoveryOk<T>(T value)`
    - `RecoveryRejected<T>(RecoveryRejection reason, String message)`
    - `RecoveryFailed<T>(Failure failure)`
  - `enum RecoveryRejection` con estos valores: `captcha`, `companyAccount`, `cannotStart`,
    `noQuestions`, `wrongAnswers`, `noContact`, `waitBeforeResend`, `tooManyCodes`, `otpUnavailable`,
    `deliveryFailed`, `deliveryUncertain`, `wrongCode`, `codeExpired`, `accountsUnavailable`,
    `sameAsCurrent`, `passwordResetUnavailable`, `sessionExpired`, `tooManyAttempts`.
    - Tiene un getter `RecoveryEnd? get end`.
  - `enum RecoveryEnd { expired, tooManyCodes, assistedChannel }`
  - `abstract interface class RecoveryRepository`:
    - `identify({required RecoveryDocument document, required String captchaToken})` →
      `Future<RecoveryReply<RecoveryChallenge>>`
    - `answer({required String token, required Map<int, String> answers})` →
      `Future<RecoveryReply<void>>`
    - `requestCode({required String token, required RecoveryChannel channel})` →
      `Future<RecoveryReply<OtpDelivery>>`
    - `verifyCode({required String token, required String verificationId, required String code})` →
      `Future<RecoveryReply<List<RecoveredAccount>>>`
    - `resetPassword({required String token, required String username, required String password})`
      → `Future<RecoveryReply<void>>`

`RecoveryReply` es un sealed propio y no `Result<T>` porque `Failure` es `sealed` en `core` y no
admite variantes de otra librería. Además, los rechazos conocidos no son fallos: la pantalla los
trata distinto (§6 de la spec). El header del archivo lo explica.

- [ ] **Step 1: Write the failing test** — `RecoveryRejection.end`:
  - `sessionExpired` y `tooManyAttempts` → `RecoveryEnd.expired`
  - `tooManyCodes` → `RecoveryEnd.tooManyCodes`
  - `otpUnavailable` y `accountsUnavailable` → `RecoveryEnd.assistedChannel`
  - todos los demás → `null`. El test recorre `RecoveryRejection.values` y compara contra un mapa
    esperado, así que agregar un valor sin decidir su `end` lo rompe.
- [ ] **Step 2: Run test to verify it fails**
  Run: `fvm flutter test test/features/recovery/domain/recovery_reply_test.dart`
  Expected: FAIL (no existe `recovery_reply.dart`).
- [ ] **Step 3: Implement the types listed in Interfaces**, then `make gen` for the freezed ones.
- [ ] **Step 4: Run test to verify it passes** — mismo comando, PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the recovery domain types`

### Task 2: DTOs y `RecoveryApi`

**Files:**
- Create: `lib/features/recovery/data/dtos/recovery_dtos.dart`
- Create: `lib/features/recovery/data/recovery_api.dart`
- Test: `test/features/recovery/data/recovery_dtos_test.dart`

**Interfaces:**
- Consumes: entities de Task 1.
- Produces:
  - Con freezed + json (sin listas):
    - `IdentifyRequestDto{captchaToken, documentType, documentNumber}`
    - `SecurityQuestionDto{int idQuestion, String questionText}`
    - `AnswerDto{int idQuestion, String answer}`
    - `RecoveryTokenDto{recoveryToken}`
    - `OtpRequestDto{recoveryToken, channel}`
    - `OtpRequestedDto{verificationId, channel, maskedDestination, String? expiresAt, int? attemptsLeft}`
    - `OtpValidateRequestDto{recoveryToken, verificationId, code}`
    - `RecoveredUserDto{username, fullName, email, role}`
  - A mano con `@immutable` y `fromJson`/`toJson`:
    - `IdentifyResponseDto{String recoveryToken, List<SecurityQuestionDto> questions}`
    - `AnswersRequestDto{String recoveryToken, List<AnswerDto> answers}`
  - `OtpRequestedDto.verificationId` acepta número o texto (`@JsonKey(fromJson: _asString)`): la doc
    dice que es un número y que se trate como opaco.
  - Extensiones de mapeo: `IdentifyResponseDto.toEntity() → RecoveryChallenge`,
    `OtpRequestedDto.toEntity() → OtpDelivery`, `RecoveredUserDto.toEntity() → RecoveredAccount`.
    `expiresAt` inválido o ausente da `null`; `channel` desconocido da `RecoveryChannel.sms`.
  - `@RestApi() abstract class RecoveryApi` con cuatro métodos, todos con el `@Extra` de las Global
    Constraints:
    - `identify(IdentifyRequestDto)` → `Future<IdentifyResponseDto>`, en `POST /api/user/recovery/identify`
    - `answers(AnswersRequestDto)` → `Future<RecoveryTokenDto>`, en `/api/user/recovery/answers`
    - `requestOtp(OtpRequestDto)` → `Future<OtpRequestedDto>`, en `/api/user/recovery/otp`
    - `validateOtp(OtpValidateRequestDto)` → `Future<List<RecoveredUserDto>>`, en
      `/api/user/recovery/otp/validate`

  **No hay método para `credentials`** (spec §7).

- [ ] **Step 1: Write the failing tests** en `recovery_dtos_test.dart`:
  - `identify response maps questionText`: el JSON
    `{"recoveryToken":"t1","questions":[{"idQuestion":1,"questionText":"Ingrese su fecha de Nacimiento (dd/mm/aaaa)"}]}`
    da `RecoveryChallenge(token: 't1')` con una pregunta `id 1` y ese texto.
  - `otp requested accepts a numeric verificationId and parses expiresAt`: con `"verificationId": 7`
    y `"expiresAt": "2026-10-08T13:47:10Z"` da `'7'` y `DateTime.utc(2026, 10, 8, 13, 47, 10)`.
  - `otp requested keeps the full destination`: `"maskedDestination": "+584141234567"` da
    `destination == '+584141234567'`.
  - `recovered user maps all fields`.
  - `answers request serializes in order`: `toJson()` da
    `{"recoveryToken":"t1","answers":[{"idQuestion":2,"answer":"2010"},{"idQuestion":1,"answer":"01/01/1990"}]}`.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/data/recovery_dtos_test.dart` → FAIL.
- [ ] **Step 3: Implement** los DTOs y la API, y después `make gen`.
- [ ] **Step 4: Run** el mismo comando → PASS. Correr también `make test`: un `.g.dart` de retrofit
  roto solo falla al compilar los tests.
- [ ] **Step 5: Commit** — `feat(recovery): add the recovery API and DTOs`

### Task 3: Reconocer rechazos y `ApiRecoveryRepository`

**Files:**
- Create: `lib/features/recovery/data/recovery_rejections.dart`
- Create: `lib/features/recovery/data/api_recovery_repository.dart`
- Test: `test/features/recovery/data/recovery_rejections_test.dart`
- Test: `test/features/recovery/data/api_recovery_repository_test.dart`

**Interfaces:**
- Consumes: `RecoveryApi` y DTOs (Task 2), `RecoveryReply` y `RecoveryRejection` (Task 1),
  `failureFrom` (`core/network/error_interceptor.dart`).
- Produces:
  - `RecoveryRejection? recognizeRejection({required int? status, required String? message})`, una
    función pura. Compara sobre el mensaje en minúsculas y **sin acentos**.
  - `class ApiRecoveryRepository implements RecoveryRepository`, con constructor
    `ApiRecoveryRepository(RecoveryApi api, {required bool passwordResetSimulated})`.
  - Constantes públicas:
    - `ApiRecoveryRepository.deliveryUncertainMessage` = `'Puede que el código haya llegado. Si no, pide otro.'`
    - `ApiRecoveryRepository.passwordResetUnavailableMessage` = `'Esta función todavía no está disponible.'`
    - `ApiRecoveryRepository.sameAsCurrentMessage` = `'La clave nueva no puede ser igual a la actual.'`
    - `ApiRecoveryRepository.demoRepeatedPassword` = `'abc12345'`
    - `ApiRecoveryRepository.simulatedDelay` = `Duration(milliseconds: 600)`

Tabla de `recognizeRejection`: el texto es una subcadena que se busca después de normalizar.

| status | contiene | → |
|---|---|---|
| 400 | `no es valida o ya vencio` | `sessionExpired` |
| 429 | `demasiados intentos` | `tooManyAttempts` |
| 400 | `captcha` o `token invalido` | `captcha` |
| 400 | `no se pudo iniciar la recuperacion` | `cannotStart` |
| 400 | `no hay preguntas de seguridad` | `noQuestions` |
| 400 | `la respuesta es incorrecta` | `wrongAnswers` |
| 400 | `no hay un medio de contacto` | `noContact` |
| 429 | `espere un momento` | `waitBeforeResend` |
| 429 | `demasiados codigos` | `tooManyCodes` |
| 503 | `no esta disponible` | `otpUnavailable` |
| 503 | `error entregando` o `rechazo la entrega` | `deliveryFailed` |
| 400 | `el codigo es incorrecto` | `wrongCode` |
| 400 | `el codigo vencio`, `ya no esta activa` o `la verificacion no existe` | `codeExpired` |
| 400 | `igual a la actual` | `sameAsCurrent` |
| otro | — | `null` |

El orden importa: `sessionExpired` se busca antes que `captcha` porque el texto de sesión no contiene
"captcha", pero un 400 de identify sí puede traer el token.

Comportamiento del repositorio:

- Cada llamada atrapa `DioException`. Saca `status` y `message` del **cuerpo crudo**
  (`exception.response?.data['message']`), también en los 5xx, porque `mapDioException` los
  descarta.
  - Si `recognizeRejection` reconoce el caso → `RecoveryRejected(reason, message del servidor)`.
  - Si no → `RecoveryFailed(failureFrom(exception))`.
  - Cualquier otro `Object` → `RecoveryFailed(UnknownFailure(...))`, como `_contractFailure` en
    auth.
- `requestCode` con `DioExceptionType.connectionTimeout`, `sendTimeout` o `receiveTimeout` →
  `RecoveryRejected(deliveryUncertain, deliveryUncertainMessage)`.
- `verifyCode` con status 403 → `RecoveryRejected(accountsUnavailable, message del servidor o
  failure.message)`.
- `answer` manda las respuestas en el orden del mapa y tal cual llegan: el recorte lo hace el
  notifier (Task 8).
- `identify` manda `document.number` tal cual: la normalización la hace el notifier (Task 6).
- `resetPassword` no llama a la API:
  - con `passwordResetSimulated == false` → `RecoveryRejected(passwordResetUnavailable,
    passwordResetUnavailableMessage)`;
  - si no, espera `simulatedDelay`;
  - con `password == demoRepeatedPassword` → `RecoveryRejected(sameAsCurrent, sameAsCurrentMessage)`;
  - si no → `RecoveryOk(null)`.

  Lleva un `TODO(recovery):` con el contrato de §5 de la spec.

- [ ] **Step 1: Write the failing tests**:
  - En `recovery_rejections_test.dart`, una fila por línea de la tabla, con el texto **real** del
    backend, con acentos:
    - `(400, 'La recuperación no es válida o ya venció. Comience de nuevo.')` → `sessionExpired`
    - `(503, 'El envío de códigos no está disponible por ahora. Diríjase al canal asistido.')` →
      `otpUnavailable`
    - `(503, 'El proveedor rechazó la entrega del código')` → `deliveryFailed`
    - `(400, 'La verificación ya no está activa. Solicite un código nuevo.')` → `codeExpired`
    - `(400, 'algo nuevo')` → `null`
  - En `api_recovery_repository_test.dart`, con un `MockRecoveryApi` (mocktail) que lanza
    `DioException`s armadas con `Response(data: {...}, statusCode: ...)`:
    - `a 503 keeps the server message`: `requestCode` → `RecoveryRejected(otpUnavailable)` con el
      mensaje exacto del servidor.
    - `a timeout while sending is uncertain, not failed`: `receiveTimeout` en `requestCode` →
      `RecoveryRejected(deliveryUncertain, deliveryUncertainMessage)`.
    - `a 403 on verify ends at the assisted channel`.
    - `an unknown 400 is a failure, not a rejection`: `RecoveryFailed` con `ValidationFailure`.
    - `answers keep their order`: captura el `AnswersRequestDto` enviado.
    - `reset is simulated in dev`: con `passwordResetSimulated: true` y `fakeAsync`, `abc12345` →
      `sameAsCurrent`, `xyz12345` → `RecoveryOk`. `verifyNever` sobre la API.
    - `reset is unavailable outside dev`: con `passwordResetSimulated: false` →
      `passwordResetUnavailable`.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/data/` → FAIL.
- [ ] **Step 3: Implement** `recognizeRejection` y `ApiRecoveryRepository`.
- [ ] **Step 4: Run** el mismo comando → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): recognize the backend rejections of each step`

### Task 4: Fake y providers

**Files:**
- Create: `lib/features/recovery/data/fake_recovery_repository.dart`
- Create: `lib/features/recovery/presentation/recovery_providers.dart`
- Test: `test/features/recovery/data/fake_recovery_repository_test.dart`

**Interfaces:**
- Consumes: `RecoveryRepository` (Task 1), `ApiRecoveryRepository` (Task 3), `dioProvider`
  (`core/providers.dart`), `AppConfig.useFakeAuth` y `AppConfig.isDev`.
- Produces:
  - `class FakeRecoveryRepository implements RecoveryRepository`, con estas constantes públicas:
    - `demoDocument = 'V12345678'`: tres preguntas.
      - id 1 `'Ingrese su fecha de Nacimiento (dd/mm/aaaa)'` → `'01/01/1990'`
      - id 2 `'Ingrese el ano de inscripcion de su RIF (aaaa)'` → `'2010'`
      - id 3 `'Ingrese la Zona Postal registrada en su Domicilio Fiscal'` → `'1010'`
    - `expiredDocument = 'V00000001'`: `answer` responde `sessionExpired`.
    - `noSmsDocument = 'V00000002'`: `requestCode(sms)` responde `noContact`.
    - `demoCode = '123456'`
    - `demoAccounts`: dos cuentas de persona natural, `vgonzalez12345678` y `vgonzalez.gestor`. Las
      dos con `fullName 'VALERIA GONZALEZ'` y correos distintos.
    - Destinos de demo: `'valeria.gonzalez@correo.com'` y `'+584141234567'`.
  - Comportamiento del fake:
    - Cualquier otro documento → `cannotStart` con el texto del backend.
    - Las respuestas se comparan con `trim()`. Si fallan → `wrongAnswers`.
    - Un código distinto de `demoCode` → `wrongCode`.
    - `resetPassword` se comporta como la simulación de Task 3 (`abc12345` → `sameAsCurrent`).
    - Cada llamada espera 400 ms.
  - Providers:
    - `@Riverpod(keepAlive: true) RecoveryApi recoveryApi(Ref ref)`
    - `@Riverpod(keepAlive: true) RecoveryRepository recoveryRepository(Ref ref)`: el fake si
      `AppConfig.useFakeAuth`; si no,
      `ApiRecoveryRepository(api, passwordResetSimulated: AppConfig.isDev)`.

- [ ] **Step 1: Write the failing tests** `fake recovery reaches the accounts with the demo data` (los
  cuatro pasos de punta a punta), `the expired document ends the session` y `sms has no contact for
  the no-sms document`.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/data/fake_recovery_repository_test.dart` → FAIL.
- [ ] **Step 3: Implement**, y después `make gen`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the demo recovery repository`

### Task 5: Prueba en vivo (pasos 1 y 2) y lo que confirma

**Files:**
- Create: `test/live/recovery_api_live_test.dart`
- Modify: `docs/backend-api.md` (sección nueva "Recuperación de datos (`/api/user/recovery/*`)")

**Interfaces:**
- Consumes: `RecoveryApi` (Task 2), `CaptchaApi` y `buildBareDio`.

- [ ] **Step 1: Write the live test** (`@Tags(['live'])`, `baseUrl` =
  `https://d1swf0axwk3b0j.cloudfront.net`, cliente con `buildBareDio`):
  - `the code step is enabled`: `requestOtp` con `recoveryToken: 'sonda-inexistente'` lanza
    `DioException` con status 400 y `recognizeRejection` → `sessionExpired`. Un 503 querría decir que
    el envío de códigos está apagado.
  - `identify rejects an unverified captcha`: con un token de captcha sin verificar, status 400 y
    `recognizeRejection` → `captcha`.
- [ ] **Step 2: Run** `fvm flutter test --tags live test/live/recovery_api_live_test.dart` → PASS.
  Pegar la salida.
- [ ] **Step 3: Sondeo manual, una sola vez** (scripts en el scratchpad, no en el repo):
  1. `GET /api/captcha/token`.
  2. Bajar `GET /api/captcha?token=` a un PNG y **leerlo** con la herramienta Read.
  3. `POST /api/captcha` con el código leído → `true`.
  4. `POST /api/user/recovery/identify` con `documentType: "1"` y la cédula de Ezequiel en formato
     `V########` (pedírsela si no está en la conversación). Si falla con `cannotStart`, repetir 1 a 4
     con el número sin letra.
  5. `POST /api/user/recovery/answers` con todas las respuestas `"x"`.

  Esperado: el paso 4 da 200 con `questionText`, y el 5 da 400 "La respuesta es incorrecta.". Eso
  confirma el formato del documento, el nombre del campo y que la sesión sobrevive entre pasos. Si
  el 5 da "no es válida o ya venció", la sesión se perdió entre instancias: avisar a Ezequiel antes
  de seguir.

  **No pasar al paso 3.** Copiar los textos reales de las preguntas.
- [ ] **Step 4: Ajustar si hizo falta**:
  - Si el formato de la cédula es sin letra, se anota para Task 6.
  - Si los textos reales difieren de los de la spec, se anotan para la tabla de Task 6.
- [ ] **Step 5: Documentar** en `docs/backend-api.md` la sección de recuperación:
  - estado en dev en los dos hosts (d1swf0 con OTP encendido, d3juc con 503);
  - formato confirmado del documento;
  - los avisos 1 a 9 de §9 de la spec, cada uno en su línea.
- [ ] **Step 6: Commit** — `test(recovery): probe the recovery steps 1 and 2 against dev`

**FIN DE FASE 1.** Correr `fvm flutter analyze` y `make test`, pegar la salida real y **parar para la
revisión de Ezequiel**.

---

## Fase 2 — Estado

### Task 6: Reglas de dominio

**Files:**
- Create: `lib/features/recovery/domain/recovery_rules.dart`
- Create: `lib/features/recovery/domain/entities/answer_format.dart`
- Test: `test/features/recovery/domain/recovery_rules_test.dart`

**Interfaces:**
- Produces:
  - `String normalizeDocument(String input)`: mayúsculas, sin espacios, `-` ni `.`.
  - `bool isValidDocument(RecoveryDocument document)`:
    - C.I.: `^[VE]\d{6,8}$`
    - RIF: `^[VEJGPC]\d{9}$`
    - Siempre sobre el número normalizado. Si Task 5 confirmó que la C.I. va sin letra, la regla y
      `normalizeDocument` se ajustan a lo confirmado.
  - `bool isCompanyDocument(RecoveryDocument document)`: tipo RIF y letra `J`, `G` o `C`.
  - `enum AnswerFormat { date, year, count, text }` con `static AnswerFormat of(String questionText)`:
    - contiene `(dd/mm/aaaa)` → `date`
    - contiene `(aaaa)` → `year`
    - empieza con `Cuantas`/`Cuántas` o contiene `Cargas Familiares` → `count`
    - lo demás → `text`
  - `String displayQuestionText(String raw)`: tabla por texto exacto, después de `trim`. Si no está
    en la tabla, devuelve `raw`. Los pares (o los reales confirmados en Task 5):

| raw | se muestra |
|---|---|
| `Ingrese el Numero de Certificado de su RIF` | `Ingrese el número de certificado de su RIF` |
| `Ingrese su fecha de Nacimiento (dd/mm/aaaa)` | `Ingrese su fecha de nacimiento (dd/mm/aaaa)` |
| `Ingrese el ano de inscripcion de su RIF (aaaa)` | `Ingrese el año de inscripción de su RIF (aaaa)` |
| `Ingrese el Numero de Cargas Familiares registradas en el RIF` | `Ingrese el número de cargas familiares registradas en el RIF` |
| `Ingrese la fecha de inscripcion en el RIF (dd/mm/aaaa)` | `Ingrese la fecha de inscripción en el RIF (dd/mm/aaaa)` |
| `Ingrese la Zona Postal registrada en su Domicilio Fiscal` | `Ingrese la zona postal registrada en su domicilio fiscal` |
| `Cuantas porciones de pago registro en su ultima Declaracion de ISLR?` | `¿Cuántas porciones de pago registró en su última declaración de ISLR?` |

  - `String displayDestination(String raw)`: si es `+58` seguido de 10 dígitos →
    `'+58 414-123-4567'`; si no, `raw`.

- [ ] **Step 1: Write the failing tests**:
  - `normalizeDocument(' v-12.345.678 ') == 'V12345678'`.
  - `isValidDocument`:
    - C.I. `V12345678` → `true`
    - C.I. `J12345678` → `false`
    - RIF `J123456789` → `true`
    - RIF `J12345678` → `false`
  - `isCompanyDocument`:
    - RIF `J…`, `G…` y `C…` → `true`
    - RIF `V…`, `E…` y `P…` → `false`
    - C.I. `V…` → `false`
  - `AnswerFormat.of`, uno por formato, con los textos de la tabla.
  - `displayQuestionText` corrige los siete textos y deja igual uno desconocido.
  - `displayDestination('+584141234567') == '+58 414-123-4567'`; un correo queda igual.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/domain/recovery_rules_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the document, question and destination rules`

### Task 7: Subir las reglas de clave del portal a `core`

**Files:**
- Move: `lib/features/onboarding/presentation/widgets/portal_password_rules.dart` →
  `lib/core/widgets/portal_password_rules.dart`
- Move: `lib/features/onboarding/presentation/widgets/password_rules_checklist.dart` →
  `lib/core/widgets/password_rules_checklist.dart`
- Modify: `lib/features/onboarding/presentation/screens/create_credentials_screen.dart` (imports)
- Modify: `test/features/onboarding/presentation/new_account_screens_test.dart` (imports)
- Test: `test/core/widgets/portal_password_rules_test.dart` (nuevo)

**Interfaces:**
- Produces: `PortalPasswordRule` y `PasswordRulesChecklist.portal(password:)` desde `core/widgets`,
  sin cambiar su API.

- [ ] **Step 1: Write the failing test** `portal rules follow the registry policy`:
  - `abc12345` cumple `allSatisfiedBy`.
  - No cumplen: `Abc12345`, `abc1234`, `1abc2345`, `clave_123` y `abcdefgh` (sin dígito).
- [ ] **Step 2: Run** `fvm flutter test test/core/widgets/portal_password_rules_test.dart` → FAIL (import).
- [ ] **Step 3: `git mv` los dos archivos** y corregir los imports. Ninguno tiene `part`, así que no
  hay generados que mover.
- [ ] **Step 4: Run** el test nuevo y `fvm flutter test test/features/onboarding` → PASS.
- [ ] **Step 5: Commit** — `refactor(core): share the portal password rules`

### Task 8: Notifier del flujo

**Files:**
- Create: `lib/features/recovery/presentation/recovery_flow_state.dart`
- Create: `lib/features/recovery/presentation/recovery_outcome.dart`
- Create: `lib/features/recovery/presentation/recovery_flow_notifier.dart`
- Test: `test/features/recovery/presentation/recovery_flow_notifier_test.dart`

**Interfaces:**
- Consumes:
  - `recoveryRepositoryProvider` (Task 4) y las reglas de Task 6.
  - `captchaProvider` y `captchaRepositoryProvider` de `core/captcha`.
  - `RecoveryReply` y `RecoveryRejection` (Task 1).
- Produces:
  - `RecoveryFlowState`, a mano con `@immutable` y `copyWith`. Campos:
    - `RecoveryMode? mode`, `String? token`
    - `List<SecurityQuestion> questions` (vacía por defecto)
    - `OtpDelivery? delivery`
    - `List<RecoveredAccount> accounts` (vacía por defecto)
    - `String? selectedUsername`
    - getter `RecoveredAccount? get selectedAccount`
  - `sealed class RecoveryOutcome`, con tres variantes:
    - `RecoveryProceed()`
    - `RecoveryStay(String message, {RecoveryRejection? reason})`
    - `RecoveryStop(RecoveryEnd end, String message)`
  - `@Riverpod(keepAlive: true, retry: _noAutoRetry) class RecoveryFlow extends _$RecoveryFlow` →
    `recoveryFlowProvider`, con estos métodos:
    - `RecoveryFlowState build()` → estado vacío.
    - `void start(RecoveryMode mode)`: reemplaza el estado entero por uno nuevo con `mode`.
    - `identify({required RecoveryDocumentType type, required String number, required String
      captchaCode})` → `Future<RecoveryOutcome>`.
    - `answer(Map<int, String> answers)` → `Future<RecoveryOutcome>`.
    - `requestCode(RecoveryChannel channel)` → `Future<RecoveryOutcome>`.
    - `verifyCode(String code)` → `Future<RecoveryOutcome>`.
    - `void selectAccount(String username)`.
    - `resetPassword(String password)` → `Future<RecoveryOutcome>`.
    - `void reset()`: igual que `build()`, para borrar las cuentas al salir.
  - Constantes:
    - `RecoveryFlow.companyMessage` = `'Las empresas recuperan su acceso por el canal asistido del SENIAT.'`
    - `RecoveryFlow.wrongCaptchaMessage` = `'El código de verificación no coincide. Intenta de nuevo.'`
    - `RecoveryFlow.missingCaptchaMessage` = `'No pudimos cargar el código de verificación. Refréscalo e intenta de nuevo.'`
    - `RecoveryFlow.invalidDocumentMessage` = `'Revisa el documento: por ejemplo V-12345678 o J-123456789.'`

Reglas del notifier:

- **Conversión de respuestas:**
  - `RecoveryOk` → `RecoveryProceed`
  - `RecoveryRejected(r, m)` → `RecoveryStop(r.end!, m)` si `r.end != null`; si no,
    `RecoveryStay(m, reason: r)`
  - `RecoveryFailed(f)` → `RecoveryStay(f.message)`
- **`identify`**, en este orden:
  1. Normaliza el documento. Si no es válido → `RecoveryStay(invalidDocumentMessage)`, sin llamar a
     nada.
  2. `isCompanyDocument` → `RecoveryStay(companyMessage, reason: companyAccount)`, **sin tocar el
     captcha**.
  3. Captcha, con el patrón de `AuthNotifier.login`:
     - sin desafío cargado → `RecoveryStay(missingCaptchaMessage)`;
     - verificación `false` → `RecoveryStay(wrongCaptchaMessage, reason: captcha)`, **sin refrescar**;
     - verificación con error → refrescar y `RecoveryStay(f.message)`.
  4. `repository.identify` y después **`refresh()` del captcha siempre**, salga como salga.
  5. Si salió bien, guarda `token` y `questions`.
- **`answer`** recorta cada respuesta antes de enviarla.
- **`requestCode`** guarda la `delivery` nueva y reemplaza la anterior.
- **`verifyCode`** usa `state.delivery!.verificationId`. Si salió bien:
  - guarda `accounts`;
  - con una sola cuenta, la deja elegida en los dos modos.
- **`resetPassword`** usa `state.selectedUsername!`.

- [ ] **Step 1: Write the failing tests** (mocktail sobre `RecoveryRepository` y
  `CaptchaRepository`, `ProviderContainer` con overrides, y `captchaProvider` sembrado con un
  desafío como en `auth_notifier_test.dart`):
  - `company RIF stays without calling captcha or backend`: con `J123456789` →
    `RecoveryStay(reason: companyAccount)`; `verifyNever` sobre los dos repositorios.
  - `invalid document stays without calling anything`.
  - `wrong captcha keeps the challenge`: `verifyCaptcha` → `Success(false)` da `RecoveryStay(reason:
    captcha)`, y `requestCaptcha` no se llamó otra vez.
  - `captcha is refreshed even when identify fails on the network`: `identify` →
    `RecoveryFailed(NetworkFailure())`; `requestCaptcha` se llamó una vez más (**Review Focus 4**).
  - `identify stores token and questions`.
  - `answers are trimmed`: `{1: ' 01/01/1990 '}` se envía como `{1: '01/01/1990'}` (**Review Focus 5**).
  - `session expired stops at expired`: `answer` → `RecoveryRejected(sessionExpired, m)` da
    `RecoveryStop(RecoveryEnd.expired, m)`.
  - `verify uses the latest delivery`: `requestCode(email)` → id `'7'`; `requestCode(sms)` → id `'8'`;
    `verifyCode('123456')` llama a `verifyCode(verificationId: '8')` (**Review Focus 2**).
  - `a single account is selected`, y con dos cuentas `selectedUsername` queda en `null`.
  - `start clears the previous flow`: después de llegar a las cuentas, `start(RecoveryMode.password)`
    deja `token`, `accounts` y `delivery` en `null` o vacíos (**Review Focus 3**).
  - `reset password sends the selected username`.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/presentation/recovery_flow_notifier_test.dart` → FAIL.
- [ ] **Step 3: Implement**, y después `make gen`.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the recovery flow notifier`

**FIN DE FASE 2.** Correr `fvm flutter analyze` y `make test`, pegar la salida real y **parar para la
revisión de Ezequiel**.

---

## Fase 3 — "Olvidé mi información"

### Task 9: Textos configurables en `OtpVerificationScreen`

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
  (`OtpVerificationScreen`)
- Test: `test/features/onboarding/presentation/contact_screens_test.dart`

**Interfaces:**
- Produces: dos parámetros opcionales nuevos en `OtpVerificationScreen`:
  - `String? title`: si viene, reemplaza `channel.title` en el encabezado.
  - `String? changeLabel`: si viene, reemplaza `channel.changeLabel`.

  Sin ellos la pantalla queda igual que hoy.

- [ ] **Step 1: Write the failing test** `title and change label can be overridden`: con
  `title: 'Verifica tu código'` y `changeLabel: 'Cambiar método'` se ven los dos textos, y no se ven
  "Confirma tu correo electrónico" ni "Cambiar correo".
- [ ] **Step 2: Run** `fvm flutter test test/features/onboarding/presentation/contact_screens_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS, con los tests que ya existían intactos.
- [ ] **Step 5: Commit** — `feat(onboarding): let the code screen take its title and change label`

### Task 10: Pantallas de información

**Files:**
- Create: `lib/features/recovery/presentation/widgets/recovery_scaffold.dart`
- Create: `lib/features/recovery/presentation/screens/recovery_identify_screen.dart`
- Create: `lib/features/recovery/presentation/screens/recovery_questions_screen.dart`
- Create: `lib/features/recovery/presentation/screens/recovery_channel_screen.dart`
- Create: `lib/features/recovery/presentation/screens/recovery_accounts_screen.dart`
- Test: `test/features/recovery/presentation/recovery_screens_test.dart`

**Interfaces:**
- Consumes:
  - entities y reglas (Tasks 1 y 6);
  - `CaptchaField`, `AppTextField`, `CatalogSelectField` (con dos `CatalogOption`: `'1'`/"C.I." y
    `'2'`/"RIF"), `OptionCard`, `AppErrorBanner`, `AppButton`, `BottomActionBar` y `GradientHeader`.
- Produces (las pantallas reciben callbacks y no navegan):
  - `RecoveryScaffold({required String title, String? subtitle, VoidCallback? onBack, required
    List<Widget> children, Widget? bottomBar})`:
    - encabezado con degradado, flecha y título, como `OnboardingHeader`;
    - **el encabezado va dentro del scroll** (trampa de `CLAUDE.md`);
    - teclado manejado igual que `OnboardingScaffold`.
  - `RecoveryIdentifyScreen({required String title, required Future<String?> Function(
    RecoveryDocumentType type, String number, String captchaCode) onSubmit, VoidCallback? onBack})`:
    - devuelve `null` si avanzó, o el mensaje para el `AppErrorBanner`;
    - limpia el campo del captcha después de cada envío;
    - "Buscar" deshabilitado mientras espera o con un campo vacío;
    - keys: `recovery_document_type`, `recovery_document_number`, `recovery_search_button`.
  - `RecoveryQuestionsScreen({required List<SecurityQuestion> questions, required Future<String?>
    Function(Map<int, String> answers) onSubmit, VoidCallback? onBack})`:
    - todas las preguntas en una pantalla, con `displayQuestionText`;
    - teclado y formato según `AnswerFormat`:
      - `date` pone las barras solo y abre el teclado numérico, con un máximo de 10 caracteres;
      - `year` acepta 4 dígitos;
      - `count` abre el teclado numérico;
    - "Validar" solo con todas respondidas;
    - **conserva lo escrito** si vuelve un error;
    - keys: `recovery_answer_<id>` y `recovery_answers_submit`.
  - `RecoveryChannelScreen({required Future<String?> Function(RecoveryChannel channel) onSubmit,
    VoidCallback? onBack})`:
    - dos `OptionCard` ("Correo electrónico" y "Mensaje de texto (SMS)") sin destino;
    - "Enviar código" deshabilitado sin selección o mientras espera;
    - keys: `recovery_channel_email`, `recovery_channel_sms`, `recovery_send_code`.
  - `RecoveryAccountsScreen({required String title, required List<RecoveredAccount> accounts,
    required String primaryLabel, required ValueChanged<RecoveredAccount> onPrimary, String?
    secondaryLabel, ValueChanged<RecoveredAccount>? onSecondary, VoidCallback? onBack})`:
    - tarjetas con usuario (destacado), nombre, correo y rol;
    - con una sola cuenta queda elegida;
    - con varias, los botones se habilitan al elegir una;
    - keys: `recovery_account_<username>`, `recovery_accounts_primary`, `recovery_accounts_secondary`.

Textos (tú, del Figma cuando existe):
- Identificación: título del modo; texto "Indica tu Cédula de Identidad o tu Registro de Información
  Fiscal (RIF)."; selector "Tipo de documento"; campo "C.I. / RIF".
- Preguntas: "Valida tu identidad" / "Responde las preguntas registradas en el SENIAT."
- Método: "Elige cómo recibir tu código" / "Te enviaremos un código de verificación de seis dígitos."
- Cuentas (información): "Tus usuarios SENIAT".

- [ ] **Step 1: Write the failing widget tests**:
  - `identify submits the typed values once`: un `onSubmit` que tarda (`Completer`) y dos toques en
    "Buscar" dan **una** llamada (**Review Focus 1**).
  - `identify shows the returned message`: el texto del `AppErrorBanner` es el que devolvió
    `onSubmit`.
  - `questions keep the answers after an error`.
  - `questions mask the date`: escribir `01011990` muestra `01/01/1990`.
  - `eight questions fit at 320px and 160%`: `physicalSize` 320×640, `textScaler` 1.6, ocho
    preguntas; scrollear hasta "Validar" lo deja visible y `takeException()` es `null` (**Review
    Focus 5**).
  - `channel sends once`: igual que el de identificación (**Review Focus 1**).
  - `accounts with one account enable the primary action`.
  - `accounts with two require a choice`.
  - `secondary action is optional`: sin `secondaryLabel` no hay `recovery_accounts_secondary`.
- [ ] **Step 2: Run** `fvm flutter test test/features/recovery/presentation/recovery_screens_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the forgot info screens`

### Task 11: Rutas de información y login

**Files:**
- Modify: `lib/core/router/routes.dart`
- Create: `lib/core/router/recovery_routes.dart`
- Modify: `lib/core/router/app_router.dart` (ruta del login y `...RecoveryRoutes.build()`)
- Modify: `lib/features/auth/presentation/screens/login_screen.dart`
- Test: `test/core/router/recovery_routes_test.dart` (nuevo)
- Test: `test/features/auth/presentation/login_screen_test.dart`

**Interfaces:**
- Consumes: pantallas (Task 10), `recoveryFlowProvider` (Task 8), `OtpVerificationScreen` con
  `title` y `changeLabel` (Task 9), `StepResultScreen` y `OnboardingHeader` del onboarding, y
  `displayDestination` (Task 6).
- Produces:
  - En `Routes`:
    - `static const forgotInfo = '/forgot-info'`, agregada a `publicRoutes`.
    - `isPublic` acepta también los prefijos `'$forgotPassword/'` y `'$forgotInfo/'`, con la barra
      incluida, como `activate`.
  - `abstract final class RecoveryRoutes` con:
    - `static String root(RecoveryMode mode)`: `forgotPassword` o `forgotInfo`.
    - `static String questions(RecoveryMode mode)`, `channel`, `code` y `accounts`: `'${root}/questions'`,
      etc.
    - `static String ended(RecoveryMode mode, RecoveryEnd end)`: `'${root}/ended/${end.name}'`,
      terminando en `assert(!path.contains(':'))`.
    - `static List<RouteBase> build()`. En esta tarea arma **solo** el árbol de `RecoveryMode.info`.
  - En `LoginScreen`:
    - `onForgotPassword` pasa a ser `Future<String?> Function()?`;
    - nuevo `onForgotInfo` del mismo tipo;
    - si el `Future` devuelve un usuario, la pantalla lo escribe en el campo, limpia la clave y **no**
      toca `rememberedUsername` ni la casilla.

Cableado del router, en `recovery_routes.dart`:

- **Identificación** (`root`):
  - `onSubmit` llama a `notifier.identify`.
  - `RecoveryProceed` → `push(questions)`.
  - `RecoveryStay` → devuelve el mensaje.
  - `RecoveryStop` → `push(ended(...))`.
  - **`start(mode)` no se llama en ningún `builder`**: modificar un provider durante el build lo
    rechaza Riverpod. Se llama en el callback del login, justo antes del `push`, y en "Comenzar de
    nuevo".
- **Preguntas, método y código:** mismo patrón.
  - El código usa `OtpVerificationScreen` con:
    - `channel`: `email` → `ContactChannel.email`, `sms` → `ContactChannel.phone`;
    - `destination: displayDestination(delivery.destination)`;
    - `title: 'Verifica tu código'`, `changeLabel: 'Cambiar método'`, `showsStep: false`;
    - `expiresAt: delivery.expiresAt`, `resendCooldown: Duration(seconds: 60)`;
    - `onChangeDestination: context.pop`.
  - `onSubmitCode` convierte el resultado:
    - `RecoveryProceed` → `push(accounts)` y devuelve `OtpAccepted()`;
    - `RecoveryStay` con `codeExpired` → `OtpRejected(m, needsNewCode: true)`;
    - otro `RecoveryStay` → `OtpRejected(m)`;
    - `RecoveryStop` → `push(ended)` y devuelve `OtpRejected(m)`.
  - `onResend` llama a `requestCode` con el canal actual → `OtpResent(destination:
    displayDestination(...), expiresAt: ...)` u `OtpResendFailed(m)`.
- **Cuentas (información):**
  - `primaryLabel: 'Iniciar sesión con este usuario'` y `onPrimary: (a) => _finishAtLogin(context,
    mode, username: a.username)`.
  - En esta tarea, **sin** acción secundaria.
- **Terminales** (`ended/:end`): `StepResultScreen.failure`.
  - `expired`: título "Tu recuperación venció" y acción "Comenzar de nuevo".
  - `tooManyCodes`: título "Pediste demasiados códigos" y acción "Comenzar de nuevo".
  - `assistedChannel`: título "Dirígete al canal asistido" y acción "Volver al inicio de sesión".
  - El mensaje es el del servidor; viaja como `extra` de la ruta.
  - "Comenzar de nuevo" hace `start(mode)` y `popUntil` hasta `root(mode)`; el captcha se refresca
    solo porque `CaptchaField` lo observa.
- **`_finishAtLogin(context, mode, {String? username})`**:
  1. Toma `final navigator = Navigator.of(context)`.
  2. Llama a `notifier.reset()`.
  3. Hace `navigator.popUntil((r) => r.settings.name == root(mode) || r.isFirst)`.
  4. Hace `navigator.pop(username)`, que devuelve el usuario al `push` que hizo el login.
- **Login, en `app_router.dart`:**
  - El builder del login va dentro de un `Consumer`, para tener `ref`.
  - `onForgotInfo: () { ref.read(recoveryFlowProvider.notifier).start(RecoveryMode.info); return
    context.push<String>(Routes.forgotInfo); }`.
  - `onForgotPassword` sigue llevando al `PendingDesignScreen` de `Routes.forgotPassword` hasta la
    Fase 4. Se adapta al tipo nuevo con `() => context.push<String>(Routes.forgotPassword)`.
- **Enlaces del login:**
  - "¿Olvidaste tu clave?" pasa a "Olvidé mi contraseña", con la key `login_forgot_password`.
  - Debajo de la fila, un `AppTextLink` "Olvidé mi información" con la key `login_forgot_info`.
  - Las alturas salen de `LoginDensity`, sin breakpoints nuevos.

- [ ] **Step 1: Write the failing tests**:
  - En `recovery_routes_test.dart`, con el router real y `recoveryRepositoryProvider` sobrescrito por
    el `FakeRecoveryRepository` y el captcha falso:
    - `forgot info routes are public`: `Routes.isPublic('/forgot-info/questions')` es `true` y
      `Routes.isPublic('/forgot-infox')` es `false`.
    - `forgot info returns the chosen user to the login`. Arma la pila real: bienvenida → login →
      tocar `login_forgot_info` → documento demo + captcha → respuestas demo → SMS → `123456` →
      cuenta `vgonzalez12345678` → "Iniciar sesión con este usuario". Se ve el login con
      `vgonzalez12345678` en el campo de usuario, y `appPreferences.rememberedUsername` no cambió.
      Después, `Navigator.pop` vuelve a la bienvenida. Esto prueba que `settings.name` coincide con
      la ruta raíz, que es la trampa de go_router.
    - `an expired session lands on the expired screen and restarts`: con `FakeRecoveryRepository.expiredDocument`,
      "Comenzar de nuevo" vuelve a la identificación sin token en el estado.
  - En `login_screen_test.dart`:
    - `forgot links show the Figma texts`: se ven "Olvidé mi contraseña" y "Olvidé mi información".
    - `a recovered username fills the field without remembering it`.
    - Los cuatro tests `no scrollea en …` que ya existen tienen que seguir pasando **sin cambios**.
- [ ] **Step 2: Run**
  `fvm flutter test test/core/router/recovery_routes_test.dart test/features/auth/presentation/login_screen_test.dart`
  → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** el mismo comando y `fvm flutter test test/core/router` → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): route the forgot info flow from the login`

### Task 12: Documentación de información

**Files:**
- Create: `docs/features/recovery.md` (según `docs/features/_template.md`)
- Modify: `docs/features/auth.md`:
  - la tabla de rutas: `/forgot-info` real y `/forgot-password` todavía pendiente;
  - quitar la recuperación de "Fuera de alcance".
- Modify: `README.md` (entrada en el índice de features, cerca de la l.425)

- [ ] **Step 1: Escribir `recovery.md`**:
  - qué resuelve;
  - endpoints con su contrato (§5 de la spec);
  - entities y DTOs;
  - estados del notifier y `RecoveryOutcome`;
  - rutas;
  - decisiones: empresas, una pantalla de preguntas, destino completo, tabla de acentos;
  - fuera de alcance;
  - tests;
  - datos del fake.
- [ ] **Step 2: Verificar** que los textos visibles llevan acentos:
  `grep -rnE "'[^']*(sesion|contrasena|conexion|codigo|informacion)" lib/features/recovery lib/core/router/recovery_routes.dart`
  no devuelve nada.
- [ ] **Step 3: Commit** — `docs(recovery): document the forgot info flow`

**FIN DE FASE 3.** Correr `fvm flutter analyze` y `make test`, pegar la salida real y **parar para la
revisión de Ezequiel**.

---

## Fase 4 — "Olvidé mi contraseña"

### Task 13: Clave nueva, elegir cuenta y rutas de contraseña

**Files:**
- Create: `lib/features/recovery/presentation/screens/recovery_new_password_screen.dart`
- Modify: `lib/core/router/recovery_routes.dart`:
  - árbol de `RecoveryMode.password`;
  - `password` y `done` en los dos árboles;
  - acción secundaria en cuentas de información.
- Modify: `lib/core/router/app_router.dart` (quitar el `PendingDesignScreen` de `forgotPassword`)
- Test: `test/features/recovery/presentation/recovery_screens_test.dart`
- Test: `test/core/router/recovery_routes_test.dart`

**Interfaces:**
- Consumes: `PasswordRulesChecklist.portal` y `PortalPasswordRule` (Task 7),
  `RecoveryFlow.resetPassword` y `selectAccount` (Task 8), y `RecoveryAccountsScreen` (Task 10).
- Produces:
  - `RecoveryNewPasswordScreen({required RecoveredAccount account, required Future<String?>
    Function(String password) onSubmit, VoidCallback? onBack})`:
    - tarjeta de la cuenta;
    - "Nueva clave" y "Confirmar clave" con `AppTextField.password`, sin autocapitalizar y sin
      autocorrector;
    - checklist del portal más "Las claves coinciden";
    - "Aceptar" habilitado solo con todo cumplido y deshabilitado mientras espera;
    - un error devuelto se muestra en el `AppErrorBanner`;
    - keys: `recovery_new_password`, `recovery_confirm_password`, `recovery_password_submit`.
  - En `RecoveryRoutes`:
    - `static String password(RecoveryMode mode)`: `'${root}/password'`;
    - `static String done(RecoveryMode mode)`: `'${root}/done'`.

Cableado:

- **Contraseña, al salir del código:**
  - con una sola cuenta → `push(password(mode))`;
  - con varias → `push(accounts(mode))`, con `title: 'Elige tu cuenta'`, `primaryLabel: 'Continuar'`
    y `onPrimary: (a) { selectAccount(a.username); push(password(mode)); }`.
- **Información:** cuentas con `secondaryLabel: 'Cambiar mi clave'` y `onSecondary: (a) {
  selectAccount(a.username); push(password(RecoveryMode.info)); }`.
- **Clave nueva:**
  - `RecoveryProceed` → `push(done(mode))`.
  - `RecoveryStay` → mensaje.
  - `RecoveryStop` → terminal.
- **Éxito:** `StepResultScreen` con título "Contraseña actualizada" y mensaje "Tus nuevos datos de
  acceso quedaron registrados. Ya puedes iniciar sesión con tu nueva clave." La acción "Volver al
  inicio de sesión" llama a `_finishAtLogin(context, mode, username: selected)`.
- **Login:** `onForgotPassword` hace `start(RecoveryMode.password)` y después
  `context.push<String>(Routes.forgotPassword)`, ahora al árbol real.

- [ ] **Step 1: Write the failing tests**:
  - `new password enables accept only with the portal rules and a match`:
    - `abc1234` → deshabilitado
    - `abcdefgh` → deshabilitado (sin dígito)
    - `abc12345` con confirmación distinta → deshabilitado
    - `abc12345` dos veces → habilitado
  - `new password shows the returned error`.
  - En `recovery_routes_test.dart`:
    - `forgot password with two accounts asks which one and ends at the login`:
      - el camino demo completo, eligiendo `vgonzalez.gestor` y la clave `xyz12345`;
      - se ve "Contraseña actualizada";
      - "Volver al inicio de sesión" deja `vgonzalez.gestor` en el login.
    - `repeated demo password shows the registry message`: `abc12345` muestra "La clave nueva no puede
      ser igual a la actual." y se queda en la pantalla.
    - `forgot info can change the password`: desde cuentas, "Cambiar mi clave" lleva a "Clave nueva"
      con esa cuenta.
- [ ] **Step 2: Run**
  `fvm flutter test test/features/recovery test/core/router/recovery_routes_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** el mismo comando → PASS.
- [ ] **Step 5: Commit** — `feat(recovery): add the forgot password screens with a simulated last step`

### Task 14: Documentación completa y recorrido en el simulador

**Files:**
- Modify: `docs/features/recovery.md`, con:
  - el flujo de contraseña;
  - **la simulación del paso 5**: dónde está (`ApiRecoveryRepository.resetPassword`), por qué existe,
    qué hace en dev y fuera de dev, y cómo se conecta (método de retrofit nuevo + DTO + reemplazar el
    cuerpo; pantallas y notifier no cambian).
- Modify: `docs/features/auth.md` (`/forgot-password` real)
- Modify: `README.md` (estado de la entrada)

- [ ] **Step 1: Completar la documentación.**
- [ ] **Step 2: Recorrer los dos botones en el simulador iOS** con `USE_FAKE_AUTH` (flavor dev), con
  el método de la memoria `demo-tour-simulator-screenshots`:
  - un test de `flutter_test` lanzado con `fvm flutter run -t <archivo>`;
  - `TOUR_SHOT:<nombre>`;
  - `xcrun simctl io <udid> screenshot`;
  - el script y el test van al scratchpad, **no** al repo.

  Capturas, como mínimo:
  - el login con los dos enlaces;
  - identificación;
  - aviso de empresa;
  - preguntas;
  - método;
  - código;
  - cuentas de información;
  - elegir cuenta;
  - clave nueva;
  - contraseña actualizada;
  - el login con el usuario escrito.

  Mostrárselas a Ezequiel.
- [ ] **Step 3: Commit** — `docs(recovery): document the forgot password flow and its simulated step`

**FIN DE FASE 4.** Correr `fvm flutter analyze` y `make test`, pegar la salida real y **parar para la
revisión de Ezequiel**.
