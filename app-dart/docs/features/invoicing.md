# Feature: invoicing

La facturación del perfil activo. Maquetada a partir de `FacturasScreen` de
`App SENIAT PN y PJ v3`. Los documentos salen del facturador (hoy el mock local); ver «Capa de datos (A2)» e «Inicio (B1)».

## Qué resuelve

**Está oculta.** El rediseño v3 no trae facturación: el interruptor `FACTURACION` (`AppConfig.invoicingEnabled`,
apagado salvo que el JSON del flavor lo encienda) decide si existe la ruta, y ningún botón lleva a ella.
El inicio sigue el prototipo de facturación de la web (`seniatapp-facturacion`), ver «Inicio (B1)».

El estado «no aplica» de la v10 (perfil que no factura) **ya no existe**; ver «Inicio (B1)».

### Certificado de facturación por QR (prototipo, 11-nov-2026)

La segunda pieza, también detrás de `FACTURACION`. Sigue el Figma de facturación de la web: la web
pide el certificado y muestra un QR (nodo 6297:595); **la app** pide la cédula y la clave de firma
(6297:768 y 6297:990, que en la web eran un teléfono de muestra) y luego la fe de vida; y al enviar,
la web pasa sola a "en revisión" (6297:1226).

El alta usa el **contrato real del core-facturador** (`feature/fase_inicial` desde 2561f83, guía
`docs/GUIA_INTEGRACION_FRONT.md` del core). Lo único que sigue siendo del prototipo es el enlace web
→ app por QR (`solicitudes-app`), que el core no tiene.

1. La web muestra el QR con `seniat://app/certificado?solicitud=<id>`.
2. La cámara del teléfono abre la app con ese enlace. **Solo en `devDebug`** (ver Decisiones). En el
   emulador se simula la lectura con
   `adb shell am start -a android.intent.action.VIEW -d "seniat://app/certificado?solicitud=<id>"`.
3. Sin sesión, el enlace se guarda (`PendingDeepLink`) y la persona llega a él después del login, el
   onboarding y el alta de avisos.
4. `CertificateRequestScreen` lee la solicitud, muestra a nombre de quién es y la recorre en
   **dos pasos: cédula → clave**. La solicitud va sin fe de vida (decisión del 18-nov): sin
   `APACUANA_LIVENESS` (lo normal) no hay tercer paso y «Paso N de M» dice 2. Con la fe de vida
   simulada hay un tercer paso, después del alta.
   **Desde el 30-nov, por pedido de Apacuana, la fe de vida se simula en el core:** al enviar la
   solicitud con la cédula, el core-facturador de dev sube una imagen de prueba como fe de vida
   (`APACUANA_FE_DE_VIDA_SIMULADA=true` en su `deploy/values.yaml`) y el registro del teléfono queda
   con la fe de vida enviada, así que la app no abre ninguna captura. Las builds van sin
   `APACUANA_LIVENESS`.
   1. Foto del frente de la cédula (cámara trasera, `CameraCaptureView`), con vista previa para
      repetirla.
   2. La clave de firma (8 a 64 caracteres, `CertificateKeyRule`, las reglas de `ReglasPin` del core) y la
      casilla de custodia de la llave en el HSM del SENIAT (`aceptaCustodia`, obligatoria; en
      pantalla dice «módulo interno del SENIAT», sin nombrar la infraestructura). "Enviar
      la solicitud" pide la biometría del sistema y llama al alta del core con la cédula y la clave.
      El core completa los datos con el padrón, registra en Apacuana **sin** la fe de vida y responde
      `EN_TRAMITE` con el `customerId`. La web, que consulta cada 3 s, pasa a "en revisión".
   3. (Solo con `APACUANA_LIVENESS=simulated`.) La fe de vida con el `customerId`, por
      `FaceLivenessLauncher`: es el punto donde irá la **SDK de Apacuana**. Mientras la SDK no sea compatible con la app (ver abajo), en `dev` la hace una
      **simulación local** con el mismo flujo de la SDK contra la Apacuana simulada
      (`~/seniat/apacuana-mock`). Las fotos van directo a Apacuana; ni el core ni la pantalla del
      certificado las reciben. En debug se muestra el `customerId` recibido.

## Endpoints que consume

La lista de facturas, ninguno todavía. Contrato previsto: `GET /invoicing?profile=…`.

El certificado por QR. Hoy se prueba contra el **mock local** (`~/seniat/local-mock`), que replica
el alta del core y agrega la solicitud del QR:

| Método | Ruta | Para qué |
|---|---|---|
| `GET` | `/api/v1/certificados/solicitudes-app/{id}` | **Solo del prototipo.** Estado, RIF y titular de la solicitud del QR |
| `POST` | `/api/invoicing/certificate/requests` | **Contrato del core por el gateway.** `multipart/form-data`: `datos` (`application/json`: `{"pin", "pinConfirmacion", "aceptaCustodia"}`, **sin RIF**: sale del token) y el archivo `cedula` (`cedula.jpg`), y nada más (sin `feDeVida`). Responde **202** `EN_TRAMITE` con el `customerId` |

Respuesta del alta (`CertificadoResponse`): `{rif, serie, titular, estado, customerId,
validoDesde, validoHasta, huellaCertificado}`. El RIF viene sin guiones. `GET
/api/invoicing/certificate` repite el `customerId` mientras esté `EN_TRAMITE`, para retomar la SDK.

Errores del alta en `problem+json` con `detail` en español y `codigo`: `PIN_DEBIL`,
`PIN_NO_COINCIDE`, `CUSTODIA_NO_ACEPTADA`, `CERTIFICADO_YA_EXISTE`, `CEDULA_REQUERIDA`,
`RECAUDOS_INCOMPLETOS`, `PROVEEDOR_RECHAZO_SOLICITUD` (Apacuana rechazó, p. ej. la cédula pesa más
de 4 MB), `RIF_INVALIDO`, `NO_AUTORIZADO`, y 502 `PROVEEDOR_CERTIFICADOS_NO_DISPONIBLE`.

**Acceso (18-nov).** El core-facturador está detrás del `api-gateway` de core-backend
(`/api/invoicing/**`, rama `feature/integration_core_facturador`) y la app lo llama con el **mismo
cliente autenticado** del resto (`API_BASE_URL` y token de la sesión): ninguna ruta ni
cuerpo lleva el RIF del emisor, sale del token. Guía del core: `GUIA_INTEGRACION_MOVIL.md`.

Configuración local contra el gateway (`config/dev.json`, ver `config/dev.example.json` y
`~/seniat/Datos/entorno-local/FACTURACION-LOCAL.md`):

| Clave | Valor |
|---|---|
| `API_BASE_URL` | `http://localhost:8080` y `adb reverse tcp:8080 tcp:8080` |
| `USE_FAKE_AUTH` | `false`: se entra con una cuenta sembrada (el JWT lleva el RIF) |
| `FACTURACION` | `true` |
| `APACUANA_LIVENESS` | vacía (2 pasos, sin fe de vida) o `local` (muestra la selfie y la descarta) |
| `HMAC_CLIENT_SECRET_SAIME` | `HMAC_SAIME_INTEGRATION_SECRET` de `core-backend/.env` |

El teléfono necesita **bloqueo de pantalla y una huella o rostro registrados**: ahí vive la llave del
certificado del teléfono, y la biometría se pide también al firmar con la clave. Sin bloqueo de
pantalla la solicitud sale sin CSR (un solo certificado y la factura se firma con
la clave).

Configuración opcional (`config/dev.json`, solo dev). `INVOICING_API_BASE_URL` e `INVOICING_API_KEY`
son **overrides de desarrollo**, por ejemplo para el mock local: con `INVOICING_API_BASE_URL`
puesta, la facturación usa esa base con los mismos interceptors de sesión, y la `X-API-Key` solo si
hay `INVOICING_API_KEY`. Vacías (lo normal), la facturación va por `API_BASE_URL`:

| Clave | Ejemplo | Qué es |
|---|---|---|
| `INVOICING_API_BASE_URL` | `http://localhost:8090` | El mock en la máquina de desarrollo, por `adb reverse tcp:8090 tcp:8090` (sirve igual en el emulador y en un teléfono por USB). `http://10.0.2.2:8090` también vale, solo en el emulador. Vacía, la facturación va por `API_BASE_URL` |
| `INVOICING_API_KEY` | `local-dev` | La llave del mock; opcional. Fuera de `dev` es siempre vacía |
| `APACUANA_LIVENESS` | `simulated` | Enciende la fe de vida simulada. Constante y cruzada con el flavor: fuera de `dev` es `false` y el módulo no entra al binario. Vacía, **no hay paso de fe de vida** (2 pasos) |
| `APACUANA_API_URL` | `http://localhost:8091` | La Apacuana simulada, por `adb reverse tcp:8091 tcp:8091`. Mismas reglas de http que el facturador |
| `APACUANA_API_KEY` / `APACUANA_SECRET_KEY` / `APACUANA_VERIFICATION_ID` | `local-apikey` / `local-secretkey` / `local-verification` | La config que exige la SDK de Apacuana, con valores **locales de prueba** (nunca los del README de pub.dev). Solo en `dev` |

#### Fe de vida real con el SDK de Apacuana (DEMO, 19-nov-2026)

`APACUANA_LIVENESS=sdk` (solo `dev`, constante `AppConfig.sdkLivenessIncluded`) usa `apacuana_flutter`
0.7.1 en `liveness_sdk/apacuana_sdk_face_liveness_launcher.dart`: hace el login de Apacuana con la api-key
para obtener el secret-key del día (o toma `APACUANA_SECRET_KEY`), inicia el SDK con el `customerId` del alta,
crea la sesión y presenta a pantalla completa la página de captura de Apacuana
(`web.onbo.<amb>.apacuana.3dlinkweb.com/register/fl-sdk/<sessionId>`, en un WebView). Config en
`config/local.json` (gitignorado): `APACUANA_LIVENESS=sdk`, `APACUANA_API_URL` (staging,
`https://api.apacuana.pre.3dlinkweb.com`), `APACUANA_API_KEY` y `APACUANA_VERIFICATION_ID`.

**Riesgo aceptado para la DEMO:** el SDK exige la api-key del integrador en el teléfono y Apacuana no ofrece
otra forma por ahora. Por eso no sale de `dev`: fuera de ese flavor el compilador descarta el SDK y su config.

Para que compile con AGP 9 hay dos `dependency_overrides` en `pubspec.yaml` (quitarlos cuando Apacuana publique
una versión compatible):

- `flutter_inappwebview` 6.2.0-beta.3: la estable 6.1.5 usa `getDefaultProguardFile('proguard-android.txt')`,
  que AGP 9 rechaza.
- `face_liveness_detector` → stub vacío en `third_party/face_liveness_detector_stub`: el SDK lo importa pero
  no lo usa, y el real trae AWS Amplify y LiteRT (piden desugaring y duplican el namespace
  `org.tensorflow.lite.support`).

#### Lo que ve el usuario del certificado (26-nov-2026)

Pedido del 26/11/2026 para simplificar la experiencia:

- **Un solo estado.** La pantalla del certificado ya no muestra «Certificado del servidor» y
  «Certificado del teléfono»: muestra **«Estado de la validación del certificado»** con
  `certificateValidationStatus` (`invoicing_certificate_screen.dart`). Activo solo si los dos lo están;
  si cualquiera quedó rechazado, vencido, revocado o con revocación en curso, manda ese; si no, «En
  revisión». La solicitud del servidor corre por detrás.
- **«Verificar identidad».** La fe de vida se presenta como «verificación de identidad» (paso, botones,
  avisos y la observación «Fe de vida» que reenvía el core, con `reviewNoteLabel`). La confirmación con
  huella o rostro al firmar sigue diciendo «biometría».
- **Revocación en singular.** La hoja dice «Revocar el certificado», aunque por dentro se revocan los dos
  registros.
- **Menú de facturación:** Certificado, Mi catálogo, Mi código, Proforma, Factura y Libros. El acceso
  «Certificado» muestra su estado debajo (`certificateStatusLabel(certificateValidationOf(module))`).

#### Revisión del alta: fe de vida del teléfono, datos solicitados y revocación (19/20-nov-2026)

El alta crea **dos registros en Apacuana, cada uno con su `customerId`**: el del certificado de
facturación (servidor) y el del teléfono. Solo el del teléfono lleva fe de vida. `GET
/api/invoicing/certificate` trae `revision` en la raíz y en `dispositivo`:
`{feDeVida: PENDIENTE|ENVIADA|VALIDADA|RECHAZADA|NO_REQUERIDA, datosSolicitados, observaciones: [{tipo: DOCUMENTO|DATO,
nombre, comentario}], revocacionSolicitada}` → `RegistryReview` (entity) y los getters
`pendingLiveness`, `dataRequested`, `notes` y `revocationRequested` de `CertificateEnrollment`.

- **Fe de vida solo del teléfono, con reanudación** (`presentation/liveness/registry_liveness_flow.dart`):
  el registro de facturación electrónica (typeuser 8/9) es de firma electrónica y **no lleva fe de vida**
  (Apacuana, 20-nov-2026; el core lo marca `NO_REQUERIDA` y rechaza su aviso con 422
  `FE_DE_VIDA_NO_REQUERIDA`). Solo la lleva el del teléfono (typeuser 1). La fuente de verdad es el core: el
  flujo abre el SDK con el `customerId` del teléfono si sigue pendiente o rechazada, y solo avisa al core
  (`/liveness`, `uso: DISPOSITIVO`) si salió verificada. Si se corta, al volver a entrar se retoma. Lo usan
  la solicitud (después del 202) y el botón «Completar la fe de vida» de la pantalla del certificado.
- **Datos solicitados** (Apacuana `verificationstatus` 2 «En espera»): la pantalla lista lo que observó
  el operador. Los documentos se corrigen **con nuestro flujo, no con el SDK**: «Enviar otra foto de la
  cédula» → `/correction`. Un dato del padrón (nombre, fecha de nacimiento) se actualiza en el SENIAT y
  luego se reenvía la foto.
- **Revocación de los dos certificados** (`presentation/revocation/`): `CertificateRevoker` es la costura
  del SDK (`getRevocationReasons` y `requestRevocation`, una sesión por `customerId`); la implementación
  real es `liveness_sdk/apacuana_sdk_certificate_revoker.dart` (misma constante `sdkLivenessIncluded`) y
  sin SDK es `UnavailableCertificateRevoker` (botón deshabilitado). `CertificateRevocationFlow` intenta
  los dos registros y, si Apacuana aceptó al menos uno, se lo anota al core (`/revocation`): lo pedido
  no se deshace y no se debe seguir firmando. Si uno falló, la pantalla lo avisa.
  Cada motivo de `/config/api/revocation/reasonsonboarding` llega como `{id, reason}` (staging, 20-nov-2026:
  0 «Sin Especificar», 1 «Compromiso de Clave», 4 «Sustitución», 5 «Cese de operaciones»…); el SDK no lo
  tipa y `revocationReasonsFromSdk` también acepta `code` y `dsc`/`description`/`name`.

#### Fe de vida simulada (temporal, 13-nov-2026)

La SDK `apacuana_sdk_flutter` 0.6.8 no entra en la app: exige versiones viejas de
`permission_handler`, `local_auth` y `flutter_secure_storage`, y su `flutter_inappwebview` no
compila con AGP 9 (análisis en `~/seniat/notas/apacuana-sdk-flutter-analisis-2026-11-12.md`).
Apacuana va a publicar una versión actualizada. Mientras tanto, la simulación sigue su contrato
(`apacuana_sdk_core_dart` 0.3.2) contra la Apacuana simulada:

| Método | Ruta | Para qué |
|---|---|---|
| `POST` | `/services/api/register/init` | `{verificationid, customerid}` → `sessionid` de la SDK (va como Bearer) |
| `POST` | `/services/api/faceliveness/create` | Abre la sesión de captura → `{sessionid}` |
| `POST` | `/mock/amplify/liveness/{sessionid}` | **Solo de la simulación.** Los frames JPEG (`frame1..n`) y los retos (`retos`, JSON `[{reto, superado, ms}]`). En la SDK real esto lo hace AWS Amplify dentro de la web de Apacuana |
| `POST` | `/services/api/faceliveness/validate` | `{sessionid}` → 200 `verified`, 402 `waitingForScan`, 403 `rejected`, 406 `processing`, 408 `expired` |

Cabeceras de la SDK: `apacuana-api-key` y `apacuana-secret-key`. Errores `{success:false, msg,
code}`. La validación se interpreta por el `code` del cuerpo y no por el estado HTTP, porque el
estado solo se lee en `error_mapper.dart` (y ahí un 403 es "sesión expirada").

La captura (`SimulatedLivenessScreen`) usa la cámara frontal y tres retos que detecta **ML Kit
face-detection** en el teléfono (`FaceDetectionChannel.kt`, solo Android): mirar de frente, parpadear
y girar la cabeza. Se envía el cuadro en que se supera cada reto (JPEG reducido en el nativo, sin
pasar por disco); las fotos se sueltan al enviarlas. A los 40 s lo que falte se envía como no
superado, y Apacuana lo rechaza.

**Para quitarla cuando llegue la SDK:** borrar `lib/features/invoicing/liveness_simulated/`,
`FaceDetectionChannel.kt` con su línea en `MainActivity`, la dependencia
`com.google.mlkit:face-detection` del Gradle y las claves `APACUANA_*` que sobren; e implementar
`FaceLivenessLauncher` con la SDK en `face_liveness_provider.dart`. La pantalla del certificado no
cambia.

## Modelo de datos

- Los documentos y el módulo salen de la capa de datos (A2) y el inicio los junta en `InvoicingHome`
  (ver «Inicio (B1)»). La demo anterior (`Invoice`, `InvoicingState`, `formatBolivares`) se borró
  en B1.

Del certificado por QR:

- `CertificateAppRequest` — entity de Dart puro: `id`, `taxId`, `holderName?`, `status`
  (`CertificateAppRequestStatus`) y `sentAt?`.
- `CertificateAppRequestDto` — el JSON del facturador tal cual, escrito a mano; `toEntity()` mapea.
- `CertificateApplication` — lo que manda la app al alta: `idDocument` (la cédula, JPEG en
  memoria), `pin` y `acceptsCustody`.
- `CertificateEnrollment` — el certificado que deja el alta: `taxId`, `status`
  (`CertificateEnrollmentStatus`), `holderName?` y `customerId?`.
- `CertificateEnrollmentDto` — el `CertificadoResponse` del core, escrito a mano.

## Estados

`certificateRequestFlowProvider(id)` es un `AsyncNotifier<CertificateAppRequest>` por solicitud, sin
reintento automático. `apply(application)` confirma la biometría, llama al alta con el RIF de la
solicitud del QR y devuelve `Result<CertificateEnrollment>` (con el `customerId`). Si sale bien, la
solicitud pasa a `inReview` conservando el titular.

El paso (cédula, clave, fe de vida), la foto, la clave y la custodia son estado de la pantalla: no salen
de ella hasta el envío, y la clave y la foto se borran al quedar enviada. La flecha de volver retrocede
un paso sin perder lo hecho, hasta el envío: después el alta ya existe y no se vuelve atrás.

`invoicingHomeProvider` (`InvoicingHomeNotifier`) es un `AsyncNotifier<InvoicingHome>` sin reintento
automático; ver «Inicio (B1)». Las pestañas (Emitidas / Recibidas / Proformas), la búsqueda y la
paginación son estado de pantalla.

## Rutas

| Ruta | Pantalla |
|---|---|
| `/facturas` | `InvoicingScreen`. Solo con `FACTURACION` encendido. Con `?pestana=recibidas` abre en Recibidas (aviso `RECEIVED_INVOICES`) |
| `/certificado?solicitud=<id>` | `CertificateRequestScreen`. Solo con `FACTURACION`; requiere sesión. La abre el enlace del QR |
| `/facturas/nueva` | `InvoiceNewScreen`: `DocumentWizard(proforma: false)`, ver «Factura y proforma nuevas (B3 y B4)». Exige `FACTURACION` y sesión |
| `/facturas/proforma` | `ProformaNewScreen`: `DocumentWizard(proforma: true)`. Exige `FACTURACION` y sesión |
| `/facturas/qr` | `QrReaderScreen`: lector del QR del portal (B2) y del código del cliente (B3 QR). Con `?modo=cliente` solo acepta el código del cliente y devuelve el RIF con `pop`. Exige `FACTURACION` y sesión |
| `/facturas/cobrar?rif=<RIF>` | `QuickChargeScreen`: «Facturar con QR» (B3 QR). Sin `rif` pide escribirlo. Exige `FACTURACION` y sesión |
| `/facturas/mi-codigo` | `MyCodeScreen`: el QR propio para que le facturen (B2), ver «Mi código (B2)». Exige `FACTURACION` y sesión |
| `/facturas/catalogo` | `CatalogScreen`: Mi catálogo, ver «Mi catálogo y alícuota adicional (24-nov-2026)». Exige `FACTURACION` y sesión |
| `/facturas/personalizacion` | `InvoiceCustomizationScreen`: el logo de los documentos, ver «Personalización: logo del emisor (11-dic-2026)». Exige `FACTURACION` y sesión |
| `/factura?proforma=<uuid>` | `InvoiceDocumentScreen(fromQr: true)`: firmar una proforma de la web, ver «Firmar una proforma desde su QR (23-nov-2026)». Exige `FACTURACION` y sesión. Un enlace sin sesión se recuerda (`PendingDeepLink`) |
| `/nota?d=<base64url>` | `NoteQrScreen`: revisar y firmar la nota que armó la web, ver «Firmar una nota desde su QR (24-nov-2026)». Exige `FACTURACION` y sesión. Un enlace sin sesión se recuerda (`PendingDeepLink`) |
| `/despacho?d=<base64url>` | `DispatchQrScreen`: revisar y firmar la orden de entrega o guía de despacho que armó la web, ver «Órdenes de entrega y guías de despacho (B7, 12-dic-2026)». Exige `FACTURACION` y sesión. Un enlace sin sesión se recuerda (`PendingDeepLink`) |
| `/facturas/despachos` | `DispatchesScreen` (B7): órdenes y guías emitidas, con filtros por tipo y estado. Exige `FACTURACION` y sesión |
| `/facturas/despachos/nuevo?tipo=guia|orden[&factura=<id>]` | `DispatchNewScreen` (B7): asistente de dos pasos. El tipo es el inicial (se cambia en el asistente); con `factura`, orden o guía de esa factura (flujo único, 15-dic) |
| `/facturas/despachos/:id` | `DispatchScreen` (B7): detalle, PDF, XML, «Facturar esta orden/guía», «Marcar entregada» (con «Deshacer») y «Anular» |
| `/facturas/documento/:id` | `InvoiceDocumentScreen` (B5): detalle, XML, acuse, notas y «Convertir en factura». Exige `FACTURACION` y sesión |
| `/facturas/documento/:id/nota?tipo=credito|debito` | `NoteScreen` (B6): nota de crédito o de débito, firmada con `SignSheet` (A3). Exige `FACTURACION` y sesión |
| `/facturas/documento/:id/retencion` | `WithholdingScreen`: comprobante de retención de IVA de un documento recibido (factura o nota), ver «Comprobantes de retención de IVA (R4, 08-dic-2026)». Exige `FACTURACION` y sesión |
| `/facturas/retenciones` | `WithholdingBatchScreen`: los documentos recibidos que esperan comprobante. Exige `FACTURACION` y sesión |
| `/facturas/retenciones/comprobante/:id` | `WithholdingVoucherScreen`: un comprobante emitido, para el agente o el proveedor, con PDF y XML. Exige `FACTURACION` y sesión |
| `/facturas/libros` | `InvoicingBooksScreen`: libros de ventas y compras, saldo del mes, Forma 30 y PDF del core (ver «Libros de compra y venta»). Exige `FACTURACION` y sesión |
| `/facturas/certificado` | `InvoicingCertificateScreen`: estado de los dos certificados (servidor y teléfono), «Actualizar estado», «Solicitar el certificado» y «Revocar certificado». Exige `FACTURACION` y sesión. También la abre el enlace de la web `seniat://app/facturas/certificado`; sin sesión se recuerda (`PendingDeepLink`) y sin nada debajo «Volver» va al Inicio |
| `/facturas/contingencia` | `ContingencyScreen`: la lista de las registradas y «Registrar factura en papel» (B11). Exige `FACTURACION` y sesión |
| `/facturas/contingencia/nueva` | `ContingencyNewScreen`: foto, lectura, revisión y firma (B11). Al terminar, «Ver la factura» reemplaza por `/facturas/documento/:id` |

## Lector de QR (B2)

`QrReaderScreen` (`/facturas/qr`) lee con la cámara trasera el QR del portal
(`seniat://app/certificado?rif=<RIF>` o `?solicitud=<id>`). `certificateQrTarget`
(`domain/certificate_qr.dart`) lo traduce a `/certificado?...`, y la ruta hace
`pushReplacement` para que «volver» desde la solicitud regrese a donde se abrió el lector. También
lee el QR de firma de una proforma (`seniat://app/factura?proforma=<id>`, ver «Firmar una proforma desde su
QR»). Un QR que no es de esos tipos muestra un aviso y se sigue leyendo. La lectura va por el canal
`com.dlink.seniat/barcode` (servicio `core/device/qr_scanner_service.dart`), sin paquetes de
Flutter: ML Kit `barcode-scanning` en Android (`BarcodeScanChannel.kt`, cuadros NV21) y Apple
Vision `VNDetectBarcodesRequest` en iOS (`BarcodeScanChannel.swift`, desde el 2026-12-02, cuadros
BGRA con su `bytesPerRow`). Mismo método `scan` y mismos códigos de error (`BARCODE_BAD_FRAME`,
`BARCODE_FAILED`) en las dos. Si el canal no estuviera registrado, la pantalla avisa «Lector no
disponible»; hasta el 2026-12-02 eso era lo que pasaba siempre en iPhone.

## Mi código (B2)

`MyCodeScreen` (`/facturas/mi-codigo`, «Mi código» del inicio) muestra el QR que la persona le
enseña al comercio para que le facture sin dictar sus datos. **No usa backend**: el código se arma
en el teléfono con `invoiceQrCode` (`domain/invoice_qr.dart`) y se dibuja con `VerificationQr`
(corrección M, azul de marca).

- **Formato del QR:** `SENIAT:RIF:` + RIF sin guiones y en mayúsculas (`SENIAT:RIF:V123456789`).
  Solo lleva el RIF; los datos fiscales (nombre, domicilio, correo, si retiene) se consultan al
  leerlo, igual que «Buscar» por RIF. Es el mismo formato del prototipo (`qr.tsx`).
- **Lectura:** `rifFromInvoiceQr` devuelve el RIF de un texto de QR. Acepta el prefijo sin
  distinguir mayúsculas y también un RIF suelto (`J-00000002-2`); da `null` con cualquier otra cosa,
  incluido el QR del certificado `seniat://app/certificado?...`. Lo usa el lector (ver «Escanear el
  código del cliente (B3 QR)»).
- **Qué muestra:** encabezado «Mi código para facturas» / «Muéstralo cuando te vayan a facturar.»,
  una tarjeta blanca con el QR, el nombre en negrita y `RIF <RIF sin guiones>`, y dos filas:
  «Sube el brillo si cuesta leerlo» y «Solo lleva el RIF».
- **De quién es el código:** la cuenta de facturación activa (`invoicingAccountProvider`). Si la
  sesión conoce más de una cuenta (el origen de un cambio de perfil, la persona natural y las
  empresas de `sessionLinksProvider`), aparece «Cambiar» y una hoja «¿Qué código quieres mostrar?»
  con «Persona natural» y «Tus empresas». Elegir ahí solo cambia el QR de la pantalla: **no** hace
  `signin-switch` ni cambia el perfil activo. La lista sale de lo que la sesión ya tiene; no hay
  llamadas nuevas.
- **Tests:** `invoice_qr_test.dart` (formato y lectura), `my_code_screen_test.dart` (nombre, RIF, datos
  del QR, filas, hoja de cambio y grupo `responsive`) y `invoicing_screen_test.dart` (el acceso).

## Decisiones de diseño

**Solo depende de `FACTURACION`, no de `USE_FAKE_AUTH` (pendiente de confirmar con Ezequiel).**
En `dev`, el 2026-11-23 (commit 2f6ce5db) la ruta `/facturas` pasó a exigir también `USE_FAKE_AUTH`
porque la facturación era de demostración y no tenía backend. Esta rama ya la conecta al
core-facturador por el api-gateway, así que al unir `dev` se dejó solo `FACTURACION`
(`AppConfig.invoicingEnabled`) para las rutas de `InvoicingRoutes.build()` y la del certificado.

### Certificado por QR

**El enlace `seniat://` y el http solo existen en `devDebug`.** Viven en
`android/app/src/devDebug/` (manifest y `res/xml/dev_network_security_config.xml`), así que no
llegan a staging, a prod ni al release de dev. Un esquema propio lo puede registrar cualquier app
instalada; antes de llevar el flujo a otro flavor hay que decidir App Links verificados (`https`,
con `assetlinks.json`) y su par en iOS (Universal Links), que hoy no está. El http queda limitado a
`10.0.2.2`, `localhost` y `127.0.0.1`, y `AppConfig.invoicingApiBaseUrlProblem` rechaza al arrancar
cualquier otra URL http.

**La clave sigue las reglas del core, no las del Figma.** Desde core-facturador ce460ee (17-nov) el
secreto de firma es una clave alfanumérica, ya no un PIN numérico (`ReglasPin.esFuerte`): de 8 a 64
caracteres, solo ASCII imprimible sin espacios (`^[!-~]+$`: letras sin acento, números y cualquier
símbolo), con una mayúscula, una minúscula, un número y un símbolo, sin tres iguales seguidos (`aaa`)
ni cuatro en serie (`1234`, `abcd`). Desde el 14-dic-2026 el símbolo es cualquier ASCII imprimible que
no sea letra ni número (`` [!-/:-@\[-`{-~] ``, la misma regla de la clave de ingreso), no solo `# $ * !`:
QA no pudo usar un punto, y el core y la web cambiaron igual. La ñ, los acentos, los espacios y lo
que no es ASCII (como €) siguen fuera; el core los rechaza con `PIN_DEBIL`. Al firmar, el core acepta cualquier texto de hasta 64 caracteres, así que un
PIN numérico viejo sigue firmando y el campo de firma no filtra nada. El JSON conserva `pin` y
`pinConfirmacion`. La clave viaja al core, que la guarda solo como huella (Argon2id) y protege con ella
la llave que el SENIAT custodia en su HSM: la llave no vive en el teléfono.

**La fe de vida no pasa por el core.** La captura la SDK de Apacuana (hoy, la simulación) con el
`customerId` y la manda directo a Apacuana. `FaceLivenessLauncher` recibe un `BuildContext` porque,
igual que la SDK, presenta su propia pantalla. Un rechazo, una sesión vencida o un fallo de red se
explican en el paso y se puede repetir con una sesión nueva; cancelar deja el paso como estaba. Si la
persona cierra la app antes de terminar, el core devuelve el mismo `customerId` en
`GET /certificados/{rif}`; retomar la fe de vida desde ahí queda pendiente.

**ML Kit face-detection, aprobado el 13-nov.** Es de la misma familia que `text-recognition`, que
ya estaba; el modelo va dentro de la app. Da la probabilidad de ojos abiertos y el giro de la
cabeza, que es lo que permite los retos. Se descartó `android.media.FaceDetector` (sin
dependencias, pero solo dice si hay un rostro).

**La SDK de Apacuana exige llaves en el cliente** (`apiKey`, `secretKey`). Choca con la regla de
cero secretos en la app; está pedido a Apacuana una forma de iniciar la fe de vida sin `secretKey`.
Hoy solo hay valores locales de prueba, y solo en `dev`.

**La foto de la cédula no queda en el teléfono.** El plugin `camera` escribe cada foto en la caché
de la app y no la borra; `PlatformCameraFacade.takePicture` la borra después de leerla.

**La biometría es la del sistema (`BiometricService`).** En la demo (`demoHelpersEnabledProvider`,
detrás de `AppConfig.demoCodeIncluded`) un emulador sin huella registrada puede seguir; fuera de la
demo, sin biometría no se envía.

**El id del QR se valida antes de llamar** (`[A-Za-z0-9-]{1,64}`) y viaja codificado: el enlace lo
puede armar cualquiera.

**El `detail` del facturador se usa como mensaje.** `mapDioException` solo lee `message` porque el
`detail` del gateway viene en inglés; el del facturador viene en español y dice lo que pasó.

**La cédula, la custodia y la fe de vida no están en el Figma.** Las pidió Teo (audios del 11-nov
y mensaje del 12-nov) y las exige el core. Se adaptaron al lenguaje de la pantalla de la clave y quedan
anotadas para revisarlas con Daniel. El orden —cédula, clave, fe de vida— es el suyo: el alta necesita
la cédula y la clave, y la fe de vida necesita el `customerId` que devuelve el alta.

**La foto de la cédula se toma con `CameraCaptureView`, sin paquetes nuevos.** Es la vista de cámara
que ya estaba en `core/widgets`, con la cámara de `cameraFacadeFactoryProvider` (en los tests,
`FakeCameraFacade`). No pasa por OCR: el ente certificador necesita la imagen, no el número. Se toma
en `ResolutionPreset.high` (720p), muy por debajo del tope de Apacuana para la cédula (4 MB). No se
guarda en el teléfono.

**Textos en tú, como el Figma.** El resto de la app trata de usted; queda anotado para revisarlo con
diseño.

**Quién pide no se verifica todavía.** Con la llave de servicio, cualquiera con el enlace podría pedir
el certificado del RIF del QR. El core lo resuelve con el `api-gateway` y el JWT del contribuyente
(el emisor saldrá del token), que la guía marca como por definir.

## Fuera de alcance

Todo el resto del módulo, que quedó para una segunda tanda: nueva factura, detalle, verificación y
nota de crédito. Tampoco hay emisión real ni transmisión. Del certificado: el lector de QR dentro de
la app (no hace falta: lo abre la cámara del sistema), App Links / Universal Links, la SDK de
Apacuana (hoy la fe de vida es la simulación local), la simulación en iOS, retomar la fe de vida
con el `customerId`,
el acceso por el `api-gateway` con JWT, y persona jurídica.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/invoicing/domain/invoicing_home_logic_test.dart` | Resumen del mes (mes en curso, respaldo al último mes, nota de crédito que resta, proformas fuera, borde de Caracas), `countLabel`, búsqueda sin acentos y orden por entrada, y la etiqueta de retención |
| `test/features/invoicing/presentation/invoicing_notifier_test.dart` | RIF de la sesión o del perfil de empresa, la retención que falla sin romper la pantalla, el fallo de documentos o módulo, y el perfil sin identidad |
| `test/features/invoicing/presentation/invoicing_screen_test.dart` | Resumen, avisos del certificado, accesos y su deshabilitado, pestañas con etiquetas de retención, búsqueda, paginación, vacíos, error con reintento, y 320px al 160% con la barra de navegación |
| `test/features/invoicing/presentation/document_wizard_test.dart` | Factura general o personalizada (RIF `-1` y `clienteGeneral`), cliente sin correo ni teléfono, domicilio fiscal obligatorio y precargado solo del cliente jurídico (08-dic), cantidad con − y + a la altura del precio, «Cobrar» con el total, la hoja de cobro (forma, condición, resumen, aviso y firma), divisas sin tasa, pago mixto (IGTF solo de la parte en divisas, monto que cubre el total), el cambio factura ↔ proforma, la revisión de la proforma y 320px al 160 % en cada paso y en la hoja |
| `test/features/invoicing/data/certificate_request_repository_impl_test.dart` | El mapeo de la solicitud del QR y del `CertificadoResponse` (estados y `customerId`), el multipart del alta (`datos` con rif, clave, confirmación y custodia, y el archivo `cedula`), el id armado a mano que no llega al servidor, el `detail` del core como mensaje (`PIN_DEBIL`), y la build sin URL |
| `test/features/invoicing/presentation/certificate_request_notifier_test.dart` | Leer la solicitud, pedir el certificado del RIF del QR con biometría y recibir el `customerId`, biometría fallida o ausente, el atajo de la demo, y el rechazo del core que no mueve la solicitud |
| `test/features/invoicing/presentation/certificate_request_screen_test.dart` | El orden cédula → clave → fe de vida, lo que se envía (cédula, clave, custodia), el botón según las reglas de la clave y la custodia, la clave con letras y símbolos hasta 64, volver sin perder la foto, el rechazo del core que se descarta al editar, la fe de vida que termina (con el `customerId`), rechazada y repetida, cancelada y no disponible, el `customerId` en debug, sin permiso de cámara, la solicitud ya enviada, el QR inexistente y 320px al 160% en cada paso |
| `test/features/invoicing/liveness_simulated/liveness_challenges_test.dart` | Los tres retos en orden con su cuadro, perder el rostro reinicia la mirada de frente, dos personas o un rostro lejano no cuentan, y el tiempo vencido deja los retos sin superar |
| `test/features/invoicing/liveness_simulated/apacuana_liveness_client_test.dart` | `register/init` + `faceliveness/create` con el Bearer, el `msg` de Apacuana como mensaje, el multipart de frames y retos, y la traducción de `validate` (200, 402, 406, 403, 408 y otro error) |
| `test/features/invoicing/liveness_simulated/simulated_liveness_screen_test.dart` | La captura completa entrega tres fotos y los resultados y para la cámara, `discard` suelta las fotos, cancelar, sin permiso de cámara, el tiempo vencido y 320px al 160% |
| `test/features/invoicing/presentation/certificate_request_rif_test.dart` | El QR con `rif` (con y sin guiones) abre el paso 1 sin ninguna llamada de red, el RIF de otra cuenta, el RIF mal formado y el enlace pendiente con `rif` |
| `test/features/invoicing/presentation/certificate_request_local_liveness_test.dart` | Con la fe de vida local: orden cédula → clave → fe de vida, un solo envío con la foto, y la cédula de 4 MB o más |
| `test/features/invoicing/liveness_simulated/local_face_liveness_launcher_test.dart` | La fe de vida local devuelve el cuadro frontal en JPEG, sin red, y rechaza si fallan los retos |
| `test/features/invoicing/presentation/invoicing_certificate_screen_test.dart` | EN_TRAMITE: «Actualizar estado» sincroniza el RIF de la sesión y pasa a ACTIVO; sin certificado: «Escanear código» |
| `test/features/invoicing/domain/note_signing_test.dart` | El texto que firma el teléfono para una nota coincide con los vectores del core (`IntencionNotaTest.VECTOR` y `VECTOR_CON_TIPO`), la línea `tipoAjuste` solo va con tipo, cambia con cualquier dato, recorta la descripción a 250 y escribe los precios sin ceros sobrantes |
| `test/features/invoicing/domain/withholding_logic_test.dart` | Texto que firma el teléfono, porcentajes por tipo, mensajes por estado y por código, agente según el core, orden de pendientes, cruces, nombres de archivo y datos del comprobante |
| `test/features/invoicing/data/withholding_api_test.dart` | Mapeo de estados y comprobantes (nota como ajuste, tipo desconocido, Nº de control propio, `qrUrl`, `rangoControl` y `leyendas`, también nulos o ausentes), rutas, `rol`, cuerpo de la emisión (`porcentaje`, `pin`/`firmaDispositivo`) y `Idempotency-Key`, códigos de error, TXT con nombre del core o propio, error en bytes y mes inválido |
| `test/features/invoicing/data/withholding_pdf_test.dart` | El PDF del comprobante (factura, nota y comprobante viejo) se arma en una hoja apaisada; sin `qrUrl` no hay QR; título y columnas del ejemplo oficial; encabezado con el Nº de control propio («—» si falta); filas por alícuota, el documento en la columna de su tipo y totales; pie del core o, sin leyendas, la Providencia SNAT/2026/00093 |
| `test/features/invoicing/presentation/withholding_notifier_test.dart` | Carga, comprobante ya emitido, no agente, documento sin estado, emitir con clave y con el teléfono (texto firmado), llave de idempotencia por porcentaje, `FACTURA_SIN_RETENCION` y el lote |
| `test/features/invoicing/presentation/withholding_screens_test.dart` | Firmar y subir a 100, nota sin porcentaje, `ESPERA_FACTURA`, sin certificado, no agente, el PDF en pantalla (`InvoicePdfView.withholding`) con PDF y XML, el lote y 320px al 160 % |
| `test/features/invoicing/data/books_api_test.dart` | (R4) Libro de compras del core con la retención por asiento y la ruta propuesta |
| `test/features/invoicing/data/books_api_test.dart` | (B8, 11/12) La adicional con `alicuotaEtiqueta` y su IVA en dos partes (y derivada sin el desglose), débito, retenido, `forma30` y créditos deducibles con los ejemplos Bruno 26 y 33; PDF con `Accept`, ruta por libro, nombre del adjunto o propio, 422 en bytes y mes inválido |
| `test/features/invoicing/domain/books_logic_test.dart` | Saldo del mes contra el core (a pagar, retenciones que sobran, crédito a favor, sin compras), alícuotas visibles e IVA partido de la Forma 30, textos del asiento y Excel con el comprobante |
| `test/features/invoicing/presentation/books_screen_test.dart` | Con los libros del core: saldo sin cierre ni meses anteriores, adicional 16 % + 15 %, comprobante con fecha, Forma 30 por comprador, PDF del core y su error, y 320px al 160 % |
| `test/core/widgets/certificate_key_rules_test.dart` | Las reglas de la clave del core: largo, mayúscula, minúscula, número, símbolo, repeticiones y series (y lo que no lo es: un símbolo o un cambio de letra a número corta la serie), y los caracteres admitidos |
| `test/core/router/pending_deep_link_test.dart` | El enlace guardado sin sesión y la URL http solo en dev hacia la máquina de desarrollo |

## Demo local contra el core-facturador (18-nov-2026)

La solicitud va sin fe de vida (decisión del 18-nov). Solo para la DEMO (`APACUANA_LIVENESS=local`)
la fe de vida se toma con la cámara del teléfono y **se descarta**: la foto no se guarda en el
estado de la pantalla ni en disco, y el POST lleva solo `datos` y `cedula`. Se reemplaza por el SDK
de Apacuana y se borra con `liveness_simulated/`.

Claves de `config/dev.json` (local, no versionado):

| Clave | Valor |
|---|---|
| `FACTURACION` | `true` |
| `API_BASE_URL` | `http://localhost:8080` (el gateway) y `adb reverse tcp:8080 tcp:8080` |
| `APACUANA_LIVENESS` | `local` (sin Apacuana ni red; la foto se descarta; `simulated` sigue siendo la fe de vida contra apacuana-mock) |
| `USE_FAKE_AUTH` | `false`, con el `API_BASE_URL` real del login: el RIF de la sesión tiene que ser el de la web |

- **QR con RIF.** La web muestra `seniat://app/certificado?rif=V123456789` (RIF sin guiones, en
  mayúsculas) y no consulta ningún servidor. La app no hace ninguna llamada de red al abrirlo:
  arma la solicitud en local, y solo si el RIF del QR es el de la sesión. Si es otro, muestra
  «Este código es de otra cuenta (RIF ...)»; si no tiene la forma `[VEJGPC]` + 9 dígitos, «El
  código QR no es válido». Temporal hasta que el core guarde la solicitud del QR (borrador del
  contrato). `?solicitud=<id>` (mock local) sigue igual. `CertificateRequestFlow` distingue ambos por
  la clave de la familia (`rif:<RIF>`; un id real nunca lleva `:`).
- **Fe de vida local.** `LocalFaceLivenessLauncher` (`APACUANA_LIVENESS=local`, solo `dev`) reutiliza
  la captura simulada (cámara frontal y retos de ML Kit), no tiene cliente HTTP y devuelve el cuadro
  frontal que solo comprueba que hubo captura; ningún cuadro se devuelve ni se escribe en disco. El
  orden de la pantalla es **cédula → clave → fe de vida → enviar** («Paso N de 3», un solo `POST`)
  y la solicitud va sin fe de vida (decisión del 18-nov): solo `datos` y `cedula`. Con la
  simulación o la SDK el orden sigue siendo el de arriba (alta tras la clave y fe de vida después,
  con el `customerId`). En `dev` el paso lleva la nota «Demo: la fe de vida se toma con la cámara y
  se descarta; la solicitud va sin ella».
- **Cédula.** Se rechaza en la captura si pesa 4 MB o más (tope del core): sin un paquete que
  recomprima JPEG, se pide tomarla de nuevo.
- **Estado del certificado.** `InvoicingCertificateScreen` lee `modulo-facturacion`
  (`CertificateModule`): sin certificado, rechazado, vencido o revocado pide el certificado desde la
  web y ofrece «Escanear código» (abre el lector); en trámite, «Actualizar estado» llama a `POST
  /api/invoicing/certificate/sync` y vuelve a leer el módulo; activo muestra la serie y la
  vigencia. «Revocar certificado» revoca los dos con el SDK (ver «Revisión del alta»); sin SDK se ve deshabilitado («Disponible próximamente»).
- **Lo que se ve deshabilitado** (gris, no oculto) en el inicio de Facturación: Factura, Proforma y
  Mi código (sus pantallas siguen siendo `InvoicingPendingView`), con «Próximamente». Libros está
  activo desde el 30-nov (conectado al libro de ventas del core; ya no existe `INVOICING_BACKEND`).
  Certificado, Mi código (B2, ya con pantalla real), Emitidas/Recibidas y el QR del encabezado
  siguen activos. Contingencia no tiene
  acceso en el inicio hoy; su ruta sigue registrada.

## Capa de datos (A2)

Lectura de los documentos fiscales y del módulo de facturación contra el facturador (hoy el mock
local). Contrato: `core-facturador/docs/GUIA_INTEGRACION_FRONT.md` §2, §3, §6 y §7. La demo
anterior (`InvoicingRepository`, `InvoicingDemoSource`) se borró en B1: el inicio ya usa esta capa.

| Método | Ruta | Para qué |
|---|---|---|
| `GET` | `/api/invoicing/module` | Estado del certificado y `accionesDisponibles` |
| `GET` | `/api/invoicing/certificate` | El certificado (activo o en trámite) |
| `POST` | `/api/invoicing/certificate/sync` | Sincroniza el estado con el ente certificador |
| `POST` | `/api/invoicing/certificate/liveness` | `{"uso": "SERVIDOR"\|"DISPOSITIVO"}`: la app terminó con el SDK la fe de vida de ese registro. Devuelve el certificado |
| `POST` | `/api/invoicing/certificate/correction` | Multipart `cedula`: responde a «datos solicitados» reenviando los dos registros a Apacuana (mismos `customerId`). 202. Sin reintento automático |
| `POST` | `/api/invoicing/certificate/revocation` | `{"motivo"}`: la app ya pidió con el SDK la revocación de los dos registros. El core queda en `REVOCACION_SOLICITADA` (no deja firmar) hasta que Apacuana la confirma. 202 |
| `GET` | `/api/invoicing/documents?rol=EMITIDOS` o `?rol=RECIBIDOS` (+ `tipo`) | Lista de emitidos o recibidos; responde un arreglo |
| `GET` | `/api/invoicing/documents/{id}` | Documento completo |
| `GET` | `/api/invoicing/documents/{id}/xml` y `/acknowledgement` | XML firmado y acuse de recibo |
| `GET` | `/api/taxpayers/billing-parties/{rif}` | tax-payer: datos de facturación de un contribuyente (RIF sin guiones); nombre `namePrefix != null ? "$namePrefix $name" : name` |

El RIF del emisor sale del token en todas. Las proformas, facturas y notas (`/api/invoicing/proformas`,
`.../invoices/{id}/credit-notes|debit-notes`) aún no tienen pantalla en la app.

- **Entities** (`domain/entities/`): `FiscalDocument` (con `FiscalParty`, `FiscalDocumentLine`,
  `FiscalDocumentTotals`, `FiscalDocumentReference`, `FiscalDocumentSignature`) e `InvoicingModule`.
  Escritas a mano por las colecciones. Los enums de tipo, estado y acción traen `fromCode`: un
  estado desconocido da `unknown` y una acción desconocida se descarta; nunca lanzan.
- **El front no decide los botones**: pinta `accionesDisponibles` (`InvoicingModule.actions`).
- **Dinero en céntimos (`int`)**: el core manda números con dos decimales (HALF_UP ya aplicado).
  Se convierte con `(valor * 100).round()`; truncar daría un céntimo de menos (218.37 * 100 =
  21836.999...). `formatCents` da `Bs. 1.419,40`.
- **RIF**: se acepta con o sin guiones, se recorta y se pasa a mayúsculas; sin guiones debe cumplir
  `^[VEJPGC]\d{9}$` o el repositorio devuelve `ValidationFailure` **sin llamar al servidor**. El
  mock devuelve los RIF de las partes con guiones y se conservan como llegan. El id de documento
  debe cumplir `^[A-Za-z0-9-]{1,64}$`.
- **Errores**: el facturador responde `problem+json` con `detail` (español, para el usuario) y
  `codigo` (estable); tax-payer responde `{message, code, ...}`. `facturadorFailure` parte del
  failure común (que ya lee `message` y `code`) y toma `detail` y `codigo` cuando vienen.
  Un cuerpo mal formado (campo ausente) es `UnknownFailure`.
- **Cliente compartido**: `invoicingDioProvider` es el cliente autenticado de la app (`dioProvider`:
  `API_BASE_URL` y Bearer); lo usan los repositorios de documentos, certificado, libros y
  contingencia. Solo en `dev`, con `INVOICING_API_BASE_URL`, es otro cliente con la misma sesión y
  `X-API-Key` si hay `INVOICING_API_KEY`. Ya no hay repositorios `Unconfigured...`: `API_BASE_URL`
  nunca está vacía fuera de los tests.
- Los documentos de un `tipo` que la app no conoce se descartan al listar; en el detalle son `UnknownFailure`.
- **RIF de dev:** la sesión falsa (`V000000010`, empresa `J000000022`) no tiene datos en el mock; los
  datos son de Mariana (`V123456789`). A1 siembra esos RIF.

Además (B1): `FiscalDocument.contingency` (`FiscalDocumentContingency`: `paperDate` y `registeredAt`,
la clave `contingencia` del facturador; ausente o `null` da `null`), y
el estado de retención de cada documento recibido, que desde el 08-dic sale de
`WithholdingRepository.documentStates()` (ver «Comprobantes de retención de IVA (R4)»; el
contrato del prototipo `GET /api/v1/retenciones/facturas` no existe en el core y se quitó).
`caracasDate`, `formatShortDate` y `formatCentsDigits` viven junto a
`formatCents` en `fiscal_document.dart`.

## Inicio (B1)

`/facturas` (`InvoicingScreen`, «Tus facturas»), fiel a las capturas 000 y 006 del prototipo web
(`seniatapp-facturacion`, `pantallas/Inicio.tsx`). Es una ruta empujada sin barra inferior, así que
la lista va dentro de `SafeArea(top: false)`.

**Qué muestra**, de arriba abajo: encabezado compacto (volver, «Facturación» sobre el nombre del
titular y un «+» redondo solo con `module.canIssue`), «Tus facturas» y `RIF J000000011`, el aviso del
certificado si no está activo, el resumen del mes, «Facturar con QR» (solo si puede emitir), cinco
accesos (Factura, Proforma, Libros, Certificado, Mi código), y «Documentos» con Emitidas / Recibidas /
Proformas, buscador, lista de 15 en 15 («Ver N más») y los vacíos por pestaña.

**De dónde salen los datos.** `InvoicingHomeNotifier` observa `activeProfileProvider` y
`sessionTaxpayerProvider` (un cambio de identidad recarga) y carga en paralelo el módulo, los emitidos,
los recibidos y el estado de las retenciones. Perfil personal: el RIF de la sesión (sin identidad,
error «No pudimos identificar tu RIF. Vuelve a iniciar sesión.»); perfil de empresa: el RIF elegido.
Las proformas son los emitidos de tipo `proforma`. **Las retenciones son secundarias**: cualquier
fallo (incluido `NO_ES_AGENTE_RETENCION`) deja el mapa vacío y no es un error de la pantalla; fallar
el módulo, los emitidos o los recibidos sí lo es (mensaje del fallo y «Reintentar»).

**Hora de Caracas.** Las fechas de las filas y el mes del resumen se calculan en UTC-4 sin horario de
verano (`caracasDate`), sin importar la zona del teléfono: una factura de las 22:00 del 31 de octubre
no salta a noviembre. El resumen usa el mes en curso; si no tiene facturas, el último mes con
facturas y la nota «Este mes aún no has emitido facturas.». La nota de crédito resta del total y del
IVA, la anulada sigue contando (la nota de la anulación la compensa) y las proformas no cuentan.

**Orden y búsqueda.** Por momento de entrada, el más reciente primero: una contingencia entra cuando
se registra (`registeredAt`), no con la fecha del papel. La búsqueda ignora acentos y mayúsculas, y
mira número, número de control, nombre y RIF (con y sin guiones) de la otra parte: el emisor en
Recibidas, el receptor en las demás. Cambiar de pestaña borra la búsqueda y vuelve a 15.

**Montos.** «Bs.» chico y gris delante de las cifras, `−` antes de «Bs.» en un negativo y
tachado y gris en una anulada (`BolivaresAmount`).

**Etiquetas de la fila.** Tipo (nota de crédito, nota de débito, proforma), «Contingencia», «Anulada»,
estado de la proforma (Enviada, Facturada, Vencida) y, solo en Recibidas y solo en facturas no
anuladas, «Retención pendiente» o «Retención emitida».

**Qué abre cada acceso.** «Factura» y el «+»: `/facturas/nueva`; «Proforma»: `/facturas/proforma`;
«Facturar con QR»: `/facturas/qr`; «Libros»: `/facturas/libros` (solo con `VER_EMITIDAS`);
«Certificado» y el botón del aviso: `/facturas/certificado`; «Mi código»: `/facturas/mi-codigo`;
una fila: `/facturas/documento/:id`. Factura y Proforma se atenúan sin `CREAR_PROFORMA`. La pantalla no
navega: recibe callbacks y `invoicing_routes.dart` los cablea con `context.push`.

**El estado «no aplica» se quitó.** El core no tiene un «perfil que no factura»: cualquier RIF puede
pedir el certificado, y uno sin certificado (`NINGUNO`) ve el aviso «Solicita tu certificado de
facturación». La demo anterior (`InvoicingDemoSource`, `InvoicingRepository`, `Invoice`,
`InvoicingState`) se borró con ese estado.

**Componentes del core tocados.** `DetailHeader.compact` ganó `eyebrow` (línea chica sobre el
título, que pasa a una sola línea con puntos suspensivos); `QuickAccessGrid` ganó `compact` (tres por
fila, tarjeta baja, sin bajada ni chevron) y `QuickAccessItem.onTap` admite `null` para deshabilitar;
`EmptyStateView` no dibuja un `message` vacío. El buscador (`DocumentSearchField`) no se arma sobre
`AppTextField` porque este no admite una acción tocable a la derecha ni forma de pastilla.

## Detalle del documento (B5)

`/facturas/documento/:id` (`InvoiceDocumentScreen`), fiel a las capturas 008 y 025-030 del prototipo
web (`pantallas/Detalle.tsx`, `ui/detalle-piezas.tsx`, `ui/HojaDocumento.tsx`).

**Datos.** `DocumentDetailNotifier` (familia por id) lee `GET /api/v1/documentos/{id}` y, si no es
una proforma, la retención (R4): recibido, su estado en `documentStates()`; emitido, el comprobante
que le hicieron cruzando `vouchers(RECIBIDOS)` por `documentoId`. La retención es secundaria: cualquier fallo la
deja en `null` y no rompe la pantalla. El documento es «recibido» si el RIF de su emisor (sin guiones,
mayúsculas) no es el de la cuenta activa; esa cuenta sale de `invoicingAccountProvider`, que ahora
comparte el inicio (B1) y el detalle. Un 404 dice «No encontramos ese documento.».

**No hay anulación (decisión del 23-nov-2026).** Una factura firmada no se modifica ni se anula: se
corrige con una nota de crédito o de débito. Se quitaron la acción «Anular la factura», la ruta
`/facturas/documento/:id/anular`, `AnnulScreen` y la regla `annulmentBlock` (el puerto de `anulacion.ts`).
Un documento que el core ya trae `ANULADO` se sigue mostrando como tal.

**Qué muestra.** Encabezado compacto («Facturación» sobre el nombre de la cuenta; «⋯» solo si la hoja
tiene acciones), título («Factura Nº 000086», «Proforma PF-000039»), resumen (etiquetas, total, línea
del IVA con equivalente en US$, Cliente o Proveedor, fecha en hora de Caracas, Nº de control), acciones,
el PDF del documento (`InvoicePdfView`), «Seguimiento» (del core desde el 11/12, ver «Resultado de la emisión y seguimiento»; sin él, derivado del documento: firma, acuse, retención, anulación) y una nota
al pie por tipo. La nota de crédito se muestra en negativo; la anulada, tachada y gris.

**Acciones y a dónde van** (la pantalla no navega; las cablea `invoicing_routes.dart`):

| Acción | Cuándo | Callback | Destino |
|---|---|---|---|
| «Cobré de más» (tarjeta «¿Hay que corregir esta factura?») | factura emitida propia | `onCreditNote` | `notePath(id, credit)` |
| «Generar comprobante de retención» (principal) | factura o nota recibida con retención pendiente | `onWithholding` | `withholdingPath(id)` |
| «Ver comprobante de retención» | documento recibido con comprobante emitido | `onWithholding` | `withholdingPath(id)` |
| «Retención: comprobante Nº …» | documento emitido al que el agente ya le hizo comprobante | `onWithholdingVoucher(id)` | `withholdingVoucherPath(id)` |
| «Convertir en factura» (principal) | proforma vigente propia y con `onConverted` | `onConverted(idFactura)` tras firmar en `SignSheet` | `pushReplacement(documentPath(idFactura))` |
| «Cobré de menos» (misma tarjeta) | factura emitida propia | `onDebitNote` | `notePath(id, debit)` |
| «Más acciones» → «Reenviar al cliente» | factura emitida propia | ninguno | aviso, ver abajo |
| «Descargar» y «Compartir» | documentos fiscales (no proformas) | ninguno | ver abajo |

**Corregir la factura (07/12).** La sección «Emitir nota» del 30/11 pasó a ser la tarjeta
`CorrectInvoiceCard` («¿Hay que corregir esta factura?»): dos opciones, «Cobré de más» (nota de crédito:
devolución, anulación o un precio menor) y «Cobré de menos» (nota de débito: intereses, cargos o un precio
mayor). Van lado a lado y se apilan con texto grande (> 1,3) o menos de 260 px. No sale en una factura
anulada ni en documentos recibidos. **No hay límite de notas por tipo** (decisión del 07/12/2026): la ley
permite emitir las que hagan falta, y el core dejó de rechazar la segunda; la de crédito sigue topada por
el saldo de la factura.

**«Más acciones» (07/12).** Los tres puntos del encabezado se quitaron: la hoja de acciones se abre con el
botón «Más acciones» (`document_more_actions_button`), debajo de «Descargar» y «Compartir».

**Qué es simulado.** «Reenviar al cliente» no tiene endpoint: solo muestra el aviso «Le reenviamos la
factura a …».

**PDF y XML (19-nov-2026).** «Descargar» abre una hoja con dos formatos:

- **PDF de la factura**: lo arma la app con `buildInvoicePdf` (`data/invoice_pdf.dart`, paquete `pdf`,
  fuentes Georama y los logos de `assets/logos`) a partir del mismo `FiscalDocument` del detalle; no hay
  llamada nueva. Decisión del 19-nov: **el core no genera PDF**, cada cliente (app y web) arma el suyo.
  Sigue la distribución de una factura de imprenta digital que entregó el equipo (validada para la demo
  del 19-nov):
  - encabezado: logo, `FACTURA ELECTRÓNICA`, número, fecha y hora de emisión, número de control, fecha y
    hora de asignación (`fechaAsignacionControl`) y el QR (`qrUrl`);
  - emisor y adquirente/cliente en una misma fila (nombre, RIF/CI, domicilio, teléfono, correo);
  - condiciones de pago en una línea y el detalle (Cant., Concepto, Precio unitario, % Desc., Alíc.,
    Total); sin `Código` ni `Unid.`, que el core no tiene;
  - al pie de la hoja: firma (método, certificado, huella), tipo de cambio BCV y los totales SubTotal,
    Exento, Descuento (promociones y regalos, ver «Promociones y regalos»), Base imponible, IVA,
    IGTF y Total, en USD y
    Bs. si hay tasa;
  - la coletilla de `leyendas`: IGTF y cambio, la providencia en negrita y centrada, la dirección del
    SENIAT centrada y el rango de control en el pie junto al logo del Ministerio.

  Hasta `invoicePdfSinglePageLines` (18) líneas cabe en una hoja con los totales al pie; con más, el
  detalle sigue en hojas nuevas. Se comparte como `factura-000086.pdf`. El formato que pida la
  Providencia SNAT/2026/00093 para la representación impresa está **por validar**.
- **XML firmado**: `GET /api/invoicing/documents/{id}/xml`, compartido como `factura-000086.xml`.

En los dos, el botón muestra su estado de carga y un fallo sale como aviso rojo en línea (el toast de
la app solo tiene tono de éxito). La pantalla recibe el `InvoicePdfBuilder` para que los tests no
carguen fuentes. «Compartir» manda el texto «Factura Nº 000086 de <emisor> por Bs. X. Verifícala en
<enlace del QR>».

El DTO mapea además `rangoControl` (`controlRangeFrom` / `controlRangeTo`), `fechaAsignacionControl`
(`controlAssignedAt`) y `leyendas` (`legends`).

**El documento en pantalla es el PDF (03-dic-2026).** La vista (`InvoicePdfView`) muestra el mismo PDF
que se descarga (`buildInvoicePdf`), página por página como imagen (`Printing.raster` del paquete
`printing`, a 200 dpi). Así no puede diferir del PDF: antes había una hoja propia (`DocumentSheet`, que
portaba `HojaDocumento.tsx`) y se fue separando del diseño del PDF. Tocar una página la abre a pantalla
completa con zoom de pellizco. Mientras se arma muestra un esqueleto del tamaño de una hoja carta, y si
falla, «No pudimos mostrar el documento» con **Reintentar**.

- Se usa en el detalle del documento y en la revisión antes de emitir: factura o proforma nueva, nota y
  cobro rápido. En un borrador (`draftDocument` / `noteDraftDocument`, número vacío) el PDF dice «se
  asigna al firmar» en el número y en el Nº de control, y no lleva QR.
- Se vuelve a armar solo si cambia el documento (por valor). Las pantallas de revisión fijan la hora
  del borrador (`_previewAt`) para no regenerar el PDF en cada reconstrucción.
- El render va por `invoicePdfRendererProvider`; los tests lo reemplazan con
  `fakeInvoicePdfRenderer()` (`test/support/invoice_pdf_fake.dart`), porque el visor nativo no existe en
  un test.
- En el teléfono una hoja carta se ve chica: para leer de cerca se amplía.

**Encabezado y coletillas de la hoja (23-nov-2026), igual que el PDF.**

- **Arriba:** «Fecha de emisión», «Hora de emisión», «Nº de control» y, si el core manda
  `fechaAsignacionControl`, «Fecha de asignación» y «Hora de asignación» (las del control, no las de
  emisión; `formatDateAndTime`, compartida con el PDF). La proforma, la vista previa y la contingencia
  solo llevan la fecha.
- **Abajo:** las `leyendas` en su orden: IGTF y cambio justificada, la providencia en negrita y
  centrada, la identificación y dirección del SENIAT centrada (desde el 25/11/2026) y el bloque «Nro de
  Control desde… hasta… generadas digitalmente en fecha…» centrado. No van
  en la proforma ni antes de firmar.
- La nota de autenticidad ya no agrega «Fecha de asignación del número de control», que tomaba la
  fecha de emisión y sin barras.

**Fuera de alcance a propósito:** avisos de estado largos del prototipo (anulada con motivo, sustituta,
crédito a favor), notas relacionadas, foto de la factura en papel, «Recordar al receptor» y firmar y
enviar una proforma.


## Libros de compra y venta (chunk B8)

**Que resuelve.** El contribuyente ve, por mes, lo que declara de IVA, el
calculo, los asientos del libro de ventas y del de compras, sus totales, y
los exporta a Excel (CSV) y PDF. Un mes terminado y abierto se puede cerrar.
Port de `Libros.tsx` del prototipo (Reglamento de la Ley del IVA, arts. 70 a
78).

**Endpoints (30-nov).** El core-facturador solo arma el libro de ventas, detrás
del gateway; el RIF sale del token:

| Metodo y ruta | Uso |
|---|---|
| `GET /api/invoicing/books/sales?periodo=AAAAMM` | Libro de ventas con las columnas del formato de contabilidad (core `GET /api/v1/me/libros/ventas`). 422 `PERIODO_INVALIDO` |

El core manda **un renglón por alícuota** de cada documento (el total y el exento
solo en el primero) y las notas de crédito en negativo. `SalesBookDto` junta los
renglones de un documento en un asiento, con la base y el IVA en la columna de su
alícuota (16, 8 o 31 %), y toma los totales de `totales` (exento: bloques
contribuyente + no contribuyente) y de `resumen` (base y débito por alícuota).
Tipo de transacción `03` = nota de anulación. Los montos `null` (exportaciones,
IVA retenido) son 0.

**Lo que el core aún no tiene** (anotado en `docs/redesign-v3-backend-gaps.md`)
lo resuelve `BooksApi` sin ir a la red: los meses del selector se calculan en el
teléfono (`recentPeriods`: 12 meses en hora de Caracas, el actual primero y por
defecto); el resumen guardado del mes responde `Success(null)` y el cierre
responde un `ValidationFailure`. El contrato del prototipo (`/api/v1/libros/{rif}/...`)
queda solo en `BookDto` y sus fixtures.

**Libros del 11/12 (core-facturador, `GUIA_INTEGRACION_FRONT.md` §6.1 a §6.4).**

| Metodo y ruta | Uso |
|---|---|
| `GET /api/invoicing/books/sales/pdf?periodo=AAAAMM` | PDF del libro de ventas (core `GET /api/v1/me/libros/ventas.pdf`), `Accept: application/pdf, application/problem+json`; nombre del `Content-Disposition`. 422 `PERIODO_INVALIDO` en `problem+json` |
| `GET /api/invoicing/books/purchases/pdf?periodo=AAAAMM` | Igual para compras (`compras.pdf`). ⚠ Las dos rutas del gateway están en su rama, pendientes de despliegue |

- **Alícuota adicional.** Cada renglón de la A trae `alicuotaEtiqueta` («16 % + 15 % adic.») y su IVA
  en dos partes (`ivaGeneralSobreAdicional` + `ivaAdicional15` = `impuesto`). `BookAmounts` guarda
  `vat31General`/`vat31Additional` (suma de las partes de cada renglón; los totales salen de
  `resumen.alicuotaGeneralAdicionalDesglose` o `internasGeneralAdicionalDesglose`). Sin el desglose
  (libros anteriores) se deriva como el core: `round2(base × 16 %)` y el resto en el 15 %. El asiento
  lo muestra como «16 % + 15 % adic.: base …, IVA 16 % … + 15 % …» y el Excel lleva las columnas
  `BASE 16 % + 15 % ADIC.`, `IVA 16 % (BASE ADIC.)` e `IVA 15 % ADIC.` (los rótulos de la web).
- **Retención por asiento.** Número y fecha del comprobante (`numeroComprobanteRetencion` y
  `fechaComprobanteRetencion` en ventas, `fechaAplicacionRetencion` en compras) e IVA retenido, en
  el asiento y en el Excel.
- **Resumen para la Forma 30** (`forma30` del libro de ventas, entity `Forma30`, DTO `Forma30Dto`):
  `Forma30Card` debajo de los totales de Ventas. Selector Total / Contribuyentes / No
  contribuyentes; un bloque por alícuota con movimiento (la general siempre) y una fila por
  documento (Facturas, Notas de débito, Notas de crédito, Neto) con la base y, debajo, su IVA (la
  adicional partida en 16 % + 15 %); al pie el débito fiscal y el IVA retenido por los compradores.
  En el teléfono la tabla de la web no entra: por eso bloques y filas.
- **Saldo del mes (§6.3).** Sin resumen guardado, `coreBookPeriod` arma «Lo que declaras» con los
  dos libros: débito (`resumen.debitoFiscalTotal`) − créditos deducibles
  (`resumen.totalCreditosDeducibles` de compras) − retenciones (`forma30.total.ivaRetenido`). La
  cuota no baja de cero: lo que sobra de crédito pasa como crédito a favor y las retenciones que
  superan la cuota no se descuentan (misma regla que la web). Sin libro de compras (o sin esos
  campos) no hay tarjeta. `BooksData.detailFromBooks` marca que el saldo es de los libros: no se
  muestra el aviso de estado ni «Cerrar el mes» (el core no cierra), y «Ver el cálculo» omite el
  crédito y las retenciones de meses anteriores, que el core aún no guarda.
- **PDF del core.** «PDF» pide `BooksRepository.pdf` y comparte los bytes sin tocarlos; un fallo
  sale en línea («No se pudo descargar el PDF» con el `detail`). Se quitó el PDF que armaba el
  teléfono (`book_pdf.dart`). Sus fuentes pasaron a `data/pdf_fonts.dart`, que desapareció el
  14/12: el comprobante de retención usa ahora los recursos comunes de `data/fiscal_pdf_kit.dart`.

**Entities** (`domain/entities/book.dart`, a mano): `Book` (con `fiscalDebit`,
`withheldByBuyers`, `deductibleCredit` y `forma30`), `BookEntry` (con
`additionalRateLabel`), `BookAmounts` (con `base31`, `vat31`, `vat31General` y
`vat31Additional`), `Forma30` / `Forma30Block` / `Forma30Movements` /
`Forma30Line`, `BookPdfFile`, `BookPeriod`, `PeriodSummary`, `BookPeriodOption`.
**DTO**: `SalesBookDto`, `PurchasesBookDto`, `Forma30Dto` (core) y `BookDto`
(prototipo), con `centsOf`. Repositorio: `BooksRepository` / `BooksApi`.

**Notifier** (`books_notifier.dart`): `booksProvider` (`BooksData`: meses,
mes, libro de ventas; resumen y compras opcionales; `detailFromBooks`). Sin
reintento automatico. Mes por defecto = el mayor `AAAAMM` de los meses.
`selectPeriod` recarga; `closePeriod` devuelve el `Result` del cierre y recarga
si salio bien. Observa el perfil y la identidad de sesion.

**Pantalla.** `InvoicingBooksScreen(onBack, onDocument)`. Textos
exactos de la fuente: banner por estado («Mes en curso», «X terminó y sigue
abierto» con «Cerrar el mes», «X está cerrado», «Ya no coincide con lo
declarado»; solo con resumen guardado), tarjeta «Lo que declaras en <mes>» con
«Ver el cálculo», «Asientos» Ventas/Compras, «Excel» y «PDF», totales,
«Resumen para la Forma 30» (ventas) y nota legal.

**Exportar.** Excel = CSV (sin paquete): BOM, `;`, coma decimal, texto que
empieza por `= + - @` lleva `'` delante; todas las columnas, con el comprobante
de retención y la adicional partida. PDF = el del core. Ambos por
`FileShareService` (`libro-de-ventas-2026-10.csv`; el PDF con el nombre del
core, `libro-ventas-<RIF>-<AAAAMM>.pdf`).

**Decisiones.** Se pagina de a 20 con «Ver N mas» (el prototipo pagina con
flechas). Las marcas son «Anulada», «Anulación» y «Después del cierre» (las del
prototipo). Los errores de cierre y de exportacion salen en linea. Sin icono de
impresora en `LucideIcons`: «PDF» usa `fileText`.

**Fuera a proposito.** El enlace «Anulada con la nota de crédito Nº» (el mock no
da la nota que anula), el rol que no puede cerrar (no hay accion de cierre en
`accionesDisponibles`), las
etiquetas «Contingencia» y «Con atraso» (el libro no trae esos datos).

## Comprobantes de retención de IVA (R4, 08-dic-2026)

**Qué resuelve.** El agente de retención emite y firma, documento por documento, el comprobante de
retención de IVA de lo que recibió por el SNFE (factura, nota de débito o de crédito); el proveedor
ve en el detalle de su documento «Retención: comprobante Nº …»; el libro de compras sale del core con
las columnas de retención, y el agente baja el TXT de la forma 35 por mes o quincena. Reemplaza el
contrato del prototipo (`/api/v1/retenciones/facturas`), que el core nunca tuvo.

**Endpoints** (core-facturador, `GUIA_INTEGRACION_FRONT.md` §10; el RIF sale del token). ⚠ **El
api-gateway todavía no publica ninguna de estas rutas** (no están en su `RouteCatalog` en ninguna rama
de core-backend). La app usa las rutas de la columna izquierda, que siguen la convención
`/api/invoicing/** → /api/v1/me/**` de las demás y viven en un solo lugar, `WithholdingPaths`
(`data/withholding_api.dart`). Hasta que el gateway las publique, todo responde 404 y la app lo
muestra como error o, en lo secundario (inicio, detalle), lo calla.

| App (gateway, propuesta) | Core | Uso |
|---|---|---|
| `GET /api/invoicing/withholdings/documents` | `GET /retenciones/documentos` | Estado por documento recibido: `PENDIENTE`, `EMITIDO`, `NO_APLICA`, `ESPERA_FACTURA` (un estado desconocido se descarta). 422 `NO_ES_AGENTE_RETENCION` si el RIF no es agente |
| `POST /api/invoicing/withholdings` | `POST /retenciones` | Emite. Cuerpo `documentoId`, `porcentaje` (75/100, opcional) y `pin` o `firmaDispositivo`; header `Idempotency-Key`. Errores: `FACTURA_SIN_RETENCION`, `RETENCION_YA_EMITIDA`, `CERTIFICADO_REQUERIDO`, `PIN_INVALIDO`, `PIN_BLOQUEADO` |
| `GET /api/invoicing/withholdings?rol=EMITIDOS\|RECIBIDOS` | `GET /retenciones?rol=` | Los comprobantes del agente o los que recibió el proveedor |
| `GET /api/invoicing/withholdings/{id}` y `/xml` | `GET /retenciones/{id}` y `/xml` | Un comprobante y su XML firmado |
| `GET /api/invoicing/withholdings/txt?periodo=AAAAMM&quincena=1\|2` | `GET /retenciones/txt` | TXT de la forma 35 (bytes; nombre del `Content-Disposition`). Sin `quincena`, el mes |
| `GET /api/invoicing/books/purchases?periodo=AAAAMM` | `GET /libros/compras` | Libro de compras (`LibroComprasResponse`) |

Los errores RFC 9457 se leen por `codigo` (`facturadorFailure`; `facturadorSigningFailure` al emitir,
que conserva intentos y bloqueo del PIN). El TXT pide bytes, así que su `problem+json` llega en bytes:
`withJsonBody` lo decodifica antes de mapearlo.

**Firma.** Igual que factura y nota: si el teléfono tiene su certificado, firma con la llave del
teléfono el texto `withholdingSigningIntent` (`RETENCION_IVA\ndocumento=<id>\nporcentaje=<75|100|vacío>\nllave=<Idempotency-Key>`,
el `IntencionRetencion` del core); si no, la clave del certificado (`pin`). El XML lo firma el core con
el certificado del servidor, así que la pantalla exige ese certificado activo. Una llave de
idempotencia por documento y porcentaje: un reintento la reusa; otro porcentaje estrena otra.

**Porcentaje.** Lo decide el core: 75 % si el proveedor está activo en el RIF, si no 100 %. El agente
solo puede subirlo a 100 (casilla «Retener el 100 % aunque corresponda el 75 %», solo en facturas). En
una nota no se elige: va el del comprobante de su factura. `EstadoRetencionResponse` no trae el
porcentaje que propone el core, así que la pantalla dice «El que corresponde: 75 % … si no, 100 %».

**Agente o no.** La app decide por la respuesta del core (`NO_ES_AGENTE_RETENCION`), no por
`indAgenteRet` de `/me`: el core usa `vatWithholdingAgent` de tax-payer y las dos marcas no tienen por
qué coincidir.

**Piezas.**

- Dominio: `entities/withholding.dart` (`WithholdingDocumentState`, `WithholdingVoucher` con sus
  líneas por alícuota, `WithholdingRole`, `WithholdingDocumentKind`, `Fortnight`,
  `WithholdingTxtFile`), `withholding_repository.dart`, `withholding_logic.dart` (texto a firmar,
  porcentajes, mensajes por estado y por código, pendientes, cruces, nombres de archivo, período
  fiscal del comprobante). `WithholdingStatus` suma `awaitingInvoice` (`ESPERA_FACTURA`) y el emitido pasa a
  `EMITIDO` (era `EMITIDA`, del prototipo).
- Datos: `WithholdingDto`, `WithholdingApi`, `PurchasesBookDto` (comparte con ventas
  `bookEntriesFromRows`/`BookRowColumns`), `withholding_pdf.dart` (PDF generado en el
  teléfono, en otro isolate, con las piezas comunes de `fiscal_pdf_kit.dart`; ver «PDF del
  comprobante»).
- Presentación: `withholdingRepositoryProvider`, `withholdingStatesProvider` (`null` si no es
  agente), `isWithholdingAgentProvider`, `withholdingVoucherProvider(id)`,
  `WithholdingNotifier(documentId)` (`WithholdingData`: documento, estado, certificado activo,
  comprobante, recién emitido; `issue` devuelve `SignAccepted` y deja el comprobante en el estado;
  ante `RETENCION_YA_EMITIDA` recarga) y `withholdingBatchProvider`. Al emitir se invalidan el inicio,
  el detalle, los estados y el lote.
- Pantallas: `WithholdingScreen` (documento, estados `NO_APLICA`/`ESPERA_FACTURA` bloqueados, sin
  certificado → «Ver el certificado», porcentaje, `SignSheet`, y el comprobante emitido),
  `WithholdingBatchScreen` (pendientes primero, cada grupo del más antiguo al más nuevo; los que
  esperan su factura no se abren), `WithholdingVoucherScreen` y `WithholdingVoucherView` (el PDF en
  pantalla con `InvoicePdfView.withholding`, PDF y XML por `FileShareService`), `Form35TxtCard` en la pestaña Compras de los
  libros (Mes / 1 al 15 / 16 al fin; solo para agentes).
- Inicio: las etiquetas de retención incluyen notas (no proformas) y, con pendientes, un aviso
  «Ver retenciones pendientes» lleva al lote. Detalle: seguimiento por estado para el agente
  («Falta la retención del IVA», «Retención en espera», «Comprobante de retención emitido») y
  «Retención: comprobante Nº …» para el proveedor.
- Libro de compras: un fallo de compras deja `BooksData.purchases` en `null` con
  `purchasesFailure`, sin tirar el de ventas. Cada asiento muestra «Retención: comprobante Nº X, IVA
  retenido Y».

**PDF del comprobante (14-dic-2026).** La pantalla muestra el mismo PDF que se descarga, como
facturas y notas: `InvoicePdfView.withholding` lo pasa a imágenes con `withholdingPdfRendererProvider`
(`Printing.raster` sobre `buildWithholdingPdf`). El formato sigue el ejemplo oficial de tributos del
comprobante de IVA, con el lenguaje de la factura (`FiscalPdfKit` en `data/fiscal_pdf_kit.dart`:
recursos, colores, campos, recuadro, QR, logos y pie, compartido con `invoice_pdf.dart` y
`dispatch_pdf.dart` sin cambiar sus PDF):

- Hoja carta **apaisada**: la tabla del ejemplo tiene trece columnas.
- Encabezado: título «COMPROBANTE DE RETENCIÓN DEL IMPUESTO AL VALOR AGREGADO»; a la derecha
  Nº de control del comprobante (`numeroControlComprobante`, «—» en los viejos), Nº de
  comprobante, fecha de asignación (`rangoControl.generadoEn`), fecha de emisión y entrega (por
  separado si la entrega es otro día), hora de emisión y el QR (`qrUrl`; sin él, no hay QR).
- Fecha, período fiscal (del número `AAAAMM…`, `withholdingFiscalPeriod`), porcentaje retenido y,
  en un ajuste, el comprobante afectado.
- «Datos del agente de retención» (razón social y RIF) y «Datos del beneficiario» (RIF y razón
  social). **Sin dirección ni correo** (decisión del usuario, 14/12).
- Tabla `withholdingPdfColumns`, una fila por alícuota (`withholdingPdfRows`): el número del
  documento va en la columna de su tipo (factura, nota de crédito o de débito); el total y el
  exento del documento solo en la primera fila, para no sumarlos dos veces. Fila «TOTALES»
  (`withholdingPdfTotalsRow`).
- Firma electrónica del agente: método y serie del certificado, y la huella, si el comprobante
  los trae.
- Pie: las `leyendas` del core como en el despacho (todas en el cuerpo menos la última, el rango de
  control, que va al pie de cada hoja). Un comprobante sin leyendas usa `providenciaLegend`, el
  texto de la Providencia SNAT/2026/00093 que el core manda en las facturas.

Campos nuevos de `ComprobanteRetencionResponse` (14/12, todos opcionales): `numeroControlComprobante`
(propio del comprobante, misma serie que las facturas; `numeroControl` sigue siendo el del documento
retenido), `qrUrl`, `rangoControl` (`desde`, `hasta`, `generadoEn`) y `leyendas`.

**Fuera a propósito / pendiente.**

- Publicar las rutas en el api-gateway (core-backend) y ajustar `WithholdingPaths` si cambian.
- Push al proveedor cuando se emite su comprobante: el core deja un aviso en la bandeja
  (`RECEIVED_WITHHOLDINGS`, 2026-12-16), pero backend todavía no envía push.
- El proveedor no puede saber si su retención está pendiente (el core solo le muestra los emitidos):
  la app no lo dice.
- Forma 35: el core advierte que las notas de crédito deben declararse con su factura; la tarjeta lo
  avisa, la app no reordena el TXT.
- Emisión en lote: el core emite de a uno, así que el lote abre cada documento.

## Contingencia (B11)

Registrar una factura que se emitió **a mano en el talonario** cuando no hubo
luz ni sistema, con una foto. Es el puerto de `Contingencia.tsx` y
`ContingenciaNueva.tsx` del prototipo web (capturas 067 a 071 y 092). No se
genera una factura nueva: el registro conserva el **número, el control y la
fecha del papel**.

**Flujo** (`ContingencyNewScreen`, `ProcessScaffold` de tres pasos):

1. *Foto.* Cámara real con `CameraCaptureView` (la galería no se ofrece: el
   alta del certificado tampoco la usa). Al elegirla se calcula su sha256 con
   `package:crypto`. «Leer la factura» muestra «Leyendo tu factura…» con las
   tres etapas del OCR (`contingencyReadingStages`), una por segundo
   (`contingencyStageDelayProvider`, que los tests reducen).
2. *Revisión.* Todos los campos son editables: motivo, número, control, fecha
   (selector, nunca futura), RIF y nombre del receptor, items (cantidad, precio,
   alícuota G 16 % / R 8 % / E exento) y el total que dice el papel. Los datos
   con confianza **menor** que `umbralConfianza` (0,85) llevan la marca «Revisa
   este dato con la foto» hasta que se editan. Con `legible: false` el
   formulario arranca vacío («No pudimos leer esta foto») y la foto queda
   arriba para copiar. Número y control se normalizan al salir del campo
   (`451` pasa a `000451`; `00-451` a `00-000451`). Los montos «ponen los
   decimales solos» (`150000` queda `1.500,00`) y viven en céntimos. Si el total
   del papel no cuadra con los items sale «No cuadra…» y no se avanza.
3. *Confirmación y firma.* Resumen, la casilla «Confirmo que…» y «Firmar y
   registrar», que abre `ContingencySignSheet`. Al final, «Factura registrada»
   con «Ver la factura» y «Volver».

**La foto nunca se sube.** Al facturador solo llegan `{nombre, tamano, sha256}`
(`PhotoReference`); los bytes se guardan en memoria únicamente para mostrarlos.
`ContingencyApi` no tiene dónde ponerlos y el test de `lecturas` lo comprueba.

**Duplicados.** Si `lecturas` responde `duplicado` (la foto ya está registrada)
el flujo no sigue: se muestra el aviso con «Ver la registrada». Lo mismo si al
firmar llega `CONTINGENCIA_DUPLICADA` (por foto, control o número): vuelve a la
revisión con el aviso.

**Firma temporal.** `ContingencySignSheet` es la versión mínima local, mientras
no se migre a la hoja compartida `SignSheet` (ver «Firma compartida y notas (A3 y B6)»): resumen,
«Firmar» (biometría igual que el alta del certificado: cancelar o fallar no
llama al facturador; el atajo del emulador va detrás de
`AppConfig.demoCodeIncluded && demoHelpersEnabledProvider`), luego
`POST /api/v1/firmas` y la clave de firma (hasta 64 caracteres; los PIN numéricos viejos valen) con
`confirmacion-pin`.
`PIN_INVALIDO` dice «Te quedan N intentos»; `PIN_BLOQUEADO` dice hasta qué hora
(Caracas). La clave no se guarda ni se registra.

**Endpoints (mock local).** `GET /api/v1/contingencias?emisorRif=`,
`GET /api/v1/contingencias/muestras/{clara|dificil}`,
`POST /api/v1/contingencias/lecturas`, `POST /api/v1/firmas`
(`REGISTRAR_CONTINGENCIA`) y `POST /api/v1/firmas/{id}/confirmacion-pin`. El
core real no los tiene: ver `redesign-v3-backend-gaps.md`.

**Capas.** `domain/entities/contingency.dart` (lectura, muestra, duplicado,
solicitud), `domain/contingency_logic.dart` (normalizar, umbral, totales,
`countCorrected`), `domain/contingency_repository.dart`,
`data/contingency_api.dart` y `data/dtos/contingency_dto.dart`. Los fallos con
datos extra viajan en `Failure.cause` como `ContingencyErrorDetail`.
Notifiers: `ContingencyList` (la lista) y `ContingencyRegistration` (la
máquina de estados `photo`, `reading`, `review`, `done`).

**Fotos de ejemplo (demo).** «Foto clara», «Con letra difícil» y «Una que ya
registré» solo existen con `AppConfig.demoCodeIncluded &&
demoHelpersEnabledProvider`. Las muestras traen su hoja como SVG
(`flutter_svg`) y se leen con `muestra`; la tercera lee la huella de la foto de
la última contingencia registrada y enseña el aviso de duplicado.

**Fuera a propósito.** Forma de pago en divisas e IGTF (siempre bolívares), el
plazo de crédito, la búsqueda del receptor en el directorio (se escribe su RIF
y nombre) y los avisos de atraso o de período cerrado del prototipo.

## Firma compartida y notas (A3 y B6)

**Firma compartida (A3).** `SignSheet` (`presentation/widgets/sign_sheet.dart`)
es la hoja de firma de todo el módulo: resumen, «Firmar» (biometría del
sistema) y la clave del certificado. El core verifica la clave en cada firma.
No llama a nadie: recibe `onBiometrics` (`null` si salió bien, o el problema) y
`onSign`, que devuelve un `SignResult` (`SignDone`, `SignWrongKey`,
`SignLocked`, `SignFailed`, en `domain/signing.dart`). Un problema de
biometría deja la hoja y nunca llama a `onSign`. La biometría la pide
`confirmSigningBiometrics` (`presentation/signing_biometrics.dart`, con el
mismo atajo de emulador que la contingencia, detrás de
`AppConfig.demoCodeIncluded`). La clave vive solo en el campo, se borra tras
cada intento y no se guarda ni se registra. La contingencia todavía usa su
`ContingencySignSheet`: debería migrar a esta hoja.

**Notas de crédito y de débito (B6).** `NoteScreen` es el `Nota.tsx` del
prototipo, en dos pasos (motivo y monto, revisa y firma) y el resultado.

- Endpoints: `POST /api/invoicing/invoices/{id}/credit-notes` y
  `.../debit-notes`, con el JWT del usuario y la cabecera `Idempotency-Key`
  (hasta 100 caracteres). Cuerpo: `{tipoAjuste, motivo, items: [{descripcion, cantidad,
  precio, alicuota}], preciosIncluyenIva: false, pin}`; `tipoAjuste` solo en la de
  crédito; `precio` en bolívares
  (centavos / 100) y `alicuota` es `G`, `R`, `A` o `E`. Responde 201 con el
  documento emitido (el mismo JSON de `GET /documents/{id}`).
  `FiscalDocumentsRepository.issueNote` nunca registra ni guarda la clave.
- **Crédito: tipo de ajuste y motivo libre (10-dic-2026).** La nota de crédito lleva
  `tipoAjuste` (`NoteAdjustmentType`, en `domain/entities/fiscal_note.dart`): `ERROR_PRECIO`
  «Error en el precio (facturé de más)», `DEVOLUCION` «Devolución de bienes o servicios» o
  `ANULACION` «Anulación de la operación». La app nueva siempre lo manda. El `motivo` pasa a ser
  texto libre obligatorio de 1 a 250 caracteres (`noteReasonMaxLength`, contados como
  `String.length`, igual que Java). «Descuento posterior» ya no existe: el descuento va en la
  factura. La pantalla pide los dos (selector «Tipo de ajuste» sin valor inicial y campo «Motivo»
  con contador `N/250 caracteres`); sin alguno, «Continuar» marca «Selecciona una opción.» o
  «Escribe el motivo.». El motivo viaja recortado y **en una sola línea** (`noteReasonText`; el
  campo no acepta saltos de línea): un salto dentro del motivo se confundiría con las líneas `item=`
  del texto que firma el teléfono.
- Débito: sin cambios. Sin `tipoAjuste` (el core lo rechaza con `TIPO_AJUSTE_NO_APLICA`) y con uno
  de sus motivos fijos (`NoteKind.reasons`; el core los compara byte a byte y rechaza otros con 422
  `MOTIVO_INVALIDO`): «Error en el precio (facturé de menos)», «Servicios o ítems no incluidos»,
  «Intereses o cargos adicionales». `NoteKind.credit.reasons` queda vacío.
- La respuesta trae `tipoAjuste` (nullable) junto a `motivo`: `FiscalDocument.adjustmentType`. El PDF
  de la nota (y la vista previa del paso 2) muestra «Tipo de ajuste» antes de «Motivo» cuando viene;
  sin él (débito, notas anteriores o un código desconocido) solo el motivo.
- **Los ítems salen de la factura (23-nov-2026).** `NoteLinesPicker` lista las líneas de la factura
  (`noteSelectableLines`, las de alícuota `G`, `R`, `A` o `E`) con su cantidad, monto y alícuota. Se marcan
  las que se ajustan y de cada una se escribe **cuántas unidades y el precio de cada una** sin IVA
  (10-dic-2026; antes era cantidad 1 por un valor, y facturadas 2 camisas la nota salía con «Cant. 1»).
  La cantidad usa el mismo `QuantityStepper` que los ítems de la factura. En crédito arranca con la
  cantidad facturada y el monto de la línea repartido entre ella (`noteLineDefaultQuantity` y
  `noteLineDefaultPriceCents`; si la cantidad tiene decimales o no reparte exacto, 1 por el monto
  completo); no puede pasar de la cantidad facturada sin decimales (`noteLineMaxQuantity`, mínimo 1) ni
  cantidad × precio del monto de la línea. En débito arranca en 1 sin precio y no tiene tope fuera de
  99999 (`noteLineQuantityError`, `noteLinePriceError`, `noteLineError`). `noteItemOf` arma el ítem con
  la descripción y la alícuota de la línea, esa cantidad y ese precio. Sin ninguna línea marcada:
  «Elige al menos un ítem de la factura.». Ya no hay conceptos libres ni «Agregar otro concepto».
- **Una sola hoja de firma por toque (10-dic-2026).** Los botones que abren la hoja de firma (cobrar,
  firmar la factura rápida, convertir la proforma, la nota, la nota del QR y el comprobante de
  retención) esperan a saber si la cuenta firma con el teléfono antes de abrirla. Un doble toque en ese
  hueco abría dos hojas y cada una pedía la huella. Ahora pasan por `SingleFlight`
  (`core/async/single_flight.dart`): mientras uno está en curso, los toques siguientes no hacen nada.
- **La factura afectada siempre a la vista.** En el formulario, «Factura que se ajusta» (número,
  control, fecha, cliente, total y lo ya acreditado). En la nota emitida, el PDF muestra «Nº de Factura
  Afectada», «Nº de control», «Fecha de Factura Afectada» y **«Monto de Factura Afectada»** (04/12)
  (`referencia.total` del core → `FiscalDocumentReference.totalCents`; `null` si el core es anterior).
- Errores (`problem+json`): `PIN_INVALIDO` (con `intentosRestantes`) y
  `PIN_BLOQUEADO` (con `bloqueadoHasta`) llegan en `Failure.cause` como
  `SigningErrorDetail`; también `NOTA_CREDITO_EXCEDE_SALDO`, `MOTIVO_INVALIDO`,
  `CERTIFICADO_REQUERIDO` y `NO_ENCONTRADO`, que se muestran con su `detail`.
  `TIPO_AJUSTE_REQUERIDO`, `MOTIVO_REQUERIDO` y `MOTIVO_MUY_LARGO` (422, 10/12) llevan el texto de
  la app (`facturadorCodeMessages`); la pantalla los valida antes, así que solo llegan si algo se
  salta esa validación. Un motivo de más de 250 en el cuerpo da 400 con `campos.motivo`.
- Idempotencia: `NoteNotifier` usa una llave por instancia (32 hex de
  `Random.secure()`), la conserva tras una clave equivocada (el core solo
  repite documentos emitidos con éxito, así que es seguro) y estrena otra tras
  emitir.
- Tope de crédito: `creditedCents` suma las notas de crédito vigentes que
  referencian la factura; el crédito no puede pasar de `availableCreditCents`.
  El core lo vuelve a verificar. Las notas de débito no tienen tope.
- Solo se emiten notas sobre una factura propia no anulada, con certificado
  activo; si no, la pantalla lo dice. Al emitir se refrescan el inicio y el
  detalle de la factura.
- Reutiliza `ContingencyItem`, `computeTotals` (mismo redondeo que el core) y
  el campo de montos de la contingencia (`ContingencyMoneyField`).

## Factura y proforma nuevas (B3 y B4)

Un solo asistente, `DocumentWizard(proforma: …)`, porta `NuevaFactura.tsx` del prototipo: tres pasos
(Cliente, Ítems y pago, Revisión) y el resultado. Hasta el 30/11 eran cuatro, con «¿Cómo te pagan?»
aparte; ver «Pago en la misma página». `InvoiceNewScreen` y `ProformaNewScreen` son envoltorios
delgados. No navega: recibe `onBack`, `onDocument`, `onCertificate` y `onHome`.

**Endpoints** (gateway, JWT del usuario; el RIF del emisor sale del token y no viaja):

- `POST /api/invoicing/proformas` con `Idempotency-Key`. Cuerpo: `emisor` (nombre, domicilio, correo,
  teléfono, sin RIF), `receptor` (rif sin guiones, nombre, `especial` y, solo persona jurídica,
  `domicilio`; ver «Domicilio del cliente jurídico (08-dic-2026)»),
  `lugarEmision`, `items` (`precio` = centavos / 100, `alicuota` G|R|A|E), `preciosIncluyenIva: false`,
  `formaPago` (`BOLIVARES|DIVISAS`), `condicionPago`
  (`CONTADO|CREDITO`), `diasCredito` (solo a crédito), `tasaBcv` y `vigenciaDias`. Responde 201 con la
  proforma. Crearla no pide la clave de firma. Lo arma `ProformaRequest.toJson`.
- `POST /api/invoicing/proformas/{id}/conversion` con `Idempotency-Key` y `{"pin": "<clave>"}`: 201 con la
  factura firmada. Los errores `PIN_INVALIDO` y `PIN_BLOQUEADO` llegan como en las notas
  (`SigningErrorDetail`); además `PROFORMA_YA_CONVERTIDA`, `PROFORMA_VENCIDA`, `CERTIFICADO_REQUERIDO` y
  `NO_ENCONTRADO`, que se muestran con su `detail`.

**La factura se emite en dos pasos.** Con la firma, `DocumentDraftNotifier.signInvoice` crea la proforma
(llave A) y la convierte (llave B). Si la clave falla (`SignWrongKey`, `SignLocked`, `SignFailed`) conserva
el id de la proforma creada y las dos llaves: el reintento solo convierte y nunca crea una segunda
proforma. Tras `SignDone` se olvida todo. Si la persona vuelve del paso 4 a editar, `resetPending` olvida
la proforma ya creada (ya no es lo que ve). La proforma, en cambio, solo se guarda (`saveProforma`, una
llave por borrador). El detalle de una proforma convierte con `DocumentDetailNotifier.convert` (una llave
por proforma, la misma biometría y mapeo de errores).

**Pago en la misma página (30/11).** A pedido del usuario, la factura y la proforma ya no tienen paso de
pago: debajo de los ítems van **Forma de pago** Bolívares | Divisas y **Condición de pago** Contado |
Crédito en segmentados, el plazo a crédito y, en la proforma, la validez (`PaymentTermsFields`, compartido
con «Facturar con QR»). **Sin medio de pago ni banco** (no forman parte del producto, 19/12): la
solicitud ya no tiene esos campos y no viajan `medioPago` ni `banco`; el core pone su medio por defecto. El IVA de cada ítem es un segmentado **31 % | 16 % | 8 % | Exento**
(`VatRate.pickerRates`), ya no la lista «Alícuota del IVA». Divisas sin tasa BCV del día se puede tocar,
pero dice «elige bolívares para seguir» y no deja continuar. El diseño de Vercel todavía muestra 16 / 8 /
Exento y el paso de pago aparte.

**Reglas** (`invoice_draft_logic.dart`, las mismas de la web): crédito a 15/30/45/60 días, vigencia 7/15/30/60 (15 por
defecto), IGTF 3 % con redondeo half-up solo en divisas.

**Tasa BCV del día (24-nov-2026).** Ya no hay tasa fija. `DocumentDraftNotifier.build` pide, junto al módulo
y al emisor, `GET /api/invoicing/exchange-rate` (`FiscalDocumentsRepository.exchangeRate`, entity
`ExchangeRate`: `rate`, `valueDate`, `source`). El core la lee de dolarapi y la guarda; la app solo la muestra y
la manda en `tasaBcv`.

- **Sin tasa del día** (422 `TASA_BCV_NO_DISPONIBLE`, que el repositorio vuelve `Success(null)`, o cualquier
  fallo al leerla): «Divisas» queda deshabilitada en el asistente («No disponible: hoy no hay tasa BCV
  publicada») y no se ofrece en el cobro rápido; se lee «Hoy no hay tasa BCV publicada: por ahora solo puedes
  facturar en bolívares.» (`DraftContext.canChargeForeign`). El core también rechaza `DIVISAS` sin tasa.
- **Con tasa:** «Tasa BCV: Bs. 918,7662 por US$ (fecha valor 20/11/2026).» (`formatExchangeRate`, 4
  decimales) y el equivalente en divisas del resumen. `valueDate` es una fecha de calendario: se muestra con
  `ExchangeRate.valueDateText`, sin pasarla a hora de Caracas.
- **El core valida la tasa que manda la app.** Si cambió, responde 422 `TASA_BCV_DESACTUALIZADA` con la
  vigente en el detalle; el notifier vuelve a leerla (`refreshExchangeRate`) al guardar la proforma o al
  fallar su creación al firmar, y el usuario confirma de nuevo. La factura toma la tasa del día en que se
  firma; las notas heredan la de la factura.

**Revisión.** Muestra el PDF del borrador (`InvoicePdfView`), armado con
`draftDocument` (mismos totales que `computeTotals` más el IGTF). Sin domicilio fiscal del emisor no se
puede continuar (`DOMICILIO_EMISOR_REQUERIDO`). La proforma también exige el certificado activo (regla del
core), así que sin él el asistente solo ofrece ir al certificado.

**Paso 1.** Abre con la búsqueda por RIF o cédula; con `onScanClient`, «Prefiero escanear su código» abre el
lector directo (ver «Escanear el código del cliente (B3 QR)»).

**Rediseño del 07/12 (factura general, «Cobrar» y pago mixto).** Pedido del usuario; reemplaza lo que
diga arriba sobre los pasos y el pago:

- **General o Personalizada.** El paso 1 abre con el segmentado «Tipo de factura» / «Tipo de proforma»
  (`draft_kind_general`, `draft_kind_personalized`; Personalizada por defecto). General no pide cliente:
  sale a nombre de «Cliente» con RIF `-1` (`generalClient`) y `toJson` manda `clienteGeneral: true` sin
  `receptor`. Personalizada pide la cédula o el RIF como antes.
- **Del cliente solo nombre y RIF.** La ley no exige domicilio, correo ni teléfono del receptor: la tarjeta
  ya no los muestra, el `receptor` viaja con `rif`, `nombre` y `especial`, y el PDF del receptor no los
  imprime. El core los descarta también. **Cambió el 08-dic** para la persona jurídica: ver «Domicilio
  del cliente jurídico (08-dic-2026)».
- **Factura en dos pasos.** Cliente e ítems. Cada ítem tiene la cantidad con − y + (mínimo 1, máximo
  99999) y el precio en la misma fila, con las cajas a la misma altura (08-dic: «¿Cuántos?» con − y
  + dentro del campo, y «Precio de cada uno» con «Sin IVA: se suma al cobrar.»; se apilan con texto
  grande o por debajo de 260 px), y el IVA; debajo, «Otro producto» y «Mi catálogo» lado a lado, y el botón
  **«Cobrar Bs. total»** (`draft_charge`). «Cobrar» abre `ChargeSheet` («Cobrar y firmar»): forma de pago,
  condición, resumen, el aviso «Firmada ya no se puede cambiar…» y la firma (`SignSheet`, «Firmar la
  factura»). Ya no hay revisión con el PDF ni casilla de confirmación para la factura: la hoja es la
  revisión. La proforma conserva el paso 3 (pago, validez, vista previa, confirmar y guardar).
- **Pago mixto.** `PaymentForm.mixed` (`MIXTO`): se escribe cuánto paga en divisas (US$) y el IGTF del 3 %
  se calcula solo sobre su equivalente en bolívares (`igtfCents(..., foreignBolivarCents:)`,
  `bolivarCentsOfUsd`). Exige tasa BCV como Divisas. El monto tiene que ser mayor que 0 y quedar por debajo
  del total (`mixedAmountProblem`: «Eso cubre todo el total: elige Divisas.»); si no, no se firma ni se
  guarda. Viaja en `montoDivisas` (US$) y el detalle lo muestra como «Mixto: US$ X en divisas».
- **Inicio.** La tarjeta grande es «Facturar» («Escribe la Cédula o el RIF de tu cliente.») y el acceso
  chico «Factura» pasó a «Con QR».

**Domicilio del cliente jurídico (08-dic-2026).** Regla del usuario, contrato en
`core-facturador/docs/GUIA_INTEGRACION_MOVIL.md` («Domicilio del cliente (08/12/2026)») y la fila
`receptor` de `GUIA_INTEGRACION_FRONT.md`. Corrige el «solo nombre y RIF» del 07-dic para la persona
jurídica:

- **Persona jurídica** (RIF `J`, `G` o `C`, `isLegalEntityRif`): su domicilio fiscal es obligatorio. En el
  paso del cliente de la factura y la proforma (`draft_client_address`) y en el cobro rápido
  (`qc_client_address`) aparece el campo «Domicilio fiscal» (`ReceiverAddressField`, máx. 250, el límite
  del core), precargado con `fiscalAddress.line` de `GET /api/taxpayers/billing-parties/{rif}` y editable.
  Un RIF que el directorio no conoce (nombre escrito a mano) lo deja vacío. Vacío, «Continuar» / «Revisar
  la factura» no avanzan y el campo dice «Escribe el domicilio fiscal del cliente: es obligatorio para
  una persona jurídica.» (`receiverAddressProblem`).
- **Persona natural** (`V`, `E`, `P`): solo nombre completo y RIF; no se muestra el campo.
- `receiverWithAddress` pone el texto escrito (sin espacios a los lados) en el `receiver` de la
  `ProformaRequest`; `toJson` manda `receptor.domicilio` solo si el RIF es jurídico
  (`receiverAddressOf`). Correo y teléfono del cliente siguen sin viajar.
- Si el core igual responde 422 `DOMICILIO_RECEPTOR_REQUERIDO`, `facturadorFailure` cambia el `detail`
  por el texto de la app (`facturadorCodeMessages`): «Falta el domicilio fiscal del cliente. Es
  obligatorio en la factura a una persona jurídica: escríbelo en el paso del cliente.»
- **Lectura:** `receptor.domicilio` del documento ya se mapeaba a `receiver.address`. La vista previa y
  el PDF de facturas, notas y proformas imprimen «Domicilio Fiscal» del adquirente solo si es persona
  jurídica y viene; el detalle agrega la fila «Domicilio fiscal» (`document_receiver_address`) en los
  documentos emitidos por la cuenta y «Tu domicilio fiscal» en los recibidos, donde el cliente es la
  propia cuenta. La regla la decidió el usuario el 08/12: el domicilio del cliente sale solo si es
  persona jurídica, sea el documento emitido o recibido.
- **Pruebas:** `invoice_draft_logic_test` (grupo «domicilio del cliente (08/12)»),
  `facturador_failure_test`, `fiscal_document_dto_test`, `fiscal_documents_repository_impl_test`,
  `document_wizard_test`, `quick_charge_screen_test` e `invoice_document_screen_test`.

**Fuera de alcance a propósito:** enviar una proforma al cliente (el core no tiene el endpoint, por eso el botón es «Guardar
la proforma»); el logo de las facturas y el atajo para pasar de factura a proforma de la revisión.

## Promociones y regalos (11-dic-2026)

Decisión del 10/12 (art. 25 de la Ley del IVA; guía del core §5.7): una promoción o regalo es un
**descuento de la línea**. Rebaja la base imponible y el IVA se calcula sobre la base rebajada. Ya no
es la «línea negativa que no toca la base ni el IVA» del prototipo.

- **Entrada** (`ProformaRequest.toJson`): en el ítem, `descuento` (centavos / 100, sin IVA como el
  precio, porque la app siempre manda `preciosIncluyenIva: false`) y `descuentoDescripcion` (recortada
  a 250). Sin descuento no viaja ninguno. Uno por ítem. Las notas nunca lo mandan
  (`DESCUENTO_NO_APLICA`).
- **Pantalla:** en el paso de los ítems de la factura y la proforma, `PromotionsEditor`
  (`presentation/widgets/promotions_editor.dart`). Sin promociones es solo el enlace «Agregar una
  promoción o regalo»; con alguna, la tarjeta «Promociones y regalos» con la explicación
  (`promotionsExplanation`: rebaja la base y el IVA) y, por promoción, el producto (solo los que no
  tienen otra), el monto (tope: cantidad × precio; un regalo es el monto completo) y el texto con que
  sale. Quitar un ítem quita su promoción. Sin producto, sin texto o con un monto fuera de tope no se
  cobra ni se continúa. El cobro rápido no la ofrece.
- **Cálculo local** (`domain/document_totals_logic.dart`, `computeDraftTotals`): réplica de
  `CalculadoraTotales` del core. El descuento rebaja la línea antes de sacar la base; la base se
  acumula por alícuota y se redondea una vez (2 decimales, mitad arriba), igual el IVA. Con precios
  con IVA divide entre `1 + tasa` y el IVA es lo que sobra (la app no lo usa; está para leer igual que
  el core). `computeTotals` y el resumen de la nota delegan en ella.
- **Respuesta** (`FiscalDocumentDto`): `items[].descuento` / `descuentoDescripcion` →
  `FiscalDocumentLine.discountCents` / `discountDescription` (nulos sin descuento; `monto` sigue sin
  rebajar y `netCents` es el neto); `totales.descuento` → `FiscalDocumentTotals.discount` (0 si falta).
- **Resumen** (`DocumentSummaryCard`): debajo de cada ítem su promoción en negativo, y las filas
  exento, «Descuento», base e IVA por alícuota (A con el desglose 16 + 15), IGTF y el total.
- **PDF:** «% Desc.» por línea = descuento / monto × 100 (`discountPercentText`), el texto de la
  promoción bajo la descripción, el total de la línea ya rebajado (la suma de las líneas da la base) y
  «Descuento» en los totales.
- **Notas sobre una factura con descuento:** la nota no lleva descuento, así que la línea se acredita
  por su **neto** `m − d` (`noteLineCreditSplit`): si el neto en centavos se reparte exacto entre la
  cantidad facturada, cantidad × neto / cantidad; si no, 1 × neto. Lo usan la anulación desde un QR v3
  (`noteItemsFromQr`, y por eso también el texto firmado), el precio propuesto de la nota de crédito y
  su tope. Una línea regalada entera (neto 0) no va en la anulación (el core no admite precio 0) y
  una línea con descuento y cantidad con decimales va como 1 × neto. Sin descuento queda como antes
  (incluido el rechazo de las cantidades con decimales). Es la regla de `noteLines.ts` de la web.
- **Errores:** `DESCUENTO_EXCEDE_ITEM`, `DESCUENTO_INVALIDO`, `DESCUENTO_SIN_DESCRIPCION` y
  `DESCUENTO_NO_APLICA` tienen texto propio en `facturadorCodeMessages`.
- **Días de crédito:** el cobro ya los pedía (`PaymentTermsFields`). La factura a crédito muestra
  «Vence el» en su hoja y en las condiciones del PDF (`creditDueDate`): toma `vencePagoEl` del core
  (11/12: `fechaEmision + diasCredito`, solo a crédito; nulo de contado) y, si no llega (documentos
  de un core anterior), calcula fecha de emisión + `diasCredito`. Nunca usa `venceEl`: es solo la
  vigencia de la proforma.

## Revocar desde la web e indicadores de lo emitido (11-dic-2026)

- **Enlace de la web para revocar.** Apacuana solo revoca desde su SDK, que vive en la app, así que la
  web («Abrir la app SENIAT» y su QR) manda a `seniat://app/facturas/certificado`. go_router recibe
  `/facturas/certificado` y abre `InvoicingCertificateScreen`, que con el certificado activo muestra
  «Revocar certificado» (habilitado en las builds con el SDK, `AppConfig.sdkLivenessIncluded`; si no,
  «Disponible próximamente»). `PendingDeepLink` recuerda la ruta: si hay que iniciar sesión, se abre
  al entrar. Android: `intent-filter` `android:path="/facturas/certificado"` solo en `devDebug`, como
  los demás enlaces (`adb shell am start -a android.intent.action.VIEW -d
  "seniat://app/facturas/certificado"`). iOS sigue sin esquema registrado.
- **Textos del certificado.** Con el certificado del teléfono no se escribe ninguna clave al firmar:
  la pantalla del certificado lo dice («Cada firma la confirmas en este teléfono; los documentos del
  portal, escaneando su código QR.») y el paso de la clave de la solicitud explica que la clave
  protege el certificado y no se escribe para firmar.
- **Indicadores de «Emitidas»** (`issuedIndicators`, `IssuedIndicatorsCard`), con la regla de la web
  (`documentKpis`): «Total facturado (neto) sin IGTF» suma `totales.total` de facturas y notas de
  débito y resta las de crédito; no cuentan las proformas, las facturas anuladas ni la nota que anula
  una (la anulada se busca en toda la lista, aunque la búsqueda la deje fuera). «Documentos» cuenta
  facturas, proformas y notas, sin las proformas ya convertidas. Siguen a la búsqueda de la lista, como
  los de la web siguen a sus filtros. Diferencia con la web: allí la lista de emitidas incluye las
  proformas; aquí van en su pestaña, pero el indicador las cuenta igual.

## Resultado de la emisión y seguimiento (11-dic-2026)

Guía del core §12 (front) y §3.4.5 (móvil). Al emitir una factura o nota el core avisa por correo al
receptor en segundo plano; la emisión no lo espera. La app no envía nada: muestra el estado.

**Endpoint.** `GET /api/invoicing/documents/{id}/tracking` →
`{documentoId, eventos: [{tipo, estado, fecha, destino, intentos, comprobanteId, numeroComprobante}]}`,
en el orden del flujo; lo que no aplica no viene y los campos que no aplican vienen `null`. La proforma
trae `eventos: []`; un documento ajeno, 404 `NO_ENCONTRADO`.

| `tipo` | `estado` | Paso en «Seguimiento» |
|---|---|---|
| `EMITIDO` | `HECHO` | «Factura firmada y emitida» · Nº de control · fecha |
| `AVISO_RECEPTOR` | `ENVIADO` | «Aviso enviado al receptor» · «Al correo j***@…» (ya enmascarado) · fecha |
| | `PENDIENTE` | «Enviando aviso al receptor» (pendiente), con los intentos si son más de uno |
| | `SIN_CORREO` | «Sin aviso por correo»: no es error, lo ve en sus recibidas |
| | `FALLIDO` | «No se pudo avisar por correo» (marca de fallo) |
| `RETENCION_IVA` | `PENDIENTE` | Emisor: «Retención de IVA pendiente»; agente (recibido): «Falta la retención del IVA» |
| | `HECHA` | «Comprobante de retención emitido» · Nº · fecha, con el enlace «Ver el comprobante de retención» |

Un `tipo` desconocido se descarta en el DTO y un `estado` desconocido no se pinta.

**Piezas.** `DocumentTrackingDto` (data) → `DocumentTracking` / `DocumentTrackingEvent` (domain, a
mano por la lista). `FiscalDocumentsRepository.tracking(id)`. `document_tracking_logic.dart`:
`receiverNoticeOf` (texto y tono del resultado), `trackingEventsWith` (los pasos del detalle) e
`isReceiverNoticePending`. `DocumentTrackingNotifier` (`documentTrackingProvider(id)`, autoDispose,
sin reintento automático) y `ReceiverNoticeBanner`.

**Resultado de la emisión** (nueva factura, cobro rápido, nota y nota por QR): bajo el sello,
`ReceiverNoticeBanner` dice «Enviada al correo del receptor j***@…», «Enviando aviso al receptor…»,
«El receptor no tiene correo registrado: verá la factura en sus recibidas» o «No se pudo avisar por
correo; el receptor verá la factura en sus recibidas» («la nota de crédito/débito» en las notas). Sin
evento de aviso (factura a «Cliente») o si el seguimiento falla, no dice nada. El texto de la nueva
factura ya no promete el correo («La firmamos y se la enviamos a …»). «Ver la factura» / «Ver la
nota» abre el detalle del documento emitido.

**Detalle.** «Seguimiento» usa los eventos del core para la emisión, el aviso y la retención; la
contingencia (papel y registro) y la anulación siguen saliendo del documento. Sin la retención en el
core se mantiene la deducida de `/retenciones`. El enlace del comprobante abre
`withholdingVoucherPath(comprobanteId)` (sirve para el agente y el proveedor). La proforma no pide
el seguimiento.

**Refresco.** Mientras el aviso esté `PENDIENTE` el notifier vuelve a pedir el seguimiento cada 10 s,
hasta 12 veces (2 minutos; `TrackingRefreshPolicy`, la misma cuenta que la web). Al salir de la
pantalla el provider se descarta y el timer se cancela. La retención pendiente no refresca: depende
del receptor y puede tardar días. Un refresco fallido conserva lo que ya se veía.

**Errores.** Cualquier fallo del seguimiento (404, red, gateway sin la ruta) da `null`: no hay
mensaje de error. En el detalle quedan los pasos deducidos del documento, como antes del 11/12; en el
resultado, ningún aviso.

## Emisor formal e IGTF (11-dic-2026)

Guía del core §13 (front) y §3.4.6 (móvil). El tipo del emisor sale de su RIF en el padrón: la app no
lo elige ni lo envía (no había selector que quitar). `emisor.condicionIva` (`ORDINARIO`, `FORMAL` o
`null`) se lee en `FiscalPartyDto` como `FiscalParty.vatCondition` (`IssuerVatCondition`);
`emisor.especial` ya se leía.

- **Leyenda formal.** Con emisor `FORMAL` el core pone `leyendas[0]` = «CONTRIBUYENTE FORMAL · SIN
  DERECHO A CRÉDITO FISCAL». `documentLegends` (`issuer_condition.dart`) la separa de las demás,
  que el PDF reparte por posición (párrafo del IGTF, providencia, dirección del SENIAT y rango de
  control en el pie). La proforma no trae leyendas: se arma con `emisor.condicionIva`; sin dato, no
  se pone. Nunca sale dos veces. El PDF la pinta recuadrada, en negrita y centrada sobre las demás
  leyendas; la vista previa es el mismo PDF (`InvoicePdfView`).
- **Vista previa antes de firmar (13-dic).** `GET /api/invoicing/module` trae `condicionIva` y
  `especial` del padrón (`InvoicingModule.vatCondition` / `special`; `null` si tax-payer no
  respondió). `DocumentDraftNotifier` pone esa condición en el emisor del asistente
  (`issuerWithCondition`), así la vista previa de la factura, de la proforma y del cobro rápido
  (`draftDocument`) lleva la leyenda por `documentLegends`, igual que el documento emitido. La nota
  toma la condición de hoy (`NoteFormData.issuerVatCondition` → `noteDraftDocument`), no la de la
  factura que ajusta, porque el core consulta el padrón al emitirla. Sin dato no se pone. Los
  documentos ya emitidos siguen con la suya (no se tocan). Los despachos no llevan la leyenda del
  formal en el core, así que su vista no cambia.
- **IGTF sin cambios.** Todo pago en divisas, total o parcial, lleva el 3 % sea cual sea el emisor.
  El aviso del cobro en divisas lo dice (`foreignCurrencyIgtfNotice`: «Todo pago en divisas, total o
  parcial, lleva el IGTF del 3 %.»); el del mixto sigue explicando que va solo sobre la parte en
  divisas. La app no tenía textos del tipo «no percibes IGTF».

## Personalización: logo del emisor (11-dic-2026)

Guía del core §11 (front) y §3.4.4 (móvil). El contribuyente carga **una vez** su logo y sale en el PDF
de todos sus documentos (facturas, notas y proformas, también los ya emitidos), **debajo** del logo
del SENIAT. No se pide al facturar. Textos alineados con la web (`customization.ts`).

- **Endpoints** (`InvoiceLogoRepositoryImpl`, `/api/invoicing/customization/logo`; en el core
  `/api/v1/me/personalizacion/logo`, ruta del gateway aún sin desplegar):
  - `GET` → bytes con su `Content-Type` (`ResponseType.bytes`); 404 `LOGO_NO_CONFIGURADO` es «sin
    logo». El cuerpo de otros errores llega en bytes y se lee como JSON para `facturadorFailure`.
  - `PUT` multipart con la parte `logo` → 200 `{tipo, tamano, actualizadoEn}`. Con
    `RetryInterceptor.noRetryFlag` (un multipart no se reenvía tal cual); un 409 `CONFLICTO` se
    reintenta una vez con un multipart nuevo. 422 `LOGO_FORMATO_INVALIDO` y `LOGO_MUY_GRANDE` con
    mensaje propio (`facturadorCodeMessages`).
  - `DELETE` → 204, también si no había.
  - `GET /api/invoicing/module` trae `tieneLogo` (`InvoicingModule.hasLogo`): con `false` no se pide
    el logo; sin el campo (core anterior) se pide y el 404 resuelve.
- **Reglas en la app** (`domain/invoice_logo_logic.dart`): PNG, JPEG o WebP reconocido por los bytes
  (no por la extensión), hasta 2 MB y 4096 × 4096 píxeles leyendo solo la cabecera
  (`logoDimensionsOf`). `logoFileProblem` corta antes de subir con los mismos textos que la web.
- **Estado** (`InvoiceLogoNotifier` → `invoiceLogoProvider`, `keepAlive`, sin reintento automático):
  `AsyncValue<InvoiceLogo?>`; observa la cuenta y la sesión, así que otra identidad pide el suyo. Es
  la caché de la sesión: el core lo sirve `no-store` y cada PDF lo usa. `upload` y `remove` actualizan
  el estado e invalidan la caché del módulo.
- **PDF** (`buildInvoicePdf(issuerLogo:)`): columna con el logo del SENIAT (30 pt de alto) y debajo el
  del emisor en una caja de 120 × 34 pt, sin deformarlo, alineado a la izquierda (la caja de la web).
  Sin logo, el PDF es el de siempre. Un logo que el `pdf` no puede decodificar (el core solo valida la
  cabecera) se omite: el PDF se arma de nuevo sin él dentro del mismo isolate. Solo en documentos
  propios (`issuerLogoFor`: emisor = RIF de la cuenta); los recibidos salen sin logo. Lo inyectan
  `invoicePdfBuilderProvider` (descarga) e `invoicePdfRendererProvider` (vista en pantalla), así que
  vista y descarga coinciden; si el logo no se pudo leer, el PDF sale sin él.
- **Pantalla** (`InvoiceCustomizationScreen`, acceso rápido «Personalización» del inicio, sin
  depender del certificado): vista previa (`Image.memory`, con aviso si el teléfono no la dibuja),
  «Elegir imagen» / «Reemplazar el logo» y «Quitar el logo» con confirmación en hoja. La vista
  previa pone el logo dos veces, sin alterarlo ni invertirlo: «Así sale en tu factura» (fondo
  blanco) y «Sobre fondo oscuro» (`AppColors.brand900`); lado a lado si la tarjeta mide 320 px o
  más, uno debajo del otro si no.
- **Logo muy claro (14-dic-2026, igual que la web)**: un logo blanco o casi todo claro sobre fondo
  transparente no se ve en el papel blanco. `isLogoTooLight` (dominio, puro) recibe los píxeles RGBA
  sin premultiplicar: visible = alfa ≥ 32; claro = luminancia (0.2126 R + 0.7152 G + 0.0722 B)/255
  ≥ 0.85; muy claro si no hay visibles o si los claros son ≥ 90 % de los visibles. La pantalla
  muestra el aviso «Tu logo es muy claro: sobre el papel blanco de la factura casi no se verá. Usa
  una versión oscura o con fondo de color.» al elegir la imagen (en paralelo con la subida, sin
  bloquearla; si el core la rechaza, el aviso vuelve a ser el del logo guardado) y al abrir la
  pantalla con un logo guardado muy claro. La decodificación (`probeLogoLightness`,
  `presentation/logo_lightness_probe.dart`) usa el motor de Flutter (`dart:ui`,
  `instantiateImageCodec` con `targetWidth/targetHeight`): **no se agregó ningún paquete**. Para no
  recorrer 16 millones de píxeles, la imagen se decodifica ya reducida a 256 px en su lado mayor
  (`logoSampleSize`), sin deformarla ni agrandarla; para decidir si es clara alcanza. Si no se puede
  decodificar no se avisa. La pantalla recibe la revisión por parámetro (`lightnessProbe`), así los
  tests no decodifican imágenes.
- **Selector**: `ImagePickerService` (`core/device/image_picker_service.dart`) sobre `image_picker`,
  que ya estaba en el `pubspec` (galería y archivos; en Android el Photo Picker del sistema). No se
  agregó ningún paquete: `file_picker` no está aprobado y el Photo Picker deja buscar también en
  archivos. Las imágenes se suben sin recomprimir.
- **Fuera a propósito:** recortar o redimensionar en el teléfono (el core rechaza y el mensaje dice
  qué hacer) y el logo en los comprobantes de retención y los libros (la web tampoco).

## Moneda de referencia (11-dic-2026)

Guía del core §5.5 y móvil §3.4.1. El comercio elige en qué moneda se **muestra** el equivalente del
total: USD (por defecto), EUR, CNY, TRY o RUB. No cambia ningún monto: el documento sigue en bolívares
y `tasaBcv`, el IGTF y el pago mixto siguen en dólares. Textos y reglas alineados con la web
(`referenceCurrency.ts`, `ReferenceCurrencyField.tsx`).

- **Tasas:** `GET /api/invoicing/exchange-rates` (`FiscalDocumentsRepository.exchangeRates`) →
  `[{moneda, nombre, tasa, fechaValor, fuente, consultadaEn}]`, solo las vigentes, en orden USD, EUR,
  CNY, TRY, RUB; puede faltar cualquiera o venir vacía. `ExchangeRate` suma `currency` y `name` (sin
  `moneda` es USD). El `DocumentDraftNotifier` la lee junto con la tasa del dólar
  (`DraftContext.referenceRates`); si falla queda `null` y solo se ofrece el dólar
  (`referenceChoices`: la lista del core, con la tasa del dólar primero si la lista no la trae).
- **Selector** (`ReferenceCurrencyField`, «Moneda de referencia», opciones `EUR · Euro`). Desde el
  14-dic-2026 va **dentro del resumen** (`DocumentSummaryCard.referenceControl`), en la banda del
  total, debajo de «Equivalente en EUR: € x» y de una sola línea «Tasa BCV EUR: Bs. 1.014,0371 ·
  fecha valor 20/11/2026» (4 decimales, formato venezolano): al cambiarlo, el equivalente se
  recalcula al momento y la tasa no se repite en otro bloque. En la factura el paso de los ítems
  muestra ahora el resumen (`draft_items_summary`, en bolívares, sin IGTF) antes de «Cobrar», así
  el equivalente se ve y se cambia sin abrir la hoja; la hoja de «Cobrar» repite el equivalente sin
  el selector. En la proforma va en el resumen de la revisión, que ya no muestra aparte la tasa del
  dólar (`draft_rate` solo sale cuando no hay tasa). **Con una sola moneda con tasa (el dólar) el
  selector se muestra deshabilitado**, para que se sepa que existe; sin ninguna tasa no se muestra.
- **Vuelta a USD:** si la moneda elegida deja de estar entre las vigentes (al releer las tasas),
  `resolveReferenceCurrency` vuelve a USD y el selector avisa «El euro (EUR) ya no tiene tasa BCV
  vigente: el equivalente vuelve a mostrarse en dólares (USD).». La hoja de «Cobrar», abierta antes,
  no firma con otra moneda: devuelve ese aviso como error y hay que volver a abrirla.
- **Solicitud** (`ProformaRequest.reference`): `monedaReferencia` y `tasaReferencia` (la tasa tal cual
  la dio el core; la compara a 4 decimales → `TASA_BCV_DESACTUALIZADA`). Sin tasa de la moneda no
  viaja ninguna y el core usa USD. `TASA_BCV_DESACTUALIZADA` y `TASA_REFERENCIA_NO_DISPONIBLE` releen
  las dos tasas (`refreshExchangeRate`). `MONEDA_NO_SOPORTADA` y `TASA_REFERENCIA_NO_DISPONIBLE` tienen
  texto propio en `facturadorCodeMessages`. El cobro rápido no tiene selector: no manda moneda y el
  core usa USD. La factura que sale de una proforma conserva su moneda; las notas, la de la factura.
- **Respuesta** (`FiscalDocumentDto`): `monedaReferencia`, `tasaReferencia`, `fechaValorReferencia`,
  `totalReferencia`, `totalPagarReferencia` → `FiscalDocument.currencyEquivalent`
  (`CurrencyEquivalent`); nulo en los documentos anteriores al 11/12 o sin tasa.
- **Dónde se ve:** el resumen del borrador (`DocumentSummaryCard.reference`) lo muestra siempre que
  haya tasa, también en dólares («Equivalente en USD: US\$ 0,09»), con la tasa en la línea de abajo;
  sin moneda de referencia cae al «Equivale a US\$» del pago en divisas. En el documento emitido solo
  cuando la moneda no es el dólar (`showsReferenceEquivalent`): el equivalente en dólares ya lo
  muestran la línea del IVA del detalle y la columna USD del PDF. El detalle del
  documento, la misma línea bajo el monto (`referenceEquivalentLine`); el PDF, bajo el tipo de cambio
  BCV (Georama trae €, ¥, ₺ y ₽). La vista previa calcula el equivalente como el core: `total ÷ tasa`, a
  2 decimales. Diferencia con la web: su PDF repite la línea también en USD.

## Escanear el código del cliente (B3 QR)

Conecta el QR «Mi código para facturas» (B2) con la factura. Sin backend nuevo: el código solo lleva el
RIF y los datos se consultan igual que al escribirlo (`DocumentDraftNotifier.lookupClient`).

**Formato.** `SENIAT:RIF:<RIF sin guiones, en mayúsculas>`; `rifFromInvoiceQr` también acepta un RIF
suelto. Un texto que no es ninguno de los dos códigos de la app muestra el aviso del prototipo
(`invoiceQrRejection`, en `domain/invoice_qr.dart`): «No reconocemos ese código. Pídele al cliente que
abra «Mi código para facturas» en su app.»

**Lector (`QrReaderScreen`).** Primero prueba el QR del certificado (`onCode`, como en B2) y luego el del
cliente (`onClient(rif)`). Con `clientOnly` (lo usa el asistente) el QR del certificado se rechaza como
cualquier otro código. «Escribir el RIF» (`onTypeRif`) sale del prototipo (`Escaner`) y también se ofrece
si la cámara no está disponible; el router no lo pasa en `clientOnly`, porque el asistente ya tiene su
propio campo. Rutas: el lector `/facturas/qr` decide según lo leído. La tarjeta «Facturar con QR» del
inicio y el lector del encabezado (`HomeDestination.invoicingQrReader`) abren la misma ruta, así que los
dos llevan el código del cliente a `/facturas/cobrar?rif=` con `pushReplacement` (volver regresa a donde
se abrió el lector). Desde el asistente, `/facturas/qr?modo=cliente` se abre con `push<String>` y el RIF
vuelve con `pop`.

**«Facturar con QR» (`QuickChargeScreen`, `/facturas/cobrar`).** Son las fases `cobrar` y `emitida` del
prototipo (`FacturarQR.tsx`) y `rif` cuando se teclea el RIF. Reutiliza `DocumentDraftNotifier(proforma:
false)`: la búsqueda, la firma (`SignSheet`) y la emisión en dos pasos con su reintento seguro
(`signInvoice`); nada de eso se duplicó. Pasos: 1 leer o escribir el RIF, 2 «¿Qué le facturas?»
(ítems, forma de pago, totales), 3 «Revisa la factura» (el PDF del borrador con `draftDocument`, «Firmar y
emitir») y el resultado «Factura emitida» con «Facturar a otro cliente», «Ver la factura» y «Volver a
facturación».

- El código propio da «Es tu propio código. No puedes facturarte a ti mismo.» (escrito a mano: «Es tu
  propio RIF…», el texto del notifier). Un RIF que el registro no conoce (404) pide el nombre, como el
  asistente. Otro fallo de búsqueda ofrece «Reintentar».
- Los ítems usan `ContingencyItemsEditor(quickStyle: true)`: «Concepto» (arranca en «Venta de
  mercancía»; vacío se manda como «Venta»), «Monto sin IVA» con cantidad 1 y el selector 31 % / 16 % /
  8 % / Exento.
- Desde el 30/11, «Forma de pago» Bolívares | Divisas y «Condición de pago» Contado | Crédito (con el
  plazo), los mismos `PaymentTermsFields` del asistente, sin medio ni banco. El resultado dice «Pago:
  Bolívares» o «Divisas». Antes era una lista de medios del prototipo y siempre de contado.
- Sin certificado activo, los mismos textos bloqueantes del asistente (`certificateGateTexts`).

**Asistente, paso 1 (28/11).** Abre siempre con la letra y los dígitos: se quitó la pantalla intermedia del
escáner (`ClientScanBlock`) a pedido del SENIAT. Con `onScanClient`, debajo del botón «Buscar» va el enlace
«Prefiero escanear su código» (`draft_client_scan`), que llama a `onScanClient` de un toque; el RIF leído
se busca igual que uno escrito, y si el lector se cierra sin código el paso sigue en la búsqueda. El
subtítulo es «Escribe su RIF o su cédula, o escanea su código.» (sin `onScanClient`, «Escribe su RIF o su
cédula.»).

**Búsqueda por cédula (28/11).** El campo acepta el RIF con sus nueve dígitos o, con V o E, la cédula de uno
a ocho dígitos: `clientTaxIdOf` le agrega el dígito verificador (`personRifOf`, módulo 11 del SENIAT) y se
busca ese RIF. Igual en «Facturar con QR» (`QuickChargeScreen`).

**Diferencias con el prototipo.**

- Un RIF leído que no se encuentra, es el propio o está mal formado se muestra en la vista de escribir
  el RIF (campo con su error o el bloque del nombre), no en el bloque de escaneo, para poder corregirlo.
- La factura no pide ni muestra medio de pago ni banco (ni en el paso de pago, ni en el resumen, el detalle,
  el PDF o las notas): no forman parte del producto. «Pagar por internet» del estado de cuenta y su lista de
  bancos es el pago de impuestos y no cambia.
- Lugar de emisión fijo en `Caracas` y condición `Contado`; el asistente permite cambiarlos.
- Los ítems no tienen tarjeta de resumen propia del prototipo: se usa `DocumentSummaryCard`.
- El prototipo trae también la firma del portal web, la identificación y el certificado web; solo el QR
  del certificado (B2) se atiende.
- No hay revisión con casilla de confirmación: la hoja de firma ya es la confirmación, como en el
  prototipo.
- El lector es la pantalla de cámara de B2 (oscura), no la `Escaner` clara del prototipo; el bloque
  claro con el visor está en el asistente.

**Tests.** `qr_reader_screen_test.dart` (cliente → `onClient`, rechazo, `clientOnly`, «Escribir el RIF»),
`quick_charge_screen_test.dart` (búsqueda, propio, 404, reintento, RIF escrito, certificado,
divisas, crear una vez y convertir, resultado y grupo `responsive`), `document_wizard_test.dart` (grupo
«paso 1, escaneo del cliente» y `responsive`) y `invoicing_routes_test.dart` (el lector lleva el código
a `/facturas/cobrar`, `modo=cliente` devuelve el RIF y rechaza el certificado). 

## Certificado del teléfono (B1a)

Además del certificado que el SENIAT custodia en su HSM, la cuenta puede tener
un segundo certificado cuya llave privada **nace en el teléfono y nunca sale**.
B1a cubre la llave, el CSR, el alta y el estado; la firma de la conversión con
esa llave (`firmaDispositivo`) es B1b.

**Llave (Android).** Canal nativo `com.dlink.seniat/device_key`
(`DeviceKeyChannel.kt`, registrado en `MainActivity`): `generate(alias)` crea,
reemplazando la anterior, una llave EC P-256 no exportable en el
AndroidKeyStore (`PURPOSE_SIGN`, SHA-256, StrongBox si hay y TEE si no) que
exige autenticación del usuario con ventana de 30 s (API 30+: biometría fuerte
o credencial del dispositivo; API 26-29: validez de 30 s). Devuelve el
`SubjectPublicKeyInfo` DER. `sign(alias, bytes)` devuelve la firma
`SHA256withECDSA` en DER; `exists` y `delete` completan el canal. Errores como
`PlatformException`: `NOT_AUTHENTICATED`, `NO_LOCK_SCREEN`, `KEY_NOT_FOUND`,
`KEY_INVALIDATED`, `BAD_ARGUMENTS`, `DEVICE_KEY_FAILED`. iOS no lo implementa
todavía.

**Fachada Dart.** `SigningKeyService` (`lib/core/device/signing_key_service.dart`,
provider `signingKeyServiceProvider`) devuelve `Result` y nunca lanza. Se llamaba
`DeviceKeyService`; se renombró al unir `dev`, que trae su propio `DeviceKeyService`
(la llave del ingreso biométrico, sobre `biometric_signature`).
`DeviceKeyFailure.reason`: `unsupported` (sin implementación nativa, o sin
bloqueo de pantalla), `notAuthenticated`, `failed`.

**CSR.** `lib/core/crypto/` (Dart puro): `der.dart` (codificador DER mínimo),
`pkcs10.dart` (`CertificationRequestInfo` = versión 0, sujeto con un RDN
`CN = <RIF>` en UTF8String, el SPKI tal cual y `A0 00`; algoritmo
`ecdsa-with-SHA256` sin parámetros; firma en BIT STRING; PEM de 64 columnas) y
`device_csr.dart` (`buildDeviceCsr`: genera, arma, firma con la llave nativa).
El core solo valida que sea un PKCS#10 con llave P-256 y firma correcta; no
revisa el sujeto.

**Alta.** `CertificateRequestFlow.apply` confirma la biometría y, justo
después, pide el CSR con el alias `seniat_invoicing_<RIF>`; la solicitud lleva
`csrDispositivo` en la parte `datos`. Si la llave no se puede crear o usar
(iOS, sin bloqueo de pantalla, sin autenticación), la solicitud sigue **sin**
`csrDispositivo` y con un solo certificado; es silencioso y no registra nada.

**Estado y almacenamiento.** El DTO del certificado lee `dispositivo`
(`DeviceCertificate`, `null` si la solicitud no llevó CSR) y el del módulo lee
`certificado.estadoServidor` y `estadoDispositivo`
(`InvoicingModule.serverCertificateStatus`, `deviceCertificateStatus`,
`hasDeviceCertificate`). El estado efectivo sigue siendo `certificado.estado`
(activo solo si ambos lo están). Cuando `dispositivo.estado` es `ACTIVO` y trae
`certificadoPem`, `DeviceCertificateStore` lo guarda **una sola vez** en el
almacén seguro bajo `invoicing.device_cert.<RIF>`: al sincronizar, o al abrir
la pantalla si el módulo ya lo trae activo y no hay PEM. B1b lee
`hasDeviceCertificateProvider`. El PEM es público; la llave privada nunca se
envía ni se guarda en Dart.

**Después del alta (202).** `CertificateRequestFlow.apply` invalida, además de
`hasDeviceCertificateProvider` y `deviceSigningKeyProvider`, el inicio de
Facturar (`invoicingHomeProvider`), el módulo del certificado
(`certificateModuleProvider`) y la revisión (`certificateEnrollmentProvider`).
La pestaña Facturar sigue montada en el shell (`StatefulShellRoute.indexedStack`)
mientras se hace la solicitud: sin esto, al volver seguía diciendo «Solicita tu
certificado de facturación» y «Ver el estado» abría el estado viejo (reportado
por Apacuana el 23/11).

**Pantalla.** Si el módulo trae `estadoDispositivo`, bajo la tarjeta del estado
efectivo aparece una tarjeta con «Certificado del servidor» y «Certificado del
teléfono», cada uno con su etiqueta de estado (el mismo mapeo de la pantalla).

**Pruebas.** `test/core/crypto/pkcs10_test.dart` (incluye una comprobación con
`openssl req -noout -text` que se omite si no hay `openssl`),
`test/core/device/device_key_service_test.dart`,
`test/features/invoicing/data/device_certificate_dto_test.dart`, y los casos
nuevos de `certificate_request_notifier_test.dart` e
`invoicing_certificate_screen_test.dart`.

## Firma con el teléfono (B1b)

Cuando la cuenta tiene certificado del teléfono (`hasDeviceCertificateProvider`,
B1a), la conversión de proforma en factura se autoriza con la llave del
teléfono en lugar de la clave del certificado. Desde el 24-nov-2026 las notas
de crédito y débito también (ver «Notas firmadas con el teléfono»).

- **Contrato** (`POST /api/invoicing/proformas/{id}/conversion`): el cuerpo es
  `{"pin"}` o `{"firmaDispositivo": "<base64 de la firma DER>"}`. Con
  certificado del teléfono el core ignora el `pin` y exige `firmaDispositivo`:
  SHA256withECDSA sobre la `huella` de la proforma tal como la devolvió el core
  (bytes UTF-8). Errores: `CERTIFICADO_DISPOSITIVO_NO_ACTIVO`,
  `FIRMA_DISPOSITIVO_REQUERIDA` y `FIRMA_DISPOSITIVO_INVALIDA`; el `detail` ya
  viene en español y es lo que se muestra.
- **Dominio**: `ConversionAuthorization` (`domain/signing.dart`), sellada en
  `key(String)` y `device(String base64)`. `convertProforma` la recibe en
  lugar de la clave suelta; la implementación arma el cuerpo según la variante.
- **Firma**: `signFingerprintWithDevice` (`presentation/device_signer.dart`)
  firma `utf8(huella)` con la llave `seniat_invoicing_<RIF>` y devuelve base64.
  Si la llave pide autenticar de nuevo (`NOT_AUTHENTICATED`, ventana de 30 s)
  el mensaje es «Vuelve a confirmar con tu huella o tu rostro.»; otro fallo
  de la llave muestra su propio texto. Una proforma sin `huella` da un error
  claro y no se convierte nada.
- **Hoja de firma**: `SignSheet(requiresKey: false)` no tiene campo de clave.
  Tras la biometría llama a `onSign` directamente (con clave vacía, que el
  notifier ignora), muestra «Confirmarás con tu rostro o tu huella.» y deja
  los errores en la hoja con «Intentar de nuevo», que vuelve a pedir la
  biometría. El asistente, el cobro rápido y el detalle deciden `requiresKey`
  con el mismo provider que usan los notifiers (si no se puede leer, cuenta
  como que no hay certificado del teléfono).
- **Reintentos**: `signInvoice` crea la proforma una sola vez, guarda su
  `huella` y reutiliza la misma llave de idempotencia de la conversión; un
  reintento vuelve a firmar la huella de la MISMA proforma. `convert` del
  detalle toma la huella del documento cargado.
- **Sin certificado del teléfono** el flujo con clave no cambia.

**Notas firmadas con el teléfono (24-nov-2026).** La nota no tiene proforma ni huella antes de firmarse,
así que el teléfono firma un texto que el core arma igual desde la solicitud (`IntencionNota`):
`noteSigningIntent` en `domain/note_signing.dart`.

```text
NOTA_CREDITO
factura=<id de la factura>
tipoAjuste=<tipo>   (solo si la solicitud lo lleva)
motivo=<motivo>
item=<largo>:<descripcion>|<cantidad>|<precio>|<alicuota>   (una por item)
preciosIncluyenIva=false
llave=<Idempotency-Key>
```

- Precio sin ceros sobrantes (`centsAsDecimal`: `10050` → `100.5`), `largo` = `String.length` (UTF-16,
  igual que Java), descripción recortada a 250 como en el cuerpo (`noteItemDescription`), sin salto final.
  El vector compartido con el core está en `note_signing_test.dart` e `IntencionNotaTest`.
- **`tipoAjuste` (10-dic-2026).** Cuando la solicitud lleva `tipoAjuste`, va su línea justo después de
  `factura=` y antes de `motivo=`; sin él, el texto es idéntico al anterior (el core firma con el tipo
  tal como vino, no con el que deduce). Vector compartido nuevo: `IntencionNotaTest.VECTOR_CON_TIPO`
  (factura `3fa85f64-…`, `ERROR_PRECIO`, motivo «Se cobró la tarifa vieja», `Taller` 2 × 15000 `E`,
  llave `abc123`), en `note_signing_test.dart` junto al vector sin tipo.
- `NoteNotifier.issue` usa `conversionAuthorization` con ese texto y el diálogo «Firmar la nota de
  crédito|débito»; `issueNote` recibe la `ConversionAuthorization` y manda `pin` o `firmaDispositivo`. La
  `Idempotency-Key` va en el texto firmado y en la cabecera: un reintento reutiliza la misma llave y vuelve
  a firmar; editar la nota la renueva.
- `NoteScreen` abre `SignSheet(requiresKey: false)` cuando hay certificado del teléfono
  (`settleHasDeviceCertificate`). Sin la llave en este teléfono no se manda nada
  (`missingDeviceKeyMessage`).

## Llave y certificado del teléfono: comportamiento actual (19-nov-2026)

Reemplaza lo que digan las secciones B1a y B1b sobre alias, almacenamiento, biometría y cierre de
sesión. Se decidió priorizar la **compatibilidad**: hoy la llave solo nace con la solicitud del
certificado y el core no deja pedir de nuevo solo el del teléfono, así que perder o cambiar la llave
obliga a repedir el certificado en Apacuana.

- **Quién decide cómo se firma:** el core. Si el módulo trae `estadoDispositivo` (la solicitud llevó
  CSR), la conversión de la proforma va con `firmaDispositivo`; si no, con la clave. A una cuenta de
  teléfono nunca se le manda la clave (no se queman intentos). Las notas siguen la misma regla (24-nov).
- **Alcance:** el RIF (sin guiones, en mayúsculas). Llave heredada `seniat_invoicing_<RIF>` (la de la
  versión anterior) y llaves nuevas `seniat_invoicing_<RIF>_<tiempo>`. En el almacén seguro: el PEM en
  `invoicing.device_cert.<RIF>` (mismo nombre que la versión anterior), el puntero a la llave aceptada en
  `invoicing.device_key.<RIF>` y la solicitud en espera en `invoicing.device_key_pending.<RIF>`.
- **Qué llave se usa:** la del puntero; sin puntero, la heredada si existe. La heredada nunca se crea,
  se sobrescribe ni se borra.
- **Solicitud:** la llave nueva se crea con un alias propio, queda en espera y se adopta (puntero) solo
  cuando el core acepta (202). Un rechazo claro borra solo esa llave; un error de red o 5xx la conserva
  y el reintento reusa el mismo CSR. Las empresas (J/G/C) no generan llave todavía.
- **Biometría:** las llaves nuevas piden la biometría fuerte **en cada firma** (`BiometricPrompt` del
  sistema con `CryptoObject`, API 28+); el PIN del teléfono no las desbloquea. Las heredadas (y las de
  Android 8) tienen una ventana de 30 s: en API 29+ se abren con el aviso del sistema, que acepta
  también el PIN del teléfono; en API 26-28, con `local_auth` y un reintento.
- **Lo que no se hace, a propósito:** no se borra nada al cerrar sesión o cambiar de cuenta, y una huella
  nueva no invalida la llave.
- **PEM:** se guarda solo si su llave está en el teléfono; se reemplaza si difiere del que da el core.
- **Mensajes:** sin llave en el teléfono, «Este teléfono no tiene la llave del certificado. Solicítalo de
  nuevo desde este teléfono.»; llave perdida o invalidada, «Este teléfono ya no tiene la llave de tu
  certificado. Para volver a firmar facturas desde la app, solicita el certificado de nuevo.»

**Falla conocida y solución propuesta.** Con el alcance por RIF, en un teléfono compartido otra persona
de la misma empresa puede firmar con la llave usando su propia huella (y con el PIN del teléfono si la
llave es heredada); quien sepa el PIN puede además registrar una huella nueva. Solución: cuando el core
permita pedir de nuevo solo el certificado del teléfono, ligar la llave a usuario + RIF (adoptando la del
RIF en el primer uso) e invalidarla al registrar huellas nuevas.

**Pendiente:** si con una llave heredada activa se pide un certificado nuevo y se pierde la respuesta,
la llave en espera se adopta al ver el certificado activo aunque el activo sea el anterior. Arreglo:
comparar la llave pública en espera con la del PEM activo antes de adoptarla.

## Rendimiento, fase 1 (24-nov-2026)

Sin cambios de contrato con el backend: los mismos endpoints, cuerpos y respuestas.

**Esqueletos de carga.** El inicio (`InvoicingHomeSkeleton`), el detalle del documento
(`DocumentDetailSkeleton`) y los libros (`BooksSkeleton` en la primera carga y
`BookContentSkeleton` al cambiar de mes, con el selector a la vista) ya no muestran un
`CircularProgressIndicator`: pintan la forma de la pantalla con `Skeleton` de `core/widgets/`
(`presentation/widgets/invoicing_skeletons.dart`). La lista de contingencias usa
`DocumentRowsSkeleton`. Van dentro de una lista con el margen del contenido real y escalan con el
texto, así que entran en 320px con tipografía al 160% (hay tests). `Skeleton` late sin parar
(salvo con animaciones reducidas): igual que el spinner, `pumpAndSettle` no termina mientras se
ve uno y los tests de carga avanzan el reloj a pasos fijos.

**Módulo compartido (`InvoicingModuleCache`).** `GET /api/invoicing/module` lo pedían por separado
el inicio, `hasDeviceCertificate`, `certificateModule`, el asistente de factura/proforma y la nota.
Ahora todos leen `invoicingModuleCacheProvider` (`presentation/invoicing_module_cache.dart`):

- las lecturas simultáneas comparten una petición; un resultado bueno se reusa **30 s**
  (`invoicingModuleTtl`), contados desde que llegó;
- un fallo **no** se guarda, así que «Reintentar» siempre va a la red;
- se descarta al pedir el certificado (202 del alta), al **empezar** la sincronización del
  certificado (también la que corre tras revocar, aunque falle) y cuando el core rechaza la firma
  con `FIRMA_DISPOSITIVO_REQUERIDA` o `CERTIFICADO_DISPOSITIVO_NO_ACTIVO`;
- observa la cuenta y el usuario de la sesión: otra identidad o perfil arma una caché vacía.

No se invalida al emitir: una factura, una proforma o una nota no cambian el módulo (estado,
serie, vigencia, bloqueo y acciones; `bloqueadoHasta` no lo usa ninguna pantalla). Abrir la
pantalla del certificado **no** sincronizaba antes ni ahora: `certificateModule.build()` solo lee el
módulo (y recupera el PEM del teléfono); la sincronización con el ente certificador es `sync()`,
que pide la persona. Es una clase y no un `AsyncNotifier` con `keepAlive`+`Timer` a propósito: un
provider escuchado (el inicio queda montado) no puede vencer, e invalidarlo reconstruiría en
cascada pantallas con estado (el asistente a mitad de una factura).

**Subida de la cédula.** `POST /api/invoicing/certificate/requests` y
`POST /api/invoicing/certificate/correction` (multipart con la foto) usan
`Options(sendTimeout: kUploadSendTimeout)`, 60 s (`core/network/dio_client.dart`); el resto sigue
con los 20 s generales.

**Fuera del hilo de la interfaz.** El PDF de la factura y el del libro se arman y serializan en
otro isolate (`Isolate.run`): las fuentes y los logos se leen antes del bundle y cruzan como bytes
(`InvoicePdfAssets`, `BookPdfFonts`); `invoicePdfDocumentWith` / `bookPdfDocumentWith` son
síncronos y no tocan el bundle. La huella sha256 de la foto de contingencia (`photoSha256`) se
calcula en otro isolate desde 256 KiB; `usePhoto` ahora es asíncrono, la última foto elegida gana
y la cámara se cierra cuando la huella ya está. El PDF del comprobante de RIF no se tocó.

**Menos redibujos.** Los títulos del inicio, los libros y el detalle observan solo el nombre
(`sessionTaxpayerProvider.select`, `activeProfileProvider.select(profileContextLabel)`,
`invoicingAccountProvider.select`). La lista de documentos del inicio con su buscador es su propio
widget (`InvoicingDocumentsSection`): cada tecla redibuja solo esa parte (hay test que lo comprueba).

**Doble envío.** La búsqueda del RIF del asistente ignora un «Buscar» del teclado o del escáner
mientras otra está en curso; la de cobro rápido ignora un segundo toque que llega antes de
redibujar (`_searching` y la fase).

**Contingencias.** Las registradas se muestran de a 15 con «Ver más» (`ContingencyRegisteredList`,
`ShowMoreButton`, el mismo botón del inicio y de los libros).

**Lo que no se hizo.** La retención en paralelo con el documento en el detalle: hoy solo se pide
para facturas, y `GET /api/v1/retenciones/facturas/{id}` solo existe en el mock del prototipo (no
en core-facturador ni en core-backend), así que para una nota o una proforma daría un error
(aunque silencioso) por cada detalle abierto. Se deja secuencial hasta que el endpoint exista y se
sepa qué responde para documentos que no son facturas.

## Mi catálogo y alícuota adicional (24-nov-2026)

Contrato: `core-facturador/docs/GUIA_INTEGRACION_MOVIL.md` §3.4.2 y §3.4.3, `GUIA_INTEGRACION_FRONT.md`
§5.6 y §9. Diseño: prototipo de Daniel (`DOCUMENTACION.md` §8, §9 y §14), vista de celular.

### Alícuota adicional `A` (31 %)

> Renombrada el 24/11 de `L`/suntuaria a `A`/adicional, como el formulario oficial de IVA. El core
> cambió a la vez su contrato: código `A` y totales `baseAdicional` / `ivaAdicional` (antes
> `baseSuntuaria` / `ivaSuntuario`).

16 % general + 15 % de alícuota adicional (Ley del IVA, art. 61; el adicional puede quedar entre 15 %
y 20 % cuando fiscalización confirme: cambiaría la tasa, no el contrato).

- **Dominio:** `VatRate.additional` (`A`, 31). `VatRate.documentRates` (G, R, A, E) es lo que ofrecen
  la factura, la proforma, el cobro rápido y el catálogo; `VatRate.contingencyRates` (G, R, E) la
  contingencia. `label` «16 % + 15 %» y `optionLabel` «16 % + 15 % (adicional suntuario)» (desde el
  11-dic, como la web y el prototipo; antes «31 %»). Los rótulos de los resúmenes salen de
  `baseRowLabel` / `vatRowsOf` (`document_totals_logic.dart`).
- **Cálculo local** (vista previa y resumen): como el core, una sola tasa de 31 % sobre su propia base,
  redondeo half-up (`computeTotals`, `draftDocument`, `noteDraftDocument`). El ejemplo de la guía §5.6
  (A 1.000 + G 100 + 2 E de 50, en divisas: IVA 326,00, total 1.526,00, IGTF 45,78) está en
  `invoice_draft_logic_test.dart`. **No hay división entre 1,31**: la app siempre manda
  `preciosIncluyenIva: false` (no tiene modo de precios con IVA), así que no aplica.
- **Totales del documento:** `FiscalDocumentTotals.additionalBase` / `additionalVat` ← `baseAdicional`
  / `ivaAdicional`. Un documento sin los campos (anterior al 24-nov) da 0.
- **Dónde se ve (desglose 16 + 15, 11-dic):** el selector del ítem, el resumen (`DocumentSummaryCard`),
  la hoja del documento (`taxRows`) y el resumen de la nota muestran «Base imponible 16 % + 15 %» y el
  IVA partido en «IVA 16 % (base adicional)» = round(base × 16 %) e «IVA 15 % adicional» = `ivaAdicional`
  − lo anterior (`additionalVatSplit`: las dos partes suman siempre el IVA del core). El PDF
  (`invoicePdfTotalRows`) usa los mismos rótulos con dos decimales, como la web: «Base imponible
  16,00 % + 15,00 %», «IVA 16,00 % (base adicional)» e «IVA 15,00 % adicional». Todo **solo si hay
  montos A**. `lineRateText('A')` = «IVA 16 % + 15 % (adicional suntuario)»; en la columna «Alíc.» del
  PDF sale `(A)`. Los libros siguen con sus columnas `BASE 31 %` / `IVA 31 %`.
- **Notas:** heredan la alícuota de la línea (`noteSelectableLines` ya acepta `A`). La intención que
  firma el teléfono lleva solo la letra (`item=11:Caviar 50 g|1|131|A`, el mismo caso de
  `IntencionNotaTest`); el vector compartido no cambió.
- **Contingencia: sin `A`, a propósito.** El core-facturador no tiene contingencias: el registro va
  contra el mock local (ver «Contingencia (B11)»), y no hay contrato que diga si acepta `A`.
- **Libros:** desde el 30-nov el libro de ventas del core trae la alícuota adicional y la app la
  muestra en sus columnas `BASE 31 %` / `IVA 31 %`.
- **No se implementó la alícuota sugerida por la ley** (§10 del prototipo), por instrucción.

### Mi catálogo

Lo que el contribuyente vende o los servicios que presta, por secciones y con su alícuota. **No es
inventario:** sin existencias. Desde el 18-dic-2026 cada producto puede guardar su **precio sin IVA y la
moneda** en que se fija (bolívares, dólares o euros) para facturar más rápido; sin precio, se escribe en
cada factura como antes. Es del RIF del token.

> **Contrato pendiente con el core.** `precio` y `moneda` son campos nuevos de `Producto` que la demo ya
> guarda y devuelve, pero que el core real todavía no conoce: hay que acordarlos con Guillermo y Teo
> antes de integrar. La app los trata como opcionales (sin `precio`, el producto queda sin precio y sin
> `moneda`; con `precio` y sin `moneda`, bolívares).

**Endpoints** (gateway → `/api/v1/me/catalogo/**`; sin firma ni `Idempotency-Key`):

| Método | Ruta | Para qué |
|---|---|---|
| `GET` | `/api/invoicing/catalog` | `{secciones, productos, combos}` completo; la búsqueda es local |
| `POST` / `PUT` / `DELETE` | `/api/invoicing/catalog/sections[/{id}]` | `{nombre}`. Borrar deja sus productos y combos «Sin sección». 409 `SECCION_DUPLICADA` trae `seccionId` |
| `POST` / `PUT` / `DELETE` | `/api/invoicing/catalog/products[/{id}]` | `{nombre, alicuota, seccionId, codigo, precio, moneda}` (un código vacío no viaja; `precio` es un número con dos decimales y `moneda` `VES`, `USD` o `EUR`, y sin precio no viaja ninguno de los dos). Borrar lo saca de los combos y elimina el combo que queda con uno |
| `POST` / `PUT` / `DELETE` | `/api/invoicing/catalog/combos[/{id}]` | `{nombre, seccionId, componentes: [{productoId, cantidad}]}`, de 2 a 50 |
| `POST` | `/api/invoicing/catalog/usage` | `{productos, combos}` tras emitir; ids ajenos se ignoran |
| `POST` | `/api/invoicing/catalog/import` | **No se usa en la app** (ver abajo) |

Las escrituras van con `RetryInterceptor.noRetryFlag` (sin `Idempotency-Key`, un `POST` repetido
crearía dos veces lo mismo). Los ids se validan (`[A-Za-z0-9-]{1,64}`) antes de armar la ruta. Errores
con el `detail` del core (`facturadorFailure`).

**Capas.**

- `domain/entities/catalog.dart` (a mano, por las listas): `Catalog`, `CatalogSection`,
  `CatalogProduct`, `CatalogCombo`, `CatalogComboComponent`, `CatalogProductDraft`,
  `CatalogComboDraft`, `CatalogUsage` y `CatalogSectionConflict` (la `cause` de `SECCION_DUPLICADA`).
- `domain/catalog_logic.dart`: `CatalogIndex` (índice precalculado, `search`: desde 2 letras, hasta 6;
  empieza > alguna palabra empieza > contiene o lo contiene el código; a igualdad, más usos, y luego por
  nombre; sin tildes ni mayúsculas con `foldText`), `highlightParts`, `duplicateProduct`,
  `catalogHasName`, `sectionNamed`, `lineQuantityOf`, `productDetail` y `comboDetail`.
- `data/dtos/catalog_dto.dart` y `data/catalog_repository_impl.dart` (dio, como el resto de la
  feature). Un producto con una alícuota desconocida se descarta al listar.
- `presentation/catalog_notifier.dart`: `catalogProvider` (`CatalogNotifier`, `keepAlive`, sin
  reintento automático) y `catalogIndexProvider`.

**Precio y moneda.** `CatalogCurrency` (`VES`, `USD`, `EUR`) y `CatalogProduct.priceCents` (en céntimos de
su moneda). La factura siempre se calcula en bolívares: al elegir el producto, `catalogPriceInBolivares`
pasa un precio en divisas a bolívares con la tasa BCV vigente de esa moneda (la del dólar o la de
`referenceChoices`) y lo deja en el precio de la línea. Si hoy no hay tasa para esa moneda, la línea queda
con el precio vacío para escribirlo. La sugerencia muestra el precio («Víveres, Exento, US$ 4,50»). Al
«Guardar en mi catálogo» una línea ya con precio, ese precio (en bolívares) llena el formulario.

**Estados y caché.** `catalogProvider` es un `AsyncNotifier<Catalog>`: carga, dato o error con
«Reintentar» (`reload`). Es la caché simple del catálogo: lo comparten la pantalla y el editor de
ítems. **Cada escritura que sale bien lo vuelve a pedir** (el core aplica reglas que la app no repite:
combos que desaparecen, productos que pasan a «Sin sección»); mientras llega se sigue viendo el
anterior, y si esa lectura falla se descarta (`invalidateSelf`) y la próxima va a la red. Observa la
cuenta y el usuario de la sesión: otra identidad arma otro catálogo. `saveProduct(newSectionName:)`
crea primero la sección («Crear una sección nueva») o, con `SECCION_DUPLICADA`, usa la existente.
`recordUsage` nunca falla hacia afuera.

**Pantalla `CatalogScreen` (`/facturas/catalogo`).** Entrada: «Mi catálogo» en los accesos del inicio,
después de Proforma (no depende del módulo). Vista de celular del prototipo: selector de sección
(«Todas (n)», cada sección, «Combos (n)», «Sin sección (n)»), buscador por nombre o código, tarjetas con
el nombre en dos líneas y «Sección, 16 %» debajo (tocar edita; la papelera elimina), de 30 en 30 con
«Ver N más», «Arma tu catálogo» si está vacío y «Sin resultados» con «Ver todo». Barra fija abajo:
**Agregar producto** y **Más acciones** (Nuevo combo, Nueva sección y, con una sección elegida,
Renombrar o Eliminar esta sección). No navega: solo `onBack`.

- **Formularios en hoja inferior** (el panel lateral del prototipo no existe en el teléfono):
  `showCatalogProductSheet` (nombre en la factura 2-120, alícuota, sección con «Crear una sección
  nueva», código opcional ≤ 40; con el mismo nombre en la misma sección avisa con **Guardar igual** y
  **Ver el existente**, que pasa a editar ese) y `showCatalogComboSheet` (nombre, sección, productos con
  buscador, cantidad con − y + y **Quitar**, mínimo dos).
- **Eliminar** pide confirmar: «Las facturas ya emitidas conservan este ítem tal como salió», «También
  sale de: …» y qué combo se elimina por quedar con uno solo. El error del core queda en la hoja.

**En la factura, la proforma y el cobro rápido** (no en notas ni contingencia). `CatalogItemsHost`
(mixin de `DocumentWizard` y `QuickChargeScreen`) arma el `ItemsCatalog` que recibe
`ContingencyItemsEditor`; sin catálogo cargado (cargando o error) el editor es el de siempre.

- **Sugerencias** al escribir la descripción (`CatalogSuggestionList`, en línea bajo el campo: no tapa
  los de abajo): hasta 6, la coincidencia en negrita, «Sección, 16 %» o «Combo, N productos», y al final
  **Usar lo que escribiste**. Elegir un producto llena descripción y alícuota y **deja el precio**;
  aparece «De Mi catálogo, Sección». Editar la descripción le quita el origen.
- **Combos:** entran como **una línea por producto** con su alícuota, agrupadas bajo «Combo, N ítems»
  con **Quitar combo**. Cada línea se edita o se quita sola. Las cantidades de la app son enteras: un
  combo con `0.5` (armado en la web) entra redondeado y nunca menos de 1 (`lineQuantityOf`); el
  formulario de la app arma combos con cantidades enteras. En el cobro rápido, que no tiene cantidad, la
  línea muestra el campo si la cantidad no es 1.
- **Buscar en mi catálogo** (`showCatalogBrowseSheet`): buscador, secciones con su cantidad y Combos,
  casillas con cantidad (− / +), de 30 en 30, recuerda la última sección, pie «N seleccionados» y
  **Agregar N ítems**. Los ítems vacíos (en el cobro rápido, también el concepto propuesto) se
  reemplazan. Catálogo vacío: «Tu catálogo está listo para llenarse».
- **Guardar en mi catálogo:** bajo un ítem escrito a mano, si no hay otro con ese nombre. Abre el
  formulario lleno; al guardar sale «Guardado en Mi catálogo» y el ítem gana el origen.
- **El origen es solo de pantalla** (`CatalogOrigin`): no viaja en la proforma.
- **Usos:** tras emitir la factura con éxito (asistente y cobro rápido) se manda
  `POST /catalog/usage` con los productos y combos de las líneas, sin esperar. Si falla, no se reintenta
  ni se avisa: la factura ya está emitida. Guardar una proforma no suma usos (la guía los pide tras la
  conversión, y la conversión desde el detalle ya no conoce el origen de las líneas).

**Importar desde Excel: no está en la app.** Hace falta elegir un archivo `.csv` del teléfono y ningún
paquete aprobado lo permite: `image_picker` solo da imágenes y videos, `share_plus` solo comparte y
`file_picker` está prohibido sin aprobación. La alternativa sin paquetes sería un canal nativo
propio (`ACTION_OPEN_DOCUMENT` en Android y `UIDocumentPickerViewController` en iOS), que no se puede
verificar sin compilar en los dos sistemas. Queda en la web; el endpoint no se cableó.

**Tests.** `catalog_repository_impl_test.dart` (mapeo, cuerpos, `SECCION_DUPLICADA`, ids, usos),
`catalog_logic_test.dart` (orden, tildes, 2 letras, tope, 2.000 productos en < 50 ms, resaltado,
duplicados, cantidades), `catalog_notifier_test.dart` (carga, error sin reintento, recarga tras escribir,
recarga fallida, sección nueva o duplicada, usos que fallan, otra cuenta), `catalog_screen_test.dart`
(lista, filtro, búsqueda, «Ver más», vacío, error, agregar con A, duplicado, eliminar con combos, «Más
acciones», 320 px al 160 % con la barra de navegación y los dos formularios),
`document_wizard_catalog_test.dart` (sugerencias, «Usar lo que escribiste», combo y «Quitar combo»,
«Buscar en mi catálogo», «Guardar en mi catálogo», usos tras emitir con fallo ignorado, sin catálogo,
cobro rápido y 320 px al 160 %) y `contingency_items_editor_test.dart` (la contingencia sin `A`). La
alícuota adicional: `invoice_draft_logic_test.dart`, `note_logic_test.dart`, `note_signing_test.dart`,
`document_detail_logic_test.dart`, `fiscal_document_dto_test.dart` e `invoice_pdf_test.dart`.

## Facturar como empresa (26-nov-2026)

Decisión del 26/11: **la empresa tiene un solo certificado de facturación jurídico** (servidor, typeuser 8, en
el core) y **no tiene teléfono propio**. Cada autorizado firma con la llave de teléfono de **su alta personal**;
el core firma el XML con el certificado de la empresa.

- **Cuándo aplica.** Sesión de empresa abierta con `signin-switch`: RIF jurídico **y**
  `sessionLinksProvider.origin?.rif` presente (`_isCompany` en `invoicing_certificate_screen.dart`). Sin
  persona de origen la pantalla sigue con el alta normal.
- **Activar.** La pantalla muestra una nota (`certificate_company_note`) y el botón «Activar certificado de
  facturación electrónica» (`certificate_company_activate_button`). Llama a
  `CertificateRequestRepository.activateCompany()`, que envía `POST /api/invoicing/certificate/requests`
  (multipart) solo con `datos = {"aceptaCustodia": true}`: sin clave, sin cédula y sin CSR. El core arma la
  solicitud con los datos de la empresa, los de la persona (`profile/origin`) y su cédula del expediente
  personal; los documentos jurídicos los simula por ahora. Después la pantalla sincroniza el estado.
- **Firmar.** `deviceKeyRifOf` / `signingRifFor(taxId, personRif)` devuelven el RIF de la persona en una sesión
  de empresa: la llave del teléfono se busca por ese RIF, no por el de la empresa.
- **Errores.** 422 `CERTIFICADO_PERSONAL_REQUERIDO`: quien entró no tiene su certificado personal activo (debe
  activarlo en su cuenta personal). 422 `CERTIFICADO_YA_EXISTE`: otro autorizado ya lo activó; la pantalla lo
  consulta.
- **Tests.** `test/features/invoicing/presentation/signing_rif_test.dart` y el formulario de activación en
  `certificate_request_repository_impl_test.dart`.

## Llave del teléfono en iOS (26-nov-2026)

Hasta esta fecha iOS no tenía el canal `com.dlink.seniat/device_key`: `PlatformSigningKeyService` recibía
`MissingPluginException`, el alta saltaba el CSR (`_DeviceCsrSkip`) y se pedía solo el certificado del
servidor. Sin el registro del teléfono Apacuana no abría la fe de vida ni habilitaba la emisión
(`cangenerate` quedaba en `false`), así que el alta se quedaba en trámite.

`ios/Runner/DeviceKeyChannel.swift` es el par de `DeviceKeyChannel.kt`, con el mismo canal, los mismos métodos
y los mismos códigos de error; Dart no cambia.

- La llave es P-256, se crea en el Secure Enclave y no se puede exportar. `generate` devuelve el SPKI DER
  (encabezado fijo de P-256 más el punto de `SecKeyCopyExternalRepresentation`).
- `sign` firma con `ecdsaSignatureMessageX962SHA256` (DER) y pide Face ID o Touch ID en cada uso, con
  `.biometryAny`. Igual que en Android, registrar otro rostro no invalida la llave.
- En el simulador no hay Secure Enclave: el alta sigue sin certificado del teléfono.
- Se compila y se prueba en un iPhone físico desde macOS. No hay forma de compilarlo en Linux.

## Firmar una proforma desde su QR (23-nov-2026)

La web arma la proforma y la firma la hace la app: la web muestra el QR `seniat://app/factura?proforma=<id>`,
la app lo lee, abre esa proforma y la convierte en factura con la llave del teléfono y la biometría. La
conversión es la que ya existía («Convertir en factura», `firmaDispositivo`); lo nuevo es cómo se llega a ella.
El QR no lleva RIF: se firma con el de la sesión, y el core responde 404 si la proforma no es de esa cuenta
(ni como emisor ni como receptor).

**Entradas (las dos llegan a `/factura?proforma=<id>`):**
- El lector `/facturas/qr`: `proformaQrTarget` (`domain/proforma_qr.dart`, hermano de `certificateQrTarget`) acepta
  esquema `seniat`, host `app`, ruta exacta `/factura` y **un solo** parámetro `proforma` con un UUID estricto; el
  id se normaliza a minúsculas. Con `?modo=cliente` (el paso 1 de la factura) se rechaza, igual que el QR del
  certificado.
- El enlace profundo. `PendingDeepLink` recuerda `/factura` además de `/certificado`, así que sin sesión se
  guarda y se abre al entrar. La ruta valida el id otra vez (el enlace no pasa por el parser): un id que no es
  UUID, o sin el parámetro, muestra «Este enlace no es válido» con «Volver».
- Android: el `intent-filter` (`android:path="/factura"`, exacto) está **solo en `devDebug`**, como el del
  certificado. Probar con `adb shell am start -a android.intent.action.VIEW -d "seniat://app/factura?proforma=<uuid>"`.
  Para staging y prod hay que decidir antes App Links verificados (https); un esquema propio lo puede registrar
  cualquier app. iOS no tiene esquema registrado.

**Pantalla:** la ruta reutiliza `InvoiceDocumentScreen` (la proforma completa: lo que se ve es lo que se firma)
con `fromQr: true`, y `ValueKey(id)` para que otro QR sea otra proforma y otro estado. No hay pantalla nueva.

**Qué se puede hacer con una proforma** lo decide `proformaSignState(detail, now:)`
(`domain/document_detail_logic.dart`), una función pura con el reloj inyectado (`now` en la pantalla). De ella
depende `canConvert`:

| Estado | Cuándo | Qué se ve |
|---|---|---|
| `ProformaReceived` | la cuenta es el receptor | aviso «Esta proforma es para ti»; no se ofrece firmar. Vale también fuera del QR |
| `ProformaConverted(invoiceId)` | `PROFORMA_CONVERTIDA` | con `fromQr` y `invoiceId`, abre la factura (una sola vez, `pushReplacement`); sin `invoiceId`, un aviso que manda a Emitidas |
| `ProformaExpired` | `PROFORMA_VENCIDA`, o vigente con `venceEl` ya pasado | aviso «Esta proforma venció» y etiqueta «Vencida»; no se ofrece firmar. Vale en toda la pantalla de proforma, no solo desde el QR |
| `ProformaSignable` | propia, vigente y sin convertir | «Convertir en factura» |

- **404 con `fromQr`:** «Esta proforma no es de tu cuenta», con la pista de cambiar al perfil de la empresa, y
  «Volver» en lugar de «Reintentar» (reintentar no la va a traer). Otros fallos siguen ofreciendo «Reintentar».
- **`PROFORMA_YA_CONVERTIDA` al firmar** (por ejemplo, la web se adelantó o hubo un intento anterior):
  `DocumentDetailNotifier.convert` consulta la proforma y, si está convertida y trae `facturaId`, devuelve esa
  factura (`SignDone`) en lugar del error. Si no se puede saber, queda el mensaje del core.
- **Certificado del teléfono no activo o revocación en curso:** se confía en el `detail` del core, que es el mensaje
  que ya existía. No hay chequeo previo en la app.
- **Cuenta sin llave del teléfono:** sin cambios (firma con clave); no habrá cuentas así.
- **Volver:** la ruta `/factura` y la de documento van a `Routes.home` cuando no hay nada debajo en la pila (se
  entró por el enlace, o se abrió la factura en su lugar).

**Fuera de alcance:** notas de crédito y débito (siguen con clave), el intent-filter fuera de `devDebug`, iOS, y
mostrar la proforma antes de que la web la guarde. Pruebas: `proforma_qr_test`, `pending_deep_link_test`,
`document_detail_logic_test` (`proformaSignState`), `qr_reader_screen_test`, `invoice_document_screen_test`
(grupo «desde el QR de firma»), `document_detail_notifier_test`, `invoicing_routes_test` y
`proforma_qr_flow_test` (del QR a la factura con un repositorio falso).

## Firmar una nota desde su QR (24-nov-2026)

La web arma la nota de crédito o de débito completa (motivo, líneas y montos) y la muestra en un QR. La app la revisa, la firma con la llave del teléfono y hace el POST. Es el hermano de «Firmar una proforma desde su QR» y reusa sus piezas: `PendingDeepLink`, el lector, el intent-filter de devDebug, `SignSheet`, `noteProvider` y las filas de la nota normal (`NoteFacts`, `noteSummaryRows`).

### Contrato del QR (v1 del 24-nov, v2 y v3 del 10-dic; la web usa los mismos valores)

`seniat://app/nota?d=<base64url sin relleno de un JSON UTF-8>`. Solo el parámetro `d`. El enlace completo no pasa de 1370 caracteres (`noteQrMaxUrlLength`: QR versión 30,
corrección M, modo byte; medido en la web generando el QR real: v20 = 666, v25 = 997, v30 = 1370). Hasta el
10-dic-2026 era 666 (versión 20); el motivo libre de la v3 lo subió. El peor caso realista, una crédito con
motivo de 250 con tildes y 10 líneas, mide 842 caracteres (versión 23).

```json
{"v":3,"t":"NC"|"ND","f":"<uuid factura>","j":"DEVOLUCION"|"ANULACION"|"ERROR_PRECIO","m":"<motivo>","k":"<uuid v4>","i":[[línea,cantidad,céntimos],...],"c":<total con IVA en céntimos>}
```

La web emite la v3 (todo documento se firma por QR en la app, así que el motivo libre de la nota de crédito
tiene que viajar en el QR). La app lee la v1 (`[línea,céntimos]`, cantidad 1), la v2 y la v3; otra versión
pide actualizar la app. Claves en el orden `v,t,f,j,m,k,i|a,c`, sin espacios. La v2 es la v3 sin `j`.

- `t` es `NC` o `ND`. En `ND`, `m` es uno de `NoteKind.reasons`, tal cual, y `j` no puede venir.
- **v3, `NC`:** `j` es obligatorio y es el `tipoAjuste` (`NoteAdjustmentType.fromCode`; ausente o desconocido
  → QR inválido). `m` es el motivo libre: de 1 a 250 unidades UTF-16 (`noteReasonMaxLength`), no solo
  espacios y sin `\n` ni `\r` (el core rechaza los saltos con 422 `MOTIVO_INVALIDO`); si no cumple, QR
  inválido. La app manda `tipoAjuste = j` y `motivo = m` tal cual, en el cuerpo y en el texto firmado.
- **v1 y v2, `NC`:** no traen `j` (si lo traen, QR inválido) y `m` es la etiqueta de un `NoteAdjustmentType`
  (los motivos fijos de antes, sin «Descuento posterior»): la app deduce el tipo de `m`
  (`NoteAdjustmentType.fromLegacyReason`), lo manda como `tipoAjuste` y lo firma, con `m` como motivo.
- `k` cumple `^[A-Za-z0-9_-]{16,100}$` y es la `Idempotency-Key`.
- `i` es una lista no vacía sin líneas repetidas de `[línea, cantidad, céntimos]` (v2; `[línea, céntimos]` en v1), con enteros de 1 a 10^12 y la cantidad hasta 99999. `céntimos` es el precio de cada unidad sin IVA. `c` es entero positivo.
- Anulación: en lugar de `i` va `"a":1`. Solo en crédito: en la v3 con `j` = `ANULACION` (y `m` libre); en la v1 y
  la v2, con el motivo «Anulación de la operación».
- Un enlace de más de 1370 caracteres la web no lo emite (avisa «Esta nota es muy larga para el QR»,
  `NOTE_QR_TOO_LONG`) y la app lo rechaza. Son todas las líneas de la factura tal cual.
- El QR no trae descripción ni alícuota: salen de la línea de la factura (solo `G`, `R`, `E`), con la cantidad y el precio de cada uno del QR. Así la app no puede firmar algo distinto de lo que la web mostró.
- **Vector v3 compartido (10-dic-2026).** `test/fixtures/invoicing/note_qr_vector.json` es copia exacta del
  `tests/modules/invoicing/fixtures/note-qr-vector.json` de la web (tope 1370, una factura y tres casos:
  crédito por líneas, débito por líneas y anulación). `note_qr_shared_vector_test.dart` comprueba, para cada
  caso, que el `d` del enlace es el JSON byte a byte, la lectura (tipo, motivo, llave, total), los ítems
  cruzados con la factura y el texto que firma el teléfono, armado a mano desde el vector. Si la web lo
  cambia, se vuelve a copiar. Además, `note_qr_test.dart` fija la crédito v3 `ERROR_PRECIO` «Se cobró la
  tarifa vieja» (`k=0f6e2d1c-3b4a-4c5d-8e7f-a1b2c3d4e5f6`, `i=[[1,1,1000]]`, `c=1160`) con el mismo `d` que
  emite la web.
- Vector compartido (la web lo usa igual): factura `3fa85f64-5717-4562-b3fc-2c963f66afa6`, `NC`, motivo «Error en el precio (facturé de más)», `k=9b2c1e4a-7d3f-4a8e-b1c2-5e6f7a8b9c0d`, `i=[[1,1000]]`, `c=1160`. Claves del JSON en el orden `v,t,f,m,k,i,c` y sin espacios. Está en `note_qr_test.dart` y en `invoicing_routes_test.dart`. Vector v2: misma factura y `k`, motivo «Devolución de bienes o servicios», `i=[[2,2,3000]]`, `c=6000` (en `note_qr_test.dart` y en el `noteQr.test.ts` de la web).

### Piezas

- `domain/note_qr.dart`: `parseNoteQr` (estricto: clave desconocida, `v` distinto de 1, 2 y 3 → «actualiza la app», `j` y motivo libre de la v3, uuid, `k`, `i`, rangos, anulación) y `noteQrTarget` (solo la forma del enlace, para el lector). La pantalla explica cada rechazo en vez de dejar al lector callado.
- `domain/note_logic.dart`: `noteItemsFromQr` cruza el QR con la factura. Rechaza con «El código no coincide con la factura» si una línea no existe, si no cumple `noteLineError` (en crédito: la cantidad facturada y el monto de la línea) o si el total recalculado (`computeTotals`) no es `c`. En la anulación toma todas las líneas con su cantidad y precio unitario; con `preciosIncluyenIva` de la factura, el total que se compara es el de la factura.
- `domain/note_signing.dart`: `noteSigningIntent` ahora lleva `pricesIncludeVat` (por omisión `false`, como antes). Solo la anulación de una factura con IVA incluido lo manda en `true`; el repositorio (`issueNote`) manda el mismo valor en `preciosIncluyenIva`.
- `NoteNotifier.issueFromQr`: firma con la llave del teléfono y usa la `k` del QR como `Idempotency-Key` (abrir el mismo QR dos veces devuelve la misma nota). Nunca usa la clave. Después comprueba que la nota emitida sea de la factura `f`, del tipo pedido y de total `c`; si no, no la da por emitida. `issue` ahora llama `onSigningFailure` (`FIRMA_DISPOSITIVO_REQUERIDA` invalida el modo) y `confirmBiometrics` usa `confirmBiometricsBeforeSigning`: con la llave del teléfono ya no se pide la biometría dos veces (corrige también la nota normal).
- `NoteFormData.deviceCertificateStatus`: el estado del certificado del teléfono, para decidir la pantalla.
- `presentation/screens/note_qr_screen.dart`: `NoteQrScreen`.

### Pantalla `NoteQrScreen` (`/nota?d=...`)

Nada se edita: se firma tal cual o se cierra. Estados, en orden:

| Estado | Qué se ve |
|---|---|
| Código ilegible, de otra versión o fuera del contrato | «No pudimos leer el código» y el motivo; no se consulta nada |
| Cargando / error de red | Spinner / «No pudimos cargar la factura» y «Reintentar» |
| 404 de la factura, o factura de otro emisor | «Esta factura no es de tu cuenta.» |
| El documento no es una factura / está anulada | Mensaje sin firma |
| Cuenta sin llave del teléfono (`estadoDispositivo == null`) | Aviso y «Ir a la nota de la app» (la pantalla de nota existente). Nunca se firma con otro modo |
| Certificado del teléfono no activo / del servidor no activo | Mensaje y «Ver el certificado»; sin firma |
| El QR no cuadra con la factura | «El código no coincide con la factura.» |
| Listo | Resumen (factura, cliente, tipo de ajuste en las de crédito, motivo, ítems, base, IVA y total) y «Firmar y emitir» (`SignSheet` sin campo de clave) |
| Emitida | «Nota de … emitida» con número, número de control y «Ver la nota» |

Los errores del core (`REVOCACION_EN_CURSO`, `MOTIVO_INVALIDO`, `NOTA_CREDITO_EXCEDE_SALDO`, `TASA_*`, `FIRMA_DISPOSITIVO_*`) quedan en la hoja con su `detail`, y el reintento reusa la misma `k`.

### Rutas e integración

- `Routes.signNote = '/nota'`, parámetro `d`. La pantalla se recrea por el contenido (`ValueKey(d)`); «Volver» sin nada debajo va al Inicio.
- `PendingDeepLink` recuerda `/nota` si el enlace llega sin sesión.
- El lector acepta `certificateQrTarget ?? proformaQrTarget ?? noteQrTarget` (no en modo `clientOnly`).
- `android/app/src/devDebug/AndroidManifest.xml`: intent-filter `android:path="/nota"`, solo devDebug, como el de `/factura`. En `main` e iOS hacen falta App Links / Universal Links (fuera de alcance).
  `adb shell am start -a android.intent.action.VIEW -d "seniat://app/nota?d=<base64url>"`.

### Qué quedó afuera a propósito

- Anulación de facturas con cantidades con decimales: la app no las maneja (`ContingencyItem.quantity` es entero) y no firma algo que no puede armar igual que el core. Muestra «Esta anulación incluye cantidades con decimales…». Pendiente: aceptar cantidades decimales en la intención y en el POST.
- El IGTF en las notas (se pregunta a Teo); la app firma sin IGTF como el core.
- La espera de 10 min de la web cuando la app ya falló (se mejora aparte).

### Prueba E2E con teléfono (P6, se hace al final)

Con un teléfono con certificado del teléfono activo y la web de la rama `feature/v2_implementacion_core_facturador`:

1. Factura emitida por la cuenta, con al menos dos líneas (una `G` y una `E`). Desde la web, nota de crédito: marcar una línea, motivo «Error en el precio (facturé de más)», monto menor al de la línea. Sale el QR.
2. Leer el QR con «Escanear código» de la app (y, aparte, con la cámara del sistema en devDebug: abre `/nota` directo). Revisar el resumen contra lo que muestra la web (ítems, IVA, total). Firmar: debe salir un solo diálogo biométrico del sistema. La web detecta la nota.
3. Repetir leyendo el mismo QR: debe devolver la misma nota (misma `k`), sin duplicar.
4. Nota de débito, y anulación de una factura sin decimales: lo mismo.
5. Negativos: QR de una factura de otra cuenta (404, «no es de tu cuenta»); factura ya anulada; cuenta sin llave del teléfono (aviso y botón a la nota de la app); certificado del teléfono no activo; QR alterado a mano (c distinto: «no coincide»); QR sin sesión abierta (se recuerda y abre tras el login).

## Órdenes de entrega y guías de despacho (B7, 12-dic-2026)

Documentos que amparan el traslado de la mercancía, sin precios ni IVA. Contrato: guía móvil
del core §3.11 (`docs/GUIA_INTEGRACION_MOVIL.md`) y guía del front §14.

- **Orden de entrega** (`ORDEN_ENTREGA`): sale de una factura emitida, con cuánto se entrega de
  cada línea (sin pasar de lo pendiente), o sin factura como **traslado interno**. Nace
  `ENTREGADA`.
- **Guía de despacho** (`GUIA_DESPACHO`): mercancía que sale antes de facturar. Lleva
  destinatario y motivo (`VENTA`, `CONSIGNACION`, `TRASLADO_ALMACENES`, `REPARACION`,
  `DEVOLUCION`, `OTRO` con descripción). Estados `PENDIENTE_FACTURAR → FACTURADA → ENTREGADA`.
  La factura que la ampara la cita en `guiaReferida` (art. 58), y después se registra en la guía.

### Reglas de documentos (reunión del 18-dic-2026)

- **Referencias.** La nota de crédito cita a la factura (`referencia`: número, control, fecha) y la
  factura nunca cita a la nota: solo dice «Anulada, compensada con nota de crédito». La orden o guía
  emitida **después** de la factura la cita con tipo, número y número de control («Entrega de la
  factura Nº … · control … · fecha»); la emitida **antes** la cita después la factura (`guiaReferida`:
  «Ref. Guía de despacho» / «Ref. Orden de entrega» en la hoja y en el PDF de la factura), y la guía
  pasa a decir «Facturada en la factura Nº … · control … · fecha».
- **Una guía por factura (provisional).** Mientras una factura tenga una guía de despacho vigente la
  app no deja emitir otra (`activeGuideOf`, pantalla «Esta factura ya tiene su guía» con «Ver la
  guía»); una anulada no cuenta y las órdenes de entrega no entran. Lo valida Teo con Tributos y
  quizá se consulte a Lima: si cambia, se quita `activeGuideOf` de `DispatchNewScreen`.
- **Vehículo y conductor.** `transporte` suma, todos opcionales (hasta 50 caracteres), `marca`,
  `modelo`, `numeroTransporte`, `licencia` y `contacto`. **Campos nuevos del core por acordar con
  Guillermo y Teo**; la app los manda y lee si existen y los despachos de antes se ven igual. No
  entran en el texto que firma el teléfono (`dispatchSigningIntent`): si el core los firma, hay que
  cambiar el texto a la vez. El PDF y la hoja los muestran en tres líneas: *Vehículo*: vehículo /
  marca y modelo / placa y nº de transporte; *Conductor*: nombre / identificación y tipo de licencia /
  nro. de contacto (`dispatchTransportLines`). Un dato que no se dio no sale, y una línea sin datos
  tampoco.
- **Tipo de vehículo y licencia (21-dic-2026).** El formulario pide el **tipo de vehículo**
  (obligatorio): moto, automóvil, camioneta, van, camión ligero, camión pesado o gandola
  (`VehicleType`). Al elegirlo, un aviso dice la licencia que exige (`2DA`, `3RA`, `4TA` o `5TA`);
  el campo libre «Tipo de licencia» ya no está. `transporte` suma `tipoVehiculo` (código del core,
  p. ej. `CAMION_LIGERO`) y `licencia` sale de ese tipo. **Por acordar con Guillermo y Teo:** que el
  core valide el tipo, fije la licencia (la app solo la muestra) y devuelva ambos; la tabla viene de
  la regla del 16/12 (Ley de Transporte Terrestre, art. 67 y su Reglamento), con la cita sin verificar
  contra la Gaceta. Un tipo que la app no conoce se ignora al leer. En la primera línea del bloque
  *Vehículo* va «Tipo de vehículo» junto a «Vehículo».
- **Documento con letra (21-dic-2026).** El RIF o cédula del destinatario y la cédula del conductor
  usan `DocumentNumberField`, el mismo campo de Facturación: la letra se elige en una hoja (V, E, J,
  P, G, C, en ese orden) y los dígitos se escriben aparte. El destinatario va como RIF
  (`clientTaxIdOf`: una cédula V o E se convierte en su RIF de 9 dígitos); la cédula del conductor va
  tal cual, letra y dígitos (`V12345678`).
- **Sin huecos en el PDF.** Un despacho sin motivo (los de antes) no muestra «Motivo:» vacío; la
  factura vive en su propia línea y se acortó el espacio entre la firma y las leyendas.

### Endpoints (por el gateway, cliente `invoicingDio`)

| Método y ruta | Uso |
|---|---|
| `GET /api/invoicing/dispatches?tipo=&estado=` | Listado con filtros opcionales |
| `POST /api/invoicing/dispatches` | Emitir; cabecera `Idempotency-Key`; `pin` o `firmaDispositivo` |
| `GET /api/invoicing/dispatches/{id}` y `/{id}/xml` | Detalle y XML firmado |
| `POST /api/invoicing/dispatches/{id}/invoice` `{facturaId}` | Guía `PENDIENTE_FACTURAR → FACTURADA` |
| `POST /api/invoicing/dispatches/{id}/delivery` | Guía `FACTURADA → ENTREGADA` |
| `GET /api/invoicing/documents/{id}/dispatches` | Estado de entrega de la factura (`SIN_ENTREGAS`, `PARCIAL`, `COMPLETA`), lo pendiente por línea y sus órdenes |

En el core son `/api/v1/me/despachos…` (`MisDespachosController`); la app usa las rutas del
gateway como el resto de facturación. **No verificado contra el gateway desplegado.**

La proforma manda `guiaReferida` (solo el id) y el documento la devuelve resuelta
(`{id, numero, numeroControl, fechaEmision}`), que la app muestra en el detalle y en el PDF de la
factura («Guía de despacho»).

### Firma

Como las notas: `conversionAuthorization` firma `dispatchSigningIntent` (la `IntencionDespacho`
de §3.11: UTF-8, sin salto final, `item=<lineaFactura>|<cantidad>|<len>:<unidad>|<len>:<desc>`,
cantidad sin ceros sobrantes, campos ausentes vacíos, el emisor no entra) con la llave del
teléfono, o autoriza la clave. La `Idempotency-Key` se reusa en un reintento igual y se estrena si
la solicitud cambia. Las cantidades viajan como millonésimas (`QuantityMicros`) para no perder
decimales; en el cuerpo, entero si no tiene decimales. Los vectores 1 y 2 de §3.11 se prueban byte
a byte (`dispatch_signing_test.dart`).

### Piezas

- `domain/entities/dispatch.dart` (entities a mano: tienen listas), `dispatch_logic.dart`
  (cantidades, transiciones, textos, mensajes de §14.4), `dispatch_signing.dart`,
  `dispatch_qr.dart`, `dispatch_repository.dart`.
- `data/dispatch_api.dart`, `data/dtos/dispatch_dto.dart`, `data/dispatch_pdf.dart` (PDF propio:
  logos, partes, condiciones, transporte, líneas sin precios, firma, la leyenda «No lleva precios
  ni IVA…» y las leyendas del core; el logo del emisor como en los demás PDF).
- `presentation/dispatch_providers.dart` (listado, detalle con sus transiciones, guías pendientes
  para la proforma, estado de entrega de la factura, facturas que citan una guía),
  `dispatch_wizard_notifier.dart` (asistente y QR), pantallas `dispatches_screen.dart`,
  `dispatch_screen.dart`, `dispatch_new_screen.dart`, `dispatch_qr_screen.dart` y la sección
  `InvoiceDeliveriesSection` («Despacho de la mercancía») del detalle de una factura emitida.
- Acceso rápido «Despachos» en el inicio de facturación (solo si la cuenta emite). El campo
  «Guía de despacho» de la proforma solo aparece si hay guías pendientes de facturar.

### Errores (§14.4)

`dispatchCodeMessages` da un texto propio a cada `codigo` (`ENTREGA_EXCEDE_PENDIENTE` conserva las
cifras del `detail` del core). El detalle recarga la guía ante `DESPACHO_MODIFICADO`,
`GUIA_YA_FACTURADA`, `GUIA_SIN_FACTURA` y `DESPACHO_YA_ENTREGADO`. Los de la clave (`PIN_*`)
siguen el camino de siempre de `SignSheet`.

### QR de la web (`/despacho?d=...`, contrato v1 del 11-dic)

`seniat://app/despacho?d=<base64url sin relleno del JSON UTF-8>`, tope 1370 caracteres (QR v30-M,
igual que las notas). Claves en orden `v, t, f, m, md, dr, dn, d, ft, p, vh, cc, cn, i, e, k`;
una clave va solo si el cuerpo lleva el campo. `t` `OE`/`GD`; `i` =
`[[lineaFactura|null, "cantidad canónica", unidad, descripcion|null], …]`; `e` = `[nombre,
domicilio]`, solo sin factura y fuera de la intención; `k` la `Idempotency-Key`.

`parseDispatchQr` valida la forma (claves conocidas, textos no vacíos y sin control, cantidad
canónica, línea de factura sí o no según haya factura, la guía con destinatario, el emisor solo
sin factura, `k` en minúsculas) y arma la `DispatchRequest`; las reglas de negocio las valida el
core. `DispatchQrScreen` la muestra sin edición y firma con la llave del teléfono y `k`. Sin llave
del teléfono ofrece el asistente de la app; con algún certificado inactivo, el certificado.

El vector es el de la web, copiado byte a byte en
`test/fixtures/invoicing/dispatch_qr_vector.json`: por cada caso se prueban el JSON del enlace, la
lectura (el cuerpo igual al del vector) y la intención byte a byte. Las rutas: `Routes.signDispatch`,
`PendingDeepLink` y el lector (`… ?? dispatchQrTarget`), y el intent-filter de devDebug
(`adb shell am start -a android.intent.action.VIEW -d "seniat://app/despacho?d=<base64url>"`).

### Decisiones

- El emisor de un despacho sin factura sale de `taxpayer(account.taxId)` (nombre y domicilio).
- Los textos se recortan en la UI y se limitan con `maxLength`; el DTO no los toca, para que el
  cuerpo y la intención sean siempre iguales.
- La sección de la factura y el campo de la proforma solo se dibujan con su callback o con guías
  pendientes, para no tocar las pruebas de pantallas que no los usan.
- Sin icono de camión en el set Lucide vendorizado (agregarlo pide red): se usa `navigation`.

### Qué quedó afuera

- Anular un despacho: llegó con el flujo único (15-dic, ver abajo).
- Probar el PDF con datos reales y las rutas contra el gateway desplegado.


### Factura desde la guía (14-dic-2026)

Cuatro comportamientos del prototipo de Vercel, iguales a los de la web:

- **«Facturar esta guía»** (botón principal en el detalle de una guía propia pendiente de facturar;
  «Registrar factura» queda como secundario). `DispatchScreen.onInvoiceGuide` le pasa la guía al
  router, que abre `InvoiceNewScreen` con la guía en `extra` (`fromGuide`). El asistente arranca
  citándola, con un ítem por línea con descripción (`guideInvoiceItems`: descripción y cantidad,
  precio vacío, IVA general; sin ninguna, un ítem en blanco) y con el RIF del destinatario escrito
  y buscado en el directorio tras el primer cuadro (`guideInvoiceClientTaxId`; si es el propio
  emisor no se carga). Un aviso fijo dice qué guía cita. `_request()` manda `guiaReferida` en la
  proforma **o** en la factura que salió de una guía.
- **Enlace automático**: apenas se emite una factura que cita una guía (el cobro del asistente y
  la conversión de una proforma, `DocumentDetailNotifier.convert` en sus dos salidas buenas),
  `guideInvoiceLinkerProvider` llama a `POST /dispatches/{id}/invoice` sin esperar. Es de mejor
  esfuerzo: un fallo no se muestra y la guía sigue pendiente para «Registrar factura». Si sale
  bien, recarga las guías pendientes, el listado y el detalle de la guía.
- **Período cerrado**: si el mes de emisión de la guía en Caracas (UTC-4 fijo) es anterior al
  mes en curso (`guideFromClosedPeriod`, reloj inyectable en `DispatchScreen.now`), el detalle
  avisa «La mercancía salió en {mes de año}, un mes ya cerrado.» (sin citar artículo: la regla
  es de la Providencia 0071, art. 20, y cambia de número con la 00093) y los dos botones de facturar esperan a «Entiendo el riesgo y quiero facturar
  igualmente».
- **Unidad como lista** en el asistente del despacho: `dispatchUnits` (UND, CAJA, BULTO, PAQ, DOC,
  PAR, KG, TON, LT, M3; UND por defecto) con `CatalogSelectField`. Viaja el código como texto;
  una unidad que no esté en la lista se conserva como opción (`dispatchUnitOptions`).

Decisiones: desde el 18/12 la factura admite cantidades con decimales (ver «Cantidades con decimales
(18-dic-2026)»), así que una línea con decimales llega con su cantidad tal cual (`2,5`). El aviso del período cerrado no bloquea
del todo: es del contribuyente decidir con su contador.

### Leyenda del documento de origen (14-dic-2026)

Como la nota dice qué factura afecta, el despacho dice de qué factura sale o en cuál se facturó
(lo pidió Teo; textos del prototipo de Vercel, iguales a los de la web). `dispatchInvoiceLegend`
arma el dato «Factura» que comparten el detalle y el PDF (`dispatchFacts`):

- Orden de una factura: «Entrega de la factura Nº X · control Y · dd/mm/aaaa».
- Orden sin factura: «No aplica (traslado interno, sin venta)».
- Guía facturada: «Facturada en la factura Nº X del dd/mm/aaaa».
- Guía pendiente: en el detalle, «Pendiente: la factura debe indicar el número y la fecha de este
  documento»; en el PDF (`pdf: true`), «Pendiente de facturar (la factura indicará…)».

Reemplaza los rótulos anteriores («Factura registrada», «Traslado interno, sin factura»). La
factura ya mostraba la guía que cita y sus órdenes de entrega; eso no cambia.

- **Muestras (14-dic-2026):** la ayuda del motivo «Otro» (`otherReasonHint`) advierte que regalar
  mercancía no se ampara con una orden o guía (retiro gravado, Ley del IVA art. 4.3); llevarla a una
  feria y traerla de vuelta sí.

### Flujo único de órdenes y guías (15-dic-2026)

Contrato de la rama `feature/fe_despacho-flujo-unico` del core (decisiones D1-D8 y U5-U23): orden
y guía son **el mismo documento** con dos nombres y dos series. Lo que cambió en la app:

- **Estado en tres datos** (`Dispatch.validity`, `billing`, `deliveredAt`): `vigencia`
  `EMITIDA`/`ANULADA` (con `anuladaEn` y `motivoAnulacion`), `facturacion`
  `NO_APLICA`/`PENDIENTE`/`FACTURADA` y `entregadaEn`. `estado` sigue llegando derivado y se
  conserva para el filtro del listado. Si un core anterior no manda `facturacion`, el DTO la
  deduce del `estado` y de la factura. El detalle muestra «Estado» con los tres datos
  (`dispatchStateFacts`) y la etiqueta `dispatchStateLabel`; el anulado, un aviso con fecha y
  motivo (también en el PDF).
- **Precio y peso**: `conPrecios`, `totalReferencial` y `pesoTotalKg` del documento; por línea
  `precioUnitario`, `subtotal`, `pesoUnitarioKg`, `pesoTotalKg` y `pesoKg` (el efectivo). En la
  app el precio va en céntimos y el peso en gramos (`WeightGrams`). Reglas de precio
  (`dispatchPriceMode`): obligatorio en `VENTA`, ninguno en `TRASLADO_ALMACENES`, opcional en
  los demás («Incluir precios»), y con factura los copia el core (no se escriben). Peso por línea
  obligatorio salvo en KG, TON, LT y M3 (`dispatchWeightRequired`); KG precarga 1 kg y TON 1000 kg
  de peso unitario; el total de la línea, si se escribe, manda y borra el unitario.
- **Asistente**: el tipo es una opción (`SegmentedChoice`) y el motivo se pide siempre (con
  factura es `VENTA`). Desde una factura se puede crear orden **o** guía
  (`InvoiceDeliveriesSection.onNewDispatch`, dos botones); la sección lista ambas.
- **Facturar desde el documento**: «Facturar esta orden/guía» (`canInvoiceDispatch`: vigente y
  `facturacion=PENDIENTE`) abre la factura con `fromGuide`. Las líneas se copian 1:1
  (`ContingencyItemsEditor.fixedLines`: descripción y cantidad fijas, sin agregar ni quitar, sin
  catálogo ni promociones), con el precio del documento precargado y editable. La proforma ofrece
  orden o guía pendiente (`invoiceableDispatchesProvider`, `GET ?facturacion=PENDIENTE`) y manda
  `guiaReferida` **y** `despachoReferido` con el mismo id (el core acepta ambos). La factura
  muestra «Ref. Orden de entrega Nº…» o «Ref. Guía de despacho Nº…» según
  `guiaReferida.tipo` (sin tipo, guía).
- **«Registrar factura» desaparece**: el core vincula el despacho al emitir la factura que lo cita.
  `guideInvoiceLinkerProvider` **se queda** como respaldo idempotente: con el core desplegado hoy
  (sin vínculo automático) sigue registrando la factura; con el nuevo es un 200 sin efecto que
  además refresca listados. **Respaldo temporal**: se quita en la web (`linkGuideAfterIssue`) y en
  la app, junto con el envío de `guiaReferida`, cuando el core del flujo único esté en dev.
- **Marcar entregada**: pide confirmación («Una vez entregada no se puede anular; solo se cierra al
  facturarla»), la muestra entregada con un SnackBar «Marcada como entregada · Deshacer» de 15 s y
  solo entonces llama al core. Si la pantalla se cierra antes, manda en el acto con
  `dispatchDeliverySenderProvider` (keepAlive, para no usar `ref` tras `dispose`). Se puede
  marcar en cualquier facturación mientras esté vigente.
- **Anular**: `POST /api/invoicing/dispatches/{id}/void` `{motivo}` (en el core
  `/despachos/{id}/anulacion`). Pide un motivo obligatorio (hasta 250). Solo se ofrece cuando el
  core lo permitiría (`canVoidDispatch`): vigente, sin entregar y, si está facturado, solo el que
  nació de la factura.
- **Firma v2**: `dispatchSigningIntent` arma la `IntencionDespacho` v2 (`v2` en la primera
  línea, `conPrecios=` y `item=…|<precio>|<pesoUnit>|<pesoTotal>`). Los vectores `guiaV2` y
  `ordenV2` del core se prueban byte a byte. `conPrecios` sin declarar (`DispatchRequest.withPrices
  == null`, el QR sin `cp` o el despacho de una factura) no viaja en el cuerpo y firma `false`.
- **QR v2** (vector de la web del 15-dic, copiado en `test/fixtures/invoicing/dispatch_qr_vector.json`):
  `"v":2`, `cp` (booleano, opcional) e `i` de 7 elementos
  `[lineaFactura|null, cantidad, unidad, descripcion|null, precio|null, pesoUnit|null,
  pesoTotal|null]`. La v1 (4 elementos, sin `cp`) se sigue leyendo; las dos se firman v2. Orden y
  guía pueden citar factura y el destinatario puede faltar (traslado): esas reglas las valida el
  core.
- **Errores nuevos** en `dispatchErrorText`: `UNIDAD_INVALIDA`, `PRECIO_*`, `PESO_*`,
  `DESPACHO_NO_FACTURABLE`, `DESPACHO_YA_FACTURADO`, `DESPACHO_ANULADO`, `DESPACHO_ENTREGADO`,
  `DESPACHO_FACTURADO`, `MOTIVO_ANULACION_REQUERIDO`; `FACTURA_NO_COINCIDE_DESPACHO` conserva el
  `detail` del core (dice qué línea difiere). El detalle recarga ante los de estado.

Problemas conocidos y pendientes:

- **Cantidades con decimales**: resuelto el 18/12 (la factura las admite y copia la del despacho; ya no
  existe `guideInvoiceBlocker`). Las **notas** siguen con cantidades enteras.
- Con factura, el asistente no muestra el precio por línea (lo copia el core; calcular el neto en
  la app quedó afuera).
- El peso de KG/TON se precarga en la app; el core no lo deriva solo si falta.
- **No verificado** contra un core desplegado con este contrato ni en teléfono; la ruta `/void`
  del gateway no está desplegada.

### Cantidades con decimales (18-dic-2026)

Rama `cantidades-decimales`. La cantidad de un ítem de la factura y la proforma admite **hasta 6 decimales**
(antes solo enteros de 1 a 99999). Decidido por el usuario; el core la acepta.

- **Campo** («¿Cuántos?», `QuantityStepper`, y «Cantidad» de la contingencia): acepta coma o punto, hasta 5
  enteros y 6 decimales. Los botones − y + suman o restan uno (− no baja una cantidad que ya es 1 o menos).
  Reglas en `quantity_logic.dart`: `itemQuantityOf` (lee el texto como número, reusando `parseQuantity` de
  los despachos), `itemQuantityProblem` (indica la cantidad / usa hasta 6 decimales / máximo 99.999).
- **Monto de la línea** (`amountCentsOf`): cantidad por precio con redondeo half-up al céntimo, sin errores de
  coma flotante: la cantidad se lleva a millonésimas y se multiplica la parte entera y la fraccionaria por
  separado (1,005 × Bs. 1,00 = 1,01; con `double` daba 1,00). `ContingencyItem.quantity` pasó de `int` a
  `double` y `amountCents` usa esa función; el IVA y los totales siguen redondeando por alícuota.
- **Vista previa, resumen y PDF**: `formatQuantity` muestra «2,5» y «0,000001» (sin notación científica).
- **JSON**: `cantidad` viaja entera si lo es (`2`) y con decimales si no (`2.5`), `itemQuantityJson`. El
  texto que firma el teléfono en las notas conserva la forma de antes para las enteras.
- **Factura desde una orden o guía**: una cantidad con decimales se copia tal cual (`quantityTextOfMicros`) y
  ya no bloquea la emisión.
- **Notas**: siguen con cantidades enteras (`NoteLineDraft`, `noteMaxQuantity`); pendiente si el core las
  admite con decimales.
- **A acordar con el core**: que `cantidad` acepte hasta 6 decimales en proformas, facturas y notas, y que el
  XML firmado la escriba con esa precisión. La demo ya lo valida (`items[n].cantidad admite hasta 6
  decimales`).
## Alícuota sugerida por tipo de bien y UT (19-dic-2026)

Como la web y el prototipo V2: mientras se escribe un ítem, la app **sugiere** la alícuota; nunca la cambia
por su cuenta.

- **Reglas** (`domain/vat_suggestion_logic.dart`, `vatRules`): referenciales, las mismas de snt-web, a
  validar con el Equipo Tributario. Relojes y joyas: 16 % + 15 % si el precio **unitario** supera 100 UT
  (si no, 16 %); vehículos 3.000 UT; motocicletas 1.000 UT; embarcaciones, aeronaves y armas: siempre
  16 % + 15 %; alimentos de primera necesidad, medicamentos y libros: exentos.
- **UT:** `taxUnitCents = 4300` (Bs. 43,00), fijo en la app. Lo ideal es que lo publique el core (cambia por
  providencia). El precio que se compara es el unitario sin IVA, el que escribe el usuario.
- **`suggestVat(descripcion, precioEnCentimos)`** reconoce el bien por la descripción (sin importar
  mayúsculas ni acentos, mínimo 3 letras) y devuelve la alícuota y la razón («Relojes: precio unitario mayor
  a 100 UT (Bs. 4.300,00).»). Sin precio explica el umbral. **`searchVatCategories(texto)`**: buscador
  predictivo por comienzo de palabra (máx. 4; la coincidencia exacta primero).
- **Pantalla** (`presentation/widgets/vat_suggestion_box.dart`), bajo el selector de IVA del ítem: aviso
  verde «Alícuota sugerida: …» si ya está elegida; amarillo con el botón «Usar …» si no; y, si todavía no se
  reconoce el bien, las categorías como fichas (al tocar una se pone su alícuota y, con la descripción
  vacía, su nombre). Se activa con `ContingencyItemsEditor(suggestVat: true)` en el asistente de factura y
  proforma y en Cobrar rápido; no sale en líneas fijas de un despacho ni en la contingencia (la alícuota
  sale del papel).
- **Sin cambios en el core.** Pendiente de acordar con Teo y Tributos: validar las reglas y de dónde sale la UT.
## Reporte X: el IVA del mes por alícuota (19-dic-2026)

Como la web y V2. El resumen del mes de Facturación (`MonthSummaryCard`) tiene, plegado detrás de «Ver el IVA
por alícuota», el **Reporte X**: una lectura del período (no cierra ni reinicia contadores) con el IVA
**separado por alícuota**, no en un solo número.

- **Cálculo** (`domain/invoicing_home_logic.dart`, `rateReportOf`, que usa `summarizeMonth`): con los
  mismos documentos fiscales ya cargados, sin llamar al core. Por alícuota, la base y el IVA con el signo de
  cada documento (la nota de crédito resta, la de débito suma; una factura anulada sigue contando y la nota
  que la anula la compensa, como el total facturado). Solo salen las alícuotas con movimiento: Exento
  (base, sin IVA), 8 %, 16 % y 16 % + 15 % adicional, esta con su IVA partido «del 16 %» y «del 15 %
  adicional» (`additionalVatSplit`, repartido por documento).
- **`MonthSummary`** suma `rateRows`, `invoiceCount`, `creditNoteCount`, `debitNoteCount` e `igtfCents`.
- **Pantalla:** tras las filas por alícuota, «IVA del período» (= `vatCents`), «Facturas · NC · ND» e «IGTF
  percibido» (solo si hay). Sin movimiento no sale el enlace.
- **Pendiente con Tributos:** el 28/11 se quitó el IVA de esta tarjeta porque faltaba confirmar si va en esta
  vista y si se desglosa por alícuota; esto lo devuelve desglosado, como la web. Si no lo confirman, se
  quita el enlace (el cálculo queda).
## Plazo para entregar el comprobante de IVA (19-dic-2026)

Como la web y V2: el comprobante de retención de IVA se entrega al proveedor dentro de los **2 días hábiles
siguientes al fin de la quincena** del documento (días 1 a 15 o 16 a fin de mes).

- **Cálculo** (`domain/withholding_logic.dart`): `withholdingDeadline(fechaDelDocumento)` cuenta 2 días
  hábiles (lunes a viernes, en hora de Caracas) desde el fin de la quincena; `withholdingOverdue(plazo, día)`
  compara por día de Caracas (el último día del plazo aún está a tiempo); `withholdingDeadlineNotice` arma el
  texto y si va en alerta.
- **Antes de firmar** (`WithholdingScreen`): aviso «Plazo para entregarlo al proveedor: hasta el dd/mm/aaaa»;
  si hoy ya pasó, aviso amarillo «Fuera de plazo». No bloquea: se puede emitir igual.
- **Comprobante emitido** (`WithholdingVoucherView`, lo ven agente y proveedor): el mismo plazo, calculado con
  la fecha del documento retenido (o la de emisión si falta) y comparado con el día en que se emitió; si se
  emitió tarde, «Emitido fuera de plazo».
- **Orientativo:** no considera feriados. La regla es de la providencia SNAT/2015/0049 y está por validar con
  el Equipo Tributario; el core no la publica ni la valida (si la quiere hacer cumplir, sería un código de
  error nuevo del core, hoy no hay).
## Nota de crédito: barra de saldo y rebajas posteriores (19-dic-2026)

Como la web y V2, dos ayudas en la pantalla de la nota de crédito:

- **Barra de saldo** (`presentation/widgets/credit_balance_bar.dart`): bajo los datos de la factura, «Saldo por
  acreditar» con una barra en tres tramos (lo que ya acreditaron las notas vigentes, lo que acredita esta nota
  y lo que quedaría) y una leyenda «Ya acreditado … · Esta nota … · Quedaría …». Si la nota pasa del saldo, su
  tramo va en rojo y se mantiene el aviso y el bloqueo de siempre (`note_exceeds`). El saldo es el que ya
  calculaba la app (`creditedCents`, `availableCreditCents`, sobre el total de la factura). La nota de débito no
  lleva barra.
- **Descuentos y rebajas posteriores** (`fiscal_note.dart`, `noteReasonError`): si el motivo de una nota de
  crédito habla de «descuento», «rebaja» o «bonificación», no pasa: «Los descuentos y rebajas posteriores a la
  venta no se documentan con una nota de crédito. Usa devolución, anulación o error en el precio.» Es una ayuda
  por el texto escrito (se burla cambiando la palabra), no una validación fiscal.
- **Por acordar:** con Tributos, si la regla (V2 y web) es exacta; con Teo, que el core también la haga cumplir
  por el tipo de ajuste. El motivo del tipo `ERROR_PRECIO`, `DEVOLUCION` o `ANULACION` no cambia.
## Borrador local de factura y proforma (19-dic-2026)

Como V2: lo que el asistente tiene escrito se puede **guardar en este teléfono** y retomar después. No es un
documento: no existe en el core, no tiene número ni valor fiscal, y no se comparte con la web.

- **Guardar:** en el paso de los ítems, «Guardar como borrador» (sale en cuanto hay una descripción o un
  precio; no sale en «Facturar esta orden/guía», cuyas líneas son fijas). Guarda el tipo de cliente (general o
  el RIF para volver a buscarlo: los datos del cliente no se guardan), el lugar de emisión, los ítems tal cual
  se escribieron (descripción, cantidad, precio, alícuota) y las promociones. La forma de pago no: se elige al
  cobrar.
- **Retomar:** al abrir una factura (o proforma) nueva, si hay un borrador y el asistente está en blanco, el
  paso 1 muestra «Tienes un borrador» (fecha, ítems y cliente) con «Retomar» y «Descartar». Una factura general
  sigue en los ítems; con un cliente, se vuelve a buscar su RIF y se sigue desde ahí.
- **Se borra** al emitir la factura, al guardar la proforma o al descartarlo. Hay uno por cuenta y por tipo
  (factura / proforma).
- **Dónde:** `domain/local_invoice_draft.dart` (datos y JSON tolerante: un valor dañado se ignora),
  `data/local_draft_store.dart` y `presentation/local_draft_providers.dart`. Va en el **almacenamiento seguro**
  del teléfono (`SecureStorage`, el mismo de los tokens), sin paquetes nuevos: un borrador lleva el RIF de
  clientes y precios. No sale del teléfono; no se sincroniza entre dispositivos.
- **Sin cambios en el core.**
## Planilla de IVA, forma 99030 (C1, 19/12/2026)

En Libros, debajo de «Lo que declaras», aparece **«Planilla de IVA · forma 99030»** con el total a pagar (casilla 90)
y «Ver las casillas»: los 48 conceptos de la forma en tres partes (Débitos fiscales, Créditos fiscales y Total a
pagar), cada uno con su número de casilla y su monto. **Solo para consultar**: la declaración no se presenta
desde la app (eso es C2).

- El core calcula las casillas; la app no suma ni resta nada. `Forma99030` guarda el monto en céntimos por número
  de casilla (`amountOf`, 0 si el core no la manda). El formulario (conceptos y casillas) es el mismo de la web y
  vive en `domain/forma99030_layout.dart` (`forma99030Lines`).
- Los conceptos que esta forma no llena (sustitutivas, cesiones, percepciones) se ven en 0 con «No aplica en esta
  declaración»; los que arrastran del mes anterior dicen «Viene de la declaración anterior».
- **⚠ Contrato propuesto, por acordar con Guillermo y Teo:** `GET /api/invoicing/books/forma-99030?periodo=AAAAMM`
  responde `{ "periodo": "202610", "casillas": { "42": 250000.00, "43": 40000.00, ... } }` con los montos en
  bolívares y la clave de cada casilla como texto. El core de hoy no lo publica: con 404 `BooksApi.forma99030`
  responde `Success(null)` y la planilla no se dibuja.
- `BooksNotifier` la pide junto con los dos libros y el resumen (`BooksData.forma99030`); si falla, solo se oculta.
- Archivos: `domain/entities/forma99030.dart`, `domain/forma99030_layout.dart`, `data/dtos/forma99030_dto.dart`,
  `presentation/widgets/forma99030_card.dart`. Pruebas: `forma99030_test.dart` (forma, DTO, API, tarjeta) y el
  grupo «planilla de la forma 99030» de `books_screen_test.dart`.

## Presentar la declaración de IVA (C2, 19/12/2026)

Debajo de la planilla, `VatDeclarationCard` deja **presentar la declaración del mes**: «Presentar la declaración»
abre la hoja de firma compartida (`SignSheet`: huella o clave, como la retención) con el mes, el tipo y el total a
pagar, y al firmar muestra el estado, el número de planilla y la fecha. Si el core lo permite, ofrece «Presentar una
sustitutiva». **La app no decide nada fiscal**: si el mes se puede presentar o sustituir, y por qué no, lo dice el
core. Lo de pagarla (planilla, banco) no se toca: sigue en «Pagar por internet».

- **Lo que se firma** (`vatDeclarationSigningIntent`): `DECLARACION_IVA`, `forma=99030`, `periodo`, `monto` en
  céntimos (el total que se vio), `sustitutiva` y la `llave` de idempotencia. Si los libros cambiaron mientras se
  revisaba, el core rechaza con `MONTO_DESACTUALIZADO` en vez de presentar otra cifra.
- Una llave por solicitud (monto y tipo): un reintento tras un fallo la reusa; otra cifra estrena otra.
- **⚠ Contrato propuesto, por acordar con Guillermo y Teo** (`DeclarationPaths.vat`):
  - `GET /api/invoicing/declarations/vat?periodo=AAAAMM` → `{ periodo, declaracion?, puedePresentar,
    puedeSustituir, motivo? }`. Con 404 el core no lo tiene y la tarjeta se oculta.
  - `POST` mismo path con `Idempotency-Key`: `{ periodo, montoAPagar (Bs.), sustitutiva, pin | firmaDispositivo }`
    → `{ id, periodo, estado, montoAPagar, fechaPresentacion, numeroPlanilla?, sustitutiva }`. Estados:
    `EN_PROCESO`, `PENDIENTE_PAGO`, `PAGADA`, `SIN_PAGO`, `ANULADA`. Códigos que la app explica:
    `PERIODO_NO_TERMINADO`, `MONTO_DESACTUALIZADO`, `DECLARACION_YA_PRESENTADA`, `CERTIFICADO_REQUERIDO`
    (más `PIN_INVALIDO` / `PIN_BLOQUEADO` como en las demás firmas).
- Archivos: `domain/entities/vat_declaration.dart`, `domain/vat_declaration_logic.dart`,
  `domain/declarations_repository.dart`, `data/declarations_api.dart`, `data/dtos/vat_declaration_dto.dart`,
  `presentation/declarations_notifier.dart`, `presentation/widgets/vat_declaration_card.dart`. Pruebas:
  `test/features/invoicing/vat_declaration_test.dart`.

## Declarar las retenciones de IVA, forma 35 (C3, 19/12/2026)

En Libros → **Compras**, solo para el agente de retención, debajo del TXT aparece `Form35DeclarationCard`: se elige
la quincena (1 al 15 o 16 al fin), se ve **cuántos comprobantes** entran y **cuánto retenido**, y «Presentar la
forma 35» abre la hoja de firma compartida. Presentada, muestra estado, número de planilla y fecha, y ofrece
«Presentar una sustitutiva» si el core lo permite. **La app no decide nada fiscal**: qué comprobantes entran, si la
quincena terminó y si se puede sustituir lo dice el core. Lo que te retuvieron **como proveedor** no tiene
declaración aparte: va en la planilla 99030 (casillas 54, 66 y 55) y en el libro de ventas.

- **Lo que se firma** (`withholdingDeclarationSigningIntent`): `DECLARACION_RETENCIONES`, `forma=35`, `periodo`,
  `quincena`, `comprobantes`, `monto` (retenido, en céntimos), `sustitutiva` y la `llave`. Si el agente emitió otro
  comprobante mientras revisaba, el core rechaza con `MONTO_DESACTUALIZADO`.
- **⚠ Contrato propuesto, por acordar con Guillermo y Teo** (`DeclarationPaths.withholdings`):
  - `GET /api/invoicing/declarations/withholdings?periodo=AAAAMM&quincena=1|2` → `{ periodo, quincena,
    comprobantes, totalRetenido, declaracion?, puedePresentar, puedeSustituir, motivo? }`. Con 404 la tarjeta se
    oculta; con `NO_ES_AGENTE_RETENCION` tampoco se ve.
  - `POST` mismo path con `Idempotency-Key`: `{ periodo, quincena, comprobantes, montoRetenido (Bs.), sustitutiva,
    pin | firmaDispositivo }` → la declaración presentada (misma forma que la del IVA). Códigos que la app explica:
    `QUINCENA_NO_TERMINADA`, `SIN_COMPROBANTES`, `MONTO_DESACTUALIZADO`, `DECLARACION_YA_PRESENTADA`.
- Archivos: `domain/entities/withholding_declaration.dart`, ampliaciones en `declarations_repository.dart`,
  `declarations_api.dart`, `vat_declaration_dto.dart`, `vat_declaration_logic.dart` y `declarations_notifier.dart`,
  más `presentation/widgets/form35_declaration_card.dart`. Pruebas: `withholding_declaration_test.dart`.

## Declarar el IGTF, forma 99021 (C4, 19/12/2026)

En Libros → **Ventas**, `IgtfDeclarationCard` muestra la planilla del IGTF de la **quincena** elegida (como la web): los
conceptos con su alícuota, número de operaciones y base imponible, y el **impuesto a pagar**. «Presentar la
declaración» abre la hoja de firma compartida; presentada, muestra estado, planilla y fecha, y ofrece «Presentar una
complementaria» si el core lo permite. **La app no calcula nada**: los renglones salen de las facturas emitidas con
pago en divisas y la tasa de cada moneda, y si la quincena se puede presentar o complementar lo dice el core. Se oculta
si la cuenta no percibe IGTF (`NO_PERCIBE_IGTF`) o si el core no publica el servicio (404).

- **Lo que se firma** (`igtfDeclarationSigningIntent`): `DECLARACION_IGTF`, `forma=99021`, `periodo`, `quincena`,
  `operaciones`, `impuesto` (céntimos), `complementaria` y la `llave`. Si se emitió otra factura mientras se revisaba,
  el core rechaza con `MONTO_DESACTUALIZADO`.
- **⚠ Contrato propuesto, por acordar con Guillermo y Teo** (`DeclarationPaths.igtf`):
  - `GET /api/invoicing/declarations/igtf?periodo=AAAAMM&quincena=1|2` → `{ periodo, quincena, items: [{ descripcion,
    alicuota, cantidadOperaciones, baseImponible }], impuesto, declaracion?, puedePresentar, puedeComplementar,
    motivo? }`.
  - `POST` mismo path con `Idempotency-Key`: `{ periodo, quincena, cantidadOperaciones, impuesto (Bs.),
    complementaria, pin | firmaDispositivo }` → la declaración presentada (misma forma que la del IVA). Códigos que
    la app explica: `QUINCENA_NO_TERMINADA`, `SIN_OPERACIONES`, `MONTO_DESACTUALIZADO`, `DECLARACION_YA_PRESENTADA`.
  - **Pendiente de la nota técnica §8.4:** base y tasa por moneda (si solo el dólar paga 3 % o también el euro y otras
    divisas); mientras no se acuerde, la planilla trae lo que el core ya calculó.
- Archivos: `domain/entities/igtf_declaration.dart`, ampliaciones en los archivos de declaraciones de C2/C3 y
  `presentation/widgets/igtf_declaration_card.dart`. Pruebas: `igtf_declaration_test.dart`.

## Retención de ISLR sobre un documento recibido (C5, 19/12/2026)

En el detalle de una factura **recibida** aparece «Retención de ISLR» (Decreto 1.808) y abre `IslrWithholdingScreen`:
el contribuyente elige el **concepto** y el **porcentaje** que ofrece el core (honorarios 053, contratistas 055, fletes
071...), la pantalla muestra el **cálculo que devuelve el core** (base sin IVA, porcentaje, retención bruta, sustraendo
y retenido) y firma con la hoja compartida (`SignSheet`). Emitido, muestra el comprobante (número `AAAAMM-000000`).
**La app no calcula nada ni decide quién retiene**: el botón solo sale si el core responde para ese documento
(`islrAvailableProvider`); sin servicio (404), sin designación (`NO_ES_AGENTE_RETENCION_ISLR`) o con el documento
«no aplica», no hay botón o la pantalla lo explica.

- **Lo que se firma** (`islrWithholdingSigningIntent`): `RETENCION_ISLR`, `documento`, `concepto`, `porcentaje`,
  `retenido` (céntimos) y `llave`. Si el cálculo cambió, el core rechaza con `MONTO_DESACTUALIZADO`.
- **⚠ Contrato propuesto, por acordar con Guillermo y Teo** (`IslrWithholdingPaths`):
  - `GET /api/invoicing/withholdings/islr/documents/{id}` → `{ documentoId, estado: PENDIENTE|EMITIDO|NO_APLICA,
    documento: { numero }, beneficiario: { rif, nombre }, conceptos: [{ codigo, descripcion, porcentajes }],
    comprobante?, motivo? }`.
  - `GET .../documents/{id}/calculation?concepto=&porcentaje=` → `{ base, porcentaje, bruto, sustraendo, retenido }`.
  - `POST /api/invoicing/withholdings/islr` con `Idempotency-Key`: `{ documentoId, concepto, porcentaje, retenido (Bs.),
    pin | firmaDispositivo }` → `{ id, numero, fechaEmision, concepto, beneficiario, base, porcentaje, bruto,
    sustraendo, retenido }`. Códigos: `RETENCION_YA_EMITIDA`, `MONTO_DESACTUALIZADO`, `CONCEPTO_NO_VALIDO`.
  - El **sustraendo** (83,3334 UT × %, solo persona natural residente al 1 % o 3 %) y la UT los pone el core.
- **No incluido todavía:** PDF/XML del comprobante de ISLR (hoy se muestra en pantalla), listado de comprobantes
  emitidos/recibidos y la vista del proveedor; dependen del contrato de arriba. La **declaración definitiva y
  estimada de renta** no está en esta fase (C5b).
- Archivos: `domain/entities/islr_withholding.dart`, `domain/islr_withholding_repository.dart`,
  `data/islr_withholding_api.dart`, `data/dtos/islr_withholding_dto.dart`, `presentation/islr_withholding_notifier.dart`,
  `presentation/screens/islr_withholding_screen.dart`, la ruta `/facturas/documento/:id/retencion-islr` y el botón en
  `invoice_document_screen.dart`. Pruebas: `islr_withholding_test.dart` y `invoice_document_screen_test.dart`.

## Aporte DPP, forma 99019 (C6, 19/12/2026)

La web declara el Impuesto para la Protección de las Pensiones (DPP) cada
mes. En el teléfono es una pantalla propia, **Facturación → Aporte DPP**, que
solo aparece si el core ofrece el servicio (404 → el acceso se oculta, como
el resto de lo nuevo).

- **Qué se hace:** se elige el mes (los 6 anteriores al actual), se escribe el
  número de empleados y, si se quiere, los sueldos declarados. «Calcular el
  aporte» pide el cálculo al core y lo muestra: salario mínimo en divisa,
  tasa del último día del mes, base mínima, base imponible (la mayor), alícuota
  e impuesto. «Presentar la declaración» firma con la hoja compartida
  (`SignSheet`).
- **Quién decide:** el core. La app no calcula nada, ni sabe el plazo, ni si
  el mes ya se puede declarar (`puedePresentar`, `extemporanea`, `motivo`).
  Editar empleados o sueldos descarta el cálculo mostrado: lo firmado es lo
  visto.
- **Qué se firma:** `DECLARACION_DPP`, `forma=99019`, `periodo`,
  `empleados`, `sueldos` (céntimos o vacío), `impuesto` (céntimos) y
  `llave` (la `Idempotency-Key`, que se reusa en un reintento con las mismas
  cifras). Si el cálculo cambió, el core responde `MONTO_DESACTUALIZADO`.
- **Contrato propuesto** (ver la nota técnica §14): `GET
  /api/invoicing/declarations/dpp?periodo=`, `POST …/dpp/calculation` y
  `POST …/dpp`.
- **Fuera de C6:** «Tasas e impuestos» (99016) es aduanero y no va en la app;
  enajenación de inmuebles (99033), envite y azar (99022) y la vista JBIF
  quedan para cuando Tributos diga que tienen uso móvil.

## Renta (ISLR): declaración definitiva y estimada (C5b, 19/12/2026)

La planilla de renta de la web tiene unas cuarenta casillas en nueve pasos y
sus totales los suma el navegador. En el teléfono es **Facturación → Renta
(ISLR)** y no repite esa lógica: el core manda la planilla entera y la
recalcula; la app solo muestra, deja escribir y firma. El acceso aparece solo
si el core responde (404 → oculto) y hay algo que declarar.

- **Opciones:** una tarjeta por ejercicio y forma (definitiva o estimada). Si
  se puede, «Iniciar o continuar» (avisa si sería extemporánea); si ya se
  presentó, muestra estado, planilla e impuesto; si no, el motivo del core.
- **Planilla:** apartados y casillas tal como los manda el core (`numero`,
  `etiqueta`, `valor`, `editable`, `ayuda`). Las editables son campos de
  monto; las demás, filas de solo lectura.
- **Calcular:** manda las casillas escritas y el core devuelve todo
  recalculado (totales, tarifa, rebajas, impuesto o crédito). Mientras haya
  cambios sin calcular, «Presentar» queda deshabilitado: lo firmado es lo
  visto.
- **Presentar:** firma con `SignSheet`. Texto: `DECLARACION_ISLR`, `forma`,
  `ejercicio`, `declaracion` (id del borrador), `total` (céntimos) y
  `llave`. Si las cifras cambiaron, el core responde `MONTO_DESACTUALIZADO`.
- **Contrato propuesto:** `GET …/declarations/islr/options`, `POST
  …/declarations/islr` (inicia o retoma), `PUT …/{id}/items` y `POST
  …/{id}/register` (nota técnica §15).
- **Fuera de C5b:** sustitutivas, compensaciones de excedentes, dividendos,
  cargas familiares por casilla, planilla de pago por porciones y la
  declaración de renta de personas jurídicas con sus catálogos. Si el core
  manda esas casillas como editables, la planilla genérica las muestra; lo
  demás queda para cuando Tributos lo pida.
## Importar mi catálogo desde un archivo (A1, 19/12/2026)

**Mi catálogo → Más acciones → Importar desde Excel.** Igual que la web: se
baja la plantilla (`nombre;seccion;iva;codigo`, con dos filas de ejemplo), se
llena en Excel y se guarda como **CSV**; se elige el archivo y se revisa antes
de importar.

- **Dependencia nueva:** `file_picker` (aprobada el 19/12/2026) por
  `FilePickerService` en `core/device`, con selector nativo (sin permiso de
  almacenamiento en Android). Los tests lo reemplazan por un fake.
- **Lectura:** `parseCatalogCsv` (dominio, sin Flutter): separador `;` o `,`,
  BOM, comillas, columnas por nombre sin tildes ni mayúsculas y en cualquier
  orden. Solo CSV; leer .xlsx queda para cuando haya un paquete de Excel
  compatible con `pdf` (el paquete `excel` exige `xml` <7).
- **Revisión:** cada fila se valida (nombre de 2 a 120, IVA 16, 8, 31 o E,
  código de hasta 40) y se puede **omitir**; no se importa mientras queden
  filas con observaciones. Las que ya están en el catálogo (mismo nombre y
  sección) o repetidas en el archivo piden elegir **actualizar** (cambia IVA y
  código) o **agregar** como nuevos. Hasta 2.000 filas por archivo.
- **Contrato (el del core, ya publicado):** `POST /api/invoicing/catalog/import`
  con `{ filas: [{ fila, nombre, seccion, alicuota, codigo? }], duplicados:
  ACTUALIZAR|AGREGAR }` → `{ creados, actualizados }`. Si rechaza alguna
  fila, 422 `IMPORTACION_INVALIDA` con `filas: [{ fila, problema }]` y no
  importa nada; la app las muestra. Las secciones nuevas las crea el core.
- **Diferencia con la web:** la web deja corregir nombre e IVA en la tabla; en
  el teléfono se omite la fila o se corrige el archivo y se elige de nuevo.
## Libros: Excel de verdad (.xlsx) (A2, 19/12/2026)

El botón **Excel** de «Libros de compra y venta» ya no comparte un CSV: arma
un **.xlsx** (`libro-de-ventas-2026-10.xlsx`) y lo ofrece por la hoja de
compartir.

- **Sin paquete de Excel:** el paquete `excel` no se puede usar (pide `xml` <7
  y `pdf` pide `xml` ^7). `core/files/xlsx_writer.dart` arma el archivo sobre
  `archive` (declarado como dependencia directa, aprobado el 19/12/2026;
  ya venía como transitiva): un .zip con las partes mínimas de OOXML (libro,
  una hoja, estilos), textos en línea y sin fórmulas.
- **Contenido** (`bookXlsx`, igual que `bookCsv`): título del libro, titular y
  RIF; encabezado en negrita y fijo al desplazarse; un asiento por fila con
  las 23 columnas; totales del período al final. Los **montos son números**
  con formato `#,##0.00` (se suman y ordenan; Excel los muestra con el
  separador de su idioma) y la nota de crédito va en negativo. Un texto que
  empieza con `=`, `+`, `-` o `@` queda como texto, nunca como fórmula.
- **Verificado** abriendo el archivo en Excel (valores numéricos y suma de los
  asientos = totales). `bookCsv` se conserva (con sus pruebas) pero la pantalla
  ya no lo usa.
- **El PDF** sigue siendo el que arma el core.
## Roles y permisos de la facturación (A3, 19/12/2026)

La facturación de una **empresa** la usan varias personas con distintos roles;
la app muestra o atenúa lo que el rol de la persona no incluye, igual que la
web (y que el prototipo snt-app V2).

- **Permisos** (`InvoicingPermission`, los 6 de «Personas y accesos»):
  `VER_FACTURAS`, `CREAR_FACTURAS`, `EMITIR_NOTAS`, `GENERAR_RETENCIONES`,
  `ADMINISTRAR_CERTIFICADO`, `GESTIONAR_PERSONAS`. Roles del core:
  `SOLO_VISUALIZACION` (ver), `FACTURADOR` (ver, crear, notas, retenciones),
  `ADMINISTRADOR` (todos), `PERSONALIZADO`, más `TITULAR` y
  `REPRESENTANTE_LEGAL`. El rol es solo una etiqueta: decide la lista de
  permisos.
- **Contrato (el que ya usa la web):** `GET /api/v1/accesos/mi-acceso` →
  `{ rif, razonSocial, estado: ACTIVO|PENDIENTE|RECHAZADO, rol,
  representanteLegal, permisos[], representante: { nombre } }`, y
  `POST /api/v1/accesos/mi-acceso/solicitud` para volver a pedir acceso tras
  un rechazo. Un 404 o 501 es «el core no lo publica»: la app no restringe
  nada. Un estado que la app no conoce se trata como pendiente.
- **La app no es el control de seguridad.** Esconder o atenuar es comodidad;
  el core vuelve a validar cada acción y responde 403 `PERMISO_DENEGADO` o
  `ACCESO_EN_ESPERA` con su mensaje, que la app muestra tal cual. Por eso, sin
  dato del acceso (cargando, error o core sin el endpoint) **no se restringe**,
  como la web: ocultar de más dejaría sin trabajar a alguien por un fallo de
  red. (Es lo contrario de `companyCan`, que falla cerrado: aquel decide
  acciones de administración de la empresa.)
- **Qué pide cada cosa** (el mismo mapa de la web):
  - Facturar, Proforma, Con QR, Facturar con QR, Despachos, convertir una
    proforma: `CREAR_FACTURAS`.
  - Mi catálogo, Libros, lista y detalle de documentos: `VER_FACTURAS`.
  - Nota de crédito o débito (y su QR): `EMITIR_NOTAS`.
  - Comprobante de retención (lote y botón del documento):
    `GENERAR_RETENCIONES`. Ver el ya emitido no lo pide.
  - Certificado: `ADMINISTRAR_CERTIFICADO`.
- **Dónde se nota:** en el Inicio de Facturación los accesos sin permiso quedan
  atenuados con «Sin permiso», se esconde la tarjeta «Facturar» y el «+», y se
  muestra el rol junto al RIF. Quien abre una pantalla por un enlace o una
  notificación ve «No tienes permiso para esta pantalla» con el mensaje de la
  web (`InvoicingPermissionGate` en `invoicing_routes`). Con el acceso en
  **espera** o **rechazado** el Inicio solo explica («Tu acceso está en
  espera») y, tras un rechazo, ofrece «Volver a pedir acceso».
- **Persona natural:** factura por sí misma; el core responde titular con todos
  los permisos.
- **Fuera de alcance:** «Personas y accesos» (aprobar, invitar, cambiar
  permisos) es de la web (`GESTIONAR_PERSONAS`); en la app esa gestión es la
  de `features/company`, con otro contrato (`CompanyAction`). No se unificaron.
- **A confirmar con el core:** que `/api/v1/accesos/mi-acceso` esté
  desplegado en el gateway con el JWT de la app (la web lo usa), y si
  `ANULAR_FACTURA` seguirá pidiendo `EMITIR_NOTAS`.
## Cierre del mes en Libros (A4, 19-dic-2026)

La pantalla de Libros ya tenía el aviso de estado, «Lo que declaras», «Cerrar el mes» y la hoja de confirmación; faltaba
que la app los pidiera. Desde hoy `BooksApi` usa el contrato de períodos que el core ya tiene (`facturador.mjs` del demo
lo imita), por el gateway y con el RIF del token:

| Llamada | Ruta de la app (gateway) | Ruta del core |
|---|---|---|
| Meses del selector, con estado | `GET /api/invoicing/books/periods` | `GET /api/v1/libros/{rif}/periodos` |
| Lo que se declara en el mes | `GET /api/invoicing/books/periods/{AAAAMM}` | `GET /api/v1/libros/{rif}/periodos/{AAAAMM}` |
| Cerrar el mes | `POST /api/invoicing/books/periods/{AAAAMM}/close` | `POST /api/v1/libros/{rif}/periodos/{AAAAMM}/cierre` |

- **Sin las rutas publicadas** (404 o 501) la app queda como estaba: los meses se calculan en el teléfono, el resumen sale de
  los dos libros y no aparece «Cerrar el mes». No hay que esperar al core para subir esto.
- **Las reglas del cierre son del core**, no de la app: solo un mes terminado (`PERIODO_EN_CURSO`), con movimiento
  (`PERIODO_SIN_MOVIMIENTO`) y una sola vez (`PERIODO_YA_CERRADO`). La app muestra el `detail` que devuelva.
- El POST no se reintenta solo (`noRetryFlag`). Lo que se registre después del cierre llega marcado
  (`posterioresAlCierre`, `requiereSustitutiva`) y la pantalla ya lo muestra.
- Quién puede cerrar: hoy lo mismo que ver los libros (permiso de ver facturas, A3).

### A confirmar con el core
1. Que el gateway publique las tres rutas (nombres propuestos arriba) con el JWT de la app.
2. Si cerrar el mes exige un permiso propio (hoy no) o la firma del contribuyente (hoy no).
3. Si el mes en curso se puede cerrar (el core responde `PERIODO_EN_CURSO`; la app solo muestra el botón con el mes terminado).
