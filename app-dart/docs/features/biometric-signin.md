# Feature: Ingreso con biometría (llave del dispositivo)

## Qué resuelve

Permite entrar a SeniatApp con la huella o el rostro en lugar de usuario, clave y captcha, también
después de «Cerrar sesión». Reemplaza a la «huella» anterior, que guardaba una copia del JWT y
servía 8 horas como máximo (era el pendiente B-29 de backend).

Diseño: [2026-11-24-biometric-signin-design.md](../superpowers/specs/2026-11-24-biometric-signin-design.md).
Plan: [2026-11-24-biometric-signin.md](../superpowers/plans/2026-11-24-biometric-signin.md).

## Cómo funciona

1. **Activar.** El teléfono crea una llave EC P-256 en el Secure Enclave (iOS) o el Keystore
   (Android), protegida por la biometría, y registra la llave pública en auth-service con la clave
   actual de la cuenta. Guarda en el Keychain solo el `credentialId` y el usuario dueño
   (`BiometricCredentialStore`). **Nunca la clave ni un token.**
2. **Entrar.** Pide un reto (60 s, un uso), lo firma con la llave —el sistema pide la biometría— y
   lo canjea por una sesión `MOBILE` nueva. El resto es igual que un login con clave: `/me`,
   requisito de onboarding y `SessionController.replace`.
3. **Desactivar.** `DELETE` del equipo y después se borran la llave y el registro locales.

## Endpoints que consume

Colección Bruno: `docs/api-docs/auth-service/biometria/` en core-backend (`origin/develop`). Rutas
publicadas en `api-gateway/contracts/auth-service.yaml`.

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `/api/auth/biometric/credentials` | `{publicKey, deviceName, password}` | 201 `{credentialId, deviceName, status, createdAt, lastUsedAt}` | JWT de un `signin` `MOBILE` propio. 400 `USER_INCORRECT_PASSWORD` (comparte con «cambiar clave» los 3 intentos por hora), 429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS`, 403 `BIOMETRIC_SWITCHED_SESSION` / `BIOMETRIC_MOBILE_ONLY`, 409 `BIOMETRIC_ENROLLMENT_CONFLICT`. Un solo equipo por cuenta: registrar otro revoca el anterior |
| `POST` | `/api/auth/biometric/challenge` | `{credentialId}` | 200 `{challengeId, nonce, expiresAt}` | Público (`skipAuth`). 200 para cualquier id |
| `POST` | `/api/auth/biometric/signin` | `{credentialId, challengeId, signature}` | 200 `{token}` | Público (`skipAuth`): su 401 no cierra la sesión. 401 `BIOMETRIC_SIGNIN_DENIED` (reto vencido, credencial revocada o bloqueada, firma mala; 5 seguidas bloquean el equipo), 401 `SESSION_REFRESH_DENIED`, 403 `USER_ACCOUNT_TYPE_NOT_ENABLED`, 400 `DOCUMENT_INVALID`, 503 `SESSION_STORE_UNAVAILABLE` |
| `GET` | `/api/auth/biometric/credentials` | — | 200 `[credencial]` (0 o 1) | 403 con sesión de empresa |
| `DELETE` | `/api/auth/biometric/credentials/{id}` | — | 204 | 404 `BIOMETRIC_CREDENTIAL_NOT_FOUND` (se trata como desactivado). 403 con sesión de empresa |

La firma es SHA256withECDSA, DER en base64, sobre
`seniat-biometric-v1\n{challengeId}\n{credentialId}\n{nonce}` en UTF-8. La llave pública va como
SubjectPublicKeyInfo DER en base64. Cambiar o recuperar la clave desactiva el equipo en el backend.

## Modelo de datos

- **DTO** (`core/biometric/biometric_dtos.dart`): escritos a mano, con los nombres del JSON, como
  los de `core/relationships`.
- **Entities** (`core/biometric/biometric_credential.dart`): `BiometricCredential` (`id`,
  `deviceName`, `blocked`, `createdAt`, `lastUsedAt`) y `BiometricChallenge`.
- **Mapeo**: en `ApiBiometricRepository`. `status == BLOCKED` → `blocked: true`; las fechas ISO a
  `DateTime`.
- **Local**: `BiometricDeviceRecord` (`credentialId`, `username`) en la clave
  `auth.biometric_device`. Al arrancar se borra `auth.biometric_token`, la copia del JWT del
  mecanismo anterior.

## Piezas

Todo vive en `core/` porque lo usan cuatro features (auth, profile, onboarding, recovery).

| Pieza | Archivo | Qué hace |
|---|---|---|
| `DeviceKeyService` | `core/device/device_key_service.dart` | Envuelve `biometric_signature`: crear, firmar y borrar la llave. Único archivo que importa el plugin |
| `BiometricRepository` | `core/biometric/biometric_repository.dart` | Los cinco endpoints, en `Result`. `FakeBiometricRepository` con `USE_FAKE_AUTH` |
| `BiometricSignin` | `core/biometric/biometric_signin.dart` | Orquesta llave, backend y registro local: `enroll`, `unlock`, `status`, `deactivate`, `forgetLocal`, `keepOnlyFor` |
| `PendingBiometricPassword` | `core/biometric/pending_biometric_password.dart` | Clave recién escrita en un flujo de alta, solo en memoria, una entrega, vence a los 10 minutos |
| `enrollBiometrics` | `core/biometric/enroll_biometrics.dart` | Paso de biometría de los flujos: usa la clave retenida o abre la hoja |
| `showBiometricPasswordSheet` | `core/widgets/biometric_password_sheet.dart` | Hoja «Confirma tu clave»; sigue abierta con `USER_INCORRECT_PASSWORD` y avisa del freno de 3 intentos |
| `CurrentPasswordLockout` | `core/session/current_password_lockout.dart` | Freno de la clave actual por usuario (429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS`), guardado en `SecureStorage`. Ver abajo |
| `CurrentPasswordLockBanner` | `core/widgets/current_password_lock_banner.dart` | Aviso con la cuenta regresiva del freno, sobre `LockCountdownBanner` (el mismo del bloqueo de `signin`) |

## Estados

`BiometricSignin.unlock()` y lo que ve la persona en el login:

| Desenlace | UI | Llave local |
|---|---|---|
| `BiometricUnlocked` | Entra, como con clave | Se conserva |
| `BiometricUnlockCancelled` | Nada: el formulario sin error | Se conserva |
| `BiometricUnlockRevoked` (llave invalidada por cambio de biometría, o `BIOMETRIC_SIGNIN_DENIED`) | El mensaje («La biometría de tu teléfono cambió…» o el del backend) y el enlace desaparece | **Borrada** |
| `BiometricUnlockFailed` (sin red, 503, la cuenta no puede entrar) | El error de siempre (sin red: la vista «Sin conexión») | Se conserva |

`BiometricAccessNotifier` (Perfil) es un `AsyncNotifier<BiometricDeviceStatus>`: `active`, el equipo
de este teléfono (`device`) y uno activo en otro teléfono (`otherDevice`).

## Rutas

Agrega dos rutas públicas (sin sesión) para Mi RIF desde el ingreso vinculado:

- `/acceso/mi-rif` (`Routes.savedRif`, `LinkedTaxIdScreen`): QR grande (240 px), RIF, titular y
  fecha de guardado local.
- `/acceso/mi-rif/comprobante` (`Routes.savedRifReceipt`, `TaxIdReceiptScreen` en modo offline):
  comprobante completo con descarga de PDF y sin «Actualizar RIF». Si llega sin `extra`, redirige
  a `/acceso/mi-rif`.

También usa `/vincular-telefono` (`Routes.linkPhone`, `LinkPhoneScreen`, tras login con clave en
un teléfono con biometría disponible y sin vincular; desde el 30/11 con «Ahora no»), `/perfil/biometria`
(`BiometricAccessScreen`), el login general (`/login`) y el paso
de biometría de «Soy nuevo» (`OnboardingRoutes.biometrics`) y de la recuperación
(`AccountRecoveryRoutes.biometrics`).

## Vinculación del teléfono (Vercel, 27/11)

Extiende el ingreso biométrico para ofrecer accesos rápidos desde el login y consulta de Mi RIF sin
sesión ni conexión, siguiendo el prototipo de Vercel (commit `852d899`, 27/11) sin tocar backend ni
añadir dependencias.

### Biometría opcional (30/11)

Diseño del 30/11 (rama `facturacion-app` de `snt-desing`, commits `9f7a174` y `4b9ce83`). Daniel:
«puede que no quiera exponer su huella, y prefiera entrar con clave». Cambia lo de abajo así:

- **Vincular el teléfono** (`LinkPhoneScreen`): «¿Quieres entrar con tu huella/rostro?», la nota
  «Tu huella se queda en tu teléfono: el SENIAT no la recibe ni la guarda» y dos botones:
  **Activar mi huella** y **Ahora no, entro con mi clave**. «Ahora no» deja el teléfono
  **vinculado sin biometría** (`PhoneLinkService.linkWithPassword`): solo local, en
  `PhoneLinkStore.passwordLinkedUser`; nunca se guarda la contraseña ni se registra nada en el
  backend. Desde entonces `linkRequirement` no vuelve a pedir vincular a esa cuenta en este teléfono;
  la invita el carrusel del Inicio («Recomendado», ver [home.md](home.md)).
- **Ingreso vinculado sin biometría** (`LinkedLoginCard.withBiometrics: false`): el mismo inicio
  con **Ingresar** (con el candado), **Facturar** y **Mi RIF**, pero los tres llevan a la contraseña
  en la tarjeta «Ingresar como …». Para Mi RIF y Facturar dice «Escribe tu contraseña para ver tu
  RIF.» / «… para facturar.» y el botón es **Continuar**; al entrar, el router abre el destino
  (`onQuickRifWithPassword`, `onQuickInvoice`). No ofrece «Ingresar con tu huella» ni pide la
  biometría sola al abrir. «Volver» vuelve al inicio y olvida el destino.
- **Sin conexión y sin biometría** se apagan Ingresar, Facturar **y Mi RIF**: la contraseña solo se
  valida con red y sin biometría no hay RIF guardado que abrir (decisión del usuario, 30/11). La app
  no tiene detector de red: se entera con el primer intento fallido, como el ingreso con biometría.
  Al desactivar la biometría se borra el RIF guardado.
- **Perfil › Autenticación biométrica** (`BiometricAccessScreen`): la fila dice «Activada» o
  «Entras con tu clave».
  - Sin activar: «Entra con tu huella», «Sin escribir tu clave.», cuatro garantías («Tu huella se
    queda en tu teléfono», «El SENIAT no la recibe ni la guarda», «Tu contraseña sigue funcionando»,
    «Puedes desactivarla cuando quieras»), **Activar mi huella** (pide la contraseña: el backend la
    exige para registrar el equipo) y **Ahora no**.
  - Activa: «Entras con tu huella» y **Desactivar el acceso con huella**. **Se confirma con la
    huella o el rostro del sistema, no con la contraseña** como dibuja el diseño
    (`PhoneLinkService.deactivateBiometrics`): `DELETE /api/auth/biometric/credentials/{id}` no
    recibe la contraseña y no hay endpoint para verificarla, así que pedirla sería un control falso
    (decisión del usuario, 30/11). Revoca el equipo, borra el RIF guardado y deja el teléfono
    vinculado con la contraseña. Aviso: «Acceso con tu huella desactivado · Desde ahora entras con
    tu contraseña.». Si el backend falla, sigue activa y lo explica.
  - **Bloqueo del sistema por intentos (QA, 7/12).** Tras varias huellas fallidas, Android (unos
    30 s) o iOS (hasta desbloquear el teléfono con su código) bloquean la biometría y cada toque
    falla al instante, sin abrir el diálogo. Antes la app lo trataba como «Cancelar» y el botón
    parecía muerto; volvía a funcionar tras un nuevo login solo porque el bloqueo ya había vencido.
    Ahora `BiometricService.authenticate` devuelve un `BiometricAuthResult` (confirmada,
    cancelada, no reconocida, bloqueada, no disponible, fallo) y `deactivateBiometrics` responde
    `BiometricDeactivateDenied` con el texto: «…Espera unos segundos e inténtalo de nuevo.» o
    «…Bloquea tu teléfono, desbloquéalo con tu código y vuelve a intentarlo.». La pantalla lo
    muestra sobre el botón, que sigue habilitado. Cancelar sigue sin mensaje. El mismo texto sale
    en «Ver mi RIF» desde el login (aviso breve) y al firmar documentos, certificado y
    contingencia (en lugar de «Inténtalo de nuevo»). Desactivar sigue exigiendo la biometría: no
    pasa al PIN ni a la contraseña.
- **Desvincular este teléfono** sin biometría no pide la huella: solo se olvida en el teléfono.
- **Otra cuenta que entra con clave** borra el vínculo sin biometría de la anterior
  (`keepOnlyFor`), igual que su llave.
- El paso de biometría del onboarding ya tenía «Ahora no»; no deja el teléfono vinculado. En el
  primer ingreso con clave sale «¿Quieres entrar con tu huella?» con las dos opciones.

### Reglas actualizadas (27/11, cambiadas el 30/11)

- **Vinculación tras login con clave** (obligatoria hasta el 30/11; ver arriba): se eliminaron la oferta opcional en Inicio
  (`QuickAccessOfferSheet`) y la pantalla «Accesos rápidos en este teléfono» en Perfil. Al entrar
  con usuario y clave en un teléfono sin vincular (y con biometría disponible), la app navega a
  `/vincular-telefono` (`LinkPhoneScreen`), reutilizando la contraseña recién escrita desde
  `PendingBiometricPassword` para no pedirla dos veces. Si el teléfono no tiene sensor o no tiene
  biometría registrada, se omite el paso y entra directo al Inicio.
  Desde el 2026-11-30 la pantalla tiene salida: en Android de QA la vinculación fallaba con «No
  pudimos usar la biometría de este teléfono» y la persona quedaba atrapada. Ezequiel agregó
  «Configurar después» y el mismo día el diseño trajo **«Ahora no, entro con mi clave»**, que
  queda en su lugar (un solo botón): descarta la clave retenida, deja el teléfono vinculado sin
  biometría y entra al Inicio. Se activa después en Perfil › Seguridad › Autenticación biométrica
  o desde la tarjeta «Recomendado» del Inicio.
- **Login vinculado en 2 niveles (`LinkedLoginCard`):**
  - Vista inicial: botón primario «Ingresar» y sección «Accesos rápidos» en tarjetas compactas de
    2 columnas.
    - Con `FACTURACION=true`: izquierda **«Facturar»** (habilitado, descripción semántica
      «Con tu huella/rostro, directo» o «Necesitas conexión para facturar»), derecha **«Mi RIF»**.
    - Con `FACTURACION=false`: izquierda **«Mi RIF»**, derecha **«Facturar»** deshabilitado con
      borde punteado, atenuado y texto **«Próximamente»**.
  - Al pulsar «Ingresar», pasa a «Ingresar como `ms*****5`» con botón circular biométrico,
    «Ingresa con tu contraseña» y «Desvincular este teléfono».
  - «Ingresa con tu contraseña» (28/11) **no vuelve al formulario completo**: la misma tarjeta
    cambia el círculo por el campo «Contraseña», el captcha si el backend lo pidió, el botón
    «Ingresar» y el enlace «Ingresar con tu huella/rostro» (`LinkedLoginMode.password`). El
    usuario es el de la vinculación y no se escribe. Atrás vuelve al círculo biométrico. El
    formulario completo queda para cuando la llave se revoca o la biometría cambió.
  - La vista de la cuenta no usa `IntrinsicHeight`: `AppTextField` tiene un `LayoutBuilder`, que no
    admite medidas intrínsecas. Reparte el alto con un render propio (`_SpacedBetween`).
- **Mi RIF siempre exige biometría:** `_openSavedRif` exige siempre `BiometricService.authenticate`
  (funciona sin conexión) antes de abrir `/acceso/mi-rif`. Se eliminó `rifWithoutBiometrics` y el
  switch «Mostrar Mi RIF sin biometría».
- **Perfil › Seguridad:** muestra «Cambiar clave», «Dispositivos y sesiones» y «Autenticación
  biométrica» (`Activada` / `Entras con tu clave` desde el 30/11), que abre `BiometricAccessScreen` (tarjeta
  informativa cuando está activa; activación cuando no lo está).

### Modelo y piezas nuevas

| Pieza | Archivo | Qué hace |
|---|---|---|
| `LoginUsername.mask` | `core/session/login_username.dart` | Enmascara el usuario en el ingreso vinculado (`msalas1985` → `ms*****5`) |
| `BiometricKind` | `core/biometric/biometric_kind.dart` | Nombra la biometría por plataforma (`Android` → `huella`, resto → `rostro`) |
| `DeviceKeyService.isKeyValid` | `core/device/device_key_service.dart` | Comprueba sin prompt si la llave EC sigue válida (`checkValidity: true`) |
| `PhoneLinkStore` | `core/biometric/phone_link_store.dart` | Estado local en `SecureStorage`: bandera de biometría cambiada, usuario vinculado sin biometría (`passwordLinkedUser`, 30/11) y comprobante del RIF como JSON opaco + `savedAt` |
| `SavedRifFetcher` | `core/biometric/saved_rif_fetcher.dart` | Puerto inyectado desde `bootstrap.dart` (`credentialsSavedRifFetcherProvider`) para que `core/` no importe `features/credentials` (regla 7) |
| `PasswordLoginMarker` | `core/biometric/password_login_marker.dart` | Marcador en memoria del usuario recién autenticado con clave para mostrar la oferta en Inicio sin acoplar `features/home` con `features/auth` (regla 6) |
| `PhoneLinkService` | `core/biometric/phone_link_service.dart` | Orquesta `activate`, `refreshReceipt`, `unlinkFromLogin`, `unlinkFromSession`, `checkOnLoginOpen`, `afterPasswordLogin`, `forgetFor`, `keepOnlyFor` y `offerEligibility` |
| `TaxIdReceiptCodec` | `features/credentials/data/tax_id_receipt_codec.dart` | Serializa y reconstruye los 28 campos de `TaxIdReceipt` para el guardado local |
| `showUnlinkPhoneSheet` | `core/widgets/unlink_phone_sheet.dart` | Hoja de confirmación y sello «Teléfono desvinculado» compartida entre login y Perfil |
| `LinkedLoginCard` | `features/auth/presentation/widgets/linked_login_card.dart` | Vista vinculada del login: «Ingresar como …», accesos rápidos («Facturar» y «Mi RIF»), «Usar otra cuenta» y «Desvincular este teléfono» |
| `LinkedTaxIdScreen` | `features/credentials/presentation/screens/linked_tax_id_screen.dart` | Mi RIF sin sesión ni conexión con QR y acceso al comprobante offline |
| `QuickAccessOfferSheet` | `features/home/presentation/widgets/quick_access_offer_sheet.dart` | Oferta única en Inicio tras ingreso personal con clave y sello «Accesos rápidos activados» |
| `QuickAccessSettingsScreen` | `features/profile/presentation/screens/quick_access_settings_screen.dart` | Perfil › Seguridad › «Accesos rápidos en este teléfono» (interruptor principal, Mi RIF sin biometría, fecha y «Actualizar», desvincular) |

### Secuencia de desvincular desde el login (sin sesión)

1. El usuario confirma en `showUnlinkPhoneSheet(fromLogin: true)`.
2. `BiometricSignin.unlinkWithBiometrics()` autentica con la llave biométrica (`unlock(reason: 'Confirma para desvincular este teléfono')`) para obtener un JWT de un solo uso sin abrir sesión local.
3. En un bloque `try / finally`, llama a `DELETE /api/auth/biometric/credentials/{id}` con ese `Bearer` (`BiometricApi.revokeWith`, marcado con `AuthInterceptor.skipAuthFlag`) y revoca el token temporal con `SessionRevoker` (`POST /api/auth/logout`) en el `finally`.
4. Solo si el `DELETE` tiene éxito (o responde 404 `BIOMETRIC_CREDENTIAL_NOT_FOUND`), borra la llave biométrica local, el registro `BiometricCredentialStore` y todos los datos locales del usuario en `PhoneLinkStore` (incluido el RIF guardado). Si no hay conexión, no borra nada.
5. **Nunca toca `SigningKeyService` ni la llave de firma de facturas `seniat_invoicing_<RIF>`.**

### Reglas acordadas y desvíos respecto de Vercel

- **C1 (clave al activar):** activar accesos rápidos desde la oferta en Inicio o desde Perfil pide la clave con `showBiometricPasswordSheet`, porque `POST /api/auth/biometric/credentials` la exige.
- **C2 (Facturar sin señal):** sin conexión (tras un error de red en el login vinculado), aparece la franja informativa y «Facturar» queda deshabilitado («Necesitas conexión para facturar»).
- **C3 («Facturar» en el ingreso vinculado):** se muestra siempre que `AppConfig.invoicingEnabled` sea `true`, sin flag separado (`PendingDeepLink` recuerda `/facturas/nueva` antes de lanzar la biometría).
- **3 fallos biométricos:** al acumular 3 fallos biométricos en el login vinculado, el principal pasa a «Ingresa con tu contraseña» con el aviso «Usa tu contraseña para continuar»; al tocarlo, el campo aparece en la misma tarjeta, sin el enlace biométrico.
- **Biometría cambiada:** al abrir el login, `checkOnLoginOpen()` detecta llaves invalidadas sin prompt, limpia el RIF guardado y muestra el aviso «Accesos rápidos desactivados» (conviviendo con `SignInLockBanner` si la cuenta está bloqueada por 423). Tras el siguiente login con clave, `afterPasswordLogin()` reabre la oferta en Inicio.
- **Limpieza sincronizada:** cambiar/recuperar clave (`forgetFor`) o iniciar sesión con otra cuenta (`keepOnlyFor`) borra también los datos locales en `PhoneLinkStore` del dueño anterior.

La versión de la app («Versión 0.22.0», sin el build; pedido de Ezequiel,
2026-11-30, no está en el diseño) va al pie de las dos vistas: bajo los
accesos rápidos en la inicial y bajo «Desvincular este teléfono», en blanco
tenue, en «Ingresar como …» (también con el campo de contraseña).
`LinkedLoginCard` la recibe de `LoginScreen` en `appVersion`; con `null` no
la dibuja.

## Dónde se activa

- **Oferta en Inicio** (tras un login personal con clave, una vez por cuenta, cuando termina `HomeEntryOverlay`) y **Perfil › Seguridad › Accesos rápidos en este teléfono**: hoja de clave (`showBiometricPasswordSheet`). Antes se descarta lo que impediría activar (sesión de empresa, sin usuario, sin biometría en el teléfono). Si la cuenta está activa en otro teléfono, avisa que activarla aquí la desactiva allá.
- **Final de «Soy nuevo», la recuperación y la reactivación:** con la clave que la persona acaba de
  escribir en el flujo, sin pedirla otra vez (D1). Se retiene al crear la cuenta, en el login de
  «Soy nuevo» solo si sigue a la biometría, y al guardar la clave nueva de la recuperación.
- **Onboarding pendiente** (cierra con el JWT, sin clave en el flujo): la hoja.

## Freno de la clave actual (2026-12-08)

Activar la biometría y «Cambiar clave» piden la clave actual, y auth-service
(`CurrentPasswordConfirmation`) cuenta los intentos **por cuenta**, compartidos entre los dos.

Desde backend APLICACION-83 (`fix/current-password-backoff`, en `develop` el 2026-12-10; guía en
`docs/mobile-bloqueo-clave-actual.md` del workspace): 3 claves erradas en 10 minutos bloquean
**10 minutos**, y cada bloqueo siguiente dura el doble (20, 40, hasta 60). El tercer fallo ya pone
el bloqueo pero responde el `400 USER_INCORRECT_PASSWORD` de siempre; el intento siguiente recibe
429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS` con `Retry-After` (segundos) y `retryAvailableAt`.
Durante el freno no mira la clave, aunque sea la correcta. Una clave correcta, o 24 horas sin un
bloqueo nuevo, reinician el escalado. Si el bloqueo viene del padrón (`VERIFICAPASSWD`), el 429
trae el mismo `code` pero sin `Retry-After` ni `retryAvailableAt`.

Antes (hasta v0.29.0+40) eran 3 errores en una hora fija desde el primero, sin hora de fin en el
429; QA lo reportó en STCERTIFAP-9 («debe bloquear 10 min la primera vez y crecer»).

QA (2026-12-08): tras el tercer error el botón seguía activo, cada toque devolvía el mensaje del
servidor y no había forma de saber cuándo volvía. Decisiones de Ezequiel:

- **Lo que diga el servidor.** El 429 manda: `Retry-After`, o `retryAvailableAt` si la cabecera
  no sirve (`error_mapper.dart`). Sin ninguno de los dos (bloqueo del padrón), una hora desde el
  429, que nunca es menos que lo que falta.
- **Un freno compartido.** Lo pone cualquiera de las dos pantallas y lo respetan las dos: Perfil ›
  Biometría, «Vincular teléfono» y «Cambiar clave». `BiometricSignin.enroll` pasa cada rechazo a
  `CurrentPasswordLockout.record` (así cubre todos los caminos de activación) y la ruta de «Cambiar
  clave» hace lo mismo con su resultado.
- **Se guarda por usuario** en `SecureStorage` (`security.current_password_locks.v2`: usuario →
  fin en UTC, nada sensible), así que cerrar y abrir la app no vuelve a habilitar el botón. Al
  leerlo se descartan los vencidos. La clave sin `.v2` (los bloqueos de una hora de v0.29.0) se
  borra al arrancar sin leerla: podían durar más que el del backend, y si la cuenta sigue
  bloqueada, el próximo 429 trae la hora exacta.
- **Aviso antes del freno.** La clave incorrecta dice «Clave incorrecta. Si te equivocas 3 veces,
  tendrás que esperar al menos 10 minutos para intentarlo de nuevo.», en la hoja y en «Cambiar
  clave». «Al menos»: el primer bloqueo es el más corto. No cuenta los intentos que quedan: el
  backend no lo dice y el contador es compartido, así que tras el tercer error el botón sigue
  activo y el bloqueo aparece con el cuarto intento.

Con el freno, el botón de envío se deshabilita y `CurrentPasswordLockBanner` muestra «Espera para
volver a intentarlo — Escribiste mal tu clave 3 veces. Por tu seguridad, podrás intentarlo de nuevo
en 9:48. Puedes seguir entrando a la app con tu clave.». La última frase evita que la persona crea
que se le bloqueó la cuenta. En «Vincular teléfono», «Ahora no» sigue disponible. Al llegar a cero
el botón vuelve solo, aunque el timer se haya atrasado con el teléfono dormido (`expireIfDue`).

**Caso conocido:** si el padrón dice que la cuenta está bloqueada (por ejemplo, el bloqueo de
`signin`, 423 de 5 minutos, ver [auth](auth.md)), el 429 llega sin hora y la app frena una hora.

Fuera de alcance: el paso de biometría del alta usa la clave recién creada, así que el freno ahí
es casi imposible; si llega, muestra su mensaje de siempre y deja continuar sin activar.

### Diagnóstico de los fallos de la llave en Android

`PluginDeviceKeyService` deja en el log de depuración (`[device_key]`, solo debug) el código y el
texto crudos del plugin cuando crear o firmar no sale bien. Varios códigos (`unknown`,
`promptError`, `notInteractive`, `authenticationFailed`, `passcodeNotSet`) terminan en el mismo
«No pudimos usar la biometría…», así que sin el log no se sabe cuál fue. Hipótesis abierta del
fallo de QA (2026-11-30): `biometric_signature` 13.3.0 pide StrongBox si el teléfono lo declara y,
sin attestation, no reintenta en el TEE; un StrongBox que rechace la llave sale como `unknown`. En
el emulador (sin StrongBox) la llave se crea bien. Para confirmarlo hace falta el teléfono con
`adb logcat | grep device_key` en una build debug.

## Decisiones de diseño

Las de Ezequiel (2026-11-24):

- **D1. Clave del registro.** En los flujos de alta, la recién escrita, solo en memoria; en Perfil y
  en el onboarding pendiente, la hoja. Nunca se guarda la del login general para un flujo posterior.
- **D2. Cambio de biometría del sistema.** La llave se invalida si se agrega o cambia una huella o un
  rostro (`setInvalidatedByBiometricEnrollment`, `.biometryCurrentSet` en iOS). Sin PIN de respaldo.
- **D3. Otra persona entra con clave.** Los logins de persona (el general y los de `/activate`)
  borran la llave de la anterior (`claimsDevice`). El de la empresa o de quien la opera no: nadie
  pierde su biometría por entrar con el usuario de la empresa.
- **D4. `biometric_signature` 13.3.0**, con versión fija y código nativo revisado (sin red ni logs;
  solo `USE_BIOMETRIC`). Alternativa descartada: canal nativo propio (plan B si el pentest rechaza la
  dependencia).

Las mías, anotadas en el registro de la implementación:

- El aviso del sistema sale solo **una vez por arranque en frío** (`BiometricAutoPrompt`). No tras
  «Cerrar sesión», un `forceLogout` ni un rechazo: queda el enlace.
- «Recordar usuario» ya no controla la biometría. Con biometría activa se precarga el dueño de la
  llave, aunque haya otro usuario recordado.
- «Cambiar clave», «Olvidé mi clave» y el cierre de la recuperación o reactivación olvidan la llave
  local **solo si es de esa cuenta** (`forgetFor`), sin volver a registrar: el backend ya desactivó
  su equipo. La de otra cuenta, o la de una empresa, no se toca.
- `status()` olvida lo local si el backend ya no lista este equipo (se activó en otro teléfono). Un
  registro de **otra** cuenta no cuenta como activo y no se toca.
- Si la app arrancó con la sesión restaurada, el primer login del proceso es el de «Cerrar sesión»:
  ahí tampoco sale el aviso solo.
- Desactivar sin red no borra nada: no puede quedar activo en el servidor creyendo que se apagó.
- La clave retenida vence por fecha (se comprueba al pedirla) y no con un `Timer`, que quedaba vivo
  en cada flujo que terminaba antes del paso de biometría.
- El enlace conserva el texto del diseño, «Ingresar con llave de acceso».
- `deviceName` es «iPhone» o «Android»: el modelo exacto necesita `device_info_plus`, sin aprobar.

## Fuera de alcance

- Biometría en el login de empresa / operador: la sesión que abre el endpoint es la personal.
- Varios equipos por cuenta (el backend admite uno).
- Atestación de hardware de la llave (el backend no la pide).
- PIN del teléfono como respaldo de la biometría.

## Tests

| Archivo | Cubre |
|---|---|
| `test/core/session/login_username_test.dart` | Enmascarado `LoginUsername.mask` para nombres largos, cortos y vacíos |
| `test/core/device/device_key_service_test.dart` | Configuración de la llave (EC, invalidación, sin PIN), `isKeyValid`, alias, mapeo de cada `BiometricError`, excepciones del plugin |
| `test/core/biometric/biometric_repository_test.dart` | Mapeo DTO → entity, cuerpos exactos, `skipAuth` en reto, entrada y `revokeWith`, `code` de los errores, el fake |
| `test/core/biometric/biometric_credential_store_test.dart` | Guardar, leer, JSON roto, borrar la copia vieja del JWT |
| `test/core/biometric/biometric_signin_test.dart` | El mensaje firmado, qué borra cada rechazo, registro fallido borra la llave, `keyStillValid`, `unlinkWithBiometrics` con revocación en `finally`, `status` contra el servidor, `keepOnlyFor` |
| `test/core/biometric/phone_link_store_test.dart` | Banderas locales (`offerSeen`, `rifWithoutBiometrics`, `disabledByBiometricChange`), comprobante guardado, JSON corrupto y `clearFor` |
| `test/core/device/biometric_service_test.dart` | Mapeo de cada `LocalAuthExceptionCode` a `BiometricAuthResult` (la tabla cubre todos), «no reconocida» de iOS y el texto de cada desenlace |
| `test/core/biometric/phone_link_service_test.dart` | Desactivar (incluido el bloqueo del sistema → `BiometricDeactivateDenied`), `activate`, `refreshReceipt`, `unlinkFromLogin`, `unlinkFromSession`, `checkOnLoginOpen`, `afterPasswordLogin`, `forgetFor`, `keepOnlyFor` y `offerEligibility` |
| `test/core/biometric/pending_biometric_password_test.dart` | Una entrega, vencimiento, sin temporizadores vivos |
| `test/core/biometric/enroll_biometrics_test.dart` | Clave retenida sin hoja; sin ella, la hoja |
| `test/core/widgets/biometric_password_sheet_test.dart` | Clave incorrecta deja la hoja abierta con el aviso del freno; otros desenlaces (el 429 incluido) la cierran |
| `test/core/session/current_password_lockout_test.dart` | Qué fallos frenan y cuánto (`Retry-After` o una hora), el aviso de la clave errada, descartar la clave de v0.29.0, guardar por usuario, sobrevivir al cierre, descartar vencidos, almacén roto o ilegible, `expireIfDue` y el timer |
| `test/core/widgets/current_password_lock_banner_test.dart` | Texto, cuenta regresiva, lector de pantalla en minutos y fin del freno al llegar a cero |
| `test/features/auth/presentation/link_phone_screen_test.dart` | Con el freno, «Activar» deshabilitado y «Ahora no» disponible |
| `test/core/widgets/unlink_phone_sheet_test.dart` | Confirmación, textos desde login y Perfil, cancelación, error y sello «Teléfono desvinculado» |
| `test/features/auth/presentation/auth_notifier_test.dart` | Entrar con biometría y sus desenlaces, aviso de sesión abierta, D3 solo con `claimsDevice`, `PasswordLoginMarker` solo tras clave, logout conserva la llave y vacía la clave retenida |
| `test/features/auth/presentation/linked_login_card_test.dart` | Tarjeta vinculada, accesos rápidos, estado sin señal y acciones secundarias |
| `test/features/auth/presentation/login_screen_test.dart` | Vista vinculada, 3 fallos biométricos, aviso de biometría cambiada, desvincular desde el login, franja sin señal, enlace y login con clave reclama el teléfono |
| `test/features/credentials/data/tax_id_receipt_codec_test.dart` | Ida y vuelta de los 28 campos de `TaxIdReceipt` y tolerancia a JSON corrupto |
| `test/features/credentials/data/saved_rif_fetcher_impl_test.dart` | Adaptador real de `SavedRifFetcher` sobre `CredentialsRepository` |
| `test/features/credentials/presentation/linked_tax_id_screen_test.dart` | Mi RIF offline (QR, fecha, estado vacío y apertura del comprobante offline sin «Actualizar RIF») |
| `test/features/home/presentation/quick_access_offer_sheet_test.dart` | Oferta única tras login con clave, «Ahora no», activación con clave, RIF sin guardar, aviso de otro teléfono y exclusión en empresa/biometría |
| `test/features/profile/presentation/profile_screens_test.dart` | `ProfileScreen` y `QuickAccessSettingsScreen` (activar, bloqueos, freno de la clave actual nuevo y guardado, otro teléfono, Mi RIF sin biometría, «Actualizar», desvincular con y sin red, desactivar con bloqueo del sistema, responsive 320px/160%) |
| `test/core/router/*` | Rutas públicas de Mi RIF, `PendingDeepLink` para `/facturas/nueva`, «Cambiar clave» y «Olvidé mi clave» borran llave y datos locales, paso de biometría con clave retenida |

**No cubren** la criptografía real ni el aviso del sistema: el plugin está mockeado y el simulador
no tiene Secure Enclave ni Keystore con biometría. Eso se prueba en un teléfono físico contra dev
(ver «Lo que le toca a la app» en [backend-pendientes.md](../backend-pendientes.md)).
