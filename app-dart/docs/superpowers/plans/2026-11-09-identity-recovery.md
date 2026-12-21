# «Recuperar mis datos» real con `/api/recovery` — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que «Recuperar mis datos» deje de ser simulado y vaya contra `/api/recovery` (carpeta
`auth-service/recuperacion-con-identidad` de la colección Bruno), con las mismas pantallas de SeniatApp 2.

**Architecture:** el contrato de `/api/recovery` es el de `/api/onboarding/process` (reactivación,
ya integrada) con otras rutas, otra forma de la identidad y un cierre que sí guarda los contactos. Se
agrega un segundo cliente retrofit (`IdentityRecoveryApi`) que comparte con `ReactivationApi` una
interfaz común (`IdentityProcessApi`), y `ApiReactivationRepository` pasa a recibir esa interfaz:
el mismo repositorio sirve a los dos procesos. El notifier elige el repositorio por modo.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, freezed 3, retrofit 4 / dio 5, mocktail.

**Spec:** decisiones aprobadas por Ezequiel en el chat del 2026-11-09 (copiadas en «Decisiones»).
Contrato: colección Bruno de https://seniat-api-docs-documentation.vercel.app/, carpeta
`recuperacion-con-identidad` (se extrae del HTML: ver `docs/backend-api.md`).

## Decisiones (Ezequiel, 2026-11-09)

1. «Cambiar» del teléfono en «Es usted, …» queda como el diseño. Si se toca antes de confirmar el
   correo, se muestra el error del servidor («Confirme primero su correo electrónico.»). Sin cambios.
2. 409 al abrir («Para recuperar sus datos primero debe completar la inscripción con verificación de
   identidad.»): pantalla de resultado con ese texto y el botón «Reactivar mi cuenta», que abre la
   reactivación desde su intro.
3. 404 al abrir: mismo título y botón de «No encontramos su cuenta», con texto neutro que nombra el
   canal asistido.
4. «Su cuenta ya está activa» (reactivación) suma el botón «Recuperar mis datos».
5. Decisiones mías, ya comunicadas: no se usa `05-disponibilidad`; con `USE_FAKE_AUTH` la
   recuperación sigue simulada; el modo empresa y «Generar un reclamo» no cambian.

## Contrato (resumen de lo que difiere de la reactivación)

| Paso | Ruta | Cuerpo | 200 |
|---|---|---|---|
| Abrir | `POST /api/recovery/open` | `OpenProcessRequestDto` (igual) | `sessionToken`, `expiresAt`, `referenceCode`, `nextStep` → `OpenProcessDto` sirve |
| Rostro | `POST /api/saime/certifications` (HMAC) | igual | igual |
| Identidad | `POST /api/recovery/identity` | `{sessionToken}` | **plano**: `nextStep`, `fullName` (nullable), `rif`, `email`, `phone`, `emailVerified`, `phoneVerified`, `expiresAt` |
| Código | `POST /api/recovery/contacts/otp` | `ProcessOtpRequestDto` (igual) | `verificationId` (null si `confirmed`), `confirmed`, … → `ProcessOtpDto` sirve |
| Validar | `POST /api/recovery/contacts/otp/validate` | `ProcessOtpValidationRequestDto` (igual) | se descarta |
| Cierre | `POST /api/recovery/password` | `CompleteProcessRequestDto` (igual) | `{token}` → `CompleteProcessDto`. **Escribe correo y teléfono en el padrón** |

Textos de error nuevos que hay que reconocer (literales de la colección):

- 409 abrir: `Para recuperar sus datos primero debe completar la inscripción con verificación de identidad.`
- 404 abrir e identidad: `No se pudo iniciar la recuperación con los datos indicados. Verifique e intente nuevamente, o diríjase al canal asistido.`
- 500 cierre: `No se pudieron guardar sus datos de contacto. Su clave no cambió, pero es posible que su correo ya se haya actualizado. Revise sus datos e intente nuevamente.`
- 403 cierre: `Esta operación no está disponible para cuentas de funcionario. Diríjase al canal asistido.` y `El tipo de cuenta no está habilitado para iniciar sesión en este servicio.`

Los demás (sesión vencida «no es válida o ya venció», captcha, 429 «Demasiados intentos», «Espere
un momento», «Se solicitaron demasiados códigos», 503 «no está disponible», código incorrecto o
vencido, clave igual a la actual, credenciales divergentes, identidad 409 «Aún no ha completado…»,
400 «no fue satisfactoria» / «venció. Realícela» / «no corresponde a la cédula») ya los reconoce
el código actual con la misma redacción.

## Global Constraints

- Toda llamada con `fvm`: `fvm flutter`, `fvm dart`. Codegen con `make gen`; suite con `make test`
  (no `fvm flutter test` pelado: incluye `test/live`).
- `fvm flutter analyze` con 0 issues; dartdoc en todo miembro público; líneas ≤ 80.
- Comentarios en español ASCII; textos de pantalla con acentos.
- No tocar `core-backend`. No agregar paquetes.
- Ningún `DioException` sale de `data`; los textos del servidor se reconocen solo en
  `recovery_rejections.dart` (y los dos que ya mira `ApiReactivationRepository`).
- Endpoints de `/api/recovery`: `AuthInterceptor.skipAuthFlag` y `RetryInterceptor.noRetryFlag` en
  todos, `Accept-Language: es`, el cierre con `Options(receiveTimeout: completionTimeout)`.
- Las pantallas no navegan solas: todo destino nuevo va en `account_recovery_routes.dart`.
- Commits en inglés, con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Tests que hoy recorren la recuperación simulada** (`account_recovery_routes_test`,
   `account_recovery_flow_notifier_test`, `app_router_test`, `company_routes_test`,
   `recovery_routes_test`): en tests `AppConfig.useFakeAuth` es `false`, así que el provider nuevo
   devolvería el repositorio real y pegaría a la red. Cada helper de esos tests sobreescribe
   `identityRecoveryRepositoryProvider` con `null` (simulado) o con un `FakeReactivationRepository`.
   Tarea 2.
2. **Cambio de modo dentro del flujo** (409 → reactivar; «ya activa» → recuperar): la intro se reusa
   de la pila. Si no observa el modo, sigue diciendo «Recupere sus datos de acceso» después de pasar
   a reactivar. Test en la Tarea 3.
3. **Recuperación con contactos cambiados**: el cierre ya los escribió; llamar a `email/me` /
   `phones/me` después duplicaría la escritura (y fallaría si el correo quedó vinculado). Test en la
   Tarea 2: `updates` no recibe llamadas en modo recuperación.
4. **Identidad con `fullName`, `email` o `phone` en `null`**: la persona sigue con nombre vacío y
   contacto vacío (escribe uno nuevo). Test en la Tarea 1.
5. **403 en el cierre** (funcionario o tipo de cuenta): hoy sale como `UnauthorizedFailure` con texto
   genérico. Debe verse el texto del servidor. Test en la Tarea 1.

---

### Task 1: Capa de datos de `/api/recovery`

**Files:**
- Create: `lib/features/recovery/data/identity_recovery_api.dart` (+ `.g.dart` generado)
- Create: `lib/features/recovery/data/identity_process_api.dart`
- Modify: `lib/features/recovery/data/reactivation_api.dart` (implementa `IdentityProcessApi`)
- Modify: `lib/features/recovery/data/dtos/reactivation_dtos.dart` (`RecoveryIdentityDto`; `ProcessIdentityDto` implementa `IdentityPersonDto`)
- Modify: `lib/features/recovery/data/api_reactivation_repository.dart`
- Modify: `lib/features/recovery/data/recovery_rejections.dart`
- Modify: `lib/features/recovery/domain/recovery_reply.dart` (enum)
- Modify: `lib/features/recovery/domain/reactivation_repository.dart` (dartdoc: sirve a los dos procesos; `open` documenta `needsReactivation`)
- Modify: `lib/features/recovery/presentation/recovery_providers.dart`
- Test: `test/features/recovery/data/recovery_rejections_test.dart`, `test/features/recovery/data/api_reactivation_repository_test.dart`, create `test/features/recovery/data/identity_recovery_repository_test.dart`

**Interfaces:**
- Produces:
  - `abstract interface class IdentityPersonDto { RecoveredPerson toPerson(); }` (en `identity_process_api.dart`)
  - `abstract interface class IdentityProcessApi` con: `Future<OpenProcessDto> open(OpenProcessRequestDto body)`, `Future<CertificationDto> startCertification(StartCertificationRequestDto body)`, `Future<IdentityPersonDto> identity(ProcessTokenRequestDto body)`, `Future<ProcessOtpDto> sendCode(ProcessOtpRequestDto body)`, `Future<void> verifyCode(ProcessOtpValidationRequestDto body)`, `Future<CompleteProcessDto> complete(CompleteProcessRequestDto body, Options options)`
  - `ReactivationApi implements IdentityProcessApi`; `IdentityRecoveryApi implements IdentityProcessApi` (mismos métodos, rutas de la tabla; `identity` devuelve `Future<RecoveryIdentityDto>`)
  - `RecoveryIdentityDto` (freezed, `implements IdentityPersonDto`): `required String rif`, `String? fullName`, `String? email`, `String? phone`, `@Default(false) bool emailVerified`, `@Default(false) bool phoneVerified`
  - `ApiReactivationRepository(IdentityProcessApi api)` (antes recibía `ReactivationApi`)
  - `RecoveryRejection.needsReactivation`
  - `@Riverpod(keepAlive: true) IdentityRecoveryApi identityRecoveryApi(Ref ref)` y `@Riverpod(keepAlive: true) ReactivationRepository? identityRecoveryRepository(Ref ref)`: `null` con `AppConfig.useFakeAuth`, si no `ApiReactivationRepository(ref.watch(identityRecoveryApiProvider))`

- [ ] **Step 1: Tests de los textos nuevos** en `recovery_rejections_test.dart`:
  - `recognizeRejection(status: 409, message: 'Para recuperar sus datos primero debe completar la inscripción con verificación de identidad.')` → `RecoveryRejection.needsReactivation`
  - `recognizeRejection(status: 404, message: 'No se pudo iniciar la recuperación con los datos indicados. Verifique e intente nuevamente, o diríjase al canal asistido.')` → `RecoveryRejection.documentNotFound`
  - `recognizeRejection(status: 500, message: 'No se pudieron guardar sus datos de contacto. Su clave no cambió, …')` → `RecoveryRejection.updateFailed`
  - el 400 `'No se pudo iniciar la recuperación'` sigue dando `cannotStart` (regresión)

- [ ] **Step 2: Tests del repositorio sobre `IdentityRecoveryApi`** en `identity_recovery_repository_test.dart` (mock de `IdentityRecoveryApi`, mismo estilo que `api_reactivation_repository_test.dart`):
  - `open` 200 → `RecoveryOk` con `sessionToken` y `referenceCode` del ejemplo de la colección
  - `open` 409 (texto de arriba) → `RecoveryRejected` con `needsReactivation` y ese mensaje
  - `confirmIdentity` 200 con el JSON del ejemplo («identidad confirmada») → `IdentityConfirmed` con `RecoveredPerson(fullName: 'Ana Maria Perez Gil', rif: 'V178555506', email: 'ana@dominio.com', phone: '+584141234567')`
  - `confirmIdentity` 200 con `fullName`, `email` y `phone` en `null` → persona con `''` en los tres
  - `confirmIdentity` 409 `Aún no ha completado la verificación de identidad.` → `IdentityPending`
  - `confirmIdentity` 400 `La verificación de identidad no fue satisfactoria. Comience de nuevo.` → `IdentityRejected` con ese texto
  - `complete` 200 `{token}` → `AuthTokens(accessToken: token)`
  - `complete` 403 `Esta operación no está disponible para cuentas de funcionario. Diríjase al canal asistido.` → `RecoveryRejected` con `cannotStart` y ese mensaje
  - `complete` 500 de contactos → `RecoveryRejected(updateFailed, <texto>)`

- [ ] **Step 3: Correr y ver que fallan** — `fvm flutter test test/features/recovery/data/` → no compila (faltan tipos).

- [ ] **Step 4: Implementar.**
  - `IdentityProcessApi` e `IdentityPersonDto` en `identity_process_api.dart`.
  - `ProcessIdentityDto` pasa la extensión `toPerson()` a método (`const ProcessIdentityDto._();`) e implementa `IdentityPersonDto`; borrar la extensión `ProcessIdentityDtoMapper` y actualizar sus usos.
  - `RecoveryIdentityDto.toPerson()`: `fullName?.trim() ?? ''`, `normalizeDocument(rif)`, `email?.trim() ?? ''`, `phone?.trim() ?? ''`.
  - `IdentityRecoveryApi` copiando las anotaciones de `ReactivationApi` con las rutas de la tabla.
  - `ApiReactivationRepository` recibe `IdentityProcessApi` y usa `dto.toPerson()`; `complete` pasa `forbidden: RecoveryRejection.cannotStart` a `guardRecoveryCall`.
  - Reglas nuevas en `recognizeRejection`, **antes** de las genéricas del mismo status: `409 when has('primero debe completar la inscripcion')`, `404 when has('no se pudo iniciar la recuperacion')`, `500 when has('no se pudieron guardar sus datos de contacto')`.
  - Providers nuevos. `make gen`.
  - Si `retrofit_generator` rechaza `implements IdentityProcessApi` en un `@RestApi`, dejar las dos APIs sin la interfaz y envolverlas en dos adaptadores privados de una línea por método dentro de `api_reactivation_repository.dart`; avisarlo en el resumen de la fase.

- [ ] **Step 5: Correr** — `fvm flutter test test/features/recovery/data/` → todo PASS (incluido `api_reactivation_repository_test.dart` sin cambios de expectativas). `fvm flutter analyze` → `No issues found!`

- [ ] **Step 6: Commit** — `feat(recovery): add the /api/recovery client`

**Fin de fase 1: parar y mostrar la salida real.**

---

### Task 2: El flujo usa el proceso en modo recuperación

**Files:**
- Modify: `lib/features/recovery/presentation/account_recovery_flow_notifier.dart`
- Modify: `test/features/recovery/presentation/account_recovery_flow_notifier_test.dart`
- Modify (solo overrides): `test/core/router/account_recovery_routes_test.dart`, `test/core/router/app_router_test.dart`, `test/core/router/company_routes_test.dart`, `test/core/router/recovery_routes_test.dart`

**Interfaces:**
- Consumes: `identityRecoveryRepositoryProvider` (Tarea 1), `FakeReactivationRepository` (`test/support/fake_reactivation_repository.dart`).
- Produces: `AccountRecoveryFlow.usesProcess` es `true` en recuperación fuera de `USE_FAKE_AUTH` y sin empresa; `saveChangedContacts()` devuelve `null` sin escribir salvo en la reactivación.

- [ ] **Step 1: Overrides en los tests existentes.** Agregar `identityRecoveryRepositoryProvider.overrideWithValue(null)` en el `ProviderContainer` del `setUp` del notifier y de cada helper de router que hoy sobreescribe `reactivationRepositoryProvider` o abre `Routes.forgotInfo`. `_pumpAtLogin` de `account_recovery_routes_test.dart` recibe además `FakeReactivationRepository? recovery` y lo pasa a ese override. Correr `make test` → los mismos verdes que antes.

- [ ] **Step 2: Tests nuevos del notifier**, en un `group('identity recovery process')` con un contenedor cuyo `identityRecoveryRepositoryProvider` es un `FakeReactivationRepository` propio:
  - tras `start()` y `open(...)`, `usesProcess` es `true` y el fake registró la apertura con `V-12345678`
  - tras `startForCompany(...)`, `usesProcess` es `false`
  - `savePassword` llama al cierre del fake una vez y `takeSession()` devuelve su sesión
  - con `changed` = `{email}` y `hasSession = true`, `saveChangedContacts()` devuelve `null` y `updates` no recibió llamadas
  - en reactivación (`start(reactivating: true)`) `saveChangedContacts()` sigue escribiendo (el test existente lo cubre: no debe romperse)

- [ ] **Step 3: Correr y ver que fallan** — `fvm flutter test test/features/recovery/presentation/account_recovery_flow_notifier_test.dart`.

- [ ] **Step 4: Implementar** en el notifier:
  - `_process`: `null` con `state.company != null`; si `state.reactivating`, `reactivationRepositoryProvider`; si no, `identityRecoveryRepositoryProvider`.
  - `saveChangedContacts`: además de lo actual, `if (!state.reactivating) return null;` (el cierre de `/api/recovery` ya los guardó).
  - `_noProcessMessage` → `'El proceso no está abierto. Comience de nuevo con su cédula.'`
  - Actualizar el dartdoc de la clase y de `usesProcess`.

- [ ] **Step 5: Correr** — el archivo del notifier PASS, luego `make test` → verde.

- [ ] **Step 6: Commit** — `feat(recovery): recover the account data through /api/recovery`

---

### Task 3: Rechazos de apertura y cambio de modo

**Files:**
- Modify: `lib/core/router/account_recovery_routes.dart`
- Test: `test/core/router/account_recovery_routes_test.dart`

**Interfaces:**
- Consumes: `RecoveryRejection.needsReactivation` (Tarea 1), `AccountRecoveryFlow.openRejection`, `start({bool reactivating})`.
- Produces: ruta `AccountRecoveryRoutes.needsReactivation = '$root/needs-reactivation'`.

Textos fijos:

| Pantalla | Título | Mensaje | Principal | Secundario |
|---|---|---|---|---|
| `needsReactivation` (nueva) | `Primero reactive su cuenta` | `Para recuperar sus datos primero debe completar la inscripción con verificación de identidad.` | `Reactivar mi cuenta` → cambia a reactivar | `Volver al inicio de sesión` → `_leave` |
| `noAccount`, solo en recuperación (no `reactivating`, sin empresa) | `No encontramos su cuenta` (igual) | `No pudimos iniciar la recuperación con esta cédula. Verifíquela o diríjase al canal asistido.` | `Volver al inicio de sesión` (igual) | — |
| `alreadyActive` | igual | `Esta cédula ya reactivó su cuenta. Ingrese con su RIF y su clave. Si no recuerda sus datos de acceso, recupérelos.` | `Volver al inicio de sesión` (igual) | `Recuperar mis datos` → cambia a recuperar |

- [ ] **Step 1: Tests de widget** (con `_pumpAtLogin(recovery: fake)` y el fake configurado para responder cada rechazo en `open`):
  - recuperación + `open` rechaza con `needsReactivation` → se ve `Primero reactive su cuenta`; tocar `Reactivar mi cuenta` muestra `Reactive su cuenta digital` (intro de la reactivación) y el flujo queda con `reactivating == true`
  - recuperación + `open` rechaza con `documentNotFound` → `No encontramos su cuenta` y el texto neutro
  - reactivación + `open` rechaza con `alreadyActive` → se ve `Recuperar mis datos`; tocarlo muestra `Recupere sus datos de acceso` y `reactivating == false`
  - el test existente «una cédula sin cuenta no sigue» (simulado) se ajusta al texto neutro

- [ ] **Step 2: Correr y ver que fallan** — `fvm flutter test test/core/router/account_recovery_routes_test.dart`.

- [ ] **Step 3: Implementar.**
  - Ruta y builder `needsReactivation` con `StepResultScreen.failure` (proceso `_processOf(ref).completed`) y los textos de la tabla; mapear `RecoveryRejection.needsReactivation` en el `switch` de `_scanScreen`.
  - `static void _restartAs(BuildContext context, WidgetRef ref, {required bool reactivating})`: `popUntil` la raíz (`route.settings.name == root || route.isFirst`) y luego `_flow(ref).start(reactivating: reactivating)`.
  - `_introScreen` pasa de `ref.read` a `ref.watch(accountRecoveryFlowProvider)` para que la intro reusada cambie de modo; `_recoverIntroScreen` toma el modo de ahí y el `ProcessStep` del estado observado, no de `_processOf`.
  - Textos de `noAccount` y `alreadyActive` según la tabla; `alreadyActive` con `secondaryActionLabel`/`onSecondaryAction`.
  - Actualizar el dartdoc de la clase (la recuperación ya es real; simulado solo con `USE_FAKE_AUTH` y en modo empresa).

- [ ] **Step 4: Correr** — archivo PASS; `make test` → verde; `fvm flutter analyze` → `No issues found!`

- [ ] **Step 5: Commit** — `feat(recovery): route the recovery rejections and switch between modes`

**Fin de fase 2 (Tareas 2 y 3): parar y mostrar la salida real.**

---

### Task 4: Documentación y verificación final

**Files:**
- Modify: `docs/features/recovery.md` (endpoints de `/api/recovery` con su contrato, los dos repositorios por modo, rechazos y rutas nuevas, qué sigue simulado)
- Modify: `docs/backend-pendientes.md` (flujo 3: quitar de la tabla lo entregado; queda solo el reclamo sin sesión (punto 6) y el modo empresa; línea en «Cumplido» con fecha 2026-11-09; resumen actualizado; agregar la duda de la regla «correo antes que SMS» frente al «Cambiar» del teléfono del diseño)
- Modify: `docs/redesign-v3-backend-gaps.md` («Recuperar mis datos»: ya no es simulado salvo reclamo y modo empresa)
- Modify: `README.md` solo si el índice de features describe la recuperación como simulada

- [ ] **Step 1: Escribir los cambios de docs.**
- [ ] **Step 2: `make ci`** → formato, análisis, tests y codegen al día en verde. Pegar la salida real.
- [ ] **Step 3: Commit** — `docs(recovery): document the /api/recovery integration`

**Fin de fase 3: parar, mostrar la salida y dejar a Ezequiel los casos para probar en el teléfono**
(cédula con onboarding hecho: recorrido completo y cambio de un contacto; cédula sin onboarding: 409
→ reactivar; cédula inexistente: 404).
