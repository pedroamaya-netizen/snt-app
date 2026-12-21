# Relaciones con empresas: solicitudes de acceso reales

Fecha: 2026-11-09. Rama: `feat/redesign`. Diseño: `SENIAT/SeniatApp 2/src/app/v3` (`grupos/procesos.tsx`,
de `login-pj-existente` a `solicitud-rechazada-pj`, y `grupos/empresa.tsx`, `PersonasAccesos` y
`operador-detalle`).

## Por qué

«La empresa ya tiene usuario del SENIAT» (camino A del onboarding de persona jurídica) está portado al
diseño desde 6b42acd, pero el vínculo de la persona con la empresa y las solicitudes de acceso son
simulados con las cédulas de prueba 11111111 a 66666666. Una cédula real hoy hace `join-person` →
`activate-company` directamente, lo que da acceso sin que nadie lo apruebe.

Backend publicó la carpeta `tax-payer/relaciones` (merge `d34666c7`, 2026-11-06; las nueve rutas
responden 401 sin token en dev el 2026-11-09): una persona natural pide un cargo en una empresa y la
empresa lo aprueba, rechaza o revoca. Con eso se reemplaza el simulado por lo real, en los dos lados.

Regla de Ezequiel: **regirse completamente al diseño**. Lo que la API obliga a cambiar se dice y se
anota para backend en `docs/backend-pendientes.md`.

## Objetivos

1. Lado persona (camino A): decidir con datos reales si la persona entra a la empresa, tiene una
   solicitud pendiente o rechazada, o tiene que pedir acceso; y enviar la solicitud real.
2. Lado empresa: «Personas y accesos» con usuarios, solicitudes, aprobar, rechazar y revocar reales.
3. Inicio personal y «Mis empresas»: la solicitud pendiente sale del backend, no del teléfono.
4. Anotar en `docs/backend-pendientes.md` todo lo que backend debe o debería cambiar (lista al final).

## No objetivos

- **Invitaciones** (la empresa invita, la persona acepta): no hay endpoint. Siguen simuladas; backend
  las va a liberar desde el perfil (Ezequiel, 2026-11-09).
- **«Vincular otra empresa»** (perfil): sigue simulado. Su paso «¿Es esta empresa?» necesita la razón
  social antes de pedir y no hay consulta de empresa por RIF para la persona.
- **Cancelar una solicitud** desde la persona: el diseño no lo trae (el endpoint existe).
- **Notificación** al aprobar o rechazar: se ve después (Ezequiel).
- **Rol real dentro de la empresa** fuera de «Personas y accesos»: declarar, pagar, etc. siguen con el
  rol simulado (`ActiveCompanyRole`, «Demo: cambiar de rol»).
- Camino B (empresa nueva con RIF): no cambia.

## Antiobjetivos

- Que una cédula real llegue a `join-person` o `activate-company` sin tener la relación aprobada
  (`authorized: true`). Esos dos escriben vínculos que no se deshacen.
- Que una cédula de prueba toque un endpoint real que escriba (`relationship-requests`, `join-person`,
  `activate-company`, `approve`/`reject`/`revoke`).
- Inventar pantallas o botones que el diseño no tiene.

## Endpoints

Todos con JWT, scope `taxpayer:read` (GET) o `taxpayer:write` (POST), paginados (`page` desde 0,
`size` 1 a 100, respuesta `{content, page, size, totalElements, totalPages}`).

| Método | Ruta | Token | Uso en la app |
|---|---|---|---|
| GET | `/api/taxpayers/relationships/roles` | cualquiera | Cargos 01 a 09 `{code, description}` para el selector |
| GET | `/api/taxpayers/relationships/me` | persona | Sus relaciones vigentes: `relationId`, `counterpart {taxpayerId, rif, name}`, `role {code, description}`, `startedOn`, `authorized` |
| GET | `/api/taxpayers/relationship-requests/me?status=` | persona | Sus solicitudes: `requestId`, `solicitant`, `company`, `role`, `status`, `reason`, `requestedAt`, `resolvedAt`, `relationId` |
| POST | `/api/taxpayers/relationship-requests/me` | persona | `{companyRif, relationCode}` → 201 `PENDING` |
| GET | `/api/taxpayers/companies/me/relationships` | empresa | Quiénes tienen cargo en la empresa (misma forma, `counterpart` es la persona) |
| GET | `/api/taxpayers/companies/me/relationship-requests?status=` | empresa | Bandeja |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/approve` | empresa | Sin cuerpo |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/reject` | empresa | `{reason}` obligatorio, hasta 250 |
| POST | `/api/taxpayers/companies/me/relationship-requests/{id}/revoke` | empresa | `{reason}` obligatorio, hasta 250; solo desde `APPROVED` |

Estados: `PENDING`, `APPROVED`, `REJECTED`, `CANCELLED`, `REVOKED`. `status` acepta varios separados por
coma. Errores: 400 (validación; el `message` es legible), 403 (cuenta de otro tipo), 404 (no existe o es
de otro), 409 (transición inválida; al crear: «Ya tiene una solicitud pendiente con esa empresa para ese
cargo.» o «Ya tiene ese cargo autorizado en la empresa.»). Detalle completo en la colección Bruno
(`tax-payer/relaciones`), que se lee como dice la memoria de la documentación.

Hechos del backend que condicionan el diseño (comprobados en `origin/develop` el 2026-11-09):

- `identification-company` **no emite JWT**: devuelve `legalSessionToken`, `rif`, `razonSocial` y las
  `personas` de SAREN (`documento` puede venir `null`). Las rutas `companies/me/*` necesitan el token de
  `signin-switch`, que solo existe después del login personal.
- `signin-switch` acepta cualquier relación 01 a 09 vigente **sin mirar `AUTORIZADO`**, y el token que
  emite lleva el rol de la cuenta de la empresa (rol 1), no el cargo de la persona. Por eso cualquiera
  que entra a la empresa puede usar la bandeja en el servidor.
- `relationships/me` devuelve `[]` si la persona no está aún en la base nueva. Las relaciones copiadas
  del padrón llegan con `authorized: false`; solo una aprobación pone `true`.
- `join-person` no duplica una relación existente; `activate-company` repetida responde 200.

## Decisiones de Ezequiel (2026-11-09)

1. Quién aprueba: lo que dice la API (cuenta de la empresa o su representante legal). El texto del
   diseño («cualquier accionista») se deja como está.
2. Invitaciones: simuladas por ahora.
3. Cargos: **los del backend** (01 a 09 de `relationships/roles`), no «Autorizado / Representante
   legal» del diseño.
4. `signin-switch` sin mirar `AUTORIZADO`: se deja así (se anota para backend).
5. Motivo de rechazo: **obligatorio**, porque la API lo exige.
6. Notificaciones: después.
7. «Su cédula no está vinculada a esta empresa» antes del login personal: se decide con las `personas`
   de SAREN que trae `identification-company`, y se pide a backend que devuelva las vinculadas. La
   decisión de verdad se toma después del login personal con `relationships/me`.
8. **Primero la empresa aprueba, después `join-person` y `activate-company`.**
9. «Vinculada» = relación vigente con ese RIF y `authorized: true`. Un socio del padrón sin aprobar pide
   acceso como cualquiera.
10. La bandeja (pestaña «Solicitudes», aprobar, rechazar, revocar) la administra quien tiene el cargo
    REPRESENTANTE LEGAL en esa empresa, según las relaciones de su sesión.
11. Cédulas de prueba 11111111 a 66666666: **solo con `USE_FAKE_AUTH`**. Fuera de él, toda cédula va
    por los endpoints.
12. **Después de la aprobación la persona entra desde «Mis empresas»** (selector de perfiles,
    `signin-switch`), como promete el diseño. `join-person` y `activate-company` solo corren si vuelve
    por el camino A con la clave de la empresa.
13. **El rechazo es definitivo** para esa empresa por el camino A: siempre ve «No fue posible aprobar
    la solicitud».
14. En «Usuarios» se listan **todas las relaciones vigentes**, aprobadas o del padrón, porque todas
    entran a la empresa.

## Lado persona: camino A

### 1. Acceso empresarial

Sin cambios: RIF y clave de la empresa → `identification-company`.

### 2. «Identifique quién ingresa»

- Cédula de prueba con `USE_FAKE_AUTH`: como hoy (`CompanyAccessRepository.standingFor`).
- Cédula real:
  - Si figura en las `personas` de SAREN de la identificación → al login personal.
  - Si no figura → «Su cédula no está vinculada a esta empresa / Inicie sesión con su cuenta personal»
    (`identificacion-personal-pj`, escenario «ingresar») → login personal.
  - Cédula sin cuenta o con onboarding pendiente: como hoy (la limitación de `identify` sigue; la de
    onboarding pendiente pasa por «Recuperar mis datos» en modo empresa después del login).

El paso por SAREN solo elige la pantalla intermedia; no da acceso.

### 3. Después del login personal (y tras «Recuperar mis datos» en modo empresa)

Con el token de la persona, en este orden:

1. `GET relationships/me`: ¿hay una relación con el RIF de la empresa y `authorized: true`?
   → **vinculada**: `join-person` con el `legalSessionToken` del paso 1 → correo y celular si
   `nextStep` los pide (como hoy) → `activate-company` → `signin-switch` → Inicio de la empresa. Es el
   `linkAndActivate` actual, ahora condicionado.
2. Si no: `GET relationship-requests/me?status=PENDING,REJECTED`, filtradas por la empresa
   (`company.rif`):
   - Alguna `PENDING` → «Su solicitud está pendiente» (`autorizacion-pendiente-pj`, variante previa),
     con el cargo de la más reciente. Una pendiente gana sobre una rechazada.
   - Si no, alguna `REJECTED` → «No fue posible aprobar la solicitud» → «Ir a mi inicio». Es
     definitivo (decisión 13). Sin motivo: el diseño no tiene dónde mostrarlo.
3. Si no → «Solicite acceso». Una `CANCELLED` o `REVOKED` no cuenta: puede volver a pedir.

Después de una aprobación, lo normal es que la persona no vuelva por aquí: la empresa le aparece en
«Mis empresas» (el claim `empresas` de su sesión, al iniciar sesión o renovarla) y entra con
`signin-switch`, sin `join-person` ni `activate-company` (decisión 12). La tarjeta de pendiente del
Inicio desaparece porque ya no hay `PENDING`.

Hay que paginar hasta encontrar la empresa o agotar las páginas (con `size=100` normalmente basta una).

Si el `legalSessionToken` venció (30 min) al llegar a `join-person`, se usa el manejo actual
(`reidentifyCompany`, pide de nuevo la clave de la empresa).

Un fallo de red o 5xx en estas consultas no debe mandar a «Solicite acceso» por error: se muestra el
error con reintento, en la pantalla en la que esté.

### 4. «Solicite acceso»

- Selector «Rol solicitado» con las `description` de `relationships/roles` (01 a 09), con mayúscula
  inicial como el resto de la app. Se envía el `code`.
- «Enviar solicitud de acceso» → `POST relationship-requests/me` con el RIF de la empresa.
  - 201 → «Solicitud enviada a los accionistas» → «Ir a mi inicio».
  - 409 «ya tiene una pendiente» → la pantalla de pendiente.
  - 409 «ya tiene ese cargo autorizado» → sigue como vinculada (punto 3.1).
  - Otro error → mensaje del backend en la pantalla, sin salir.
- El texto de las pantallas queda como el diseño («se envía a los accionistas…»).

### 5. Inicio personal y «Mis empresas»

La tarjeta de solicitud pendiente («Solicitudes e invitaciones», aviso del Inicio) sale de
`relationship-requests/me?status=PENDING` real (empresa por `company.name`, cargo por
`role.description`). Deja de usarse `pendingCompanyRequestProvider` para las cédulas reales; con
`USE_FAKE_AUTH` sigue como hoy. Las invitaciones siguen simuladas.

## Lado empresa: «Personas y accesos»

Se entra a la empresa como hoy (`signin-switch`). Con `USE_FAKE_AUTH` todo sigue simulado
(`CompanyAccessDemo`).

### Quién administra

Administra quien tiene REPRESENTANTE LEGAL entre las relaciones de su sesión con la empresa activa (el
claim `empresas`, `SessionCompany.relations`). Los demás ven, como el diseño: «Vista de solo lectura»,
solo su propia fila en Usuarios, y «Sin permisos de administración» en Solicitudes. Esto solo gobierna
«Personas y accesos»; el resto de la empresa sigue con el rol simulado.

### Pestaña Usuarios

- `GET companies/me/relationships`, **todas las vigentes** (aprobadas y del padrón), todas como
  «Activo» (decisión 14).
- Una fila por persona, con sus cargos juntos («Socio, Directivo»), nombre (`counterpart.name`) y la
  cédula enmascarada como el diseño (`V-11***111`), derivada del RIF. Si `counterpart.rif` llega
  `null` (persona aún no copiada a la base nueva), la relación no se puede mostrar y se omite.
- «Usted» en la fila de quien está en la sesión (comparando con el RIF de la cuenta personal de origen).
  Quien no administra ve solo esa fila.
- «Invitaciones por aceptar» e «Invitar usuario»: simulados como hoy.

### Pestaña Solicitudes

- `GET companies/me/relationship-requests?status=PENDING`. Fila: nombre, cédula, cargo, fecha de
  `requestedAt`, etiqueta «Pendiente». El contador de la pestaña es `totalElements`.
- Hoja de detalle: identificación, cargo, fecha, estado; «Aprobar» y «Rechazar».
- Aprobar → confirmación del diseño → `approve` → aviso «Solicitud aprobada» y recarga.
- Rechazar → confirmación con el campo **«Motivo» obligatorio** (el diseño dice «opcional»; la API lo
  exige), hasta 250 caracteres → `reject` → aviso y recarga.
- 409 o 404 (ya resuelta o cancelada por la persona) → aviso con el mensaje y recarga.

### Detalle del miembro

- Identificación, cargo(s), fecha (`startedOn`), estado «Activo».
- «Revocar acceso» → hoja de confirmación del diseño **con «Motivo» obligatorio** (no está en el diseño;
  lo exige la API) → `revoke` sobre la solicitud `APPROVED` cuyo `relationId` es el de la relación
  (`companies/me/relationship-requests?status=APPROVED`). Si una persona tiene varios cargos, se
  revocan todos los que tengan solicitud aprobada.
- Una relación del padrón no tiene solicitud aprobada y la API no la puede revocar: «Revocar acceso»
  queda deshabilitado con una alerta que lo explica (mismo patrón del diseño para el último
  administrador). Si la persona tiene cargos de los dos tipos, se revocan los aprobados y la alerta
  dice que los del padrón siguen.
- Se conserva la regla del diseño: no se puede revocar a uno mismo ni al último representante legal (la
  hoja lo explica, como hoy con el último administrador), contando sobre todas las relaciones
  vigentes. La API no lo controla.
- «Cambiar rol» se oculta en los miembros reales: no hay endpoint.

## Simulado y fake

- `USE_FAKE_AUTH`: los repositorios demo de hoy (los seis casos de prueba del lado persona y
  `CompanyAccessDemo` del lado empresa), para recorrer los dos lados sin backend. Las cédulas de
  prueba nunca llegan a lo real.
- Fuera de `USE_FAKE_AUTH`: las cédulas 11111111 a 66666666 son cédulas cualesquiera.
- El `CompanyAccessRepository` actual (dominio, solo demo) se reemplaza o amplía para tener
  implementación real y fake detrás de la misma interfaz, como el resto de los repositorios.

## Para backend (a `docs/backend-pendientes.md`)

1. `identification-company` devuelva las personas **vinculadas** de la base nueva (con `authorized`),
   no solo las de SAREN, para decidir la pantalla de «no vinculada» antes del login personal.
2. Aprobar, rechazar y revocar deberían depender del cargo de la persona: hoy el token de
   `signin-switch` lleva el rol 1 de la empresa y cualquiera que entra puede resolver solicitudes.
3. `signin-switch` acepta relaciones sin `AUTORIZADO = 'S'`: un socio del padrón entra sin aprobación,
   y revocar una relación replicada del padrón no le quita el acceso. `join-person` también vincula sin
   aprobación.
4. Invitaciones (empresa invita, persona acepta), con el rol «Administrador de accesos» que el diseño
   asigna solo por invitación.
5. Consulta de empresa por RIF para la persona (razón social), para «Vincular otra empresa».
6. Cambiar el cargo de un miembro.
7. El diseño dice que aprueba «cualquier accionista»; la API solo deja a la empresa o su representante
   legal. Una empresa sin nadie vinculado en la app no tiene quién apruebe la primera solicitud desde la
   app (la cuenta de la empresa no puede iniciar sesión: el login es solo V/E).
8. Notificar a la persona cuando su solicitud se aprueba o se rechaza, y a quien administra cuando
   llega una.
9. Motivo de rechazo: el diseño lo tiene opcional; la API, obligatorio (se siguió la API).

## Lo que queda al constructor

- Nombres, capas y archivos (siguiendo la arquitectura actual de `features/` y los repositorios real y
  fake).
- Cómo cargar y refrescar las listas (providers), la paginación y los estados de carga y error, siguiendo
  los patrones de la app (y sin reintento automático en providers con I/O, ver CLAUDE.md).
- Textos de error y avisos que el diseño no fija, en el tono del resto de la app.
- Pruebas: unitarias de la decisión del paso 3 y de los repositorios, de widget de las pantallas
  cambiadas, y de rutas para que una cédula de prueba nunca llegue a lo real
  (`test_cedula_never_links` sigue valiendo).
- Actualizar `docs/features/onboarding.md`, `docs/backend-api.md`, `docs/redesign-v3-backend-gaps.md` y
  `docs/redesign-v3-flujos-de-prueba.md`.

## Puntos de partida en el código

- `lib/core/router/company_routes.dart`: panel de cédula (`standingFor`), decisión tras el login (hoy
  `standing == null` → `_continueActivation`), «Solicite acceso» (`requestAccess`), `continueWithCompany`.
- `lib/features/onboarding/presentation/company_onboarding_notifier.dart`: `linkAndActivate`,
  `selectPerson`, `markUnlisted`, `identifyCompany`.
- `lib/features/onboarding/domain/company_access_repository.dart` y `data/demo_company_access_repository.dart`.
- `lib/core/profile/pending_company_request.dart` (tarjeta de pendiente).
- `lib/core/profile/session_links.dart` (`SessionCompany.relations`).
- `lib/features/company/presentation/screens/company_people_screens.dart`, `company_notifier.dart`,
  `data/company_access_demo.dart`.
