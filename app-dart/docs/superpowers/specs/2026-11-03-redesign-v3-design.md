# Rediseño v3 de la app contribuyente

Fecha: 2026-11-03. Rama: `feat/redesign` (base `ee1e099`).

## Intención

Los diseñadores entregaron un prototipo nuevo y más amplio de la app: «SeniatApp v3», en React, en
`../SeniatApp-03-11/src/app/v3` y publicado en https://app-facturacion-26.vercel.app. Reemplaza al
prototipo anterior (`seniatapp/`), cuyo rediseño quedó a medias en las fases 0 y 1.

Ezequiel quiere que la app Flutter quede **igual al prototipo**: las mismas pantallas, los mismos
flujos y la misma interacción. Además:

- Lo que **hoy ya está integrado con el backend sigue funcionando de verdad** dentro de las
  pantallas nuevas.
- Lo que el diseño pide y el backend todavía no tiene **se construye igual, con datos simulados**.
  Backend ya está trabajando en eso. Cuando lo entregue, se integra y recién entonces se publica la
  versión nueva.
- Al final se entrega el **listado de todo lo simulado**, con lo que necesita cada parte, para
  pedírselo a backend.

## Metas

1. Las 146 pantallas del prototipo v3 que siguen en alcance están portadas, con sus ids, sus
   caminos y sus estados internos: las 168 del prototipo menos las 22 de fiscalización, que se
   retiraron (ver «Decidido»). Las que están detrás del interruptor de facturación también, pero ocultas (ver
   «Decidido»).
2. Ninguna integración real se pierde: login, captcha, `/me`, cambio de perfil
   (`signin/switch` y `signin/back`), recuperación de clave y de información, alta de persona
   natural nueva y existente (SAIME, OTP, padrón e inscripción), onboarding jurídico (caminos A y B,
   SAREN), perfil del contribuyente, domicilio, contactos, compromisos, estado de cuenta y catálogos.
3. Lo simulado responde como el prototipo, incluidos los casos del archivo de usuarios de prueba
   (`../SeniatApp-usuarios-de-prueba.txt`). Ver «Simulados».
4. El listado final de simulados para backend.

## No metas

- No se toca `core-backend` (solo lectura).
- No se publica en TestFlight ni en la tienda hasta integrar lo simulado.
- No se rediseña nada por cuenta propia: si el prototipo no lo tiene, no se inventa.
- No hay modo oscuro (el prototipo es solo claro).

## Antimetas (sería un fracaso aunque «funcione»)

- **Perder una integración real** porque el flujo del diseño la reemplazó por un simulado.
- Pantallas que se parecen al prototipo «más o menos». La vara es: puestas lado a lado en el mismo
  tamaño de teléfono, no se distinguen. Las únicas diferencias permitidas son las de «Decidido»
  (pasos que exige el backend, reglas de la clave, pasos de seguridad omitidos y datos de la
  empresa tras el punto seguro), y cada una figura en el listado para backend.
- Duplicar pantallas: se editan las existentes y se borra lo que quede sin uso.
- Dejar en el código simulados sin una interfaz de repositorio detrás. Cada simulado tiene que poder
  cambiarse por el real sin tocar las pantallas.

## Restricciones

- Flutter, Riverpod 3 y go_router, con la arquitectura por feature del repo (`CLAUDE.md`): capas
  `data`, `domain` y `presentation`; ninguna feature importa a otra; las pantallas reciben callbacks
  y el router compone.
- Riverpod 3 reintenta los providers por defecto: hay que desactivarlo en los que hacen I/O.
- No correr `pub upgrade`: las versiones del codegen están clavadas a mano.
- Trabajo por fases: ejecutar los comandos, pegar la salida real y parar al cierre de cada fase
  para el visto bueno.
- Los hooks del repo: `pre-commit` corre format y analyze; `pre-push` corre `make test`.

## Fuente de verdad del diseño

- Pantallas y caminos: `v3/grupos/*.tsx`. Cada pantalla trae sus `notas` de comportamiento.
- Piezas: `v3/kit.tsx`, `v3/pasos.tsx` y `v3/acciones.tsx`.
- Reglas de diseño y de textos: `v3/GUIA.md`, de cumplimiento estricto:
  - trato de usted;
  - títulos de 6 palabras como máximo;
  - sin palabras sueltas al final de una línea, y sin partir RIF, cédulas ni montos;
  - formatos `Bs. 1.250,00` y `30/09/2026`;
  - el RIF nunca «vence».
- Tokens: `src/styles/theme.css`. Son los mismos que ya están en `lib/core/theme` desde la fase 0.
- Cuando el código y las notas del prototipo no coinciden, manda lo que hace el código. Las
  inconsistencias detectadas están en el anexo B.

## Decidido

| Tema | Decisión | Quién |
|---|---|---|
| Rama y punto de partida | Seguir en `feat/redesign` sobre `ee1e099`. Se conservan los colores, Georama y los íconos Lucide; los componentes, el splash y el login se rehacen según el kit v3 | Ezequiel |
| Visibilidad de lo simulado | Visible en todos los flavors (dev, staging y prod), sin interruptor ni marca | Ezequiel |
| Cómo se simula | Se replican los casos del prototipo: respuestas según la cédula o el código escrito, el caso SNT-2026-004512, el botón «Demo: cambiar de rol», etc. | Ezequiel |
| Choque entre el flujo del diseño y el integrado | Manda el flujo del diseño. Cada llamada real existente se coloca en el paso del diseño equivalente. Lo que el diseño pide y el backend no da se simula y entra al listado | Claude (Ezequiel no objetó) |
| Textos | Los del prototipo, con trato de usted. Reemplazan al tuteo actual | Claude |
| Facturación | Se portan las pantallas, ocultas detrás de un interruptor de funciones como `FACTURACION=false` del prototipo | Claude |
| Usuario de ingreso | Se usa el campo del diseño (letra + número de cédula o RIF). Backend ya está habilitando el login con cédula o RIF. Mientras no lo despliegue, el campo acepta también el usuario del portal escrito a mano, para no dejar afuera a nadie real. Ese puente se quita al integrar y entra en el listado | Ezequiel; el puente, Claude |
| Pasos que el backend exige y el diseño no muestra | Se agregan con piezas del mismo kit: el captcha (`CodigoSeguridad`) donde el backend lo pide, el login posterior al `signup`, «Confirme sus datos» y la espera del expediente en la persona nueva, y cambiar clave por OTP. Cada uno entra en el listado para que backend permita quitarlo | Ezequiel (aceptó la recomendación) |
| Pasos de seguridad del diseño que nadie valida | **No se muestran ni se simulan.** Quedan fuera las preguntas secretas de `forgot` (backend las quitó el 2026-10-28) y la «clave actual» de `cambiar-clave`. Se sigue lo que hace el backend, y van al listado | Ezequiel |
| Reglas de la clave | Mismo diseño de `Requisitos` y `PasoClave`, pero con las reglas del endpoint de cada flujo: alta de 8 a 10, recuperación de 8 a 16, etc. La diferencia con el diseño va al listado | Ezequiel |
| Selector de perfiles | Solo aparece para quien tiene empresas reales en `/me`, y se entra con `signin/switch`. No hay empresas de ejemplo en el selector. El rol simulado arranca en **administrador** (cambiable con «Demo: cambiar de rol») | Ezequiel; el rol inicial, Claude |
| Comprobante del RIF | La pantalla `rif-digital` pasa al diseño v3. El **PDF descargado queda exactamente como está hoy**. El test congelado se ajusta para cuidar solo el PDF | Ezequiel |
| Validación de identidad | Solo con el SAIME. No hay «Validación asistida» en ningún resultado del SAIME | Ezequiel |
| Solicitar acceso a una empresa | Se conserva y queda simulado. Lo usa la persona que **no pertenece** a la empresa: no es socio, accionista, representante ni figura en SAREN. Backend está construyendo ese flujo | Ezequiel |
| Datos de la empresa | Razón social, RIF formateado y demás datos se muestran **solo después de un punto seguro**: la persona se identificó, inició sesión y quedó confirmado que pertenece a la empresa. Escribir el RIF nunca revela datos. Quien solicita acceso tampoco los ve. **Excepción desde el 2026-11-19:** «Vincular otra empresa» muestra la razón social en «¿Es esta empresa?», como el diseño (backend limitó esa consulta a 120 llamadas) | Ezequiel |
| Fiscalización | **No se implementa** (2026-11-04). Se retiran las 22 pantallas del grupo, incluidas `compartir-cartelera-fiscal`, `ayuda-antifraude` y `evaluacion-atencion`, y todas sus entradas: el cuarto acceso de Inicio, la sección de Servicios, la tarjeta «Fiscalización activa» del carrusel y la pregunta frecuente de ayuda. La fase 9 desaparece y el resto conserva su número | Ezequiel |
| Accesos rápidos de Inicio | Mi RIF, Mis pagos y Documentos del diseño, y Cartelera en el cuarto lugar, porque Fiscalización se retiró y Facturas está oculta | Ezequiel (2026-11-04) |
| Cadena de activación de la empresa | Solo `empresa-resumen-activacion` y `empresa-activada-final`, como diseño del resumen y del final reales del camino B. `empresa-encontrada-saren`, `seleccionar-activador` y `validar-activador-saime` no se portan: enseñan datos y personas del SAREN antes del punto seguro, y sus pasos ya los cubren el panel, el login y el onboarding | Ezequiel (2026-11-04) |
| Pantallas huérfanas | **No se colocan** las que ningún botón abre con ningún usuario (Ezequiel, 2026-11-04): ver el anexo B. «Olvidé mi información» se conserva: la app ya la tiene, es real y tiene su entrada en el login | Ezequiel; la entrada, Claude |
| Inicios y perfiles (fase 5) | La hoja «Ver la empresa como» incluye Administrador; el operador sigue oculto. El avatar sin empresas abre Perfil. Tocar el perfil en uso solo vuelve. La solicitud pendiente se muestra con el RIF, sin razón social. «RIF activo» solo con el comprobante real vigente. El acceso Cartelera dice «Documentos y compromisos». La pestaña Servicios personal se porta en la fase 5, con «Declarar» hacia Mis declaraciones hasta la fase 6. El menú de empresa va sin candados ni selector de rol y se borran «Acción restringida» y «Solicitar acceso» del menú. Las invitaciones del selector llegan en la fase 7 | Ezequiel (2026-11-04) |
| Ayuda (fase 10) | No se agrega `url_launcher`: el teléfono se copia y no hay fila de correo. La cita solo se abre desde Oficinas. No se portan `agregar-persona` ni `nueva-declaracion`. Facturación oculta con `FACTURACION`; el prototipo no trae sus pantallas | Claude (2026-11-04) |
| Empresa (fase 8) | Declaraciones y pagos siguen reales: no se portan borrador, nueva declaración ni autorizar pago. Las firmas son simuladas y no presentan nada. Solo el administrador gestiona accesos. Invitar y Vincular usan los casos del anexo C. Cambiar el rol confirma sin biometría | Ezequiel (2026-11-04) |
| Perfil y datos (fase 7) | La biometría es real. El tema oscuro no existe: va apagado. Editar perfil cambia correo y teléfono sin código. «Actualizar domicilio fiscal» abre Actualizar RIF con el domicilio marcado, y se retiran las pantallas viejas de edición. Mis empresas son las reales de la sesión; la invitación es simulada, con un solo almacén. Verificar identidad no envía la foto ni cambia el estado de la identidad | Ezequiel (2026-11-04) |
| Documentos, avisos, asesor, consultas y pagos (fase 6B) | «Renovar o actualizar» no se porta. El detalle de un aviso es una hoja, y una push abre el Centro con ella sin cambiar de perfil. El Centro sigue juntando todos los perfiles y filtra por las categorías de las preferencias. El detalle de una consulta muestra lo del prototipo. Mis pagos y Declaraciones toman el lenguaje v3 con los datos reales; en Servicios, «Declaraciones» reemplaza a «Declarar». Se borran `CertificateScreen` y `FraudHelpScreen` | Ezequiel (2026-11-04) |
| Cartelera, Calendario y RIF (fase 6A) | Pagar y declarar no se portan; «Mis pagos» sigue con los pagos reales (fase 6B). «Resolver ahora» no aparece en una declaración ni en un compromiso; en el resto abre Documentos. Las filas de ejemplo de «Declaraciones» no se muestran. El encabezado de la Cartelera lleva el mes actual y los pendientes reales, y su resumen cuenta los documentos de Mi cartelera, como el Inicio. El certificado QR abre la pantalla pendiente hasta la fase 10. Descargar arma el PDF del prototipo por la hoja del sistema. El recordatorio queda en memoria. Actualizar RIF no pide código (el backend no lo exige, comprobado el 2026-11-04), no muestra número de solicitud y, si un cambio falla, el resultado lo dice por campo. El Calendario va sin la nota demo. En la fase 6B, «Declaraciones» queda en Servicios con el estilo v3 | Ezequiel (2026-11-04) |

## Cómo se construye

### Piezas (kit v3 en Flutter)

Cada pieza de `kit.tsx`, `pasos.tsx` y `acciones.tsx` pasa a ser un widget en `lib/core/widgets`.
Se reemplazan los actuales equivalentes; no se duplican. La lista está en el anexo A.

Se llevan los tipos de pantalla del prototipo y nada fuera de ellos:

- `PantallaProceso`: encabezado azul compacto con los pasos y una hoja clara encima.
- `PantallaInterna`: flecha y título de 28.
- `PantallaPestana`: logo y acciones arriba, más la barra inferior.
- `Resultado`.

Los éxitos intermedios usan el aviso emergente (toast de 3,5 s). Los errores van en línea.

El gesto de volver: flecha redonda integrada, deslizar desde el borde y atrás del sistema. Las raíces
de pestaña y el ingreso no tienen flecha.

### Navegación

- **Barra inferior de 5 pestañas, igual para los dos perfiles:** Inicio, Cartelera, Calendario,
  Servicios y Perfil. Lo que cambia son los destinos según el perfil:

  | Pestaña | Personal | Empresa |
  |---|---|---|
  | Inicio | `home` | `home-empresa` |
  | Calendario | `calendario` | `empresa-calendario` |
  | Servicios | `servicios` | `empresa-menu-mas` |

  Hoy el shell tiene 6 ramas, con 4 pestañas visibles. Se rehace con 5.
- Cada id del prototipo tiene su ruta de go_router. Los estados internos que el prototipo abre por
  parámetro (`?paso=`, `?hoja=`, `?estado=`) se vuelven estado de la pantalla y **no** necesitan
  ruta propia.
- Las pantallas huérfanas del prototipo (anexo B) no se portan.

### Real y simulado por grupo

Real = endpoint existente. Simulado = repositorio `Demo*` en todos los flavors.

| Grupo del prototipo | Real hoy | Simulado |
|---|---|---|
| acceso: `login`, `forgot`, `crear-*` | Login con captcha, `signin` y `/me`; huella; «Olvidó su contraseña» con `password-recovery/*` | Estados «bloqueada» y «sin conexión» si el backend no los distingue; «Ingresar con llave de acceso» se mapea a la huella actual |
| pn-nueva: `ob-cedula-nueva` … `ob-cuenta-creada` | `onboarding/identification`, `onboarding/session`, SAIME/BCS, OTP de contactos, padrón e inscripción con `cierre-natural`, `auth/signup`, catálogos de domicilio | Foto de la cédula y foto del rostro (ya hoy son demo) |
| procesos, persona existente: `ob-ex-*` | `signin`, `profile/me`, `inscripciones/busqueda`, identificación y SAIME, OTP y `PUT email/phones/addresses` | Fotos. «Actualizar mi clave» es real: usa el flujo por código de Perfil (Ezequiel, 2026-11-03) |
| procesos, empresa existente: `login-pj-existente`, `home-empresa-limitado` y sus ramas | Camino A: `legal/identification-company`, `onboarding/identification`, `signin`, `legal/join-person` y `legal/activate-company`, más `signin/switch`. Una persona que pertenece a la empresa se vincula y activa al momento, como hoy | Persona que no pertenece: solicitar acceso con rol, solicitud pendiente o rechazada, aprobación del administrador. Las cédulas de prueba 11111111 a 66666666 recorren los casos del anexo C. Cualquier otra cédula va por el camino real |
| procesos, activar empresa: `activar-empresa-rif` … | Camino B: SAREN (la cédula tiene que estar entre sus personas), datos de la empresa, dirección, actividad, `legal/unregistered/*` e inscripción. Los formularios de datos, dirección y actividad no están en el diseño: se conservan con el estilo nuevo | «Empresa ya activa» si el backend no lo dice |
| inicio y empresa: `home`, `home-empresa`, `selector-perfiles`, `perfil-transicion` | `/me` (empresas vinculadas), `profile/me`, `compromisos` y `transacciones`; cambio de perfil real | Carrusel «Para usted hoy» y «Su empresa hoy»; roles (administrador, representante, contadora, accionista y operador) y lo que habilita cada uno; tareas; solicitudes pendientes |
| servicios: cartelera, calendario, obligación, RIF, declaración, pago, documentos, notificaciones, consultas, asistente | Compromisos (cartelera y calendario), comprobante del RIF (`profile/me`, PDF local), actualizar el RIF (`PUT addresses/email/phones`) | Requerimientos y certificado QR; declarar el IVA; pagar; documentos; notificaciones; consultas; asistente |
| perfil-datos | `profile/me`; domicilio con catálogos y `PUT`; contactos | Seguridad, sesiones activas, empresas e invitaciones, otras direcciones, verificación de la cédula con OCR, preferencias de notificaciones, editar foto |
| empresa: usuarios autorizados, invitar, operador, tareas, declaraciones, pagos, firmas, establecimientos, expediente, actividad, estructura, vincular | Declaraciones y pagos del perfil propio (`transacciones` y `no-conciliados`) | Todo lo demás |
| ayuda: centro de ayuda, soporte, chat, términos, reportar, cita asistida, certificado QR, cambiar clave, editar perfil, agregar persona, nueva declaración | Cambiar clave (`password-recovery` con la cuenta de la sesión, como hoy) | Todo lo demás |

Cuando una pantalla mezcla datos reales y simulados, la regla de hoy se mantiene: datos reales del
perfil propio y demo para lo que el backend no da.

### Simulados

- **Patrón:** el que ya usa el repo. El repositorio abstracto vive en `domain`. `Demo*Repository`
  sale de un `*DemoSource`. El `*RepositoryImpl` elige el real cuando existe. Las esperas simuladas
  imitan los tiempos del prototipo.
- **Escenarios del prototipo:** se centralizan en un solo lugar de datos de prueba por feature, con
  las tablas del anexo C.
  - Las respuestas que dependen de **lo que se escribe** funcionan igual para cualquier usuario
    real. Ejemplos: la cédula al invitar, la cédula en «quién ingresa» y el RIF al vincular.
  - Las que dependen de **quién inició sesión** en el prototipo (Mariana, el administrador
    V-10000000-1, las personas V-11111111 a V-66666666) no existen en el backend real. Se resuelven
    así:
    - el contenido personal simulado (carrusel, documentos) es el de Mariana para
      cualquier usuario real, con el nombre y el RIF reales encima;
    - el perfil empresa solo existe para quien tiene empresas reales y entró con `signin/switch`.
      Ahí, el contenido simulado es el de Comercializadora Horizonte con los datos reales de la
      empresa encima. El rol simulado arranca en **administrador** y se cambia con «Demo: cambiar
      de rol»;
    - el estado del vínculo con la empresa sale de la cédula escrita en «quién ingresa», solo para
      las cédulas de prueba (anexo C).
- **Estado de la demo:** los cambios que hace el usuario (aprobar una solicitud, firmar, declarar el
  IVA) viven en memoria durante la sesión y se pierden al cerrarla, como en el prototipo. Se incluye
  «Demo: restablecer los datos de prueba» donde el prototipo lo tiene.

### Fases

Cada fase termina con analyze y tests en verde, capturas del simulador al lado del prototipo en las
mismas pantallas, y la salida real pegada. Se para hasta el visto bueno.

| Fase | Contenido |
|---|---|
| 0 | Kit v3 en Flutter (anexo A), shell de 5 pestañas, `Cargando` y la transición «Preparando…» / «Cambiando a…», aviso emergente, hoja inferior y acciones (PDF, compartir, recordatorio, confirmación biométrica). Base de escenarios simulados. Una galería de piezas en dev para compararlas con el prototipo |
| 1 | Acceso: splash, `login` con sus estados, `forgot`, `crear-activar`, `crear-pn` y `crear-pj`. Real |
| 2 | Persona natural nueva (`ob-*-nueva`, prueba de vida, `ob-revision-nueva`, `ob-credenciales-nueva`, `ob-biometria`, `ob-cuenta-creada`, `notif-consent`). Real |
| 3 | Persona existente (`ob-ex-*`). Real, salvo fotos |
| 4 | Acceso empresarial y activación de la empresa (caminos A y B reales; vínculos y solicitudes simulados) |
| 5 | Inicio personal y de empresa, selector de perfiles, cambio de perfil, roles y tareas |
| 6 | Servicios (cartelera, calendario, obligación, RIF, declaración, pago, documentos, notificaciones, consultas, asistente) |
| 7 | Perfil y datos (perfil, seguridad, biometría, empresas, domicilios, cédula, notificaciones, editar perfil, cambiar clave) |
| 8 | Empresa (usuarios autorizados e invitaciones, operador, declaraciones, pagos, firmas, establecimientos, expediente, actividad, estructura, vincular empresa) |
| 9 | Retirada: fiscalización no se implementa |
| 10 | Ayuda; facturación oculta; limpieza de pantallas viejas sin uso; docs de features; **listado de simulados para backend** |

El orden pone primero lo que tiene integración real (fases 1 a 4). Así el riesgo de perder algo se
ve pronto.

## Lo que queda al constructor

- Nombres en Dart y en qué feature cae cada pantalla nueva. Ayuda y servicios pueden ser features
  nuevas.
- Cómo se reparte cada fase en tareas y commits.
- Qué tests escribir, con el mínimo de un widget test por pantalla nueva (sus estados y a dónde
  navega) y la actualización de los tests que se rompan.
- Cómo se toman las capturas comparativas: simulador + `simctl` para la app y Playwright para el
  prototipo con el mismo hash. `?quieto=1` congela las esperas.
- Qué widgets actuales se borran cuando el kit v3 los reemplaza.

## Pendiente de decidir (Ezequiel)

Nada por ahora.

## Anexo A: piezas del kit

**Texto y datos:** `unir` (sin palabras sueltas), `Dato`, `fmtRif`, máscaras de RIF, cédula y
teléfono.

**Acciones:** `Boton` (institucional, secundario, outline, ghost, peligro, peligro-suave, claro;
sm, md, lg; ícono, flecha, cargando), `Enlace`, `BotonAtras`, `BotonRedondo`, `BotonEncabezado`
(campana con contador) y `AvatarPerfil` (iniciales; la empresa con mini edificio).

**Campos:** `Campo`, `SoloLectura`, `Selector` (hoja con buscador), `CampoDocumento` (letra y
número), `CampoRif`, `Segmento`, `Casilla`, `TarjetaOpcion`, `CodigoVerificacion` (6 casillas,
«Pegar código») y `CodigoSeguridad` (captcha).

**Mensajes y estados:** `Alerta`, `Etiqueta`, `SelloVerificado`, `TextoVerificado`, aviso emergente,
`Vacio` y `Cargando`.

**Estructura:** `HojaInferior`, `PanelMarca`, `CarruselHoy` (automático cada 5,2 s), `EncabezadoProceso`,
`Titulo`, `Pantalla` (pie fijo), `Ayuda`, `PantallaProceso`, `PantallaInterna`, `PantallaPestana`,
`EncabezadoApp` (translúcido al desplazar) y `BarraPestanas`.

**Contenido:** `Resultado`, `CredencialRif`, `Logros`, `Tarjeta`, `Seccion`, `PiezaIcono`, `Fila`,
`Lista`, `AccesosRapidos`, `Datos` y `Separador`.

**Pasos:** `PasoContacto`, `PasoPruebaVida`, `PasoFotoCedula`, `PasoFotoRostro`, `PasoDomicilio`,
`DomicilioConfirmado`, `Requisitos` y `PasoClave` (8 a 14 caracteres, mayúscula, minúscula, número
y símbolo), `ClaveLista`, `PasoBiometria` y `AvisoBiometrico`.

**Acciones de documento:** PDF de una página con avance en el botón, compartir (hoja del sistema),
`Recordatorio` (hoja de cuándo y por dónde) y `Confirmar` (resumen, biometría y listo).

**De los grupos:** `Avatar`, `FilaPersona`, `AreaTexto`, `HojaRoles`, `TarjetaPerfil`, `CodigoQR` y
`TarjetaQR`, `LineaTiempo`, `FilaMarcable`, `Mapa` e `Interruptor`.

## Anexo B: huérfanas e inconsistencias del prototipo

**Huérfanas** (solo se abren por dirección). Ninguna se porta, y ningún plan de las fases siguientes las incluye. Comprobado en el código de `v3/` el 2026-11-04: las únicas llegadas a ellas vienen de otra huérfana:

- `splash` (la app abre en `login`);
- `otp` y la cadena `ob-consent` … `ob-confirm` (identidad digital en 8 pasos);
- `olvide-mi-informacion` y `preguntas-secretas-info`;
- `certificado` (certificado electrónico);
- `domicilio-mapa`, `domicilio-datos` y `domicilio-confirm`;
- `empresa-reg`, `empresa-personas`, `empresa-docs`, `empresa-ocr` y `empresa-confirm`;
- `empresa-encontrada-saren`, `seleccionar-activador`, `validar-activador-saime`,
  `empresa-resumen-activacion` y `empresa-activada-final`;
- `empresa-accion-restringida` y `empresa-solicitar-acceso`;
- `invitacion-recibida`, `operador-suspender` y `trazabilidad-empresa`.

**Inconsistencias.** Se resuelven así salvo que Ezequiel diga otra cosa:

1. «Continuar» de `domicilios` a `rif-actualizar` no marca el intento «domicilio», aunque la nota lo
   promete. → Se marca.
2. La nota de `ob-cedula-nueva` promete la hoja «Usted ya tiene cuenta», que el código no tiene. →
   Se muestra si el backend responde que la cédula ya tiene cuenta.
3. Las invitaciones viven en dos almacenes separados (`perfil-empresas` y `selector-perfiles`). → Un
   solo almacén.
4. El representante tiene el permiso de personas, pero para él la gestión de accesos es de solo
   lectura (depende de la sesión de administrador). → Se respeta tal cual: solo el administrador
   gestiona.
5. V-11111111 se llama «Andrea Méndez» en un archivo y «Carlos Rivas» en otro. → Andrea Méndez.
6. Cerrar sesión no limpia el estado de la demo. → Se limpia.
7. Con otra persona activa, el selector sigue mostrando a Mariana. → Muestra la persona y las
   empresas de la sesión real.
8. `login-pn-pj` entra a la empresa sin «Preparando…». → Se agrega.

## Anexo C: escenarios simulados

Las fuentes son `v3/datos/*.ts` y el archivo de usuarios de prueba.

**Quién ingresa a la empresa** (`home-empresa-limitado`, cédula escrita):

| Cédula | Estado | Recorrido |
|---|---|---|
| 11111111 | vinculada, cuenta completa | entra a la empresa |
| 22222222 | vinculada, cuenta pendiente y sin clave | actualización con creación de clave → empresa |
| 33333333 | sin vínculo, cuenta completa | ingresa → solicita acceso → pendiente |
| 44444444 | sin vínculo, cuenta pendiente | activa → actualización → solicita acceso |
| 55555555 | solicitud pendiente | ve su estado |
| 66666666 | solicitud rechazada | ve el rechazo |
| otra | — | camino real (identificación, login, `join-person` y `activate-company`). Si la persona no pertenece a la empresa, va a solicitar acceso (simulado) |

En todas, el login personal es el real. La cédula de prueba decide solo los estados que el backend
no da.

**Invitar usuario** (cédula escrita):

| Cédula | Resultado |
|---|---|
| 33333333, 66666666 | se puede invitar |
| 11111111 | ya tiene acceso |
| 22222222, 44444444 | activación pendiente |
| 55555555 | solicitud pendiente |
| ya invitada | invitación pendiente |
| otra | no tiene cuenta |

**Vincular empresa** (RIF escrito):

| RIF | Resultado |
|---|---|
| J-40987654-2 | se puede pedir |
| J-00000001-1 | ya tiene acceso |
| J-00000002-2 | tiene invitación |
| otro | no encontrada |

**Códigos y casos:**

- Caso de reporte: SNT-2026-004512.
- OTP de las pantallas simuladas: 123456.
- Los OTP reales siguen siendo los del backend.

**Roles en la empresa:**

| Rol | Puede | Ve |
|---|---|---|
| administrador | gestionar accesos | — |
| representante | firmar y autorizar pagos | — |
| contadora | crear declaraciones | — |
| accionista | solo consultar | — |
| operador | — | solo con facturación activa |

El carrusel y el cuarto acceso rápido cambian según el rol, como en `datos/avisos.ts` y
`datos/empresa.ts`.
