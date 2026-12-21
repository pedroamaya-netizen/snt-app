# Diseño — Persona jurídica, camino B: abrir el expediente de la empresa

- **Fecha:** 2026-10-16
- **Endpoint principal:** `POST /api/v1/inscripciones` ("03 abrir expediente (juridica)" de la
  colección `tax-payer/canal-asistido`), con `rifPrevio`.
- **Antecedente:** el mismo patrón de persona natural
  ([2026-10-15-new-natural-person-file-design.md](2026-10-15-new-natural-person-file-design.md)),
  ya en `dev` (`8d790ef`).
- **Restricción:** core-backend es solo lectura. Todo cambio vive en la app móvil.

## 1. Objetivo y alcance

En "Activar una empresa nueva con RIF asignado" (camino B), después de que la persona que activa
pasa la prueba de vida SAIME, la app abre el **expediente temporal de la empresa** en el padrón y
guarda su `id`.

**Todo el recorrido es de la persona** (decisión de Ezequiel, 2026-10-16): la cédula dice quién
entra, SAIME prueba que es ella, y el correo y el teléfono son suyos. La empresa solo aporta su RIF
y lo que devuelve SAREN. Por eso el expediente que se abre es **solo el de la empresa**, y lleva el
correo verificado de la persona.

**Entra:**
- Datos estructurados de la empresa (`CompanyRegistryRecord`), hoy desde la demo de SAREN.
- Corrección del dígito verificador de la empresa demo del onboarding: `J-00000002-6`.
- Búsqueda previa por RIF y apertura con `rifPrevio`.
- La pantalla "Abriendo tu expediente" generalizada para persona y empresa.

**No entra:**
- SAREN real: exige meter en la app el secreto HMAC de `saren-integration`.
- Un formulario de respaldo para la empresa: con SAREN en demo los datos siempre están completos y
  nunca se alcanzaría. Se hace cuando SAREN sea real.
- Vincular a la persona con el expediente (relaciones) o abrirle uno propio.
- Escribir teléfono, domicilio o documentos en el expediente, y el cierre.
- El RIF `J-00000002-2` de las demás demos de la app (Inicio, cartera, facturación, login falso):
  representan a la empresa ya activa, no al padrón.

## 2. Decisiones tomadas

| Tema | Decisión |
|---|---|
| ¿La empresa ya está en el padrón? | No: tiene RIF de SAREN pero no está inscrita. Se abre con `rifPrevio` |
| Fuente de los datos | La demo de SAREN, ahora estructurada |
| Momento | Después de la prueba de vida de la persona, antes del teléfono |
| Correo del expediente | El correo verificado de la persona |
| Lo que SAREN no trae | Valores por defecto, documentados y a confirmar con backend |
| Formulario de respaldo | No por ahora |

## 3. Contratos (verificados contra dev el 2026-10-16)

**Búsqueda:** `GET /api/v1/inscripciones/busqueda?rifPrevio=J000000026` → `200
{"puedeInscribir":true,"yaInscrito":false,"yaPreinscrito":false}`. Con el dígito de la demo
anterior (`J000000022`) → `400 "El dígito verificador del RIF no es correcto."`.

**Apertura:** `POST /api/v1/inscripciones`:

```json
{
  "rifPrevio": "J000000026",
  "tipo": "LEGAL_ENTITY", "personalidad": "3",
  "tipoSociedad": "01", "claseEmpresa": "1",
  "documentoIdentidad": "J000000026",
  "razonSocial": "INVERSIONES ORINOCO DIGITAL, C.A.",
  "nombreComercial": "ORINOCO DIGITAL", "siglas": "IOD",
  "correo": "<correo verificado de la persona>",
  "fechaNacimientoOConstitucion": "2024-03-10",
  "domiciliado": true, "tieneLocalPrincipal": false,
  "documentoLegal": {
    "commercialName": "ORINOCO DIGITAL", "registryOfficeCode": "8",
    "documentNumber": "45", "volume": "6-A", "folio": "123", "protocol": "PRIMERO",
    "documentTypeCode": "01", "registrationDate": "2024-03-15",
    "incorporationDate": "2024-03-10", "activityStartDate": "2024-05-01"
  },
  "clasificacion": { "...": "los mismos valores fijos que persona natural" }
}
```

- `201 {id, ruta}`. Con `rifPrevio` el backend valida el dígito y rechaza un RIF que ya sea de un
  inscrito.
- **RN-ENT-05:** `documentNumber` y `volume` son obligatorios para una jurídica domiciliada.
- **Valores por defecto** (catálogos de dev): `tipoSociedad` `01` (Compañía o Sociedad Anónima),
  `claseEmpresa` `1` (Privada), `documentTypeCode` `01` (Registro Mercantil). La oficina de la demo
  es `8` (Registro Mercantil Primero Distrito Capital). El `idoficina` de SAREN **no** es ese
  código: `314` en el catálogo es un registro inmobiliario de Táchira.
- El `CHECK` de 1980 es la misma columna: una empresa constituida antes del 01/01/1980 no se abre
  por esta vía.
- **Riesgo esperado:** el correo de la persona suele ser ya el de su propio RIF, y el padrón lo
  rechazaría ("ya asociado"). La pantalla ofrece "Cambiar correo".

## 4. Flujo

```
RIF → panel → cédula → correo + OTP → prueba de vida (la de empresa)
  → ★ "Abriendo el expediente de la empresa" → teléfono → resumen → ¡Empresa activada! → …
```

Solo el camino B. El camino A ("La empresa ya tiene usuario") sigue yendo al teléfono.

## 5. Pantalla

`FileOpeningScreen` se generaliza: recibe **qué hacer** (abrir con una función, o un bloqueo) y
**de quién es** (persona o empresa), que solo cambia los textos.

| Desenlace (empresa) | UI |
|---|---|
| abierto / retomado | `go` al teléfono |
| ya inscrita | "Esta empresa ya está inscrita en el RIF" + "La empresa ya tiene usuario" (camino A) |
| correo ocupado | "Cambiar correo" → correo con `returnTo=company-file` → vuelve y reintenta |
| fallo | mensaje + "Reintentar" |
| constituida antes de 1980 / faltan datos de SAREN | bloqueo + "Volver al inicio" |

"Volver al inicio" limpia los dos flujos (persona y empresa) y va a la bienvenida.

## 6. Capas

- **domain:** `CompanyRegistryRecord` (lo que informa SAREN: todo opcional), `NewCompanyApplicant`
  (lo que viaja) y `NewCompanyFileReadiness.evaluate(record, email)` → `ready(applicant)`,
  `foundedBeforeMinimum` o `missingData`. Indispensables: razón social, RIF, fecha de
  constitución, número y tomo. La fecha se mira **antes** que los faltantes.
- **data:** `OpenLegalEntityRequestDto` + `LegalDocumentDto` (omiten lo vacío), su mapper,
  `InscriptionApi.openLegalEntityPreregistration` (sin reintento) y
  `PreregistrationRepository.openLegalEntityFile` → `FileOpening`, con búsqueda por `rifPrevio`
  antes. `CompanyDemoSource.sarenRecord`.
- **estado:** `CompanyOnboardingData.registryRecord` y `.preregistrationId`;
  `CompanyOnboarding.loadCompanyFromSaren(profile, record)` y `openCompanyFile(applicant)`, que no
  reabre si ya hay id; `reset` los limpia.
- **router:** `CompanyRoutes.companyFile` (`…/juridica/rif/expediente`); la prueba de vida
  aprobada del camino B va ahí; `returnTo=company-file` en el correo.

## 7. Para backend (en `docs/backend-api.md`)

- El `idoficina` de SAREN no coincide con `oficinas-registro`.
- Confirmar `tipoSociedad` `01` y `claseEmpresa` `1` por defecto.
- Ya anotado: `registryOfficeCode: "0001"` de la `clasificacion` no existe en el catálogo.

## 8. Tests

Readiness (indispensables, fecha antes que faltantes, frontera de 1980); el cuerpo exacto del 03;
búsqueda por RIF y sus desenlaces; notifier (guarda id, no reabre, reset); pantalla generalizada
con los textos de empresa; router (B abre y sigue al teléfono, A sin cambios, regreso desde el
correo, salida al inicio); que la demo del onboarding tenga un dígito verificador válido.
