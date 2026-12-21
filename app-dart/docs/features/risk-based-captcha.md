# Feature: Captcha por riesgo

## Que resuelve

El captcha deja de ser un paso fijo. El backend lo pide solo cuando ve intentos repetidos sin
completar, y la app lo muestra desde ese momento en los flujos que lo comparten.

## Endpoints que consume

Contrato de backend: `docs/2026-11-23-captcha-por-riesgo.md` (raíz del proyecto SENIAT), en
`auth-service` `develop` desde `445ffcca`, y `docs/2026-11-24-captcha-por-riesgo-restantes.md` para
los endpoints restantes (`develop` desde `d01e57da`).

| Metodo | Path | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `/api/auth/signin` | `captchaToken` opcional | sin cambios | Cuenta por usuario e IP |
| `POST` | `/api/user/password-recovery/identify` | `captchaToken` opcional | sin cambios | Cuenta por usuario e IP |
| `POST` | `/api/onboarding/process` | `captchaToken` opcional | sin cambios | Cuenta por cédula e IP |
| `POST` | `/api/onboarding/process/new-person` | `captchaToken` opcional | sin cambios | Cuenta por cédula e IP |
| `POST` | `/api/recovery/open` | `captchaToken` opcional | sin cambios | Desde el 2026-11-24. Cuenta por cédula (la misma de las aperturas del onboarding) e IP; fijar la clave al final borra el contador de la cédula |

Sin captcha, `captchaToken` no viaja (ni como `null`). Los dos primeros intentos pasan. Errores que
la app reconoce, siempre por `code` o por el campo, nunca por el texto:

| Señal | Qué hace la app |
|---|---|
| `captchaRequired: true` en cualquier error | Muestra su error de siempre y enciende `CaptchaGate` |
| `400 CAPTCHA_REQUIRED` | Enciende `CaptchaGate`; «Por seguridad, completa el código de verificación para continuar.» No cuenta como intento |
| `503 CAPTCHA_RISK_UNAVAILABLE` | «No pudimos verificar la seguridad de tu solicitud…». El captcha enviado no se gastó: no se renueva |
| `503 CAPTCHA_UNAVAILABLE` | El error de siempre. El captcha enviado no se gastó: no se renueva |

Los demás de la doc del 2026-11-24 no los usa la app: `/api/user/recovery/identify`,
`/api/user/questions`, `/api/user/validate-answers` y `/api/iva/retenciones/validation`.
`POST /api/onboarding/session` tampoco: la apertura se borró del código el 2026-11-26 porque ninguna
pantalla la llamaba (el token de la sesión llega del proceso).

Verificado contra dev el 2026-11-24: `signin` (fallo, aviso en el segundo, `CAPTCHA_REQUIRED` en el
tercero), `identify` y `process` con `captchaRequired`, el rechazo de `identify` por la IP, y que
`recovery/open` todavía lo pedía siempre (antes de `d01e57da`). El gateway deja pasar
`captchaRequired`. **`recovery/open` por riesgo no se probó en vivo** (2026-11-26). **`process/new-person` no
se llamó en vivo:** abriría un proceso.

## Modelo de datos

- **`Failure.captchaRequired`** (`core/error`): lo lee `mapDioException`. Quien reescribe el texto de
  un fallo tiene que conservarlo: `AuthRepositoryImpl._loginFailure`, `ProcessErrors.failureOf`.
- **`RecoveryReply.captchaRequired`** (dominio de recovery): lo arma `guardRecoveryCall` y lo conserva
  `ApiReactivationRepository._map`. `CAPTCHA_REQUIRED` es `RecoveryRejection.captchaRequired`.
- **`RiskCaptcha`** (`core/captcha/captcha_gate.dart`): los `code`, los textos y `keepsToken`.
- **DTO:** `captchaToken` con `includeIfNull: false` en `SignInRequestDto`, `IdentifyRequestDto` y
  `OpenProcessRequestDto`; `openProcessBody` lo omite.

## Estados

`CaptchaGate` (`captchaGateProvider`, `keepAlive`) es un `bool`.

| Estado | UI | Transiciones |
|---|---|---|
| `false` | Sin captcha. El botón no lo espera | Un error lo pide → `true` |
| `true` | El captcha aparece y toma el foco. El error del intento queda donde estaba | 15 minutos desde el último aviso → `false` |

## Rutas

No agrega. Lo muestran: login, login de empresa y de quien la opera, `/forgot-password`, la cédula
de «Soy nuevo», la cédula de la reactivación y, desde el 2026-11-26, la de «Recuperar mis datos».

## Decisiones de diseno

- **Un solo aviso para todos los flujos** (Ezequiel, 2026-11-24): el contador por IP del backend es
  uno solo. Con un aviso por pantalla, quien falló en el login vería un rechazo de más en «Olvidé mi
  contraseña».
- **15 minutos desde el último aviso**, en memoria. La ventana del backend arranca en el primer
  intento, así que esto la cubre; a lo sumo el captcha se ve unos minutos de más.
- **Un éxito no lo apaga:** los fallos contados para la IP siguen contando.
- **Se sigue verificando con `POST /api/captcha` antes de enviar:** un error al transcribir no gasta
  el token ni suma un intento.
- **Sin compatibilidad con el backend anterior** (Ezequiel, 2026-11-24): contra un ambiente sin este
  cambio, el login sin captcha falla.
- **Ningún texto nombra un captcha que no se ve:** `expiredText`, el respaldo de la sesión de empresa
  y el diálogo de salida.

## Fuera de alcance

- Hasta el 2026-11-26, `recovery/open`: backend no lo había incluido y la app lo pedía siempre.
  Entró con `d01e57da` (Ezequiel, 2026-11-26: «Recuperar mis datos» pasa a captcha por riesgo).
- Los fakes de apertura de proceso: nunca fallan, así que no simulan el pedido. `SimulatedCaptchaRisk`
  lo simula en el login y en «Olvidé mi contraseña», sin ventana ni contador por IP.

## Tests

- `captcha_gate_test.dart`, `simulated_captcha_risk_test.dart`, y los grupos «captcha por riesgo
  (2026-11-23)» de los repositorios, notifiers y pantallas.
- Los recorridos que escriben el captcha arrancan con `CaptchaGateOn` (`test/support`).
- `test/live/risk_captcha_live_test.dart`, contra dev y con usuarios inexistentes. Deja el contador
  de la IP encendido 15 minutos.
- **No cubren:** la expiración real del backend, ni `process` y `process/new-person` en vivo desde la
  app. En el simulador solo se recorrió el login.
