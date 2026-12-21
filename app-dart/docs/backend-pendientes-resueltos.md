# Pendientes de backend resueltos (2026-11-15)

Respuesta a `backend-pendientes.md` (revisión del 2026-11-15, contra `develop` `814d750c`). Cubre solo los puntos
que se podían resolver sin una decisión de producto o de seguridad. Lo demás sigue abierto en ese documento.

**Estado de entrega.** Todos los cambios de este documento están fusionados en la rama de integración
`feat/integration-daniel` (último merge `c3803e70`). Esa rama todavía **no está en `develop` ni desplegada en dev**.
Cuando se despliegue, hay que probar cada punto en el ambiente antes de cerrarlo.

## Resumen

| Punto | Qué cambió | Rama | Commit | Acción de la app | Acción del DBA |
|---|---|---|---|---|---|
| 3.1 | La recuperación ya no borra la sesión antes de escribir la clave | `feat/integration-daniel--recovery-session-order` | `c6b3a7a5` | Reintentar con el mismo `sessionToken` | No |
| 4.1 | Tope de 25 s en la comprobación del correo contra el padrón | `feat/integration-daniel--otp-legacy-timeout` | `f9d53ba2` | Tiempo de espera del cliente de 30 s o más | **Sí**: crear dos índices |
| 4.3 / 5.5 | El 409 de identidad dice cuándo hay que repetir la captura | `feat/integration-daniel--onboarding-409-details` | `f78dec01` | Leer el campo `result` | No |
| 5.3 | `rif` y `username` en el 409 «ya completó» | — | — | Recuperar el usuario con el login o la recuperación | No |
| 1.4 / 8.3 | Campo `code` estable en los errores de auth-service | `feat/integration-daniel--error-codes` | `b04216b9` | Decidir por `code`, no por el texto | No |
| 7.10 | La API impide revocar al último representante legal y a uno mismo | `feat/integration-daniel--last-legal-rep-guard` y `feat/integration-daniel--fix-legal-rep-active` | `c7f22e23`, `d655f1ac` | Mantener el bloqueo en pantalla (ver detalle) | No |
| 10.9 | `tipoLocal` se valida contra el catálogo | `feat/integration-daniel--backend-pendientes-checks` | `8a9604c4` | Enviar `00` en lugar de `NO APLICA` | No |
| 9.2, 9.5, 10.10 | Investigación, sin cambios de código | — | — | Ver detalle | No |
| Cartelera | La sección `declaradas` pasa a llamarse `porPagar` | `feat/integration-daniel--cartelera-rename` | `22f506cc` | Leer `porPagar` | No |
| Cartelera y errores | `id`, `rif`, `faltantes` en el 422 y `code` en todos los errores de tax-account-service | `feat/integration-daniel--cartelera-improvements` | merge `5e925fdb` | Ver `cartelera-mobile.md` | No |
| Actividad | Historial de actividad de la empresa (`GET /api/taxpayers/companies/me/activity`) | `feat/integration-daniel--company-activity-audit` | merge `c3803e70` | Ver `actividad-empresa-mobile.md` | **Sí**: crear la tabla del historial |
| Tareas | `/tasks` ya no responde 404 para empresas que solo están en el padrón | `feat/integration-daniel--company-read-replication` | `4d1d4656` | Tratar el 404 como «no existe» y el 409 nuevo como error | No |

Todos los cambios se hicieron con TDD estricto y pasaron por una revisión independiente antes del commit. Las suites
completas quedaron en verde y sin pruebas omitidas: auth-service con entre 3361 y 3389 pruebas según la rama, y
tax-payer con entre 2789 y 2796. La documentación de Bruno se actualizó en el mismo commit que cada cambio.

## 3.1 Recuperar datos: la sesión sobrevive a un rechazo de la clave

`POST /api/recovery/password` mantiene el contrato: responde `200 {token}` con los mismos códigos y mensajes de error.

- **Qué cambia.** Si el padrón rechaza la clave con un 400, la sesión de recuperación **no se borra**. Por ejemplo:
  «La clave nueva no puede ser igual a la actual.» o «La nueva clave no debe ser igual a las 3 anteriores.»
- **Qué hace la app.** Conserva el mismo `sessionToken`, deja ingresar otra clave y repite la misma petición. La persona
  no rehace el captcha, el rostro ni los códigos.
- **Límite de intentos.** Hay como máximo 3 intentos fallidos en este paso, sumando contactos y claves rechazadas.
  Después del tercero la respuesta es 400 «La recuperación no es válida o ya venció. Comience de nuevo.» y hay que
  reiniciar el flujo.
- **Credenciales divergentes.** Un 500 por credenciales divergentes no permite reintento.
- **Fallo de comunicación.** Si la conexión falla y, al reenviar la misma clave, el padrón responde «igual a la actual»,
  esa clave ya quedó aplicada. La app puede mandar a la persona a iniciar sesión.

Orden nuevo: candado, contactos, clave, borrado de la sesión. Antes se borraba la sesión antes de escribir la clave.

Riesgo conocido: la escritura de la clave en el padrón no tiene tiempo máximo. Si tarda más de 60 s, que es lo que dura
el candado, otra petición con el mismo token podría tomar el turno.

## 4.1 Código por correo lento: tope de 25 s e índices para el DBA

Causa confirmada:

- La comprobación de disponibilidad del correo busca en `USUARIO_INTERNET` con `UPPER(EMAIL_PRINCIPAL_USUARIO_INTER) = ?
  OR UPPER(EMAIL_USUARIO_INTERNET) = ?`.
- `UPPER` impide usar el índice existente, y `EMAIL_USUARIO_INTERNET` no tiene índice. Se midió en unos 11,7 s.

Qué cambió:

- **Tope.** `POST /api/onboarding/contacts/otp` con canal `EMAIL` sigue lento mientras no existan los índices: tarda
  unos 12 s antes de enviar el correo. Ahora tiene un tope de **25 s** solo para esta consulta.
- **Respuesta al vencer el tope.** Si el padrón no contesta a tiempo, la API responde el 500 de base de datos que ya
  existía, sin campos ni códigos nuevos:
  `{"message": "Ha ocurrido un error, por favor inténtelo de nuevo más tarde.", "status": 500, "error": "Error interno del servidor", ...}`
- **Qué hace la app.** Trata ese 500 como cualquier error del servidor: muestra el mensaje y permite reintentar. Para
  este endpoint usa un tiempo de espera del cliente de **al menos 30 s**.
- **DBA.** La solución de fondo es el índice. El DBA debe ejecutar `docs/db/2026-11-15-usuario-internet-email-upper-idx.sql`
  en el padrón heredado. Son dos índices de función `UPPER(...)` sobre los correos de `USUARIO_INTERNET`, y con ellos la
  comprobación debería bajar a menos de un segundo.

## 4.3 / 5.5 Rostro que pide repetir la captura

Aplica a `POST /api/onboarding/process/identity` y `POST /api/onboarding/process/new-person/identity`.

- **Campo nuevo.** Cuando el proveedor cerró la verificación pidiendo una nueva captura, el 409 trae un campo `result`
  con `POOR_QUALITY` o `NOT_VERIFIABLE`:
  `{"message":"Aún no ha completado la verificación de identidad.","status":409,"error":"Conflicto","code":"ONBOARDING_IDENTITY_IN_PROGRESS","timestamp":"...","result":"POOR_QUALITY"}`
  El campo `code` viene en todos los errores de auth-service (ver 1.4 / 8.3).
- **Sin `result`.** El 409 significa lo de siempre (en curso o sin iniciar) y su cuerpo no cambió.
- **Qué hace la app.** Si llega `result`, pide de inmediato que se repita la captura, por ejemplo con mejor luz, en lugar
  de esperar 30 s. Un valor desconocido se trata como «en curso».
- La recuperación de cuenta no cambió.

## 5.3 RIF y usuario tras un cierre perdido: no se implementó

El pedido parte de un supuesto que no se cumple:

- Al completar, la fila pasa a `ONBOARDED` y el token se borra.
- Un reintento con el token ya consumido recibe **400 «onboarding.session.invalid»**, no el 409 «ya completó».
- El servidor no tiene forma de comprobar que quien reintenta es quien completó. Devolver el RIF y el usuario en ese
  caso permitiría obtener datos de otra persona.

**Qué hace la app:** para recuperar el usuario, enviar a la persona al inicio de sesión o a la recuperación. Resolverlo
del lado del servidor exige guardar una prueba de posesión después del onboarding, y eso es una decisión de modelo de
datos y de producto.

## 1.4 / 8.3 Código estable en los errores de auth-service

**Qué cambia.** El cuerpo de error de auth-service agrega el campo `code`: un string en inglés, en `UPPER_SNAKE`, que no
cambia entre versiones. El status y el `message` no cambian. Ejemplo:

```json
{"message":"Clave incorrecta, verifique e intente de nuevo.","status":400,"error":"Solicitud incorrecta","code":"USER_INCORRECT_PASSWORD","timestamp":"..."}
```

**Códigos de `signin`:**

| Código | Status |
|---|---|
| `USER_INCORRECT_PASSWORD` (también para usuario inexistente, para no revelar si la cuenta existe) | 400 |
| `DOCUMENT_INVALID` | 400 |
| `USER_ACCOUNT_TYPE_NOT_ENABLED` | **403**, no 400 como decía el documento |
| `INVALID_CAPTCHA` / `INVALID_TOKEN` | 400 |
| `USER_NOT_FOUND` | 404 |
| `SESSION_ALREADY_ACTIVE` | 409 |
| `TOO_MANY_ATTEMPTS` | 429 |
| `SESSION_STORE_UNAVAILABLE` | 503 |
| `REQUEST_VALIDATION_FAILED` / `REQUEST_FIELD_INVALID` | 400 |

**Códigos del cambio de contacto** (la tabla completa está en la carpeta de Bruno `cambio-de-contacto`):

| Código | Status |
|---|---|
| `CONTACT_CHANGE_OTP_INVALID`, `CONTACT_CHANGE_OTP_EXPIRED`, `CONTACT_CHANGE_OTP_MISMATCH`, `CONTACT_CHANGE_OTP_REQUIRED`, `CONTACT_CHANGE_OTP_MALFORMED` | 400 |
| `CONTACT_CHANGE_ALREADY_LINKED` | 409 en las escrituras, 400 en `/otp` |
| `CONTACT_CHANGE_COOLDOWN` | 409 (conserva `retryAvailableAt`) |
| `CONTACT_CHANGE_OTP_ATTEMPTS_EXHAUSTED`, `OTP_TOO_MANY_REQUESTS` | 429 |
| `OTP_TOO_SOON` | 429 en `/otp` |

**Qué hace la app:** decidir por `code` y dejar de comparar frases en `contact_change_rejections.dart`. El 401, que tiene
formato problem+json, no trae `code`.

El campo viene en **todas** las respuestas de error de auth-service. Los ejemplos de Bruno de otros endpoints, como
onboarding o recuperación, todavía no lo muestran.

## 7.10 Revocar relaciones: reglas en el servidor

`POST /api/taxpayers/companies/me/relationship-requests/{requestId}/revoke` valida ahora dos reglas que la app ya
aplicaba en pantalla:

1. **Último representante legal.** Revocar al último representante legal vigente de la empresa responde 409: «No puede
   revocar al único representante legal vigente de la empresa. Apruebe antes a otro representante legal.» El
   representante legal es el **cargo 01**; el 05 es administrador.
2. **La propia relación.** Revocar la relación propia responde 409: «No puede revocar su propia relación con la empresa.»
   Por ahora **solo se detecta con el token de representante legal (rol 2)**. Con la sesión de `signin/switch` todavía
   no se detecta, porque tax-payer no lee el claim `origen`. Eso lo corrige el cambio «Actividad y auditoría», y a partir
   de ahí la regla aplica sin tocar nada más. **Mientras tanto, la app mantiene su bloqueo en pantalla.**

La respuesta 200 no cambia. Los 409 se distinguen por el `message`, igual que el 409 de transición inválida.

**Corrección del 409 «único representante legal» (merge `2c41e3a6`).** La primera versión de la regla 1 solo contaba
como vigentes a los representantes legales aprobados desde la app. Los que vienen del padrón o del onboarding jurídico
quedaban fuera, porque por defecto tienen `AUTORIZADO = 'N'`. Por eso podía responder un 409 aunque la empresa tuviera
otros representantes.

Ahora el 409 cuenta a **todos los representantes legales (cargo 01) con la relación abierta**, incluidos los del padrón
y los del onboarding jurídico que nunca pasaron por una solicitud. Hay dos casos que siguen sin contar:

- un representante cuya solicitud fue revocada y nadie volvió a aprobar;
- una segunda relación de la misma persona.

El status, el cuerpo y el mensaje del 409 no cambian, y no hay campos ni códigos nuevos. **La app no necesita
cambios:** algunas revocaciones que antes daban 409 ahora responden 200.

## 10.9 Alta de sucursal: `tipoLocal` es un código

`POST /api/taxpayers/companies/me/branches`:

- **Qué es `tipoLocal`.** Es un código del catálogo de tipos de local (`GET /api/v1/catalogos/tipos-local`; hoy `01`
  apartamento, `02` local y `03` oficina), no un texto.
- **Cuando no aplica.** Se envía `"tipoLocal": "00"` y se mantiene un nombre en `nombreLocal`, por ejemplo
  `"NO APLICA"`, porque `nombreLocal` sigue siendo obligatorio. Con `00` el tipo se guarda vacío y la respuesta 201 no
  incluye `tipoLocal`.
- **Cualquier otro valor.** Por ejemplo `"NO APLICA"` en `tipoLocal`, o un código con espacios. Responde **400** y no
  se registra nada:
  `{"message": "El tipo de local no es valido. Indique un codigo del catalogo de tipos de local, o 00 si no aplica.", "status": 400, "error": "Solicitud incorrecta", ...}`
  Antes, ese mismo envío fallaba con un 500 `database.error`. El mensaje va sin tildes, igual que los demás mensajes de
  sucursales del módulo.

**Qué hace la app:** reemplazar `"NO APLICA"` por `"00"` en `tipoLocal`.

## Cartelera: `declaradas` pasa a llamarse `porPagar`

En `GET /api/obligaciones/cartelera` la sección `declaradas` se llama ahora **`porPagar`**. Esa sección nunca fueron
declaraciones presentadas: son obligaciones **sin pagar**, próximas o vencidas.

- **Contenido.** Trae los mismos elementos, los mismos campos y en el mismo orden: `impuesto`, `nombre`, `periodo`,
  `porcion`, `fechaVencimiento`, `diasRestantes`, `estado`, `prioridad` y `montoEstimado`.
- **Lo que no cambia.** `cubiertoHasta`, `pagadas` y los códigos de error.
- **Estados.** `estado` vale `PROXIMA` (con `prioridad` `ALTA`, `MEDIA` o `BAJA`) o `VENCIDA` (con `prioridad` `null`).
- **Monto.** `montoEstimado` es `null` si la obligación todavía no se declaró.

Ejemplo:

```json
{"cubiertoHasta":"2027-01-15","porPagar":[{"impuesto":"30","estado":"PROXIMA","prioridad":"ALTA","montoEstimado":null}],"pagadas":[]}
```

**Qué hace la app:** leer `porPagar`, porque la clave `declaradas` ya no existe. El título sugerido es «Por pagar»,
con etiquetas según `estado`.

Otros datos de la cartelera que conviene saber:

- La ventana es de 30 días: vencimientos entre hoy menos 30 y hoy más 30, y pagos de los últimos 30 días.
- La respuesta es la misma para persona y para empresa.
- `nombre` viene tal cual de la tabla de impuestos del padrón (por ejemplo «30-IMPUESTO AL VALOR AGREGADO»). La app puede
  armar el título a partir del código, como hace en el Calendario.
- `cubiertoHasta` indica hasta qué fecha está cargado el calendario. No es una fecha de cumplimiento del contribuyente.
- Las filas pagadas con `origen` `DECLARACION` no traen `monto` ni `porcion`. Una declaración pagada aparece como su
  fila `PAGO`, que sí trae el monto.

**Actualización (merge `5e925fdb`).** La respuesta ya trae el RIF (`rif`) y un `id` en cada fila. El 422 trae la lista
`faltantes`, y todos los errores de tax-account-service traen `code`. El detalle está en `cartelera-mobile.md`.

## 404 de `GET /api/taxpayers/companies/me/tasks` (resuelto, merge `c20445ad`)

**Causa.** Cuando alguien entra a una empresa con `signin/switch`, la empresa no se copia a la base nueva. `/tasks`
respondía 404 «El contribuyente solicitado no existe en nuestra Base de Datos.» para las empresas que solo existen en el
padrón: las creadas en el sistema viejo que nunca pasaron por el onboarding jurídico ni recibieron una solicitud de
relación.

**Qué cambió.** `/tasks` ya no responde 404 para esas empresas.

- **Primera llamada.** Copia la empresa a la base nueva y responde 200 con el cuerpo de siempre. Por eso puede tardar un
  poco más. Las siguientes llamadas no copian nada.
- **Cuándo sí responde 404.** Solo si la empresa no existe en el padrón.
- **409 nuevo.** Si el RIF de la empresa ya está asociado a otro contribuyente en la base nueva, responde:
  `{"message":"No se pudo preparar el expediente de la empresa porque su RIF ya existe asociado a otro contribuyente. Comuniquese con el administrador del sistema.","status":409,"error":"Conflicto"}`
  Es un problema de datos, y la app debe mostrarlo como un error para reportar.

Las demás lecturas de `/companies/me/**` no daban 404: las listas responden vacías y aprobar, rechazar o revocar
responden el 404 propio de la solicitud.

**Qué hace la app:** tratar el 404 como «la empresa no existe» y mostrar el 409 como error.

## Aclaraciones sobre los comentarios de la app

- **No es cierto que cualquiera en la empresa pueda aprobar solicitudes.** Aprobar, rechazar, revocar y ver `/tasks`
  usan la misma regla. Lo que pasa es que el token de `signin/switch` lleva el rol de la **cuenta de la empresa**, no el
  cargo de la persona. Por eso cualquiera que entra con `switch` pasa las dos validaciones. El 403 solo aparece con
  tokens de rol 5 o de funcionario.
- **Los mensajes del backend se mantienen en «usted».** Es una decisión vigente, y la guía pide mostrarlos tal cual.
- **Las tareas son de la empresa, no por rol.** El endpoint devuelve las mismas dos tareas para todos. Las tareas por rol
  del diseño no están planificadas por ahora.
- **No existen invitaciones de la empresa a una persona.** El flujo es que la persona pide acceso y la empresa aprueba.
  Mientras tanto, la tarea `ADD_RELATED_PERSONS` puede quedar pendiente sin que la empresa pueda hacer nada al respecto.

## Investigaciones (sin cambios de código)

- **9.2. ¿La misma obligación aparece como `PAGO` y como `DECLARACION`?** Funciona según el diseño: un `PAGO` oculta la
  `DECLARACION` del mismo impuesto y período (`ReglasCartelera.java:168-176`). Las dos filas de IVA del ejemplo eran
  impuestos distintos (30 y 35) o períodos distintos (202608 y 202609). No hay duplicado.
- **9.5. Filas sin id.** Solo las obligaciones pagadas tienen un identificador estable: `ID_COMPROMISO_PAGO`, que se
  consulta pero no se expone. Las declaradas no tienen fila propia, y su clave es impuesto, período y porción. Exponer un
  id para abrir el detalle es un cambio aparte.
- **10.10. ¿La sucursal nueva sale enseguida en `addresses/me`?** Sí. `addresses/me` lee `DIRECCION_CONTRIBUYENTE` del
  padrón, que el alta ya dejó confirmada. La única excepción es un 500 con la compensación fallida.

## Hallazgos que quedan abiertos

- **`signin/switch` deja entrar con relaciones revocadas.** Solo mira que la relación esté abierta. Una relación del
  padrón que la empresa revocó desde la app queda abierta con `AUTORIZADO = 'N'`, y la persona sigue pudiendo entrar. Es
  una brecha de permisos distinta, relacionada con el punto 3 del flujo 7.
- **El cargo de la persona no viaja en el token.** El token de `signin/switch` lleva el rol de la cuenta de la empresa.
  El cargo real (01 a 09) ya está disponible al hacer el `switch` y se puede agregar al token, pero para que sirva
  tax-payer tiene que usarlo al autorizar. Eso es el punto 7.2 y se resuelve en un cambio aparte.
- **Otros códigos de sucursal sin validar.** `tipoVialidad`, `tipoEdificacion` y `tipoSector` tienen el mismo problema
  que tenía `tipoLocal`: un valor fuera del catálogo termina en un 500. No se tocaron.
- **`code` en Bruno.** Faltan los ejemplos con `code` en los errores de los demás endpoints de auth-service.
- **5.3** necesita una decisión de producto. Ver arriba.
