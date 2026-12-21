# Cambiar correo y teléfono desde Editar perfil

Fecha: 2026-11-11. Feature: `profile`. Backend: auth-service, `/api/user/contact-change/*`.

## Intención

Desde el 2026-11-10 Editar perfil es de solo lectura: el backend de entonces (`PUT
/api/taxpayers/email/me`, `PATCH /api/taxpayers/phones/me`) guardaba el dato nuevo sin comprobar que
fuera de la persona. Backend lo resolvió: auth-service envía un código al dato **nuevo** y lo
comprueba en la misma petición que guarda. Las rutas viejas ya no existen (404 en dev).

Esta entrega devuelve al usuario la edición de su correo y de su teléfono, como la dibuja el
prototipo v3 (`SeniatApp 2/src/app/v3/grupos/ayuda.tsx`, `EditarPerfil` y `EditarContacto`, que usa
`PasoContacto`): fila «Correo» y fila «Teléfono»; cada una lleva a escribir el dato, recibir un
código, escribirlo, y vuelve a Editar perfil con el aviso «Correo actualizado» o «Teléfono
actualizado».

## Comprobado en dev (2026-11-11, usuario de prueba `CONTRIBUYENTE`)

- `GET /api/user/contact/me` → 200 `{"email": "...", "primaryPhone": "+584140516499",
  "secondaryPhone": null}`.
- `POST /api/user/contact-change/otp` con el correo actual → 200 `{"result":"UNCHANGED"}`.
- `PUT .../email`, `.../secondary-phone`, `.../primary-phone` con `{}` → 400 «Debe indicar el dato
  de contacto.» (rutas desplegadas).
- `PUT .../mobile`, `.../phone` y `PUT /api/taxpayers/email/me` → 404.

## Contrato que se usa

Colección Bruno: `core-backend` `origin/develop:docs/api-docs/auth-service/cambio-de-contacto/`.
Todas con Bearer y scope `identity:write`.

1. `POST /api/user/contact-change/otp` `{channel: "EMAIL"|"SMS", destination}`
   - 200 `{result: "SENT", verificationId, channel, maskedDestination, expiresAt, attemptsLeft}`.
   - 200 `{result: "UNCHANGED"}`: el dato ya es el actual. No se envía nada.
   - 400 formato inválido, dominio desechable, ya asociado a otro contribuyente; 403 rol no
     permitido o contribuyente no elegible; 429 «espere» (60 s) o límite por hora; 503 envío caído
     o apagado («Diríjase al canal asistido»).
2. `PUT /api/user/contact-change/email` `{email, verificationId, code}` → 200 `{email}`.
3. `PUT /api/user/contact-change/primary-phone` `{phone, verificationId, code}` → 200
   `{primaryPhone}`.
   - Errores de 2 y 3: 400 código incorrecto («Intentos restantes: N»), vencido, de otro dato, sin
     código, formato; 404 (teléfono) sin dirección registrada; 409 ventana de 48 h con
     `retryAvailableAt` y mensaje con la fecha; 409 ya asociado a otro contribuyente; 429 intentos
     del código agotados o límite de rechazos; 500 falló la escritura; 503 verificación caída.

Todos los errores traen `message` en español listo para mostrar. La app **muestra el `message` del
servidor** y no lo reescribe.

No se usan `secondary-phone` ni `GET /api/user/contact` (de funcionario).

## Decisiones de Ezequiel

- **Solo el teléfono principal, y solo móvil, siempre con código por SMS.** Una sola fila
  «Teléfono», como el diseño. El principal es el destino de los SMS de la cuenta (recuperar clave,
  etc.); aceptar un fijo dejaría la cuenta sin SMS. El secundario no se ofrece.
- **Aviso antes de enviar el código.** El `/otp` no revisa la ventana de 48 h, y esa ventana es una
  sola para correo, teléfono y domicilio. La pantalla del dato nuevo muestra, antes del botón, una
  nota: «Después de este cambio no podrá cambiar su correo, su teléfono ni su domicilio durante 48
  horas.» Si igual llega el 409 al guardar, se muestra el texto del servidor (que trae la fecha).

## Objetivos

- Editar perfil vuelve a tener las filas «Correo» y «Teléfono» tocables.
- Cambiar el correo: correo nuevo → código al correo nuevo → guardado.
- Cambiar el teléfono principal: móvil nuevo → SMS al móvil nuevo → guardado.
- Después de guardar, Editar perfil y la pestaña Perfil muestran el dato nuevo sin reiniciar.
- Desaparece de la app todo rastro de las escrituras retiradas (`email/me`, `phones/me`).

## No objetivos

- Teléfono secundario y teléfonos fijos.
- Foto de perfil (sigue sin backend).
- Volver a ofrecer correo y teléfono en «Actualizar RIF»: sigue solo con el domicilio.
- Consultar la ventana de 48 h antes de empezar (no hay endpoint).

## Antiobjetivos

- Que el usuario escriba el código y recién ahí descubra que no podía cambiar nada, **sin haber
  visto el aviso**.
- Llamar al `PUT` cuando `/otp` devolvió `UNCHANGED` para el correo, o para el teléfono que ya es
  el principal.
- Reintentar automáticamente el `/otp` o los `PUT` (cada `/otp` envía un correo o SMS y cuenta para
  los límites; cada `PUT` fallido cuenta como intento del código).
- Que una feature importe a otra.

## Cómo se arma

### Datos (`features/profile/data`)

- `ContactChangeApi` (retrofit) con `requestOtp`, `changeEmail`, `changePrimaryPhone`. Los tres con
  `RetryInterceptor.noRetryFlag`. DTO tal cual el JSON (`ContactChangeOtpRequestDto`,
  `ContactChangeOtpResponseDto` con `result` y los campos opcionales, `ChangeEmailRequestDto`,
  `ChangePrimaryPhoneRequestDto`, y las dos respuestas).
- El repositorio de perfil gana tres métodos que devuelven `Result`. El pedido de código devuelve
  una entity de dominio de dos casos: código enviado (`verificationId`, destino enmascarado,
  `expiresAt`) o sin cambio. Los errores salen como `Failure` con el `message` del servidor, por el
  camino de siempre (`failureFrom`); el 409 de la ventana conserva `retryAvailableAt` si el mapper
  ya lo expone, si no basta el mensaje.
- `getContact()` sobre `GET /api/user/contact/me` (`{email, primaryPhone, secondaryPhone}`).
  **Decisión mía:** las dos filas de Editar perfil salen de aquí y no de `profile/me`, porque es la
  misma fuente que usa el servicio de cambio para decidir `UNCHANGED`. La fila «Teléfono» de
  `profile/me` es el `TELEFONO_1` del domicilio fiscal, que puede ser un fijo o un número distinto
  del destino SMS. Si `contact/me` falla, las filas caen al valor de `profile/me`.
- Tras guardar con éxito: invalidar el contacto, el `TaxpayerProfileSource` y el
  `profileProvider`, para que Editar perfil y la pestaña Perfil relean.
- **Mensaje del servidor en los 5xx (decisión mía):** hoy `mapDioException` convierte todo 5xx en
  `ServerFailure` sin el `message`. Se sigue el precedente de la recuperación
  (`features/recovery/data/recovery_call_guard.dart` y `recovery_rejections.dart`): un guard de
  `profile/data` atrapa el `DioException`, lee estado y `message` del cuerpo crudo y, si el caso es
  conocido, devuelve un rechazo con el texto del servidor; si no, `failureFrom(e)`. `core/error`
  no cambia. Así se ven el 503 «Diríjase al canal asistido» y el 500 «No se pudieron guardar sus
  datos de contacto».

### Pantallas y rutas

- Se reutilizan `ContactInputScreen` y `OtpVerificationScreen` del onboarding **desde el router**
  (`core/router/profile_routes.dart`), igual que ya lo hacen `recovery_routes.dart` y
  `account_recovery_routes.dart`: el router es punto de composición y puede conocer ambas features.
  `features/profile` no importa `features/onboarding`.
- Rutas nuevas bajo Editar perfil: `/perfil/editar/correo` y `/perfil/editar/telefono` (dato nuevo),
  y su paso de código. El estado entre los dos pasos (`verificationId`, valor escrito, destino
  enmascarado, vencimiento) lo lleva un notifier de `profile` con `retry` desactivado.
- Paso 1, dato nuevo: título y textos del `PasoContacto` del diseño en modo cambio; validación
  local mínima (correo con `@` y `.`; móvil venezolano de 11 dígitos que empieza por `04`, con
  `PhoneMaskFormatter`); la nota de las 48 h; botón «Enviar código» / «Enviar SMS».
  - `SENT` → paso 2.
  - `UNCHANGED` en correo → error en el campo: «Ese ya es su correo actual.» No se llama al `PUT`.
  - `UNCHANGED` en teléfono (**decisión mía**, ver «Teléfono: qué significa `UNCHANGED`»): si el
    número es el `primaryPhone` actual → «Ese ya es su teléfono actual.» y no se llama al `PUT`. Si
    no lo es (ya es el destino de los SMS pero no el principal), se llama a `PUT primary-phone`
    **sin código**, que el contrato acepta; la nota de 48 h ya estaba a la vista.
  - Error → texto del servidor bajo el campo.
- Paso 2, código: `OtpVerificationScreen` con el destino enmascarado y el vencimiento. Al escribir
  los 6 dígitos llama al `PUT`:
  - 200 → invalidar, volver a Editar perfil y mostrar «Correo actualizado» / «Teléfono
    actualizado».
  - Errores que se arreglan con otro intento o con otro código, en la pantalla del código:
    - 400 cuyo mensaje trae «Intentos restantes» o habla del **formato** del código →
      `OtpRejected(needsNewCode: false)`.
    - Cualquier otro 400 (vencido, de otro dato, sin código), cualquier 429 y el 500 (el código
      ya se gastó) → `OtpRejected(needsNewCode: true)`.
    - 503 → `OtpSaveFailed`: reintentar con el mismo código.
  - Errores sin salida (409 ventana, 409 ya asociado, 404 sin dirección) → **decisión mía:**
    volver a Editar perfil y mostrar el mensaje del servidor como aviso de error. Quedarse en la
    pantalla del código invitaría a un reintento que nunca va a funcionar.
  - Distinguir por el texto es frágil, porque el contrato no trae un código legible por máquina.
    Las frases que se comparan se fijan en tests con los textos de la colección, y en
    `backend-pendientes.md` se pide un campo `code` en estos errores.
  - «Reenviar» vuelve a llamar a `/otp` con el mismo valor (respeta la espera de 60 s de la
    pantalla); «Cambiar correo/teléfono» vuelve al paso 1.
- Editar perfil: las filas pasan de solo lectura a tocables y la nota de abajo vuelve a ser la del
  diseño («El nombre, la cédula y el RIF vienen del SAIME y del SENIAT; no se cambian desde aquí.»).

### Teléfono: qué significa `UNCHANGED`

En SMS, el `/otp` responde `UNCHANGED` cuando el número **ya es el destino de los SMS**: el primer
móvil en `TELEFONO_1` de alguna dirección o, si no hay, el primero en `TELEFONO_2`. Eso no siempre
coincide con el `primaryPhone` que muestra la pantalla. Por eso la pantalla compara con
`primaryPhone` (normalizado a dígitos, `+58414…` = `0414…`) antes de decir «ya es su teléfono»;
si no coincide, guarda con `PUT primary-phone` sin código. El antiobjetivo «no llamar al `PUT`
tras `UNCHANGED`» queda solo para el correo y para el teléfono que ya es el principal.

### Quién lo ve

El backend decide: 403 a delegados, funcionarios, `AUTORIZADO_INTERNET` y a una sesión cambiada
(`signin-switch`). **Mi decisión:** la app no adivina roles; muestra las filas siempre que hoy se
muestra Editar perfil y, si el `/otp` responde 403, enseña el texto del servidor en el paso 1. Ojo:
el 403 llega como `UnauthorizedFailure` (CLAUDE.md §7); no confundirlo con una sesión caída.

### Limpieza de lo retirado

- `taxpayer_update_api.dart`: quitar `GET`/`PATCH phones/me` y `PUT email/me` y sus DTO.
- `TaxpayerUpdateRepository`: quitar `updateEmail` y la escritura de teléfonos (también en el fake).
- `RifUpdate` / `RifUpdateNotifier`: quedan solo con el domicilio.
- Tests que los cubren: se ajustan o se borran con lo que prueban.

### Documentación (CLAUDE.md §6)

- `docs/features/profile.md`: endpoints nuevos, rutas, estados, decisiones; quitar las filas de
  las rutas retiradas y la de «Editar correo y teléfono» en «Lo que se quitó».
- `docs/backend-api.md` si lista los endpoints viejos; `docs/redesign-v3-backend-gaps.md` y
  `docs/backend-pendientes.md`: cerrar el punto del cambio de contacto y anotar que `/otp` no revisa
  la ventana de 48 h.
- Índice del `README.md` si cambia la descripción de profile.

## Tests

- Mapeo DTO → entity del `/otp` (`SENT`, `UNCHANGED`).
- Notifier con repositorio mockeado: `UNCHANGED` de correo no llama al `PUT`; `UNCHANGED` de un
  teléfono igual al principal no llama al `PUT` y de uno distinto lo llama sin código; éxito
  invalida contacto y perfil; cada error de la colección (con sus frases exactas) va al resultado
  que le toca, y los sin salida vuelven a Editar perfil.
- Guard de `profile/data`: un 5xx con `{message}` sale como rechazo con ese texto; uno sin cuerpo
  sale como `ServerFailure`.
- Pantallas: filas tocables en Editar perfil, la nota de 48 h visible antes de enviar, el error de
  `UNCHANGED` en el campo, 320 px con tipografía al 160 %.
- Live (`test/live/`, fuera de `make test`): `GET /api/user/contact/me` y `/otp` con el dato actual
  (`UNCHANGED`), que no envían nada.

## Verificación final

`make ci` en verde y una prueba en el simulador con el usuario de dev. Un cambio real abre la
ventana de 48 h del usuario de prueba y envía un correo o SMS: **se hace solo si Ezequiel lo
autoriza en ese momento**. Con él se confirma además si la pestaña Perfil (`profile/me`) refleja
el dato nuevo; si no lo hace, se anota y se decide entonces.

## Lo que queda al constructor

Nombres de clases y archivos, la forma exacta del notifier de dos pasos, el texto del aviso de 48 h
si no cabe en 320 px, y cómo propagar `retryAvailableAt` si el mapper de errores no lo expone (el
mensaje del servidor basta).
