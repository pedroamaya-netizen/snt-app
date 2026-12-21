# Persona jurídica, camino B: abrir el expediente de la empresa — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (elegido por
> Ezequiel: ejecución nativa). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** En el camino B, tras la prueba de vida de la persona, abrir o retomar el expediente
temporal de la empresa (con `rifPrevio`) y guardar su `id`.

**Architecture:** Igual que persona natural: `CompanyRegistryRecord` (demo de SAREN) →
`NewCompanyFileReadiness` (domain) → `ApiPreregistrationRepository.openLegalEntityFile` (búsqueda
por RIF + `POST /inscripciones`) → `CompanyOnboarding.preregistrationId`. La pantalla
`FileOpeningScreen` se generaliza para persona y empresa.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3, freezed 3.2.5, retrofit + dio, go_router, mocktail.

**Spec:** [docs/superpowers/specs/2026-10-16-company-file-design.md](../specs/2026-10-16-company-file-design.md)

## Global Constraints

Las mismas del plan de persona natural, más estas lecciones de su ejecución:
- core-backend solo lectura; hallazgos a `docs/backend-api.md`.
- `fvm` siempre; `make gen` tras tocar freezed/riverpod/retrofit.
- Ningún comentario empieza con "todo"/"Todo" (`flutter_style_todos`): revisar con
  `grep -niE "^ *(///|//) *todo\b"` antes de commitear.
- Commit solo si `fvm flutter analyze` dice `No issues found` (el repo no tiene hooks instalados).
- Imports nuevos: `fvm dart fix --apply --code=directives_ordering <archivo>`.
- Pantallas con spinner: nada de `pumpAndSettle` mientras carga.
- Nada en los tests escribe en el padrón de dev.
- Commits en inglés con `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
- Se para al cierre de cada fase con la salida real.

> **Nota sobre el formato:** a diferencia del plan de persona natural, las tareas listan
> interfaces, casos de test y los cuerpos exactos, pero no repiten el código completo: el patrón
> ya está en `dev` y se copia de ahí (`preregistration_*`, `new_file_readiness.dart`,
> `file_opening_screen.dart`).

## Review Focus

1. **El correo de la persona ya es de su RIF** → la apertura responde "correo ya asociado"; la
   pantalla ofrece cambiarlo y, al volver, reintenta sin repetir SAIME.
2. **Volver de cambiar el correo con el expediente ya abierto** → no se abre otro.
3. **Un RIF con dígito verificador inválido** (si la demo se rompe o SAREN real trae otro) → el
   400 de la búsqueda se muestra como error con su mensaje, no como "ya inscrita".
4. **El camino A** ("La empresa ya tiene usuario") no cambia: tras SAIME va al teléfono.
5. **"Volver al inicio"** limpia los dos flujos: volver a entrar no hereda empresa ni persona.

---

## Fase 1 — Domain y datos

### Task 1: `CompanyRegistryRecord`, `NewCompanyApplicant`, `NewCompanyFileReadiness`

**Files:** Create `lib/features/onboarding/domain/entities/company_registry_record.dart`,
`new_company_applicant.dart`, `new_company_file_readiness.dart`; Test
`test/features/onboarding/domain/new_company_file_readiness_test.dart`.

**Produces:**
- `CompanyRegistryRecord({String? legalName, String? tradeName, String? acronym, String? rif, String? registryOfficeCode, String? documentNumber, String? volume, String? folio, String? protocol, DateTime? registrationDate, DateTime? incorporationDate, DateTime? activityStartDate})` (freezed).
- `NewCompanyApplicant({required String rif, required String legalName, required String tradeName, String? acronym, required String email, required DateTime incorporationDate, required String documentNumber, required String volume, String? registryOfficeCode, String? folio, String? protocol, DateTime? registrationDate, DateTime? activityStartDate})` (freezed). `rif` normalizado `J000000026`.
- `NewCompanyFileReadiness` (freezed sealed): `.ready(NewCompanyApplicant)` = `CompanyFileReady`, `.foundedBeforeMinimum()` = `CompanyFoundedBeforeMinimum`, `.missingData()` = `MissingCompanyData`; `factory NewCompanyFileReadiness.evaluate({CompanyRegistryRecord? record, required String email})`. Usa `NewTaxpayerApplicant.acceptsBirthDate`.

**Tests (RED primero):** completo → `ready` con el solicitante exacto (RIF sin guiones, correo sin
espacios); sin nombre comercial → usa la razón social; `record` null o sin razón social, RIF,
fecha de constitución, número o tomo → `missingData`; constituida el 31/12/1979 →
`foundedBeforeMinimum` aunque falte el tomo (la fecha va antes); 01/01/1980 → `ready`.

### Task 2: Cuerpo del 03, búsqueda por RIF y apertura

**Files:** Create `lib/features/onboarding/data/dtos/legal_entity_dtos.dart` y
`lib/features/onboarding/data/legal_entity_mapper.dart`; Modify `inscription_api.dart`,
`preregistration_repository.dart`, `preregistration_repository_impl.dart` (+ demo); Test
`test/features/onboarding/data/legal_entity_repository_test.dart`.

**Produces:** `OpenLegalEntityRequestDto` + `LegalDocumentDto` (escritos a mano, omiten nulos);
`NewCompanyApplicant.toOpenRequest()`; `InscriptionApi.openLegalEntityPreregistration(@Body()
OpenLegalEntityRequestDto)` (`POST /api/v1/inscripciones`, `noRetryFlag`);
`PreregistrationRepository.openLegalEntityFile(NewCompanyApplicant) → Future<Result<FileOpening>>`.

**Cuerpo exacto esperado** (el test lo compara con `toJson()`):

```json
{"rifPrevio":"J000000026","tipo":"LEGAL_ENTITY","personalidad":"3","tipoSociedad":"01",
 "claseEmpresa":"1","documentoIdentidad":"J000000026",
 "razonSocial":"INVERSIONES ORINOCO DIGITAL, C.A.","nombreComercial":"ORINOCO DIGITAL",
 "siglas":"IOD","correo":"pedro@example.com","fechaNacimientoOConstitucion":"2024-03-10",
 "domiciliado":true,"tieneLocalPrincipal":false,
 "documentoLegal":{"commercialName":"ORINOCO DIGITAL","registryOfficeCode":"8",
   "documentNumber":"45","volume":"6-A","folio":"123","protocol":"PRIMERO",
   "documentTypeCode":"01","registrationDate":"2024-03-15","incorporationDate":"2024-03-10",
   "activityStartDate":"2024-05-01"},
 "clasificacion":{"nationalityCode":"VE","taxpayerTypeCode":"00","taxpayerClassCode":"00",
   "informationOrigin":"01","withholdingAgent":"N","specialTaxpayer":"N",
   "fiscalYearEndMonth":12,"registryOfficeCode":"0001"}}
```

Sin siglas, folio, protocolo o fechas opcionales, esas claves **no** viajan.

**Tests:** el cuerpo exacto; uno mínimo sin opcionales; la búsqueda va por
`searchByPreviousRif('J000000026')`; `yaInscrito` → `alreadyRegistered` sin abrir; `yaPreinscrito`
→ `resumed`; `puedeInscribir` → `opened`; búsqueda que no decide → `UnknownFailure`; correo ocupado
→ `emailTaken`; el 400 de dígito verificador → `ValidationFailure` con su mensaje; la demo abre sin
red.

### Task 3: Demo de SAREN estructurada

**Files:** Modify `lib/features/onboarding/data/company_demo_source.dart`; Test
`test/features/onboarding/data/company_demo_source_test.dart`.

**Produces:** `knownRifCheckDigit = '6'`, `sarenCompany.rif = 'J-00000002-6'` y
`CompanyDemoSource.sarenRecord` (`CompanyRegistryRecord` con los valores del cuerpo de arriba).

**Tests:** el dígito verificador de la demo es el que calcula el algoritmo del padrón (pesos
4,3,2,7,6,5,4,3,2; letra J = 3); `NewCompanyFileReadiness.evaluate(record: sarenRecord, …)` es
`ready`; el RIF de `sarenCompany` y el de `sarenRecord` coinciden.

Cierre de fase 1: `analyze` + `test/features/onboarding` + `test/core/router` y parar.

## Fase 2 — Estado, pantalla y router

### Task 4: Estado de la empresa

**Files:** Modify `domain/entities/company.dart` (`CompanyOnboardingData`) y
`presentation/company_onboarding_notifier.dart`; los dos llamados a `loadCompanyFromSaren`
(`company_routes.dart` y tests); Test `test/features/onboarding/presentation/company_onboarding_notifier_test.dart`.

**Produces:** `CompanyOnboardingData.registryRecord` y `.preregistrationId`;
`loadCompanyFromSaren(CompanyProfile company, {CompanyRegistryRecord? record})`;
`Future<Result<FileOpening>> openCompanyFile(NewCompanyApplicant)` que no reabre con id ya guardado.

**Tests:** guarda el id con abierto/retomado y no con los otros; no reabre; `reset` limpia.

### Task 5: `FileOpeningScreen` para persona y empresa

**Files:** Modify `presentation/screens/file_opening_screen.dart`, `widgets/new_file_messages.dart`
y su uso en `onboarding_routes.dart`; Tests `file_opening_screen_test.dart` y accesibilidad.

**Produces:** `FileOpeningScreen({required FileOpeningRequest request, required FileOpeningSubject subject, …})`.
`FileOpeningRequest` (sellada, en presentation): `OpenFile(Future<Result<FileOpening>> Function() open)`
y `BlockedFile(FileOpeningBlock block)`; `FileOpeningBlock` enum: `foreigner`, `bornBeforeMinimum`,
`missingSaimeData`, `companyFoundedBeforeMinimum`, `missingCompanyData`. `FileOpeningSubject`:
`person` / `company` (título de carga y texto/botón de "ya inscrito"). Re-programa la apertura
solo al pasar de `BlockedFile` a `OpenFile`.

**Tests:** los existentes adaptados; con `company`: "Abriendo el expediente de la empresa", "ya
inscrita" con su botón; los dos bloqueos de empresa no reintentan y tienen salida.

### Task 6: Router del camino B

**Files:** Modify `lib/core/router/company_routes.dart` y `onboarding_routes.dart`; Test
`test/core/router/company_routes_test.dart`.

**Produces:** `CompanyRoutes.companyFile` (`'$_flow/expediente'`); `returnTo=company-file`.

**Tests:** B: SAIME aprobado → expediente → abre → teléfono, con `preregistrationId` guardado; A:
SAIME aprobado → teléfono, sin pasar por el expediente; "Correo verificado" con
`returnTo=company-file` → vuelve al expediente; "Volver al inicio" desde un bloqueo → bienvenida y
los dos flujos vacíos; "ya inscrita" → login de empresa.

Cierre de fase 2: `analyze` + suite sin `live` y parar (proponer la prueba en el iPhone).

## Fase 3 — Documentación, verificación y revisión

### Task 7: Docs, verificación y revisión final

- `docs/features/onboarding.md`: endpoints del camino B, sección «Persona jurídica, camino B: el
  expediente de la empresa», rutas, estados, fuera de alcance y tests.
- `docs/backend-api.md`: `idoficina` de SAREN ≠ `oficinas-registro`; `tipoSociedad`/`claseEmpresa`
  por defecto a confirmar.
- `README.md`: fila de Onboarding.
- Verificación por partes (formato, `analyze`, `flutter test --exclude-tags live`, `build-apk-dev`),
  revisión final de la rama con un revisor nuevo, arreglos con TDD y paso a `dev` con fast-forward.
