# Rediseño v3, fase 8 (Empresa): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que Usuarios autorizados, Estructura, Expediente, Establecimientos, Firmas, Actividad y Vincular empresa sigan el prototipo v3.

**Architecture:** `CompanyScaffold` pasa a `InternalScaffold`, y cada pantalla se rehace sobre él. Los accesos viven en un `companyAccessProvider` en memoria, con los casos del anexo C. Declaraciones y pagos siguen con los datos reales de la fase 6B.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`: fase 8, fila empresa, anexo B (inconsistencia 4) y anexo C (invitar, vincular y roles).

**Referencia visual:** `../SeniatApp-03-11/src/app/v3/grupos/empresa.tsx` (367-670, 906-1068), `grupos/perfil-datos.tsx` (989-1031).

**Forma de ejecución:** sin parar entre fases, por pedido de Ezequiel (2026-11-04).

## Decisiones

| # | Tema | Decisión |
|---|---|---|
| 1 | Declaraciones y pagos | Siguen los reales. No se portan borrador, nueva declaración, autorizar pago ni su detalle. Se borra `CompanyPaymentsScreen`, sin llegada |
| 2 | Firmas | Simulado. El representante firma y queda «Firmado»; no se presenta nada. «Solicitar corrección» abre la pantalla pendiente hasta la fase 10 |
| 3 | Gestión de accesos | Solo el administrador gestiona; los demás ven una vista de solo lectura con su propio acceso (anexo B, 4) |
| 4 | Invitar y vincular | Las cédulas y RIF del anexo C. Vincular reutiliza `pendingCompanyRequestProvider` y `companyInvitationsProvider` |
| 5 | Cambiar rol | Confirma con hoja, sin biometría |
| 6 | Huérfanas | `operador-suspender`, `trazabilidad-empresa`, `invitacion-recibida`, `empresa-accion-restringida` y `empresa-solicitar-acceso` no se portan (anexo B) |

## Global Constraints

- Trato de usted, títulos de 6 palabras como máximo, sin partir RIF, cédulas ni montos.
- Toda pantalla dice empresa, persona y rol (`CompanyScaffold`).
- `features/*` no se importan entre sí; las pantallas reciben callbacks y el router compone.
- El estado de la demo vive en memoria y se limpia al cerrar sesión. No correr `pub upgrade`. Usar `fvm`.
- Cada pantalla se monta en los tests a 320 px con tipografía al 160 %.

## Review Focus

1. Único administrador: no se puede revocar ni quitarle el rol.
2. Un rol sin permiso no gestiona accesos ni firma, aunque llegue por enlace directo.
3. Cambiar de cédula tras verificar exige verificar otra vez antes de enviar.
4. Vincular una empresa ya propia, con invitación o con solicitud pendiente no crea duplicados.
5. Cerrar sesión limpia accesos, firmas y solicitudes.

---

### Task 1: Base y organización
**Files:** `company_scaffold.dart`, `company_organisation_screens.dart`, `company_status_screen.dart`, `company_tasks_screen.dart`, sus tests.
**Produces:** `CompanyScaffold(childrenBuilder:)`.
- [ ] Tests de Estructura con relación, Expediente con hoja de documento, Establecimientos. Verlos fallar, implementar, pasar. Commit.

### Task 2: Firmas y actividad
**Files:** `company_work_screens.dart`, `company_workspace.dart`, `company_demo_workspace.dart`, `company_workspace_routes.dart`, `app_router.dart`.
**Produces:** `CompanyActivityScreen`, `CompanyActivity`; `companySignaturesProvider`.
- [ ] Tests de firmar por rol y de la actividad. Verlos fallar, implementar, pasar. Commit.

### Task 3: Usuarios autorizados
**Files:** `company_access.dart`, `company_access_notifier.dart`, `company_people_screens.dart`, rutas.
**Produces:** `companyAccessProvider`, `AuthorizedUsersScreen`, `InviteUserScreen`, `MemberDetailScreen`.
- [ ] Tests del anexo C, aprobar, rechazar, cancelar, cambiar rol, revocar, único administrador, solo lectura, restablecer. Verlos fallar, implementar, pasar. Commit.

### Task 4: Vincular empresa
**Files:** `link_company_screen.dart`, rutas.
**Produces:** `LinkCompanyScreen`.
- [ ] Tests de los cuatro casos del anexo C y del paso a paso. Verlos fallar, implementar, pasar. Commit.

### Task 5: Cierre de la fase 8
- [ ] Docs de `company`, listado de backend y spec. `make ci` en verde. Commit.
