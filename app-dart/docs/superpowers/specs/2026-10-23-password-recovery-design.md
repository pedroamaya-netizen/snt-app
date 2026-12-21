# Diseño — "Olvidé mi contraseña" con su flujo propio y el paso 5 real de "Olvidé mi información"

- **Fecha:** 2026-10-23.
- **Continúa a:** [2026-10-22-access-recovery-design.md](2026-10-22-access-recovery-design.md). Lo
  que este documento no cambia sigue valiendo como está allá: pantallas, esqueleto, captcha, regla de
  empresas, `AnswerFormat`, vuelta al login con `popUntil`.
- **Fuentes:**
  - API: carpetas `auth-service/recuperacion-de-clave` (nueva) y `auth-service/recuperacion-de-datos`
    de https://seniat-api-docs-documentation.vercel.app/, extraídas del HTML el 2026-10-23.
  - Código leído en `core-backend` `origin/develop` (`d2c1b48`, que incluye `167daf9` "Nuevo flujo -
    Recuperación de contraseña"): `PasswordRecoveryController`, `PasswordRecoveryServiceImpl`,
    `PasswordRecoveryOtpServiceImpl`, `PasswordResetServiceImpl`, `StrongPasswordPolicy`,
    `PasswordRecoveryPolicy`, `DefaultQuestionSelector`, `ResetCredentialsServiceImpl`,
    `messages.properties` (claves `password_recovery.*`) y `docs/PLAN_RECUPERACION_CLAVE_CONTRIBUYENTE.md`.
  - Diseño: `RecuperacionInformacion.tsx` del demo de Figma Make (carpeta hermana del repo).
  - **Desplegado en dev** (comprobado el 2026-10-23 con un token inventado):
    `POST /api/user/password-recovery/otp` y `/password` responden 400 de sesión o permiso vencido, y
    `POST /api/user/recovery/credentials` responde 400 de recuperación vencida. Ninguno da 404.
- **Restricción:** `core-backend` es solo lectura.

## 1. Por qué

"Olvidé mi contraseña" tiene todas sus pantallas, pero el último paso está simulado: espera a que
backend cierre el cambio de clave. Backend lo cerró con un flujo **aparte**,
`/api/user/password-recovery/*`, que no es el paso 5 que se esperaba:

- el código va **antes** que las preguntas, que es el orden del Figma;
- el contribuyente tiene **un solo usuario**, que nunca viaja a la app;
- el cambio de clave pide un permiso propio que vive 5 minutos;
- las reglas de la clave son otras, más fuertes.

Además, el paso 5 de la recuperación de datos (`/api/user/recovery/credentials`) ya está documentado
y desplegado. "Cambiar mi clave" desde "Olvidé mi información" sigue simulado y se puede conectar.

Ezequiel fijó la lógica de cada enlace:

- **"Olvidé mi información"** usa `recuperacion-de-datos`: muestra el usuario y permite cambiar la
  clave.
- **"Olvidé mi contraseña"** usa `recuperacion-de-clave`: solo cambia la clave. El usuario no se toca.

"Cambiar el usuario" en "Olvidé mi información" quiere decir **conocerlo**. Ningún endpoint renombra
un usuario: `credentials` solo elige a cuál de las cuentas reveladas se le fija la clave, y el
servidor comprueba que sea del contribuyente.

## 2. Objetivos, no objetivos y anti-objetivos

**Objetivos**
- "Olvidé mi contraseña" recorre `/api/user/password-recovery/*` de punta a punta, contra el servidor
  real, sin simulación.
- "Cambiar mi clave" desde "Olvidé mi información" llama a `/api/user/recovery/credentials`. Se van
  la simulación, el aviso "Simulación: …" y el "no disponible" fuera de `dev`.
- Cada camino muestra y exige **sus** reglas de clave, las que acepta su endpoint.

**No objetivos**
- Renombrar usuarios.
- Las "preguntas secretas personales" del Figma, crearlas o usarlas. El backend responde
  `source: "DEFAULT"` siempre: usa el catálogo del padrón.
- El captcha que el Figma pone en las preguntas y en la clave nueva. El backend pide captcha solo en
  el paso 1.
- Persistir los tokens entre reinicios.

**Anti-objetivos** (aunque funcione, estaría mal):
- Mostrar una clave como cambiada sin que el servidor lo haya confirmado.
- Que la checklist acepte una clave que el servidor va a rechazar, o al revés.
- Mandar un código o cambiar una clave de un contribuyente real en una prueba automática.
- Que un rechazo que la persona puede corregir la saque del flujo (clave que no cumple, código
  errado, respuesta errada con intentos restantes).

## 3. Decisiones tomadas

| # | Decisión | Quién |
|---|---|---|
| D1 | Cada enlace usa su flujo del backend (§1) | Ezequiel |
| D2 | "Olvidé mi información" muestra el usuario y cambia la clave con `credentials`; no renombra | Ezequiel |
| D3 | "Olvidé mi contraseña" vuelve al login **sin** escribir el usuario: este flujo no lo devuelve | consecuencia del contrato |
| D4 | Repositorio y notifier **propios** para el flujo de contraseña, dentro de la feature `recovery`. Comparten pantallas, `RecoveryReply`, `RecoveryRejection`, `RecoveryEnd`, documento, canal y preguntas | Claude |
| D5 | Los RIF J, G y C se siguen frenando antes del captcha en los dos flujos. El flujo nuevo sortea del mismo catálogo `PREGUNTA_USUARIO_INTERNET`, que solo tiene preguntas para las personalidades 1, 2 y 4 (plan del backend, §2.4): una empresa gastaría un código para terminar en "canal asistido" | Claude |
| D6 | Las reglas fuertes van en `core/widgets` como un tercer juego (`StrongPasswordRule` o similar) con su variante de `PasswordRulesChecklist`. La pantalla de clave nueva recibe qué juego usar | Claude |
| D7 | La pantalla de método muestra los destinos enmascarados del paso 1. Un canal sin destino (`null`) se ve deshabilitado con un texto que lo explica. Si hay uno solo, viene elegido | Claude |
| D8 | Los commits van directo en `dev`, uno o más por fase, como el resto de la recuperación | Ezequiel |
| D9 | Los dos cambios de clave son reales en **todos** los flavors. No queda barrera por ambiente: si apiq o prod no tuvieran los endpoints, falla con el error del servidor | Ezequiel |
| D10 | En "Olvidé mi contraseña", la flecha y el gesto de volver en **preguntas** y **clave nueva** no retroceden: preguntan "¿Salir de la recuperación? Tendrás que empezar de nuevo" y, si acepta, vuelven al login. El servidor no admite repetir un paso ya cumplido (§5) | Ezequiel |

## 4. El recorrido

### "Olvidé mi contraseña" (nuevo)

| # | Pantalla | Llamada | Qué ve la persona |
|---|---|---|---|
| 1 | Identificación (la de hoy) | captcha + `POST /password-recovery/identify` | Tipo de documento, número, captcha, "Buscar" |
| 2 | Método | `POST /password-recovery/otp` al tocar "Enviar código" | "Correo electrónico" con `vic********@gmail.com` y "Mensaje de texto (SMS)" con `0414*****34`. Un canal sin destino, deshabilitado |
| 3 | Código (`OtpVerificationScreen`) | `POST /password-recovery/otp/validate` con canal y código | Destino enmascarado, 6 dígitos, vencimiento, "Reenviar código" y "Cambiar método" |
| 4 | Preguntas (la de hoy) | `POST /password-recovery/answers` | Las **dos** preguntas que devolvió el paso 3, con su máscara |
| 5 | Clave nueva | `POST /password-recovery/password` | Sin tarjeta de cuenta. Nueva clave, confirmación, checklist de reglas fuertes, "Aceptar" |
| 6 | Éxito (`StepResultScreen`) | — | "Contraseña actualizada", "Volver al inicio de sesión" sin usuario escrito |

Rutas, planas como hoy: `/forgot-password`, `/channel`, `/code`, `/questions`, `/password`, `/done` y
`/ended/:end`. **Desaparece** `/forgot-password/accounts` ("Elige tu cuenta").

Detalles que fijan el comportamiento:

- **Reenviar.** Llama otra vez al paso 2 con el mismo canal. La respuesta trae `resendsLeft`. Con
  `resendsLeft == 0`, "Reenviar código" responde en la pantalla, sin llamar, que ya no se pueden pedir
  más y que use el último. El código vivo sigue valiendo.
- **Cambiar método** vuelve a la pantalla de método. Enviar por el otro canal **gasta un reenvío**: el
  servidor lo cuenta igual. Solo vale el último código.
- **Validar** manda el canal del **último** envío. La app lo guarda al enviar.
- **Espera entre envíos:** 60 s, como hoy (`resendCooldown`). El servidor manda `resendAvailableAt`;
  usarlo en vez de la constante queda al builder.
- **Preguntas.** Hay que responder exactamente las dos. Los reintentos son sobre las mismas: no se
  vuelven a pedir.
- **Clave nueva.** Se envía `password` y `passwordConfirmation`. La pantalla ya exige que coincidan,
  así que la app manda dos veces la misma. Un rechazo por reglas **no gasta** el permiso: la persona
  corrige y reintenta en la misma pantalla.
- **El permiso dura 5 minutos.** Si vence (400 "El permiso para cambiar la contraseña no es válido o
  ya venció…"), la pantalla final es "venció" con "Comenzar de nuevo".
- **Volver** (D10): en identificación, método y código, volver retrocede como hoy. En preguntas y
  clave nueva pide confirmación para salir al login, y el atrás de Android hace lo mismo (en iOS,
  `canPop: false` desactiva el deslizamiento; nota del 2026-10-24)
  (`PopScope`). "Cancelar" en el diálogo deja todo como estaba, con lo escrito.

### "Olvidé mi información" (cambia solo el paso 5)

El recorrido de hoy no cambia: identificación → preguntas → método → código → "Tus usuarios SENIAT"
→ "Cambiar mi clave" → clave nueva → éxito, que vuelve al login con el usuario escrito.

Lo que cambia:

- `ApiRecoveryRepository.resetPassword` llama a `POST /api/user/recovery/credentials`.
- La checklist sigue con `PortalPasswordRule` (8 a 10, minúsculas y dígitos, empieza por letra): es
  el `@Pattern(^[a-z][a-z0-9]{7,9}$)` de `credentials`.
- La respuesta (`{message: "recovery.success"}`, la clave sin traducir) se ignora. La pantalla de
  éxito usa su texto propio.
- Se van `passwordResetSimulated`, el rechazo `passwordResetUnavailable`, la clave de demo
  `abc12345` del repositorio real y el aviso "Simulación: …" de la pantalla de éxito, en todos los
  flavors (D9).
- Volver sigue retrocediendo como hoy: en esta recuperación el servidor admite repetir el envío del
  código (`isAtLeast`).

## 5. Contratos

Todos son POST públicos: `skipAuthFlag`, `Content-Type: application/json` y `noRetryFlag`.
Reintentar gasta un intento o manda otro código.

**`/api/user/password-recovery`**

| Paso | Body | 200 |
|---|---|---|
| `identify` | `{captchaToken, documentType: "1"\|"2", documentNumber}` | `{recoveryToken, maskedEmail, maskedPhone, expiresAt}`. Un medio que falta viene `null` |
| `otp` | `{recoveryToken, channel: "EMAIL"\|"SMS"}` | `{channel, maskedDestination, expiresAt, attemptsLeft, resendsLeft, resendAvailableAt}` |
| `otp/validate` | `{recoveryToken, channel, code}` | `{questions: [{idQuestion, questionText}], source, attemptsLeft}` |
| `answers` | `{recoveryToken, answers: [{idQuestion, answer}]}` (máx. 2) | `{passwordResetToken, expiresAt}` |
| `password` | `{passwordResetToken, password, passwordConfirmation}` | `{message}`, ya traducido |

- `documentNumber` pasa por el mismo `TaxpayerRecoveryRepository.lookup` que la recuperación de
  datos. Se aplica `wireDocumentNumber` igual: la C.I. va sin letra.
- **Cada paso exige un estado exacto de la sesión**, no "al menos" como en la recuperación de datos.
  Con el código ya validado, reenviar o validar otra vez da "no es válida o ya venció". Con las
  respuestas acertadas, el `recoveryToken` queda cerrado.
- `recoveryToken` vive 15 minutos y se cierra al acertar las preguntas. El paso 5 usa
  `passwordResetToken`, que vive 5 minutos.
- **Topes:** 1 envío + 3 reenvíos por sesión, 60 s entre envíos, 5 por hora **compartidos con la
  recuperación de datos**. 3 intentos de código por sesión (reenviar no los repone) y 3 de respuestas.
- **Destinos:** correo con los 3 primeros caracteres, 8 asteriscos y el dominio. Teléfono con
  operadora, 5 asteriscos y los 2 últimos dígitos (`0414*****34`). `displayDestination` ya los deja
  como llegan: no son E.164.
- **Reglas de la clave** (`StrongPasswordPolicy`): de 8 a 16 caracteres; solo `[A-Za-z0-9_*+-]`; al
  menos una minúscula, una mayúscula, un dígito y un especial de `_ * - +`. El servidor responde con
  la **primera** regla incumplida.

**`/api/user/recovery/credentials`**: `{recoveryToken, username, password}` →
`{message: "recovery.success"}`. `username` es una de las cuentas del paso 4.

## 6. Errores

Se reconocen por estado y texto, como hoy (`recognizeRejection`, en minúsculas y sin acentos). Los
textos de abajo son los de `messages.properties`. **Varios no los reconoce el código de hoy** y hay
que agregarlos (marcados con ✚).

| Paso | Estado | Texto (inicio) | Reacción |
|---|---|---|---|
| identify | 400 | captcha inválido o vencido | Quedarse; captcha nuevo (igual que hoy) |
| identify | 404 | ✚ "Documento no encontrado." | Quedarse con el texto |
| identify | 400 | "No hay un medio de contacto registrado…" | ✚ **Fin: canal asistido**. En identify no hay otro canal que elegir |
| otp | 400 | "La recuperación de contraseña no es válida o ya venció…" | Fin: venció |
| otp | 400 | "No hay un medio de contacto registrado…" | Quedarse; elegir el otro canal |
| otp | 429 | "Espere un momento…" | Quedarse |
| otp | 429 | "Se solicitaron demasiados códigos…" (5 por hora) | Fin: demasiados códigos |
| otp | 429 | ✚ "Ya solicitó el máximo de códigos para esta recuperación…" | Desde **método**: fin, demasiados códigos. Desde **reenviar**: quedarse, porque el último código sigue valiendo |
| otp | 503 | "El envío de códigos no está disponible…" | Fin: canal asistido |
| otp | 503 | "Error entregando el código…" | Quedarse; se puede pedir otro (no gastó envío) |
| otp | timeout | — | Quedarse: "puede que el código haya llegado" (igual que hoy) |
| otp/validate | 400 | "El código es incorrecto. Le quedan N intentos." | Quedarse |
| otp/validate | 400 | "El código venció. Solicite uno nuevo." | Quedarse; pedir otro |
| otp/validate | 400 | ✚ "El código no se envió por ese canal…" | Quedarse (no debería pasar) |
| otp/validate | 429 | "Demasiados intentos con el código…" | Fin: venció |
| otp/validate | 400 | ✚ "No es posible validar su identidad por esta vía…" | Fin: canal asistido |
| answers | 400 | ✚ "Las respuestas no son correctas. Le quedan N intentos." | Quedarse; lo escrito se conserva |
| answers | 429 | ✚ "Respuestas inválidas. La recuperación de contraseña falló…" | Fin: venció |
| answers | 400 | "La recuperación de contraseña no es válida o ya venció…" | Fin: venció |
| password | 400 | ✚ "La contraseña debe…" / "puede tener como máximo…" / "solo admite…" | Quedarse |
| password | 400 | ✚ "La contraseña y su confirmación no coinciden." | Quedarse |
| password | 400 | "La clave nueva no puede ser igual a la actual." | Quedarse |
| password | 400 | ✚ "El permiso para cambiar la contraseña no es válido o ya venció…" (masculino: hoy se busca "no es valida") | Fin: venció |
| password | 500 | ✚ "No se pudo completar el cambio de contraseña…" | Fin: canal asistido. El padrón ya tiene la clave nueva y la base nueva no: reintentar no lo arregla |
| credentials | 400 | "La clave es muy corta…" | Quedarse |
| credentials | 400 | "La clave nueva no puede ser igual a la actual." | Quedarse |
| credentials | 400 | ✚ "No se pudieron actualizar sus datos de acceso…" | Quedarse |
| credentials | 400 | ✚ "El usuario seleccionado no pertenece a este contribuyente." | Quedarse (no debería pasar) |
| credentials | 400 | "La recuperación no es válida o ya venció…" | Fin: venció |

Lo que no se reconoce sale como `RecoveryFailed` y se muestra en la misma pantalla (igual que hoy).

La pantalla final de "venció" del flujo de contraseña reinicia con captcha nuevo, como hoy.

## 7. Arquitectura

```
recovery/
  domain/
    password_recovery_repository.dart   # los 5 pasos de /password-recovery
    entities/ ...                       # inicio (token + destinos), envío del código,
                                        # permiso de cambio; se reutilizan documento,
                                        # canal y SecurityQuestion
    recovery_reply.dart                 # + los rechazos nuevos de §6
  data/
    password_recovery_api.dart          # retrofit, /api/user/password-recovery
    dtos/password_recovery_dtos.dart
    api_password_recovery_repository.dart
    fake_password_recovery_repository.dart
    recovery_api.dart                   # + credentials
    api_recovery_repository.dart        # resetPassword real
    recovery_rejections.dart            # + textos nuevos
  presentation/
    password_recovery_flow_notifier.dart  # keepAlive, sin retry
    password_recovery_flow_state.dart
```

- **El notifier de contraseña** guarda token, destinos del paso 1, último envío (canal, destino,
  vencimiento, reenvíos restantes), preguntas y permiso de cambio. Tiene `start()` y `reset()` como el
  de hoy, y `reset()` borra el permiso al salir.
- **La verificación del captcha** y el refresco después de `identify` hoy viven en
  `RecoveryFlow.identify`. Los dos notifiers los necesitan iguales: se extraen a un lugar común en
  `presentation`, no se copian.
- **`_guard`** de `ApiRecoveryRepository` (texto del cuerpo crudo, timeout, 403, contrato roto) lo
  necesitan los dos repositorios: se sube a una función de `data` compartida.
- **`RecoveryFlow`** queda solo para "Olvidé mi información". Si `mode` y `RecoveryMode.password`
  dejan de usarse ahí, se quitan. El login arranca el notifier que corresponde a cada enlace.
- **Pantallas:**
  - `RecoveryChannelScreen` recibe los destinos opcionales. Sin destinos se ve como hoy, que es lo
    que usa "Olvidé mi información".
  - `RecoveryNewPasswordScreen` recibe la cuenta como opcional y el juego de reglas.
  - `RecoveryAccountsScreen` pierde la variante "Elige tu cuenta".
- **`recovery_routes.dart`** arma dos recorridos distintos y comparte la navegación según el
  resultado (`_follow`), las pantallas finales y `_finishAtLogin`.
- Los providers de repositorio se cablean como hoy (`recovery_providers.dart`): el fake con
  `USE_FAKE_AUTH`, el real sin él.

## 8. Fake (`USE_FAKE_AUTH`)

`FakePasswordRecoveryRepository`, sin red y con los textos reales del servidor. Tiene que cubrir:

- una cédula que recorre todo con dos destinos;
- una cédula con un solo destino, para ver el canal deshabilitado;
- una cédula sin destinos (fin: canal asistido en identify);
- "Documento no encontrado" para cualquier otro documento;
- el código `123456` y dos preguntas de formatos distintos (fecha y año);
- reenvíos que se agotan (`resendsLeft` baja hasta 0);
- una clave que simula "igual a la actual".

`FakeRecoveryRepository.resetPassword` deja de simular "no disponible" y responde como
`credentials`. Los valores exactos los fija el builder y quedan en `docs/features/recovery.md`.

## 9. Avisos para backend

Van a `docs/backend-api.md`, «Recuperación de datos» y una sección nueva «Recuperación de clave»:

- **Dos políticas de clave a la vez.** `credentials` acepta 8–10 minúsculas y dígitos;
  `password-recovery/password`, 8–16 con mayúscula y especial. Quien cambia la clave por "Olvidé mi
  información" queda con una clave más débil que por "Olvidé mi contraseña". La propia doc del backend
  la marca como "decisión de negocio pendiente".
- **`credentials` responde la clave del mensaje sin traducir** (`recovery.success`); el flujo nuevo
  ya traduce.
- **El tope de 5 códigos por hora es compartido** entre los dos flujos, y pedir un código en uno
  invalida el vivo del otro en el mismo canal.
- **El despliegue en apiq y prod no se pudo comprobar** desde fuera de Venezuela. La app los llama
  igual (D9): si faltan, la primera llamada recibe el 404 del gateway, sin `message`.

## 10. Tests

- **Datos:** mapeo de cada DTO nuevo (incluidos `maskedEmail`/`maskedPhone` nulos); reconocimiento
  de **cada** texto de §6 con el texto real del servidor; repositorio (`passwordConfirmation` igual a
  `password`, canal en `validate`, 500 con mensaje, timeout del envío); `credentials` con su body; los
  fakes.
- **Dominio:** reglas fuertes (los límites de 8 y 16, cada especial admitido, `@`, `#`, `ñ` y
  acentos rechazados) y que `RecoveryRejection.end` cubra los valores nuevos.
- **Notifier de contraseña** con el repositorio mockeado: captcha, guardar el canal del último envío,
  `resendsLeft`, permiso guardado tras las respuestas, `start`/`reset` que limpian.
- **Pantallas:** método con un canal deshabilitado y con uno solo preelegido; clave nueva con reglas
  fuertes a 320 px y 160 %.
- **Rutas** (`recovery_routes_test.dart`), con la pila real hasta volver al login:
  - contraseña completa, que vuelve sin usuario;
  - contraseña con reenvíos agotados;
  - contraseña con "venció" y reinicio;
  - contraseña: volver desde preguntas y desde clave nueva pide confirmación; "Cancelar" se queda y
    "Salir" deja el login arriba;
  - información con "Cambiar mi clave" real, que vuelve con el usuario.
- **En vivo** (`test/live/`, tag `live`), solo sondas que no abren nada y no mandan códigos:
  - `password-recovery/otp`, `otp/validate` y `answers` con un token inventado → "no es válida o ya
    venció";
  - `password` con un permiso inventado → "El permiso … no es válido…";
  - `recovery/credentials` con un token inventado → "no es válida o ya venció".
- `password-recovery/identify` **no tiene sonda automática**: pide un captcha resuelto y el backend no
  tiene forma de saltarlo. Se mira una vez a mano en la fase 3 con un documento que no existe (404
  "Documento no encontrado").
- **No se cubre** el recorrido completo contra el servidor real: mandaría un código a un contribuyente
  y le cambiaría la clave. Se hace **una vez, a mano**, en la fase 3, solo si Ezequiel lo autoriza y
  con su propia cédula.

## 11. Documentación

- `docs/features/recovery.md`: endpoints de los dos flujos, el orden nuevo de "Olvidé mi
  contraseña", las dos políticas de clave, los estados y las rutas. Sale la sección «El paso 5
  simulado».
- `docs/backend-api.md`: lo de §9 y el contrato de `password-recovery`.
- La línea del spec anterior que dice "paso 5 simulado" se marca como reemplazada por este.
- El índice del `README.md` se actualiza si cambia el título o el link.

## 12. Fases

Cada fase termina con `fvm flutter analyze` en 0 issues y `make test` en verde, con la salida real,
y **se para para que Ezequiel revise**.

1. **Datos:** API, DTOs, repositorio y fake del flujo nuevo; `credentials` real en la recuperación de
   datos; `_guard` compartido; reconocimiento de los textos de §6; sus tests; las sondas en vivo.
2. **Estado y pantallas:** reglas fuertes en `core/widgets`; notifier de contraseña y captcha
   compartido; ajustes de las pantallas de método, clave nueva y cuentas; las dos rutas; el login
   arrancando cada notifier; sus tests.
3. **Cierre:** documentación de §11; recorrido de los dos botones en el simulador con el fake, con
   capturas; y, si Ezequiel lo autoriza, el recorrido real una vez contra dev con su cédula.

## 13. Lo que queda al builder

- Nombres exactos de clases, entities, rutas y keys, dentro de las convenciones del repo.
- Usar `resendAvailableAt` o la constante de 60 s para la espera de reenvío.
- Los textos que el Figma no trae: el canal deshabilitado, reenvíos agotados, el éxito sin usuario.
  En tú y con el tono de la app.
- Si `RecoveryMode` sigue existiendo o se reemplaza por dos raíces explícitas.
- Los valores del fake.
