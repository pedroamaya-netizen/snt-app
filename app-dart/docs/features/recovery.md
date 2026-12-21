# Feature: Recuperación de acceso («Recuperar mis datos» / «Olvidé mi contraseña»)

Quien no recuerda su clave o sus datos recupera el acceso desde el login, sin ir a una oficina.

- **«Olvidé mi contraseña»** (`/api/user/password-recovery/*`): solo cambia la clave y la prueba de
  identidad es el código. Es real en todos los flavors. También es el «Cambiar clave» del Perfil.
- **«Recuperar mis datos»** (`SeniatApp 2/src/app/v3/grupos/recuperar.tsx`, `/api/recovery/*`): valida
  con la cédula y el rostro, confirma el correo y el teléfono y fija una clave nueva. Reemplazó el
  2026-11-06 a «Olvidé mi información», con sus preguntas de seguridad y la selección de cuentas. Es
  real desde el 2026-11-09, salvo con `USE_FAKE_AUTH` y en el modo empresa.

Diseños anteriores: [recuperación de acceso](../superpowers/specs/2026-10-22-access-recovery-design.md)
y [recuperación de clave](../superpowers/specs/2026-10-23-password-recovery-design.md).

## «Recuperar mis datos»

Rutas en `core/router/account_recovery_routes.dart`, públicas bajo `/forgot-info`.

| Vista del diseño | Ruta | Pantalla |
|---|---|---|
| `recuperar-datos` | `/forgot-info` | `RecoverDataIntroScreen` |
| `rd-cedula` | `/scan` | `CedulaScanScreen`, con la vista manual en la misma pantalla |
| `rd-rostro` | `/liveness`, `/liveness/capture` | `LivenessConsentScreen` y `LivenessCaptureScreen` |
| `rd-resultado` | `/liveness/result/:outcome` | `LivenessFailureView` con `onClaim` |
| `rd-datos` | `/data` | `RecoveredDataScreen` |
| `rd-correo`, `rd-telefono` | `/confirm/:channel` | `OtpVerificationScreen` |
| `rd-cambiar-*` | `/contact/:channel`, `/contact/:channel/code` | `ContactInputScreen` y `OtpVerificationScreen` |
| `rd-clave` | `/password` | `RecoveryNewPasswordScreen` |
| `rd-domicilio` | `/address` | `AddressFormScreen`. Solo en la reactivación y el modo empresa |
| `rd-biometria` | `/biometrics` | `BiometricsScreen` |
| `rd-listo` | `/done` | `RecoverDataDoneScreen` |

**El usuario de siempre (diseño del 12/11).** La clave nueva muestra arriba «Tu usuario · Es el mismo
de siempre.» y, al guardar, el título se va y la pantalla confirma con `PasswordReadyView`
(«Una sola clave para la app y la web», «Tu usuario es …» y «Desde ahora entras con esta clave en la app y en el portal web.»; en el
modo empresa, sin esta última). No avanza sola: «Continuar» sigue a la biometría (al domicilio en la
reactivación y el modo empresa) o al final. El final
(«Tu cuenta está lista») lo muestra como «Usuario para ingresar» y la salida al login lo deja escrito.

**La intro y el final solo nombran lo que el recorrido hace** (2026-11-21). La fila «Domicilio
fiscal» de la intro y el logro «Domicilio fiscal confirmado» salen solo cuando se pide el domicilio
(`_asksAddress`: reactivación, onboarding pendiente y modo empresa); Recuperar mis datos no lo pide
desde el 2026-11-18. «Clave nueva creada» sale solo cuando hubo clave; el onboarding pendiente, que
cierra con la sesión, dice «Seguridad configurada», como el diseño (`ob-ex-confirmacion`).
El usuario sale de `RecoveredPerson.username`. `/api/recovery/identity` lo devuelve desde backend
`1b3b9374` (develop, 2026-11-12) en lugar del `rif`, que ya no manda: en «Recuperar mis datos» la
persona queda con el RIF vacío y el cierre no guarda la marca de onboarding (solo recupera quien ya
completó la inscripción, y su JWT ya lo dice). `/api/onboarding/process/identity` todavía no lo
devuelve (flujo 4 de `docs/backend-pendientes.md`). Sin él no se muestra ningún usuario: el RIF ya
no lo es y nunca va en su lugar. Con la sesión abierta al guardar la clave, el guard del router deja seguir el flujo apilado
sobre el login (`/forgot-info/…`) en vez de mandar al alta de avisos, igual que la activación.

Tres resultados no están en el diseño y salen de los rechazos al abrir:

| Ruta | Cuándo | Salida |
|---|---|---|
| `/no-account` | 404: sin RIF o sin titular (en la recuperación, también funcionario o cuenta inhabilitada; el servidor no los distingue) | «Volver al inicio de sesión», o «Volver» a la situación en la reactivación |
| `/already-active` | Reactivación de una cédula que ya la hizo | «Volver al inicio de sesión» o «Recuperar mis datos» |
| `/needs-reactivation` | Recuperación de quien nunca hizo la inscripción con identidad (409) | «Reactivar mi cuenta» o «Volver al inicio de sesión» |

Desde el 2026-11-30, fuera del modo empresa, «Reactivar mi cuenta» ya no abre la intro vieja: deja
«Recuperar mis datos» y abre «Activa tu cuenta» (`_toActivate`). «Recuperar mis datos de acceso»
desde «Tu cuenta ya está activa» devuelve el usuario recuperado hasta el login: al terminar cierra
también la cédula de «Activa tu cuenta», que es lo que espera el login. En el modo empresa,
«Reactivar mi cuenta» y «Recuperar mis datos» vuelven a la intro y reinician el flujo en el otro modo
(`_restartAs`); la intro observa el flujo para redibujarse. «Confirmación de datos» no tiene casilla
de consentimiento: se quitó el 2026-11-19 a pedido del cliente y «Validar mi rostro» está habilitado
de entrada, como en el diseño.

**Modo empresa (`rd.modo = empresa`, 2026-11-06).** `AccountRecoveryFlow.startForCompany` recibe la
cédula que se escribió en el panel de la empresa y un `RecoveryForCompany`. La raíz `/forgot-info`
muestra entonces `IdentityCardScreen` sin captcha (`rd-identidad-pj`): nombre (`maskName`), usuario
(`maskRif`) y cédula (`maskIdNumber`) enmascarados, como en el diseño. El proceso es «Acceso
empresarial», sin intro ni escaneo. Con `simulatedPerson` (una cédula de prueba) «Validar mi rostro»
no abre la cámara ni llama al SAIME, y `findPerson` devuelve esa persona. El final dice «Entrar a la
empresa» o «Seguir con mi solicitud de acceso» y devuelve el RIF a quien lo abrió. Detalle en
`docs/features/onboarding.md`.

**Captcha.** Va en la vista del número, por donde se pasa siempre, se escanee o no. Evita tantear
cédulas: `AccountRecoveryFlow.open` lo verifica y lo consume al abrir el proceso, antes de la prueba
de vida, si se muestra. La reactivación y, desde el 2026-11-26, «Recuperar mis datos» lo piden solo
cuando el backend lo exige ([risk-based-captcha.md](risk-based-captcha.md)); antes, «Recuperar mis
datos» lo pedía siempre.

**Sin captcha desde el acceso de una empresa (2026-11-17, backend `fde0049d`).** Backend agregó
`POST /api/onboarding/process/legal` y `POST /api/recovery/open/legal`: abren el mismo proceso con
`{legalSessionToken, identificationCode: CI, identificationSerial}` en lugar del captcha, y la
respuesta es la misma. Cada token admite 10 aperturas y cada empresa 20 por hora. La app los usa
cuando la reactivación o la recuperación empiezan desde el login personal de una empresa ya
identificada (camino A, «La empresa ya tiene usuario»):

- «Activar mi cuenta» → «Ya tenía usuario del SENIAT» (`_reactivateAccount`, con
  `returnsToCompany`) y «Olvidé mi clave» → «Recuperar mis datos» (el token viaja en
  `PasswordRecoveryFlowState.companySessionToken`) llaman a `start(companySessionToken: ...)`. Pasar
  de un modo al otro desde la intro (`_restartAs`) lo conserva.
- Con el token, `AccountRecoveryFlow.opensWithCompany` es `true`: la vista del número de
  `CedulaScanScreen` no muestra el captcha (`requiresCaptcha: false`) y «Continuar» llama a
  `openForCompany`. La cédula se sigue escaneando o escribiendo: lo decidió Ezequiel el 2026-11-17
  (no se toma la del panel). Lo demás del recorrido no cambia.
- Si el servidor ya no acepta el token (`LEGAL_ONBOARDING_SESSION_INVALID`, `..._SESSION_OPENS_EXHAUSTED`,
  `..._COMPANY_OPENS_EXHAUSTED` o `..._STORE_UNAVAILABLE` → `RecoveryRejection.companySession`), el
  flujo lo descarta y la pantalla vuelve a pedir el captcha con «La identificación de la empresa ya no
  permite abrir el trámite. Escribe el captcha para continuar.» (en la reactivación sin captcha en
  pantalla, «Toca «Continuar» para seguir solo con tu cédula.»). Esos códigos se leen solo por `code`:
  el texto «no es válida o ya venció» es también el de la sesión del proceso.
- Si vence la sesión del proceso, el aviso no menciona el captcha (`expiredText`).
- Las cédulas de prueba 2222 y 4444 siguen con el modo empresa simulado de arriba.

**Qué es real.** Todo, contra `/api/recovery` (ver abajo). Con `USE_FAKE_AUTH` y en el modo empresa
sigue `SimulatedAccountRecoveryRepository`: no cambia nada en la cuenta, los contactos y el código
`123456` son de demo, y por eso «Ir al inicio» vuelve al login con el RIF escrito.

#### Integrada con `/api/recovery` (2026-11-09)

Backend publicó la recuperación con verificación de identidad (carpeta `recuperacion-con-identidad`
de la colección Bruno, desplegada en dev). Es el mismo contrato que la reactivación con otras rutas,
así que usa el mismo repositorio: `ApiReactivationRepository` recibe una `IdentityProcessApi`, que
implementan `ReactivationApi` y `IdentityRecoveryApi`. `identityRecoveryRepositoryProvider` es `null`
con `USE_FAKE_AUTH`. Lo que cambia respecto de la reactivación:

| Paso | Diferencia |
|---|---|
| Abrir (`/api/recovery/open`) | 409 «primero debe completar la inscripción con verificación de identidad» → `needsReactivation`. El 404 junta sin RIF, sin titular, funcionario y cuenta inhabilitada |
| Identidad (`/api/recovery/identity`) | `email` y `phone` vienen como texto plano (`RecoveryIdentityDto`), no como objetos |
| Cierre (`/api/recovery/password`) | **Escribe el correo y el teléfono confirmados en el padrón**, así que la app no los escribe después. 500 «No se pudieron guardar sus datos de contacto» y 403 de funcionario muestran el texto del servidor |
| Después del cierre | **Sin domicilio** (2026-11-18): la clave sigue a la biometría y el recorrido tiene 5 pasos (ver abajo) |

**La recuperación no pide el domicilio (2026-11-18).** `/api/recovery/open` solo abre para quien ya
completó el onboarding: `RecoveryProcessServiceImpl.openTyped` (backend `origin/develop`) responde
409 `IDENTITY_RECOVERY_NOT_ONBOARDED` con la misma consulta que llena el claim `onboarding` del JWT,
y ese 409 lleva a la reactivación. Así que quien termina «Recuperar mis datos» ya tiene su domicilio
en el expediente, y pedirlo otra vez no servía (Ezequiel, 2026-11-18). Lo decide `_asksAddress` en
el router: el domicilio queda en la reactivación (también la del onboarding pendiente) y en el modo
empresa, donde quien activa puede no haber hecho el onboarding. Con `USE_FAKE_AUTH` la recuperación
simulada sigue la misma regla.

El diseño deja «Cambiar» en el teléfono desde el principio y la app lo respeta (Ezequiel,
2026-11-09). La colección publicada decía que el servidor rechaza el SMS mientras el correo no esté
confirmado («Confirme primero su correo electrónico.»), pero `96cfda87`, fusionado en `develop` el
mismo día, acepta los dos códigos en cualquier orden en la recuperación y en los onboarding. Mientras
dev no lo tenga, tocar «Cambiar» del teléfono primero muestra ese error. `05-disponibilidad` no se usa: el envío del código hace las mismas
validaciones y devuelve el motivo.

### Lectura de la cédula

`CedulaReader` viene de `app-demo-captura-cedula`: número más dos de tres señales (encabezado,
nacionalidad, fecha) y sin palabras de otros documentos. También acepta `E-`. `StableCedulaReading`
confirma con tres cuadros seguidos iguales. No se toma ninguna foto: se leen cuadros en memoria.

Después de «Cédula capturada» se pasa a la vista del número, ya escrito y editable: la persona
comprueba que el OCR lo leyó bien y sigue con «Continuar». Lo pidió Ezequiel el 2026-11-06; un dígito
mal leído mandaría a SAIME el documento de otra persona.

El motor es nativo: `TextRecognitionService` sobre el canal `com.dlink.seniat/text_recognition`, con
Apple Vision en iOS y ML Kit (`com.google.mlkit:text-recognition`) en Android. No se usa
`google_mlkit_text_recognition`: la 1.0.0 no compila con el SwiftPM de Flutter 3.47, y la 0.15.0 obliga
a iOS 15.5 y CocoaPods, y deja toda la app en x86_64 en el simulador.

En el simulador no hay cámara: en debug y flavor dev, «Escanear» lee `V-12345678`, como el atajo de la
prueba de vida, y la persona es la de demo.

### Reactivación: «Ya tenía usuario» (2026-11-06)

En SeniatApp 2 la persona natural que ya tenía usuario no inicia sesión con su usuario y su clave
viejos: «Crea o reactiva tu cuenta digital» → «Persona natural» → «Ya tenía usuario» abre
este mismo recorrido en modo `reactivar` (`acceso.tsx` y `recuperar.tsx`). Lo pidió Ezequiel el
2026-11-06, en lugar de la cadena `ob-ex-*` de la fase 3.
Desde el 2026-11-20 se llega con «Entro al portal con mi usuario» en «¿Cómo has usado el SENIAT
hasta hoy?», que reemplazó a esas dos elecciones. **Desde el 2026-11-27 se llega con «Activa tu
cuenta»** (ver `docs/features/onboarding.md`): la cédula abre el proceso y empuja el rostro, sin
intro ni escaneo. Al salir o al terminar, `_leave` vuelve a la cédula; si termina con el usuario,
cierra también la cédula para devolvérselo al login. «Sesión vencida» y el rostro rechazado vuelven a
la cédula (`_isCedula`), igual que «Atrás» en «Tu cuenta» (como el diseño, `nav.atras("activar")`).
La intro de la reactivación solo se abre ya en el modo empresa. «Tu cuenta ya está activa» es `AccountAlreadyActiveScreen`:
«Iniciar sesión» o «Recuperar mis datos de acceso», que abre la recuperación desde cero.

**Fase 3 (2026-11-30, SeniatApp 3).** La reactivación que entra por «Activa tu cuenta» usa el proceso
«Activa tu cuenta» de 5 pasos (`_reactivateProcess`; `_at` traduce la numeración): rostro «Confirma
que eres tú» (1), «Tu cuenta» (`ActivationCaseView` de `core/widgets`, 1), correo (2), teléfono (3),
clave «Crea tu clave nueva» con «Guardar mi clave» (4) y domicilio (5). Desde la fase 4 (B-36) el
orden es correo (2), teléfono (3), domicilio (4) y clave (5): ver abajo. «Tu cuenta» no tiene «Cambiar»: cada contacto se cambia en su paso con «Uso otro correo/
teléfono». El final es «Tu cuenta está activa» (`RecoverDataDoneScreen(activation: true)`), con
«Identidad confirmada», «Correo y teléfono verificados», «Domicilio fiscal confirmado» (solo si se
pidió) y «Clave nueva creada». El onboarding pendiente sin sesión de cierre conserva el recorrido
anterior (`_pendingProcess`, «Reactivación de cuenta», 6 pasos), y «Recuperar mis datos» y el modo
empresa siguen con `RecoveredDataScreen`.

**Fase 4 (2026-11-30).** «Activa tu cuenta» abre con la entrada única (`openActivation`,
`POST /process/entry`, B-34) y no con `open`: el caso `PORTAL_ACCOUNT` deja el ticket del proceso
listo para el rostro, y los demás lo descartan. `open` sigue para la intro de la reactivación, el
modo empresa y `USE_FAKE_AUTH`. Ver `docs/features/onboarding.md`. `process/identity` trae además
`companies` (B-35): «Tu cuenta» y el final las muestran con su estado real, y una identidad repetida
(`companies: null`) conserva las anteriores en `checkIdentity`.

`AccountRecoveryFlow.start(reactivating: true)` lo fija en `AccountRecoveryState.reactivating`, que
`open` conserva. Las pantallas son las mismas; cambia esto:

| Qué | Recuperar | Reactivar |
|---|---|---|
| Proceso del encabezado | «Recuperación de datos» | «Reactivación de cuenta» |
| Intro | «Recupere sus datos de acceso» | «Reactive su cuenta digital», «No necesita su usuario ni su clave anteriores…» |
| Flecha de la intro | Al login | A «¿Cuál es su situación?» |
| Cédula sin cuenta | «Créela desde el inicio de sesión.» y «Volver al inicio de sesión» | «Créela con «Soy nuevo, no tengo cuenta».» y «Volver», a la situación |
| «Ir al inicio» | Al login con el RIF escrito | Al Inicio con la sesión del cierre (desde 2026-11-08). Sin sesión, como la recuperación |

El texto de la cédula sin cuenta es propio: el diseño no trae ese caso. Hasta el 2026-11-08 «Ir al
inicio» volvía al login porque no había servicio que abriera la sesión. Para eso
`LoginScreen.onCreateAccount` pasó a devolver `Future<String?>`, como `onForgotInfo`.

#### Integrada con `/api/onboarding/process` (2026-11-08)

Backend publicó el proceso de inscripción de quien ya tiene RIF y titular en el padrón (merge
`c35debc9` en `develop`, desplegado en dev). La reactivación ya no es simulada fuera de
`USE_FAKE_AUTH`: `AccountRecoveryFlow.usesProcess` es `true` cuando el recorrido es la reactivación
y `reactivationRepositoryProvider` no es `null`. Desde el 2026-11-09 la recuperación también usa un
proceso (`/api/recovery`, arriba); el modo empresa sigue con `SimulatedAccountRecoveryRepository`.

| Pantalla | Llamada | Qué hace la app con la respuesta |
|---|---|---|
| Cédula y captcha | `POST /api/onboarding/process` | Guarda `sessionToken` y `referenceCode` en el notifier (no en el estado). 404 → «No encontramos su cuenta»; 409 «ya completó» → «Su cuenta ya está activa» |
| Rostro | `POST /api/saime/certifications` (HMAC) con la referencia y `operation: ONBOARDING` | El código abre BCS. `_ProcessFaceVerifier` (router) reemplaza al repositorio de la captura |
| Resultado del rostro | `POST /api/onboarding/process/identity`, sondeado | 200 → persona con nombre, RIF y contactos del padrón; 409 → sigue esperando, salvo que traiga `result` `POOR_QUALITY`/`NOT_VERIFIABLE` (desde `f78dec01`, 2026-11-15): entonces la captura ofrece repetir enseguida, sobre la misma transacción (`IdentityPending.retakeResult`, lectura en `core/identity/identity_conflict.dart`); 400 de veredicto → «no fue satisfactoria», y reintentar vuelve a la cédula (captcha nuevo). En `/api/recovery/identity`, 409 `IDENTITY_RECOVERY_CERTIFICATION_ALREADY_USED` (backend, 2026-11-30: la certificación sirve una sola vez) → el mismo rechazo (`IdentityRejected`), que lleva a abrir otra recuperación con captcha y rostro nuevos. La confirmación repetida responde 200 con el nombre guardado, que puede venir `null`: las pantallas ya tienen su texto sin nombre |
| Correo y teléfono | `POST /api/onboarding/contacts/otp` (65 s) y `otp/validate` | Correo primero. Un `verificationId` por canal, con tres intentos desde el 2026-11-24 ([contact-otp-attempts.md](contact-otp-attempts.md)). Contacto vacío en el padrón → se pide uno. El envío espera 65 s, más que el gateway (60 s): en staging la búsqueda del correo en el padrón pasaba de los 20 s por defecto, la app cortaba con «Puede que el código haya llegado» y, sin el `verificationId`, el código que sí llegaba no se podía validar (2026-11-12) |
| Clave nueva | `POST /api/onboarding/process/completion` (35 s) | Devuelve el JWT; el router lo adopta con `AuthNotifier.adoptSession`. **Guarda en el padrón los contactos verificados** (backend 2f167f92, 2026-11-09): la app ya no los reescribe. Hasta el 2026-11-11 lo hacía con `email/me` y `phones/me`; esas rutas se retiraron, respondían 404 y dejaban a la persona trabada en «Crea tu clave nueva». 500 «clave creada sin sesión» → salta al final y vuelve al login |
| Domicilio (antes de la clave, B-36) | `GET` y `PUT /api/onboarding/process/address` con el `sessionToken` (backend `d5fcc6c8`) | `loadAddress` precarga el formulario: el `GET` trae solo códigos y `resolveFiscalAddress` (`core/taxpayer/fiscal_address_codes.dart`) pone los textos con los catálogos; si algo falla, el formulario queda vacío. El `PUT` manda `padronAddressFields` sin `piso` ni `etiquetaPiso` (35 s) y se espera su 200 antes de la clave y del cierre. `ONBOARDING_ADDRESS_*` → `addressRejected` con el texto del servidor (corregir o reintentar el mismo envío, que es inocuo); sesión vencida → la cédula. `addressSaved` evita pedirlo otra vez si el cierre exige otro contacto. Mientras precarga, la ruta muestra «Buscando tu domicilio» (`prefillingAddress`) y el formulario se monta después, ya con el domicilio. Confirmar el mismo domicilio tras el cierre no llama a nada; otro distinto dice que ya quedó guardado y se cambia desde el perfil. Un proceso nuevo (`_adoptTicket`) olvida el domicilio guardado del anterior |
| Biometría y final | — | La huella guarda el token del cierre; «Ir al inicio» hace `go(Routes.home)` |

**El domicilio va con el proceso (fase 4, 2026-11-30).** Antes se escribía con `PUT addresses/me` y
el JWT del cierre, después de la clave: una cuenta sin sesión de cierre se lo saltaba y una cuenta vieja
sin domicilio perdía el celular verificado (4.2). Con B-36 se guarda en el proceso antes de cerrar, así
que la ventana de 48 h de tax-payer, `addressOnHold` y su salida «Ir al inicio de sesión» se borraron.
El onboarding pendiente con sesión guarda el domicilio y cierra al confirmarlo (`_confirmAddress`); el
modo empresa y `USE_FAKE_AUTH` siguen con el domicilio después de la clave, en la cuenta simulada.

Repetir «Guardar clave» tras un fallo posterior (adoptar la sesión o escribir un contacto) no vuelve
a cerrar el proceso: `passwordSaved` lo evita, y la escritura de contactos solo intenta las que faltan.

**Un contacto solo cuenta como confirmado si el servidor lo confirmó (2026-11-11).** El cierre exige
`CORREO_VERIFICADO` y `TELEFONO_VERIFICADO` en `'S'` y, si no, responde 409 «Confirme su correo y su
teléfono antes de crear su clave». Hasta este día la app podía llegar a la clave con un canal
confirmado solo en su estado, por dos caminos:

- **Un segundo código tras uno gastado.** El tercer error (hasta el 2026-11-24, el primero) consume el
  `verificationId`; sin él,
  `_verifyInProcess` daba el código por bueno sin llamar. Ahora responde
  `AccountRecoveryFlow.spentCodeMessage` y la pantalla pide otro con «Reenviar»
  (`needsNewCode`, aviso `otp_new_code_hint`; antes del intento, `otp_attempts_hint`). Solo
  pasa sin código el canal que el envío respondió con `confirmed: true`. Con intentos por delante, o si la validación no
  tuvo respuesta (sin red, 5xx), el mismo código se puede reintentar (`canRetryCode`), como en «Soy
  nuevo».
- **Cambiar un contacto ya confirmado y volver atrás.** Mandar un código a otro destino deja ese
  canal en `'N'` en el servidor. Ahora todo envío con código saca el canal de `verified`, y
  `nextChannel` lo vuelve a pedir antes de la clave.

**Si el cierre igual responde ese 409, la app vuelve a pedir lo que falta** (`RecoveryRejection.contactsPending`,
que reconoce también el texto de `/api/recovery`: «…antes de cambiar la clave»). `savePassword` olvida lo
que creía confirmado y el router vuelve a «Sus datos» y retoma la secuencia. No se consulta
`GET /api/onboarding/process` (el estado): pedir el código responde `confirmed: true`, sin enviar nada
ni gastar el tope, para el canal que el proceso ya tiene confirmado con ese dato, y la secuencia lo
salta. Así sirve igual para `/api/recovery`, que no tiene un `GET` de estado.

**La secuencia no depende de la pantalla que la llama.** `_continueSequence` toma el `GoRouter` y el
`ProviderContainer` antes de esperar la red. Antes usaba el `context` de la pantalla del código, que
`_afterVerified` acababa de cerrar: si el envío del teléfono tardaba más que la transición,
`context.mounted` daba `false` y la persona quedaba en «Sus datos» sin seguir.

**Una sesión vencida vuelve a la cédula (2026-11-11).** El proceso dura 30 minutos desde abrirlo y
ningún paso lo extiende. Vencido, o borrado (en `/api/recovery`, tras un cierre que falló después de
borrar la sesión), cualquier paso responde `sessionExpired`: «Su sesión venció…», «La inscripción no
es válida o ya venció…» o «La recuperación no es válida o ya venció…». El notifier lo anota
(`sessionExpired`) y suelta el token, y el router saca todo hasta la cédula (`scan`, o `card` en el
onboarding pendiente) con el aviso `AccountRecoveryFlow.expiredMessage`: ahí el captcha abre otra.
Antes la app mostraba el error en la pantalla donde estuviera, sin salida a la vista.

**La recuperación tiene las mismas reglas de contactos que el onboarding** (tres intentos por código,
`withSent` baja el canal al cambiar el dato, `confirmed: true` sin envío): todo lo de arriba le aplica
y lo cubren tests en los dos modos. Su cierre, en cambio, borra la sesión antes de escribir la clave:
ver el punto 7 del flujo 3 de `docs/backend-pendientes.md`.

Las dos entradas —«Ya tenía usuario» y el onboarding pendiente— comparten este notifier, así que el
arreglo cubre las dos. Lo cuidan los tests del grupo `reactivation process` de
`account_recovery_flow_notifier_test.dart` y «tras un código errado pide otro y no sigue sin él» en
`account_recovery_routes_test.dart`.

La prueba de vida ya no tiene atajo de emulador. Para probar sin SAIME, el flavor dev trae «Saltar
verificación» en «Confirmación de datos» y sigue a «Hola …»: la reactivación fuerza la identidad con
la cédula (`POST /api/test-support/force-identity-verified`) y, desde el 2026-11-24, «Recuperar mis
datos» la fuerza con su token (`…/force-recovery-identity-verified`). Detalle en
`docs/features/onboarding.md`, «Saltar verificación (solo flavor dev)».

Lo que backend tiene que agregar para la reactivación está en `docs/backend-pendientes.md`, flujo 4.

### El onboarding pendiente es la reactivación (2026-11-11)

Quien inicia sesión con `onboarding: false` —o entra desde el panel de una empresa con su onboarding
pendiente— recorre **este mismo flujo** en modo pendiente (`AccountRecoveryState.pending`,
`AccountRecoveryFlow.startPending`). Reemplaza al camino «Ya tengo usuario» del wizard de onboarding,
que pedía copia de cédula y foto facial sin enviarlas. Decisión de Ezequiel: los dos significan lo
mismo y usan el mismo proceso del servidor.

| Ruta | Pantalla | Diferencia con la reactivación |
|---|---|---|
| `/forgot-info/pending` | `AccountLookupScreen` | Entrada del guard: carga la cuenta con `profile/me` y arranca el modo |
| `/forgot-info` | `RecoverDataIntroScreen(pending: true)` | Texto de cuenta reconocida; la flecha cierra la sesión (`leavePendingOnboarding`) |
| `/forgot-info/card` | `IdentityCardScreen` | Cédula de la sesión fija, en vez de escanearla, y sin captcha. Los rechazos de abrir se ven acá |
| `/forgot-info/password` | — | No existe en este modo: el proceso se cierra sin clave |

**Con la sesión del login, sin captcha ni clave (2026-11-17).** Backend `8c9c4e8d` agregó dos rutas
con JWT (`identity:write`), que la app usa por `PendingOnboardingRepository`
(`ApiPendingOnboardingRepository`, sobre `ReactivationApi`):

| Llamada | Qué hace la app |
|---|---|
| `POST /api/onboarding/process/pending`, cuerpo `{}` | Abre el proceso desde la tarjeta de la cédula (`openWithSession`). La cédula la pone el servidor: es la de la cuenta. Responde lo mismo que la apertura pública. 403 `ONBOARDING_PENDING_NOT_ELIGIBLE` (no es la cuenta personal titular, o entró con `signin-switch`) → `cannotStart` con el texto del servidor, en la tarjeta |
| `POST /api/onboarding/process/pending/completion` `{sessionToken}` (55 s) | Con los dos contactos confirmados, la secuencia cierra el proceso (`closeWithSession`) y sigue al domicilio, sin «Crea tu clave nueva». Guarda los contactos, marca `ONBOARDED` y devuelve `{token}`, que se adopta. 500 `ONBOARDING_PENDING_COMPLETED_SIGN_IN` (completo, sin sesión nueva) → se sigue con la del login. `contactsPending` vuelve a pedir los contactos una sola vez; otro error sale en un aviso en «Sus datos» |

El recorrido queda en cinco pasos (`_pendingWithSessionProcess`): la intro no muestra «Clave» y el
domicilio es el paso 5. Con `USE_FAKE_AUTH` (`pendingOnboardingRepositoryProvider` en `null`) sigue
el recorrido de antes, con captcha y clave, contra el proceso simulado.

Desde la prueba de vida en adelante es idéntico. El cierre adopta la sesión nueva si el servidor la
emite; si no, sigue la del login (`hasSession` queda en `true`). «Ir al inicio» llama a
`finishPendingOnboarding`: marca el onboarding cumplido (marca local y `updateOnboarding`) y va al
Inicio, o vuelve a la empresa por la que entró.

## «Olvidé mi contraseña»

## Rediseño v3 (2026-11-03)

Sigue el `forgot` del prototipo: proceso por pasos con encabezado azul (`ProcessScaffold`), «Paso X
de N» y el botón con flecha justo después de los campos.

«Olvidé mi contraseña» se ajustó el 2026-11-06 a `SeniatApp 2/src/app/v3/grupos/acceso.tsx`
(`RecuperarClave`), con lo acordado en la reunión del 05/11:

- **Encabezado.** «Recuperación de acceso». Desde el Perfil sigue siendo «Cambiar contraseña».
- **Identificación (diseño del 12/11).** «Identificación»: el **usuario del SENIAT**, nunca el RIF
  (Ezequiel, 2026-11-12). Viaja sin espacios en los extremos y con su caja. `identify` todavía pide
  el documento: la app manda el contrato propuesto `{captchaToken, username}` y el paso 1 falla
  hasta que backend lo acepte (flujo 2 de [backend-pendientes.md](../backend-pendientes.md)). Abajo
  va «¿No recuerdas tu usuario? Recuperar mis datos». El captcha, que el diseño no trae,
  aparece solo cuando el backend lo pide ([risk-based-captcha.md](risk-based-captcha.md)).
- **Método.** «¿Dónde recibo el código?» y «Selecciona tu correo o teléfono registrado.». Abajo,
  «¿Ya no tienes ese correo ni ese teléfono? Recuperar mis datos».
- **Código.** «Ingresa el código», «Código enviado a …», «Pega el código» y el rechazo en una
  alerta con el título «Código inválido» (el texto es el del backend, que dice los intentos que
  quedan). Sin botón de verificar: se valida solo y quedan «Reenviar código» y «Cambiar método».
- **Clave nueva.** «Crea tu nueva clave» y «La usarás con tu usuario en la app y en el portal
  web.», sin el recordatorio del RIF. La lista termina en «Las dos claves coinciden».
- **Final.** «Contraseña actualizada» y «Ya puedes iniciar sesión con tu usuario y tu nueva
  clave.», sin credencial. El login recibe el usuario y queda escrito.

### «Recupere la clave de la empresa» (2026-11-06)

Desde «Acceso empresarial» («La empresa ya tiene un usuario creado»), el enlace «¿Olvidó la clave
de la empresa?» abre el mismo flujo con `PasswordRecoveryFlow.start(forCompany: true)` y los textos
de `RecuperarClaveEmpresa` (`SeniatApp 2/src/app/v3/grupos/procesos.tsx`):

- **Identificación (12/11).** «Recupera la clave de la empresa» con el **usuario de la empresa**,
  con el captcha que `identify` exige y el mismo contrato propuesto que la persona. Abajo,
  «¿Olvidó todos los datos de la empresa?» con «Activar mi cuenta como persona natural».
- **Método.** «¿Dónde recibes el código?», «Elige el correo o el teléfono registrados de la
  empresa» y «Ya no tengo acceso a ninguno de los dos», que muestra el mismo aviso.
- **Clave nueva.** «Crea la nueva clave de la empresa», sin bajada. Hasta el 2026-12-04 llevaba la
  razón social (`fullName`) y el RIF propuesto; desde la recuperación sin enumeración el backend
  no dice de quién es la cuenta.
- **Final.** «Clave de la empresa actualizada», «Ya puedes ingresar con el usuario de la empresa y
  la nueva clave.» y «Volver al acceso empresarial», que conserva el usuario escrito.

- **Pasos.** Son 4: identificar, método, código y clave. El resultado y las salidas con error se
  muestran como «Completado».
- **Código.** En las recuperaciones se verifica solo al completar los 6 dígitos (modo proceso de
  `OtpVerificationScreen`). En el alta sigue con el botón «Verificar» hasta su fase.
- **Fuera del diseño, a propósito.** El captcha en la identificación y las reglas de clave del
  endpoint. Todo está en `docs/redesign-v3-backend-gaps.md`.
- **Atrás.** La flecha, el atrás del sistema y el gesto de iOS hacen lo mismo. En la clave nueva
  de «Olvidé mi contraseña» preguntan antes de salir.

## Endpoints que consume

Todos son públicos (`skipAuthFlag`) y sin reintento (`noRetryFlag`): repetir un paso gasta un intento
o manda otro código. Solo el primer paso de cada flujo puede pedir captcha.

### "Recuperar mis datos" — `/api/recovery/*`

Sin JWT; el token de la sesión (30 minutos) viaja en el cuerpo. El rostro va por
`POST /api/saime/certifications` firmado con HMAC, con la referencia que devuelve abrir y
`operation: DATA_RECOVERY`.

> **`operation` es obligatorio desde `a88b08b6`** (backend develop, 2026-11-13): sin él la
> certificación responde 400. El backend lo traduce al código de BCS (`DATA_RECOVERY` →
> `RECUPERAR DATOS`, `ONBOARDING` → `ONBOARDING`). La reactivación y la recuperación comparten
> `ApiReactivationRepository`, así que cada provider le pasa su `CertificationOperation`; el campo
> no tiene valor por defecto para que un proceso nuevo que lo olvide no compile.

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| POST | `/api/recovery/open` | `identificationCode: CI`, `identificationSerial`, `captchaToken` | `sessionToken`, `referenceCode`, `expiresAt`, `nextStep` | Consume el captcha. 404 sin recuperación posible, 409 sin inscripción con identidad, 429 tope |
| POST | `/api/recovery/identity` | `sessionToken` | `fullName?`, `username`, `email?`, `phone?`, `emailVerified`, `phoneVerified` | 409 mientras el SAIME no decide; 400 veredicto negativo o vencido. Desde `1b3b9374` trae `username` y ya no `rif`, y no responde 404 |
| POST | `/api/recovery/contacts/otp` | `sessionToken`, `channel` (`EMAIL`/`SMS`), `destination` | `verificationId?`, `expiresAt?`, `attemptsLeft?`, `confirmed` | En cualquier orden desde `96cfda87`. 1 por minuto, 5 por hora. 65 s de espera, como en la reactivación |
| POST | `/api/recovery/contacts/otp/validate` | `sessionToken`, `verificationId`, `code` | estado (se descarta) | Tres intentos por código: [contact-otp-attempts.md](contact-otp-attempts.md) |
| POST | `/api/recovery/password` | `sessionToken`, `password`, `passwordConfirmation` | `token` | Escribe los contactos, cambia la clave y abre la sesión. 35 s de espera |

### "Olvidé mi contraseña" — `/api/user/password-recovery/*`

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `POST` | `identify` | `{captchaToken, username}` | `{recoveryToken, fullName, maskedEmail, maskedPhone, expiresAt}` | **Sin enumeración (backend, 2026-12-04):** un usuario inexistente o no recuperable (otro rol, sin contacto) recibe el mismo `200` con una sesión señuelo. Ya no hay `404 PASSWORD_RECOVERY_USERNAME_NOT_FOUND` ni `400 PASSWORD_RECOVERY_WITHOUT_CONTACT` en este paso. `fullName` siempre es `null` y la app no lo lee. Un medio puede venir `null` en una sesión real o en un señuelo: no significa nada |
| `POST` | `otp` | `{recoveryToken, channel}` y, en un reenvío, `captchaToken` | `{channel, maskedDestination, expiresAt, attemptsLeft, resendsLeft, resendAvailableAt}` | Repetirlo es el reenvío. 1 envío + 3 reenvíos; 60 s entre envíos. Desde el 2026-11-30 cada envío después del primero correcto de la sesión exige un captcha nuevo, también si cambia de canal; sin él, `400 CAPTCHA_REQUIRED`. Un captcha rechazado no gasta reenvío ni la espera; uno aceptado se gasta aunque el envío falle |
| `POST` | `otp/validate` | `{recoveryToken, channel, code}` | `{passwordResetToken, username, expiresAt}` | Con el canal del **último** envío. 3 intentos por sesión. Al acertar cierra la sesión y emite el permiso. Un señuelo siempre responde `400 PASSWORD_RECOVERY_OTP_INVALID` y al tercer intento `429` |
| `POST` | `password` | `{passwordResetToken, password, passwordConfirmation}` | `{message}` | El permiso vive 5 minutos. Una clave que no cumple no lo gasta. Si hay correo en el padrón y emisor configurado, avisa por correo con `username` |

**Un `200` no prueba nada** (backend, 2026-12-04). Ni el de `identify`, ni los contactos
enmascarados, ni el de `otp`: un señuelo responde igual sin mandar ningún código, y un destino que
el proveedor rechaza ahora también da `200`. Por eso la pantalla del código ofrece
«¿No te llegó el código?» (ver abajo) y la app no tiene ningún mensaje de «usuario no encontrado»
ni de «sin contacto» después de `identify`. `OTP_NOT_AVAILABLE` y `OTP_DELIVERY_ERROR` siguen
existiendo como `503`, iguales para todos.

**En este flujo cada paso exige un estado exacto de la sesión**: con el código validado no se puede
reenviar ni validar otra vez: al acertar el código el `recoveryToken` queda cerrado. Por eso no se
puede retroceder desde la clave nueva (ver «Decisiones de diseño»).

Hasta el 2026-10-28 había un paso `answers` con dos preguntas del padrón entre el código y la clave.
El backend lo quitó; anota que las preguntas personalizadas de la base nueva volverían en una fase
siguiente, y en ese caso `otp/validate` devolvería preguntas en vez del permiso.

El tope de 5 códigos por hora **se comparte** entre los dos flujos, y pedir un código en uno invalida
el vivo del otro en el mismo canal.

### Errores

Los rechazos se reconocen en `data/recovery_rejections.dart`, **primero por `code`**: auth-service
lo manda en todo error desde `b04216b9` (en dev el 2026-11-16), sacado del `MessageKey` de la
excepción. Con `code` se decide solo por el código; uno que la tabla no tiene es un fallo, y su
texto no se lee. Cada código lleva al mismo rechazo que antes producía su texto, así que el cambio
no se ve en pantalla.

Sin `code` (staging y prod sin confirmar el 2026-11-16) se reconoce como antes, por el estado y el
texto de `message`, en minúsculas y sin acentos. Esa lectura se borra cuando los dos ambientes manden
`code` (decisión de Ezequiel, 2026-11-16).

`message` y `code` se leen del cuerpo crudo (`data/recovery_call_guard.dart`), porque
`mapDioException` descarta el `message` de los 5xx, y los 503 del envío y el 500 del cambio de clave
significan cosas distintas.

## Modelo de datos

- **DTO**:
  - `data/dtos/recovery_dtos.dart` (información): `IdentifyRequestDto`, `SecurityQuestionDto`,
    `AnswerDto`, `RecoveryTokenDto`, `OtpRequestDto`, `OtpRequestedDto`, `OtpValidateRequestDto`,
    `RecoveredUserDto` y `CredentialsRequestDto`. `IdentifyResponseDto` y `AnswersRequestDto`, a
    mano.
  - `data/dtos/password_recovery_dtos.dart` (contraseña): `PasswordRecoveryStartedDto`,
    `PasswordCodeSentDto`, `PasswordCodeValidateRequestDto`, `PasswordResetTicketDto` y
    `PasswordChangeRequestDto`. El identify y el envío reutilizan los cuerpos del otro flujo.
- **Entities** (`domain/entities/`):
  - de los dos: `RecoveryMode`, `RecoveryDocument` (+ `RecoveryDocumentType`), `SecurityQuestion`,
    `RecoveryChannel` y `AnswerFormat`;
  - de información: `RecoveryChallenge`, `OtpDelivery` y `RecoveredAccount`;
  - de contraseña: `PasswordRecoveryStart` (token y destinos), `CodeDelivery` (con
    `resendsLeft`) y `PasswordResetTicket` (permiso y usuario).
- **Repositorios**: `RecoveryRepository` y `PasswordRecoveryRepository`, con su implementación
  real y su fake cada uno.
- **Respuesta de cada paso** (`domain/recovery_reply.dart`): `RecoveryReply<T>` con `RecoveryOk`,
  `RecoveryRejected(reason, message)` y `RecoveryFailed(failure)`. Es un sealed propio porque
  `Failure` es sealed en `core` y porque un rechazo conocido no es un fallo. `RecoveryRejection.end`
  dice qué rechazos terminan el flujo. Lo comparten los dos flujos.
- **Errores de red**: `guardRecoveryCall` (`data/recovery_call_guard.dart`), usado por los dos
  repositorios.
- **Reglas sin servidor** (`domain/recovery_rules.dart`):
  - `wireDocumentNumber` le quita guiones y puntos al documento, que viaja con su letra;
  - `isCompanyDocument` detecta los RIF `J`, `G` y `C`;
  - `displayDestination` formatea un celular E.164 como `+58 414-123-4567`. Los destinos
    enmascarados de "Olvidé mi contraseña" (`0414*****34`) se muestran tal cual.

## Estados

Cada flujo tiene su notifier `keepAlive`, sin reintento automático, con `start()` al entrar desde el
login y `reset()` al salir:

- `AccountRecoveryFlow` (`accountRecoveryFlowProvider`, «Recuperar mis datos»): cédula, persona,
  contactos confirmados y cambiados y domicilio (`addressSaved` dice si el proceso ya lo guardó).
- `PasswordRecoveryFlow` (`passwordRecoveryFlowProvider`, contraseña): cuenta de la sesión, token,
  destinos enmascarados, último envío, permiso de cambio y usuario. `reset()` borra el permiso.
  `start(account:)` lo abre desde el Perfil (ver abajo) y `restart()`, el "Comenzar de nuevo" de
  las pantallas finales, empieza otra vez con la misma cuenta.

El paso de identificación (documento, empresa, captcha) es el mismo en los dos y vive en
`RecoveryIdentifyStep`. Cada paso devuelve un `RecoveryOutcome` (`recoveryOutcomeOf`) y el router
decide:

| Resultado | UI | Transiciones |
|---|---|---|
| `RecoveryProceed` | — | `push` a la pantalla siguiente |
| `RecoveryStay(message)` | Banner de error en la misma pantalla; lo escrito se conserva | — |
| `RecoveryStop(end, message)` | Pantalla final (`StepResultScreen.failure`) con el texto del servidor | "Comenzar de nuevo" o "Volver al inicio de sesión" |

| `RecoveryEnd` | Cuándo | Acción |
|---|---|---|
| `expired` | Sesión o permiso vencidos, o intentos agotados | Comenzar de nuevo (vuelve a la identificación, captcha nuevo) |
| `tooManyCodes` | Tope de códigos agotado desde la pantalla de método | Comenzar de nuevo |
| `assistedChannel` | Envío de códigos apagado; 403 al validar; el 500 de bases divergidas; «Ir al canal asistido» desde «¿No te llegó el código?» | Volver al inicio de sesión |

Particularidades de `PasswordRecoveryFlow`:

- **«Sin contacto» ya no es un fin.** Desde el 2026-12-04 `identify` no lo responde. En `otp`,
  `PASSWORD_RECOVERY_WITHOUT_CONTACT` (un canal que la sesión no tiene) se queda en la pantalla,
  porque se puede elegir el otro. Si un ambiente viejo lo mandara en `identify`, también se queda.
- **«¿No te llegó el código?»** (Ezequiel, 2026-12-04), enlace bajo «Reenviar código» y «Cambiar
  método», solo en esta recuperación (`OtpVerificationScreen.onNoCode`). Abre `NoCodeSheet`
  (`presentation/widgets/no_code_sheet.dart`): revisar spam y el usuario escrito y pedir otro con
  «Reenviar código», que se queda en la pantalla porque ahí está la espera de 60 s; «Recuperar mis
  datos», solo para una persona sin sesión, como bajo el método; e «Ir al canal asistido», que
  lleva al fin `assistedChannel` con `RecoveryRoutes.noCodeAssistedMessage`. Es lo que pide backend
  para quien no recibe el código: reenvío y, como salida, el canal asistido.
- **El captcha del reenvío** (backend, 2026-11-30). `sendNeedsCaptcha` es `true` en cuanto hay un
  `delivery`, es decir, desde el primer envío correcto: un envío que falló no deja `delivery` y el
  servidor tampoco lo cuenta. Entonces «Reenviar código» y el pedido por el otro canal abren
  `ResendCaptchaSheet`. La hoja sigue abierta mientras el rechazo sea del captcha (no coincide,
  vencido o ya usado) y se cierra con cualquier otro desenlace, que se muestra en la pantalla de
  abajo. Cerrarla no manda nada (`OtpResendCancelled`). Si el servidor pide el captcha donde la app
  creía que no hacía falta, la hoja se abre igual. El desafío se renueva tras cada envío, salvo el
  `503 CAPTCHA_UNAVAILABLE`, y no enciende `CaptchaGate`, porque no es un captcha por riesgo. El
  botón sigue esperando 60 s desde el último envío: es lo mismo que `resendAvailableAt` (el backend
  lo calcula como ahora + 60 s) y no depende del reloj del teléfono.
- **"Reenviar código"** (`resendCode`) repite el canal del último envío. Con `resendsLeft == 0` no
  llama ni pide captcha, y muestra "Ya pediste todos los códigos de esta recuperación. Usa el último
  que te llegó.".
  Si el servidor responde que se agotaron los códigos —el "máximo de códigos" de la sesión o el tope
  de 5 por hora—, también se queda: el último código sigue valiendo. Desde la pantalla de método,
  los dos son el fin `tooManyCodes`.
- **El 500 "No se pudo completar el cambio de contraseña"**: fin "canal asistido". El padrón ya
  tiene la clave nueva y la base nueva no; reintentar chocaría con "igual a la actual".

## Rutas

Planas (path completo, no anidadas) y públicas con todo su subárbol (`Routes.isPublic`). Viven en
`core/router/recovery_routes.dart`.

**"Olvidé mi contraseña"**

| Ruta | Pantalla |
|---|---|
| `/forgot-password` | `RecoveryIdentifyScreen` |
| `/forgot-password/channel` | `RecoveryChannelScreen` con los destinos enmascarados. Un canal sin destino se ve apagado ("No tienes un celular registrado.") y, si queda uno solo, viene elegido |
| `/forgot-password/code` | `OtpVerificationScreen` |
| `/forgot-password/password` | `RecoveryNewPasswordScreen` sin cuenta y con `StrongPasswordRule`. Volver pide confirmación |
| `/forgot-password/done` | `StepResultScreen` "Contraseña actualizada", que vuelve al login con el usuario escrito |
| `/forgot-password/ended/:end` | `StepResultScreen.failure` del onboarding |

**Vuelta al login.** El login abre la recuperación con `context.push<String>` y la recuperación vuelve
con `popUntil` hasta su raíz y `pop(username)`. Así vuelve al mismo login, que es la raíz. Con un
usuario, el login lo escribe y limpia la clave, pero **no** lo guarda como "Recordar usuario". Los dos
flujos vuelven con el usuario; desde el Perfil, con `null`.

## Decisiones de diseno

- **"Olvidé mi contraseña" es también el "Cambiar clave" del Perfil** (desde el 2026-10-26). El
  router lo arranca con `start(account:)`, el RIF de quien inició sesión, y lo empuja sobre el
  Perfil (las rutas son públicas, el guard las deja pasar con sesión). Con cuenta
  (`fromSession`): el título es "Cambiar contraseña", la identificación trae el documento escrito y
  bloqueado (`RecoveryIdentifyScreen.lockedDocument`) y solo pide el captcha, y las salidas dicen
  "Volver al perfil". Salen igual que al login, con `_finishAtLogin`: lo que queda debajo de la raíz
  es el Perfil. La sesión no se toca: el backend no la cierra al cambiar la clave.
- **Cada enlace usa su flujo del backend** (spec de clave, D1). Comparten pantallas, el paso de
  identificación, `RecoveryReply` y el reconocimiento de errores.
- **Volver con confirmación** (spec de clave, D10). En la clave nueva de "Olvidé mi
  contraseña", la flecha y el botón atrás de Android preguntan "¿Salir de la recuperación?"
  (`confirmRecoveryExit`, con `PopScope`). "Cancelar" deja todo como estaba; "Salir" vuelve al login.
  Retroceder terminaría en "venció": el servidor no admite repetir un paso cumplido. **En iOS el
  deslizamiento hacia atrás queda desactivado** en esa pantalla: Flutter lo apaga con
  `canPop: false`, y para que preguntara haría falta una ruta propia.
- **El atrás del sistema en las pantallas finales hace lo mismo que su botón** (los dos flujos):
  "Contraseña actualizada" vuelve al login, "venció" y "demasiados códigos" empiezan de nuevo, y
  "canal asistido" vuelve al login. Debajo hay un paso ya gastado; volver ahí solo llevaría a
  "venció" y se saltaría la limpieza del flujo.
- **Reales en todos los flavors** (spec de clave, D9). No hay barrera por ambiente. El despliegue en
  apiq y prod no se pudo comprobar desde fuera de Venezuela.
- **Empresas.** Fuera de la clave de la empresa, con un RIF `J`, `G` o `C` la app avisa que van por
  el canal asistido y no gasta el captcha. Es una regla general por la letra, que no revela nada de un RIF concreto.
- **La C.I. va con su letra y sin separadores** (`V26848693`) en los dos flujos, y la pantalla
  la exige. Desde core-backend `3b56aeca` (2026-10-29) el servidor rechaza una C.I. sin letra con
  «La cédula debe comenzar con V o E seguida de hasta 8 dígitos.», y el DTO rechaza guiones y
  puntos (`[A-Za-z0-9]{1,10}`). Antes, con la letra, el padrón no la encontraba.
- **La pantalla del código y las finales son las del onboarding**, compuestas desde el router como
  hace Perfil. `OtpVerificationScreen` recibió `title` y `changeLabel` opcionales.
- **Esqueleto propio** (`RecoveryScaffold`): copia la estructura del onboarding, con el encabezado
  dentro del scroll, porque no se puede importar entre features.
- **El segundo enlace del login es compacto**, como el primero: un `AppTextLink` pide 48 px y haría
  scrollear el login en los teléfonos chicos.

## Fake (`USE_FAKE_AUTH`)

Sin red y con los textos reales del backend en los rechazos.

**`FakePasswordRecoveryRepository`** ("Olvidé mi contraseña")

| Dato | Valor |
|---|---|
| Usuario que recorre todo, con dos destinos | `msalas1985` → `val********@correo.com` / `0414*****67` |
| Usuario con solo correo | `solocorreo` |
| Usuario con solo celular | `solotelefono` |
| Usuario de empresa, con dos destinos | `horizonte01` |
| Usuario cuyo permiso vence al guardar la clave | `permisovencido` |
| Cualquier otro usuario (o un RIF, o `sincontacto`) | Sesión señuelo, como el backend desde el 2026-12-04: `usu********@correo.com` / `0412*****08`, envíos que responden bien y un código que nunca se acepta, ni `123456`. Cuenta para el captcha por riesgo: desde el tercero, sin captcha → `CAPTCHA_REQUIRED` |
| Código | `123456`; otro → "El código es incorrecto. Le quedan 2 intentos.", después "Le queda 1 intento." y al tercero `tooManyAttempts` |
| Usuario que devuelve el código | el mismo que se identificó |
| Envíos | el primero responde `resendsLeft: 3` y cada reenvío resta 1; con 0 → "Ya solicitó el máximo de códigos…". Un reenvío sin captcha → `CAPTCHA_REQUIRED`, como el backend |
| Clave que simula "igual a la actual" | `Abc_1234` |

## Fuera de alcance

- **Renombrar el usuario**: no hay endpoint.
- **"No recuerdo mi correo ni mi teléfono"**: sin código no se llega al final.
- **El flujo viejo por usuario** (`/api/user/questions` + `validate-answers`): solo resetea el
  contador de intentos.
- **"Recuperar acceso" del login del onboarding**: sigue pendiente.
- **Persistir los tokens** entre reinicios: perderlos cuesta un captcha.

## Tests

- `test/features/recovery/data/`: mapeo de los DTO de los dos flujos (destinos `null`, reenvíos,
  orden de las preguntas), reconocimiento de cada rechazo con el texto real del backend, los dos
  repositorios (503 y 500 con mensaje, timeout como "puede haber llegado", 403, `credentials` con la
  cuenta elegida, `passwordConfirmation` igual a `password`, el canal al validar) y los dos fakes.
- `test/features/recovery/domain/`: reglas del documento, empresas, `AnswerFormat`, acentos y
  formato del destino; `RecoveryRejection.end` para todos los valores.
- `test/core/widgets/strong_password_rules_test.dart`: los límites de 8 y 16, cada especial admitido,
  y `@`, `#`, acentos, `ñ` y espacios rechazados.
- `test/features/recovery/presentation/`: los dos notifiers (captcha, recorte, último envío, canal al
  validar, reenvíos agotados, tope desde método y desde reenvío, permiso, bases divergidas, identificar
  otra vez sin heredar los destinos, `start` y `reset` que limpian, la cuenta de la sesión que
  sobrevive a la identificación y a `restart`) y las pantallas (un solo envío por doble toque, canal apagado y preelegido,
  reglas fuertes, documento bloqueado que solo pide el captcha, clave sin cuenta a 320 px y
  160 %, diálogo de salida, máscara de fecha, ocho
  preguntas a 320 px y 160 %).
- `test/core/router/recovery_routes_test.dart`, con la pila real hasta volver al login:
  - información: hasta el login con el usuario, "venció" con reinicio y "Cambiar mi clave";
  - contraseña: del código a la clave nueva y hasta el login con el usuario, reenvíos agotados con
    el último código válido (cada reenvío con su captcha), la hoja del captcha cerrada sin enviar,
    el otro canal después de un envío con captcha, solo correo, permiso vencido con reinicio, volver con confirmación
    desde la clave nueva (flecha y atrás de Android), y la clave repetida;
  - «¿No te llegó el código?» con un usuario que no existe: llega al código con el señuelo, la hoja
    ofrece las dos salidas, «Ir al canal asistido» termina con su mensaje y «Recuperar mis datos»
    abre el otro flujo (`no_code_sheet_test.dart` cubre la hoja sola: sin «Recuperar mis datos», el
    cierre antes de seguir y 320 px al 160 %);
  - los dos: el atrás del sistema en "Contraseña actualizada" y en "venció" hace lo mismo que el
    botón.
- `test/features/recovery/data/identity_recovery_repository_test.dart`: `/api/recovery` con los
  textos de la colección (identidad plana con y sin contactos, 409 al abrir, 403 y 500 del cierre).
- `account_recovery_flow_notifier_test.dart`, grupo `identity recovery process`: el modo recuperación
  abre `/api/recovery` y no la reactivación, el modo empresa sigue simulado y los contactos no se
  escriben otra vez tras el cierre.
- `test/core/router/account_recovery_routes_test.dart`, grupo `recuperación real`: 409 → reactivar,
  404 con el texto neutro, y «ya activa» → recuperar.
- `test/core/router/app_router_test.dart`: "Cambiar clave" desde el Perfil, con el RIF de la sesión
  bloqueado, hasta "Volver al perfil" con la sesión abierta.
- `test/live/recovery_api_live_test.dart` (tag `live`):
  - `identify` de los dos flujos con un captcha sin verificar;
  - los pasos siguientes de "Olvidé mi contraseña" y `credentials` con tokens inventados.

  **Nunca** se pide un código con un token real.
- **No cubre** los recorridos completos contra el servidor real: mandarían un código a un
  contribuyente y le cambiarían la clave.
