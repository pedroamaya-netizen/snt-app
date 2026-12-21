# Diseño — "Soy nuevo": abrir el expediente de persona natural

- **Fecha:** 2026-10-15
- **Endpoint principal:** `POST /api/v1/inscripciones` ("04 abrir expediente (natural)" de la
  colección `tax-payer/canal-asistido`).
- **Restricción:** core-backend es solo lectura. Todo cambio vive en la app móvil; lo que se
  encontró del lado del servidor se documenta en `docs/backend-api.md` para el equipo de backend.

## 1. Objetivo y alcance

El camino **"Soy nuevo, no tengo cuenta SENIAT"** de persona natural deja de ser demo a partir de la
prueba de vida: con la identidad validada por SAIME y el correo del paso 2, la app abre el
**expediente temporal** en el padrón. Su `id` es la llave de todos los pasos que vienen después
(teléfono, domicilio, documentos, cierre), que cuelgan de `/api/v1/inscripciones/{id}/…`.

**Entra:**
- Leer `biographicData` de la respuesta de SAIME, si llega.
- Pantalla nueva **"Confirma tus datos"**, entre "Identidad validada" y el teléfono.
- Búsqueda previa (`POST /busqueda`) y apertura (`POST /inscripciones`), con su desenlace en
  pantalla.
- Guardar el `id` del expediente en el estado del flujo.

**No entra:**
- Teléfono, domicilio y documentos escritos sobre el expediente: son las fases siguientes.
- El **cierre** (`/cierre` exige JWT y este camino no tiene sesión): pregunta abierta para después.
- Corregir los datos básicos de un expediente **retomado** (`24 corregir datos básicos`).
- Cédula `E-` y pasaporte: solo `V-` en esta fase.
- Persistir el `id` entre reinicios de la app: la búsqueda previa ya cubre el reingreso.
- Paquetes nuevos y cualquier cambio en core-backend.

## 2. Decisiones tomadas

| Tema | Decisión |
|---|---|
| Datos que SAIME no trae (hoy, ninguno llega) | Pantalla "Confirma tus datos": precarga lo de SAIME y pide lo que falte |
| Lo que SAIME sí trae | Se muestra **bloqueado**, marcado "Validado por SAIME"; solo se edita lo faltante |
| Profesión (`professionCode`) | Se omite (`null`). El backend lo acepta |
| Extranjeros (`E-`) | Fuera de alcance: aviso bloqueante en "Confirma tus datos" |
| Expediente ya existente | **Se retoma** el `expedienteId` que devuelve la búsqueda |
| Bloque `clasificacion` | Constantes del ejemplo, en un solo lugar de `data/`, a confirmar con backend |
| Momento de la apertura | Al confirmar "Confirma tus datos", antes del teléfono |

## 3. Contratos (verificados contra el código de `origin/develop` y contra dev)

### 3.1 SAIME — `GET /api/saime/verifications/{code}`

La forma que documenta el proveedor para una transacción cerrada y verificada:

```json
{
  "code": "…", "identificationCode": "CI", "identificationSerial": "V-12345678",
  "attempts": 1, "status": "Closed", "result": "Verified",
  "biographicData": {
    "firstName": "Pedro", "secondName": "Jose",
    "firstSurname": "Castillo", "secondSurname": "Rojas",
    "gender": "Male", "identificationType": "Venezolano cedulado",
    "birthDate": "1980-02-30", "civilState": "Married",
    "objection": "Cédula sin problemas",
    "identificationClasification": "Ciudadano Venezolano"
  },
  "biographicDataResult": "Success"
}
```

⚠️ **Riesgo conocido:** `SaimeTransaction` / `SaimeTransactionWireDto` de `external-bridge-service`
no tienen el campo `biographicData` en ninguna rama remota (revisado el 2026-10-15), así que hoy el
bloque se descarta antes de llegar a la app, en cualquier ambiente. El diseño no depende de él: si
llega se precarga; si no, se pide.

`"1980-02-30"` no es una fecha válida. La app parsea **estricto** (`yyyy-MM-dd` y que la fecha
exista); una fecha inválida cuenta como ausente.

### 3.2 Búsqueda — `POST /api/v1/inscripciones/busqueda` (anónima, no escribe)

```json
{ "type": "NATURAL_PERSON", "personhoodCode": "1", "nationalId": "V12345678",
  "firstName": "…", "lastName": "…", "email": "…",
  "birthOrIncorporationDate": "1990-05-14", "domiciled": true }
```

Responde 200 con la misma forma que el `GET /busqueda` que la app ya mapea
(`PreregistrationSearchDto`): `puedeInscribir`, `yaInscrito`, `contribuyenteId`, `yaPreinscrito`,
`expedienteId`, `expedienteUrl`. Verificado en dev el 2026-10-15.

**Hace falta porque el 04 no detecta duplicados.** La documentación del 04 promete un 409 con el
id del expediente existente, pero `PreregistrationOpener` no lo comprueba: abrir dos veces crea dos
expedientes temporales.

Dos 400 posibles, los dos con `ErrorResponse.message`:
- El correo ya es de otro contribuyente (`registration.closure.email_duplicated`).
- **Sin `email`, responde ese mismo mensaje** aunque no se mandó correo. La app siempre manda correo.

### 3.3 Apertura — `POST /api/v1/inscripciones` (anónima)

```json
{
  "tipo": "NATURAL_PERSON", "personalidad": "1",
  "documentoIdentidad": "V12345678",
  "nombre": "PEDRO JOSE", "apellido": "CASTILLO ROJAS",
  "correo": "pedro@example.com",
  "fechaNacimientoOConstitucion": "1985-02-20",
  "domiciliado": true, "tieneLocalPrincipal": false,
  "personaNatural": { "sex": "M", "maritalStatusCode": "2" },
  "clasificacion": {
    "nationalityCode": "VE", "taxpayerTypeCode": "00", "taxpayerClassCode": "00",
    "informationOrigin": "01", "withholdingAgent": "N", "specialTaxpayer": "N",
    "fiscalYearEndMonth": 12, "registryOfficeCode": "0001"
  }
}
```

- **201** con `Location` y cuerpo `{ "id": 86252718, "ruta": "/api/v1/inscripciones/86252718" }`
  (`CreatedResourceResponse`). La app lee `id` del cuerpo.
- **400** si falla RN-ENT-02 (cédula sin letra, sin fecha) o si el correo es de otro.
- `domiciliado` es obligatorio (sin él, 400). `clasificacion` se lee sin chequear `null` en
  `TemporaryTaxpayerBinding`: **siempre se envía**.
- La tabla rechaza fechas de nacimiento **anteriores al 01/01/1980**, y el rechazo no llega como
  mensaje legible. La app lo valida antes de enviar.

## 4. Flujo

```
cédula (1) → correo + OTP (2) → prueba de vida (3) → "Identidad validada"
  → ★ "Confirma tus datos" (sigue en el paso 3)
  → búsqueda → apertura → teléfono (4) → … sin cambios
```

Solo el camino `new`. En `existing` y en el que viene de empresa, "Identidad validada" sigue yendo
al teléfono.

## 5. Pantalla "Confirma tus datos" (`PersonalDataScreen`)

Ruta: `…/:situation/personal-data`, solo alcanzable con `new`. Encabezado del paso 3. No navega
sola: recibe callbacks del router.

**Contenido:**
- Resumen no editable: cédula y correo.
- Nombres y apellidos (dos campos de texto).
- Fecha de nacimiento: campo de texto `DD/MM/AAAA` con parseo estricto. Un selector de calendario
  obliga a recorrer décadas para una fecha de nacimiento; escribirla es más rápido y testeable.
- Sexo: Masculino / Femenino, con el mismo `CatalogSelectField` que el estado civil (dos opciones
  fijas), así los campos bloqueados se ven igual.
- Estado civil: selector sobre `GET /api/v1/catalogos/estados-civiles` (en dev: `1` soltero,
  `2` casado, `3` viudo, `4` divorciado, `5` concubinato, `0` sin información, `9` no aplica). Se
  ofrecen `1` a `5`: "sin información" y "no aplica" existen para que el padrón guarde un vacío, no
  para que alguien los elija sobre sí mismo.

**Precarga desde SAIME:**

| SAIME | Campo | Regla |
|---|---|---|
| `firstName` + `secondName` | Nombres | unidos por espacio, sin vacíos, en mayúsculas |
| `firstSurname` + `secondSurname` | Apellidos | ídem |
| `birthDate` | Fecha | parseo estricto |
| `gender` | Sexo | `Male`→`M`, `Female`→`F` |
| `civilState` | Estado civil | `Single`→`1`, `Married`→`2`, `Widowed`→`3`, `Divorced`→`4` |

La comparación de `gender` y `civilState` ignora mayúsculas y separadores (como `FaceVerification`).
Cualquier otro valor cuenta como ausente. Un campo precargado se muestra **bloqueado** con la marca
"Validado por SAIME"; uno ausente, editable y obligatorio.

**Avisos bloqueantes** (reemplazan al botón principal):
- Cédula `E-`: la inscripción de extranjeros todavía no está disponible en la app.
- Fecha anterior al 01/01/1980: la inscripción en la app es para nacidos desde 1980; acudir a una
  oficina SENIAT. Si la fecha vino de SAIME, el aviso sale al entrar; si la escribe el usuario, al
  validarla.
- Fecha futura: error de campo.

El texto final de los avisos lo confirma Ezequiel en la revisión de la pantalla.

**"Confirmar y continuar"** llama a `Onboarding.openPreregistration()`. El botón queda
deshabilitado y con carga mientras envía: un doble toque no abre dos expedientes.

| Desenlace | UI |
|---|---|
| `opened(id)` | `go` al teléfono |
| `resumed(id)` | `go` al teléfono (silencioso: para la persona es lo mismo) |
| `alreadyRegistered` | Mensaje "Esta cédula ya está inscrita en el RIF" + botón al camino "Ya tengo usuario" (como la cédula ocupada de `IdNumberScreen`) |
| `emailTaken` | Mensaje propio, con acentos + botón **"Cambiar correo"** |
| `ValidationFailure` (otro 400) | Mensaje del backend |
| Otro `Failure` | Mensaje + "Reintentar" |

Se usa `go` y no `push` hacia el teléfono: volver atrás a "Confirma tus datos" con el expediente ya
abierto invitaría a abrir otro.

**Cómo se reconoce el correo ocupado:** el backend no da un código, solo el texto
(`El correo electronico ya esta asociado a otro contribuyente.`, sin acentos). El repositorio
convierte un 400 cuyo mensaje menciona "correo" en el desenlace `emailTaken`, igual que
`IdentityVerificationRepositoryImpl` distingue los 400 de SAIME por su texto. Cualquier otro 400
sale como `ValidationFailure` con el mensaje del backend, sin ofrecer cambiar el correo.

**"Cambiar correo"** lleva a `…/email?returnTo=personal-data`. `returnTo` hoy solo conoce `review`:
se generaliza a un valor más, y "Correo verificado" con `returnTo=personal-data` vuelve a
"Confirma tus datos" sin repetir la prueba de vida. Cambiar el correo des-verifica como hoy, y los
datos confirmados se conservan.

## 6. Capas

### 6.1 Domain (`features/onboarding/domain/`)

- `entities/saime_identity.dart` — `SaimeIdentity` (freezed, sin colecciones): `givenNames`,
  `surnames`, `birthDate` (`DateTime?`), `sex` (`Sex?`), `maritalStatusCode` (`String?`). Todos
  opcionales: es lo que SAIME logró informar.
- `entities/new_taxpayer_applicant.dart` — `NewTaxpayerApplicant` (freezed): `nationalId`
  (`V12345678`), `givenNames`, `surnames`, `birthDate`, `sex`, `maritalStatusCode`, `email`. Todos
  obligatorios: es lo confirmado. `Sex` es un enum `male`/`female`.
- `entities/file_opening.dart` — unión sellada de freezed `FileOpening`: `opened(id)`,
  `resumed(id)`, `alreadyRegistered()` y `emailTaken()`.
- `preregistration_repository.dart` — `abstract interface class PreregistrationRepository` con
  `Future<Result<FileOpening>> openNaturalPersonFile(NewTaxpayerApplicant applicant)`.
- `FaceVerification` suma `SaimeIdentity? identity`.
- Regla de negocio pura en domain: `NewTaxpayerApplicant.minimumBirthDate` (1980-01-01).

### 6.2 Data (`features/onboarding/data/`)

- `dtos/saime_dtos.dart` — `SaimeBiographicDataDto` escrito a mano y tolerante: un `biographicData`
  ausente, `null`, no-objeto o con campos de otro tipo da `null`, **sin** tumbar la transacción.
  El mapeo a `SaimeIdentity` (incluidos fecha estricta y códigos) vive en una extensión `toEntity()`.
- `dtos/preregistration_dtos.dart` — `PreregistrationSearchRequestDto`,
  `OpenPreregistrationRequestDto` (con `personaNatural` y `clasificacion` anidados) y
  `CreatedResourceDto`. Escritos a mano: el cuerpo omite `professionCode` en vez de mandar `null`.
- `inscription_api.dart` — suma `POST /api/v1/inscripciones/busqueda` y `POST /api/v1/inscripciones`.
  Ninguno se reintenta: el `RetryInterceptor` no reintenta POST, y el de apertura además se marca
  con `noRetryFlag` para dejarlo explícito.
- `preregistration_repository_impl.dart` — búsqueda → decisión → apertura:
  - `yaInscrito` → `alreadyRegistered`, **aunque también haya expediente**. Es al revés que el
    mapper del usuario existente, y a propósito: allá el expediente es donde escribir; acá, quien
    ya tiene RIF no debe abrir una inscripción nueva (el cierre la rechazaría por duplicada);
  - `yaPreinscrito` con `expedienteId` → `resumed`;
  - `puedeInscribir` → abre y devuelve `FileOpened`;
  - cualquier otra combinación → `UnknownFailure` (no se abre a ciegas).

  Existe como repositorio que coordina dos llamadas porque tiene lógica propia; no hay clase
  `UseCase`. Las constantes de `clasificacion` y `personalidad: "1"` viven aquí, documentadas.
- `demo_preregistration_repository.dart` — con `USE_FAKE_AUTH`, devuelve `FileOpened` con un id
  fijo sin tocar la red, igual que las escrituras de demo de hoy.
- El catálogo `estados-civiles` se lee con el `CatalogApi` de `core/taxpayer/` (ya genérico por
  `{tipo}`): `domain/marital_status_catalog.dart` declara `maritalStatuses()` →
  `Result<List<CatalogOption>>`, y `data/marital_status_catalog_impl.dart` lo implementa con caché,
  filtrando `0` y `9`. `AddressCatalogRepository` no se toca: el estado civil no es del domicilio.

### 6.3 Presentation

- `OnboardingData` suma `saimeIdentity` (`SaimeIdentity?`), `applicant`
  (`NewTaxpayerApplicant?`) y `preregistrationId` (`int?`). `reset()` los limpia.
- `Onboarding` (notifier sincrónico) suma:
  - `setSaimeIdentity(SaimeIdentity?)`: lo llama el router al aprobarse la prueba de vida;
  - `setApplicant(NewTaxpayerApplicant)`: cambiar el correo o un dato después de abrir **no**
    reabre (el `id` se conserva);
  - `openPreregistration()` → `Future<Result<FileOpening>>`: guarda `preregistrationId` solo con
    `FileOpened`/`FileResumed`.
- `LivenessCaptureScreen` suma un callback opcional `onVerified(FaceVerification)`, que se llama
  solo con una verificación aprobada y antes de `onOutcome`. Se eligió sobre cambiar la firma de
  `onOutcome` porque el simulador del emulador aprueba sin verificación, y porque así los veinte
  usos existentes no cambian.
- Router: ruta nueva, `returnTo=personal-data`, y "Identidad validada" decide el destino según la
  situación.

## 7. Errores

Todo cruza la capa `data` como `Failure` (`failureFrom`); ningún `DioException` sale de ahí. El
`ErrorResponse` del backend trae `message` en español con `Accept-Language: es`, y se muestra tal
cual.

## 8. Tests

- **Mapeo SAIME:** el JSON de la sección 3.1; `1980-02-30` → fecha nula; `gender`/`civilState`
  desconocidos → nulos; `biographicData` ausente, `null` o con forma rara → `identity == null` sin
  romper la transacción.
- **Repositorio:** el cuerpo exacto de los dos POST (incluida la omisión de `professionCode`);
  `yaPreinscrito` → retoma sin abrir; `yaInscrito` → no abre; `puedeInscribir` → abre; búsqueda
  fallida → no abre; 400 → `ValidationFailure` con el mensaje.
- **Notifier:** guarda el id solo con éxito; `reset()` limpia lo nuevo; la identidad SAIME se guarda
  solo con verificación aprobada.
- **Pantalla:** precarga y bloqueo; campos faltantes obligatorios; aviso de 1980 (precargado y
  escrito); aviso de `E-`; doble toque = un envío; cada desenlace.
- **Router:** `new` pasa por prueba de vida → datos → teléfono; `existing` y empresa siguen yendo al
  teléfono; `returnTo=personal-data` vuelve sin repetir SAIME.
- **Accesibilidad:** la pantalla a 320 px y tipografía al 160 %.

Nada de lo anterior escribe en el padrón de dev. Una verificación en vivo del 04 crea filas: se
corre solo con autorización explícita de Ezequiel.

## 9. Documentación

- `docs/features/onboarding.md`: endpoints, pantalla, estados, decisiones de esta spec y el
  fuera de alcance actualizado (el camino "soy nuevo" deja de ser demo desde la prueba de vida).
- `docs/backend-api.md`, para el equipo de backend: `biographicData` descartado por
  `external-bridge-service`; el 409 del 04 documentado y no implementado; la búsqueda sin correo
  responde "correo ya asociado"; valores de `clasificacion` a confirmar (sobre todo
  `informationOrigin`); el tope de 1980.

## 10. Ajuste del 2026-10-15: "Confirma tus datos" solo como respaldo en dev

Decisión de Ezequiel después de ver la pantalla: **si SAIME devuelve los datos, la pantalla no
aparece**, y solo existe en el flavor `dev` como respaldo cuando SAIME no los trae.

```
SAIME trae datos completos ─────────────────► "Abriendo tu expediente" ─► teléfono
SAIME no los trae + dev ─► "Confirma tus datos" ─► (abre) ─► teléfono
SAIME no los trae + staging/prod ─► "Abriendo tu expediente", bloqueado
```

- **Datos completos:** nombres, apellidos, fecha de nacimiento válida y sexo. El estado civil que
  falta o no se reconoce viaja como `0` ("Sin información disponible") y no cuenta como faltante.
- **La decisión es de `domain`:** `NewFileReadiness.evaluate` → `ready(applicant)`, `foreigner`,
  `bornBeforeMinimum` o `missingData`.
- **`FileOpeningScreen`** (`…/new/file`, "Abriendo tu expediente"): con `ready` abre sola y pasa
  al teléfono con `go`; ya inscrito → "Ya tengo usuario SENIAT"; correo ocupado → "Cambiar
  correo" con `returnTo=file`, que vuelve y reintenta; fallo → "Reintentar". Cédula `E-`, nacido
  antes de 1980 y datos incompletos fuera de dev se muestran bloqueados sin llamar al backend.
- **"Reintentar" en datos incompletos vuelve a consultar la transacción de SAIME**
  (`GET /api/saime/verifications/{code}`): el estado guarda el `code` de la verificación aprobada.
- **"Solo dev"** es `manualApplicantEntryEnabledProvider` (= `AppConfig.isDev`), sobreescribible
  en los tests.
- `PersonalDataScreen` no cambia; solo deja de ser el paso obligatorio.
