# Rediseño v3, fase 5 (inicios, perfiles, roles y tareas): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que los inicios personal y de empresa, el selector de perfiles, el cambio de perfil, los
roles simulados y las tareas se vean y se comporten como el prototipo v3, sobre la barra de 5
pestañas, sin perder ninguna integración real.

**Architecture:** el kit gana las piezas de las raíces de pestaña (`AppTabScaffold`,
`TodayCarousel`, `QuickAccessGrid`, aviso emergente). El rol simulado y la solicitud pendiente pasan
a `core/profile` porque los leen dos features. Los avisos del carrusel salen de un repositorio
simulado de `home`. El cambio de perfil sigue siendo `ProfileSwitchNotifier`, el único camino: cambia
cómo se dibuja, no cómo funciona. Las secciones del Inicio viejo se borran, porque sus datos reales ya
viven en Cartelera, Calendario y Declaraciones.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, íconos Lucide, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`: fase 5 de su tabla, «Navegación»,
«Decidido» (selector, rol inicial, accesos rápidos, datos de la empresa), «Simulados» y anexos B y C.

**Referencia visual:**
- `../SeniatApp-03-11/src/app/v3/grupos/inicio.tsx`, `grupos/empresa.tsx` (líneas 147-280, 685-722 y
  887-905), `datos/avisos.ts`, `datos/empresa.ts`, `cuenta.tsx`, `kit.tsx` (547-650, 960-1065) y
  `AppV3.tsx` (98-117, 165-200).
- Publicado: https://app-facturacion-26.vercel.app/#home, `#home-empresa`, `#selector-perfiles`,
  `#perfil-transicion`, `#empresa-tareas`, `#servicios`, `#empresa-menu-mas`.
- Si el código del prototipo y sus notas no coinciden, manda el código.

## Decisiones de esta fase, para el visto bueno de Ezequiel

Son las que el spec no resuelve. Ninguna cambia una integración real.

| # | Tema | Decisión |
|---|---|---|
| 1 | Hoja «Ver la empresa como» | Incluye **Administrador**. El prototipo no lo trae, porque su sesión de administrador oculta el enlace. Como aquí el rol arranca en administrador, sin esa opción no se podría volver a él. Operador sigue oculto: es de facturación |
| 2 | Avatar sin empresas | Lleva a la pestaña Perfil y se anuncia «Perfil». «Decidido» dice que el selector solo aparece para quien tiene empresas reales |
| 3 | Tocar el perfil en uso | Cierra el selector sin pasar por «Cambiando a…»: no se pide un cambio que no cambia nada |
| 4 | Aviso «Solicitud de acceso pendiente» | Dice `RIF J-…, rol autorizado. Espera la aprobación de los accionistas.`, sin razón social, por la regla de «Datos de la empresa» |
| 5 | Texto del RIF en el Inicio personal | «RIF activo» si el comprobante real existe y no está marcado como vencido. Si no, no se muestra nada. El RIF nunca «vence» |
| 6 | Bajada del acceso Cartelera | «Documentos y compromisos», porque el prototipo no tiene ese acceso |
| 7 | Primer aviso «ISLR personal vence…» | Abre la pestaña Cartelera hasta la fase 6, que porta `obligacion-detalle` |
| 8 | Invitaciones del selector | Solo muestra la solicitud pendiente. Las invitaciones llegan en la fase 7 con su único almacén (anexo B, punto 3), porque aceptarlas exige `perfil-empresas` |
| 9 | Destinos que aún no existen | «Vincular otra empresa», «Personas y accesos» y «Actividad y auditoría» abren la pantalla pendiente hasta la fase 8. «Ver solicitud» abre las empresas vinculadas de hoy hasta la fase 7 |
| 10 | Pestaña Servicios personal | Se porta en esta fase, aunque el spec la pone en la 6: la barra no puede tener una pestaña vacía. Sus filas abren las rutas de hoy. «Declarar» abre Mis declaraciones hasta la fase 6, y así las declaraciones reales siguen a la mano |
| 11 | Menú de empresa | Se porta tal cual: sin candados ni selector de rol. Se borran `RestrictedActionScreen` y `RequestAccessScreen`, huérfanas según el anexo B. «Ayuda» abre el Centro de ayuda, porque `ayuda-antifraude` se retiró |

## Global Constraints

- Trato de usted, títulos de 6 palabras como máximo, sin partir RIF, cédulas ni montos.
- Formatos `Bs. 1.250,00` y `30/09/2026`. El RIF nunca «vence».
- `features/*` no se importan entre sí; las pantallas reciben callbacks y el router compone.
- Razón social y datos de una empresa solo tras el punto seguro. Quien solicita acceso no los ve.
- En el selector solo hay empresas reales de `/me`, y se entra con `signin/switch`.
- El rol simulado arranca en **administrador**.
- Cerrar sesión limpia el estado simulado (anexo B, punto 6).
- Fiscalización no existe: ni aviso, ni acceso, ni sección.
- Riverpod 3: reintento desactivado en los providers con I/O. No correr `pub upgrade`. Usar `fvm`.

## Review Focus

1. **Sin empresas:** tocar el avatar nunca abre un selector con «Mis empresas» vacío.
2. **Cuenta propia de empresa, sin persona detrás:** el selector no ofrece perfil personal; con panel
   personal fallido, la fila personal usa `origin.label` y no se queda sin nombre.
3. **Estado simulado entre perfiles:** el rol vuelve a administrador al cambiar de empresa; la
   solicitud sobrevive al cambio de perfil y desaparece al cerrar sesión.
4. **Carrusel:** con un aviso no hay puntos ni giro; con animaciones reducidas no gira; no quedan
   timers vivos al desmontar; todos los avisos miden lo mismo con letra al 200 %.
5. **Doble entrada:** entrar a la empresa muestra una sola transición, nunca «Preparando…» seguido de
   «Cambiando a…», y un error del cambio se sigue viendo.

---

## Mapa de archivos

| Archivo | Responsabilidad |
|---|---|
| `lib/core/widgets/brand_panel.dart` | `BrandPanel`: `PanelMarca` con luz y tres S |
| `lib/core/widgets/today_carousel.dart` | `TodayCarousel` y `TodayNotice` |
| `lib/core/widgets/app_tab_scaffold.dart` | `AppTabScaffold`, `TabHeaderButton`, `ProfileAvatarButton` |
| `lib/core/widgets/quick_access_grid.dart` | `QuickAccessGrid` y `QuickAccessItem` |
| `lib/core/widgets/app_toast.dart` | `showAppToast`: 3,5 s |
| `lib/core/profile/company_role.dart` | `CompanyRole`, `CompanyPermission` (movidos de `features/company`) |
| `lib/core/profile/active_company_role.dart` | Rol simulado activo |
| `lib/core/profile/pending_company_request.dart` | Solicitud pendiente en memoria |
| `lib/core/profile/home_entry.dart` | Estado de «Preparando su inicio» |
| `lib/core/widgets/home_entry_overlay.dart` | Pantalla de paso |
| `lib/core/router/home_entry_tracker.dart` | Detecta la entrada al Inicio |
| `lib/features/home/domain/entities/home_destination.dart` | `HomeDestination` (movido) |
| `lib/features/home/domain/entities/home_notice.dart` | `HomeNotice` |
| `lib/features/home/domain/home_notices_repository.dart` | Contrato de los avisos |
| `lib/features/home/data/home_notices_demo_source.dart` | Tablas de `avisos.ts` |
| `lib/features/home/data/demo_home_notices_repository.dart` | Repositorio simulado |
| `lib/features/home/presentation/profile_selector_view_data.dart` | Datos del selector |
| `lib/features/home/presentation/screens/profile_selector_screen.dart` | `selector-perfiles` |
| `lib/features/home/presentation/screens/services_screen.dart` | `servicios` |
| `lib/features/home/presentation/widgets/home_account_actions.dart` | Campana y avatar de las raíces de pestaña |
| `lib/features/company/presentation/screens/company_status_screen.dart` | «Estado de la empresa» |

---

### Task 1: Piezas del kit para las raíces de pestaña

**Files:**
- Create: `brand_panel.dart`, `today_carousel.dart`, `app_tab_scaffold.dart`, `quick_access_grid.dart`, `app_toast.dart` en `lib/core/widgets/`
- Modify: `lib/core/widgets/app_logo.dart`, `pubspec.yaml` si hace falta el asset
- Test: `test/core/widgets/today_carousel_test.dart`, `app_tab_scaffold_test.dart`, `quick_access_grid_test.dart`, `app_toast_test.dart`

**Interfaces:**
- Produces:
  - `BrandPanel({required Widget child})`
  - `TodayNotice({required String title, required String text, required String actionLabel, required VoidCallback onAction})`
  - `TodayCarousel({required String label, required List<TodayNotice> notices})`
  - `AppTabScaffold({required List<Widget> actions, required List<Widget> children, Key? scrollKey})`
  - `TabHeaderButton({required AppIconData icon, required String label, required VoidCallback onPressed, int count = 0})`
  - `ProfileAvatarButton({required String initials, required VoidCallback onPressed, bool isCompany = false, String semanticLabel = 'Cambiar de perfil'})`
  - `QuickAccessItem({required AppIconData icon, required String title, required String description, required VoidCallback onTap})`
  - `QuickAccessGrid({required List<QuickAccessItem> items})`
  - `showAppToast(BuildContext context, String title, {String? text})`

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('rotates every 5.2 seconds', (tester) async {
  await pumpCarousel(tester, count: 3);
  await tester.pump(const Duration(milliseconds: 5200));
  await tester.pumpAndSettle();
  expect(find.bySemanticsLabel('2 de 3'), findsOneWidget);
});
testWidgets('pauses for 8 seconds after a touch', (tester) async {
  await pumpCarousel(tester, count: 3);
  await tester.drag(find.byType(TodayCarousel), const Offset(-20, 0));
  await tester.pump(const Duration(seconds: 6));
  expect(page(tester), 0);
});
testWidgets('one notice has no dots and never rotates', ...);
testWidgets('reduced motion never rotates', ...); // MediaQuery(disableAnimations: true)
testWidgets('every notice takes the height of the tallest', ...);
testWidgets('dot jumps to its notice', ...);
testWidgets('survives text scale 2 without overflow', ...);
testWidgets('header turns translucent past 8 px of scroll', ...);
testWidgets('count above 9 reads 9+ and announces unread', ...);
testWidgets('company avatar shows the building badge', ...);
testWidgets('quick access grid lays two per row with min height 148', ...);
testWidgets('toast disappears after 3.5 seconds', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/today_carousel_test.dart test/core/widgets/app_tab_scaffold_test.dart test/core/widgets/quick_access_grid_test.dart test/core/widgets/app_toast_test.dart`
Expected: FAIL, las clases no existen.

- [ ] **Step 3: Implement**

Valores del kit: panel con radio 20, `brand900`, luz radial `rgba(92,115,229,0.45)` y `TripleSMark` con
`#2C3679`, `#3A4590`, `#4E5BA3`. Carrusel: el siguiente aviso asoma 12 px, separación 12, etiqueta
amarilla, título 22 bold, texto 14 al 75 %, botón blanco de alto 44 y puntos de 40×4 y 24×4. Altura
común con `IntrinsicHeight` sobre un `Row` medido fuera de escena o con un `Stack` de todos los avisos.
El encabezado mide 60, con `AppLogo` síntesis positivo de alto 28; agregar `AppLogo.synthesis` con el
JPG síntesis horizontal positivo, o el SVG del prototipo convertido a PNG. El avatar lleva degradado
`#1A1F53` a `#2549A8`. El aviso se dibuja con `Overlay`, no con `SnackBar`, para que sobreviva a un
`go`.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets lib/core/widgets/app_logo.dart pubspec.yaml test/core/widgets
git commit -m "feat(core): add the v3 tab root kit pieces"
```

### Task 2: Rol y solicitud simulados en `core/profile`

**Files:**
- Create: `lib/core/profile/active_company_role.dart`, `lib/core/profile/pending_company_request.dart`
- Move: `lib/features/company/domain/entities/company_role.dart` → `lib/core/profile/company_role.dart`
- Modify: `company_workspace.dart`, `company_notifier.dart`, `company_demo_workspace.dart`, `company_more_screen.dart`, `lib/core/router/company_routes.dart`
- Test: `test/core/profile/active_company_role_test.dart`, `test/core/profile/pending_company_request_test.dart`, `test/core/router/company_routes_test.dart`, `test/features/company/presentation/company_screens_test.dart`

**Interfaces:**
- Produces:
  - `CompanyRole.administrator`, con `label: 'Administrador empresarial'`, `personName: 'Administrador PJ Demo'` y todos los permisos. `legalRepresentative.label` pasa a `'Representante legal'`. `shareholder.label` pasa a `'Accionista, 55 %'`.
  - `CompanyPermission.people`: lo tienen administrador y representante.
  - `activeCompanyRoleProvider` y `.notifier.select(CompanyRole role)`.
  - `CompanyRole.demoChoices`: `[administrator, legalRepresentative, accountant, shareholder]`.
  - `PendingCompanyRequest({required String rif, required String role})`.
  - `pendingCompanyRequestProvider` y `.notifier.record(PendingCompanyRequest request)`.

- [ ] **Step 1: Write the failing tests**

```dart
test('starts as administrator', ...);
test('returns to administrator when the active profile changes', ...);
test('workspace follows the active role', ...);
test('pending request survives a profile switch', ...);
test('pending request clears when the session ends', ...);
testWidgets('sending the access request records it', ...); // company_routes_test
testWidgets('a failed request records nothing', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/profile test/core/router/company_routes_test.dart`
Expected: FAIL, los providers no existen.

- [ ] **Step 3: Implement**

`ActiveCompanyRole.build()` hace `ref.watch(activeProfileProvider)` y devuelve `administrator`; así se
reinicia con cada cambio de perfil. `CompanyWorkspaceNotifier.build()` observa el rol y devuelve
`value.withRole(role)`. Se borran `selectRole` y `_RolePicker`. `withRole` conserva `isOwnAccount`, que
hoy pierde. `PendingCompanyRequestNotifier` escucha el `SessionController` y se limpia con
`unauthenticated`. El router registra la solicitud solo tras `requestAccess` exitoso. La cédula 55555555
no la registra: en el panel no hay sesión, y quedaría para quien inicie sesión después.

- [ ] **Step 4: Run them to verify they pass**

Run: `fvm flutter test test/core test/features/company`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(profile): move the simulated role and access request to core"
```

### Task 3: Avisos del carrusel

**Files:**
- Create: los cuatro de `home/domain` y `home/data` del mapa
- Modify: `home_screen.dart`, `home_providers.dart`, `lib/core/router/app_router.dart`
- Test: `test/features/home/data/demo_home_notices_repository_test.dart`

**Interfaces:**
- Consumes: `CompanyRole`, `PendingCompanyRequest` (tarea 2).
- Produces:
  - `HomeDestination`, en domain, con estos valores nuevos: `documents`, `requestStatus`, `companySignatures`, `companyPeople`, `companyFilings`, `companyPayments`, `companyActivity`, `companyStructure`, `companyStatus`, `profileSelector`.
  - `HomeNotice({required String title, required String text, required String actionLabel, required HomeDestination destination})`.
  - `HomeNoticesRepository`, con `List<HomeNotice> personal({PendingCompanyRequest? request})` y `List<HomeNotice> company(CompanyRole role, {required String legalName})`.
  - `homeNoticesRepositoryProvider`.

- [ ] **Step 1: Write the failing test**

```dart
test('personal has ISLR and the document, without fiscalization', () {
  final titles = repo.personal().map((n) => n.title);
  expect(titles, ['ISLR personal vence el 30/09/2026', '1 documento por actualizar']);
});
test('a pending request adds its notice with the RIF and no legal name', () {
  final notice = repo.personal(request: request).last;
  expect(notice.title, 'Solicitud de acceso pendiente');
  expect(notice.text, 'RIF J-00000001-1, rol autorizado. Espera la aprobación de los accionistas.');
  expect(notice.destination, HomeDestination.requestStatus);
});
test('administrator and representative see four notices', ...);
test('accountant sees draft, withholding and portfolio', ...);
test('shareholder sees status, portfolio and structure', ...);
test('the operator keeps portfolio and tasks while invoicing is hidden', ...);
test('notices never exceed four', ...);
```

- [ ] **Step 2: Run it to verify it fails**

Run: `fvm flutter test test/features/home/data/demo_home_notices_repository_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Copiar los textos exactos de `datos/avisos.ts`, sin el aviso de fiscalización. El aviso del accionista
«Comercializadora Horizonte está activa» usa `legalName`, la razón social real.

- [ ] **Step 4: Run it to verify it passes**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(home): add the simulated today notices"
```

### Task 4: Inicio personal

**Files:**
- Modify: `personal_home_view.dart`, `home_screen.dart`
- Test: `test/features/home/presentation/home_screens_test.dart`

**Interfaces:**
- Consumes: tareas 1, 2 y 3.
- Produces:
  - `PersonalHomeView({required PersonalDashboard data, required List<HomeNotice> notices, required ValueChanged<HomeDestination> onDestination})`.
  - `HomeAccountActions({required ValueChanged<HomeDestination> onDestination})`, en `home/presentation/widgets`: campana y avatar del perfil activo, con los datos de `homeProvider`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('greets with the real name, RIF and company count', ...);
// 'Perfil personal', 'Hola, Mariana', 'RIF V-…, 1 empresa vinculada', 'RIF activo'
testWidgets('says sin empresas vinculadas with none', ...);
testWidgets('hides RIF activo when the certificate is missing or expired', ...);
testWidgets('shows Para usted hoy with the pending request', ...);
testWidgets('quick accesses are Mi RIF, Mis pagos, Documentos and Cartelera', ...);
testWidgets('each quick access and notice reports its destination', ...);
testWidgets('avatar opens the selector with companies', ...);
testWidgets('avatar opens Perfil and reads Perfil without companies', ...);
testWidgets('bell shows the unread count', ...);
testWidgets('loading uses the Seniat loader', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/home/presentation/home_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`PersonalHomeView` usa `AppTabScaffold`, el saludo, `TodayCarousel` y `QuickAccessGrid`. Las iniciales
salen de `initialsOf(fullName)`. `HomeScreen` conserva sus estados `failed`, error y reintento, y deja de
observar `upcomingCommitmentsProvider` y `recentFilingsProvider`. La vista de error sigue igual.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(home): rebuild the personal home on the v3 design"
```

### Task 5: Inicio de empresa, roles y estado

**Files:**
- Create: `company_status_screen.dart`
- Modify: `company_home_view.dart`, `home_screen.dart`, `company_workspace_routes.dart`
- Test: `test/features/home/presentation/home_screens_test.dart`, `test/features/company/presentation/company_screens_test.dart`

**Interfaces:**
- Consumes: tareas 1, 2 y 3.
- Produces:
  - `CompanyHomeView({required CompanyDashboard data, required CompanyRole role, required List<HomeNotice> notices, required ValueChanged<HomeDestination> onDestination, required ValueChanged<CompanyRole> onRoleSelected})`.
  - `CompanyWorkspaceRoutes.status = '/empresa/estado'`.
  - `CompanyStatusScreen({VoidCallback? onBack})`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('shows the real name, RIF and the role tag', ...);
// 'RIF J-…, activa'; 'Administrador PJ Demo, administrador empresarial'
testWidgets('starts as administrator with its four notices', ...);
testWidgets('the role sheet lists four roles, without the operator', ...);
testWidgets('choosing a role changes notices and accesses', ...);
testWidgets('fourth access is Personas y accesos with the people permission', ...);
testWidgets('fourth access is Documentos without it', ...);
testWidgets('Ver el estado de la empresa opens the status screen', ...);
testWidgets('status screen shows the real name and the simulated rows', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/home/presentation/home_screens_test.dart test/features/company/presentation/company_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Título 28 bold; etiqueta neutra sin punto; enlace «Demo: cambiar de rol» de 12. Hoja «Ver la empresa
como» con `OptionCard` y la nota «Demo: el rol cambia lo que ve en tareas, declaraciones, pagos y
firmas.». La fila «Ver el estado de la empresa» dice «Inicio, Carlos Rivas, representante. Sin fecha
límite.» y lleva la etiqueta «Consulta». Filas de estado: Estado del RIF, Representante legal, Cartelera
fiscal, Declaraciones y Próximo vencimiento, con los valores del prototipo. El avatar lleva el edificio.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(home): rebuild the company home with simulated roles"
```

### Task 6: Selector de perfiles

**Files:**
- Create: `profile_selector_view_data.dart`, `profile_selector_screen.dart`
- Modify: `home_screen.dart`, `lib/core/router/app_router.dart`, `lib/core/router/routes.dart`
- Delete: `profile_switcher_sheet.dart`
- Test: `test/features/home/presentation/profile_selector_screen_test.dart`, `test/core/router/app_router_test.dart`

**Interfaces:**
- Consumes: `homeProvider`, `sessionLinksProvider`, `pendingCompanyRequestProvider`, `profileSwitchProvider`.
- Produces:
  - `Routes.profileSelector = '/perfiles'`.
  - `ProfileSelectorScreen({VoidCallback? onBack, VoidCallback? onLinkCompany, VoidCallback? onRequests})`.
  - `profileSelectorData(HomeDashboard data, SessionLinks links)`, que devuelve `ProfileSelectorViewData`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('lists the person and the real companies', ...);
testWidgets('marks the active profile as En uso', ...);
testWidgets('each company carries the three summary tags', ...);
testWidgets('tapping a company selects it through the switch notifier', ...);
testWidgets('tapping the active profile only goes back', ...);
testWidgets('a pending request shows with Pendiente and no legal name', ...);
testWidgets('no request hides the section', ...);
testWidgets('own company account hides the personal section', ...);
testWidgets('personal row falls back to the origin when the panel failed', ...);
testWidgets('Vincular otra empresa reports its callback', ...);
testWidgets('a failed switch leaves the selector open', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/home/presentation/profile_selector_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Título «Seleccionar perfil», bajada «Cada perfil tiene sus propias obligaciones y permisos.», y pie
«Los datos del perfil personal están separados de los de cada empresa. Cambiar de perfil no cambia su
sesión.». La lógica de `homeCompany` que hoy vive en `_companyHome` pasa a `profileSelectorData`. Los
RIF van con guiones que no se parten.

- [ ] **Step 4: Run them to verify they pass**

Run: `fvm flutter test test/features/home test/core/router/app_router_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(home): replace the profile sheet with the v3 selector"
```

### Task 7: «Cambiando a…» y «Preparando su inicio»

**Files:**
- Create: `lib/core/profile/home_entry.dart`, `lib/core/widgets/home_entry_overlay.dart`, `lib/core/router/home_entry_tracker.dart`
- Modify: `profile_switch_notifier.dart`, `profile_switch_overlay.dart`, `lib/bootstrap.dart`, `lib/core/router/app_router.dart`, `lib/core/router/onboarding_routes.dart`
- Test: `test/core/profile/profile_switch_notifier_test.dart`, `test/core/widgets/profile_switch_overlay_test.dart`, `test/core/widgets/home_entry_overlay_test.dart`, `test/core/router/home_entry_tracker_test.dart`

**Interfaces:**
- Produces:
  - `ProfileSwitchInProgress(String title, {String? detail})`.
  - `profileSwitchPauseProvider`, un `Duration` de 1600 ms.
  - `select(ActiveProfile target, {bool entering = false})`.
  - `homeEntryProvider` y `.notifier.announce()`.
  - `homeEntryText(TaxpayerIdentity? identity)`, que devuelve `String`.
  - `HomeEntryTracker.isEntry({required String? from, required String to})`, que devuelve `bool`.

- [ ] **Step 1: Write the failing tests**

```dart
test('switch title and detail follow the prototype', ...);
// 'Cambiando a EXICOL C.A.' / 'RIF J-…, perfil de empresa'
// 'Cambiando a José Pérez' / 'RIF V-…, perfil personal'
test('waits the pause on success', ...);
test('fails at once without waiting the pause', ...);
test('entering shows the company preparation text and no detail', ...);
testWidgets('in progress covers the app with the full loader', ...);
test('login, activation and notification setup enter home', ...);
test('splash and pushed routes do not', ...);
test('text greets the first name, and the company has its own', ...);
testWidgets('preparation lasts 1.4 seconds and fades out', ...);
testWidgets('reduced motion skips the preparation', ...);
testWidgets('no preparation while a switch is in progress', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/profile test/core/widgets/profile_switch_overlay_test.dart test/core/widgets/home_entry_overlay_test.dart test/core/router/home_entry_tracker_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Con `entering`, el título es «Preparando el inicio de la empresa» y la pausa es de 1400 ms.
`enterCompanyHome` llama a `select(..., entering: true)` **antes** del `go`, para que el rastreador
encuentre el cambio en curso y no anuncie otra transición. `goRouterProvider` conecta
`router.routerDelegate.addListener` con el rastreador. El aviso de error del overlay no cambia. Los
tests que hacen `pumpAndSettle` sobre un cambio sobrescriben la pausa con `Duration.zero`.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(profile): show the v3 switch and home entry transitions"
```

### Task 8: Barra de 5 pestañas y Servicios

**Files:**
- Create: `services_screen.dart`
- Modify: `home_shell.dart`, `lib/core/router/app_router.dart`, `lib/core/router/routes.dart`, `company_more_screen.dart`
- Delete: `company_permission_screens.dart`, sus rutas y sus tests
- Test: `test/features/home/presentation/home_shell_test.dart`, `services_screen_test.dart`, `test/core/router/app_router_test.dart`, `test/features/company/presentation/company_screens_test.dart`

**Interfaces:**
- Produces:
  - `Routes.homeServices = '/home/servicios'`, en lugar de `homeMore`.
  - `Routes.invoices = '/facturas'`, fuera del shell.
  - `ServicesDestination`, con `taxId`, `payments`, `filings`, `documents`, `notifications`, `consultations` y `assistant`.
  - `ServicesScreen({required List<Widget> actions, required ValueChanged<ServicesDestination> onDestination})`.
  - `CompanyMoreScreen({required List<Widget> actions, ValueChanged<CompanyDestination>? onDestination})`. El router le pasa `HomeAccountActions`, porque `company` no puede importar `home`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('the bar has the five tabs in order', ...);
// Inicio, Cartelera, Calendario, Servicios, Perfil
testWidgets('the active tab uses the light pill with the navy icon', ...);
testWidgets('Servicios opens the personal list on a personal profile', ...);
testWidgets('Servicios opens the company menu on a company profile', ...);
testWidgets('changing profile on Servicios swaps the content', ...);
testWidgets('the company menu has the eleven rows, without locks', ...);
testWidgets('the company menu shows the role under the title', ...);
testWidgets('every row reaches its route or the pending screen', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/home/presentation test/core/router/app_router_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Cinco ramas, en el orden de las pestañas. La rama Servicios elige la pantalla con
`activeProfileProvider`. Se quita `tabsFor` y el salto de rama huérfana: ya no hay ramas sin pestaña.
Barra blanca con borde arriba, sin esquinas ni sombra, pastilla de 56×32 en `brand50`, ícono de 21,
`LayoutGrid` en Servicios y `House` en Inicio. Las secciones de Servicios son «Mi RIF y pagos»,
«Documentos» y «Ayuda y comunicación», sin Fiscalización.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat(home): rebuild the shell with the five v3 tabs"
```

### Task 9: Mis tareas

**Files:**
- Modify: `company_work_screens.dart`, `company_demo_workspace.dart`, `company_work.dart`, `company_workspace_routes.dart`
- Test: `test/features/company/presentation/company_screens_test.dart`

**Interfaces:**
- Consumes: `showAppToast`, `activeCompanyRoleProvider`.
- Produces:
  - `CompanyTaskDestination`, con `filings`, `people`, `portfolio`, `payments` y `home`.
  - `CompanyTasksScreen({VoidCallback? onBack, ValueChanged<CompanyTaskDestination>? onOpen})`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('lists the tasks of the active role with module, author and limit', ...);
testWidgets('invoicing tasks stay hidden', ...);
testWidgets('administrator sees the prototype empty state', ...);
// 'Sin tareas pendientes' / 'No tiene acciones asignadas para este rol en este momento.'
testWidgets('high priority uses the red tag and medium the amber one', ...);
testWidgets('the sheet shows Módulo, Origen, Límite and Estado', ...);
testWidgets('Abrir closes the sheet and reports the module', ...);
testWidgets('Marcar como revisada tags the row and shows the toast', ...);
testWidgets('a reviewed task disables the button', ...);
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/company/presentation/company_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Reemplazar las tareas de la demo por `TAREAS` de `datos/empresa.ts`, con sus roles. El prototipo no da
tareas al administrador, y se respeta. «Revisada» vive en el estado de la pantalla, como en el
prototipo. El subtítulo es `{persona}, {rol en minúsculas}`.

- [ ] **Step 4: Run them to verify they pass**

Run: el mismo comando.
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(company): rebuild the task list on the v3 design"
```

### Task 10: Limpieza, documentación y cierre

**Files:**
- Delete: `dashboard_hero.dart`, `dashboard_layout.dart`, `situation_card.dart`, `quick_action_grid.dart`, `task_card.dart`, `portfolio_card.dart`, `linked_companies_card.dart`, `recent_filings_section.dart`, `upcoming_commitments_section.dart`, `deadline_row.dart`, `filing_row.dart` y `commitments_status_line.dart`, si `grep` confirma que nadie más los usa
- Modify: `lib/features/home/domain/home_repository.dart` y su implementación si `recentFilings` queda sin uso; `docs/features/home.md`, `docs/features/company.md`, `docs/redesign-v3-backend-gaps.md`, `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`
- Test: la suite completa

- [ ] **Step 1: Confirm nothing references the old pieces**

Run: `grep -rn "DashboardHero\|SituationCard\|QuickActionGrid\|ProfileSwitcherSheet\|RestrictedActionScreen\|homeMore" lib test`
Expected: sin resultados tras borrar.

- [ ] **Step 2: Confirm no real integration was lost**

Comprobar con `grep` que `upcomingCommitments`, `transacciones`, `profile/me`, `signin-switch` y `signin-back` siguen llamándose desde Cartelera, Calendario, Declaraciones y el cambio de perfil. Si `recentFilings` se borra, comprobar que `DeclarationsScreen` tiene su propia llamada.

- [ ] **Step 3: Update docs**

`gaps`: roles, tareas, carrusel, solicitudes en Inicio, resumen de empresa del selector e invitaciones.
Spec: las decisiones de esta fase en «Decidido».

- [ ] **Step 4: Run the full check**

Run: `make ci`
Expected: analyze sin avisos, todos los tests en verde y APK dev compilado.

- [ ] **Step 5: Commit**

```bash
git add -A lib test docs
git commit -m "refactor(home): close the v3 homes and profiles phase"
```

## Reparto con Codex

Van a `codex:codex-rescue`, por ser repetitivas: el traslado de la tarea 2, las filas de la tarea 8 y
los borrados de la tarea 10. El encargo le dice que no corra `flutter test`, porque su sandbox lo
bloquea. Las corro yo al revisar, y cuento qué pedí y qué volvió. El carrusel, las transiciones y el
selector los hago yo.

## Cierre de la fase

Revisión independiente de la rama completa, con la sección Review Focus. Capturas al lado del
prototipo en `home`, `home-empresa`, `selector-perfiles`, `perfil-transicion`, `empresa-tareas`,
`servicios` y `empresa-menu-mas`. Se para hasta el visto bueno de Ezequiel.
