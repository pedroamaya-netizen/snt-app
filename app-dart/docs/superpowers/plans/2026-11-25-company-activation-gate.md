# Company Activation Gate Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans, task by task.

**Goal:** que nadie entre a una empresa sin activar y que el dueño pueda activarla desde su sesión.

**Architecture:** el A desde la sesión acepta la relación del claim `empresas` si la empresa no está
activada. Después, `ProfileSwitchNotifier.select` consulta la activación antes de `switchTo`.

**Tech Stack:** Flutter, Riverpod 3 con codegen, freezed, go_router, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-25-company-activation-gate-design.md`

## Global Constraints

- `core` no importa features; textos con acentos y en tú; `make gen` tras tocar un notifier.
- `join-person` y `activate-company` no se deshacen: no correrlos contra dev sin autorización.
- Parar al cierre de cada fase.

## Review Focus

- La clave de otra empresa: no vincula ni pisa la empresa elegida.
- Alguien activó la empresa mientras tanto: no vincula sin aprobación.
- `company-activation` caída: no se toma como «sin activar».
- RIF con guiones o minúsculas: se compara sin formato.
- Desde la bienvenida (sin sesión personal): la excepción no aplica.

### Task 1 (fase 1): el A para el dueño

**Files:** `company.dart` (entity), `company_onboarding_notifier.dart`, `company_routes.dart` y sus
tests.

**Produces:** `startFromPersonalSession(situation, {String? expectedRif})`,
`CompanyOnboardingData.expectedRif`, `.linkedByRegistry`,
`CompanyOnboarding.otherCompanyMessage` y `.activatedMeanwhileMessage`.

- [x] Tests: otra empresa se rechaza; relación del claim + sin activar = `linked`; activada, sin
  relación en el claim o fuera de la sesión personal = como antes; consulta caída = error; activada
  antes de vincular = no vincula; 404 de una empresa del claim abre el A.
- [x] Verlos fallar, implementar, `make gen`, `make ci`.

### Task 2 (fase 2): el bloqueo

**Produces:** `CompanyActivationGate` en `core/profile` (abstracción; la implementa onboarding y se
inyecta en `bootstrap.dart`), estado `ProfileSwitchNeedsActivation(rif)` y su pantalla.

- [x] Tests: activada cambia; sin activar y 404 no llaman a `switchTo`; fallo = `ProfileSwitchFailed`
  con reintento; las tres acciones de la pantalla; activada se consulta una vez por sesión.

### Task 3 (fase 3): casos borde

- [x] Tests: de empresa a empresa hace `back` antes de activar; sesión restaurada en una empresa sin
  activar no muestra el Inicio; terminar la activación entra a la empresa.
