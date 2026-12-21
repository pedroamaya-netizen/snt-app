# Feature: onboarding

Flujo **"Crear o activar mi cuenta digital"** en sus **cuatro caminos**:

Desde el 2026-11-27 (diseño del 26/11) se entra por **«Activa tu cuenta»** (`ActivateAccountScreen`,
`/activate`): un solo dato, la cédula. La persona ya no se clasifica sola; el router decide
(`core/router/activation_routes.dart`):

Desde la fase 4 (2026-11-30, backend `d5fcc6c8`) una sola llamada decide el caso: la entrada única
`POST /api/onboarding/process/entry` (B-34), con el mismo cuerpo y el mismo captcha por riesgo que
`/process`, cuenta **una** apertura y abre el proceso que toca (`AccountRecoveryFlow.openActivation`,
`ActivationEntryRepository`).

| `case` (200) | Camino |
|---|---|
| `PORTAL_ACCOUNT` | Reactivación (tenía usuario del portal): el flujo guarda el proceso y va directo al rostro |
| `NEW_PERSON` | Soy nuevo: `Onboarding.adoptNewPersonSession` toma el token y la referencia de la entrada, sin volver a abrir `/process/new-person` ni gastar otro captcha, y va a su rostro |
| `ALREADY_ACTIVE` | «Tu cuenta ya está activa» (`AccountAlreadyActiveScreen`), sin nombre ni datos |
| `IN_REGISTRY_WITHOUT_RIF` | «Tu cédula ya está en el SENIAT» (`CedulaWithoutRifScreen`, `AccountRecoveryRoutes.withoutRif`): solo informa, con «Entendido» al login. Texto provisional; el camino real es B-37 |

Los errores se deciden por `code`: 409 `ONBOARDING_PROCESS_INSCRIPTION_IN_PROGRESS` y
`ONBOARDING_PROCESS_CLOSING` son `RecoveryRejection.processBusy` y muestran el texto del servidor en la
cédula; el captcha, el tope de intentos y la caída del contador siguen como en `/process`. Un `case`
desconocido o un proceso sin token es un error de formato. La cadena anterior (`/process` y, ante 404,
`/process/new-person`, con `ActivationRouteMemory`) se borró: con `USE_FAKE_AUTH` no hay entrada
(`activationEntryRepositoryProvider` es `null`) y el router encadena las aperturas simuladas, sin
memoria.

**Empresas de la persona (B-35, fase 4).** `new-person/identity` y `process/identity` traen
`companies` (razón social, RIF, cargo y `activated`). La app las lee con `PersonCompanies.fromJson`
(`core/identity/person_company.dart`) y las muestra en «Tu cuenta», con el aviso del SAREN, y en el
final, sin aviso (`PersonCompaniesSection`, `core/widgets`). Cada empresa dice «Vinculada» si está
activada y «Sin activar» si no; si alguna está sin activar, el aviso agrega «Las que dicen **Sin
activar** las activas desde **Mis empresas**» (Ezequiel, 2026-11-30). `null` es «no se pudieron
leer» y no pinta la sección; `[]` es «no tiene» y tampoco. Una identidad repetida trae `null` y no
borra las que ya llegaron (`OnboardingData.companies`, `RecoveredPerson.companies`). `PersonCompanies`
envuelve la lista porque `freezed` 3.2.5 no compila con un campo `List`.

Reemplazó a «¿Cómo has usado el SENIAT hasta hoy?» (`AccountPathScreen`, 2026-11-20, borrada). Los
caminos de empresa A y B (`startCompanyPath`) quedan **sin entrada** desde el login, como en el
diseño; desde la sesión siguen con `startSessionCompanyPath`.

Maquetado a partir de las 51 imágenes de `design seniat/`.

### «Soy nuevo» en «Activa tu cuenta» (2026-11-30, SeniatApp 3)

Orden: rostro (1) → «Tu cuenta» (`OnboardingRoutes.account`, `ActivationCaseView` sin cuenta previa,
1) → correo (2) → teléfono (3) → nacionalidad si la cédula es `E` y domicilio (4) → «Crea tu usuario y
tu clave» (5) → biometría → «Tu cuenta está activa» (`OnboardingSuccessScreen(activation: true)`). El
proceso del encabezado es «Activa tu cuenta», de 5 pasos. Sin «Revise sus datos»: el diseño va del
domicilio a la clave (la revisión queda para los caminos de empresa).

**Datos personales solo si faltan.** El registro (`new-person/registration`) toma nombres, sexo, fecha
y estado civil del SAIME; si falta uno responde 400 `onboarding.new_person.field_required` («Indique el
campo 'x': su verificación de identidad no lo incluye…»). La app lo reconoce por `code`
`ONBOARDING_NEW_PERSON_FIELD_REQUIRED` y, sin `code`, por el texto (`ProcessErrors.missingPersonalField`) como `NewPersonRegistrationMissingPersonalData(field)`, anota
`OnboardingData.missingPersonalField`, no da el domicilio por confirmado y lleva a «Tus datos
personales»; al continuar, `_resubmitWithPersonalData` reenvía el mismo domicilio con los datos y sigue
a la clave. Con el SAIME completo, esa pantalla no sale.

**Identidad no verificada en el registro** (backend, 2026-11-30). En PRE y producción, si la
certificación del SAIME de la sesión no está `Verified` para esa cédula y esa referencia, o sus datos
no se pueden leer, el registro responde 400 `ONBOARDING_NEW_PERSON_IDENTITY_DATA_INVALID`. Antes
aceptaba los datos personales que mandaba la app. En aws-dev-bench (dev) sigue aceptándolos, por
ahora. Reintentar fallaría igual: desde el domicilio o desde «Tus datos personales», la app vuelve a
«Activa tu cuenta» como con una sesión vencida (`_reopenSession`) y avisa
«No pudimos leer tus datos de la verificación de identidad…» (`_restartIfIdentityInvalid`). El mismo
`code` al confirmar la identidad ya era un rechazo (`ProcessErrors.identityRejection`, por el texto):
la prueba de vida falla y se vuelve a la cédula. QA no puede probarlo en PRE con cédulas que el SAIME
no verifica.

Si la persona vuelve a sus datos después del reenvío y toca «Continuar», sigue a la clave sin reabrir
nacionalidad ni domicilio; los mismos datos no se reenvían y unos cambiados sí. Se pide el formulario
completo y no solo el campo que falta: los nombres de campo del backend son libres y la pantalla no
tiene una versión de un solo dato.

Los errores de la cédula se pintan donde corresponden (`ActivateAccountError`): el documento mal
formado o no soportado (`invalidDocument`) bajo la cédula, el captcha bajo el captcha (o en el aviso si
no está a la vista) y el resto (red, inscripción en curso) en el aviso.

## Qué resuelve

Una persona natural tiene que dejar lista su identidad digital ante el SENIAT: validar quién es con
SAIME, confirmar correo y teléfono, actualizar el domicilio fiscal y configurar el acceso. Quien no
tiene cuenta se registra con «Soy nuevo», en el wizard de este documento. **Quien ya tenía cuenta**
(inicia sesión con `onboarding: false`, o entra desde una empresa) hace su onboarding con **el
recorrido de la reactivación**, descrito en `docs/features/recovery.md` y en «Quien ya tenía cuenta:
la reactivación» abajo.

> **2026-11-11.** El camino «Ya tengo usuario» del wizard (búsqueda, checklist, tarjeta de cédula,
> copia de cédula, foto facial, revisión y elección de clave) **se retiró**: pedía fotos que ningún
> endpoint recibía y otro orden que la reactivación, aunque los dos usan el mismo proceso del
> servidor. Ezequiel: «van de la mano, ambos significan lo mismo». Las secciones de este documento
> que hablan de «Ya tengo usuario» quedan como historia de las decisiones; el código ya no existe.

### Quien ya tenía cuenta: la reactivación (2026-11-11)

El guard manda el onboarding pendiente de persona natural a `AccountRecoveryRoutes.pendingLookup`
(`/forgot-info/pending`), el modo «pendiente» de la reactivación:

1. «Recuperando su cuenta» (`AccountLookupScreen`): carga su identidad del padrón
   (`GET /api/taxpayers/profile/me`) y arranca `AccountRecoveryFlow.startPending`. Debajo del
   cargador van el nombre y el usuario, **nunca el RIF** (Ezequiel, 2026-11-26: ninguna pantalla de
   carga lo muestra).
2. «Reactive su cuenta digital», la intro de la reactivación con la cédula «tomada de su cuenta». Su
   flecha sale del onboarding obligatorio (`leavePendingOnboarding`: cierra la sesión).
3. «Tu cédula asociada a la cuenta» (`IdentityCardScreen`): la cédula de la sesión, fija, y el
   captcha que abrir `/api/onboarding/process` todavía exige. Un rechazo al abrir se muestra ahí.
4. El resto es la reactivación tal cual: prueba de vida (con «Saltar verificación» en dev), «Hola
   …», correo y teléfono con código, clave nueva, domicilio, biometría y «Tu cuenta está lista».
5. La clave cierra el proceso; si el servidor emite sesión nueva se adopta, si no sigue la del login.
   El final usa `finishPendingOnboarding` (en `onboarding_routes.dart`): marca el onboarding
   cumplido y va al Inicio, **o vuelve a la empresa** por la que entró (activación A/B, «retomar»,
   solicitud de acceso o cambio a la empresa), con lo que `Onboarding.startAsCompanyOperator` guardó.

Desde una empresa entra igual: `company_routes.dart` guarda a dónde volver y va a `pendingLookup`.
Se quitó `_activateSessionAccount`, que mandaba a una persona real del camino A al modo empresa
**simulado** de «Recuperar mis datos»; las cédulas de prueba (2222/4444) conservan ese modo.

## Endpoints que consume

> La tabla de abajo es del camino «Ya tengo usuario», retirado el 2026-11-11. Hoy la
> reactivación solo lee `GET /api/taxpayers/profile/me` y el resto lo hace `/api/onboarding/process`
> (ver `docs/features/recovery.md`). Los catálogos los sigue usando el domicilio de «Soy nuevo».

El camino **"Ya tengo usuario SENIAT"** de persona natural estaba integrado con `tax-payer` en todo lo
que el backend soportaba (lecturas verificadas contra dev el 2026-09-30; escrituras el 2026-10-01):

| Método | Ruta | Para qué | Auth |
|---|---|---|---|
| GET | `/api/taxpayers/profile/me` | identidad, correo y teléfono precargados | JWT |
| GET | `/api/v1/inscripciones/busqueda?rifPrevio=` | dónde está la persona en el padrón | anónima |
| GET | `/api/v1/catalogos/{tipo}` | los nueve selectores del domicilio fiscal | anónima |
| GET → PUT | `/api/taxpayers/addresses/me` | guardar el domicilio fiscal en el paso 7 | JWT |

Más la prueba de vida SAIME, descrita abajo.

**Las tres escrituras toman al contribuyente del token** y editan siempre su domicilio fiscal: ninguna
lleva identificador. Contrato y comportamiento del backend en [backend-api.md](../backend-api.md).

**Solo escribe de verdad una cuenta inscrita con sesión real** (`OnboardingData.writesToRegistry`).
"Soy nuevo" no tiene sesión y un preinscrito tiene su expediente en otra tabla (`/api/v1/inscripciones/{id}/direcciones`, fuera de
alcance). **Desde el 2026-11-23 esos recorridos no fingen guardar**: el domicilio responde
`Onboarding.addressNotSavedMessage` («No podemos guardar tu domicilio en este paso…») en vez de
escribir en `DemoTaxpayerUpdateRepository`, que queda solo para `USE_FAKE_AUTH`. "Soy nuevo" con su
proceso guarda el domicilio en `new-person`, como antes.

> **Desde el 2026-11-08 "Soy nuevo" usa `/api/onboarding/process/new-person`**, la guía de backend
> (`SENIAT/docs/onboarding/integracion-onboarding-persona-natural-nueva.md`): ver «"Soy nuevo" con
> `new-person`». Ya no abre expediente en `/api/v1/inscripciones` ni pide «Confirme sus datos»; las
> tablas de abajo son historia.

El camino **"Soy nuevo"** abría su expediente temporal **después de la revisión** desde el
rediseño v3 (2026-11-03; ver «"Soy nuevo" en el rediseño v3»). Antes lo abría tras el teléfono:

| Método | Ruta | Para qué | Auth |
|---|---|---|---|
| POST | `/api/v1/inscripciones/busqueda` | ¿inscrito, preinscrito o puede inscribirse? No escribe | anónima |
| POST | `/api/v1/inscripciones` | abre el expediente temporal; devuelve `{id, ruta}` | anónima |
| GET | `/api/v1/catalogos/estados-civiles` | el selector de estado civil de "Confirma tus datos" | anónima |
| GET | `/api/saime/verifications/{code}` | re-consultar SAIME cuando no trajo los datos | HMAC |

El `id` queda en `OnboardingData.preregistrationId` y es la llave de los pasos siguientes. Cómo se
decide y por qué, en «"Soy nuevo": el expediente se abre con los datos de SAIME».

> **Desde el 2026-11-09 "ya tengo usuario" abre `/api/onboarding/process`** en lugar de
> `identification` + `session`, y la prueba de vida va por `POST /api/saime/certifications` con la
> referencia del proceso: ver «"Ya tengo usuario" con `/api/onboarding/process`». `identification`
> queda solo en el panel de persona jurídica, y `session` en ningún camino de persona natural. Los
> `contacts/*` siguen igual, con el token del proceso.

Desde el 2026-10-16, **"ya tengo usuario" confirma correo y teléfono con OTP reales** sobre la sesión
de inscripción de `auth-service` (todos anónimos, sin JWT):

| Método | Ruta | Para qué |
|---|---|---|
| POST | `/api/onboarding/identification` | en el paso 1 de los dos caminos de persona natural y en el panel de persona jurídica: ¿pasó por SAIME (y **ya tiene RIF**)? `CI` + serial, **sin captcha**. `verified: false` o 404 = no pasó por SAIME |
| POST | `/api/onboarding/session` | abre o retoma la sesión con `CI` + serial `V-12345678` + captcha. 404 = la cédula no pasó por SAIME |
| POST | `/api/onboarding/contacts/availability` | ¿sirve este correo o celular? Al salir del campo; no envía nada |
| POST | `/api/onboarding/contacts/otp` | envía el código; anula el anterior del mismo canal |
| POST | `/api/onboarding/contacts/otp/validate` | valida el código. **Tres intentos** ([contact-otp-attempts.md](contact-otp-attempts.md)) |

Después de validar no se escribe nada más: el cierre del proceso (`process/completion`) guarda los
contactos verificados (backend 2f167f92, 2026-11-09). Hasta el 2026-11-11 la app los escribía en cada
paso con `PUT email/me` / `PATCH phones/me`; backend retiró esas rutas y el 404 trababa el paso del correo.
Detalle y decisiones en «OTP reales en "ya tengo usuario"».

Desde el Plan 2 (2026-10-16), **"soy nuevo" llega hasta el RIF y el usuario del portal** con los
mismos OTP reales y estas rutas, todas anónimas salvo donde se indica:

| Método | Ruta | Para qué |
|---|---|---|
| POST | `/api/v1/inscripciones` | abre el expediente con `sessionToken` (sin `correo`: lo pone el servidor) |
| POST | `/api/v1/inscripciones/{id}/direcciones` | domicilio fiscal (`fiscal: true`, `tipoDireccion: 00`) |
| POST | `/api/v1/inscripciones/{id}/obligaciones` | ISLR de personas naturales (`25`), `fechaInicio: null` |
| GET | `/api/v1/inscripciones/{id}/completitud` | reglas `RN-CIE-*` que impedirían cerrar; vacía = cerraría |
| POST | `/api/v1/inscripciones/{id}/cierre-natural` | `{sessionToken}` → RIF. Síncrono, hasta 30 s |
| POST | `/api/auth/signup` | usuario para el RIF recién asignado. **Ya no se usa** (2026-11-11): `completion` crea la cuenta. Ver «"Soy nuevo" con `new-person`» |

Detalle y decisiones en «"Soy nuevo" hasta el RIF».

Siguen con los datos de
[`data/onboarding_demo_source.dart`](../../lib/features/onboarding/data/onboarding_demo_source.dart)
la copia de cédula, la foto facial y el cambio de contraseña del usuario existente.

### SDK BCS para la prueba de vida

Los binarios entregados por Erroba son **2.0.0** y se consumen mediante bridges nativos propios.
El wrapper Flutter 1.5.3 no se usa porque apunta a métodos retirados del binario actual y su
implementación iOS no obtiene el controlador correcto cuando la aplicación usa `SceneDelegate`:

- Android: `android/app/libs/bcssdk-2.0.0.aar`, enlazado desde `build.gradle.kts`.
- El AAR es la revisión que Erroba entregó el 2026-11-24 como `fix-bcssdk-2.0.0.aar.zip`
  (SHA-256 `50dfee93…b2bbf`). **Conserva el número 2.0.0**: para saber cuál está puesta hay que
  mirar el hash. Reemplaza a la de agosto y solo cambia `setEnvironment`: vacío o `null` ahora
  vuelve a `service` (producción) en lugar de devolver `false`. No trae parte iOS.
- El AAR exige `minSdk 26`: la app ya no se instala en Android 7.x o anterior.
- El AAR solo trae bibliotecas nativas para ARM de 32 y 64 bits; la prueba de vida no funcionará
  en emuladores Android x86/x86_64. Usar un dispositivo ARM para validarla.
- iOS: `ios/bcssdk/` contiene el pod local 2.0.0, sus dos XCFrameworks y el recurso facial.
  `ios/Podfile` lo instala junto al plugin; los demás plugins siguen en SwiftPM.

Los permisos de cámara y micrófono están declarados en Android y tienen descripción en el
`Info.plist` de iOS. El SDK solicita los permisos al ejecutar la captura.

**En iOS la app no se declara en español, y es a propósito.** El SDK 2.0.0 elige la cámara
frontal por su nombre traducido: se queda con la que empieza con `"Front"`. Si el `Info.plist`
declara el español, en un teléfono en español la cámara se llama "Cámara frontal", el SDK no elige
ninguna y la app se cae al abrir la captura (el SDK reintenta por recursión hasta desbordar la
pila). Pasó en las entregas v0.1.0+10 y v0.2.0+11, que declaraban `CFBundleLocalizations = [es]`. El detalle está en las trampas de
`CLAUDE.md`, y `test/core/device/bcs_ios_localization_test.dart` impide repetirlo.

### La prueba de vida, de punta a punta

Ya no hay código fijo: `BCS_TRANSACTION_CODE` desapareció de la configuración. El recorrido real es:

1. **Se arma el documento.** Los dos caminos guardan la cédula distinto —«soy nuevo» tiene
   nacionalidad y número por separado; el usuario existente la trae del perfil formateada con puntos
   (`V-00.000.001`)— y el backend exige `^[A-Z]-\d+$`. `IdentityDocument` es el único lugar donde se
   resuelve esa diferencia, y lo resuelve el router: la pantalla recibe el documento ya armado, así
   se puede montar en un test sin arrastrar el flujo.
2. **`POST /api/saime/verifications`** crea la transacción y devuelve un `code`.
3. **Ese `code` abre la cámara** del SDK de BCS.
4. **`GET /api/saime/verifications/{code}`** se consulta hasta que el estado deje de ser `PENDING`,
   cada 2 s y hasta 15 veces.

**`DONE` del SDK no es identidad verificada.** Solo dice que la captura terminó; darlo por aprobado
sería dejar pasar a cualquiera que ponga la cara frente a la cámara. Por eso el paso 4 no es
opcional.

#### Estados y resultados

Son dos campos distintos y **la decisión va en el resultado**, no en el estado. El estado solo dice
si hay desenlace:

| `status` | Significa |
|---|---|
| `Created` | Transacción creada, pendiente de captura |
| `InProgress` | Captura en progreso |
| `Closed` | Finalizada. El resultado es definitivo |

| `result` | Estado que deja | Qué hace la app |
|---|---|---|
| `Verified` | `Closed` | **Único que deja pasar** → `success` |
| `NotVerified` | `Closed` | La biometría no coincide → `failed` |
| `PersonNotFound` | `Closed` | La cédula no está en la base del SAIME → `failed` |
| `PoorQuality` | `InProgress` | **Ofrece repetir la captura** con la misma transacción |
| `NotVerifiable` | `InProgress` | Ídem, con otro mensaje |

**`PoorQuality` y `NotVerifiable` no son rechazos.** El proveedor deja la transacción abierta justo
para permitir otro intento; tratarlos como fallo expulsaría a alguien por tener mala luz. La app
muestra el motivo —los dos se corrigen distinto: uno es la luz, el otro la posición de la cara— y
ofrece un botón que **reabre el SDK con el mismo `code`**. No crea una transacción nueva, que
desperdiciaría los intentos que la actual todavía tiene.

El tope es de **3 capturas** por transacción. El proveedor permite ilimitadas ante `PoorQuality`
dentro de 10 minutos y hasta 3 ante `NotVerifiable`; se toma el límite más estricto para los dos,
que es el único que no depende de un reloj.

El reintento **no se dispara solo**: reabrir la cámara sin que nadie la pidiera sería desconcertante.

**Nada que la app no reconozca se toma como aprobado**, ni en `status` ni en `result`. `Verified`
sobre una transacción abierta tampoco: sería una contradicción del backend, y ante una contradicción
en una verificación de identidad no se deja pasar. Si se agota la espera, el desenlace es
`unavailable` —que ofrece reintentar— y no `failed`, que afirmaría que la persona no es quien dice.

Los dos endpoints van **firmados con HMAC y sin JWT**, al revés que el resto de la API: la
verificación ocurre durante la activación de la cuenta, cuando todavía no hay sesión. El detalle del
algoritmo y la deuda de seguridad que implica están en
[docs/backend-api.md](../backend-api.md).

El bridge expone `faceVerify` y `setColors` contra las firmas de los binarios 2.0.0.

**El ambiente de BCS tiene que coincidir con el del backend.** El backend crea la transacción en
un ambiente de BCS y el SDK la busca en otro si nadie se lo indica: sin configurar, el SDK 2.0.0 va
a producción (`service.bcsidentity.com`) y responde `TRANSACTION_NOT_FOUND` apenas abre, que la app
muestra como "No se pudo completar la verificación" con la opción de reintentar. `faceVerify` recibe `environment` desde
`AppConfig.bcsEnvironment` (clave `BCS_ENVIRONMENT`) y el bridge llama a `setEnvironment` sobre el
mismo cliente antes de `startVerify`; si el SDK lo rechaza, responde `BCS_ENVIRONMENT_REJECTED`.

- `setEnvironment` recibe **solo un nombre**, no una URL: el SDK arma
  `https://<nombre>.bcsidentity.com`. La `setUrlService(url)` del ejemplo de Erroba es de la 1.x y
  ya no existe; por eso `basprepservices.ex-cle.com` no se puede usar directo.
- Preproducción es **`staging`** (confirmado por Erroba). Lo usan `dev` y `staging`.
- En `prod` queda vacío hasta que Erroba entregue el valor: vacío no llama a `setEnvironment` y el
  SDK usa su default. `AppConfig.validate()` exige el valor en `dev` y `staging`, y en cualquier
  flavor rechaza URLs o dominios.

En iOS el bridge resuelve la ventana activa desde `connectedScenes`, evitando el fallo
`NO_VIEW_CONTROLLER` del wrapper anterior. Android invoca directamente `BCSClient.startVerify`.

### «Saltar verificación» (solo flavor dev, desde el 2026-11-11)

La prueba de vida ya **no tiene atajo de emulador**: aprobaba en la app sin rostro, y el proceso
del servidor nunca confirmaba la identidad, así que terminaba en «El SAIME no responde». Lo
reemplaza un botón en «Verificación de datos»: **«Saltar verificación (solo desarrollo)»**.

| Método | Ruta | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `/api/test-support/force-identity-verified` | `{"nationalId": "V-12345678"}` | `{identificationSerial, status: "IDENTITY_VERIFIED", changed}` | Público. 404 sin inscripción abierta; 409 con la sesión de 30 min vencida o la fila en otro estado; 400 con la cédula mal formada |
| `POST` | `/api/test-support/force-recovery-identity-verified` | `{"sessionToken": "…"}` | `{status: "IDENTITY_VERIFIED", nextStep, changed}` | Público, para «Recuperar mis datos» (backend `092e3add`, 2026-11-24). 400 con la sesión vencida; 409 si cambió o se está guardando la clave |

- Lleva a `IDENTITY_VERIFIED` la fila del proceso abierto, sin SAIME. Después la app sigue igual que
  tras una captura aprobada: confirma la identidad (`process/identity` o `new-person/identity`), que
  con la fila ya verificada responde con los datos del padrón aunque SAIME no tenga certificación, y
  pasa al correo (o a «Hola …», en la reactivación).
- Lo tienen **usuario existente, «Soy nuevo» y la reactivación**, que abren una fila de
  `/api/onboarding/process`, y desde el 2026-11-24 **«Recuperar mis datos»**, que fuerza su sesión de
  `/api/recovery` con el token. No el modo empresa simulado. Al forzar la recuperación no hay
  certificación, así que `identity` manda el nombre en `null`.
- No procesa ninguna imagen. Si el servidor lo rechaza, el
  mensaje se ve debajo del botón y no avanza.
- **No puede llegar a staging ni a producción.** El backend lo deja abierto en todos los ambientes menos
  `onprem-prod`, staging incluido: lo único que lo impide es la app. La condición es la constante
  `AppConfig.identityBypassIncluded` (`FLAVOR` del JSON **y** flavor nativo iguales a `dev`), puesta
  primero en la pantalla, en los dos routers y en el provider, así que el compilador elimina el botón,
  la llamada y la ruta. Verificado con `strings` sobre el APK release (ver
  `docs/security-hardening-2026-11.md`, sección 5).
- El código vive en `core/identity_bypass/` porque lo usan onboarding y recuperación.

En el emulador, «Recuperar mis datos» conserva un solo atajo: leer una cédula de demo, porque no hay
cámara trasera útil (`emulatorCedulaScanShortcutEnabled`, `kDebugMode` y flavor `dev`).

El camino B de **persona jurídica** consulta SAREN desde el 2026-10-27:

| Método | Ruta | Para qué | Auth |
|---|---|---|---|
| GET | `/api/saren/companies?rif=&letter=` | la empresa del RIF asignado y sus personas | HMAC |

`rif` son los nueve dígitos (cuerpo + verificador, sin letra ni guiones) y `letter` la letra; sin
ella SAREN responde 400. La respuesta trae `data.personas[]` (`documento` `V-15062033`, `nombre`,
`apellido`, `tipoRelacion`), que la documentación del backend todavía no muestra: el formato lo
confirmó backend y coincide con dev. Detalle en «El RIF se consulta en SAREN».

## Modelo de datos

- **Lo compartido con Perfil vive en `core/taxpayer/`** (desde el 2026-10-07): Perfil edita el
  domicilio con el mismo formulario, y CLAUDE.md prohíbe importar entre features. Ahí están
  `FiscalAddress`, `CatalogOption`, el catálogo (`CatalogApi`, `CatalogEntryDto`,
  `AddressCatalogRepository`) y la lectura/escritura del expediente (`TaxpayerUpdateApi`, sus DTOs y
  `TaxpayerUpdateRepository`), con sus providers en `taxpayer_providers.dart`. Las pantallas del
  domicilio siguen en esta feature; el router las compone también para Perfil.
- **DTO** (`data/dtos/inscription_dtos.dart`): `PreregistrationSearchDto` (`puedeInscribir`,
  `yaInscrito`, `contribuyenteId`, `yaPreinscrito`, `expedienteId`, `expedienteUrl`,
  `situacionExpediente`), con los nombres del JSON. `InscriptionApi` quedó solo con la búsqueda.
- **Entities** (`domain/entities/`):
  - `OnboardingStep` — los nueve pasos. **Fuente de verdad única del contador.**
  - `AccountProfile`, `AccountSituation`, `PasswordChoice`, `CaptureSource`, `LivenessOutcome`.
  - `IdentitySummary`, `VerifiedContact`, `CapturedMedia`.
  - `FiscalAddress` y `CatalogOption` (en `core/taxpayer/`) — el domicilio del formulario y una
    opción de catálogo. `premisesNotApplicable` es el "No aplica" (`00`) del tipo de local.
  - `RegistryStatus` — `registered`, `preregistered` o `notFound`.
  - `OnboardingData` — el agregado que sostiene el flujo. `nationality`, `idNumber` y
    `createdUsername` son del camino nuevo; en el otro esos datos llegan dentro de `identity`.
- **Mapeo**: una entrada de catálogo sin código se descarta; sin descripción se muestra el código
  (las zonas postales llegan así) — `core/taxpayer/catalog_entry_dto.dart`. Si la búsqueda contesta
  inscrito **y** preinscrito, gana el expediente; un flag sin su id es `notFound` —
  `data/inscription_mapper.dart`.
- **DTO de escritura** (`core/taxpayer/taxpayer_update_dtos.dart`), escritos a mano porque los cuerpos
  tienen que **omitir** lo vacío: `TaxpayerAddressDto` y `TaxpayerPhonesDto` (lecturas),
  `UpdateFiscalAddressRequestDto`, `UpdatePhonesRequestDto`, `UpdateEmailRequestDto` y
  `UpdateEmailResponseDto`. Los mapea `ApiTaxpayerUpdateRepository`
  (`core/taxpayer/taxpayer_update_repository_impl.dart`) desde `FiscalAddress`: los códigos de
  catálogo viajan tal cual y el de la zona postal es el código postal.
- **Formulario del domicilio** (`AddressFormScreen`) acepta `showsStep: false` para usarse fuera del
  wizard. Al cargar cada catálogo, cambia el valor precargado por la opción real con el mismo código.
- **Los textos del domicilio solo admiten letras del español, dígitos, espacio y `. , - / #`**
  (`FiscalAddressFields`, desde el 2026-12-07). Emojis y otros símbolos llegaban al padrón como `?`
  y salían así en el comprobante de RIF; el backend no valida caracteres (solo largo), así que la
  app los corta al teclear y al pegar, no deja dos espacios seguidos y pasa lo precargado por la
  misma regla (`sanitizeAddressText`) para no reenviar un domicilio viejo con emojis. Vale para
  todos los que usan el formulario: onboarding, Perfil, «Actualizar RIF», otras direcciones y
  sucursales.

`CapturedMedia` guarda **bytes y no una ruta**: la prueba de vida no debe tocar el disco, y unificar
las tres capturas en el mismo tipo evita que alguna termine escribiendo un archivo temporal por
descuido.

## Estados

`Onboarding` es un `Notifier` con `build` **sincrónico**, no un `AsyncNotifier`. Sus métodos con
I/O —`loadAccountIdentity` y `submitAddress`— los invoca una
pantalla y los reintenta con un botón, así que el reintento automático de Riverpod 3 que documenta
CLAUDE.md no aplica.

| Estado | UI | Transiciones |
|---|---|---|
| `OnboardingData()` vacío | Selector de perfil | `selectProfile` / `selectSituation` |
| Con `identity` | Wizard desde el paso 1 | `loadIdentity` al autenticar |
| `email.value` sin `isVerified` | Pantalla de código | `setEmail` → `confirmEmail` (marca verificado; no escribe) |
| `phone` ídem | Pantalla de código | `setPhone` → `confirmPhone` (ídem) |
| Con `idDocument` / `facePhoto` | Vista previa y confirmación | `set*` / `clear*` |
| `registryStatus` | (no se muestra) | `loadAccountIdentity`, tras `profile/me` |
| `address` | Formulario y revisión | `setAddress` (si cambia, des-confirma; sin efecto con `addressInFile`) |
| `addressConfirmed` | Comprobante | `submitAddress`, solo con `Success` |
| `passwordChoice` | Rama de contraseña (`existing`) | `choosePassword` |
| `idNumber` | Cédula validada (`new`) | `setValidatedIdNumber` |
| `saimeIdentity` + `saimeTransactionCode` | Precarga de la apertura (`new`) | `setSaimeVerification` al aprobarse SAIME; `refreshSaimeIdentity` re-consulta |
| `applicant` + `preregistrationId` | "Confirme sus datos" y la espera del expediente (`new`) | `setApplicant` guarda sin escribir; `createNewAccountFile` abre: solo guarda id con `opened`/`resumed`, y con id ya guardado no reabre |
| `createdUsername` | Credenciales creadas (`new`) | `setCreatedUsername` |
| `biometricsEnabled` | Resumen final | `setBiometricsEnabled` |

**`setEmail` no marca verificado**, y cambiar un correo ya verificado lo *desverifica*. Si heredara
el estado anterior, alcanzaría con confirmar una dirección cualquiera y después cambiarla: el paso
entero sería evitable. Hay un test que lo cubre.

`lastCompletedStep` **se deriva** del estado en vez de guardarse como contador. Un contador aparte
puede quedar diciendo "paso 4" con el correo sin verificar; así eso es imposible por construcción.

`reset()` corre al salir del flujo. Sin él, volver a entrar mostraría el correo, las fotos y el
domicilio de la vez anterior.

`loadAccountIdentity` guarda identidad, contactos y `registryStatus` **solo si `profile/me` y la
búsqueda por RIF salieron bien**: si la búsqueda falla, ninguna pantalla sigue con una cuenta a
medias. Un perfil sin RIF corta con un mensaje propio, sin llamar al padrón.

## Rutas

31 rutas de persona natural bajo `/activate`, definidas en
[`core/router/onboarding_routes.dart`](../../lib/core/router/onboarding_routes.dart). Todas
públicas: `Routes.isPublic` evalúa el subárbol **por prefijo** en vez de enumerarlas una por una —
con veintiséis entradas, tarde o temprano una quedaba afuera, y el síntoma habría sido un salto
inexplicable al login en mitad del trámite.

El tramo del wizard está **parametrizado por situación**: `/activate/natural/:situation/…`, donde
`:situation` es `existing` o `new`. Desde el 2026-11-11 `existing` solo queda para el login del flujo
y para los contactos que pide la activación de una empresa (`companyContactPath`). Los dos caminos comparten 19 rutas y declararlas una sola vez
evita el problema real de duplicarlas — que una corrección se aplique en una copia y no en la otra.
`OnboardingRoutes.pathFor()` es la única forma de construir una URL del wizard.

| Ruta | Pantalla | Requiere sesión |
|---|---|---|
| `/activate` | `ActivateAccountScreen`, «Activa tu cuenta» (ver arriba) | no |
| `/activate/natural` | `AccountSituationScreen`, solo desde el recorrido de una empresa | no |
| `…/existing/login` | `OnboardingLoginScreen` (abre la sesión; con el onboarding pendiente sigue a la reactivación) | no |
| `…/new/start` | `NewAccountIntroScreen`, «Antes de empezar» | no |
| `…/new/cedula` | `CedulaScanScreen` de recovery: OCR o número, y captcha (paso 1) | no |
| `…/new/has-account` | «Usted ya tiene una cuenta», con «Reactivar mi cuenta» | no |
| `…/new/unavailable` | «Registro no disponible» (nacido antes de 1980) | no |
| `…/new/personal-data` | `PersonalDataScreen`, «Confirme sus datos» (paso 2, solo si faltan datos) | no |
| `…/new/credentials` | `CreateCredentialsScreen`, la clave que cierra el expediente (paso 6) | no |
| `…/email`, `…/email/otp` | correo (paso 2) | no |
| `…/liveness`, `…/liveness/capture`, `…/liveness/result/:outcome` | prueba de vida (paso 3) | no |
| `…/phone`, `…/phone/otp` | teléfono (paso 4) | no |
| `…/address/form` | domicilio (paso 6) | no |
| `…/review` | `InformationReviewScreen`, «Revisa tus datos» de «Soy nuevo» | no |
| `…/biometrics` | `BiometricsScreen` (paso 9) | no |
| `…/done` | `OnboardingSuccessScreen` | no |

## Persona jurídica en el rediseño v3

> Fase 4, 2026-11-04. Plan en
> [2026-11-04-redesign-v3-company-access.md](../superpowers/plans/2026-11-04-redesign-v3-company-access.md).
> Lo que sigue a esta sección describe las llamadas reales, que no cambiaron. Las pantallas sí: donde
> abajo se nombran `AuthorizedIdentityForm`, `AccessHelpScreen` o «¡Empresa activada!», hoy rigen las
> de esta sección.

**Procesos** (`core/router/company_processes.dart`):

| Pantalla | Camino A, «Acceso empresarial» | Camino B, «Activación de empresa» |
|---|---|---|
| Acceso con RIF y clave | Paso 1 de 4 | no aplica |
| Buscar el RIF | no aplica | Paso 1 de 5 |
| Quién ingresa | Paso 2 de 4 | Barra en 1, sin texto |
| Estado de la cuenta, login personal | Paso 3 de 4 (antes del 2026-11-23, «Cuenta de persona natural»; PRO-12) | Barra en 1, sin texto |
| Solicitud de acceso | Paso 4 de 4 | Paso 4 de 4 de `Acceso empresarial` |
| Datos, dirección, actividad, resumen | no aplica | Pasos 2 a 5 de 5 |
| Contactos de la activación | Paso 4 de 4 | Paso 5 de 5 |
| Empresa activada | Completado | Completado |

**Cadena del activador.** De las pantallas huérfanas del prototipo, solo `empresa-resumen-activacion`
y `empresa-activada-final` dan el diseño del resumen y del final reales. Las otras tres enseñan datos
y personas del SAREN antes del punto seguro y no se portan (Ezequiel, 2026-11-04). El resumen conserva
«Editar» por sección y no lleva «Recaudos»; el final no lleva «Expediente».

**Solicitudes de acceso: reales fuera de `USE_FAKE_AUTH`** (2026-11-09; ver «Relaciones reales en el
camino A»). `CompanyAccessRepository` vive en `domain` y tiene dos implementaciones:
`ApiCompanyAccessRepository` y `DemoCompanyAccessRepository`, que el provider elige con
`AppConfig.useFakeAuth`. **Las cédulas de esta tabla son de prueba solo con `USE_FAKE_AUTH`**: fuera
de él son cédulas cualesquiera y van por los endpoints (`ApiCompanyAccessRepository.standingFor` y
`testPersonFor` devuelven `null`). Con `USE_FAKE_AUTH`, `standingFor` lee la cédula escrita en el
panel:

| Cédula | Estado | Recorrido |
|---|---|---|
| 11111111 | `linked` | Login y `enterCompanyHome` |
| 22222222 | `linkedWithoutPassword` | «Recuperar mis datos» en modo empresa, login con su RIF escrito y `enterCompanyHome` |
| 33333333 | `unlinked` | «Inicie sesión», login y solicitud |
| 44444444 | `unlinkedPending` | «Recuperar mis datos» en modo empresa, login con su RIF escrito y solicitud |
| 55555555 | `requestPending` | Login y «Su solicitud está pendiente»; deja el aviso en su Inicio |
| 66666666 | `requestRejected` | Login, rechazada e «Ir a mi inicio» |
| Fuera del SAREN, en el B | `unlinked`, real | «Inicie sesión» o «Usuario no identificado», y solicitud |
| Cualquier cédula real, en la activación del A | `person-status` | `NEW_PERSON`: «Usuario no identificado». `OPEN_PROCESS`: la reactivación con el token de la empresa, sin captcha ni pantallas intermedias, y al terminar el login con su RIF. `SIGN_IN` o sin respuesta: como antes (login si está vinculada; si no, «Inicie sesión») |
| Cualquier otra, con `USE_FAKE_AUTH` | `null` | Camino real de identificación; después del login cae en «Solicite acceso» (el demo responde `unlinked`: el modo fake nunca activa empresas reales) |

`person-status` (`POST /api/onboarding/legal/person-status`, backend `92afc4f0`, 2026-11-17, punto
5.5 de los pendientes enviados a backend) dice sin login por dónde sigue una cédula, con el
`legalSessionToken`. Solo hay token en la activación del A: el B lo recibe recién tras la inscripción,
y el login con el usuario de la empresa no lo tiene. Corre en paralelo con
`checkPersonRegistration`, gasta una de las 10 consultas del token (no se reintenta) y un fallo no
bloquea: decide el login y la consulta del vínculo de después. Solo se lee `nextStep`: `linked` es
cualquier relación vigente (base nueva o padrón, aprobada o no), y el acceso lo sigue decidiendo
`accessStanding`.

Tres reglas sostienen esa tabla:

- **Una cédula de prueba nunca llega al backend.** No consulta SAIME, no viaja al onboarding y no
  llama a `join-person` ni a `activate-company`, que escriben un vínculo irreversible. Lo cuida
  `test_cedula_never_links`.
- **El login personal sigue siendo real.** Con cédula de prueba, la cuenta no tiene por qué ser esa
  cédula: el filtro solo rechaza la cuenta de una empresa. Por eso 11111111 y 22222222 terminan en un
  `signin-switch` real, que falla si esa cuenta no tiene la empresa: la persona queda en su Inicio
  personal con el aviso de siempre.
- **La razón social solo en el A.** Desde SeniatApp 2 (2026-11-06) la solicitud, la pendiente, la
  rechazada y el aviso del Inicio nombran a la empresa por su razón social en el camino A, donde las
  credenciales de la empresa ya se validaron y la persona ya inició sesión. En el B siguen solo con
  el RIF.

**SeniatApp 2 (2026-11-06).** Plan en
`docs/superpowers/plans/2026-11-06-seniatapp2-existing-company.md`. 5555 y 6666 inician sesión antes
de ver su estado (reunión del 05/11). Los roles que se piden eran Autorizado y Representante legal;
desde el 2026-11-09 son los nueve cargos del backend. El
login personal lleva «Recordar sesión», «Recuperar acceso» y «Activar mi cuenta como persona
natural»; los dos últimos vuelven a él con el RIF escrito (`retomar`). Si la activación es «Soy
nuevo», termina con sesión y `continueWithCompany` sigue con la empresa: entra si está vinculada o
pasa a «Solicite acceso». La marca es `CompanyOnboardingData.returnsToCompany`. La reactivación
devuelve el RIF por `pop` a quien abrió la elección de persona natural, sea el alta o este login.

**Sin la cuenta personal lista, «Recuperar mis datos» (SeniatApp 2, `rd.modo = empresa`).** En el
camino A la cadena `ob-ex` ya no se usa: Ezequiel decidió el 2026-11-06 que todas las cédulas vayan
por el recorrido del diseño. `AccountRecoveryFlow.startForCompany` arranca en «Su cédula asociada a
la cuenta» con nombre, usuario y cédula enmascarados y sin captcha, y sigue igual que «Recuperar mis
datos»; el final dice «Entrar a la empresa» o «Seguir con mi solicitud de acceso». Dos entradas:

- **2222 y 4444**, desde el panel, sin login. El rostro no va al SAIME y los datos son los de
  `CompanyAccessDemoSource.people`. Como el recorrido simulado no abre sesión, al terminar vuelve al
  login personal con su RIF escrito (`CompanyRoutes.rifParam`) y, con
  `CompanyOnboardingData.personalAccountReady`, ese login ya no pide el onboarding.
- **Una cédula real**, después de su login, si la sesión trae el onboarding pendiente. Antes del login
  no se puede saber: `identify` responde 404 igual a una cédula sin cuenta. La cédula sale de
  `documentoIdentidad` o, si no viene, del RIF; sin ninguno sigue la actualización de siempre. Al
  terminar sigue con la empresa con su sesión. Mientras el recorrido sea simulado, el backend sigue
  viendo el onboarding pendiente.

El camino B no cambia: sigue con la actualización `ob-ex`.

**Un recorrido abandonado no se cuela en otro.** `companyOnboardingProvider` vive más que un recorrido
y no se limpia al volver con la flecha. Por eso la revisión, la clave y el éxito solo leen el estado de
acceso con `OnboardingData.startedFromCompany`, que escribe `startAsCompanyOperator`.

«Cree su clave personal» es simulada y no escribe nada: la cuenta real ya tiene clave. La flecha de la
intro de actualización sigue siendo la salida del onboarding pendiente, porque con la sesión personal
abierta el guard devolvería a la persona al flujo. La solicitud pendiente aparece en el Inicio
personal (ver «6. Inicio personal» en «Relaciones reales en el camino A»).

### Relaciones reales en el camino A (2026-11-09)

Plan y decisiones en
[2026-11-09-company-relationships-design.md](../superpowers/specs/2026-11-09-company-relationships-design.md).
Fuera de `USE_FAKE_AUTH`, la decisión de si la persona entra a la empresa sale de la API de relaciones
de `tax-payer` (`lib/core/relationships/`; contrato en [backend-api.md](../backend-api.md)), no de las
cédulas de prueba. Hasta ahora una cédula real hacía `join-person` y `activate-company` directamente y
entraba sin que nadie la aprobara.

**Cómo se llega al camino A.** Con «Entro por mi empresa con el usuario de la empresa» en
`/activate` (`startCompanyPath`). Desde el 2026-11-20 no hay pantalla de situación de la empresa.

**1. Antes del login personal.** En «Identifique quién ingresa», una cédula vinculada sigue al login
personal; una que no lo está ve «Tu cédula no está vinculada a esta empresa» y va al mismo login.
Desde backend `aea250aa` (2026-11-17) `identification-company` trae `vinculadas`, las relaciones
vigentes de la base nueva, y vinculada es figurar ahí con `authorized: true`, el mismo criterio que
`relationships/me`; quien solo figura en SAREN ve la pantalla intermedia. Si `vinculadas` llega en
`null` (la base nueva no respondió, o un ambiente sin ese cambio), se decide como antes, con las
`personas` de SAREN. La identificación solo elige la pantalla intermedia: no da acceso, eso lo
responde el backend después del login (paso 2). Las cédulas de prueba, solo con
`USE_FAKE_AUTH`, siguen como en la tabla.

**2. «Consultando su acceso».** Después del login personal (y tras «Recuperar mis datos» en modo
empresa, o al terminar el onboarding pendiente) el router abre `CompanyRoutes.accessStanding`
(`CompanyAccessStandingScreen`), que llama a `resolveAccessStanding` →
`CompanyAccessRepository.standingIn(rif)`. Con el token de la persona, en este orden:

| Consulta | Resultado | Pantalla |
|---|---|---|
| `GET relationships/me`: relación con el RIF de la empresa y `authorized: true` | `linked` | Activación: `linkAndActivate` |
| `GET relationship-requests/me?status=PENDING,REJECTED` de esa empresa, con alguna `PENDING` (gana sobre una rechazada) | `requestPending`, con el cargo | «Su solicitud está pendiente» y el aviso en el Inicio personal |
| Lo mismo, con alguna `REJECTED` | `requestRejected` | «No fue posible aprobar la solicitud» e «Ir a mi inicio»; borra el aviso del Inicio si era de esa empresa. Es definitivo para esa empresa por el A |
| Ninguna | `unlinked` | «Solicite acceso» |

Una `CANCELLED` o `REVOKED` no cuenta: la persona puede volver a pedir. Un fallo de red o 5xx no manda a
«Solicite acceso»: la pantalla muestra el error con «Reintentar» (`company_access_standing_retry`) e
«Ir a mi inicio» (`company_access_standing_exit`), que sale del flujo como las demás pantallas de
empresa (`_leaveCompanyFlow`: limpia los dos flujos y va al Inicio). La ruta se abre con `go`, así que
no hay pila ni flecha atrás, y hay fallos que reintentar no arregla (la cuenta de otra persona, una red
que no llega). No usa `PopScope`: es una lectura, irse no deja nada a medias.

**3. «Solicite acceso».** El selector «Rol solicitado» carga los cargos 01 a 09 de
`GET relationships/roles` (`requestableRolesProvider`; con error, mensaje y «Reintentar»), con
mayúscula inicial. «Enviar solicitud de acceso» hace `POST relationship-requests/me`:

| Respuesta | La app |
|---|---|
| 201 `PENDING` | «Solicitud enviada a la empresa» (la aprueba la empresa o su representante legal, B-02; hasta el 2026-11-23 decía «a los accionistas», que la API no cumple), guarda el aviso y «Ir a mi inicio» |
| 409 «ya tiene una pendiente» | La pantalla de pendiente (vuelve a `accessStanding`) |
| 409 «ya tiene ese cargo autorizado» | Vuelve a `accessStanding`: queda como vinculada |
| Otro error | El mensaje del backend, sin salir de la pantalla |

El POST no se reintenta (`RetryInterceptor.noRetryFlag`) y los 409 se distinguen por texto en un solo
lugar (`RelationshipErrors`). **La app no cancela solicitudes**: el diseño no trae el botón.

**4. El guard de `linkAndActivate`.** Lo primero que hace es negarse (`ActivationFailed` con «Su acceso
a la empresa todavía no fue aprobado.»; la pantalla de activación lo muestra con «Reintentar» e «Ir a
mi inicio», `company_activation_exit`, la misma salida de arriba) salvo que `_mayLink`: no es una cédula de prueba y la situación
es `newRif` (camino B, como siempre) o `existingUser` con `accessStanding == linked` **resuelto para
esa empresa y esa persona**: `resolveAccessStanding` guarda junto al estado el RIF
(`accessStandingRif`) y la persona del panel (`accessStandingPerson`) por los que preguntó, y `_mayLink`
exige que sean el RIF de `legalIdentification` y la persona que sigue en el panel. Una situación
`null` también bloquea. `selectPerson` borra el `accessStanding` resuelto; `identifyCompany` lo borra
solo si cambia el RIF (`reidentifyCompany` pasa por ahí con la misma empresa y sigue derecho a la
activación). `resolveAccessStanding` no escribe si la cuenta de la sesión no es la del panel, y si la
persona o la empresa cambiaron mientras esperaba devuelve un `Error` («Los datos cambiaron mientras
consultábamos su acceso.») en vez de la respuesta vieja: el vínculo irreversible solo se escribe para
quien el servidor dijo que está aprobado. La
pantalla de éxito del onboarding natural, en el A, también pasa por `accessStanding` y no va directo
a la activación.

**El camino B también consulta antes de solicitar (2026-11-12).** En el B, una cédula que no figura
entre las personas de SAREN queda `unlinked` por `markUnlisted`, sin preguntarle al backend, y tras
su login iba directo a «Solicita acceso»: quien ya tenía una solicitud `PENDING` en esa empresa podía
pedir otra. Ahora todo lo que iba a abrir la solicitud (`_afterOperatorLogin`, `continueWithCompany`
y el final del onboarding pendiente) pasa por `requestAccessPath`, que con una cédula real abre
`accessStanding`. La consulta reparte como en el A: pendiente → «Tu solicitud está pendiente» con
«Ir a mi inicio» (al Inicio de la app), rechazada → su pantalla, ninguna → «Solicita acceso». Con la
relación aprobada y sin activación del A (sin `legalIdentification`) entra a la empresa con
`enterCompanyHome`: no hay token que vincular. Las cédulas de prueba siguen yendo directo, con su
estado simulado.

**5. Después de la aprobación.** Lo normal es que la persona no vuelva por el camino A: la empresa le
aparece en «Mis empresas» y entra con `signin-switch`. Si vuelve por el A con la clave de la empresa,
`linkAndActivate` sigue haciendo `join-person` + `activate-company` con la relación aprobada.
**Pendiente de backend** (`docs/backend-pendientes.md`, flujo 7, punto 11): backend dice que
`join-person` ya no hace falta tras la aprobación, pero `activate-company` exige una persona vinculada
con `join-person` y el mismo token. La app no cambia hasta que responda.

**6. Inicio personal.** Las solicitudes pendientes salen de `relationship-requests/me?status=PENDING`
real (`PendingCompanyRequestsNotifier`, `core/profile`), con la empresa por `company.name` y el cargo
por `role.description`. **Desde el 2026-11-10 se guardan todas**, una por empresa y la más reciente
primero (antes, solo la primera): el selector de perfiles y «Solicitudes» de Empresas las listan
todas; el Inicio lleva un solo aviso, el de la solicitud si hay una o «Solicitudes de acceso
pendientes» con la cantidad si hay varias. `/solicitud-acceso` muestra el estado solo con una; sin
ninguna o con varias, lleva a Solicitudes. Se carga solo para la persona natural en su propia sesión
(no con la sesión cambiada a una empresa), y cada nueva identidad o cambio de vínculos las vuelve a
cargar. **Una carga que responde manda, también vacía**: si la empresa la aprobó o la rechazó, ya no
hay `PENDING` y el aviso desaparece (spec §5); un error no toca lo que había. Lo que `record` acaba de
guardar no lo pisa una carga que ya estaba en curso (`record`, `clear` y `clearFor` cuentan como una
generación nueva); `record` reemplaza la solicitud que hubiera de esa misma empresa. Las borran el
cierre de sesión y, de a una, el router cuando resuelve una solicitud `requestRejected` (`clearFor`,
compara el RIF sin guiones): solo la de esa empresa. Con `USE_FAKE_AUTH` no se cargan del backend y
siguen en memoria como antes. Las invitaciones de las empresas, que llegan en la misma lista con
`origin: "COMPANY"`, se descartan aquí desde el 2026-11-18 (las lleva `companyInvitationsProvider`, ver
[profile.md](profile.md)). «Vincular otra empresa» es real desde el 2026-11-18 (ver
[company.md](company.md)).

**Invitación pendiente en el camino A (2026-11-18).** `standingIn` devuelve
`CompanyAccessStanding.invitationPending` (con cargo y `requestId`) si la empresa invitó a la persona
y la invitación sigue `PENDING`; gana sobre una solicitud propia pendiente o rechazada, y pierde
contra una relación ya autorizada. El router la lleva a `CompanyRoutes.invitation`
(`CompanyInvitationScreen`) en vez de a «Solicite acceso»:
- **Aceptar** → `accept` → se vuelve a consultar el estado: ahora es `linked` y sigue como una
  solicitud aprobada (activación o entrada a la empresa). No renueva la sesión: el flujo sigue con un
  `signin-switch`.
- **Rechazar** → hoja de confirmación, sin motivo (diseño SeniatApp 3; la API lo hace opcional
  desde el 2026-12-07) → `reject` sin cuerpo → aviso y salida al Inicio.
- **Ya no pendiente** (la empresa la canceló) → se vuelve a consultar el estado.
- Un fallo se queda en la pantalla con su mensaje.

`opensRequest` incluye la invitación pendiente: quien la tiene no entra a la empresa, y tras el
onboarding pendiente el botón final dice «Ver la invitación de la empresa» y vuelve a consultar el
estado. Ninguna cédula de prueba la simula.

**Cancelar una solicitud (desde el 2026-11-16).** `POST /api/taxpayers/relationship-requests/me/{id}/cancel`,
sin cuerpo, solo para una solicitud `PENDING` propia. Se ofrece en dos lugares: tocando la fila en
Solicitudes de Empresas, y con «Cancelar solicitud» en `/solicitud-acceso`. Las dos abren la misma
hoja (`showCancelPendingRequestSheet`, en `core/profile` porque la usan Perfil y el router), que pide
confirmar con la empresa, el RIF y el rol. Solo se ofrece con el `requestId`: lo trae la carga de
`relationship-requests/me`, no las solicitudes que el alta registra con `record` antes de que haya
sesión propia (`PendingCompanyRequest.canCancel`).

| Respuesta | Qué hace la app |
|---|---|
| 200 | La saca de la lista, vuelve a pedirla y avisa «Solicitud cancelada». Desde `/solicitud-acceso`, va al Inicio |
| 409 (ya aprobada o rechazada) o 404 (ya no existe para esta persona) | `RequestNoLongerPending`: no la quita a mano, vuelve a pedir la lista y avisa «Tu solicitud ya no está pendiente». El 409 trae un texto técnico («Una solicitud APPROVED no puede pasar a CANCELLED.»), por eso no se muestra |
| Otro error | Se queda en la hoja con el texto del servidor y deja reintentar; la lista no cambia |

Desde backend `f7264be4` (2026-11-17) tax-payer manda `code`: `RELATIONSHIP_REQUEST_NOT_FOUND` y
`RELATIONSHIP_REQUEST_ILLEGAL_TRANSITION` son `RequestNoLongerPending`, y un 409 con otro código
(`COMPANY_WRITE_IN_PROGRESS`) es un error que deja reintentar. Sin `code`, el 404 y el 409 se reconocen
por el estado. Lo decide `RelationshipErrors.cancelOutcomeOf`, el único lugar que lo mira, como los
409 de la creación (`RELATIONSHIP_REQUEST_ALREADY_PENDING` y `RELATIONSHIP_ALREADY_AUTHORIZED`, o
el texto sin `code`).

El lado empresa (aprobar, rechazar y revocar) está en [company.md](company.md).

## Persona jurídica

Desde el 2026-10-29 los dos caminos **inscriben (B), asocian y activan la empresa** con los
endpoints `onboarding/legal` de `auth-service`. Diseño completo en
[2026-10-29-legal-entity-onboarding-design.md](../superpowers/specs/2026-10-29-legal-entity-onboarding-design.md).
Dos reglas de Ezequiel gobiernan todo el tramo:

- **Primero la persona, después la empresa.** Nadie hace nada de la empresa sin antes entrar con su
  login personal, probar que la cuenta es de la cédula que escribió y hacer su onboarding de
  persona natural **completo** (el de "ya tengo usuario", tal cual).
- **Los datos de la empresa no se muestran a cualquiera.** En el B, escribir un RIF no enseña nada:
  la empresa aparece recién cuando la persona se validó.

| | Camino A — empresa con usuario | Camino B — empresa nueva con RIF |
|---|---|---|
| 1 | Usuario y clave de la empresa (`identification-company`, sin captcha ni sesión) | RIF, consultado en SAREN sin mostrar nada |
| 2 | Panel: cédula. No muestra a nadie | Panel con solo el RIF escrito: la cédula tiene que estar entre las personas de SAREN |
| 3 | Login personal: la cuenta tiene que ser la de esa cédula | Igual. Después, ¿la empresa ya está en el padrón? → camino A |
| 4 | Su onboarding de persona natural, si le falta | Igual |
| 5 | — | Datos de la empresa, dirección fiscal, actividad económica y resumen |
| 6 | — | Inscripción (202) y espera |
| 7 | Consulta del vínculo (`accessStanding`); solo con la relación aprobada: `join-person` → correo y celular si faltan → `activate-company`. Sin ella, pendiente, rechazada o «Solicite acceso» | `join-person` → correo y celular si faltan → `activate-company`, sin preguntar |
| fin | «¡Empresa activada!» → Inicio y `signin-switch` a la empresa | Igual |

**Ninguno de los dos numera pasos**, y el final no pasa por el login: la persona ya tiene su sesión.

**Sin pantalla de confirmación** (decisión de Ezequiel, 2026-10-29). El diseño tenía una —«Vas a
asociar a V-… con … No se puede deshacer.»— porque `join-person` escribe un vínculo irreversible. Se
quitó: cuando se llega a la activación la persona ya entró con su cuenta, que es la de la cédula
escrita, y ya hizo su onboarding, así que no queda nada que confirmar.

### Endpoints

| Método | Ruta | Para qué | Auth |
|---|---|---|---|
| POST | `/api/onboarding/legal/identification-company` | A: usuario y clave de la empresa → `legalSessionToken` (30 min), RIF, razón social, personas de SAREN y `vinculadas` (relaciones vigentes de la base nueva con `authorized`; `null` si no se pudieron leer). No abre sesión | anónima, sin reintento |
| POST | `/api/onboarding/legal/unregistered/identification-company` | B: inscribe la empresa con los datos del formulario. 202 con el token | HMAC, sin reintento |
| GET | `/api/onboarding/legal/unregistered/identification-company/{token}` | B: estado de la inscripción (`EN_PROCESO`, `COMPLETADA`, `RECHAZADA`) | anónima |
| POST | `/api/onboarding/legal/join-person` | Vincula a la persona y le abre su sesión natural. **No se deshace** | anónima, sin reintento |
| POST | `/api/onboarding/legal/activate-company` | Activa la empresa. Repetirla es inocuo | anónima, idempotente |
| GET | `/api/v1/catalogos/{tipo}` | Tipo y clase de sociedad, oficinas de registro y el árbol de actividades | anónima |
| GET | `/api/v1/inscripciones/busqueda?rifPrevio=` | B: ¿la empresa ya está en el padrón? | JWT de la persona |

Contratos en [backend-api.md](../backend-api.md). `LegalOnboardingRepository` (real y fake) los
envuelve; `CompanyCatalogRepository`, los catálogos. La firma HMAC de la app (`saime-integration`)
pasa el gateway de la inscripción (verificado el 2026-10-29).

### Camino A

`CompanyCredentialsScreen` identifica la empresa sin abrir sesión. Avisa arriba de los campos que
después hay que decir quién ingresa. El panel recibe la empresa del notifier (`legalIdentification`):

- **Usuario y clave de la empresa, nunca el RIF** (diseño del 12/11; Ezequiel, 2026-11-12: ningún
  ingreso de la app usa el RIF). Campo «Usuario de la empresa», sin selector J/G; viaja sin espacios
  en los extremos y con su caja. El login de quien opera la empresa pide igual su «Usuario personal».
  Desde el 2026-11-23 (PRO-12), si el usuario no es de la cédula escrita, «El usuario no corresponde a
  la cuenta personal de la cédula …» va **bajo el campo** (`ValidationFailure.fieldErrors`). Un usuario
  o una clave errados siguen en el banner «Usuario o clave incorrectos»: `signin` responde el mismo 401
  y la app no puede saber cuál de los dos falló.
  Si una recuperación o una reactivación devuelve un RIF, no se escribe en el campo
  (`core/session/login_username.dart`).

- **Cualquier cédula sigue.** La pertenencia la prueban el usuario y la clave de la empresa; el
  servidor no exige que la persona esté entre las de SAREN, y esas pueden venir sin documento. Entrar
  a la empresa, en cambio, exige la relación aprobada.
- **Las personas de SAREN no se muestran** (decisión de Ezequiel, 2026-10-29): la pantalla que pide
  la cédula no dice quién figura en el registro. Ver «La cédula reemplazó a la lista de personas
  autorizadas». Desde el 2026-11-09 sí deciden qué pantalla sigue (login directo o «Su cédula no está
  vinculada»), pero no dan acceso.
- **El login de la persona no exige asociación** (`requireAssociation: false`). Desde el 2026-11-09 el
  acceso lo decide la aprobación de la empresa («Relaciones reales en el camino A»); `join-person`
  solo escribe el vínculo después de ella.

**El token de la empresa dura 30 minutos** y el onboarding completo de la persona puede tardar más.
Si `join-person` o `activate-company` dicen que venció, `CompanyCredentialsScreen(fixedUsername:)`
pide **solo la clave** y vuelve a la activación. La clave no se guarda: se pide de nuevo.

### Camino B

`CompanyRifScreen` consulta SAREN y el notifier guarda la empresa y siembra la solicitud
(`NewCompanyApplication`) con razón social, número, tomo y fecha de constitución
(`SarenCompany.registry`). El panel no la muestra (`revealCompany: false`): solo "Empresa con RIF" y
el RIF escrito. La cédula se compara contra las personas de SAREN como antes; una empresa sin
personas no deja seguir a nadie.

**Desde el 2026-11-23 se pregunta también al buscar el RIF (PRO-02).** Apenas el SAREN encuentra la
empresa, `companyRegistration` consulta `company-activation`: si ya está activada, la app abre
«Esta cuenta ya está activa» (`?alBuscar=true`) antes de identificar a nadie, con «…inicia sesión
con el usuario y la clave de la empresa.», la tarjeta con el RIF (sin razón social: la persona no
probó que pertenezca a la empresa) y **Iniciar sesión**, que empieza el camino A. «Volver» regresa al
RIF. Sin respuesta, o con la empresa sin activar, sigue al panel como antes, y la consulta posterior
al login hace de respaldo.

Después del login personal, `companyRegistration` consulta
`GET /api/onboarding/legal/company-activation/{rif}` (backend `10f41121`, desde el 2026-11-17; pública,
sin token, responde `{taxpayerId, companyActivated}` o 404). Reemplaza a la búsqueda en el padrón
(`searchByRif`), que era la validación anterior. La inscripción del B rechaza cualquier empresa que
ya esté en la base nueva, activada o no, así que la persona no hace su onboarding en vano:

| Respuesta | `CompanyRegistration` | La app |
|---|---|---|
| 200 `companyActivated: true` | `activated` | `CompanyAlreadyRegisteredScreen`: «Esta cuenta ya está activa» |
| 200 `companyActivated: false` | `registered` | La misma pantalla con `?sinActivar=true`: «Esta empresa ya está registrada en el SENIAT» y «Ingresar con el usuario de la empresa», que empieza el camino A de cero (decisión de Ezequiel, 2026-11-17) |
| 404 (`LEGAL_ONBOARDING_COMPANY_NOT_FOUND`, o sin `code`) | `notRegistered` | Sigue el camino B |
| Cualquier otro fallo | `null` | Sigue: el 400 «La empresa existe…» de la inscripción hace de respaldo |

Esa pantalla tiene dos salidas (2026-11-12). **«Ir al inicio»** sale del flujo con
`_leaveCompanyFlow`: la persona ya inició sesión en el recorrido, así que va al Inicio de la app (o a
su onboarding pendiente, por el guard) y no a otro login; antes decía «Iniciar sesión» y la mandaba
al acceso de empresa del camino A. **«Volver»** hace `go` al RIF, que queda solo en la pila: su
flecha cae en `_backToStart`: con la sesión abierta, `_leaveCompanyFlow`; sin sesión,
`/activate`. Antes las dos usaban `_pop` a secas y, sin nada debajo, la pantalla del RIF no tenía
flecha ni salida.

**El formulario** (`company_form_screens.dart`) es la primera vez que se ve la empresa:

- **Datos y registro mercantil.** Razón social, nombre comercial (opcional), correo de la empresa
  (vacío: no puede ser el de otro contribuyente, así que no se precarga el de la persona), tipo y
  clase de sociedad, oficina, número, tomo, folio, protocolo (hasta 20) y fecha. La oficina se elige
  del catálogo del padrón: su código no es el de SAREN (314 en SAREN es 331 en el padrón).
- **Dirección fiscal**: `AddressFormScreen`, la del domicilio de persona natural.
- **Actividad económica.** Grupo → división → clase, y actividad solo si la clase no es terminal; el
  CIIU es el código del nodo terminal. Cómo se identifica y actividad principal hasta 160
  caracteres; sector privado, público o mixto.
- **Resumen**, con "Editar" por sección (`?desdeResumen=1`: al continuar, vuelve al resumen).
- **Sin obligaciones**: el backend las acepta pero son opcionales. Fuera de esta versión.

**La inscripción** (`inscribeCompany`) envía y consulta el estado cada 2 s, hasta 3 minutos:

| Resultado | La app |
|---|---|
| `COMPLETADA` | Carga la empresa y su token, y sigue a la activación |
| `RECHAZADA` | Vuelve al resumen con el `mensaje` del backend |
| Estado 404 o token vencido | «La inscripción venció. Envíala de nuevo.» |
| 400 «La empresa existe…» | `CompanyAlreadyRegisteredScreen` sin activar (`?sinActivar=true`): la empresa existe y se activa por el camino A |
| 409 (`UnknownFailure` con «identificación en curso») | «Ya hay una inscripción en curso para este RIF. Espera unos minutos.» |
| Más de 3 minutos | «La inscripción está tardando más de lo normal…» |

Ningún fallo toca la solicitud: el resumen vuelve con los datos como estaban y el motivo
(`inscriptionError`). La espera no tiene flecha, pero tampoco `PopScope`: bloquearía el `pop` del
router que vuelve al resumen. Un token vencido al activar vuelve al resumen a inscribir de nuevo.

### El tramo común: vincular y activar

`linkAndActivate` hace `join-person` con la cédula del panel y después `activate-company`. En el A solo
corre con la relación aprobada (guard de «Relaciones reales en el camino A»); el B no cambia:

- **Lista para activar, `join-person` puede venir sin sesión.** Desde el 2026-11-10 dev responde
  `sessionToken: null` y `expiresAt: null` con `nextStep: READY_TO_REGISTER` a una persona que ya
  terminó su onboarding (`origin/develop` siempre manda token; dev corre otra versión). Ahí no hay
  nada que confirmar: `PersonLink.session` queda en `null` y se sigue a `activate-company`. Sin token
  y con contactos pendientes sigue siendo un error de formato. Repetir `join-person` es inocuo
  (`CompanyLinker` devuelve la relación que ya existe).
- **No vincula dos veces con el mismo token** (`linkedWithToken`). Con otro token sí: activar solo
  ve a las personas vinculadas con el suyo.
- **Si faltan contactos** (`nextStep` distinto de `READY_TO_REGISTER`), `adoptLegalSession` deja la
  sesión de `join-person` en el flujo natural y se confirman correo y celular con sus pantallas, con
  `?activacionEmpresa=<camino>`. `_route` propaga el parámetro; al verificar el celular se vuelve a
  la activación. **No se llama a `POST /api/onboarding/session`**: gastaría un captcha y
  reemplazaría el token; si la sesión vence, se vuelve a la activación, que vincula de nuevo.
- **El 400 «Hay personas vinculadas que no han confirmado…»** al activar vuelve a vincular una vez,
  solo para saber qué contacto falta.
- **Las pantallas de activación e inscripción arrancan después del primer frame**: la inscripción
  escribe en el estado antes de su primer `await`, y Riverpod no deja modificar un provider durante
  el build.

`CompanyActivatedScreen` (recuperada de `92f4aec^`, sin las filas de fecha y expediente de la demo)
muestra «Activado por» con el nombre de la sesión, y «Ir a la empresa» llama a `enterCompanyHome`:
limpia los dos flujos, va al Inicio y pide el `signin-switch`. **Hoy ese cambio falla en dev** para
quien quedó vinculado solo por `join-person`: ver «Dependencias de backend». La persona queda en su
Inicio personal con el aviso del cambio.

### Entrar con el usuario de la empresa

Es el login general, no el onboarding. Desde el 2026-10-29 **una cuenta J/G no lee el `onboarding`
de `/me`** (`AuthNotifier._onboardingOf`): ese claim es "la cédula pasó SAIME", y una empresa nunca
pasa, así que la recién activada volvía al onboarding en cada login. Sin cuenta de origen va siempre
al panel; una sesión de `signin-switch` entra directo, porque la persona ya se identificó. Ya no hay
marca local de empresa: `enterCompanyHome` dejó de guardarla.

Desde el 2026-11-17 el panel se comporta como el camino A (antes el login personal exigía
`requireAssociation: true` y rechazaba con un mensaje a quien no estaba en las `empresas` de su JWT,
sin mostrar su solicitud ni dejar activar). Al escribir la cédula, `openSessionCompany` marca
`fromCompanySession` y guarda el usuario de la sesión de la empresa. Después:

1. El login personal ya no exige la asociación; sigue rechazando otra persona y una cuenta de empresa.
2. Tras el login (o al terminar su onboarding pendiente, con `companyActivation: existingUser`), la
   consulta del vínculo de siempre (`accessStanding`):
   - **Solicitud pendiente** o **rechazada**: su pantalla, con «Ir al inicio» (el de la persona).
   - **Sin vínculo**: solicita acceso.
   - **Vinculada**: `company-activation` con el RIF de la sesión. Activa, o sin respuesta,
     `enterCompanyHome`. Sin activar (`false` o 404), «Activa la empresa»: la clave de la empresa
     con su usuario fijo (`/acceso-empresa/clave?activar=true`), que la identifica
     (`identification-company`) y sigue a la activación del A (`join-person` y `activate-company`).

### Activar la empresa desde dentro de la app (2026-11-23)

Caso: el dueño de una empresa entró como persona natural, hizo su onboarding y ya está en la app.
No tiene que salir y repetir todo para activar su empresa. `startSessionCompanyPath(context, ref,
situation)` arranca el A (`/login`, usuario y clave de la empresa) o el B (`/rif`, SAREN) con
`fromPersonalSession: true` (`CompanyOnboarding.startFromPersonalSession`). Los endpoints de
`onboarding/legal` son públicos y no dependen de la sesión, y las rutas `/activate/**` pasan el
guard con la sesión abierta.

Lo único que cambia es que **no hay panel ni login personal**:

- **La persona es la de la sesión** (`_sessionPerson`): nacionalidad del RIF personal (`V`/`E`) y
  número de `documentoIdentidad`, o el que lleva el RIF, sin ceros a la izquierda. La cédula que
  va a `join-person` sale de ahí, **nunca de un campo escrito**: así nadie vincula a otra persona.
  Con una sesión de empresa, con `/me` en curso o fallido o sin RIF personal, la entrada devuelve
  `false` y no navega.
- **A**: tras `identification-company` sigue a `accessStanding` como después del login personal.
  Con la relación aprobada vincula y activa, igual que desde la bienvenida. **Excepción
  (2026-11-25):** sin solicitudes de por medio, si la empresa está en las empresas de la sesión y
  sigue sin activar, alcanza esa relación (`linkedByRegistry`): no hay quien apruebe. Se comprueba al
  resolver el vínculo y otra vez antes de `join-person`; si la consulta falla, no vincula.
- **La clave tiene que ser de la empresa elegida** (`expectedRif`): la de otra se rechaza antes de
  guardar nada. Ver `docs/superpowers/specs/2026-11-25-company-activation-gate-design.md`.
- **B**: tras SAREN compara la cédula de la sesión con `personas` (sin mirar ceros a la
  izquierda). Si figura, sigue con `company-activation` y los datos de la empresa. Si no figura, no
  le pertenece: consulta su estado y solicita acceso, como desde la bienvenida.
- Registrada sin activar, «Acceso con el usuario de la empresa» sigue al A **sin perder**
  `fromPersonalSession`. Ya activada al buscar el RIF, la salida es «Ir al inicio» y no «Iniciar
  sesión».

**Entrada (fase 2):** «Vincular otra empresa» → empresa no activada →
«Activar esta empresa» → `activateCompanyFromSession` → `company-activation`:
registrada sin activar → A; una empresa de la sesión que no está en la base nueva (o no se sabe) → A,
porque está en el padrón y el B la rechaza; el resto → B con el RIF escrito, sin buscar solo. La consulta a SAREN espera a que la persona presione «Buscar empresa».

**Cierre (fase 3):** tras `activate-company`, `_activateAndRenew` renueva la sesión y relee `/me`
(`sessionLinksReloadProvider`) mientras la pantalla sigue en «Activando», y recién después llega
«¡Empresa activada!» con «Ir a la empresa» (`signin-switch`). Las empresas viajan dentro del JWT:
sin renovar, la recién activada no aparece en Mis empresas ni en «Cambiar de perfil» hasta el
próximo login, y si el cambio falla la persona no tiene por dónde volver a entrar. Va antes del
cambio y no en paralelo, porque el `AuthInterceptor` descarta un token renovado si la sesión
cambió mientras tanto. Corre en toda activación, también la que empieza en la bienvenida. Un fallo
al renovar no corta nada: la empresa ya está activa y llega con el próximo token.

### Nadie entra a una empresa sin activar (2026-11-25)

Antes de `signin-switch`, `ProfileSwitchNotifier.select` pregunta a `CompanyActivationGate` (la
implementa `LegalCompanyActivationGate` con `company-activation/{rif}`; con `USE_FAKE_AUTH` siempre
activada). Vale para todo cambio de perfil: selector, Perfil, avisos y fin de la activación.

| Respuesta | Qué hace |
|---|---|
| Activada | Entra, y no se vuelve a preguntar en la sesión |
| Sin activar o 404 | `ProfileSwitchNeedsActivation` → `/empresa/sin-activar?rif=` (`CompanyNotActivatedScreen`) |
| Fallo | `ProfileSwitchFailed` con «Reintentar» siempre; no entra |

«Activar ahora» va siempre al A con la empresa elegida (`expectedRif`). «No tengo la clave» explica
que la puede activar otra persona y ofrece recuperar la clave de la empresa. «Volver a mi perfil» va
al Inicio y, desde otra empresa, vuelve con `signin-back`. Desde otra empresa, «Activar ahora» vuelve
primero a la cuenta personal (`leaveCompany`, sin pasar por el Inicio), porque activar usa la cédula
de la persona. El bloqueo es de la app: `signin-switch`
todavía entrega el token de una empresa sin activar.

**Al reabrir la app dentro de una empresa**, auth deja `OnboardingRequirement.companyActivation` y el
guard retiene a la persona en `/empresa/comprobando` (`CompanySessionCheckScreen`): ni el Inicio, ni
un enlace, ni un aviso muestran la empresa antes. Activada, sigue al Inicio; sin activar, vuelve a la
cuenta personal y muestra «Esta empresa no está activada»; si falla, «Reintentar», «Volver a mi
perfil» o «Cerrar sesión». Releer `/me` no repite la comprobación.

### Dependencias de backend

Verificado en `origin/develop` el 2026-10-29; Ezequiel se lo pide a backend:

1. **`signin-switch` mira la asociación en el padrón**, no en la base nueva donde escribe
   `join-person`: quien quedó vinculado solo por el onboarding recibe 403 «empresa no asociada».
2. **`signin-switch` exige que la empresa tenga usuario**: una empresa recién inscrita por el B no
   lo tiene.
3. **Primer login de una cuenta no migrada**: su `/me` lee las `empresas` del padrón y no trae el
   vínculo nuevo, así que el login con el usuario de la empresa la rechaza hasta el segundo login.

### Demo

Con `USE_FAKE_AUTH`, `FakeLegalOnboardingRepository` acepta `jpendiente000000022` (clave
`Seniat2025*`), inscribe en dos consultas y deja a la persona lista al vincular. En el A, la cédula
**V-00000001** y `vgonzalez12345678` recorren todo hasta el Inicio de la empresa. El B no tiene atajo:
la demo de SAREN no tiene la cédula de ninguna cuenta de demo. `FakeRegistryRepository` da por no
inscrita a la empresa de SAREN de demo (`J500733780`).

### El panel pregunta si la persona ya pasó por SAIME

> **Reemplazado el 2026-11-09**: con `/api/onboarding/process` la prueba de vida va siempre, y
> `personVerified` se fue. La consulta queda solo para `personRegistered` (ver «"Ya tengo usuario" con
> `/api/onboarding/process`»). Lo de abajo es historia.

Decisión del 2026-10-21. Al tocar el botón, el panel llama a `POST /api/onboarding/identification`
(`CompanyOnboarding.checkPersonRegistration`) con la cédula escrita, y guarda la respuesta en
`CompanyOnboardingData.personVerified`: `true` si ya pasó la verificación facial, `false` si no
(`verified: false` o 404), y `null` si no se sabe. El botón queda cargando mientras tanto. Existe para
que **quien ya se verificó no vuelva a pararse frente a la cámara**, que es para lo que el backend
creó ese endpoint.

| `personVerified` | Los dos caminos |
|---|---|
| `true` | Login personal; el paso 1 abre la sesión **sin consultar de nuevo** y sigue al correo, sin cámara |
| `false` | Login personal; el paso 1 manda a la prueba de vida sin consultar de nuevo |
| `null` | Como antes: el paso 1 consulta él mismo |

- **Una consulta fallida no bloquea el panel.** Sin red, 429 o 500 dejan `null`, y el recorrido es el
  de antes de este cambio. Bloquear dejaría trabada a la persona hasta una hora con un 429, y
  cualquiera puede provocarlo con cinco consultas a su cédula. Solo `true` salta la cámara: no saber
  nunca cuenta como "ya verificada".
- **La respuesta viaja al paso 1** con `startAsCompanyOperator(document:, verified:)`, y
  `identifyAndOpenSession` la usa en vez de volver a consultar. Cada consulta gasta una de las cinco
  por hora que el servidor admite por cédula. Se usa **una sola vez**: al volver al paso 1 (tras la
  prueba de vida, o con la sesión vencida) un `false` del panel ya no vale. Y solo si el serial
  coincide exacto: el paso 1 arma la cédula desde el perfil, y si el padrón la trae con ceros de
  relleno que la persona no escribió, consulta como siempre. El login personal se mantiene: es lo
  que prueba que quien escribió la cédula es su dueño.
- **Una respuesta vieja no se guarda.** `selectPerson` borra `personVerified`, y si mientras se
  consultaba cambió la persona, la respuesta se descarta: si no, una cédula nueva heredaría el `true`
  de la anterior.
- **Con `USE_FAKE_AUTH` la demo sigue pasando por la cámara**: el fake contesta 404 la primera vez
  que ve una cédula. Escribir la misma otra vez ya la da por verificada.
- `AuthorizedIdentityForm` perdió sus 400 ms de latencia simulada: estaban para que el botón
  mostrara su carga, y ahora la muestra la consulta real.

### El azul de la empresa y el de los procesos significan algo

El encabezado es **azul marino de la empresa mientras se habla de la empresa**
y pasa al **azul casi negro de los procesos al comenzar la validación personal
de cédula y prueba de vida**. No es decoración: el usuario cruza ese límite a
mitad del trámite y el cambio de color es lo que se lo anuncia.
`OnboardingHeaderTone` lo modela con dos valores: `person` usa
`AppColors.headerGradient` y `company`, `AppColors.companyHeaderGradient`.
Hasta el rediseño (2026-11) la empresa era verde; el diseño nuevo deja el verde
solo para éxito.

Por eso el panel es azul: está pidiendo la cédula de una persona. Y por eso lo
es todo el resto de los dos caminos —el login con su usuario y su onboarding de
persona natural—, que de ahí en adelante habla solo de ella.

### Los dos caminos desembocan en el onboarding de persona natural

> Desde el 2026-11-11 ese onboarding es el recorrido de la reactivación en modo pendiente
> (`AccountRecoveryRoutes.pendingLookup`); su final, `finishPendingOnboarding`, vuelve a la empresa.

Quien activa una empresa es siempre una persona natural: sus pasos son los de "ya tengo usuario"
tal cual, desde "Recuperando tu cuenta" y su checklist. La pantalla de éxito es el único punto del
flujo natural que se entera de la empresa:

- **`companyActivation`** (activación, 2026-10-29): sigue a la activación en el A y a los datos de
  la empresa en el B.
- **`switchToCompanyRif`** (login con el usuario de la empresa): `enterCompanyHome`.
- **Ninguno**: el Inicio personal.

`reset()` limpia los dos, para que el próximo recorrido personal no herede una empresa ajena.

### El modo limitado

Entrar con la credencial **de la empresa** no dice quién está operando. Hasta que alguien se
identifique, la empresa está abierta pero nadie puede declarar, firmar, pagar, facturar ni
administrar accesos.

Desde el 2026-10-20 de ese modo se sale cuando la persona inicia sesión con su usuario y la sesión
de la empresa se reemplaza por la suya. Desde el 2026-10-22 ningún estado lo representa:
`identityConfirmed` se borró con el recorrido viejo del B, que era el único que lo usaba. Lo
sostienen dos reglas, con test:

- `openExistingCompany()` abre la empresa sin elegir a nadie.
- `selectPerson()` **no** identifica: saber el número de cédula de alguien no prueba ser esa
  persona. Solo dice a quién apunta lo que se escribió. Y olvida `personVerified`: la verificación
  previa de una persona no exime a la siguiente.

### El panel existe solo en modo limitado

`CompanyPanelScreen` es una única pantalla con un único estado, **y el formulario de cédula vive
dentro de ella**: la tarjeta naranja va seguida del campo, sin botón intermedio ni ruta aparte. No
se lista lo que está bloqueado —la tarjeta naranja ya nombra las operaciones en prosa—, porque
repetirlo con candados debajo empuja el campo fuera de pantalla justo cuando escribirlo es lo único
que hay que hacer ahí.

Tuvo un estado "identificado" mientras el flujo terminaba en el panel: la persona pasaba la prueba
de vida, volvía desbloqueada y entraba al Home. Se eliminó al empalmar con el flujo de persona
natural, porque ya nadie vuelve a esta pantalla y un estado inalcanzable es peor que no tenerlo: se
mantiene, se testea, y miente sobre lo que la app hace. Con él se fueron `person`, `onFinish`, la
pastilla IDENTIFICADO, la tarjeta de acciones desbloqueadas y `CompanyDemoSource.gatedActions`.

### La cédula reemplazó a la lista de personas autorizadas

Hasta ahora identificarse eran dos pasos: elegir el propio nombre en una lista de las personas del
expediente y después escribir la cédula completa. Los dos se fundieron en `AuthorizedIdentityForm`,
un solo campo de nacionalidad + número, por dos razones:

- **El primer paso no probaba nada.** Los nombres de los socios están a la vista de cualquiera; el
  dato que solo su dueño conoce es el número, y ahora es lo primero que se pide.
- **La lista era una filtración.** Exhibía nombre, cargo y porcentaje accionario de todos los socios
  a cualquiera que tuviese la credencial de la empresa. Ya no se dibuja: `people` entra al widget
  únicamente para resolver contra quién coincide lo escrito, y hay tests que verifican que ningún
  nombre del expediente llega a la pantalla.

`AuthorizedIdentityForm` conserva el comportamiento estricto por defecto: cuando la cédula no
figura entre las autorizadas, ofrece `AccessHelpScreen`. El router jurídico le inyecta temporalmente
un resolver demo que acepta el documento escrito y sigue al login de la persona; no precarga esa
cédula ni la incorpora al fixture.

La nacionalidad es un campo propio de `AuthorizedPerson` y no se deduce de un texto pensado para
mostrarse: es la mitad de lo que se compara. `maskedId`, la cédula enmascarada que solo sobrevivía
para el resumen de activación del B, se fue con él el 2026-10-22.

## Decisiones de diseño

> Las secciones sobre «Ya tengo usuario» que siguen describen el wizard retirado el 2026-11-11 (ver
> «Quien ya tenía cuenta: la reactivación»). Se conservan por las decisiones que explican.

### Ajustes de la prueba en el emulador (2026-11-05)

Ezequiel los pidió al recorrer el onboarding:

- **El encabezado azul queda fijo** y solo se desplaza la hoja clara. Está en `ProcessScaffold`, así
  que vale para todos los procesos y no solo para el onboarding.
- **El selector con buscador no se achica al filtrar.** La hoja ocupa su alto máximo
  (`showAppBottomSheet(fixedHeight: true)`) y suma el alto del teclado al final. Antes, al achicarse,
  el buscador y lo que quedaba bajaban detrás del teclado.
- **Los botones del correo y el teléfono bajan el teclado:** enviar el código, verificar y
  reenviar.
- **Al confirmar el domicilio, la hoja sube** para que se vea el aviso verde, que aparece arriba
  mientras el botón quedó al final. También baja el teclado.

### Una ruta por paso, no un `PageView`

Se evaluaron tres formas: una ruta `go_router` por paso, una sola ruta con un `PageView` interno, y
un híbrido. Ganó la primera: el botón atrás del sistema y el gesto de deslizar en iOS funcionan sin
escribir una línea, y cada pantalla se abre sola en un test. Con un `PageView` hay que interceptar
el retroceso paso por paso, el gesto nativo deja de funcionar, y para probar la pantalla de revisión
hay que avanzar trece pasos o inyectar estado a mano.

El costo son ~26 entradas de ruta; se contiene en su propio archivo para que `app_router.dart` siga
siendo legible.

### El contador de pasos se deriva, no se escribe

El diseño original es **inconsistente**: la pantalla 5 dice "Paso 2 de 10", la 10 dice "Paso 5 de 9"
y biometría dice "Paso 10 de 10", porque cada maqueta escribía su propio texto. `OnboardingStep`
deriva el número de `index` y el total de la cantidad de variantes, así que insertar, mover o sacar
un paso corrige todos los encabezados a la vez. Hay un test que verifica que ninguna pantalla pueda
anunciar un total distinto al de las demás.

Total unificado: **9 pasos**.

### "Ya tengo usuario" con `/api/onboarding/process` (2026-11-09)

Quien inicia sesión con el onboarding pendiente (claim `onboarding`), y quien llega desde el panel de
una empresa, completa su onboarding con el mismo proceso de la reactivación
(`/api/onboarding/process`, en dev desde el 2026-11-08). Las pantallas son las de antes, salvo la clave.

| Paso | Pantalla | Qué llama |
|---|---|---|
| 1 | «Su cédula asociada a la cuenta», con captcha si el backend lo pide | `POST /api/onboarding/process`: token de 30 min y `referenceCode` |
| 1 | prueba de vida, **siempre** | `POST /api/saime/certifications` (HMAC) con la referencia y `operation: ONBOARDING` (obligatorio desde backend `a88b08b6`, 2026-11-13); el desenlace se sondea con `POST /process/identity` (`ProcessFaceVerifier`) |
| 2 y 3 | correo y teléfono con código | `contacts/otp*` con el token del proceso. Los guarda el cierre (desde 2026-11-11 la app no los escribe aparte) |
| 4 a 6 | cédula, rostro y domicilio | igual que antes (`addresses/me` con el JWT) |
| 7 | revisión y «Cree su clave» | `POST /process/completion`: fija la clave, marca `ONBOARDED` y devuelve un JWT nuevo |
| — | biometría y «Tu cuenta está lista» | con la sesión del cierre |

Por qué y cómo:

- **El recorrido viejo ya no marcaba el onboarding.** En `develop` solo los cierres de los procesos
  escriben `ONBOARDED` en `SC_VERIFICACIONES_T`, que es de donde sale el claim `onboarding`. Con
  `identification` + `session` la persona terminaba y el servidor la seguía viendo pendiente; la app
  lo tapaba con la marca local de `saveOnboardingCompleted`, que no sirve en otro teléfono.
- **El captcha sigue en la cédula** porque abrir el proceso lo exige aunque haya JWT
  (`captchaToken` es `@NotBlank` y se consume siempre).
- **La prueba de vida va siempre**: el proceso exige una certificación con su referencia, así que ya
  no se salta para quien había pasado por el SAIME. Por eso se fueron «Verificar identidad»
  (`IdentityCheckScreen`), el captcha reservado, `identifyAndOpenSession` y `personVerified` del panel
  de empresa. El panel sigue consultando `identification`, pero solo por `personRegistered`
  (`checkPersonRegistration`). Desde el 2026-11-10 eso sale de `registered`, no de que venga
  `taxpayer`: con `{"registered":true,"verified":false,"taxpayer":null}` la persona está en el padrón
  y va a «Inicie sesión con su cuenta personal», no a «Usuario no identificado».
- **«Conservar o cambiar la clave» pasó a «Cree su clave»** (`CreateCredentialsScreen`), decisión de
  Ezequiel: el cierre exige una clave nueva y el padrón rechaza la igual a la actual. La vista
  `PasswordChoiceScreen` queda sin ruta, para cuando backend acepte cerrar sin clave. Una vez creada,
  la fila «Seguridad» de la revisión ya no lleva a ese paso: el proceso cerró.
- **El JWT del cierre se adopta conservando el usuario recordado**
  (`adoptSession(keepRemembered: true)`): es la misma persona del login. Si el cierre no trae sesión
  (500 «su clave fue creada» o 409 «ya completó») se sigue con la del login, y la pantalla final deja
  la marca local como antes.
- **Reabrir el proceso deja los dos contactos sin confirmar** (`isVerified` y `codeAccepted` en
  `false`): el cierre exige los códigos del proceso vigente.
- **409 «ya completó» al abrir** se muestra con el texto del servidor: quiere decir que el token del
  login quedó viejo (por ejemplo, terminó en otro teléfono) y hay que volver a iniciar sesión.
- **Código**: `ExistingPersonProcessRepository` y su API viven en `onboarding`, como los de «Soy
  nuevo»; la reactivación de `recovery` tiene su propio cliente del mismo endpoint, porque una
  feature no importa otra. Los errores de los dos procesos se leen en `ProcessErrors`. El proceso que
  se usa (nuevo o existente) sale del camino elegido (`situation`).
- **Demo** (`USE_FAKE_AUTH`): `FakeExistingPersonProcessRepository` abre, aprueba el rostro y cierra
  sin sesión nueva; el fake de sesiones acepta su token en los códigos.

Pendiente en backend: aceptar el JWT en lugar del captcha y de la clave nueva (flujo 6 de
[backend-pendientes.md](../backend-pendientes.md)).

### "Soy nuevo" con `new-person` (2026-11-08)

Backend entregó la guía del proceso de persona natural nueva el 2026-11-08; se fusionó en `develop`
(`ff1c1cde`) y está desplegado en dev desde el 2026-11-09. El código fusionado coincide con la guía en
rutas, campos y textos. Reemplaza al
contrato que la app había propuesto el 06/11 (sección siguiente, que queda como historia).

| Paso | Pantalla | Qué llama |
|---|---|---|
| — | «Antes de empezar» | nada |
| 1 | cédula `V` o `E` con OCR o escrita, y captcha si el backend lo pide ([risk-based-captcha.md](risk-based-captcha.md)) | `POST /process/new-person`: token de 30 min y `referenceCode` |
| 2 | prueba de vida | `POST /api/saime/certifications` (HMAC) con la referencia y `operation: REGISTRATION` (obligatorio desde backend `a88b08b6`, 2026-11-13; BCS lo recibe como `REGISTRO`); el desenlace se sondea con `POST /process/new-person/identity` (`ProcessFaceVerifier`). Un 409 con `result` `POOR_QUALITY`/`NOT_VERIFIABLE` (desde `f78dec01`, 2026-11-15) pide repetir la captura enseguida (`ProcessIdentityPending.retakeResult`); el 409 se reconoce también por `code` `ONBOARDING_IDENTITY_IN_PROGRESS` |
| 3 y 4 | correo y teléfono con código | los `contacts/otp*` de siempre, con el token del proceso |
| 5 | «Sus datos personales», (solo `E`) «¿Cuál es su nacionalidad?» y domicilio | catálogo `paises`; `POST /process/new-person/registration` con `direccionFiscal` anidada, `nacionalidad` y los datos personales |
| 6 | revisión, usuario y clave | `POST /process/new-person/completion` con `username`: `{token, rif, username}`; 409 si el usuario ya existe. Antes, mientras escribe, `POST /process/new-person/username-availability` |
| — | biometría, «Tu cuenta está lista», Inicio | con la sesión del cierre |

- **Datos personales** (2026-11-11): «Sus datos personales» va siempre después del teléfono (decisión de
  Ezequiel). Pide primer y segundo nombre, primer y segundo apellido, nacimiento (calendario, hasta hoy), sexo
  y estado civil (`MaritalStatus`, códigos 1 a 5 del contrato), y viajan en `registration` como `firstName`,
  `secondName`, `firstSurname`, `secondSurname`, `birthDate` (`yyyy-MM-dd`), `gender` (`M`/`F`) y
  `civilState` (entero). El servidor solo los usa para completar lo que SAIME no devolvió; si SAIME trae un
  dato, gana el suyo. La app no sabe de antemano cuáles faltan, por eso los pide todos. En dev, mientras esté
  `ACCEPT_UNVERIFIED_CERTIFICATION` (backend `6e215755`, temporal), se descarta todo lo de SAIME y valen
  estos. Si SAIME devolvió el nombre, se muestra como referencia. Cambiarlos deja el registro por reenviar.
  Antes del 2026-11-08 existía «Confirme sus datos» con los datos de SAIME bloqueados; se quitó cuando el
  servidor dejó de pedirlos y volvió con otra forma. No vuelven los bloqueos de nacidos antes de 1980 ni de
  la cédula `E`: el servidor decide.
- **Cédula `E`**: pide el país en una pantalla propia antes del domicilio (decisión de Ezequiel,
  2026-11-08; el diseño no trae el campo). `V` no lo ve: el servidor pone `VE`.
- **Con RIF y usuario** (409 `already_completed`, «Usted ya completó este proceso. Inicie sesión…»):
  «Usted ya tiene una cuenta» → **«Iniciar sesión»**, que sale del flujo al login (2026-11-11, la guía de
  backend dice «iniciar sesión»; antes iba a «Reactivar mi cuenta»).
- **Inscripción en curso** (409 `inscription_in_progress`, también una fila `READY_TO_REGISTER` con el token
  vigente): el texto del servidor bajo la cédula.
- **Con RIF y sin cuenta** (guía de backend del 2026-11-11, fila `READY_TO_REGISTER`). **La app ya no usa
  `signup`**: el backend dejó de aceptar personas nuevas ahí.
  - La apertura ya no responde 409: abre normal y el RIF aparece después.
  - `registration` responde 409 `rif_without_account` con `rif` y `nextAction: COMPLETE`: la app va directo a
    «Cree su clave» (sin la revisión), que muestra ese RIF y cierra con `completion`, que crea solo la cuenta
    y devuelve la sesión. Si pasa al reenviar el domicilio antes de cerrar, el cierre sigue igual.
  - `completion` responde ese mismo 409 ante un fallo pasajero: se muestra el texto del servidor («Defina su
    clave…») y se reintenta con la clave.
  - Hasta el 2026-11-10 la app usaba `signup` o mandaba a «Ya tenía usuario» (`ad0cdc5`, `202d9d5`).
- **Correo de otra cuenta** al cerrar (400 `email_already_associated`): la fila vuelve con el correo sin
  confirmar; la app pide cambiarlo desde «Revisa tus datos» y crear la clave de nuevo
  (`ApiNewPersonRepository.emailInUseMessage`). El usuario del RIF en uso y los 403 salen con su texto.
- **Un contacto corregido después del domicilio** deja el registro por reenviar (`addressConfirmed` baja);
  el cierre lo reenvía solo antes de cerrar, y también si el servidor responde que la dirección quedó
  vencida.
- **Cierre incierto** (timeout, 503 «No pudimos confirmar…» o «se está procesando»): se muestra el texto y
  el siguiente intento lee el estado (`GET /process/new-person`) antes de volver a cerrar.
- **El RIF se ve después de crearlo**: el servidor ya no lo informa antes.
- **Rechazo del rostro** (no satisfactorio, vencido, otra cédula o datos ilegibles): es definitivo para el
  proceso; el reintento vuelve a la cédula, con captcha nuevo.

### "Soy nuevo" en SeniatApp 2 (contrato propuesto, reemplazado el 2026-11-08)

Desde el 2026-11-06 el camino sigue `pn-nueva.tsx` de SeniatApp 2 y **el contrato que backend está
armando** (flujo 5 de [backend-pendientes.md](../backend-pendientes.md); contrato completo en
[redesign-v3-backend-gaps.md](../redesign-v3-backend-gaps.md)). Ezequiel pidió las pantallas iguales al
diseño y la integración con ese contrato aunque hoy falle: en dev, una cédula sin cuenta se corta en el
paso 1 hasta que backend lo publique. Con `USE_FAKE_AUTH` se recorre entero.

| Paso | Pantalla | Qué llama |
|---|---|---|
| — | «Antes de empezar» (`NewAccountIntroScreen`) | nada |
| 1 | cédula con OCR o escrita, y captcha (`CedulaScanScreen`) | `POST onboarding/identification` con `captchaToken`: abre la inscripción o dice que ya tiene cuenta |
| 2 | prueba de vida y, si faltan datos, «Confirme sus datos» | SAIME y `POST onboarding/identity`, que devuelve la identidad y el RIF que tendrá |
| 3 | correo y código | los OTP de siempre, con el token del paso 1 |
| 4 | teléfono y código | los OTP y, al aceptar el código, `POST inscripciones` (abre el expediente) |
| 5 | domicilio | `POST …/direcciones` la primera vez; `PUT …/direcciones/{id}` al corregir |
| 6 | revisión y clave | `POST …/cierre-natural` con la clave: RIF, usuario y sesión |
| — | biometría, «Tu cuenta está lista», Inicio | con la sesión del cierre |

- **Una cédula con cuenta va a la reactivación.** `identification` responde `REGISTERED` (o, con el
  contrato de hoy, `registered` o el bloque `taxpayer`) y la app muestra «Usted ya tiene una cuenta» con
  «Reactivar mi cuenta», que abre el recorrido de «Ya tenía usuario». Ya no se ofrece el login
  viejo.
- **La prueba de vida va siempre**, aunque el servidor diga que la inscripción ya pasó por el SAIME: es la
  que ata el rostro a esta inscripción (`confirmNewAccountIdentity`). Si `identity` falla, se ve «El SAIME
  no responde» con su reintento. Para probar sin SAIME, en dev está «Saltar verificación» (ver «Saltar
  verificación (solo flavor dev)»).
- **«Confirme sus datos» no está en el diseño** y se conserva solo cuando el servidor no trae nombres,
  fecha y sexo: sin ellos el expediente no abre (Ezequiel, 2026-11-06). Nacer antes de 1980 lleva a
  «Registro no disponible»; la cédula `E` se frena en el paso 1.
- **El expediente se abre al aceptar el código del teléfono** (`openNewAccountFile`), dentro del mismo
  `save` del OTP: el correo en uso o un bloqueo se ven en ese paso, sin pantallas de espera. Ya no existe
  `RegistrationClosingScreen`.
- **La revisión corrige todo**: correo, teléfono y domicilio, con `returnTo=review`. El domicilio corregido
  se reemplaza con `PUT` (`OnboardingData.fileAddressId`); el contacto corregido lo reemplaza el servidor al
  validar el código (pedido a backend en el paso 4 del contrato).
- **La clave cierra el expediente** (`closeRegistration(password:)`) y el servidor declara el ISLR y revisa
  la completitud en la misma llamada. Ya no se usa `signup` en este camino. Con la sesión del cierre,
  `AuthNotifier.adoptSession` entra como un login. Sin sesión, la cuenta igual quedó creada: el banner lo
  dice y el botón lleva al login del flujo con el RIF escrito.
- **El RIF se ve antes de crearlo**: «Cree su clave» muestra el que devolvió `identity`
  (`OnboardingData.pendingRif`).

### "Soy nuevo" en el rediseño v3

> **Reemplazado el 2026-11-06** por la sección anterior. Queda como registro.

Fase 2 del rediseño (`docs/superpowers/plans/2026-11-03-redesign-v3-new-natural-person.md`,
2026-11-03). El camino quedó igual al grupo `pn-nueva` del prototipo, en un proceso «Registro de
persona natural» de 7 pasos:

| Paso | Pantallas |
|---|---|
| 1 | cédula (con captcha), prueba de vida, «Verificar identidad» |
| 2 | correo y su código |
| 3 | teléfono y su código, [«Confirme sus datos»] |
| 4 | foto de la cédula |
| 5 | foto del rostro |
| 6 | domicilio |
| 7 | revisión → espera del expediente → clave → inicio de sesión |
| Completado | cuenta creada |

Después siguen la biometría y, por el guard, el alta de notificaciones.

- **Nada se escribe antes de «Todo está correcto».** La revisión (`InformationReviewScreen` con
  `process`) deja corregir correo, teléfono, fotos y domicilio, y cada fila vuelve a ella
  (`returnTo=review`). «Todo está correcto» abre la espera (`RegistrationClosingScreen`), que llama a
  `Onboarding.createNewAccountFile`: apertura, domicilio, ISLR, completitud y cierre, cortando en el
  primer paso que falla. Cada paso recuerda lo hecho (`preregistrationId`, `addressConfirmed`,
  `obligationDeclared`, `assignedRif`), así que reintentar no abre otro expediente ni manda otro
  domicilio.
- **Lo que ya está en el expediente no se corrige, y la regla vive en el notifier.** Con el
  expediente abierto (`OnboardingData.newFileStarted`) el correo queda fijo; con el domicilio enviado
  (`addressInFile`) también el teléfono, que viaja con él, y el domicilio. Antes de enviarlo sí se
  corrigen: un domicilio que el backend rechaza tiene que tener salida. `setEmail`, `setPhone` y
  `setAddress` no hacen nada en esos casos, porque el atrás del sistema también llega a esas
  pantallas, y además la revisión deja de retroceder con el expediente abierto.
- **Al terminar de corregir se vuelve a la revisión que ya estaba** (`_goToReview` saca lo apilado
  encima). Un `go` la dejaría sola, y el atrás de Android cerraría la app con lo reunido, que vive
  en memoria.
- **Las pantallas ya completadas siguen respondiendo al volver con el atrás**, porque la página
  conserva su estado: el domicilio vuelve a ser editable, y las fotos y los códigos ofrecen
  «Continuar».
- **La espera muestra los desenlaces** que antes mostraba la apertura: correo en uso («Cambiar
  correo» lleva al correo y vuelve a la revisión), ya inscrito («Ingresar»), los bloqueos (cédula `E`,
  nacido antes de 1980, sin datos del SAIME) y los del cierre. Arranca después del primer cuadro: el
  alta cambia el estado de Riverpod, que no admite cambios durante el build. Se borró
  `FileOpeningScreen` y su ruta.
- **El solicitante viaja con el correo de ahora** (`applicant.copyWith(email:)`): el correo pudo
  corregirse desde la revisión.
- **Un bloqueo de la cédula se muestra tras el teléfono**, en la espera, que no escribe nada: no
  tiene sentido seguir con fotos y domicilio para bloquear al final.
- **«Confirme sus datos» no abre nada**: entrega el solicitante (`setApplicant`) y sigue a las
  fotos.
- **La prueba de vida confirma en el lugar**: sello e «Identidad validada» sobre el visor y, a los
  2 s, «Verificar identidad» (en los dos caminos). La pantalla de resultado queda solo para fallas.
  La cámara la sigue dibujando el SDK de BCS. Sin casilla de consentimiento, como el prototipo:
  se quitó el 2026-11-19 a pedido del cliente y «Validar mi rostro» está habilitado de entrada.
- **Las fotos usan la cámara y la galería reales** y una revisión simulada (`CaptureReview`): no
  llegan al expediente. Al volver a una foto ya validada se ofrece «Continuar» o «Tomar otra foto».
- **El domicilio confirma en el lugar** (`AddressConfirmedCard`) y sigue solo a la revisión. Lleva
  los 14 campos del padrón, con la geografía de a dos por fila desde 360 de ancho. Ya no pasa por la
  firma ni por la constancia (esas siguen en «ya tengo usuario»).
- **Usuario y clave (diseño del 12/11, 2026-11-12).** «Crea tu usuario y tu clave»: la persona elige
  su usuario, de 6 a 20 letras y números en minúsculas, sin espacios y sin su cédula ni su RIF; las
  reglas se ponen en verde mientras escribe. **Desde el 2026-11-24 se revisa si está
  libre mientras escribe** (diseño del 21/11; cambia la decisión del 2026-11-12): con las reglas
  cumplidas y 0,6 s sin escribir, `POST /process/new-person/username-availability` con
  `{sessionToken, username}` responde 200 `{available, reason, suggestions}` (backend `1a8ed662`).
  «Revisando si está disponible» y después «Disponible», o el error bajo el campo según `reason`
  (`TAKEN`, `CONTAINS_DOCUMENT`, `INVALID_FORMAT`) con «Prueba con:» y hasta 3 propuestas; una
  propuesta tocada también se revisa. Mientras revisa, o si no sirve, no deja crear. Es solo un aviso:
  **si no se pudo revisar** (sin red, 10 s sin respuesta, 429 del tope de 30 por cédula en la hora, 503)
  no dice nada y deja crear, y decide el cierre. Cada nombre se pregunta una vez por pantalla, por ese
  tope. `completion` exige el usuario, lo guarda en minúsculas y lo devuelve; repite las reglas. El 409
  `ONBOARDING_NEW_PERSON_USERNAME_TAKEN` (o el texto «El nombre de usuario indicado ya está en uso…» de
  un servidor anterior) y el 400 `ONBOARDING_NEW_PERSON_USERNAME_INVALID` marcan el campo y no dejan
  enviar hasta cambiarlo. Si `completion` no devolviera `username`, se guarda el elegido en
  minúsculas, que es como queda en el servidor; ya no el RIF, que `signin` no acepta (2026-11-13). En dev con login falso están tomados `msalas`, `mariana`, `msalas1985`, `marianas`,
  `admin`, `seniat` y `usuario`.
- **La clave** es la del diseño (`PasoClave`): clave, repetirla y los requisitos. Desde el 2026-11-06 `signup` recibe solo el RIF y la clave, sin captcha, y aplica las
  reglas unificadas (`StrongPasswordRule`). Al crear, el título se va y la misma pantalla confirma
  con `PasswordReadyView` (diseño del 12/11, `ClaveLista`): sello, «Una sola clave para la app y la
  web», las pastillas SeniatApp y Portal web y «Tu usuario es …» con el que confirmó el servidor. No
  avanza sola: «Continuar» sigue a la biometría. Los 403 (no es persona natural, onboarding
  incompleto) se muestran con su texto.
- **Cuenta creada** («Tu cuenta está lista») saluda solo con el primer nombre, muestra el usuario
  elegido (`CredentialCard`, «Usuario para ingresar») y los cinco logros. No vuelve atrás.

Lo que difiere del diseño está en [el listado para backend](../redesign-v3-backend-gaps.md).

### "Ya tengo usuario" en el rediseño v3

> **Desde el 2026-11-06 «Ya tenía usuario» ya no abre este camino.** En SeniatApp 2 abre la
> reactivación, que es el recorrido de «Recuperar mis datos» (ver `docs/features/recovery.md`). Las
> pantallas de abajo siguen vivas para lo que el diseño todavía manda por `ob-ex-*`: quien inicia sesión
> con la cuenta sin verificar (claim `onboarding`), quien entra por una empresa y la cédula ya inscrita
> en «Soy nuevo», que todavía lleva a su login.

Fase 3 del rediseño (spec `2026-11-03-redesign-v3-design.md`, plan
`2026-11-03-redesign-v3-existing-person.md`). El camino es el proceso `ACTUALIZA` del prototipo:
«Actualización de datos», de 7 pasos. Quien llega desde el panel de una empresa recorre las mismas
pantallas.

| Paso | Pantallas |
|---|---|
| sin numerar | login y consulta de la cuenta |
| 1, sin el texto del paso | intro y resultado del SAIME |
| 1 | identidad, prueba de vida |
| 2 | correo y su código |
| 3 | teléfono y su código |
| 4 y 5 | foto de la cédula y foto del rostro |
| 6 | domicilio |
| 7 | revisión y clave |
| sin encabezado | biometría |
| Completado | confirmación |

Decisiones:

- **A diferencia de «soy nuevo», cada escritura va en su paso, sobre la ficha real**: no hay espera
  final ni bloqueo por expediente.
- **La validación es solo con el SAIME** (Ezequiel, 2026-11-03). Los botones de «Validación
  asistida» del prototipo no van, ni el texto que los anuncia. El resultado del SAIME deja reintentar
  y, si no hubo coincidencia, volver a la explicación.
- **Los campos arrancan con los datos reales del padrón**: correo, teléfono y domicilio. El
  placeholder aparece si el padrón no trae el dato. Nunca hay datos de ejemplo. `loadAccountIdentity`
  pide el domicilio antes de terminar porque el formulario lee sus valores una sola vez; si falla,
  el formulario queda vacío y el recorrido sigue.
- **El domicilio se confirma en el lugar**, sin firma ni constancia. `AddressFormScreen.onConfirm`
  espera el `PUT`: si falla, el error queda en la pantalla, sin sello y sin avanzar. Confirmar otra vez
  el mismo domicilio no manda otro `PUT`, porque cada uno audita y renueva el certificado.
- **«Actualizar mi clave» es real**: abre el flujo por código de «Olvidé mi contraseña» con la cuenta
  de la sesión, sin campo «Clave actual», porque nadie la valida. Se marca recién al volver con
  `RecoveryRoutes.passwordChanged`: abandonarlo no afirma nada. Con `duringOnboarding` la salida dice
  «Volver a la actualización». Es lo único que reemplaza a la spec original, que la daba por simulada.
- **«Todo está correcto» sigue a la clave sin `returnTo`**: «Conservar» va a la biometría, como en el
  diseño. La fila «Seguridad» sí lleva `returnTo` y vuelve a la revisión.
- **La consulta no queda en el historial**: la intro la reemplaza con `pushReplacement`, porque esa
  animación avanzaría sola otra vez.
- **El login usa el campo del diseño** con el puente del usuario del portal. La regla la inyecta el
  router (`LoginScreen.loginUserFrom`), porque `onboarding` no puede importar `auth`. La cuenta
  bloqueada es simulada, como en el login general.
- **La identidad lleva el captcha** que abrir el proceso necesita. Desde el 2026-11-09 siempre sigue
  la prueba de vida, y la clave es «Cree su clave»: ver «"Ya tengo usuario" con
  `/api/onboarding/process`», que reemplaza lo que esta sección dice de «Conservar» y de «Actualizar
  mi clave».

Lo propio de empresa llegó en la fase 4 (ver «Persona jurídica en el rediseño v3»). «Preparando su
inicio» llega en la fase 5.

### "Soy nuevo": el expediente se abre con los datos de SAIME

> **Reordenado el 2026-11-03** por el rediseño v3: la apertura pasó a la espera posterior a la
> revisión y «Abriendo tu expediente» se borró (ver arriba). Lo que sigue vale para cómo se decide
> si hay datos, no para cuándo se abre.

Decisión del 2026-10-15, **reordenada por el Plan 2 (2026-10-16)**: el expediente se abre después de
confirmar correo y teléfono (al aceptar el OTP del teléfono), con la sesión de inscripción, y todo lo que viene
después cuelga de su `id`.

```
SAIME trae datos completos ─► fotos ─► domicilio ─► revisión ─► (abre)
SAIME no los trae ──────────► "Confirme sus datos" ─► fotos ─► domicilio ─► revisión ─► (abre)
```

- **Qué es "datos completos"** lo decide `NewFileReadiness.evaluate`, en `domain`: nombres,
  apellidos, fecha de nacimiento válida y sexo. El estado civil que falta o no se reconoce viaja
  como `0` ("Sin información disponible"), que el padrón acepta. La cédula `E-` y los nacidos antes
  del 01/01/1980 se bloquean ahí, antes de llamar al backend.
- **Los datos llegan en el `GET` de la transacción** desde el 2026-10-15 (`49d86bf` de
  `core-backend`, ver [backend-api.md](../backend-api.md)). En dev son siempre los mismos, de
  ejemplo, para cualquier cédula: Pedro José Castillo Rojas, casado, con la fecha imposible
  `1980-02-30`, que se descarta. Por eso en dev se ve siempre "Confirma tus datos", con los nombres
  bloqueados y la fecha por elegir.
- **Quien ya pasó por SAIME antes de este recorrido también trae sus datos** (2026-10-21). Si
  `01-identificacion` dice `verified`, la sesión se abre sin prueba de vida, que era la que traía los
  datos. En ese caso, en el mismo paso 1, `identifyAndOpenSession` crea una transacción
  (`POST /api/saime/verifications`) y la consulta (`GET …/{code}`). El `GET` trae `biographicData`
  aunque la transacción siga en `Created` (verificado contra dev el 2026-10-21), así que para esta
  persona no se exige aprobación: la verificación que cuenta es la anterior, y la confirmó el backend
  (`OnboardingData.saimeFromEarlierVerification`). Decidido con Ezequiel:
  - se consulta **en el paso 1**, no al llegar a "Confirma tus datos";
  - con todo completo se salta el formulario, igual que tras la prueba de vida;
  - la transacción **queda abierta**: no se cancela, y el "Reintentar" de la apertura la vuelve a
    consultar (si el `POST` había fallado, la crea);
  - un fallo no corta el paso 1: el flujo sigue sin datos, como antes.

  No se repite si ya hay datos, ni crea otra transacción si ya hay una: volver al paso 1 no deja
  transacciones de más en SAIME. Tampoco toca la transacción de una prueba de vida hecha en esta
  visita. "Ya tengo usuario" no la pide: su expediente ya existe. **Pendiente de confirmar con
  backend:** si en producción (nivel `Details`) SAIME manda `biographicData` en una transacción que
  no pasó por la cámara. En dev el dato sale del ejemplo del puente, no de SAIME.
- **"Confirma tus datos" va en cualquier flavor** desde el Plan 2 (antes era solo de dev). Lo que
  SAIME sí informó se muestra bloqueado con "Validado por SAIME". **La fecha de nacimiento se elige
  en un calendario, no se escribe** (2026-10-19): escrita, la gente ponía `230790` y el botón
  quedaba gris sin explicar por qué. El calendario abre en la grilla de años —así no se recorren
  décadas mes a mes—, termina hoy (no hay fecha futura posible) y empieza en 1900, antes del mínimo
  de 1980, para que quien nació antes vea el aviso en vez de un calendario cortado. Va en modo
  `calendarOnly`: el modo de escribir del selector traería de vuelta el problema. El calendario
  sale en español porque `SeniatApp` fija el idioma en `es_VE` con `flutter_localizations`,
  aunque el teléfono esté en otro idioma. La apertura se sigue bloqueando sola si alguien llega directo sin datos.
- **"Reintentar" con datos incompletos vuelve a consultar la transacción de SAIME**
  (`GET /api/saime/verifications/{code}`): la verificación ya está aprobada y no se repite la prueba
  de vida. Por eso el estado guarda el `code`.
- **La búsqueda va antes de abrir** porque la apertura no detecta duplicados (la documentación
  promete un 409 que el código no implementa). `yaInscrito` gana sobre `yaPreinscrito`, al revés que
  en el usuario existente: allá el expediente es donde escribir; acá, quien ya tiene RIF no debe
  abrir otra inscripción, que el cierre rechazaría por duplicada. `yaPreinscrito` retoma ese id.
- **El correo ocupado se reconoce por el texto del 400** (el backend no da código) y ofrece
  "Cambiar correo", que vuelve a la revisión con `returnTo=review` sin repetir SAIME. Con
  el expediente ya abierto no se reabre: `openPreregistration` devuelve el mismo id como retomado.
- **`go` y no `push`** al salir de la apertura al domicilio: la flecha no vuelve a una pantalla que
  invitaría a abrir otro expediente.
- **Volver de "Cambiar correo" lleva un `retry` nuevo** (`OnboardingRoutes.retryPath`). La apertura
  sigue en la pila debajo del correo, y go_router identifica cada página por su patrón: un `go` a la
  misma ruta reutiliza esa página con su estado, que se quedaría en "Correo en uso" sin volver a
  abrir. Con otro `retry` la pantalla recibe otra clave (`attemptKey`) y empieza de cero. Lo
  encontró la revisión final del 2026-10-16; los tests lo cubren con la pila real.
- **Los logins a los que lleva "ya inscrito" tienen salida**: se llega con `go` (antes
  `pushReplacement`; con la apertura apilada sobre el OTP del teléfono, la flecha volvía a "soy
  nuevo"), no hay nada detrás, y la flecha vuelve a la elección de camino.
- La profesión no viaja (SAIME no la trae). La `clasificacion` es fija, en
  `data/preregistration_mapper.dart`, a confirmar con backend.

### Correo y teléfono confirmados sin pantalla aparte

Decisión del 2026-10-19: se quitaron "Correo verificado" y "Teléfono verificado" (rutas
`…/email/verified` y `…/phone/verified`). Al aceptar el código, `OtpVerificationScreen` muestra en
el mismo lugar un `InfoBanner.success` (`ContactChannel.verifiedBanner`), bloquea el campo y deja
solo "Continuar"; a los 2,5 s (`defaultVerifiedDelay`) sigue sola con `onVerified`. "Continuar" no
obliga a esperar y cancela el temporizador, así que nunca se navega dos veces.

El destino de cada camino (prueba de vida, teléfono, `returnTo`, apertura del expediente)
es el que tenían los botones de esas pantallas, ahora en `_afterEmailVerified` y
`_afterPhoneVerified` del router. `_checkCode` ya no navega: devuelve `OtpAccepted` y la pantalla
decide cuándo seguir. Sin `onVerified` (el OTP de Perfil → Actualizar RIF) la pantalla se comporta
como antes: navega quien la usa. Si la persona vuelve atrás, el OTP sigue en verde con "Continuar"
en vez de pedir un código que ya se consumió.

### "Soy nuevo" hasta el RIF

> **Reordenado el 2026-11-03** por el rediseño v3 (ver «"Soy nuevo" en el rediseño v3»): el orden
> de abajo es el anterior. Siguen valiendo las reglas del cierre, del RIF y del login posterior.

Plan 2 (`docs/superpowers/plans/2026-10-16-natural-person-onboarding-otp-plan-2.md`). Orden:

cédula + captcha → identificación (`01`) → [prueba de vida → Verificar identidad] → correo + OTP →
teléfono + OTP → [Confirma tus datos] → apertura del expediente → domicilio → **cierre** (carga) →
credenciales (`signup`) → inicia sesión → biometría → Inicio.

- **La cédula primero se identifica y después abre la sesión** (`IdNumberScreen` con
  `CaptchaField`, `Onboarding.identifyAndOpenSession`). Quien ya está inscrito en el RIF se queda en
  el paso 1; si no, el mismo captcha abre la sesión: 200 sigue a los contactos, 404 a la prueba de
  vida. Detalle en «La cédula se identifica antes de abrir la sesión». **`E-` se bloquea ahí**,
  antes de llamar a nada: bloquearla al abrir el expediente le gastaría un SMS a quien igual no
  puede inscribirse. La validación con cédulas de demo desapareció.
- **Retomar**: se salta el correo o el teléfono solo si su código se aceptó **en esta ejecución**
  (`codeAccepted`). La búsqueda y el solicitante necesitan el correo en claro y el servidor lo
  devuelve enmascarado, así que tras reabrir la app se repiten.
- **"Confirma tus datos" en cualquier flavor** cuando SAIME no trae los datos (hoy, siempre): se
  quitó `manualApplicantEntryEnabledProvider`. La apertura sigue bloqueándose sola si alguien llega
  directo sin datos.
- **Copia de cédula y foto facial no estaban en este camino**: eran demo y no llegan al expediente.
  Volvieron con el rediseño v3 (pasos 4 y 5), con la revisión simulada.
- **El domicilio va al expediente** (`submitAddress` → `RegistrationRepository.addFiscalAddress`) con
  los códigos del catálogo, en mayúsculas, más el teléfono y el correo confirmados.
- **Cierre** (`Onboarding.closeRegistration` + `RegistrationClosingScreen`): declara ISLR una sola
  vez (`obligationDeclared`), consulta `completitud` y solo si está vacía llama a `cierre-natural`.
  Desde el 2026-10-19 **la pantalla es solo una carga**: "Continuar" en "¡Domicilio actualizado!" la
  abre con `push`, cierra una vez sin botones ni "atrás", y con el RIF hace `go` a credenciales sin
  detener a la persona. **El RIF no se muestra en el onboarding** (se quitó la pantalla "Tu RIF" y
  su "Copiar"): se ve después de iniciar sesión. Cualquier otro desenlace hace `pop` con el
  `ClosingOutcome` y el error (`closingFailureMessage`) se pinta en la constancia del domicilio, que
  pasa a ofrecer "Reintentar" y "Salir": reglas pendientes (listadas); 403 → "oficina del SENIAT"
  (no cierra sesión: la ruta es anónima); timeout → "pudo haberse completado, revisa tu correo";
  otro rechazo → el mensaje.
- **El 200 del cierre no basta** (2026-10-19): `cierre-natural` responde 200 con el proceso sea
  cual sea el desenlace, y el `rif` viaja desde que la saga lo asigna, aunque después falle y
  deshaga el alta. Solo cuenta como RIF asignado `status: COMPLETED` con un RIF `V`/`E` + 9
  dígitos; lo demás es "no se completó" + Reintentar (el backend solo bloquea un segundo cierre
  si el anterior quedó `COMPLETED`). Antes la app aceptaba cualquier `rif` y `signup` respondía
  «El número de documento que introdujo es inválido o no está registrado».
- **El RIF queda en `OnboardingData.assignedRif`**: volver al cierre no vuelve a llamar al servidor
  (`closeRegistration` responde con ese RIF) y sigue directo a credenciales.
- **Credenciales** (`CreateCredentialsScreen`): la clave sigue las reglas del padrón
  (`PortalPasswordRule`: 8 a 10 caracteres, minúsculas y dígitos, empieza por letra, al menos un
  dígito), no `PasswordRule`. El correo principal es el confirmado y no se edita; el alternativo se
  precarga con él. `signup` vive en `auth` y lo compone el router.
- **Protecciones de la revisión final del Plan 2:**
  - el domicilio ya confirmado no se reenvía al expediente (`direcciones` agrega) y "Domicilio
    actualizado" se abre con `go`, sin flecha para reeditarlo;
  - un corte del borde (502/504) cuenta como "pudo haberse completado", igual que un timeout propio,
    y reintentar después va directo al cierre (`closingTimedOut`), sin `completitud`;
  - cierre, RIF y credenciales ignoran el "atrás" del sistema (`PopScope`); los rechazos del cierre
    ofrecen "Salir" y las credenciales, "Ya tengo usuario: iniciar sesión";
  - otra cédula reinicia el flujo (`setValidatedIdNumber`), para no heredar contactos ni expediente;
  - el RIF se guarda sin guiones (`rawRif`), que es como se compara con `/me`;
  - la huella recuerda `OnboardingData.accountUsername` (el usuario recién creado).
- **Después de `signup`** se guarda la marca local de onboarding completo para el RIF nuevo y se va a
  **Inicia sesión** con el usuario precargado y un segundo captcha (`signin` consume el suyo). Luego
  biometría e Inicio, con sesión real. **Ya no se siembra `personal-demo-access`**: sin sesión ni
  empresa, el fin vuelve al login.
- **Ese login solo sigue a la biometría con la cuenta recién creada** (2026-11-23). Lo ofrecen
  únicamente las credenciales cuando el cierre creó la cuenta sin devolver la sesión
  (`AlreadyRegisteredFeedback`). Si quien entra no es `createdUsername` o su token no trae el
  onboarding hecho, sigue como el login general: Inicio, panel de empresa o la reactivación del
  onboarding pendiente. Es un endurecimiento: se revisó por el «no conforme» de QA del 23/11
  (v0.15.0+25), pero ese caso no pasó por aquí. QA confirmó que tras «Ese correo ya pertenece a otra
  cuenta» volvió a tocar «Crear mi cuenta» y el cierre respondió bien; ver
  [backend-pendientes.md](../backend-pendientes.md), §5.8.
- **Ese login no vuelve al flujo** (2026-10-21). La cuenta ya existe: la flecha **y el "atrás" del
  sistema** (`PopScope` en el router) olvidan lo reunido y van al Inicio, sin mirar la pila
  (`_leaveAfterAccountCreated`). El guard decide: sin sesión, el login; con la sesión de ese login
  (se volvió desde la biometría), el Inicio. No va directo al login porque el guard lo
  exime mientras lo visible es el flujo, y la sesión quedaría abierta en una pantalla de entrada.
  Antes la flecha ya salía, pero solo porque las credenciales se abren con `go` y no queda nada
  detrás; el "atrás" de Android no lo atendía nadie y cerraba la app. Volver a "soy nuevo" desde
  el login con la misma cédula lo frena `01-identificacion` («ya inscrito»).

### OTP reales en "ya tengo usuario"

> **Reemplazado el 2026-11-09** por «"Ya tengo usuario" con `/api/onboarding/process`»: ya no hay
> `identification` ni `session` en este camino, ni «Verificar identidad», ni captcha reservado.

Decisión del 2026-10-16 (spec `docs/superpowers/specs/2026-10-16-natural-person-onboarding-otp-design.md`).

**Orden nuevo del camino "ya tengo usuario":** identidad **con el captcha** → [prueba de vida solo
si la cédula no pasó por SAIME → retoma sola] → correo + OTP → teléfono + OTP → el resto igual.
Hasta el 2026-10-20 el captcha iba en una pantalla propia, "Verificar identidad", que aparecía dos
veces; ver «Sin pantallas de solo captcha en "ya tengo usuario"».

`OnboardingStep.liveness` pasó a ser el paso 2 y el correo el 3. La sesión de inscripción solo
existe sobre una cédula ya verificada por SAIME, y sin sesión no hay códigos: por eso la prueba de
vida volvió a ir antes del correo.

- **Verificar identidad** (`IdentityCheckScreen`, ruta `identity-check`) quedó como respaldo: el
  captcha es de un solo uso y la apertura lo consume. Un 404 **después** de la prueba de vida
  muestra un aviso en vez de volver a la cámara; 429/500 → mensaje, sin cámara. "Después de
  la prueba de vida" lo dice la URL (`?afterLiveness=1`), no el estado del flujo: `Onboarding` vive más
  que la sesión y un code de SAIME de otra persona no puede dejar a esta sin cámara. Como se llega con
  `go`, la flecha vuelve a la identidad en vez de cerrar la sesión.
- **Siempre se repiten correo y teléfono**, aunque la sesión diga que ya estaban: `confirmed` del
  servidor significa "se le mandó un código", no "está confirmado", y sin pasar por el paso no hay
  `PUT`/`PATCH` a la ficha.
- **Tres intentos por código** desde el 2026-11-24 ([contact-otp-attempts.md](contact-otp-attempts.md)): la pantalla dice cuántos quedan, exige los 6 dígitos antes de enviar, espera 60 s entre reenvíos y
  cuenta los 5 minutos de vigencia. Las cuentas regresivas van por ticks y no con el reloj del
  sistema, para que se puedan probar con tiempo falso. **La vigencia es solo un aviso, no bloquea el
  botón**: el reloj del teléfono puede estar adelantado, y con el código ya aceptado lo que se
  reintenta es el guardado. Decide el servidor.
- **Un código gastado deshabilita el campo** hasta reenviar (2026-11-24; desde el 2026-10-16 quedaba
  habilitado). La pantalla dice que hay que pedir otro y **"Reenviar código" pasa a ser el botón
  principal**; "Verificar código" queda en la fila. Lo gastan el tercer error y los 400 que no son de
  código errado: sin red o con un 5xx el desafío se conserva y se puede reenviar el mismo.
- **`VerifiedContact.codeAccepted`**: si el código se aceptó pero guardar en la ficha falló,
  "Verificar código" solo reintenta el guardado; volver a validar daría «La verificación ya no está
  activa».
- **Sesión vencida**: el repositorio marca ese 400 con `fieldErrors['sessionToken']`
  (`isExpiredSession`), igual que el login marca el captcha; el router vuelve al paso 1 (la
  identidad con su captcha). En "soy nuevo" vuelve a Verificar identidad, para no hacer escribir la
  cédula otra vez.
- **`_verifiesWithBackend`** decidía por camino: real para "ya tengo usuario" fuera del flujo de
  empresa. Se borró el 2026-10-22, cuando el camino B dejó de recorrer el flujo sin sesión: desde
  entonces todo el wizard verifica con el backend. Actualizar RIF tampoco lleva código desde el
  2026-11-04: `demoOtpCheck` se borró de la app y queda en `test/support/`, para montar la pantalla.
- El captcha vive en `core/captcha` desde esta fase: lo comparten el login y el onboarding.

### Sin pantallas de solo captcha en "ya tengo usuario"

> **Reemplazado el 2026-11-09** por «"Ya tengo usuario" con `/api/onboarding/process`»: ya no hay
> `identification` ni `session` en este camino, ni «Verificar identidad», ni captcha reservado.

Decisión del 2026-10-20. "Verificar identidad" —una pantalla con el captcha y nada más— aparecía
dos veces en "ya tengo usuario": después de la identidad y otra vez al volver de la prueba de vida.
Es el mismo recorrido que hace quien opera una empresa con su onboarding pendiente —desde el
2026-10-22, por cualquiera de los dos caminos—, así que el cambio llega a todos. Se resolvió igual que en "soy nuevo":

| Antes | Ahora |
|---|---|
| Tu cédula asociada → **Verifica que eres tú** (captcha) | Tu cédula asociada **con el captcha** |
| prueba de vida → **Verifica que eres tú** (otro captcha) | prueba de vida → "Estamos retomando tu trámite…" |

- **El captcha no puede desaparecer**: `02-abrir-sesion` lo consume siempre, aun cuando responde
  404 (`OnboardingSessionServiceImpl.open` lo gasta antes de buscar la verificación). Por eso va en
  la pantalla de la identidad (`IdentityCardScreen.onSubmit`), que ya tiene contenido.
- **Se identifica antes de abrir**, con `Onboarding.identifyAndOpenSession(expectsRegistered:
  true)`. `01` no gasta el captcha: si la cédula pasó por SAIME, abre con él y sigue al correo; si
  no, lo reserva, va a la prueba de vida y al volver abre solo. Con `expectsRegistered` estar en el
  padrón no corta el paso, como sí pasa en "soy nuevo".
- **Respaldo**: si el captcha reservado venció durante la prueba de vida, o no hay, "Verificar
  identidad" lo pide. Es el único caso en que se ve.
- **Sesión vencida** al pedir un código: vuelve al paso 1 y no a "Verificar identidad". Como se
  llega con `go`, la flecha de la identidad lleva a la intro.

### El correo va antes de la prueba de vida

> **Reemplazado el 2026-10-16** para "ya tengo usuario" (ver arriba). "Soy nuevo" conserva este
> orden hasta el Plan 2. El camino B de empresa lo conservó hasta el 2026-10-22, cuando pasó a
> hacer el recorrido de "ya tengo usuario".

Decisión del 2026-10-15, para todos los caminos: después de identificarse va **el correo con su
OTP, después la prueba de vida SAIME y después el teléfono con su OTP**; el resto sigue igual.

| Paso | Antes | Ahora |
|---|---|---|
| 1 | Identidad | Identidad (o cédula en "soy nuevo") |
| 2 | Prueba de vida SAIME | **Correo** |
| 3 | Correo | **Prueba de vida SAIME** |
| 4 | Teléfono | Teléfono |

El cambio en sí fue mover una variante de `OnboardingStep` y recablear cuatro navegaciones; el
contador de los encabezados se corrigió solo. Lo que sí hubo que ajustar a mano:

- **Copy que prometía SAIME como lo siguiente.** El botón de `IdentityCardScreen` decía "Validar mi
  identidad con SAIME" y ahora dice "Confirmar y continuar"; su banner anunciaba primero el correo.
  El del panel de empresa pasó de "Confirmar e iniciar prueba de vida SAIME" a "Confirmar y
  continuar con mi correo". El banner quedó con ese texto cuando la prueba de vida volvió a ir
  antes del correo, y se corrigió el 2026-10-21: ahora anuncia la biometría y después correo y
  teléfono. Desde el 2026-10-22 el botón del panel dice "Continuar con mi usuario personal" en los
  dos caminos.
- **`lastCompletedStep`.** El estado no guarda el desenlace de SAIME y la prueba de vida se daba por
  hecha junto con la identidad, que la precedía. Ahora la precede el correo, así que se da por hecha
  con identidad **y** correo verificado. Es la misma aproximación de antes; nadie en `lib/` lee hoy
  ese provider.
- **El checklist no cambió.** Sus filas agrupan por tema y no son un índice del wizard.

### Ambas ramas de contraseña pasan por biometría

El comp mostraba "Actualizar contraseña" saltando directo al éxito, sin ofrecer biometría. Se
unificó porque el resumen final afirma "Seguridad configurada" en las **dos** ramas: era una pantalla
que no se repitió en la maqueta, no una decisión de producto.

### La abstracción de cámara cubre las capturas del expediente

`CameraFacade` existe para que las capturas de cédula y fotografía facial no hablen con el plugin
directamente. La prueba de vida ya no pasa por esa cámara: la presenta el SDK BCS nativo.

`CameraCaptureView` conserva la relación de aspecto que informa el sensor y usa `BoxFit.cover` para
recortar el excedente dentro del marco. El encuadre circular del rostro y el rectangular de la
cédula nunca fuerzan la textura a sus propias proporciones, porque eso estiraría la imagen.

### Las ayudas de demo se atan a `AppConfig.useFakeAuth`

`demoHelpersEnabledProvider` las enciende sólo cuando `useFakeAuth` es `true`, y eso **por
construcción sólo puede pasar en dev**: aunque alguien escriba `USE_FAKE_AUTH: true` en
`staging.json` o `prod.json`, `AppConfig` devuelve `false`. La simulación BCS no depende de este
flag: usa la triple barrera nativa + dev + debug descrita arriba.

Las pantallas que requieren un valor exacto muestran ese dato en un aviso: credenciales, OTP,
cédula disponible, RIF reconocido por SAREN y cédula de la persona autorizada seleccionada. Así el
flujo completo puede probarse en un dispositivo sin consultar el código fuente.

El flujo jurídico no precarga nada ni muestra avisos de demo: en el B el RIF tiene que estar en
SAREN y la cédula entre sus personas, y en el A el usuario y la clave de la empresa son los del
portal (ver «Persona jurídica · Demo»). La cédula permanece vacía porque es el documento real que se
envía a la prueba de vida integrada con SAIME.

### El encabezado permanece fijo

`OnboardingScaffold` mantiene el encabezado fuera del `SingleChildScrollView` en todo el flujo. El
paso y el contexto permanecen visibles; solo se desplaza el cuerpo cuando el contenido no entra en
un dispositivo pequeño. La barra de acciones también queda fija y, al abrir el teclado, sube sobre
sus `viewInsets` para que la acción principal siga alcanzable. Arrastrar el contenido o tocar fuera
de un campo cierra el teclado.

### `pathFor` es la única forma de construir una URL, y lo verifica un assert

Esto no es una preferencia de estilo: **ya rompió una vez**. La ruta del resultado de la prueba de
vida se armaba interpolando el patrón crudo, así que quedaba un `:situation` literal en la URL. Lo
peligroso es que go_router la matchea igual y el parámetro toma el valor `":situation"` — la
navegación sigue funcionando, pero desde ahí el flujo entero corre como usuario existente. Alguien
que se registraba veía "¿Deseas actualizar tu contraseña?" en el paso 8.

El fallo era invisible por dos razones: no hay error ni pantalla en blanco, y el camino del usuario
existente seguía andando bien porque el fallback apuntaba justo ahí.

Ahora `pathFor` acepta el resto de los parámetros en `params` y termina con un `assert` de que no
quedó ningún `:` sin resolver, así en debug corta en el momento en vez de cinco pantallas después.
`onboarding_routes_test.dart` recorre el wizard con el router real y verifica que la situación
sobreviva; está comprobado por mutación — reintroduciendo el bug, falla.

### Los dos caminos comparten rutas en vez de duplicarlas

`:situation` como parámetro de ruta, no dos árboles paralelos. Con 19 rutas duplicadas, la primera
corrección que se aplique en una copia y no en la otra crea una divergencia silenciosa que solo se
nota recorriendo el flujo entero. `_route()` resuelve el patrón conservando el camino actual, así
que es imposible saltar de "soy nuevo" a "usuario existente" a mitad del wizard.

### El resumen es el punto de retorno de las ediciones

Después del domicilio, ambos caminos llegan a `…/review`. En "ya tengo usuario" la pantalla reúne
Identidad, Contactos, Expediente, Domicilio fiscal y Seguridad. Editar Contactos recorre correo y
teléfono **sin repetir la prueba de vida**: confirmar el correo con `returnTo=review` salta directo
al teléfono. Editar Domicilio repite el formulario y editar Seguridad abre conservar o actualizar la
clave.

Las rutas de edición llevan `returnTo=review`. El parámetro se propaga durante el tramo y su última
pantalla vuelve a la revisión que ya está en la pila (`_goToReview`), para que el atrás de Android no
cierre la app. Si la clave todavía no se eligió, "Todo está correcto" la abre sin `returnTo` y sigue
a la biometría.

`AccountSituation.fromUrlSegment` cae en `existingUser` ante un segmento desconocido: es el camino
que exige credenciales, así que equivocarse hacia ese lado no habilita nada.

### El paso 1 y el 8 nombran su propio tema, pero no su número

`OnboardingHeader.stepLabel` reemplaza **solo** el tema del rótulo ("Número de cédula" en vez de
"Identidad"). El número y el total los sigue derivando `OnboardingStep`, así que dos caminos con
nombres distintos no pueden desincronizar el contador. Hay un test que lo fija.

### La cédula ocupada tiene salida, no solo error

Desde el Plan 2 la cédula no se valida contra una lista. Desde el 2026-10-19, quien ya tiene RIF y
pasó por SAIME lo descubre **en el paso 1** (`01-identificacion`, ver la sección siguiente); quien
todavía no pasó por SAIME, en la búsqueda del expediente. Los dos lugares muestran el mismo texto
(`alreadyRegisteredMessage`) **con un botón al login del otro camino** ("Ya tengo usuario SENIAT").
Ese salto es un `go`: la flecha de ese login vuelve a la elección de camino, no a "soy nuevo".

### La cédula se identifica antes de abrir la sesión

> **Desde el 2026-11-06 vale solo para "ya tengo usuario".** "Soy nuevo" usa el contrato nuevo, donde
> `identification` consume el captcha y abre la inscripción (ver «"Soy nuevo" en SeniatApp 2»). Lo de
> abajo que habla de "soy nuevo" es el registro anterior.

Desde el 2026-10-19, en "soy nuevo" la pantalla de cédula llama primero a
`POST /api/onboarding/identification` (`OnboardingSessionRepository.identify`) y solo después, si
corresponde, a `POST /api/onboarding/session`. El captcha se sigue pidiendo **una vez**, en esa
pantalla:

| `01-identificacion` | Qué hace la app |
|---|---|
| 200 con bloque `taxpayer` | **Ya inscrita en el RIF.** No abre sesión; banner `alreadyRegisteredMessage` + "Ya tengo usuario SENIAT" → login de "ya tengo usuario" |
| 200 con `taxpayer: null` | Verificada y sin RIF: abre la sesión con `02` **con el mismo token de captcha** y sigue a los contactos |
| 404 | No pasó por SAIME: va a la prueba de vida y **reserva** el token para abrir con `02` al volver |
| otro fallo | Banner con el mensaje; no reserva nada |

- **No hay booleano de "ya inscrito".** El backend lo descarta a propósito (un flag le confirmaría
  a un anónimo que alguien *no* está en el padrón): la señal es que llegue el bloque `taxpayer`
  (`givenName`, `surname`, `rif`). En la app es `IdentityLookup.isRegistered`; un bloque presente
  cuenta como inscrito aunque le falte algún campo.
- **`01` va sin captcha.** El backend lo está quitando de ese endpoint; así el token verificado en
  pantalla queda sin consumir para `02`. ⚠️ Mientras ese cambio no esté desplegado, `01` responde
  400 y la pantalla muestra el error: mandarle el token tampoco sirve, porque lo consumiría y `02`
  lo rechazaría.
- **El token reservado vive en el notifier** (`_reservedCaptchaToken`), no en `OnboardingData`: no
  es un dato que una pantalla muestre y así no sale en el `toString` del estado. Se usa **una sola
  vez**, salga bien o mal, y se descarta con `reset()` o al escribir otra cédula.
- **"Verificar identidad" tras la prueba de vida no pide captcha** —en los dos caminos desde el
  2026-10-20— si hay token
  reservado (`IdentityCheckScreen.autoSubmit`): muestra "Estamos retomando tu trámite…" y abre sola.
  Si no hay token o la apertura falla, pide el captcha como antes. Un 400 en ese intento —casi
  siempre el token vencido, porque la prueba de vida puede tardar más que la vida del captcha— no
  se muestra: su texto (`token invalido, <token>`) no es para el usuario.
  Abrir sola renueva el captcha sin ningún campo en pantalla: `Captcha.refresh` mira
  `ref.mounted` antes de escribir, porque el provider (`autoDispose`) ya se descartó. Sin eso
  lanzaba `UnmountedRefException` y la pantalla quedaba cargando para siempre (2026-10-21).
- **Quien todavía no pasó por SAIME no se detecta en el paso 1**: para una cédula sin verificación
  facial `01` da 404 y no dice nada del padrón. Esa persona descubre que ya está inscrita al abrir
  el expediente, como antes. Volver a llamar a `01` después de la prueba de vida costaría un
  segundo captcha a todos los usuarios nuevos; se descartó.
- **"Ya tengo usuario" hace lo mismo desde el 2026-10-20**, con el captcha en la identidad del paso
  1 y `expectsRegistered`: ahí estar en el padrón es lo esperado.
- **Quien opera una empresa llega con la consulta hecha** (2026-10-21; el camino B también desde el
  2026-10-22): la hizo el panel, y el paso 1 usa esa respuesta una vez en vez de repetir `01`. Ver «El panel pregunta si la
  persona ya pasó por SAIME».
- En el fake del flavor dev, `V-11111111` (`FakeOnboardingSessionRepository.registeredSerial`)
  figura como inscrita, y la primera consulta de cualquier otra cédula —identificarla o abrir— da
  404, para poder recorrer la prueba de vida.

### Las reglas de contraseña son un enum, no cuatro `if`

`PasswordRule` sabe evaluarse a sí misma, y tanto la lista que ve el usuario como la condición que
habilita "Crear cuenta" salen de ahí. Es imposible que la UI muestre las cuatro reglas tildadas y el
botón siga deshabilitado.

### El login del flujo es una pantalla aparte

`OnboardingLoginScreen` no reemplaza a `LoginScreen`. Se parecen, pero aquella abre sesión y deja al
usuario en Inicio, y ésta es un paso del wizard que continúa al checklist. Unificarlas obligaría a
que un mismo widget a veces navegue a un lado y a veces al otro.

Lo que sí comparten es **el login**: `OnboardingLoginScreen` usa el mismo `AuthNotifier.login` que
la pantalla general, con el mismo `CaptchaField` (`POST /api/captcha` y después
`POST /api/auth/signin`). Como `onboarding` no puede importar `auth`, la pantalla no conoce a
ninguno de los dos: `OnboardingFlowLogin`, en `core/router/onboarding_routes.dart`, le inyecta el envío
(`onSubmit`), el estado que pinta (`isSubmitting`, `errorMessage`, `captchaErrorMessage`) y el
bloque del captcha (`captchaBuilder`). El código que no coincide con la imagen va bajo el captcha;
cualquier otro fallo, al banner de error de siempre. "Recordar sesión" es el `rememberUser` del
login general. `OnboardingFlowLogin` lo usan "ya tengo usuario" de persona natural y el login
personal de quien activa u opera una empresa (variante `operator`). Desde el 2026-10-29 el acceso
de la empresa ya no es un login: ver «Persona jurídica · Camino A».

Eso abre la **sesión real a mitad del flujo**, y tiene dos consecuencias en el router:

- El guard deja pasar cualquier ruta bajo `/activate/` con sesión abierta, aunque falte responder el
  alta de avisos. Si no, el login mandaría a esa pantalla y la activación no podría terminarse. El
  alta llega igual al final, cuando `onGoHome` va al Inicio.
- **Trampa de go_router:** el flujo se apila con `push` sobre el login, y al cambiar la sesión
  el guard se re-evalúa con la URI de la última navegación declarativa (`/login`), no con la
  pantalla visible. `/login` con sesión es "pantalla de entrada" y mandaba al Inicio. Ocurría solo
  en el dispositivo: en un test sin latencia, el `push` a la búsqueda de cuenta le ganaba al refresh.
  Por eso el guard mira también la cima real del stack (`_visibleLocation`) y, si es una pantalla de
  `/activate/`, no desvía. El test que lo cubre le pone latencia a `GET /api/auth/me`.
- `onGoHome` solo guarda los tokens de demo si todavía no hay sesión. Si los guardara encima del
  JWT real, el usuario llegaría al Inicio con un token que el backend rechaza.

Con `USE_FAKE_AUTH` el login responde el datasource falso de `auth`, y la pantalla muestra sus
credenciales de demo.

### Onboarding obligatorio desde el login

Desde el 2026-10-08 el backend informa en el login si la cuenta ya hizo el onboarding (claim
`onboarding`, ver [auth.md](auth.md#onboarding-obligatorio)). Con `false`, el guard del router lleva
a este flujo y no deja salir de `/activate` hasta terminarlo —tras el login, al reabrir la app, al
entrar con huella—. Ayuda y privacidad siguen alcanzables.

| Sesión | Entrada | Por qué ahí |
|---|---|---|
| Persona natural | `…/existing/lookup`, "Recuperando tu cuenta" | Se saltea el login del flujo: la sesión ya está abierta. La búsqueda carga la identidad del padrón, que la prueba de vida necesita |
| Empresa (login directo, sin cuenta de origen) | `/activate/juridica/existing/panel` | Es donde se identifica quién opera. **Siempre**, sin mirar el claim (2026-10-29): ver «Entrar con el usuario de la empresa» |

Cómo se adaptó el flujo, y por qué:

- **La búsqueda reemplaza en vez de apilar** cuando no tiene nada detrás (`go` al checklist en vez
  de `push`). Es una animación sin flecha que avanza sola; con `push`, la flecha del checklist
  volvería a ella y la animación volvería a avanzar.
- **La primera pantalla con flecha es la salida** (`leavePendingOnboarding`): checklist en persona
  natural, panel en empresa, y el error de la búsqueda. En una sesión de `signin-switch` vuelve a la
  cuenta personal y va a su Inicio; en cualquier otra, cierra sesión y va al login. Sin ella
  el usuario quedaría encerrado. **Navega a mano**, contra la regla general, porque las rutas de
  `/activate` son públicas: el guard no saca de ahí a nadie al cerrar la sesión. Si la cuenta
  personal también tiene el onboarding pendiente, el guard la desvía desde el Inicio.
- **El panel de la empresa se arma con la sesión**: razón social y RIF de `sessionTaxpayerProvider`,
  que es lo único que muestra; el resto del expediente sigue siendo el de demo. La empresa se abre
  en el notifier recién cuando la persona se identifica —escribir el provider durante el build no
  está permitido—.
- **"Entrar al Inicio" da el requisito por cumplido**: deja la marca local por RIF de la persona y
  lo pasa a `none` **antes** del `go`, porque con el requisito pendiente el guard devolvería al
  flujo.
- **El login del propio flujo mira el mismo requisito** (desde el 2026-10-16). Quien eligió "Ya
  tengo usuario" y ya hizo el onboarding va **directo al Inicio**; una persona pendiente sigue por
  "Recuperando tu cuenta" como siempre. Navega con `go` porque las rutas de `/activate` son
  públicas y el guard no saca de ahí a nadie.

### La identidad del usuario existente sale del padrón

Después del login, `AccountLookupScreen` ("Recuperando tu cuenta SENIAT") pide
`GET /api/taxpayers/profile/me` mediante `Onboarding.loadAccountIdentity`, usando la fuente compartida
de `core/taxpayer/`, que tiene caché de sesión. `AccountIdentityMapper`, en `data/`, arma el
`IdentitySummary` que muestra "Tu cédula asociada a la cuenta":

| Campo | Origen |
|---|---|
| Nombre | `firstName` + `lastName` (`TaxpayerFormat.name`) |
| Usuario | `username` de `GET /api/auth/me`, porque el padrón no lo conoce |
| Cédula | `nationalId` con la letra del RIF: `V-26.848.693`; enmascarada `V-26.•••.693` |
| Nacionalidad | letra `V` o `E` |
| Correo | `email` del padrón; se precarga, pero queda pendiente de verificar por OTP |
| Teléfono | `fiscalAddress.primaryPhone`; se precarga pendiente de verificar por OTP |
| Fuente | `SENIAT` |
| Estado | `Activa`: el padrón no lo informa, y el login exitoso es lo que lo confirma |

- La animación de la búsqueda **no dice "Cuenta reconocida" hasta que llega el perfil**. Si falla,
  la pantalla muestra el mensaje del backend y ofrece "Intentar de nuevo" sin volver a iniciar sesión.
- Un perfil **sin cédula** (persona jurídica) es un error y no una identidad a medias: la prueba de
  vida crea la transacción SAIME con el `fullIdNumber` de esta identidad, que ahora es la cédula real.
- La carga arranca **después del primer frame**. `loadAccountIdentity` borra la identidad anterior
  de forma sincrónica, y Riverpod rechaza ese cambio si ocurre durante el `initState`.
- Con el perfil en mano se busca su RIF en el padrón (`GET /busqueda?rifPrevio=`). Se busca por
  RIF y no con el `POST /busqueda` de datos personales porque ese pide la fecha de nacimiento, que
  ni el token ni `/api/auth/me` traen.
- El domicilio del padrón precarga el formulario: lo pide `loadAccountIdentity` con
  `TaxpayerUpdateRepository.fiscalAddress()`, que resuelve los catálogos.

### El domicilio se arma con los catálogos del padrón

`AddressFormScreen` tiene nueve selectores de `/api/v1/catalogos`: estado, municipio, parroquia,
ciudad, código postal, y los tipos de sector, vía, edificación y local, cada uno con su nombre.

- **Todos arrancan vacíos** y un selector sin su padre elegido está deshabilitado.
- **Cambiar un nivel vacía todo lo que depende de él.** Estado vacía municipio, parroquia, ciudad y
  código postal; municipio vacía parroquia y ciudad. El backend no rechaza una parroquia de otro
  municipio (`AddressRules` no cruza la cadena), así que si la app no lo impide nadie lo hace.
- **El código postal cuelga del estado**, no de la parroquia: `zonas-postales` solo filtra por
  estado —verificado en dev, ignora municipio y parroquia—.
- **Una respuesta tardía se descarta.** Cada selector lleva un número de generación que sube al
  vaciarse; la lista que llega con un número viejo es de un padre que ya no está elegido. El test
  que lo cubre está verificado por mutación.
- **Un catálogo caído no bloquea el resto**: su selector muestra el error con "Reintentar".
- **"No aplica" se agrega a mano** al tipo de local: el padrón lo usa (`00`) pero `tipos-local` no
  lo publica. Con "No aplica" el nombre del local se oculta y no se exige.
- El repositorio **cachea cada consulta** y descarta las fallidas; el formulario lo recibe por
  constructor y lleva el estado de cada selector él mismo, sin `FutureProvider` por consulta.
- "Teléfono del inmueble" salió del formulario: el teléfono se guarda en el paso 4.
- **"Piso" salió del formulario** (2026-10-01): el padrón no tiene columna para él. Va dentro del
  nombre del local, como en el ejemplo del propio backend (`PISO 4`), y la ayuda del campo lo dice.

El camino "soy nuevo" comparte esta pantalla, así que también usa los catálogos reales; su envío
sigue siendo la demo.

### Cada dato se guarda en su paso

El correo se guarda al confirmar el paso 2, el teléfono al confirmar el 4 y el domicilio en el 7,
con tres escrituras independientes. Se descartó un envío único al final: con tres puertas en el
backend, un fallo a medias ("el domicilio se guardó pero el correo no") no tiene una pantalla donde
explicarse, y así cada error aparece junto al dato que lo causó.

- **La pantalla del código espera el guardado.** `OtpVerificationScreen.onVerified` devuelve el
  mensaje de error o `null`. El botón sigue cargando mientras tanto —un doble toque no manda dos
  escrituras— y si falla muestra el error del guardado, distinto de "Código incorrecto": el código
  estaba bien y el mismo botón reintenta. Editar el código lo descarta.
- **Sin `Success` no hay verificado.** Y se verifica el valor que viajó: si el dato cambió mientras
  se guardaba, el nuevo queda pendiente.
- **El correo se escribe siempre; el teléfono solo si cambió.** El teléfono se compara contra la
  lectura de `phones/me`, que es la misma columna que se escribe. El correo no tiene lectura
  equivalente —el del perfil es el del expediente y la cuenta puede tener otro—, y su escritura
  solo audita, no renueva el certificado.
- **Lo que la app no edita se conserva.** Las dos escrituras de la fila del domicilio son un
  reemplazo; antes de escribir se lee la fila fiscal y se reenvían el teléfono secundario, el fax y
  la página web. Si esa lectura falla, no se escribe.

### Confirmar el domicilio es un envío, no un flag

Confirmar llama a `submitAddress`, que solo da el paso por cumplido con un `Success`. Mientras envía,
el botón carga —un doble toque manda una sola solicitud— y un error queda en el formulario, sin
avanzar. El padrón guarda en el momento y no devuelve número de solicitud.

**Cambiar un domicilio ya enviado lo des-confirma** (`setAddress`). Si la persona edita desde la
revisión y vuelve sin confirmar, "Todo está correcto" la lleva al formulario antes de seguir; así ni
la revisión ni el cierre afirman una dirección que el backend no recibió. Guardar el mismo domicilio
no des-confirma nada y `submitAddress` no lo reenvía.

### La biometría del paso 9 registra el equipo

«Activar» crea la llave del teléfono y registra el equipo en auth-service con la clave que la
persona acaba de crear en «Soy nuevo» (o escribió en su login), retenida solo en memoria
(`PendingBiometricPassword`); no se la vuelve a pedir. Desde ahí el login ofrece «Ingresar con llave
de acceso», también después de «Cerrar sesión». Si el registro falla, el alta termina igual y se
avisa que puede activarla desde Perfil. Detalle en [biometric-signin.md](biometric-signin.md).

### La pantalla final no tiene "Ver mi perfil"

Se quitó el botón y la pantalla vacía que abría. "Entrar al Inicio" es la única salida.

## Componentización

De las 38 imágenes salieron **14 componentes reutilizables** más los widgets propios de la feature
(hoy `PasswordRulesChecklist`). Va a
`core/widgets/` lo que serviría a otra feature; se queda en la feature lo que hoy sólo tiene sentido
acá. Están documentados en [docs/design-system.md](../design-system.md).

En la selección inicial de perfil, `OptionCard` conserva dos columnas en sus dos filas: la duración
se centra bajo el ícono y los requisitos comienzan donde comienzan título y subtítulo. La nota para
quien ya tiene usuario usa los tokens `onboardingHint*`; no cambia el tono warning global.

Dos consolidaciones que valen la pena mencionar:

- **Correo y teléfono son ocho maquetas y dos widgets.** `ContactChannel` concentra las diferencias
  (teclado, ícono, palabras); la mecánica es la misma.
- **Cinco pantallas de resultado son una.** `StepResultScreen` cubre identidad validada, correo
  verificado, teléfono verificado, domicilio actualizado y biometría activada.
- **Los resultados sin encabezado se centran en el espacio útil.** `StepResultScreen` conserva el
  scroll como respaldo, pero impone al contenido la altura mínima entre la barra de estado y las
  acciones; así "Identidad validada" queda centrada y en pantallas pequeñas sigue siendo
  desplazable.
- **Los dos caminos son 23 pantallas y comparten 21.** Solo el paso 1 y el 8 divergen.

## Cámara, biometría y permisos

| Plataforma | Qué se configuró | Por qué |
|---|---|---|
| Android | `MainActivity` extiende `FlutterFragmentActivity` | Con `FlutterActivity`, `local_auth` **falla en runtime**, sin error de compilación |
| Android | `CAMERA`, `RECORD_AUDIO` y `USE_BIOMETRIC` en el manifest | BCS necesita cámara y micrófono |
| Android | `camera` no obligatoria (`uses-feature required=false`) | Sin eso, Play Store escondería la app en tablets sin cámara |
| Android | Workaround de `concurrent-futures` en `android/build.gradle.kts` | `camera-core` la declara con scope `runtime` y javac la necesita al compilar |
| iOS | Descripciones de cámara, micrófono, fotos y Face ID | Sin la descripción, iOS **crashea** al pedir el permiso; no lo deniega |

**No se declara `READ_MEDIA_IMAGES`**: `image_picker` usa el Photo Picker del sistema, que devuelve
sólo lo que el usuario elige. Declararlo daría acceso a toda la galería sin necesitarlo.

Los plugins conservan SwiftPM; BCS es la única excepción y se instala como pod local.

## Fuera de alcance

Deliberadamente **no** hace:

- **Las cuatro acciones del panel** (Cartelera, Declarar, Facturar, Administrar accesos) se
  habilitan visualmente pero no llevan a ningún lado: son otra feature.
- **El alta de una persona autorizada.** `AccessHelpScreen` explica a quién pedírselo; no lo
  resuelve, porque es una operación del representante legal sobre el expediente.
- **Documentos legales del expediente de "soy nuevo"** y el domicilio de un preinscrito del otro
  camino.
- **Corregir los datos básicos de un expediente retomado**, y la cédula `E-` (personalidad `2`, que
  el cierre admite) o el pasaporte en "soy nuevo".
- **Compartir el RIF**: solo se copia (falta aprobar `share_plus`).
- **Editar domicilio, teléfono o correo desde Perfil.** Decisión del 2026-10-01: Perfil sigue en
  solo lectura. El 2026-10-26 se quitó el lápiz de "Editar perfil": no se va a usar por ahora.
- **El OTP real de Perfil**, copia de cédula, foto facial y cambio de contraseña contra backend:
  siguen de demo.
- **Vincular a más de una persona por recorrido** de empresa. El backend lo permite; la app
  vincula solo a quien está ingresando (2026-10-29).
- **Las obligaciones** (`obligaciones`) al inscribir una empresa nueva: opcionales en el backend.
- **Retomar una activación de empresa** después de cerrar la app: el estado vive en memoria.
- **`GET /api/onboarding/session`** (retomar sin captcha): no se usa todavía; la sesión vive en
  memoria y perderla cuesta un captcha.
- **¿Quién pone `onboarding: true` en `/me` al terminar?** Pendiente de backend; la app mantiene su
  marca local por RIF de la persona. Una empresa no la necesita: no lee ese claim (2026-10-29).
- **La persona sin usuario SENIAT propio, en los dos caminos de persona jurídica.** El login de
  quien opera no ofrece crear una cuenta: tiene "Recuperar acceso" y la ayuda, igual que el de
  persona natural.
- **Los teléfonos de otras direcciones.** Las rutas `me` escriben solo el domicilio fiscal, y la app
  solo edita su teléfono principal.
- **Persistir el avance.** El progreso vive en memoria y se pierde al cerrar la app.
  ⚠️ **El checklist inicial dice "El progreso se guardará y podrás continuar después"**, que hoy es
  falso. Se conservó el texto del diseño por decisión explícita; se vuelve cierto cuando el backend
  permita reanudar. Si se decide lo contrario, la línea a cambiar está en
  `activation_checklist_screen.dart` y tiene un comentario que lo señala.
- **Un QR escaneable.** El comp dibuja un ícono de QR, no un código. Generar uno real codificaría un
  número de solicitud inventado.
- **Firma electrónica real.** La pantalla de revisión muestra el bloque de firma del diseño; no hay
  criptografía detrás.
- **Guardar las fotos en algún lado.** Viven en memoria dentro de `OnboardingData`.

## Tests

Cubren:

- **`onboarding_step_test.dart`** — que el contador no pueda volver a desincronizarse: numeración sin
  huecos, total derivado, y que ninguna pantalla anuncie un total distinto al de las demás.
- **Identificación antes de abrir** (2026-10-19): en `onboarding_session_repository_impl_test.dart`,
  que `01` vaya sin captcha y que el bloque `taxpayer` —y solo él— marque "ya inscrita"; en
  `onboarding_session_notifier_test.dart`, los cuatro desenlaces de `identifyAndOpenSession`, que el
  token reservado abra una sola vez aunque la apertura falle y que `reset` u otra cédula lo
  descarten; en `identity_check_screen_test.dart`, el `autoSubmit` sin captcha y su respaldo; en
  `new_account_screens_test.dart`, el banner y el botón al login; y en `onboarding_order_test.dart`,
  con el router real, la cédula inscrita que se queda en el paso 1 y la vuelta de la prueba de vida
  que abre sin otro captcha.
- **Sin pantallas de solo captcha en "ya tengo usuario"** (2026-10-20): en
  `onboarding_session_notifier_test.dart`, que con `expectsRegistered` la cédula inscrita abra con
  el mismo captcha; en `identity_card_screen_test.dart`, el botón que espera el captcha y dónde va
  cada aviso; y en `onboarding_order_test.dart`, con el router real, que el paso 1 lleve a la prueba
  de vida o al correo sin pasar por "Verificar identidad", que la vuelta de la prueba de vida abra
  sola, que estar inscrito no corte el paso (verificado por mutación) y que la sesión vencida
  vuelva al paso 1.
- **`onboarding_notifier_test.dart`** — avance de pasos, que guardar un contacto no lo marque
  verificado, que cambiarlo lo desverifique, la búsqueda por RIF (y que un fallo no deje
  identidad), que cada paso escriba en el padrón solo para una cuenta inscrita con sesión real
  (y en la demo para "soy nuevo" y el preinscrito), que un rechazo no verifique, que
  `lastCompletedStep` se derive correctamente incluso con pasos intermedios sin completar, y que
  `startAsCompanyOperator` arranque de cero y, en el camino B, sin empresa a la que cambiarse.
- **`test/core/taxpayer/taxpayer_update_repository_impl_test.dart`** — el cuerpo exacto que se mandó contra dev, que
  se conserven la página web, el teléfono secundario y el fax, que un teléfono sin cambios no se
  escriba, que una lectura fallida no escriba a ciegas, los mensajes propios de 400/403/404/409, y
  que una escritura exitosa descarte el perfil cacheado. Las tres reglas de conservación están
  verificadas por mutación.
- **`inscription_mapper_test.dart`**, **`registry_repository_impl_test.dart`**, y en
  `test/core/taxpayer/` **`catalog_entry_dto_test.dart`** y
  **`address_catalog_repository_impl_test.dart`** — el mapeo con el JSON real de dev, los padres de
  cada catálogo, "No aplica", la caché y los fallos de red o de formato.
- **`test/core/taxpayer/fiscal_address_test.dart`** — obligatorios de `RN-DIR-04` y la dirección en
  una línea.
- **`onboarding_components_test.dart`** — los componentes nuevos, incluida el área táctil completa
  del consentimiento y el `hasCheckedState` de su semántica.
- **`onboarding_screens_test.dart`** — el código incorrecto
  de la variante 9.2, el error de guardado tras un código correcto (y su reintento), el formulario
  de domicilio (cascada, respuesta tardía, catálogo caído,
  obligatorios, "No aplica", volver a editar, sin el paso desde Perfil, el texto del catálogo sobre
  el precargado), la revisión (doble toque, error) y la validación de contraseñas.
- **`onboarding_routes_test.dart`** — que ninguna ruta del wizard quede con un parámetro sin
  resolver y que el camino elegido sobreviva a las nueve pantallas, con el router real.
- **`onboarding_order_test.dart`** — el orden correo → prueba de vida → teléfono en los dos caminos
  de persona natural, con el router real, y que corregir contactos desde la revisión no repita SAIME.
  En "soy nuevo": con datos de SAIME abre y sigue al teléfono; sin datos, el formulario solo con el
  respaldo habilitado y el bloqueo sin él; y que cambiar el correo vuelva a la apertura o al
  formulario. Que la cédula verificada antes traiga los datos de SAIME desde el paso 1 hasta
  "Confirma tus datos" (en `onboarding_session_notifier_test.dart`, además: sin aprobación, solo en
  "soy nuevo", el fallo que no corta, sin transacciones de más, sin tocar la de la prueba de vida, y
  el "Reintentar" que la crea; verificado por mutación). Tras el `signup`, con la pila real, que la flecha y el "atrás" del sistema del login
  salgan al inicio con el flujo olvidado, y al Inicio si se volvió desde la biometría con la sesión
  abierta; estos dos últimos verificados por mutación.
- **`saime_dtos_test.dart`** — `biographicData` tal como lo documenta SAIME, la fecha imposible
  `1980-02-30`, un bloque ausente o `"None"`, y valores que no se reconocen.
- **`saren_mapper_test.dart`** y **`saren_repository_impl_test.dart`** — las respuestas reales de dev
  (con personas y sin ellas), la cédula partida en letra y número, lo que SAREN no trae vacío, y el
  404, el 400 y el 502 con su mensaje (este verificado por mutación). **`test/live/saren_live_test.dart`**
  (`make test-live`) consulta el SAREN de dev.
- **`new_file_readiness_test.dart`** y **`new_taxpayer_applicant_test.dart`** — qué es "datos
  completos", el estado civil por defecto, la cédula `E-` y la frontera de 1980.
- **`preregistration_repository_impl_test.dart`** — el cuerpo exacto de la búsqueda y del 04,
  retomar, inscrito sobre preinscrito, búsqueda que no decide, correo ocupado y otro 400.
- **`marital_status_catalog_impl_test.dart`** — el catálogo real de dev sin `0` ni `9`, ordenado, y
  la caché que no guarda un fallo.
- **`registration_closing_screen_test.dart`** y **`personal_data_screen_test.dart`** — cada desenlace
  con su salida, lo bloqueado por SAIME y lo que se completa a mano.
- **`onboarding_notifier_test.dart`** y **`liveness_integration_test.dart`** — que el id solo se
  guarde con abierto o retomado, que no se reabra, la re-consulta, y que la captura entregue la
  verificación aprobada antes del desenlace.
- **`company_routes_test.dart`** — el login con el usuario de la empresa: que la cédula lleve al
  login de la persona sin sembrar el flujo natural, y que la pantalla de éxito pida el cambio sin
  dejar marca local. La activación del A: credenciales al panel, cualquier cédula al login, el éxito
  directo a «¡Empresa activada!» sin confirmación, de ahí al Inicio con el cambio, los contactos
  que faltan (correo y
  celular de punta a punta) y el token vencido que pide solo la clave. En el B: el panel sin la
  empresa, las personas de SAREN, la cédula fuera de la lista, el formulario hasta el resumen con
  "Editar", la inscripción de punta a punta hasta el Inicio y el rechazo que vuelve al resumen.
- **El panel pregunta si ya pasó por SAIME** (2026-10-21): en
  `company_onboarding_notifier_test.dart`, la cédula consultada, que `verified: false` y el 404
  sean "no verificada" y un fallo "no se sabe", que una respuesta vieja no se guarde y que cambiar
  de persona la olvide; en
  `onboarding_session_notifier_test.dart`, que el paso 1 use la respuesta del panel sin consultar,
  una sola vez y solo con el mismo serial (verificado por mutación); en `company_routes_test.dart`,
  que el panel consulte en los dos caminos; y en `app_router_test.dart`, el camino A de punta a punta:
  panel, login personal, checklist y paso 1 hasta el correo con una sola consulta. Los dos cableados
  del router están verificados por mutación.
- **`company_operator_check_test.dart`** — la regla de los dos caminos: la cédula contra
  `documentoIdentidad` aunque el RIF no la lleve, y que ese campo mande sobre el RIF; sin él, contra
  el RIF sin los ceros de relleno, guiones y minúsculas; que la nacionalidad no cuente, la cuenta sin
  documento ni RIF, la de una empresa, la falta de asociación, y que la cédula se mire antes que la
  asociación; sin exigir la asociación (camino B), que la acepte y siga rechazando a otra persona y
  a una empresa. En `app_router_test.dart`, el caso de punta a punta con un RIF que no lleva la
  cédula (verificado por mutación).
- **`app_router_test.dart`** (grupo «la persona que opera la empresa inicia sesion con su usuario»)
  — de punta a punta con el router real y la sesión de la empresa abierta: la cédula lleva al login
  de la persona; la cuenta de otra persona se rechaza sin tocar la sesión de la empresa; con el
  onboarding pendiente sigue a "Recuperando tu cuenta" y vuelve a la consulta del vínculo; salir
  olvida la empresa; con el onboarding hecho y vinculada se pide el cambio; sin vínculo solicita
  acceso; pendiente y rechazada ven su pantalla y vuelven a su Inicio; y vinculada a una empresa sin
  activar la activa con la clave de la empresa. Su subgrupo «en el camino B», sin sesión previa: la
  cédula lleva al login, la persona pendiente sigue a su onboarding con `companyActivation`, la de
  otra persona se rechaza, con el onboarding hecho sigue a los datos de la empresa, y una empresa
  ya inscrita ofrece el camino A. El grupo «una empresa que entra por el login general»: una
  empresa va a su panel aunque `/me` diga `onboarding: true`.
- **`company_demo_source_test.dart`** y **`company_onboarding_notifier_test.dart`** — el dígito
  verificador de la demo y que la empresa de SAREN lo lleve, que cargarla la deje abierta, guarde
  sus personas y siembre la solicitud, que `reset` limpie empresa, persona y verificación, y que
  cada rechazo del login de quien opera nombre la cédula o la empresa. La activación: identificar
  sin guardar la clave, vincular una sola vez por token, los contactos que faltan, el token vencido
  al vincular y al activar, el 503, la re-vinculación ante «no han confirmado» y reidentificar con el
  usuario guardado. El B: el chequeo del padrón y la inscripción con cada desenlace.
- **`legal_onboarding_test.dart`**, **`legal_onboarding_repository_impl_test.dart`**,
  **`fake_legal_onboarding_repository_test.dart`** y **`company_catalog_repository_impl_test.dart`** —
  `isComplete` campo por campo, el token vencido, el mapeo con las respuestas reales de dev y de la
  colección, el cuerpo de la inscripción igual al de backend, y los catálogos con sus padres. Contra
  dev, `legal_onboarding_live_test.dart` y `company_catalogs_live_test.dart` (solo leen).
- **`company_form_screens_test.dart`** — la precarga de SAREN con la oficina vacía, el árbol de
  actividades (terminal o no), el tope de 160 y el resumen que no deja inscribir incompleto.
- **`new_account_screens_test.dart`** — el camino "soy nuevo": que `pathFor` resuelva el segmento
  de cada situación y no deje un `:situation` sin reemplazar, que un segmento desconocido caiga en
  el camino más restrictivo, que cambiar el tema del paso no altere el contador, la cédula libre y
  la ocupada con su salida al login, y las reglas de contraseña.
- **`company_screens_test.dart`** — que abrir la empresa no elija a nadie, la resolución de rutas
  del flujo jurídico, que el RIF viaje como letra + nueve dígitos, el RIF conocido, el desconocido,
  el que SAREN rechaza y SAREN caído (con reintento), la cédula que no coincide, el acceso de la
  empresa (envío, rechazo que vacía la clave, aviso antes de los campos, modo «solo clave»), la
  activación con reintento, «¡Empresa activada!» sin fecha ni expediente, y el
  panel sin la empresa (camino B).
- **`onboarding_accessibility_test.dart`** — las pantallas del flujo a 320px con tipografía al 160%.
- **`biometric_session_store_test.dart`** y **`app_router_test.dart`** (grupo «biometria del paso 9»)
  — que la huella se guarde solo con la sesión real del login: no en «soy nuevo».

Los tests del flujo BCS cubren el bypass acotado al emulador, la obligación de usar el SDK cuando el
bypass está deshabilitado, el código ausente y los resultados técnicos. No pueden cubrir el
framework nativo, sus permisos ni la calidad de captura; ese camino se verifica manualmente en un
dispositivo físico con una transacción válida.
