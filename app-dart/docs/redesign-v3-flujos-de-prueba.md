# Rediseño v3: flujos de prueba por fase

Para recorrer la app en el emulador, de la fase 1 a la 10. Cada casilla es una acción y lo que debe
pasar. Si algo no coincide, anota el código del flujo (por ejemplo, `F7.3`).

**Real** llega al backend de dev. **Simulado** queda en la app, y casi todo se pierde al cerrar sesión.
La lista completa de lo simulado está en [redesign-v3-backend-gaps.md](redesign-v3-backend-gaps.md).

## Antes de empezar

- Corre `make run-dev`. Usa una sola instancia de la app.
- Vas a necesitar:
  - una cuenta real de dev con su RIF y su clave;
  - una cuenta real con al menos una empresa, para las fases 5 y 8;
  - para F4.4 y F8.5b, dos cuentas personales que controles y una empresa con usuario SENIAT donde una
    de ellas tenga el cargo REPRESENTANTE LEGAL (la que aprueba); la otra es la que solicita;
  - una cédula sin cuenta, un correo y un teléfono tuyos, para la fase 2;
  - un teléfono físico si quieres hacer la prueba de vida real.
- **La prueba de vida se salta en el emulador.** Con `make run-dev` (debug + flavor dev) en un emulador o
  simulador, la app la da por aprobada sin abrir la cámara: en todo flujo que la pida verás que pasa
  sola. F2.3 solo se puede probar en un teléfono físico.
- Los usuarios del prototipo, como Mariana Salas, **no existen en el backend**. No sirven para iniciar
  sesión. Solo sirven sus cédulas y RIF de prueba donde se indica.
- Las fases 2, 3 y 4, y F8.5b, escriben en dev de verdad: usa datos que puedas gastar.

## Fase 1: Acceso

- [ ] **F1.1 Ingreso.** Abre la app. El logo se abre como una ventana sobre el login. Ingresa con tu usuario y tu
  clave (el captcha solo aparece tras dos intentos fallidos): llegas al Inicio. **Real.**
- [ ] **F1.2 Datos incorrectos.** Usa una clave equivocada: el error aparece bajo el campo. Corrige la
  clave y vuelve a enviar: entra. **Real.**
- [ ] **F1.3 Cuenta bloqueada.** Falla cuatro veces seguidas con el mismo usuario: aparece «Cuenta
  bloqueada temporalmente» sobre el formulario, con la cuenta regresiva desde 5:00, e «Iniciar
  sesión» queda deshabilitado aunque la clave sea la correcta. Otro usuario sí puede enviar. Al
  llegar a 0:00 se puede volver a intentar (puede pedir captcha). En dev, `reset-de-pruebas` lo
  levanta antes. **Real** (backend del 2026-11-25).
- [ ] **F1.4 Sin conexión.** Apaga la red e intenta ingresar: aparece «Reintentar conexión». Enciende la
  red y reintenta. **Real.**
- [ ] **F1.5 Olvidó su contraseña.** Toca «¿Olvidó su contraseña?», recibe el código y crea una clave
  nueva. Ingresa con ella. **Real.**
- [ ] **F1.6 Recuperar mis datos.** Toca «Recuperar mis datos» y sigue el flujo. **Real.**

## Fase 2: Persona natural nueva

Entra por «Activa tu cuenta» con una cédula sin RIF o sin cuenta titular: la entrada única
(`/process/entry`, desde el 2026-11-30) responde `NEW_PERSON` y la app abre «Soy nuevo» con ese mismo
proceso, sin pedir otro captcha.

> **Va contra `/process/new-person`, desplegado en dev desde el 2026-11-09.** Con cédulas reales se
> prueba en un teléfono: en el emulador el rostro no pasa. Para recorrerlo sin backend, pon
> `USE_FAKE_AUTH: true` en `config/dev.json` (código `123456`; `V-11111111` tiene cuenta y
> `V-22222222` tiene RIF sin cuenta).

- [ ] **F2.1 Alta completa.** «Activa tu cuenta» → cédula (y captcha si lo pide) → «Confirma que eres
  tú» → «Tu cuenta» («…, vamos a crear tu cuenta») → correo y código → teléfono y código → domicilio →
  «Crea tu usuario y tu clave» → biometría → «Tu cuenta está activa» → «Ir al inicio» entra sin pasar
  por el login. Son 5 pasos, sin «Revise sus datos».
- [ ] **F2.2 Cédula extranjera.** Elige `E`: sigue igual y, después del teléfono, pide «¿Cuál es su
  nacionalidad?» (lista de países) antes del domicilio.
- [ ] **F2.2b SAIME sin un dato.** Si el SAIME no trae la fecha de nacimiento, el sexo o el estado civil,
  después del domicilio aparece «Tus datos personales»; al continuar reenvía el mismo domicilio y sigue a
  la clave. Con los datos completos, esa pantalla no sale.
- [ ] **F2.3 SAIME falla.** Solo en teléfono físico. Haz fallar la prueba de vida: aparecen «No pudimos
  validarle» e «Intentar de nuevo» (vuelve a la cédula). Sin «Generar un reclamo» desde el 2026-11-21:
  no hay servicio que lo reciba.
- [ ] **F2.4 RIF sin cuenta.** Con `V-22222222` (fake): abre normal; al guardar el domicilio salta la
  revisión y va a «Cree su clave» con el RIF `V222222220`; al crearla entra con la sesión, sin `signup`.
- [ ] **F2.4b Cédula con cuenta.** Con una cédula que ya tiene cuenta (en el fake, `V-11111111`) aparece
  «Usted ya tiene una cuenta»; «Iniciar sesión» lleva al login.
- [ ] **F2.4c Corregir desde la revisión.** Toca el correo, el teléfono o el domicilio, corrígelo y vuelve a
  la revisión con el dato nuevo.
- [ ] **F2.5 Volver.** En cada paso, retrocede con la flecha y con el gesto: conserva lo escrito.
- [ ] **F2.6 Ajustes del 2026-11-05.**
  - En una pantalla larga, el encabezado azul queda fijo.
  - En «¿Dónde vive?», busca en un selector: la hoja no se achica.
  - En correo y teléfono, los botones bajan el teclado.
  - Al confirmar el domicilio, la pantalla sube y se ve el aviso verde.
  - En las pantallas internas (por ejemplo, Perfil > Preferencias de notificaciones o Mis pagos), la
    flecha y el título quedan fijos al desplazar. La bajada se va con el contenido.

## Fase 3: Persona existente

«Ya tenía usuario» ya no abre este camino (2026-11-06): ver F3.4. Al de abajo se llega
iniciando sesión con una cuenta que no pasó por el SAIME.

- [ ] **F3.1 Actualización.** Ingresa, confirma tu identidad y sigue hasta el final. **Real.**
- [ ] **F3.2 Discrepancia.** La confirmación de identidad ya no ofrece «Reportar discrepancia»
  (2026-11-21): daba el caso inventado SNT-2026-004512.
- [ ] **F3.3 SAIME no responde.** El resultado solo ofrece reintentar, sin «Validación asistida».
- [ ] **F3.4 Reactivación.** «Activa tu cuenta» con la cédula de una cuenta del portal sin
  onboarding (y el captcha si lo pide): va directo al rostro, sin intro ni escaneo, y sigue: «Tu cuenta»
  con sus empresas («Vinculada» o «Sin activar»), códigos al correo y al teléfono (reales, con tres
  intentos), domicilio precargado (paso 4), clave nueva (paso 5) y biometría. El final lista las
  empresas y dice «Domicilio fiscal confirmado» aunque el cierre no abra sesión. «Ir al inicio»
  entra al Inicio con la sesión. La flecha de la intro vuelve a la situación. **Real desde el
  2026-11-08** (`/api/onboarding/process`), en teléfono físico: en el emulador el rostro no pasa. Con
  `USE_FAKE_AUTH` sigue el recorrido simulado (códigos `123456`, vuelve al login).
  - Cédula sin RIF o sin titular → abre «Soy nuevo» (fase 2).
  - Cédula del padrón sin RIF → «Tu cédula ya está en el SENIAT», con «Entendido» al login (B-37).
  - Cédula ya reactivada → «Tu cuenta ya está activa», sin nombre, con «Iniciar sesión» y
    «Recuperar mis datos de acceso».
  - Atrás desde el rostro vuelve a la cédula con el número escrito.

## Fase 4: Acceso y activación de empresas

Desde el diseño del 26/11 estos caminos **no tienen entrada desde el login**: la empresa llega con
la cédula de la persona (SAREN). Desde la sesión siguen en «Activar mi empresa». Antes se entraba
por «Entro por mi empresa con el usuario de la empresa» (camino A) o «Activo mi empresa por primera
vez» (camino B).

> **Las cédulas 11111111 a 66666666 son de prueba solo con `USE_FAKE_AUTH: true`** en
> `config/dev.json`. Sin él son cédulas cualesquiera y van por el camino real (F4.4).

| Cédula (con `USE_FAKE_AUTH`) | Qué debe pasar |
|---|---|
| 11111111 | Entra a la empresa |
| 22222222 | «Su cédula asociada a la cuenta» enmascarada, rostro simulado, sus datos (Bruno Salcedo), códigos `123456`, clave, domicilio, «Entrar a la empresa», login con su RIF escrito y la empresa |
| 33333333 | Ingresa, solicita acceso y queda pendiente |
| 44444444 | El mismo recorrido (Diego Zamora), «Seguir con mi solicitud de acceso», login con su RIF escrito y «Solicite acceso» |
| 55555555 | Inicia sesión y ve su solicitud pendiente; su Inicio muestra el aviso |
| 66666666 | Inicia sesión, ve el rechazo e «Ir a mi inicio» |
| otra | Identifica con el usuario de la empresa; tras el login cae en «Solicite acceso» (el modo fake nunca activa empresas reales) |

- [ ] **F4.1 Camino A, con `USE_FAKE_AUTH`.** «La empresa ya tiene usuario»: recorre la tabla anterior. El
  login personal es **real**; la cédula de prueba solo decide el estado **simulado**.
- [ ] **F4.2 Camino B.** «Activar una empresa con RIF asignado»: RIF de SAREN, cédula del representante,
  resumen y «Empresa activada». **Real.**
- [ ] **F4.3 Punto seguro.** En el camino B quien solicita acceso nunca ve la razón social. En el A
  sí, porque ya entró con el usuario de la empresa y con su cuenta personal (SeniatApp 2).
- [ ] **F4.4 Camino A real: el lado de la persona** (2026-11-09). Sin `USE_FAKE_AUTH`, con una cédula
  real y una empresa con usuario SENIAT que controles:
  1. Usuario y clave de la empresa. En «Identifique quién ingresa» escribe tu cédula (si figura entre las
     personas de SAREN sigue al login; si no, ve «Su cédula no está vinculada a esta empresa» y va al
     mismo login). SAREN no da acceso: solo elige la pantalla.
  2. Inicia sesión con tu cuenta personal. Aparece «Consultando su acceso» y, según el backend:
     - **Aprobada** (relación con `authorized: true`): sigue a la activación (`join-person` →
       contactos si faltan → `activate-company`) y entra a la empresa.
     - **Pendiente**: «Su solicitud está pendiente», con el cargo; el Inicio personal muestra el aviso.
     - **Rechazada**: «No fue posible aprobar la solicitud» e «Ir a mi inicio». Es definitivo por este
       camino. Si el Inicio mostraba el aviso de pendiente de esta empresa, desaparece; el de otra
       empresa se queda.
     - **Sin solicitud**: «Solicite acceso».
     - **Error** (sin red, o la sesión es de otra cédula): el mensaje con «Reintentar» e «Ir a mi
       inicio», que sale del flujo.
  3. En «Solicite acceso» el selector trae los cargos 01 a 09 del backend. Elige uno y «Enviar solicitud
     de acceso»: «Solicitud enviada a los accionistas» e «Ir a mi inicio», con el aviso de pendiente.
     Repetir el mismo cargo lleva a la pantalla de pendiente. **Real.**
  4. Con la aprobación hecha (F8.5b), entra desde «Mis empresas» sin pasar por aquí. El aviso de
     pendiente del Inicio desaparece en la siguiente carga (al volver a abrir la app o al cambiar de
     identidad): la respuesta ya no trae esa `PENDING`.

  **Cuidado:**
  - La rama aprobada **escribe `join-person` y `activate-company`, que no se deshacen**: úsala solo con
    una cédula y una empresa que controles. Sigue pendiente con backend si tras la aprobación hacen
    falta (`backend-pendientes.md`, flujo 7, punto 11).
  - Enviar una solicitud **crea una solicitud PENDING real en dev** y la app no la puede cancelar.
  - Las cédulas 11111111 a 66666666 nunca llegan a estos endpoints, y solo existen con `USE_FAKE_AUTH`.

## Fase 5: Inicios, perfiles, roles y tareas

- [ ] **F5.1 Inicio personal.** Revisa el carrusel «De interés» (cada aviso con el color de su estatus), los accesos rápidos y la barra de
  cinco pestañas. Los avisos son **simulados**.
- [ ] **F5.2 Cambiar de perfil.** Toca el avatar, elige una empresa real: pasa por la pantalla de preparación y llegas al
  Inicio de empresa. El cambio es **real**. Vuelve al perfil personal.
- [ ] **F5.3 Rol.** El Inicio de empresa muestra «Administrador PJ Demo, administrador
  empresarial» y no trae enlace para cambiar de rol (se quitó el 2026-11-13). **Simulado.**
- [ ] **F5.4 Tareas.** Sin el cambio de rol ya no se llega desde la app: «Firmar la declaración de
  IVA de julio» solo la ve el representante legal. Lo cubren los tests de la empresa.
- [ ] **F5.5 Sin empresas.** Con una cuenta sin empresas, el avatar abre Perfil.

## Fase 6: Servicios

- [ ] **F6.1 Cartelera.** La pestaña muestra el mes, los pendientes y el resumen. Filtra por categoría.
  Los compromisos son **reales**; Mi cartelera es **simulada**.
- [ ] **F6.2 Mi cartelera.** Abre «Ver mi cartelera», un requerimiento, «Exportar» y «Compartir». El botón
  dice «Cumplimiento incompleto» y está apagado.
- [ ] **F6.3 Obligación.** Abre una: ninguna ofrece «Resolver ahora» (el wallet fiscal se quitó el
  2026-11-10).
- [ ] **F6.4 Calendario.** Desde el 2026-11-06 lee el calendario oficial. Con una cuenta de dev que tenga
  obligaciones: abre en el mes de la próxima, con «Próximo» (7 días o menos), «Pendiente» o «Pagado», el
  monto si es IVA o ISLR estimada y, al final, «Fechas del calendario oficial del SENIAT hasta el…».
  Cambia de mes y abre un día. En el Inicio, el primer aviso del carrusel es esa obligación y «Ver
  calendario» abre la pestaña. **Real.**
  **Simulado.**
- [ ] **F6.5 Mi RIF.** Descarga el comprobante en PDF. **Real.**
- [ ] **F6.6 Actualizar RIF.** Cambia un dato y confirma. **Real:** cuidado, escribe en dev.
- [ ] **F6.7 Mis pagos y Declaraciones.** Muestran lo real, sin pagar ni declarar. **Real.**
- [ ] **F6.8 Documentos.** Abre uno emitido: QR, «Descargar» y «Compartir». Uno sin emitir no los ofrece.
  **Simulado.**
- [ ] **F6.9 Avisos.** Abre el Centro, filtra, toca «Marcar todas» y abre un aviso: es una hoja. «Ir a la
  pantalla» de un aviso de otro perfil pide confirmar el cambio. **Simulado.** Una push real abre «No
  encontramos ese aviso.»: los ids reales aún no existen en la demo.
- [ ] **F6.10 Asesor.** Toca una pregunta sugerida y escribe otra. **Simulado.**
- [ ] **F6.11 Consultas.** Responde una consulta abierta, vuelve y usa «Modificar respuesta». **Simulado.**

## Fase 7: Perfil y datos

- [ ] **F7.0 Alta de avisos.** Con un usuario que no la haya respondido, al entrar aparece la pantalla
  de notificaciones. «Configurar qué recibir» abre las preferencias; activa una categoría y vuelve:
  llegas al Inicio.
- [ ] **F7.1 Perfil.** Revisa las secciones. Con la identidad incompleta aparece «Identidad pendiente».
- [ ] **F7.2 Editar perfil.** Cambia la foto, el correo y el teléfono. La foto es **simulada**; el correo y
  el teléfono son **reales**.
- [ ] **F7.3 Domicilios.** Agrega otra dirección y bórrala. **Simulado.** «Actualizar domicilio fiscal»
  abre Actualizar RIF. **Real.**
- [ ] **F7.4 Mis empresas.** La lista muestra tus empresas **reales**. Acepta o rechaza la invitación
  **simulada**. Aceptarla no vincula nada. «Vincular otra empresa» abre Vincular, también sin empresas.
- [ ] **F7.5 Verificar identidad.** Toma las fotos y termina. La cámara es real y la validación es
  **simulada**. Al terminar, el perfil sigue diciendo «Identidad pendiente»: es una limitación conocida.
- [ ] **F7.6 Seguridad.** «Cambiar clave» pasa por Seguridad y usa el código real. El 2FA y las sesiones
  son **simulados**.
- [ ] **F7.7 Biometría.** Activa «Autenticación biométrica», cierra sesión y usa «Ingresar con llave de
  acceso». Desactívala: el botón desaparece. **Real.** En perfil de empresa no se activa.
- [ ] **F7.8 Notificaciones y Tema visual.** Apaga categorías; el tema oscuro aparece apagado.

## Fase 8: Empresa

Cambia a una empresa real; el rol se ve siempre como administrador. Lo de esta fase es **simulado**, salvo
declaraciones y pagos.

- [ ] **F8.1 Menú.** La pestaña Servicios abre el menú de la empresa, con once filas.
- [ ] **F8.2 Estructura y expediente.** Abre Accionistas, Establecimientos, Expediente y Estado. No debe
  haber nada de facturación.
- [ ] **F8.3 Firmas.** Con Representante legal firma el documento: queda «Firmado». Con Accionista no se
  puede firmar. «Solicitar corrección» abre el reporte con sus motivos.
- [ ] **F8.4 Firmas por empresa.** Firma en una empresa, cambia a otra: sigue pendiente. Vuelve: sigue
  «Firmado».
- [ ] **F8.5 Usuarios autorizados.** Como administrador, aprueba y rechaza solicitudes, cancela
  invitaciones, cambia un rol y revoca un acceso. Al único administrador no se le puede revocar ni
  cambiar el rol. En la demo (`USE_FAKE_AUTH`) todo es **simulado**.
- [ ] **F8.5b Personas y accesos reales** (2026-11-09). Sin `USE_FAKE_AUTH`, entra a una empresa real
  donde tu cuenta tenga el cargo REPRESENTANTE LEGAL y abre Personas y accesos. **Real.**
  - **Usuarios:** todas las relaciones vigentes, una fila por persona con sus cargos juntos y la cédula
    enmascarada; «Usted» en tu fila. «Cambiar rol» no aparece en los miembros reales.
  - **Solicitudes:** con una solicitud pendiente de F4.4, la fila trae nombre, cédula, cargo y fecha.
    Una solicitud enviada con la pantalla ya abierta aparece al salir y volver a entrar a Personas y
    accesos. «Aprobar» confirma y la lista se recarga; «Rechazar» pide un «Motivo» obligatorio (hasta 250
    caracteres) y la hoja no se cierra arrastrando.
  - **Revocar:** en el detalle de un miembro con acceso aprobado, «Revocar acceso» pide el «Motivo»
    obligatorio. En un miembro del padrón (sin solicitud aprobada) queda deshabilitado con su alerta. A
    ti mismo («No puede revocar su propio acceso.») y al último representante legal («…la empresa
    quedaría sin representante legal.») no se les puede revocar.
  - **Sin ser representante legal:** «Vista de solo lectura», solo tu fila y «Sin permisos de
    administración» en Solicitudes.
  - **Una solicitud ya resuelta** (otra sesión la aprobó o la persona la canceló): el aviso trae el
    mensaje del backend y la lista se recarga.

  **Cuidado:** aprobar, rechazar y revocar son **escrituras reales** en dev. Aprobar o revocar le cambia
  el acceso a una persona real: úsalo solo con cuentas que controles.
- [ ] **F8.6 Invitar.** Prueba las cédulas:

  | Cédula | Resultado |
  |---|---|
  | 33333333 o 66666666 | Se puede invitar |
  | 11111111 | Ya tiene acceso |
  | 22222222 o 44444444 | Activación pendiente |
  | 55555555 | Solicitud pendiente |
  | la ya invitada | Invitación pendiente |
  | otra | No tiene cuenta |

  Cambia la cédula después de verificar: pide verificar otra vez. Aprueba a Elena y prueba 55555555: ya
  tiene acceso.
- [ ] **F8.7 Sin permiso.** Con Contadora externa, Invitar dice que no tiene permiso.
- [ ] **F8.8 Vincular otra empresa.** Desde el selector de perfiles o desde Perfil, Mis empresas:

  | RIF | Resultado |
  |---|---|
  | J 409876542 | Se puede pedir, solo con el RIF a la vista |
  | J 000000011 | Ya tiene acceso |
  | J 000000022 | Tiene invitación. Si la aceptaste en F7.4, ya tiene acceso |
  | otro | «No encontramos esta empresa.» |

  Pide acceso desde una empresa activa: la persona es la tuya, no la empresa. Pide otra con una pendiente:
  avisa que la reemplaza.
- [ ] **F8.9 Limpieza.** Cierra sesión y vuelve a entrar: firmas, accesos y solicitudes vuelven al inicio.

## Fase 9: Retirada

- [ ] **F9.1 Sin fiscalización.** No debe aparecer en Inicio, Servicios, el carrusel ni la ayuda.

## Fase 10: Ayuda

Todo es **simulado**.

- [ ] **F10.1 Centro de ayuda.** En Perfil abre «Centro de ayuda». Abre y cierra respuestas. Busca «como
  activo», sin acento. Busca algo que no exista y usa «Contactar soporte».
- [ ] **F10.2 Sin sesión.** En el ingreso de una empresa toca el enlace de ayuda: abre sin mandarte al
  login.
- [ ] **F10.3 Soporte.** Abre «Ayuda y soporte». El teléfono se copia, con el aviso «Número copiado». No hay
  fila de correo.
- [ ] **F10.4 Chat.** «Ayuda y soporte» ya no lleva «Chat con un asesor» (2026-11-21): no hay servicio.
- [ ] **F10.5 Términos.** Abre «Términos y privacidad»: una sección abierta a la vez.
- [ ] **F10.6 Reportar.** Ni Perfil ni «Ayuda y soporte» llevan «Reportar un problema» (2026-11-21): no
  hay servicio que reciba el reporte.
- [ ] **F10.7 Oficinas.** En Ayuda y soporte abre «Oficinas del SENIAT» («Dónde están y su horario»): las
  cinco regiones con dirección y horario, y «Cómo llegar» abre el mapa. No se agenda nada.
- [ ] **F10.8 Certificado.** No se puede abrir: la cartelera de demostración nunca llega al 100 %. Pasa lo
  mismo en el prototipo.
- [ ] **F10.9 Facturación.** No aparece en ningún lado.

## Qué ya está verificado y qué no

`make ci` pasa, con el análisis, las pruebas y el APK dev. **Estos flujos no se han recorrido en un
emulador:** las pruebas montan cada pantalla, pero el SDK de la prueba de vida, la cámara, la biometría, las
push y el backend real solo se comprueban aquí.
