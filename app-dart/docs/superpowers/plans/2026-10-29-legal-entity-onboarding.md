# Onboarding de persona jurídica con `onboarding/legal` — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Los dos caminos de persona jurídica inscriben (B), vinculan y activan la empresa con los
endpoints `onboarding/legal` de auth-service, después de que la persona entra con su login
personal y completa su propio onboarding. Una cuenta de empresa deja de leer el `onboarding` de
`/me`.

**Architecture:**
- Un repositorio nuevo, `LegalOnboardingRepository`, en `features/onboarding`, envuelve los cinco
  endpoints. Tiene versión real y versión fake para `USE_FAKE_AUTH`.
- `CompanyOnboarding` (el notifier) guarda la identificación de la empresa, la solicitud del
  camino B y el proceso de vincular y activar.
- El router decide cada destino. Las pantallas nuevas reciben callbacks.
- Correo y celular, cuando `join-person` los pide, reusan las rutas del onboarding natural con un
  parámetro de retorno.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3 con codegen, freezed 3.2.5, retrofit/dio y
go_router 17.

**Spec:** [docs/superpowers/specs/2026-10-29-legal-entity-onboarding-design.md](../specs/2026-10-29-legal-entity-onboarding-design.md)

## Global Constraints

- core-backend es solo lectura. Ningún cambio fuera de `app-contribuyente-mobile`.
- Las reglas de CLAUDE.md aplican siempre:
  - `domain` es Dart puro y el mapeo DTO → entity vive en `data`.
  - Las pantallas no navegan.
  - Las clases con `List` se escriben a mano con `@immutable`, no con freezed.
  - `@Riverpod(retry: _noAutoRetry)` en todo provider con I/O.
  - Dartdoc en todo miembro público. `fvm flutter analyze` tiene que dar 0 issues.
- Los POST de `join-person` y de `unregistered/identification-company` llevan
  `RetryInterceptor.noRetryFlag`. `activate-company` lleva `RetryInterceptor.idempotentFlag`.
  `identification-company` lleva `noRetryFlag`, porque cuenta para el tope de 5 por usuario.
- Todas las rutas `onboarding/legal` llevan `AuthInterceptor.skipAuthFlag`. Solo
  `unregistered/identification-company` lleva además `HmacInterceptor.signFlag`.
- Serial de cédula: `V-12345678`, con `identificationCode: "CI"`.
- Textos visibles con acentos. Comentarios en ASCII y en español.
- `join-person` y `activate-company` **nunca** se ejecutan contra dev en un test automático:
  escriben vínculos irreversibles.
- Cada fase termina con `make analyze` y `make test` en verde, la salida real pegada y una parada
  para que Ezequiel revise.

## Review Focus

1. **El `legalSessionToken` vence (30 min) mientras la persona hace su onboarding en el camino A.**
   Se tiene que pedir solo la clave de la empresa y seguir, no empezar de cero. Test en Task 6
   (`reidentifyCompany`) y en Task 8 (ruta de clave).
2. **`join-person` responde `CONFIRM_EMAIL` o `CONFIRM_PHONE`.** Se muestran solo las pantallas
   que faltan y se vuelve a la activación, no al checklist natural. Test en Task 8.
3. **La inscripción termina `RECHAZADA`, o el estado da 404.** Se vuelve al resumen con los datos
   intactos y con el mensaje. Test en Task 11.
4. **Camino B: la razón social de SAREN no aparece antes del login personal.** Test en Task 9.
5. **Una empresa que entra por el login general con el `onboarding` de `/me` en `true`.** Igual va
   al panel: `_onboardingOf` no lo lee. Test en Task 5.

---

## Fase 1 — Datos

### Task 1: Entidades y contrato del repositorio

**Files:**
- Create: `lib/features/onboarding/domain/entities/legal_onboarding.dart`
- Create: `lib/features/onboarding/domain/legal_onboarding_repository.dart`
- Modify: `lib/features/onboarding/domain/entities/saren_company.dart` (agregar `registry`)
- Test: `test/features/onboarding/domain/legal_onboarding_test.dart`

**Interfaces — Produces:**
```dart
// legal_onboarding.dart (Dart puro; @immutable a mano donde hay List)
class LegalIdentification {             // respuesta de identification-company y de COMPLETADA
  const LegalIdentification({required this.token, required this.rif,
    required this.legalName, this.expiresAt, this.people = const []});
  final String token; final String rif /* crudo, J313371661 */;
  final String legalName; final DateTime? expiresAt;
  final List<AuthorizedPerson> people;  // solo informativo
}
sealed class InscriptionStatus {}
final class InscriptionInProgress extends InscriptionStatus {}
final class InscriptionCompleted extends InscriptionStatus { final LegalIdentification identification; }
final class InscriptionRejected extends InscriptionStatus { final String message; }
class PersonLink { final OnboardingSession session; final String companyRif; final String relationType; }
class CompanyActivation { final String companyRif; final int linkedPersons; }
enum CompanySector { privateSector, publicSector, mixedSector } // wire: privado, publico, mixto
@freezed abstract class NewCompanyApplication { // sin colecciones: freezed sirve
  String rif; String legalName; String tradeName; String email;
  CatalogOption? societyType; CatalogOption? companyClass; CatalogOption? registryOffice;
  String registryNumber; String registryVolume; String registryFolio; String registryProtocol;
  DateTime? incorporationDate; FiscalAddress address;
  CatalogOption? activity /* hoja terminal: su code es el CIIU */;
  String activityIdentification; String mainActivity; CompanySector? sector;
  bool get isComplete; // todos los obligatorios de la tabla del spec
}
/// Mensaje con que el backend dice que el legalSessionToken no sirve.
bool isExpiredLegalSession(Failure f); // ValidationFailure o NotFoundFailure cuyo message
                                       // contiene "no es válida o ya venció"

// saren_company.dart
class SarenRegistry { final String? number; final String? volume; final DateTime? date; }
// SarenCompany gana `final SarenRegistry? registry;` (opcional, entra en ==/hashCode)

// legal_onboarding_repository.dart — nunca lanza
abstract interface class LegalOnboardingRepository {
  Future<Result<LegalIdentification>> identifyCompany({required String username, required String password});
  Future<Result<String>> submitNewCompany(NewCompanyApplication application); // token
  Future<Result<InscriptionStatus>> inscriptionStatus(String token);
  Future<Result<PersonLink>> linkPerson({required String token, required IdentityDocument document});
  Future<Result<CompanyActivation>> activateCompany(String token);
}
```

- [ ] **Step 1:** Tests:
  - `isComplete` es `false` con cada obligatorio vacío o en `null` (un caso por campo) y `true` con
    todos llenos. `tradeName` vacío no lo vuelve `false`.
  - `isExpiredLegalSession` reconoce
    `ValidationFailure(message: 'La identificación de la empresa no es válida o ya venció. Comience de nuevo.')`
    y `NotFoundFailure` con el mismo mensaje, y no reconoce `ValidationFailure(message: 'Cédula no encontrada.')`.
- [ ] **Step 2:** `fvm flutter test test/features/onboarding/domain/legal_onboarding_test.dart` → FAIL (no compila).
- [ ] **Step 3:** Implementar los tipos y correr `make gen`.
- [ ] **Step 4:** Mismo comando → PASS.
- [ ] **Step 5:** Commit `feat(onboarding): add legal onboarding entities and repository contract`.

### Task 2: API, DTOs y repositorio real

**Files:**
- Create: `lib/features/onboarding/data/legal_onboarding_api.dart` (retrofit)
- Create: `lib/features/onboarding/data/dtos/legal_onboarding_dtos.dart`
- Create: `lib/features/onboarding/data/legal_onboarding_repository_impl.dart` (`ApiLegalOnboardingRepository`)
- Modify: `lib/features/onboarding/data/saren_mapper.dart` (llenar `registry`: `numdoctomo` → `number`, `tomo` → `volume`, `fechacreacion` → `date`)
- Test: `test/features/onboarding/data/legal_onboarding_repository_impl_test.dart`, `test/features/onboarding/data/saren_mapper_test.dart`

**Interfaces:**
- Consumes: Task 1, más `SarenPersonDto.toEntity()` y `OnboardingSessionDto.toEntity()` (ya existen).
- Produces: `ApiLegalOnboardingRepository(LegalOnboardingApi api)` y
  `NewCompanyRequestDto.fromApplication(NewCompanyApplication)`, cuyo `toJson()` arma el cuerpo
  del spec. La dirección sale de las mismas claves que `FiscalAddressRequestDto`, sin `fiscal`,
  `referencia`, `telefonoPrincipal` ni `correo`. Las fechas van como `AAAA-MM-DD` y `sector` en
  minúsculas.

Rutas, todas con `Accept-Language: es`:
- `POST /api/onboarding/legal/identification-company`
- `POST /api/onboarding/legal/unregistered/identification-company`
- `GET /api/onboarding/legal/unregistered/identification-company/{token}`
- `POST /api/onboarding/legal/join-person`
- `POST /api/onboarding/legal/activate-company`

- [ ] **Step 1:** Tests con mocktail sobre `LegalOnboardingApi`, con las respuestas reales del spec:
  - `identifyCompany` con `{"legalSessionToken":"fOq7…","expiresAt":"2026-10-29T16:43:44.678592801Z","rif":"J313371661","razonSocial":"EXICOL","personas":[]}`
    da `LegalIdentification(rif: 'J313371661', legalName: 'EXICOL', people: [])`.
  - Una persona con `tipoDocumento: null` y `documento: null` mapea sin lanzar.
  - `inscriptionStatus`:
    - `EN_PROCESO` da `InscriptionInProgress`.
    - `COMPLETADA` con `razonSocial: "PRUEBA CAMBIO DE NOMBRE"` da `InscriptionCompleted`, y su
      `identification.token` es el de la respuesta.
    - `RECHAZADA` da `InscriptionRejected(message: 'Ha ocurrido un problema al intentar registrar la empresa en SENIAT.')`.
  - `linkPerson` envía `{"identificationCode":"CI","identificationSerial":"V-17855550"}` y devuelve
    `session.nextStep == OnboardingNextStep.confirmEmail` y `relationType == '06'`.
  - `activateCompany` con `{"companyRif":"J297655948","companyActivated":true,"linkedPersons":2}`
    da `linkedPersons == 2`.
  - `companyActivated: false` da `Error(UnknownFailure)`.
  - Un `DioException` 400 se convierte con `failureFrom`.
  - `NewCompanyRequestDto.toJson()` del ejemplo del spec (RIF `J456789004`, oficina `331`, CIIU
    `6201`, sector privado) es igual al JSON de la colección, sin `obligaciones`.
  - `saren_mapper_test`: la respuesta real de `J-50073378-0` llena `registry.number`, `volume` y
    `date`.
- [ ] **Step 2:** Correr los dos archivos → FAIL.
- [ ] **Step 3:** Implementar y correr `make gen`.
- [ ] **Step 4:** Correr los dos archivos → PASS.
- [ ] **Step 5:** Commit `feat(onboarding): call the onboarding/legal endpoints`.

### Task 3: Fake, providers y test live

**Files:**
- Create: `lib/features/onboarding/data/fake_legal_onboarding_repository.dart`
- Create: `lib/features/onboarding/presentation/legal_onboarding_providers.dart`
- Modify: `lib/features/onboarding/data/registry_repository_impl.dart` (el `FakeRegistryRepository`
  responde `notFound` para el RIF de `CompanyDemoSource.sarenRecord`)
- Test: `test/features/onboarding/data/fake_legal_onboarding_repository_test.dart`, `test/live/legal_onboarding_live_test.dart`

**Interfaces — Produces:** `legalOnboardingRepositoryProvider` (keepAlive y
`retry: _noAutoRetry`). Es fake si `AppConfig.useFakeAuth`.

El fake:
- acepta `FakeAuthRemoteDataSource.demoPendingCompanyUsername` con
  `FakeAuthRemoteDataSource.demoPassword`;
- en la inscripción, devuelve `InscriptionInProgress` la primera consulta y `Completed` la
  segunda;
- en `linkPerson`, devuelve `readyToRegister`;
- `activateCompany` siempre da OK.

- [ ] **Step 1:** Tests del fake:
  - credenciales incorrectas → `NotFoundFailure('Credenciales incorrectas.')`;
  - la secuencia de estado InProgress → Completed;
  - un token desconocido → `NotFoundFailure` con el mensaje de vencido.
- [ ] **Step 2:** Test live con `@Tags(['live'])`. Solo lee:
  - `identifyCompany('exicol', 'User123*')` → `rif == 'J313371661'`;
  - `inscriptionStatus('token-inventado')` → `NotFoundFailure` y `isExpiredLegalSession`;
  - `submitNewCompany` con una solicitud sin RIF ni datos, firmada → `ValidationFailure` (400),
    no 401.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Correr `fvm flutter test test/features/onboarding/data/fake_legal_onboarding_repository_test.dart` → PASS y `make test-live` → PASS. Pegar la salida.
- [ ] **Step 5:** Commit `feat(onboarding): wire the legal onboarding repository`.

### Task 4: Catálogos de la empresa

**Files:**
- Create: `lib/features/onboarding/domain/company_catalog_repository.dart`
- Create: `lib/features/onboarding/data/company_catalog_repository_impl.dart` (sobre `CatalogApi`)
- Modify: `lib/features/onboarding/presentation/legal_onboarding_providers.dart` (`companyCatalogRepositoryProvider`)
- Test: `test/features/onboarding/data/company_catalog_repository_impl_test.dart`

**Interfaces — Produces:**
```dart
abstract interface class CompanyCatalogRepository {
  Future<Result<List<CatalogOption>>> societyTypes();      // tipos-sociedad {personalidad: 3}
  Future<Result<List<CatalogOption>>> companyClasses();    // clases-empresa
  Future<Result<List<CatalogOption>>> registryOffices();   // oficinas-registro
  Future<Result<List<ActivityNode>>> activityGroups();     // grupos-actividad
  Future<Result<List<ActivityNode>>> activityDivisions(String group);   // {grupo}
  Future<Result<List<ActivityNode>>> activityClasses(String division);  // {division}
  Future<Result<List<ActivityNode>>> activities(String activityClass);  // actividades-economicas {clase}
}
class ActivityNode { final CatalogOption option; final bool terminal; } // en legal_onboarding.dart
```

- [ ] **Step 1:** Tests con mock de `CatalogApi`:
  - cada método pide el `tipo` y los `parents` indicados en el bloque de arriba;
  - `terminal: null` se lee como `false`;
  - las respuestas reales de dev mapean así: `clases-actividad?division=60` da `6010` terminal y
    `602` no terminal.
- [ ] **Step 2:** FAIL → implementar → PASS.
- [ ] **Step 3:** Commit `feat(onboarding): add company registration catalogs`.

**Parada de fase 1.** Correr `make analyze`, `make test` y `make test-live`, pegar la salida y
esperar la revisión.

---

## Fase 2 — La regla de la sesión de empresa

### Task 5: `_onboardingOf` ignora el `onboarding` de una empresa

**Files:**
- Modify: `lib/features/auth/presentation/auth_notifier.dart:134-156`
- Modify: `lib/core/router/onboarding_routes.dart:452` (`enterCompanyHome`: quitar `saveOnboardingCompleted`)
- Test: `test/features/auth/presentation/auth_notifier_test.dart`, `test/core/router/app_router_test.dart`

Regla:
- Cuenta J/G sin origen → `OnboardingRequirement.company`, siempre, sin leer `hasCompletedOnboarding`
  ni la marca local.
- Cuenta J/G con origen (`links.isSwitched`) → `none`.
- Persona natural → igual que hoy.

- [ ] **Step 1:** Tests:
  - empresa con `onboarding: true` y sin origen → `company`;
  - empresa con marca local y sin origen → `company`;
  - empresa con origen → `none`;
  - persona con `onboarding: false` y marca local → `none` (no cambia).
  - En `app_router_test`: el login de empresa con `onboarding: true` termina en
    `/activate/juridica/existing/panel`.
- [ ] **Step 2:** FAIL → implementar → PASS.
- [ ] **Step 3:** Actualizar los tests existentes que esperaban que la marca local valiera en
  sesiones de switch de empresa, o que una empresa con `onboarding: true` fuera al Inicio. Después,
  `make test` → PASS.
- [ ] **Step 4:** Commit `feat(auth): stop reading the onboarding flag for company accounts`.

**Parada de fase 2.**

---

## Fase 3 — Camino A

### Task 6: Estado y acciones de la activación en `CompanyOnboarding`

**Files:**
- Modify: `lib/features/onboarding/domain/entities/company.dart` (`CompanyOnboardingData`)
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Test: `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`

**Interfaces — Produces:**
```dart
// CompanyOnboardingData gana:
LegalIdentification? legalIdentification; // != null => es una activacion (A tras credenciales, B tras COMPLETADA)
String? companyUsername;                  // solo A; la clave no se guarda
String? linkedWithToken;                  // token con el que ya se llamo join-person
NewCompanyApplication? application;       // solo B
// (LegalIdentification tiene List: CompanyOnboardingData ya es freezed y LegalIdentification
//  es un objeto, no una coleccion; freezed lo acepta)

sealed class ActivationOutcome {}
final class ActivationDone extends ActivationOutcome { final CompanyActivation activation; }
final class ActivationNeedsContacts extends ActivationOutcome { final OnboardingSession session; }
final class ActivationTokenExpired extends ActivationOutcome {}
final class ActivationFailed extends ActivationOutcome { final Failure failure; }

// CompanyOnboarding:
Future<Result<LegalIdentification>> identifyCompany({required String username, required String password});
Future<Result<void>> reidentifyCompany(String password);       // usa companyUsername; limpia linkedWithToken
Future<ActivationOutcome> linkAndActivate();                   // ver abajo
bool get isActivation;                                         // legalIdentification != null
```

`linkAndActivate()`:
1. Si `linkedWithToken != token`, llama a `linkPerson` con la cédula de `person`. Si la respuesta
   trae `nextStep != readyToRegister`, devuelve `ActivationNeedsContacts`. Si no, guarda
   `linkedWithToken`.
2. Llama a `activateCompany`.
3. En cualquiera de los dos pasos, si `isExpiredLegalSession(failure)`, devuelve
   `ActivationTokenExpired`.
4. Si `activateCompany` responde 400 «Hay personas vinculadas que no han confirmado…», limpia
   `linkedWithToken` y vuelve a llamar a `linkPerson` una sola vez. La sesión que devuelve trae el
   `nextStep` real, y se devuelve `ActivationNeedsContacts`.

- [ ] **Step 1:** Tests con repositorio mockeado:
  - `identifyCompany` OK guarda `legalIdentification` y `companyUsername`, y **no** guarda la
    clave (ningún campo del estado contiene la clave del test);
  - `linkAndActivate` con `readyToRegister` → `ActivationDone` y `linkPerson` llamado una vez;
  - repetir `linkAndActivate` con el mismo token no vuelve a llamar a `linkPerson`;
  - `confirmEmail` → `ActivationNeedsContacts` y no se llama a `activateCompany`;
  - 400 «…no es válida o ya venció» en `linkPerson` → `ActivationTokenExpired`, y lo mismo en
    `activateCompany`;
  - 503 → `ActivationFailed`;
  - 400 «Hay personas vinculadas que no han confirmado su correo y su celular.» en
    `activateCompany` → un segundo `linkPerson`, y si trae `confirmPhone`, `ActivationNeedsContacts`;
  - `reidentifyCompany('x')` llama a `identifyCompany(username: <guardado>, password: 'x')`,
    reemplaza el token y limpia `linkedWithToken`.
- [ ] **Step 2:** FAIL → implementar → `make gen` → PASS.
- [ ] **Step 3:** Commit `feat(onboarding): link and activate a company from the company flow`.

### Task 7: El onboarding natural sabe que después viene la empresa

**Files:**
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart` (campo `CompanySituation? companyActivation`)
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart:148` (`startAsCompanyOperator`) y método nuevo `adoptLegalSession`
- Modify: `lib/core/router/onboarding_routes.dart` (`_successScreen` onGoHome; `_afterEmailVerified`, `_afterPhoneVerified` y `_reopenSession` con el parámetro de retorno)
- Modify: `lib/core/router/company_routes.dart`: **solo las constantes** `linkConfirm`,
  `activation` y `companyData`, porque esta task las referencia. Sus `GoRoute` se registran en las
  Tasks 8 y 10.
- Test: `test/features/onboarding/presentation/onboarding_notifier_test.dart`. Las rutas de esta
  task se prueban de punta a punta en la Task 8, que es cuando existen sus destinos.

**Interfaces — Produces:**
```dart
void startAsCompanyOperator({required String? companyRif, CompanySituation? companyActivation,
                             IdentityDocument? document, bool? verified});
void adoptLegalSession(OnboardingSession session); // pone onboardingSession y precarga email/phone con session.*.value
abstract final class OnboardingRoutes { static const companyActivationParam = 'activacionEmpresa'; }
// valor del param: CompanySituation.urlSegment
```

Comportamiento de las rutas:
- Pantalla de éxito: si `companyActivation != null` y hay sesión, hace `go` a
  `CompanyRoutes.pathFor(existingUser ? linkConfirm : companyData, companyActivation)`. Va antes
  de mirar `switchToCompanyRif`.
- Con `?activacionEmpresa=<seg>`:
  - después del correo verificado, va al celular (conservando el parámetro);
  - después del celular verificado, hace `go` a
    `CompanyRoutes.pathFor(CompanyRoutes.activation, fromUrlSegment(seg))`;
  - si la sesión vence, hace `go` a `CompanyRoutes.pathFor(CompanyRoutes.linkConfirm, …)` en lugar
    de reabrir la sesión con captcha.

- [ ] **Step 1:** Tests:
  - `startAsCompanyOperator(companyActivation: newRif)` lo deja en el estado;
  - `adoptLegalSession` precarga `email.value` desde `session.email.value` y deja
    `onboardingSession` con ese token;
  - `reset()` borra `companyActivation`;
  - sin el parámetro, las rutas naturales siguen igual: `make test` pasa sin tocar los tests de
    `onboarding_routes_test.dart`.
- [ ] **Step 2:** FAIL → implementar → `make gen` → PASS.
- [ ] **Step 3:** Commit `feat(onboarding): continue to the company after the operator's onboarding`.

### Task 8: Rutas y pantallas del camino A

**Files:**
- Create: `lib/features/onboarding/presentation/screens/company_credentials_screen.dart` (usuario y clave, sin captcha; también se usa en el modo «solo clave»)
- Create: `lib/features/onboarding/presentation/screens/company_link_screens.dart` (`CompanyLinkConfirmScreen`, `CompanyActivationScreen`)
- Create: `lib/features/onboarding/presentation/screens/company_activated_screen.dart` (recuperada de `92f4aec^`, ajustada al spec §5)
- Modify: `lib/core/router/company_routes.dart`
- Modify: `lib/features/onboarding/presentation/screens/company_panel_screen.dart` (solo si hace falta mostrar `people` como información sin filtrar)
- Test: `test/core/router/company_routes_test.dart`, `test/features/onboarding/presentation/company_screens_test.dart`

**Interfaces:**
- Consumes: Tasks 6 y 7.
- Produces, en `CompanyRoutes`:
  - `linkConfirm = '$_flow/vincular'`
  - `activation = '$_flow/activacion'`
  - `activated = '$_flow/activada'`
  - `companyPassword = '$_flow/acceso-empresa/clave'`
  - `login` cambia su builder a `CompanyCredentialsScreen`.

```dart
CompanyCredentialsScreen({required Future<String?> Function(String username, String password) onSubmit,
  String? fixedUsername /* modo "solo clave" */, VoidCallback? onBack})   // devuelve el mensaje de error o null
CompanyLinkConfirmScreen({required String legalName, required String rif, required String document,
  required VoidCallback onConfirm, VoidCallback? onBack})
CompanyActivationScreen({required Future<ActivationOutcome> Function() run,
  required ValueChanged<ActivationOutcome> onOutcome})   // spinner; ActivationFailed muestra mensaje y "Reintentar"
CompanyActivatedScreen({required String legalName, required String rif, required String activatedBy,
  required VoidCallback onContinue})   // boton 'Ir a la empresa', key 'company_activated_continue'
```

Textos que fija el spec:
- Confirmación: `Vas a asociar a $document con $legalName ante el SENIAT. No se puede deshacer.`
- Botón de la confirmación: `Asociar y activar`.
- Éxito: `¡Empresa activada!` y la fila `Activado por`. Sin las filas «Fecha» ni «Expediente».

Mapa de navegación del camino A:
1. **`login` (credenciales):** `identifyCompany`; si sale bien, `push` al panel.
2. **Panel en modo activación** (`isActivation`): `people = legalIdentification.people`, solo como
   información. `resolveUnlistedIdentity` acepta cualquier cédula. `showDemoHint: false`.
3. **`operatorLogin`:**
   - En modo activación usa `requireAssociation: false`. Sin activación, queda como hoy: login de
     empresa del login general con `true`.
   - Si la persona ya tiene su onboarding (`none`) y es activación, `push` a `linkConfirm`.
   - Si lo tiene pendiente y es activación, `startAsCompanyOperator(companyRif: null, companyActivation: situation, …)`
     y `go` al lookup natural.
4. **`linkConfirm`:** `go` a `activation`.
5. **`activation`, según el resultado:**
   - `Done` → `go` a `activated`.
   - `NeedsContacts(s)` → `adoptLegalSession(s)` y `go` a la pantalla natural de correo, o a la de
     celular si `s.nextStep == confirmPhone`, con `?activacionEmpresa=existing`.
   - `TokenExpired` → `go` a `companyPassword`.
   - `Failed` → se queda en la pantalla.
6. **`companyPassword`:** `reidentifyCompany`; si sale bien, `go` a `activation`.
7. **`activated`:** `enterCompanyHome(context, ref, legalIdentification.rif)`. `activatedBy` es el
   `displayName` de `sessionTaxpayerProvider`.

- [ ] **Step 1:** Tests de ruta, con fakes, de punta a punta:
  - credenciales → panel → cédula → login personal con onboarding hecho → confirmación →
    activación → «¡Empresa activada!» → Inicio con `profileSwitchProvider.select` llamado con el
    RIF de la empresa;
  - con onboarding pendiente: el checklist natural, y al terminar, `…/juridica/existing/vincular`;
  - `NeedsContacts(confirmPhone)` abre la pantalla de celular con `?activacionEmpresa=existing`,
    y al verificarlo se vuelve a `…/juridica/existing/activacion`;
  - credenciales con 404 «Credenciales incorrectas.» muestran ese texto y vacían la clave; con 400
    «La cuenta no corresponde a una persona jurídica.» muestran
    `Esta cuenta no es la de la empresa. Ingresa con el usuario y la clave propios de la empresa, no con los de un representante.`;
  - `TokenExpired` abre la de clave con el usuario fijo, y al enviarla se vuelve a `activacion`;
  - el login de empresa del login general (sin `legalIdentification`) sigue exigiendo la
    asociación: un test existente que la rechaza sigue pasando.
- [ ] **Step 2:** Tests de pantalla:
  - la confirmación muestra el texto exacto;
  - `CompanyActivatedScreen` no muestra «Fecha» ni «Expediente»;
  - las tres pantallas nuevas pasan el grupo `responsive` (`textScaleFactor` 1.6, 320 px y
    `expectListsClearNavigationBar`).
- [ ] **Step 3:** FAIL → implementar → PASS.
- [ ] **Step 4:** Borrar lo que quedó sin uso: el `gate` de `personalAccountMessage` en el viejo
  `_loginScreen` y la constante, si ya no se referencia. Después, `make analyze` → 0 issues.
- [ ] **Step 5:** Commit `feat(onboarding): activate an existing company through onboarding/legal`.

**Parada de fase 3.** Además de los tests, recorrer el camino A en el simulador con
`USE_FAKE_AUTH` y pasar capturas a Ezequiel (ver la memoria del simulador). No se activa nada
real.

---

## Fase 4 — Camino B

### Task 9: Panel sin datos de la empresa y chequeo del padrón

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_panel_screen.dart` (parámetro `bool revealCompany = true`)
- Modify: `lib/core/router/company_routes.dart` (`_panelScreen`, `_operatorLoginScreen` para B; ruta nueva `alreadyRegistered = '$_flow/empresa/inscrita'`)
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart` (`Future<bool> isCompanyRegistered()` sobre `registryRepositoryProvider.searchByRif`)
- Test: `test/features/onboarding/presentation/company_screens_test.dart`, `test/core/router/company_routes_test.dart`, `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`

Comportamiento:
- Panel del B con `revealCompany: false`: el encabezado muestra solo el RIF escrito, con
  `formatRif`.
- `isCompanyRegistered()` devuelve `true` solo con `RegisteredTaxpayer`. Si falla, devuelve
  `false`: no bloquea, porque el 400 de la inscripción hace de respaldo.
- En `operatorLogin` del B, después de aceptar la cuenta: si la empresa está registrada, `go` a
  `alreadyRegistered`. Esa pantalla es un `ResultPanel` con el botón
  `Ir a «La empresa ya tiene usuario SENIAT»`, que hace `go` a
  `CompanyRoutes.pathFor(login, existingUser)`. Si no está registrada:
  - onboarding hecho → `go` a `companyData`;
  - pendiente → `startAsCompanyOperator(companyActivation: newRif)` y lookup natural.
- `loadCompanyFromSaren` también siembra `application` con
  `NewCompanyApplication(rif, legalName, registryNumber, registryVolume, incorporationDate)` desde
  `SarenCompany.registry`.

- [ ] **Step 1:** Tests:
  - en el B, el panel **no** muestra `CompanyDemoSource.sarenRecord.profile.legalName`
    (`findsNothing`) y sí el RIF;
  - en el A, la muestra igual que hoy;
  - `isCompanyRegistered` con `registered` da `true`, con `notFound` da `false` y con un error da
    `false`;
  - ruta: B con empresa registrada termina en `…/rif/empresa/inscrita`.
- [ ] **Step 2:** FAIL → implementar → PASS.
- [ ] **Step 3:** Commit `feat(onboarding): hide the company until the person is validated on path B`.

### Task 10: Formulario de la empresa

**Files:**
- Create: `lib/features/onboarding/presentation/screens/company_data_screen.dart` (datos y registro mercantil)
- Create: `lib/features/onboarding/presentation/screens/company_activity_screen.dart` (árbol CIIU, identificación, actividad principal y sector)
- Create: `lib/features/onboarding/presentation/screens/company_summary_screen.dart`
- Modify: `lib/core/router/company_routes.dart`. Rutas nuevas:
  - `companyData = '$_flow/empresa/datos'`
  - `companyAddress = '$_flow/empresa/direccion'`, que reusa `AddressFormScreen` con `showsStep: false`
  - `companyActivity = '$_flow/empresa/actividad'`
  - `companySummary = '$_flow/empresa/resumen'`
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart` (`void updateApplication(NewCompanyApplication Function(NewCompanyApplication) update)`)
- Test: `test/features/onboarding/presentation/company_form_screens_test.dart`

Reglas del formulario:
- Campos obligatorios y límites:
  - `identificacion` y `actividadPrincipal`: hasta 160 caracteres;
  - `protocolo`: texto libre, hasta 20;
  - `correo`: validación de formato. No se precarga.
- `CompanyActivityScreen` encadena `CatalogSelectField`: grupo → división → clase, y actividad
  solo si la clase elegida no es terminal. El CIIU es el `code` del nodo terminal elegido. Cambiar
  un nivel borra los de abajo.
- El resumen muestra todo con las etiquetas (no los códigos) y tiene un botón por sección para
  volver a editar. El botón principal es `Inscribir empresa`, habilitado solo si
  `application.isComplete`.

- [ ] **Step 1:** Tests:
  - los datos precargados de SAREN aparecen editables;
  - el campo de oficina arranca vacío aunque SAREN traiga `oficina`;
  - elegir la clase `6010` (terminal) no muestra el selector de actividad, y elegir `602` lo
    muestra;
  - con `identificacion` de 161 caracteres no avanza;
  - el resumen deshabilita «Inscribir empresa» si falta el sector;
  - grupo `responsive` en las tres pantallas.
- [ ] **Step 2:** FAIL → implementar → PASS.
- [ ] **Step 3:** Commit `feat(onboarding): collect the new company's registration data`.

### Task 11: Inscripción y espera

**Files:**
- Create: `lib/features/onboarding/presentation/screens/company_inscription_screen.dart`
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Modify: `lib/core/router/company_routes.dart` (`inscription = '$_flow/empresa/inscripcion'`)
- Test: `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`, `test/core/router/company_routes_test.dart`

**Interfaces — Produces:**
```dart
sealed class InscriptionOutcome {}
final class InscriptionDone extends InscriptionOutcome {}            // legalIdentification quedo cargada
final class InscriptionBackToSummary extends InscriptionOutcome { final String message; }
final class InscriptionCompanyExists extends InscriptionOutcome {}   // 400 "La empresa existe..."
Future<InscriptionOutcome> inscribeCompany({Duration interval = const Duration(seconds: 2),
                                            Duration timeout = const Duration(minutes: 3)});
```

Casos de `inscribeCompany`:
- `submitNewCompany` y después `inscriptionStatus` cada `interval`.
- Si responde `Completed`, carga `legalIdentification` y limpia `linkedWithToken`.
- Si responde `Rejected(m)`, devuelve `BackToSummary(m)`.
- Un 404 o un vencido da `BackToSummary('La inscripción venció. Envíala de nuevo.')`.
- Un 400 cuyo mensaje empieza con `La empresa existe` da `CompanyExists`.
- Un 409 da `BackToSummary('Ya hay una inscripción en curso para este RIF. Espera unos minutos.')`.
- Pasar el `timeout` da `BackToSummary('La inscripción está tardando más de lo normal. Intenta de nuevo en unos minutos.')`.

Navegación:
- La pantalla de espera dice «Inscribiendo la empresa…» y no tiene flecha atrás.
- `Done` → `go` a `linkConfirm`. Desde ahí sigue el tramo de la Task 8 con `situation = newRif`.
  Un `TokenExpired` en el B hace `go` a `companySummary` con el mensaje de vencido.
- `BackToSummary` → `go` al resumen con el mensaje en un `AppErrorBanner`. Los datos quedan como
  estaban.
- `CompanyExists` → `go` a `alreadyRegistered`.

- [ ] **Step 1:** Tests del notifier con un reloj controlado (`interval: Duration.zero`):
  - la secuencia InProgress, InProgress, Completed → `Done`, con `legalIdentification.rif` igual
    al de la solicitud;
  - `Rejected` → mensaje del backend;
  - 400 «La empresa existe…» → `CompanyExists`;
  - 409 → el mensaje de arriba;
  - el `timeout` → el mensaje de arriba;
  - `application` sigue igual después de cada fallo.
- [ ] **Step 2:** Test de ruta del B de punta a punta con fakes: RIF → panel → login → formulario →
  resumen → inscripción → confirmación → activación → «¡Empresa activada!» → Inicio y cambio.
  Usar pasos fijos de `pump`, no `pumpAndSettle` (hay spinner).
- [ ] **Step 3:** FAIL → implementar → PASS.
- [ ] **Step 4:** Commit `feat(onboarding): register a new company and activate it`.

**Parada de fase 4.** Hacer el recorrido del B en el simulador con `USE_FAKE_AUTH` y pasar las
capturas. Si Ezequiel da una cédula y un RIF de prueba, hacer una corrida real en dev solo con su
autorización explícita, porque escribe vínculos irreversibles.

---

## Fase 5 — Documentación y cierre

### Task 12: Docs, limpieza y CI

**Files:**
- Modify: `docs/features/onboarding.md` (reescribir «Persona jurídica»: los dos caminos, la regla de la sección 7 y las dependencias de backend), `docs/backend-api.md` (los cinco endpoints, con verificación del 2026-10-29), `README.md` (índice), `lib/features/onboarding/domain/entities/company.dart` (`CompanySituation.newRif.requirements`, si cambia el texto)
- Modify: el código muerto que quede: `CompanyDemoSource` y lo que solo usaba el viejo final del B.

- [ ] **Step 1:** Escribir la documentación. Cada decisión del spec que se tomó en la
  implementación va con su fecha.
- [ ] **Step 2:** `grep -rnE "'[^']*(sesion|contrasena|conexion|inscripcion|activacion)" lib` → sin
  textos visibles sin acento.
- [ ] **Step 3:** `make ci` → todo en verde. Pegar la salida.
- [ ] **Step 4:** Commit `docs(onboarding): document the legal entity onboarding`.

**Parada final.** Revisar la rama completa y decidir cómo se integra a `dev`.
