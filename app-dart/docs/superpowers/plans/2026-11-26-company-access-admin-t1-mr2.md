# Administrador de accesos y cambio de rol (T1, MR 2) — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la app pida y ofrezca solo los cargos que backend permite (con su resumen), reconozca la
marca de administrador de accesos y cambie el rol y la marca de un miembro con el `PATCH` real.

**Architecture:** el cliente de relaciones (`core/relationships/`) suma `purpose`, `accessAdmin` y el
`PATCH`. En la feature company, una entity nueva `RoleOption` (código, nombre, resumen, si es el
preseleccionado) reemplaza a `CatalogOption` para los cargos, en «Vincular otra empresa» e
«Invitar». `CompanyMember` gana la marca y sabe si su cargo se puede cambiar; el cambio local en
memoria del notifier se reemplaza por el repositorio.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, retrofit, mocktail.

**Spec:** `../docs/T1 Roles y permisos dentro de la empresa - solución (2026-11-26).md` y Bruno de
`core-backend` en `3a58a78c` (develop, 2026-11-26): `relaciones/cargos-solicitables.yml`,
`relaciones/juridica/08-cambiar-rol.yml`, `06-invitar-persona.yml`, `03-aprobar-solicitud.yml`,
`relaciones/natural/03-crear-solicitud.yml`, `05-aceptar-invitacion.yml`, `01-relaciones-*.yml`.
Sigue a `2026-11-26-company-permissions-t1.md` (MR 1, ya en dev).

## Global Constraints

- Contrato (Bruno, `3a58a78c`):
  - `GET /api/taxpayers/relationships/roles?purpose=REQUEST|INVITE` → `[{code, description, default?, summary?}]`;
    `default` y `summary` solo viajan con `purpose`. `REQUEST` = solo el 06; `INVITE` = 02 a 09,
    `default: true` en el 06. Sin `purpose`, 01 a 09 como siempre. `400 RELATIONSHIP_ROLE_PURPOSE_UNKNOWN`.
  - `accessAdmin: bool` en cada relación de `companies/me/relationships` y `relationships/me`.
  - `PATCH /api/taxpayers/companies/me/relationships/{personRif}` con `{relationCode?, accessAdmin?}`
    (al menos uno) → 200 con las relaciones vigentes de la persona. Errores: `400
    RELATIONSHIP_MEMBER_CHANGE_EMPTY | RELATIONSHIP_ROLE_NOT_OFFERABLE | RELATIONSHIP_ROLE_UNKNOWN`,
    `403 RELATIONSHIP_COMPANY_ONLY | COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE`, `404
    RELATIONSHIP_MEMBER_NOT_FOUND`, `409 RELATIONSHIP_MEMBER_CHANGE_OWN |
    RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE | RELATIONSHIP_INVITATION_ALREADY_AUTHORIZED |
    RELATIONSHIP_MEMBER_LAST_LEGAL_REPRESENTATIVE`. Permiso: `REVOKE_USERS`.
  - Pedir otro que el 06: `400 RELATIONSHIP_ROLE_NOT_REQUESTABLE`. Invitar con 01: `400
    RELATIONSHIP_ROLE_NOT_OFFERABLE`. Aprobar o aceptar una solicitud/invitación de 01 de antes del
    26/11: `409 RELATIONSHIP_ROLE_NOT_OFFERABLE` (rechazar sí se puede).
- Reglas de negocio (spec): la marca da aprobar, invitar, cancelar y revocar, no datos de la empresa
  ni pagar; se escribe en todas las relaciones vigentes y cuenta si está en cualquiera; el cargo solo
  cambia si la persona tiene **una sola** relación creada en la app (por solicitud o invitación
  aprobada); para el último administrador **solo cuenta el 01**: quitar la marca nunca bloquea;
  nadie cambia su propio rol.
- Invitar como administrador es en dos pasos (Bruno `06-invitar-persona`): se invita y, cuando la
  persona acepta, se da la marca con el `PATCH`. La app no lo automatiza.
- Decisiones de este plan (revisables por Ezequiel):
  - «Vincular otra empresa» mantiene el paso 3 «Rol solicitado», pero como tarjetas con el resumen
    (`ChoiceRadioCard`), no un selector: con un solo cargo se ve el 06 ya elegido.
  - El resumen de backend (`summary`) reemplaza a los textos locales de `accessRoles` en Invitar y en
    el cambio de rol. `accessRoles` queda solo para `USE_FAKE_AUTH`.
  - En la ficha, «Cambiar rol» abre una hoja con la opción «Administra los accesos» (siempre, salvo
    uno mismo) y, si el cargo se puede cambiar, los cargos de `purpose=INVITE`.
- Reglas de CLAUDE.md: `statusCode` solo en `error_mapper.dart`; decidir por `code`; dartdoc en todo
  lo público; `make gen` tras `@RestApi`/`@riverpod`; las clases con `List` no usan freezed; commits
  en inglés.

## Review Focus

1. **Un miembro con relación del padrón y otra de la app.** El cargo de la de la app se puede
   cambiar; con dos relaciones de la app, no (solo la marca). Test en Task 3 (`canChangeCargo`).
2. **Quitar la marca al único que la tiene.** Nunca se bloquea en la app (solo cuenta el 01). Test
   en Task 3.
3. **Uno mismo en la ficha.** No se ofrece cambiar el propio rol ni la propia marca. Test en Task 3.
4. **Catálogo de cargos vacío o sin `default`.** Se preselecciona el primero; vacío muestra el vacío
   de hoy. Test en Task 2.
5. **Solicitud o invitación de 01 de antes del 26/11.** Solo se ofrece Rechazar, con el motivo.
   Test en Task 4.

---

### Task 1: cliente de relaciones con `purpose`, `accessAdmin` y el `PATCH`

**Files:**
- Modify: `lib/core/relationships/relationship_dtos.dart` (`RelationshipRoleDto` +`preselected`, +`summary`; `RelationshipDto` +`accessAdmin`)
- Modify: `lib/core/relationships/relationships_api.dart` (`roles({@Query('purpose') String? purpose})`, `@PATCH changeMember`)
- Modify: `lib/core/relationships/relationships_source.dart` (`roles({String? purpose})`, `changeMember`)
- Test: `test/core/relationships/relationship_dtos_test.dart`, `test/core/relationships/relationships_source_test.dart`

**Interfaces:**
- Produces:
  - `RelationshipRoleDto({required String code, required String description, bool preselected = false, String? summary})`
    — `preselected` lee `default == true`.
  - `RelationshipDto.accessAdmin` (`bool`, `false` si falta).
  - `RelationshipsSource.roles({String? purpose})`; constantes `RolePurpose.request = 'REQUEST'`, `RolePurpose.invite = 'INVITE'`.
  - `RelationshipsSource.changeMember(String personRif, {String? relationCode, bool? accessAdmin})`
    → `Future<Result<List<RelationshipDto>>>`; manda solo los campos no nulos; `noRetryFlag`.

- [ ] **Step 1: tests**: DTO lee el ejemplo `INVITE` de Bruno (`default` en el 06, `summary`), el de
  sin `purpose` (sin `default` ni `summary`), y `accessAdmin` presente/ausente. Fuente: `roles(purpose:
  'REQUEST')` pasa el query; `changeMember` manda `{"accessAdmin": true}` sin `relationCode`, y
  `{"relationCode": "07", "accessAdmin": false}`; un 409 sale como `Error` con su `code`.
- [ ] **Step 2:** `fvm flutter test test/core/relationships` → FAIL.
- [ ] **Step 3:** implementar; `make gen`.
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): read role purposes, access admin and change members`

### Task 2: cargos por `purpose` con su resumen (pedir e invitar)

**Files:**
- Create: `lib/features/company/domain/entities/role_option.dart`
- Modify: `lib/features/company/domain/company_link_repository.dart` (borrar `requestableRoleCodes`; `roles()` → `List<RoleOption>`; `request(role: RoleOption)`)
- Modify: `lib/features/company/domain/company_people_repository.dart` (`invitableRoles()` → `List<RoleOption>`; `invite(role: RoleOption)`)
- Modify: `lib/features/company/data/company_link_repository_impl.dart`, `api_company_people_repository.dart`, `demo_company_people_repository.dart` (y el demo de vincular)
- Modify: `lib/features/company/presentation/company_notifier.dart` (los providers de cargos)
- Modify: `lib/features/company/presentation/screens/link_company_screen.dart` (paso 3 con tarjetas)
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart` (Invitar: preselección y resumen en la hoja)
- Test: `test/features/company/data/company_link_repository_impl_test.dart`, `api_company_people_repository_test.dart`, `test/features/company/presentation/link_company_screen_test.dart`, `company_people_screens_test.dart`

**Interfaces:**
- Consumes: `RelationshipsSource.roles({String? purpose})`, `RelationshipRoleDto.preselected/summary` (Task 1).
- Produces: `@immutable class RoleOption { const RoleOption({required String code, required String label, String? summary, bool preselected = false}); }`
  con `label` = `companyRoleLabel([description])` (el nombre del diseño que ya usa vincular) y
  `static RoleOption preselectedOf(List<RoleOption> roles)` (el `preselected`, o el primero).

- [ ] **Step 1: tests**:
  - Vincular: `roles()` pide `purpose=REQUEST` y devuelve lo que manda backend (sin filtrar por código).
  - Invitar: `invitableRoles()` pide `purpose=INVITE`; el 06 llega `preselected`.
  - `preselectedOf` sin ninguno marcado da el primero.
  - Pantalla Vincular, paso 3: tarjeta del 06 elegida con su resumen; «Continuar» habilitado sin tocar nada; con dos cargos se puede elegir el otro.
  - Pantalla Invitar: arranca con el 06 elegido; la hoja de cargos muestra el `summary` de cada uno.
- [ ] **Step 2:** correr los cuatro archivos → FAIL.
- [ ] **Step 3:** implementar. El paso 3 de Vincular usa `ChoiceRadioCard` (título + `summary`); su
  subtítulo pasa a «La aprueba el representante legal, un socio, el administrador o quien administra
  los accesos. Podrás actuar con este rol cuando la aprueben.» (D1/D10 de la spec).
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): request and offer the roles backend allows, with summaries`

### Task 3: administrador de accesos y cambio de rol real

**Files:**
- Modify: `lib/features/company/domain/entities/company_access.dart` (`CompanyMember` +`accessAdmin`, +`canChangeCargo`; `administers` = 01 o marca; `isOnlyLegalRepresentative`)
- Modify: `lib/features/company/domain/company_people_repository.dart` (+`changeMember`)
- Modify: `lib/features/company/data/api_company_people_repository.dart`, `demo_company_people_repository.dart`
- Modify: `lib/features/company/presentation/company_notifier.dart` (`changeRole` local → `changeMember` por repositorio y recarga; borrar `_roles` y `_withLocal`)
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart` (hoja «Cambiar rol», textos del último 01, «Administrador de accesos» en la fila)
- Test: `api_company_people_repository_test.dart`, `company_people_screens_test.dart`, `demo_company_people_repository_test.dart`

**Interfaces:**
- Consumes: `RelationshipDto.accessAdmin`, `RelationshipsSource.changeMember` (Task 1); `RoleOption` y `companyInvitableRolesProvider` (Task 2).
- Produces:
  - `CompanyMember({..., bool accessAdmin = false, bool isLegalRepresentative = false, bool canChangeCargo = false})`;
    `administers` pasa a getter `isLegalRepresentative || accessAdmin`; `canChangeRole` se reemplaza por `canChangeCargo`.
  - `CompanyPeopleRepository.changeMember(CompanyMember member, {RoleOption? role, bool? accessAdmin})` → `Future<Result<void>>`.
  - `CompanyAccess.isOnlyLegalRepresentative(CompanyMember member)` (reemplaza a `isOnlyAdmin`).

- [ ] **Step 1: tests**:
  - Repositorio: `accessAdmin` en cualquiera de las relaciones marca al miembro; `canChangeCargo`
    es `true` con exactamente una relación aprobada por solicitud, aunque tenga otra del padrón, y
    `false` con dos de la app o ninguna; `changeMember` llama al `PATCH` con el RIF y solo lo pedido.
  - Pantalla (permisos completos): la hoja ofrece «Administra los accesos» y, con `canChangeCargo`,
    los cargos de `INVITE`; sin `canChangeCargo` solo la marca; dar la marca llama a
    `changeMember(accessAdmin: true)` y muestra el aviso de éxito; un 409 sale en rojo con el texto
    del servidor.
  - Uno mismo: no hay «Cambiar rol».
  - Quitar la marca al único que la tiene no muestra bloqueo; el único 01 sigue sin poder revocarse
    («la empresa quedaría sin representante legal»).
  - La fila del miembro con la marca dice «Administrador de accesos» además de sus cargos.
- [ ] **Step 2:** correr → FAIL.
- [ ] **Step 3:** implementar. Tras un `changeMember` exitoso, recargar los accesos y, si el cambio
  fue sobre la propia sesión (no debería poder), invalidar `companySessionProvider`.
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): grant access admin and change roles with the real API`

### Task 4: solicitudes e invitaciones de 01 anteriores al 26/11

**Files:**
- Modify: `lib/features/company/domain/entities/company_access.dart` (`AccessEntry` +`roleCode`)
- Modify: `lib/features/company/data/api_company_people_repository.dart` (`_entry` llena `roleCode`)
- Modify: `lib/features/company/presentation/screens/company_people_screens.dart` (hoja de la solicitud)
- Modify: el aceptar de la persona: `lib/features/profile/presentation/screens/linked_companies_screen.dart` y `lib/features/home/presentation/widgets/profile_switch_sheet.dart` si ofrecen Aceptar (leer `core/profile/company_invitations.dart` para ver de dónde sale el cargo)
- Test: `company_people_screens_test.dart`, el test de Mis empresas (`grep -rl LinkedCompaniesScreen test`)

- [ ] **Step 1: tests**: una solicitud de 01 pendiente ofrece solo Rechazar, con
  «El cargo de representante legal ya no se otorga desde la app: se registra en el SAREN.»; una
  invitación de 01 a la persona ofrece solo Rechazar con el mismo texto.
- [ ] **Step 2:** correr → FAIL.
- [ ] **Step 3:** implementar (código `01` en una constante compartida de `core/relationships`).
- [ ] **Step 4:** → PASS; `fvm flutter analyze` → 0 issues.
- [ ] **Step 5: commit** `feat(company): only reject legacy legal representative requests`

### Task 5: documentación y cierre

**Files:**
- Modify: `docs/features/company.md` («Permisos por cargo»: lo del MR 2 deja de estar pendiente;
  vincular, invitar, cambio de rol y la marca; tests)
- Modify: `docs/backend-pendientes.md` (7.2, 7.5 y 7.8 B-10 resueltos por backend en `3a58a78c`,
  integrados; falta desplegar en dev y la columna del DBA; «Lo que le toca a la app»)
- Modify: `docs/backend-api.md` solo si lista los endpoints de relaciones

- [ ] **Step 1:** actualizar los docs.
- [ ] **Step 2:** `make ci` → verde.
- [ ] **Step 3: commit** `docs(company): document access admin and role changes`
- [ ] **Step 4 (manual, cuando dev tenga el MR 2 y la columna):** pedir un vínculo (solo el 06),
  invitar (02 a 09), dar y quitar la marca, cambiar el cargo de una relación de la app y ver el 409
  de una del padrón.
