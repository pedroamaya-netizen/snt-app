# Permisos por cargo en la empresa (T1, MR 1) — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la app muestre en la empresa solo las acciones que el cargo de la persona permite, leídas
de `GET /api/taxpayers/companies/me/session`, que no ofrezca resolver la propia solicitud y que el
aviso de error se vea como error.

**Architecture:** `/companies/me/session` lo usan dos features (company y profile), así que vive en
`core/company_session/`, con el mismo patrón que `core/relationships/`: API retrofit, DTO leído a
mano, entity, fuente con `Result` y un provider que observa la identidad de la sesión. Las pantallas
dejan de usar `companyAccessAdminProvider` («cualquiera en la empresa administra», 2026-11-10) y
preguntan por una acción concreta. Si la sesión no se puede leer, la app no ofrece ninguna acción
de administración: la autoridad es el backend.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit, mocktail.

**Spec:** `../docs/T1 Roles y permisos dentro de la empresa - solución (2026-11-26).md` (raíz del
workspace SENIAT); Bruno `core-backend` `origin/develop:docs/api-docs/tax-payer/empresa/sesion/01-sesion.yml`.
Alcance decidido por Ezequiel (2026-11-26): solo los puntos 1 a 3 (MR 1, ya en `develop`); `purpose`,
`accessAdmin` y el `PATCH` (MR 2) quedan para cuando lleguen a dev.

## Global Constraints

- Contrato de `GET /api/taxpayers/companies/me/session` (Bruno):
  `{ company: {rif, legalName}, person: {rif, name} | null, role: {code, label}, permissions: [..] }`.
  Permisos conocidos: `APPROVE_ACCESS_REQUESTS`, `INVITE_USERS`, `REVOKE_USERS`,
  `CANCEL_INVITATIONS`, `PAY_ONLINE`, `DOWNLOAD`, `MANAGE_COMPANY_DATA`. Uno desconocido se ignora.
  `role.code` es solo etiqueta: **no decide nada** (spec, «Permisos por cargo»).
- Errores: `403 COMPANY_SESSION_MEMBERS_ONLY` (sin cargo vigente) y, en las acciones,
  `403 COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE`, `409 RELATIONSHIP_RESOLVE_OWN_REQUEST`.
- Permiso por acción de la app:
  - Pestaña Solicitudes, Aprobar y Rechazar → `APPROVE_ACCESS_REQUESTS`.
  - «Invitar usuario» y la pantalla Invitar → `INVITE_USERS`.
  - Cancelar una invitación → `CANCEL_INVITATIONS`.
  - «Administrar acceso» (revocar) en la ficha del usuario → `REVOKE_USERS`.
  - «Nueva sucursal», la pantalla de alta y Actualizar RIF con la sesión de una empresa →
    `MANAGE_COMPANY_DATA`.
- Fallar cerrado: cargando, con error o con `403 COMPANY_SESSION_MEMBERS_ONLY`, ningún permiso.
- Con `USE_FAKE_AUTH` la sesión sale del rol simulado (`activeCompanyRoleProvider`): un rol con
  `CompanyPermission.people` tiene todos los permisos; el resto, solo `DOWNLOAD`. Detrás de
  `AppConfig.useFakeAuth` primero en la condición (CLAUDE.md §5).
- El provider observa `sessionTaxpayerProvider` y `companyScopeProvider` (trampa de CLAUDE.md: el
  `signin-switch` no pasa por `unauthenticated`), con `@Riverpod(retry: _noAutoRetry)`.
- Reglas de CLAUDE.md: `core/` no importa `features/`; dartdoc en todo lo público; textos con
  acentos; `make gen` tras tocar `@riverpod`/`@RestApi`; commits en inglés.
- Copia nueva:
  - Banner de solo lectura: título `Vista de solo lectura`, texto
    `Tu cargo en la empresa te permite consultar. Aprobar, invitar y revocar accesos depende del cargo de cada persona.`
  - Solicitud propia: `Es tu solicitud: la aprueba otra persona de la empresa.`
  - Sin permiso para datos de la empresa: `Tu cargo en la empresa no permite cambiar sus datos ni registrar sucursales.`
  - Sin permiso para invitar (pantalla Invitar): se mantiene `Sin permisos de administración` con
    `Tu cargo en la empresa no permite invitar usuarios.`

## Review Focus

1. **Cambio de empresa con la pantalla abierta.** Tras `signin-switch` a otra empresa, los permisos
   son los de la nueva; nunca quedan los de la anterior. Test en Task 2 (provider vuelve a leer al
   cambiar la identidad).
2. **Cargo que solo aprueba (02, 05).** Ve la pestaña Solicitudes con Aprobar/Rechazar, pero no
   «Invitar usuario», ni Cancelar invitación, ni «Administrar acceso». Test en Task 3.
3. **`/session` falla por red.** No aparece ninguna acción de administración y la pantalla sigue
   mostrando lo que se puede leer, sin trabarse. Test en Task 3.
4. **Su propia solicitud en la bandeja** (comparada por RIF, sin guiones ni ceros a la izquierda de
   la cédula). Se ve, pero sin Aprobar ni Rechazar. Test en Task 3.
5. **Perfil personal.** Fuera de una empresa el provider no llama a `/session`. Test en Task 2.

---

### Task 1: el aviso de error se ve como error

**Files:**
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart:37-50` (`_report`)
- Test: `test/features/company/presentation/company_people_screens_test.dart`

- [ ] **Step 1: test** `un rechazo del servidor sale con el aviso de error`: aprobar una solicitud con
  el repositorio respondiendo `Error(UnauthorizedFailure(code: 'COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE', message: 'x'))`
  → el aviso «No se pudo completar» tiene `AppToastTone.error` (buscar el ícono de error del
  toast, o el widget del toast con ese tono, como haga `test/core/widgets/app_toast_test.dart`).
- [ ] **Step 2:** `fvm flutter test test/features/company/presentation/company_people_screens_test.dart` → FAIL.
- [ ] **Step 3:** pasar `tone: AppToastTone.error` en la rama `Error` de `_report`.
- [ ] **Step 4:** → PASS. **Commit** `fix(company): show failed access operations as errors`

### Task 2: `core/company_session`, permisos de la sesión de empresa

**Files:**
- Create: `lib/core/company_session/company_session_api.dart` (retrofit)
- Create: `lib/core/company_session/company_session.dart` (entity + enum + DTO parse)
- Create: `lib/core/company_session/company_session_providers.dart`
- Test: `test/core/company_session/company_session_test.dart`, `test/core/company_session/company_session_providers_test.dart`

**Interfaces:**
- Produces:
  - `enum CompanyAction { approveAccessRequests, inviteUsers, revokeUsers, cancelInvitations, payOnline, download, manageCompanyData }`
    con `static CompanyAction? fromCode(String code)` (`APPROVE_ACCESS_REQUESTS` → `approveAccessRequests`, …).
  - `@immutable class CompanySession { const CompanySession({required String roleLabel, required Set<CompanyAction> permissions}); bool can(CompanyAction action); static const none = CompanySession(roleLabel: '', permissions: {}); factory CompanySession.fromJson(Map<String, dynamic> json); }`
    (`fromJson` tolera `permissions` ausente o con basura: lo que no es un código conocido se
    descarta).
  - `CompanySessionApi.session()` → `@GET('/api/taxpayers/companies/me/session')`, `Future<dynamic>`
    (trampa de retrofit con `Map`), `Accept-Language: es`.
  - `@Riverpod(retry: _noAutoRetry) Future<CompanySession?> companySession(Ref ref)`:
    `null` fuera de un perfil de empresa (sin llamar a la red); con `USE_FAKE_AUTH`, la sesión del rol
    simulado; si no, la API. `403 COMPANY_SESSION_MEMBERS_ONLY` → `CompanySession.none`. Otro fallo
    → lanza `FailureException`.
  - `@riverpod bool companyCan(Ref ref, CompanyAction action)`: `true` solo con
    `companySession` en `AsyncData` y `can(action)`. Cargando o con error, `false`.

- [ ] **Step 1: tests de la entity** (`company_session_test.dart`):
  - `lee el ejemplo de Bruno del accionista` → `permissions == {approveAccessRequests, payOnline, download}`, `roleLabel == 'Accionista'`.
  - `ignora permisos desconocidos y basura` (`['FOO', 3, null, 'DOWNLOAD']` → `{download}`).
  - `sin permissions no puede nada`; `none.can(x) == false` para todas.
- [ ] **Step 2: tests del provider** (`company_session_providers_test.dart`, container con la API mockeada):
  - `en el perfil personal no llama a la red y da null`.
  - `en una empresa lee /session`; `companyCan(approveAccessRequests)` true y `companyCan(inviteUsers)` false con el JSON del accionista.
  - `403 COMPANY_SESSION_MEMBERS_ONLY da none`.
  - `un fallo de red deja companyCan en false`.
  - `vuelve a leer al cambiar la identidad de la sesión` (el patrón de `companyRelations` con `sessionTaxpayerProvider`).
  - `con USE_FAKE_AUTH`: solo si el test puede fijarlo; si no, cubrir la función pura que mapea `CompanyRole` → `CompanySession`.
- [ ] **Step 3:** `fvm flutter test test/core/company_session` → FAIL.
- [ ] **Step 4:** implementar; `make gen`.
- [ ] **Step 5:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 6: commit** `feat(company): read the person's permissions from the company session`

### Task 3: las pantallas de accesos preguntan por cada permiso

**Files:**
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart` (líneas 485-620 lista y bandeja; 841 Invitar; 1114-1150 ficha; `_showRequest` y `_showInvitation`)
- Modify: `lib/features/company/presentation/company_notifier.dart:257-268` (borrar `companyAccessAdmin`)
- Modify: `lib/features/company/domain/entities/company_access.dart` (`AccessEntry.isOwn`)
- Modify: `lib/features/company/data/api_company_people_repository.dart` (`_entry` marca `isOwn`)
- Modify: `lib/features/home/presentation/screens/home_screen.dart` solo si usa `companyAccessAdminProvider` (hoy usa `activeCompanyRoleProvider`, que no se toca)
- Test: `test/features/company/presentation/company_people_screens_test.dart`, `test/features/company/data/api_company_people_repository_test.dart`

**Interfaces:**
- Consumes: `companyCanProvider(CompanyAction)` (Task 2).
- Produces: `AccessEntry({..., bool isOwn = false})`.

- [ ] **Step 1: tests** (sobreescribiendo `companySessionProvider` con un `CompanySession` fijo):
  - `quien solo aprueba (02/05)`: ve «Solicitudes (n)» con Aprobar y Rechazar en la hoja; no ve
    «Invitar usuario», ni «Invitaciones por aceptar», ni «Administrar acceso» en la ficha.
  - `el representante legal ve todo` (los siete permisos).
  - `un cargo sin permisos (solo DOWNLOAD)` ve el banner de solo lectura con la copia nueva, solo su
    propia fila en Usuarios, y la pestaña Solicitudes con el vacío de hoy.
  - `si /session falla` no hay ninguna acción de administración y la lista se ve.
  - `con INVITE_USERS pero sin CANCEL_INVITATIONS` la hoja de la invitación no ofrece Cancelar.
  - `la pantalla Invitar sin INVITE_USERS` muestra el vacío con la copia nueva.
  - `la propia solicitud` muestra la copia de solicitud propia y no ofrece Aprobar ni Rechazar.
  - Repositorio: `_entry marca isOwn` cuando el RIF del solicitante es el de `links.origin` (con
    `V-1234567` frente a `V01234567`).
- [ ] **Step 2:** correr los dos archivos → FAIL.
- [ ] **Step 3:** reemplazar `admin` por tres booleanos leídos con `companyCanProvider`
  (`canApprove`, `canInvite`, `canRevoke`) y `canCancel` en la hoja de la invitación. Quien ve a
  todos los usuarios: `canApprove || canInvite || canRevoke` (como hoy con `admin`). Borrar
  `companyAccessAdminProvider` y su dartdoc; `make gen`.
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): offer access actions by the person's permissions`

### Task 4: datos de la empresa (`MANAGE_COMPANY_DATA`)

**Files:**
- Modify: `lib/core/router/company_workspace_routes.dart:154-165` (`onAdd` solo con el permiso)
- Modify: `lib/features/company/presentation/screens/new_branch_screen.dart` (vacío sin permiso)
- Modify: `lib/features/profile/presentation/screens/rif_update_screen.dart` (`blockedMessage`, como `ChangePasswordScreen`)
- Modify: `lib/core/router/profile_routes.dart` (`_rifUpdateScreen` pasa el mensaje en un perfil de empresa sin el permiso)
- Test: `test/features/company/presentation/company_screens_test.dart` (Establecimientos), `test/features/company/presentation/new_branch_screen_test.dart`, el test de Actualizar RIF (`grep -rl RifUpdateScreen test`), y uno de router si ya existe el patrón

- [ ] **Step 1: tests**: Establecimientos sin el permiso no muestra «Nueva sucursal» y con él sí;
  la pantalla de alta sin el permiso muestra el vacío con la copia y no el formulario; Actualizar
  RIF con `blockedMessage` muestra el mensaje y no el asistente; en el perfil personal Actualizar
  RIF no se bloquea.
- [ ] **Step 2:** correr → FAIL.
- [ ] **Step 3:** implementar. La tarea «nueva sucursal» del Inicio de empresa no se toca: abre la
  pantalla de alta, que ya muestra el vacío.
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): gate company data changes by permission`

### Task 5: documentación y cierre

**Files:**
- Modify: `docs/features/company.md` (endpoint `/companies/me/session`, la tabla de permisos por
  acción, fallar cerrado, la decisión del 2026-11-10 reemplazada, la solicitud propia, tests)
- Modify: `docs/features/profile.md` (Actualizar RIF bloqueado sin `MANAGE_COMPANY_DATA`)
- Modify: `docs/backend-pendientes.md` (B-01 y B-02 de §7: MR 1 y el 05 en `develop` el
  2026-11-26, integrado en la app; MR 2 pendiente con el DBA; fila en «Lo que le toca a la app»:
  probar con un 01, un 02 y un 06 en dev)

- [ ] **Step 1:** actualizar los tres docs.
- [ ] **Step 2:** `make ci` → verde.
- [ ] **Step 3: commit** `docs(company): document permissions from the company session`
- [ ] **Step 4 (manual, en dev):** entrar con `signin-switch` como 01, como 02 y como 06 en una
  empresa de prueba y comparar lo que ofrece la app con la tabla de la spec.
