# Diseño — "Olvidé mi contraseña" y "Olvidé mi información"

> **Reemplazado en parte el 2026-10-23** por
> [2026-10-23-password-recovery-design.md](2026-10-23-password-recovery-design.md). "Olvidé mi
> contraseña" ya no recorre estos pasos: usa su propio flujo (`/api/user/password-recovery/*`). El
> paso 5 dejó de estar simulado: "Cambiar mi clave" llama a `credentials`. Lo demás de este
> documento sigue valiendo para "Olvidé mi información".

- **Fecha:** 2026-10-22, actualizado el 2026-10-23 con el contrato vigente y las respuestas de
  Ezequiel a la revisión.
- **Fuentes:**
  - API: carpeta `auth-service/recuperacion-de-datos`. **La colección publicada en
    `seniat-api-docs-documentation.vercel.app` está atrasada** (última modificación: 2026-10-22
    15:22 GMT). Manda la de `core-backend` en `origin/develop` (`b0e2bd9`,
    `docs/api-docs/auth-service/recuperacion-de-datos/`), que incluye `6e6754f` del 2026-10-23. El
    2026-10-23 se comprobó contra dev que ese cambio ya está desplegado.
  - Código leído en `origin/develop`: `UserRecoveryController`, `RecoveryServiceImpl`,
    `RecoveryOtpServiceImpl`, `ResetCredentialsServiceImpl`, `InMemoryRecoverySessionStore`,
    `SecurityAnswerVerifier`, `SecurityQuestionAnswerValidator`, `PasswordPolicy`,
    `messages.properties`. Además, `docs/PLAN_RECUPERACION_USUARIO_CLAVE.md` (§2.4: catálogo de
    preguntas, comprobado contra Oracle).
  - Diseño: demo de Figma Make en `../App SENIAT PN y PJ (Actualización)/src/app/`, carpeta hermana
    del repo:
    - `RecuperacionInformacion.tsx` es el botón "Olvidé mi contraseña" (`case "forgot"` de `App.tsx`).
    - `OlvideMiInformacion.tsx` es "Olvidé mi información" (`case "olvide-mi-informacion"`).
    - Los dos enlaces del login están en `App.tsx`, alrededor de la l.1322.
- **Restricción:** core-backend es solo lectura. Lo que haga falta del lado del servidor se anota en
  `docs/backend-api.md` y se le avisa a Ezequiel.

## 1. Por qué

El login tiene "¿Olvidaste tu clave?", pero lleva a un `PendingDesignScreen`, y quien olvidó su
usuario no tiene ninguna salida. `docs/features/auth.md` deja la recuperación "fuera de alcance"
porque no había endpoints acordados.

Ahora sí los hay: backend publicó un flujo de recuperación de usuario y clave en cinco pasos,
encendido en dev. Se comprobó el 2026-10-22 y otra vez el 2026-10-23: `POST /api/user/recovery/otp`
con un token falso responde 400 de sesión, no 503.

El diseño de Figma pide **dos botones con dos flujos**, y eso es lo que se construye. **Backend
todavía está trabajando en la parte de la contraseña** (paso 5). Por eso "Olvidé mi información" va
primero y completo, y "Olvidé mi contraseña" se monta con las pantallas completas y el paso final
simulado.

## 2. Objetivos, no objetivos y anti-objetivos

**Objetivos**
- En el login, dos enlaces como en el Figma: **"Olvidé mi contraseña"** y **"Olvidé mi información"**.
- **"Olvidé mi información" de punta a punta contra el backend real de dev** (pasos 1 a 4), con un
  fake para `USE_FAKE_AUTH`. Termina mostrándole sus cuentas.
- **"Olvidé mi contraseña" con todas sus pantallas.** Los pasos 1 a 4 son los reales, los mismos de
  información. **El envío de la clave nueva (paso 5) es una simulación marcada** hasta que backend
  avise que el contrato quedó firme. Pasa lo mismo con "Cambiar mi clave", el botón opcional al
  final de información.

**No objetivos**
- Conectar el paso 5 real (`POST /api/user/recovery/credentials`). Queda para cuando backend lo
  cierre. El cambio tiene que tocar **solo la capa de datos**.
- Las "preguntas secretas personales" del Figma, tanto crearlas (`CrearPreguntasSecretas`) como usarlas
  para probar identidad. El backend no las tiene, y el paso 5 ya no pide pregunta ni respuesta.
- La opción "No recuerdo mi correo ni mi teléfono" como camino alternativo. Sin código no se llega al
  final.
- El flujo viejo por usuario (`GET /api/user/questions` + `POST /api/user/validate-answers`). Solo
  resetea el contador de intentos fallidos.
- El enlace "Recuperar acceso" del login del onboarding (`onboarding_routes.dart:635`). Queda
  pendiente como está.
- Persistir el `recoveryToken` entre reinicios de la app. Perderlo cuesta un captcha.
- Paquetes nuevos y cualquier cambio en core-backend.

**Anti-objetivos.** Esto sería un fracaso aunque "funcione":
- Dejar escribir una clave que el padrón después rechaza. Las reglas que se muestran son las del
  servidor, no las del Figma.
- Mostrar usuario, nombre o destino del código antes de que el servidor los entregue. El orden de
  revelación es del backend y la app no lo adelanta.
- Inventar información que el backend oculta a propósito, como "te quedan 2 intentos" o distinguir
  "no existe" de "no tiene cuenta".
- Llevar a la app real cosas de demo del Figma: el texto "utilice el código 123456", los botones
  "Simular error" y "Restablecer escenario demostrativo".
- Que la simulación del paso 5 parezca real fuera de dev. Ver §7, «El paso 5 simulado».
- Mandar un SMS o un correo de verdad a un contribuyente desde una prueba. Ver §10.

## 3. Decisiones tomadas

| Tema | Decisión | Quién |
|---|---|---|
| Entradas | Dos enlaces en el login: "Olvidé mi contraseña" y "Olvidé mi información", como en el Figma | Ezequiel |
| Backend | Los dos flujos usan el mismo recorrido de `/api/user/recovery/*` | Ezequiel (aprobó la propuesta) |
| Final de "contraseña" | Elegir cuenta (si hay más de una) → clave nueva → éxito | Ezequiel (aprobó) |
| Final de "información" | Pantalla con sus cuentas → "Iniciar sesión con este usuario" o "Cambiar mi clave" (opcional) | Ezequiel (aprobó la propuesta) |
| Prioridad | Información primero y completa. Contraseña: vistas completas con el paso 5 simulado | Ezequiel (2026-10-23) |
| Orden de los pasos | Preguntas **antes** que el código. El Figma pide el código primero, pero el servidor exige `ANSWERED` para pedirlo | Ezequiel (aprobó) |
| Reglas de clave | Las del padrón: 8 a 10 caracteres, solo minúsculas y dígitos, empieza por letra y **tiene al menos un dígito** (`PasswordPolicy`). El Figma decía de 8 a 14 con mayúscula y símbolo | Ezequiel (aprobó "las del padrón") |
| Captcha | Solo en el paso 1, que es el único que lo pide el backend. Se quitan los captchas extra del Figma | Ezequiel (aprobó) |
| "No recuerdo mi correo ni mi teléfono" | No se ofrece | Ezequiel (aprobó) |
| Empresas | Ver la fila siguiente | Ezequiel (2026-10-23) |
| | Con tipo RIF y letra **J, G o C**, la app avisa que las empresas recuperan su acceso por el canal asistido y **no envía**, para no gastar el captcha | |
| | Es una regla general que no revela nada de un RIF concreto. Se quita cuando el padrón tenga preguntas para las personalidades 3, 5 y 6 | |
| Preguntas | **Todas en una sola pantalla**, como el paso de validación del Figma | Ezequiel (2026-10-23) |
| Prueba en vivo | Solo los pasos 1 y 2 contra dev. Del paso 3 en adelante, con el fake | Ezequiel (2026-10-23) |

## 4. El recorrido

Los dos botones comparten los cuatro primeros pasos y se separan en el paso 5.

| # | Pantalla | Llamada | Qué ve la persona |
|---|---|---|---|
| 1 | Identificación | captcha (3 llamadas) + `POST /api/user/recovery/identify` | Selector de tipo de documento (C.I. / RIF), número, captcha, botones "Buscar" y "Regresar" |
| 2 | Preguntas de seguridad | `POST /api/user/recovery/answers` | **Todas** las preguntas que devolvió el paso 1, en una pantalla, y el botón "Validar" |
| 3 | Método | — | "Correo electrónico" y "Mensaje de texto (SMS)", y el botón "Enviar código" |
| 3b | (envío) | `POST /api/user/recovery/otp` | — |
| 4 | Código | `POST /api/user/recovery/otp/validate` | Destino que devolvió el servidor, campo de 6 dígitos, vencimiento, "Reenviar código" (60 s) y "Cambiar método" |

**Rama "Olvidé mi información"** (real)

| # | Pantalla | Llamada | Qué ve |
|---|---|---|---|
| 5 | Tus cuentas | — | Tarjetas con usuario, nombre, correo y rol. Con más de una, se toca para elegir |
| | | | Primaria: "Iniciar sesión con este usuario", que vuelve al login con el usuario escrito |
| | | | Secundaria: "Cambiar mi clave", que lleva a los pasos 6 y 7 de la otra rama con esa cuenta |

**Rama "Olvidé mi contraseña"** (pasos 1 a 4 reales, 6 simulado)

| # | Pantalla | Llamada | Qué ve |
|---|---|---|---|
| 5 | Elegir cuenta | — | Solo si el paso 4 devolvió más de una. Las mismas tarjetas |
| 6 | Clave nueva | **simulada** (§7) | Tarjeta de la cuenta elegida, nueva clave, confirmación, checklist de reglas y botón "Aceptar" |
| 7 | Éxito | — | "Contraseña actualizada" y "Volver al inicio de sesión", que deja el usuario de esa cuenta escrito en el login |

Detalles que fijan el comportamiento:

- **Empresas, en el paso 1.** Con tipo RIF y la letra J, G o C, al tocar "Buscar" no hay llamada: la
  pantalla muestra un aviso con la salida al canal asistido. El captcha queda sin usar.
- **El método no muestra el destino antes de enviar.** El Figma muestra `m***a@gmail.com` en la
  opción, pero el backend solo devuelve el destino **al enviar**. Lo muestra la pantalla del código.
- **El destino y los correos vienen completos** desde `6e6754f`: correo entero o teléfono en E.164
  (`+584141234567`). La app los muestra como llegan, y el teléfono se formatea para leerlo
  (`+58 414-123-4567`). Enmascararlos en la app no protege nada, porque ya están en la respuesta. El
  aviso a backend está en §9.
- **Sin medio de contacto para ese canal** (400 "No hay un medio de contacto registrado…"): mensaje
  en la pantalla del método, y se puede elegir el otro canal.
- **"Reenviar" y "Cambiar método" son el mismo paso 3** con el canal correspondiente. El servidor lo
  admite: `require(token, ANSWERED)` usa `isAtLeast`. Cada envío devuelve un `verificationId` nuevo
  y hay que validar con el último.
  - La espera de 60 s y el anulado del código anterior van **por canal**.
  - El tope de **5 envíos por sesión** cuenta también los envíos fallidos.
- **Respuestas.** El servidor recorta espacios en los extremos (`strip()`) desde `6e6754f` y compara
  el resto exacto, sin ignorar mayúsculas. La app recorta igual y no cambia mayúsculas ni minúsculas.
  - Si el texto trae `(dd/mm/aaaa)`, el campo pone las barras solo y abre el teclado numérico.
  - Si trae `(aaaa)`, acepta 4 dígitos.
  - Lo demás es texto libre. El builder puede abrir el teclado numérico en las que piden un número.
  - Ningún campo puede quedar vacío: el servidor exige el conjunto completo.
- **Prefijar el usuario en el login** solo escribe el campo: no lo guarda como "Recordar usuario".
- **El login sigue sin scroll** (`LoginDensity`) en los cuatro tamaños de referencia, ahora con dos
  enlaces. "¿Olvidaste tu clave?" pasa a decir "Olvidé mi contraseña", como en el Figma. Se conserva
  la `Key('login_forgot_password')` y se agrega `Key('login_forgot_info')`.

## 5. Contratos

Los cinco son públicos (`skipAuthFlag`), son POST con `Content-Type: application/json` y llevan
`noRetryFlag`: reintentar un paso gasta un intento o manda otro SMS.

| Paso | Body | 200 |
|---|---|---|
| identify | `{captchaToken, documentType: "1"\|"2", documentNumber}` | `{recoveryToken, questions: [{idQuestion, questionText}]}` |
| answers | `{recoveryToken, answers: [{idQuestion, answer}]}` | `{recoveryToken}` (el mismo) |
| otp | `{recoveryToken, channel: "EMAIL"\|"SMS"}` | `{verificationId, channel, maskedDestination, expiresAt, attemptsLeft}`. `maskedDestination` **viene entero** |
| otp/validate | `{recoveryToken, verificationId, code}` | `[{username, fullName, email, role}]`. Es una **lista**, con el correo entero |
| credentials (no se conecta todavía) | `{recoveryToken, username, password}`. **Ya no lleva** `securityQuestion` ni `securityAnswer` | `{message: "recovery.success"}`, la clave del mensaje sin traducir |

- `recoveryToken` es **el mismo durante todo el flujo** y vive 15 minutos. Se cierra solo al
  terminar el paso 5.
- `verificationId` es un número que viene como texto. Se trata como opaco.
- **El campo de la pregunta es `questionText`** (`SecurityQuestion(idQuestion, questionText)`). La
  doc de identify muestra `question`, pero se sigue al código y se confirma en la prueba en vivo.
- `fullName` es el del contribuyente y sale igual en todas las cuentas. Lo que las distingue es el
  usuario, el correo y el rol.
- `documentNumber` acepta `[A-Za-z0-9]{1,10}` y el servidor lo pasa a mayúsculas. **Formato
  pendiente de confirmar en la fase 1** contra dev: el ejemplo de la doc manda `V270796725` con
  `documentType: "1"`. La hipótesis es letra + dígitos sin separadores (`V12345678` para C.I.,
  `J123456789` para RIF). La pantalla acepta guiones y puntos y los quita antes de enviar.

## 6. Errores

El backend no manda códigos, solo `message`, así que la app reconoce los casos por texto, como ya
hace con el correo ocupado (`backend-api.md` §3). Si un mensaje no coincide con ninguno conocido, se
muestra tal cual en un banner y la persona sigue en la misma pantalla. Los mensajes del backend
están escritos para el contribuyente y se muestran sin reescribir.

**Los 503 traen mensaje y hay que leerlo.** `mapDioException` lo descarta en los ≥500 (devuelve
`ServerFailure` sin texto). El repositorio lee el cuerpo de la respuesta, como ya hacen
`auth_repository_impl` e `identity_verification_repository_impl`, para distinguir "no disponible" de
"error entregando".

| Mensaje (o estado) | Pasos | Tratamiento |
|---|---|---|
| "La recuperación no es válida o ya venció. Comience de nuevo." | 2–5 | **Terminal**: pantalla de resultado "Tu recuperación venció" → "Comenzar de nuevo" (vuelve al paso 1 del mismo botón, con captcha nuevo) |
| 429 "Demasiados intentos. Comience la recuperación de nuevo." / "Demasiados intentos con el código…" | 2, 4 | Terminal, igual que la anterior |
| "token invalido…", "captcha invalido" | 1 | Error del captcha. Se refresca, como en el login |
| "No se pudo iniciar la recuperación…" / "No hay preguntas de seguridad registradas…" | 1 | Banner en el paso 1. Se puede probar con otro documento |
| "La respuesta es incorrecta." | 2 | Banner. **Se conservan** las respuestas para corregir la que esté mal |
| "No hay un medio de contacto registrado…" | 3 | Mensaje en el método y se elige el otro canal |
| 429 "Espere un momento antes de solicitar otro código." | 3 | Banner en el método o en el código, sin salir |
| 429 "Se solicitaron demasiados códigos…" | 3 | Banner con "Comenzar de nuevo": el tope de la sesión no se libera esperando dentro de ella |
| 503 "El envío de códigos no está disponible…" | 3, 4 | Terminal: "Dirígete al canal asistido" → "Volver al inicio de sesión" |
| 503 "Error entregando el código de uso único" / "El proveedor rechazó la entrega del código" | 3 | Banner, y se puede pedir otro de inmediato |
| Timeout o error de red en el paso 3 | 3 | "Puede que el código haya llegado. Si no, pide otro." (el envío es síncrono y un timeout no garantiza que no salió) |
| "El código es incorrecto." | 4 | En la pantalla del código |
| "El código venció. Solicite uno nuevo." / "La verificación ya no está activa. Solicite un código nuevo." | 4 | En la pantalla del código, marcando `needsNewCode` |
| "La verificación no existe." | 4 | En la pantalla del código, marcando `needsNewCode` (solo pasa con un `verificationId` viejo) |
| 500 en el paso 2 | 2 | Banner genérico. Ver §9: sin declaración de ISLR el padrón no tiene fila y cada reintento gasta un intento |
| 403 en el paso 4 | 4 | Terminal, canal asistido. Ver §9: pasa si alguna cuenta tiene rol 6 o 7 |

## 7. Arquitectura

- **Feature nueva `lib/features/recovery/`**, con `data/`, `domain/` y `presentation/` como el resto.
  De `auth` solo se tocan el login (los enlaces) y su ruta.
- **`data/`**:
  - `RecoveryApi`: retrofit con **cuatro** llamadas (identify, answers, otp, otp/validate). La de
    credentials no se escribe hasta que backend cierre el contrato.
  - DTOs: freezed + json. **Ojo con la trampa de freezed 3.2.5 y los campos `List`**: la respuesta
    de identify y la lista de cuentas se escriben a mano con `@immutable`, como dice `CLAUDE.md`.
  - `ApiRecoveryRepository` y `FakeRecoveryRepository`. Se elige uno u otro con
    `AppConfig.useFakeAuth`.
  - El mapeo de errores por texto (§6) vive aquí y sale como fallos tipados del dominio. La UI no
    compara cadenas.
- **El paso 5 simulado.** `RecoveryRepository.resetPassword(username, password)` existe en el
  dominio desde ya, con estas reglas:
  - En `ApiRecoveryRepository` **no llama al servidor**: espera un momento y responde éxito, salvo
    una clave de demo que responde "La clave nueva no puede ser igual a la actual.", para ver ese
    error.
  - Lleva un `TODO` con el contrato de §5 y el link a esta sección.
  - **Solo en el flavor `dev`.** En staging y prod responde un fallo "Esta función todavía no está
    disponible" y la pantalla lo muestra: una clave que nunca se cambió no puede aparecer como
    cambiada a un usuario real.
  - El día que backend avise, se reemplaza por la llamada real sin tocar pantallas ni notifier.
- **`domain/`**:
  - `RecoveryRepository` (interface).
  - Entities: `RecoveryChallenge`, `SecurityQuestion` (con un `AnswerFormat` deducido del texto),
    `OtpDelivery`, `RecoveredAccount`, `RecoveryChannel`.
  - La regla de empresas (§4) como función pura.
- **Reglas de la clave:** `PortalPasswordRule` ya existe en
  `features/onboarding/presentation/widgets/portal_password_rules.dart`, con el regex del padrón
  **incluido el dígito**. Se sube a `core/` (segundo uso) en vez de crear otra, y el checklist
  `password_rules_checklist.dart` con ella si sirve tal cual.
- **`presentation/`**: un notifier del flujo (`@Riverpod(retry: _noAutoRetry)`) que guarda:
  - el modo (`password` o `info`)
  - el token y las preguntas
  - la última entrega del código
  - las cuentas y la cuenta elegida

  Usa el patrón de captcha de `AuthNotifier.login`: verificar → llamar → refrescar siempre.
- **Rutas**:
  - `Routes.forgotPassword` (`/forgot-password`) sigue siendo la entrada del primer botón.
  - Se agrega `Routes.forgotInfo` (`/forgot-info`).
  - Las subrutas de los dos tienen que ser **públicas**. Hay que revisar si `Routes.isPublic` admite
    prefijos o si cada subruta va en `publicRoutes`.
  - Archivo propio `lib/core/router/recovery_routes.dart` con `RecoveryRoutes.build()`.
- **Reutilización**:
  - De `core/` (sin cambios): `CaptchaField`, `OtpField` y `ResultPanel`.
  - `OtpVerificationScreen` y el esqueleto de pantalla (`OnboardingScaffold`/`OnboardingHeader`)
    viven en `features/onboarding`, y la regla de no importar entre features impide usarlos desde
    `recovery`. Hay dos salidas: cablearlos desde el router, como hace Perfil, o subirlos a `core/`.
    Decide el builder, mirando cuánto pesa el acoplamiento de `ContactChannel` con `OnboardingStep`.
    Si se copia un scaffold, el encabezado va **dentro** del scroll (trampa de `CLAUDE.md`).
- **Visual**: la composición del Figma (encabezado oscuro con flecha, contenido con scroll, botón
  primario y "Regresar" como texto) con los tokens y componentes de la app. Los textos van en
  **tú**, como el resto de la app: el Figma mezcla "usted" y "tú".

## 8. Fake (`USE_FAKE_AUTH`)

`FakeRecoveryRepository` con:
- un documento de demo con tres preguntas, una de cada formato (fecha, año y texto);
- el código `123456`;
- **dos cuentas de persona natural**, para que se vea el selector;
- disparadores para los casos terminales (por ejemplo, un documento que siempre da "venció") y para
  "sin medio de contacto" en un canal.

En el fake, `resetPassword` se comporta igual que la simulación de §7. Los valores exactos los fija
el builder y quedan en `docs/features/recovery.md`.

## 9. Riesgos y avisos para backend

Van a `docs/backend-api.md`:

1. **La colección de Vercel está atrasada respecto de `develop`** (paso 5 y destinos sin enmascarar).
2. **El destino del código se revela entero antes de probar posesión** (`6e6754f`). Quien acierte las
   preguntas del padrón —datos fiscales que conocen el contador o un familiar— obtiene el correo y el
   celular completos sin recibir el código. Hasta el 2026-10-22 iba enmascarado. Hay que confirmar
   que es a propósito.
3. **La sesión de recuperación vive en memoria** (`InMemoryRecoverySessionStore`). Si dev o
   producción corren más de una instancia de `auth-service` sin afinidad, un paso puede caer en otra
   y responder "no es válida o ya venció" sin motivo. Se comprueba en la fase 1 con los pasos 1 y 2.
4. **Las empresas no pueden recuperar.** Solo las personalidades 1, 2 y 4 tienen preguntas
   (`PLAN_RECUPERACION_USUARIO_CLAVE.md` §2.4), y el rechazo es el genérico de "verifique e intente
   nuevamente". La app avisa por la letra del RIF (§3), pero las sucesiones no se distinguen así.
5. **Hay respuestas que nunca se pueden acertar**:
   - Si zona postal o vencimiento del RIF valen NULL en el padrón, esa persona queda bloqueada para
     siempre.
   - Sin declaración de ISLR, el paso 2 da 500 y cada reintento gasta un intento.
   - La rama `refactor/remove-qustions-from-account-recuperation` (2026-10-19, sin mergear) retira dos
     de esas preguntas.
6. **Cuentas con rol 6 o 7** hacen que el paso 4 responda 403.
7. **Textos de preguntas sin acentos** ("Ingrese el ano de inscripcion de su RIF"). La app los
   muestra corregidos con una tabla solo visual por texto exacto (*decisión mía*). Lo que se envía
   sigue siendo el `idQuestion`. Hay que pedir que se corrijan en el padrón.
8. **`recovery.success` viene sin traducir.** La app lo resuelve con un texto propio cuando se
   conecte el paso 5.
9. **`RECOVERY_OTP_ENABLED` es `false` por defecto.** En dev está encendido. En un ambiente donde no
   lo esté, el flujo termina en "canal asistido" (§6).

## 10. Tests

- Mapeo de los DTO, incluidas las listas escritas a mano y `questionText`.
- Mapeo de errores del repositorio: cada fila de §6 da su fallo tipado, también los 503 con cuerpo.
- `PortalPasswordRule` (ya tiene tests en onboarding: se mueven con ella).
- Regla de empresas: J, G y C se cortan; V, E y P pasan; la C.I. nunca se corta.
- Deducción del `AnswerFormat` a partir del texto.
- Notifier con mocktail:
  - los dos modos de punta a punta;
  - reenvío con `verificationId` nuevo y cambio de canal;
  - salidas terminales;
  - conservación de las respuestas tras "respuesta incorrecta";
  - `resetPassword` simulado en dev y bloqueado fuera de dev.
- Widget tests de las pantallas, también a 320 px y 160 %.
- Login: los dos enlaces navegan, siguen entrando sin scroll en los cuatro tamaños y el usuario
  prefijado no se persiste.
- Router: las rutas nuevas son públicas.
- Live (`test/live/`, tag `live`), **solo pasos 1 y 2**:
  - el paso 3 con un token falso da 400 de sesión, lo que confirma que el OTP está encendido;
  - en la fase 1, a mano y una sola vez, captcha resuelto leyendo la imagen + identify con un
    documento + answers con respuestas falsas, para confirmar el formato del documento y que la
    sesión sobrevive entre pasos ("respuesta incorrecta" y no "no es válida").

  Gasta uno de los tres intentos de esa sesión y no manda ningún mensaje. **Nunca se llama al paso 3
  con un token real.**

## 11. Documentación

- `docs/features/recovery.md`, según la plantilla. Incluye la simulación del paso 5 y cómo
  quitarla.
- Sección en `docs/backend-api.md`: estado en dev, las rarezas de §5 y los avisos de §9.
- `docs/features/auth.md`: sacar la recuperación de "Fuera de alcance" y actualizar la tabla de
  rutas.
- Entrada en el índice de features del README.

## 12. Fases

Cada fase termina con `fvm flutter analyze` en 0 issues y `make test` en verde, con la salida real,
y **se para para que Ezequiel revise**.

1. **Datos**:
   - API de los pasos 1 a 4, DTOs, repositorio API y fake, `resetPassword` simulado, mapeo de
     errores y sus tests.
   - La prueba en vivo de los pasos 1 y 2 (§10).
2. **Estado**: entities, la regla de empresas, `AnswerFormat`, `PortalPasswordRule` en `core/` y el
   notifier con sus tests.
3. **"Olvidé mi información"**: sus pantallas, `recovery_routes.dart`, los dos enlaces del login
   (el de contraseña todavía lleva al pendiente), sus tests y la documentación de §11 para esta
   parte.
4. **"Olvidé mi contraseña"**: elegir cuenta, clave nueva y éxito; "Cambiar mi clave" desde
   información; el enlace del login a su flujo; sus tests; la documentación completa; y el recorrido
   de los dos botones en el simulador con capturas.

## 13. Lo que queda al builder

- Cablear `OtpVerificationScreen` y el esqueleto desde el router, o subirlos a `core/` (§7).
- Los nombres exactos de rutas, keys y clases, dentro de las convenciones del repo.
- Los textos de las pantallas que el Figma no trae (venció, canal asistido, empresas, elegir
  cuenta), en tú y con el tono de la app.
- Los valores del fake (§8) y la clave de demo que simula "igual a la actual".
- El formato visual del teléfono E.164.
