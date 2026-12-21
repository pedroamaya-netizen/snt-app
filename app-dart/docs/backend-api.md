# Backend y documentación de API

Dónde vive la documentación de los endpoints, cómo leerla, y qué responde hoy el ambiente de
desarrollo. **Leer este documento antes de integrar cualquier endpoint**: el contrato no se inventa
ni se deduce de la UI, sale de las fuentes que están acá.

> Última verificación contra el ambiente dev: **2026-09-24**, con `curl`, con tres cuentas de
> prueba (natural, jurídica ordinaria y jurídica especial) y con los tests de integración de
> `test/live/` (`make test-live`). Las rutas de `tax-account-service` se sondearon sin token el
> **2026-09-27**. Las escrituras de `tax-payer` (`addresses/me`, `phones/me`, `email/me`) se
> verificaron con una cuenta de contribuyente el **2026-10-01** (§ 4). El claim `onboarding` y la
> vigencia de 5 minutos del JWT se verificaron con `signin` + `/me` el **2026-10-08** (§ 4).

---

## 1. Fuente de verdad

**https://seniat-api-docs-documentation.vercel.app/**

Desde el 2026-10-16 (trae `auth-service/onboarding` y `tax-payer/autoservicio-natural`). Los sitios
anteriores (`incredible-marigold-81ed41.netlify.app`, `superb-faloodeh-38330b.netlify.app`) **quedaron
desactualizados**. Si una ruta que backend da
por publicada no aparece, lo primero es confirmar que se está leyendo el sitio vigente.

El equipo de backend publica ahí la documentación de los endpoints y la va ampliando a medida que
libera servicios. Es lo primero que hay que consultar antes de escribir un `DataSource`.

No es una página HTML común: es una **colección [Bruno](https://usebruno.com)** en formato
`opencollection 1.0.0`, renderizada en el navegador por el viewer de `cdn.usebruno.com`. Todo el
contenido viene embebido en el HTML como un único string de JavaScript (`const collectionData`), así
que **un `curl` pelado o un fetch de texto no muestra nada útil** — solo el `<title>`.

### Cómo leerla desde la terminal (o desde un agente)

```bash
curl -sL https://seniat-api-docs-documentation.vercel.app/ -o /tmp/docs.html

node -e '
const fs = require("fs");
const h = fs.readFileSync("/tmp/docs.html", "utf8");
const start = h.indexOf("\"", h.indexOf("const collectionData = "));
let j = start + 1;
while (j < h.length) {
  if (h[j] === "\\") { j += 2; continue; }
  if (h[j] === "\"") break;
  j++;
}
fs.writeFileSync("/tmp/collection.yaml", new Function("return " + h.slice(start, j + 1))());
'
```

Eso deja en `/tmp/collection.yaml` el YAML completo (~1,2 MB el 2026-10-24; eran ~94 KB antes de
que entraran las declaraciones): carpetas por servicio, cada request con
método, URL, body de ejemplo, respuestas de ejemplo y documentación en markdown (`docs.content`) con
validaciones campo por campo y tabla de errores. Es bastante más detallado que lo que se ve en el
viewer de un vistazo.

Para navegar el YAML extraído:

```bash
grep -nE "^ +(name|method|url): " /tmp/collection.yaml   # inventario de requests
```

### Fuentes secundarias — el repo del backend

`../core-backend` (clon de `https://gitlab.3dlinkweb.com/3dlinkweb/seniat/backend/core-backend.git`)
tiene el origen de esa colección y, además, el código fuente:

| Ruta | Qué es |
|---|---|
| `core-backend/api-docs/` | La colección Bruno sin bundlear, un `.yml` por request + `folder.yml` |
| `core-backend/api-docs (md)/` | La misma documentación exportada a markdown suelto, más cómoda de leer |
| `core-backend/auth-service/src/` | **Código real** del servicio de autenticación (Spring Boot). La última palabra ante cualquier duda de contrato |
| `core-backend/sarem-api-docs/` | Colección del proveedor Saren/Sarem, aparte |

⚠️ **El clon local va por detrás de la página.** Al 2026-09-22 el clon está en `master` del
**2026-09-04** y solo trae `auth`, mientras que el export publicado en Netlify es del **2026-09-18** e
incluye además `external-bridge-service` y `tax-declarations-service`. Ante discrepancia, **manda la
página**; y antes de usar el repo local, `git -C ../core-backend pull`.

El export del **2026-09-23** suma `tax-account-service` (compromisos, catálogos de impuestos y
bancos, estado de cuenta) y `tax-payer` (perfil del contribuyente, ver § 4).

Al **2026-09-27**, `origin/develop` del backend ya trae el código de `tax-account-service`
(`tax-account-service/src/`, su `README.md`) y el contrato del borde en
`api-gateway/contracts/tax-account-service.yaml`, que documenta **parámetros que la colección no
muestra** (`origen`, `codImpuesto`, `page`, `size`...). Para leerlo sin tocar el working tree del
clon: `git -C ../core-backend fetch` y `git -C ../core-backend show origin/develop:<ruta>`.

---

## 2. Ambiente de desarrollo

```
https://d1swf0axwk3b0j.cloudfront.net
```

Es el entorno `develop` de la colección ("CloudFront de st-backend-ecs (AWS); entra por el ALB al
api-gateway") y el que usa `config/dev.json`. El host anterior, `d3jucipic6395b.cloudfront.net`,
seguía respondiendo igual el 2026-10-24, incluidas las rutas de declaraciones; las verificaciones
viejas de este documento que lo nombran se hicieron contra ese.

Un **único host para todos los servicios**, detrás de un API gateway en CloudFront. La colección
Bruno trae además un entorno `local` (`http://localhost:8080`), pensado para correr los servicios en
la máquina del backend — **ese puerto no aplica acá**: en dev todo cuelga del mismo origen, cambia
solo el prefijo de la ruta. El entorno `pre` apunta a `https://apiq.seniat.gob.ve` (staging).

En la app se inyecta por `--dart-define-from-file`, en `API_BASE_URL` de `config/dev.json` (ver
[CLAUDE.md § 4](../CLAUDE.md), sección Flavors y configuración). `config/*.json` está gitignorado,
así que este documento es el lugar donde queda anotada la URL.

### Estado real de cada ruta en dev

Verificado con `curl` el 2026-09-22:

| Método | Ruta | Respuesta observada |
|---|---|---|
| GET | `/api/captcha/token` | **200**, `text/plain` con el UUID pelado |
| GET | `/api/captcha?token=` | **200**, `image/png` |
| POST | `/api/captcha` | **200** / 400 con validación |
| POST | `/api/auth/signin` | Funciona. La app envía `channel: "MOBILE"`, que `feat/signin-rif` hace obligatorio; dev lo ignora (verificado el 2026-11-06). Credenciales malas → **400** con `message` en inglés (ver § 3.4). **2026-10-05/06:** con el usuario de prueba `exicol` responde **500** del gateway (traceId `bc54d75ec75afe8bf4574c6530396514`, `fde3312a8528f6afd9ebcf69b85dc34f`, `286e7e0db9d95daaffc4dfb90a6e87d5`); un usuario inexistente sigue dando 400, así que es propio de esa cuenta |
| GET | `/api/auth/session/active` | Funciona sin token (2026-11-16): `{"active":false}` para un usuario inexistente, 400 sin `channel` o con un canal inválido |
| POST | `/api/auth/signin/switch`, `/api/auth/signin/back` | **Sin verificar**: no se pudo obtener un token de una cuenta con empresas (ver la fila anterior) |
| POST | `/api/auth/signup` | 400 con validación → la ruta existe |
| GET | `/api/auth/me` | **401** sin token |
| GET | `/api/2fa`, `/api/2fa/secret` | **401** sin token |
| POST | `/api/2fa` | requiere token |
| GET | `/api/user/questions?captchaToken=&user=` | responde (400 con token inválido) |
| POST | `/api/user/validate-answers` | disponible |
| GET | `/api/types/society`, `/api/types/contribuitor` | **401** sin token |
| POST/GET | `/api/saime/verifications[/{code}]` | **401** sin token |
| GET | `/api/saren/companies`, `/api/saren/companies/record` | **401** sin token |
| POST | `/api/onboarding/legal/identification-company` | **200** con `exicol` / `User123*` (2026-10-29), sin captcha ni firma |
| POST | `/api/onboarding/legal/unregistered/identification-company` | **401** sin firma; **400** de validación con la firma de la app y el cuerpo vacío (2026-10-29) |
| GET | `/api/tax/declaration-types` | 404 hasta fines de septiembre; **401** sin token el 2026-10-24: desplegado |
| GET | `/api/islr/natural/declarations/fiscal-periods`, `/history`, `/api/islr/natural/estimated-declarations/eligibility`, `/api/islr/juridica/declarations/fiscal-periods`, `/api/iva/declarations/selection-context`, `/api/iva/declarations/taxpayer-profile`, `/api/tax/declaration-situations` | **401** sin token (2026-10-24): desplegadas. Una ruta inexistente da 404, así que el 401 no es un comodín del gateway |
| GET | `/api/taxpayers/profile/me` | **401** sin token; **200** con token de contribuyente (2026-09-24) |
| GET | `/api/taxpayers/profile?identifier=` | **403** con token de contribuyente: solo funcionarios |
| GET | `/api/types/contribuitor` | **401** sin token; **200** con token, 4 códigos (ver § 3.7) |
| GET, PUT | `/api/taxpayers/addresses/me` | **401** sin token; **200** con token de contribuyente (2026-10-01) |
| GET, PATCH | `/api/taxpayers/phones/me` | **404**: retirada por backend (2026-11-11) |
| PUT | `/api/taxpayers/email/me` | **404**: retirada por backend (2026-11-11) |
| GET | `/api/user/contact/me` | **200** con token de contribuyente (2026-11-11): `{email, primaryPhone, secondaryPhone}` |
| POST, PUT | `/api/user/contact-change/otp`, `/email`, `/primary-phone`, `/secondary-phone` | Con token (2026-11-11): `otp` con el correo actual → 200 `UNCHANGED`; los tres `PUT` con `{}` → 400 «Debe indicar el dato de contacto.» `/mobile` y `/phone` dan **404** desde el renombre de 4e2bcf8d (2026-11-11) |
| GET | `/api/compromisos`, `/api/compromisos/identificador`, `/api/compromisos/situacion` | **401** sin token (2026-09-27): desplegadas |
| GET | `/api/catalogos/impuestos`, `/api/catalogos/bancos-recaudadores` | **401** sin token (2026-09-27): desplegadas |
| GET | `/api/estado-cuenta/transacciones`, `/no-conciliados`, `/expediente` | **401** sin token (2026-09-27): desplegadas. El 200 no se sondeó: exige resolver un captcha |

---

## 3. Siete cosas que la colección no dice y el ambiente sí

Son diferencias reales entre lo documentado y lo desplegado. Ignorarlas cuesta horas de depuración.

### 3.1 Hay **dos** formatos de error, según quién responda

El gateway y los servicios no fallan igual. El manejo de errores en `data/` tiene que contemplar los
dos, porque el mismo endpoint puede devolver uno u otro según dónde se corte la llamada:

**Gateway** (ruta inexistente, token ausente o inválido) — RFC 7807, `application/problem+json`:

```json
{
  "type": "https://seniat.gob.ve/problems/authentication-required",
  "title": "Authentication required",
  "status": 401,
  "detail": "A valid access token is required for this request.",
  "instance": "/api/auth/me"
}
```

El gateway no manda `code`, salvo por su `type`: desde core-backend `a5449b25` (2026-12-16) el 401
que corta una sesión porque la situación del contribuyente ya no le permite operar trae
`type: https://seniat.gob.ve/problems/taxpayer-situation-blocked`. `mapDioException` lo convierte en
`code: TAXPAYER_SITUATION_BLOCKED`, el mismo que manda auth-service (ver «Situación bloqueada» en
`docs/features/auth.md`).

**Servicio** (la request llegó y falló por negocio o validación) — `application/json`, el
`ErrorResponseDto` que documenta la colección:

```json
{
  "message": "You must provide the password., You must complete the captcha., You must provide the username.",
  "status": 400,
  "error": "Bad Request",
  "timestamp": "2026-09-22T16:43:08.593815385"
}
```

Ojo con `message`: en los errores de validación viene **una sola cadena con todos los mensajes
concatenados por `, `**, no una lista. No es directamente mapeable a errores por campo.

### 3.2 El gateway exige token donde la colección dice que no hace falta

La documentación de `external-bridge-service` afirma que **ninguno** de sus endpoints requiere
autenticación (el servicio no declara Spring Security). Cierto a nivel de servicio — pero en dev
están detrás del gateway, y `/api/saime/**` y `/api/saren/**` responden **401 sin `Authorization`**.
Desde la app hay que mandar el JWT igual.

### 3.3 Sin `Content-Type: application/json`, el servicio responde 500

`POST /api/captcha` devuelve **500** —con el `problem+json` genérico del gateway, sin ninguna
pista— cuando la petición llega sin la cabecera de tipo de contenido. No es un 400 ni un 415:
parece una caída del backend cuando en realidad falta una cabecera del cliente.

El cliente de la app la fija en `BaseOptions` (`buildDio` / `buildBareDio`), así que en producción
no ocurre. Importa al escribir pruebas o al sondear con herramientas: un `Dio()` por defecto **no**
la manda, y un test armado así acusa al backend de un fallo que es del cliente. Por eso
`test/live/auth_api_live_test.dart` construye su cliente con `buildBareDio`.

### 3.4 Las credenciales incorrectas dan **400**, no 401 ni 404

La documentación del backend lista para `signin` un `404 Usuario no encontrado` y un
`429 Demasiados intentos, {n}`. **En dev no ocurre ninguno de los dos.** Verificado el 2026-09-23,
resolviendo un captcha a mano y enviando un usuario inexistente:

```json
{
  "message": "Incorrect password. Please check and try again.",
  "status": 400,
  "error": "Bad Request",
  "timestamp": "2026-09-23T14:59:15.540762539"
}
```

Tres consecuencias para la app:

- **Es un 400**, el mismo código que los errores del captcha y los de campos obligatorios. Hay que
  distinguirlos por el texto; lo hace `AuthRepositoryImpl._loginFailure`.
- **El mensaje viene en inglés**, así que no es presentable: la app lo reemplaza por el del comp y
  guarda el original en el log.
- **Es el mismo mensaje para usuario inexistente y para clave incorrecta**, lo cual está bien —
  distinguirlos le confirmaría a un atacante qué usuarios existen— y coincide con lo que el diseño
  ya pedía.

Los textos del captcha también cambian de idioma entre ambientes (`invalid captcha` en dev,
`captcha invalido` en la documentación), así que cualquier lógica que dependa de ellos tiene que
apoyarse en lo estable: la palabra `captcha` y el propio token enviado.

### 3.5 El ruteo del gateway es por método

Una ruta que existe para `POST` da **404** con `GET`, y `HEAD` no está ruteado en ninguna. Un
`curl -I` sobre `/api/captcha/token` devuelve 404 aunque el `GET` funcione perfecto: para sondear
rutas, usar siempre el método real.

### 3.6 La respuesta real de `tax-payer` no es la del ejemplo

El ejemplo de `profile` está marcado como "ilustrativo", y lo es. Contra dev, con tres cuentas:

1. **Persona jurídica: solo `lastName`**, con la razón social. Ni `firstName` ni `nationalId`.
2. **`certificateIssuedOn` sí viene**, junto a `certificateExpiry`.
3. **`fiscalAddress` es mucho más rica**: `addressType`, `roadType`, `buildingType`,
   `premisesType`, `sectorType`, `city`, `parish`, `municipality`, `state` como `{code, description}`,
   más `reference`, `postalCode`, `primaryPhone` y `secondaryPhone`. **El valor está en
   `description`**: `roadType.description` es `"19 CRUCE CON CALLE 13"`, no el tipo de vía.
4. **Hay centinelas de texto**: `premisesType` puede venir `{code: null, description: "NO APLICA"}`,
   `reference` como `"NO INDICA"`, `companyClass` como `"NO APLICA"`, y hay espacios dobles
   (`"PISO  MEZZANINA"`). `TaxpayerFormat.clean` los trata como ausentes o los colapsa.
5. **Las secciones vacías se omiten**: ninguna de las dos jurídicas trae `legalRepresentative` ni
   `commercialRegistry`, aunque la documentación dice que la personalidad 3 los lleva.
6. **`shareholders` no son solo accionistas**: en las jurídicas traen personas "AUTORIZADO USO
   INTERNET".

### 3.7 El tipo de contribuyente solo viene en auth

| Cuenta de prueba | `personalidad` | `tipoContribuyente` | `indAgenteRet` |
|---|---|---|---|
| Natural | `1` | `00` | `N` |
| Jurídica ordinaria | `3` | `00` | `N` |
| Jurídica especial | `3` | `10` | `S` |

`tipoContribuyente` e `indAgenteRet` vienen **solo** en `GET /api/auth/me` (y en el JWT); el perfil
de `tax-payer` no los trae. El catálogo `GET /api/types/contribuitor` tiene cuatro códigos —y no el
`"01" · "Persona Natural"` del ejemplo de la documentación—:

| Código | Descripción |
|---|---|
| `00` | CONTRIBUYENTE ORDINARIO |
| `10` | CONTRIBUYENTE ESPECIAL |
| `11` | CONTRIBUYENTE DE RÉGIMEN SIMPLIFICADO |
| `12` | CONTRIBUYENTES ESPECIALES/ORDINARIOS |

La app trata como especial **solo el `10`**. El significado del `12` está pendiente de confirmar.

---

## 4. Servicios documentados hoy

### `auth-service` (`ve.gov.seniat.auth`, Spring Boot)

El único con documentación extensa: validaciones por campo, ejemplos de respuesta y tabla de errores
por endpoint.

- **JWT RS256** (`kid: auth-service-rsa`). ⚠️ **Desde el 2026-10-08 la vigencia en dev es de 5
  minutos, no 24 h**: `exp - iat = 300` en un token real, y `JwtServiceImpl` de `origin/develop`
  tiene `EXPIRATION_TIME = 5 * 60 * 1000L`. Sin refresh token, eso expulsa al login a los 5 minutos
  de cualquier sesión —incluido un onboarding a medio hacer—. A confirmar con backend si es un
  valor de prueba. La colección todavía dice HS256; el
  desplegado firma con RSA y lleva `iss` (`https://identidad.seniat.gob.ve`), `aud`
  (`api.seniat.gob.ve`), `scope`, `sub`, `roles`, `iat`, `exp` y la identidad del contribuyente
  (`userRif`, `nombreCompleto`, `personalidad`, `tipoContribuyente`, `indAgenteRet`,
  `emailContribuyente`, `emailUsuario`, `codDependencia`). **Ya no trae claim `userId`**; la app no
  decodifica el JWT, así que no le afecta.
  Roles: `FUNCIONARIO`, `FUNCIONARIO_EXTERNO`, `CONTRIBUYENTE`, `AUTORIZADO_INTERNET`.
- **`onboarding` (booleano, 2026-10-08)**, en el JWT y en `/me`. Es `true` cuando el documento del
  contribuyente tiene una verificación facial de SAIME con resultado `VERIFIED` en
  `DATOSCONTRIBUYENTE.SC_VERIFICACIONES_T` (la tabla que escribe `external-bridge-service` en la
  prueba de vida). **`false` = el usuario todavía no hizo el onboarding.** Se calcula al emitir el
  token, así que no cambia hasta el próximo login. En un token de `signin-switch` es el de la
  empresa. Cada fila de `empresas` trae además su propio `onboarding`, el del `rifRelacion`.
  Verificado con una cuenta natural: `onboarding: true` arriba y `false` en su única empresa.
  `/me` también trae campos nuevos que la app no usa (`subject`, `name`, `nombreContribuyente`,
  `apellidoContribuyente`, `codPerfil`, `codRolRif`, `esRepresentante`...). Cómo lo usa la app:
  [auth.md](features/auth.md).
- **`GET /api/auth/me` trae la identidad del contribuyente**, además de `userId`, `username` y
  `roles`. `emailUsuario` puede venir como la **cadena** `"null"`. La app la publica como estado de
  sesión (`sessionTaxpayerProvider`).
  Desde el 2026-12-04 el token es opaco y no hay refresh: ver «Token opaco, sin refresh» en
  [auth.md](features/auth.md).
- **`/me` también trae `empresas`, `origen` y `origenUsername`** (según `AuthenticatedUser` de
  `seniat-security-spring-starter` en `origin/develop`, 2026-10-05; **sin verificar en dev**).
  `empresas` es una fila por relación `{razonSocial, tipoRelacion, rifRelacion,
  relacionRazonSocial}` sacada de `RELACION_CONTRIBUYENTE` (relaciones `01`–`09`, el usuario como
  origen): repite la empresa por cada tipo de relación, mezcla personas naturales (V/E) y puede
  incluir el propio RIF del usuario. `origen`/`origenUsername` solo vienen en un token de switch.
- **`POST /api/auth/signin/switch`** `{ "rif": "J401084400" }` → `{ "token" }` a nombre de la
  empresa, con `origen`/`origenUsername` del usuario que cambió. `rif` sin guiones y uno de los
  `rifRelacion` de `empresas`. Errores: 403 (empresa no asociada, sesión de origen inválida, rol no
  habilitado), 404 (usuario no encontrado, empresa sin usuario habilitado), 500. Estando ya en una
  empresa, cambia desde el origen y conserva el mismo `origen`.
- **`POST /api/auth/signin/back`** sin cuerpo → `{ "token" }` del usuario de origen, con la forma
  del de `signin`. 400 si el token no viene de un switch. **Ningún token se revoca** en switch ni
  en back. Los dos exigen el scope `identity:write` y tienen un límite de 60 peticiones; cada intento
  se audita (`session.switch` / `session.back`). Cómo los usa la app: [auth.md](features/auth.md).
- **Una sesión por usuario y canal** (`auth:session:{usuario}:{canal}` en Redis). Entre el
  2026-11-15 y el 2026-11-16 un `signin` sobre una viva respondía 409 `SESSION_ALREADY_ACTIVE`;
  desde `b4a0640a` (2026-11-16) **la revoca**: el gateway rechaza con 401 todos sus tokens, también
  los de `signin-switch` y `signin-back`. Desde el 2026-12-04 no hay `refresh`
  (`../docs/CAMBIOS_CLIENTES_WEB_MOVIL.md`). `POST /api/auth/logout` (204, idempotente)
  la cierra.
- **`GET /api/auth/session/active?user=<usuario>&channel=MOBILE`** (`5cec68e8`, 2026-11-16) →
  `{ "active": true|false }`. **Público**: sin token, clave ni captcha. `user` exacto, con su caja.
  Un usuario inexistente también da `false`. Errores: 400 `REQUEST_PARAMETER_MISSING` /
  `REQUEST_PARAMETER_INVALID`, 503 `SESSION_STORE_UNAVAILABLE`. Verificado en dev el 2026-11-16
  (`active: false` y los dos 400, con curl y con `test/live/auth_api_live_test.dart`). Backend pide
  consultarlo antes de `signin` y avisar si continuar cierra la sesión: cómo lo hace la app en
  [auth.md](features/auth.md#aviso-de-sesión-abierta).
- **Públicos:** `/api/captcha/**`, `signin`, `signup`, `session/active`, `/api/user/questions`,
  `/api/user/validate-answers`. Todo lo demás pide `Authorization: Bearer <jwt>`.
- **`/api/types/society` y `/api/types/contribuitor` piden token**, aunque son los catálogos que
  necesita el formulario de registro, que por definición no tiene sesión. La propia documentación lo
  marca como raro. **Esto condiciona la pantalla de signup**: o backend los abre, o hay que
  precargarlos de otra forma.

**Verificado contra dev:** `GET /api/captcha/token` devuelve el UUID en `text/plain`,
`GET /api/captcha` un `image/png` de ~1 KB, `POST /api/captcha` un booleano crudo (`false` con
código incorrecto) y `POST /api/auth/signin` con un captcha sin verificar responde
`400 {"message": "invalid captcha", ...}`.

**Flujo de captcha.** Obligatorio antes de cada `signup`. En `signin`, `password-recovery/identify`,
`onboarding/process` y `process/new-person` es opcional desde el 2026-11-23: ver
[features/risk-based-captcha.md](features/risk-based-captcha.md).

1. `GET /api/captcha/token` → UUID (texto plano, no JSON).
2. `GET /api/captcha?token=<uuid>` → PNG que ve el usuario. **Este paso es el que genera el código**;
   sin él, el paso 3 siempre falla con `captcha invalido`.
3. `POST /api/captcha` con `{ "token": "...", "code": "ABC123" }` → responde `true` / `false`
   **crudo, no un objeto**. El código son 6 caracteres y **distingue mayúsculas** (siempre viene en
   mayúsculas).
4. `POST /api/auth/signin` con `{ "user", "password", "captchaToken" }` → `{ "token": "eyJ..." }`.

**El captcha es de un solo uso y caduca a los 300 s.** `signin` y `signup` lo consumen y lo eliminan,
con éxito o sin él: tras cualquier intento fallido de login hay que **repetir los pasos 1–3** antes
de reintentar. En la UI esto significa refrescar la imagen del captcha en cada error de login, no
solo cuando el usuario lo pide.

`/api/user/questions` + `/api/user/validate-answers` son un flujo de recuperación **aparte**, con su
propio ciclo de captcha completo. No emite JWT: solo resetea el contador de intentos fallidos.

#### Ingreso con biometría (`/api/auth/biometric/*`)

Desde el 2026-11-23 (colección `auth-service/biometria`; rutas en
`api-gateway/contracts/auth-service.yaml`). Detalle y decisiones en
[features/biometric-signin.md](features/biometric-signin.md).

| Método | Ruta | Auth | Respuesta |
|---|---|---|---|
| `POST` | `/api/auth/biometric/credentials` | JWT `MOBILE` propio + `password` | 201 equipo. Un equipo por cuenta: el nuevo revoca el anterior |
| `POST` | `/api/auth/biometric/challenge` | Pública | 200 `{challengeId, nonce, expiresAt}` (60 s, un uso) |
| `POST` | `/api/auth/biometric/signin` | Pública | 200 `{token}`: sesión `MOBILE` nueva |
| `GET` | `/api/auth/biometric/credentials` | JWT propio | 200 lista (0 o 1) |
| `DELETE` | `/api/auth/biometric/credentials/{id}` | JWT propio | 204; 404 si ya no existe |

- La firma es SHA256withECDSA (DER, base64) de `seniat-biometric-v1\n{challengeId}\n{credentialId}\n{nonce}`.
- Todo rechazo de `signin` es el mismo 401 `BIOMETRIC_SIGNIN_DENIED`; cinco firmas malas seguidas
  bloquean el equipo.
- La clave del registro comparte contador con «cambiar clave» (3 fallos por hora).
- Cambiar o recuperar la clave desactiva el equipo.
- Con `signin-switch`, las tres rutas con JWT responden 403 `BIOMETRIC_SWITCHED_SESSION`.

#### Recuperación de datos (`/api/user/recovery/*`) — anónima

Lo usa "Olvidé mi información" ([recovery.md](features/recovery.md), spec
`superpowers/specs/2026-10-22-access-recovery-design.md`). Cinco POST públicos que comparten un
`recoveryToken` de 15 minutos: `identify` (con captcha) → `answers` → `otp` → `otp/validate` →
`credentials`. Desde el 2026-10-24 la app llama a `credentials` en todos los flavors ("Cambiar mi
clave"); el 2026-10-23 respondía en dev (sonda con token inventado en `test/live`).

- **La colección de Vercel está atrasada** (2026-10-22 15:22 GMT). Manda la de `origin/develop`
  (`6e6754f`, 2026-10-23): `credentials` ya no lleva `securityQuestion`/`securityAnswer`, y
  `maskedDestination` (paso 3) y `email` (paso 4) vienen **enteros**. Comprobado en dev el
  2026-10-23.
- **Dos hosts de dev, dos estados.** En `d1swf0axwk3b0j` (el de `config/dev.json`) el envío de
  códigos está encendido. En `d3jucipic6395b` el paso 3 responde 503 "no está disponible".
- **Formato del documento** (sondeo del 2026-10-23 con el documento de prueba de la colección):
  C.I. (`documentType: "1"`) **solo dígitos**, `27079672`; con la letra, `V27079672`, responde
  "No se pudo iniciar…". RIF (`"2"`) con letra y 9 dígitos, `V270796725`.
- **La respuesta de `identify` trae `questionText`** (no `question`, como dice el ejemplo de la doc):
  las 8 preguntas de la personalidad, sin acentos ("Ingrese el ano de inscripcion…").
- **La sesión sobrevivió entre pasos** en el sondeo: `answers` respondió "La respuesta es
  incorrecta." y no "no es válida o ya venció".
- **No hay códigos de error, solo `message`.** La app los reconoce por texto, en minúsculas y sin
  acentos, en `features/recovery/data/recovery_rejections.dart`. Los 503 traen mensaje y significan
  cosas distintas ("no está disponible" corta el flujo; "error entregando" deja pedir otro).

Para el equipo de backend:

1. **El destino del código se revela entero antes de probar posesión** (`6e6754f`). Quien acierte
   las preguntas —datos fiscales que conocen un contador o un familiar— obtiene el correo y el
   celular completos sin recibir el código. Hasta el 2026-10-22 iba enmascarado. ¿Es a propósito?
2. **La sesión vive en memoria** (`InMemoryRecoverySessionStore`). Con más de una instancia de
   `auth-service` sin afinidad, un paso puede caer en otra y responder "no es válida o ya venció".
3. **Las empresas no pueden recuperar.** Solo las personalidades 1, 2 y 4 tienen preguntas
   (`PLAN_RECUPERACION_USUARIO_CLAVE.md` §2.4) y el rechazo es el genérico de "verifique e intente
   nuevamente". La app avisa antes de enviar con un RIF `J`, `G` o `C`.
4. **Respuestas imposibles de acertar:** zona postal o vencimiento del RIF en NULL bloquean para
   siempre; sin declaración de ISLR el paso 2 da 500 y cada reintento gasta un intento. La rama
   `refactor/remove-qustions-from-account-recuperation` (sin mergear) retira dos de esas preguntas.
5. **Rol 6 o 7** en alguna cuenta hace que `otp/validate` responda 403.
6. **Textos de preguntas sin acentos.** La app los corrige solo en pantalla.
7. **`recovery.success` sale sin traducir** del paso 5.
8. **`RECOVERY_OTP_ENABLED` es `false` por defecto**: en un ambiente donde no esté encendido, el
   flujo termina en "canal asistido".
9. **La C.I. va con su letra** (`V26848693`, sin guiones ni puntos) desde `3b56aeca` (2026-10-29),
   en los dos flujos: sin letra responde 400 «La cédula debe comenzar con V o E seguida de hasta 8
   dígitos.». El servidor la busca por el RIF derivado y después por los dígitos.

#### Recuperación de clave (`/api/user/password-recovery/*`) — anónima

Lo usa "Olvidé mi contraseña" ([recovery.md](features/recovery.md), spec
`superpowers/specs/2026-10-23-password-recovery-design.md`). Es otro flujo, no el paso 5 del de datos:
**no tiene preguntas** (la prueba de identidad es el código), el contribuyente tiene un solo usuario y
el último paso pide un permiso propio. Leído en `core-backend` `origin/develop` (`167daf9`,
2026-10-23: `PasswordRecoveryController`, `PasswordRecoveryServiceImpl`,
`PasswordRecoveryOtpServiceImpl`, `PasswordResetServiceImpl`, `StrongPasswordPolicy`; `edf80b6`,
2026-10-28, quitó el paso `answers`) y desplegado en dev (sondas del 2026-10-23 en `test/live`).

| Paso | Body | 200 |
|---|---|---|
| `identify` | `{captchaToken, documentType, documentNumber}` | `{recoveryToken, fullName, maskedEmail, maskedPhone, expiresAt}`; un medio ausente viene `null`. La app no usa `fullName` |
| `otp` | `{recoveryToken, channel}` | `{channel, maskedDestination, expiresAt, attemptsLeft, resendsLeft, resendAvailableAt}` |
| `otp/validate` | `{recoveryToken, channel, code}` | `{passwordResetToken, username, expiresAt}` |
| `password` | `{passwordResetToken, password, passwordConfirmation}` | `{message}`, ya traducido |

- **Topes:** 1 envío + 3 reenvíos por sesión, 60 s entre envíos, 5 por hora; 3 intentos de código
  **por sesión** (reenviar no los repone). Un envío que falla no gasta reenvío.
- **Vigencias:** `recoveryToken` 15 minutos, se cierra al acertar el código;
  `passwordResetToken` 5 minutos, se consume al guardar. Una clave que no cumple no lo gasta.
- **Cada paso exige un estado exacto** (`require(token, paso)`), no "al menos" como en la
  recuperación de datos: con el código validado, reenviar o validar otra vez da "no es válida o ya
  venció".
- **Destinos enmascarados:** correo con 3 caracteres, 8 asteriscos y el dominio; teléfono con
  operadora, 5 asteriscos y 2 dígitos (`0414*****34`).
- **Reglas de la clave** (`PasswordPolicy`, desde `b0b7beae` del 2026-11-19): 8 a 16; letras sin
  acento, dígitos y símbolos ASCII, sin espacios; una mayúscula, un dígito y un especial, que es
  cualquier símbolo ASCII imprimible. Ya no exige minúscula (la app sí, porque el diseño la pide).
  Oracle (`SimplePasswdControl`) todavía rechaza con -12 los especiales que no son `_ * - +` en
  cambio y recuperación. **La app solo acepta `_ * - +`** desde el 2026-12-14, como el portal
  fiscal (QA): ver `StrongPasswordRule`.
- **Sin interruptor** como `RECOVERY_OTP_ENABLED`: el código está siempre permitido. Sin
  `OTP_BRIDGE_SHARED_SECRET`, el paso 2 responde 503 sin gastar el envío.
- **El 500 "No se pudo completar el cambio de contraseña"** significa que el padrón quedó con la clave
  nueva y la base nueva no. La app lo trata como fin "canal asistido".

Para el equipo de backend:

1. **Dos políticas de clave a la vez.** `credentials` (recuperación de datos) acepta 8 a 10
   minúsculas y dígitos; `password-recovery/password`, 8 a 16 con mayúscula y especial. Quien cambia
   la clave por "Olvidé mi información" queda con una más débil que por "Olvidé mi contraseña". La
   propia doc de `credentials` la marca como decisión de negocio pendiente.
2. **El tope de 5 códigos por hora se comparte** con la recuperación de datos, y pedir un código en
   un flujo invalida el vivo del otro en el mismo canal.
3. **¿El gateway deja pasar el cuerpo de los 5xx del servicio?** La app distingue el 500 de bases
   divergidas por su `message`. Si el gateway lo reemplaza por su `problem+json` genérico (§3.3), la
   persona ve un error genérico y, al reintentar, "venció".
4. **El despliegue en apiq y prod no se pudo comprobar** desde fuera de Venezuela. La app los llama
   en todos los flavors: si faltan, la primera llamada recibe el 404 del gateway, sin `message`, y la
   persona ve un error genérico después de gastar el captcha.

Fijate en los nombres de campo, que no son uniformes: `signin` manda `user`, `signup` manda
`username`; `verifica-captcha` manda `token` + `code`, mientras `signin`/`signup` mandan
`captchaToken`.

#### Sesión de inscripción (`/api/onboarding/**`) — anónima

Documentada el 2026-10-16; **todavía en despliegue** al escribir esto (la integración se probó solo
contra el fake). La usa "ya tengo usuario" para los OTP de correo y teléfono.

| Método | Ruta | Cuerpo | 200 |
|---|---|---|---|
| POST | `/api/onboarding/identification` | `{identificationCode: "CI", identificationSerial: "V-17855550"}` (**sin** captcha, ver abajo) | `{registered, verified, taxpayer: {givenName, surname, rif} \| null}` |
| POST | `/api/onboarding/session` | `{identificationCode: "CI", identificationSerial: "V-17855550", captchaToken}` (`captchaToken` opcional, por riesgo, desde el 2026-11-24) | `{sessionToken, expiresAt, email:{confirmed,masked}, phone:{confirmed,masked}, nextStep}`. **La app no lo llama** (se borró del código el 2026-11-26): el token llega del proceso |
| GET | `/api/onboarding/session?sessionToken=` | — (token como query param, **nunca** `Bearer`) | igual, `sessionToken: null` |
| POST | `/api/onboarding/contacts/availability` | `{sessionToken, channel: EMAIL\|SMS, destination}` | `{available, reason}` (200 aunque no sirva) |
| POST | `/api/onboarding/contacts/otp` | igual | `{verificationId, channel, maskedDestination, expiresAt, attemptsLeft: 3}` |
| POST | `/api/onboarding/contacts/otp/validate` | `{sessionToken, verificationId, code}` | `{confirmed, nextStep}` |

- **El serial lleva la letra y el guion** (`V-17855550`); `IdentityDocument` lo arma.
- **`identification` responde los dos criterios por separado** desde `2c1d95e` (backend,
  2026-10-17): `registered` (está en el padrón) y `verified` (pasó por SAIME), siempre con 200.
  `taxpayer` solo viene si se cumplen los dos. Verificado en dev el 2026-10-20: una cédula sin
  verificación facial da `200 {"registered":true,"verified":false,"taxpayer":null}`, **sin**
  captcha y sin 404. **Desde el 2026-11-10 la app lee `registered`** (`IdentityLookup.registered`):
  antes deducía el inscrito del bloque `taxpayer`, y el panel de empresa mostraba «Usuario no
  identificado» a quien está en el padrón sin haberse verificado. Va sin `captchaToken`, para que el captcha de
  la pantalla quede para `session`. Lo usan "soy nuevo" y, desde el 2026-10-20, "ya tengo
  usuario". Desde el 2026-10-21 también el panel de persona jurídica, antes del login de la
  persona (en el camino B, desde el 2026-10-22; antes, antes de su correo). El paso 1 reutiliza esa
  respuesta para no gastar otra consulta del tope por serial.
- **404 en la apertura** = no pasó la verificación facial o no existe (indistinguibles). 429 = tope
  (5 por serial, 30 por IP, por hora). Un 500 no es "no verificado".
- **Tres intentos por código** desde el 2026-11-23 (`OTP_INVALID` con `remainingAttempts`; ver
  [features/contact-otp-attempts.md](features/contact-otp-attempts.md)); pedir otro anula el anterior del mismo canal; 1 por minuto y 5 por
  hora por canal; vive 5 minutos. El SMS exige el correo anotado (400).
- **`confirmed: true` = "se le mandó un código"**, no "está confirmado": la validación no se persiste.
- **Sesión vencida**: 400 «La inscripción no es válida o ya venció…». La app lo marca en
  `fieldErrors['sessionToken']`.
- `verificationId` se trata como texto opaco aunque llegue como número.

#### Onboarding de persona jurídica (`/api/onboarding/legal/**`) — anónimo

Documentado y desplegado en dev el 2026-10-29 (carpeta `auth-service/onboarding/juridica` de la
colección). Lo usan los dos caminos de persona jurídica: ver
[onboarding.md](features/onboarding.md#persona-jurídica).

| Método | Ruta | Cuerpo | Respuesta |
|---|---|---|---|
| POST | `/api/onboarding/legal/identification-company` | `{username, password}` (la cuenta del portal de la empresa) | 200 `{legalSessionToken, expiresAt, rif, razonSocial, personas[]}` |
| POST | `/api/onboarding/legal/unregistered/identification-company` | la empresa entera (ver abajo). **Firma HMAC** | 202 `{legalSessionToken, rif, estado: "EN_PROCESO"}` |
| GET | `/api/onboarding/legal/unregistered/identification-company/{token}` | — | 200 `{legalSessionToken, rif, estado, expiresAt, razonSocial, mensaje}` |
| POST | `/api/onboarding/legal/join-person` | `{legalSessionToken, identificationCode: "CI", identificationSerial: "V-17855550"}` | 200 `{session: <la de /api/onboarding/session>, companyRif, relationType}` |
| POST | `/api/onboarding/legal/activate-company` | `{legalSessionToken}` | 200 `{companyRif, companyActivated: true, linkedPersons}` |

Verificado el 2026-10-29: `identification-company` con `exicol` → 200, `rif: "J313371661"`,
`personas: []`, sin captcha y sin firma. La inscripción con el cuerpo vacío y la firma de la app
(`saime-integration`) → 400 de validación (el gateway la acepta); sin firma → 401. El estado con un
token inventado → 404 «La identificación de la empresa no es válida o ya venció…».
`join-person` y `activate-company` **no se probaron contra dev**: escriben vínculos irreversibles.

- **`legalSessionToken` vale 30 minutos** y sirve para vincular y activar; activar solo ve a las
  personas vinculadas con ese token. Vencido: 400 (404 en el estado) con el texto «…no es válida o
  ya venció…»; la app lo reconoce con `isExpiredLegalSession`.
- **`personas`** es lo que SAREN tiene, tal cual: cualquier campo puede venir en `null`
  (`documento` incluido). No decide quién puede activar.
- **El cuerpo de la inscripción**: `rif`, `razonSocial`, `nombreComercial` (opcional), `correo` (de
  la empresa; no puede ser de otro contribuyente), `tipoSociedad` (`tipos-sociedad?personalidad=3`),
  `claseEmpresa` (`clases-empresa`), `registroMercantil {oficinaRegistro (catálogo del padrón, no el
  id de SAREN), numero, tomo, folio, protocolo, fechaConstitucion}`, `direccionFiscal` (la del canal
  asistido sin `fiscal`) y `actividadEconomica {ciiu, identificacion, actividadPrincipal, sector}`.
  `obligaciones` es opcional y la app no la manda.
- **Errores de la inscripción**: 400 «La empresa existe, para vincular personas diríjase…» (ir al
  camino A); 409 «La empresa ya tiene una identificación en curso…», que `mapDioException` deja como
  `UnknownFailure` con ese texto; `RECHAZADA` trae el motivo en `mensaje`.
- **`join-person` escribe el vínculo persona → empresa solo en la base nueva**, y el `onboarding` de
  `/me` de una empresa es siempre `false` (es "la cédula pasó SAIME"). Ver las dependencias abajo.

**Dependencias pendientes de backend** (código de `origin/develop`, 2026-10-29):

- `signin-switch` (`SessionServiceImpl` → `EmpresaDirectory`) busca la asociación con el
  `EmpresaRepository` `@Primary`, que es el del **padrón**: quien quedó vinculado solo por
  `join-person` recibe 403 «empresa no asociada».
- `signin-switch` exige que la empresa tenga usuario (`EMPRESA_SIN_USUARIO`); una empresa recién
  inscrita no lo tiene.
- Una cuenta personal todavía no migrada lee sus `empresas` del padrón en su primer login.

#### Autoservicio de persona natural (`tax-payer`) — anónimo

Documentado el 2026-10-16 (`tax-payer/autoservicio-natural` + secciones de `canal-asistido`).

| Método | Ruta | Cuerpo | Respuesta |
|---|---|---|---|
| POST | `/api/v1/inscripciones` | el del canal asistido + `sessionToken`, **sin** `correo` | 201 `{id, ruta}` |
| POST | `/api/v1/inscripciones/{id}/direcciones` | `fiscal: true`, `tipoDireccion: "00"`, códigos de catálogo (estado/municipio/parroquia CHAR(2), ciudad CHAR(3), zona CHAR(5)) | 201 |
| POST | `/api/v1/inscripciones/{id}/obligaciones` | `{impuesto: "25", fechaInicio: null}` — `25` = ISLR personas naturales en `catalogos/impuestos` | 201 |
| GET | `/api/v1/inscripciones/{id}/completitud` | — | lista `{codigo, mensaje}`; vacía = cerraría |
| POST | `/api/v1/inscripciones/{id}/cierre-natural` | `{sessionToken}` | 200 con el proceso y el `rif`. Síncrono, 30 s en el borde (la app espera 35 s) |

Cierre: 403 para personalidades con correlativo (`3`, `4`, `5`); 400 sin correo o celular anotados,
expediente incompleto o ya cerrado. **Escribe en el padrón definitivo: solo en dev.**

### `external-bridge-service` (`ve.gov.seniat.externalbridge`) — **firmado con HMAC**

⚠️ **La prosa de la colección todavía dice "ninguno de los endpoints requiere autenticación". Ya no
es cierto.** El HMAC solo aparece en el script `before-request` de la carpeta en Bruno; quien lea la
documentación y no el script se choca con un 401 sin pista. Vale pedirles que lo actualicen.

Cada petición lleva cuatro cabeceras:

```
X-Hmac-Client-Id    saime-integration
X-Hmac-Timestamp    segundos desde epoch
X-Hmac-Nonce        <instante en base36>-<aleatorio>
X-Hmac-Signature    base64(HmacSHA256(canonical, secret))
```

La cadena canónica son **siete líneas unidas por `\n`**, sin salto final:

```
MÉTODO EN MAYÚSCULAS
/ruta/sin/host/ni/query
query cruda, o cadena vacía
clientId
timestamp
nonce
sha256hex(cuerpo, o cadena vacía)
```

Lo implementa `HmacSigner`, con tests que fijan el algoritmo contra vectores sacados de ejecutar el
script de referencia. **Firmar exactamente lo que se envía no es un detalle**: `HmacInterceptor`
serializa el cuerpo una vez y reemplaza `options.data` por esa misma cadena, porque una diferencia
de espaciado o de orden de claves entre lo firmado y lo enviado da un 401 que no explica nada.

**Deuda de seguridad, anotada a propósito:** el secreto vive dentro de la app. Un APK o un IPA se
distribuyen a los dispositivos y extraer una constante de ahí es cuestión de minutos; la ofuscación
lo demora, no lo impide. Quien lo saque puede firmar peticiones válidas y llamar al endpoint de
verificación facial desde fuera de la app. El HMAC de cliente está pensado para servidor a servidor.
La forma que sí cierra es que la app se autentique con su JWT y **el backend** firme hacia
`external-bridge-service`; eso requiere que el gateway acepte al usuario anónimo durante la
activación, o que emita un token corto para ese trámite. Se siguió con el HMAC en el cliente por
decisión explícita.

Verificado contra dev el 2026-09-23: sin firma, 401; firmada, la petición llega hasta la validación
del cuerpo. Lo cubre `test/live/saime_hmac_live_test.dart` (`make test-live`), que lo comprueba
mandando un cuerpo inválido a propósito — así no crea ninguna verificación facial.

Puente hacia terceros. El servicio se autentica solo contra cada proveedor (OAuth2 client
credentials con Saime, usuario/password con Saren) y cachea los tokens en Redis: **la app nunca ve
credenciales de terceros**.

- **saime** — verificación facial. `POST /api/saime/verifications` devuelve un `code`;
  `GET /api/saime/verifications/{code}` se consulta en *polling*. Es asíncrono: la UI necesita
  estado de espera.
  Los estados de la transacción son `Created`, `InProgress` y `Closed`, y los resultados
  `Verified`, `NotVerified`, `PersonNotFound`, `PoorQuality` y `NotVerifiable`. **La decisión va en
  el resultado, no en el estado**, y `PoorQuality` / `NotVerifiable` dejan la transacción abierta
  para repetir la captura con el mismo `code`. El detalle de cómo lo consume la app está en
  [docs/features/onboarding.md](features/onboarding.md).
- **`biographicData` llega solo en el `GET`** desde `49d86bf` (2026-10-15): el `POST` sigue
  devolviendo `SaimeTransaction`, sin el bloque, y el `GET` devuelve `SaimeTransactionDetail`, con
  él. Verificado contra dev el 2026-10-21: llega **aunque la transacción siga en `Created`**, sin
  haber pasado por la cámara. En dev (staging de SAIME, nivel `Basic`) SAIME no lo manda y el puente
  rellena **siempre el mismo ejemplo**, sea cual sea la cédula: Pedro José Castillo Rojas,
  `Married`, `1980-02-30` (fecha imposible, la app la descarta). En producción pide `Details`. **Sin
  confirmar:** si con `Details` SAIME lo manda en una transacción que no pasó por la cámara. La app
  depende de eso para quien ya se había verificado antes (ver
  [docs/features/onboarding.md](features/onboarding.md)).
- **saren** — `GET /api/saren/companies?rif=&letter=` (JSON) y
  `GET /api/saren/companies/record?rif=&letter=` (**binario**, no JSON). `rif` va en nueve dígitos
  sin letra ni guiones y `letter` es obligatoria: sin ella SAREN responde 400. Verificado contra dev
  el 2026-10-27: la respuesta trae `data.personas[]` (`tipoDocumento`, `documento` `V-15062033`,
  `nombre`, `apellido`, `tipoRelacion`), que la colección todavía no muestra, y puede venir vacía.
  Desde ese cambio los errores de Saren ya no salen siempre 502: **400** criterios inválidos,
  **404** la empresa no existe, **502** Saren caído o sin credenciales. Lo cubre
  `test/live/saren_live_test.dart`.

Errores de este servicio, tal como los documenta el backend: los de **Saren** salen siempre **502**
sin importar el status real del proveedor; los de **Saime** salen como **500 genérico de Spring**
(su excepción no está capturada por el handler). En ninguno de los dos casos el status HTTP dice algo
útil sobre la causa — no construir lógica de UI sobre él.

**Lo desplegado no coincide con eso para Saime.** Verificado contra dev el 2026-09-24, con un
`POST /api/saime/verifications` firmado:

| Cuerpo | Respuesta |
|---|---|
| serial válido (`V-00000001`) | **400** · `Unable to connect to the Saime service.` |
| serial fuera de patrón | **400** · `debe coincidir con "^[A-Z]-\d+$"` |

Es decir: **el mismo 400 sirve para "tu documento está mal" y para "no pude hablar con Saime"**. La
app los distingue por el texto —solo el de validación cita el patrón del serial— y cualquier otro
400 lo trata como servicio no disponible. Lo hace `IdentityVerificationRepositoryImpl._failureFor`.
Si el backend cambia el texto de la validación, lo peor que pasa es que un serial mal formado se
anuncie como falla del servicio; y eso no ocurre en la práctica, porque la app valida el patrón
antes de enviar.

### `tax-payer` (`ve.gov.seniat.taxpayer`)

Perfil del padrón. Detrás del gateway, bearer, scope `taxpayer:read`, caché `NO_STORE` en el borde.

| Método | Ruta | Quién | Uso en la app |
|---|---|---|---|
| GET | `/api/taxpayers/profile/me` | cualquier rol de contribuyente; 403 a funcionarios | Perfil, RIF e Inicio, vía `core/taxpayer/` con caché de sesión |
| GET | `/api/taxpayers/profile?identifier=` | **solo `FUNCIONARIO`**; 403 al resto | no se usa |

Errores en `ErrorResponse` (`message`, `status`, `error`, `timestamp`) con mensajes en español por
`Accept-Language: es`: 403 funcionario, 404 "El contribuyente solicitado no existe en nuestra Base de
Datos." (hay cuentas así en producción), 500 si el padrón no contesta. El 401 sale del gateway en
`problem+json`.

`/me` toma el contribuyente del token e **ignora** un `?identifier=` agregado (verificado).

**El Inicio lee `certificateExpiry`** (desde el 2026-10-24) para la línea del comprobante RIF y el
"Vigente"/"Vencido" del encabezado, en los dos perfiles: con el token de una empresa, `/me` es el
perfil de la empresa. Vence **al día siguiente** de la fecha, que es la regla del backend
(`CertificateRenewal.isExpired`, `origin/develop` del 2026-10-24, transcrita del legado): el propio
día todavía es vigente. El backend no tiene un umbral de "vence pronto". Y `PUT addresses/me`
**renueva el comprobante**: en cada edición del domicilio reescribe el vencimiento a partir de ese
día, y si estaba vencido lo reemite (`UpdateTaxpayerAddressServiceImpl.renewCertificate`). La
edición del domicilio que hace la app desde Perfil y el onboarding pasa por ahí.

La app también lee `fiscalYearEnd` (cierre fiscal, del que solo importan día y mes),
`commercialRegistry.economicActivityCode/Description/registrationDate` y el **primer** elemento de
`personalSignatures` (la actividad económica de una persona natural). El comprobante de RIF no tiene
fuente para el estado civil, la fecha de nacimiento, la nacionalidad y el tipo de sociedad: se
muestran como "No disponible" fuera de `dev`. Desde 2026-11-11 `profile/me` trae `birthDate`
(`LocalDate`, `1980-07-04`) y `nationality`, `maritalStatus` y `companyType`
(`{code, description}`), y el comprobante los lee. `sex`, `profession` y `activityType` también
llegan y la app no los usa. Desde tax-payer del 2026-11-30 trae `situation` (`{code, description}`,
puede ser `null`) y `rifActive`; la app usa `rifActive: false` para el aviso de RIF no activo del
Inicio y trata su ausencia como «no se sabe» (ver `features/home.md`).

**Eso quedó viejo en parte.** La colección del 2026-10-24 documenta en `profile/me`
`certificateNumber`, `authorizedSignature`, `vatClass` (`{id, description}`, la condición IVA que
imprime el comprobante), `vatWithholdingAgent`, `adscriptionOffice`, `taxObligations` (obligaciones
vigentes: `code`, `description`, `startDate`), `taxpayerType`, `registrationDate`, `lastUpdatedOn`,
`economicActivity` y `economicSector`.

**Verificado contra dev el 2026-10-25** con una persona natural recién inscrita: llegan
`certificateNumber` (`202602Z0000067654536`), `authorizedSignature` (`1268486930-NVF`),
`registrationDate`, `lastUpdatedOn` y `adscriptionOffice`; `vatClass` llega como
`{"id": "00", "description": null}` (sin obligaciones de IVA no hay condición). La app los lee para
el comprobante de RIF y su PDF. El número y la firma arman el QR de verificación,
`https://dgpatrimonios.seniat.gob.ve/comprobanterif?certRif=<número>&firma=<firma>`, el mismo del
comprobante de la web. El resto (`vatWithholdingAgent`, `taxObligations`, `taxpayerType`,
`economicActivity`, `economicSector`) todavía no se lee.

**Escrituras del expediente propio** (verificado contra dev el 2026-10-01 con una cuenta de
contribuyente, reenviando los mismos valores que ya tenía para no cambiar nada). Bearer, scope
`taxpayer:write`. La app las usa en el onboarding "Ya tengo usuario SENIAT", en la edición del
domicilio desde Perfil y en el asistente "Actualizar RIF"
(`core/taxpayer/taxpayer_update_api.dart`). Perfil también lee `GET addresses/me` para mostrar el
domicilio completo y precargar el formulario: `profile/me` no trae la referencia ni los `typeCode`
de vía, edificación, local y sector.

| Método | Ruta | Cuerpo | Respuesta 200 |
|---|---|---|---|
| GET | `/api/taxpayers/addresses/me` | — | lista de direcciones; la del domicilio fiscal trae `"fiscal": true` |
| GET | `/api/taxpayers/phones/me` | — | **Retirada el 2026-11-11.** Era una fila por dirección, con `addressId`, `fiscal` y los tres números |
| PUT | `/api/taxpayers/addresses/me` | la ubicación: códigos de catálogo + nombres, referencia, código postal, `webPage` | la dirección entera, como en la lectura |
| POST | `/api/taxpayers/addresses/me/others` | la misma ubicación + `addressTypeCode` (`01`–`05`, `91`) | **201** con la dirección creada (B-30, 2026-11-30) |
| PUT | `/api/taxpayers/addresses/me/others/{id}` | ídem; es un reemplazo | la dirección guardada (B-30) |
| DELETE | `/api/taxpayers/addresses/me/others/{id}` | — | **204**; borra la fila y no se deshace (B-30) |
| PATCH | `/api/taxpayers/phones/me` | `primaryPhone`, `secondaryPhone`, `fax` | **Retirada el 2026-11-11.** Era la dirección entera |
| PUT | `/api/taxpayers/email/me` | `email` | **Retirada el 2026-11-11.** Era `{"email": …, "target": "internet_account"}` |

- **Desde el 2026-11-11 el correo y el teléfono se cambian en auth-service**, con un código al
  dato nuevo: `POST /api/user/contact-change/otp` y
  `PUT /api/user/contact-change/{email|primary-phone|secondary-phone}` (el `mobile` y el `phone`
  del primer día se renombraron esa misma tarde); se leen con `GET /api/user/contact/me`. Colección
  Bruno en `docs/api-docs/auth-service/cambio-de-contacto/` de core-backend. La app lo usa desde el
  2026-11-11 en Editar perfil, solo con el principal: ver `docs/features/profile.md`.
- **Sondear rutas sin token (pasarela `api-gateway`).** Responde 401 a una ruta publicada y 404 a
  una que no existe, a propósito, en el método exacto (`POST` a una ruta `PUT` es 404). Un `GET`
  con el `User-Agent` de curl lo corta CloudFront con un 403 en HTML; con el de Dart pasa. El
  2026-11-11 dev alternó 401 y 404 en una misma ruta publicada durante unos minutos: repetir antes
  de concluir.
- **Ventana de 48 horas (tax-payer desde 2026-11-06, auth-service desde 2026-11-10).** Una
  actualización de domicilio, correo o móvil bloquea las demás por 48 h: 409 con `retryAvailableAt`
  (ISO 8601 con `-04:00`) y un `message` que ya trae la fecha.

- **La escritura del domicilio no pide un código.** Basta el JWT con `taxpayer:write` (revisado en
  `origin/develop` el 2026-11-04).
- **La escritura de la fila es un reemplazo.** Lo que no viaja se guarda vacío: un PUT sin
  `webPage` la borra. La app lee la fila fiscal
  antes y reenvía lo que no edita. Ninguna lleva identificador: se escribe el domicilio fiscal del
  token.
- **Cada escritura audita, y la de la fila renueva el certificado electrónico** (+3 años). Por eso
  van con `RetryInterceptor.noRetryFlag`: que sean `PUT` no las hace inocuas de repetir ante un
  timeout.
- **Los códigos de tipo son los numéricos del catálogo** (`02` = avenida), no siglas, y la lectura
  los devuelve igual (`"road": {"typeCode": "02", "name": "LIBERTADOR"}`).
- **El teléfono es texto libre en el padrón**: el secundario de la cuenta de prueba es
  `0416-5371047`. La app manda el principal solo con dígitos y reenvía el resto tal como llegó.
- **`version` no está desplegado.** La colección describe un `version` en la lectura que, devuelto
  en la escritura, provoca **409** si otro canal tocó la fila; la misma colección dice en otra parte
  que "no hay control de concurrencia". **Dev no devuelve `version`**: la última escritura gana. La
  app reenvía `version` si algún día llega y traduce el 409.
- **Los mensajes de error vienen sin acentos y repetidos**, así que la app muestra los suyos:

  ```json
  {"message":"El correo electronico suministrado no tiene un formato valido.","status":400,…}
  {"message":"Faltan datos obligatorios de la direccion: el estado, el municipio, la parroquia y la ciudad., Faltan datos obligatorios de la direccion: …","status":400,…}
  ```

- **El 403 tiene un caso de negocio**: el autorizado por internet (rol 2) puede leer y no escribir;
  el representante legal (rol 5) sí escribe.
- **Tras cambiar el correo, el JWT sigue trayendo el anterior** (`emailUsuario`) hasta el próximo
  login; `profile/me` sí muestra el nuevo. La app descarta su caché del perfil tras cada escritura.

**Inscripción y catálogos** (verificado contra dev el 2026-09-30). Anónimas en el borde; la app las
usa en el onboarding "Ya tengo usuario SENIAT" (`features/onboarding/data/inscription_api.dart`).

| Método | Ruta | Uso en la app |
|---|---|---|
| GET | `/api/v1/catalogos/{tipo}` | Selectores del domicilio fiscal |
| GET | `/api/v1/inscripciones/busqueda?rifPrevio=` | Dónde está el contribuyente de la sesión |

- Un usuario con cuenta SENIAT da `{"puedeInscribir":false,"yaInscrito":true,"contribuyenteId":…,
  "yaPreinscrito":false}`: **inscrito y sin expediente**. Las rutas de dirección de inscripción
  cuelgan del expediente temporal (`/api/v1/inscripciones/{id}/…`); el domicilio de un inscrito se
  escribe con `PUT /api/taxpayers/addresses/me` (arriba).
- `zonas-postales` exige `estado` e **ignora** `municipio` y `parroquia`: mismas 25 zonas para todo
  Distrito Capital.
- `tipos-local` no publica `00` ("No aplica"), aunque el padrón lo usa; la app lo agrega.
- Los catálogos geográficos usan códigos relativos al padre: municipio y parroquia de 2
  caracteres, ciudad de 3 (`001` = Caracas).

**Canal asistido: abrir el expediente de "Soy nuevo"** (revisado contra `origin/develop` y dev el
2026-10-15). Anónimo en el borde. La app usa `POST /api/v1/inscripciones/busqueda` y
`POST /api/v1/inscripciones`. Lo que encontramos, **para el equipo de backend** (la app no lo
corrige en el servidor; lo rodea):

1. **La apertura no detecta duplicados.** La colección ("04 abrir expediente (natural)") promete
   un 409 con el id del expediente existente, pero `PreregistrationOpener` no lo comprueba: abrir
   dos veces crea dos expedientes temporales. La app consulta antes la búsqueda.
2. **La búsqueda sin `email` responde 400 "El correo electronico ya esta asociado a otro
   contribuyente."**, aunque no se mandó correo (`isEmailAvailable(null)`). La app siempre manda
   correo.
3. **`clasificacion` se lee sin chequear `null`** en `TemporaryTaxpayerBinding`: la app la manda
   siempre, con los valores del ejemplo (`VE`, `00`, `00`, `01`, `N`, `N`, `12`, `0001`). **A
   confirmar**: `informationOrigin` podría distinguir el canal, y `registryOfficeCode: "0001"` **no
   existe** en `GET /api/v1/catalogos/oficinas-registro`, cuyos códigos tienen de 1 a 3 dígitos.
4. **Fechas de nacimiento anteriores al 01/01/1980 se rechazan** por un `CHECK` de
   `APPSTEMP.T_CONTRIBUYENTE`, y el rechazo llega como id de `LOG_ERROR`, no como mensaje. La app
   lo valida antes de enviar y explica que hay que ir a una oficina.
5. **El 400 del correo ocupado no tiene código**, solo texto sin acentos. La app lo reconoce por
   la palabra "correo".

**Canal asistido: abrir el expediente de una empresa (camino B)** (2026-10-16). La app usaba
`GET /busqueda?rifPrevio=` y `POST /api/v1/inscripciones` con `tipo: LEGAL_ENTITY` y `rifPrevio`.
**Dejó de usar ese `POST` el 2026-10-22**: el camino B ahora termina con la persona en su sesión
personal, sin inscribir la empresa, hasta que se defina cómo se inscribe (ver
[onboarding.md](features/onboarding.md#camino-b-igual-que-el-a-sin-empresa-a-la-que-cambiarse)). Lo
que sigue queda como referencia para esa inscripción. Para el equipo de backend:

1. **El `idoficina` de SAREN no es el código de `oficinas-registro`.** En el catálogo del padrón
   `314` es un registro inmobiliario de Táchira; en el ejemplo de SAREN `314` es la oficina de una
   empresa mercantil. Hace falta una tabla de equivalencias antes de integrar SAREN real.
2. **`tipoSociedad` `01` y `claseEmpresa` `1` van por defecto**, porque SAREN no los informa de
   forma explícita. A confirmar.
3. Con `rifPrevio` el backend valida el dígito verificador: `J000000022` responde `400 "El dígito
   verificador del RIF no es correcto."` (verificado en dev).

#### Relaciones (`tax-payer`)

Cliente: `lib/core/relationships/` (`RelationshipsApi`, `ApiRelationshipsSource`). Todos con JWT, scope
`taxpayer:read` (GET) o `taxpayer:write` (POST), paginados (`page` desde 0, `size` 1 a 100, respuesta
`{content, page, size, totalElements, totalPages}`); `roles` devuelve un arreglo plano. Los `POST` van
con `noRetryFlag`.

| Método | Ruta | Token | Uso en la app |
|---|---|---|---|
| GET | `/api/taxpayers/relationships/roles?purpose=` | cualquiera | Sin `purpose`, cargos 01 a 09 `{code, description}`. Con `REQUEST` (solo el 06) o `INVITE` (02 a 09), además `default` y `summary` (T1 MR 2, `3a58a78c`) |
| GET | `/api/taxpayers/relationships/me` | persona | Sus relaciones vigentes |
| POST | `/api/taxpayers/relationships/me/companies/{rif}/leave` | persona | «Salir de esta empresa» (B-06, `e1a2d2409`, 2026-12-07). `{reason?}` hasta 250; la app no lo manda. Termina todas sus relaciones con la empresa; 404 `RELATIONSHIP_LEAVE_NOT_FOUND`, 409 `RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE`, 403 dentro de una empresa |
| GET | `/api/taxpayers/relationship-requests/me?status=` | persona | Sus solicitudes |
| POST | `/api/taxpayers/relationship-requests/me` | persona | `{companyRif, relationCode}` → 201 `PENDING` |
| GET | `/api/taxpayers/companies/me/relationships` | empresa | Quiénes tienen cargo en la empresa; cada relación trae `accessAdmin` desde el MR 2 |
| PATCH | `/api/taxpayers/companies/me/relationships/{personRif}` | empresa (`REVOKE_USERS`) | `{relationCode?, accessAdmin?}` → 200 con las relaciones de la persona. Cargo 02 a 09 solo en una relación creada en la app; 409 `CHANGE_OWN`, `ROLE_NOT_CHANGEABLE`, `ALREADY_AUTHORIZED`, `LAST_LEGAL_REPRESENTATIVE` (T1 MR 2) |
| GET | `/api/taxpayers/companies/me/relationship-requests?status=` | empresa | Bandeja |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/approve` | empresa | Sin cuerpo |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/reject` | empresa | `{reason}` 1 a 250 |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/revoke` | empresa | `{reason}` 1 a 250; solo desde `APPROVED` |
| GET | `/api/taxpayers/companies/me/activity?size=&cursor=` | empresa | «Actividad y auditoría» (2026-11-15; cliente en `features/company/data/company_activity_api.dart`). `{items[], nextCursor?}`: `occurredAt` (Caracas, sin zona), `action {code, label}`, `actor {kind, displayName}`, `target?` (con `relation` y `personName` en solicitudes); desde T4 (2026-12-07), `module? {code, label}` y `outcome {code, label}` (siempre `SUCCESS`, «Completada»). `size` 1 a 100 (20). Lo leen la cuenta de la empresa, el representante legal y quien entró con `signin-switch`; 403 al resto. Nota en `docs/actividad-empresa-mobile.md` |
| GET | `/api/taxpayers/companies/me/shareholders` | empresa | Pestaña Accionistas (T4, B-12, 2026-12-07; cliente en `features/company/data/company_shareholders_api.dart`). `{personas[]}` del SAREN: `tipoDocumento`, `documento`, `nombre`, `apellido`, `tipoRelacion`, `porcentajeAccionario` (siempre `null` por ahora). 404 `COMPANY_SHAREHOLDERS_NOT_FOUND` si el SAREN no tiene la empresa; 503 `COMPANY_SHAREHOLDERS_UNAVAILABLE`; 403 `COMPANY_RECORD_FORBIDDEN` |
| GET | `/api/taxpayers/companies/me/tasks` | empresa | Arriba de «Mis tareas» (2026-11-15, **404 en dev ese día**; cliente propio en `features/company/data/company_tasks_api.dart`). Siempre `ADD_RELATED_PERSONS` (`PENDING` con 0 o 1 persona, `DONE` con 2+, con `relatedPersons` y `pendingRequests`) y `ADD_BRANCHES` (siempre `AVAILABLE`). Los campos que no aplican no vienen. Solo la cuenta de la empresa o su representante legal; 403 al resto, 404 si la empresa no está en la base nueva. Gateway 5 s, `no-store`. Hay que volver a pedirla tras aprobar. Guía en `../docs/tareas-de-empresa.md` |
| POST | `/api/taxpayers/companies/me/branches` | empresa | Alta de sucursal (2026-11-15). Ver `docs/features/company.md` |

Estados: `PENDING`, `APPROVED`, `REJECTED`, `CANCELLED`, `REVOKED`; `status` acepta varios separados por
coma. Errores: 400 (validación), 403 (cuenta de otro tipo), 404, 409. Al crear, el 409 se distingue por
el texto («Ya tiene una solicitud pendiente…» / «Ya tiene ese cargo autorizado…») en
`RelationshipErrors`.

### `tax-account-service` (`ve.gov.seniat.taxaccount`)

La cuenta tributaria: compromisos de pago y estado de cuenta, migrados de dos módulos legados de OAS.
Bearer; scope `compromisos:read` (estado de cuenta incluido) y `catalog:read`, que en `RoleCatalog`
tienen **todos** los roles. Todo el cálculo vive en stored procedures de Oracle; el servicio
orquesta y pagina **en memoria** (el SP trae la lista entera en cada request).

| Método | Ruta | Uso en la app |
|---|---|---|
| GET | `/api/compromisos` | Ya no se usa desde el 2026-11-15: la **Cartelera** lee `/api/obligaciones/cartelera`. La fuente sigue en `core/tax_account/` con sus reglas en `payment_commitment_rules.dart` |
| GET | `/api/obligaciones/cartelera` | **Cartelera** (desde el 2026-11-15, **404 en dev ese día**), vía `core/tax_account/`. Scope `compromisos:read`, timeout del gateway 15 s, `no-store`. Sin parámetros: el contribuyente es el `sub` del token (titular o delegado). `{rif, cubiertoHasta, porPagar[], pagadas[]}`, las listas siempre presentes y con hasta 10 ya ordenadas. **`porPagar` son obligaciones sin pagar** (se llamó `declaradas` hasta `22f506cc`; la app lee las dos): `PROXIMA` en 30 días con `prioridad`, `VENCIDA` en los últimos 30 sin ella, con `montoEstimado` solo si ya se declaró. `pagadas`: `PAGO` con monto, `DECLARACION` sin monto ni porción; un `PAGO` oculta la `DECLARACION` del mismo impuesto y período. Cada fila trae un `id` opaco (`OBLIGACION-…`, `PAGO-…`, `DECLARACION-…`; el de una pagada cambia con un pago más nuevo) que ningún endpoint recibe todavía. Errores con `code` (`BOARD_NOT_AUTHORIZED`, `TAXPAYER_NOT_IN_REGISTRY`, `BOARD_REGISTRY_INCOMPLETE` con `faltantes`, `DATABASE_ERROR`, `INTERNAL_ERROR`); los 401 y 403 de seguridad son `problem+json` sin `code`. La app muestra el `message` tal cual (`billboard_mapper.dart`). Guías en `../docs/cartelera-del-contribuyente.md` y `cartelera-mobile.md` |
| GET | `/api/obligaciones/calendario` | **Calendario** (desde el 2026-11-06), vía `core/tax_account/`. El contribuyente es el `sub` del token (titular o delegado). Lo que vence hasta dentro de 12 meses, con `pagado`, `vencida`, `prioridad` y `montoEstimado` (este solo en los impuestos 28, 29 y 30). Desde el 2026-11-25 acepta `desde` (`yyyy-MM-dd`, de hoy a 24 meses atrás) para incluir lo pasado de IVA e ISLR; la app pide desde el día 1 del mes de hace 12 meses. 400 `CALENDAR_FROM_IN_FUTURE`, `CALENDAR_FROM_OUT_OF_RANGE` o `REQUEST_PARAMETER_INVALID` con un `desde` inválido, 403 funcionario, 404 fuera del padrón, 422 padrón incompleto con los datos que faltan. Guía en `../docs/2026-11-25-carrusel-y-calendario.md`; las reglas de lectura están en `obligation_calendar_rules.dart` |
| GET | `/api/estado-cuenta/transacciones` | **Mis Pagos**: solo los débitos conciliados (`codSituacion 20`) con monto; una declaración en cero o un crédito no son pagos. **"Mis declaraciones"** (la sección del Inicio y la lista de `/declaraciones`): las filas de declaración (`codTipoDocumento 00`) agrupadas por documento, con las reglas de `tax_declaration_rules.dart` |
| GET | `/api/estado-cuenta/no-conciliados` | **Mis Pagos**: todas, marcadas "Por conciliar" |
| GET | `/api/compromisos/identificador`, `/situacion` | no se usan: el backend ya aplica la corrección `00`→`20` en transacciones |
| GET | `/api/catalogos/impuestos` | no se usa: la app agrupa por código con una tabla propia (`TaxGroup`) armada con este catálogo |
| GET | `/api/catalogos/bancos-recaudadores` | no se usa |
| GET | `/api/estado-cuenta/expediente` | no se usa (expediente aduanero) |

**Siempre sin identificador.** El contribuyente sale del token: `userId` es el `idContribuyente`
(compromisos, transacciones) y `userRif` el RIF (no conciliados, expediente). Mandar otro responde
**403** salvo a `FUNCIONARIO` con misma dependencia y contribuyente especial. Y ojo:
**`/api/compromisos` y `/transacciones` no tienen parámetro `rif`**: uno agregado se ignora en
silencio y devuelve los datos de quien inició sesión. Una empresa que inicia sesión puede consultar
su propia cuenta; una empresa vinculada seleccionada desde una sesión personal no (ver § 5).

Contrato que la app asume, del código de `origin/develop`:

- **Página** `{contenido, pagina, tamano, totalItems, totalPaginas}`; `size` por defecto 20, máximo
  200. La app pide de a 200 y recorre las páginas (tope 50).
- **`origen`** de compromisos: `PENDIENTES` (default, deuda viva) o `PERIODO` (exige fechas). La app
  usa el default.
- **Fechas** en ISO `yyyy-MM-dd`. `fechaDesde`/`fechaHasta` son **obligatorias** en el estado de
  cuenta: faltar es 400 (`El parametro 'fechaDesde' es requerido.`).
- **Montos** `BigDecimal` en bolívares vigentes, como número JSON. No hay campo de moneda.
- **Transacciones**: el backend ya corrige `00`→`20` contra el compromiso y **descarta las notas de
  crédito** (`NC`).
- **Una transacción es un movimiento, no una declaración** (respuesta real de dev, 2026-10-24).
  Cada declaración trae una fila por concepto, con su monto, su `naturaleza` (`DB`/`CR`) y su
  situación: el IVA 07/2026 llegó como "Total A Pagar Iva" en 0 "Conciliado" + "Excedente De
  Credito" en 43,84 "Pendiente Conciliacion". Un crédito "Pendiente Conciliacion" **no** es un pago
  pendiente, y un crédito llega con cualquier signo (+43,84 y −5920 en la misma consulta).
- **El rango no filtra por período.** Del 2025-10-24 al 2026-10-24 llegaron declaraciones de 2022
  y 2023. Filtra por otra fecha del documento, probablemente la de presentación; el procedimiento
  (`PKG_ESTADO_CUENTA.P_TRANSACCION_PERIODO_BSF`) está en Oracle y no se pudo leer.
- **No conciliados**: el período ya viene reparado a `MM/YYYY`.
- **Una lista vacía es 200 con página vacía**, no 404. El 404 queda para `identificador`,
  `situacion` y un expediente sin movimientos.
- **Errores**: `ErrorResponse` como `auth-service` y `tax-payer`, con mensajes en español por
  `Accept-Language: es`. El 401/403 del filtro de seguridad sale en `problem+json`.

### `tax-declarations-service`

Documentado y desplegado en dev desde octubre (colección del 2026-10-24). **La app todavía no lo
usa.** Tres carpetas con la declaración completa —períodos, iniciar, casillas, validar, registrar,
sustitutivas, historial, compromisos y planilla— más catálogos sueltos:

| Carpeta | Prefijo | Lo que podría servirle al Inicio |
|---|---|---|
| `islr-natural` | `/api/islr/natural/declarations`, `/estimated-declarations` | `history?fiscalYear=&form=` (declaraciones del ejercicio con `situacion`; **descartado** para "Mis declaraciones": solo ISLR, un ejercicio por llamada y la situación en código, mientras el estado de cuenta trae todas), `fiscal-periods` (ejercicios declarables, **sin fecha límite**) y `estimated-declarations/eligibility` |
| `islr-juridica` | `/api/islr/juridica/declarations`, `/estimated-declarations` | Lo mismo para personas jurídicas |
| `iva` | `/api/iva/declarations` | `selection-context` (años declarables y el borrador en proceso) y `taxpayer-profile` (`especial`, `formal`, dependencia) |
| (raíz) | `/api/tax/declaration-types`, `/declaration-situations`, `/taxes`, `/forms` | Catálogos |

Las **fechas de vencimiento reales** solo aparecen en los compromisos de **una** declaración
(`.../commitments?id=`, una por porción, con `fechaVencimiento`). La fecha límite para *declarar* no
la devuelve ningún GET: el backend consulta el calendario (`PKG_CALENDARIO_OBLIGACION`) por dentro
al iniciar, y responde 409 si no lo encuentra. Ver § 5.

---

## 5. Lo que el backend todavía no da, y a qué obliga en la app

| Falta | Consecuencia hoy |
|---|---|
| **`version` en `addresses/me`** (documentado, no desplegado) | Sin detección de escrituras concurrentes: si el portal heredado toca el domicilio entre la lectura y la escritura, se pisa sin aviso |
| **Mensajes de error con acentos** en `tax-payer` | La app reemplaza los de las escrituras por textos propios |
| ~~**Refresh token** y endpoint para canjearlo~~ | Ya no aplica: desde el 2026-12-04 el token es opaco, la sesión se extiende con cada request (30 min sin actividad, 8 h de tope) y `POST /api/auth/refresh` se eliminó. La app ya no tiene `TokenRefresher` |
| **Perfil de otro contribuyente para contribuyentes** | `profile?identifier=` es solo de funcionarios. El RIF de una empresa vinculada a una persona sigue en demo |
| **Empresas vinculadas a una persona** | Una sesión real no muestra el selector de perfiles porque no puede verificar asociaciones. Solo el modo completamente simulado conserva la empresa de demo |
| **Significado de los códigos `11` y `12`** de `tipoContribuyente` | Van al Inicio ordinario |
| **Actividad económica, verificación de identidad, completitud y certificado electrónico** | Solo se rellenan en `dev`; en staging y prod no se muestran |
| **Catálogos abiertos** (`/api/types/**`) | Piden JWT, y el registro no tiene sesión. Bloquea la pantalla de signup |
| **`rif` en `/api/compromisos` y `/estado-cuenta/transacciones`**, o el `idContribuyente` de las empresas vinculadas | La Cartelera de una empresa vinculada sigue en demo; Mis Pagos solo puede consultar la cuenta determinada por el token. Una empresa autenticada directamente sí consulta su propia cuenta |
| **`fechaVencimiento` en compromisos** | Llega `null` en todos los ejemplos. Sale de `pd_fecha_fin` del procedimiento y el servicio no la descarta (`CompromisoPago`, `origin/develop` del 2026-10-24): es el dato el que viene vacío. La Cartelera real no puede decir "vence en N días" ni ordenar por urgencia: ordena por período. "Mis próximas fechas" muestra el monto donde iría la fecha |
| **Calendario de obligaciones** (fechas límite para declarar, por terminal de RIF) | Ningún endpoint lo expone; `tax-declarations-service` lo usa por dentro. El Inicio no puede mostrar "ISLR personal · 30/09/2026": muestra los compromisos de pago, y "Mis declaraciones" solo las ya presentadas, nunca las que faltan. Pedido a backend |
| **Código de situación en compromisos** | Solo viene el texto (`"Porcion:  1/1 Pendiente De Cancelacion - Vencido"`). La prioridad ALTA sale de buscar "vencid" en ese texto (`payment_commitment_mapper.dart`) |
| **`fechaOperacion` en transacciones** | Llega `null` en los ejemplos y en dev. Los pagos conciliados de Mis Pagos salen sin fecha, y "Mis declaraciones" se ordena por período porque no sabe cuándo se presentó cada una |
| ~~**Código propio para la situación bloqueada**~~ (pedido el 2026-12-14, APLICACION-85) | Hecho en `a5449b25` (develop, 2026-12-16): la pasarela corta con 401 `type: .../taxpayer-situation-blocked`; auth-service responde `code: TAXPAYER_SITUATION_BLOCKED`, 401 con sesión y 403 al ingresar. La app lo usa desde la rama `fix/situation-blocked-code`. Queda la excepción de backend: una cuenta que solo está en el padrón sigue recibiendo `USER_INCORRECT_PASSWORD`. La cuenta legacy sin fila en `CONTRIBUYENTE` sigue entrando: backend lo documentó como intencional |
| **`bancos-recaudadores` con los campos invertidos** | `codigo` trae el nombre del banco y `nombre` la URL. No se usa hoy; confirmar antes de integrarlo |
| **Pago de un compromiso** (planilla, código de barras PDF417) | Fuera de alcance del servicio. El detalle de un compromiso no ofrece "Resolver ahora" |
| **Contrato exacto de la respuesta de `cierre-natural`** | Leído del código de `tax-payer` (develop, 2026-10-19), sin verificar contra dev: es el `RegistrationProcessResponse` y responde **200 con cualquier desenlace**. La app solo acepta `status: COMPLETED` con un `rif` `V`/`E` + 9 dígitos; un `COMPENSATED`/`FAILED`/... trae el `rif` igual, pero ese RIF no quedó en el padrón y `signup` lo rechazaría con «documento inválido o no registrado» |
| **Una cédula verificada en SAIME y sin RIF en dev** | Sin ella no se puede probar "soy nuevo" hasta el cierre: `V-17855550` ya tiene expediente y la búsqueda lo manda al login |
| **¿`completitud` responde después de cerrar?** | El timeout del cierre no la consulta: se asume que el temporal se purgó |
| **Persistir la validación del OTP de onboarding** | `confirmed` solo dice "se mandó un código". La app lleva su propio estado (`codeAccepted`) y siempre repite correo y teléfono en "ya tengo usuario" |
| **Quién marca `onboarding: true` en `/me`** al terminar "ya tengo usuario" | La app conserva su marca local por RIF |
| **`documentoIdentidad` en `/me`** (acordado con backend el 2026-10-21) | Solo el número de cédula, para comparar la del panel de empresa con la cuenta que entra. El 2026-10-21 no estaba en ninguna rama de `core-backend`. La app ya lo lee (solo los dígitos) y, mientras no llegue, saca la cédula del RIF. Al desplegarse, confirmar nombre y tipo contra dev. Con el token opaco llega enmascarado (`V-****7106`) y la app lo ignora: compara con la cédula del RIF |
| **`availability` con el propio correo de un usuario existente** | Sin verificar si responde `ALREADY_LINKED` («ya es de otro contribuyente»). Verificar contra dev |
| **`biographicData` de SAIME en producción** | En dev llega un ejemplo fijo para cualquier cédula. Confirmar que con `Details` SAIME lo manda también en una transacción recién creada, sin cámara: de eso depende precargar "Confirma tus datos" para quien ya se había verificado |
| **Otra cédula verificada en dev** | `V-17855550` respondió `verified: false` el 2026-10-21. Sin una verificada no se puede recorrer en la app el camino que se salta la prueba de vida |

Todos están anotados para pedírselos a backend. Ninguno bloquea el login contra dev.

## 6. Procedimiento cuando backend libera documentación nueva

1. Extraer la colección con el comando de § 1 y diffear contra la extracción anterior.
2. Sondear las rutas nuevas contra dev (§ 2) con el **método real**, y anotar acá lo que responden.
3. Contrastar con el contrato que ya asumía la feature en `docs/features/<feature>.md` — el de
   autenticación está en [docs/features/auth.md](features/auth.md) y se acordó **antes** de que
   hubiera backend, así que puede no coincidir.
4. Actualizar este documento: fecha de verificación, tabla de rutas y las discrepancias de § 3.
5. Recién ahí escribir DTOs y `DataSource`.

Las credenciales de ejemplo que trae la colección (usuario, contraseña, RIF, correos, respuesta de
seguridad) están en claro en una página pública. Tratarlas como datos de prueba desechables: no
copiarlas a `config/*.json` ni a ningún test que se versione.
