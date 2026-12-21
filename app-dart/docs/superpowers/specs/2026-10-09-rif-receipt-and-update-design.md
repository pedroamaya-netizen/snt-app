# Diseño — Datos personales y RIF: comprobante y "Actualizar RIF"

- **Fecha:** 2026-10-09
- **Referencia visual:** demo de Figma Make `App SENIAT PN y PJ (Actualización)`:
  `src/app/App.tsx` (`RIFDocument`, `DatosPersonalesRIFScreen`, `ActualizarRIFScreen`) y
  `src/imports/MD-PERFIL-DATOS-PERSONALES-RIF-APP-SENIAT-MOBILE.md`.
- **Restricción:** core-backend es solo lectura. Todo cambio vive en la app móvil.

## 1. Objetivo y alcance

Rediseñar "Datos personales y RIF" para que quede igual a la demo: la pantalla muestra el
**Comprobante de RIF** como documento institucional y ofrece el asistente **Actualizar RIF** de 4
pasos. El diseño se adapta, pero la integración sigue usando los endpoints y repositorios que ya
existen.

**Entra:**
- Pantalla del comprobante, que reemplaza la tarjeta "Mi RIF digital" en **todos** los accesos a
  `/rif`: Perfil, "Mi RIF" del Inicio, menú Más de la empresa, notificaciones y asistente.
- Asistente "Actualizar RIF": correo, teléfono y dirección fiscal.
- Extracción de los campos del domicilio a un widget de `core` reutilizable.

**No entra:**
- La pantalla "Domicilios" de la demo, con "Otras direcciones". La opción "Domicilio fiscal" de
  Perfil y su flujo de edición quedan como están.
- La generación real de PDF. El botón "Descargar" se ve pero no hace nada, igual que hoy.
- Paquetes nuevos y cambios en el backend.

## 2. Decisiones tomadas

| Tema | Decisión |
|---|---|
| Alcance | Comprobante + Actualizar RIF |
| Envío | Un solo "Enviar solicitud" que conserva el OTP de correo y teléfono, y escribe en orden con los endpoints actuales |
| PDF | Botón visible sin acción. `TaxIdDocument` queda listo para reutilizarse |
| Accesos | Una sola pantalla de RIF para toda la app, en la ruta `/rif` |
| Empresa vinculada activa | "Actualizar RIF" visible y **deshabilitado**, con una nota |
| Arquitectura | Comprobante en `credentials`, asistente en `profile` y campos de domicilio en `core` |

## 3. Comprobante de RIF (`credentials`)

### 3.1 Entidad `TaxIdReceipt` (domain)

Reemplaza a `TaxIdCard`. No tiene colecciones: son campos fijos y nullable, así que puede usar
freezed sin chocar con la trampa de freezed 3.2.5.

- `kind`: `TaxIdReceiptKind.natural | legal`.
- `holderName`, `taxId`: obligatorios.
- `issuedAt`, `receiptNumber`, `address`, `economicActivity` ("CIIU — descripción"),
  `fiscalYearEnd` ("31/Diciembre"), `contributorType`, `vatClass`, `regionalOffice`.
- Solo PN: `nationalId`, `maritalStatus`, `birthDate`, `nationality`.
- Solo PJ: `companyType`, `commercialRegistry`, `registryDate`.
- `canUpdate` (`bool`): `true` solo si el comprobante es del expediente de quien inició sesión.
  Usa la misma regla `_isOwn` del repositorio actual.

Cualquier campo `null` se muestra como **"No disponible"**. Nunca se inventa un dato fiscal.

### 3.2 Fuentes de datos

| Dato | Fuente | Sin dato |
|---|---|---|
| RIF, nombre, cédula, fecha de emisión (`certificateIssuedOn`), domicilio | `profile/me` (ya mapeado) | `null` |
| Cierre fiscal | `profile/me.fiscalYearEnd` (**se agrega al DTO**) | `null` |
| Actividad CIIU, fecha de registro, registro mercantil | `commercialRegistry` (PJ) o la primera de `personalSignatures` (PN): `economicActivityCode`, `economicActivityDescription`, `registrationDate`, `registryOffice`, `documentNumber` (**se agregan al DTO**) | `null` |
| Tipo de contribuyente | `tipoContribuyente` de la identidad de sesión (`00` ORDINARIO, `10` ESPECIAL) | `null` |
| Nro. de comprobante, clase IVA, estado civil, fecha de nacimiento, nacionalidad, gerencia regional, tipo de sociedad | No existen en el backend | Demo en `dev` (`includePlaceholders`) y `null` en staging/prod |

`personalSignatures` es una lista, y por la trampa de freezed 3.2.5 no puede ser un campo
`List` del DTO. Solo se lee **su primer elemento**: el DTO declara
`CommercialRegistryDto? firstPersonalSignature` con
`@JsonKey(name: 'personalSignatures', fromJson: _firstOrNull)`. `CommercialRegistryDto` se
amplía con `economicActivityCode`, `economicActivityDescription` y `registrationDate`.

Una empresa vinculada que no es la cuenta propia sigue saliendo de la demo, como hoy, porque el
endpoint de terceros es solo para funcionarios. En ese caso `canUpdate` vale `false`.

### 3.3 Pantalla `TaxIdReceiptScreen` (ruta `/rif`)

- `DetailHeader` con volver y un título según el perfil: "Datos personales y RIF" o, con una
  empresa activa, "Datos de la empresa y RIF".
- Barra fija de dos botones: **Actualizar RIF** (primario) y **Descargar** (secundario, sin
  acción).
  - Si `canUpdate` es falso, Actualizar RIF aparece deshabilitado y debajo va un `InfoBanner`:
    *"La actualización de los datos de la empresa se realiza desde su propia cuenta."*
  - Ambos botones están deshabilitados mientras la pantalla no tenga datos.
- Cuerpo con scroll: el widget **`TaxIdDocument`**.
- Estados:
  - carga: spinner y "Cargando información del RIF…";
  - error: *"No fue posible cargar la información del RIF."* con **Reintentar**, que invalida el
    provider;
  - datos.
- La pantalla no navega sola: recibe `onBack` y `Future<bool?> Function() onUpdate`. Cuando el
  asistente termina con éxito, invalida su provider y el comprobante se recarga.

### 3.4 Widget `TaxIdDocument`

Es el documento puro, sin controles, para poder reutilizarlo en el PDF. Va en fondo blanco, con
borde suave y radio discreto, y respeta el **orden obligatorio** del MD:

1. Logo SENIAT (`AppLogo`) y "Servicio Nacional Integrado de Administración Aduanera y
   Tributaria".
2. **COMPROBANTE DE RIF**, fecha de emisión y número.
3. Bloque azul claro: REGISTRO DE INFORMACIÓN FISCAL, el **RIF** como dato principal y el nombre o
   razón social.
4. Pares etiqueta/valor en 2 columnas, que pasan a 1 columna en 320 px o con tipografía grande:
   - PN: cédula, tipo de contribuyente, clase IVA, estado civil, fecha de nacimiento,
     nacionalidad, cierre fiscal y gerencia regional;
   - PJ: tipo de sociedad, registro mercantil, fecha de registro, tipo de contribuyente, clase IVA,
     cierre fiscal y gerencia regional.
5. Separador y **Domicilio fiscal** a todo el ancho, sin truncar.
6. Separador y **Actividad económica principal (CIIU)** a todo el ancho, sin truncar.
7. Separador, QR demostrativo con el icono actual y la **Nota de autenticidad** (el QR va arriba
   en pantallas angostas).
8. Separador y pie: el nombre institucional y "RIF Digital".

Colores, tipografías y radios salen de los tokens (`AppColors`, `AppTypography`, ...). Si algún
color de la demo no tiene token, se agrega al tema.

### 3.5 Lo que se retira

`TaxIdCard`, `TaxIdCardScreen`, `CredentialsDemoSource.personalTaxId/companyTaxId` (reemplazados
por la demo del comprobante), la pastilla de vigencia y "Renovar RIF". `credentialStatusFor` sigue
vivo si lo usa el certificado.

## 4. Asistente "Actualizar RIF" (`profile`)

### 4.1 Rutas (`ProfileRoutes`)

- `/perfil/rif/actualizar`: `RifUpdateScreen`, con los 4 pasos internos.
- `/perfil/rif/actualizar/otp-correo` y `/perfil/rif/actualizar/otp-telefono`: las compone el
  router con la `OtpVerificationScreen` actual del onboarding, como ya se hace con
  `AddressReviewScreen`.

El router conecta el `onUpdate` del comprobante con `context.push(ProfileRoutes.rifUpdate)`.

### 4.2 Pasos

Header con degradado, el título "Actualizar RIF", el nombre y una barra de progreso de 4 tramos,
igual que la demo. Atrás retrocede un paso, y desde el paso 1 vuelve al comprobante.

1. **Datos actuales** (solo lectura).
   - Banner "Revise sus datos actuales".
   - Tarjeta *Información fiscal*: RIF, nombre(s), apellido(s), correo enmascarado, cierre fiscal
     y cargas familiares ("No disponible").
   - Tarjeta *Dirección fiscal*: estado, municipio/parroquia, sector, vialidad, edificación, local
     y teléfono.
   - Fuentes: `profileProvider` y `fiscalAddressProvider`.
2. **Modificaciones**.
   - Checkbox con su campo para **Correo electrónico** y para **Teléfono de contacto**: el campo
     se deshabilita si no está marcado.
   - Checkbox **Dirección fiscal**: habilita `FiscalAddressFields` (sección 5) precargado con el
     domicilio actual.
   - Validaciones:
     - al menos una opción marcada;
     - correo con formato válido;
     - teléfono válido (con la misma validación del onboarding);
     - la dirección pasa la validación del formulario y **difiere** de la actual.
3. **Confirmación**.
   - Banner ámbar "Revise los cambios antes de confirmar".
   - Tarjeta *Cambios solicitados*, con **valor anterior** y **valor nuevo** por campo (en la
     dirección, solo los campos que cambiaron).
   - Botón **Enviar solicitud**.
4. **Resultado**.
   - Éxito total: icono, "Datos actualizados" y la lista de lo guardado.
   - Parcial o fallido: cada dato aparece como *Guardado* o *No se pudo guardar*, con el mensaje
     del `Failure`, y el botón **Reintentar pendientes**.
   - Botones: **Ver comprobante RIF** (cierra el asistente con `true`) y **Volver al inicio**.

### 4.3 Envío

1. "Enviar solicitud" revisa qué contactos cambiaron y todavía no están verificados:
   - correo → empuja el OTP de correo, que en `onVerified` marca el correo como verificado;
   - teléfono → lo mismo con su OTP.
   - En esta etapa **el OTP solo verifica, no escribe nada**.
2. Con todo verificado, la pantalla llama a `RifUpdateNotifier.submit()`, que escribe **en orden**
   con `TaxpayerUpdateRepository`: `updateEmail` → `updatePrimaryPhone` → `updateFiscalAddress`.
   **Corta en la primera falla.**
3. "Reintentar pendientes" vuelve a llamar a `submit()`, que solo escribe lo que no quedó
   guardado. Las escrituras no se reintentan solas, porque llevan `noRetryFlag`.
4. Si se guardó al menos un dato, se invalidan `profileProvider` y `fiscalAddressProvider`.

### 4.4 Estado

- **`RifUpdateNotifier`** (autoDispose, en `profile`). Guarda el borrador (correo, teléfono y
  `FiscalAddress` nuevos, todos nullable), los flags `emailVerified` y `phoneVerified`, y el
  resultado de cada escritura (`pending | saved | failed(message)`).
- **`State` de la pantalla.** Guarda el paso actual, los checkboxes y el flag `attempted`.

### 4.5 Diferencias con la demo (por usar la lógica real)

- El texto final dice "actualizados", no "solicitud enviada", y no hay número de solicitud: la
  escritura es inmediata.
- "Imprimir comprobante RIF" pasa a ser "Ver comprobante RIF", porque el PDF no está
  implementado.
- La dirección usa los campos reales del padrón: estado, municipio, parroquia, ciudad, código
  postal, tipo y nombre de sector, de vía, de edificación y de local, y punto de referencia. La
  demo tiene un conjunto simplificado.
- No hay firma electrónica visual: la demo tampoco la tiene.

## 5. `FiscalAddressFields` (`core/widgets`)

- Se extrae del cuerpo de `AddressFormScreen` la cascada de selectores, los campos de texto, la
  carga de catálogos con `generation` y el reintento por selector. El resultado es
  `core/widgets/fiscal_address_fields.dart`.
- Parámetros: `initial: FiscalAddress`, `catalogs: AddressCatalogRepository`,
  `onChanged: ValueChanged<FiscalAddress>`, `enabled: bool`.
- Se integra en el `Form` del padre, que la valida con `validate()`.
- `CatalogSelectField` sube de `features/onboarding/presentation/widgets/` a `core/widgets/`.
- `AddressFormScreen` pasa a ser `OnboardingScaffold` + `Form` + `FiscalAddressFields` +
  `InfoBanner` + el botón, **sin cambiar el comportamiento**. Los tests del onboarding tienen que
  seguir pasando sin tocarse, salvo los imports.

## 6. Errores

- Comprobante: el `Failure` llega con el mensaje del MD y Reintentar. Los datos faltantes se
  muestran como "No disponible".
- Paso 1 sin perfil o sin domicilio: un error con Reintentar en el mismo paso. "Continuar"
  queda deshabilitado.
- OTP: la pantalla actual maneja el código incorrecto. Volver desde el OTP regresa al paso 3 sin
  enviar nada.
- Escrituras: resultado por dato, sin reintento automático.

## 7. Pruebas

- **Mapeo DTO → `TaxIdReceipt`:** PN completo, PJ completo, campos ausentes → `null`, centinelas
  ("NO APLICA") → `null`, placeholders solo con `includePlaceholders`, y `canUpdate` según
  `_isOwn`.
- **Repositorio de credenciales:** perfil propio contra empresa vinculada (sale de la demo con
  `canUpdate: false`).
- **`RifUpdateNotifier`** con mocktail:
  - orden de escrituras;
  - corte en la primera falla;
  - reintento solo de lo pendiente;
  - invalidaciones al guardar;
  - no escribe nada sin verificación OTP de correo o teléfono.
- **Widgets:**
  - comprobante en carga, error y datos;
  - "No disponible";
  - botón deshabilitado con su nota;
  - orden de las secciones;
  - 320 px y tipografía al 160% sin overflow.
- **Asistente:**
  - validaciones del paso 2;
  - tabla anterior/nuevo del paso 3;
  - resultado parcial;
  - 320 px y 160%.
- **Onboarding:** los tests actuales de `AddressFormScreen` siguen en verde.
- `fvm flutter analyze` con 0 issues y `make test` en verde.

## 8. Documentación

- `docs/features/credentials.md`: comprobante, fuentes, campos "No disponible" y retiro de la
  tarjeta.
- `docs/features/profile.md`: asistente, rutas, envío en orden con OTP y diferencias con la demo.
- `docs/backend-api.md`: los campos nuevos que lee la app de `profile/me` (`fiscalYearEnd`,
  `commercialRegistry`, `personalSignatures`).
- Índice de features del `README.md`, si cambia.
