# Ingreso con biometría por llave del dispositivo — diseño

Fecha: 2026-11-24 · Estado: borrador para revisión de Ezequiel

## 1. Intención

El backend habilitó un acceso por dispositivo (carpeta `auth-service/biometria` de la colección
Bruno, en core-backend `origin/develop`, `docs/api-docs/auth-service/biometria/`; publicado en
`api-gateway/contracts/auth-service.yaml`). Con él, la persona puede entrar a SeniatApp con huella
o rostro en lugar de usuario, clave y captcha, **también después de «Cerrar sesión»**.

Hoy la «huella» no es un acceso: `BiometricSessionStore` guarda una copia del JWT, que dura 8 h
como máximo y muere con `POST /api/auth/logout`. Era el pendiente B-29 de
`docs/backend-pendientes.md`. Este trabajo reemplaza ese mecanismo por el real.

## 2. Contrato del backend (resumen)

| # | Endpoint | Auth | Qué hace |
|---|---|---|---|
| 01 | `POST /api/auth/biometric/credentials` `{publicKey, deviceName?, password}` | JWT `MOBILE` propio (no `signin-switch`) | Registra la llave → 201 `{credentialId, deviceName, status, createdAt, lastUsedAt}` |
| 02 | `POST /api/auth/biometric/challenge` `{credentialId}` | Público | Reto `{challengeId, nonce, expiresAt}`; 60 s, un uso; 200 para cualquier id |
| 03 | `POST /api/auth/biometric/signin` `{credentialId, challengeId, signature}` | Público | Abre sesión `MOBILE` nueva → `{token}`; reemplaza la sesión móvil viva |
| 04 | `GET /api/auth/biometric/credentials` | JWT propio, cualquier canal (403 `BIOMETRIC_SWITCHED_SESSION` con `signin-switch`) | Lista (0 o 1) `[{credentialId, deviceName, status: ACTIVE|BLOCKED, createdAt, lastUsedAt}]` |
| 05 | `DELETE /api/auth/biometric/credentials/{id}` | JWT propio, cualquier canal (403 con `signin-switch`) | 204; 404 `BIOMETRIC_CREDENTIAL_NOT_FOUND` si es ajeno o ya desactivado |

- `publicKey`: EC P-256, SubjectPublicKeyInfo DER en base64 (empieza con
  `MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE`, 124 caracteres).
- Firma: SHA256withECDSA sobre `seniat-biometric-v1\n{challengeId}\n{credentialId}\n{nonce}` en
  UTF-8, firma DER en base64.
- **Un equipo por cuenta**: registrar otro revoca el anterior.
- La clave del registro comparte contador con `cambiar-clave` (3 fallos por hora) → 400
  `USER_INCORRECT_PASSWORD`, 429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS`.
- Otros errores de 01: 400 `BIOMETRIC_PUBLIC_KEY_INVALID` / `BIOMETRIC_DEVICE_NAME_INVALID` (>100),
  403 `BIOMETRIC_MOBILE_ONLY` / `BIOMETRIC_SWITCHED_SESSION`, 409 `BIOMETRIC_ENROLLMENT_CONFLICT`.
- Errores de 03: 401 `BIOMETRIC_SIGNIN_DENIED` (reto desconocido/usado/vencido, credencial
  desconocida/bloqueada/revocada o firma inválida; 5 firmas malas seguidas bloquean el equipo),
  401 `SESSION_REFRESH_DENIED`, 403 `USER_ACCOUNT_TYPE_NOT_ENABLED`, 400 `DOCUMENT_INVALID`, 503
  `SESSION_STORE_UNAVAILABLE` (también en 02).
- Cambiar o recuperar la clave desactiva el equipo en el servidor.

## 3. Objetivos, no objetivos y anti-objetivos

**Objetivos**
- Entrar con biometría desde el login general, aunque se haya cerrado sesión.
- Activarla desde Perfil › Biometría (y Seguridad), y al final del onboarding y de la
  recuperación.
- Ver el equipo activo y desactivarlo.

**No objetivos**
- Biometría en el login de empresa/operador (camino A): la sesión que abre el endpoint es la
  personal; la empresa se elige después como hoy.
- Varios equipos por cuenta (el backend admite uno).
- Atestación de hardware de la llave (el backend no la pide).

**Anti-objetivos** (aunque funcione, sería un fracaso)
- Guardar la clave en disco o en el Keychain, o conservarla en memoria fuera del tramo
  login → paso de biometría del onboarding/recuperación.
- Que el botón de biometría abra una cuenta distinta de la última que entró con clave en el
  teléfono.
- Que una biometría agregada después en el teléfono abra la cuenta.
- Mostrar un error rojo cuando la persona cancela el aviso del sistema.
- Dejar el mecanismo viejo (copia del JWT) vivo en paralelo.

## 4. Enfoques considerados

1. **Paquete `biometric_signature` 13.3.0 (elegido).** Llave P-256 en Secure Enclave / Keystore,
   llave pública en base64, firma ECDSA, invalidación por cambio de biometría activada por defecto
   (`setInvalidatedByBiometricEnrollment: true`, responde `keyInvalidated` sin prompt). Mínimos
   Android 23 / iOS 15 (la app: 26 / 15). Requiere `FlutterFragmentActivity`, que ya está por
   `local_auth`. Riesgo: dependencia de un solo autor → versión fijada exacta y revisión del código
   nativo antes de adoptarla.
2. **Canal de plataforma propio** (Swift `SecKey` + Kotlin `KeyStore`/`BiometricPrompt`). Sin
   terceros, pero 300–400 líneas nativas en dos plataformas, con detalles finos (firma dentro del
   `CryptoObject`, formato DER) y prueba solo en físico. Queda como plan B si el pentest rechaza la
   dependencia.
3. **`local_auth` + llave de software en `flutter_secure_storage`.** Descartado: la llave no queda
   atada a la biometría en el chip y un hook a `local_auth` la saltaría.

Ezequiel eligió el 1.

## 5. Decisiones de Ezequiel

- **D1. Clave para registrar el equipo:** donde la persona acaba de escribir su clave dentro del
  flujo, se guarda solo en memoria hasta el paso de biometría (camino B): en «Soy nuevo», la clave
  creada en `CreateCredentialsScreen`; en la recuperación, la clave nueva que guarda el flujo; en el
  login del flujo `/activate`, la que se escribió ahí. En la **reactivación** (onboarding pendiente
  que cierra con el JWT, sin login dentro del flujo) y en Perfil se pide en una hoja al tocar
  «Activar». Nunca se guarda la clave del login general para un flujo posterior.
- **D2. Cambio de biometría del sistema:** la llave se invalida si se agrega o cambia una huella o
  rostro. El login lo explica y pide la clave; se reactiva desde Perfil.
- **D3. Otra persona entra con clave en el teléfono:** se borra la llave local de la anterior.
- **D4. Implementación:** `biometric_signature` (enfoque 1).

## 6. Diseño

### 6.1 Datos y estado local

- **Llave**: alias fijo (p. ej. `seniat_biometric_signin`), `SignatureType.ecdsa`,
  `enforceBiometric: true` al crearla (la persona demuestra la biometría al activar),
  `setInvalidatedByBiometricEnrollment: true`, sin descifrado, sin respaldo con PIN del teléfono
  (como hoy `biometricOnly: true`).
- **Registro local** en `flutter_secure_storage`: `credentialId` y el `username` de la cuenta dueña
  (para precargar el login, para `session/active` y para aplicar D3). Nunca la clave ni el JWT.
- **Migración**: al arrancar se borra la clave vieja `auth.biometric_token`. Quien tenía la
  «huella» vieja la activa de nuevo. `BiometricSessionStore` y su uso desaparecen.

### 6.2 Activación (registro del equipo)

Secuencia común, usada por Perfil, onboarding y recuperación:

1. Sin biometría registrada en el sistema → mensaje actual («Regístrala en los ajustes del
   teléfono»), nada más.
2. Con sesión de empresa (`signin-switch`) → mensaje actual («actívala desde tu perfil
   personal»), sin llamar al backend.
3. Crear la llave (sale el aviso del sistema). Cancelar = no pasa nada.
4. `POST credentials` con la llave pública, el nombre del equipo y la clave.
5. 201 → guardar `credentialId` + `username`. Cualquier fallo → borrar la llave recién creada.

Errores visibles: `USER_INCORRECT_PASSWORD` (en la hoja, para reintentar), 429 (mensaje del
backend, se cierra la hoja), 409 (mensaje del backend, reintentar), `BIOMETRIC_SWITCHED_SESSION` /
`BIOMETRIC_MOBILE_ONLY` (mensaje del backend), sin red / 5xx (genérico).

**Perfil › Biometría** (`BiometricAccessScreen`):
- Sin activar: la pantalla actual; «Activar» abre una hoja que pide la clave y sigue la secuencia.
- Antes de activar se consulta `GET credentials`. Si la cuenta tiene un equipo activo que **no** es
  este (otro `credentialId`), se avisa: «Tu biometría está activa en {deviceName}. Si la activas
  aquí, se apagará allá.»
- Activada: tarjeta actual + nombre del equipo y último uso (de `GET credentials`) +
  «Desactivar».

**Seguridad** (`SecurityScreen`): el interruptor refleja el estado real (llave local + registro);
encenderlo abre Perfil › Biometría; apagarlo desactiva (6.4).

**Onboarding y recuperación** (D1): la pantalla del flujo donde se escribe o crea la clave la
entrega a un holder en memoria (provider no persistido, en `core/` para que lo usen el flujo y el
login sin depender entre features). El paso de biometría (`BiometricsScreen`) la usa en el paso 4;
si el holder está vacío (reactivación), «Activar» abre la hoja de clave de Perfil, que pasa a
`core/widgets/` por tener dos usos. El holder se vacía al terminar el paso (activó o
«Ahora no»), al salir del flujo, al cerrar sesión o al morir el proceso. En la recuperación la clave
es la **nueva** (la que acaba de guardar): el backend ya desactivó el equipo viejo al cambiarla, así
que registrar después es correcto. Si el registro falla, el flujo termina igual y se avisa que puede
activarla desde Perfil.

### 6.3 Entrada

**Login general** (`LoginScreen`):
- Con registro local y biometría disponible: precarga el `username` del registro y muestra
  «Entrar con biometría». El aviso se lanza solo **una vez por arranque en frío de la app** (marca
  en memoria del proceso), al montar el login que sigue al splash. No se lanza solo tras «Cerrar
  sesión», tras un `forceLogout` ni al volver de un rechazo: ahí queda el botón. Cancelar deja los
  campos sin error. *(Decisión mía: quien cierra sesión puede querer entrar con otra cuenta.)*
- Secuencia: `GET session/active` (si responde `active`, la hoja actual de sesión abierta; si la
  consulta falla, se sigue) → `POST challenge` → firmar el mensaje (aviso del sistema) →
  `POST signin` → `{token}` → el mismo cierre que el login con clave (`/me`, origen, requisito de
  onboarding, `SessionController.replace`, nunca `onAuthenticated`).
- Resultados:
  - Cancelar el aviso → nada.
  - `keyInvalidated` (D2) → borrar llave y registro, ocultar el botón, mensaje: «La biometría de tu
    teléfono cambió. Ingresa con tu usuario y tu clave y vuelve a activarla en Perfil.»
  - 401 `BIOMETRIC_SIGNIN_DENIED` → borrar llave y registro, ocultar el botón, mensaje del backend.
  - 401 `SESSION_REFRESH_DENIED`, 403 `USER_ACCOUNT_TYPE_NOT_ENABLED`, 400 `DOCUMENT_INVALID` →
    mensaje del backend, se conserva la llave.
  - 503 / sin red → mensaje genérico, se conserva la llave.

**Login con clave y D3**: tras un login con clave exitoso cuyo usuario **no** coincide con el
`username` del registro local, se borran llave y registro locales (no se llama a `DELETE`: no hay
token de esa cuenta; su credencial queda en el servidor sin llave que la use). Si coincide, se
conserva.

**«Recordar usuario»**: deja de controlar la biometría. Desmarcarlo ya no la borra; la biometría
se apaga en Perfil/Seguridad o por D3.

**Cerrar sesión**: ya no toca la biometría.

**Cambio o recuperación de clave fuera de onboarding/recuperación** («Cambiar clave» en Perfil,
«Olvidé mi clave»): el backend desactiva el equipo, así que al terminar con éxito se borran llave
y registro locales, sin volver a registrar. La persona la reactiva desde Perfil. *(Decisión mía:
no extiende D1 a más flujos.)*

### 6.4 Desactivar

Con sesión de empresa, Perfil/Seguridad no llaman a 04 ni a 05: mismo mensaje que la activación
(«desde tu perfil personal»).

`DELETE credentials/{credentialId}` con la sesión abierta → 204 o 404 → borrar llave y registro.
Sin red / 5xx → error, se conserva todo (no hay que dejar un equipo vivo en el servidor creyendo que
se apagó).

### 6.5 Modo `USE_FAKE_AUTH`

El data source falso de auth implementa los cinco endpoints con un comportamiento mínimo coherente
para dev (registro en memoria, reto, signin con el usuario demo). Fuera de `USE_FAKE_AUTH` no hay
nada simulado.

## 7. Restricciones

- No tocar core-backend (solo lectura).
- No `pub upgrade`: agregar `biometric_signature` con versión exacta y resolver sin mover las
  versiones de codegen clavadas. Trae `ios/biometric_signature/Package.swift` (cumple la regla de
  SwiftPM). Se agrega su fila a la tabla de versiones de `CLAUDE.md` en el mismo commit, como
  aprobada por Ezequiel el 2026-11-24.
- `CLAUDE.md` §6: `docs/features/biometric-signin.md`, entrada en el índice del `README.md`,
  dartdoc en todo miembro público, tests del notifier con mocktail y del mapeo DTO → entity.
- `CLAUDE.md` §3: los DTO en `data`, las entities en `domain` (Dart puro); el servicio de llave
  (que importa el plugin) vive en `core/device/` junto a `BiometricService` y se inyecta por
  Riverpod.
- Tras tocar notifiers, `make gen` antes de commitear; `make ci` en verde.
- Prueba real solo en teléfono físico (el simulador no tiene Secure Enclave ni Keystore con
  biometría). El iPhone 8 Plus no se depura con Xcode 27; probar por TestFlight o con un Android.
- Textos al usuario en español.

## 8. Fases (con parada para revisión al final de cada una)

1. **Base**: dependencia y revisión de su código nativo, servicio de llave (crear, firmar, borrar,
   estado), API y repositorio de los cinco endpoints, registro local, migración que borra
   `auth.biometric_token`. Tests unitarios con dobles.
2. **Activación en Perfil y Seguridad** (6.2 sin onboarding, 6.4).
3. **Entrada** (6.3): login, D3, logout sin tocar la biometría, «Recordar usuario».
4. **Onboarding y recuperación** (D1).
5. **Docs y prueba**: `docs/backend-api.md`, B-29 a resueltos, prueba en teléfono contra dev.

## 9. Lo que queda al constructor

- Nombres de clases y providers, alias de la llave, claves de almacenamiento.
- Cómo se obtiene `deviceName` (modelo del teléfono; si requiere una dependencia nueva, preguntar).
- Textos de los prompts del sistema.
- Forma exacta del holder de la clave en memoria, siempre dentro de los límites de D1.
