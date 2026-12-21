# «Activa tu cuenta» según SeniatApp 3: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Terminar «Activa tu cuenta» como lo trae SeniatApp 3: después del rostro, la pantalla «Tu cuenta» con el caso; los pasos en el orden del diseño (correo, teléfono, domicilio y clave); y el final «Tu cuenta está activa», tanto en la reactivación como en «Soy nuevo».

**Architecture:** La entrada con la cédula y el reparto ya están en `dev` (fases 1 y 2 del plan anterior, hasta `58996c61`, subidas en `2edfc137`). Este plan agrega una vista compartida en `core/widgets` («Tu cuenta») y reordena los dos recorridos que ya existen, sin tocar sus servicios. Lo que espera a backend (B-34, B-35 y B-36) va al final, sin detalle.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, freezed 3, go_router 17, mocktail.

**Spec:** `../diseños/SeniatApp 3/CAMBIOS.md`, punto 1, y `src/app/v3/grupos/activar.tsx` (ZIP del 27/11, commit `f543c03`). Fuente única desde el 2026-11-30. Su `activar.tsx` es idéntico al del ZIP del 26/11. Los textos exactos están en `SeniatApp - Cambios de textos desde el ZIP del 21-11 (27-11).xlsx`.

**Reemplaza a:** `2026-11-27-activate-account.md`. Sus fases 1 y 2 están hechas; su ledger sigue en `.superpowers/sdd/2026-11-27-activate-account/progress.md`.

## Global Constraints

- **Fuera de este plan:** los accesos rápidos del ingreso (punto 2 del CAMBIOS). Los ajustan Guillermo y Theo (Ezequiel, 2026-11-30). No tocar `LinkedLoginCard`, `PhoneLinkService`, `/vincular-telefono` ni Perfil › Seguridad.
- Nada del caso (nombre, usuario, empresas) se muestra antes del rostro.
- Las empresas en «Tu cuenta» y en el final esperan a B-35. Hasta entonces no se pintan, porque no se simula nada ([[no-demo-data-in-app]]). Cuando lleguen, se muestra el estado real: una empresa sin activar no dice «Vinculada».
- Domicilio antes de la clave para quien tenía usuario: espera a B-36. Hasta entonces va después de la clave, como hoy.
- Datos personales de «Soy nuevo»: se piden **solo** si el registro responde que al SAIME le falta un campo.
- La revisión de «Soy nuevo» (`InformationReviewScreen`) sale del recorrido: el diseño va del domicilio a la clave. La pantalla queda para los caminos de empresa que la usan.
- La nacionalidad de una cédula `E` se sigue pidiendo antes del domicilio: el registro la exige.
- Encabezado de los dos recorridos: `ProcessStep(name: 'Activa tu cuenta', step: n, total: 5)`, numerado en el orden en que se ve. En «Soy nuevo»: 1 «Tu cuenta», 2 correo, 3 teléfono, 4 domicilio (y nacionalidad o datos personales si aparecen) y 5 clave. En la reactivación: 1 «Tu cuenta», 2 correo, 3 teléfono, 4 clave y 5 domicilio (hasta B-36).
- Reglas de CLAUDE.md: textos con acentos, nada de colores ni tamaños literales, las pantallas no navegan solas, dartdoc en todo miembro público, `make gen` si se toca un notifier o un freezed, y `make ci` en verde antes de cada commit. **Correr `fvm flutter analyze` antes de `git commit`**: el hook rechaza las líneas de más de 80 caracteres.
- Trabajo por fases: al cerrar cada fase, `make ci` con la salida real y parar a revisar con Ezequiel.

## Review Focus

1. **SAIME sin nombre:** `fullName` puede llegar en `null` en las dos identidades. Lo esperado: «Encontramos tu cuenta» y «Vamos a crear tu cuenta», sin «null,» ni coma suelta. Tests `title without name` (Task 3.1).
2. **Persona nueva con cédula `E`:** pasa por la nacionalidad antes del domicilio y no ve la revisión. Test `foreign new person goes nationality then address then password` (Task 3.3).
3. **Al SAIME le falta un dato:** el domicilio no se pierde, se pide solo el dato que falta y se reenvía el mismo domicilio. Test `missing personal data asks for it and resubmits the same address` (Task 3.3).
4. **RIF sin cuenta** (`rif_without_account` al registrar): sigue directo a la clave, como hoy, sin datos personales. Test `rif without account goes to password` (Task 3.3).
5. **Recuperar mis datos no cambia:** la vista «Tu cuenta» es solo de la reactivación. «Recuperar mis datos» y el modo empresa siguen con `RecoveredDataScreen`. Test `recovery still shows recovered data` (Task 3.2).

---

## Fase 3 · «Tu cuenta» y el orden de los pasos

### Task 3.1: Vista compartida «Tu cuenta»

**Files:**
- Create: `lib/core/widgets/activation_case_view.dart` (en `core` porque la usan dos features)
- Test: `test/core/widgets/activation_case_view_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ActivationCaseView extends StatelessWidget {
    const ActivationCaseView({
      required this.process,    // ProcessStep 'Activa tu cuenta', paso 1 de 5
      required this.onContinue,
      this.firstName,           // puede faltar
      this.username,            // con valor: tenía usuario del portal
      this.onBack,
      super.key,
    });
    final ProcessStep process;
    final VoidCallback onContinue;
    final String? firstName;
    final String? username;
    final VoidCallback? onBack;
  }
  ```

Textos (`activar.tsx`, `Cuenta`). Llamamos «tenía usuario» al caso con `username` presente:
- Título, si tenía usuario: `'$firstName, encontramos tu cuenta'`; sin nombre, `Encontramos tu cuenta`. Si es nueva: `'$firstName, vamos a crear tu cuenta'`; sin nombre, `Vamos a crear tu cuenta`. Del nombre se usa solo la primera palabra, con mayúscula inicial y el resto en minúsculas (el SAIME manda «MARIANA SALAS»).
- Subtítulo, si tenía usuario: `Ya tenías usuario en el portal. Lo conservas y creas tu clave nueva.` Si es nueva: `Es tu primera vez en el SENIAT en línea. Te toma pocos minutos.`
- Si tenía usuario: `CredentialCard(value: username, label: 'Tu usuario', note: 'Es el mismo de siempre.')`.
- Sección `Lo que sigue`, como `GroupedList` de `ListRow`:
  - `mail`, `Correo y teléfono` — si tenía usuario: `Confirmas que siguen siendo tuyos con un código.`; si es nueva: `Los verificas con un código.`
  - `mapPin`, `Domicilio fiscal` — `Lo confirmas o lo corriges.` / `Escribes dónde vives o trabajas.`
  - `keyRound`, `Clave nueva` (si tenía usuario) o `Usuario y clave` (si es nueva), con `Sirven en la app y en el portal web.`
- Botón `Continuar` con flecha en una `BottomActionBar`.
- Sin sección de empresas hasta B-35.

- [ ] **Step 1:** Tests:
  - `portal case shows username and Clave nueva`
  - `new case shows Usuario y clave without credential`
  - `title without name` (los dos casos)
  - `uses only the first name in title case` (`'MARIANA SALAS'` → `Mariana, …`)
  - `survives text scale 1.6 at 320 px`
- [ ] **Step 2:** `fvm flutter test test/core/widgets/activation_case_view_test.dart`. Expected: FAIL, porque la clase no existe.
- [ ] **Step 3:** Implementa la vista con `ProcessScaffold.at` (mira `RecoveredDataScreen` para la estructura).
- [ ] **Step 4:** Corre el mismo test. Expected: PASS.
- [ ] **Step 5:** `fvm flutter analyze` sin observaciones y commit `feat(core): add the shared Tu cuenta activation view`.

### Task 3.2: Reactivación con «Tu cuenta», el encabezado y los textos del diseño

**Files:**
- Modify: `lib/core/router/account_recovery_routes.dart`:
  - `_reactivateProcess` pasa a `ProcessStep(name: 'Activa tu cuenta', step: 1, total: 5)`. La reactivación ya no tiene intro ni escaneo cuando entra desde la cédula; el rostro sigue sin número propio en el encabezado.
  - En `_dataScreen`: con `flow.reactivating`, sin `company` y sin `pending`, monta `ActivationCaseView(firstName: person.fullName, username: person.username)`, y `Continuar` llama a `_continueSequence`. En los demás modos sigue `RecoveredDataScreen`.
  - Clave: título `Crea tu clave nueva`, subtítulo `Desde ahora entras con ella en la app y en el portal web.`, botón `Guardar mi clave`. Solo en la reactivación; «Recuperar mis datos» conserva sus textos.
  - Final (`_doneScreen`, `RecoverDataDoneScreen`) en la reactivación:
    - Título `Tu cuenta está activa` y mensaje `$firstName, ya entras en la app y en el portal web con tu usuario y tu clave.`
    - Credencial `Tu usuario` con la nota `Úsalo con tu clave en la app y en el portal web.`
    - Logros `Identidad confirmada`, `Correo y teléfono verificados`, `Domicilio fiscal confirmado` y `Clave nueva creada`, y el botón `Ir al inicio`.
    - Si `RecoverDataDoneScreen` no admite esos textos, se le agregan parámetros con los de hoy por defecto.
- Test: `test/core/router/account_recovery_routes_test.dart` (usa `_activate` y `_toData(reactivating: true)`)

**Interfaces:**
- Consumes: `ActivationCaseView` (Task 3.1). `RecoveredPerson.fullName` es `String` y `RecoveredPerson.username` es `String?`.

- [ ] **Step 1:** Tests:
  - `reactivation shows Tu cuenta after liveness` (título `Ana, encontramos tu cuenta` con `FakeReactivationRepository.person`, y `Paso 1 de 5`)
  - `recovery still shows recovered data`
  - `password step uses Guardar mi clave`
  - `done screen says Tu cuenta está activa`
  - Ajustar los tests de `_toData` que esperaban `Paso 2 de 6` y `Hola Ana`.
- [ ] **Step 2:** `fvm flutter test test/core/router/account_recovery_routes_test.dart`. Expected: FAIL en los nuevos.
- [ ] **Step 3:** Implementa.
- [ ] **Step 4:** Corre el mismo test. Expected: PASS.
- [ ] **Step 5:** Docs: `docs/features/recovery.md`, sección de la reactivación. Después analyze y commit `feat(recovery): present reactivation as Activa tu cuenta`.

### Task 3.3: «Soy nuevo»: «Tu cuenta», datos personales solo si faltan, sin revisión

**Files:**
- Modify: `lib/features/onboarding/domain/new_person_repository.dart`: variante nueva `NewPersonRegistrationMissingPersonalData(String field)` de `NewPersonRegistration`.
- Modify: `lib/features/onboarding/data/process_errors.dart`: constante `personalFieldRequired = 'su verificacion de identidad no lo incluye'`. Es la clave `onboarding.new_person.field_required` de auth-service (`messages.properties:149`), que llega sin `code`; el campo va entre comillas en el texto.
- Modify: `lib/features/onboarding/data/new_person_repository_impl.dart:124-150`: un 400 cuyo texto contiene esa constante se devuelve como `Success(NewPersonRegistrationMissingPersonalData(field))`, con el campo sacado de entre las comillas.
- Modify: `lib/features/onboarding/domain/entities/onboarding_data.dart`: campo `String? missingPersonalField`, y `make gen`.
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart`:
  - `_registerNewPerson` deja `missingPersonalField` ante la variante nueva, devuelve `Success` y no marca `addressConfirmed`.
  - Getter `bool get needsPersonalData`.
- Modify: `lib/core/router/onboarding_routes.dart`:
  - Ruta nueva `OnboardingRoutes.account` (`$_existing/account`), con `ActivationCaseView` sin usuario y `firstName` de `state.identity?.fullName`. Se empuja después de la identidad confirmada de «Soy nuevo» (donde hoy sigue el correo), y su `Continuar` lleva al correo.
  - Después del teléfono (línea ~1292): la nacionalidad si la cédula es `E`, y si no, el domicilio. Ya no van a `personalData`.
  - `onConfirmed` del domicilio:
    - `hasRifWithoutAccount` → clave, como hoy.
    - `needsPersonalData` → `personalData`.
    - En otro caso → clave (`OnboardingRoutes.credentials`), sin pasar por la revisión.
  - `onContinue` de `personalData`, cuando vino del domicilio: `setPersonalData`, `submitAddress()` con el mismo domicilio y, si sale bien, la clave. Si falla, `showAppToastIn` con el mensaje.
  - `_newAccountProcess` pasa a `ProcessStep(name: 'Activa tu cuenta', step: 1, total: 5)`, con los pasos de *Global Constraints*.
  - La clave dice `Crea tu usuario y tu clave` / `Con ellos entras en la app y en el portal web.`, con el botón `Crear mi cuenta`.
  - El final (`_successScreen`) usa los textos de la Task 3.2, con el logro `Usuario y clave creados`.
- Tests:
  - `test/features/onboarding/data/new_person_repository_impl_test.dart`
  - `test/features/onboarding/presentation/new_person_v3_test.dart`
  - `test/core/router/onboarding_order_test.dart`
  - `test/core/router/onboarding_routes_test.dart`
  - `test/core/router/account_recovery_routes_test.dart`, grupo «Activa tu cuenta»: «Tu cuenta» después del rostro de «Soy nuevo».

**Interfaces:**
- Consumes: `ActivationCaseView` (Task 3.1) y `Onboarding.checkProcessIdentity()`, que deja `fullName` en `state.identity`.
- Produces: `final class NewPersonRegistrationMissingPersonalData extends NewPersonRegistration { const NewPersonRegistrationMissingPersonalData(this.field); final String field; }`. Además, `OnboardingData.missingPersonalField` y `Onboarding.needsPersonalData`.

- [ ] **Step 1:** Tests:
  - DTO: `field_required maps to missing personal data` (con el cuerpo de `messages.properties:149` y `'birthDate'`).
  - Flujo:
    - `new person shows Tu cuenta after liveness`
    - `phone goes to address without personal data`
    - `foreign new person goes nationality then address then password`
    - `missing personal data asks for it and resubmits the same address`
    - `complete SAIME data never shows personal data`
    - `rif without account goes to password`
    - `address goes to password without review`
- [ ] **Step 2:** Corre esos tests. Expected: FAIL.
- [ ] **Step 3:** Implementa. Después `make gen`.
- [ ] **Step 4:** `make ci`. Expected: verde.
- [ ] **Step 5:** Docs: `docs/features/onboarding.md` con el orden nuevo, los datos personales condicionales y la revisión fuera, y `docs/redesign-v3-flujos-de-prueba.md`, fase 2. Commit `feat(onboarding): present new person as Activa tu cuenta and ask personal data only when missing`. **Parar y revisar con Ezequiel; probar los dos recorridos de punta a punta en dev, en teléfono, porque en el emulador el rostro no pasa.**

---

## Fase 4 · Entrada única, empresas y domicilio antes de la clave (B-34, B-35, B-36)

**Spec de esta fase:** `../docs/onboarding-b34-b35-b36-mobile.md` (guía de backend, fuera del repo mobile), sobre `core-backend` `origin/develop` `d5fcc6c8` (fusionado el 2026-11-29, ya responde en dev). Bruno: `docs/api-docs/auth-service/onboarding/natural/process/00-entrada.yml`, `02-identidad.yml`, `11-direccion-consultar.yml`, `12-direccion-guardar.yml` y `new-person/04-identidad.yml`. Decisiones de Ezequiel (2026-11-30): (1) cédula en el padrón sin RIF → pantalla informativa; (2) el onboarding pendiente también guarda el domicilio con el proceso antes del cierre; (3) bajo «Tus empresas», si alguna está sin activar, se agrega cómo activarla.

**Lo que cambia de las Global Constraints:** desde esta fase las empresas se pintan con su estado real (B-35), y en la reactivación el domicilio va antes de la clave (B-36). El encabezado de la reactivación pasa a: 1 «Tu cuenta», 2 correo, 3 teléfono, 4 domicilio y 5 clave. El resto sigue igual.

**Constraints de la fase:**
- La app decide por `code`, nunca por el texto. Los errores del proceso pasan por `guardRecoveryCall` y `recognizeRejection` (`lib/features/recovery/data/`).
- `USE_FAKE_AUTH` sigue andando sin backend. Con la constante encendida, `activationEntryRepositoryProvider` y `processAddressRepositoryProvider` devuelven `null`, y el router usa la cadena vieja (`flow.open` y, si da `documentNotFound`, `_startNewPerson`), ya sin memoria.
- `freezed` 3.2.5 no compila con un campo `List`. Las empresas viajan envueltas en `PersonCompanies`, una clase `@immutable` escrita a mano, y nunca como `List` en una clase freezed.
- `case` es palabra reservada en Dart: el DTO usa `@JsonKey(name: 'case') required String entryCase`.
- El `PUT` del domicilio se espera hasta el 200 antes de cualquier cierre (`complete` o `closeWithSession`).

**Review Focus de la fase:**
1. **Identidad repetida:** la segunda llamada trae `companies: null`. Lo esperado: se conservan las empresas que ya llegaron, y nunca se dice «sin empresas». Test `repeated identity keeps the companies` (Task 4.3).
2. **Domicilio con «no aplica»:** el `GET` devuelve `null` en esos tipos. El formulario los pide de nuevo, y un 400 `ONBOARDING_ADDRESS_INVALID` muestra el `message` en el formulario. Test `address rejection shows the server message` (Task 4.4).
3. **`PUT` con 503 `ONBOARDING_ADDRESS_RETRY`:** se muestra el mensaje, la persona reintenta el mismo envío y el cierre no corre. Test `address retry does not close the process` (Task 4.4).
4. **Entrada `NEW_PERSON`:** «Soy nuevo» sigue con el token de la entrada, sin volver a abrir ni pedir otro captcha. Test `new person entry adopts the session without opening again` (Task 4.2).
5. **Sesión vencida en el domicilio:** con `ONBOARDING_SESSION_INVALID` o `ONBOARDING_PROCESS_EXPIRED` en `GET` o `PUT`, se vuelve a la cédula con `expiredText`. Test `expired session on address returns to cedula` (Task 4.4).

### Task 4.1: Entrada única por cédula: datos y flujo

**Files:**
- Create: `lib/features/recovery/domain/activation_entry.dart`
- Create: `lib/features/recovery/data/api_activation_entry_repository.dart`
- Modify: `lib/features/recovery/data/reactivation_api.dart`: `@POST('/api/onboarding/process/entry')`, con los mismos `@Headers` y `@Extra` que `open`. Recibe `OpenProcessRequestDto` y devuelve `ProcessEntryDto`.
- Modify: `lib/features/recovery/data/dtos/reactivation_dtos.dart`: `ProcessEntryDto` (freezed) con `@JsonKey(name: 'case') required String entryCase`, `String? sessionToken`, `String? referenceCode` y `String? expiresAt`.
- Modify: `lib/features/recovery/data/recovery_rejections.dart`: `ONBOARDING_PROCESS_INSCRIPTION_IN_PROGRESS` y `ONBOARDING_PROCESS_CLOSING` van al motivo nuevo `RecoveryRejection.processBusy`, en `recovery_reply.dart`. Así el `message` del servidor llega a la pantalla.
- Modify: `lib/features/recovery/presentation/recovery_providers.dart`: `activationEntryRepositoryProvider` (keepAlive), `null` con `AppConfig.useFakeAuth`.
- Modify: `lib/features/recovery/presentation/account_recovery_flow_notifier.dart`
- Test: `test/features/recovery/data/api_activation_entry_repository_test.dart` (nuevo), `test/features/recovery/data/recovery_rejections_test.dart`, `test/features/recovery/presentation/account_recovery_flow_notifier_test.dart`

**Interfaces:**
- Produces, en `activation_entry.dart`:
  - `sealed class ActivationEntry`, con estas variantes:
    - `ActivationPortalAccount(ReactivationTicket ticket)`
    - `ActivationNewPerson({required String sessionToken, required String referenceCode, DateTime? expiresAt})`, con `toString` oculto
    - `ActivationAlreadyActive()`
    - `ActivationInRegistryWithoutRif()`
  - `abstract interface class ActivationEntryRepository { Future<RecoveryReply<ActivationEntry>> open({required String serial, String? captchaToken}); }`
- Produces: `ApiActivationEntryRepository(ReactivationApi api)`. Envuelve la llamada en `guardRecoveryCall` y reparte por `entryCase`:
  - `PORTAL_ACCOUNT` y `NEW_PERSON` sin token o sin referencia, o un `case` desconocido: `RecoveryFailed(UnknownFailure(message: 'La respuesta del servidor no tiene el formato esperado.'))`.
  - `expiresAt` se lee con `DateTime.tryParse`.
- Produces, en `AccountRecoveryFlow`:
  - `bool get usesActivationEntry`: `true` si `activationEntryRepositoryProvider` no es `null` y el flujo es de reactivación, sin empresa ni pendiente.
  - `ActivationEntry? activationEntry`: lo deja `openActivation`, y lo limpian `reset` y cada intento.
  - `Future<String?> openActivation(String letter, String number, String captchaCode)`:
    - Usa el mismo captcha por riesgo que `open`: extraer la verificación previa y `afterRiskAttempt` a helpers privados que usan los dos.
    - Con `ActivationPortalAccount`, guarda `_ticket` y limpia `_verifications`, `_confirmedByProcess` y `sessionExpired`, igual que `open`.
    - Con cualquier otro caso, `_ticket = null`. La guía pide descartar el token y la referencia de una apertura anterior.
    - Con cualquier caso fija `state` con letra y número.
    - Devuelve el mensaje de error, o `null`.

- [ ] **Step 1:** Tests del repositorio con un `ReactivationApi` de mocktail:
  - `portal account maps to ticket`
  - `new person maps token reference and expiry`
  - `already active and in registry carry no token`
  - `unknown case is a format failure`
  - `captcha required keeps the flag` (400 `CAPTCHA_REQUIRED` con `captchaRequired: true`)
  - `inscription in progress is processBusy with server message`

  Tests del flujo, con el repositorio de entrada sobreescrito:
  - `openActivation stores the portal ticket` (después, `startFaceCheck` usa su referencia)
  - `openActivation leaves new person entry for the router`
  - `openActivation sends the captcha only when the gate asks`
- [ ] **Step 2:** `fvm flutter test test/features/recovery`. Expected: FAIL, compila con errores por los tipos nuevos.
- [ ] **Step 3:** Implementa. Después `make gen` (DTO freezed, retrofit y provider).
- [ ] **Step 4:** `fvm flutter test test/features/recovery`. Expected: PASS.
- [ ] **Step 5:** Analyze y commit `feat(recovery): open Activa tu cuenta with the single entry`.

### Task 4.2: El router reparte por el caso; pantalla «sin RIF»; adiós a la memoria

**Files:**
- Modify: `lib/core/router/activation_routes.dart`:
  - Se borran `ActivationRouteMemory` y su `part`, y se borra `activation_routes.g.dart`.
  - Con `flow.usesActivationEntry`, `activateWithCedula` llama una vez a `flow.openActivation` y reparte:
    - Portal: push `AccountRecoveryRoutes.liveness`.
    - Persona nueva: perfil `natural` y situación `newUser`, `setValidatedIdNumber`, `adoptNewPersonSession(NewPersonOpened(...))` y push del rostro de new-person.
    - Ya activa: push `AccountRecoveryRoutes.alreadyActive`.
    - Sin RIF: push `AccountRecoveryRoutes.withoutRif`.
  - Sin entrada (`USE_FAKE_AUTH`), la cadena vieja sin memoria.
  - Se borra `activationNewCaptchaMessage` si queda sin uso.
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart`: `void adoptNewPersonSession(NewPersonOpened opened)`, sacado de la rama `NewPersonOpened` de `startNewAccount`, que pasa a llamarlo.
- Create: `lib/features/onboarding/presentation/screens/cedula_without_rif_screen.dart`: `CedulaWithoutRifScreen({required VoidCallback onDone, VoidCallback? onBack})` con `OutcomeView` info centrado, igual que `AccountAlreadyActiveScreen`. Textos (provisionales hasta que backend o negocio definan el camino):
  - Título: `Tu cédula ya está en el SENIAT`
  - Mensaje: `Figura en el registro, pero todavía sin RIF. Por ahora no puedes activar tu cuenta desde la app.`
  - Botón: `Entendido`, que vuelve al login como `toLogin`.
- Modify: `lib/core/router/account_recovery_routes.dart`: `static const withoutRif = '$root/without-rif'` y su `GoRoute`.
- Modify: `docs/backend-pendientes.md`: B-34, B-35 y B-36 quedan resueltos con `d5fcc6c8`. Se agrega **B-37**: camino para `IN_REGISTRY_WITHOUT_RIF` (hoy la app solo informa).
- Test: `test/core/router/account_recovery_routes_test.dart`, grupo «Activa tu cuenta» (reescribir `_notFound` e `_InRegistryNewPerson` sobre un `ActivationEntryRepository` falso), `test/features/onboarding/presentation/onboarding_notifier_test.dart` y `test/features/onboarding/presentation/onboarding_screens_test.dart`.

**Interfaces:**
- Consumes: `ActivationEntry`, `flow.openActivation`, `flow.activationEntry` y `flow.usesActivationEntry` (Task 4.1), y `NewPersonOpened` (`new_person_repository.dart`).
- Produces: `OnboardingNotifier.adoptNewPersonSession(NewPersonOpened)`, `AccountRecoveryRoutes.withoutRif` y `CedulaWithoutRifScreen`.

- [ ] **Step 1:** Tests:
  - `portal entry goes to liveness`
  - `new person entry adopts the session without opening again` (el `NewPersonRepository` falso cuenta cero `open`, y la pantalla siguiente es el rostro de new-person)
  - `already active entry shows Tu cuenta ya está activa`
  - `in registry entry shows the without RIF screen`, y `Entendido` lleva al login
  - `entry error stays on the cedula` (`processBusy` con su mensaje)
  - `adoptNewPersonSession keeps token and reference` (notifier)
  - `CedulaWithoutRifScreen survives text scale 1.6 at 320 px`
- [ ] **Step 2:** `fvm flutter test test/core/router/account_recovery_routes_test.dart test/features/onboarding/presentation`. Expected: FAIL.
- [ ] **Step 3:** Implementa. Después `make gen`, que borra el generado de la memoria y regenera el hash del notifier.
- [ ] **Step 4:** Mismos tests y `test/core/router/app_router_test.dart`. Expected: PASS.
- [ ] **Step 5:** Docs: `docs/features/onboarding.md` (entrada y caso sin RIF) y `docs/features/recovery.md`. Después analyze y commit `feat(onboarding): route Activa tu cuenta by the entry case`.

### Task 4.3: Empresas de la persona en «Tu cuenta» y en el final (B-35)

**Files:**
- Create: `lib/core/identity/person_company.dart`, Dart puro:
  - `PersonCompany({required String rif, required String legalName, required String role, required bool activated})`, con `String get roleLabel`, que pasa `REPRESENTANTE LEGAL` a `Representante legal`.
  - `PersonCompanies(List<PersonCompany> items)`, `@immutable`, con `static PersonCompanies? fromJson(Object? raw)`:
    - Si `raw` no es `List`, devuelve `null`.
    - Una entrada sin `rif` se salta. `legalName` vacío pasa a ser el RIF. `role` se lee de `role.name` y, si falta, de `role.code`. `activated` vale `true` solo con `== true`.
- Create: `lib/core/widgets/person_companies_section.dart`: `PersonCompaniesSection({required PersonCompanies companies, bool withNotice = false})`. Sin empresas no pinta nada. Con empresas:
  - Título `Tus empresas`.
  - Una `ListRow` por empresa: icono `LucideIcons.building2`, título `legalName`, descripción `RIF $rif, $roleLabel` y, a la derecha, `StatusTag`: `Vinculada` (success) si está activada y `Sin activar` (neutral) si no.
  - Con `withNotice`, un `InfoBanner.info` con `MarkupText`:
    - Siempre: `Las encontramos en el SAREN con tu cédula. Al terminar, las ves en **Mis empresas** con tu rol.`
    - Si alguna está sin activar, se agrega ` Las que dicen **Sin activar** las activas desde **Mis empresas**.`
- Modify: `ProcessIdentityDto` agrega `@JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false) PersonCompanies? companies`. Modify: `RecoveredPerson` agrega `PersonCompanies? companies`, y `toPerson` lo pasa.
- Modify: `AccountRecoveryFlow._findPersonInProcess`: si la identidad repetida trae `companies == null`, conserva las de la persona anterior.
- Modify: `ProcessIdentityConfirmed(this.fullName, {this.companies})`. `NewPersonRepositoryImpl.confirmIdentity` lee `companies` con `PersonCompanies.fromJson`. `OnboardingData` agrega `PersonCompanies? companies`, y `checkProcessIdentity` lo guarda solo si no es `null`.
- Modify: `ActivationCaseView` agrega `PersonCompanies? companies`. Pinta `PersonCompaniesSection(withNotice: true)` después de la credencial y antes de `Lo que sigue`.
- Modify: `RecoverDataDoneScreen` y `OnboardingSuccessScreen` agregan `PersonCompanies? companies`. En modo `activation` pintan `PersonCompaniesSection()` después de la credencial y antes de los logros.
- Modify: `account_recovery_routes.dart` y `onboarding_routes.dart` pasan las empresas a las tres vistas.
- Test:
  - `test/core/identity/person_company_test.dart` (nuevo)
  - `test/core/widgets/person_companies_section_test.dart` (nuevo)
  - `test/core/widgets/activation_case_view_test.dart`
  - `test/features/recovery/data/api_reactivation_repository_test.dart`
  - `test/features/onboarding/data/new_person_repository_impl_test.dart` (o el archivo que hoy prueba `confirmIdentity`)
  - `test/features/recovery/presentation/account_recovery_flow_notifier_test.dart`

**Interfaces:**
- Produces: `PersonCompany`, `PersonCompanies.fromJson`, `PersonCompaniesSection`, y los campos `companies` de `RecoveredPerson`, `ProcessIdentityConfirmed` y `OnboardingData`.

- [ ] **Step 1:** Tests:
  - `parses companies with role and activation`
  - `null or non list is unknown`
  - `empty list is no companies`
  - `blank legal name falls back to rif`
  - `role label is sentence case`
  - `shows Vinculada and Sin activar`
  - `notice adds how to activate when one is not activated`
  - `notice keeps design text when all are activated`
  - `empty companies paint nothing`
  - `Tu cuenta shows companies before Lo que sigue`
  - `repeated identity keeps the companies`
  - `new person identity reads companies`
  - `survives text scale 1.6 at 320 px` (sección con dos empresas de razón social larga)
- [ ] **Step 2:** `fvm flutter test test/core test/features/recovery test/features/onboarding`. Expected: FAIL.
- [ ] **Step 3:** Implementa. Después `make gen` (`OnboardingData` y `ProcessIdentityDto`).
- [ ] **Step 4:** Mismos tests. Expected: PASS.
- [ ] **Step 5:** Docs: `docs/features/onboarding.md` y `docs/features/recovery.md` (empresas, `null` frente a `[]`). Después analyze y commit `feat(onboarding): show the person's companies with their real status`.

### Task 4.4: Domicilio con el proceso, antes de la clave y del cierre pendiente (B-36)

**Files:**
- Create: `lib/core/taxpayer/fiscal_address_codes.dart`:
  - `FiscalAddressCodes`, `@immutable`, con los códigos y nombres de `direccion`: `estado`, `municipio`, `parroquia`, `ciudad`, `zonaPostal`, `tipoSector`/`nombreSector`, `tipoVialidad`/`nombreVialidad`, `tipoEdificacion`/`nombreEdificacion`, `tipoLocal`/`nombreLocal` y `referencia`, todos `String?`.
  - `Future<FiscalAddress?> resolveFiscalAddress(AddressCatalogRepository catalogs, FiscalAddressCodes codes)`:
    - Cada código se busca en su catálogo: estado, municipio, parroquia, ciudad y los cuatro tipos. Un código que el catálogo no tiene se conserva con el código como texto, la misma regla de `fiscal_address_mapper.dart`.
    - La zona postal es `CatalogOption(code, code)`. Un código `null` o en blanco queda `null`.
    - Devuelve `null` si falla cualquier catálogo; entonces el formulario queda vacío.
  - `Map<String, Object?> padronAddressFields(FiscalAddress address)`: los campos de `direccion` que hoy arma `FiscalAddressRequestDto.from`, sin teléfono ni correo. `FiscalAddressRequestDto.from` pasa a usarlo, con la misma salida.
- Create: `lib/features/recovery/domain/process_address_repository.dart`: `ProcessAddressRepository` con `Future<RecoveryReply<FiscalAddress?>> load(String sessionToken)` y `Future<RecoveryReply<void>> save({required String sessionToken, required FiscalAddress address})`.
- Create: `lib/features/recovery/data/api_process_address_repository.dart`: `ApiProcessAddressRepository(ReactivationApi api, AddressCatalogRepository catalogs)`.
  - El `GET` devuelve `direccion` (`null` es sin domicilio) y se resuelve con `resolveFiscalAddress`.
  - El `PUT` manda `{sessionToken, direccion: {...padronAddressFields(address), 'fiscal': true, 'tipoDireccion': '00'}}`, sin `piso` ni `etiquetaPiso`: la app no tiene campo de piso.
- Modify: `reactivation_api.dart` agrega `@GET('/api/onboarding/process/address')` y `@PUT('/api/onboarding/process/address')`. Los dos devuelven `Future<dynamic>` (la trampa del `Map` de retrofit) y llevan `skipAuthFlag`. El `PUT` lleva `noRetryFlag` y timeout de 35 s; el gateway da 30.
- Modify: `recovery_rejections.dart`: `ONBOARDING_ADDRESS_INVALID`, `ONBOARDING_ADDRESS_REJECTED` y `ONBOARDING_ADDRESS_RETRY` van a `RecoveryRejection.addressRejected` (nuevo). `ONBOARDING_IDENTITY_REQUIRED` va a `cannotVerifyIdentity`.
- Modify: `recovery_providers.dart`: `processAddressRepositoryProvider`, `null` con `useFakeAuth`.
- Modify: `AccountRecoveryFlow`:
  - `bool get savesAddressInProcess`: `true` si el flujo es de reactivación (también la pendiente), con `_ticket` y el repositorio de domicilio no `null`.
  - `Future<String?> loadAddress()`: solo si `state.address == null`. Precarga con `load`. Un fallo deja el formulario vacío y no es error, salvo la sesión vencida, que marca `sessionExpired`.
  - `saveAddress`: con `savesAddressInProcess`, usa `save` y devuelve el mensaje del servidor. La sesión vencida marca `sessionExpired`. Sin proceso, sigue igual que hoy.
- Modify: `lib/core/router/account_recovery_routes.dart`:
  - `_reactivateProcess` numera el domicilio como 4 y la clave como 5. `_pendingProcess` no tiene clave y conserva su numeración: el domicilio sigue siendo su último paso, ahora antes del cierre. `_addressStep` y el paso de la clave salen de esa numeración.
  - En `_continueSequence`, con `savesAddressInProcess` y los dos contactos confirmados: `loadAddress()` (con `_restartIfExpired`) y push de `address`.
  - El domicilio, con `savesAddressInProcess` y al confirmarse:
    - En la reactivación, push de `password`.
    - En la pendiente, `_closeWithSession` y después `biometrics`.
  - `onSaved` de la clave: sin sesión va a `done`; con sesión, a `biometrics`.
  - El modo empresa y `USE_FAKE_AUTH` no cambian: domicilio después de la clave con `_repository.saveAddress`.
  - En `_doneScreen`, `confirmedAddress` es `true` en la reactivación con proceso, haya o no sesión. Se borra la excepción `usesProcess && !hasSession`.
  - `addressOnHold` queda solo para el camino sin proceso.
- Modify: `docs/backend-pendientes.md`: el 4.2 queda cerrado por B-36.
- Test: `test/core/taxpayer/fiscal_address_codes_test.dart` (nuevo), `test/features/recovery/data/api_process_address_repository_test.dart` (nuevo), `test/features/onboarding/data/registration_dtos_test.dart` (o el que hoy prueba `FiscalAddressRequestDto`), `test/features/recovery/presentation/account_recovery_flow_notifier_test.dart` y `test/core/router/account_recovery_routes_test.dart`.

**Interfaces:**
- Consumes: `AddressCatalogRepository` (`lib/core/taxpayer/address_catalog_repository.dart`) y `AddressFormScreen(address:, onConfirm:, onConfirmed:)`.
- Produces: `resolveFiscalAddress`, `padronAddressFields`, `ProcessAddressRepository`, `savesAddressInProcess` y `loadAddress`.

- [ ] **Step 1:** Tests:
  - `resolves codes to catalog labels`
  - `unknown code keeps the code as label`
  - `catalog failure gives no prefill`
  - `no aplica types stay empty`
  - `padron fields match the registration body`
  - `put sends direccion without piso`
  - `get null direccion is no address`
  - `address rejection shows the server message`
  - `address retry does not close the process` (el `complete` del falso cuenta 0 tras un 503)
  - `expired session on address returns to cedula`
  - `reactivation goes phone then address then password` (con encabezado `Paso 4 de 5` y `Paso 5 de 5`)
  - `pending onboarding saves address before closing`
  - `done screen confirms the address without session`
  - `company mode keeps address after password`
- [ ] **Step 2:** `fvm flutter test test/core test/features/recovery test/features/onboarding/data`. Expected: FAIL.
- [ ] **Step 3:** Implementa. Después `make gen` (retrofit y providers).
- [ ] **Step 4:** Mismos tests. Expected: PASS.
- [ ] **Step 5:** Docs: `docs/features/recovery.md` (orden nuevo y endpoints), `docs/features/onboarding.md` (onboarding pendiente) y `docs/redesign-v3-flujos-de-prueba.md` (recorridos de prueba en dev). Después analyze y commit `feat(recovery): save the fiscal address in the process before the password`.

### Cierre de la fase 4

- [ ] `make ci` con la salida real.
- [ ] Revisión final del tramo de la fase con un revisor nuevo (`review-package` sobre la base de 4.1 y `HEAD`). Los críticos e importantes, en un pase con RED→GREEN; los menores, al ledger.
- [ ] Parar y reportar a Ezequiel. El push espera su visto bueno. La prueba en teléfono contra dev necesita una cédula del portal sin onboarding, una nueva y, si existe, una con empresas sin activar.
