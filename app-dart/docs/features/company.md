# Feature: company

El espacio de trabajo empresarial: todo lo que se puede hacer operando en nombre de una empresa.
Maquetado a partir de las pantallas `Empresa*` de `App SENIAT PN y PJ v3`. Accionistas, personas y
accesos, y desde el 2026-11-15 **establecimientos** (lista y alta de sucursales), la **tarea de sumar
personas** y el **historial de actividad** son reales. Desde el 2026-11-17 también el **expediente
societario**.

**Sin datos de demostración (decisión de Ezequiel, 2026-11-23).** Con un backend real, lo que no
tiene endpoint no se muestra de ejemplo: las tareas por rol del diseño (B-11) no aparecen y Mis
tareas lleva solo lo real de `companies/me/tasks`. `CompanyDemoWorkspace` y los repositorios `Demo*`
existen solo con `USE_FAKE_AUTH`. **Firmas se borró** (pantalla, ruta `/empresa/firmas`,
`PendingSignature` y su almacén): el diseño la quita (PJ-30) y Declarar está apagado.

## Qué resuelve

Es la mitad empresarial de la separación que pide la v10. Cubre lo operativo (tareas y actividad)
y lo societario (accionistas, expediente, establecimientos).

Lo que la distingue del resto de la app: **es la única feature cuya interfaz depende de permisos.**

## Endpoints que consume

| Método | Path | Para qué |
|---|---|---|
| `GET` | `/api/taxpayers/companies/me/session` | Permisos de la persona en la empresa (desde el 2026-11-26, T1 MR 1): qué acciones de «Personas y accesos», «Establecimientos» y Actualizar RIF se ofrecen. Ver [Permisos por cargo](#permisos-por-cargo-t1-2026-11-26) |
| `GET` | `/api/taxpayers/profile/me` | Pestaña Representantes de «Accionistas y beneficiarios» (desde el 2026-11-10): `legalRepresentative` de la empresa de la sesión. Usa la caché de `TaxpayerProfileSource`. Sus `shareholders` ya no se leen desde el 2026-12-07 |
| `GET` | `/api/taxpayers/companies/me/shareholders` | Pestaña Accionistas (T4, B-12, desde el 2026-12-07): las personas vinculadas a la empresa en el SAREN. Ver [Accionistas del SAREN](#accionistas-del-saren-t4-2026-12-07) |
| `GET`/`POST` | `tax-payer/relaciones` | «Personas y accesos». Ver «Personas y accesos reales» e «Invitaciones reales» |
| `GET` | `/api/taxpayers/addresses/me` | «Establecimientos» (desde el 2026-11-15): todas las direcciones del padrón con su `addressType`; la `00` es la sede y la `02`, una sucursal. La misma lectura que el domicilio del Perfil |
| `POST` | `/api/taxpayers/companies/me/branches` | «Agregar sucursal» (desde el 2026-11-15): registra una sucursal comercial (`02`) en el padrón. Ver «Establecimientos reales» |
| `GET` | `/api/taxpayers/companies/me/activity?size=20&cursor=` | «Actividad y auditoría» (desde el 2026-11-15, solo en `feat/integration-daniel` de backend ese día; el DBA debe crear la tabla). Desde T4 (2026-12-07) trae `module` y `outcome`. Ver «Historial de actividad real» |
| `GET` | `/api/taxpayers/companies/me/tasks` | Arriba de «Mis tareas en esta empresa» (desde el 2026-11-15, **404 en dev ese día**): la tarea de sumar personas y si se puede agregar una sucursal. Ver «Tareas reales de la empresa» |
| `GET` | `/api/taxpayers/companies/me/corporate-record` | «Expediente societario» (desde el 2026-11-17; en dev desde el 2026-11-16). Ver «Expediente societario real» |

El resto del espacio sigue sin endpoint. Contrato previsto: `GET /companies/{rif}/workspace`.

### Accionistas y beneficiarios reales (2026-11-10)

`CompanyStructureScreen` lee `companyRelationsProvider`, que observa la identidad de la sesión y la
empresa activa. `CompanyRelationsRepository` tiene una implementación real
(`ApiCompanyRelationsRepository`, sobre `profile/me`) y una de demo (`DemoCompanyRelationsRepository`,
con `USE_FAKE_AUTH`, recortada de la plantilla).

- **Lo que trae el padrón**: el representante legal (sin relación: se muestra «Representante legal») y
  `shareholders`, que no son solo accionistas: socios, directivos y autorizados («AUTORIZADO USO
  INTERNET»). Cada fila muestra nombre, documento y relación. La cédula se enmascara como en
  «Personas y accesos» (`V-00***004`); si el relacionado es otra empresa, va su RIF.
- **Lo que no trae, no se inventa**: ni participación, ni beneficiarios finales, ni el estado de la
  cuenta en la app, ni la vigencia del poder. La pestaña «Beneficiarios» dice que la información
  todavía no está disponible. Se borraron la hoja «Ver relación» y la fila con porcentaje.
- **DTO sin colecciones freezed**: `shareholders` llega envuelto en `TaxpayerRelationsDto`, escrito a
  mano (ver la trampa de freezed en CLAUDE.md).
- El Inicio de empresa sigue leyendo la estructura de la plantilla («1 accionista con onboarding
  pendiente»): el padrón no dice quién tiene cuenta.
- **Desde el 2026-12-07 solo queda el representante legal** (pestaña Representantes). Los socios,
  directivos y autorizados del padrón dejaron de leerse: la pestaña Accionistas lee el SAREN (abajo).

### Accionistas del SAREN (T4, 2026-12-07)

`GET /api/taxpayers/companies/me/shareholders` (B-12). Decisión de Ezequiel del 2026-12-07: la
pestaña Accionistas lee el SAREN, como el expediente societario; el representante legal sigue del
padrón. `CompanyShareholdersApi` → `CompanyShareholdersDto` (a mano, por la lista) →
`CompanyShareholders` (`ApiCompanyShareholdersRepository`). `companyShareholdersProvider` observa la
identidad y la empresa activa, sin reintento automático. Con `USE_FAKE_AUTH`,
`DemoCompanyShareholdersRepository` devuelve el ejemplo de la guía.

- **Lo que trae:** cada persona con `tipoDocumento`, `documento`, `nombre`, `apellido`,
  `tipoRelacion` y `porcentajeAccionario`, sin filtrar por relación (accionistas, presidente…).
  La fila muestra «{nombre} {apellido}», la cédula enmascarada (`V-12***678`; con menos de seis
  dígitos va completa, y el documento de una empresa vinculada también), la relación por
  `companyCargoName` y, si llega, la participación («25,5 %»). Hoy el SAREN nunca la manda.
- **404 `COMPANY_SHAREHOLDERS_NOT_FOUND`** no es un error: `CompanyShareholders.notInRegistry`, y
  la pestaña dice «La empresa no aparece en el SAREN», sin Reintentar. El otro 404
  (`TAXPAYER_NOT_FOUND`), el 503 del SAREN y el 500 del padrón muestran el texto del servicio con
  **Reintentar**.
- Cada pestaña carga lo suyo: un fallo del SAREN no tapa al representante, ni al revés.
- **Sigue faltando** (APLICACION-56): la participación, los beneficiarios finales, si la persona
  tiene cuenta en la app y la vigencia del poder. La pestaña Beneficiarios lo dice.

### Establecimientos reales (2026-11-15)

**Lista** (`EstablishmentsScreen`, `establishmentsProvider`). `ApiEstablishmentsRepository` lee
`addresses/me` y traduce los tipos de vía, edificación, local y sector con los mismos catálogos del
domicilio; la dirección es `FiscalAddress.oneLine`. Con `USE_FAKE_AUTH`,
`DemoEstablishmentsRepository` (la sede y la sucursal del prototipo, más las que se agreguen, en
memoria).

- **El padrón no guarda un nombre**: la `00` se llama «Sede principal» (etiqueta «Principal»), la `02`
  «Sucursal, {ciudad}» (etiqueta «Sucursal»), y otro tipo usa su descripción del padrón.
- **Lo que no trae, no se inventa**: se quitó la fila «Cartelera» de cada establecimiento. El detalle
  muestra dirección y tipo, más referencia, teléfono y correo si vienen.
- La sede va primero y el resto en el orden del padrón. Si falla un catálogo, se ofrece reintentar
  en vez de mostrar una dirección a medias. Se pide cada vez que se abre la pantalla.
- En Servicios de la empresa la fila «Establecimientos» (Sede y sucursales) se habilitó.

**Alta** (`NewBranchScreen`, `/empresa/establecimientos/nueva-sucursal`). Decisiones de Ezequiel
(2026-11-15), porque el endpoint no coincide con el `NuevoEstablecimiento` del diseño:

- **Sin tipo, nombre ni inicio de actividades**: el endpoint registra siempre una sucursal comercial
  y no guarda esos datos. Se agregan cuando backend los ofrezca.
- **Dirección por partes** con `FiscalAddressFields` (los mismos campos y catálogos del domicilio),
  porque el endpoint las exige todas; teléfono opcional con máscara de 11 dígitos.
- **El botón y el alta piden `MANAGE_COMPANY_DATA`** desde el 2026-11-26 (T1): sin el permiso
  «Agregar sucursal» no aparece y el alta muestra el motivo en vez del formulario. Antes lo veía
  cualquiera y el servidor respondía 403. Ver [Permisos por cargo](#permisos-por-cargo-t1-2026-11-26).
- «Continuar» pide confirmar en una hoja; al terminar, «Sucursal agregada» y la lista se vuelve a pedir.
  No hay «Por verificar»: se registra directo, sin aprobación.
- **Escritura sin reintento** (`RetryInterceptor.noRetryFlag`) y con `receiveTimeout` de 40 s: el
  servicio puede tardar 30 y el gateway corta a los 35. Sin respuesta, se avisa que pudo quedar
  registrada; el servidor rechaza una sucursal repetida (409), así que reintentar no la duplica.
- Un local «No aplica» viaja con `tipoLocal` `00` (confirmado por backend el 2026-11-15) y el nombre
  `NO APLICA`, porque el servidor exige nombre de local. Falta que backend diga qué nombre va con `00`.

### Historial de actividad real (2026-11-15)

`GET /api/taxpayers/companies/me/activity` (nota de backend en `docs/actividad-empresa-mobile.md`)
reemplaza la lista de demo de «Actividad y auditoría». `CompanyActivityApi` →
`CompanyActivityPageDto` → `ActivityPage` (`ApiCompanyActivityRepository`, 20 por página); con
`USE_FAKE_AUTH`, `DemoCompanyActivityRepository` devuelve el ejemplo de la guía.

- **Adaptado al diseño** (decisión de Ezequiel): el `ActividadLog` del diseño pide persona, rol,
  acción, módulo, fecha y resultado. Cada fila lleva quién actuó (`actor.displayName`, con un ícono
  por `actor.kind`), la acción (`action.label`, y en una solicitud de relación «: {persona},
  {cargo}») y «{módulo}, {fecha}». El `label` se muestra siempre, aunque sea «Acción no registrada en
  el catálogo».
- **`module` y `outcome` (T4, desde el 2026-12-07).** El módulo es `module.label`; si falta (una
  acción que el catálogo de tax-payer no conoce) se deduce de `action.code` con `activityModule`, la
  misma tabla de `ActivityModules` del servicio, y si tampoco se conoce queda solo la fecha. El
  resultado (`outcome.label`, hoy siempre «Completada») va en una etiqueta verde bajo el nombre,
  como el diseño (decisión de Ezequiel). Sigue sin el rol de quien actuó: backend lo tiene en
  `CARGO_ACTOR`, sin publicar.
- `occurredAt` es hora de Caracas sin zona: se formatea tal cual («15/11/2026, 10:12»), sin
  convertir.
- **«Cargar más»** pide la página siguiente con `nextCursor` (opaco) y la suma; si falla, se
  conserva lo cargado y un aviso dice el error. Sin `nextCursor` no aparece.
- `companyActivityProvider` observa la identidad y no es `keepAlive`. Un error de la primera página
  muestra el texto del servicio (el 403 dice que hay que entrar a la empresa) y «Reintentar».
- `CompanyWorkspace.activity` (la demo) queda sin uso en esta pantalla.

### Tareas reales de la empresa (2026-11-15)

`GET /api/taxpayers/companies/me/tasks` (guía de backend en `../docs/tareas-de-empresa.md`) trae
siempre dos elementos fijos, y no la lista por rol del diseño (firmar, pagar, preparar…). Desde el
2026-11-23 **la pantalla lleva solo lo real** (antes, el 2026-11-15, la lista del diseño iba simulada
debajo).

- `CompanyTasksApi` → `CompanyTasksDto` → `CompanyChecklist` (`ApiCompanyTasksRepository`); con
  `USE_FAKE_AUTH`, `DemoCompanyTasksRepository` devuelve el ejemplo de la guía (una persona, dos
  solicitudes). Se decide por `code`, no por la posición; un código desconocido se ignora.
- **`ADD_RELATED_PERSONS` en `PENDING`** es la primera fila de la lista: «Dos solicitudes de acceso
  por aprobar» (con letras, como el diseño del 12/11), o, sin solicitudes, «Suma a tu equipo», que
  explica que se la invita o que ella pide el acceso desde su cuenta (desde el 2026-11-18). Las dos
  abren Personas y accesos. En `DONE` no se muestra, y sin nada pendiente queda el vacío «Sin
  tareas pendientes».
- **`ADD_BRANCHES` es un botón** «Agregar sucursal» debajo de la lista, que abre el alta: la guía
  dice que es una acción que se ofrece, nunca una tarea pendiente.
- **Si la consulta falla, la sección no aparece** y queda el vacío: el 403 (rol 5 o funcionario;
  quien entra con `signin-switch` pasa como la cuenta de la empresa), el 404 (desde `4d1d4656`, solo
  una empresa que no existe en el padrón: `/tasks` copia sola a la base nueva las que solo están en
  el padrón) o un fallo de red. **El 409** «su RIF ya existe asociado a otro contribuyente» es un
  problema de datos y se muestra en un aviso rojo para que lo reporten, como pide backend; también
  una respuesta ilegible.
- `companyChecklistProvider` observa la identidad (se vuelve a pedir tras `signin-switch`), no es
  `keepAlive` (la respuesta es `no-store`) y **se invalida cuando se aprueba, rechaza o revoca** un
  acceso, como pide la guía.
- **Quedó fuera:** los pendientes por empresa del selector de perfiles: el endpoint es `/me` y
  obligaría a entrar a cada empresa. Desde el 2026-11-21 el selector no muestra nada (antes, «3
  tareas», «2 declaraciones» y «Cartelera al día» fijos).
- **El Inicio adelanta Mis tareas** (2026-11-21, diseño final): `CompanyTasksPreview` muestra las
  dos primeras filas de la misma lista —la tarea real de personas primero— con
  `CompanyTaskRow`/`CompanyPeopleTaskRow`, compartidas con Mis tareas. Cargando o con error no
  muestra nada (no afirma «Sin tareas pendientes» sin saberlo). Mis tareas lleva de bajada el nombre
  de quien entró (el origen del switch), sin rol.

### Expediente societario real (2026-11-17)

`GET /api/taxpayers/companies/me/corporate-record` (guía de backend en
`../docs/expediente-societario-mobile.md`) reemplaza la demo del expediente. `CorporateRecordApi` →
`CorporateRecordDto` → `CorporateRecord` (`ApiCorporateRecordRepository`); con `USE_FAKE_AUTH`,
`DemoCorporateRecordRepository` devuelve el ejemplo de la guía. La empresa sale del token: no hay RIF
en la ruta ni en la URL.

- **Solo «Datos SAREN», sin segmento.** El diseño del 12/11 ya había quitado los documentos (reunión
  del 05/11). Decisión de Ezequiel (2026-11-17): **se ocultan el historial y los recuadros de
  resumen** (RIF activo, solvencia), que no tienen endpoint, y **se quitan las filas que el servicio
  no da**: domicilio registral, capital social y pagado, y «Última actualización del SENIAT».
- **Filas:** denominación social, RIF (sin guiones, `formatRif`), tipo de sociedad, registro mercantil, tomo y
  número («12-A, número 34»), **fecha de inscripción** (el contrato la llama así; el diseño decía
  constitución), domicilio fiscal en una línea con el orden de `FiscalAddress.oneLine` (sin la
  referencia), actividad con su CIIU, ejercicio fiscal («1 de enero al 31 de diciembre»), **oficina
  SENIAT** (`adscriptionOffice`, nueva) y **capital suscrito**.
- **El capital va en bolívares** («Bs. 19.515,00»), por decisión de Ezequiel (2026-11-17), aunque la
  guía pide no asumir moneda. Una cadena que no es un número con punto decimal se muestra tal cual.
  Con `subscribedCapitalAvailable` en `false` dice «No disponible».
- **Un `null` no es un error:** cualquier fila sin dato dice «No disponible»; un texto en blanco del
  padrón cuenta como ausente. Un ejercicio con un mes que no existe tampoco se inventa.
- **Errores:** el 403 («ingrese a la empresa desde su cuenta») y el 404 de una sesión cambiada
  muestran el texto del servicio **sin «Reintentar»**, porque reintentar no los cambia; el 500 y la
  red muestran el texto genérico con «Reintentar».
- `corporateRecordProvider` observa la identidad (se vuelve a pedir tras `signin-switch`), no es
  `keepAlive` y no reintenta solo.
- La fila de Servicios se habilitó con «Datos del SAREN». Se borraron `CorporateFile`,
  `CorporateDocument`, `CorporateHistoryEntry` y el registro de demo.

## Modelo de datos

- `CompanyPermission` y `CompanyRole` — enums. El rol trae su conjunto de permisos y la persona que
  lo ejerce en la demo.
- `CompanyTask` — **escrita a mano** con `@immutable`: tiene un `Set<CompanyRole>`.
- `CompanyActivityEntry`, `PendingSignature`,
  `CompanyShareholder`, `CompanyRepresentative`, `Establishment` (desde el 2026-11-15 con id, nombre
  armado, tipo, dirección, referencia, teléfono y correo; ya no va en `CompanyWorkspace`),
  `CorporateRecord` (el expediente, ya con los textos armados) — freezed, ninguna con colecciones.
- `CompanyStructure`, `CompanyWorkspace` — escritas a mano, todas con colecciones.

### La trampa de freezed volvió a aparecer

`CompanyTask` se escribió primero con freezed. El analyzer no dijo nada —los `.freezed.dart` están
excluidos del análisis— y el fallo apareció al compilar los tests, como documenta la sección 7 de
CLAUDE.md. **Cualquier entity con `List` o `Set` va a mano.** Vale la pena revisarlo antes de escribir
la clase, no después.

## Estados

`companyWorkspaceProvider` es un `AsyncNotifier<CompanyWorkspace>` que observa
`activeProfileProvider`.

**Con perfil personal lanza**, en vez de devolver un estado vacío: llegar acá sin una empresa
seleccionada es un error de navegación, no un caso que la pantalla deba saber pintar. El mensaje
invita a cambiar de perfil, y hay test.

`selectRole` cambia el rol activo. **Es un recurso de demostración, no de producto**: en producción
el rol lo determina el backend a partir de quién inicia sesión y de los accesos que la empresa le
dio. Sin él no habría forma de recorrer las cuatro variantes de rol que la v10 §23 pide entregar. La
pantalla lo rotula como "Rol de demostración" y explica que en la app real lo asigna la empresa.

## Rutas

El menú de la empresa es la pestaña Servicios del shell cuando el perfil es una empresa; el resto
son pantallas empujadas:

| Ruta | Pantalla |
|---|---|
| `/home/servicios` | `CompanyMoreScreen` (con perfil de empresa) |
| `/empresa/tareas` | `CompanyTasksScreen` |
| `/empresa/actividad` | `CompanyActivityScreen` |
| `/empresa/personas` | `AuthorizedUsersScreen` |
| `/empresa/personas/invitar` | `InviteUserScreen`. Con el resultado en la misma pantalla. Sin entrada desde el 2026-11-17 |
| `/empresa/personas/:id` | `MemberDetailScreen`. La URL se arma con `memberPath` |
| `/empresa/vincular` | `LinkCompanyScreen` |
| `/empresa/estructura` | `CompanyStructureScreen` |
| `/empresa/expediente` | `CorporateFileScreen` |
| `/empresa/establecimientos` | `EstablishmentsScreen`, con «Agregar sucursal» |
| `/empresa/establecimientos/nueva-sucursal` | `NewBranchScreen` |

**Ninguna lleva el RIF en la URL.** La empresa que muestran es la del perfil activo; ponerlo como
parámetro permitiría abrir el expediente societario de una empresa ajena escribiendo la dirección.

### Rediseño v3 (fase 8, 2026-11-04)

- **`CompanyScaffold` va sobre `InternalScaffold`** y recibe la lista de hijos. Desde el 2026-11-21
  la bajada lleva solo la razón social: la persona y el rol eran de la demo y con sesión real decían
  «Administrador PJ Demo · Administrador empresarial». Vuelven cuando backend mande el rol (B-01 de
  `docs/diseno-21-11-analisis.md`).
- **Declaraciones y pagos siguen con los datos reales** de la fase 6B. No se portan borrador, nueva
  declaración ni autorizar pago, y se borró `CompanyPaymentsScreen`, sin llegada.
- **Accesos** (`companyAccessProvider`). Desde el 2026-11-09 los usuarios, las solicitudes, aprobar,
  rechazar y revocar son reales fuera de `USE_FAKE_AUTH` (ver «Personas y accesos reales»); con él
  siguen simulados, en memoria, y vuelven al inicial al cerrar sesión. Desde el 2026-11-18 las
  invitaciones también son reales (ver «Invitaciones reales»); «Cambiar rol» es real desde el 2026-11-26 (T1 MR 2). Qué acciones se ofrecen lo deciden los permisos de
  `GET /companies/me/session` desde el 2026-11-26 (ver [Permisos por cargo](#permisos-por-cargo-t1-2026-11-26));
  con `USE_FAKE_AUTH`, el rol simulado. Quien no administra nada ve únicamente su acceso, e Invitar
  le dice que no tiene permiso aunque llegue por enlace.
- **«Invitar usuario» estuvo deshabilitado del 2026-11-17 al 2026-11-18**, mientras backend no tenía
  invitaciones. Desde el 2026-11-18 el router vuelve a pasar `onInvite` y la sección «Invitaciones
  por aceptar» se ve (ver «Invitaciones reales»). El Centro de ayuda todavía no explica cómo invitar.
- Invitar, con `USE_FAKE_AUTH`, usa los casos del anexo C (`CompanyAccessDemo`) dentro del
  repositorio de demo.
- **Vincular otra empresa es real desde el 2026-11-18** (oculto del 2026-11-10 a esa fecha por
  simulado). `CompanyLinkRepository` (`ApiCompanyLinkRepository`; con `USE_FAKE_AUTH`,
  `DemoCompanyLinkRepository`):
  1. **RIF** J/G de 9 dígitos. «Verificar empresa» consulta `GET
     relationship-requests/me/company?rif=` (backend `5f2c6889`, punto 5.6, desde el 2026-11-19):
     valida la empresa igual que crear la solicitud. 409 «La empresa no está activada» (solo una
     empresa activada en la base nueva recibe solicitudes) ofrece, desde el 2026-11-23, **Activar
     esta empresa** con la sesión personal abierta (ver [Activar la empresa desde dentro de la
     app](onboarding.md#activar-la-empresa-desde-dentro-de-la-app-2026-11-23)); sin ese callback
     conserva el error en el campo, igual que el 404 «No encontramos esta empresa». El gateway la
     limita a 120 llamadas, porque revela la razón social.
  2. **«¿Es esta empresa?»**, con la razón social y el RIF (decisión de Ezequiel del 2026-11-19, que
     reemplaza la de no mostrarla). Lo que la persona ya tiene con ella sale de la misma respuesta:
     un cargo autorizado es «Ya tienes acceso» con **Ir a la empresa**, que entra con «Cambiando
     a…» (desde el 2026-11-22; antes decía «Volver»); una solicitud suya pendiente, «Ya tienes una
     solicitud pendiente»; una invitación de la empresa (`origin: COMPANY`) lleva a verla. Una
     relación abierta sin autorizar no es acceso: puede pedir.
  3. **Rol solicitado** (diseño del 21/11): tarjetas (`ChoiceRadioCard`) con el nombre y el
     resumen (`summary`) de cada cargo de `relationships/roles?purpose=REQUEST`, con el
     `default` elegido. Desde el 2026-11-26 (T1 MR 2) backend devuelve solo el **Autorizado**
     (06): llega elegido y basta con «Continuar». El 01 ya no se pide (400
     `RELATIONSHIP_ROLE_NOT_REQUESTABLE`). El subtítulo dice quién aprueba: el representante
     legal, un socio, el administrador o quien administra los accesos (T1, D1 y D10).
     El pedido de acceso del onboarding jurídico (`ApiCompanyAccessRepository.requestableRoles`)
     también pide `purpose=REQUEST`, y con un solo cargo lo deja elegido.
  4. **Confirmar**: Empresa, RIF, «Persona» con nombre y cédula enmascarada («Mariana Salas,
     V-12***678») y Rol solicitado. **Enviar** → `POST relationship-requests/me`. Enviada, queda en
     `pendingCompanyRequestsProvider` con su `requestId` (se puede cancelar). Ya pendiente, ya
     autorizado, empresa no activada o un fallo se quedan en la confirmación con su mensaje.
  5. **Resultado** «Autorización pendiente»: «Solicitud enviada», la Cédula enmascarada, el Estado
     como etiqueta ámbar y **Volver a Cambiar de perfil**, que lleva al Inicio con la hoja abierta
     (`_openProfileSheetAtHome` en el router).

  Volver desde el paso 1 lleva siempre a Perfil (DECISIONES §4), venga de donde venga.
  Se guardan todas las pendientes, una por empresa: enviar otra no reemplaza la anterior.
- **Los accesos van por empresa** (`companyAccessProvider(rif)`): un cambio de empresa no pasa por
  `unauthenticated`, así que un almacén por sesión cruzaba lo hecho en una empresa a otra.
  `companyScopeProvider` da el RIF activo.
- **«Abrir» de una tarea** sigue `DESTINO_MODULO` del diseño: Personas abre Personas y accesos,
  Cartelera la cartelera, y Declaraciones, Pagos y Retenciones el Estado de cuenta.
- **Facturación sigue oculta:** Establecimientos y Actividad no la muestran.

### Rediseño v3 (fase 5, 2026-11-04)

- **El rol es simulado y vive en `core/profile`** (`activeCompanyRoleProvider`). Arranca en
  administrador y vuelve a él al cambiar de perfil. Desde el 2026-12-07 solo cuenta con
  `USE_FAKE_AUTH`: arma la sesión de la demo y filtra sus tareas de ejemplo. Con sesión real todo
  sale de `/companies/me/session`. `CompanyRole` y
  `CompanyPermission` se movieron a `core/profile/company_role.dart`.
- **Servicios de la empresa se ve como el de la persona (2026-11-10).** Las dos pantallas dibujan con
  `ServicesMenu` (`core/widgets`) y solo cambian las filas: «Mi RIF y pagos» (Mi RIF, Estado de cuenta,
  Declaraciones), «Documentos» (Cartelera fiscal, Mi expediente), «Empresa» (Personas y
  accesos, Accionistas y beneficiarios, Establecimientos, Actividad y auditoría) y «Ayuda y
  comunicación» (Asesor tributario; oculta desde el 2026-11-17 con
  `CompanyMoreScreen.helpSectionEnabled`, ver [support.md](support.md)). **Desde el 2026-11-22**
  (diseño del 21/11): bajo «Servicios», quien entró y su rol en la empresa («Mariana Salas,
  accionista», sin %; el nombre de la cuenta de origen y el rol de `companyRoleLabel`; la cuenta de la
  empresa va sin bajada); las bajadas «Obligaciones declaradas y pagadas», «Actas y documentos del
  SAREN», «Usuarios autorizados y solicitudes» (ícono UserCog) y «Estructura de la empresa»
  (Briefcase); y «Mi expediente» en lugar de «Expediente societario», también como título de su
  pantalla. Sin backend, la fila se veía deshabilitada con
  «No disponible por ahora»; establecimientos y actividad se habilitaron el 2026-11-15 y el
  expediente el 2026-11-17, y hoy no queda ninguna así. Salieron Notificaciones (está
  la campana), Perfil y seguridad (pestaña Perfil) y Ayuda. No hay candados ni selector de rol: las
  filas se ven con cualquier rol.
- **«Mis tareas» son las ocho del prototipo**, filtradas por el rol y sin las de facturación.
  «Marcar como revisada» vive en la pantalla y se olvida al salir, como en el prototipo.

## Personas y accesos reales (2026-11-09)

Plan y decisiones en
[2026-11-09-company-relationships-design.md](../superpowers/specs/2026-11-09-company-relationships-design.md).
El cliente de la API vive en `lib/core/relationships/` (contrato en [backend-api.md](../backend-api.md)).
`CompanyPeopleRepository` (dominio) tiene una implementación real (`ApiCompanyPeopleRepository`) y una
de demo (`DemoCompanyPeopleRepository`, con `USE_FAKE_AUTH`); `companyAccessProvider` es ahora un
notifier asíncrono (sin reintento automático) que carga por ese repositorio.

**Quién administra.** Desde el 2026-11-26 cada acción pide su permiso de `/companies/me/session`
(ver [Permisos por cargo](#permisos-por-cargo-t1-2026-11-26)); `companyAccessAdminProvider` se borró. Quien
no administra nada ve «Vista de solo lectura», solo su fila en Usuarios y «Las aprueba la empresa» en
Solicitudes. Desde el 2026-11-23 los textos siguen el diseño del 21/11
(PJ-37 a PJ-45): «Sin solicitudes por revisar», la hoja de una invitación con «Invitación enviada»,
Estado «Pendiente de aceptación» y **Cerrar**, y los avisos al invitar. Historia: del 2026-11-10 al 2026-11-26
administró cualquiera que estuviera en la empresa (decisión de Ezequiel), porque el servidor
autorizaba con la cuenta de la empresa; antes, solo el cargo REPRESENTANTE LEGAL. El MR 1 de T1
cerró eso en el servidor, y la app lo sigue. Desde el 2026-12-07 también el acceso rápido del Inicio
(ver «Permisos por cargo»).

**Usuarios.** `GET companies/me/relationships`, **todas las relaciones vigentes**, aprobadas o del
padrón, porque todas entran a la empresa: todas salen «Activo». Una fila por persona, con sus cargos
juntos («Accionista, Directivo»), el nombre y la cédula enmascarada derivada del RIF (`V-11***111`).
Todo nombre de cargo que llega del backend (usuarios, solicitudes, cargos para invitar o pedir y
la estructura de la empresa) pasa por `companyCargoName`, la misma tabla de `companyRoleLabel`:
`SOCIO` es «Accionista» y `AUTORIZADO USO INTERNET` es «Autorizado», igual que en la persona
(hasta el 2026-12-07 la empresa decía «Socio»; QA, STAPPCONTR-2). Una
relación cuya persona llega sin RIF no se puede mostrar y se omite. «Usted» marca la fila de la cuenta
personal de origen. «Invitaciones por aceptar» e «Invitar usuario» son reales desde el 2026-11-18.

**Solicitudes.** `GET companies/me/relationship-requests?status=PENDING`; el contador de la pestaña es
la cantidad cargada. Fila con nombre, cédula, cargo, fecha de `requestedAt` y «Pendiente».
- **Aprobar** → confirmación del diseño → `approve` → aviso y recarga.
- **Rechazar** → confirmación con **«Motivo (opcional)»**, hasta 250 caracteres, como el diseño →
  `reject` → «Solicitud rechazada» y recarga. Desde el 2026-12-07 (backend `de8f67f87`) la API lo
  acepta vacío: en blanco se envía `{}`, sin `reason`. Antes era obligatorio.
- Un 409 o 404 (ya resuelta o cancelada por la persona) muestra el mensaje y recarga la lista.

**Revocar.** El detalle del miembro muestra identificación, cargos, fecha de vinculación y «Activo».
«Revocar acceso» abre la confirmación, sin motivo como el diseño (desde el 2026-12-07; antes era
obligatorio), y llama a `revoke`, sin cuerpo, por cada
solicitud `APPROVED` de la persona (`companies/me/relationship-requests?status=APPROVED`, ligada por
`relationId`). Reglas:
- Una relación del padrón no tiene solicitud aprobada y la API no la revoca: si la persona no tiene
  nada revocable, «Revocar acceso» queda deshabilitado con una alerta en el detalle que lo explica. Si
  tiene cargos de los dos tipos, el botón sigue activo, se revocan los aprobados y la nota al pie de la
  hoja de confirmación avisa que los cargos del padrón se mantienen.
- No se puede revocar a uno mismo ni al último representante legal (regla del diseño, contada sobre
  todas las relaciones vigentes). La API no lo controla. Cada caso tiene su alerta: en la fila propia
  «No puede revocar su propio acceso.», y en la del último representante «No puede revocar este acceso:
  la empresa quedaría sin representante legal.».
- **«Cambiar rol» es real desde el 2026-11-26** (T1 MR 2, `PATCH
  /companies/me/relationships/{personRif}` con `{relationCode?, accessAdmin?}`). Lo ofrece la ficha
  de cualquier miembro activo salvo uno mismo, a quien tiene `REVOKE_USERS`. La hoja trae
  «Administra los accesos» (la marca `accessAdmin`) y, si `CompanyMember.canChangeCargo` (una sola
  relación creada en la app, aunque tenga otras del padrón), los cargos de
  `relationships/roles?purpose=INVITE` con su resumen. Manda solo lo que cambió, confirma, recarga
  y avisa «Rol actualizado»; un rechazo (409 `ROLE_NOT_CHANGEABLE`, `ALREADY_AUTHORIZED`,
  `LAST_LEGAL_REPRESENTATIVE`) sale en rojo con el texto del servidor.
- **Límite conocido de «cargo cambiable»** (`canChangeCargo`, con el código en
  `changeableRoleCode`): la app lo deduce de «tiene exactamente una relación con solicitud o
  invitación aprobada», pero backend exige `RELACION_CREADA = 'S'`, que no viaja. Si la aprobación
  reactivó una relación del padrón con el mismo cargo, la app ofrece cambiar el cargo y el servidor
  responde 409 `RELATIONSHIP_MEMBER_ROLE_NOT_CHANGEABLE`, con su texto (pedido en
  `backend-pendientes.md`, 7.15). La hoja marca el cargo actual por código y no manda un cambio al
  mismo cargo.
- **Administrador de accesos.** `CompanyMember.administers` es «tiene el 01 o la marca» (la marca
  cuenta en cualquiera de sus relaciones). La fila y la ficha dicen «Administrador de accesos»
  junto a sus cargos. Para no dejar a la empresa sin administrador **solo cuenta el 01**
  (`isOnlyLegalRepresentative`, T1 D6): quitar la marca al único que la tiene no se bloquea.
- **Invitar como administrador es en dos pasos**: se invita con un cargo y, cuando la persona
  acepta, se le da la marca desde su ficha (Bruno `06-invitar-persona`).
- **Solicitudes e invitaciones de 01 anteriores al 26/11** (`roleCode == '01'`): solo Rechazar, con
  «El cargo de representante legal ya no se otorga desde la app: se registra en el SAREN.»
  (`RelationshipRoles`), en la bandeja y en Mis empresas. Aprobar o aceptar responde 409
  `RELATIONSHIP_ROLE_NOT_OFFERABLE`. La pantalla de invitación que abre un aviso no lo sabe (su
  ruta no trae el código) y muestra el 409 con el texto del servidor.

**Estados de carga y error.** Cargando muestra espera; un fallo muestra «No pudimos cargar los
accesos» con «Reintentar». `companyAccessProvider` vive toda la sesión (por RIF), así que **cada vez
que se entra a Usuarios autorizados se vuelve a leer** (`CompanyAccessNotifier.refresh`, desde el
`initState` de la pantalla) mientras se sigue viendo la lista anterior: una solicitud que llegó
después de la primera lectura aparece al volver a entrar. La primera entrada no lee dos veces. El RIF
de la familia solo separa la caché por empresa: `ApiCompanyPeopleRepository.load` no lo usa, la
empresa la pone el token de la sesión. Tras aprobar, rechazar o revocar se recarga siempre; si esa recarga falla se
ve el error y no la lista vieja, que ya no refleja al backend. Las hojas de confirmación remotas
(rechazar y revocar) no se cierran arrastrando ni tocando fuera, para no perder un motivo escrito ni
cortar una espera:
«Volver» las cierra. Los botones quedan deshabilitados mientras esperan, y un segundo toque se ignora.
El cierre de sesión limpia lo local y recrea el repositorio de demo.

**Demo.** Con `USE_FAKE_AUTH`, `CompanyAccessDemo` da los datos de siempre (los miembros de demo
también se pueden revocar) y aparece «Demo: restablecer los datos de prueba».

## Invitaciones reales (2026-11-18)

Backend publicó las invitaciones en `tax-payer/relaciones` (`juridica/06-invitar-persona`,
`07-cancelar-invitacion`; la persona responde con `natural/05-aceptar-invitacion` y
`06-rechazar-invitacion`, ver [profile.md](profile.md)). El 2026-11-18 las cuatro rutas respondían 401
sin token en dev.

| Método | Path | Para qué |
|---|---|---|
| `POST` | `/api/taxpayers/companies/me/relationship-requests` | Invitar: `{personRif, relationCode}` → 201 con la invitación (`origin: "COMPANY"`, `PENDING`) y el nombre de la persona |
| `POST` | `/api/taxpayers/companies/me/relationship-requests/{id}/cancel` | Retirar una invitación pendiente, sin cuerpo |

**Una sola lista.** Las invitaciones son filas de la misma tabla que las solicitudes y salen en la
misma bandeja (`?status=PENDING`); las distingue `origin` (`PERSON` o `COMPANY`). `load` las separa:
las de `COMPANY` van a «Invitaciones por aceptar» y no a Solicitudes, donde aprobarlas daría 409. Un
ambiente sin `origin` se lee como antes: todo es solicitud.

**Invitar usuario** (decisiones de Ezequiel, 2026-11-18):
- **Cargos de `relationships/roles?purpose=INVITE`** (`companyInvitableRolesProvider`): del 02 al
  09 desde el 2026-11-26 (T1 MR 2), con el `default` (el 06) propuesto y el resumen de cada uno en
  la hoja «Elige el cargo». El 01 ya no se ofrece (400 `RELATIONSHIP_ROLE_NOT_OFFERABLE`) y el
  administrador de accesos no es un cargo sino una marca que se da después (ver «Personas y
  accesos reales»). Del 2026-11-18 al 26 era el catálogo 01 a 09. Si no carga, «Reintentar».
- **Sin «Verificar usuario» ni mensaje**: no hay endpoint para consultar a la persona antes de invitar
  y la API no recibe mensaje. Cédula V/E de 6 a 8 dígitos, cargo y «Enviar invitación». El nombre
  aparece recién en «Invitación enviada», con lo que devuelve el 201.
- **Antes de enviar**, `CompanyAccess.checkInvite` revisa lo ya cargado, comparando por RIF (en los
  datos reales la cédula del miembro viene enmascarada): ya tiene acceso, ya invitada o con una
  solicitud pendiente se avisan sin llamar al backend. Si los accesos no cargan, se envía igual.
- **El RIF se arma en la app** con el dígito verificador (`personRifOf`, módulo 11 del SENIAT:
  `V-13854622` → `V-13854622-1`), porque la API lo pide completo.
- **Lo que responde el backend**: 404 `RELATIONSHIP_PERSON_NOT_FOUND` → «No encontramos una cuenta
  personal…» (no está en la base nueva o no completó su alta; no se distingue la activación
  pendiente); 409 `RELATIONSHIP_INVITATION_ALREADY_PENDING` → ya invitada (o ya lo pidió ella para ese
  cargo); 409 `RELATIONSHIP_INVITATION_ALREADY_AUTHORIZED` → ya tiene ese cargo. Otro error, en un aviso
  con su mensaje. Sin `code`, por estado y texto (`RelationshipErrors.inviteOutcomeOf`).
- **La persona no recibe aviso** (lo dice la API): la ve en Mis empresas al abrir la app. El texto de
  «Invitación enviada» lo dice así, no «recibirá un aviso» como el diseño.
- Quién invita: quien tiene `INVITE_USERS`, y cancela quien tiene `CANCEL_INVITATIONS` (2026-11-26,
  ver [Permisos por cargo](#permisos-por-cargo-t1-2026-11-26)).

**Cancelar invitación.** Confirmación remota (botones apagados mientras espera) → `cancel` → recarga
siempre. Si ya la respondió la persona (409/404) se avisa «La invitación ya no estaba pendiente».

**Demo.** El texto «Demo: 33333333…» solo existe con `AppConfig.useFakeAuth` (constante), que es
cuando se usa `DemoCompanyPeopleRepository`. Antes se mostraba siempre.

## Permisos por cargo (T1, 2026-11-26)

Guía de backend: `../docs/T1 Roles y permisos dentro de la empresa - solución (2026-11-26).md`. Tras
`signin-switch` el servidor autoriza cada acción con los cargos vigentes de la persona en la empresa
(MR 1 `be1171c2`…`a9489622` y el fix del 05 `5c375076`, en `develop` el 2026-11-26). La app los lee de
`GET /api/taxpayers/companies/me/session` (`lib/core/company_session/`): `role` es solo etiqueta,
`permissions` decide. Un permiso desconocido se ignora; el 403 `COMPANY_SESSION_MEMBERS_ONLY` (sin
cargo vigente) es una sesión sin permisos.

| Acción en la app | Permiso |
|---|---|
| Pestaña Solicitudes, Aprobar y Rechazar | `APPROVE_ACCESS_REQUESTS` (01, 02, 05, marca de administrador) |
| «Invitar usuario», «Invitaciones por aceptar» y la pantalla Invitar | `INVITE_USERS` |
| Cancelar una invitación | `CANCEL_INVITATIONS` |
| «Administrar acceso» en la ficha (revocar y cambiar rol) | `REVOKE_USERS` |
| «Agregar sucursal», el alta y Actualizar RIF con la sesión de una empresa | `MANAGE_COMPANY_DATA` |

- **Falla cerrado.** `companyCanProvider(acción)` es `false` mientras carga, con error o fuera de una
  empresa: un botón que termina en 403 es peor que no mostrarlo. Mientras carga, Usuarios
  autorizados, Invitar y el alta de sucursal muestran la carga (no «solo lectura», que sería falso
  para quien administra); Actualizar RIF no se bloquea mientras carga.
- **Un fallo no es falta de permiso.** Con `/session` caído se ve `CompanySessionUnavailable`
  («No pudimos revisar tus permisos en la empresa» con Reintentar, que hace `ref.invalidate`), no los
  textos de «tu cargo»; Actualizar RIF muestra su propio motivo con Reintentar.
- **Se pide una vez por empresa** (`keepAlive`) y se vuelve a leer al cambiar de empresa: observa
  `sessionTaxpayerProvider` y el perfil activo. Así no arranca sin permisos en cada pantalla.
- **Tareas.** «N solicitudes por aprobar» solo con `APPROVE_ACCESS_REQUESTS`, «Suma a tu equipo» con
  aprobar o invitar (`showsPeopleTaskFor`), y «Agregar sucursal» de Mis tareas con
  `MANAGE_COMPANY_DATA`: el backend las manda a cualquier cargo.
- **Acceso rápido del Inicio (2026-12-07).** «Personas y accesos» con aprobar o invitar, el mismo
  criterio que «Suma a tu equipo»; si no, la Cartelera fiscal. Falla cerrado: mientras carga la
  sesión, o si falla, se ve la Cartelera fiscal.
- **Ver a todos los usuarios** sigue siendo para quien administra algo (aprobar, invitar o revocar),
  aunque el servidor ya deja leer a cualquier cargo. El resto ve su fila y el aviso «Tu cargo en la
  empresa te permite consultar…».
- **La propia solicitud** (`AccessEntry.isOwn`, comparando el RIF del solicitante con el de origen) se
  ve, con «Es tu solicitud: la aprueba otra persona de la empresa.» y solo «Cerrar»: el servidor
  responde 409 `RELATIONSHIP_RESOLVE_OWN_REQUEST`.
- **Un rechazo del servidor sale en rojo**: «No se pudo completar» usaba el tono de éxito (reportado
  por backend en T1).
- **Con `USE_FAKE_AUTH`**, la sesión sale del rol simulado: un rol con `CompanyPermission.people`
  puede todo; el resto, solo descargar.
- **MR 2 integrado el 2026-11-26** (`3a58a78c` en `develop`): cargos por `purpose` con su resumen
  (`RoleOption`), la marca `accessAdmin`, el `PATCH` de cambio de rol y el 01 cerrado al pedir e
  invitar (ver «Personas y accesos reales»). **En dev todavía no**: el gateway no conocía el `PATCH`
  ese día, y sin la columna `ADMIN_ACCESOS` del DBA `/session` y las relaciones responden 500.

## Decisiones de diseño

**Cuenta de la propia empresa: la cabecera dice solo la razón social.** `CompanyWorkspace.isOwnAccount`
marca el espacio que se armó para la empresa de la sesión.

**El espacio de la empresa sale de la sesión, sin plantilla (2026-11-23).** `CompanyRepositoryImpl`
arma el `CompanyWorkspace` con la razón social y el RIF de la identidad y deja vacías las tareas por
rol, la actividad y la estructura, que tienen sus propios endpoints o ninguno. Otro RIF, o sin
identidad, es el error «No encontramos esa empresa entre tus perfiles», nunca la demo.


**Los permisos deciden qué se muestra, no qué se puede hacer.** La sección 5 de CLAUDE.md lo dice y
acá importa más que en ningún otro lado: esconder un botón es una comodidad de UX, y quien valida de
verdad que alguien pueda firmar una declaración es el backend. El dartdoc de `CompanyPermission` lo
deja escrito para que nadie lo confunda.

**Las tareas se filtran por rol en la entity, no en la vista.** Una tarea de facturación no le sirve
a la contadora, y mostrársela para que descubra que no puede hacer nada es peor que no mostrársela.
Hay un test que recorre los cuatro roles y verifica que ninguno vea una tarea ajena, y otro que
verifica que ninguna tarea quede invisible para los cuatro —una tarea que nadie ve no la resuelve
nadie—.

**`CompanyScaffold` centraliza el indicador de contexto.** La v10 exige que toda pantalla del espacio
empresarial diga desde qué empresa se está operando; con diecisiete pantallas, la que se escriba
apurada se lo saltea. Hay un test que lo verifica. El rol no va hasta que sea real (ver arriba).

**Actividad es simulada y Personas y accesos pasó a real el 2026-11-09 (fase 8).** Se habían quitado el 2026-10-26 porque
mostraban datos inventados como si fueran de la empresa, y el backend no tiene nada que leer: ni
operadores ni un registro de actividad. Volvieron con el rediseño y con los casos de prueba visibles
(ver `docs/redesign-v3-backend-gaps.md`); desde que backend publicó `tax-payer/relaciones`, «Personas y
accesos» lee y escribe contra la API (ver «Personas y accesos reales», más arriba). «Accionistas y
beneficiarios» (`/empresa/estructura`) es real desde el 2026-11-10, y desde el 2026-12-07 lee el SAREN
(ver «Accionistas del SAREN»).

**El calendario salió del espacio de empresa (2026-10-06).** Lo reemplazó el Calendario compartido
de [portfolio](portfolio.md), con cuadrícula mensual y las obligaciones de la Cartelera. Se borró la
agenda de eventos del workspace (`CompanyCalendarEvent`).

**Solicitar acceso exige un motivo.** Quien recibe la solicitud necesita saber para qué. El botón
queda deshabilitado hasta que haya texto.

**`AppTextField` ganó `maxLines`.** Dos pantallas necesitaban un área de texto y la regla 2 del design
system dice que la variante se agrega al componente. Solo la expone el constructor genérico: un
correo, una clave o un teléfono multilínea no existen.

## Fuera de alcance

- **El operador de facturación**: sigue oculto junto con la facturación.
- **Facturación empresarial completa**: sigue fuera del alcance acordado.
- **Fiscalización**: no se implementa (Ezequiel, 2026-11-04).
- **Autorizar un pago y firmar**: Firmas se borró el 2026-11-23 (PJ-30).
- **Declarar**: la app no presenta declaraciones. La demo de declaraciones de empresa
  (`CompanyFilingsScreen`, `CompanyFilingDetailScreen`, `CompanyFiling`) con "Nueva declaración" y
  "Firmar y presentar" se borró el 2026-10-25, y la consulta de declaraciones (feature
  `declarations`, `/empresa/declaraciones`) el 2026-11-21: el diseño final la quitó porque repetía
  Estado de cuenta y Cartelera fiscal.

## Tests

| Archivo | Qué cubre |
|---|---|
| `test/features/company/data/company_repository_impl_test.dart` | El RIF ajeno, la matriz de permisos de los cuatro roles, que las tareas se filtren bien y que ninguna quede huérfana, y los campos derivados —accionista sin onboarding, participación que suma 100%— |
| `test/features/company/presentation/company_screens_test.dart` | La estructura (personas del SAREN con su participación, representante, vacíos, empresa fuera del SAREN, fallo de cada pestaña con Reintentar), la etiqueta «Completada» de la actividad, el indicador de contexto en toda pantalla, el perfil personal que invita a cambiar, a dónde lleva cada tarea, las tareas por rol, el expediente real (filas, «No disponible», 403 sin «Reintentar», 500 con «Reintentar»), la tarea real arriba (plural, singular, sin solicitudes, `DONE`, error) y «Agregar sucursal» como botón, que el final de la lista quede sobre la barra de navegación de Android, y 320px con tipografía al 160% en todas |
| `test/features/company/presentation/company_people_screens_test.dart` | Anexo C de invitar, el único administrador, los permisos por rol y el detalle de cada acceso |
| `test/features/company/data/api_company_people_repository_test.dart` | Usuarios por persona con sus cargos, la cédula enmascarada, las solicitudes, aprobar, rechazar y revocar contra la fuente, y que sin id de solicitud no se escriba |
| `test/features/company/data/company_activity_repository_test.dart` | Persona y cargo en una solicitud, acción sin objetivo, actor desconocido, el `module` del servicio sobre el deducido y el respaldo sin él, `outcome`, módulo por código (con las invitaciones, el cambio de cargo y la salida), hora sin convertir, cursor vacío, `size` 20 con cursor, 403 y contrato roto |
| `test/features/company/data/company_shareholders_repository_test.dart` | El ejemplo de la guía con la cédula enmascarada, la participación, la empresa vinculada, la cédula corta, sin relación ni nombre, personas vacías y lo que no es objeto, el 404 del SAREN como `notInRegistry`, el otro 404, el 503, contrato roto y la demo |
| `test/features/company/data/company_tasks_repository_test.dart` | El ejemplo de la guía, `DONE`, decidir por `code` e ignorar lo desconocido, la respuesta vacía, 403, 404 y contrato roto |
| `test/features/company/data/corporate_record_repository_test.dart` | El ejemplo de la guía armado para mostrar, el capital en bolívares (y el que no se entiende, tal cual), sin capital de SAREN, grupos nulos, blancos del padrón, el domicilio sin partes vacías, tomo o número solos, el ejercicio de febrero y el mes que no existe, la actividad sin descripción, 403, 404, 500 y contrato roto |
| `test/features/company/presentation/corporate_record_provider_test.dart` | El expediente del repositorio, el error sin reintentos automáticos y «Reintentar» a mano |
| `test/features/company/data/establishments_repository_test.dart` | El nombre armado de la sede, la sucursal y otro tipo; los vacíos del padrón; la sede primero; lista vacía sin catálogos; error del padrón y de un catálogo; contrato roto; el cuerpo del alta con 40 s; 403, 409, 400, 503, 5xx y sin respuesta; `NO APLICA`; opcionales vacíos; la demo que suma lo agregado |
| `test/features/company/domain/role_option_test.dart` | El propuesto de backend o el primero, y la igualdad |
| `test/features/company/data/api_company_people_repository_test.dart` (T1 MR 2) | La marca en cualquiera de las relaciones, `canChangeCargo` (una de la app, dos, solo padrón), el `PATCH` con solo lo pedido, su 409 y sin RIF; `roleCode` en la solicitud; Invitar con `purpose=INVITE` |
| `test/features/company/presentation/company_people_screens_test.dart` (T1 MR 2) | La hoja «Cambiar rol» (marca, cargos solo si se puede, rechazo en rojo), la fila «Administrador de accesos», quitar la marca sin bloqueo, nadie cambia lo propio, los resúmenes en Invitar y el 01 antiguo solo rechazable |
| `test/features/company/presentation/link_company_screen_test.dart` (T1 MR 2) | El 06 elegido con su resumen y el envío; Reintentar si los cargos no cargan |
| `test/core/company_session/company_session_test.dart` | El ejemplo de Bruno del accionista, los siete permisos del 01, permisos desconocidos o basura, la sesión del rol simulado, el 403 sin cargo como sesión sin permisos, un fallo de red y un cuerpo que no es objeto |
| `test/core/company_session/company_session_providers_test.dart` | Sin red en el perfil personal, respuesta por acción, `false` mientras carga o con error, sin reintentos automáticos, y una lectura nueva al cambiar la identidad |
| `test/features/company/presentation/company_people_screens_test.dart` (T1) | Quien solo aprueba (lista y ficha), `/session` caído con su aviso y Reintentar, la carga en vez de «solo lectura», invitar sin cancelar, la propia solicitud y el aviso rojo de un rechazo |
| `test/core/router/profile_routes_test.dart` (T1) | Actualizar RIF bloqueado en una empresa sin `MANAGE_COMPANY_DATA` o con `/session` caído; abierto con el permiso y en el perfil personal |
| `test/features/company/presentation/new_branch_screen_test.dart` | Sin `MANAGE_COMPANY_DATA`, el motivo en vez del formulario; Dirección incompleta, teléfono a medias, confirmar, agregar y volver a pedir la lista, «Volver» sin agregar, y el rechazo del servicio en pantalla |
| `test/features/company/presentation/link_company_screen_test.dart` | Anexo C de vincular, la razón social en «¿Es esta empresa?», lo que dice la consulta de la empresa, la persona de origen y la solicitud que se reemplaza |
| `test/features/profile/presentation/profile_session_stores_test.dart` | Accesos por empresa, y que se limpien al cerrar sesión |
