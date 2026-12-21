# Feature: profile

La cuenta de quien inició sesión: identidad, domicilios, seguridad, empresas y verificación de
identidad. Sigue el prototipo v3 (`grupos/perfil-datos.tsx` y `grupos/ayuda.tsx`) desde la fase 7
(2026-11-04). **Real:** `GET /api/taxpayers/profile/me`, `GET`/`PUT addresses/me`, `PUT /api/user/password` (cambiar clave), las empresas de la sesión (`/me`), el
reingreso biométrico y, **desde el 2026-11-11, el cambio de correo y teléfono principal** (y desde
el 2026-11-16 el secundario) con un código al dato nuevo (`/api/user/contact-change/*` de
auth-service).
**Desde el 2026-11-18 también las invitaciones** de las empresas: ver «Invitaciones reales».
**Simulado:** nada en Empresas.
**Quitado el 2026-11-10** por no tener backend: la foto, las otras direcciones, el 2FA, las sesiones
activas y la verificación de identidad simulada. Ver «Lo que se quitó». **Las otras direcciones
volvieron el 2026-12-02** con el servicio real (B-30): ver «Otras direcciones».

## Qué resuelve

Es el único lugar de la app que habla de *la cuenta que entró* —la persona, o la empresa cuando la
cuenta es de una empresa— y no del contribuyente activo. Reúne lo que
uno va a buscar cuando algo anda mal —cambiar la clave, apagar la huella, cambiar el domicilio— y
el índice hacia el resto de los ajustes.

## Endpoints que consume

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/api/taxpayers/profile/me` | — (Bearer) | perfil del padrón (ver `TaxpayerProfileDto`) | Lo consume `core/taxpayer/`, compartido con Inicio y RIF, con caché de sesión. 403 a funcionarios, 404 si la cuenta no tiene contribuyente |
| `GET` | `/api/taxpayers/addresses/me` | — (Bearer) | lista de direcciones; la fiscal trae `"fiscal": true` (ver `TaxpayerAddressDto`) | Detalle del domicilio y precarga del formulario. Trae lo que `profile/me` no: punto de referencia y el `typeCode` de vía, edificación, local y sector |
| `GET` | `/api/v1/catalogos/{tipo}` | padres geográficos como query | `[{codigo, descripcion, terminal}]` | Texto de los tipos en el detalle y selectores del formulario. Caché en memoria compartida con el onboarding |
| `POST` | `/api/taxpayers/addresses/me/others` | `OtherAddressRequestDto` | 201; la app no lee el cuerpo y vuelve a pedir la lista | **Otras direcciones (B-30, `../docs/2026-11-30-otras-direcciones-y-situacion-rif.md`).** El cuerpo es la ubicación de `PUT addresses/me` más `addressTypeCode`. Ver «Otras direcciones» |
| `PUT` | `/api/taxpayers/addresses/me/others/{id}` | `OtherAddressRequestDto` | 200; no se lee | Reemplazo: viaja la ubicación completa y se reenvía la `webPage` de la fila, leída antes. Si la fila ya no está en esa lectura no se escribe. Sin reintento automático |
| `DELETE` | `/api/taxpayers/addresses/me/others/{id}` | — | 204 | Borra la fila del padrón; no se deshace. Sin reintento automático |
| `PUT` | `/api/taxpayers/addresses/me` | `UpdateFiscalAddressRequestDto` | la dirección guardada | **La misma escritura del paso 7 del onboarding**, por el mismo repositorio: reenvía la página web, audita y renueva el certificado electrónico. Sin reintento automático. 403 al autorizado por internet (`TAXPAYER_ADDRESS_UPDATE_FORBIDDEN`), y 403 `TAXPAYER_ADDRESS_SIGNER_UNKNOWN` a una cuenta antigua sin el dato de quien actúa, con su propio texto («No pudimos identificar quién hace el cambio…»); desde el 2026-11-17 decide el `code` y, sin él, el estado. 409 `TAXPAYER_UPDATE_COOLDOWN` con `retryAvailableAt`: hubo otra actualización hace menos de 48 h (tax-payer, desde 2026-11-06); se muestra el texto del servidor, que trae la fecha. Cualquier otro 409 es la fila que cambió en el medio. **Sin domicilio fiscal lo crea** (backend `12887e1c`, develop, 2026-11-16) y responde 200 con la fila nueva, sin teléfonos; antes respondía 404. La usan la edición del domicilio y el asistente "Actualizar RIF". Con la sesión cambiada a una empresa pide `MANAGE_COMPANY_DATA` desde el 2026-11-26 (T1): sin él, 403 `COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE`, y la app ya no ofrece el asistente |
| `GET` | `/api/user/contact/me` | — (Bearer) | `{email, primaryPhone, secondaryPhone}` | auth-service, `identity:read`. Lo que muestra Editar perfil: es la fuente con la que el servicio de cambio decide «sin cambio». El teléfono llega `+58414…` y se muestra `0414 123 4567`. Si falla, Editar perfil cae al valor de `profile/me` |
| `GET` | `/api/user/contact-change/availability` | — (Bearer) | `{email, primaryPhone, secondaryPhone}`, cada uno `{editable, retryAvailableAt?}` | auth-service (`445829b2`). Al abrir Editar perfil: un dato con `editable: false` no se puede tocar y muestra desde cuándo se podrá. `retryAvailableAt` es ISO 8601 en hora de Caracas. **Orientativo**: el guardado vuelve a comprobar y responde el 409. Si falla, todo queda abierto |
| `POST` | `/api/user/contact-change/otp` | `{channel: EMAIL\|SMS, destination}` | `{result: SENT, verificationId, channel, maskedDestination, expiresAt, attemptsLeft}` o `{result: UNCHANGED}` | Código al dato **nuevo**. Sin reintento automático (cada uno envía un correo o un SMS). 60 s entre códigos y 5 por hora (429). **No revisa la ventana de 48 h**: la pantalla la avisa antes de enviar |
| `PUT` | `/api/user/contact-change/email` | `{email, verificationId, code}` | `{email}` | Comprueba el código en la misma petición que guarda. Errores en la tabla de «Cambio de correo y teléfono» |
| `PUT` | `/api/user/contact-change/primary-phone` | `{phone, verificationId?, code?}` | `{primaryPhone}` | El teléfono principal es el destino de los SMS. Sin código solo cuando el móvil ya es ese destino. La app no usa `secondary-phone` |
| `PUT` | `/api/user/contact-change/secondary-phone` | `{phone, verificationId?, code?}` | `{secondaryPhone}` | Desde el 2026-11-16. Solo escribe `TELEFONO_2`: el destino de los SMS no cambia. Solo móvil venezolano, código por SMS al número nuevo, sin código si ya es el destino de los SMS. Su propia ventana de 48 h. 404 `CONTACT_CHANGE_NO_ADDRESS` sin direcciones |
| `PUT` | `/api/taxpayers/email/me` | `UpdateEmailRequestDto` | el correo guardado | **Retirada por backend el 2026-11-11** (404 en dev). Quitada de la app (API, DTO y repositorio) el 2026-11-11 |
| `PATCH` | `/api/taxpayers/phones/me` | `UpdatePhonesRequestDto` | la dirección fiscal | **Retirada por backend el 2026-11-11**, igual que el correo (y su `GET`). Quitada de la app el 2026-11-11 |
| `GET` | `/api/user/security` | — (Bearer) | `{passwordChangedAt}` | «Última vez: hace N meses» en Cambiar clave (2026-11-26). ISO-8601 con `-04:00`, o `null` si nunca se cambió: entonces la fila va sin dato, igual que si la lectura falla. Con el token de una empresa, la fecha de la persona. Se vuelve a pedir al cambiar la clave |
| `GET` | `/api/auth/sessions` | — (Bearer) | `[{sid, channel, current, device?, signedInAt?, pendingRecognition}]` | «Dispositivos y sesiones» (2026-11-26). Una sesión por canal; con el token de una empresa, las de la persona. 503 `SESSION_STORE_UNAVAILABLE` con su texto |
| `GET` | `/api/auth/sessions/notices` | — (Bearer) | `[{sid, device, channel, signedInAt, sessionActive}]` | Avisos de dispositivo nuevo sin responder, también de sesiones ya cerradas. Hasta 50, vencen a los 180 días |
| `DELETE` | `/api/auth/sessions/{sid}` | — (Bearer) | 204 | Cierra otra sesión. Sin reintento: un timeout repetido daría 404. 404 `SESSION_NOT_FOUND` → recarga y «Esa sesión ya no estaba abierta.» |
| `POST` | `/api/auth/sessions/{sid}/recognition` | `{recognized}` | 204 | «Sí, soy yo» / «No soy yo». Con `false` el servidor cierra esa sesión y olvida el dispositivo. Siempre 204, también con un `sid` que no es suyo |
| `PUT` | `/api/user/password` | `{currentPassword, newPassword, confirmation}` | 204 | «Cambiar clave» (`auth-service`, `identity:write`). El token no se renueva. Desde el 2026-11-26 cierra las sesiones de los otros canales. Sin reintento automático: cada intento con la clave actual cuenta. 400 con el mensaje del servidor (confirmación distinta, igual a la actual, fuera de las reglas); la clave actual incorrecta (`USER_INCORRECT_PASSWORD`) muestra un texto propio que avisa del freno. 429 `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS` tras 3 claves actuales erradas en una hora, compartidas con la activación de la biometría (ver «Freno de la clave actual» en [biometric-signin](biometric-signin.md)). 403 con la sesión cambiada a una empresa |

| `POST` | `/api/taxpayers/relationships/me/companies/{rif}/leave` | `{}` (sin motivo) | `{rif, endedRelations[], endedOn}`; la app no lo lee | **Salir de esta empresa** (B-06, backend `e1a2d2409`, desde el 2026-12-07). Termina todas las relaciones de la persona con la empresa. Sin reintento automático. 404 `RELATIONSHIP_LEAVE_NOT_FOUND` y 409 `RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE` son desenlaces, no errores. 403 dentro de una empresa. Ver «Salir de una empresa» |

`companies()` son las empresas de la sesión (`/me`). `companiesSince()` lee
`GET /api/taxpayers/relationships/me` (`RelationshipsSource`, en `core/relationships`) para el
«Desde» de la ficha: por RIF sin guiones, la fecha `startedOn` más antigua de cada empresa
(`companiesSinceOf`). Una relación sin RIF (la empresa no está en la base nueva) o sin fecha no
cuenta. Con `USE_FAKE_AUTH` responde la demo, porque el token falso no existe en dev.
El detalle del servicio y sus diferencias con la documentación está en
[backend-api.md](../backend-api.md).

## Modelo de datos

- **DTO**: `TaxpayerProfileDto` y `TaxpayerAddressDto`, en `core/taxpayer/` porque los comparten
  varias features.
- **Mapeo** (`data/taxpayer_user_profile_mapper.dart`): nombre, RIF (`J-31337166-1`), correo,
  teléfono principal y dirección corta toda en mayúsculas (`CARACAS, MUNICIPIO LIBERTADOR`; sin dato, `NO REGISTRADO`) para la fila del menú, con
  el formateo común de `TaxpayerFormat`. Lo que el contrato modela y no vino es **"No registrado"**.
- **Mapeo del domicilio** (`core/taxpayer/fiscal_address_mapper.dart`): la fila fiscal de
  `addresses/me` → `FiscalAddress`, la misma entity del formulario. La geografía trae su
  descripción; los tipos solo traen el código, y su texto sale del catálogo. Un código que el
  catálogo no publica se conserva con el código como texto (perderlo cambiaría la dirección al
  guardar). Los blancos del padrón son ausencias.
- **Entities** (`domain/entities/`):
  - `FiscalAddress` (de `core/taxpayer/`) — el domicilio completo del detalle y del formulario.
  - `UserProfile` — freezed, con `initials` derivado.
    `certificate` y `linkedCompanies` son **nullable**: el backend no los expone. `certificate`
    puede rellenarse en `dev`; `linkedCompanies` queda en `null` en todos los ambientes porque
    inventar una asociación cambia el contenido y la navegación del perfil. `givenNames` y
    `surnames` salen de `firstName` y `lastName` del padrón (en una empresa, la razón social va en
    `givenNames` y `surnames` queda en `null`). Desde el 2026-11-23 no hay `identityVerified` ni
    `completeness`: «Identidad verificada» la decide la sesión (PER-07) y el diseño final no lleva
    «Completitud» (DECISIONES §3, PER-06). `fiscalYearEnd` (`31/Diciembre`) sale de
    `profile/me.fiscalYearEnd` y lo muestra el paso 1 del asistente "Actualizar RIF".
  - `RifUpdate` — freezed, el pedido del asistente: el domicilio nuevo (`null` es "no se pide") y
    su `WriteOutcome` (`WritePending`, `WriteSaved`, `WriteFailed(message)`). Desde el 2026-11-11
    no lleva correo ni teléfono: se cambian en Editar perfil.
  - `contact_change.dart` (Dart puro): `ContactKind` (`email`, `phone`), `AccountContact`,
    `ContactCodeRequest` (`ContactCodeSent` con `verificationId`, destino enmascarado y
    vencimiento; `ContactUnchanged`), `ContactChangeRejection` (`retryCode`, `newCode`,
    `retrySave`, `stop`, `invalid`), `ContactChangeReply` (`Ok`, `Rejected` con el texto del
    servidor, `Failed`) y `nationalPhone()`, que lleva `+58414…` a `0414…`.
  - `LinkedCompanyDetail` — escrita a mano: empresa, RIF, rol y estado.
- **Campos derivados**: `UserProfile.initials`.

## Estados

Tres `AsyncNotifier`: `profileProvider`, `linkedCompaniesProvider` y `biometricAccessProvider`. En
memoria y limpio al cerrar sesión: `companyInvitationsProvider`. Para el domicilio:

- `fiscalAddressProvider` (`AsyncNotifier<FiscalAddress?>`, sin reintento automático): el domicilio
  de `addresses/me`. `null` es "el padrón no tiene domicilio fiscal", no un error.

- `rifUpdateProvider` (`Notifier<RifUpdate>`, `autoDispose`): el asistente "Actualizar RIF". Lo
  observa el asistente. `submit()` escribe el domicilio y, al reintentar, solo si no quedó
  guardado. Si guardó, invalida `profileProvider` y `fiscalAddressProvider`.
  Una escritura que lanza, aunque el repositorio promete no hacerlo, cuenta como fallida: el envío
  nunca queda trabado.

Para el cambio de correo y teléfono:

- `accountContactProvider` (`Future<AccountContact?>`, sin reintento automático): `contact/me`;
  `null` si falla.
- `contactChangeAvailabilityProvider` (`Future<ContactChangeAvailability>`, sin reintento
  automático ni `keepAlive`): `contact-change/availability`, que se vuelve a pedir cada vez que se abre
  Editar perfil porque la ventana vence sola. `ContactChangeAvailability.open` si falla. El flujo lo
  invalida al guardar y ante un rechazo sin salida (un 409 que la consulta no vio).
- `contactChangeFlowProvider` (`Notifier<ContactChangeState>`, `keepAlive` porque vive entre dos
  rutas): `start(kind)`, `submitValue`, `submitCode`, `resend` y `reset`. Cada paso devuelve un
  `ContactChangeOutcome` que el router traduce: `AskCode` (ir al código), `Saved` (volver con el
  aviso de éxito), `Stay(message, needsNewCode)`, `Retry(message)` (mismo código) y `Stop(message)`
  (volver a Editar perfil con el error, que queda en `stopMessage` hasta el próximo `start`, hasta
  salir de Editar perfil por cualquier camino —un `PopScope` llama a `reset`— o hasta cerrar la
  sesión o cambiar de identidad, que lo vacían). Al guardar invalida `accountContactProvider`, `profileProvider` y la caché de
  `TaxpayerProfileSource`.

`profileAddressRepositoryProvider` elige el repositorio con el criterio de `profileRepository`: sin
sesión, la demo; con sesión, el real (que con `USE_FAKE_AUTH` ya es la demo).

**Ninguno observa `activeProfileProvider`**, y ahí está la diferencia con la Cartelera y el Wallet:
Perfil habla de la cuenta de la sesión, y cambiar el perfil activo no cambia quién es. Recargarlo al conmutar de perfil sería una consulta inútil y un
parpadeo sin motivo. Hay un test que lo fija con `verify(...).called(1)`.

## Rutas

| Ruta | Pantalla |
|---|---|
| `/home/perfil` | `ProfileScreen`, rama del shell |
| `/perfil/editar` | `EditProfileScreen` |
| `/perfil/editar/correo`, `/perfil/editar/telefono`, `/perfil/editar/telefono-secundario` | `ContactInputScreen` del onboarding, con la nota de 48 h |
| `/perfil/editar/correo/codigo`, `/perfil/editar/telefono/codigo`, `/perfil/editar/telefono-secundario/codigo` | `OtpVerificationScreen` del onboarding |
| `/perfil/seguridad/clave` | `ChangePasswordScreen`, directo desde la fila «Cambiar clave» de Perfil. Hasta el 2026-12-02 pasaba por `/perfil/seguridad` («Seguridad y privacidad», del prototipo), que repetía «Autenticación biométrica» y «Dispositivos y sesiones» de la sección Seguridad de Perfil y obligaba a tocar «Cambiar clave» dos veces (reporte de QA). Se quitó; un aviso `SECURITY` abre Dispositivos y sesiones y la tarjeta del Inicio `perfil/seguridad` abre Perfil |
| `/perfil/seguridad/sesiones` | `ActiveSessionsScreen` («Dispositivos y sesiones»), desde Perfil, los avisos `ACTIVE_SESSIONS` y `SECURITY` |
| `/perfil/biometria` | `BiometricAccessScreen` |
| `/perfil/empresas` | `LinkedCompaniesScreen`. Con `?vista=requests` abre en Solicitudes |
| `/perfil/mis-empresas` | `MyCompaniesScreen`, desde «Ver todas (N)» de Perfil |
| `/perfil/domicilio` | `FiscalAddressScreen` (Domicilios), con el domicilio fiscal y «Otras direcciones» |
| `/perfil/domicilio/direccion` | `OtherAddressFormScreen`: agregar otra dirección. Con `?id=<id>` la edita; si ese `id` ya no está en la lista, dice que no está registrada y no muestra campos |
| `/perfil/rif/actualizar` | `RifUpdateScreen`. Con `?intento=domicilio` abre en el paso 2. Con la sesión de una empresa sin `MANAGE_COMPANY_DATA` (o con `/companies/me/session` caído) la ruta pasa `blockedMessage` y se ve el motivo en vez del asistente (T1, 2026-11-26; ver `company.md`, «Permisos por cargo») |

`ProfileDestination` se enumera **sin `default`**: agregar uno rompe la compilación hasta que alguien
decida a dónde va. `support`, `terms` y `reportProblem` abren sus pantallas de [support](support.md).

**Cambiar clave usa `PUT /api/user/password` desde el 2026-11-10**: clave actual, nueva y su
confirmación, con las reglas de `StrongPasswordRule`. Antes era «Olvidé mi contraseña» con la cuenta
de la sesión (captcha y código), el único cambio de clave que había. La sesión sigue abierta: el
backend no renueva el token. Con la sesión cambiada a una empresa (`SessionLinks.isSwitched`) la
pantalla no deja cambiarla y explica que hay que volver al perfil personal: el servidor responde 403
porque la clave no es de quien está operando. `PasswordChangeRepository` tiene la real y la demo de
`USE_FAKE_AUTH`, que acepta la clave de la cuenta demo.

**Freno de la clave actual (2026-12-08, escalado desde 2026-12-10).** El backend cuenta los intentos
con la clave actual por cuenta y los comparte con la activación de la biometría: 3 errores bloquean
10 minutos (luego 20, 40 y 60) y responde 429 sin mirar la clave, con `Retry-After`. Con el 429 la ruta guarda el freno (`CurrentPasswordLockout`) y la pantalla recibe
`lockedUntil`: «Guardar clave nueva» se deshabilita y `CurrentPasswordLockBanner` cuenta lo que
falta, en lugar del error del servidor. La clave actual incorrecta dice «Clave incorrecta. Si te
equivocas 3 veces, tendrás que esperar al menos 10 minutos para intentarlo de nuevo.». Detalle en
[biometric-signin](biometric-signin.md#freno-de-la-clave-actual-2026-12-08).

Desde el diseño del 12/11 la pantalla muestra «Tu usuario es …» arriba (`sessionUsernameProvider`) y,
al guardar, el formulario se va y confirma con `PasswordReadyView`: «Tu clave nueva sirve en la app y
en la web», las pastillas SeniatApp y Portal web, el usuario y «Desde ahora entras con esta clave en la app y en el portal web.».
«Continuar» vuelve a Seguridad.

## Pantallas (fase 7)

- **Perfil:** tarjeta con avatar (iniciales), nombre, RIF, la etiqueta «Identidad verificada» y el
  lápiz de Editar perfil. La etiqueta sale en todos los ambientes cuando la sesión tiene el
  onboarding hecho (`SessionController.onboarding == none`, el claim `onboarding` de `/me`): quien
  llega a Perfil ya pasó la cédula y el rostro. Con `unknown` (`/me` no respondió) no se afirma
  nada (PER-07). Grupos del diseño del 21/11: Mi cuenta, Seguridad, Comunicación («Preferencias de
  notificaciones · Cuáles te avisan en el teléfono») y Soporte. Desde el 2026-11-23 no hay
  Apariencia (PER-04), ni Completitud (PER-06), ni «Gestión empresarial» en el perfil de empresa:
  Usuarios autorizados está en Servicios y en los accesos (PER-05). Desde el 2026-11-21 Seguridad
  ya no lleva «Verificar identidad»: la cédula y el rostro se validan en el onboarding (diseño
  final, DECISIONES §3). El perfil de empresa usa la misma pantalla, así que le aplica igual.
- **Perfil › Aprende en un minuto** (PER-02, desde el 2026-11-23): debajo de la tarjeta, en los dos
  perfiles, la fila de videos destacados (`HelpVideoRail`). Una tarjeta abre su video y «Ver todos»,
  «Videos de ayuda» (`ProfileDestination.helpVideos`). Ver [support](support.md).
- **Perfil › Mis empresas** (diseño del 21/11, `MyCompaniesSection`): una sección propia debajo de
  la tarjeta, solo en el perfil personal, que crece con la cantidad. Sin empresas, «Tus empresas
  aparecerán aquí cuando una te dé acceso.»; con una, su tarjeta (avatar de 44, «RIF J000000011,
  accionista») con **Cambiar a esta empresa**; con dos o más, «Mis empresas (N)», las tres primeras
  por nombre (tocar una cambia de perfil) y «Ver todas (N)», que abre la pantalla Mis empresas.
  Debajo, la misma pieza que el pie de la hoja «Cambiar de perfil» (`CompanyRequestsActions`):
  **Solicitudes e invitaciones** con el número en rojo y la frase de lo que espera («Una invitación
  por responder y una solicitud en espera de aprobación», DECISIONES §11), y **Vincular otra
  empresa**. La fila suelta «Mis empresas» de Mi cuenta ya no está.
- **Mis empresas** (`MyCompaniesScreen`, para ADMINISTRAR; cambiar es la hoja): «Toca una empresa
  para ver su ficha.», el buscador «Busca por nombre o RIF» fijo arriba al desplazar
  (`PinnedHeaderSliver` en `InternalScaffold.slivers`), «Todas» por nombre o, con búsqueda o
  filtro, «Resultados (N)». Con 20 o más, títulos por letra fijos debajo del buscador y el botón de
  filtros con el **Rol** (solo si hay roles distintos). Sin resultados, «Prueba con otro nombre o
  con el RIF» y **Limpiar filtros**. Tocar una abre la **ficha** (hoja «Empresa»): avatar de 52,
  nombre, RIF, «Tu rol», «Desde» (si se conoce) y **Cambiar a esta empresa**.
- **Seguridad:** solo la biometría y «Cambiar clave», las dos reales. «Cambiar clave» de Perfil llega
  aquí, como el prototipo, y de aquí a `ChangePasswordScreen`.
- **Biometría:** `biometricAccessProvider` da el `BiometricDeviceStatus` de `BiometricSignin`
  (registro local cruzado con `GET biometric/credentials`). Activar abre la hoja «Confirma tu clave»,
  crea la llave del teléfono y registra el equipo; muestra el nombre del equipo y su último uso, y
  avisa si la cuenta está activa en otro teléfono. Desactivar llama al `DELETE`; sin red avisa y sigue
  activa. Operando como empresa, sin sensor o sin usuario lo explica sin pedir la clave; cancelar no
  explica nada. «Cambiar clave» con éxito borra la llave local. Detalle en
  [biometric-signin.md](biometric-signin.md).
  «Activar acceso biométrico» va sin barra de título, con la flecha flotante y el círculo de 96 con
  la huella (PER-15); los textos dicen «huella o rostro» (DECISIONES §10, PER-13). Activada
  conserva **Desactivar**, aunque el diseño solo muestre la tarjeta (PER-14, decisión por defecto
  de la fase 5).
- **Editar perfil:** nombre, sin foto; «Correo» y «Teléfono» abren su cambio (ver «Cambio de correo
  y teléfono»). La nota es la del diseño: «El nombre, la cédula y el RIF vienen del SAIME y del
  SENIAT; no se cambian desde aquí.»
- **Domicilios:** el fiscal, que se cambia desde Actualizar RIF, y debajo «Otras direcciones» (desde
  el 2026-12-02, ver esa sección). La hoja y la nota del fiscal dicen que actualiza el RIF, no
  «solicitud» ni «verificación»: la escritura es inmediata. Sin domicilio fiscal (desde el
  2026-11-17) ofrece «Registrar domicilio fiscal», con la misma hoja, que abre el asistente en el
  paso 2 con el formulario vacío.
- **Actualizar RIF:** tres pasos. El 2 es el formulario del domicilio, sin casillas: es lo único que
  se cambia. Desde Domicilios entra directo al paso 2 y, hasta tener el domicilio cargado, muestra la
  carga o el error del paso 1: el formulario no se rellena si arranca vacío. Pedir el mismo domicilio
  no avanza («Modifica al menos un dato…»). Desde el 2026-11-23 (INI-27) el paso 1 dice «Presiona
  para actualizar algún dato.» y separa «Nombre(s)» y «Apellido(s)»; la dirección empieza con
  «Ciudad y estado». El paso 2 conserva «Cambia solo los datos de la dirección que necesitas
  actualizar.»: «Selecciona…» del diseño supone las casillas de correo y teléfono, que no tienen
  backend (INI-26).
- **Empresas:** las reales de la sesión, con la cuenta a la que se vuelve fuera. Desde el
  2026-11-22 (diseño del 21/11) no tiene **Vincular otra empresa**: vive en la pieza de Perfil y de
  la hoja. Las solicitudes enviadas se titulan con la empresa («EXICOL C.A», «RIF J313371661, rol
  autorizado»); los roles de solicitudes e invitaciones usan `companyRoleLabel`. La hoja de la
  invitación dice el Estado largo («Pendiente de aceptación», «Rechazada por el destinatario») y
  **Rechazar** va en rojo suave; la confirmación lleva **Confirmar** (rojo al rechazar) y
  **Cancelar**. Desde el 2026-12-07, sin motivo al rechazar, como el diseño. Se
  queda **Cancelar solicitud**, que el diseño no trae (EMP-27). Las invitaciones viven
  en `companyInvitationsProvider` (`core/profile`), el único almacén, que también lee el selector de
  perfiles; reales desde el 2026-11-18 (ver «Invitaciones reales»). «Invitaciones recibidas» no se
  muestra sin invitaciones; los tests cargan la suya con `debugInvitations`.

Todo lo que vive en memoria se limpia al cerrar la sesión.

### Salir de una empresa (B-06, 2026-12-07)

La ficha de Mis empresas (`showCompanySheet`) lleva **Salir de esta empresa** (fantasma rojo, con
el icono de salida) bajo **Cambiar a esta empresa**, como el diseño (EMP-22).

- **Solo desde la cuenta personal.** Con la sesión cambiada a una empresa
  (`SessionLinks.isSwitched`) no se ofrece: el servidor responde 403.
- **La confirmación** (`confirmLeaveCompany`) es la del diseño: la alerta roja «Dejarás de ver esta
  empresa en la app. Para volver, pide acceso otra vez con «Vincular otra empresa».», Empresa, RIF y
  Tu rol, y **Salir de esta empresa** con **Cancelar**. Mientras el servidor responde no se puede
  cerrar. **Sin biometría**, aunque el diseño la pide: ninguna confirmación de la app la usa
  (revocar, rechazar). **Sin motivo**: el diseño no lo trae y la API lo hace opcional.
- `LinkedCompaniesNotifier.leave` llama a `ProfileRepository.leaveCompany` y, si salió o ya no
  estaba, relee los vínculos de la sesión (`sessionLinksReloadProvider`, `auth/me`) y descarta el
  «Desde». La lista sale de esos vínculos, así que la empresa deja Mis empresas y el selector. Si
  la lectura falla, sale en la próxima.
- **Avisos:** «Saliste de la empresa» con su nombre; «Ya no estabas en esta empresa» (404); «No
  puedes salir de la empresa. Eres su único representante legal. Antes de salir, tiene que haber
  otro.» (409, en tuteo: el texto del servidor va en «usted»); cualquier otro fallo, «No se pudo
  completar» con el texto del servicio.
- Una sesión que la persona tuviera abierta dentro de esa empresa en otro equipo no se cierra
  (lo dice backend).
- Con `USE_FAKE_AUTH`, la demo responde que no está disponible: no hay vínculos que cambiar.

### Invitaciones reales (2026-11-18)

La empresa invita desde «Personas y accesos» (ver [company.md](company.md)) y la persona responde en
Mis empresas, vista Solicitudes. Decisiones de Ezequiel del 2026-11-18.

| Método | Path | Para qué |
|---|---|---|
| `GET` | `/api/taxpayers/relationship-requests/me?status=PENDING` | Las invitaciones son las de `origin: "COMPANY"`; las de `PERSON` son las solicitudes de la persona (`pendingCompanyRequestsProvider`, que ahora las descarta) |
| `POST` | `/api/taxpayers/relationship-requests/me/{id}/accept` | Aceptar, sin cuerpo: crea la relación ya autorizada |
| `POST` | `/api/taxpayers/relationship-requests/me/{id}/reject` | Rechazar con `{reason}` |

- **Carga.** Igual que las solicitudes: persona natural en su propia sesión, fuera de `USE_FAKE_AUTH`,
  al cambiar la identidad o las empresas, y **cada vez que se entra a Mis empresas**, porque la
  persona invitada no recibe aviso (lo dice la API).
- **Aceptar.** Confirmación del diseño, con los botones apagados mientras espera; un fallo se queda en
  la hoja con el texto del servidor. Aceptada, queda «Aceptada» y **se relee `auth/me`**
  (`sessionLinksReloadProvider`): con el token opaco `/me` lee las empresas de la base en cada llamada,
  así que basta releerlo (ver «Token opaco, sin refresh» en [auth](auth.md)). `AuthNotifier.reloadUser`
  publica el usuario nuevo sin pasar por «cargando». Si falla, la aceptada se lista como empresa
  «Activo» sin «Ir a la empresa» hasta el próximo inicio de sesión.
- **Rechazar.** Confirmación sin motivo, como el diseño (desde el 2026-12-07: backend `de8f67f87` lo
  hizo opcional; antes lo exigía y la hoja lo pedía). `reject` va sin cuerpo. Rechazada, sale de la
  lista.
- **Ya no pendiente** (la empresa la canceló, 409/404): «La invitación ya no está pendiente» y se
  vuelve a pedir la lista.
- **Solicitud aprobada.** Tenía el mismo problema del token. Desde el 2026-11-18, cuando una solicitud
  propia deja de estar pendiente y su empresa no está en la sesión, se consulta `relationships/me`: si
  la relación quedó autorizada, se renueva y se relee `/me` igual que al aceptar
  (`PendingCompanyRequestsNotifier._renewIfApproved`). Rechazada o cancelada no renueva. Para notarlo
  durante la sesión, **Mis empresas y el selector de perfiles vuelven a pedir solicitudes e
  invitaciones al abrirse**.
- **Carrera con un cambio de perfil.** Si la persona cambia a una empresa (`signin-switch`) mientras se
  renueva, `AuthInterceptor` descarta el token renovado de la cuenta anterior en vez de pisar el de la
  empresa; `reloadUser` tampoco publica un `/me` de otra persona. Vale también para la renovación
  automática, que ya tenía ese riesgo.
- **Depende del backend:** `signin-switch` y la renovación leen las empresas de la base de la cuenta.
  Una cuenta del padrón se migra a la base nueva en segundo plano con su primer `signin`; si esa
  migración fallara, la relación (que solo se escribe en la base nueva) no aparecería y el `switch`
  respondería «empresa no asociada».

### Lo que se quitó (2026-11-10)

Ezequiel pidió no mostrar nada simulado. Se borró el código; para recuperarlo, está en el commit
anterior a este cambio (`6f0b4a6`):

| Qué | Por qué | Qué hace falta del backend |
|---|---|---|
| Foto de perfil (`profilePhotoProvider`) | Vivía en memoria; el backend no guarda fotos | Un endpoint de foto |
| Otras direcciones (`OtherAddress`, `OtherAddressFormScreen`, `/perfil/domicilio/otra`) | Vivían en memoria | Guardar direcciones adicionales. **Llegó el 2026-11-30 (B-30)**: volvieron el 2026-12-02 con el servicio real y la ruta `/perfil/domicilio/direccion`, ver «Otras direcciones» |
| Verificar identidad (`IdentityVerificationScreen`, `/perfil/verificar-identidad`) | La validación y la lectura eran simuladas | Un servicio que valide el documento |
| 2FA y sesiones activas (`SecuritySettings`, `securityProvider`) | Ver `docs/backend-pendientes.md` | Ídem. **Las sesiones volvieron el 2026-11-26** con el servicio real (ver «Dispositivos y sesiones»); el 2FA sigue fuera |

### Otras direcciones (B-30, 2026-12-02)

Backend permite crear, reemplazar y borrar las direcciones que no son el domicilio fiscal
(`../docs/2026-11-30-otras-direcciones-y-situacion-rif.md`). Decisiones de Ezequiel del 2026-12-02: van en
Domicilios con la sesión que esté abierta (persona o empresa; Establecimientos no cambia), y a la persona
natural se le ofrecen los seis tipos, igual que el backend.

- **Datos (fase 2):** `OtherAddressesRepository` (`ApiOtherAddressesRepository`, y
  `DemoOtherAddressesRepository` en memoria solo con `USE_FAKE_AUTH`). La lista sale de
  `GET addresses/me` sin la fila fiscal ni las que no traen `id`, en el orden del padrón, con la
  ubicación como `FiscalAddress` (la entity del formulario). Las escrituras arman la ubicación con
  `FiscalAddress.toLocationRequest`, el mismo mapeo que el domicilio fiscal, y descartan el perfil
  cacheado: renuevan el certificado.
- **Tipos:** `OtherAddressType` (`01`–`05`, `91`) con su nombre en oración. Una fila de otro tipo
  (`06`, `90`…) llega con `type: null` e `isManaged: false`: se muestra, no se edita ni se borra.
- **Rótulo:** el padrón no guarda etiquetas («Opción 1» del diseño no existe). Es el tipo, numerado
  desde el segundo repetido («Sucursal comercial 2»); un tipo fuera de la tabla usa su descripción en
  oración. La clave es `id`.
- **Rechazos:** las escrituras devuelven `OtherAddressReply` (`Done`, `Rejected` con
  `OtherAddressRejection` y un texto de la app, o `Failed`). Por `code`: `ADDRESS_DUPLICATED` →
  `duplicated` («Esta dirección ya está registrada.», del diseño), `TAXPAYER_OTHER_ADDRESS_NOT_FOUND`
  → `notFound` (refrescar), `…_FISCAL_PROTECTED` → `fiscalProtected` (ir al domicilio fiscal),
  `…_TYPE_NOT_MANAGED` → `typeNotManaged`, `…_TYPE_INVALID` → `typeInvalid`. Los 403 del domicilio
  fiscal (`TAXPAYER_ADDRESS_UPDATE_FORBIDDEN`, `…_SIGNER_UNKNOWN`, o el estado) y el 400 sin código son
  `Failed` con los mismos textos que el domicilio.
- **Estado:** `OtherAddressesNotifier` (`otherAddressesProvider`), sin reintento automático y
  observando la identidad. Sus escrituras devuelven la `OtherAddressReply` tal cual y recargan la
  lista cuando pudo cambiar: al guardar, con `notFound` y con una respuesta que no se entendió
  (`UnknownFailure`, pudo haberse escrito). Ante un rechazo o sin red no recarga: la lista sigue igual
  y recargarla podría cambiarla por un error.
- **Domicilios:** la sección del diseño. Vacía: «No tienes otras direcciones registradas» / «Las
  direcciones no sustituyen tu domicilio fiscal.». Cada dirección es una tarjeta con su rótulo, la
  ubicación en una línea, «Referencia: …» si hay, y «Editar» y «Eliminar» (en un `Wrap`, para la
  letra grande). Una de tipo no administrado dice «Esta dirección no se puede modificar desde la
  app.» y no tiene botones. Al pie, «Agregar dirección». Si la lista falla, el error con
  «Reintentar» (secundario: el primario es el del fiscal) y sin «Agregar»: sin la lista no se sabría
  si se repite. Al recargar tras guardar se sigue viendo la lista anterior.
- **Eliminar:** la hoja del diseño, «¿Deseas eliminar esta dirección?» / «Solo afecta la dirección
  adicional seleccionada.», con «Eliminar» rojo sólido y «Cancelar». Al terminar, el aviso «Dirección
  eliminada»; si ya no estaba, el texto de `notFound` (la lista se recarga); si falla, «No se pudo
  eliminar la dirección» con el motivo.
- **Formulario (`OtherAddressFormScreen`):** «Agregar dirección» o «Editar dirección». El selector
  «Nombre o etiqueta» del diseño es «Tipo de dirección», con los seis tipos (el padrón no guarda
  etiquetas). La ubicación es `FiscalAddressFields`, la del domicilio fiscal. «Guardar dirección» y
  «Cancelar». El rechazo queda en un aviso sobre el botón y se va al tocar el formulario. Editar sin
  cambiar nada no escribe («Modifica al menos un dato de la dirección para guardar.»): la escritura
  audita y renueva el certificado. La pantalla no navega: el router recibe la respuesta, vuelve a
  Domicilios con «Dirección agregada» o «Dirección actualizada», o con el texto de `notFound` si la
  dirección ya no estaba. Al editar, la dirección sale de la lista que Domicilios ya cargó.
- **Empresa (T1):** con la sesión de una empresa, sin `MANAGE_COMPANY_DATA` las direcciones se ven
  sin botones y con el motivo de Actualizar RIF; si `/companies/me/session` falla, el motivo y
  «Reintentar». Mientras se leen los permisos dice «Revisando tus permisos en la empresa…» y no ofrece
  botones que quizás no sirvan. El formulario aplica la misma regla. La lógica es una sola,
  `_companyDataBlock` en `profile_routes.dart`, que también usa Actualizar RIF.

### Dispositivos y sesiones (2026-11-26)

Contrato en `../docs/sessions-devices-mobile.md` (backend `a2c3f0b3`). La pantalla es el
`perfil-sesiones` del diseño con lo que el backend da. Entra desde Perfil (grupo Seguridad), desde
Seguridad y por «Ir a la pantalla» del aviso `ACTIVE_SESSIONS`.

- **«¿Fuiste tú?»** arriba, solo con avisos pendientes: el dispositivo, su sistema, App o Web y
  cuándo, con «Sí, soy yo» y «No soy yo». Se responde aquí y no en la hoja del aviso, porque el aviso
  no trae el `sid` y puede haber varios (Ezequiel, 2026-11-26). Un aviso de una sesión que ya se
  cerró lleva «Sesión ya cerrada» y se responde igual.
- **El aviso de este mismo teléfono** (su `sid` es el de la sesión `current`) lleva «Este teléfono».
  «No soy yo» ahí pide confirmar: el servidor cierra la sesión actual y la app vuelve al login
  (`authProvider.logout`). En otro equipo, «No soy yo» avisa y abre Cambiar clave, como el diseño.
- **Sesiones activas:** el dispositivo o «Dispositivo desconocido» (biometría, recuperación, registro
  y sesiones de antes no lo declaran), su sistema, App o Web y la hora («Hoy, 8:42 a. m.»). La actual
  lleva «Actual»; las demás, «Cerrar».
- **Sin ciudad ni «Últimos accesos»** del diseño: el backend no los da (pedido en
  `backend-pendientes.md`, 8.2). Queda el pie «¿No reconoces un acceso? Cambia tu clave».
- **La alerta dice la regla real**: una sesión en la app y una en la web; iniciar en otro teléfono o
  navegador cierra la anterior. El diseño decía que en el teléfono podían quedar varias.
- Responder o cerrar recarga las dos listas (`ActiveSessions`, sin reintento automático). Con
  `USE_FAKE_AUTH`, `DemoActiveSessionsRepository`: solo la sesión de este teléfono.

## Decisiones de diseño

**Lo inventado no llega a producción.** Un "Validada con el SAIME" o un "87 % completo" falsos, en
una app del SENIAT, no son cosméticos. Desde el 2026-11-23 nada se rellena con la demo, **ni en
`dev`** (se quitó `includePlaceholders`): el certificado queda en `null`. Sin identidad de sesión,
`ProfileRepositoryImpl` responde un error; la demo solo existe con `USE_FAKE_AUTH`. Las métricas del
encabezado se ocultan (sin ninguna, no hay fila). Cambiar clave no tiene línea de
detalle en ningún ambiente: el «Última vez: hace 3 meses» de `dev` era inventado y se quitó el
2026-11-18, porque el backend no da la fecha del último cambio. **Mis empresas** se muestra siempre en el perfil personal, también sin
empresas: ahí están Solicitudes e invitaciones y Vincular. **«Vincular otra empresa» volvió el 2026-11-18**, real, en Empresas y
en la hoja «Cambiar de perfil» (estuvo oculto desde el 2026-11-10 por simulado). Desde el
2026-11-22 la hoja lo muestra en cualquier perfil, como el diseño: con la sesión de una empresa la
API responde 403 y la pantalla de Vincular pide volver al perfil personal. Ver «Vincular otra empresa» en
[company.md](company.md). La cantidad de empresas queda en `null` también en `dev`: mientras no exista un
dato real, el resumen no muestra la entrada, la métrica ni el nombre de una empresa de demostración.

**Con sesión, el domicilio nunca sale de la demo.** La fila lee `profile/me` y el detalle
`addresses/me`, ambos del padrón. Sin domicilio, la fila dice "No registrado" y el detalle lo dice y
ofrece registrarlo. El domicilio de demo (`DemoTaxpayerUpdateRepository
.demoAddress`, Caracas) solo aparece con `USE_FAKE_AUTH` en `dev` (desde el 2026-11-23 tampoco sin
sesión), igual que el resto del perfil; con sesión, un fallo es un error con "Reintentar", nunca la
demo. Sus códigos son reales de dev (verificados el 2026-10-07): los catálogos no tienen demo, y un
código inventado dejaría los selectores vacíos al editar.

**Sin rótulo de perfil en el encabezado.** El comp del 2026-09-25 lo quitó: el encabezado ya dice
de quién es la cuenta con el nombre y el RIF. `ownProfileLabel` sigue en `core/profile/`, sin uso en
esta pantalla.

**Sin sesión, todo sigue en demo; con sesión y sin identidad, error.** Sin sesión es lo que ven los
tests que no sobreescriben la identidad. Con sesión pero con la identidad resolviendo o fallida, caer
en la demo mostraría a otra persona como si fuera el contribuyente: `ProfileRepositoryImpl` devuelve
"No pudimos confirmar quién inició sesión" (`demoWithoutIdentity`).

**Cambiar de perfil se inyecta desde el router.** `LinkedCompaniesScreen` recibe `onSwitchProfile` y
no toca `activeProfileProvider`: mover al usuario de espacio es una acción global, y la pantalla no
tiene por qué conocerla. Es el mismo criterio que el cierre de sesión en el Inicio.

**La sesión actual no se puede cerrar desde la lista de dispositivos.** Sería un logout disfrazado de
gestión de dispositivos, y quien lo toca no espera quedar afuera. `closableSessions` lo modela en la
entity para que la vista no tenga que acordarse.

**`LinkedCompanyDetail` no reusa `LinkedCompany` del Inicio.** Aquella es lo mínimo que necesita el
selector de perfiles —razón social, RIF, estado y rol—; ésta es la ficha, con capital y estructura
accionaria. Además son features distintas y CLAUDE.md prohíbe importarlas entre sí.

## Cambio de correo y teléfono

Desde el 2026-11-11, sobre auth-service (spec
`docs/superpowers/specs/2026-11-11-profile-contact-change-design.md`). Las pantallas son las del
onboarding (`ContactInputScreen`, `OtpVerificationScreen`), armadas en
`core/router/profile_routes.dart` como lo hace la recuperación: `features/profile` no importa el
onboarding.

0. **Editar perfil.** Un dato en su ventana de 48 h (`contact-change/availability`) no se abre, y un
   aviso debajo dice «Cambiaste datos hace poco. Podrás cambiar tu correo desde el 17/11/2026 a las
   12:12.», con la hora de Caracas y el formato del 409 del servidor (`caracasDateTime`). Una fecha
   que ya pasó según el teléfono no cierra nada. Desde el 2026-11-16.
1. **Dato nuevo.** Con la nota «Después de este cambio no podrás volver a cambiar tu correo (o tu
   teléfono) ni tu domicilio durante 48 horas.» antes del botón. **Cada dato tiene su ventana**
   desde que auth-service la lleva por campo (`ContactChangeCooldownGuard`): cambiar el correo no
   bloquea el teléfono. El domicilio sí queda bloqueado, porque tax-payer mira cualquier
   actualización reciente (`UpdateCooldownGuard`). Hasta el 2026-11-16 la nota decía que se
   bloqueaban los tres. Enviar pide el código.
2. **Código.** Se envía solo al completar los seis dígitos. «Reenviar» espera 60 s.

Decisiones (de Ezequiel, 2026-11-11):

- **Teléfono principal solo móvil.** Es el destino de los SMS de la cuenta (recuperar la clave, por
  ejemplo); aceptar un fijo la dejaría sin SMS. La pantalla exige 11 dígitos que empiecen por `04`
  (`ContactInputScreen.mobileOnly`) antes de llamar al servidor: un fijo lo rechazaría el `otp` y
  gastaría uno de los rechazos por hora.
- **Teléfono secundario desde el 2026-11-16** (antes no se ofrecía). También solo móvil, que es lo
  único que acepta `secondary-phone`. En Editar perfil las filas pasan a ser «Teléfono principal» y
  «Teléfono secundario»; sin secundario dice «No registrado», y si `contact/me` falla no dice nada
  (no se sabe).
- **Aviso de 48 h antes de enviar**, y el 409 del servidor, con su fecha, si igual llega.

Decisiones propias:

- **El secundario se compara antes de pedir el código.** El `otp` solo reconoce «sin cambio» para
  el destino de los SMS, así que el mismo secundario de hoy recibiría un SMS para no escribir nada:
  la app dice «Ese ya es tu teléfono secundario.» sin llamar. El principal como secundario tampoco
  se envía («Ese es tu teléfono principal. Escribe otro número.»): dejaría el mismo número en los
  dos. Si `contact/me` falló, decide el servidor.

- **`UNCHANGED` del teléfono** significa «ya es el destino de los SMS», que no siempre es el
  principal que se muestra. Si coincide con el `primaryPhone` (comparado en formato nacional), dice
  «Ese ya es su teléfono actual.» y no llama al `PUT`; si no, lo guarda sin código, que el backend
  acepta. En el correo, `UNCHANGED` es siempre «Ese ya es su correo actual.».
- **Los rechazos se reconocen primero por `code`** (`contact_change_rejections.dart`, desde el
  2026-11-15; auth-service `b04216b9`, rama `feat/integration-daniel`): `CONTACT_CHANGE_OTP_*`,
  `OTP_TOO_*`, `CONTACT_CHANGE_ALREADY_LINKED` y `CONTACT_CHANGE_COOLDOWN`. Sin `code` (lo
  desplegado ese día) o con uno desconocido, por estado y texto, como en la recuperación; las
  frases las fija un test con los textos de la colección. Esa parte se borra cuando todos los
  ambientes manden `code`. El texto se lee del cuerpo crudo porque `mapDioException` descarta el `message`
  de los 5xx.

| Respuesta al guardar | Qué pasa |
|---|---|
| 400 código incorrecto («Intentos restantes») o con formato inválido | Se queda; reintenta con el mismo código |
| 400 vencido, de otro dato o sin código; cualquier 429; 500 de escritura | Se queda; hay que pedir otro código |
| 503 verificación caída | Se queda; reintenta el guardado con el mismo código |
| 409 ventana de 48 h, 409 ya asociado a otro contribuyente, 404 sin dirección | Vuelve a Editar perfil con el texto del servidor como error en línea (el aviso flotante es solo de éxito) |
| 400 de formato del dato, dominio desechable, 403 de rol o de sesión cambiada | Al pedir el código (`otp`), bajo el campo del dato. Si llegan recién al guardar, quedan en la pantalla del código |
| `UNCHANGED` de un teléfono sin poder leer `contact/me` | «No pudimos comprobar su teléfono actual. Intente de nuevo.»: no se guarda a ciegas |

## Asistente "Actualizar RIF"

El `ActualizarRif` del prototipo v3 (fase 6A, 2026-11-04) sobre `ProcessScaffold`: el proceso
«Actualizar RIF» de tres pasos y el resultado, con la lógica real. Se abre con "Actualizar RIF" desde
el comprobante. Cada paso es una hoja nueva que arranca arriba, y los botones van al final del
contenido, como en el prototipo; vuelve la flecha, no hay «Atrás».

1. **Datos actuales**, solo lectura: «Información fiscal» (RIF, nombre o razón social, correo
   enmascarado, cierre fiscal, cargas familiares «No disponible») y «Dirección fiscal» (el domicilio
   de `addresses/me` con el teléfono). Si el padrón no tiene domicilio fiscal, el paso lo dice en
   lugar de la dirección y deja continuar: desde backend `12887e1c` (2026-11-16) la misma escritura
   lo crea. El paso 2 arranca vacío («Completa la dirección fiscal para continuar» si se intenta
   seguir sin datos) y la confirmación muestra «No registrado» como valor anterior. El domicilio
   nace sin teléfonos: el principal se carga después en Editar perfil, pasada la ventana de 48 h
   que abre esta escritura.
2. **Modificaciones**: solo la dirección fiscal, con `FiscalAddressFields` (`core/widgets/`), el
   mismo bloque del onboarding, precargado. Un domicilio igual al actual (`FiscalAddress.sameAs`, por
   códigos y no por rótulos) no cuenta como cambio: evita una escritura que audita y renueva el
   certificado. El aviso de error va encima de «Continuar».
   **El correo y el teléfono no se ofrecen:** se cambian desde Editar perfil, con código al dato
   nuevo (las escrituras de tax-payer que usaba el asistente se retiraron el 2026-11-11).
3. **Confirmación**: «Revise los cambios antes de confirmar» y, por dato, «Valor anterior» y «Valor
   nuevo», uno sobre el otro; del domicilio, solo las partes que cambiaron. Si al enviar no se guarda
   nada, el error («No fue posible enviar la solicitud», con el mensaje real) queda aquí y el botón
   dice «Reintentar».
4. **Resultado**: con todo guardado, «Actualización enviada». La vista «No se pudieron guardar todos
   los datos», dato por dato, con «Reintentar pendientes», solo aparece con más de un dato pedido:
   hoy, con el domicilio solo, un fallo se queda en la confirmación. Siempre «Volver al inicio» y
   «Ver comprobante RIF».

**Diferencias deliberadas con el prototipo:**

- Las escrituras son inmediatas, no una solicitud pendiente: el resultado no muestra número de
  solicitud ni «Pendiente de verificación».
- «Ver comprobante RIF» en lugar de «Imprimir comprobante RIF»: lleva a Mi RIF, donde se descarga.
- La dirección usa los campos reales del padrón (ciudad, código postal, tipo y nombre de sector,
  vía, edificación, local y punto de referencia), no el conjunto simplificado del prototipo.
- El encabezado no lleva el nombre del contribuyente: el del prototipo tampoco lo dibuja.

**Empresa vinculada:** el comprobante muestra el botón deshabilitado con una nota. Los endpoints
`me` escriben el expediente de quien inició sesión, no el de la empresa.

## Fuera de alcance

- **De Mis empresas y la ficha** (2026-11-22): las favoritas (decisión de Ezequiel: «sin favoritas
  por ahora»), el % de participación (EMP-20), los pendientes por empresa con los filtros «Todas /
  Con pendientes», el Estado y «Con más pendientes» (EMP-11), «Usadas recientemente» (pide guardar
  las recientes). **Salir de esta empresa** llegó el 2026-12-07 (B-06). Lo de backend está en la
  sección 3 de [diseno-21-11-analisis.md](../diseno-21-11-analisis.md).

- **Los datos que el padrón no expone**: último cambio de clave, empresas vinculadas y estado del
  certificado. Anotados como pedido a backend.

- **Cerrar una sesión remota**: solo la quita de la lista.
- **Editar el domicilio de una empresa vinculada** desde una sesión personal: `addresses/me` escribe
  el contribuyente del token. Perfil muestra a quien inició sesión, así que lo que se edita es lo
  que se ve; una empresa edita su domicilio iniciando sesión con su RIF.
- **Teléfonos, correo de la dirección y página web** no se editan desde Perfil; la escritura los
  conserva.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/profile/presentation/change_password_screen_test.dart` y `test/core/router/app_router_test.dart` | «Cambiar clave»: reglas, éxito, clave errada con el aviso del freno y, con el freno (429), envío deshabilitado, cuenta regresiva y freno guardado para la biometría |
| `test/features/profile/data/profile_repository_impl_test.dart` | `companiesSinceOf` (la más antigua por empresa, sin RIF o sin fecha no cuenta) y `companiesSince` real, con fallo y con la demo; `leaveCompany` con identidad, sin ella y en la demo. `ProfileRepositoryImpl`: mapeo real, relleno con y sin `includePlaceholders`, "No registrado", error de la fuente, y delegación a la demo sin identidad. Además, los valores de la demo, las iniciales en sus casos raros y que la estructura accionaria sume 100% |
| `test/features/profile/presentation/profile_notifier_test.dart` | Repositorio mockeado: la carga, que cambiar de perfil activo **no** recargue y el error. Domicilio: carga, `null`, error sin reintento automático y demo sin sesión. Edición: sin borrador no sale a la red, éxito que recarga domicilio y perfil, fallo que no recarga nada |
| `test/features/profile/presentation/profile_screens_test.dart` | Las piezas ocultas sin relleno, el rótulo por identidad, los textos de las pantallas, los callbacks, el switch que cambia de estado, las opciones de tema deshabilitadas, sin «Verificar identidad», Seguridad sin 2FA ni sesiones, Editar perfil sin foto, con el contacto de `contact/me` (o el del perfil si falla), filas que abren el cambio y el error en línea, y 320px con tipografía al 160%. Perfil › Mis empresas con 0, 1 y 5 empresas, la frase de lo que espera y sus destinos; Mis empresas: orden, búsqueda sin tildes y por RIF, sin resultados, la ficha con y sin «Desde», salir de una empresa (confirmar relee los vínculos, cancelar, ya no estaba, único representante legal, fallo, y sin el botón dentro de una empresa), letras y filtro de Rol con 20 o más, y la letra fija bajo el buscador (verificada por mutación). Domicilio: todos los campos del formulario, "No aplica" frente a "No registrado", sin domicilio con «Registrar domicilio fiscal» tras la hoja, reintentar, y el botón Editar solo con domicilio. Otras direcciones en Domicilios: vacío con «Agregar», tarjetas con rótulo, ubicación y referencia, sin botones la no administrada y sin permiso, eliminar tras la hoja (Cancelar no borra) con aviso y recarga, el fallo al eliminar, reintentar la lista, y 320px al 160% con direcciones |
| `test/features/profile/data/other_addresses_repository_impl_test.dart` | Otras direcciones: lista sin la fiscal y en orden, rótulos numerados, tipo fuera de la tabla sin administrar, ubicación con códigos, vacía, sin red, catálogo caído; el cuerpo del alta con `addressTypeCode`; sin geografía no llama; el reemplazo reenvía la `webPage` y no escribe si la fila no está o si no pudo leer; el borrado; los cinco `code` como rechazos con texto de la app (verificado por mutación) y el 403 como fallo |
| `test/features/profile/presentation/other_addresses_notifier_test.dart` | La lista del repositorio, el fallo sin reintento automático, y cuándo recarga tras escribir: al guardar, con `notFound` y con `UnknownFailure`, pero no ante una repetida ni sin red |
| `test/features/profile/presentation/other_address_form_screen_test.dart` | El formulario: título, los seis tipos, sin tipo ni ubicación no guarda, el tipo y la ubicación que manda, el rechazo sobre el botón que se va al tocar, editar precargado, editar sin cambios no escribe, bloqueado sin campos, y 320px con tipografía al 160% |
| `test/core/taxpayer/fiscal_address_mapper_test.dart` | La fila completa de `addresses/me` con códigos y textos, blancos del padrón, fila vacía, tipo desconocido conservado, "No aplica" |
| `test/core/taxpayer/taxpayer_update_repository_impl_test.dart` | `fiscalAddress()`: la fila fiscal entre varias, tipos traducidos por el catálogo, sin domicilio es `null`, lectura fallida sin catálogos, catálogo caído es error, y la demo |
| `test/features/profile/presentation/rif_update_notifier_test.dart` | `RifUpdateNotifier`: sin nada pedido no escribe, escribe el domicilio, la falla queda en el dato, reintento solo si falló, recarga del perfil, escritura que lanza |
| `test/features/profile/data/contact_change_rejections_test.dart` | Cada error de la colección de `cambio-de-contacto` con su frase exacta y lo que hay que hacer |
| `test/features/profile/data/contact_change_repository_impl_test.dart` | Los cuerpos de `otp`, `email` y `primary-phone` (sin las claves del código cuando no hay), `SENT` y `UNCHANGED`, el texto del 503 y del 500, el 409 de la ventana, `contact/me` y un contrato cambiado sin excepción |
| `test/features/profile/presentation/contact_change_flow_test.dart` | El flujo: envío, `UNCHANGED` de correo y de teléfono (principal o no), rechazos traducidos, invalidación al guardar (verificada por mutación), reenvío y `stopMessage` |
| `test/core/router/profile_routes_test.dart` | Otras direcciones con la pila real: agregar y volver a Domicilios con «Dirección agregada», editar con el tipo precargado y «Dirección actualizada», un `id` que ya no está, y la empresa con y sin `MANAGE_COMPANY_DATA`. Pila real: Editar perfil → correo con la nota de 48 h → código → vuelta con «Correo actualizado» y la pila en Editar perfil; el error sin salida en línea; el teléfono sin código |
| `test/features/profile/presentation/rif_update_screen_test.dart` | Asistente: datos actuales de solo lectura con correo enmascarado y "No registrado" tal cual, el paso 2 solo con el domicilio, domicilio igual con otro rótulo, el paso 3 sin escribir todavía, «Valor anterior» y «Valor nuevo», fallo con «Reintentar» en la confirmación, «Actualización enviada», sin domicilio fiscal (sigue, el paso 2 vacío no avanza y lo registra con «No registrado» como valor anterior), 320px con tipografía al 160% |
| `test/features/profile/data/taxpayer_user_profile_mapper_test.dart` | El cierre fiscal del padrón en el perfil |
| `test/core/router/app_router_test.dart` | Perfil → Domicilios → Actualizar RIF en el paso 2; entrar directo al paso 2 espera el domicilio antes de armar el formulario; y Perfil → Datos personales y RIF → Actualizar RIF → domicilio → confirmación → «Actualización enviada» → vuelta al comprobante. La fila muestra el resumen real y abre la ficha del domicilio. El flujo completo de edición: formulario precargado y sin paso, guardado del cambio, comprobante y vuelta al detalle recargado con Perfil debajo; y el 403 mostrado en la revisión |
