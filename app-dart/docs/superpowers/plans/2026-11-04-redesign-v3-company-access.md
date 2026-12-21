# Rediseño v3, fase 4 (acceso y activación de empresas): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que los caminos A y B de persona jurídica se vean y se comporten como los procesos
`ACCESO_PJ` y `ACTIVA` del prototipo v3, con las solicitudes de acceso simuladas, sin perder ninguna
llamada real.

**Architecture:** las rutas de `CompanyRoutes` se conservan y cada pantalla se rehace en su lugar
sobre `ProcessScaffold`. Lo que el backend no da (vínculo, solicitud, rechazo) sale de un
`CompanyAccessRepository` simulado, que lee la cédula escrita en el panel. Esa cédula decide solo
estados simulados: el login personal sigue siendo el real, y **una cédula de prueba nunca llega a
`join-person` ni a `activate-company`**. Al terminar se borran las vistas anteriores que nadie use.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, íconos Lucide, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`, fase 4 de su tabla, anexo C y
la fila «Cadena de activación de la empresa» de «Decidido». Las vistas que este plan reutiliza están
definidas en los planes de las fases 2 y 3.

**Referencia visual:**
- `../SeniatApp-03-11/src/app/v3/grupos/procesos.tsx`: pantallas en las líneas 358-710 y notas en
  las 805-830.
- Publicado: https://app-facturacion-26.vercel.app/#login-pj-existente, y los demás ids de la tabla
  de pantallas.
- Si el código del prototipo y sus notas no coinciden, manda el código.

## Decisiones de Ezequiel para esta fase

| Tema | Decisión |
|---|---|
| Cadena de activación (2026-11-04) | Solo resumen y final: `empresa-resumen-activacion` y `empresa-activada-final` dan el diseño de las pantallas reales. `empresa-encontrada-saren`, `seleccionar-activador` y `validar-activador-saime` no se portan |
| Datos de la empresa (spec) | Escribir el RIF nunca revela datos, y quien solicita acceso tampoco los ve |
| Solicitar acceso (spec) | Simulado. Lo usa quien no pertenece a la empresa |
| Fiscalización (2026-11-04) | No se implementa. Nada de esta fase la toca |

## Decisiones del plan

| Tema | Decisión | Costo si está mal |
|---|---|---|
| Quién «no pertenece» de verdad | En el **B**, la cédula que no está entre las personas del SAREN. En el **A** el backend no da esa señal: las credenciales de la empresa bastan y `join-person` no valida la lista. Se conserva así y va al listado | Una persona del A sin vínculo se vincula de verdad, igual que hoy |
| Panel del camino A | Sigue mostrando razón social y RIF: las credenciales de la empresa ya se validaron, como hoy. En el B muestra solo «Empresa con RIF» y el RIF escrito | Si la regla aplica también al A, se oculta con un parámetro |
| Cédula de prueba y cuenta real | La persona entra con su cuenta real aunque su cédula no sea la de prueba: el filtro de login solo rechaza la cuenta de una empresa. No se consulta SAIME con la cédula de prueba ni se pasa al onboarding | — |
| 11111111 y 22222222 (vinculadas) | Al final llaman a `enterCompanyHome` real, **sin vincular**. Si la cuenta no tiene esa empresa, `signin-switch` falla y la persona queda en su Inicio personal con el aviso de hoy: no se inventa una empresa | La revisión de esos dos casos termina en el Inicio personal |
| «Cree su clave personal» | Simulada, solo con 22222222: no escribe nada, porque la cuenta real ya tiene clave. Reglas de `strong_password_rules.dart` | — |
| Procesos | `Acceso empresarial` (4 pasos) en el A. `Activación de empresa` (5 pasos) en el B: RIF, datos, dirección, actividad y resumen. Panel, login y estado de la cuenta del B van en el paso 1 sin texto de paso, para que la barra no retroceda. Es una diferencia con el prototipo, que allí salta a `ACCESO_PJ` y nunca vuelve | Cambiar el proceso de tres pantallas |
| Contactos de la activación | `companyContactPath` usa el último paso de cada proceso: paso 4 de 4 en el A y paso 5 de 5 en el B | — |
| Flecha de la intro de actualización | Sigue siendo la salida del onboarding pendiente (`leavePendingOnboarding`). El prototipo vuelve al panel, pero con la sesión personal abierta el guard devolvería a la persona al flujo | La flecha cierra la sesión en vez de volver al panel |
| Resumen | Sin «Recaudos»: la app no carga esos documentos, y decir «Cargado» sería falso. Se conserva «Editar» por sección, porque es la única forma de corregir; por eso el subtítulo no dice «Solo lectura». Personas: quien activa, más las del SAREN, que ya es un punto seguro | Se agrega la sección cuando exista la carga |
| Final | RIF activo, Activada por y Fecha (la del dispositivo). Sin «Expediente: enviado a revisión»: el backend no lo dice | — |
| Fuera de alcance | La tarjeta de solicitud pendiente en Inicio (fase 5), «Preparando el inicio de la empresa» (fase 5), `empresa-accion-restringida` y `empresa-solicitar-acceso` (fase 8), y los menores de las fases 1 a 3 | — |

## Global Constraints

- Todo color, tamaño de fuente y radio sale de `AppColors`, `AppTypography`, `AppSpacing`,
  `AppRadius` o `AppSizes`. Un valor nuevo del prototipo entra primero como token.
- Textos del prototipo palabra por palabra, con trato de usted y acentos. Los mensajes propios que
  alcance este camino pasan a usted.
- Títulos de 6 palabras como máximo. RIF, cédulas, teléfonos y códigos nunca se parten.
- Íconos Lucide 0.487 vía `AppIcon`.
- Toda pantalla sobrevive a 320 px con texto al 160 %.
- Campos con placeholder, nunca con valores de ejemplo precargados.
- `onboarding` no importa `auth`: lo que necesite de allí lo inyecta el router.
- No se toca `core-backend`, no se corre `pub upgrade` y siempre se usa `fvm`.
- No se lanza otra instancia de la app: Ezequiel hace hot restart en el emulador.
- Código y comentarios en ASCII, dartdoc en lo público, 80 columnas.
- Commits en inglés, terminados con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Pantallas y pasos

| Id del prototipo | Pantalla | Camino A | Camino B |
|---|---|---|---|
| `login-pj-existente` | `CompanyCredentialsScreen` | Paso 1 de 4 | no aplica |
| `activar-empresa-rif` | `CompanyRifScreen` | no aplica | Paso 1 de 5 |
| `home-empresa-limitado` | `CompanyPanelScreen` | Paso 2 de 4 | Barra en 1, sin texto |
| `identificacion-personal-pj` | `CompanyAccountCheckScreen` (nueva) | Paso 3 de 4 | Barra en 1, sin texto |
| `login-pn-pj`, `validar-cuenta-pn-pj` | `OnboardingLoginScreen` | Paso 3 de 4, con el rótulo propio | Barra en 1, con el rótulo propio |
| `acceso-autorizado-pj` | `CompanyAccessRequestScreen` (nueva) | Paso 4 de 4 | Paso 4 de 4 de `Acceso empresarial` |
| `autorizacion-pendiente-pj` | `CompanyRequestPendingScreen` (nueva) | Completado, proceso «Autorización pendiente» | Igual |
| `solicitud-rechazada-pj` | `CompanyRequestRejectedScreen` (nueva) | Pantalla sin proceso | Igual |
| sin diseño | `CompanyDataScreen` | no aplica | Paso 2 de 5 |
| sin diseño | `AddressFormScreen` | no aplica | Paso 3 de 5 |
| sin diseño | `CompanyActivityScreen` | no aplica | Paso 4 de 5 |
| `empresa-resumen-activacion` | `CompanySummaryScreen` | no aplica | Paso 5 de 5 |
| sin diseño | `CompanyInscriptionScreen`, `CompanyActivationScreen` | Espera | Espera |
| `empresa-ya-activa` | `CompanyAlreadyRegisteredScreen` | no aplica | Pantalla sin proceso |
| `empresa-activada-final` | `CompanyActivatedScreen` | Completado | Completado |

**A dónde lleva la cédula del panel:**

| Cédula | Estado | Antes del login | Tras el login, sin onboarding pendiente | Con onboarding pendiente |
|---|---|---|---|---|
| 11111111 | `linked` | Login | `enterCompanyHome` | Actualización y `enterCompanyHome` |
| 22222222 | `linkedWithoutPassword` | Login | `enterCompanyHome` | Actualización con «Cree su clave personal» y `enterCompanyHome` |
| 33333333 | `unlinked` | Cuenta: «Inicie sesión» | Solicitud | Actualización y solicitud |
| 44444444 | `unlinkedPending` | Cuenta: «Active su cuenta» | Solicitud | Actualización y solicitud |
| 55555555 | `requestPending` | Pendiente, sin login | no aplica | no aplica |
| 66666666 | `requestRejected` | Rechazada, sin login | no aplica | no aplica |
| Fuera del SAREN, solo B | `unlinked` real | Cuenta: «Inicie sesión», o «Usuario no identificado» si la cédula no está en el padrón | Solicitud | Actualización y solicitud |
| Cualquier otra | `null` | Como hoy | Como hoy | Como hoy |

## Review Focus

1. Una cédula de prueba con una identificación real del camino A: no se llama a `join-person` ni a
   `activate-company`. Lo prueba `test_cedula_never_links` de la tarea 5.
2. Una persona fuera del SAREN en el B: la razón social no aparece en el panel, el estado de la
   cuenta, la solicitud ni la pendiente. Lo prueba `solicitud_never_shows_legal_name` de la tarea 6.
3. Atrás de Android en una pantalla sin pila: solicitud, pendiente y rechazada no dejan una pantalla
   en blanco. Lo prueba `back_without_stack_leaves_the_flow` de la tarea 6.
4. Una razón social de 80 caracteres con un RIF a 320 px y texto al 160 %: la tarjeta crece y el RIF
   no se parte. Lo prueba `company_card_long_name` de la tarea 2.
5. Una persona fuera del SAREN con onboarding pendiente: al terminar la actualización va a la
   solicitud y no al Inicio. Lo prueba `unlisted_person_requests_after_update` de la tarea 7.

---

### Task 1: Estados de acceso simulados

**Files:**
- Create: `lib/features/onboarding/domain/entities/company_access.dart`
- Create: `lib/features/onboarding/domain/company_access_repository.dart`
- Create: `lib/features/onboarding/data/company_access_demo_source.dart`
- Create: `lib/features/onboarding/data/demo_company_access_repository.dart`
- Create: `lib/features/onboarding/presentation/company_access_providers.dart`
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Modify: el archivo que define `CompanyOnboardingData`
- Test: `test/features/onboarding/data/demo_company_access_repository_test.dart`
- Test: `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`

**Interfaces:**
- Produces: `enum CompanyAccessStanding { linked, linkedWithoutPassword, unlinked, unlinkedPending, requestPending, requestRejected }`.
- Produces: `CompanyAccessRequest({required String rif, required String document, required String role})`.
- Produces: `abstract interface class CompanyAccessRepository` con `CompanyAccessStanding? standingFor(String number)` y `Future<Result<void>> requestAccess(CompanyAccessRequest request)`.
- Produces: `companyAccessRepositoryProvider`, `keepAlive`.
- Produces en `CompanyOnboardingData`: `CompanyAccessStanding? accessStanding`, `bool isTestPerson`, `bool? personRegistered`, y el derivado `bool get opensRequest`, `true` con `unlinked` o `unlinkedPending`.
- Produces en `CompanyOnboarding`: `void selectTestPerson(AuthorizedPerson person, CompanyAccessStanding standing)` y `void markUnlisted()`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
test('cada cedula de prueba tiene su estado', () {
  const repo = DemoCompanyAccessRepository();
  expect(repo.standingFor('11111111'), CompanyAccessStanding.linked);
  expect(repo.standingFor('22222222'),
      CompanyAccessStanding.linkedWithoutPassword);
  expect(repo.standingFor('33333333'), CompanyAccessStanding.unlinked);
  expect(repo.standingFor('44444444'), CompanyAccessStanding.unlinkedPending);
  expect(repo.standingFor('55555555'), CompanyAccessStanding.requestPending);
  expect(repo.standingFor('66666666'), CompanyAccessStanding.requestRejected);
  expect(repo.standingFor('12345678'), isNull);
});

test('los ceros de relleno no cambian la cedula', () {
  expect(const DemoCompanyAccessRepository().standingFor('011111111'),
      CompanyAccessStanding.linked);
});

test('selectTestPerson no consulta la verificacion', () async {
  // Con un mock de onboardingSessionRepository sin stub de identify.
  notifier.selectTestPerson(person, CompanyAccessStanding.linked);
  await notifier.checkPersonVerification();
  verifyNever(() => sessions.identify(document: any(named: 'document')));
  expect(container.read(companyOnboardingProvider).isTestPerson, isTrue);
});

test('elegir otra persona olvida el estado anterior', () {
  notifier
    ..selectTestPerson(person, CompanyAccessStanding.unlinked)
    ..selectPerson(other);
  final data = container.read(companyOnboardingProvider);
  expect(data.accessStanding, isNull);
  expect(data.isTestPerson, isFalse);
});

test('checkPersonVerification distingue a quien no esta en el padron', () async {
  when(() => sessions.identify(document: any(named: 'document')))
      .thenAnswer((_) async => const Error(NotFoundFailure()));
  notifier.selectPerson(person);
  await notifier.checkPersonVerification();
  expect(container.read(companyOnboardingProvider).personRegistered, isFalse);
});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/data/demo_company_access_repository_test.dart test/features/onboarding/presentation/company_onboarding_notifier_test.dart`
Expected: FAIL, no existen `DemoCompanyAccessRepository` ni `selectTestPerson`.

- [ ] **Step 3: Implementar**

`standingFor` compara como número. `requestAccess` espera 900 ms, como `useDespues` del prototipo, y devuelve `Success`. `checkPersonVerification` sale temprano con `isTestPerson`, y deja `personRegistered` en `value.isRegistered` con éxito, `false` con `NotFoundFailure` y `null` con cualquier otro fallo. `selectPerson` limpia `accessStanding`, `isTestPerson` y `personRegistered`.

- [ ] **Step 4: Generar y correr**

Run: `make gen && fvm flutter test test/features/onboarding/data/demo_company_access_repository_test.dart test/features/onboarding/presentation/company_onboarding_notifier_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): add the simulated company access standings"
```

### Task 2: Piezas comunes

**Files:**
- Modify: `lib/core/widgets/process_scaffold.dart`
- Create: `lib/features/onboarding/presentation/widgets/company_card.dart`
- Create: `lib/core/router/company_processes.dart`
- Test: `test/core/widgets/process_scaffold_test.dart`
- Test: `test/features/onboarding/presentation/company_card_test.dart`

**Interfaces:**
- Produces: `ProcessScaffold` y `ProcessScaffold.at` con `String? stepLabel`, que reemplaza a «Paso X de N» (`pasoTexto` del prototipo).
- Produces: `CompanyCard({required String rif, String? legalName, String? tag})`. Sin `legalName` muestra «Empresa con RIF». `tag` es una `StatusTag` de tono de advertencia.
- Produces: `const companyAccessProcess = ProcessStep(name: 'Acceso empresarial', step: 1, total: 4)` y `const companyActivationProcess = ProcessStep(name: 'Activación de empresa', step: 1, total: 5)`.
- Produces: `ProcessStep companyProcessFor(CompanySituation situation, int accessStep, int activationStep)`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('stepLabel reemplaza el texto del paso', (tester) async {
  await tester.pumpWidget(_host(ProcessScaffold(
    processName: 'Acceso empresarial',
    step: 3,
    totalSteps: 4,
    stepLabel: 'Cuenta de persona natural',
    children: const [],
  )));
  expect(find.text('Cuenta de persona natural'), findsOneWidget);
  expect(find.text('Paso 3 de 4'), findsNothing);
});

testWidgets('sin legalName dice Empresa con RIF', (tester) async {
  await _pump(tester, const CompanyCard(rif: 'J-50073378-0'));
  expect(find.text('Empresa con RIF'), findsOneWidget);
  expect(find.text('RIF J-50073378-0'), findsOneWidget);
});

testWidgets('company_card_long_name', (tester) async {
  await _pump(
    tester,
    CompanyCard(rif: 'J-50073378-0', legalName: 'A' * 80, tag: 'Modo limitado'),
    width: 320,
    textScale: 1.6,
  );
  expect(tester.takeException(), isNull);
  final rif = tester.widget<Text>(find.textContaining('J-50073378-0'));
  expect(rif.softWrap, isFalse);
});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/widgets/process_scaffold_test.dart test/features/onboarding/presentation/company_card_test.dart`
Expected: FAIL, no existen `stepLabel` ni `CompanyCard`.

- [ ] **Step 3: Implementar**

`CompanyCard` es la `TarjetaEmpresa` del prototipo: `AppCard` con el ícono `LucideIcons.building2` a la izquierda, 15 px semibold para el nombre y 13 px neutro para `RIF …`.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/core/widgets/process_scaffold_test.dart test/features/onboarding/presentation/company_card_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): add the v3 company card and process steps"
```

### Task 3: Acceso con la empresa y búsqueda del RIF

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_credentials_screen.dart`
- Modify: `lib/features/onboarding/presentation/screens/company_rif_screens.dart`
- Modify: `lib/core/router/company_routes.dart`
- Test: `test/features/onboarding/presentation/company_screens_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `companyAccessProcess`, `companyActivationProcess`.
- Produces: `CompanyCredentialsScreen` con `required ProcessStep process` y `required String Function(String type, String typed) composeUsername`. El router pasa `LoginScreen.loginUserFrom`.
- Produces: `CompanyRifScreen` con `required ProcessStep process`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('acceso empresarial usa los textos del prototipo', (tester) async {
  await _pumpCredentials(tester);
  expect(find.text('Acceso empresarial'), findsWidgets);
  expect(find.text('Paso 1 de 4'), findsOneWidget);
  expect(find.text('Ingrese con el RIF de la empresa y su clave del SENIAT.'),
      findsOneWidget);
  expect(find.text('Acceso transitorio'), findsOneWidget);
  expect(find.text('RIF de la empresa'), findsOneWidget);
  expect(find.text('Acceder'), findsOneWidget);
});

testWidgets('el RIF llega compuesto y el usuario del portal, tal cual', (
  tester,
) async {
  // 'J' + '313371661' => 'J313371661'; 'exicol' => 'exicol'.
});

testWidgets('clave vencida muestra solo la clave, en usted', (tester) async {
  await _pumpCredentials(tester, fixedUsername: 'exicol');
  expect(find.text('Vuelva a ingresar la clave'), findsOneWidget);
  expect(find.byKey(const Key('company_access_username')), findsNothing);
});

testWidgets('buscar el RIF usa el proceso de activacion', (tester) async {
  await _pumpRif(tester);
  expect(find.text('Activación de empresa'), findsWidgets);
  expect(find.text('Paso 1 de 5'), findsOneWidget);
  expect(find.text('Active su empresa con RIF asignado'), findsOneWidget);
  expect(find.text('Los 9 dígitos, sin guiones.'), findsOneWidget);
});

testWidgets('RIF no encontrado usa el texto del prototipo', (tester) async {
  expect(find.text('RIF no encontrado en el SAREN'), findsOneWidget);
});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/company_screens_test.dart`
Expected: FAIL en los textos nuevos.

- [ ] **Step 3: Implementar**

Credenciales: `InfoBanner.warning` con «Luego deberá indicar qué persona autorizada usa esta cuenta, para dejar trazabilidad.», `DocumentNumberField` con `types: ['J', 'G']`, `digitsOnly: false` y la ayuda «Los 9 dígitos, sin guiones.», y campo de clave con placeholder «Clave de la empresa». El error va junto al botón.

RIF: `DocumentNumberField` con `J`, `G`, `V`, `E`, hint `123456789` y `maxLength: 9`. Los dos campos actuales se unen, y `findCompany` recibe `letter` y los 9 dígitos. Los textos «Empresa encontrada en el SAREN. Cargando sus datos…» y «Verifique el número o consulte si sus datos están pendientes de sincronización.» vienen del prototipo.

- [ ] **Step 4: Adaptar los tests del router y correr**

Run: `fvm flutter test test/features/onboarding/presentation/company_screens_test.dart test/core/router/company_routes_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 company access and RIF search"
```

### Task 4: Quién ingresa y estado de la cuenta

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_panel_screen.dart`
- Create: `lib/features/onboarding/presentation/screens/company_account_check_screen.dart`
- Modify: `lib/core/router/company_routes.dart`
- Delete: `lib/features/onboarding/presentation/widgets/authorized_identity_form.dart`
- Delete: `lib/features/onboarding/presentation/screens/access_help_screen.dart`
- Test: `test/features/onboarding/presentation/company_screens_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `CompanyCard`, `companyProcessFor`, `CompanyAccessRepository.standingFor`, `selectTestPerson`, `markUnlisted`.
- Produces: `CompanyPanelScreen({required ProcessStep process, required String rif, required FutureOr<void> Function(String nationality, String number) onDocument, String? legalName, VoidCallback? onBack, bool showsStepLabel = true})`.
- Produces: `enum CompanyAccountCheck { signIn, activate, unknown }`.
- Produces: `CompanyAccountCheckScreen({required ProcessStep process, required CompanyAccountCheck check, required String rif, required VoidCallback onContinue, String? legalName, VoidCallback? onBack, bool showsStepLabel = true})`.
- Produces: `CompanyRoutes.accountCheck = '$_flow/su-cuenta'`, con `?caso=<CompanyAccountCheck.name>`.
- Produces: `CompanyRoutes.requestPending` y `CompanyRoutes.requestRejected`, que esta tarea registra con un `_CompanyFallback` y la tarea 6 completa.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('el panel pide la cedula con el modo limitado', (tester) async {
  await _pumpPanel(tester, legalName: 'Comercializadora Horizonte, C.A.');
  expect(find.text('Identifique quién ingresa'), findsOneWidget);
  expect(find.text('Modo limitado'), findsOneWidget);
  expect(find.text('Verificar cédula'), findsOneWidget);
  expect(find.text('Solo números, sin puntos ni guiones.'), findsOneWidget);
});

testWidgets('Verificar cedula pide entre 6 y 8 digitos', (tester) async {
  // Con 5 digitos deshabilitado; con 6 habilitado; el campo no pasa de 8.
});

testWidgets('en el B el panel no revela la empresa', (tester) async {
  await _pumpPanel(tester);
  expect(find.text('Empresa con RIF'), findsOneWidget);
});

for (final (check, title, button) in [
  (CompanyAccountCheck.signIn, 'Inicie sesión con su cuenta personal',
      'Iniciar sesión'),
  (CompanyAccountCheck.activate, 'Active su cuenta personal',
      'Continuar con la activación'),
  (CompanyAccountCheck.unknown, 'Usuario no identificado',
      'Volver a identificación'),
]) {
  testWidgets('estado de la cuenta: $check', (tester) async {
    await _pumpAccountCheck(tester, check);
    expect(find.text(title), findsOneWidget);
    expect(find.text(button), findsOneWidget);
  });
}

// En test/core/router/company_routes_test.dart:
testWidgets('33333333 va al estado de la cuenta', (tester) async {});
testWidgets('55555555 va a la pendiente sin login', (tester) async {});
testWidgets('66666666 va a la rechazada sin login', (tester) async {});
testWidgets('11111111 va directo al login', (tester) async {});
testWidgets('fuera del SAREN en el B va al estado de la cuenta', (tester) async {});
testWidgets('fuera del SAREN y del padron es usuario no identificado', (
  tester,
) async {});
testWidgets('una cedula del SAREN sigue como hoy', (tester) async {});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/company_screens_test.dart test/core/router/company_routes_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

El panel usa `DocumentNumberField` con `V` y `E`, `maxLength: 8` y botón con flecha. Quita `_IdentifyPrompt`, `people`, `onNotListed` y `showDemoHint`. El botón carga mientras corre `onDocument`.

`_panelScreen` resuelve en este orden, con la tabla de «A dónde lleva la cédula»:

1. `standingFor(number)`: si hay estado, `selectTestPerson` con una `AuthorizedPerson` armada con ese documento, y navega.
2. Sesión de empresa pendiente o camino A: como hoy.
3. Camino B y cédula entre las personas del SAREN: como hoy.
4. Camino B y cédula fuera: `selectPerson`, `checkPersonVerification`, `markUnlisted`, y al estado de la cuenta con `unknown` si `personRegistered == false`, o `signIn` si no.

Textos del estado de la cuenta, de `IdentificacionPersonal`. La alerta es de error en `unknown` y de advertencia, con título «Su cédula no está vinculada a esta empresa», en los otros dos. `unknown` vuelve al panel con `onBack`. En el B la tarjeta no lleva razón social.

- [ ] **Step 4: Borrar lo que quedó sin uso y correr**

Run: `fvm flutter analyze && fvm flutter test test/features/onboarding/presentation/company_screens_test.dart test/core/router/company_routes_test.dart`
Expected: sin avisos y PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): v3 company panel and account check"
```

### Task 5: Login de la persona

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`
- Modify: `lib/core/router/onboarding_routes.dart`
- Modify: `lib/core/router/company_routes.dart`
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Test: `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.stepLabel`, `CompanyOnboardingData.opensRequest`, `isTestPerson`.
- Produces: `OnboardingCompanyLoginTexts({required String stepLabel, required String title, required String subtitle, required String button, required String userLabel})`.
- Produces: `OnboardingLoginScreen.companyTexts`, con el mismo campo en `OnboardingFlowLogin`. Reemplaza a `OnboardingLoginVariant`, que se borra.
- Produces: `Future<void> _afterOperatorLogin(BuildContext, WidgetRef, GoRouterState, OnboardingRequirement)` en `company_routes.dart`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('login de la persona: textos del prototipo', (tester) async {
  expect(find.text('Cuenta de persona natural'), findsOneWidget);
  expect(find.text('Use su cuenta de persona natural'), findsOneWidget);
  expect(find.text('Ingrese su RIF personal y su clave, no los de la empresa.'),
      findsOneWidget);
});

testWidgets('44444444: Verifique su cuenta personal', (tester) async {
  expect(find.text('Persona natural, usuario existente'), findsOneWidget);
  expect(find.text('Verifique su cuenta personal'), findsOneWidget);
  expect(find.text('Validar y continuar'), findsOneWidget);
});

testWidgets('cedula de prueba: entra con una cuenta que no es esa cedula', (
  tester,
) async {});

testWidgets('cedula de prueba: la cuenta de una empresa se rechaza', (
  tester,
) async {});

testWidgets('cedula real: la cuenta de otra persona se rechaza en usted', (
  tester,
) async {
  expect(find.textContaining('Este usuario no corresponde a la cédula'),
      findsOneWidget);
  expect(find.textContaining('Ingrese con el suyo'), findsOneWidget);
});

testWidgets('test_cedula_never_links', (tester) async {
  // Camino A con legalIdentification real y 11111111, sesion sin pendiente.
  verifyNever(() => legal.linkPerson(
        token: any(named: 'token'),
        document: any(named: 'document'),
      ));
  verifyNever(() => legal.activateCompany(any()));
});

testWidgets('33333333 sin onboarding pendiente va a la solicitud', (
  tester,
) async {});

testWidgets('prueba con onboarding pendiente no usa la cedula de prueba', (
  tester,
) async {
  // startAsCompanyOperator con document: null y verified: null.
});

testWidgets('una cedula real activa como hoy', (tester) async {});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/router/company_routes_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

El login usa la vista de proceso con `DocumentNumberField` (`V`, `E`, `digitsOnly: false`) y `composeUsername`. `gate` deja pasar a `isTestPerson` salvo `legalEntityAccount`. `_afterOperatorLogin` aplica la tabla de «A dónde lleva la cédula». Con `accessStanding == null`, conserva el código actual de `onAuthenticated`.

`operatorRejectionMessage` pasa a usted. Se borra `demoHint` de esta ruta. El login muestra `¿Necesita ayuda para ingresar?` con el enlace «Centro de ayuda», que abre `Routes.help`.

- [ ] **Step 4: Correr**

Run: `fvm flutter analyze && fvm flutter test test/core/router/company_routes_test.dart test/features/onboarding/presentation`
Expected: sin avisos y PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): v3 operator login with simulated standings"
```

### Task 6: Solicitud de acceso, pendiente y rechazada

**Files:**
- Create: `lib/features/onboarding/presentation/screens/company_access_request_screens.dart`
- Modify: `lib/core/router/company_routes.dart`
- Test: `test/features/onboarding/presentation/company_access_request_screens_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `CompanyAccessRepository.requestAccess`, `CompanyCard`, `OutcomeView`.
- Produces: `CompanyAccessRequestScreen({required ProcessStep process, required String rif, required String document, required Future<String?> Function(String role) onSubmit, VoidCallback? onBack})`.
- Produces: `CompanyRequestPendingScreen({required ProcessStep process, required String rif, required String document, required String role, required bool alreadySent, required VoidCallback onGoHome})`.
- Produces: `CompanyRequestRejectedScreen({required String rif, required String document, required VoidCallback onBackToLogin})`.
- Produces: `CompanyRoutes.accessRequest = '$_flow/solicitud'`.
- Produces: `CompanyRoutes.requestPending = '$_flow/solicitud/pendiente'`, con `?previa=1&rol=…`.
- Produces: `CompanyRoutes.requestRejected = '$_flow/solicitud/rechazada'`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('Enviar solicitud pide elegir el rol', (tester) async {
  await _pumpRequest(tester);
  expect(find.text('Solicite acceso'), findsOneWidget);
  expect(find.text('Identidad personal verificada'), findsOneWidget);
  expect(find.text('Cédula conservada'), findsOneWidget);
  expect(_enabled(tester, 'Enviar solicitud de acceso'), isFalse);
  await _chooseRole(tester, 'Director');
  expect(_enabled(tester, 'Enviar solicitud de acceso'), isTrue);
});

testWidgets('solicitud enviada', (tester) async {
  await _pumpPending(tester, alreadySent: false);
  expect(find.text('Solicitud enviada a los accionistas'), findsOneWidget);
  expect(find.text('Autorización pendiente'), findsWidgets);
  expect(find.text('Ir a mi inicio'), findsOneWidget);
});

testWidgets('solicitud enviada antes', (tester) async {
  await _pumpPending(tester, alreadySent: true);
  expect(find.text('Su solicitud está pendiente'), findsOneWidget);
});

testWidgets('rechazada', (tester) async {
  await _pumpRejected(tester);
  expect(find.text('No fue posible aprobar la solicitud'), findsOneWidget);
  expect(find.text('Volver al inicio de sesión'), findsOneWidget);
});

testWidgets('solicitud_never_shows_legal_name', (tester) async {
  // Recorrido por el router con la persona fuera del SAREN del camino B.
  // En panel, estado de la cuenta, solicitud y pendiente:
  expect(find.textContaining(legalName), findsNothing);
});

testWidgets('Ir a mi inicio con sesion va al Inicio y limpia', (tester) async {});
testWidgets('Ir a mi inicio sin sesion va al login', (tester) async {});

testWidgets('back_without_stack_leaves_the_flow', (tester) async {
  // Con `go` directo a cada ruta, sin pila, handlePopRoute no deja la
  // pantalla en blanco: solicitud sale con `leavePendingOnboarding` si no hay
  // pila; pendiente y rechazada no tienen flecha y no cierran la app.
});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/company_access_request_screens_test.dart`
Expected: FAIL, no existe el archivo.

- [ ] **Step 3: Implementar**

Copia los textos de `SolicitarAcceso`, `AutorizacionPendiente` y `SolicitudRechazada`. Las opciones del rol son «Representante legal», «Director» y «Autorizado», en la hoja inferior de `CatalogSelectField`.

El subtítulo y las filas usan el RIF, nunca la razón social: la fila «Empresa» pasa a «RIF de la empresa». Es una diferencia con el prototipo, por la regla de la spec.

En el rechazo, el texto dice «La solicitud a la empresa con RIF {rif} asociada a {cédula} fue rechazada. No se habilitaron permisos de la empresa.».

`onGoHome` limpia los dos flujos y va a `Routes.home` con sesión, o a `Routes.login` sin ella. `onBackToLogin` limpia los dos flujos y va a `Routes.login`.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding/presentation/company_access_request_screens_test.dart test/core/router/company_routes_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): simulated company access requests"
```

### Task 7: Actualización de datos desde una empresa

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/information_review_screen.dart`
- Modify: `lib/features/onboarding/presentation/screens/password_screens.dart`
- Modify: `lib/features/onboarding/presentation/screens/onboarding_success_screen.dart`
- Modify: `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/existing_person_v3_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `CompanyOnboardingData.accessStanding`, `opensRequest`, `CompanyRoutes.accessRequest`.
- Produces: `InformationReviewScreen` con `String? companyLink`, que dibuja la fila «Vinculación empresarial».
- Produces: `CreatePersonalPasswordScreen({required ProcessStep process, required String rif, required VoidCallback onCreated, VoidCallback? onBack})`.
- Produces: `OnboardingSuccessScreen` con `String actionLabel = 'Ir al inicio'`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('vinculada: la revision muestra la vinculacion', (tester) async {
  await _pumpReview(
    tester,
    companyLink: 'Comercializadora Horizonte, C.A.\n'
        'Rol: Autorizado, vinculada y autorizada',
  );
  expect(find.text('Vinculación empresarial'), findsOneWidget);
});

testWidgets('sin vinculo no hay fila', (tester) async {
  await _pumpReview(tester);
  expect(find.text('Vinculación empresarial'), findsNothing);
});

testWidgets('Cree su clave personal no escribe nada', (tester) async {
  await _pumpCreatePassword(tester);
  expect(find.text('Cree su clave personal'), findsOneWidget);
  expect(find.text('Confirmar clave'), findsOneWidget);
  // Clave valida y repetida: el sello y onCreated tras 1,8 s, sin llamadas.
  verifyNever(() => passwords.confirm(any()));
});

testWidgets('22222222 ve Cree su clave y no la eleccion', (tester) async {});

testWidgets('unlisted_person_requests_after_update', (tester) async {
  // Fuera del SAREN, onboarding pendiente, termina la actualizacion.
  expect(find.text('Solicitar acceso a la empresa'), findsOneWidget);
  await tester.tap(find.text('Solicitar acceso a la empresa'));
  await tester.pumpAndSettle();
  expect(find.text('Solicite acceso'), findsOneWidget);
});

testWidgets('vinculada: al terminar entra a la empresa', (tester) async {});

testWidgets('activacion real: los contactos no cambian de destino', (
  tester,
) async {});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart test/core/router/company_routes_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

`_informationReviewScreen` pasa `companyLink` con `linked`, `linkedWithoutPassword` o `switchToCompanyRif`. El nombre es `company.legalName` en el A y el RIF en el B. No lo pasa con `companyActivation`: esa persona todavía no está vinculada.

`_passwordChoiceScreen` monta `CreatePersonalPasswordScreen` con `linkedWithoutPassword`. Sigue a biometría o a la revisión con el mismo `next()`. Usa `ClaveLista`, el sello con «Clave guardada» y «Le enviamos un aviso de seguridad a su correo.», en 900 ms y 1,8 s como `PasoClave`.

`_successScreen` agrega, antes de `switchTo`:

```dart
if (companyData.opensRequest && session.status == SessionStatus.authenticated) {
  context.go(CompanyRoutes.pathFor(CompanyRoutes.accessRequest, situation));
  return;
}
```

`actionLabel` es «Solicitar acceso a la empresa» con `opensRequest`.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart test/core/router/company_routes_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): company variants of the data update"
```

### Task 8: Formularios de la empresa nueva

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_form_screens.dart`
- Modify: `lib/features/onboarding/presentation/screens/address_form_screen.dart`
- Modify: `lib/core/router/company_routes.dart`
- Test: `test/features/onboarding/presentation/company_form_screens_test.dart`
- Test: `test/core/router/company_routes_test.dart`

**Interfaces:**
- Consumes: `companyActivationProcess`.
- Produces: `CompanyDataScreen` y `CompanyActivityScreen` con `required ProcessStep process`.
- Produces: `AddressFormScreen` con `String title = '¿Dónde vive?'` y `String subtitle = 'Será su domicilio fiscal.'`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('datos de la empresa: paso 2 de 5', (tester) async {
  expect(find.text('Paso 2 de 5'), findsOneWidget);
  expect(find.text('Datos de la empresa'), findsOneWidget);
});

testWidgets('actividad economica: paso 4 de 5', (tester) async {
  expect(find.text('Paso 4 de 5'), findsOneWidget);
  expect(find.text('Actividad económica'), findsOneWidget);
});

testWidgets('direccion de la empresa: paso 3 de 5', (tester) async {
  expect(find.text('Paso 3 de 5'), findsOneWidget);
  expect(find.text('Dirección fiscal de la empresa'), findsOneWidget);
  expect(find.text('¿Dónde vive?'), findsNothing);
});

testWidgets('editar desde el resumen vuelve al resumen', (tester) async {});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/company_form_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

Estas pantallas no están en el diseño, así que se conservan los mismos campos con las piezas v3: `ProcessScaffold.at`, `AppTextField` con la etiqueta arriba, `CatalogSelectField`, `AppButton.primary` con flecha y textos en usted. `_companyAddressScreen` usa `process`, `onConfirm` (actualiza la solicitud y sigue con `_afterSection`), y el título «Dirección fiscal de la empresa» con el subtítulo «Será el domicilio fiscal de la empresa.».

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding/presentation/company_form_screens_test.dart test/core/router/company_routes_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): v3 company forms"
```

### Task 9: Resumen, esperas y final

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/company_form_screens.dart`
- Modify: `lib/features/onboarding/presentation/screens/company_link_screens.dart`
- Modify: `lib/features/onboarding/presentation/screens/company_activated_screen.dart`
- Modify: `lib/core/router/company_routes.dart`
- Test: `test/features/onboarding/presentation/company_screens_test.dart`
- Test: `test/features/onboarding/presentation/company_form_screens_test.dart`

**Interfaces:**
- Produces: `CompanySummaryScreen` con `required ProcessStep process`, `required String activatedBy` y `List<AuthorizedPerson> people = const []`.
- Produces: `CompanyActivatedScreen` con `required ProcessStep process` y `required DateTime activatedAt`.
- Produces: `CompanyAlreadyRegisteredScreen({required String rif, required VoidCallback onGoToExistingPath, VoidCallback? onBack})`.
- Produces: `CompanyActivationScreen` y `CompanyInscriptionScreen` sin cambios de API.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('resumen de activacion', (tester) async {
  await _pumpSummary(tester);
  expect(find.text('Paso 5 de 5'), findsOneWidget);
  expect(find.text('Resumen de activación'), findsOneWidget);
  expect(find.text('Revise antes de confirmar.'), findsOneWidget);
  expect(find.text('Empresa'), findsOneWidget);
  expect(find.text('Personas'), findsOneWidget);
  expect(find.text('Activador'), findsOneWidget);
  expect(find.text('Consentimientos'), findsOneWidget);
  expect(find.text('Uso de datos, trazabilidad y expediente SENIAT'),
      findsOneWidget);
  expect(find.text('Confirmar y activar empresa'), findsOneWidget);
  expect(find.text('Recaudos'), findsNothing);
});

testWidgets('el resumen conserva Editar y el error', (tester) async {});
testWidgets('el resumen incompleto no deja confirmar', (tester) async {});

testWidgets('empresa activada', (tester) async {
  await _pumpActivated(tester, activatedAt: DateTime(2026, 7, 28, 10, 45));
  expect(find.text('Empresa activada'), findsOneWidget);
  expect(find.text('Comercial MG, C.A., ya puede usar todos los servicios'),
      findsOneWidget);
  expect(find.text('RIF activo'), findsOneWidget);
  expect(find.text('Activada por'), findsOneWidget);
  expect(find.text('28/07/2026, 10:45'), findsOneWidget);
  expect(find.text('Ir al inicio'), findsOneWidget);
  expect(find.textContaining('Expediente'), findsNothing);
});

testWidgets('esta cuenta ya esta activa', (tester) async {
  await _pumpAlreadyRegistered(tester);
  expect(find.text('Esta cuenta ya está activa'), findsOneWidget);
  expect(find.text('Iniciar sesión'), findsOneWidget);
  expect(find.text('Volver'), findsOneWidget);
});

testWidgets('las esperas hablan de usted', (tester) async {
  expect(find.textContaining('Asociándolo a la empresa'), findsOneWidget);
});

testWidgets('Reintentar sigue funcionando', (tester) async {});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/company_screens_test.dart test/features/onboarding/presentation/company_form_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

Resumen: secciones `Empresa`, con los datos y un «Editar» por bloque; `Personas`, con «Activador» (nombre de la sesión) y una fila por persona del SAREN (cargo y nombre); y `Consentimientos`, con la fila del prototipo. `Razón social`, `RIF`, `Actividad económica`, `Domicilio fiscal` y `Contactos` van en ese orden. Los datos del registro van a continuación.

Final: `OutcomeView` de éxito con el sello animado, y filas de datos. `activatedAt` lo pone el router con `DateTime.now()`. El botón «Ir al inicio» llama a `onContinue`.

Esperas: `SeniatLoadingView`, con «Asociándolo a la empresa y activándola ante el SENIAT…» y «Puede tardar hasta un minuto. No cierre la app.». `ActivationFailed` conserva el motivo y «Reintentar».

Ya activa: `OutcomeView` informativa con el ícono del edificio, el texto de `EmpresaYaActiva`, y `CompanyCard` sin razón social.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding/presentation test/core/router/company_routes_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(onboarding): v3 company summary, waits and final"
```

### Task 10: Contactos, limpieza y cierre

**Files:**
- Modify: `lib/core/router/onboarding_routes.dart`
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
- Modify: `lib/features/onboarding/presentation/company_onboarding_notifier.dart`
- Modify: `test/features/onboarding/presentation/usted_messages_test.dart`
- Modify: `docs/features/onboarding.md`
- Modify: `docs/redesign-v3-backend-gaps.md`
- Modify: `docs/features/company.md`, si menciona pantallas borradas

**Interfaces:**
- Consumes: `companyProcessFor`.
- Produces: `_processFor` no anulable. Sin `OtpVerificationScreen.defaultVerifiedDelay` si queda sin uso.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('contactos de la activacion: paso 4 de 4 en el A', (tester) async {
  await _openContact(tester, CompanySituation.existingUser);
  expect(find.text('Acceso empresarial'), findsWidgets);
  expect(find.text('Paso 4 de 4'), findsOneWidget);
});

testWidgets('contactos de la activacion: paso 5 de 5 en el B', (tester) async {
  await _openContact(tester, CompanySituation.newRif);
  expect(find.text('Activación de empresa'), findsWidgets);
  expect(find.text('Paso 5 de 5'), findsOneWidget);
});

testWidgets('el telefono vuelve a la activacion', (tester) async {});

test('los mensajes del flujo de empresa hablan de usted', () {
  // Todos los textos de CompanyOnboarding, sin Ingresa, Espera, Envíala,
  // Intenta ni Vuelve.
  expect(message, isNot(matches(_tuteo)));
});
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/router/onboarding_routes_test.dart test/features/onboarding/presentation/usted_messages_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

`_processFor` usa `companyProcessFor(activation, 4, 5)` con `_companyActivationOf`. Con todos los contactos en la vista v3, se borran la rama `process == null` de `contact_verification_screens.dart`, `_verifiedDelayFor` y los parámetros que queden sin uso. Los mensajes de `company_onboarding_notifier.dart` pasan a usted.

- [ ] **Step 4: Borrar lo que quedó sin uso**

Run: `fvm flutter analyze`, y buscar usos de `company_demo_source.dart` (`authorizedPeople`, `operatorForLiveness`, `existingCompany`), `OnboardingHeaderTone.company` y `AppButton.success`.
Expected: se borra lo que nadie use. **Se conservan** `OnboardingScaffold`, `OnboardingHeader` y `AddressReviewScreen` mientras `profile_routes.dart` los use (fase 7). `AppButton.error` se conserva para las fases 7 y 8.

- [ ] **Step 5: Actualizar la documentación**

- `docs/features/onboarding.md`: sección de persona jurídica con los procesos, las cédulas de prueba y la frase final de la fase 3 sobre lo que quedaba para la fase 4.
- `docs/redesign-v3-backend-gaps.md`, sección de fase 4: vínculo y estado de la persona con la empresa; solicitudes con rol, aprobación y rechazo; señal de «no pertenece» en `join-person`; `identification-company` con RIF como usuario; recaudos; «Expediente enviado a revisión»; quitar las cédulas de prueba al integrar, porque una persona real podría tener una de esas cédulas.
- Memoria `redesign-figma-make.md`: estado de la fase 4.

- [ ] **Step 6: Verificar todo**

Run: `make ci`
Expected: analyze sin avisos, tests en verde y APK dev compilado.

- [ ] **Step 7: Commit**

```bash
git add -A lib test docs
git commit -m "refactor(onboarding): close the v3 company access phase"
```

## Cierre de la fase

Revisión independiente de toda la fase en un modelo capaz, con este plan, la spec y el Review Focus.
Después se corrigen los críticos e importantes, cada uno con su test en rojo primero, y se para hasta
el visto bueno de Ezequiel en el emulador.
