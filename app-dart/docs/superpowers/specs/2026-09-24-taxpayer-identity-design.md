# Diseño: identidad del contribuyente, Inicio por tipo, y Perfil y RIF desde `tax-payer`

Que cada tipo de contribuyente que inicia sesión vea **su** Inicio, y que Perfil y el RIF digital
muestren sus datos reales del padrón.

- **Fuentes del contrato:**
  - colección Bruno publicada en https://superb-faloodeh-38330b.netlify.app/ (export del
    2026-09-23), carpetas `auth-service` y `tax-payer`;
  - respuestas reales de dev capturadas el 2026-09-24 con tres cuentas de prueba, una por tipo:
    natural, jurídica ordinaria y jurídica especial.
- **Estado:** aprobado e implementado el 2026-09-24 en `feat/taxpayer-identity`. Los desvíos
  surgidos al planificar e implementar están marcados en 3.4, 3.6, 3.7 y 5.
- **Fecha:** 2026-09-24.

---

## 1. Contexto

La app asume hoy que **quien inicia sesión es siempre una persona natural** que después puede pasar a
operar en nombre de sus empresas: `ActiveProfileNotifier` arranca en `PersonalProfile` y el Inicio
empresarial solo se alcanza con el selector de perfiles.

El backend no funciona así. **La cuenta es del contribuyente**, y el contribuyente puede ser una
empresa: dos de las tres cuentas de prueba son personas jurídicas que entran directo, sin ninguna
persona detrás desde la cual "cambiar a empresa".

Además, Inicio, Perfil y RIF salen hoy de `DemoSource`. Backend ya expone:

| Método | Ruta | Qué da | Uso |
|---|---|---|---|
| GET | `/api/auth/me` | identidad de sesión, **incluido el tipo de contribuyente** | ya se llama; se amplía el DTO |
| GET | `/api/taxpayers/profile/me` | perfil del padrón de quien pide | **nuevo** |
| GET | `/api/taxpayers/profile?identifier=` | perfil de otro contribuyente, **solo `FUNCIONARIO`** | no se usa: 403 a contribuyentes |
| GET | `/api/types/contribuitor` | catálogo de tipos de contribuyente | **nuevo**, solo para rótulos |

---

## 2. Lo que dicen las respuestas reales

### 2.1 Los tres tipos de cuenta

| | Natural | Jurídica ordinaria | Jurídica especial |
|---|---|---|---|
| `personalidad` | `1` | `3` | `3` |
| `tipoContribuyente` | `00` | `00` | `10` |
| `indAgenteRet` | `N` | `N` | `S` |
| `roles` | `CONTRIBUYENTE` | `CONTRIBUYENTE` | `CONTRIBUYENTE` |

**`tipoContribuyente` e `indAgenteRet` vienen solo en `/api/auth/me`** (y en el JWT). El perfil de
`tax-payer` no los trae. La distinción "especial" sale de auth.

### 2.2 Catálogo de tipos de contribuyente

`GET /api/types/contribuitor` (bearer) devuelve cuatro códigos:

| Código | Descripción |
|---|---|
| `00` | CONTRIBUYENTE ORDINARIO |
| `10` | CONTRIBUYENTE ESPECIAL |
| `11` | CONTRIBUYENTE DE RÉGIMEN SIMPLIFICADO |
| `12` | CONTRIBUYENTES ESPECIALES/ORDINARIOS |

El ejemplo de la documentación (`"01"` · `"Persona Natural"`) no existe en la tabla real.

### 2.3 `/api/auth/me` cambió

Además de `userId`, `username` y `roles` (que `MeResponseDto` ya lee), trae `userRif`,
`nombreCompleto`, `nombreContribuyente`, `apellidoContribuyente`, `personalidad`,
`tipoContribuyente`, `indAgenteRet`, `emailContribuyente`, `emailUsuario`, `codDependencia` y otros
en `null`. **`emailUsuario` puede venir como la cadena `"null"`**, no como `null`.

El JWT tampoco es el documentado: es **RS256** (`kid: auth-service-rsa`), con `iss`, `aud`, `scope`
y los mismos claims de arriba, y **sin claim `userId`**. La app no decodifica el JWT, así que no
rompe nada.

### 2.4 `/api/taxpayers/profile/me` contra el ejemplo de la documentación

1. **Persona jurídica: solo `lastName`**, con la razón social. Sin `firstName` ni `nationalId`.
2. **`certificateIssuedOn` sí viene**, junto a `certificateExpiry`.
3. **`fiscalAddress` es rica**: `addressType`, `roadType`, `buildingType`, `premisesType`,
   `sectorType`, `city`, `parish`, `municipality`, `state` como `{code, description}`, más
   `reference`, `postalCode`, `primaryPhone`, `secondaryPhone`. **El valor útil está en
   `description`** (`roadType.description` es `"9 CORTA"`, no "calle").
4. **Hay centinelas de texto**: `premisesType` puede venir `{code: null, description: "NO APLICA"}`
   y `reference` como `"NO INDICA"`. Se tratan como ausentes.
5. **Las secciones vacías se omiten**: ninguna de las dos jurídicas trae `legalRepresentative` ni
   `commercialRegistry`, aunque la documentación dice que la personalidad 3 los lleva.
6. **`shareholders` no son solo accionistas**: en las dos jurídicas traen personas "AUTORIZADO USO
   INTERNET".
7. `?identifier=` en `/me` se ignora. `profile?identifier=` con token de contribuyente: **403**
   "Solo un funcionario puede consultar el perfil de otro contribuyente por su identificador.".
8. Errores del servicio en formato `ErrorResponse`; 401 en `problem+json` del gateway.

---

## 3. Decisiones arquitectónicas

### 3.1 La identidad del contribuyente es estado de sesión, en `core/profile/`

`core/profile/taxpayer_identity.dart`, Dart puro:

```dart
enum Personhood { natural, legal }

final class TaxpayerIdentity {
  final String rif;             // sin formato, tal como viene: J313371661
  final String displayName;     // nombreCompleto
  final Personhood personhood;  // 1, 2, 4 -> natural; 3, 5, 6 -> legal
  final String? regimeCode;     // tipoContribuyente
  final bool withholdingAgent;  // indAgenteRet == 'S'

  bool get isSpecial => regimeCode == '10';
}
```

- **Solo `10` es especial.** `00`, `11`, `12` y cualquier código desconocido van al Inicio
  ordinario. Es la opción conservadora: nadie se ve como especial sin serlo.
- Personalidad desconocida o ausente → `natural`, que es el comportamiento de hoy.

**Sale de `/api/auth/me`, que la app ya llama** en el login y al restaurar sesión. No se agrega
ninguna request:

- `MeResponseDto` y la entity `User` suman `userRif`, `nombreCompleto`, `personalidad`,
  `tipoContribuyente` e `indAgenteRet`, todos nullable. Las dos clases ya están escritas a mano
  (tienen `roles`), así que no hay trampa de freezed.
- `core/profile/` declara `sessionTaxpayerProvider`, que devuelve `TaxpayerIdentity?` y por defecto
  `null`.
- `bootstrap.dart` lo sobreescribe con uno que deriva la identidad de `authProvider`
  (`AuthAuthenticated(user)` → `user.toTaxpayerIdentity()`, cualquier otro estado → `null`). Es el
  mismo patrón que `TokenRefresher`: `core` no importa `features/auth` (regla 7).
- **Es reactivo a la sesión**: al cerrar sesión `authProvider` pasa a `unauthenticated`, la
  identidad queda en `null` y todo lo que la observa se reinicia.
- Si `User` no trae `userRif` (el fake viejo, o un backend que deje de mandarlo), la identidad es
  `null` y la app se comporta como hoy.

### 3.2 El perfil inicial depende de la personalidad

`ActiveProfileNotifier.build()` observa `sessionTaxpayerProvider`:

| Identidad | Perfil inicial |
|---|---|
| `null` | `PersonalProfile` (como hoy) |
| natural | `PersonalProfile` |
| jurídica | `CompanyProfileSelection(identity.rif)` |

Conserva la suscripción al `SessionController` que ya tiene (volver a personal al cerrar sesión).
Como observa la identidad, entrar con otra cuenta en el mismo proceso vuelve a calcular el perfil
inicial.

**En una cuenta jurídica no hay selector de perfiles**: no hay persona a la cual volver, y el backend
no da empresas vinculadas. El Inicio no muestra el control que lo abre. La barra inferior ya oculta
Documentos en modo empresa, así que eso sale solo.

### 3.3 `core/taxpayer/`: la llamada a `tax-payer`, compartida

Inicio, Perfil y RIF necesitan el perfil del padrón: por la regla 6, sube a `core/`.

| Archivo | Qué tiene |
|---|---|
| `taxpayer_api.dart` | Retrofit: `GET /api/taxpayers/profile/me`, con `Accept-Language: es` explícito |
| `taxpayer_profile_dto.dart` | DTOs, reflejo del JSON (6.1) |
| `taxpayer_profile_source.dart` | Interfaz `TaxpayerProfileSource`, implementación real con caché, y la falsa |
| `taxpayer_providers.dart` | Providers `keepAlive` del API y de la fuente activa |

`TaxpayerProfileSource.me()` devuelve `Future<Result<TaxpayerProfileDto>>`. **El `DioException`
muere acá**, con `failureFrom(e)`. Lo que cruza hacia las features es un DTO dentro de un `Result`,
y el mapeo a entity ocurre en el `data/` de cada feature.

**Caché de sesión, sin cachear errores:**

- una sola request aunque la pidan varias pantallas a la vez (se comparte el `Future` en vuelo);
- un `Error` no se guarda, así "Reintentar" vuelve a pedir;
- se limpia cuando el `SessionController` deja de estar `authenticated`, con `addListener` y
  `removeListener` en `ref.onDispose`, igual que `ActiveProfileNotifier`. Sin esto, entrar con otra
  cuenta mostraría el perfil de la anterior;
- sin expiración por tiempo: el dato no cambia de forma relevante en una sesión de 24 h.

**Implementación falsa** bajo `AppConfig.useFakeAuth`: devuelve el DTO de Mariana Salas, persona
natural. El `FakeAuthRemoteDataSource` suma a su usuario `personalidad: '1'`,
`tipoContribuyente: '00'`, `indAgenteRet: 'N'`, `userRif` y `nombreCompleto` coherentes, para que
`dev` sin backend siga entrando al Inicio personal.

### 3.4 Catálogo de tipos: solo para el rótulo

La pastilla del especial usa la descripción del catálogo `/api/types/contribuitor` para el código
de la identidad. **Qué Inicio se muestra lo decide el código del token, nunca el catálogo**: una
segunda request no puede cambiar ni bloquear el Inicio.

- Vive en `features/home/data/`: es el único consumidor.
- **Implementado** (desvío del diseño): sin `AsyncNotifier` propio. `HomeRepositoryImpl` resuelve el
  rótulo con una fuente que guarda la tabla la primera vez, no guarda errores y nunca lanza. Mismo
  comportamiento, una pieza menos.
- Si falla, o el código no está en la tabla, el rótulo es el fijo "Contribuyente especial".
- El texto del catálogo viene en mayúsculas ("CONTRIBUYENTE ESPECIAL"). La pastilla lo muestra con
  mayúscula inicial ("Contribuyente especial"): es un rótulo de la app, no un dato de un documento.

### 3.5 Inicio: identidad real, contenido demo en todos los flavors

El Inicio no tiene endpoints de dashboard. Lo único real que se puede poner es la identidad; el resto
(vencimientos, tareas, situación, declaraciones, fiscalización, avisos, empresas vinculadas) **sigue
en demo en todos los flavors**, como hoy. No es una regresión: el Inicio ya es demo en prod.

| Cuenta | Vista | Real |
|---|---|---|
| Natural | `PersonalHomeView` | `fullName`, `firstName`, `taxId`, `email`, `phone` |
| Jurídica ordinaria | `CompanyHomeView` | `legalName`, `rif` |
| Jurídica especial | `CompanyHomeView` + pastilla (3.4) | `legalName`, `rif` |

- `HomeRepository` no cambia de interfaz. La implementación pasa a `HomeRepositoryImpl`, que recibe
  la identidad de sesión y la fuente de `core/taxpayer`, y **superpone** los datos reales sobre la
  plantilla de demo.
- `companyDashboard(rif)` **deja de rechazar los RIF que no conoce** cuando el RIF es el de la
  identidad de sesión: devuelve la plantilla con la identidad real. Para cualquier otro RIF se
  mantiene el comportamiento de hoy (la empresa de demo del selector, o error).
- **`personName` y `personRole` pasan a ser nullable.** En una cuenta jurídica no hay "persona que
  opera", y la fila que los muestra se oculta.
- **`CompanyDashboard` suma `isSpecial` y `regimeLabel`** (la pastilla) y, si `withholdingAgent`,
  una línea "Agente de retención" en `summary`.
- `firstName` del Inicio personal es la primera palabra de `firstName` del padrón **con mayúscula
  inicial** ("VÍCTOR JOSÉ" → "Víctor"): es un saludo, no un dato de documento. El resto de los
  textos quedan en la caja del backend.
- Si falla `/me` de `tax-payer`, el Inicio igual se muestra: la identidad de sesión alcanza para el
  nombre y el RIF, y `email` y `phone` quedan con "No registrado". El Inicio no depende de una
  segunda request para aparecer.

### 3.6 Qué pasa a ser real en Perfil y RIF

| Método | Perfil activo | Origen |
|---|---|---|
| `ProfileRepository.profile()` | — | **`/me`** + relleno (3.7) |
| `ProfileRepository.security()` | — | demo, sin cambios |
| `ProfileRepository.companies()` | — | demo, sin cambios |
| `CredentialsRepository.taxIdCard` | `PersonalProfile` | **`/me`** + relleno |
| `CredentialsRepository.taxIdCard` | `CompanyProfileSelection` con el **RIF propio** | **`/me`** + relleno |
| `CredentialsRepository.taxIdCard` | `CompanyProfileSelection` con otro RIF | demo, sin cambios |
| `CredentialsRepository.certificate` | ambos | demo, sin cambios |

"RIF propio" es el de la identidad de sesión: es el caso de toda cuenta jurídica. El RIF de otra
empresa sigue en demo porque el endpoint para terceros es solo de funcionarios; queda como pedido a
backend en `backend-api.md` § 5.

Las implementaciones pasan a `ProfileRepositoryImpl` y `CredentialsRepositoryImpl`. Reciben la
fuente, la identidad de sesión, la bandera de relleno y, en credenciales, un reloj
(`DateTime Function() now`). Lo que sigue en demo delega en los `DemoSource` existentes.

**El certificado electrónico del perfil propio** (desvío del diseño, que lo dejaba en demo sin
cambios): la demo rechaza cualquier RIF que no sea el suyo, así que una cuenta de empresa recibía
"No encontramos esa empresa". Para el perfil propio se superpone la identidad real (titular y RIF)
sobre la plantilla de demo de su personalidad, con la misma regla que el Inicio.

**El rótulo del encabezado de Perfil** deja de ser siempre "Perfil personal": natural → "Perfil
personal"; jurídica → "Persona jurídica"; jurídica especial → "Contribuyente especial". Lo decide
la identidad de sesión.

### 3.7 Campos que el backend no manda: relleno solo en `dev` (Perfil y RIF)

**a) Campos que el contrato no modela**: identidad validada, completitud, último cambio de clave,
cantidad de empresas vinculadas, estado del certificado electrónico, actividad económica. Pasan a
ser **nullable** en `UserProfile` y `TaxIdCard`.

- En `dev` se rellenan con los valores de demo; en `staging` y `prod` quedan en `null`.
- Los valores viven en los `DemoSource` de cada feature, que siguen siendo **el único archivo con
  datos inventados** de la feature, con un comentario por campo sobre qué dato de backend lo
  reemplazaría.
- La bandera es un parámetro `includePlaceholders` del repositorio; el provider la arma con
  `AppConfig.isDev` (desvío: `AppConfig.flavor` lanza con un `FLAVOR` vacío, y esos providers se
  construyen también en los tests).

**b) Campos que el contrato modela pero no vienen** (registro mercantil, cédula, fechas, correo,
teléfono, domicilio): **"No registrado"** en todos los flavors. Nunca se rellenan con demo.

**Cómo se oculta un `null` de la clase (a):**

- dato puro (estadísticas del encabezado de Perfil): se oculta la pieza; si el encabezado se queda
  sin estadísticas, se oculta la fila completa. La pantalla del RIF **no pinta** `activity` (ni
  domicilio ni fechas, desde el rediseño), así que ahí no hay nada que ocultar;
- entrada de navegación (Empresas vinculadas, Certificado electrónico, Verificar identidad): la
  entrada se mantiene y se omite solo su línea de detalle.

Esta regla es de Perfil y RIF. El Inicio sigue la de 3.5.

---

## 4. Mapeo

Los textos quedan en la caja del backend (mayúsculas), como en los documentos del SENIAT. Los
espacios repetidos se colapsan. `"NO APLICA"`, `"NO INDICA"` y la cadena `"null"` cuentan como
ausentes.

### 4.1 Formatos

| Dato | Entrada | Salida |
|---|---|---|
| RIF | `J313371661` | `J-31337166-1`. Si no tiene la forma letra + 9 dígitos, tal cual |
| Cédula | `nationalId` `17855550` + letra del RIF `V` | `V-17.855.550` |
| Fecha | `2027-03-16` | `16/03/2027`. Si no parsea: "No registrada" |
| Nombre | `firstName` + `lastName` | unidos y recortados. Jurídica: solo `lastName`. Sin ninguno: el RIF formateado |

### 4.2 `UserProfile` (Perfil)

| Campo | Origen |
|---|---|
| `fullName` | nombre (4.1) |
| `taxId` | RIF (4.1) |
| `email` | `email`, o "No registrado" |
| `phone` | `fiscalAddress.primaryPhone`, o "No registrado" |
| `address` | corta: `city` + `, Municipio ` + `municipality`, con lo que exista; si no, `state`; si no, "No registrado" |
| `identityVerified`, `completeness`, `lastPasswordChange`, `linkedCompanies`, `certificate` | relleno 3.7 (a) |

### 4.3 `TaxIdCard` (RIF)

| Campo | Origen |
|---|---|
| `holderName` | nombre (4.1) |
| `taxId` | RIF (4.1) |
| `contributorType` | `personhood.code`: 1, 2, 4 → "Natural"; 3 → "Jurídica"; 5 → "Gubernamental"; 6 → "Sucesión"; otro → `description` |
| `backingDocumentLabel` / `backingDocument` | 1, 2, 4: "Cédula" + cédula (4.1). 3, 5, 6: "Registro Mercantil" + `registryOffice · documentNumber`. Faltante: "No registrado" |
| `address` | completa: `roadType`, `buildingType`, `premisesType`, `sectorType`, `city`, `state` (`description`), las que existan, unidas por `, ` |
| `issuedAt` / `expiresAt` | `certificateIssuedOn` / `certificateExpiry` (4.1) |
| `status` | por `certificateExpiry` contra `now()`: vencido si pasó; `expiringSoon` si faltan 30 días o menos; `valid` si no. Sin fecha: `valid` |
| `activity` | relleno 3.7 (a) |

**Supuesto:** `certificateExpiry` es la vigencia del RIF (regla de tres años, validación V-13), no
la del certificado electrónico de firma.

### 4.4 Inicio

| Campo | Origen |
|---|---|
| `PersonalDashboard.fullName` | nombre (4.1) del padrón; si falló, `identity.displayName` |
| `PersonalDashboard.firstName` | 3.5 |
| `PersonalDashboard.taxId` / `CompanyDashboard.rif` | RIF (4.1) de la identidad |
| `PersonalDashboard.email` / `phone` | como en 4.2 |
| `CompanyDashboard.legalName` | `identity.displayName` |
| `CompanyDashboard.isSpecial` / `regimeLabel` | 3.4 |

---

## 5. Estados

- `profileProvider`, `taxIdCardProvider` y el del Inicio siguen siendo `AsyncNotifier` con
  `retry: _noAutoRetry`. El del Inicio ya observa `activeProfileProvider`, que ahora depende de la
  identidad: no hace falta observar la identidad aparte para elegir la vista.
- El catálogo de tipos **no** tiene notifier propio (ver 3.4): lo resuelve el repositorio del
  Inicio, y su error cae al rótulo fijo.

---

## 6. Modelo de datos

### 6.1 DTOs de `core/taxpayer/`

Modelan **solo lo que se mapea**, todo opcional:

- `TaxpayerProfileDto`: `rif`, `nationalId`, `firstName`, `lastName`, `personhood`, `email`,
  `certificateIssuedOn`, `certificateExpiry`, `fiscalAddress`, `commercialRegistry`.
- `CodeDescriptionDto`: `code`, `description`.
- `FiscalAddressDto`: las partes de 4.3 más `municipality`, y `primaryPhone`.
- `CommercialRegistryDto`: `registryOffice`, `documentNumber`.

Quedan afuera `shareholders`, `personalSignatures`, `taxObligations`, `legalRepresentative`,
`companyClass`, `fiscalYearEnd`, `secondaryPhone`. Sin colecciones, se puede usar `freezed` sin la
trampa de 3.2.5.

### 6.2 DTO del catálogo (`features/home/data/`)

`ContributorTypeDto`: `codigoTipoContribuyente`, `descripcionTipoContribuyente`. La lista la maneja
el datasource; el DTO no tiene colecciones.

### 6.3 Entities

- `User` (auth): `+ taxId`, `+ displayName`, `+ personhoodCode`, `+ regimeCode`,
  `+ withholdingAgent`, nullable, más `toTaxpayerIdentity()` en `data/`.
- `TaxpayerIdentity` (core): 3.1.
- `UserProfile`: `identityVerified`, `completeness`, `lastPasswordChange`, `linkedCompanies`,
  `certificate` pasan a nullable.
- `TaxIdCard`: `activity` pasa a nullable.
- `CompanyDashboard`: `personName`, `personRole` pasan a nullable; `+ isSpecial`, `+ regimeLabel`.

---

## 7. Errores

Sin cambios en `error_mapper`:

| Respuesta | `Failure` | Efecto |
|---|---|---|
| 401 | — | el `AuthInterceptor` cierra la sesión, como hoy |
| 403 en `tax-payer` (token de funcionario) | `UnauthorizedFailure` con el mensaje del servicio | se muestra, sin cerrar sesión |
| 404 en `tax-payer` (cuenta sin contribuyente; existen en prod) | `UnknownFailure` con el mensaje del servicio | "El contribuyente solicitado no existe en nuestra Base de Datos." |
| 500 | `ServerFailure` | mensaje genérico de la pantalla |
| sin red | `NetworkFailure` | mensaje genérico |
| cualquier error del catálogo | — | rótulo fijo, sin mensaje |

En el Inicio, un error de `tax-payer` no es un error de pantalla (3.5).

---

## 8. Fuera de alcance

- **Contenido real del Inicio**: no hay endpoints de dashboard.
- **Empresas vinculadas reales** de una persona natural, y el RIF real de esas empresas.
- **Inicio propio para `11` (régimen simplificado) y `12`**: van al ordinario.
- **Usar `emailUsuario`** (el correo de la cuenta, distinto del del contribuyente).
- **Accionistas, representante legal, firmas y obligaciones** del perfil.
- **Seguridad y certificado electrónico**: siguen en demo.
- **`GET /api/taxpayers/profile?identifier=`**: no se cablea.

---

## 9. Tests

Los fixtures reproducen **la forma exacta** de las tres respuestas reales, con RIF, nombres,
correos, teléfonos y direcciones ficticios. Las respuestas reales y las credenciales **no se
versionan**.

| Test | Qué fija |
|---|---|
| `test/features/auth/data/...` | `MeResponseDto.fromJson` con las tres formas; `"null"` como ausente; `toTaxpayerIdentity()`: natural, ordinario, especial, `11`/`12` como ordinario, sin `userRif` → `null` |
| `test/core/profile/active_profile_notifier_test.dart` | perfil inicial por identidad; recalcula al cambiar de identidad; vuelve a personal al cerrar sesión |
| `test/core/taxpayer/taxpayer_profile_dto_test.dart` | `fromJson` con las tres formas; centinelas; campos ausentes |
| `test/core/taxpayer/taxpayer_profile_source_test.dart` | una request con dos consumidores; no cachea errores; limpia al cerrar sesión; `DioException` → `Error` |
| `test/features/profile/data/...` | mapeo 4.2; relleno con y sin `includePlaceholders`; "No registrado" |
| `test/features/credentials/data/...` | mapeo 4.3; RIF propio real en modo empresa; RIF ajeno en demo; estados por fecha con reloj fijo |
| `test/features/home/data/...` | superposición 4.4 para las tres cuentas; `companyDashboard` con RIF propio desconocido para la demo; Inicio sin `tax-payer`; pastilla con catálogo y con catálogo caído; "Agente de retención" |
| notifiers | con repositorio mockeado (mocktail) |
| pantallas | Inicio sin selector en cuenta jurídica, sin fila de persona, con pastilla; Perfil con rótulo por identidad y piezas ocultas; todo a 320 px y texto al 160 % |
| `test/live/taxpayer_profile_live_test.dart` (tag `live`) | sin token, `/api/taxpayers/profile/me` y `/api/types/contribuitor` responden 401 |

**Verificación manual al cierre:** correr el flavor `dev` contra el backend, entrar con las tres
cuentas de prueba, y capturar Inicio, Perfil y RIF de cada una.

---

## 10. Documentación

- `docs/features/home.md`, `profile.md`, `credentials.md`, `auth.md`: endpoints, mapeo, qué quedó
  en demo, relleno por flavor.
- `docs/backend-api.md`:
  - tabla de rutas de § 2 con `tax-payer` y el catálogo;
  - § 3: los hallazgos de la sección 2 de este spec;
  - § 4: el servicio `tax-payer`, y en auth el JWT RS256 y los claims nuevos;
  - § 5: sale la fila "Nombre y correo del usuario", entran "perfil de terceros para
    contribuyentes", "empresas vinculadas" y "significado de los códigos `11` y `12`";
  - fecha de verificación.
- `README.md`: índice de features, si cambia algún título.
- Dartdoc en todo miembro público nuevo.

---

## 11. Orden de implementación

Cada fase termina con `make analyze` y `make test` en verde, y con parada para revisión.

1. **Identidad de sesión**: `MeResponseDto`/`User` ampliados, `TaxpayerIdentity`,
   `sessionTaxpayerProvider` y override en `bootstrap`, perfil inicial en `ActiveProfileNotifier`,
   fake de auth. Tests.
2. **`core/taxpayer/`**: DTOs, API, fuente real con caché y falsa, providers. Tests.
3. **Perfil y RIF**: entities nullable, relleno, `ProfileRepositoryImpl`,
   `CredentialsRepositoryImpl`, rótulo del encabezado, piezas ocultas. Tests.
4. **Inicio**: `HomeRepositoryImpl` con superposición, catálogo de tipos, pastilla, línea de agente
   de retención, sin selector ni fila de persona en cuentas jurídicas. Tests.
5. **Cierre**: test live, documentación, `make ci`, y verificación manual con las tres cuentas.

---

## 12. Addendum (2026-09-24): Inicio de empresa rediseñado y pestañas con el RIF propio

Surge de la verificación manual con la cuenta especial. Aprobado en conversación el 2026-09-24.

**Problema.** Una cuenta de empresa arranca en `CompanyProfileSelection` con su RIF real, y las
demos de `portfolio`, `company`, `invoicing` y `documents` solo aceptan el RIF de demo: Cartelera,
Calendario, Facturación y Más mostraban "No encontramos esa empresa". Además, al arrancar con una
sesión de empresa guardada, se veía un instante el Inicio personal de demo hasta que respondía
`/api/auth/me`.

**Decisiones.**

1. **Inicio de empresa según el diseño nuevo**, reutilizando las piezas del personal:
   `DashboardHero` (razón social, `RIF · Activa`, campana, chip de la persona que abre el selector,
   y `SituationCard` "Tu empresa hoy" con "Ver obligaciones urgentes"), `QuickActionGrid` (Mi RIF,
   Mi Cartelera, Mi Calendario, Mis Pagos), `TaskCard`, `DeadlineRow`, `FilingRow` + "Nueva
   declaración", `PortfolioCard`, Personas y accesos, Actividad reciente. Salen el encabezado
   propio, el titular "N acciones pendientes", las dos métricas y los botones de datos de la
   empresa y cerrar sesión del encabezado (el cierre vive en Perfil).
   - **No hay chip "Perfil personal" ni flecha de volver** (el chip del diseño es un error). Se
     vuelve al perfil personal desde el selector de la persona. En una cuenta de empresa no hay
     chip de persona.
   - La pastilla "Contribuyente especial" ocupa el lugar del *eyebrow* del hero.
   - `CompanyDashboard` suma `filings` (`List<TaxFiling>`); la plantilla de demo usa los textos del
     diseño. `DeadlineRow` conserva sus tres tonos (el violeta del diseño sale azul marino).
   - `FilingRow` suma `actionLabel`: si viene, un enlace reemplaza a la pastilla y la fecha.
2. **La barra de empresa es la personal**: Inicio · Calendario · Cartelera · Perfil. Facturación y
   Más salen de la barra (las ramas siguen en el router).
3. **RIF propio en las cuatro demos**: `portfolio`, `company`, `invoicing` y `documents` suman un
   `XRepositoryImpl` que, con el RIF de la identidad de sesión, pide la plantilla de empresa de la
   demo y le pone razón social y RIF reales. Otro RIF, o sin identidad: la demo, como antes.
4. **Identidad "todavía no conocida"**: `core/profile` suma `sessionTaxpayerResolvingProvider`
   (`bool`, default `false`), que `bootstrap` sobreescribe con "hay sesión y `authProvider` todavía
   no resolvió". Mientras es `true`, el Inicio muestra su estado de carga en vez del panel personal
   de demo.

### 12.1 Correcciones de la revisión final (2026-09-24)

- **Estado de la identidad en cuatro valores** (`signedOut`, `resolving`, `failed`, `ready`) en lugar
  del booleano de la decisión 4, más `sessionTaxpayerRetryProvider`. Se calcula con el estado de la
  sesión y con `isLoading`/`hasError` de auth, nunca con su `.value`, que Riverpod 3 conserva entre
  cuentas.
- **Con sesión y sin identidad, Perfil y RIF devuelven error**, no la demo.
- **El certificado propio superpone la identidad solo en `dev`**; fuera de `dev`, error honesto
  (corrige el desvío de 3.6).
- **Una cuenta de empresa no puede cambiar de perfil** fuera de su propia empresa.
- **Sin persona de demo en la cabecera del espacio de empresa** (`CompanyWorkspace.isOwnAccount`) y
  sin RIF de demo en las declaraciones del Inicio personal.

