# Feature: Tres intentos por código de contacto

## Que resuelve

Quien se equivoca al escribir el código de su correo o teléfono puede corregirlo sin pedir otro. Antes
el primer error lo gastaba. Cierra ACC-17 de [diseno-21-11-analisis.md](../diseno-21-11-analisis.md).

## Endpoints que consume

Contrato de backend: `docs/2026-11-23-otp-tres-intentos.md` (raíz del proyecto SENIAT), en
`auth-service` `develop` desde `9be80ef9`.

| Metodo | Path | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `/api/onboarding/contacts/otp` | sin cambios | `attemptsLeft` pasa de 1 a 3 | «Soy nuevo», reactivación, onboarding pendiente y contactos de la activación de empresa |
| `POST` | `/api/onboarding/contacts/otp/validate` | sin cambios | sin cambios | Errores abajo |
| `POST` | `/api/recovery/contacts/otp` | sin cambios | `attemptsLeft` 3 | «Recuperar mis datos» |
| `POST` | `/api/recovery/contacts/otp/validate` | sin cambios | sin cambios | Errores abajo |

| Respuesta | Qué hace la app |
|---|---|
| `400 OTP_INVALID`, `remainingAttempts` 2 o 1 | Conserva el `verificationId`, vacía las casillas, devuelve el foco y dice cuántos quedan |
| `400 OTP_INVALID`, `remainingAttempts` 0 | Descarta el código. Casillas y «Verificar» deshabilitados hasta reenviar |
| `400 OTP_INVALID` sin `remainingAttempts` | Deja reintentar sin decir cuántos quedan. Si el código ya no sirve, lo dice el servidor |
| `400 OTP_EXPIRED` y los demás 400 | Descarta el código |
| `503 OTP_ATTEMPTS_UNAVAILABLE` | Conserva el código: no se comparó ni gastó un intento |
| Sin red u otro 5xx | Conserva el código |

**No cambian** «Olvidé mi contraseña» ni el cambio de contacto de Perfil: ya tenían tres intentos, con
sus propios `code` y textos.

**Sin probar contra el backend real** (2026-11-24): hace falta abrir un proceso con una cédula de
prueba.

## Modelo de datos

- **`ValidationFailure.remainingAttempts`** (`core/error`): lo lee `mapDioException`.
- **`RecoveryRejected.remainingAttempts`** (dominio de recovery): lo arma `guardRecoveryCall`.
- **`ContactOtp`** (`core/otp`): los `code`, los textos y `canRetry`. Está en `core` porque lo usan
  onboarding y recovery.
- **`OtpChallenge.attemptsLeft`** (onboarding) y **`SentContactCode`** (recovery): el código vivo, con
  su vencimiento y los intentos que le quedan.

## Estados

Pantalla `OtpVerificationScreen`, compartida por todos los flujos con código.

| Estado | UI | Transiciones |
|---|---|---|
| Código recién enviado | «Tienes 3 intentos.», vencimiento y espera de 60 s para reenviar | Verifica al sexto dígito |
| Errado con intentos | «El código es incorrecto. Te quedan 2 intentos.» / «Te queda 1 intento.»; casillas vacías con foco | Escribir otra vez |
| Gastado (`needsNewCode`) | «El código es incorrecto y ya no te quedan intentos. Pide uno nuevo.»; casillas deshabilitadas | Reenviar |
| `503` del contador | «No pudimos comprobar el código en este momento…» | Reintentar con el mismo |
| `503` al enviar | «No pudimos enviar el código en este momento…» (`ContactOtp.sendUnavailableMessage`) | Reenviar más tarde |
| Sin más reenvíos (`OtpResendFailed.exhausted`) | El mensaje del servidor y «Sin más reenvíos», apagado aunque pase el minuto | Escribir el último código, si sigue vigente, o salir |

**Topes de envío (auth-service, 2026-11-30).** La espera de 60 s y los 5 códigos por hora se deciden
de forma atómica: un doble toque manda un solo código y el otro recibe `429 OTP_TOO_SOON`. En
`onboarding/contacts/otp` y `recovery/contacts/otp` hay además 1 envío + 3 reenvíos por canal y por
sesión; en el cambio de contacto, por contribuyente dentro de la hora. El quinto pedido responde
`429 OTP_TOO_MANY_SENDS`. Con ese código o con `OTP_TOO_MANY_REQUESTS` (`ContactOtp.exhaustsResends`;
en las recuperaciones, `RecoveryRejection.tooManyCodes`; en el cambio de contacto, `stop`) la pantalla
apaga «Reenviar». Si el contador de Redis no responde, el envío también da `503
OTP_ATTEMPTS_UNAVAILABLE`: nada salió, y el texto lo dice con `localized(sending: true)`, que los
repositorios usan en cada envío (`sendsCode`).

## Rutas

No agrega.

## Decisiones de diseno

De Ezequiel, 2026-11-24:

- **Los textos de arriba.** El diseño pide decir cuántos intentos quedan y no trae la frase.
- **El bloqueo vale en todas las pantallas del código**, también en «Olvidé mi contraseña» y Perfil.
  Reemplaza a «un código gastado no bloquea el campo» (2026-10-16).
- **Vencimiento y espera de 60 s también en la reactivación y «Recuperar mis datos».** Sin ellos, quien
  agota los intentos rápido choca con el 429 del reenvío.

Del desarrollo:

- **El aviso de intentos se oculta mientras se ve el rechazo**, que ya los dice, y vuelve al escribir.
- **Los 5xx conservan el código también en la recuperación.** Antes solo lo conservaba un corte de red,
  y el `503` nuevo habría terminado en «Ese código ya se usó».
- **Contra un backend anterior** no se rompe nada: con `code` y sin `remainingAttempts` cuesta un intento
  de más; sin `code`, el onboarding pide otro código como antes.

## Fuera de alcance

- El recorrido simulado de la recuperación (`SimulatedAccountRecoveryRepository`) admite reintentos sin
  límite, como antes: no tiene `verificationId`. `FakeOnboardingSessionRepository` sí cuenta tres.

## Tests

- `core/otp/contact_otp_test.dart`, `error_mapper_test.dart` y `recovery_call_guard_test.dart`: textos,
  lectura del campo y qué se puede reintentar.
- `onboarding_session_notifier_test.dart` y `account_recovery_flow_notifier_test.dart`: qué conserva y
  qué descarta el código.
- `contact_screens_test.dart` y `account_recovery_routes_test.dart`: aviso, foco, bloqueo y reenvío.
- **No cubren:** el contador real del servidor ni el autocompletado del SMS.
