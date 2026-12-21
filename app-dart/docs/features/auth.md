# Feature: auth

Vertical slice de referencia. Cualquier feature nueva debería verse como esta.

## Qué resuelve

Permite iniciar sesión con el **RIF de persona natural** y su clave, mantener la sesión entre
aperturas de la app, volver a entrar con biometría (ver [biometric-signin.md](biometric-signin.md)) y cerrarla. Es la puerta de entrada: sin ella
ninguna otra pantalla es alcanzable.

> **El campo de acceso es `username`, no `email`.** Desde el 2026-11-06 el login recibe V o E y 9
> dígitos, y envía `V123456789`; backend lo pasa a minúsculas, que es como asigna el usuario de las
> cuentas nuevas. El correo sigue siendo un dato del usuario —la tarjeta de identidad del Inicio lo
> muestra— pero no es con lo que se entra.

## Endpoints que consume

Contrato real del servicio `ve.gov.seniat.auth`, **verificado contra el ambiente dev** el
2026-09-22. El detalle de cada endpoint y las diferencias entre lo documentado y lo desplegado
están en [docs/backend-api.md](../backend-api.md).

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/api/captcha/token` | — | UUID en **texto plano** | Paso 1. No es JSON |
| `GET` | `/api/captcha?token=` | — | **`image/png`** | Paso 2. Es el request que genera el código en el servidor |
| `POST` | `/api/captcha` | `{ token, code }` | **booleano crudo** | Paso 3. `false` = código incorrecto, el token sigue vivo |
| `POST` | `/api/auth/signin` | `{ user, password, captchaToken?, channel: MOBILE, device? }` | `{ token }` | `device` (`{name, os, appVersion?}`, desde el 2026-11-26) declara el teléfono: ver [Dispositivo en el inicio de sesión](#dispositivo-en-el-inicio-de-sesión). `captchaToken` solo si el backend lo pidió (2026-11-23, [risk-based-captcha.md](risk-based-captcha.md)); si va, lo consume. Desde `b04216b9` (2026-11-15, rama `feat/integration-daniel`) los errores traen `code` y la app decide por él: `USER_INCORRECT_PASSWORD`/`USER_NOT_FOUND`/`DOCUMENT_INVALID` → credenciales, `INVALID_CAPTCHA`/`INVALID_TOKEN` → captcha, `REQUEST_*` → formato, `USER_ACCOUNT_LOCKED` (423, desde el 2026-11-25) → [bloqueo temporal](#bloqueo-temporal-de-signin-423); `WHITELIST_NOT_INVITED` (409) → [lista blanca](#lista-blanca-de-signin-409); `TOO_MANY_ATTEMPTS` (429) ya no llega por `signin`, y si llega sale en la alerta. Otro `code` (`USER_ACCOUNT_TYPE_NOT_ENABLED` 403, `SESSION_STORE_UNAVAILABLE` 503) sale con el texto del servicio. Desde el 2026-11-16 (`b4a0640a`) un `signin` sobre una sesión viva del mismo usuario en `MOBILE` **la revoca**; el 409 `SESSION_ALREADY_ACTIVE` ya no existe. Sin `code`, como antes: **todo error es 400** y se distingue por el texto |
| `GET` | `/api/auth/session/active?user=&channel=MOBILE` | — (público) | `{ active }` | Desde el 2026-11-16 (`5cec68e8`). Se consulta **entre** la verificación del captcha y `signin`, con el usuario tal cual va a `signin`. `false` también para un usuario inexistente. Sin reintentos: si falla (400, 503 `SESSION_STORE_UNAVAILABLE`, red, 404 de un gateway sin la ruta) se entra sin aviso. Ver [Aviso de sesión abierta](#aviso-de-sesión-abierta) |
| `GET` | `/api/auth/me` | — (Bearer) | `{ userId, username, roles[], userRif, nombreCompleto, personalidad, tipoContribuyente, indAgenteRet, empresas[], origen, origenUsername, onboarding, documentoIdentidad, … }` | Reconstruye la sesión al arrancar. **Trae la identidad del contribuyente**; `emailUsuario` puede venir como la cadena `"null"`. `onboarding: false` = falta el flujo de activación (ver [Onboarding obligatorio](#onboarding-obligatorio)). `documentoIdentidad` (pedido el 2026-10-21, todavía sin desplegar) es el número de cédula; la app guarda solo sus dígitos en `User.idNumber` y no lo imprime en los logs. Con el token opaco ([MIGRACION_TOKEN_OPACO](../../../docs/MIGRACION_TOKEN_OPACO.md)) llega enmascarado (`V-****7106`): un valor con `*` se toma como ausente y la cédula sale del RIF |
| `POST` | `/api/auth/signin/switch` | `{ rif }` (Bearer) | `{ token }` | Cambia la sesión a una empresa de `empresas`. `rif` sin guiones (`J401084400`). No se reintenta |
| `POST` | `/api/auth/signin/back` | — (Bearer) | `{ token }` | Vuelve al usuario de origen. Solo con un token de switch |
| `GET` | `/api/auth/me` (`meWith`) | — (Bearer **explícito**) | igual que `me` | Mismo endpoint, con el token nuevo **antes** de guardarlo. Va con `skipAuth` |
| `GET` | `/api/auth/session/status` | — (Bearer) | `{ idleRemaining, absoluteRemaining }` | Keep-alive del token opaco (2026-12-04): lo responde api-gateway, renueva la inactividad, no el tope de 8 h, y no rota el token. Lo llama «Seguir conectado»; la app lee las cabeceras, no el cuerpo. Ver [Vencimiento de la sesión](#vencimiento-de-la-sesión) |

Los nombres de campo no son uniformes y no es un error de transcripción: el token del captcha es
`token` en `POST /api/captcha` y `captchaToken` en `signin`.

**Errores.** Hay dos formas según quién responda: el gateway usa RFC 7807
(`{type, title, status, detail}`) y los servicios el `ErrorResponseDto`
(`{message, status, error, timestamp}`). `message` trae **todos los mensajes de validación
concatenados en una sola cadena**, no una lista por campo, así que `fieldErrors` de
`ValidationFailure` llega vacío desde este backend.

**El backend no usa 401 para credenciales incorrectas.** Responde `400` con
`Incorrect password. Please check and try again.`, en inglés y con el mismo texto tanto si la clave
no coincide como si el usuario no existe. `AuthRepositoryImpl._loginFailure` lo traduce a
`UnauthorizedFailure` con el mensaje del comp, que es el tipo que la pantalla ancla bajo "Usuario
SENIAT"; el texto del servidor queda en `cause`, para los logs. Los 400 del **captcha** se
reconocen aparte —por la palabra `captcha` o por el token enviado, que es lo único estable entre
idiomas— y viajan como error del campo `captcha`.

### Cambio de empresa: `signin-switch` / `signin-back`

> **Verificado en dev el 2026-10-08** desde la app, en emulador, con una cuenta natural que tiene
> una empresa asociada: `signin-switch` a la empresa y `signin-back` a la cuenta personal
> respondieron bien. El contrato se tomó antes del código de `core-backend` (`origin/develop`,
> 2026-10-05), porque el 2026-10-05/06 `signin` con el usuario `exicol` respondía 500.

- **`empresas`** es una fila por relación (`{razonSocial, tipoRelacion, rifRelacion,
  relacionRazonSocial}`): la misma empresa aparece como DIRECTIVO y como SOCIO, y hay personas
  naturales (V/E). La app se queda con los RIF `J`/`G`, una fila por empresa con sus relaciones
  agrupadas. En un token de switch siguen siendo las empresas del usuario **de origen**.
- **`origen` / `origenUsername`** solo vienen en un token de switch. Si están, la sesión está
  "dentro de una empresa" y hay a dónde volver.
- **Errores del switch:** 403 "La empresa seleccionada no está asociada a su usuario." (y otros
  403), 404 "La empresa seleccionada no tiene un usuario habilitado.", 500. `back` responde 400 "La
  sesión actual no proviene de un cambio de empresa." si el token no es de switch. **Ojo:**
  `mapDioException` traduce el 403 a `UnauthorizedFailure`, igual que el 401; ver Decisiones.
- **`switch` y `back` rotan el token.** Con el token opaco, el anterior da 401 en cuanto el servidor
  responde (ver «Token opaco, sin refresh»).

> **Token opaco, sin refresh (2026-12-04, `../docs/CAMBIOS_CLIENTES_WEB_MOVIL.md` y
> `../docs/MIGRACION_TOKEN_OPACO (1).md`).** El token es una cadena de unos 43 caracteres sin
> contenido: la app no la decodifica. La sesión vence tras 30 minutos sin solicitudes (cada una la
> extiende) o a las 8 horas del `signin`. **`POST /api/auth/refresh` ya no existe**, y la app dejó de
> llamarlo: hasta el 2026-12-02 renovaba el JWT antes de que venciera (`refreshAhead`,
> `jwtExpiresAt`), y eso se borró junto con `TokenRefresher` y `renewNow`.
>
> - **Un 401 cierra la sesión.** Venga de api-gateway o de auth-service (que en `/me` responde un JSON
>   simple si la cuenta se deshabilitó o la empresa se desvinculó), `AuthInterceptor` llama a
>   `forceLogout` sin distinguir la causa. Varios 401 a la vez comparten un solo cierre.
> - **La única rotación es `switch`/`back`.** El servidor invalida el token anterior al responder, y
>   la app guarda el nuevo recién en `switchIdentity`, después del `/me` de la identidad nueva.
>   `AuthNotifier.switchTo` y `back` corren dentro de `SessionController.rotatingToken`: mientras
>   dura, las requests esperan y salen con el token nuevo, y un 401 de una que salió antes espera la
>   rotación y se reintenta una vez con el guardado. Las dos requests de la rotación llevan
>   `AuthInterceptor.rotatesFlag` para no esperarse a sí mismas. Si el reintento también da 401, se
>   cierra la sesión.
> - **Si el `/me` del switch falla**, el `Error` vuelve a la pantalla, pero el token guardado ya no
>   sirve: la primera request lo descubre y cierra la sesión.
> - `TokenStore` borra la clave `auth.refresh_token` en cada `save` y `clear`: el backend nunca emitió
>   refresh token, y el Keychain sobrevive a la desinstalación.

## Vencimiento de la sesión

Fase 4 del token opaco (Ezequiel, 2026-12-04: alcance completo, cierre local con motivo y hoja
inferior). api-gateway agrega a **toda** respuesta con sesión viva —`200`, `403`, `429` o un error
del servicio— `X-Session-Idle-Remaining` y `X-Session-Absolute-Remaining`, los segundos que quedan
hasta vencer por inactividad y hasta el tope de 8 horas. Un 401 no las trae.

- **`AuthInterceptor`** se las pasa a `SessionExpiry` (`core/session/session_expiry.dart`) en
  `onResponse` y en `onError`. Solo con la sesión abierta y en requests que llevan su token: el
  `/me` de `meWith` (`skipAuth`) es de otra sesión.
- **`SessionExpiry`** las convierte en horas del reloj del teléfono (`SessionDeadlines`), desde que
  llegó la respuesta: quedan unos milisegundos tarde, nunca antes. `sessionExpiryProvider` lo vacía
  al cerrar la sesión y al cambiar de identidad (`signin-switch`/`back`): la sesión siguiente trae lo
  suyo con su primera respuesta.
- **`SessionExpiryWatcher`** (`core/widgets/`, en el `builder` de `MaterialApp`, sobre
  `SessionClosingOverlay`) mira el reloj y decide:
  - **«¿Sigues ahí?»** 2 minutos antes de vencer por inactividad: `IdleWarningSheet`, con cuenta
    regresiva, «Seguir conectado» (`GET /api/auth/session/status`) y «Cerrar sesión». No se cierra
    tocando afuera, arrastrando ni con el atrás del sistema. Se va sola con cualquier respuesta que
    renueve la sesión, no solo con su botón. Si el keep-alive falla, queda con «No pudimos mantener tu
    sesión…». **No aparece** cuando la inactividad ya está acotada por el tope
    (`SessionDeadlines.idleExtendable`): renovarla no serviría.
  - **«Tu sesión se cerrará pronto»**, aviso emergente 10 minutos antes de las 8 horas, una vez por
    sesión.
  - **Al vencer**, `SessionController.expire(motivo)` cierra la sesión sin esperar a que una request
    reciba 401, para que nadie se quede mirando datos de una sesión muerta.
  - **El motivo** de un cierre que la persona no eligió sale como aviso emergente sobre el login,
    cuando termina «Cerrando sesión»: «Tu sesión se cerró por inactividad», «Tu sesión llegó a su
    límite de 8 horas» o, ante un 401 cuya causa no se conoce, «Tu sesión terminó». El cierre
    voluntario no lleva motivo, tampoco si una request en vuelo recibe 401 mientras se cierra.
- **En segundo plano no corre nada.** Al volver a primer plano (`appForegroundProvider`) se compara el
  reloj: si ya venció, se cierra sin pedir nada a la red; si está dentro de los 2 minutos, aparece la
  hoja con lo que queda.

Se eligió un aviso emergente, no una franja en el login, porque el login tiene dos vistas (formulario
e ingreso vinculado) y el aviso se ve igual en las dos.

**Límites.** Los vencimientos viven en memoria: si el sistema mató la app, al reabrir no se sabe
cuándo vencía, y la primera request que da 401 muestra «Tu sesión terminó». El stream de avisos
(`notifications-service`) renueva la inactividad cada vez que reconecta: la app no lo distingue de
la actividad de la persona.

## Dispositivo en el inicio de sesión

Desde el 2026-11-26 (`../docs/sessions-devices-mobile.md`, backend `a2c3f0b3`) `signin` declara el
teléfono en `device`. Es lo que la persona ve en «Dispositivos y sesiones» y lo que dispara el aviso de
dispositivo nuevo, que compara nombre y sistema sin mayúsculas; la versión de la app no cuenta.

- **De dónde sale.** `DeviceIdentityService` (`core/device/`), con `device_info_plus` y
  `package_info_plus` (aprobados por Ezequiel el 2026-11-26). Nombre: en iOS el comercial
  (`modelName`, «iPhone 16 Pro»); en Android el que la persona ve en Ajustes
  (`Settings.Global.DEVICE_NAME`), o marca y modelo si no hay. Sistema con su versión mayor («iOS
  18», «Android 15»). Se lee una vez por arranque.
- **Nunca impide entrar.** Los campos van limpios como los deja el backend (sin caracteres de control
  ni invisibles, sin `|`) y recortados a 100, 50 y 20 caracteres, así que el 400 `DEVICE_INVALID` o
  `REQUEST_VALIDATION_FAILED` por el dispositivo no debería llegar. Si un plugin falla, `signin` va sin
  `device` y la sesión sale como dispositivo desconocido.
- **Solo en `signin`.** La biometría, el cierre de la recuperación y el del registro no lo mandan:
  backend no lo acepta ahí.
- Con `USE_FAKE_AUTH` el datasource falso no lo usa.

## Aviso de sesión abierta

El backend admite **una sola sesión por usuario y canal**. Entre el 2026-11-15 y el 2026-11-16 un
`signin` sobre una sesión viva respondía 409; desde `b4a0640a` (2026-11-16) **la revoca**: el
gateway rechaza con 401 todos los tokens de la anterior. Para que nadie cierre sin saberlo la
sesión de otro teléfono, backend pidió consultar antes `GET /api/auth/session/active` y avisar.

`AuthNotifier.login` recibe `confirmReplace`, que la pantalla provee con
`confirmActiveSessionReplace` (`features/auth/presentation/widgets/active_session_sheet.dart`), y
hace en orden:

1. Verifica el captcha. Un código mal escrito se corrige sin consultar ni preguntar nada.
2. Consulta `session/active` con el usuario tal cual va a `signin` (con su caja: el backend compara
   exacto).
3. Con `active: true` abre la hoja «Ya tienes una sesión abierta»: «Tu usuario tiene una sesión
   abierta en la app, en este u otro teléfono. Si continúas, esa sesión se cerrará.»
   - **Continuar** sigue a `signin` con el mismo captcha: sigue verificado y sin consumir, y
     `signin` no le revisa los 300 s.
   - **Cancelar** (o cerrar la hoja) no manda nada: el estado vuelve a como estaba, sin error, y
     se pide un captcha nuevo. Encima de otra sesión —quien opera la empresa entra sobre la de la
     empresa— se vuelve a esa sesión.
4. `signin`, como siempre.

Decisiones (Ezequiel, 2026-11-16):

- **Si la consulta falla se entra sin aviso.** Solo sirve para avisar, `signin` funciona igual, y
  un gateway que todavía no publique la ruta (staging, prod) no puede dejar a todos sin entrar.
- **El texto no dice «otro dispositivo».** La respuesta solo dice si hay sesión, no dónde: puede
  ser la de este teléfono, cerrada sin «Cerrar sesión».
- **Avisa en los dos ingresos con clave**: el login general y el del acceso de empresa / quien la
  opera, y antes de entrar con biometría (su `biometric/signin` también reemplaza la sesión móvil).
  No en `signin-switch`/`signin-back`, ni en el cierre de «Soy nuevo» (la cuenta es nueva).

`login` **devuelve si ese intento abrió la sesión**, y el router del acceso de empresa avanza con
eso. El estado no alcanza: tras cancelar encima de la sesión de la empresa queda autenticado y sin
error, y el router lo tomaba como un ingreso.

El fake (`USE_FAKE_AUTH`) responde siempre `active: false`: no ve el `logout`, y si contara las
sesiones avisaría de una ya cerrada. La hoja se ve solo contra el backend.

## Cierre de sesión (`POST /api/auth/logout`)

Borrar el token del teléfono no cierra la sesión: sigue viva en el servidor hasta que vence, le
sirve a quien tenga el token, y el siguiente ingreso del mismo usuario vería el aviso de sesión
abierta (antes del 2026-11-16, un 409). Hay que llamar a `POST /api/auth/logout` con el
JWT como `Bearer`. Responde 204 sin cuerpo, es idempotente, y un token de una sesión anterior del
mismo canal no cierra la vigente (compara el `sid`). Después del 204 el gateway rechaza con 401
todos los tokens de esa sesión, incluidos los emitidos por `refresh`, `signin-switch` y
`signin-back`; con un token de empresa cierra la sesión de quien inició con clave (`origen`).

Cómo lo hace la app:

- **`SessionController.logout()`** (y `forceLogout()`, que es lo mismo) cierra primero en el
  servidor y después borra lo local. Lo llaman todos los cierres: «Cerrar sesión» de Perfil, la
  flecha del onboarding pendiente, la salida de la recuperación, el «Iniciar sesión de nuevo» del
  Centro de notificaciones ante un 403, el `AuthInterceptor` cuando el refresh falla y `build()`
  cuando `/me` responde 401.
- El cierre es de **mejor esfuerzo**, con tope de 5 s (`SessionController.revokeTimeout`): sin red,
  la persona sale igual y la sesión queda viva en el servidor hasta que vence.
- **Mientras se cierra, la app muestra «Cerrando sesión»** (desde el 2026-11-17).
  `SessionController.isClosing` vale `true` desde que empieza el cierre de una sesión iniciada hasta
  que queda `unauthenticated` (los dos cambios llegan en un solo aviso), y `SessionClosingOverlay`
  tapa la app mientras tanto y un momento más, lo que tarda la transición al login. Antes el botón
  no respondía mientras contestaba el servidor, y después el Perfil mostraba «No pudimos cargar tu
  perfil» porque se quedaba sin identidad. El Perfil además muestra el cargador, no el error, si la
  sesión se está cerrando o ya se cerró.
- **La biometría no se toca al cerrar sesión** (desde 2026-11-24): es una llave del teléfono que
  abre una sesión nueva con un reto, no una copia del token. Ver [biometric-signin.md](biometric-signin.md).
- **`SessionController.replace()`** abre la sesión de un login (o la que entrega el cierre de un
  onboarding) y cierra en el servidor la que hubiera guardada. Es el caso del camino A de empresa,
  donde la persona entra encima de la sesión de la empresa: sin cerrarla, seguiría viva hasta
  vencer y el próximo ingreso de la empresa avisaría de una sesión abierta. Sale sin esperar. Un refresh **no** pasa por ahí:
  el token renovado es de la misma sesión.
- **`AuthNotifier._completeLogin`** cierra la sesión que `signin` ya abrió cuando no la guarda —`/me`
  falló o el camino de ingreso rechazó la cuenta—: si no, el reintento avisaría de una sesión
  abierta que nadie usa.
- La llamada la hace `authSessionRevoker` (inyectado en `core` como `SessionRevoker`, igual que
  `TokenRefresher`) por un cliente **sin** `AuthInterceptor`: un 401 del logout no puede disparar
  un refresh ni un `forceLogout`, que volvería a llamarlo.

## El flujo de captcha

Es lo que más condiciona la pantalla, y no estaba en el comp.

> Desde el 2026-10-16 el captcha vive en **`lib/core/captcha/`** (`CaptchaApi`,
> `CaptchaRepository` real y fake, `captchaProvider`, `CaptchaField`): lo usan el login y la
> verificación de identidad del onboarding, que no pueden importarse entre sí. `AuthRepository` ya
> no lo expone; `AuthNotifier.login` verifica con `captchaRepositoryProvider`.

> **Desde el 2026-11-24 solo corre si el backend pidió el captcha** (`CaptchaGate`): ver
> [risk-based-captcha.md](risk-based-captcha.md). Sin el aviso no hay campo ni desafío, y `signin` va sin token.

1. El campo pide un desafío al montarse (`Captcha`, provider `captchaProvider`).
2. Al enviar, `AuthNotifier.login` **verifica el código antes de mandar las credenciales**. Un
   código mal transcrito se resuelve ahí, sin gastar el intento de login y **sin cambiar la
   imagen**: el token sigue vivo y cambiársela a quien solo se equivocó al copiarla es hostil.
3. Recién entonces va `signin`. `signin` **consume el desafío pase lo que pase**, así que el
   notifier pide uno nuevo después de cualquier desenlace, incluido el exitoso, y la pantalla
   limpia el campo del código.

El desafío caduca a los **300 s** y es de un solo uso.

## Alta del usuario del portal (`signup`): quitada

`POST /api/auth/signup` se quitó de la app (API, DTO, repositorio y fake). Desde el 2026-11-11 el backend no
acepta personas nuevas ahí: `new-person/completion` crea la cuenta y devuelve la sesión, también cuando el
RIF ya existe sin cuenta (fila `READY_TO_REGISTER`). Ver [onboarding.md](onboarding.md).

## Modelo de datos

- **DTO** (`data/dtos/auth_dtos.dart`): `SignInRequestDto`, `SignInResponseDto`,
  `VerifyCaptchaRequestDto`, `SwitchSessionRequestDto`, `MeResponseDto` y `EmpresaDto`. Reflejan
  el JSON tal cual.
  `MeResponseDto` está **escrito a mano**, no con freezed: tiene un campo de colección (`roles`) y
  freezed 3.2.5 genera para ese caso un constructor que no compila (ver la sección de trampas de
  CLAUDE.md).
- **Entities** (`domain/entities/`): `User` (`{id, username, roles, taxpayer, links,
  hasCompletedOnboarding}`, a mano por la misma
  razón, con igualdad por valor), `UserRole` y `CaptchaChallenge`. `taxpayer` es un
  `TaxpayerIdentity` de `core/profile/`: RIF, nombre, personalidad, tipo de contribuyente y agente de
  retención; `null` si `/api/auth/me` no trae RIF. `links` es un `SessionLinks` de
  `core/profile/`: las empresas a las que se puede cambiar (`SessionCompany`) y el origen del
  switch (`SessionOrigin`), o `SessionLinks.none`.
  Ya no existe `AuthSession`: `signin` devuelve solo el JWT, así que el repositorio entrega
  `AuthTokens` y el usuario se pide aparte: con `userFor(tokens)` en el login y la biometría, **antes**
  de guardar el token, y con `currentUser()` al reabrir la app.
  `hasCompletedOnboarding` sale del claim `onboarding`; **si el campo falta vale `true`**, para que
  un ambiente con el auth-service anterior no encierre a todos en el onboarding.
- **Mapeo**: extensiones `toEntity()` / `toTokens()` en el mismo archivo de los DTO. Se invocan
  desde `AuthRepositoryImpl`.

> **La identidad del contribuyente es estado de sesión.** `authTaxpayerIdentityProvider`
> (`presentation/auth_identity_provider.dart`) la deriva de `authProvider`, y `bootstrap()` la
> inyecta en `sessionTaxpayerProvider` de `core/profile/`, igual que el `TokenRefresher`. De ahí
> sale el perfil inicial (una empresa arranca en su empresa) y el Inicio que se muestra. Solo
> `tipoContribuyente == '10'` es especial. El dato viene **solo de auth**: el perfil de
> `tax-payer` no trae el tipo de contribuyente.

> **Las empresas y el origen también son estado de sesión.** `authSessionLinksProvider` los
> publica solo con la identidad `ready`, y `bootstrap()` los inyecta en `sessionLinksProvider`.
> Los overrides viven en `appOverrides()`, una función aparte para que `bootstrap_test` pueda
> comprobar el cableado.

## Estados

`AuthNotifier` es un `AsyncNotifier<AuthState>`. Los cuatro estados se reparten entre la unión
`AuthState` y el `AsyncValue` que la envuelve, en vez de duplicarlos:

| Estado | Representación | UI |
|---|---|---|
| authenticating | `AsyncLoading` | Login: spinner en el botón, campos deshabilitados |
| unauthenticated | `AsyncData(AuthUnauthenticated())` | El guard lleva a `/login` |
| authenticated | `AsyncData(AuthAuthenticated(user))` | El guard lleva al Inicio |
| error | `AsyncError(Failure)` | Login: el 401 se ancla al campo de usuario; sin conexión va al banner |

Transiciones no obvias, y por qué:

- **`build()` solo cierra sesión ante un 401.** Ante un fallo de red o un 5xx la sesión se
  **conserva** y el error se expone. Borrar los tokens ahí expulsaría a un usuario que abrió la app
  sin conexión, mandándolo a un login que tampoco puede completar.
- **El reintento automático de providers de Riverpod 3 está desactivado** en este notifier
  (`_noAutoRetry`). El default son reintentos ilimitados ante cualquier fallo, y cada uno dispararía
  además los 3 intentos del `RetryInterceptor`. La recuperación es explícita: el botón "Reintentar".
- **`keepAlive: true`.** Con autoDispose, el instante entre que login se desmonta y home se monta
  dejaría al notifier sin oyentes: se destruiría y al reconstruirse volvería a pedir `GET /auth/me`,
  mostrando un spinner justo después de un login exitoso.

### Switch y back

`AuthNotifier.switchTo(rif)` y `back()` devuelven `Result<void>` y **no** cambian el
`AsyncValue` mientras trabajan: el estado de carga lo pinta `ProfileSwitchOverlay`, en `core`. El
orden importa, porque es lo que hace que un fallo no deje nada a medias:

1. `signin-switch` (o `signin-back`) con el token actual.
2. `GET /api/auth/me` con el token **nuevo, todavía sin guardar** (`AuthRepository.userFor`).
3. En el primer switch desde la cuenta de origen, se guarda su snapshot (`SessionOriginStore`).
   En `back`, se borra.
4. `SessionController.switchIdentity` guarda el token y, en `onPersisted`, **antes de notificar**,
   se publica el usuario nuevo.

Un `Error` en 1 o 2 no toca nada: el usuario sigue en la identidad anterior. Si `back` responde
400 (la sesión no venía de un switch), se invalida el notifier para que `/me` realinee el estado.

Cada `/me` (arranque, login, biometría, switch) completa el origen con el snapshot guardado. Si el
token no trae origen, el snapshot se borra: es residuo de otra sesión.

`AuthProfileSwitcher` es la implementación de `ProfileSwitcher` (`core/profile`) que
`bootstrap()` inyecta. Lee `authProvider.notifier` en cada llamada en vez de guardarlo, porque el
notifier se reemplaza cuando se invalida.

## Onboarding obligatorio

El claim `onboarding` (en el JWT y en `/me`, desde el 2026-10-08) es `true` cuando el documento del
contribuyente ya pasó la verificación facial de SAIME. Con `false`, la app no deja usar nada hasta
completar el flujo de activación. En una sesión de empresa (`signin-switch`) es el de la empresa.

**Quién decide qué.** Auth fija el requisito; el router lo aplica; `core` no conoce a ninguno de los
dos:

| Pieza | Qué hace |
|---|---|
| `OnboardingRequirement` (`core/session`) | `unknown` · `none` · `personal` · `company`. Solo los dos últimos retienen |
| `SessionController.onboarding` | Se fija **junto con el token**, antes de notificar, en `onAuthenticated` y `switchIdentity`; `updateOnboarding` para la sesión restaurada y para el final del flujo; `logout` lo vuelve a `unknown` |
| `AuthNotifier._onboardingOf` | `none` si el usuario lo hizo o hay marca local (en una empresa, solo con sesión de switch); si no, `company` para persona jurídica y `personal` para el resto |
| `_authenticatedDestination` (router) | Con requisito pendiente, todo destino fuera de `/activate` vuelve a la entrada del flujo; ayuda y privacidad se dejan pasar. Va antes que el alta de avisos |

**Entradas.** Persona natural: "Recuperando tu cuenta" (`/activate/natural/existing/lookup`), que
sigue al checklist. Empresa: su panel (`/activate/juridica/existing/panel`) con la razón social y el
RIF de la sesión. Se saltea el login de cada flujo porque la sesión ya está abierta. Detalle del
lado del flujo en [onboarding.md](onboarding.md#onboarding-obligatorio-desde-el-login).

Decisiones:

- **El login pide `/me` antes de guardar el token** (`userFor`). Si lo pidiera después, el router
  vería la sesión abierta sin saber el requisito, mandaría al Inicio y un instante después lo sacaría
  de ahí. De paso, un `/me` fallido ya no deja una sesión abierta sin perfil: no se guarda nada y el
  usuario reintenta desde el login. La biometría sigue el mismo orden.
- **El router arranca `authProvider`** (`ref.listen` en `goRouter`). Al reabrir la app, `/me` corre
  durante el splash y no recién cuando el Inicio pide la identidad, que lo dejaría ver un instante.
- **`unknown` no retiene a nadie.** Es el valor sin sesión, con `/me` caído y en las sesiones de
  demo de los flujos de activación. Encerrar a alguien en el onboarding porque no se pudo confirmar
  que lo hizo es peor que dejarlo pasar: el backend sigue validando.
- **Marca local al terminar** (`AppPreferences.saveOnboardingCompleted`, por RIF). El claim se
  calcula al emitir el JWT y no cambia hasta el próximo login: sin la marca, reabrir la app con el
  mismo token devolvería al onboarding a quien acaba de terminarlo. Cuando `/me` ya dice `true`, la
  marca se borra. Persiste en el almacenamiento seguro, como el resto de las preferencias.
- **En una empresa, la marca vale solo con sesión de switch** (2026-10-21; `/me` con `origen`). La
  deja el camino A para la empresa a la que se cambia la persona, que ya se identificó. Antes valía
  también para el login directo con el usuario de la empresa, y entonces, en un teléfono donde la
  empresa ya se había activado, ese login entraba al Inicio sin preguntar quién operaba. Ahora va al
  panel mientras `/me` diga `onboarding: false`.
- **Un refresh del token no toca el requisito.** `onAuthenticated` sin `onboarding` conserva el que
  había: el `AuthInterceptor` renueva el token de la misma identidad.

## Rutas

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/` | Debajo del splash "La puerta": decide el destino a los 1,4 s | — |
| `/login` | `LoginScreen` | no (con sesión, redirige al Inicio) |
| `/forgot-password/**`, `/forgot-info/**` | "Olvidé mi contraseña" y "Olvidé mi información". Ver [recovery.md](recovery.md) | no |

El login tiene dos enlaces de recuperación, como el Figma: "Olvidé mi contraseña" y "Olvidé mi
información". Cada uno arranca su flujo (`PasswordRecoveryFlow` o `RecoveryFlow`) y abre su raíz con
`push`. "Olvidé mi información" devuelve como resultado el usuario que la persona eligió, y el login
lo escribe en el campo sin guardarlo como "Recordar usuario". "Olvidé mi contraseña" devuelve `null`:
ese flujo nunca recibe el usuario.

El Inicio ya no pertenece a esta feature: vive en `features/home`. Ver
[home.md](home.md).

**Ninguna pantalla navega a mano.** El notifier cambia el estado de sesión, `SessionController`
notifica, y el `refreshListenable` de go_router re-evalúa el guard. Ese es también el camino por el
que el `AuthInterceptor` expulsa al usuario cuando el refresh falla.

## Reinstalar en iOS: almacenamiento limpio

En iOS el Keychain sobrevive a la desinstalación. Hasta el 2026-12-14, al reinstalar volvían la
sesión, el usuario recordado, las marcas de onboarding y el registro del ingreso biométrico (QA).
Android ya lo cumplía: desinstalar borra todo y `allowBackup="false"` impide restaurarlo.

`InstallGuard` (`core/storage/install_guard.dart`) corre en `bootstrap()`, solo en iOS, antes de
restaurar la sesión:

| Marcas en `DeviceFlags` (UserDefaults) | Caso | Qué hace |
|---|---|---|
| `seniatapp-instalada` | Arranque normal | Nada |
| Ninguna | Instalación nueva o reinstalación | `SecureStorage.deleteAll()` y `DeviceKeyService.deleteKey()`; pone la marca |
| Solo `seniatapp-bienvenida-vista` | Actualización desde una versión anterior | Pone la marca sin borrar: la sesión sigue |

- Si no puede leer las marcas, no borra: es mejor conservar una sesión vieja que cerrarla en cada
  arranque. Si borró y no pudo escribir la marca, el próximo arranque vuelve a borrar.
- Quien actualiza desde una versión anterior al 2026-11-20 y nunca vio la bienvenida no tiene la
  marca: tiene que iniciar sesión una vez. Es el costo aceptado (Ezequiel, 2026-12-14).
- La sesión vieja no se cierra en el servidor: el próximo `signin` la revoca (una sesión por canal).
## Situación bloqueada: cierre en la app

QA (2026-12-14): con la situación en «restricción de portal» se podía seguir usando la app. El
backend rechaza cada ingreso con una situación de `LoginEligibility` (10-18, 20, 30, 31, 40, 55).
Desde core-backend `f1302e60` (develop, 2026-12-15) también corta la sesión abierta: api-gateway
vuelve a preguntar por la situación cada 5 minutos por sesión, en las rutas de auth-service,
tax-payer y tax-declarations, y responde 401. En una sesión de empresa revisa también a la
empresa. Las cuentas migradas toman la situación del padrón y no de la copia de la base nueva.

### Marca propia (APLICACION-85, backend `a5449b25`, 2026-12-16)

| De dónde llega | Respuesta |
|---|---|
| api-gateway corta la sesión abierta | 401 `problem+json` con `type: https://seniat.gob.ve/problems/taxpayer-situation-blocked`, sin `code` |
| `me`, `signin-switch`, `signin-back` | 401 `code: TAXPAYER_SITUATION_BLOCKED` |
| `signin` y `biometric/signin` | 403 `code: TAXPAYER_SITUATION_BLOCKED`; no cuenta como intento fallido ni pide captcha |
| Cierre de onboarding pendiente y cambio de clave de la recuperación | 403 `code: TAXPAYER_SITUATION_BLOCKED` |

Lo que hace la app (`core/error/situation_blocked.dart`):

- `mapDioException` deja las dos formas en un mismo `code`, `SituationBlocked.code`, y reemplaza el
  texto del servidor (que va de usted) por «No puedes usar la app con esta cuenta. Para más
  información, comunícate con el SENIAT.», el mismo del aviso de cierre.
- `AuthInterceptor` cierra la sesión con `SessionEnd.accessRestricted` y **no** reintenta con el
  token guardado: la sesión ya quedó cerrada en el servidor. Solo la petición que corta la sesión
  trae la marca; las que salieron a la vez reciben `authentication-required` y pueden llegar
  antes. Por eso `SessionController.markAccessRestricted` cambia el motivo de un cierre
  involuntario ya en curso, sin cerrar dos veces. Un cierre voluntario no lleva aviso.
- En el login, el 403 va a la alerta (formulario y tarjeta vinculada), no a los campos como
  «Usuario o contraseña incorrectos», y no se borra la clave escrita. Con la llave del teléfono no
  se borra el comprobante guardado ni se sale de la tarjeta vinculada: la llave sigue siendo de esa
  persona.
- Los demás flujos que pueden recibir el 403 (cierre de onboarding pendiente, cambio de clave de la
  recuperación) muestran el `message` del fallo, que ya sale con el texto de la app.

**Excepción de backend:** una cuenta que solo está en el padrón (nunca entró por la base nueva)
sigue recibiendo 400 `USER_INCORRECT_PASSWORD`: el procedimiento del padrón filtra la situación
antes de comparar la clave. Para probar, usar una cuenta que ya haya entrado por la app.

### `SituationGate`, el respaldo

`SituationGate` (`core/session/situation_gate.dart`) es una defensa adicional. **El control es el del
backend**, y lo que hace la app se puede saltar:

- Lee `situation.code` de `GET /api/taxpayers/profile/me` al abrirse una sesión (ingreso o
  restaurada al arrancar) y al volver a primer plano, con el perfil pedido de nuevo y no más de una
  vez cada 5 minutos.
- Si es una de `SituationGate.blockedSituations` (la misma lista del backend), cierra con
  `SessionController.expire(SessionEnd.accessRestricted)`: revoca en el servidor y el aviso sobre
  el login dice «No puedes usar la app con esta cuenta» y «Para más información, comunícate con el
  SENIAT.». **No dice la situación**: es un control interno y no se le muestra al contribuyente
  (QA, 2026-12-07).
- Con la sesión cambiada a una empresa no revisa nada: el perfil sería el de la empresa, y a la
  empresa ya la revisa la pasarela.
- Un error del perfil, o una situación nula o no numérica, no cierra nada.
- Como su propio `profile/me` pasa por la pasarela, casi siempre llega antes la marca de arriba. El
  gate queda para cuando la pasarela no pudo revisar: si auth-service no le responde en 1 s, deja
  pasar la petición.

## Decisiones de diseño

- **«Versión 0.22.0» al pie del ingreso** (pedido de Ezequiel, 2026-11-30; el
  diseño de SeniatApp 3 no la trae). Va centrada debajo de la tarjeta «Inicia
  sesión» y en las dos vistas del teléfono vinculado: bajo los accesos rápidos
  y bajo «Desvincular este teléfono» (ver `biometric-signin.md`). Solo el
  número de la tienda, sin el build. La lee `appVersionProvider`
  (`core/device/device_providers.dart`, `package_info_plus`), que nunca falla:
  sin versión leída no se muestra nada. El texto lo arma `AppVersionLabel`.
- **Sin clases `UseCase`.** El notifier llama al repositorio directo: no hay lógica que combinar.
- **El diagnóstico de sesión nunca imprime el JWT completo.** En debug,
  `SessionController` registra una versión enmascarada junto con algoritmo,
  expiración y nombres de claims. Los valores del payload y la firma solo se
  pueden inspeccionar en memoria con un breakpoint sobre `onAuthenticated` o
  `restore`; no quedan guardados en la consola.
- **Dos instancias de `AuthApi`.** `login` y `me` van por el cliente principal; `refresh` por
  `bareDioProvider` (sin `AuthInterceptor`). No es prolijidad: `dioProvider` depende de
  `tokenRefresherProvider`, así que usar el cliente principal para el refresh sería una dependencia
  circular que Riverpod rechaza, además de habilitar recursión de refresh.
- **`login` marcado con `skipAuth`.** Si saliera con un `Authorization` vencido, un 401 de
  credenciales incorrectas dispararía un refresh y el usuario leería "sesión expirada" en vez de
  "contraseña incorrecta".
- **El fake lanza `DioException`, igual que retrofit.** Si devolviera los errores de otra forma, el
  camino de error que se ejercita en dev no sería el que corre en producción.
- **El repositorio atrapa `Object`, no solo `DioException`.** Un cambio de contrato del backend
  revienta en el `fromJson` generado con un `TypeError`, que no es `DioException`; dejarlo escapar
  sería un crash por un campo renombrado.
- **La validación local solo verifica que los campos no estén vacíos.** No hay reglas de formato
  para el usuario SENIAT: inventarlas rechazaría usuarios válidos, y la única autoridad sobre si un
  usuario existe es el backend.
- **El 401 se pinta bajo el campo de usuario, no en un banner.** Es lo que muestra la captura `1.3`
  del comp. En el contrato el 401 no pertenece a ningún campo, así que la decisión la toma la
  pantalla: si el backend manda errores por campo en `details`, esos ganan.
- **El ingreso con biometría usa una llave del dispositivo** (desde 2026-11-24): P-256 en el
  Secure Enclave o el Keystore, registrada en auth-service con la clave. Sobrevive a «Cerrar
  sesión», se invalida si cambia la biometría del teléfono, y el login general la reclama para quien
  entra con clave (D3). **La clave no se guarda nunca.** Todo en [biometric-signin.md](biometric-signin.md).
- **Ningún fallo puede quedar mudo.** La condición del banner es "hay un fallo y **ningún campo lo
  está mostrando**", no una lista de tipos excluidos. La versión anterior descartaba todo
  `ValidationFailure` dando por hecho que iba anclado a un campo vía `fieldErrors`; como este
  backend nunca manda errores por campo y además devuelve 400 para las credenciales, **cualquier
  error real se veía como un formulario que no reacciona**. Fue un bug reportado desde la app, y el
  test `ningun fallo del backend se queda mudo` lo cubre.
- **Todo error externo se puede descartar, y por eso el formulario no se traba.** `AppTextField`
  pinta el error del backend con `forceErrorText`, y mientras ese valor no sea nulo Flutter saltea
  la validación: `Form.validate()` devuelve `false` para siempre y el envío corta antes de llamar al
  repositorio. Como solo un login nuevo cambiaría el estado, el error tampoco se iba nunca —
  corregir la clave no servía de nada—. Se descarta en dos lugares: en el `onChanged` de cada campo
  (edición del usuario) y al empezar el envío, para que ningún camino futuro pueda volver a
  trabarlo. Lo cubren `corregir un campo borra el error y deja reintentar` y `reintentar sin tocar
  nada tambien reenvia`.
- **El captcha va en la tarjeta, aunque el diseño no lo trae.** El prototipo del rediseño no tiene
  captcha; cuando el backend lo pide (captcha por riesgo) va debajo de la contraseña, en **una sola fila** —imagen,
  refrescar y campo—. El error externo conserva el borde rojo del campo, pero su mensaje ocupa una
  segunda fila desde la imagen hasta el extremo del input. La imagen mide 160 × 48
  (`AppSizes.captchaImage…`) y se reduce solo para dejar al menos 96px para escribir el código.
- **El usuario recordado no es un secreto**, así que va a `AppPreferences` junto al resto de las
  preferencias, no al lado de los tokens.
- **Desde el rediseño (2026-11) el login se desplaza.** Es la "Propuesta 1 · Acceso directo" del
  Figma "Seniat - Login": encabezado azul con el logo, "SeniatApp" y el lema; después, todavía
  sobre el azul, "Activa tu cuenta", y debajo la tarjeta blanca con el formulario,
  que monta 112 px sobre el azul. Desde el diseño del 21/11 la tarjeta de la cuenta va **antes** del
  ingreso (ACC-01 de `docs/diseno-21-11-analisis.md`). Con el captcha eso no entra en un teléfono
  chico. Si sobra alto, crece por igual arriba del logo (hasta 16 px) y entre el lema y la tarjeta
  de la cuenta (hasta 40 px), y el resto queda abajo, en el fondo claro, como en el prototipo. Se fueron `LoginDensity`, `LoginHero` y la trama de fondo, y con
  ellos la regla de "el login no scrollea". Los tests de los tamaños de referencia (360×640,
  375×667, 390×844, 412×915) ahora verifican que nada desborde y que todo se alcance.
- **El login es también la bienvenida.** La tarjeta "Activa tu cuenta" hace lo que hacía
  el segundo botón de la bienvenida (`onCreateAccount` → `/activate`), y sin sesión el guard manda a
  `/login`. La ruta `/welcome` ya no existe.
- **El splash se abre sobre el login.** Desde el splash llega sin transición y `SplashDoor` lo
  destapa (ver [welcome.md](welcome.md)). Al cerrar sesión o al volver, aparece de una vez.
- **Textos del diseño, lógica de siempre.** "Usuario personal", "Contraseña", "Recordarme",
  "¿Olvidaste tu contraseña?" e "Iniciar sesión" son los del prototipo. "Olvidé mi información" no
  está en el diseño pero se conserva, junto a la otra recuperación. El enlace de biometría usa el
  texto del diseño, «Ingresar con llave de acceso».
- **El teclado no tapa los campos.** El `Scaffold` reduce el cuerpo con el teclado y el scroll lleva
  el campo enfocado a la vista; arrastrar el scroll lo cierra y tocar fuera de un campo también.
- **La tira de credenciales de demostración** va en una sola línea al principio de la tarjeta y solo
  existe en `dev`. En `dev` los campos se precargan con el usuario y la clave falsos; un usuario
  guardado los reemplaza al restaurar las preferencias.
- **El login no tiene pie de enlaces.** El prototipo v3 no lo trae: «Sin conexión» es un estado
  del propio login, y el bloqueo temporal, un aviso sobre el formulario. El pie oculto y sus rutas pendientes (`/blocked-account`,
  `/no-connection`, `/accessibility`) se borraron el 2026-11-05: sin diseño no hay pantalla ni botón.

### Login del rediseño v3 (2026-11-03)

La pantalla sigue el `login` del prototipo v3 (`SeniatApp-03-11/src/app/v3/grupos/acceso.tsx`).
Se aparta del diseño solo donde el backend lo obliga. Cada diferencia está en
`docs/redesign-v3-backend-gaps.md`:

- **Usuario (diseño del 12/11).** Se ingresa con el **usuario del SENIAT**, como en el portal web:
  campo «Usuario» con «Tu usuario del SENIAT», sin selector de letra, sin autocorrección. El RIF
  ya no es el usuario, pero `signin` sigue aceptándolo (busca la cuenta titular de ese RIF), así
  que quien lo escriba con la letra («V123456789») entra igual. Se le quitan los espacios de los
  extremos y **conserva su caja**: el diseño lo pasa a minúsculas, pero el backend lo compara exacto
  (`NOMBRE_USUARIO_INTERNET = ?`, en la base vieja y en la nueva) y una cuenta vieja con
  mayúsculas quedaría afuera. **Ningún ingreso de la app usa el RIF** (Ezequiel, 2026-11-12): el
  login, el acceso empresarial y el login de quien opera una empresa piden usuario y clave. Un
  usuario recordado o devuelto por una recuperación se escribe tal cual, pero un RIF o una cédula
  no (`LoginUsername.prefillable`): las recuperaciones todavía devuelven el RIF, y un RIF recordado
  de antes del 12/11 tampoco se precarga. `loginUserFrom`, que armaba «letra + RIF», se borró.
- **Canal.** `signin` lleva `channel: "MOBILE"` (`SignInRequestDto`). `feat/signin-rif` lo hace
  obligatorio, responde 400 sin él y lo guarda en el JWT; el backend de antes de esa rama lo ignora.
  `refresh`, `signin-switch` y `signin-back` lo conservan desde el token: no cambian en la app.
- **Captcha.** El diseño no lo muestra. Aparece debajo de la contraseña, con el foco, cuando el
  backend lo pide ([risk-based-captcha.md](risk-based-captcha.md)).
- **«Iniciar sesión»** se habilita con el usuario, la clave y, si se ve, el captcha completo. No hay mensajes de «campo vacío».
- **Rechazo de credenciales.** Se muestra «Usuario o contraseña incorrectos. Verifica e intenta
  de nuevo.» bajo el usuario, la clave se vacía y el teléfono vibra.
- **Encabezado (12/11).** Logo de 148 px, «SeniatApp» y «La llave de tu formalización aduanera y
  tributaria».
- **Tarjeta destacada (12/11).** «Activa tu cuenta» (antes «Crea o reactiva tu cuenta digital») es `FeaturedCard`: entra una
  vez subiendo 8 px cuando el splash termina de abrirse (`SplashDoor.openedOf`), su borde degradado
  respira y cada 2,8 s la cruza un reflejo; al terminar, la flecha empuja y suelta un anillo.
  Reemplaza a la luz que recorría el borde (`BorderLight`, borrado).
- **Bloqueo, solo con el 423.** Hasta el 2026-11-23 «Cuenta bloqueada» aparecía también tras cinco
  rechazos contados en el teléfono; se quitó porque afirmaba un bloqueo que el servidor no había
  hecho. Desde el 2026-11-26 sale solo con el 423 de `signin`, como aviso sobre el formulario y sin
  «Desbloquear mi cuenta»: ver [Bloqueo temporal de `signin`](#bloqueo-temporal-de-signin-423).
- **Sin conexión.** Un `NetworkFailure` muestra la vista «Sin conexión». «Reintentar conexión»
  vuelve al formulario: conserva el RIF y vacía la clave y el captcha.
- **«Ingresar con llave de acceso»** es el ingreso con biometría, en un enlace pequeño. Solo aparece
  si este teléfono tiene la biometría activa y el sistema la puede pedir; al abrir la app, el aviso
  sale solo una vez por arranque.
- **«Recuperar mis datos»** abre por ahora la recuperación real de «Olvidé mi información». El
  proceso de 6 pasos del diseño se porta con los demás flujos.

### Bloqueo temporal de `signin` (423)

auth-service bloquea un usuario 5 minutos tras la 4.ª clave errada seguida, cada una dentro de los
15 minutos de la anterior (`d539c8d7`…`3d98c724`, develop, 2026-11-25; guía en
`../docs/2026-11-25-bloqueo-temporal-signin.md`). Ese 4.º intento y cualquiera durante el bloqueo,
**aun con la clave correcta**, responden 423 `USER_ACCOUNT_LOCKED` con `Retry-After` (segundos) y
`retryAvailableAt`. No hay desbloqueo anticipado: ni por código ni por recuperación de clave. La
biometría, `refresh` y `signin-switch` no se bloquean.

- **Mapeo.** `mapDioException` lleva el 423 (y el 429) a `RateLimitedFailure` con `retryAfter`:
  primero `Retry-After`, que es relativo y no depende de la hora del teléfono; si falta o no es un
  entero positivo, `retryAvailableAt`. `_loginFailure` reemplaza el texto del servidor —en usted y
  con minutos fijos— por `SignInLockoutCodes.message`, y si no vino ninguna espera legible, usa 5
  minutos.
- **Estado.** `SignInLockout` (`core/session/sign_in_lockout.dart`, `keepAlive`) guarda el usuario
  y la hora de fin. Lo pone `AuthNotifier.login` con el 423 y lo quita un ingreso exitoso o el
  timer. Vive aparte del error del notifier, que se descarta al editar un campo o al volver de
  «Olvidé mi contraseña», mientras el bloqueo sigue. Lo que falta se calcula contra la hora de fin
  (`signInClockProvider`), no restando segundos: en iOS los timers se suspenden en segundo plano,
  y los de Dart usan un reloj que no avanza con el teléfono dormido. Por eso el timer puede llegar
  tarde: cuando la cuenta del aviso llega a cero, llama a `SignInLockout.expireIfDue()`, que quita
  el bloqueo vencido y las pantallas vuelven a habilitar el envío ahí mismo.
- **Por usuario, con su caja.** El backend cuenta el usuario tal como se escribió (`exicol` y
  `EXICOL` son contadores distintos), y la app lo compara igual: escribir otro usuario habilita el
  envío y oculta el aviso.
- **Pantalla (decisión de Ezequiel, 2026-11-26).** Un aviso sobre el formulario
  (`SignInLockBanner`, en `core/widgets/`; desde el 2026-12-08 la cuenta regresiva vive en
  `LockCountdownBanner`, que comparte con el freno de la clave actual), con texto propio en tuteo y cuenta regresiva: «Cuenta
  bloqueada temporalmente. Hubo demasiados intentos fallidos. Podrás intentar de nuevo en 4:32.».
  «Iniciar sesión» queda deshabilitado hasta que llegue a cero. El lector de pantalla oye el
  tiempo en minutos («en 5 minutos»): el aviso es una región viva, y con los segundos se
  anunciaría cada segundo. No es pantalla completa para no
  esconder la llave de acceso, que sigue disponible, ni lo escrito. Va igual en los tres ingresos
  de `OnboardingLoginScreen` (persona, empresa y el de «Soy nuevo» tras crear la cuenta).
- **Captcha.** El 423 no trae `captchaRequired`. El desafío se renueva tras el `signin`, como con
  cualquier error, y `CaptchaGate` sigue encendido por el aviso anterior: al vencer el bloqueo puede
  seguir pidiéndose. Ese desafío vive 300 s, lo mismo que el bloqueo, así que al vencer
  `AuthNotifier` pide otro (no cuando lo borra un ingreso exitoso): si no, el primer intento
  fallaría por «captcha vencido».

### Lista blanca de `signin` (409)

auth-service puede limitar el ingreso a una lista de usuarios invitados (rama `feat/white-list`,
`seniat.whitelist.enabled`, encendida solo en onprem-prod). A quien no está en la lista, `signin`
le responde 409 `WHITELIST_NOT_INVITED` («No está autorizado para usar el ambiente. Espere la
invitación.») **después de verificar la clave**. El intento se cuenta como correcto, así que no suma
al [bloqueo](#bloqueo-temporal-de-signin-423) ni al captcha por riesgo. La llave del teléfono y
`signin-switch` no consultan la lista. `POST /api/auth/whitelist/check` existe, pero la app no lo
usa: el `signin` ya da la respuesta.

- **Mapeo.** `_loginFailure` lo lleva a `UnknownFailure` con `AuthRepositoryImpl.notInvitedMessage`,
  un texto propio en tuteo: «Tu cuenta todavía no tiene acceso a SeniatApp. Podrás entrar cuando
  recibas la invitación.». El del servicio dice «ambiente», que es jerga interna, y va en usted.
- **Pantalla.** No es una credencial errada, así que no se ancla bajo el usuario. Sale en la
  alerta sobre el formulario, igual en el ingreso con formulario y en el vinculado con contraseña.
- **Pendiente.** Si la lista se enciende en producción, y cómo llega la invitación, es la pregunta
  APLICACION-81 en Plane.

### Por qué `/me` va antes de guardar el token

El spec preveía guardar el token y después pedir `/me`, con un estado de error si este fallaba.
Pedirlo antes, con el header explícito y `skipAuth`, es más simple y más seguro: si falla no se
guardó nada, y un 401 de ese `/me` no dispara la expulsión del `AuthInterceptor`. Nació en el switch
y desde el 2026-10-08 lo usan también el login y la biometría, por el onboarding obligatorio.

### El `gate` del login

`AuthNotifier.login` acepta un `LoginGate` opcional: recibe la cuenta tal como la devolvió `/me` y
su requisito de onboarding, y devuelve el `Failure` a mostrar si la rechaza. Corre en el mismo hueco
que hace que `/me` vaya antes de guardar el token, así que una cuenta rechazada **no deja nada**: ni
sesión, ni usuario recordado, ni reclamo de la biometría. El login general no pasa ninguno. Lo usan dos
pantallas del onboarding de empresa:

- el acceso empresarial, para no aceptar a una persona natural con su onboarding pendiente (le
  alcanza el requisito);
- el login de quien opera la empresa en el camino A, que necesita la cuenta: compara su RIF con la
  cédula escrita en el panel y busca la empresa en su `empresas` (`CompanyOperatorCheck`, en
  onboarding).

### Login con otra sesión abierta

El login de quien opera la empresa corre **con la sesión de la empresa abierta**, y eso no pasaba en
ningún otro lado. Dos cosas que funcionaban sin sesión dejaron de alcanzar:

- **Un `AsyncError` de Riverpod 3 conserva el valor anterior** (`copyWithPrevious`). Tras un login
  fallido, `authProvider.value` sigue siendo la empresa autenticada, así que mirar solo el valor
  para decidir si se entró hace avanzar a la pantalla con un login rechazado. `OnboardingFlowLogin`
  mira además `hasError`. Hay un test que lo cubre, verificado por mutación.
- **`dismissError` no borraba nada con sesión abierta**, porque ahí el error venía siempre de
  `build()` (falta el perfil). El error de un login fallido quedaba pintado para siempre, y con
  `forceErrorText` el formulario no volvía a enviar. Ahora `login` recuerda la sesión que había al
  empezar (`_sessionBeforeLogin`) y `dismissError` vuelve a ella; un error de `build()` se sigue
  dejando como está.

Un login rechazado deja la sesión de la empresa intacta: token, usuario recordado y bundle. Uno
aceptado la reemplaza por la de la persona.

### Por qué existe el snapshot del origen

`/api/auth/me` en modo empresa solo trae `origenUsername`. Sin guardar el nombre al hacer el
switch, el botón "Volver a…" no tendría qué decir, sobre todo después de reabrir la app. Se guarda
en el almacenamiento seguro bajo `auth.session_origin`, y `SessionController.logout()` lo borra
junto con el token. Si falta, porque el switch se hizo desde otro cliente, el rótulo cae en
"Mi cuenta (usuario)".

### El 403 no es un 401

`mapDioException` traduce el 403 a `UnauthorizedFailure`, el mismo tipo que el 401. Por eso
`ProfileSwitchNotifier` no cierra el aviso en silencio por el **tipo**: lo hace solo si además la
sesión ya quedó `unauthenticated`, que es lo que pasa con un 401 (el `AuthInterceptor` hace
`forceLogout` antes de propagar). Un 403 de "empresa no asociada" deja la sesión viva y se muestra.

### La biometría es de la persona

La llave del teléfono es de la cuenta personal: entrar con ella abre la sesión de la persona, y la
empresa se elige después. Con una sesión de `signin-switch` no se activa ni se consulta (403
`BIOMETRIC_SWITCHED_SESSION`).

## Fuera de alcance

- **Registro y cambio de contraseña con sesión.** No hay endpoints acordados. La recuperación sin
  sesión está en [recovery.md](recovery.md).
- **Refresh.** No existe desde el 2026-12-04; la sesión se renueva con cualquier request o con
  «Seguir conectado».
- **Roles y permisos.** La validación es responsabilidad del backend (ver README).
- **El ingreso con biometría** vive en `core/biometric/` porque lo usan cuatro features: ver
  [biometric-signin.md](biometric-signin.md).
- **Bloqueo por intentos fallidos.** Es responsabilidad del backend; la app solo lo muestra con el
  423 y no cuenta rechazos (ver arriba). El desbloqueo por correo o teléfono no existe (B-29).

## Tests

| Archivo | Cubre |
|---|---|
| `test/features/auth/data/auth_repository_impl_test.dart` | El captcha se pide en orden (token → imagen); normalización del código a mayúsculas; `false` es `Success`, no `Error`; mapeo DTO→entity y de rol desconocido; **el 400 de credenciales se traduce y el del captcha no se confunde con él**; 404-del-gateway/5xx/red → `Failure`; un `TypeError` por cambio de contrato no crashea |
| `test/features/auth/data/fake_auth_remote_data_source_test.dart` | El par de demostración, la tolerancia a mayúsculas y espacios, el mismo 401 para usuario inexistente y clave incorrecta, que la imagen del captcha sea un PNG, respuesta tras reinicio del proceso, y que el usuario pendiente esté asociado a la empresa pendiente |
| `test/features/auth/presentation/auth_notifier_test.dart` | `build` con y sin sesión; 401 cierra sesión pero red/5xx **no**; el orden captcha→credenciales; que un código incorrecto no gaste el desafío ni el intento; que el desafío se renueve tras cualquier `signin`; login OK y fallido; "Recordar usuario" en sus tres caminos; los desenlaces del ingreso con biometría; loading; logout, que cierra en el servidor y conserva la biometría; que un login que no se guarda (`/me` falló o el gate rechazó) cierre la sesión que abrió `signin`, y que un login encima de la sesión de la empresa cierre la de la empresa |
| `test/core/error/error_mapper_test.dart` (423) | El 423 y el 429 dan `RateLimitedFailure` con `retryAfter` de `Retry-After`; una cabecera inválida (`0`, negativa, texto, fecha HTTP) cae a `retryAvailableAt`; uno pasado o ilegible da `null` |
| `test/features/auth/data/auth_repository_impl_test.dart` (423) | `USER_ACCOUNT_LOCKED` sale con el texto propio, sin `captchaRequired`, y con 5 minutos si no vino espera |
| `test/core/session/sign_in_lockout_test.dart` | Usuario y fin del bloqueo, distingue mayúsculas, vence con el timer, lo que falta se calcula contra la hora de fin aunque el timer no haya corrido, `expireIfDue` lo quita con el timer atrasado, un bloqueo nuevo reemplaza al anterior y `clear` cancela el timer |
| `test/features/auth/presentation/auth_notifier_test.dart` (bloqueo) | El 423 bloquea al usuario escrito, un 429 sin el código no, un ingreso exitoso limpia sin pedir otro captcha, el captcha se renueva tras el 423 y otra vez al vencer |
| `test/core/widgets/sign_in_lock_banner_test.dart` | Título, texto y cuenta regresiva (`4:32`, `0:07`, nunca bajo `0:00`) que avanza con el reloj; el lector de pantalla lo oye en minutos |
| `test/features/auth/presentation/login_screen_test.dart` (bloqueo) | El aviso va sobre el formulario y deshabilita el envío; la llave de acceso sigue habilitada; otro usuario no queda bloqueado; al vencer vuelve el envío sin el error del 423, también con el timer atrasado; sobrevive a «Olvidé mi contraseña»; un 429 genérico va a la alerta |
| `test/features/onboarding/presentation/existing_person_v3_test.dart` y `test/core/router/app_router_test.dart` (bloqueo) | El login del onboarding muestra el aviso solo para el usuario escrito, y la ruta lo pinta con un 423 sin repetir su texto |
| `test/live/auth_api_live_test.dart` | **Contra el backend real** (`--tags live`, fuera de `make test`): que los tipos de respuesta declarados —texto plano, PNG, booleano crudo— sean los que el servidor manda, y que los bodies se serialicen bien |
| `test/features/auth/presentation/login_screen_test.dart` | Los cuatro estados del comp, el ícono del error, el trim del usuario, **que ningún fallo del backend quede mudo** y que el de credenciales vaya anclado bajo el campo de usuario, el captcha obligatorio, el banner de demo solo con las ayudas activas, la biometría (aviso una vez por arranque, enlace, llave revocada), la versión bajo la tarjeta y en el ingreso vinculado (y nada si no se leyó), **que no aparezca scroll en 360×640, 375×667, 390×844 y 412×915**, que cada campo enfocado quede sobre el teclado, y 320px al 160% |
| `test/features/auth/data/session_active_api_test.dart` | La consulta sale por `GET /api/auth/session/active` con `user` (con su caja) y `channel=MOBILE`, sin token y sin reintentos; el DTO lee `active`; el fake responde siempre `false` |
| `test/features/auth/presentation/auth_notifier_test.dart` (sesión abierta) | Sin sesión entra sin preguntar; el orden captcha → `session/active` → `signin`; «Continuar» entra con el mismo captcha; «Cancelar» no manda `signin`, no deja error, cambia el captcha y encima de otra sesión vuelve a ella; loading mientras la hoja está abierta; una consulta caída entra sin preguntar; un captcha mal escrito no consulta; sin `confirmReplace` no se consulta; `login` devuelve si abrió la sesión |
| `test/features/auth/presentation/active_session_sheet_test.dart` | La hoja responde `true`/`false` (también con la X), no dice «otro dispositivo», y en 320×568 con texto al 160 % se lee y se responde |
| `test/features/auth/presentation/login_screen_test.dart` (sesión abierta) | El aviso sale antes de mandar las credenciales; «Continuar» entra; «Cancelar» y tocar afuera vuelven al formulario sin error y sin el captcha escrito |
| `test/core/router/app_router_test.dart` (quien opera la empresa) | Con la sesión de la persona abierta avisa; «Cancelar» deja la sesión de la empresa y no avanza; «Continuar» entra |
| `test/features/auth/data/me_response_dto_test.dart` | El claim `empresas` filtrado a J/G y agrupado; el origen de un token de switch; basura en `empresas` u `origen` no rompe el parseo; `onboarding` `true`/`false`/ausente, sin confundirlo con el de `empresas`; `documentoIdentidad` como texto, número, con letra o puntos, ausente, `"null"` o enmascarado (queda `null`), y fuera del `toString` |
| `test/features/auth/data/auth_repository_impl_test.dart` (switch) | `switchTo` manda el RIF crudo; conserva el mensaje del 403; `back`; `userFor` pide `/me` con el token dado |
| `test/features/auth/presentation/auth_notifier_test.dart` (switch) | Switch exitoso (token, snapshot, usuario); **el usuario nuevo ya está publicado cuando la sesión notifica**; 403 y `/me` fallido no tocan nada; `back` borra el snapshot; reapertura con y sin snapshot; snapshot viejo borrado |
| `test/features/auth/presentation/auth_identity_provider_test.dart` | `authSessionLinks` solo con identidad `ready` |
| `test/bootstrap_test.dart` | `appOverrides()` cablea `AuthProfileSwitcher` |
| `test/core/router/app_router_test.dart` | Guard: login/logout mueven al usuario sin navegación manual. **Onboarding obligatorio:** el login lleva a "Recuperando tu cuenta", el Inicio rebota y la ayuda no, va antes que el alta de avisos, `unknown` no desvía, la búsqueda pasa al checklist y su flecha cierra sesión, la pantalla final deja la marca y libera el Inicio, una empresa va a su panel con nombre y RIF, y reabrir la app con el perfil restaurado también desvía |
| `test/features/auth/presentation/auth_notifier_test.dart` (onboarding) | Natural → `personal`, jurídica → `company`, hecho → `none`; la marca local gana sobre el token viejo y se borra cuando el backend confirma; en una empresa vale con sesión de switch y no en el login directo (verificado por mutación); restaurar, biometría y switch fijan el requisito; **el perfil se pide antes de guardar el token** y si falla no se guarda nada |
| `test/features/auth/presentation/auth_notifier_test.dart` (gate) | El `gate` recibe la cuenta y su requisito; si rechaza no se abre sesión ni se guarda token, usuario recordado ni se toca la biometría; si acepta, el login sigue igual |
| `test/features/auth/presentation/auth_notifier_test.dart` (con otra sesión abierta) | Un login rechazado no toca la sesión abierta (token, requisito, usuario recordado, bundle); su error se puede descartar y vuelve a esa sesión; uno aceptado la reemplaza |
| `test/core/session/session_controller_test.dart` (cierre en el servidor) | `logout` y `forceLogout` llaman al revocador con el token guardado; un revocador que falla o lanza no impide salir; sin token no se llama; `replace` cierra la anterior y no la nueva, sin sesión previa no cierra nada, y un refresh no cierra |
| `test/core/session/session_expiry_test.dart` | Las cabeceras pasan a horas del reloj; sin las dos, vacías, negativas o con decimales no cambia nada; lo mismo no avisa dos veces; un `Idle` mayor que el `Absolute` se acota; `idleExtendable` y el motivo cerca del tope; `sessionExpiryProvider` vacía los vencimientos al cerrar y al cambiar de identidad |
| `test/core/network/auth_interceptor_test.dart` (tiempo restante) | Se registra de un 200 y de un 403; no de una request `skipAuth` ni de una respuesta que llega con la sesión ya cerrada |
| `test/core/session/session_controller_test.dart` (motivo del cierre) | `expire` cierra y deja el motivo; `takeLastEnd` lo entrega una vez; un 401 deja «terminó»; un 401 durante el vencimiento conserva el del reloj; el cierre voluntario no lleva motivo ni con un 401 en vuelo; sin sesión no se fija; un ingreso nuevo lo borra |
| `test/core/widgets/session_expiry_watcher_test.dart` | La hoja a los 28 minutos y no antes; «Seguir conectado» renueva y la cierra; un keep-alive fallido deja el error; otra actividad la cierra; el atrás no; «Cerrar sesión» sin motivo; al vencer cierra con «inactividad»; cerca del tope, un aviso único, sin hoja y con «límite de 8 horas»; en segundo plano no cierra y al volver tarde cierra de inmediato; al volver dentro de los 2 minutos, la hoja; un 401 dice «terminó»; sin cabeceras no programa nada. Verificado por mutación |
| `test/core/widgets/idle_warning_sheet_test.dart` | La hoja con el error en 320 px al 160 % |
| `test/core/session/session_controller_test.dart` (onboarding) | Se fija antes de notificar; un refresh no lo borra; `updateOnboarding` notifica solo si cambia y sin sesión no hace nada; el switch lo reemplaza; `logout` lo vuelve a `unknown` |
| `test/core/preferences/app_preferences_test.dart` (onboarding) | La marca sobrevive a una instancia nueva, se borra sin tocar las demás y no notifica |

**Qué NO cubren:** el diálogo biométrico del sistema, que solo se puede verificar en un
dispositivo, y un login completo de punta a punta contra dev —requiere leer un captcha, que es
precisamente lo que no se puede automatizar—.

**Verificación manual del onboarding obligatorio** (2026-10-08, emulador Android, backend dev):
login real de una cuenta natural con el claim forzado a `false` en el parseo (parche local, no
versionado) → "Recuperando tu cuenta" → checklist; cerrar y reabrir la app → otra vez el checklist;
su flecha → login sin sesión. Sin el parche (`true` real) → alta de avisos → Inicio. Switch a
su empresa, que el backend informa con `false` → panel de la empresa con razón social y RIF reales;
su flecha → `signin-back` y vuelta al Inicio personal.

## Cómo probarlo sin backend

```bash
make run-dev     # USE_FAKE_AUTH: true en config/dev.json
```

`config/dev.json` viene apuntado al ambiente dev real con `USE_FAKE_AUTH: false`. Para trabajar sin
backend hay que ponerlo en `true`.

Con el fake: RIF **`V 123456783`** y clave **`Seniat2025*`**, los del prototipo.
Con **`V 100000002`** y la misma clave se entra a una cuenta con `onboarding: false`, para
recorrer el desvío obligatorio al flujo de activación. **`jpendiente000000022`**, con la misma clave,
es una empresa con `onboarding: false`: la que usa el acceso empresarial del onboarding.
`V 100000002` es además accionista de esa empresa: en el panel se escribe su cédula,
**V-00000001**, y se entra con ella como quien la opera. (Tras reiniciar el proceso el fake vuelve a la
cuenta demo, que ya hizo el onboarding: es la misma limitación que con la empresa.) En
el flavor `dev` la pantalla los precarga y, cuando el alto disponible lo permite, también los
recuerda en un recuadro azul. Cualquier otra combinación devuelve el mismo 401 que el backend real,
con el mensaje del diseño.

**El captcha del fake acepta cualquier código** salvo el vacío, y su imagen es un patrón de relleno:
dibujar un código legible exigiría una fuente y un rasterizador, y lo que interesa ejercitar en dev
es el recorrido de la pantalla —pedir desafío, escribir algo, reintentar—, no la lectura.
