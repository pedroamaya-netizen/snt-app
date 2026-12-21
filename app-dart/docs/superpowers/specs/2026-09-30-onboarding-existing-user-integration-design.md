# Onboarding · Persona natural · "Ya tengo usuario SENIAT" — integración con backend

Fecha: 2026-09-30 · Estado: borrador para revisión

## Objetivo

Que el camino "Ya tengo usuario SENIAT" deje de ser una maqueta en los puntos que el backend ya
soporta: identidad desde la sesión, búsqueda en el padrón por RIF, prueba de vida con la cédula del
usuario, domicilio fiscal con los catálogos reales, y reingreso con huella. El envío del domicilio
queda preparado detrás de un repositorio, con una implementación demo, hasta que backend indique el
endpoint.

**Fuera de alcance:** el camino "soy nuevo" (no cambia, salvo por las pantallas compartidas: ver
§ 6), la integración de correo/teléfono por código, la copia de cédula, la foto facial y el cambio
de contraseña (el paso 8 queda tal cual).

## 1. Lo verificado contra dev (2026-09-30)

Con el usuario de prueba `vriverov`, sólo lecturas:

| Llamada | Resultado |
|---|---|
| `POST /api/auth/signin` | 200. El JWT trae `userRif`, `personalidad`, nombre, apellido y correo |
| `GET /api/v1/inscripciones/busqueda?rifPrevio=V178555509` | `{"puedeInscribir":false,"yaInscrito":true,"contribuyenteId":32436195,"yaPreinscrito":false}` |
| `GET /api/taxpayers/profile/me` | 200, con `fiscalAddress` actual (lectura) |
| `GET /api/v1/catalogos/*` | 200 sin token. Cascada DC → Libertador → 22 parroquias → Caracas `001` |
| `GET /api/v1/catalogos/zonas-postales?estado=01` | 25 zonas. **Ignora municipio y parroquia**: filtra sólo por estado |

Consecuencias de diseño:

- **Un usuario con cuenta está inscrito, no preinscrito.** No hay `expedienteId`, así que
  `POST /api/v1/inscripciones/{id}/direcciones` no aplica. tax-payer no tiene ninguna ruta que
  escriba el domicilio del contribuyente definitivo. El envío espera el endpoint que indique backend.
- **El `contribuyenteId` no se usa como `{id}` de inscripciones.** Son identificadores de tablas
  distintas; uno que coincidiera escribiría en el expediente temporal de otra persona.
- **El código postal depende del estado**, no de la parroquia: es lo que el backend ofrece.
- **`tipos-local` no publica "No aplica"** (`00`), y el padrón lo usa —el usuario de prueba lo
  tiene—. Se agrega como opción local del selector.

## 2. Flujo resultante

| # | Pantalla | Qué cambia |
|---|---|---|
| — | Login del flujo | Nada |
| — | Búsqueda de cuenta | Tras `profile/me`, llama `busqueda?rifPrevio=<rif>` y guarda el resultado |
| — | Checklist | Nada |
| 1 | Identidad | Nada |
| 2 | Prueba de vida | Nada: ya usa la cédula del perfil de la sesión |
| 3–4 | Correo y teléfono | Nada en pantalla. Los valores quedan en el estado y viajan en el envío |
| 5–6 | Copia de cédula, foto facial | Nada (demo) |
| 7 | Domicilio | **Se salta el mapa**: de la foto facial se entra directo al formulario. Formulario nuevo con catálogos |
| 7 | Revisión del domicilio | Igual que hoy (firma y QR incluidos). "Confirmar" ejecuta el envío |
| 7 | Comprobante | El número de solicitud es el `id` que devuelve el envío |
| — | Resumen | "Editar domicilio" abre el formulario, no el mapa |
| 8 | Contraseña | Nada |
| 9 | Biometría | Al activarla, guarda la sesión para el reingreso con huella |
| — | "Tu cuenta está actualizada" | Se quita "Ver mi perfil" y la pantalla vacía que abría |

`AddressPickerScreen`, `SimulatedMap` y `AddressListItem` se **ocultan**: salen del recorrido y del
router, pero los archivos se conservan para cuando se retome el mapa.

## 3. Datos (capa `data` / `domain`)

Todo dentro de `features/onboarding`: hoy nadie más consume catálogos ni la búsqueda, y la regla
del proyecto es promover a `core/` recién con el segundo uso.

### 3.1 Catálogos — `GET /api/v1/catalogos/{tipo}`

- `CatalogApi` (retrofit): un método por catálogo usado, con sus parámetros obligatorios.
- `CatalogEntryDto { codigo, descripcion, terminal }` → entity `CatalogOption { code, label }`.
- `AddressCatalogRepository` con: `states()`, `municipalities(state)`, `parishes(state,
  municipality)`, `cities(state, municipality, parish)`, `postalZones(state)`, `roadTypes()`,
  `buildingTypes()`, `premisesTypes()` (agrega "No aplica" `00`), `sectorTypes()`.
- El repositorio cachea cada consulta en memoria (y descarta las fallidas), así volver al
  formulario no repite la lista de estados. El formulario recibe el repositorio por constructor y
  lleva el estado de cada selector él mismo: no hay `FutureProvider` por consulta, y por eso el
  reintento automático de Riverpod 3 no entra en juego. El reintento es un botón.

### 3.2 Búsqueda en el padrón — `GET /api/v1/inscripciones/busqueda?rifPrevio=`

- `PreregistrationSearchDto` refleja el JSON tal cual (`puedeInscribir`, `yaInscrito`,
  `contribuyenteId`, `yaPreinscrito`, `expedienteId`, `expedienteUrl`, `situacionExpediente`).
- Entity sellada `RegistryStatus`: `registered(taxpayerId)`, `preregistered(fileId, situation)`,
  `notFound`.
- Si llegan `yaInscrito` y `yaPreinscrito` juntos (el backend lo admite), gana `preregistered`
  porque es el único que trae un expediente donde escribir.
- El RIF sale del perfil que la pantalla de búsqueda ya pidió (`profile/me`).

### 3.3 Domicilio fiscal

`FiscalAddress` se rehace con la forma del contrato de direcciones:

| Campo | Tipo | Obligatorio |
|---|---|---|
| `state`, `municipality`, `parish`, `city` | `CatalogOption?` | sí |
| `postalZone` | `CatalogOption?` | sí |
| `sectorType` + `sectorName` | opción + texto | sí, los dos |
| `roadType` + `roadName` | opción + texto | sí, los dos |
| `buildingType` + `buildingName` | opción + texto | sí, los dos |
| `premisesType` + `premisesName` | opción + texto | sí; con "No aplica" el nombre se oculta |
| `floor`, `reference` | texto | no |

El campo "Teléfono del inmueble" se elimina del formulario: el teléfono que viaja es el del paso 4.

### 3.4 Envío del domicilio

- `FiscalAddressRepository.submit(FiscalAddressUpdate)` → `Result<String>` con el número de
  solicitud. `FiscalAddressUpdate` = domicilio + correo (paso 3) + teléfono (paso 4) + el
  `RegistryStatus` de la búsqueda.
- **Implementación demo** mientras no haya endpoint: espera un momento y devuelve un número de
  solicitud de demo. Se marca como tal en el código y en el doc de la feature. No hay DTO de envío
  todavía: el contrato no se deduce; se escribe cuando backend lo publique.

## 4. Presentación

### 4.1 Formulario de domicilio

- Todos los selectores arrancan en `null`, con un texto guía ("Selecciona un estado").
- **Cascada:** elegir estado carga municipios y zonas postales; elegir municipio carga
  parroquias; elegir parroquia carga ciudades. Cambiar un nivel **vacía todos los que dependen de
  él**: dejar una parroquia de otro municipio mandaría una dirección incoherente que el backend no
  rechaza (lo admite `AddressRules`).
- Un selector cuyo padre no está elegido se muestra deshabilitado, no vacío.
- Cada selector tiene su propio estado de carga y error con "Reintentar"; un catálogo caído no
  bloquea el resto del formulario.
- La validación al tocar "Revisar y confirmar" marca cada obligatorio faltante.
- La cinta de contexto superior deja de mostrar la dirección elegida en el mapa (ya no hay mapa).

### 4.2 Estado del flujo (`OnboardingData` / `Onboarding`)

- Nuevo `registryStatus` (§ 3.2) y `addressRequestNumber` (§ 3.4).
- `confirmAddress` pasa a ser asíncrono: llama al repositorio y sólo marca `addressConfirmed` con un
  `Success`. Mientras envía, la revisión deshabilita "Confirmar" y muestra progreso; un `Error`
  queda en pantalla con opción de reintentar.
- `selectLocation` / `clearLocation` / `registeredFiscalAddress` dejan de usarse en el camino real.

### 4.3 Biometría (paso 9)

- Hoy el paso sólo guarda un flag. Al activarla con una **sesión real** abierta, el router copia el
  JWT de la sesión al `BiometricSessionStore` y guarda el usuario recordado. Así el login principal
  ofrece "Entrar con huella" en el próximo ingreso.
- Límite conocido y documentado: **el JWT dura 24 h y no hay refresh token**. Pasado ese plazo la
  huella falla con 401, el bundle se borra solo y se pide usuario, clave y captcha. Que dure más
  depende de backend (refresh token o registro de dispositivo).
- En el camino "soy nuevo" no hay sesión real en ese punto, así que no se guarda nada.

## 5. Errores

- Todo fallo de red llega como `Failure` por `ErrorInterceptor`; ninguna pantalla mira códigos.
- Búsqueda fallida: la pantalla de búsqueda de cuenta muestra el error y su botón de reintento, igual
  que hoy con `profile/me`. Sin RIF en el perfil: mensaje explicativo y no se avanza.
- `puedeInscribir` (cuenta sin RIF en el padrón) se guarda como `notFound` y **no bloquea** el
  flujo mientras el destino del envío no esté definido. Se revisa al conectar el envío.

## 6. Impacto en el camino "soy nuevo"

Comparte las pantallas del paso 7. Recibe el formulario nuevo con catálogos y también se salta el
mapa; su envío sigue siendo demo y no hace búsqueda en el padrón. Es la única forma de no duplicar el
formulario.

## 7. Pruebas

- Mapeo DTO → entity de catálogos y búsqueda (incluido el caso `yaInscrito` + `yaPreinscrito`).
- Repositorio de catálogos: "No aplica" en tipos de local; un `DioException` sale como `Failure`.
- Notifier: búsqueda guardada; `confirmAddress` sólo confirma con `Success`; reintento tras `Error`.
- Formulario (widget, repositorio mockeado): selectores en `null`; cambiar estado vacía municipio,
  parroquia, ciudad y zona postal; obligatorios marcados; tipografía 1.6 y 320 px.
- Router: la foto facial lleva al formulario; "Editar domicilio" del resumen también; la pantalla
  final no tiene "Ver mi perfil".
- Biometría: activarla con sesión real guarda el token; sin sesión real no guarda nada.
- Se actualizan los tests existentes que asumían el mapa y el catálogo local.

## 8. Fases

1. **Datos:** catálogos y búsqueda (API, DTO, entities, repositorios, providers, tests de mapeo).
2. **Búsqueda en el login del flujo:** `registryStatus` en el estado y en la pantalla de búsqueda.
3. **Formulario de domicilio:** `FiscalAddress` nuevo, cascada, validaciones, salto del mapa,
   revisión y resumen adaptados.
4. **Envío y comprobante:** repositorio con implementación demo, confirmación asíncrona, número de
   solicitud.
5. **Biometría y pantalla final.**
6. **Documentación** (`docs/features/onboarding.md`, `docs/backend-api.md`, README) y `make ci`.

Cada fase cierra con `make gen`, `make analyze` y `make test` corridos y su salida real.

## 9. Pendiente de terceros

- **Backend:** endpoint para actualizar el domicilio fiscal del contribuyente inscrito, con su
  contrato y el valor que espera para "No aplica" en el local.
- **Backend:** refresh token, si se quiere que la huella sirva más de 24 h.
