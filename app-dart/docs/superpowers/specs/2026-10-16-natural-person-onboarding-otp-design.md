# Diseño — Persona natural: OTP reales, sesión de onboarding y RIF en autoservicio

- **Fecha:** 2026-10-16
- **Fuentes:** `docs/onboarding/INTEGRACION_FRONTEND_ONBOARDING.md` (raíz del monorepo) y la colección
  publicada en `seniat-api-docs-documentation.vercel.app`, carpetas `auth-service/onboarding`,
  `auth-service/signup` y `tax-payer/autoservicio-natural` + `canal-asistido` (secciones).
- **Restricción:** core-backend es solo lectura. Todo cambio vive en la app móvil. Los endpoints de
  `/api/onboarding/**` y `cierre-natural` **todavía se están desplegando**: este diseño se apoya en la
  documentación y se prueba contra dev cuando backend dé el visto bueno. La copia local de
  core-backend (`develop`, 670a5d7) no los tiene.

## 1. Objetivo y alcance

Los dos caminos de persona natural dejan de tener OTP de demo y pasan por la **sesión de onboarding**
de `auth-service`. El camino "soy nuevo" además termina de verdad: expediente, domicilio, obligación,
cierre con RIF asignado y usuario del portal creado con `signup`.

**Entra:**
- Mover el captcha de `features/auth` a `core/captcha`.
- Capa de datos de la sesión de onboarding (6 llamadas) con su fake.
- "Ya tengo usuario": verificación de identidad con captcha, prueba de vida **antes** del correo, OTP
  reales de correo y teléfono, y conservar las escrituras actuales en la ficha (`PUT email/me`,
  `PATCH phones/me`).
- "Soy nuevo": cédula + captcha contra el backend (fuera la lista de demo), OTP reales, apertura del
  expediente con `sessionToken`, dirección, obligación ISLR, completitud, `cierre-natural`, pantalla
  del RIF, `signup` + `signin` reales.
- "Confirma tus datos" habilitada en todos los flavors cuando faltan datos de SAIME.

**No entra:**
- Persona jurídica / empresa.
- Cédula `E-` (personalidad `2`): **sigue bloqueada** como hoy, aunque `cierre-natural` la admite. Se
  habilita en una fase posterior.
- Pasaporte (personalidad `4`): el cierre responde 403 y necesita funcionario.
- Persistir el `sessionToken` entre reinicios de la app: perderlo solo cuesta un captcha.
- Cambiar el chequeo de "ya hizo onboarding" al iniciar sesión: ya existe (claim `onboarding` de
  `/api/auth/me` → `OnboardingRequirement` → guard).
- Paquetes nuevos y cualquier cambio en core-backend.

## 2. Decisiones tomadas

| Tema | Decisión |
|---|---|
| OTP de "ya tengo usuario" | Los mismos `/api/onboarding/*`; al validar se sigue escribiendo en la ficha con su JWT |
| Pantalla de cédula de "soy nuevo" | Abre la sesión (`POST /session`): 200 salta la cámara, 404 manda a la prueba de vida |
| Captcha | Se mueve a `core/captcha` (opción A); `auth` y `onboarding` lo usan directo |
| Después del RIF | `signup` real + `signin` real; desaparece el token de demo |
| Obligación tributaria | ISLR fijo, en una constante, comprobado contra `catalogos/impuestos?personalidad=1` |
| Datos personales sin SAIME | "Confirma tus datos" en todos los flavors |
| Retomar en "soy nuevo" | Se respeta `nextStep` y se saltan los contactos ya anotados |
| Retomar en "ya tengo usuario" | Siempre se repiten correo y teléfono: sin eso no hay `PUT`/`PATCH` a la ficha, y el valor enmascarado no sirve para escribirla |
| `sessionToken` | Solo en memoria (`OnboardingData`) |
| Cédula `E-` | Sigue bloqueada; se habilita después |

## 3. Contratos

Todos públicos, sin JWT (`skipAuthFlag`). Los POST llevan `noRetryFlag`.

### 3.1 Captcha (sin cambios de contrato)

`GET /api/captcha/token` (texto plano) → `GET /api/captcha?token=` (PNG) → `POST /api/captcha
{token, code}` → `bool`. Un solo uso: lo consume `session`, `signin` o `signup`. Vive 300 s.

### 3.2 Sesión de onboarding — `auth-service`

| Llamada | Cuerpo | 200 |
|---|---|---|
| `POST /api/onboarding/session` | `{identificationCode: "CI", identificationSerial: "V-17855550", captchaToken}` | `{sessionToken, expiresAt, email:{confirmed,masked}, phone:{confirmed,masked}, nextStep}` |
| `GET /api/onboarding/session?sessionToken=` | — (token como **query param**, nunca `Bearer`) | igual, con `sessionToken: null` |
| `POST /api/onboarding/contacts/availability` | `{sessionToken, channel: EMAIL\|SMS, destination}` | `{available, reason}` — 200 aunque no sirva |
| `POST /api/onboarding/contacts/otp` | igual que availability | `{verificationId, channel, maskedDestination, expiresAt, attemptsLeft: 1}` |
| `POST /api/onboarding/contacts/otp/validate` | `{sessionToken, verificationId, code}` | `{confirmed, nextStep}` |

- **Serial:** letra + guion + documento (`V-17855550`), sin recortar ceros. `CI` para `V`/`E`.
- **`nextStep`:** `CONFIRM_EMAIL` → `CONFIRM_PHONE` → `READY_TO_REGISTER`. Un valor desconocido se
  mapea a `unknown` y se trata como `CONFIRM_EMAIL`.
- **`reason`:** `null` | `INVALID_FORMAT` | `DISPOSABLE_DOMAIN` | `ALREADY_LINKED`.
- **Errores de `session`:** 404 no verificado o serial inexistente (indistinguibles) · 400 formato /
  captcha · 429 tope (5 por serial, 30 por IP, por hora) · 500 base caída.
- **Errores de `otp`:** 400 (token, `SMS` sin correo, formato, desechable, ya vinculado) · 429 (menos
  de 60 s, o sexta en la hora por canal) · 503 (sin secreto del bridge, o el proveedor rechazó).
- **Errores de `validate`:** todos 400, con mensaje propio: token inválido, verificación inexistente,
  código vencido, código incorrecto (consume la verificación), verificación ya no activa.

### 3.3 Expediente — `tax-payer`

| Llamada | Notas |
|---|---|
| `POST /api/v1/inscripciones/busqueda` | Sin cambios. Se sigue usando antes de abrir |
| `POST /api/v1/inscripciones` | Se **agrega** `sessionToken` y se **quita** `correo` (lo toma el servidor de la inscripción). 201 → `{id, ruta}` |
| `POST /api/v1/inscripciones/{id}/direcciones` | Domicilio fiscal: `fiscal: true`, `tipoDireccion: "00"`, códigos geográficos `estado` CHAR(2), `municipio` CHAR(2), `parroquia` CHAR(2), `ciudad` CHAR(3), `zonaPostal` CHAR(5) |
| `POST /api/v1/inscripciones/{id}/obligaciones` | `{impuesto: <ISLR>, fechaInicio: null}` |
| `GET /api/v1/inscripciones/{id}/completitud` | Lista de reglas `{codigo, mensaje}`; vacía = cerraría |
| `POST /api/v1/inscripciones/{id}/cierre-natural` | `{sessionToken}`. Síncrono, hasta 30 s. 200 → proceso con `rif` |

Errores del cierre: 400 token, 400 falta correo o celular, 403 personalidad con correlativo, 400 ya
cerrado o incompleto. **El RIF no se puede volver a consultar después del cierre.**

El código exacto de ISLR se lee del catálogo `GET /api/v1/catalogos/impuestos?personalidad=1` al
implementar, y queda en una constante de `data/`.

### 3.4 Usuario del portal — `auth-service`

`POST /api/auth/signup` con `{captchaToken, username, password, confirmPassword, securityQuestion,
securityAnswer, primaryEmail, alternativeEmail, rif}`:
- `password` y `confirmPassword`: `^[a-z](?=[a-z0-9]{7,9}$)(?=[a-z0-9]*[0-9])[a-z0-9]{7,9}$`.
- `rif`: `^[VEJPGC]\d{9}$`, el que devolvió el cierre.
- `primaryEmail`: debe coincidir con el correo del RIF, que es el confirmado en el onboarding.
- 200 sin cuerpo. Después, `signin` con un captcha nuevo.

`alternativeEmail` es obligatorio. Por defecto se precarga con el correo principal (la colección de
ejemplo usa el mismo valor en los dos) y el usuario puede cambiarlo.

## 4. Flujos

### 4.1 Pieza común: "Verificar identidad"

Captcha → `POST /api/onboarding/session`:

| Respuesta | Qué hace la app |
|---|---|
| 200 | Guarda token y `nextStep`. Si vino de la prueba de vida, continúa; si no, se salta la cámara |
| 404 | A la prueba de vida y, al volver, otra vez a esta pantalla con un captcha nuevo |
| 400 | Error en el campo; captcha inválido refresca la imagen |
| 429 | "Hiciste demasiados intentos. Vuelve a intentarlo más tarde." |
| 500 | Reintentar en la misma pantalla. **Nunca** manda a la cámara |

### 4.2 "Ya tengo usuario SENIAT"

Entra tras el login cuando `/me` trae `onboarding: false`:

1. Búsqueda → checklist → identidad (sin cambios).
2. 🆕 **Verificar identidad**: solo captcha; el serial sale del perfil (`V-` + cédula).
3. Prueba de vida, **solo si** el paso 2 dio 404. Al terminar vuelve al paso 2.
4. 🆕 Correo: availability al salir del campo → `otp` (EMAIL) → `validate` → `PUT /api/taxpayers/email/me`.
5. 🆕 Teléfono: igual con `SMS` → `PATCH /api/taxpayers/phones/me`.
6. Copia de cédula, foto, domicilio, revisión, contraseña, biometría y fin (sin cambios).

### 4.3 "Soy nuevo"

1. 🆕 **Cédula + captcha** (V/E + número). La lista `registeredIdNumbers` desaparece. `E-` sigue
   mostrando el aviso bloqueante actual.
2. Prueba de vida, **solo si** dio 404 → "Verificar identidad" (captcha nuevo).
3. 🆕 Correo + OTP y 🆕 teléfono + OTP, **sin** escribir en ninguna ficha. Si `nextStep` ya es
   posterior, se salta el contacto anotado.
4. "Confirma tus datos" si faltan datos de SAIME (siempre, cuando la cámara se saltó).
5. Búsqueda + apertura del expediente con `sessionToken`, solo con `READY_TO_REGISTER`.
6. Domicilio: el formulario actual, enviado a `POST …/direcciones`.
7. 🆕 **Cierre** (`RegistrationClosingScreen`):
   - Declara ISLR y consulta `completitud`.
   - Si falta algo, muestra los mensajes de las reglas y no cierra.
   - Si está completo, llama a `cierre-natural` con una carga que aguanta hasta 30 s.
8. 🆕 **Pantalla del RIF**:
   - Copiar y compartir el RIF.
   - Aviso de que no se puede volver a consultar.
   - Sin "atrás" que la deje atrás por accidente.
9. 🆕 **Credenciales reales**: captcha + `signup` → `signin` → `SessionController.onAuthenticated`.
   Se borra el sembrado de `personal-demo-access` (`onboarding_routes.dart:1287-1299`).
10. Biometría → home.

### 4.4 OTP en pantalla (los dos caminos)

- El código se valida en el cliente (6 dígitos) antes de enviar: un dedazo quema el código.
- Texto: "Si te equivocas tendrás que pedir otro código". Nunca "te quedan N intentos".
- Reenvío deshabilitado 60 s con cuenta regresiva. Contador de 5 min de vigencia desde `expiresAt`.
- Se muestra `maskedDestination`.
- "Código incorrecto" y "La verificación ya no está activa" ofrecen "Solicitar otro código".
- Pedir otro código anula el anterior del mismo canal: el `verificationId` en curso se reemplaza.
- Correo y teléfono que escribió el usuario se guardan en `OnboardingData`: el servidor solo los
  devuelve enmascarados.

## 5. Componentes

### 5.1 `core/captcha/` (se mueve desde `features/auth`)
- La parte de captcha de `AuthApi` → `CaptchaApi`.
- `CaptchaRepository` y su fake: el fake acepta cualquier código no vacío.
- `CaptchaChallenge`, `captchaProvider` y `CaptchaField`.
- El login lo consume desde aquí con el mismo comportamiento: con `false` no refresca, con error sí,
  y tras `signin` siempre.
- Se quitan `requestCaptcha`/`verifyCaptcha` de `AuthRepository`.

### 5.2 `features/onboarding` — sesión
- `data/onboarding_session_api.dart` (retrofit), DTOs y `OnboardingSessionRepositoryImpl`.
- `OnboardingSessionRepository` (dominio) con fallos tipados, derivados del `Failure` (§6):
  - `notVerified` (`NotFoundFailure`)
  - `rejected(message)` (`ValidationFailure`)
  - `rateLimited` (`RateLimitedFailure`)
  - `unavailable` (`ServerFailure(503)`)
  - `server` (otros 5xx, red)
- Fake para `useFakeAuth`:
  - sesiones en memoria y OTP `123456`;
  - la apertura da 404 la primera vez por serial, para recorrer la prueba de vida;
  - `nextStep` se avanza como en el servidor.
- Entidades: `OnboardingSession`, `NextStep`, `ContactChannel`, `ContactAvailability`, `OtpChallenge`.

### 5.3 `features/onboarding` — inscripción
- `inscription_api.dart` agrega `addAddress`, `declareObligation`, `completeness` y `closeNatural`.
- El cierre lleva su propio `receiveTimeout` de 35 s.
- `preregistration_mapper.dart`: `toOpenRequest` agrega `sessionToken` y quita `correo`. Mapper
  nuevo del domicilio (`AddressForm` → cuerpo de `direcciones`) que respeta los anchos.
- Repositorio de cierre con `Result` y fallos: `incomplete(rules)`, `needsOfficer` (403),
  `rejected(message)`, `timeout`.

### 5.4 `features/auth` — signup
- `AuthApi.signup` y `AuthRepository.signUp`, con su fake.
- La pantalla de credenciales es de `onboarding`. El router le pasa un callback
  `createAccount(...) → Future<String?>` que hace signup → captcha nuevo → signin.

### 5.5 Estado — `OnboardingData`
Se agregan:
- `sessionToken` y `nextStep`;
- el `OtpChallenge` en curso por canal;
- `assignedRif`.

### 5.6 Pantallas
- 🆕 `IdentityCheckScreen`: captcha + apertura, compartida por los dos caminos.
- 🆕 `RegistrationClosingScreen`: ISLR, completitud y cierre. Al terminar muestra el RIF.
- ♻️ `IdNumberScreen`: suma `CaptchaField`; sin lista de demo.
- ♻️ `ContactInputScreen`:
  - consulta la disponibilidad al perder el foco;
  - al enviar pide el OTP;
  - sin datos precargados de demo fuera del fake.
- ♻️ `OtpVerificationScreen`: validación real, contadores y texto de un solo intento.
- ♻️ `PersonalDataScreen`: en todos los flavors.
- ♻️ `CreateCredentialsScreen`: real; se quita `takenUsernames`; agrega pregunta, respuesta, correo
  alternativo y captcha.
- Router: el orden nuevo en `onboarding_routes.dart`. Las rutas se arman con `pathFor` y se respetan
  las trampas de `CLAUDE.md` §7.

## 6. Errores

- **`mapDioException` sigue siendo el único que lee un `statusCode`** (regla de `CLAUDE.md` §3). Hoy
  404 y 429 caen los dos en `UnknownFailure` y no se pueden distinguir. Se agregan dos variantes a
  `Failure`:
  - `NotFoundFailure` (404): "no pasó la verificación facial".
  - `RateLimitedFailure` (429): "demasiados intentos" o "espera un minuto".

  Hoy ningún `switch` del proyecto nombra `UnknownFailure`, así que el impacto es acotado y el
  compilador marca lo que haya que completar. El 503 ya llega como `ServerFailure(503)`. Los
  repositorios nuevos hacen `switch` sobre el `Failure`, nunca sobre la `DioException`.
- `error_mapper.dart`: cuando el cuerpo no trae `message` (cuerpo por defecto de Spring por `@Valid`),
  se usa el mensaje genérico que ya existe, en vez de mostrar nada.
- 403 del cierre: llega como `UnauthorizedFailure`. Está verificado que `AuthInterceptor` solo
  reacciona a 401 y nunca con `skipAuthFlag`, así que un 403 anónimo **no** cierra sesión (ver la
  trampa de `CLAUDE.md` §7). El repositorio del cierre lo traduce a `needsOfficer`: "Este caso
  requiere atención en una oficina del SENIAT".
- Sesión vencida (400 «no es válida o ya venció») en cualquier paso → vuelve a "Verificar identidad".
  El trámite no se pierde.
- Timeout del cliente en el cierre: no se reintenta a ciegas.
  - Se consulta `completitud` y se explica que el trámite pudo completarse.
  - Un segundo cierre responde 400 «ya cerrado», así que no duplica nada, pero ese RIF ya no se
    puede recuperar desde la app. Queda anotado en `docs/backend-api.md` como pendiente para backend.

## 7. Pruebas

- Repositorios: sesión, OTP, inscripción (dirección, obligación, completitud, cierre), signup y
  captcha movido. Cada código de respuesta de §3, con el patrón de pruebas que ya usa el repo.
- Notifier:
  - apertura 200 contra 404;
  - "soy nuevo" salta los contactos según `nextStep`;
  - "ya tengo usuario" repite los dos y escribe en la ficha;
  - el `verificationId` se reemplaza al reenviar.
- Widgets:
  - OTP: no envía con menos de 6 dígitos, cuenta regresiva de 60 s y vigencia de 5 min con
    `fakeAsync`, sin «intentos restantes»;
  - pantalla del RIF: copiar y compartir;
  - `IdentityCheckScreen`: 404 contra 500.
- Router:
  - el orden nuevo de los dos caminos;
  - "Confirma tus datos" cuando faltan datos de SAIME;
  - ningún camino siembra `personal-demo-access`.
- Contra dev, cuando backend dé el visto bueno: `V-17855550` y `V-13854622` (404). **El cierre escribe
  en el padrón definitivo**: solo en dev.

## 8. Fases

Cada fase cierra con `flutter analyze` + pruebas, ejecutadas con salida real, y se para ahí.

1. Captcha a `core/captcha`. El login no cambia.
2. `NotFoundFailure` y `RateLimitedFailure` en `core/error`. Capa de datos de la sesión de onboarding:
   API, DTOs, repositorio y fake.
3. "Ya tengo usuario": Verificar identidad, orden nuevo, OTP reales.
4. "Soy nuevo": cédula + captcha, datos personales, expediente, dirección, ISLR, completitud, cierre y
   pantalla del RIF.
5. Credenciales reales: signup + signin, sin token de demo.
6. Documentación (`docs/features/onboarding.md`, `docs/backend-api.md`, `docs/features/auth.md`) y
   `make ci`. `CLAUDE.md` §3 y `docs/backend-api.md` todavía apuntan a la colección en Netlify; la
   vigente es `seniat-api-docs-documentation.vercel.app`, y se actualiza la referencia.

## 9. Pendiente de terceros

- Backend:
  - despliegue de `/api/onboarding/**` y `cierre-natural`;
  - `confirmed` no persiste la validación del OTP (anotado por ellos);
  - `biographicData` de SAIME sigue sin llegar a la app.
- Para un usuario existente, ¿`availability` responde `ALREADY_LINKED` con **su propio** correo del
  padrón? La documentación dice «otro contribuyente»; se verifica contra dev.
- ¿Qué pone `onboarding: true` en `/me` al terminar el camino "ya tengo usuario"? Hoy la app usa una
  marca local por RIF. Se mantiene y se consulta a backend.
- Código exacto de ISLR en el catálogo para la personalidad `1`.
