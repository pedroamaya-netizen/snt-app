# Cambio de perfil con `signin-switch` / `signin-back`

Fecha: 2026-10-05 · Estado: aprobado e implementado (rama `feat/signin-switch`, 2026-10-06)

> **Ajustes respecto de este diseño** (descubiertos al planificar e implementar; el detalle está
> en el plan `docs/superpowers/plans/2026-10-05-signin-switch.md` y en `docs/features/auth.md` /
> `home.md`):
> 1. No hay `sessionIdentityEpochProvider`: los repositorios ya observan `sessionTaxpayerProvider`;
>    solo la caché del padrón mira `SessionController.identityEpoch` (§3.3).
> 2. El switch lo orquesta `ProfileSwitchNotifier`, aparte de `ActiveProfileNotifier`, que queda
>    derivado de la identidad (§3.4).
> 3. `/me` se pide con el token nuevo **antes** de guardarlo: si falla, no cambia nada (§4).
> 4. Tras el cambio se navega con `go(Routes.home)`; las pilas de las otras pestañas no se vacían
>    (§4).
> 5. El 403 llega como `UnauthorizedFailure`, igual que el 401: el aviso solo se calla si la sesión
>    quedó `unauthenticated` (§4).
> 6. El contrato desplegado **no se pudo verificar en dev**: `signin` con `exicol` da 500 (§1).

## Objetivo

Que cambiar de perfil en la app deje de ser una selección local y pase a ser un **cambio real de
identidad**: al elegir una empresa asociada, la app pide al backend un JWT emitido a nombre de esa
empresa y todo lo que se carga después (`/me`, perfil del padrón, cuenta fiscal, dashboards) sale
como la empresa. Volver restaura al usuario original con otro JWT.

Endpoints (colección Bruno, `auth-service`):

| Método | Ruta | Body | Respuesta |
|---|---|---|---|
| `POST` | `/api/auth/signin/switch` | `{"rif": "J401084400"}` (sin guiones, `^[VEJPGC]\d{9}$`) | `{"token": "<jwt>"}` |
| `POST` | `/api/auth/signin/back` | — | `{"token": "<jwt>"}` |

Ambos exigen `Authorization: Bearer` (scope `identity:write`, que llevan todos los roles) y tienen
un límite de 60 peticiones. Ningún token anterior se revoca.

**Fuera de alcance:** dashboards reales de empresa (siguen siendo demo con identidad real, como
hoy), cambiar a una persona natural relacionada, y cualquier cambio del espacio de empresa
(`features/company`) que no sea recargarse con la identidad nueva.

## 1. Lo verificado

### En el código del backend (`core-backend`, `origin/develop`, 2026-10-05)

- `GET /api/auth/me` devuelve el principal entero (`AuthenticatedUser`), que **ya incluye**
  `empresas`, `onboarding`, `origen` y `origenUsername`.
- `empresas` es una lista de `{razonSocial, tipoRelacion, rifRelacion, relacionRazonSocial}`.
  Sale de `RELACION_CONTRIBUYENTE` con relaciones `01`–`09`, donde el usuario es el origen y
  `rifRelacion` es el destino.
- En un token de switch, `empresas` son las del usuario de **origen**. Por eso la lista está
  disponible en los dos estados.
- `origen` (número) y `origenUsername` solo vienen en un token emitido por `signin-switch`.

### En los datos de ejemplo de la documentación

El JWT de ejemplo (`exicol`, que es **una empresa**: EXICOL C.A, `J313371661`) trae en `empresas`:

| `rifRelacion` | `relacionRazonSocial` | `tipoRelacion` |
|---|---|---|
| `J401084400` | MEDICAL & SAFETY GROUP, C.A | DIRECTIVO |
| `E831941548` | ECHEVERRY CANO DIANA PATRICIA | PAGADOR AUTORIZADO |
| `J401084400` | MEDICAL & SAFETY GROUP, C.A | SOCIO |
| `J313371661` | EXICOL C.A | PAGADOR AUTORIZADO |
| `V138546221` | CANO PIRA FABIOLA | PAGADOR AUTORIZADO |

Es decir: duplicados por tipo de relación, personas naturales y el propio RIF del usuario.

### Pendiente de verificar contra dev (fase 0)

Que lo **desplegado** coincida con `develop`: `/me` con `empresas` y `origen`, y switch/back con
las respuestas documentadas.

**Resultado 2026-10-05/06: bloqueado.** `signin` con `exicol` responde 500 del gateway (traceId
`bc54d75ec75afe8bf4574c6530396514`, `fde3312a8528f6afd9ebcf69b85dc34f`,
`286e7e0db9d95daaffc4dfb90a6e87d5`); un usuario inexistente da el 400 de siempre. Queda pendiente
antes de mergear, con una cuenta que tenga empresas asociadas.

## 2. Decisiones de producto

| Tema | Decisión |
|---|---|
| Qué lista el selector | Solo RIF `J` y `G`, sin el propio RIF del usuario de origen, **una fila por empresa** con sus relaciones agrupadas ("Directivo · Socio"), en el orden en que llegan |
| Quién puede hacer switch | Personas naturales **y** cuentas jurídicas. En una jurídica, la opción de origen se rotula con su razón social ("Volver a EXICOL C.A"), nunca "perfil personal" |
| Empresa a empresa | Permitido sin volver primero; el backend conserva el `origen` |
| Reapertura de la app dentro de una empresa | Se restaura el token guardado tal cual: la app abre dentro de la empresa y ofrece volver |
| Reingreso biométrico | Sigue usando el token del usuario original; el switch no lo toca |

## 3. Arquitectura

### 3.1 Enfoque: época de identidad

El problema central: tras un switch, la sesión sigue `authenticated` pero es **otra identidad**.
Hoy las cachés de sesión solo se vacían cuando la sesión pasa a `unauthenticated`.

Se eligió una **época de identidad** en `SessionController` frente a recrear el
`ProviderContainer` (frágil: recablear overrides, router y un `ChangeNotifier` compartido) o
simular logout + login (redirige a bienvenida y parpadea).

### 3.2 `core/session`

- `SessionController.switchIdentity(AuthTokens tokens)`: guarda el token con `TokenStore`,
  incrementa `identityEpoch` y notifica. **No pasa por `unauthenticated`**, así que el router no
  redirige.
- `identityEpoch` también sube en `onAuthenticated` y en `logout`, para que "otra identidad" tenga
  un solo significado.
- `sessionIdentityEpochProvider` (`core`, `keepAlive`): expone la época. Se suscribe al
  controlador con `addListener` + `invalidateSelf`, igual que `authTaxpayerStatus`.
- **`SessionOriginStore`**: snapshot mínimo del origen (`displayName`, `rif`, `isLegalEntity`) en
  secure storage, bajo su propia clave. Se escribe al hacer el primer switch desde el origen y se
  borra en `back` y en `logout`. Existe porque `/me` en modo empresa solo trae `origenUsername`, y
  sin el nombre no se puede rotular "Volver a …", sobre todo tras reabrir la app. Si falta (por
  ejemplo, si el switch se hizo desde otro cliente), el rótulo cae en "Volver a mi cuenta
  (`origenUsername`)".

### 3.3 Cachés que observan la época

> **Implementado distinto:** no hizo falta un provider de época. Los repositorios de las features
> ya observan `sessionTaxpayerProvider` y se reconstruyen con la identidad; la única caché fuera de
> eso, `ApiTaxpayerProfileSource`, compara `SessionController.identityEpoch`.


Todo provider `keepAlive` que guarda datos de la identidad observa `sessionIdentityEpochProvider`:
`taxpayerProfileSource`, `taxAccount`, y los notifiers `keepAlive` de las features que no se
reconstruyen ya por `activeProfileProvider` (perfil, soporte, notificaciones, cartelera,
documentos, credenciales, facturación, empresa y pagos se revisan uno por uno en el plan). Los que
ya observan `activeProfileProvider` se recargan solos, porque el perfil activo cambia con la
identidad.

### 3.4 `core/profile`

- `ActiveProfile` **se deriva de la identidad**, no de una selección local. La identidad de sesión
  (`TaxpayerIdentity`, desde `/me`) gana dos datos: `linkedCompanies` y `origin` (`null` si la
  sesión no viene de un switch).
  - Sin `origin`: el perfil inicial es el de hoy (personal para una persona, su empresa para una
    jurídica).
  - Con `origin`: `CompanyProfileSelection(rif de la identidad)`, y existe un origen al cual
    volver.
- **Implementado como `ProfileSwitchNotifier`** (`core/profile/profile_switch_notifier.dart`), con
  `select(ActiveProfile)`, `retry()` y `dismiss()`. `ActiveProfileNotifier` solo deriva el perfil de
  la identidad (con un setter `debugProfile` para tests). Lo que sigue es el diseño original:
- `ActiveProfileNotifier` reemplaza `selectPersonal()` / `selectCompany(rif)` por
  `Future<ProfileSwitchResult> switchTo(String rif)` y `Future<ProfileSwitchResult> switchBack()`.
  Expone además un estado `switching` (rif de destino o "volviendo"), que es el que pinta el
  overlay.
- `ProfileSwitcher` es una **abstracción declarada en `core/profile/`** (un typedef o interfaz con
  `switchTo` y `back`) e inyectada desde `bootstrap.dart` con la implementación de auth, igual que
  `TokenRefresher` (regla 7 de CLAUDE.md). El default lanza un `UnknownFailure`, para que un test
  que no lo sobreescribe lo note.
- `LinkedCompany` (hoy en `features/home/domain`) se usa como lista del selector. La fuente pasa a
  ser la identidad de sesión, así que la entity del selector sube a `core/profile/` (por ejemplo,
  `SessionCompany { rif, legalName, relations }`) y el Inicio la adapta a su `LinkedCompany`.

### 3.5 Feature auth

- `AuthApi`: `switchSession(@Body SwitchSessionRequestDto)` y `restoreSession()`, ambos `POST`.
  **No** se marcan idempotentes: el `RetryInterceptor` no los reintenta, y cada intento queda
  auditado (`session.switch` / `session.back`).
- `AuthRepository`: `Future<Result<AuthTokens>> switchTo(String rif)` y
  `Future<Result<AuthTokens>> back()`. El RIF se manda sin guiones y en mayúscula.
- `MeResponseDto` suma `empresas` (lista de `EmpresaDto`), `origen` y `origenUsername`. Sigue
  escrito a mano (tiene colecciones). El mapeo a la entity —filtro J/G, sin el propio RIF del
  origen, agrupado por `rifRelacion`— vive en `data`.
- El fake data source (`useFakeAuth`) simula switch y back con tokens falsos y un `/me` coherente,
  para recorrer el flujo en `dev` sin backend.
- La implementación de `ProfileSwitcher` que se inyecta en `bootstrap`: llama al repositorio y, si
  responde bien, ejecuta `SessionController.switchIdentity`, después `/me` (invalidando
  `authProvider`), y por último escribe o borra el snapshot del origen.

## 4. Flujo de UI

Puntos de entrada (todos pasan por `ActiveProfileNotifier.switchTo/switchBack`):

1. La hoja de perfiles del Inicio (personal y empresa).
2. Perfil (`ProfileRoutes.onSwitchProfile`).
3. El Centro de notificaciones, al abrir un aviso de otro perfil (después de su confirmación
   actual).
4. El cierre del onboarding demo, que hoy llama a `selectCompany` sobre tokens falsos: pasa a usar
   el fake.

Secuencia:

1. `ProfileSwitcherSheet` sigue devolviendo la elección sin cambiar nada. La primera opción es
   "Volver a <origen>" cuando hay origen, o el perfil propio cuando no lo hay. Debajo van las
   empresas, con su relación como subtítulo.
2. Quien la abrió llama a `switchTo(rif)` o a `switchBack()`. Durante la llamada se muestra un
   **overlay bloqueante** ("Cambiando a EXICOL C.A…"), montado una sola vez sobre el `HomeShell`
   y que observa el estado `switching`.
3. Si responde 200: se guarda el token, sube la época, se refresca `/me` y el perfil activo
   cambia.
4. **La app salta a la pestaña Inicio** (`go(Routes.home)` desde `ProfileSwitchOverlay`).
   Quedarse en un detalle de la identidad anterior mostraría datos ajenos. Las pilas de las otras
   pestañas no se descartan; sus pantallas se recargan porque observan la identidad.

### Errores

| Caso | Comportamiento |
|---|---|
| 403 / 404 en switch (empresa no asociada, sin usuario habilitado, rol no habilitado) | Se cierra el overlay y se muestra un aviso con el mensaje del backend. El usuario sigue en el perfil en el que estaba; el token no se tocó. El 403 llega como `UnauthorizedFailure`: se distingue del 401 porque la sesión sigue `authenticated` |
| Red, timeout o 500 | Mismo aviso, con "Reintentar" |
| 400 de validación del RIF | No debería ocurrir (el RIF sale del claim). Se muestra el mensaje y se reporta con `FlutterError.reportError` |
| 401 | Camino actual: `forceLogout()` |
| `/me` falla después de un switch exitoso | **Implementado distinto:** `/me` se pide con el token nuevo antes de guardarlo, así que un fallo no cambia nada y se muestra como cualquier error del switch |
| `back` responde 400 "no proviene de un cambio de empresa" | El estado local estaba desfasado: se refresca `/me` y el usuario queda donde realmente está |

Logout dentro de una empresa: igual que hoy (borra el token), y además borra el snapshot del
origen. No hay llamada al backend.

## 5. Tests

| Qué | Cubre |
|---|---|
| Mapeo de `MeResponseDto` | `empresas` filtrado a J/G, sin el propio RIF, agrupado; `origen` presente o ausente; la cadena `"null"`. Como fixture se usa el JWT de ejemplo de la doc |
| `SessionController` | `switchIdentity` guarda el token, sube la época y **nunca** emite `unauthenticated` |
| Cachés | `taxpayerProfileSource` y `taxAccount` se vacían al cambiar la época. Un test que recorre los providers de sesión falla si uno nuevo no la observa |
| `ActiveProfileNotifier` | Switch exitoso; 403/404/red dejan el perfil intacto; back; cuenta jurídica con origen; reapertura con `origen` en `/me`; logout que limpia el snapshot |
| `SessionOriginStore` | Escritura, lectura, borrado y la ausencia del snapshot |
| Widgets | La hoja con "Volver a…" primero; el overlay; el aviso de error; el salto a Inicio; 320px al 160 % |
| Live (`test/live/`, opcional) | Switch y back contra dev con `buildBareDio` |

## 6. Documentación

- `docs/features/auth.md`: los dos endpoints, su contrato y sus errores.
- `docs/features/home.md`: se reescribe la sección de perfiles. Se quitan "empresas vinculadas
  reales" y "persistencia del perfil activo" de *Fuera de alcance*.
- `docs/backend-api.md`: `empresas`, `origen` y `origenUsername` en `/me`, más lo verificado en
  la fase 0.
- CLAUDE.md, sección de trampas: "un cambio de identidad no pasa por `unauthenticated`: todo
  provider con caché de sesión observa `sessionIdentityEpochProvider`".

## 7. Fases

Cada fase la corre el agente, pega la salida real y se detiene al cierre.

0. **Verificación en dev**: `/me` con `empresas` y `origen`; switch y back con las respuestas
   documentadas.
1. **Datos**: DTOs, `AuthApi`, `AuthRepository` y fake.
2. **Sesión**: `switchIdentity`, la época, las cachés y `SessionOriginStore`.
3. **Perfil**: `ActiveProfileNotifier` async y `ProfileSwitcher` inyectado en `bootstrap`.
4. **UI**: hoja, overlay, errores, navegación y los cuatro puntos de entrada.
5. **Documentación**, más `fvm flutter analyze` y la suite completa.
