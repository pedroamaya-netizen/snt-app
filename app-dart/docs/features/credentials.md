# Feature: credentials

El Comprobante de RIF del **perfil activo**. "Datos personales y RIF" (Mi RIF) sigue el `MiRif` del
prototipo v3 desde la fase 6A (2026-11-04); el **PDF que se descarga es el Comprobante de RIF de la
web**, en el formato que la web usa desde el 2026-11-11, y no sigue el rediseño. El comprobante propio sale del padrón; el de otra empresa sigue con
`CredentialsDemoSource`.

## Qué resuelve

Es la credencial que un contribuyente enseña: el RIF, que le piden terceros. Cambia según el perfil
activo, y ahí está lo delicado: operando como empresa, "Mi RIF" pasa a ser el de la empresa.

## Endpoints que consume

| Método | Path | Request | Response | Notas |
|---|---|---|---|---|
| `GET` | `/api/taxpayers/profile/me` | — (Bearer) | perfil del padrón | Compartido con Inicio y Perfil vía `core/taxpayer/` |

**Qué sale de dónde:**

| Método | Perfil activo | Origen |
|---|---|---|
| `taxIdReceipt` | `PersonalProfile` | `/me`, con `canUpdate: true` |
| `taxIdReceipt` | `CompanyProfileSelection` con el **RIF propio** (toda cuenta de empresa) | `/me`, con `canUpdate: true` |
| `taxIdReceipt` | `CompanyProfileSelection` con otro RIF | error «No encontramos esa empresa entre tus perfiles» |

El RIF de otra empresa es un error porque `GET /api/taxpayers/profile?identifier=` es **solo de
funcionarios**: a un contribuyente le responde 403. Desde el 2026-11-23 no cae en la demo
(`DemoCredentialsRepository` solo con `USE_FAKE_AUTH`).

**El PDF no viene del backend.** No hay endpoint que devuelva el comprobante en PDF (revisado en
`core-backend` `develop` el 2026-10-23); es la misma convención que las planillas de IVA e ISLR,
donde la documentación del backend dice "el servicio no genera el PDF: el front lo arma con estos
datos".

## Modelo de datos

- **Entities**:
  - `TaxIdReceipt` (`domain/entities/tax_id_receipt.dart`), freezed y sin colecciones. Todos los
    datos fiscales son nullable: `null` es "el padrón no lo tiene" y el comprobante,
    en pantalla y en PDF, no muestra ese dato ni su etiqueta. `canUpdate` dice si es el expediente de quien inició sesión, el único que
    los endpoints `me` pueden escribir.
- **Mapeo** (`data/taxpayer_tax_id_receipt_mapper.dart`):

  | Dato del comprobante | Fuente | Sin dato |
  |---|---|---|
  | RIF, nombre, cédula (sin guion ni puntos: `V26848692`, con `TaxpayerFormat.compactNationalId`), emisión (`certificateIssuedOn`) | `profile/me` | `null` |
  | Domicilio fiscal (`printedAddress`), el mismo en la tarjeta «Domicilio fiscal» y en el PDF (hasta el 2026-12-07 la pantalla mostraba uno sin parroquia ni municipio; QA, STAPPCONTR-6): sector; vía y edificación en un tramo; local; parroquia, municipio, ciudad y estado, todo en mayúsculas. Cada parte con el nombre de su tipo delante (`URBANIZACION TRIGAL`, `AVENIDA AV EL PLACER`) salvo que el nombre ya empiece con él (`Oficina mia` → `OFICINA MIA`) | `profile/me.fiscalAddress` (`code` es el tipo, `description` el nombre) y los catálogos `tipos-vialidad`, `tipos-edificacion`, `tipos-local` y `tipos-sector` (`AddressTypeNames`), con `TaxpayerFormat.printedAddress` | `null`. Si un catálogo falla, esa parte sale sin su tipo |
  | Nro. de comprobante (`certificateNumber`) y firma autorizada (`authorizedSignature`) | `profile/me` | `null` |
  | Fecha de inscripción (`registrationDate`) y última actualización (`lastUpdatedOn`) | `profile/me` | `null` |
  | Condición IVA (`vatClass.description`), en el campo `vatClass`, con «ordinario» cambiado por «no especial» (`TaxpayerFormat.nonSpecial`) | `profile/me` | `null`. Puede faltar aunque venga `vatClass.id` |
  | Retención del 75 % (`vatWithholdingObligation`): alguna de `taxObligations` es la `35` | `profile/me.taxObligations` (el backend manda solo las vigentes) | `false`: 100 % |
  | Unidad de adscripción (`adscriptionOffice`) y su sede (`adscriptionHeadquarters`), en `regionalOffice` y `regionalHeadquarters`. La pantalla la muestra como «Gerencia regional» igual que el PDF: `UNIDAD / SEDE` (`taxIdReceiptAdscription`) | `profile/me` | `null` |
  | Número de exportador (`exporterRegistration.registrationNumber`) | `profile/me` | `null` |
  | Firmas personales (`commercialName` de cada una, sin comillas en los bordes) | `profile/me.personalSignatures` | `null` |
  | Nombre impreso (`printedHolderName`): en mayúsculas, con `SUCESIÓN` o `COMUNA` delante si corresponde y no la trae | `profile/me` (`personhood.code` `6` sucesión; `10`, `companyType.code` `21` o RIF con `C`, comuna) | el nombre en mayúsculas |
  | Cierre fiscal (`31/Diciembre`) | `profile/me.fiscalYearEnd` | `null` |
  | Actividad CIIU | `commercialRegistry` (PJ) o la primera de `personalSignatures` (PN) | `null` |
  | Registro mercantil (oficina · número) y fecha de registro | `commercialRegistry` | `null` |
  | Tipo de contribuyente (`CONTRIBUYENTE NO ESPECIAL`) | `profile/me.taxpayerType.description`; sin ella, el `tipoContribuyente` de la sesión con `contributorTypeFor` (`00` ordinario, `10` especial). También pasa por `nonSpecial` | `null` |
  | Fecha de nacimiento (`dd/mm/aaaa`) | `profile/me.birthDate` (ISO, `null` en PJ) | `null` |
  | Estado civil y nacionalidad (PN), tipo de sociedad (PJ) | `profile/me.maritalStatus`, `.nationality` y `.companyType`, su `description` tal cual (`SOLTERO`, `VENEZUELA`, `COMPANIA O SOCIEDAD ANONIMA`) | `null`, también con `description` nula o `NO APLICA` |

  Desde 2026-11-11 todo el comprobante propio sale del padrón: lo que falta queda `null` en todos
  los ambientes, `dev` incluido, y la pantalla omite la fila. Ya no hay relleno con la demo
  (`includePlaceholders` se quitó de credenciales; Perfil lo conserva para lo suyo).

## Estados

`taxIdReceiptProvider` y `certificateProvider`, los dos `AsyncNotifier` que observan
`activeProfileProvider`. Son dos providers y no uno porque son dos pantallas distintas y ninguna
necesita lo que carga la otra.

## Rutas

| Ruta | Pantalla |
|---|---|
| `/rif` | `TaxIdReceiptScreen` |

**Ninguna lleva el RIF en la URL, y es deliberado.** La credencial que muestran es la del perfil
activo. Ponerlo como parámetro permitiría abrir la credencial de una empresa desde el espacio
personal con solo escribir la dirección, que es exactamente lo que la v10 prohíbe.

Se alcanzan desde el acceso rápido "Mi RIF" del Inicio, desde el menú de Perfil y —cuando llegue— del
menú Más de la empresa.

## Decisiones de diseño

**El título cambia con el perfil: "Datos personales y RIF" contra "Datos de la empresa y RIF".**
Los títulos genéricos son los que hacen dudar de con qué identidad se está operando.

**La pantalla sigue al prototipo v3; el PDF no** (fase 6A, 2026-11-04). Arriba, «Actualizar RIF» y
«Descargar». Debajo, la credencial en el `BrandPanel` («Registro de Información Fiscal», el RIF, el
titular, el QR de verificación en un cuadro blanco, la fecha de emisión y el número del
comprobante); los datos fiscales en un `DataList`; el domicilio fiscal y la actividad económica
(CIIU) en sus secciones; y la nota de autenticidad con la frase del diseño del 21/11 (INI-23): «Este
comprobante es informativo. Su validez se verifica con el código QR o consultando el RIF en los
servicios oficiales del SENIAT.». El PDF conserva la suya (`taxIdReceiptValidity`), la de la web. El documento de pantalla anterior (`TaxIdDocument`), que copiaba el PDF,
se borró.

**Los datos fiscales son los `campos` del prototipo**, sin los que el padrón no tiene: persona
(cédula, tipo de contribuyente, clase IVA, estado civil, nacimiento y nacionalidad) o empresa (tipo
de sociedad, registro mercantil, fecha de registro, tipo de contribuyente y clase IVA), y en los dos
el cierre fiscal y la gerencia regional. El dato que no llega no aparece, ni su etiqueta.

**El RIF de la credencial no se parte:** junto al QR, en un teléfono normal, se achica para entrar en
una línea. Se muestra sin guiones ni puntos en los perfiles personal y de empresa, igual que en el
PDF.

**El QR de la pantalla es el real** (`VerificationQr`, en `core/widgets`): el mismo enlace y la misma corrección del PDF,
dibujado con el `Barcode` que reexporta `pdf` (sin paquete nuevo). Sin número o sin firma no hay QR.

**Los dos botones se habilitan solo con el comprobante cargado**: mientras carga y después de un
fallo quedan apagados. Riverpod 3 conserva el valor anterior tras un error, así que la pantalla mira
`AsyncData` y no `.value`. El error muestra «No fue posible cargar la información del RIF» con
«Reintentar». Sin red dice «Verifica tu conexión e intenta nuevamente.», como el diseño (INI-24);
otro fallo (un 403, un 5xx) dice lo que pasó.

**"Actualizar RIF" se deshabilita, con una nota, para una empresa vinculada.** Los endpoints de
actualización escriben el expediente de quien inició sesión, no el de la empresa en cuyo nombre se
opera. El asistente vive en `profile` (ver `docs/features/profile.md`); al volver con cambios el
comprobante se recarga.

**Descargar arma el PDF en el teléfono, con el formato del comprobante que descarga la web**
(desde el 2026-10-25; al formato nuevo de la web desde el 2026-11-11, y a sus reglas de datos del
2026-11-17, leídas en el bundle de la web). El PDF tiene que salir igual
al de la web, medida por medida, y **no sigue el rediseño de la app**: lo cuida
`tax_id_receipt_frozen_test.dart`, que compara la huella de sus bytes. `tax_id_receipt_pdf.dart`
arma una hoja carta con los widgets del paquete `pdf`:

- **Las medidas, tamaños y colores salen del PDF de la web**, medidos sobre su imagen con la misma
  persona en los dos lados (V-26799188-6, 2026-11-11): tarjeta de 540 pt con borde de 0,75 pt y 24 pt
  de relleno, Georama, los colores `AppColors.receipt*`. Cada bloque cae a menos de 1 pt de su lugar.
  Los tamaños se dedujeron del ancho de cada renglón: valores en Medium 10,5 pt con renglón de
  13,2 pt, firma en ExtraBold 10,5 pt, nombre en SemiBold 10,5 pt, párrafos del QR en 8,25 pt.
- **El RIF va sin guiones y en Georama Black 24 pt** (`V267991886`), como la web: su ancho coincide
  con el de la web a 0,5 pt. Black se empaqueta solo para esto (`pubspec.yaml`).
- **El título del bloque del RIF dice «REGISTRO DE INFORMACIÓN FISCAL»**, en Regular con 0,75 pt de
  espaciado: la plantilla de la web lo pone en `uppercase` con 1 px.
- **El domicilio va en Regular**, no en Medium como la grilla (la plantilla de la web no le da peso).
  Queda ~2 % más ancho que el de la web: la web aplica kerning y el paquete `pdf` no.
- **La web no es estable entre navegadores.** El comprobante de la empresa J-29579194-1 que se bajó de
  la web trae el RIF en Arial, los valores a ~10,2 pt y el renglón a 12,7 pt (17 px enteros): otro
  navegador o la fuente sin cargar. La referencia es el de la persona, que da tamaños redondos.
- **Lleva texto, no una foto.** El de la web es una imagen de la página (jsPDF); este se puede
  seleccionar y buscar, el QR es vectorial y pesa unos 100 KB.
- **El QR es real**: `https://dgpatrimonios.seniat.gob.ve/comprobanterif?certRif=<número>&firma=<firma>`,
  corrección M, igual al de la web (verificado leyendo los dos QR). Sin número o sin firma no hay QR.
- **La grilla** lleva fecha de inscripción, última actualización, unidad de adscripción (con
  « / sede» si la hay), tipo de contribuyente y, si es exportador, el número de registro, en dos
  columnas y en ese orden; las firmas personales van al final a todo el ancho, como lista. El tipo de
  persona ya no se imprime: la web lo quitó.
- **La condición** es la condición IVA (`Contribuyente No Especial del IVA`) o, sin ella, el tipo de
  contribuyente (`CONTRIBUYENTE NO ESPECIAL`), con la frase «La condición de este contribuyente
  requiere la retención del 75 % del impuesto causado.» detrás si tiene vigente la obligación `35`,
  o del 100 % si no (`taxIdReceiptCondition`, `taxIdReceiptRetention`). Es la regla de la web.
- **El dato que no llega no se imprime**, ni su etiqueta. El PDF no dice "No disponible".
- **El domicilio no repite el tipo** si el nombre ya empieza con él («OFICINA MIA», no «OFICINA
  OFICINA MIA»); «AVENIDA AV EL PLACER» sí lo lleva, porque «AV» no es «AVENIDA».
- **Logos**: el de SENIAT es el "horizontal extendida" recortado; el del Ministerio de Economía y
  Finanzas está recortado del PDF de la web (192 dpi), porque no había otro. Si llega el original,
  se reemplaza `assets/logos/logo-ministerio-economia-finanzas.png`. Bajo el logo ya no va el nombre
  del servicio (la web lo quitó); el pie dice «…Administración Aduanera y Tributaria».
- **Hoja carta**, la de las planillas del SENIAT. Pasar a A4 es cambiar `PdfPageFormat.letter`.
- **El archivo se llama como el de la web: `comprobante-rif-V267991886.pdf`**, con el RIF sin
  guiones.

**"Descargar" es la hoja de compartir del sistema** (`FileShareService` en `core/device/`, sobre
`share_plus`). En iOS no hay carpeta de descargas: el usuario lo guarda con "Guardar en Archivos",
lo imprime o lo manda. La app soporta iPad, y en iPad la hoja es un popover anclado al botón: sin
ese origen la app se cae, por eso `share` lo pide como obligatorio.

**Mientras se arma el PDF, el botón espera** (`isLoading`) y no acepta un segundo toque, ni
siquiera uno que llegue antes de que se redibuje deshabilitado. Con la hoja ya abierta deja de
esperar: la hoja es modal y no deja tocarlo, y en iPad un spinner al lado del popover parece que la
app sigue trabajando. Si algo falla, un `SnackBar` dice "No fue posible generar el PDF del
comprobante. Intente de nuevo." y el error se reporta con `FlutterError.reportError`. Cerrar la
hoja sin elegir nada no es un error.

**La vigencia y "Renovar RIF" se retiraron.** No están en la demo del comprobante.

**El certificado electrónico se retiró** en la fase 6B: `certificado` es una huérfana del prototipo
(anexo B de la spec) y su pantalla no tenía llegada desde ningún menú.

## Fuera de alcance


El orden del domicilio del PDF sale de dos comprobantes de la web (una persona sin local y una
empresa con local, 2026-11-11). Falta ver uno con apartamento u oficina en lugar de local.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/credentials/data/credentials_repository_impl_test.dart` | `CredentialsRepositoryImpl`: comprobante real de persona natural y de empresa especial, actividad desde la primera firma personal, estado civil, nacimiento, nacionalidad y tipo de sociedad desde el padrón sin relleno, `canUpdate` propio contra empresa vinculada, delegación sin identidad y `contributorTypeFor`. Además,  |
| `test/features/credentials/presentation/credentials_screens_test.dart` | Título por perfil, los dos botones apagados mientras carga y tras un fallo, la credencial con RIF, titular, comprobante y QR (y sin QR si falta la firma), datos fiscales, domicilio, CIIU y nota, la empresa con sus datos y sin actualizar, recarga al volver con cambios, Descargar comparte el PDF con nombre, tipo y origen del botón, dos toques seguidos arman un solo PDF, sin spinner con la hoja abierta, aviso y reporte si falla, error con reintento, y 320px con tipografía al 160% |
| `test/features/credentials/presentation/tax_id_receipt_frozen_test.dart` | Que el PDF del comprobante no cambie: la huella de sus bytes sin la fecha de creación ni el `/ID` |
| `test/features/credentials/presentation/tax_id_receipt_pdf_test.dart` | Nombre del archivo y RIF sin guiones como la web, la condición (IVA o tipo de contribuyente), la retención del 75 % o del 100 %, el nombre en mayúsculas, la unidad con su sede y el número de exportador, enlace del QR y sin QR si falta el número o la firma, los datos de la grilla en el orden de la web y sin los que faltan, y un PDF de una sola hoja carta con texto embebido y solo los dos logos como imagen, aunque solo haya nombre y RIF |
| `test/core/taxpayer/taxpayer_format_test.dart` | Además, «ordinario» → «no especial» (`nonSpecial`) y el domicilio del comprobante de la web (`printedAddress`): los tres casos reales (EXICOL sin repetir el tipo), con los tipos del catálogo, el local aparte y sin catálogo |
