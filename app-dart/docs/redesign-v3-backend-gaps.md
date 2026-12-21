# Rediseño v3: lo que falta en el backend

Pedido completo para backend: lo que el diseño v3 pide y el backend todavía no da, y cada lugar donde
la app se aparta del diseño por eso. Las tablas van por fase; el resumen las agrupa por servicio.

Spec: [`docs/superpowers/specs/2026-11-03-redesign-v3-design.md`](superpowers/specs/2026-11-03-redesign-v3-design.md).

El estado de lo pendiente se lleva en [backend-pendientes.md](backend-pendientes.md).

## Resumen por servicio

| Servicio | Qué se pide |
|---|---|
| Autenticación | Ingreso por cédula o RIF, sin captcha salvo riesgo; cuenta bloqueada; cambio de clave con la clave actual; reglas de clave unificadas; `signup` con el RIF como usuario y que devuelva la sesión |
| Identidad y padrón | Datos biográficos del SAIME completos; adjuntar y validar fotos; OCR de la cédula; fecha de la última verificación; domicilio corto; reanudar un trámite |
| Empresas | Invitaciones; buscar por RIF; cambiar el cargo; rol real dentro de la empresa; datos societarios; estado de la empresa; recaudos. Las solicitudes de acceso y los accesos por empresa ya están integrados (2026-11-09); lo que pide backend de ellos está en el flujo 7 de `backend-pendientes.md` |
| Trabajo de la empresa | Tareas por rol; firmar y presentar; historial de actividad; resumen por empresa |
| Inicio y avisos | Avisos del día por persona, empresa y rol; Centro de avisos con fecha y lectura; estado del RIF explícito |
| Cartelera y documentos | Requerimientos por grupo; certificado de cumplimiento; wallet fiscal; verificación de documentos por QR; fechas y situación de los compromisos; recordatorios |
| Perfil | 2FA; sesiones por dispositivo; código al cambiar correo o teléfono; otras direcciones; foto; identidad y completitud en `profile/me`; conteo de empresas |
| Atención | Consultas ciudadanas; orientación o asesor; chat de soporte; reportes con su caso; citas en oficinas; teléfono y correo reales |

**Antes de publicar** hay cuatro simulados que una persona real no debería ver: las cédulas y los RIF de
prueba, la invitación simulada, el chat con una asesora que no existe y el texto de ejemplo de los
términos.

## Ayuda (fase 10, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Reportar un problema, discrepancia o corrección | Simulado: no se guarda y el caso `SNT-2026-004512` es fijo | Crear el reporte y devolver su caso |
| Chat con un asesor | Tres respuestas preparadas, a nombre de una asesora que no existe. Una dice que revisó la cuenta | Un canal de soporte real, o quitar el chat antes de publicar |
| Citas en oficinas | Simuladas: oficinas fijas, días hábiles calculados y comprobante `CITA-2026-018734` | Oficinas, disponibilidad y agendar |
| Certificado de cumplimiento | Pantalla simulada, con número fijo y un enlace que nadie verifica. Ningún perfil llega al 100 %, así que no se abre | Emitir el certificado y verificarlo |
| Términos y privacidad | Texto de ejemplo del prototipo | El texto aprobado por legal |
| Teléfono y correo de soporte | Se copia `0800-SENIAT-1`, sin confirmar. No hay fila de correo | El número y el correo reales. Llamar o escribir desde la app pide aprobar `url_launcher` |
| Facturación | Oculta tras `FACTURACION`. La pantalla es de demostración | Todo, cuando se retome |
| Facturación: detalle del documento (B5, 2026-11-16) | «Descargar» ofrece el PDF (lo arma la app desde el 19-11; el core no genera PDF) y el XML firmado del core. «Reenviar al cliente» (botón «Más acciones» desde el 07/12) solo muestra el aviso: no hay endpoint | Un endpoint para reenviar el documento al receptor |

## Acceso (fase 1, 2026-11-03)

| Qué pide el diseño | Qué hace hoy la app | Qué necesita backend |
|---|---|---|
| Ingresar con el RIF (V o E y 9 dígitos) | Igual al diseño desde el 2026-11-06. Se manda como `V123456789`, y backend lo pasa a minúsculas. Desde el 2026-11-10 el campo acepta también el usuario del portal, como el acceso de empresa: con alguna letra va tal cual. Es provisional | Desplegar en dev `feat/signin-rif`, ya en `develop` |
| Login sin código de verificación | Muestra el captcha debajo de la contraseña | Quitar el captcha de `signin`, o pedirlo solo ante riesgo (varios intentos fallidos) |
| «Olvidó su contraseña» sin captcha (reunión del 05/11) | Muestra el captcha en la identificación | Quitar `captchaToken` de `password-recovery/identify`, o pedirlo solo ante riesgo |
| Cualquier carácter especial en la clave (`. @ # * …`) | Desde el 2026-12-14 solo `_ * - +`, como el portal fiscal (lo pidió QA), con la fila «Solo letras sin acento, números y _ * - +» | `PasswordPolicy` acepta cualquier símbolo ASCII (`b0b7beae`), pero el portal no. Se vuelve al diseño si el portal acepta lo mismo |
| «También se lo recordamos en el correo» con el RIF como usuario | Se muestra solo si el padrón tiene correo | El aviso manda `username`, que en cuentas viejas es el del portal. Confirmar la plantilla y que el emisor esté configurado en cada ambiente |
| Ingresar con el RIF tras cambiar la clave | La app ya envía el RIF y `channel: MOBILE` | Desplegar en dev `feat/signin-rif`, fusionada en `develop` el 2026-11-06 |
| «Cuenta bloqueada» con desbloqueo por correo o teléfono | Real desde el 2026-11-26: el 423 `USER_ACCOUNT_LOCKED` de `signin` muestra «Cuenta bloqueada temporalmente» con cuenta regresiva sobre el formulario, sin «Desbloquear» | El desbloqueo por correo o teléfono: el bloqueo de 5 minutos no tiene (B-29) |
| «Olvidó su contraseña» con dos preguntas secretas | No las muestra: backend las quitó el 2026-10-28 | Nada, salvo que se quieran de vuelta |
| Captcha también en el paso de la clave nueva | Solo en el primer paso, como pide el backend | Nada |
| Clave de 8 a 14 caracteres, con mayúscula, minúscula, número y símbolo | Muestra la lista del diseño con las reglas de cada endpoint: recuperación de 8 a 16 (`StrongPasswordRule`), portal de 8 a 10 (`PortalPasswordRule`) | Unificar las reglas de clave en alta, recuperación y cambio |
| El código se verifica al completar los 6 dígitos | Igual, en las recuperaciones | Nada |
| «Su usuario es su RIF» en la clave nueva | Muestra el usuario del portal cuando el flujo lo conoce | Llega con el login por cédula o RIF |

## Recuperar mis datos (2026-11-06, integrado el 2026-11-09)

Backend entregó `/api/recovery/*` (carpeta `recuperacion-con-identidad` de la colección Bruno) y la
app lo usa fuera de `USE_FAKE_AUTH` y del modo empresa: abrir con captcha, rostro con la referencia,
identidad, códigos al correo y al teléfono, y un cierre que guarda los contactos, fija la clave y
devuelve la sesión. Contrato y diferencias con la reactivación en `docs/features/recovery.md`.

Queda simulado:

| Paso del diseño | Qué hace hoy la app | Qué falta |
|---|---|---|
| «Generar un reclamo» desde el fallo del rostro | Abre Reportar, que ya es simulado | Un reclamo sin sesión (`sessionToken` o cédula, motivo y detalle → número de caso) |
| Modo empresa (casos 2222 y 4444) | `SimulatedAccountRecoveryRepository`: contactos de demo, código `123456`, no guarda nada y vuelve al login de la empresa | Que abrir acepte el `legalSessionToken` en vez del captcha |

## Reactivar cuenta: «Ya tenía usuario del SENIAT» (2026-11-06)

SeniatApp 2 cambió este camino: ya no hay login con el usuario y la clave viejos (`ob-ex-login`).
«Ya tenía usuario del SENIAT» abre el recorrido de «Recuperar mis datos» en modo `reactivar`, y el
usuario pasa a ser el RIF. Lo pendiente es lo de la sección anterior, más:

| Qué pide el diseño | Qué hace hoy la app | Qué necesita backend |
|---|---|---|
| Terminar con la cuenta lista, sin otro onboarding | Nada se escribe. Con la cuenta real, al iniciar sesión el claim `onboarding` seguiría pendiente y la app abriría «Actualización de datos» | Que la recuperación deje la verificación hecha y la sesión salga sin onboarding pendiente |
| «Su usuario pasa a ser su RIF» | Muestra el RIF como usuario | Confirmar que `signin` con el RIF y la clave nueva entra a una cuenta vieja del portal |
| Domicilio de una cuenta que no lo tiene | Simulado | Crear la fila fiscal si no existe (ya pedido en la fase 3) |
| Cédula sin cuenta | «No encontramos su cuenta», con salida a «Soy nuevo». El diseño no trae ese caso | Una respuesta distinguible en `data-recovery/identity` |
| «Ir al inicio» entra a la app | Vuelve al login con el RIF escrito | La sesión de `data-recovery/password` |

## Registro de persona natural: «Soy nuevo» (SeniatApp 2, 2026-11-06)

SeniatApp 2 (`pn-nueva.tsx`) deja el registro en seis pasos, más una pantalla «Antes de empezar»:

1. cédula, con OCR o escrita, y captcha;
2. rostro con el SAIME;
3. correo;
4. teléfono;
5. domicilio;
6. revisión y clave.

Después vienen la biometría, «Su cuenta está lista» y el permiso de notificaciones. Quita las fotos de la
cédula y del rostro, y el login después de crear la clave. Reemplaza a la sección siguiente, que es la
versión del 03/11.

Backend lo está armando con este orden (Ezequiel, 2026-11-06):

- La cédula y el captcha se verifican en `identification`.
- Ese captcha habilita todos los OTP.
- Después de los OTP se abre el expediente, que guarda el domicilio.
- La clave cierra el expediente.

**La app ya llama a este contrato** (Ezequiel, 2026-11-06: «las pantallas iguales al diseño, con los
endpoints que expliqué, aunque den error ahora»). Mientras backend no lo publique, en dev falla en el paso 1:
una cédula sin cuenta llega sin `sessionToken`. Una con cuenta sí se reconoce con la respuesta de hoy
(`registered` o el bloque `taxpayer`). Para recorrerlo entero está `USE_FAKE_AUTH: true`, que solo existe en
dev.

Las rutas y los nombres de los campos son una propuesta de la app. Todas las rutas son públicas, sin JWT;
la puerta es el `sessionToken` del paso 1.

| # | Propuesta | Recibe | Devuelve | Para qué y reglas |
|---|---|---|---|---|
| 1 | `POST /api/onboarding/identification` (cambio) | `captchaToken`, `identificationCode` (`CI`), `identificationSerial` (`V-12345678`) | `status`: `NEW`, `IN_PROGRESS` o `REGISTERED`. Salvo `REGISTERED`, también `sessionToken`, `expiresAt` y `nextStep` | **Consume el captcha**, con tope por cédula e IP. Abre la inscripción o retoma la que había: une los actuales `identification` y `POST onboarding/session`. `REGISTERED` (tiene RIF o usuario) no lleva token: la app ofrece la reactivación. `nextStep` dice dónde retomar: `SAIME`, `CONFIRM_EMAIL`, `CONFIRM_PHONE`, `ADDRESS` o `PASSWORD` |
| 2 | `POST /api/saime/verifications` (cambio) | Lo de hoy, más el `sessionToken` | Lo de hoy | Exigir el token del paso 1. Hoy solo pide la firma HMAC: sin esto, el captcha se salta |
| 3 | `POST /api/onboarding/identity` (nuevo) | `sessionToken`, `verificationCode` | `biographicData` con la misma forma que la verificación del SAIME (`firstName`, `secondName`, `firstSurname`, `secondSurname`, `gender`, `birthDate`, `civilState`) y el `rif` que tendrá la cuenta. «Cree su clave» lo muestra como usuario antes del cierre | El servidor comprueba que la verificación está aprobada y es de esa cédula, y la ata a la inscripción. Rechaza aquí, con un código, la cédula `E` y a quien no cumpla la edad, para no gastarle un SMS. Si faltan datos, la app muestra «Confirme sus datos» y los manda en el paso 5 |
| 4 | `/api/onboarding/contacts/availability`, `/otp` y `/otp/validate` (ya existen) | El `sessionToken` del paso 1 | Lo de hoy, con `nextStep` | Exigir el paso 3 hecho. **Con el expediente abierto, validar un contacto nuevo lo reemplaza en el expediente**: es la corrección desde la revisión |
| 5 | `POST /api/v1/inscripciones` (cambio) | `sessionToken` y los datos que el SAIME no trajo | `id` | Va después de validar el teléfono. Exigir los dos contactos confirmados. Repetirlo devuelve el mismo `id`, sin abrir otro. Alternativa: que lo abra el servidor al validar el teléfono y lo devuelva en la respuesta |
| 6 | `POST /api/v1/inscripciones/{id}/direcciones` y `PUT …/direcciones/{direccionId}` (ya existen) | `?sessionToken=` y el domicilio | `{id}`, el `direccionId` | **Exigir el `sessionToken`**: hoy basta conocer el `id` para escribir en un expediente ajeno. El `PUT` es la corrección desde la revisión |
| 7 | `POST /api/v1/inscripciones/{id}/cierre-natural` (cambio) | `sessionToken`, `password`, `passwordConfirmation` | Lo de hoy (`rif`, `status: COMPLETED`) más `accessToken` y, si existe, `refreshToken` | En una llamada: declarar ISLR, revisar la completitud (si falta algo, un error con las reglas), asignar el RIF y crear el usuario con el RIF y la regla de clave unificada. También dejar el onboarding completo, mandar el aviso al correo y **devolver la sesión** con `channel: MOBILE`. Si se repite tras un corte, devuelve el mismo RIF. Reemplaza al `signup` en este flujo |
| 8 | Reclamo sin sesión (nuevo) | `sessionToken` o cédula, motivo y detalle | Número de caso | «Generar un reclamo» desde el fallo del rostro. Puede ser el mismo del paso 6 de «Recuperar mis datos» |

Con la sesión del paso 7 ya funcionan sin endpoints nuevos la biometría, el alta de notificaciones y el
Inicio.

También hace falta:

- Un error distinguible para cada caso:
  - token vencido;
  - captcha inválido;
  - intentos agotados;
  - código errado, con los intentos que quedan;
  - contacto en uso;
  - cédula `E` o edad;
  - SAIME no aprobado;
  - expediente incompleto.
- **Que una cédula no rebote entre flujos.** `REGISTERED` manda a la reactivación, y la reactivación manda
  una cédula sin cuenta a «Soy nuevo». Hay que decidir cuál atiende a quien tiene RIF pero nunca tuvo
  usuario del portal.
- Definir el domicilio: el corto del diseño o los 14 campos de `RN-DIR-04`.

| Paso del diseño | Qué hace hoy la app |
|---|---|
| Cédula con OCR y captcha | Llama a `identification` con el captcha. Una cédula sin cuenta falla hasta que backend publique el paso 1 |
| Cédula ya registrada | «Usted ya tiene una cuenta», con «Reactivar mi cuenta» |
| Rostro | Prueba de vida real con el SAIME y luego `onboarding/identity`, que todavía no existe |
| «Confirme sus datos» | Solo si el servidor no trae nombres, fecha y sexo. El diseño no la tiene |
| Correo y teléfono | Los OTP de hoy, con el token del paso 1. Al validar el teléfono se abre el expediente |
| Domicilio | `POST direcciones` la primera vez, `PUT` al corregirlo desde la revisión, con `?sessionToken=` |
| Revisión | Corrige las tres filas. Un contacto corregido no se reescribe en el expediente: lo pide el paso 4 |
| Clave | `cierre-natural` con la clave. Con la sesión entra directo; sin ella, ofrece el login con el RIF escrito |
| Biometría, «Su cuenta está lista» e Inicio | Con la sesión del cierre, como el diseño |
| «Generar un reclamo» | Abre Reportar, que ya es simulado |

## Persona natural nueva (fase 2, 2026-11-03)

> **Reemplazada** por la sección anterior (SeniatApp 2). Queda como registro de lo que la app hacía con
> el contrato viejo.

| Qué pide el diseño | Qué hace hoy la app | Qué necesita backend |
|---|---|---|
| La cédula sin captcha | Captcha en el paso 1 | Quitar el captcha de `onboarding/session` o pedirlo solo ante riesgo |
| Prueba de vida dentro de la app, con el óvalo y el sello | La cámara la dibuja el SDK de BCS a pantalla completa. El sello va después, en la app | Nada de backend; depende del SDK |
| Empezar la prueba de vida sin casilla | Se conserva la casilla de consentimiento antes de «Empezar» | Confirmar con legal si el consentimiento explícito puede quitarse |
| «Validación asistida» tras un fallo del SAIME | No se muestra: la validación es solo con el SAIME (Ezequiel, 2026-11-03) | Nada |
| Cédula `E` | Solo `V`; la `E` ve un aviso | Inscripción en línea de extranjeros |
| Sin «Confirme sus datos» | Aparece cuando el SAIME no trae nombres, fecha y sexo (en dev, siempre) | Que la transacción del SAIME traiga los datos biográficos completos |
| Fotos de la cédula y del rostro al expediente | Se toman con la cámara o la galería, pero no se envían; la revisión es simulada | Un endpoint para adjuntarlas al expediente y validarlas |
| Domicilio con estado, municipio, parroquia, código postal, calle y edificio | Los 14 campos de `RN-DIR-04` | Aceptar el domicilio corto del diseño, o confirmar que se quedan los 14 |
| Sin espera entre la revisión y la clave | «Creando su cuenta…», de hasta 30 s (apertura, domicilio, ISLR, completitud y cierre) | Una sola llamada de alta, o un cierre más rápido |
| La clave sola; «Su usuario es su RIF» | Se piden nombre de usuario, pregunta y respuesta de seguridad y captcha. El correo alternativo viaja igual al principal | Un `signup` con el RIF como usuario, sin pregunta ni captcha, y el alternativo opcional |
| Clave de 8 a 14 con mayúscula, número y símbolo | Las del padrón: de 8 a 10, minúsculas y números | Unificar las reglas (ya figura en Acceso) |
| «Le enviamos un aviso de seguridad a su correo» al crear la clave | «Ahora inicie sesión con su usuario.» | Confirmar si `signup` manda ese correo |
| Sin login después de crear la clave | «Inicie sesión», con el usuario fijo, la clave y otro captcha | Que `signup` devuelva la sesión |
| «Cuenta creada» con el RIF como usuario | Muestra el usuario elegido | Llega con el ingreso por RIF |
| Seis tipos de aviso en el consentimiento de notificaciones | Las cinco categorías que existen; falta «Encuestas y consultas públicas» | Agregar esa categoría, si se quiere |

## Persona existente (fase 3, 2026-11-03)

| Qué pide el diseño | Qué hace hoy la app | Qué necesita backend |
|---|---|---|
| Login y «Su cédula asociada» sin captcha | Captcha en el login y en la identidad, porque `signin` y `onboarding/session` lo exigen | Quitarlo o pedirlo solo ante riesgo (ya figura en Acceso) |
| Ingresar con el RIF | El campo es el del diseño, con el puente del usuario del portal | Llega con el ingreso por cédula o RIF (ya figura en Acceso) |
| «Cuenta bloqueada temporalmente» | Real desde el 2026-11-26 con el 423 de `signin`, con cuenta regresiva | Nada más que el desbloqueo (ya figura en Acceso) |
| «Validada con el SAIME el 28/07/2026» | «Validada con el SAIME», sin fecha | La fecha de la última verificación en `identification` o en la sesión |
| «Clave actual», nueva y repetición en el mismo paso, con el aviso «Clave actualizada» | Abre el flujo por código de «Olvidé mi contraseña», sin clave actual | Un cambio de clave con la sesión que pida la clave actual, si se quiere como en el diseño |
| «Le enviamos un aviso de seguridad a su correo» | No se promete | Confirmar si el cambio de clave manda ese correo |
| «Cambiar la clave cierra las sesiones en otros dispositivos» | **Cierto desde el 2026-11-26** para `PUT /api/user/password`: cierra las sesiones de los otros canales y deja la actual (`../docs/sessions-devices-mobile.md`, §6). La recuperación de clave no cambió | Confirmar si `password-recovery/password` también cierra las demás |
| Fotos de la cédula y del rostro al expediente | Se toman, no se envían; la revisión es simulada | Un endpoint para adjuntarlas (ya figura en la fase 2) |
| Domicilio con 6 campos | Los 14 campos de `RN-DIR-04`, precargados del padrón | Aceptar el domicilio corto (ya figura en la fase 2) |
| «Reportar discrepancia» | Simulada: da un número de caso y no se guarda | Un endpoint para reportarla |
| «Su usuario para ingresar» con el RIF | Muestra el usuario de la cuenta | Llega con el ingreso por RIF |
| Registrar el domicilio de quien ya existe en el padrón y no lo tiene | Revisado en `origin/develop` el 2026-11-04. «Soy nuevo» crea con `POST inscripciones/{id}/direcciones` y «Ya tengo usuario» actualiza con `PUT addresses/me`. El padrón definitivo no tiene ningún endpoint para crear: `PUT` usa `p_actualiza_direccion_c`, y sin fila fiscal responde 404. La persona ve «No encontramos su domicilio fiscal…» y no puede terminar el onboarding obligatorio. Nadie lo ha probado contra dev | Un `POST /api/taxpayers/addresses/me`, o que el `PUT` cree la fila si no existe. El mismo 404 afecta a `PATCH phones/me`. Con eso, la app crea o actualiza según lo que traiga `GET addresses/me` |
| «Su avance se guarda y puede seguir después» | Lo escrito queda en la ficha, pero fotos y recorrido viven en memoria | Reanudar el trámite desde el backend |

## Acceso y activación de empresas (fase 4, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Vínculo de una persona con una empresa | **Integrado el 2026-11-09** con `relationships/me` y `relationship-requests/me`. Las cédulas de prueba del anexo C solo existen con `USE_FAKE_AUTH` | Nada para la decisión de después del login. Antes del login, que `identification-company` devuelva las vinculadas (flujo 7, punto 1) |
| Solicitar acceso, con rol, aprobación y rechazo | **Integrado el 2026-11-09**: `POST relationship-requests/me` con los cargos 01 a 09 de `relationships/roles`; aprobar, rechazar y revocar en «Personas y accesos». El simulado queda solo con `USE_FAKE_AUTH` | Que la aprobación dependa del cargo de quien la hace, y las notificaciones (flujo 7, puntos 2 y 8) |
| Saber quién no pertenece a la empresa en el camino A | `join-person` no valida la lista, pero la app ya no lo llama sin la relación aprobada (`authorized: true`). Antes del login se decide con las personas de SAREN | Un rechazo distinguible en `join-person` y que no vincule sin aprobación (flujo 7, punto 3) |
| Rol de la persona en la empresa | En la solicitud previa se pide uno de los nueve cargos del backend. En la revisión sigue fijo en «Autorizado» | El rol real |
| `identification-company` con el RIF como usuario | El campo acepta el RIF y, como puente, el usuario del portal escrito a mano | Confirmar que acepta el RIF. Luego se quita el puente |
| «Cree su clave personal» | Ya no se usa en el camino A: 22222222 va por «Recuperar mis datos» (SeniatApp 2) | Definir si existe una cuenta vinculada sin clave |
| Recaudos del resumen | No se muestran: la app no carga esos documentos | La carga de documentos |
| «Expediente enviado a revisión» | No se muestra: el backend no lo dice | Ese dato al activar |
| Fecha de activación | Sale del dispositivo | La fecha del servidor |
| Quitar las cédulas de prueba | **Resuelto el 2026-11-09**: 11111111 a 66666666 van a estados simulados solo con `USE_FAKE_AUTH`; fuera de él son cédulas cualesquiera | Nada |

## «La empresa ya tiene usuario» en SeniatApp 2 (2026-11-06)

Plan en `docs/superpowers/plans/2026-11-06-seniatapp2-existing-company.md`.

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Saber antes del login si una cédula tiene cuenta y si su onboarding está pendiente | `onboarding/identification` responde 404 igual a una cédula sin cuenta que a una que no pasó el SAIME. Por eso una cédula real inicia sesión antes y, si la sesión trae el onboarding pendiente, va a «Recuperar mis datos» en modo empresa | Una consulta que, con la empresa ya identificada (`legalSessionToken`), diga si la cédula tiene cuenta, si está vinculada y si su onboarding está pendiente. Así 2222 y 4444 reales no tendrían que iniciar sesión, como en el diseño |
| «Recuperar mis datos» en modo empresa | Sin captcha: la empresa ya se identificó con su usuario y su clave. Sigue simulado aunque `/api/recovery` ya existe | Que `/api/recovery/open` acepte el `legalSessionToken` en vez del captcha (punto 2 del flujo 3 de `backend-pendientes.md`): el cierre ya devuelve la sesión |
| La cédula de prueba en el SAIME | 22222222 y 44444444 no llaman al SAIME: el rostro se da por validado y sus datos son los de la demo (`CompanyAccessDemoSource.people`) | Quitarlas al integrar, como las demás cédulas de prueba |
| «Recupere la clave de la empresa» | Real con `password-recovery`, que atiende personas jurídicas. Lleva el captcha que el diseño no trae. Desde el 2026-12-04 la clave nueva va sin razón social ni RIF: `fullName` siempre llega `null` (recuperación sin enumeración) | Nada |
| Razón social en la solicitud | Sale de `identification-company`; la solicitud es real desde el 2026-11-09 | Nada |

## Inicios, perfiles, roles y tareas (fase 5, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Rol de la persona en la empresa | **Integrado** (T1, 2026-11-26): `/companies/me/session` decide Personas y accesos, Mis tareas y, desde el 2026-12-07, el acceso rápido del Inicio. `activeCompanyRoleProvider` queda solo para `USE_FAKE_AUTH` | — |
| Avisos del carrusel («De interés», «Tu empresa hoy») | **Integrado el 2026-11-15** con `GET /api/home/carousel`: la app pinta solo lo que manda backend, con el color de cada `type` (`ALERT`, `WARNING`, `SUCCESS`, `INFORMATION`). Sin demo. Con `USE_FAKE_AUTH`, sin carrusel | Las informaciones globales necesitan su tabla en la base nueva de cada ambiente; hoy solo se consideran los impuestos 28, 29 y 30 |
| Tareas de la empresa | Las ocho del prototipo, filtradas por el rol simulado. «Marcar como revisada» no se guarda. Desde el 2026-11-15 arriba va la única real, la de sumar personas (`companies/me/tasks`, **404 en dev** ese día), y «Agregar sucursal» como botón | Las tareas reales por rol (firmar, pagar, preparar…), y marcar una como revisada |
| «Estado de la empresa» | Razón social y RIF reales; las filas son del prototipo | Estado del RIF, representante, cartelera, declaraciones y próximo vencimiento |
| Resumen de cada empresa en el selector | «3 tareas», «2 declaraciones» y «Cartelera al día» fijos | Ese resumen por empresa |
| Solicitud de acceso pendiente | **Integrado el 2026-11-09**: sale de `relationship-requests/me?status=PENDING` y se ve en el selector y en «Su solicitud está pendiente» (el carrusel dejó de mostrarla el 2026-11-15: solo pinta lo que manda backend). Con `USE_FAKE_AUTH` sigue en memoria | Nada |
| «RIF activo» del Inicio personal | Sale del comprobante real (`certificateExpiry`); si falta, no se muestra | Un estado del RIF explícito |

## Cartelera, Calendario y RIF (fase 6A, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Recordatorio de un vencimiento | Simulado en `remindersProvider`: se guarda en memoria por asunto y se borra al cerrar la sesión. No avisa | Un servicio de recordatorios: cuándo (1 día, 3 días, 1 semana antes) y por dónde (notificación, correo, SMS) |
| Requerimientos de Mi cartelera | De demostración (`PortfolioDemoSource`), a nombre de la cuenta de la sesión. Desde el 2026-11-15 la pestaña Cartelera ya no la resume ni la enlaza (diseño del 12/11); se llega desde el asesor | Los requerimientos por grupo con su estado, sus detalles y sus soportes |
| Certificado de cumplimiento (QR) | El botón solo se habilita con el 100 %. Ver Ayuda (fase 10) | Emitir el certificado y verificarlo |
| Fecha y estado de lo que se debe | **Resuelto** (2026-11-15): la Cartelera lee `/api/obligaciones/cartelera`, con fecha, `PROXIMA`/`VENCIDA` y prioridad. Integrado; **404 en dev** ese día | Desplegarlo en dev |
| Obligaciones vencidas en el Calendario | El calendario empieza hoy: lo vencido (de los últimos 30 días) se ve en la Cartelera (decisión de Ezequiel, 2026-11-06) | Nada, salvo que se quiera lo vencido en el Calendario |
| Cartelera de la persona natural del diseño | El diseño del 12/11 muestra el RIF, el último IVA y el último ISLR. La app muestra lo mismo que a la empresa: por pagar y pagadas (decisión de Ezequiel, 2026-11-15) | Un endpoint con la última declaración de cada impuesto, si se quiere volver al diseño |
| Detalle de un pago de la Cartelera | Una fila de Pagadas abre Mis pagos | El id del pago (`ID_COMPROMISO_PAGO`), que el servicio tiene y no expone |

## Empresa (fase 8, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Usuarios autorizados | **Reales desde el 2026-11-09**: usuarios, solicitudes, aprobar, rechazar y revocar (con motivo obligatorio). Siguen simuladas las invitaciones y «Cambiar rol» (oculto en los miembros reales). Con `USE_FAKE_AUTH` todo sigue simulado, con los casos del anexo C | Invitar y cambiar el cargo (flujo 7, puntos 4 y 6) |
| Vincular otra empresa | Real desde el 2026-11-18; desde el 2026-11-19 consulta la empresa con `relationship-requests/me/company` y muestra su razón social | Nada |
| Firmas | Simuladas: «Firmado» queda en memoria y no presenta nada | Firmar y presentar una declaración |
| Actividad y auditoría | **Real desde el 2026-11-15** (`companies/me/activity`, solo en `feat/integration-daniel` de backend ese día), adaptada: sin rol ni resultado, con el módulo deducido de la acción. Habilitada de nuevo en Servicios | Rol de quien actuó, resultado, y desplegarlo en dev (con la tabla del DBA) |
| Accionistas y beneficiarios | **Real desde el 2026-11-10**: representante legal, socios, directivos y autorizados de `profile/me`. «Beneficiarios» dice que no está disponible | Participación de cada socio, beneficiarios finales y si cada persona tiene cuenta |
| Expediente societario | **Real desde el 2026-11-17** (`companies/me/corporate-record`): solo «Datos SAREN». Sin historial, recuadros de resumen, domicilio registral, capital social y pagado ni última actualización: se ocultan (decisión de Ezequiel). Los documentos salieron del diseño el 05/11. Habilitado de nuevo en Servicios | Historial del expediente, estado del RIF y solvencia, domicilio registral, capital social y pagado, y fecha de actualización |
| Establecimientos | **Real desde el 2026-11-15**: sede y sucursales de `addresses/me`, alta con `POST companies/me/branches` | Nombre de cada establecimiento, estado de su cartelera, alta de otros tipos (depósito, oficina, establecimiento comercial), inicio de actividades y confirmar el local «No aplica» |

## Perfil y datos (fase 7, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Invitaciones a una empresa | Ninguna desde el 2026-11-10 (antes, una simulada); la sección no se muestra vacía | Las invitaciones de la persona, con aceptar y rechazar |
| Segundo factor (2FA) | Quitado el 2026-11-10 | Estado, activar, desactivar y que el `signin` lo pida (flujo 8 de `backend-pendientes.md`) |
| Sesiones activas | Quitadas el 2026-11-10; **de vuelta el 2026-11-26** con el servicio real («Dispositivos y sesiones») | La ciudad y «Últimos accesos» (`backend-pendientes.md`, 8.2) |
| Otras direcciones | Quitadas el 2026-11-10; **de vuelta el 2026-12-02** con el servicio real (B-30), en Domicilios | Nada: el padrón no guarda etiquetas y la app rotula por tipo |
| Foto de perfil | Quitada el 2026-11-10 | Guardarla |
| Cambiar correo o teléfono | **Real desde el 2026-11-11** en Editar perfil, con código al dato nuevo (auth-service). Solo el teléfono principal y móvil. Actualizar RIF sigue solo con el domicilio | Que `otp` revise la ventana de 48 h (flujo 8 de `backend-pendientes.md`) |
| Verificar identidad | La entrada se ve deshabilitada desde el 2026-11-10 | Un servicio de OCR y adjuntar las fotos |
| Identidad, completitud y último cambio de clave | `profile/me` no los trae; solo salen en `dev` | Publicarlos |
| Empresas del perfil | `linkedCompanies` no llega de `profile/me`: la fila dice «Empresas e invitaciones» | Publicar el conteo |

## Documentos, avisos, asesor y consultas (fase 6B, 2026-11-04)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Wallet fiscal | **Quitado de la app el 2026-11-10** (pantallas, ruta, accesos del Inicio, avisos, asesor y «Resolver ahora»); en Servicios queda «Mi expediente» deshabilitado. El código está en el historial, antes de ese cambio | Los documentos del contribuyente con su estado, emisor, fechas y archivo |
| QR de un documento | Simulado: enlace armado con el id, que nadie verifica. Sin emitir no se muestra | Un enlace de verificación por documento |
| Avisos del Centro | **Integrado el 2026-11-14** con `GET /api/notifications`: lista, fechas y no leídos son reales. Sin «Marcar como leída», sin destino del aviso y el filtro va por `type` | `POST` para marcar leído (uno y todos), destino del aviso y categorías alineadas con las preferencias |
| Asesor tributario | Preguntas y respuestas preparadas, con una espera simulada | Un servicio de orientación, si se decide tenerlo |
| Consultas ciudadanas | De demostración; la respuesta queda en memoria y la referencia `PART-48210593` es fija | Las consultas publicadas y `POST` de la respuesta con su referencia |

## Contingencia (B11, 2026-11-16)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Registrar una factura de papel con foto | El core no tiene endpoints de contingencia: se simulan en `local-mock` (`/api/v1/contingencias`, la lectura OCR, `REGISTRAR_CONTINGENCIA` en `/firmas`). La lectura es simulada y la foto no sale del teléfono: solo viajan nombre, tamaño y sha256 | Endpoints del core para leer la foto (OCR) y registrar la contingencia conservando número, control y fecha del papel, con el duplicado por foto, control o número |

## Libros de compra y venta (B8, conectado al core el 2026-11-30)

| Qué falta | Cómo está hoy | Qué se necesita |
|---|---|---|
| Lista de meses del selector | La app pide `GET /api/invoicing/books/periods` (19/12, A4); si el gateway responde 404 o 501, los calcula en el teléfono: los 12 meses que terminan en el actual, en hora de Caracas, todos abiertos | Publicar en el gateway los períodos (ya existen en el core: `/api/v1/libros/{rif}/periodos`) |
| Libro de compras y retenciones | La app ya consume `/libros/compras` y `/retenciones/**` del core por rutas propuestas (`WithholdingPaths`); hasta que el gateway las publique, Compras muestra el error y las retenciones no aparecen | Publicar en el api-gateway `/api/invoicing/books/purchases` y `/api/invoicing/withholdings/**`. Las compras hechas fuera del SNFE y las importaciones siguen sin venir |
| «Lo que declaras» y cerrar el mes | Desde el 11/12 la tarjeta sale de los dos libros (débito − créditos deducibles − retenciones, guía del core §6.3), sin el crédito ni las retenciones que quedaron de meses anteriores; el aviso de estado y «Cerrar el mes» no se muestran mientras el gateway no publique `/api/invoicing/books/periods/{AAAAMM}` y `…/close` (19/12, A4: la app ya los consume) | Publicar esas rutas (el core ya tiene `/api/v1/libros/{rif}/periodos/{AAAAMM}` y `…/cierre`) |
| PDF del libro | Lo arma el core (`/api/invoicing/books/sales/pdf` y `/purchases/pdf`); la app lo comparte tal cual | Desplegar esas rutas del api-gateway (están en su rama) |
| Columnas del formato (tipo de transacción, bloque contribuyente/no contribuyente) | El Excel lleva la adicional partida y el comprobante de retención; el tipo de transacción y el bloque no salen en pantalla ni en el Excel | Ajustar la exportación al formato de contabilidad una vez que tributos confirme los criterios |

## Desactivar la biometría con la contraseña (2026-11-30)

El diseño del 30/11 pide la contraseña para «Desactivar el acceso con huella/rostro» en Perfil.
`DELETE /api/auth/biometric/credentials/{credentialId}` (`auth-service`, `BiometricController`)
no la recibe y no hay endpoint que la verifique, así que la app no puede comprobarla. Se confirma
con la huella o el rostro del sistema (decisión del usuario, 30/11; ver
[biometric-signin.md](features/biometric-signin.md#biometría-opcional-3011)). Se propuso agregar
la contraseña validada por el backend y el 30/11 se decidió dejarlo así, solo con la biometría. Si
más adelante se quiere la
contraseña, el backend tiene que validarla en ese `DELETE` (por ejemplo, un body `{ password }`
que responda `USER_INCORRECT_PASSWORD` como el registro).
