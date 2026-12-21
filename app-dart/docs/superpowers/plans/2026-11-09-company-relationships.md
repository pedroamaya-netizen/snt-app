# Relaciones con empresas reales: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** reemplazar el vínculo y las solicitudes simuladas de «La empresa ya tiene usuario» y de
«Personas y accesos» por `tax-payer/relaciones`, sin dar acceso sin aprobación.

**Architecture:** un cliente nuevo en `core/relationships` (lo usan `onboarding`, `company` y el aviso
de pendiente en `core/profile`, regla 6 de CLAUDE.md) devuelve DTOs en `Result`. Cada feature mapea a
sus entities en su `data/`: `onboarding` decide la situación de la persona y envía la solicitud;
`company` arma usuarios y solicitudes y resuelve. Con `USE_FAKE_AUTH` siguen los repositorios demo de
hoy, sin tocar la red.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 codegen, retrofit + dio, go_router, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-09-company-relationships-design.md` (leerlo antes de cada
tarea; las decisiones numeradas se citan como «decisión N»).

## Global Constraints

- Ezequiel trabaja por fases: **parar al cierre de cada fase** (1, 2, 3, 4) con la salida real de
  `make analyze` y `make test` pegada, y esperar su visto bueno.
- `fvm` siempre; `make gen` después de tocar `@riverpod`, `@RestApi`, `@freezed`. Nada de
  `pub upgrade`. Ningún paquete nuevo.
- `domain` es Dart puro; los DTO solo en `data` o en `core/relationships`; el `DioException` muere en
  la fuente. Los 409 se distinguen por texto en un solo lugar (`RelationshipErrors`), como
  `ProcessErrors`.
- Clases con `List` se escriben a mano con `@immutable` (freezed 3.2.5 no compila con colecciones).
- Todo provider con I/O lleva `retry: _noAutoRetry`.
- Toda llamada `POST` de relaciones lleva `RetryInterceptor.noRetryFlag`.
- Texto visible con acentos; comentarios en ASCII y en español; código en inglés.
- Cédulas 11111111 a 66666666: estados simulados **solo con `USE_FAKE_AUTH`** (decisión 11). Ninguna
  llega nunca a `join-person`, `activate-company`, `relationship-requests` ni a `approve`/`reject`/
  `revoke` (`test_cedula_never_links` debe seguir pasando).
- `join-person` y `activate-company` en el camino A solo con `accessStanding == linked`
  (`authorized: true`, decisiones 8 y 9).
- Motivo de `reject` y `revoke`: obligatorio, 1 a 250 caracteres (decisión 5).
- Commits en inglés, terminando con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Rama
  `feat/redesign`.

## Review Focus

1. **Una consulta que falla tras el login** (sin red, 5xx, 403) no debe mandar a «Solicite acceso»:
   se queda en la pantalla de consulta con el mensaje y «Reintentar». Test en la tarea 3.
2. **RIF con y sin guiones**: `counterpart.rif` llega `J313371661` y la app guarda `J-31337166-1`;
   toda comparación pasa por `rawRif`. Test en las tareas 2 y 6.
3. **Volver con la flecha a mitad del recorrido y entrar con otra cédula**: la situación resuelta de
   la anterior no puede servir para `linkAndActivate`. `selectPerson` ya borra `accessStanding`;
   test en la tarea 3.
4. **Doble toque en «Aprobar» o «Revocar»**: un segundo envío mientras corre el primero responde 409;
   el botón se deshabilita mientras espera y un 409 o 404 avisa y recarga. Test en la tarea 7.
5. **Sesión de empresa en el Inicio personal**: `relationship-requests/me` responde 403 a una cuenta
   de empresa; el aviso de pendiente no lo pide si la sesión está cambiada (`isSwitched`) o es de
   una persona jurídica. Test en la tarea 5.

---

## Fase 1: cliente de relaciones

### Task 1: `core/relationships`

**Files:**
- Create: `lib/core/relationships/relationships_api.dart`
- Create: `lib/core/relationships/relationship_dtos.dart`
- Create: `lib/core/relationships/relationship_errors.dart`
- Create: `lib/core/relationships/relationships_source.dart`
- Create: `lib/core/relationships/relationship_format.dart`
- Create: `lib/core/relationships/relationships_providers.dart`
- Modify: `docs/backend-api.md` (sección «Relaciones», con la tabla de endpoints del spec)
- Test: `test/core/relationships/relationship_dtos_test.dart`,
  `test/core/relationships/relationships_source_test.dart`,
  `test/core/relationships/relationship_format_test.dart`

**Interfaces:**
- Produces:
  - `RelationshipsApi` (retrofit, todos `Future<dynamic>`, `Accept-Language: es`):
    `roles()`, `myRelationships({page, size})`, `myRequests({status, page, size})`,
    `createRequest(Map<String, dynamic> body)`, `companyRelationships({page, size})`,
    `companyRequests({status, page, size})`, `approve(int id)`,
    `reject(int id, Map<String, dynamic> body)`, `revoke(int id, Map<String, dynamic> body)`. Rutas y
    métodos: tabla «Endpoints» del spec. `status` va como un solo query separado por comas.
  - DTOs a mano con `factory X.fromJson(Map<String, dynamic>)`: `RelationshipPartyDto {int? taxpayerId,
    String? rif, String? name}`, `RelationshipRoleDto {String code, String description}`,
    `RelationshipDto {int relationId, RelationshipPartyDto counterpart, RelationshipRoleDto role,
    String? startedOn, bool authorized}`, `RelationshipRequestDto {int requestId,
    RelationshipPartyDto solicitant, RelationshipPartyDto company, RelationshipRoleDto role,
    String status, String? reason, String? requestedAt, String? resolvedAt, int? relationId}`,
    `RelationshipPageDto<T> {List<T> content, int page, int totalPages; bool get hasNext}`.
  - `abstract final class RelationshipStatus { pending = 'PENDING', approved = 'APPROVED', rejected =
    'REJECTED', cancelled = 'CANCELLED', revoked = 'REVOKED' }`.
  - `sealed class CreateRequestOutcome` con `RequestCreated(RelationshipRequestDto request)`,
    `RequestAlreadyPending()`, `RoleAlreadyAuthorized()`.
  - `abstract interface class RelationshipsSource` (nunca lanza; las listas vienen completas,
    recorriendo páginas de 100 con tope de 20):
    `Future<Result<List<RelationshipRoleDto>>> roles()`,
    `Future<Result<List<RelationshipDto>>> myRelationships()`,
    `Future<Result<List<RelationshipRequestDto>>> myRequests(List<String> statuses)`,
    `Future<Result<CreateRequestOutcome>> createRequest({required String companyRif, required String relationCode})`,
    `Future<Result<List<RelationshipDto>>> companyRelationships()`,
    `Future<Result<List<RelationshipRequestDto>>> companyRequests(List<String> statuses)`,
    `Future<Result<void>> approve(int requestId)`,
    `Future<Result<void>> reject(int requestId, {required String reason})`,
    `Future<Result<void>> revoke(int requestId, {required String reason})`.
    Implementación `ApiRelationshipsSource(RelationshipsApi api)`.
  - `relationshipsApiProvider`, `relationshipsSourceProvider` (keepAlive, siempre la real: los fakes
    viven en los repositorios demo de cada feature).
  - `String? personDocumentOfRif(String? rif)`: `V138546221` → `V-13854622`; solo V/E, si no `null`.
    `String sentenceCase(String text)`: `AUTORIZADO USO INTERNET` → `Autorizado uso internet`.

- [ ] **Step 1: Tests de DTO** con los ejemplos de la colección (`200 - socia y directiva de EXICOL`,
  `201 - solicitud pendiente`): `RelationshipDto.fromJson(...)` da `relationId 31208282`,
  `counterpart.rif 'J313371661'`, `role.code '02'`, `authorized false`;
  `RelationshipRequestDto.fromJson(...)` da `requestId 5`, `status 'PENDING'`, `relationId null`;
  una página con `page 0, totalPages 2` da `hasNext true`; con `counterpart` `{rif: null, name: null}`
  no lanza.
- [ ] **Step 2: Tests de la fuente** (mocktail sobre `RelationshipsApi`):
  `myRelationships recorre las paginas hasta totalPages`; `myRequests manda 'PENDING,REJECTED'`;
  `createRequest 409 'Ya tiene una solicitud pendiente con esa empresa para ese cargo.' es
  RequestAlreadyPending`; `createRequest 409 'Ya tiene ese cargo autorizado en la empresa.' es
  RoleAlreadyAuthorized`; `createRequest 404 es Error(NotFoundFailure) con el mensaje del servidor`;
  `reject manda {'reason': ...}`; `un DioException sin respuesta es Error(NetworkFailure)`.
  Construir los `DioException` con `ErrorInterceptor` como hacen los tests de `tax_account_source`.
- [ ] **Step 3: Tests de formato**: `personDocumentOfRif('V138546221') == 'V-13854622'`,
  `personDocumentOfRif('J313371661') == null`, `personDocumentOfRif(null) == null`,
  `sentenceCase('REPRESENTANTE LEGAL') == 'Representante legal'`.
- [ ] **Step 4: Correr y ver fallar** `fvm flutter test test/core/relationships` → no compila.
- [ ] **Step 5: Implementar** los seis archivos y `make gen`. `RelationshipErrors.createOutcomeOf
  (DioException)` reconoce el 409 por texto normalizado sin acentos (`'solicitud pendiente'`,
  `'cargo autorizado'`); el resto, `failureFrom(e)`.
- [ ] **Step 6: Correr** `fvm flutter test test/core/relationships` → PASS.
- [ ] **Step 7: Commit** `feat(relationships): add the tax-payer relationships client`.

**Cierre de fase 1:** `make analyze` (0 issues) y `make test`; pegar salida y parar.

---

## Fase 2: lado persona

### Task 2: repositorio de acceso real

**Files:**
- Modify: `lib/features/onboarding/domain/company_access_repository.dart`
- Modify: `lib/features/onboarding/domain/entities/company_access.dart` (quitar `CompanyAccessRequest`;
  agregar lo de abajo; actualizar el comentario de `CompanyAccessStanding`: ya no es solo simulado)
- Create: `lib/features/onboarding/data/api_company_access_repository.dart`
- Modify: `lib/features/onboarding/data/demo_company_access_repository.dart`
- Modify: `lib/features/onboarding/presentation/company_access_providers.dart`
- Test: `test/features/onboarding/data/api_company_access_repository_test.dart`,
  `test/features/onboarding/data/demo_company_access_repository_test.dart`

**Interfaces:**
- Consumes: `RelationshipsSource` (task 1), `CatalogOption` (`core/taxpayer`), `rawRif`.
- Produces:
  - `@immutable class CompanyStanding { const CompanyStanding(this.standing, {this.role});
    CompanyAccessStanding standing; String? role; }`; `standing` es `linked`, `requestPending`,
    `requestRejected` o `unlinked`; `role` es el cargo de la solicitud (pendiente o rechazada) con
    `sentenceCase`.
  - `sealed class AccessRequestResult` con `AccessRequestSent(String role)`,
    `AccessRequestAlreadyPending()`, `AccessRequestAlreadyAuthorized()`.
  - `CompanyAccessRepository`:
    `CompanyAccessStanding? standingFor(String number)` (real: siempre `null`),
    `CompanyTestPerson? testPersonFor(String number)` (real: siempre `null`),
    `Future<Result<List<CatalogOption>>> requestableRoles()` (`code` = `'06'`, `label` con
    `sentenceCase`),
    `Future<Result<CompanyStanding>> standingIn(String companyRif)`,
    `Future<Result<AccessRequestResult>> requestAccess({required String companyRif, required CatalogOption role})`.
  - `companyAccessRepositoryProvider`: `AppConfig.useFakeAuth ? const DemoCompanyAccessRepository() :
    ApiCompanyAccessRepository(ref.watch(relationshipsSourceProvider))`.

Decisión de `standingIn` (spec, «Después del login personal»), comparando con `rawRif`:
1. alguna relación de `myRelationships()` con esa empresa y `authorized: true` → `linked`;
2. si no, de `myRequests([pending, rejected])` las de esa empresa: alguna `PENDING` → `requestPending`
   con el cargo de la primera (vienen de la más reciente a la más antigua); si no, alguna `REJECTED` →
   `requestRejected` con su cargo (decisión 13);
3. si no → `unlinked`. Cualquier `Error` de las dos consultas se devuelve tal cual.

- [ ] **Step 1: Tests de `ApiCompanyAccessRepository`** (mock de `RelationshipsSource`):
  `linked solo con authorized true` (una con `false` de la misma empresa da `unlinked`);
  `compara el RIF sin guiones` (`J-31337166-1` contra `J313371661`);
  `pendiente gana sobre rechazada`; `rechazada sin pendiente es requestRejected con su cargo`;
  `cancelada o revocada no cuenta`; `una relacion autorizada de otra empresa no cuenta`;
  `un Error de myRelationships se devuelve y no consulta las solicitudes`;
  `requestableRoles da '06' / 'Autorizado uso internet'`;
  `requestAccess traduce RequestCreated, RequestAlreadyPending y RoleAlreadyAuthorized`;
  `standingFor y testPersonFor dan null para 11111111`.
- [ ] **Step 2: Test del demo**: `standingIn('J-00000001-1')` da `unlinked`; `requestAccess` da
  `AccessRequestSent` con el `label`; `requestableRoles` trae los nueve cargos del catálogo de la
  colección (`01` a `09`, descripciones en `sentenceCase`).
- [ ] **Step 3: Ver fallar**, implementar, `make gen`, ver pasar
  (`fvm flutter test test/features/onboarding/data`).
- [ ] **Step 4: Commit** `feat(onboarding): read the company standing from the relationships API`.

### Task 3: decidir después del login y vincular solo con aprobación

**Files:**
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Modify: `lib/features/onboarding/presentation/screens/company_link_screens.dart` (pantalla nueva)
- Modify: `lib/core/router/company_routes.dart`
- Test: `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`,
  `test/features/onboarding/presentation/company_screens_test.dart`,
  `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `CompanyAccessRepository.standingIn` (task 2).
- Produces:
  - `CompanyOnboardingNotifier.resolveAccessStanding() → Future<Result<CompanyStanding>>`: llama a
    `standingIn` con el RIF de `state.company` y, si sale bien, guarda `accessStanding`. Si mientras
    esperaba cambió la persona (`state.person`), no escribe nada (mismo patrón que
    `checkPersonRegistration`).
  - `linkAndActivate` devuelve `ActivationFailed(ValidationFailure(message:
    CompanyOnboarding.notApprovedMessage))` sin llamar al repositorio legal cuando
    `state.situation == CompanySituation.existingUser` y `state.accessStanding !=
    CompanyAccessStanding.linked`. Texto: `'Su acceso a la empresa todavía no fue aprobado.'`.
  - `CompanyRoutes.accessStanding = '$_flow/solicitud/estado'`.
  - `CompanyAccessStandingScreen({required Future<Result<CompanyStanding>> Function() run,
    required ValueChanged<CompanyStanding> onResolved})`: mismo patrón que
    `CompanyActivationScreen` (arranca tras el primer frame; `SeniatLoadingView` con título
    `'Consultando su acceso'` y mensaje `'Revisando su vínculo con la empresa…'`; un `Error` queda en
    pantalla con `InfoBanner.error(message: failure.message)` y «Reintentar», clave
    `company_access_standing_retry`).

Cambios de ruta:
- `_continueActivation`, camino A con la cuenta lista: en vez de ir a `activation`, va a
  `accessStanding`. El B no cambia.
- `continueWithCompany`: si la persona no es de prueba y hay `legalIdentification`, va a
  `accessStanding`; si es de prueba, como hoy.
- Pantalla de `accessStanding` → `onResolved`:
  `linked` → `go(activation)`;
  `requestPending` → `pendingCompanyRequestProvider.record(...)` con el cargo y `go(requestPending,
  rol=<cargo>)`;
  `requestRejected` → `pendingCompanyRequestProvider.clear()` y `go(requestRejected)`;
  `unlinked` → `go(accessRequest)`.
- `_identifyPerson`, camino A con cédula real: si la cédula está en `legalIdentification.people`
  (`AuthorizedPerson.matches`) → `operatorLogin`; si no → `openCheck(CompanyAccountCheck.signIn)`
  (decisión 7). Se quita el comentario de 2026-10-29 que decía que SAREN no decide en el A.

- [ ] **Step 1: Tests del notifier**: `resolveAccessStanding guarda linked`;
  `resolveAccessStanding no escribe si cambio la persona`;
  `linkAndActivate sin linked en el A no llama a joinPerson ni a activateCompany` (verifyNever);
  `linkAndActivate en el B sigue vinculando sin consultar relaciones`;
  `selectPerson borra el accessStanding resuelto` (Review Focus 3).
- [ ] **Step 2: Test de pantalla**: un `Error(NetworkFailure)` muestra el mensaje y «Reintentar»; al
  tocarlo vuelve a llamar a `run` y, con `Success`, llama a `onResolved` (Review Focus 1). Avanzar el
  reloj a pasos fijos, no `pumpAndSettle` (spinner).
- [ ] **Step 3: Tests de rutas** (override de `companyAccessRepositoryProvider` y de
  `legalOnboardingRepositoryProvider` con mocks): tras el login de una cédula real del A,
  `linked → /activacion`; `requestPending → /solicitud/pendiente?rol=Socio` y deja el aviso;
  `requestRejected → /solicitud/rechazada`; `unlinked → /solicitud`; un error no navega
  (Review Focus 1); cédula real fuera de las personas de SAREN → `/su-cuenta?caso=signIn`; dentro →
  `/acceso-personal`; `test_cedula_never_links` sigue en verde.
- [ ] **Step 4: Ver fallar, implementar, `make gen`, ver pasar** (los tres archivos de test).
- [ ] **Step 5: Commit** `feat(onboarding): link and activate only an approved company relation`.

### Task 4: «Solicite acceso» con los cargos del backend

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_access_request_screens.dart`
- Create: `lib/features/onboarding/presentation/requestable_roles_provider.dart`
- Modify: `lib/core/router/company_routes.dart` (`_accessRequestScreen`)
- Test: `test/features/onboarding/presentation/company_access_request_screens_test.dart`,
  `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `CompanyAccessRepository.requestableRoles` y `.requestAccess` (task 2).
- Produces:
  - `requestableRolesProvider` (`@Riverpod(retry: _noAutoRetry)`,
    `Future<List<CatalogOption>>`; lanza `FailureException` ante `Error`).
  - `CompanyAccessRequestScreen` cambia: `roles: AsyncValue<List<CatalogOption>>`,
    `onRetryRoles: VoidCallback`, `onSubmit: Future<String?> Function(CatalogOption role)`. Se borra
    la constante `_roles`. Mientras carga, el selector va deshabilitado; un error muestra el mensaje y
    «Reintentar» (clave `company_access_request_roles_retry`). El resto de la pantalla, igual.
- Ruta `onSubmit`: `AccessRequestSent(role)` → `record(...)` con `role` y
  `go(requestPending, rol=role)`; `AccessRequestAlreadyPending` o `AccessRequestAlreadyAuthorized` →
  `go(accessStanding)` (vuelve a resolver); `Error` → devuelve `failure.message`.

- [ ] **Step 1: Tests de pantalla**: con `AsyncData` de dos cargos, elegir «Socio» y enviar llama a
  `onSubmit` con `code '02'`; con `AsyncLoading` el botón está deshabilitado; con `AsyncError` se ve
  «Reintentar» y llama a `onRetryRoles`; el mensaje que devuelve `onSubmit` se muestra. Mantener los
  tests de 320 px y texto al 160 %.
- [ ] **Step 2: Tests de rutas**: `AccessRequestSent → /solicitud/pendiente?rol=Socio`;
  `AccessRequestAlreadyAuthorized → /solicitud/estado`.
- [ ] **Step 3: Ver fallar, implementar, `make gen`, ver pasar.**
- [ ] **Step 4: Commit** `feat(onboarding): request company access with the backend roles`.

### Task 5: aviso de solicitud pendiente real

**Files:**
- Modify: `lib/core/profile/pending_company_request.dart`
- Test: `test/core/profile/pending_company_request_test.dart`

**Interfaces:**
- Consumes: `relationshipsSourceProvider`, `personDocumentOfRif`, `sentenceCase`, `formatRif`.
- Produces: `PendingCompanyRequestNotifier.build()` observa además `sessionTaxpayerProvider` y
  `sessionLinksProvider`. Si `!AppConfig.useFakeAuth`, la identidad no es `null`, no es persona
  jurídica y `links.isSwitched == false`, dispara (sin esperar) `myRequests([pending])` y, con
  `Success` no vacío, pone la más reciente: `rif: formatRif(company.rif)`, `legalName: company.name`,
  `document: personDocumentOfRif(solicitant.rif) ?? ''`, `role: sentenceCase(role.description)`.
  Un `Error` deja el estado como está. `record` y `clear` siguen igual. Los consumidores
  (`home_screen`, `profile_selector_screen`, `linked_companies_screen`, `app_router`,
  `link_company_screen`) no cambian.

- [ ] **Step 1: Tests**: `carga la pendiente real de la persona`;
  `no consulta con la sesion cambiada a una empresa` (verifyNever, Review Focus 5);
  `no consulta con una identidad de persona juridica`; `un Error deja null`;
  `si ya hay una registrada, la carga no la pisa` (la carga solo escribe si el estado sigue `null`).
- [ ] **Step 2: Ver fallar, implementar, `make gen`, ver pasar.**
- [ ] **Step 3: Commit** `feat(profile): show the real pending company request`.

**Cierre de fase 2:** `make analyze` y `make test`; actualizar
`docs/redesign-v3-flujos-de-prueba.md` con el recorrido real del A; pegar salida y parar. Ezequiel
prueba en el emulador con una cédula y una empresa que él autorice (`join-person` no se deshace).

---

## Fase 3: lado empresa

### Task 6: usuarios y solicitudes de la empresa

**Files:**
- Modify: `lib/features/company/domain/entities/company_access.dart`
- Create: `lib/features/company/domain/company_people_repository.dart`
- Create: `lib/features/company/data/api_company_people_repository.dart`
- Create: `lib/features/company/data/demo_company_people_repository.dart`
- Modify: `lib/features/company/data/company_access_demo.dart` (lo usa el demo)
- Test: `test/features/company/data/api_company_people_repository_test.dart`,
  `test/features/company/data/demo_company_people_repository_test.dart`

**Interfaces:**
- Consumes: `RelationshipsSource` (task 1), `personDocumentOfRif`, `sentenceCase`, `maskDocument`,
  `SessionLinks`.
- Produces:
  - `CompanyMember` suma `rif` (`String?`), `approvedRequestIds` (`List<int>`, default `const []`),
    `hasRegistryRoles` (`bool`, cargos sin solicitud aprobada), `administers` (`bool`) y
    `canChangeRole` (`bool`, default `true`); getter `canRevoke => approvedRequestIds.isNotEmpty`.
    `AccessEntry` suma `requestId` (`int?`). `CompanyAccess.isOnlyAdmin(member)` pasa a contar
    `administers` entre los activos, en vez de comparar con `accessAdminRole`.
  - `abstract interface class CompanyPeopleRepository`:
    `Future<Result<CompanyAccess>> load(String rif)`,
    `Future<Result<void>> approve(AccessEntry request)`,
    `Future<Result<void>> reject(AccessEntry request, {required String reason})`,
    `Future<Result<void>> revoke(CompanyMember member, {required String reason})`.
  - `ApiCompanyPeopleRepository(RelationshipsSource source, {required SessionLinks links})`.
    `load`: `companyRelationships()` (todas las vigentes, decisión 14) agrupadas por
    `rawRif(counterpart.rif)`, omitiendo `rif == null`; una fila por persona con `role` = cargos con
    `sentenceCase` unidos por `', '`, `document = maskDocument(personDocumentOfRif(rif)!)`,
    `since` = `startedOn` más antiguo como `dd/MM/yyyy`, `isSelf = rif == rawRif(links.origin?.rif)`,
    `administers` = algún cargo `01`, `canChangeRole: false`, `approvedRequestIds` = los `requestId`
    de `companyRequests([approved])` cuyo `relationId` está entre los de la persona,
    `hasRegistryRoles` = alguna relación sin solicitud aprobada. `requests` = `companyRequests
    ([pending])` como `AccessEntry` (`id: '$requestId'`, `requestId`, nombre, cédula enmascarada,
    cargo, fecha de `requestedAt`). `invitations: const []`. `revoke` recorre `approvedRequestIds`
    y corta en el primer `Error`.
  - `DemoCompanyPeopleRepository`: el comportamiento simulado actual de `CompanyAccessNotifier`
    (aprobar suma un miembro, rechazar y revocar lo sacan), en memoria por `rif`, con
    `administers = role == accessAdminRole`.
  - `companyPeopleRepositoryProvider` (en `company_notifier.dart`): demo con `USE_FAKE_AUTH`, si no
    `ApiCompanyPeopleRepository(ref.watch(relationshipsSourceProvider), links:
    ref.watch(sessionLinksProvider))`.

- [ ] **Step 1: Tests del real**: `agrupa los cargos de una persona en una fila`;
  `lista tambien las relaciones no autorizadas`; `omite las relaciones sin RIF`;
  `isSelf compara con el RIF de origen sin guiones` (Review Focus 2);
  `administers solo con el cargo 01`; `approvedRequestIds sale del relationId`;
  `hasRegistryRoles con un cargo del padron`; `requests trae las pendientes con requestId`;
  `revoke manda el motivo a cada solicitud aprobada`; `un Error de la carga se devuelve`.
- [ ] **Step 2: Test del demo**: aprobar `sol-elena` la suma a miembros y la saca de solicitudes.
- [ ] **Step 3: Ver fallar, implementar, `make gen`, ver pasar.**
- [ ] **Step 4: Commit** `feat(company): load company people from the relationships API`.

### Task 7: «Personas y accesos» real

**Files:**
- Modify: `lib/features/company/presentation/company_notifier.dart`
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart`
- Test: `test/features/company/presentation/company_people_screens_test.dart`,
  `test/features/profile/presentation/profile_session_stores_test.dart`

**Interfaces:**
- Consumes: `CompanyPeopleRepository` (task 6), `sessionLinksProvider`, `demoHelpersEnabledProvider`.
- Produces:
  - `CompanyAccessNotifier` pasa a `AsyncNotifier<CompanyAccess>` familia por `rif`, con
    `retry: _noAutoRetry`; `build` llama a `load(rif)` y conserva las invitaciones locales.
    `approve(AccessEntry)`, `reject(AccessEntry, {required String reason})`,
    `revoke(CompanyMember, {required String reason})` devuelven `Future<Result<void>>` y recargan al
    terminar (también ante `Error`). `invite`, `cancelInvitation`, `changeRole` y `reset` siguen
    locales.
  - `companyAccessAdminProvider` (`bool`): con `USE_FAKE_AUTH`, el rol simulado es administrador
    (como hoy `_isAdmin`); si no, la empresa activa (`rawRif` del scope) está en
    `sessionLinks.companies` con la relación `'Representante legal'` (decisión 10). Reemplaza
    `_isAdmin` en las tres pantallas.

Cambios de pantalla:
- Usuarios autorizados: carga con `SeniatLoadingView`, error con mensaje y «Reintentar»
  (`ref.invalidate`). Quien no administra ve solo `isSelf`. «Demo: restablecer…» solo con
  `demoHelpersEnabledProvider`.
- Hoja de rechazar: `AppTextField` «Motivo», `maxLines: 3`, `maxLength: 250`, obligatorio (el botón
  se habilita con texto no vacío). Botones deshabilitados mientras se espera (Review Focus 4). Un
  `Error` muestra el mensaje en un toast y la lista recargada.
- Detalle del miembro: «Cambiar rol» solo si `canChangeRole`. «Revocar acceso» abre la confirmación
  con el mismo campo «Motivo» obligatorio; deshabilitado si `!canRevoke` con
  `InfoBanner.warning(message: 'Este acceso viene del registro del SENIAT y no se puede revocar desde
  la app.')`; si `canRevoke && hasRegistryRoles`, al pie de la hoja: `'Los cargos que vienen del
  registro del SENIAT se mantienen.'`. El bloqueo de `isSelf` y del último que administra sigue,
  con el texto `'No puede revocar este acceso: la empresa quedaría sin representante legal.'` en
  modo real.

- [ ] **Step 1: Tests de pantalla** (override de `companyPeopleRepositoryProvider` con mock y de
  `companyAccessAdminProvider`): `rechazar exige motivo` (botón deshabilitado vacío; con texto llama
  a `reject` con ese motivo); `aprobar deshabilita los botones mientras espera` y `un 409 avisa y
  recarga` (Review Focus 4); `quien no administra solo ve su fila y Sin permisos de administracion`;
  `revocar deshabilitado con aviso en un acceso del padron`; `revocar pide motivo y llama a revoke`;
  `no muestra Cambiar rol en un miembro real`; `sin demo no muestra restablecer`. Ajustar
  `profile_session_stores_test.dart` al notifier asíncrono (esperar `.future`). Mantener los tests
  de 320 px y 160 %.
- [ ] **Step 2: Test de `companyAccessAdminProvider`**: `true` con `Representante legal` en la
  empresa activa, `false` con solo `Socio`.
- [ ] **Step 3: Ver fallar, implementar, `make gen`, ver pasar.**
- [ ] **Step 4: Commit** `feat(company): manage company access requests through the API`.

**Cierre de fase 3:** `make analyze` y `make test`; pegar salida y parar.

---

## Fase 4: documentación

### Task 8: docs

**Files:**
- Modify: `docs/features/onboarding.md` (camino A: la tabla de cédulas de prueba pasa a «solo con
  `USE_FAKE_AUTH`», la decisión tras el login, la pantalla de consulta, el guard de
  `linkAndActivate`, los cargos del backend)
- Modify: `docs/features/company.md` («Personas y
  accesos» real, quién administra, revocar)
- Modify: `docs/redesign-v3-backend-gaps.md` (quitar lo que ya no es simulado; dejar invitaciones,
  «Vincular otra empresa» y cambiar rol)
- Modify: `docs/backend-pendientes.md` («Lo que le toca a la app»: Empresas pasa a «integrado,
  falta probar en el emulador»)
- Modify: `docs/redesign-v3-flujos-de-prueba.md` (lado empresa: aprobar, rechazar, revocar)
- Modify: `README.md` solo si cambia el índice de features

- [ ] **Step 1: Actualizar los documentos.**
- [ ] **Step 2: `make analyze` y `make test`**: 0 issues y todo en verde.
- [ ] **Step 3: Commit** `docs: document the company relationships integration`.

**Cierre de fase 4:** pegar la salida y el `git log --oneline` de la rama; parar.
