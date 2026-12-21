# SeniatApp: diferencias entre el diseño final (21/11/2026) y la app

- **Diseño:** `diseños/SeniatApp 2` (ZIP del 21/11, commit 1a86a56 del prototipo, `src/app/v3`). Manda `DECISIONES.md`.
- **App:** `app-contribuyente-mobile`, rama `dev`, incluidos los cambios sin commitear (bienvenida v5, fase 3).
- **Backend:** `core-backend` `origin/develop` e8cc6afb, en solo lectura.
- **Fuera del análisis:** los captchas, lo apagado (Facturación, Declarar, Asesor y Fiscalización), salvo que la app lo muestre, y los archivos de video, que todavía no llegan.
- **Cómo se hizo:** leyendo el código de los tres lados. No se probó en el simulador. Cada hallazgo tiene un ID y su ficha completa (archivo:línea del diseño y de la app, texto literal, endpoint) en los anexos del final.

Prefijos de los ID:

| Prefijo | Área | Anexo |
|---|---|---|
| ACC | Ingreso, cuenta, bienvenida, alta de persona natural, Recuperar mis datos, onboarding pendiente | 1 |
| INI | Inicio de persona, barra, Servicios, Cartelera, Calendario, Mi RIF, notificaciones, carrusel | 2 |
| EMP | Mis empresas, hoja «Cambiar de perfil», ficha, «Cambiando a…», Solicitudes e invitaciones, Vincular | 3 |
| PJ | La empresa por dentro: inicio, roles, Servicios, tareas, Personas y accesos, estructura, establecimientos, actividad, Mi expediente | 4 |
| EDC | Estado de cuenta (antes «Mis pagos») y Pagar por internet | 5 |
| PER | Perfil, seguridad, domicilios, ayuda, soporte y videos | 6 |
| PRO / KIT | Acceso y activación de empresa / componentes compartidos y barrido de textos | 7 |

---

## 1. Lo urgente: la app dice hoy cosas falsas o prohibidas (P0)

Todo esto se arregla **solo en la app**: quitando, ocultando o cambiando el texto. Revisé a mano los seis primeros y se confirman.

| # | Qué | Dónde (app) | ID |
|---|---|---|---|
| 1 | La pastilla «RIF activo» bajo el saludo del Inicio. Además hay código muerto con «Vencido»/«Vigente»/«venció» del RIF | `personal_home_view.dart:94`; `dashboard_shared.dart:135-146` | INI-01, KIT-11 |
| 2 | El selector de perfil pinta «3 tareas», «2 declaraciones» y «Cartelera al día» fijos e iguales en todas las empresas | `profile_selector_screen.dart:311-326` | EMP-05 |
| 3 | Con sesión real, el inicio de la empresa dice «Administrador PJ Demo, administrador empresarial», y Mis tareas lo repite en el subtítulo | `company_home_view.dart:75-79`; `company_tasks_screen.dart:166`; `company_role.dart:52` | PJ-01, PJ-24 |
| 4 | Fila fija «Ver el estado de la empresa… Carlos Rivas» en Mis tareas, y la pantalla «Estado de la empresa» con «Declaraciones: 2 por presentar», en cualquier empresa | `company_home_view.dart:91-103`; `company_status_screen.dart` | PJ-02, PJ-03 |
| 5 | «Representante legal · Firma documentos y autoriza pagos.», «Contador externo» y «Contadora externa» | `company_access.dart:13-14`; `company_role.dart:85` | PRO-16, PJ-14, KIT-14 |
| 6 | Seguridad muestra «Verificar identidad» | `profile_screen.dart:231-237` | PER-01 |
| 7 | «Oficinas del SENIAT» abre «Validación asistida»: agenda una cita que no existe y entrega el comprobante falso `CITA-2026-018734` | `support_contact_screen.dart:74-80`; `assisted_validation_screen.dart` | PER-24 |
| 8 | El chat con «Andreína, asesora» responde con frases fijas («Ya revisé tu cuenta y está activa») | `support_chat_screen.dart` | PER-25 |
| 9 | Reportar un problema (y reclamo, discrepancia y corrección) da el número de caso «SNT-2026-004512» sin enviar nada | `report_problem_screen.dart:63-100` | PER-26, ACC-20 |
| 10 | El recordatorio dice «Te avisaremos 3 días antes» y nunca avisa (está solo en memoria) | `obligation_detail_screen.dart:105-107` | INI-42 |
| 11 | «Declaraciones» como consulta en Inicio de empresa, Servicios de persona y de empresa, y sus rutas | `company_home_view.dart:120-125`; `services_screen.dart:75-80`; `company_more_screen.dart:90-95`; `company_workspace_routes.dart:112-124` | PJ-05, PJ-18, PJ-31, INI-13 |
| 12 | «Mis pagos» sigue vivo en toda la app (título, rutas, accesos, Servicios, Pagadas, carrusel, tareas, notificaciones) | ver EDC-01 a EDC-09 | EDC-01 |
| 13 | Fuente «SENIAT y SAIME» en la cédula de quien entra por una empresa | `account_recovery_routes.dart:311` | PRO-11, KIT-16 |
| 14 | Recuperar mis datos anuncia «Domicilio fiscal · Confírmalo o corrígelo» y cierra con «Domicilio fiscal confirmado», pero nunca lo pide | `recover_data_intro_screen.dart:93-97`; `recover_data_done_screen.dart:80` | ACC-09 |
| 15 | El onboarding pendiente cierra con «Clave nueva creada» sin haber pedido clave | `recover_data_done_screen.dart:79` | ACC-11 |

Hay además dos P0 que **dependen de backend** (sección 3): el rol real dentro de la empresa (B-01: hoy con sesión real cualquiera invita, aprueba y revoca) y el texto «cualquier accionista puede aprobarla», que el servidor no cumple (B-02).

---

## 2. Lo que depende solo de ti (app)

Ordenado por área, de mayor a menor prioridad. Cada línea apunta a su ficha en los anexos.

### 2.1 Ingreso, bienvenida y alta (anexo 1)
- **P1**
  - ACC-01: «Crea o reactiva tu cuenta digital» va **arriba**, dentro del encabezado azul y antes de «Inicia sesión». Hoy va debajo del formulario. También hay que corregir `docs/features/auth.md:394`.
  - ACC-10: el onboarding pendiente del diseño es «Actualización de datos», en 6 pasos:
    - Intro «Antes de empezar», con su lista («Se conserva tu usuario actual»…) y el botón **Comenzar actualización**.
    - Cédula con OCR.
    - «Revisa tu información», con los términos y la fila «Vinculación empresarial».
    - «¿Deseas actualizar tu clave?», con **Conservar mi clave actual** / **Actualizar mi clave**.
    - Final «Tu cuenta está actualizada», con 5 logros.

    La app usa el recorrido de reactivación (decisión del 11/11; ver la sección 4).
  - ACC-09 y ACC-11: los dos finales falsos de la sección 1. La otra salida para ACC-09 es pedir el domicilio con `addresses/me`, que ya funciona después de la clave.
- **P2**
  - ACC-02: espacio entre el logo y «SeniatApp»: `clamp(24px,5dvh,44px)`, y el logo con `clamp(133px,17.25dvh,152px)`.
  - ACC-08: quitar «¿Ya tienes usuario? Inicia sesión» de «Crea tu usuario y tu clave».
  - ACC-13: «Créala con «Soy nuevo, no tengo cuenta»» nombra una opción que ya no existe y usa comillas.
  - ACC-14: textos de `rd-identidad-pj`.
  - ACC-15: subtítulo «Te enviamos un código por SMS.»
  - ACC-16 y KIT-06: el RIF va **sin guiones** en toda la app. `formatRif` lo usan 23 sitios y los datos de demo.
  - ACC-19: con el permiso de cámara negado falta **Generar un reclamo**.
  - ACC-21: regla de 30 días en «Ahora no» de la biometría.
  - ACC-22: **Inicia sesión** va en el pie fijo de «¿Cómo has usado…?».
  - ACC-23: «Usa tu usuario y tu clave de siempre.»
  - ACC-24: comillas en «Reenviar».

### 2.2 Inicio, Servicios, Cartelera, Calendario, Mi RIF y notificaciones (anexo 2)
- **P1**
  - INI-04: Accesos rápidos.
    - Con empresas: **Mi RIF**, **Estado de cuenta · Transacciones y compromisos** y **Mis empresas · Accesos y solicitudes**.
    - Sin empresas: se quita **Mis empresas**.
    - Sale **Cartelera**, que repite la pestaña.
  - INI-05 y KIT-08: tarjeta deshabilitada «Facturación electrónica · Próximamente», con borde punteado. Con 3 accesos es la 4.ª de la grilla; sin empresas, una fila a todo el ancho. `QuickAccessGrid` no tiene esa variante.
  - INI-10: el avatar abre **siempre** la hoja «Cambiar de perfil», también sin empresas (ver EMP-01).
  - INI-12, INI-13 e INI-14: Servicios de persona.
    - Queda «Mi RIF y pagos» con Mi RIF y Estado de cuenta, y «Documentos» con Cartelera fiscal.
    - Fuera: Declaraciones y «Mi expediente» deshabilitado.
  - INI-19 (app): Pagadas de la cartelera de empresa abre Estado de cuenta.
  - INI-20: el Calendario abre en el mes y el día del primer compromiso no vencido. Hoy abre en hoy (14befa2d).
  - INI-21: «Próximos compromisos» se muestra siempre, sin los del día elegido. Hoy desaparece si el día tiene compromisos.
  - INI-30: **Activar notificaciones** enciende las 5; **Ahora no** no apaga ninguna. Hoy guarda 2, o ninguna.
  - INI-31 e INI-32 (= PER-28):
    - Preferencias con el aviso «Todas las notificaciones llegan a tu bandeja de **Notificaciones**. Aquí eliges cuáles te avisan también en el teléfono.»
    - 4 interruptores: Obligaciones y vencimientos, Seguridad de la cuenta, Comunicaciones oficiales, Campañas informativas y educativas.
  - INI-39: destinos de notificaciones. `PENDING_SIGNATURES` lleva a Firmas (apagado) y `PAYMENTS` a «Mis pagos».
- **P2**
  - INI-02: RIF sin guiones.
  - INI-08 (app): quitar el destino `declaraciones` y cambiar «Ver mis pagos» por «Ver estado de cuenta».
  - INI-09: ocultar la tarjeta «Sin informaciones». Hecho y revertido el 2026-11-23 por decisión de Ezequiel: la tarjeta se muestra si el backend la manda.
  - INI-11: flecha «Volver a donde estaba» en el título de las pestañas.
  - INI-15: bajada «Declaraciones recientes y RIF».
  - INI-16: borrar Consultas públicas.
  - INI-23: nota de autenticidad de Mi RIF.
  - INI-24: error de carga de Mi RIF.
  - INI-25: frases del PDF del comprobante (persona y empresa).
  - INI-27: textos de Actualizar RIF, entre ellos «Modifique» en usted.
  - INI-29: «Mantente al día».
  - INI-33: textos de más en Preferencias.
  - INI-37: **Marcar como leída**.
  - INI-38: vacíos del centro.
  - INI-41 y KIT-01: el toast.
  - INI-43 y EDC-31: **Compartir** manda el PDF, no texto.

### 2.3 Mis empresas y Cambiar de perfil (anexo 3)
- **P1**
  - EMP-01 a EMP-04: «Cambiar de perfil» es **solo una hoja inferior**: el 21/11 se eliminó la pantalla completa `/perfiles`.
    - Arriba, fijo: «Mi perfil personal»; con 6 o más empresas, el buscador.
    - Al pie, fijo: **Solicitudes e invitaciones** con su contador y **Vincular otra empresa**.
    - Fuera: «Seleccionar perfil», su subtítulo, el párrafo de «perfiles separados» y la lista de solicitudes dentro de la hoja.
  - EMP-06: fila de empresa.
    - Todas en una tarjeta blanca, filas de 64 px.
    - Avatar de 36 px gris con las iniciales; solo la empresa en uso en azul.
    - Nombre en 2 líneas y debajo solo el rol, o «En uso, accionista».
    - Sin RIF (salvo al buscar por RIF) y sin chevron.
    - A la derecha, la estrella y el número rojo.
  - EMP-08 y EMP-09: escala por cantidad.
    - 1 empresa: una fila. 2 a 5: lista compacta.
    - 6 o más: buscador sin tildes y con el RIF sin guiones, lo encontrado en negrita, grupos Favoritas y Todas en orden alfabético.
    - Más de 10: el foco va al buscador al abrir.
    - 20 o más: filtros «Todas N» y «Con pendientes N», y títulos por letra.
    - 200 o más: lista virtualizada.
    - Sin resultados: «Prueba con otro nombre o con el RIF» y **Vincular otra empresa**.
  - EMP-12: la pieza del pie se ve en cualquier perfil.
  - EMP-14: «Cambiando a {nombre}», **sin** «RIF …, perfil de empresa».
  - EMP-16 y EMP-17: en Perfil, «Mis empresas» es una sección propia que crece con la cantidad, y debajo va la pieza «Solicitudes e invitaciones» con el número en rojo.
    - 0 empresas: «Tus empresas aparecerán aquí cuando una te dé acceso.»
    - 1: tarjeta con **Cambiar a esta empresa**.
    - 2 o más: «Mis empresas (N)», **Ver todas (N)** y las 3 primeras.
  - EMP-18: falta la pantalla «Mis empresas» para administrar.
    - Subtítulo «Toca una empresa para ver su ficha.»
    - Buscador y filtros fijos arriba.
    - Desde 20 empresas, la hoja «Filtrar empresas»: Rol, Estado y Ordenar por (Nombre, Usadas recientemente, Con más pendientes).
  - EMP-19: falta la ficha de la empresa (hoja «Empresa»). La parte de la app: avatar, nombre, RIF, rol, **Cambiar a esta empresa** y **Marcar/Quitar favorita**. El resto depende de backend.
  - EMP-21: «Desde» **ya viene** en `GET /api/taxpayers/relationships/me` (`startedOn`) y la app no lo usa.
  - EMP-30: en Vincular, si ya tienes acceso, **Ir a la empresa** entra directo con «Cambiando a…». Hoy dice «Volver».
  - EMP-31 (app): en «Rol solicitado», solo **Autorizado** (06) y **Representante legal** (01), en un selector. Hoy hay 9 tarjetas.
  - EMP-33 (app): el resultado lleva la fila Cédula, el Estado como etiqueta ámbar y el botón **Volver a Cambiar de perfil**, que vuelve al Inicio personal con la hoja abierta.
- **P2**
  - EMP-13: hoja en 320/240 ms, al 90 % y con zona fija (= KIT-02).
  - EMP-23: quitar el **Vincular otra empresa** de más.
  - EMP-24: las solicitudes enviadas llevan el nombre de la empresa, no el RIF.
  - EMP-25: botones y Estado de la hoja de invitación.
  - EMP-29: volver desde el paso 1 de Vincular lleva a Perfil.
  - EMP-32: filas del paso 4.
  - EMP-34: RIF sin guiones.

### 2.4 La empresa por dentro (anexo 4)
- **P1**
  - PJ-04 y PJ-17: «Mis pagos» → «Estado de cuenta», en el Inicio y en Servicios.
  - PJ-07: acceso rápido **Mi expediente · Actas y documentos del SAREN**.
  - PJ-08: «Facturación electrónica · Próximamente».
  - PJ-13 y PJ-14: roles y textos según `RESUMEN_ROL`.
    - Administrador de accesos: «Invita, aprueba y revoca…».
    - Representante legal: «Representa a la empresa. En la app, consulta y descarga sus documentos.»
    - Autorizado: «Consulta la empresa y descarga sus documentos.»
    - Sin contador ni operadora visibles, sin % en el rol y sin los permisos `file`, `pay` y `sign`.
  - PJ-20 y PJ-57: «Mi expediente», no «Expediente societario».
  - PJ-23: subtítulos de las pantallas de empresa (empresa y RIF, sin «Administrador PJ Demo»).
  - PJ-25: datos de demo.
    - Fuera: «Firmar la declaración de IVA de julio», «Autorizar el pago al BCV» y «Preparar la declaración…».
    - «Licencia municipal por renovar» en lugar de «Actualizar…».
    - «Registro pendiente de Andrés León» solo para el accionista.
  - PJ-27: decidir si se quitan de Mis tareas la fila «Suma a tu equipo» y **Agregar sucursal**. En el diseño no están.
  - PJ-30: quitar «Firmas pendientes» (`/empresa/firmas`).
- **P2**
  - PJ-19 y PJ-21: textos de las filas de Servicios.
  - PJ-22: borrar el código de consultas.
  - PJ-28: vacío «Sin tareas pendientes / Cuando haya algo por hacer en esta empresa, aparecerá aquí.»
  - PJ-29: destinos de **Abrir**.
  - PJ-35 a PJ-39 y PJ-41: textos de Personas y accesos.
  - PJ-45: textos al invitar.
  - PJ-60: Calendario de empresa.
  - PJ-62: textos viejos de la demo.

### 2.5 Estado de cuenta (anexo 5)

Casi todo es app: los tres listados y el catálogo de impuestos **ya existen** en develop.

- **P1**
  - EDC-02 a EDC-06, EDC-08 y EDC-09: cambiar todas las entradas a «Estado de cuenta · Transacciones y compromisos».
  - EDC-10: segmento «Vista» con Transacciones y Compromisos; la empresa además No conciliados. Endpoints:
    - `GET /api/estado-cuenta/transacciones`
    - `GET /api/compromisos`
    - `GET /api/estado-cuenta/no-conciliados`
  - EDC-11: mostrar **todas** las transacciones. Hoy filtra a «pagos conciliados» con `codSituacion 20`.
  - EDC-12: la persona no ve no conciliados.
  - EDC-13 a EDC-16:
    - Fila con el título completo y debajo «{tipo}, {fecha}» y el monto; los negativos en rojo.
    - Agrupado por mes con el total del mes.
    - Resumen arriba con el monto a todo el ancho.
    - Buscador y «N resultados / Limpiar filtros».
  - EDC-17 y EDC-18:
    - Chips IVA, ISLR, **IGTF** y Retenciones, de selección múltiple.
    - La empresa además tiene la lista completa con buscador, de `GET /api/catalogos/impuestos` (viene en MAYÚSCULAS: hay que formatearla).
  - EDC-19 y EDC-20:
    - Hoja «Filtrar estado de cuenta», con **Ver N resultados**.
    - Atajos 3, 6 y 12 meses, y Fechas con un tope de un año.
    - Avisos «Escribe las dos fechas.», «La fecha final va después de la inicial.» y «El intervalo máximo es de un año.»
  - EDC-22 y EDC-23: detalle de transacción (las 9 columnas del portal más el titular) y detalle de compromiso con **Pagar por internet** y su nota.
  - EDC-29: quitar «Los pagos se ejecutan en tu entidad financiera o en el portal del SENIAT.»
- **P2**
  - EDC-28: los logos de los 8 bancos los consigues tú.
  - EDC-30: vacíos y error.

### 2.6 Perfil, seguridad y ayuda (anexo 6)
- **P1**
  - PER-02: fila «Aprende en un minuto» (7 videos, tarjetas de 132×172, **Ver todos**).
  - PER-03: orden del Perfil:
    1. Tarjeta del perfil.
    2. Videos.
    3. Mis empresas.
    4. **Solicitudes e invitaciones**.
    5. **Vincular otra empresa**.
    6. Mi cuenta (Datos personales y RIF, Domicilios).
    7. Seguridad.
    8. Comunicación.
    9. Soporte.
  - PER-04: quitar «Apariencia» (sección, ruta y pantalla).
  - PER-07: «Identidad verificada» puede salir ya en todos los ambientes con el claim `onboarding` del JWT. Hoy solo en dev.
  - PER-21: el Centro de ayuda empieza con «Videos cortos» y **no** lleva «Ver de nuevo qué cambia».
  - PER-22: preguntas frecuentes.
    - Negritas en lugar de comillas.
    - Cambian 3 respuestas: cartelera, pedir acceso y seguridad.
    - Faltan 2 preguntas: «¿Cómo le doy acceso a mi contador u otra persona?» y «Olvidé la clave de la empresa, ¿qué hago?».
  - PER-23: pantallas `videos-ayuda` (buscador, temas, «N resultados») y `video-ayuda` (reproductor a pantalla completa, pasos sincronizados).
  - PER-27: **Llamar** (`tel:`) y **Escribir un correo**. `url_launcher` ya está en `external_link_service.dart`; falta el correo oficial.
- **P2**
  - PER-05: quitar «Gestión empresarial» del perfil de empresa.
  - PER-06: borrar el código de «Completitud».
  - PER-08: RIF sin guiones.
  - PER-09: «Preferencias de notificaciones / Cuáles te avisan en el teléfono».
  - PER-13 y KIT-15: «rostro», no «reconocimiento facial».
  - PER-14 y PER-15: pantalla de biometría.
  - PER-17: comillas en el OTP.
  - PER-20: «Modifique».
  - PER-29: borrar las rutas de consultas y que el asistente no abra por enlace.

### 2.7 Acceso de empresa y componentes (anexo 7)
- **P1**
  - PRO-02: «La empresa ya fue activada…» sale **al buscar el RIF**, con la tarjeta de la empresa y **Iniciar sesión**, que lleva al acceso empresarial. `GET /api/onboarding/legal/company-activation/{rif}` es público y ya existe.
  - PRO-04 (app): solo 01 y 06 en «Rol solicitado».
  - KIT-01: el toast según §8.
    - 4 tonos, con una pieza de 40 px rellena del color del tono.
    - 6 s, o 9 s con acción; barra amarilla que se detiene al tocar.
    - Botón de acción opcional.
    - El más reciente arriba.
    - X arriba a la derecha, centrada solo si es una línea.
    - Animación de entrada y salida.
    - Hoy también se usa con tono de éxito para un error, en `notification_center_screen.dart:158`.
  - KIT-06: RIF sin guiones en toda la app.
  - KIT-08: variante «Próximamente» en `QuickAccessGrid`.
- **P2**
  - PRO-03: el panel del camino B oculta la empresa (ver la sección 4).
  - PRO-07, PRO-08, PRO-10 y PRO-12: textos (quedan «Identifique», «indique» y «Asociándolo»).
  - PRO-13: fila Estado.
  - PRO-14: invitación dentro del acceso empresarial (decidir).
  - PRO-15: `validar-cuenta-pn-pj`.
  - KIT-02: tiempos de la hoja.
  - KIT-03: segmento con ancho por texto en 13 px.
  - KIT-04: un valor largo va debajo de su etiqueta. Además hay dos componentes de datos, `DataList` y `KeyValueRow`.
  - KIT-05: `ResumenMontos`.
  - KIT-07: pieza para las negritas `**…**`.
  - KIT-09: «Copiar el usuario».
  - KIT-10: `docs/design-system.md`.
  - KIT-17: comillas en botones (listado línea por línea).

---

## 3. Lo que depende de backend (para pasárselo al equipo de backend)

Cada punto sale de varios hallazgos. Para cada uno: qué pide el diseño, qué hay hoy en `origin/develop` y el contrato propuesto. La columna «Pedido» indica si ya está en `docs/backend-pendientes.md`.

> **Desde el 2026-11-23 el estado de cada pedido se sigue en [backend-pendientes.md](backend-pendientes.md)**, que ya los lleva todos con su prioridad y su B-xx. Aquí quedan los contratos propuestos. El «Pedido: sí/no» de cada punto refleja el 2026-11-22. B-05 y B-17 ya no se piden.

### 3.1 Empresas, roles y accesos

**B-01 · Rol real de la persona dentro de la empresa** (P0). IDs: PJ-12, PJ-06, PJ-16, PJ-24, PJ-34, EMP-07, EMP-15, EDC-27. Pedido: sí, §7.2 y §10.6.
- **Diseño:** cuatro roles, cada uno con lo suyo.
  - Accionista: aprueba o rechaza solicitudes.
  - Representante legal: consulta, descarga y ve **Pagar por internet**.
  - Autorizado: consulta y descarga.
  - Administrador de accesos: invita, aprueba y revoca.
  - El rol decide los accesos rápidos, el carrusel, las tareas, Personas y accesos y **Pagar por internet**.
- **Hoy:** el JWT de `signin-switch` trae `cargo` (01-09, el menor), pero «no limita lo que se puede hacer». No hay permisos. La app simula siempre «administrador».
- **Contrato:**
  ```
  GET /api/taxpayers/companies/me/session
  200 {"company":{"rif":"J000000011","legalName":"Comercializadora Horizonte, C.A."},
       "person":{"rif":"V123456783","name":"Mariana Salas"},
       "role":{"code":"SHAREHOLDER","label":"Accionista"},
       "permissions":["APPROVE_ACCESS_REQUESTS","DOWNLOAD"]}
  ```
  - `role.code`: `SHAREHOLDER | LEGAL_REPRESENTATIVE | AUTHORIZED | ACCESS_ADMIN`.
  - `permissions` ⊂ `APPROVE_ACCESS_REQUESTS, INVITE_USERS, REVOKE_USERS, CANCEL_INVITATIONS, PAY_ONLINE, DOWNLOAD`.
  - Alternativa: los mismos datos como claims del JWT de `signin-switch` (`companyRole`, `companyPermissions`).
  - **Hay que decidir** qué rol de diseño corresponde a cada cargo SAREN (03 Directivo, 04 Comisario, 05 Administrador, 07 Pagador, 08 Apoderado, 09 Vocero) y cuál gana cuando la persona tiene varios.

**B-02 · Quién aprueba, invita y revoca** (P0: la app promete algo que el servidor no hace). IDs: PJ-33, PRO-05, EMP-31, EMP-33. Pedido: sí, §7.5.
- **Diseño:** «Se envía a los accionistas; cualquiera de ellos puede aprobarla». Invitar, revocar y cancelar invitaciones es del administrador de accesos. Los demás ven «Vista de solo lectura».
- **Hoy:** según la sección «Quién puede» de `relaciones/juridica/03-aprobar-solicitud.yml`, solo aprueban «la cuenta de la empresa o su representante legal». El accionista (02) recibe 403 en `02-solicitudes-empresa`, `03-aprobar`, `05-revocar`, `06-invitar` y `07-cancelar`.
- **Contrato:**
  - `GET` y `POST …/{id}/approve|reject` en `companies/me/relationship-requests`: aceptar el cargo 02 y el 10.
  - Invitar, `…/cancel` y `…/revoke`: solo el 10, la cuenta de la empresa y (por decidir) el representante legal.
  - Los demás: 403 `COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE`.

**B-03 · Cargo «Administrador de accesos» y roles que se pueden pedir u ofrecer** (P1). IDs: PJ-15, PJ-42, PRO-04, EMP-31. Pedido: no.
- **Hoy:** `GET /api/taxpayers/relationships/roles` devuelve los 9 cargos (01-09), y `natural/03-crear-solicitud` acepta cualquiera.
- **Contrato:**
  - Cargo nuevo `"10" ADMINISTRADOR DE ACCESOS`, que solo acepta `juridica/06-invitar-persona`.
  - `GET /api/taxpayers/relationships/roles?purpose=REQUEST` → `[{"code":"06","label":"Autorizado","default":true},{"code":"01","label":"Representante legal"}]`.
  - `?purpose=INVITE` → 06, 01 y 10, cada uno con su `summary`:
    - 06: «Consulta la empresa y descarga sus documentos.»
    - 01: «Representa a la empresa. En la app, consulta y descarga sus documentos.»
    - 10: «Invita, aprueba y revoca a los usuarios de la empresa.»
  - `POST relationship-requests/me` con otro código → 400 `RELATIONSHIP_ROLE_NOT_REQUESTABLE`.

**B-04 · Listado de las empresas de la persona con rol, %, desde, favorita y pendientes** (P1). IDs: EMP-11, EMP-20, EMP-07, EMP-19, INI-03. Pedido: en parte, §10.4, que hay que actualizar: sin declaraciones y con «por renovar».
- **Diseño:** «Las empresas y el rol vienen del SAREN al ingresar» y «los pendientes por empresa los calcula el backend». Hay personas con más de 50 empresas; el diseño virtualiza hasta 300.
- **Hoy:**
  - El claim `empresas` de `/api/auth/me` sale de relaciones del padrón o de la base nueva, no del SAREN.
  - `relationships/me` trae `startedOn`, pero no el %.
  - `participationPercentage` existe solo dentro del perfil de la propia empresa.
  - Los pendientes (`companies/me/tasks`, `obligaciones/cartelera`) son de la empresa del token: habría que hacer `signin-switch` a cada una.
- **Contrato:**
  ```
  GET /api/taxpayers/relationships/me/companies?page=0&size=500
  200 {"content":[{
        "company":{"taxpayerId":7562240,"rif":"J313371661","name":"EXICOL C.A"},
        "roles":[{"code":"02","description":"SOCIO"}],
        "designRole":"SHAREHOLDER",
        "since":"2010-05-18",
        "participationPercentage":55.0,
        "authorized":true,
        "favorite":false,
        "pending":{"tasks":3,"billboardToRenew":0,"total":3}
      }],"page":0,"size":500,"totalElements":52,"totalPages":1}
  ```
  - Una fila por empresa (no por relación).
  - `pending.total` = tareas + documentos de la cartelera por renovar, **sin declaraciones**.

**B-05 · Favoritas en la cuenta** (ya no se pide, 2026-11-22) (solo si se decide guardarlas en la cuenta y no en el teléfono, §12). ID: EMP-10. Pedido: no.
- `PUT` y `DELETE /api/taxpayers/relationships/me/favorites/{rif}` → 204. O, más simple, el campo `favorite` dentro de B-04.

**B-06 · Salir de una empresa** (P1). IDs: EMP-22, EMP-19. Pedido: no.
- **Diseño:** **Salir de esta empresa**, con resumen y confirmación con rostro o huella.
- **Hoy:** la persona no tiene cómo terminar su relación. `revoke` es de la empresa y `signin-switch` no mira `AUTORIZADO` (§7.3).
- **Contrato:**
  - `POST /api/taxpayers/relationships/me/companies/{rif}/leave` con `{"reason":null}` → `200 {"rif":"J313371661","endedRelations":[31208282],"endedOn":"2026-11-21"}`.
  - Errores: 404 si no hay relación vigente; 409 si es el último administrador de accesos o si la relación del SAREN no se puede cerrar (decidir).
  - Después, `signin-switch` rechaza esa empresa y el claim `empresas` la deja de traer.

**B-07 · Notificaciones de invitaciones** (P1). IDs: EMP-28, PJ-46, INI-35. Pedido: sí, §7.9.
- **Hoy:** `06-invitar-persona` dice que la persona «no recibe aviso». No hay eventos de aceptada, rechazada ni cancelada.
- **Contrato:**
  - Evento `COMPANY_INVITATION_RECEIVED` con target `COMPANY_INVITATIONS` y `data:{requestId, companyRif, companyName, role}`, para la persona invitada.
  - Al aceptarla o rechazarla, aviso al administrador que la envió; al cancelarla, a la persona invitada (§8).

**B-08 · Motivo opcional** en `companies/me/relationship-requests/{id}/reject`, en `…/revoke` y en `relationship-requests/me/{id}/reject` (rechazar una invitación). IDs: PJ-40, PJ-49, EMP-26. Pedido: §7.10, que hay que ampliar a `06-rechazar-invitacion`.
- El diseño no pide motivo al rechazar una invitación ni al revocar, y al rechazar una solicitud es «Motivo (opcional)», de hasta 180 caracteres.
- **Contrato:** aceptar `{}` o `{"reason":null}`.

**B-09 · Revisar a la persona antes de invitarla, y mensaje de invitación** (P1/P2). IDs: PJ-43, PJ-44, PJ-45. Pedido: no.
- `GET /api/taxpayers/companies/me/invitation-candidates?document=V-33333333` → `{"status":"CAN_INVITE","name":"Carla Villarroel","maskedDocument":"V-33***333"}`.
  - `status`: `CAN_INVITE | NO_ACCOUNT | ACTIVATION_PENDING | HAS_ACCESS | INVITED | HAS_REQUEST`.
- Campo `"message"` (hasta 180) en `POST companies/me/relationship-requests`, que se devuelve en `relationship-requests/me` y en la notificación.

**B-10 · Cambiar el rol de un usuario** (P1). ID: PJ-48. Pedido: sí, §7.8.
- `PATCH /api/taxpayers/companies/me/relationships/{personRif}` con `{"relationCode":"10"}` → 200; 409 si es el último administrador de accesos.

### 3.2 Contenido de la empresa

**B-11 · Tareas de consulta por rol** (P1). IDs: PJ-26, PJ-02. Pedido: sí, §10.1 (backend dijo que no está planificado).
- **Hoy:** `companies/me/tasks` solo trae `ADD_RELATED_PERSONS` y `ADD_BRANCHES`, y solo para la empresa o el representante.
- **Contrato:**
  - `GET /api/taxpayers/companies/me/tasks?view=role` → `{"tasks":[{"id","title","module","moduleLabel","origin","dueDate","priority","status","statusLabel","link"}]}`.
    - Filtrado por el cargo de la sesión y abierto a los 4 roles.
    - Ejemplos: «Registro pendiente de Andrés León» (accionista) y «Licencia municipal por renovar».
  - `POST …/tasks/{id}/reviewed` para **Marcar como revisada**.

**B-12 · Accionistas y beneficiarios** (P1). IDs: PJ-50, PJ-51, PJ-52. Pedido: no.
- **Hoy:** `GET /api/taxpayers/companies/me/shareholders` existe en tax-payer, pero **no está en el gateway** (`RouteCatalog.java`). `porcentajeAccionario` llega siempre `null` y no trae beneficiario ni estado de cuenta.
- **Contrato:**
  - Publicar la ruta en el gateway, para los 4 roles.
  - Respuesta:
    ```json
    {"personas":[{"rif":"V000000011","nombre":"MARIANA","apellido":"SALAS","tipoRelacion":"Accionista","porcentajeAccionario":55.0,"beneficiarioFinal":true,"cuentaSeniatApp":"ACTIVE|PENDING_REGISTRATION|NO_ACCOUNT"}],
     "representantes":[{"rif":"…","nombre":"…","vigencia":"INDEFINITE","cuentaSeniatApp":"ACTIVE"}],
     "beneficiariosFinales":[{"nombre":"Mariana Salas","porcentaje":55.0}],
     "actualizado":"2026-07-28"}
    ```
  - El criterio de beneficiario final sigue por confirmar (§12).

**B-13 · Mi expediente: documentos del SAREN, su PDF e historial** (P1). IDs: PJ-58, PJ-59. Pedido: en parte, §10.6b (historial y campos); los documentos no.
- `GET /api/taxpayers/companies/me/corporate-record/documents` →
  ```json
  {"documents":[{"id":"doc-1","name":"Documento constitutivo y estatutos sociales","type":"CONSTITUTIVE","typeLabel":"Documento constitutivo","subject":"…","office":"Registro Mercantil Primero del Distrito Capital","registeredOn":"2019-11-12","number":"18","volume":"42-A","pages":14,"source":"SAREN"}]}
  ```
- `GET …/documents/{id}/file` → `application/pdf`.
- `GET …/corporate-record/history` → `{"items":[{"date","action","actor","outcome"}]}`.
- Sumar a `corporate-record`: `registeredAddress`, `shareCapital`, `paidInCapital`, `lastUpdatedOn` y `solvency:{solvent,until}`.
- La lista de tipos de documento está por confirmar (§12).

**B-14 · Establecimientos** (P1/P2). IDs: PJ-53, PJ-54, PJ-55. Pedido: sí, §10.8.
- `POST companies/me/branches` hoy siempre da de alta el tipo 02, sin nombre ni fecha, y registra directo.
- **Contrato:**
  - Sumar al alta `tipoEstablecimiento` (`SUCURSAL | ESTABLECIMIENTO_COMERCIAL | DEPOSITO | OFICINA_ADMINISTRATIVA`), `nombre` y `fechaInicioActividades`.
  - La respuesta 201 trae `estadoVerificacion:"PENDING"`.
  - `addresses/me` trae, por establecimiento, `estadoVerificacion` y `cartelera:{estado,texto}`.

**B-15 · Actividad y auditoría: rol, módulo y resultado** (P2). ID: PJ-56. Pedido: sí, §10.5b.
- Cada fila de `companies/me/activity` suma `actor.role`, `module` y `outcome`.

### 3.3 Inicio, carrusel, cartelera y calendario

**B-16 · Carrusel «De interés» completo** (P1). IDs: INI-06, INI-07, INI-08, INI-09, PJ-09, PJ-10, PJ-11, EDC-07. Pedido: en parte, §11.1 (desplegarlo); las tarjetas nuevas no.
- **Hoy:** `GET /api/home/carousel` solo compone obligaciones, «Está al día» e informaciones.
  - Los textos están en usted («Su obligación de 30-IMPUESTO AL VALOR AGREGADO…»).
  - No hay texto del botón, ni id de obligación, ni tarjetas de empresa o rol.
- **Contrato** (misma forma `{cards:[…]}`):
  - Cada tarjeta suma `code` y `actionLabel`. Las de obligación traen `link:"obligacion/{id}"`.
  - Tarjetas nuevas de persona:
    - «Tu acceso a la empresa fue aprobado» (`SUCCESS`, **Ir a la empresa**).
    - «Solicitud de acceso pendiente» (`INFORMATION`, **Ver solicitud**).
    - «Un documento por actualizar» (`WARNING`, **Ver cartelera**).
  - Tarjetas nuevas de empresa, según el cargo de la sesión:
    - `ACCESS_REQUESTS_PENDING`, «Una solicitud de acceso por revisar» (**Revisar**; solo accionista y administrador de accesos).
    - `FISCAL_ADDRESS_APPROVED` (**Ver expediente**).
    - `BILLBOARD_STATUS`, «Cartelera: 8 de 10 documentos al día».
    - `WITHHOLDING_UNRECONCILED`, «Retención de IVA de junio por conciliar» (**Ver estado de cuenta**, `link:"estado-cuenta/no-conciliados"`).
  - Tutear las claves `carrusel.*` y usar el nombre corto del impuesto: «El IVA de septiembre 2026 venció el 15/10/2026».
  - Sin nada que mostrar: `cards: []`, no la tarjeta «Sin informaciones».
  - Agregar a `docs/rutas-internas-carrusel.md`: `estado-cuenta`, `estado-cuenta/compromisos`, `estado-cuenta/no-conciliados`, `empresa/personas/solicitudes`, `empresa/expediente`, `empresa/actividad`, `empresa/estructura` y `empresa/tareas`.

**B-17 · Cartelera fiscal de la persona: documentos recientes y su PDF** (en pausa desde el 2026-11-22, ya no se pide). IDs: INI-17, INI-18. Pedido: sí, §9.2.
- `GET /api/obligaciones/cartelera/recientes` → `{"rif":{"rif":"V123456783","emitido":"2022-07-22"},"declaraciones":[{"id":"348336204","impuesto":"30","titulo":"Declaración IVA, junio 2025","periodo":"202506","estado":"PRESENTADA","fechaPresentacion":"2025-07-20","pdfDisponible":true}]}`.
- `GET /api/declarations/{id}/pdf` → `application/pdf`, la misma planilla del portal.
- **Ojo:** antes hay que decidir si se vuelve al contenido del diseño (sección 4).

**B-18 · Calendario con vencidos** (P2). ID: INI-22. Responsable por obligación (P2, PJ-61), opcional.
- Hoy `obligaciones/calendario` trae solo los próximos 12 meses y sin vencidos. El diseño tiene la etiqueta «Vencido».

### 3.4 Estado de cuenta y Pagar por internet

**B-19 · PDF de la planilla del portal** (P1). IDs: EDC-24, EDC-32, INI-18. Pedido: no.
- **Diseño:** **Descargar** y **Compartir** entregan la MISMA planilla del portal; la app no arma la suya (§7).
- **Hoy:** ningún endpoint devuelve un PDF.
  - `TransaccionCuentaDto` trae `documentoDisponible` y `sistemaDeclaracion`, pero «el servicio no arma la URL».
  - `compromisos/planilla` y las planillas de declaraciones devuelven JSON.
- **Contrato:**
  - `GET /api/estado-cuenta/transacciones/planilla?idDocumentoOrigen=348191602&nroDocumento=2500544970` → `application/pdf`, con `Content-Disposition: attachment; filename="planilla-2500544970.pdf"`.
  - Para un no conciliado: `GET /api/estado-cuenta/no-conciliados/comprobante?nroDocumento=…` → PDF.
  - Errores: 404 `ACCOUNT_DOCUMENT_NOT_FOUND`; 403 si el documento es ajeno.
  - Si no hay PDF, `documentoDisponible:false` y la app oculta los dos botones.

**B-20 · No conciliados: banco y referencia** (P1). ID: EDC-25. Pedido: no.
- `PartidaNoConciliadaDto` no los trae. **Contrato:** sumar `"banco":"Banco de Venezuela"` y `"referencia":"PAG-2026-07-0412"`, o confirmar que `nroDocumento` es la referencia.

**B-21 · Revisar en dev que lleguen `fechaOperacion` (transacciones) y `fechaVencimiento` (compromisos)** (P1). IDs: EDC-13, EDC-14, EDC-21.
- La consulta nueva los lee, pero los ejemplos de los yml y `docs/backend-api.md:937-940` todavía los muestran `null`.
- Sin ellas no se puede agrupar por mes, ordenar por vencimiento ni marcar la urgencia.

**B-22 · Pagar por internet** (P1). ID: EDC-26. Pedido: no. Además es una pregunta (sección 4).
- **Hoy:** `GET /api/catalogos/bancos-recaudadores` da **21** bancos con la portada de cada banco, por ejemplo `https://www.bancamiga.com/`, sin datos de la planilla. El diseño pide **8**, en este orden: Bancamiga, Bancaribe, Banco de Venezuela, Banco del Tesoro, Banco Digital de los Trabajadores, Banco Plaza, Banplus y Bancrecer.
- **Contrato:**
  ```
  GET /api/compromisos/pago-electronico?idCompromiso=339752746
  200 {"idCompromiso":339752746,"forma":"99016","planilla":"2690000072","monto":2565767,"fechaVencimiento":"2026-09-11",
       "bancos":[{"nombre":"Bancamiga","logo":"https://…","url":"https://…?planilla=2690000072&monto=2565767.00"}]}
  ```
  - Si los bancos no aceptan parámetros, `url` es la portada y la hoja muestra la forma y la planilla para copiarlas.
  - No encontré el portal (`CompromisoPagoPJ.tsx`) en ningún repositorio local: no pude ver qué servicio usa su opción «Electrónica».

### 3.5 Cuenta, seguridad y notificaciones

**B-23 · Usuario nuevo: disponibilidad, propuestas y reglas** (P1). IDs: ACC-05, ACC-06, ACC-07. Pedido: §5.5 pide las propuestas como opcionales; DECISIONES las hace obligatorias. La disponibilidad y las reglas no están pedidas.
- **Hoy:** no hay endpoint de disponibilidad (`UsernameAvailability` solo se usa dentro de `completion`). El 409 `username_taken` llega sin `suggestions`. `ChosenUsername` acepta de 1 a 25 caracteres y no compara con la cédula ni el RIF.
- **Contrato:**
  - `POST /api/onboarding/process/new-person/username-availability` con `{"sessionToken":"…","username":"msalas85"}` → `200 {"available":false,"reason":"TAKEN","suggestions":["msalas1985","marianas2026","mariana85"]}`.
    - `reason`: `null | INVALID_FORMAT | CONTAINS_DOCUMENT | TAKEN`.
  - El 409 de `completion` también trae `suggestions`.
  - Reglas: de 6 a 20, letras y números, sin los dígitos de la cédula ni del RIF; si no, 400 `onboarding.new_person.username_invalid`.

**B-24 · Aviso de nuevo inicio de sesión con «Sí, soy yo» / «No soy yo»** (P1). IDs: ACC-12, INI-36. Pedido: no.
- **Hoy:** existe el tipo `SEGURIDAD`, pero nadie lo publica y no hay forma de responder.
- **Contrato:**
  - En `signin`, desde un dispositivo nuevo, se publica `{type:"SEGURIDAD",title:"Nuevo inicio de sesión",description:"Inicio de sesión desde {dispositivo} en {ciudad}. ¿Eres tú?",data:{sid,device,city,at}}`.
  - `POST /api/auth/sessions/{sid}/recognition` con `{"recognized":true|false}` → 204. Con `false` se revoca esa sesión, y la app lleva a Cambiar clave.

**B-25 · Dispositivos y sesiones** (P1). ID: PER-12. Pedido: sí, §8.2.
- **Hoy:** una sesión por usuario y canal. Solo existe `session/active` (`{"active":bool}`) y `logout` de la propia sesión. Cambiar la clave no revoca los tokens ya emitidos.
- **Contrato:**
  - `signin` acepta `"device":{"name","os","appVersion"}`; la ciudad sale de la IP.
  - `GET /api/auth/sessions` → `{"sessions":[{"sessionId","channel","device","city","startedAt","lastSeenAt","current"}]}`.
  - `DELETE /api/auth/sessions/{id}` → 204.
  - `GET /api/auth/sessions/history?limit=20` → `{"items":[{"channel","device","city","at","result":"SUCCESS|FAILED"}]}`.

**B-26 · 2FA por SMS o correo, y fecha del último cambio de clave** (P1/P2). IDs: PER-10, PER-11. Pedido: sí, §8.1 y §12.6.
- **Hoy:** `/api/2fa` es TOTP, con el secreto en memoria; no se puede apagar y `signin` no lo pide.
- **Contrato:**
  - `GET /api/user/security` → `{"passwordChangedAt":"…","twoFactor":{"enabled":true,"channel":"SMS"}}`.
  - `PUT /api/user/security/two-factor`.
  - Con 2FA encendido, `signin` → `202 {"challenge":"OTP_REQUIRED","challengeToken","destination","channel"}`, y `POST /api/auth/signin/otp`.

**B-27 · Push y preferencias** (P1). IDs: INI-34, PER-28. Pedido: el token sí (§11); las preferencias no.
- **Hoy:** notifications-service no tiene tokens ni preferencias, y `PushNotificationSender` es `NoOp`.
- **Contrato:**
  - `POST /api/notifications/devices` con `{"token":"fcm…","platform":"IOS","appVersion":"…"}` → 204, y `DELETE /api/notifications/devices/{token}`.
  - `GET` y `PUT /api/notifications/preferences` → `{"push":{"OBLIGACIONES":true,"SEGURIDAD":true,"OFICIALES":true,"CAMPANAS":true}}`, todas en `true` de inicio.
  - Falta definir dónde caen EMPRESAS, DOCUMENTOS y PAGOS.

**B-28 · Comunicados oficiales y campañas, y textos en tú** (P1/P2). IDs: INI-35, INI-40. Pedido: no.
- `POST /api/notifications/broadcasts` (rol funcionario, backoffice) con `{"category":"OFICIALES|EDUCATIVO","title","description","detail","audience":{"all":true}}`.
- Tutear las claves `notification.*`. Hoy dicen «Su empresa recibió…» y «Su registro…».
- El Excel de las 26 notificaciones (`SeniatApp - Notificaciones (16-11).xlsx`) no viene en el ZIP. Hay que pedírselo a diseño.

**B-29 · Otros de la cuenta.** Todos son P2, salvo la foto (P1).
- **Código OTP con más de un intento** (ACC-17): **resuelto** por backend (`9be80ef9`, 2026-11-23) y aplicado en la app el 2026-11-24.
- **Cuenta bloqueada en la base nueva** (ACC-04, flujo 1.2): 423 `USER_ACCOUNT_LOCKED` con `{unlockVia:["EMAIL","SMS"]}`.
- **Llave de acceso** (ACC-03, flujo 1.3): `POST /api/auth/device-keys` y `POST /api/auth/signin/device`.
- **Foto de perfil** (PER-16, §8.4): `PUT`, `GET` y `DELETE /api/user/photo`. Solo si debe seguir a la cuenta.

### 3.6 Perfil, domicilios y soporte

**B-30 · Otras direcciones** (P1). ID: PER-18. Pedido: sí, §8.3.
- `POST /api/taxpayers/addresses/me/others` (el cuerpo de `addresses/me` más `"label"`) → `201 {"addressId"}`.
- `PUT` y `DELETE …/others/{id}`.
- Una dirección repetida → 409 `ADDRESS_DUPLICATED`.

**B-31 · Soporte** (P0 mientras la app los simule; hay que ocultarlos ya, ver la sección 1). IDs: PER-24, PER-25, PER-26, ACC-20. Pedido: sí, §13 y §3.1.
- **Reportes:** `POST /api/support/reports` con `{"kind":"PROBLEM|DISCREPANCY|CLAIM|CORRECTION","reason","description","context":{…}}` → `201 {"caseNumber","estimatedResponse","createdAt"}`. Hace falta una variante sin sesión (con captcha) para el reclamo.
- **Chat:** `POST`, `GET` y `POST` de `/api/support/chat/conversations[/{id}/messages]`, más SSE.
- **Oficinas** (opcional; pueden ir fijas en la app): `GET /api/support/offices`.

**B-32 · Recordatorios por correo o SMS** (P2; la variante «Notificación» puede ser local). ID: INI-42. Pedido: en `redesign-v3-backend-gaps.md:242`.
- `POST /api/reminders` con `{"obligationId","dueDate","offsetDays":3,"channel":"PUSH|EMAIL|SMS"}`, y `GET` y `DELETE`.

### 3.7 Activación de empresa

**B-33 · Camino B sin formulario: la empresa se arma con el SAREN** (P1). IDs: PRO-01, PRO-06, PRO-09. Pedido: no (lo más cercano es el flujo 7.4).
- **Diseño:** del RIF a identificar a la persona y de ahí a entrar o pedir acceso. La persona nunca escribe datos de la empresa.
- **Hoy:** `unregistered/identification-company` exige la empresa entera (sociedad, clase, registro, domicilio, actividad, obligaciones), y `GET /api/saren/companies` no trae sociedad, clase, domicilio ni actividad.
- **Contrato:**
  - `POST /api/onboarding/legal/saren/identification-company` con `{"rif":"J000000022"}` → `202 {"legalSessionToken","rif","razonSocial","estado":"EN_PROCESO","personas":[…]}`.
  - Si el SAREN no da domicilio ni actividad, que backend diga de dónde salen.
  - Definir qué pasa si una persona pide acceso a una empresa no activada. Hoy da 409 «La empresa no esta activada» y nadie podría aprobarla (§7.5).
  - Opcional: `"record":{"status":"EN_REVISION"}` en `activate-company`, para la fila «Expediente» de «Empresa activada».

---

## 4. Decisiones que tienes que tomar o confirmar con diseño

El diseño se contradice o choca con algo que ya decidiste, o con lo que hace hoy el backend. Conviene cerrarlas antes de tocar esas pantallas.

1. **Domicilio fiscal y Actualizar RIF** (PER-19, INI-26, INI-28).
   - El diseño dice que el cambio «se verifica y no se refleja en el comprobante hasta que se apruebe», con «Solicitud de actualización pendiente», número de solicitud y correo y teléfono como datos del RIF.
   - El backend escribe directo en el padrón, sin aprobación.
   - Opciones: cambia backend (202 con número de solicitud) o cambia el texto del diseño. Hoy el texto cierto es el de la app.
2. **Onboarding pendiente** (ACC-10): el 11/11 decidiste usar la reactivación; el diseño pide «Actualización de datos», con cédula, revisión y la opción de conservar la clave. Todo se puede hacer con lo que ya existe.
3. **Disponibilidad del usuario mientras se escribe** (ACC-05): **resuelta el 2026-11-24**, se sigue el diseño; B-23 está en dev y la app lo usa (ACC-05, ACC-06 y ACC-07).
4. **Camino B de activar empresa** (PRO-01, PRO-03, PRO-06): pedir el formulario de la empresa o armarla con el SAREN (B-33); seguir ocultando el nombre de la empresa en el panel (decisión de seguridad del 29/10); y qué hacer si alguien pide acceso a una empresa no activada.
5. **Cartelera de la persona** (INI-17): el 15/11 decidiste «Por pagar / Pagadas»; el diseño pide «Mis documentos recientes» (RIF, última IVA y última ISLR) con `doc-detalle`.
6. **Calendario** (INI-20): abrir en hoy (tu commit 14befa2d) o en el primer compromiso, como el diseño.
7. **Contradicciones dentro del diseño**:
   - En la empresa, la fila «Declaradas» de la Cartelera abre `empresa-declaraciones`, que trae **Revisar y firmar**. Eso choca con §5 (PJ-32).
   - Mi expediente trae el recuadro «RIF activo», que choca con §3 (PJ-59).
   - El contador de «Solicitudes e invitaciones» es azul en el código y rojo en §11, y la frase «Una invitación por responder…» no se pinta (EMP-17).
   - El diseño todavía dice «reconocimiento facial», contra §10 (PER-13).
   - En `ob-ex-identidad` y `rd-identidad-pj` el usuario se muestra como RIF, contra §2 (ACC-14).
   - El chip «Facturación» sale en los temas de videos; el video `pagos` todavía dice **Mis pagos** y el de `soporte`, **Chat con un asesor** (PER-23).
8. **Lo que la app tiene y el diseño no** (decidir si se queda):
   - **Cancelar solicitud** (EMP-27; recomiendo dejarlo, la API lo soporta).
   - La invitación dentro del acceso empresarial (PRO-14).
   - **Desactivar** en Biometría (PER-14).
   - El aviso de 48 h al cambiar el contacto (PER-17; es una regla real de backend).
   - El teléfono secundario en Editar perfil (PER-16).
   - «Suma a tu equipo» y **Agregar sucursal** en Mis tareas (PJ-27).
9. **Favoritas**: en el teléfono o en la cuenta (§12). Si van en el teléfono, no hace falta B-05.
10. **Pagar por internet**: ¿los 8 bancos del diseño o los 21 del portal? ¿Hay un enlace con los datos de la planilla? (B-22). Los logos los consigues tú.
11. **Preguntas frecuentes**: «solo puedes pedir acceso a una empresa ya activada» es una regla real de backend que el texto nuevo del diseño no menciona (PER-22c).
12. **Comprobante RIF**: las frases del diseño salen de `portal-main`; las de la app, del bundle web (8ff3c4d). Hay que confirmar cuál es la vigente (INI-25).
13. **Correo de soporte oficial** para **Escribir un correo** (PER-27).

---

## 5. Por dónde empezar (sugerencia)

1. **Una tanda corta de limpieza (solo app):** los 15 puntos de la sección 1. Casi todo es quitar o cambiar texto. Deja la app sin nada falso ni prohibido.
2. **Renombres transversales:** «Mis pagos» → Estado de cuenta (entradas y rutas), RIF sin guiones (`formatRif`), Declaraciones fuera, negritas en lugar de comillas y la pieza `**…**`.
3. **Estado de cuenta completo** (anexo 5): es lo más grande que depende solo de ti, porque los tres endpoints y el catálogo ya existen. Pagar por internet puede ir con la hoja y la portada de cada banco hasta que se resuelva B-22.
4. **Hoja «Cambiar de perfil», Mis empresas y la ficha** (anexo 3), con favoritas locales; «Desde» ya viene en `relationships/me`.
5. **Inicio de persona y de empresa, Servicios y Perfil**: accesos, «Próximamente», orden del Perfil, videos y Centro de ayuda.
6. **Kit:** toast, hoja inferior y segmento.
7. **Mandar a backend la sección 3 ya**, empezando por B-01 y B-02 (rol y quién aprueba: P0), B-04 (listado de empresas), B-16 (carrusel), B-19 (PDF de la planilla) y B-23 (usuario).

---

# Anexos: fichas detalladas por área

Cada ficha tiene la pantalla del diseño (archivo:línea en `diseños/SeniatApp 2/src/app/v3`), la pantalla de la app (archivo:línea en `lib/`), el texto literal de los dos lados, de quién depende y, si es de backend, el endpoint de hoy en `origin/develop` y el contrato propuesto.

---

## Anexo 1 · Ingreso, cuenta y alta de persona natural (ACC)

### Área ACC: ingreso, cuenta y alta de persona natural (diseño 1a86a56 frente a app `dev` con cambios sin commitear)

No modifiqué ningún archivo. Las rutas del diseño van relativas a `diseños/SeniatApp 2/src/app/v3/`; las de la app, a `app-contribuyente-mobile/`; las del backend, a `origin/develop` de `core-backend`.

##### ACC-01 «Crea o reactiva tu cuenta digital» va debajo del formulario
- Pantalla diseño: `login` (grupos/acceso.tsx:109-120; nota en :290)
- Pantalla app: `/login`, lib/features/auth/presentation/screens/login_screen.dart:374-391 (`_Form` primero y después `_CreateAccount`)
- Elemento: posición de la tarjeta destacada
- Diseño: la tarjeta blanca va arriba, dentro del encabezado azul y antes de la tarjeta «Inicia sesión» (DECISIONES §2: «va arriba, antes del formulario», Daniel 13/11). La hoja clara del formulario empieza 128 px más abajo.
- App hoy: el encabezado azul (logo, «SeniatApp» y el lema) tiene encima la tarjeta del formulario, y la de «Crea o reactiva…» queda **debajo** del formulario. docs/features/auth.md:394 todavía documenta «debajo».
- Depende de: YO
- Prioridad: P1

##### ACC-02 Login: poco espacio entre el logo y «SeniatApp»
- Pantalla diseño: `login` (acceso.tsx:99-108)
- Pantalla app: login_screen.dart:508-523 (`SizedBox(height: AppSpacing.sm)`, 12 px). Logo fijo de 148 px (`AppSizes.loginLogoWidth`).
- Diseño: entre el logo y el título hay `clamp(24px,5dvh,44px)`, el logo mide `clamp(133px,17.25dvh,152px)` y arriba hay un espacio que crece con el alto (hasta 16 px).
- Depende de: YO
- Prioridad: P2

##### ACC-03 «Ingresar con llave de acceso» solo aparece con biometría guardada
- Pantalla diseño: `login` (acceso.tsx:138): enlace pequeño, siempre visible.
- Pantalla app: login_screen.dart:723-731 (`if (screen._canUseBiometrics)`): solo aparece si hay una sesión biométrica guardada.
- Depende de: BACKEND. La llave de acceso no existe. Ya está pedida en docs/backend-pendientes.md, flujo 1, punto 3. Contrato propuesto: `POST /api/auth/device-keys` con `{publicKey, deviceId}` → `{keyId}`, y `POST /api/auth/signin/device` con `{keyId, signature, challenge, channel:"MOBILE"}` → `{token}`.
- Prioridad: P2

##### ACC-04 «Cuenta bloqueada» simulada

> **2026-11-26:** ya no es simulada. Backend bloquea con 423 `USER_ACCOUNT_LOCKED` desde el
> 2026-11-25, sin `unlockVia` ni desbloqueo; la app lo muestra como aviso con cuenta regresiva y
> sin «Desbloquear mi cuenta» (ver `features/auth.md`, «Bloqueo temporal de `signin`»).
- Pantalla diseño: `login?estado=bloqueada` (acceso.tsx:73-79)
- Pantalla app: login_screen.dart:84-88 y 215-236: se muestra tras 5 rechazos seguidos o un 429.
- Diseño: un estado de cuenta bloqueada que informa el servidor, con «Desbloquear mi cuenta». La app ya lleva ese botón a Olvidé mi contraseña, igual que el diseño.
- Depende de: BACKEND. `POST /api/auth/signin` (signin.yml) solo devuelve 429 `TOO_MANY_ATTEMPTS` desde el padrón; la base nueva no bloquea. Ya pedido en backend-pendientes, flujo 1, punto 2. Contrato propuesto: 423 con `code: "USER_ACCOUNT_LOCKED"` y `{unlockVia:["EMAIL","SMS"]}`.
- Prioridad: P2

##### ACC-05 Usuario nuevo: no se revisa si está disponible mientras se escribe
- Pantalla diseño: `ob-credenciales-nueva` (pasos.tsx:282-315; PANTALLAS.md:115)
- Pantalla app: `/activate/natural/nuevo/credentials`, lib/features/onboarding/presentation/screens/create_credentials_screen.dart:22-27 y 276-315
- Elemento: estado del campo «Usuario»
- Diseño: cuando cumple las reglas, a los 0,6 s muestra «Revisando si está disponible» con un spinner, y después «Disponible» en verde o el error «Ese usuario ya existe. Prueba con otro.». «Crear mi cuenta» solo se activa con el usuario «Disponible».
- App hoy: no revisa nada. El error «Ese usuario ya existe…» solo aparece después de tocar «Crear mi cuenta», cuando responde el cierre. El comentario del código dice que Ezequiel decidió no usarlo el 2026-11-12; DECISIONES del 21/11 lo vuelve obligatorio.
- Depende de: AMBOS. **No existe ningún endpoint**: `UsernameAvailability.isTaken` (auth-service/.../application/service/UsernameAvailability.java) solo se usa dentro de `POST /api/onboarding/process/new-person/completion`. No está pedido en backend-pendientes.
- Contrato propuesto: `POST /api/onboarding/process/new-person/username-availability` con `{"sessionToken":"…","username":"msalas85"}` → 200 `{"available":false,"reason":"TAKEN","suggestions":["msalas1985","marianas2026","mariana85"]}`. Valores de `reason`: `null | INVALID_FORMAT | CONTAINS_DOCUMENT | TAKEN`. Que cuente para el tope de intentos del token.
- Prioridad: P1

##### ACC-06 Usuario tomado: no salen las propuestas «Prueba con:»
- Pantalla diseño: `ob-credenciales-nueva` (pasos.tsx:310-315 y 261-264)
- Pantalla app: create_credentials_screen.dart:309-313. Las propuestas solo se muestran si el servidor las manda en `suggestions` (new_person_dtos.dart:184-192), y nunca llegan.
- Depende de: BACKEND. El 409 `onboarding.new_person.username_taken` de `completion` (docs auth-service/onboarding/natural/new-person/10-completar.yml) no trae `suggestions`. Ya pedido en backend-pendientes, flujo 5, punto 5 (marcado «opcional»; DECISIONES lo hace obligatorio). Contrato: 409 `{"code":"onboarding.new_person.username_taken","message":"…","suggestions":["…","…","…"]}`, o el de ACC-05.
- Prioridad: P1

##### ACC-07 El backend no aplica las reglas del usuario (6 a 20, sin cédula ni RIF)
- Pantalla diseño: `ob-credenciales-nueva` (pasos.tsx:255-259)
- Pantalla app: create_credentials_screen.dart:83-104. La app sí aplica 6 a 20 caracteres, solo letras y números, y sin la cédula ni el RIF.
- Backend hoy: `ChosenUsername` (auth-service/.../domain/model/ChosenUsername.java) acepta de **1 a 25** letras o números y no compara con la cédula ni el RIF.
- Depende de: BACKEND. No está pedido. Pedir `MIN_LENGTH=6`, `MAX_LENGTH=20` y rechazar los dígitos de la cédula o del RIF con 400 `code:"onboarding.new_person.username_invalid"`.
- Prioridad: P2

##### ACC-08 Enlace de más en «Crea tu usuario y tu clave»
- Pantalla app: create_credentials_screen.dart:260-267 muestra siempre «¿Ya tienes usuario? Inicia sesión». El router siempre pasa `onGoToLogin` (onboarding_routes.dart:1565).
- Diseño: no existe (pasos.tsx:301-327).
- Depende de: YO. Mostrarlo solo como salida de error, por ejemplo tras `already_completed`.
- Prioridad: P2

##### ACC-09 Recuperar mis datos no pide el domicilio, pero la app dice que sí
- Pantalla diseño: `recuperar-datos` y `rd-domicilio`, `rd-listo` (recuperar.tsx:22, 70-76, 199-213 y 225-228): 6 pasos (cédula, rostro, correo, teléfono, clave y domicilio), luego biometría.
- Pantalla app: `/forgot-info`.
  - account_recovery_routes.dart:144-148 (`_recoverProcess` con `total: 5`) y 190-193 (`_asksAddress` es falso en recuperar): de la clave pasa directo a la biometría.
  - La intro (recover_data_intro_screen.dart:93-97) igual lista «Domicilio fiscal · Confírmalo o corrígelo».
  - El final (recover_data_done_screen.dart:80) dice «Domicilio fiscal confirmado». **Es falso.**
  - El encabezado dice «Paso x de 5».
- Depende de: YO. Después de la clave la sesión ya existe (`/api/recovery/password` devuelve un token, recuperacion-con-identidad/08-cambiar-clave.yml), así que se puede usar el mismo `GET/PUT /api/taxpayers/addresses/me` que usa la reactivación. Si se decide no pedirlo, hay que quitar la fila y el logro.
- Prioridad: P1

##### ACC-10 Onboarding pendiente: no es la «Actualización de datos» del diseño
- Pantalla diseño: `ob-ex-intro`, `ob-ex-cedula`, `ob-ex-revision`, `ob-ex-contrasena`, `ob-ex-confirmacion` (grupos/procesos.tsx:192-214, 828-832, 275-299, 301-341 y 343-362)
- Pantalla app: el guard manda a `/forgot-info/pending` → intro → `/forgot-info/card` → rostro → «Hola …» → códigos → domicilio → biometría → final (account_recovery_routes.dart:270-283 y 394-440; recover_data_intro_screen.dart:51-60).
- Diseño:
  - Proceso «Actualización de datos», 6 pasos.
  - Intro «Antes de empezar» / «Ya reconocimos tu cuenta. Validaremos tu identidad, contactos y domicilio fiscal.», con las filas Identidad, Contactos, Cédula, Domicilio y Seguridad, más la lista «Se conserva tu usuario actual», «No se crea una cuenta nueva», «No necesitas crear una clave nueva», «Tu avance se guarda y puedes seguir después», y el botón «Comenzar actualización».
  - Paso de cédula con OCR (`ob-ex-cedula`).
  - «Revisa tu información» con el aviso «Al confirmar aceptas los términos de uso de datos, expediente digital y servicios del SENIAT.», la fila «Vinculación empresarial» si está vinculada a una empresa, y «Todo está correcto».
  - «¿Deseas actualizar tu clave?» con «Conservar mi clave actual» / «Actualizar mi clave» (clave actual, nueva y repetición, y «Confirmar nueva clave»), y la confirmación con `ClaveLista` y «La clave anterior ya no funciona.».
  - Final «Tu cuenta está actualizada», credencial «Tu usuario para ingresar» / «Úsalo con tu clave en la app y en el portal web.» y los logros «Identidad validada», «Contactos verificados», «Expediente actualizado», «Domicilio confirmado» y «Seguridad configurada».
- App hoy:
  - Proceso «Reactivación de cuenta», 5 pasos.
  - Intro «Reactiva tu cuenta digital» / «Ya reconocimos tu cuenta. La validamos con tu cédula y tu rostro.» y «Empezar».
  - Sin escaneo de cédula, sin revisión ni términos, sin la elección de clave.
  - Final «Tu cuenta está lista».
  - Así se decidió el 2026-11-11 (docs/features/onboarding.md).
- Depende de: YO. `POST /api/onboarding/process/pending/completion` cierra sin clave (09-cierre-con-sesion.yml). «Actualizar mi clave» puede ir con el `PUT /api/user/password` que ya existe (cambiar-clave.yml).
- Prioridad: P1

##### ACC-11 Onboarding pendiente: el final dice «Clave nueva creada» sin que se haya creado
- Pantalla app: recover_data_done_screen.dart:79 muestra siempre «Clave nueva creada». En el pendiente real `closesWithSession` es verdadero (account_recovery_flow_notifier.dart:75), no hay paso de clave y la intro lo oculta (`asksPassword: false`).
- Diseño: en `ob-ex-confirmacion` el logro es «Seguridad configurada» (procesos.tsx:359).
- Depende de: YO
- Prioridad: P1 (dice algo falso)

##### ACC-12 Aviso de inicio de sesión «Sí, soy yo» / «No soy yo»
- Pantalla diseño: `notificaciones`, hoja de una notificación de tipo `seguridad` (grupos/servicios.tsx:915-919; datos/servicios.ts:186-187).
  - Título «Nuevo inicio de sesión», texto «Inicio de sesión desde iPhone en Caracas. ¿Eres tú?», detalle «Confírmalo con los botones de abajo…».
  - Botones «Sí, soy yo», que muestra el aviso «Gracias por confirmar» / «El inicio de sesión queda como reconocido.», y «No soy yo, cambiar mi clave», que abre `cambiar-clave`.
- Pantalla app: no existe. lib/features/notifications/presentation/widgets/notification_sheet.dart solo tiene «Ir a la pantalla» y «Guardar comunicación».
- Depende de: AMBOS. notifications-service tiene `NotificationType.SEGURIDAD` y `NotificationSource.SEGURIDAD_SENIAT`, pero **nadie publica un aviso al iniciar sesión**: `NotificationRequested` solo lo emiten `KafkaOnboardingNotifier` (auth-service) y `KafkaRelationshipRequestNotifier` (tax-payer). Tampoco hay un endpoint para responder. No está pedido.
- Contrato propuesto:
  - En `signin`, desde un dispositivo nuevo, auth-service publica `{type:"SEGURIDAD", category:"SEGURIDAD", title:"Nuevo inicio de sesión", description:"Inicio de sesión desde {dispositivo} en {ciudad}. ¿Eres tú?", data:{sid, device, city, at}}`.
  - `POST /api/auth/sessions/{sid}/recognition` con `{"recognized":true|false}` → 204. Con `false`, revoca esa sesión. La app después abre Cambiar clave (`PUT /api/user/password`) y marca la notificación con `PATCH /api/notifications/{id}/viewed`.
- Prioridad: P1

##### ACC-13 «No encontramos tu cuenta» cita una opción que ya no existe
- Pantalla app: account_recovery_routes.dart:614-618: «Esta cédula no tiene una cuenta digital. Créala con «Soy nuevo, no tengo cuenta».»
- Diseño: la entrada ya es «¿Cómo has usado el SENIAT hasta hoy?» con «Es mi primera vez o lo usé hace mucho» (bienvenida.tsx:35). Además los nombres de opción van en negrita, nunca entre comillas (DECISIONES §10).
- Depende de: YO
- Prioridad: P2

##### ACC-14 `rd-identidad-pj` (modo empresa): textos viejos
- Pantalla diseño: grupos/recuperar.tsx:96-113
- Pantalla app: account_recovery_routes.dart:297-321, con `IdentityCardScreen` (identity_card_screen.dart:115 y 177).
- Diseño: título «Cédula asociada a la cuenta», Fuente «SENIAT», alerta «La información con el SAIME se validará de inmediato.»
- App hoy: título «Tu cédula asociada a la cuenta», `source: 'SENIAT y SAIME'` y la alerta «Validaremos con el SAIME, en vivo, que eres el titular…».
- Además muestra «Usuario» con el RIF enmascarado (`maskRif`), igual que el diseño, pero eso choca con DECISIONES §2 (el usuario nunca es el RIF).
- Solo existe con USE_FAKE_AUTH.
- Depende de: YO
- Prioridad: P2

##### ACC-15 Confirmar el teléfono registrado: subtítulo distinto
- Pantalla diseño: `rd-telefono` (pasos.tsx:50): «Te enviamos un código por SMS.»
- Pantalla app: account_recovery_routes.dart:887-889: «Te enviamos un código por SMS a tu teléfono registrado {destino}.»
- Depende de: YO
- Prioridad: P2

##### ACC-16 «Consultando» del pendiente: RIF con guiones
- Pantalla diseño: `ob-ex-consultando` (procesos.tsx:180): «{nombre}, RIF V123456783», sin guiones (DECISIONES §10).
- Pantalla app: account_recovery_routes.dart:339 (`formatRif` → «V-12345678-3») y account_lookup_screen.dart:153.
- `formatRif` (lib/core/profile/taxpayer_identity.dart:32-37) pone guiones en toda la app; también afecta otras áreas.
- Depende de: YO
- Prioridad: P2

##### ACC-17 Código de correo o teléfono: un solo intento
- **Resuelto el 2026-11-24**: tres intentos. Ver [features/contact-otp-attempts.md](features/contact-otp-attempts.md).
- Pantalla diseño: `ob-email-nuevo` (PANTALLAS.md:98-101): el error dice cuántos intentos quedan.
- Pantalla app: contact_verification_screens.dart:752-759 y 868-875: «Si te equivocas tendrás que pedir otro código.»
- Depende de: BACKEND. `POST /api/onboarding/contacts/otp/validate` tiene un solo intento (new-person/08-validar-codigo.yml, «Un solo intento»). No está pedido. Proponer 3 intentos por código con `remainingAttempts` en el 400.
- Prioridad: P2

##### ACC-18 Domicilio fiscal: formulario distinto
- Pantalla diseño: `ob-domicilio-nuevo` y `rd-domicilio` (pasos.tsx:185-208): Estado, Municipio y Parroquia en hojas, Código postal, «Calle o avenida», «Casa o edificio» y «Continuar».
- Pantalla app: address_form_screen.dart:173-233 con `FiscalAddressFields`: unos 14 campos de catálogo del padrón (tipo de vía, edificación, local…).
- Depende de: AMBOS. El padrón usa catálogos tipados. No verifiqué en backend cuáles son obligatorios.
- Prioridad: P2

##### ACC-19 Permiso de cámara negado: falta «Generar un reclamo»
- Pantalla diseño: `ob-saime-info` (PANTALLAS.md:85): «Abrir ajustes» o «Generar un reclamo».
- Pantalla app: liveness_screens.dart:799-817: «Abrir ajustes», «Intentar de nuevo» y «Volver».
- Depende de: YO
- Prioridad: P2

##### ACC-20 «Generar un reclamo» es simulado
- Pantalla diseño: `ob-saime-result` y `rd-resultado` (pn-nueva.tsx:61; recuperar.tsx:141).
- Pantalla app: va a `SupportRoutes.reportPath(ReportKind.claim)`, que usa `DemoSupportRepository` (lib/features/support/data/support_repository_impl.dart:15). Los motivos sí son iguales al diseño.
- Depende de: BACKEND. No existe un reclamo sin sesión; ya pedido en backend-pendientes, flujo 3, punto 1. Contrato: `POST /api/claims` con `{sessionToken|serial, reason, detail}` → `{caseNumber}`.
- Prioridad: P1 (simula un trámite que no se envía)

##### ACC-21 Biometría: «Ahora no» no tiene la regla de 30 días
- Pantalla diseño: `ob-biometria` (PANTALLAS.md:121-123)
- Pantalla app: biometrics_screen.dart solo aparece dentro de los flujos; no hay ninguna marca de 30 días.
- Depende de: YO
- Prioridad: P2

##### ACC-22 «¿Cómo has usado…?»: «Inicia sesión» no va al pie fijo
- Pantalla diseño: `primera-vez` (bienvenida.tsx:29 y 46): «¿Activaste tu cuenta en SeniatApp? Inicia sesión» va en el pie fijo (`ayuda`); «Ver de nuevo qué cambia» va en el contenido, después de la alerta.
- Pantalla app: account_path_screen.dart:114-122: los dos van dentro del contenido.
- Depende de: YO
- Prioridad: P2

##### ACC-23 Login del flujo de activación: subtítulo
- Pantalla diseño: `ob-ex-login` (procesos.tsx:157): «Usa tu usuario y tu clave de siempre.»
- Pantalla app: onboarding_login_screen.dart:391: «Usa tu usuario y tu clave actual.»
- Depende de: YO
- Prioridad: P2

##### ACC-24 Nombres de botones entre comillas
- Pantalla app: contact_verification_screens.dart:752 («…pide otro con «Reenviar».») y :868 («…con «Reenviar código».»). Los dos van en negrita, no entre comillas (DECISIONES §10).
- Depende de: YO
- Prioridad: P2

#### Qué soporta hoy el backend de cada regla (origin/develop)

| Regla | ¿Lo soporta? | Dónde |
|---|---|---|
| Usuario de 6 a 20, sin cédula ni RIF | **No**: acepta de 1 a 25 alfanuméricos y no compara con la cédula ni el RIF | `ChosenUsername.java`; `POST /api/onboarding/process/new-person/completion` con el campo `username` (ACC-07) |
| Disponibilidad del usuario mientras se escribe | **No existe** | Solo `UsernameAvailability` interno de `completion` (ACC-05) |
| Sugerencias de usuario | **No**: el 409 `username_taken` llega sin `suggestions` | 10-completar.yml (ACC-06) |
| Clave de 8 a 16 | **Sí** (`PasswordPolicy` `MIN_LENGTH=8`, `MAX_LENGTH=16`, mayúscula, dígito y especial; no exige minúscula) | En `completion`, `process/completion`, `/api/recovery/password`, `password-recovery` y `PUT /api/user/password`. Queda que Oracle acepte todos los especiales (backend-pendientes, flujo 2, punto 2) |
| Aviso de inicio de sesión «Sí, soy yo / No soy yo» | **No**: existe el tipo `SEGURIDAD`, pero nadie lo emite y no hay endpoint para responder | ACC-12 |
| Olvidé mi contraseña con el usuario | **Sí** | `POST /api/user/password-recovery/identify` con `{captchaToken, username}` (recuperacion-de-clave/01-identificar.yml). `signin` ya no acepta el RIF (signin.yml) |

#### Ya igual
- Login: textos, error bajo el usuario con la clave borrada y vibración, «Recuperar mis datos» como botón con borde, sin conexión, «Recordarme».
- Olvidé mi contraseña: los 4 pasos, el enlace a Recuperar mis datos en la identificación y en «¿Dónde recibo el código?», «Contraseña actualizada».
- Persona nueva: crea usuario y clave en una sola pantalla con las reglas 6 a 20, y la confirmación `PasswordReadyView` (sello, SeniatApp y Portal web, usuario destacado, «La clave anterior ya no funciona.» donde aplica).
- Reactivación y Recuperar mis datos: muestran el usuario de siempre y solo crean la clave.
- Cambiar clave: igual.
- Bienvenida v5: textos, botones, marca local `seniatapp-bienvenida-vista` y cuándo cuenta como vista.
- «¿Cómo has usado…?»: los 4 caminos y «Ver de nuevo qué cambia».
- Cédula con OCR y «Escribir el número» (Tipo V/E + dígitos), prueba de vida, contactos, revisión de persona nueva, «Tu cuenta está lista».
- El acceso de empresa pide el usuario de la empresa. Sin preguntas secretas en la interfaz. Splash «La puerta».

#### Resumen
- Lo más grave del área:
  - **ACC-12**: el aviso de inicio de sesión no existe ni en la app ni en el backend.
  - **ACC-05 y ACC-06**: la disponibilidad del usuario mientras se escribe y las propuestas dependen de backend, que no tiene endpoint ni `suggestions`.
  - **ACC-01**: la tarjeta «Crea o reactiva» va debajo del formulario, cuando DECISIONES la pide arriba.
- La app dice cosas falsas al final de dos procesos:
  - **ACC-09**: Recuperar mis datos anuncia y da por confirmado un domicilio que no pide.
  - **ACC-11**: el onboarding pendiente dice «Clave nueva creada» sin paso de clave.
- **ACC-10**: el onboarding pendiente usa el recorrido de la reactivación y no la «Actualización de datos» del diseño (sin cédula, sin revisión con términos, sin Conservar/Actualizar clave). Es una decisión de la app del 11/11 que conviene confirmar con DECISIONES.
- **El diseño se contradice**: en `ob-ex-identidad`, `rd-identidad-pj` y algunas notas («usuario = RIF») muestra el RIF como usuario. La app sigue DECISIONES salvo en el modo empresa simulado (ACC-14).
- **Fuera de mi área**, para quien revise Perfil:
  - security_screen.dart:51 y biometric_access_screen.dart:126 dicen «reconocimiento facial» (debe decir «Rostro»).
  - `formatRif` pone guiones al RIF en toda la app.
- IDs que dependen de backend:
  - Solo backend: ACC-03, ACC-04, ACC-06, ACC-07, ACC-17, ACC-20.
  - Ambos: ACC-05, ACC-12, ACC-18.

---

## Anexo 2 · Inicio, Servicios, Cartelera, Calendario, Mi RIF y notificaciones (INI)

#### Área INI: Inicio de persona, barra, Servicios, Cartelera, Calendario, Mi RIF, notificaciones y carrusel

Leí DECISIONES.md completo, PANTALLAS.md (mis pantallas), `inicio.tsx`, `servicios.tsx`, `datos/servicios.ts`, `datos/avisos.ts`, `comprobanteRif.tsx`, `acciones.tsx`, `nav.ts`, `AppV3.tsx`, `cuenta.tsx`, las partes de `kit.tsx` que tocan el área y `perfil-datos.tsx` (notif-consent y notif-prefs). También los TSV del área. En la app leí `lib/features/{home,portfolio,credentials,notifications}`, `rif_update_screen.dart`, el router y los widgets compartidos. En el backend miré `origin/develop` (e8cc6afb). No modifiqué nada.

---

##### INI-01 «RIF activo» en el saludo
- Pantalla diseño: `home` (grupos/inicio.tsx:42-44). La nota (64) dice «Sin "RIF activo"».
- Pantalla app: `/inicio`, personal_home_view.dart:81-101.
- Elemento: la pastilla verde junto al RIF.
- Diseño: «RIF V123456783, una empresa vinculada», sin estado (DECISIONES §3).
- App hoy: «RIF …, una empresa vinculada» seguido del ícono y el texto «RIF activo» cuando `certificate != null && !certificate.isExpired`. Además queda código muerto con textos prohibidos en dashboard_shared.dart:135-146: «Tu comprobante RIF venció el…», «Vencido» y «Vigente». Hay que borrarlo.
- Depende de: YO
- Prioridad: P0

##### INI-02 RIF con guiones
- Pantalla diseño: `home` (inicio.tsx:15 y 43), `calendario` (servicios.tsx:320, `extra`).
- Pantalla app: personal_home_view.dart:78 (`data.taxId` = `identity.displayRif`), calendar_screen.dart (`extra`, que sale de portfolio_repository_impl.dart:203).
- Elemento: el RIF en el saludo y bajo el título de Calendario.
- Diseño: «V123456783».
- App hoy: `formatRif` (taxpayer_identity.dart:32-37) lo muestra como «V-12345678-3» (DECISIONES §10).
- Depende de: YO
- Prioridad: P2

##### INI-03 «Cuántas empresas tiene»: de dónde sale
- Pantalla diseño: `home` (inicio.tsx:23 y 27-30). DECISIONES §3 y §4: «vienen del SAREN al ingresar».
- Pantalla app: home_repository_impl.dart:186-199 (`SessionLinks`, el claim `empresas` de `/api/auth/me`). El texto se arma en personal_home_view.dart:46-52.
- Elemento: «una empresa vinculada» / «sin empresas vinculadas», y si sale el acceso Mis empresas.
- Diseño: las empresas del SAREN de la persona.
- App hoy: solo las relaciones que guarda auth-service.
- Depende de: BACKEND
- Endpoint hoy:
  - `GET /api/auth/me` → `empresas` sale de `EmpresaDirectory` (auth-service/.../EmpresaDirectory.java), que lee relaciones del padrón o de la base nueva, **no** del SAREN.
  - `GET /api/saren/companies?rif=` (RouteCatalog.java:816) solo busca por RIF de empresa y es `hmac:client`. No hay búsqueda por cédula.
- Falta: las empresas del SAREN donde la persona es accionista o directivo, con su cargo.
- Contrato propuesto: `GET /api/taxpayers/me/companies` → `[{"rif":"J000000011","razonSocial":"Comercializadora Horizonte, C.A.","cargo":"ACCIONISTA","porcentaje":35.0,"origen":"SAREN","vinculada":true}]` (o los mismos campos dentro de `empresas` de `/me`).
- Ya pedido: no como tal. backend-pendientes §7 solo habla de «vinculadas en la identificación». Se cruza con el área de Mis empresas.
- Prioridad: P1

##### INI-04 Accesos rápidos del Inicio
- Pantalla diseño: `home` (inicio.tsx:30-36 y 53).
- Pantalla app: personal_home_view.dart:115-139.
- Elemento: la grilla de accesos.
- Diseño:
  - Con empresas: «Mi RIF · Comprobante y datos» (QrCode), «Estado de cuenta · Transacciones y compromisos» (Wallet) y «Mis empresas · Accesos y solicitudes» (Building2, abre `perfil-empresas`).
  - Sin empresas: no sale «Mis empresas».
  - No repiten la barra inferior.
- App hoy: «Mi RIF · Comprobante y datos», «Mis pagos · Pagos y recibos» (→ `/pagos`) y «Cartelera · Documentos y compromisos», que repite la pestaña. No hay «Mis empresas».
- Depende de: YO. El destino «Estado de cuenta» depende de la pantalla del área Estado de cuenta: hoy solo existe `PaymentsScreen` «Mis pagos».
- Prioridad: P1

##### INI-05 Falta «Facturación electrónica · Próximamente»
- Pantalla diseño: `home` (inicio.tsx:53), kit.tsx:1451-1490 (`AccesosRapidos.proximo`).
- Pantalla app: no existe. `QuickAccessGrid` (quick_access_grid.dart:37-73) no tiene variante deshabilitada.
- Elemento: tarjeta deshabilitada, con borde punteado, ícono Receipt gris, «Facturación electrónica» y debajo «Próximamente».
- Diseño:
  - Con 3 accesos (tiene empresas) es la 4.ª tarjeta de la grilla.
  - Con 2 accesos (sin empresas) es una fila a todo el ancho.
- App hoy: no aparece en ningún lado (busqué «Próximamente» en lib).
- Depende de: YO
- Prioridad: P1

##### INI-06 Carrusel «De interés»: faltan avisos del diseño
- Pantalla diseño: `home` (datos/avisos.ts:13-37).
- Pantalla app: home_screen.dart:154-177. Solo pinta lo que manda `/api/home/carousel`.
- Elemento: los avisos.
- Diseño:
  - «ISLR personal vence el 30/09/2026» / «Evita recargos.» / «Resolver» (Por vencer).
  - «Tu acceso a la empresa fue aprobado» / «Comercializadora Horizonte, C.A. Ya puedes entrar como autorizada.» / «Ir a la empresa» (Buenas noticias).
  - «Solicitud de acceso pendiente» / «{empresa}, rol {rol}. Espera la aprobación de los accionistas.» / «Ver solicitud» (Para tu información).
  - «Un documento por actualizar» / «La licencia de actividad económica vence en 13 días.» / «Ver cartelera» (Por vencer).
- App hoy: solo obligaciones vencidas o por vencer, «Está al día» e informaciones. La solicitud pendiente dejó de salir el 2026-11-15 (redesign-v3-backend-gaps.md:235).
- Depende de: AMBOS
- Endpoint hoy: `GET /api/home/carousel` (tax-account-service, PoliticaCarrusel.java). Solo compone obligaciones (30 días atrás, 7 adelante), `TarjetaAlDia` e informaciones. No hay tarjetas de relaciones ni de documentos.
- Lo que puede hacer la app sola: armar «Solicitud de acceso pendiente» y «acceso aprobado» con `GET /api/taxpayers/relationship-requests/me?status=PENDING|APPROVED` (relaciones/natural/02-solicitudes-me.yml). El «documento por actualizar» no tiene fuente: Mi cartelera fiscal no tiene endpoint (backend-pendientes §9.5).
- Contrato propuesto (que backend las agregue):
  - `{"title":"Tu acceso a la empresa fue aprobado","description":"Comercializadora Horizonte, C.A. Ya puedes entrar como autorizada.","type":"SUCCESS","link":"perfil/empresas","linkType":"INTERNAL","actionLabel":"Ir a la empresa"}`
  - `{"type":"INFORMATION","title":"Solicitud de acceso pendiente","description":"…","link":"perfil/empresas","actionLabel":"Ver solicitud"}`
  - `{"type":"WARNING","title":"Un documento por actualizar",…,"link":"cartelera","actionLabel":"Ver cartelera"}`
- Ya pedido: backend-pendientes §11.1 pide desplegarlo, no estos avisos.
- Prioridad: P1

##### INI-07 Carrusel: textos del backend en «usted» y con el código del impuesto
- Pantalla diseño: `home` (avisos.ts:16): «ISLR personal vence el 30/09/2026», «Evita recargos.»
- Pantalla app: se pinta tal cual (home_card.dart:25-27).
- Elemento: título y texto de las tarjetas.
- Diseño: tuteo y nombre corto del impuesto (DECISIONES §10).
- App hoy, lo que llega de tax-account-service/messages.properties:40-50:
  - «Obligación vencida» / «Su obligación de 30-IMPUESTO AL VALOR AGREGADO del período 09/2026 venció el 15/10/2026.»
  - «Está al día» / «No tiene pendientes registrados, está actualmente al día.»
  - «No tiene informaciones que mostrar.»
  - «En este momento no podemos mostrarle su resumen…»
- Depende de: BACKEND
- Falta: tutear las claves `carrusel.*` y usar el nombre corto («El IVA de septiembre 2026 venció el 15/10/2026»).
- Ya pedido: no (backend-pendientes §9 acepta el «usted» solo en los errores de la cartelera).
- Prioridad: P1

##### INI-08 Carrusel: texto del botón y destino
- Pantalla diseño: `home` (avisos.ts:16-21): «Resolver» → `obligacion-detalle`, «Ir a la empresa», «Ver solicitud», «Ver cartelera».
- Pantalla app: home_card_notice.dart:22-56 y home_card_dto.dart:54-68.
- Elemento: el botón blanco de cada aviso.
- Diseño: cada aviso trae su propio texto y su pantalla.
- App hoy:
  - La app inventa el texto según la ruta. Las obligaciones llegan con `link: "calendario-obligaciones"` y el botón dice «Ver calendario».
  - Sigue mapeando `pagos` → «Ver mis pagos» y `declaraciones` → «Ver declaraciones» (Mis declaraciones). «Mis pagos» ya no existe (§6) y las declaraciones como consulta tampoco (§5).
- Depende de: AMBOS
- Endpoint hoy: `TarjetaCarruselDto(title, description, type, link, linkType)`, sin texto de botón ni id de obligación.
- Contrato propuesto: agregar `"actionLabel":"Resolver"` y, para obligaciones, `"link":"obligacion/{id}"`.
- La app, sola: quitar `declaraciones` y cambiar «Ver mis pagos» por «Ver estado de cuenta».
- Prioridad: P2

##### INI-09 Carrusel: tarjeta de respaldo vacía
- Pantalla diseño: `home`. El diseño siempre tiene avisos y no muestra tarjetas «vacías».
- Pantalla app: home_screen.dart:170-176.
- Elemento: «Sin informaciones / No tiene informaciones que mostrar.» (PoliticaCarrusel.componer).
- App hoy: lo pinta como un aviso «Para tu información» sin botón.
- Depende de: AMBOS. La app puede ocultar el carrusel si solo llega esa tarjeta, o backend devolver `cards: []`.
- Prioridad: P2

##### INI-10 Avatar del encabezado
- Pantalla diseño: AppV3.tsx y cuenta.tsx:23-31. DECISIONES §4: «Cambiar de perfil es SOLO la hoja» y se eliminó la pantalla `selector-perfiles`.
- Pantalla app: home_account_actions.dart:27-35. Con empresas empuja `Routes.profileSelector` (ProfileSelectorScreen a pantalla completa, app_router.dart:276-289). Sin empresas va a la pestaña Perfil.
- Elemento: el avatar (`aria-label` «Cambiar de perfil»).
- Diseño: abre siempre la hoja inferior «Cambiar de perfil», también sin empresas. La hoja tiene Mi perfil personal, Solicitudes e invitaciones y Vincular otra empresa.
- App hoy: pantalla completa, o Perfil.
- Depende de: YO. Se cruza con el área Mis empresas, que es la dueña de la hoja.
- Prioridad: P1

##### INI-11 Volver a donde estaba al cambiar de pestaña
- Pantalla diseño: AppV3.tsx:145-147 y 240, kit.tsx:1426-1437 (`ConVolver`). Lo usan los títulos de `home`, `cartelera`, `calendario` y `servicios`.
- Pantalla app: home_shell.dart:64-72 (`goBranch`). No hay equivalente a `ConVolver`.
- Elemento: flecha «Volver a donde estaba» junto al título de la pestaña.
- Diseño: tocar una pestaña reinicia su pila (`nav.raiz`) y el título muestra la flecha para volver a la pila anterior.
- App hoy: cada rama conserva su pila, no hay flecha, y volver a tocar la pestaña activa la reinicia.
- Depende de: YO
- Prioridad: P2

##### INI-12 Servicios: «Mis pagos» → «Estado de cuenta»
- Pantalla diseño: `servicios` (servicios.tsx:365).
- Pantalla app: `/servicios`, services_screen.dart:69-74 → `PaymentsRoutes.list` (app_router.dart:584).
- Diseño: «Estado de cuenta · Transacciones y compromisos».
- App hoy: «Mis pagos · Pagos y recibos».
- Depende de: YO (la pantalla destino es del área Estado de cuenta).
- Prioridad: P1

##### INI-13 Servicios: quitar «Declaraciones»
- Pantalla diseño: `servicios` (servicios.tsx:365). DECISIONES §3 (Servicios = Mi RIF y Estado de cuenta) y §5 («Sin "Declaraciones" como consulta»).
- Pantalla app: services_screen.dart:75-80 «Declaraciones · Consulta las presentadas» → `/declaraciones` («Mis declaraciones», app_router.dart:586). La ruta también entra por el carrusel (home_card_dto.dart:60).
- Depende de: YO
- Prioridad: P1

##### INI-14 Servicios: quitar «Mi expediente» de la persona
- Pantalla diseño: `servicios` (servicios.tsx:367), DECISIONES §3.
- Pantalla app: services_screen.dart:92-98, «Mi expediente · No disponible por ahora», deshabilitada.
- Diseño: Documentos solo tiene «Cartelera fiscal».
- Depende de: YO
- Prioridad: P1

##### INI-15 Servicios: bajada de «Cartelera fiscal»
- Pantalla diseño: servicios.tsx:367: «Declaraciones recientes y RIF».
- Pantalla app: services_screen.dart:86-91: «Tus obligaciones y requerimientos».
- Depende de: YO (y del contenido de INI-17).
- Prioridad: P2

##### INI-16 Consultas públicas y asesor siguen en el código
- Diseño: DECISIONES §1: las consultas públicas quedan fuera para siempre.
- App hoy, oculto con `helpSectionEnabled = false`:
  - services_screen.dart:101-118 («Consultas públicas · Opina sobre las consultas abiertas», «Asesor tributario»).
  - `SupportRoutes.consultations` (support_routes.dart:116).
  - `HomeDestination.consultations` y `NotificationTarget.consultationDetail`.
  - Nada de esto se ve hoy.
- Depende de: YO. Hay que borrar lo de consultas; el asesor se queda apagado.
- Prioridad: P2

##### INI-17 Cartelera fiscal de la persona: contenido distinto
- Pantalla diseño: `cartelera` (servicios.tsx:88-138). Bajada en 104, sección en 119-130.
- Pantalla app: `/cartelera`, portfolio_screen.dart:72-78 y 131-177.
- Diseño: bajada «Tus declaraciones más recientes.» Sección «Mis documentos recientes» con tres filas, cada una con su etiqueta, que abren `doc-detalle`:
  - «RIF personal», «Emitido: 22/07/2022», «Activo».
  - «Declaración IVA, junio 2025», «Período: Jun 2025», «Pendiente».
  - «Declaración ISLR, ejercicio 2024», «Vigente».
- App hoy:
  - Bajada «Lo que tienes por pagar en los próximos 30 días y lo que pagaste en los últimos 30.»
  - Secciones «Por pagar» (etiquetas Vencida/Próxima/Pendiente) y «Pagadas» (Declarada/Pagado → Mis pagos).
  - Es una decisión de Ezequiel del 2026-11-15.
- Depende de: AMBOS
- Endpoint hoy:
  - `GET /api/obligaciones/cartelera` (solo 30 días, `porPagar`/`pagadas`).
  - `GET /api/declarations?impuesto=&page=&size=` (tax-declarations-service, «Consultar declaraciones.yml») podría dar la última de IVA y la de ISLR, si se ordena por fecha.
  - El RIF sale de `GET /api/taxpayers/profile/me`.
- Falta: la última declaración de cada impuesto con su estado, y su PDF.
- Contrato propuesto: `GET /api/obligaciones/cartelera/recientes` → `{"rif":{"rif":"V123456783","emitido":"2022-07-22"},"declaraciones":[{"id":"348336204","impuesto":"30","titulo":"Declaración IVA, junio 2025","periodo":"202506","estado":"PRESENTADA","fechaPresentacion":"2025-07-20","pdfDisponible":true}]}`
- Ya pedido: backend-pendientes §9.2 («Persona natural del diseño: el RIF, la última declaración de IVA y la última de ISLR»).
- Prioridad: P1

##### INI-18 No existe `doc-detalle` en la app
- Pantalla diseño: `doc-detalle` (servicios.tsx:781-810).
- Pantalla app: no existe.
- Diseño:
  - Etiqueta de estado y «Cartelera fiscal obligatoria».
  - Datos: Clasificación, Tipo, Entidad emisora, Estado, Disponibilidad, Período fiscal, Fecha de emisión, Fecha de vencimiento, Contribuyente y RIF.
  - Si ya está emitido: QR, «Descargar» y «Compartir» (el PDF del portal).
  - Si no está emitido: solo «Estará disponible para descargar y compartir cuando el SENIAT lo emita.» (DECISIONES §7).
- Depende de: AMBOS (de INI-17)
- Endpoint hoy: no hay PDF. `GET /api/compromisos/planilla` y las «Planilla de pago» de tax-declarations devuelven JSON.
- Contrato propuesto: `GET /api/declarations/{id}/pdf` → `application/pdf`, la misma planilla del portal.
- Prioridad: P1

##### INI-19 Cartelera de la empresa: «Por pagar» en lugar de «Declaradas», y Pagadas abre Mis pagos
- Pantalla diseño: `cartelera` con perfil de empresa (servicios.tsx:106-117). «Declaradas» con la etiqueta «Presentada» y «Límite …, monto». «Pagadas» abre `empresa-estado-cuenta`.
- Pantalla app: portfolio_screen.dart:131-177. «Pagadas» abre `PaymentsRoutes.list` (app_router.dart:328).
- Depende de: AMBOS. Backend renombró `declaradas`→`porPagar` (22f506cc). El destino Estado de cuenta es YO.
- Prioridad: P1

##### INI-20 Calendario: día elegido al abrir
- Pantalla diseño: `calendario` (servicios.tsx:297-300). Abre en el mes del primer compromiso no vencido, con ese día elegido (también lo dice la nota de PANTALLAS).
- Pantalla app: calendar_screen.dart:116 (`_selected = _today`), por el commit 14befa2d «open on today».
- Depende de: YO
- Prioridad: P1

##### INI-21 Calendario: «Próximos compromisos» desaparece
- Pantalla diseño: servicios.tsx:355. Siempre muestra el resto de los compromisos, sin los del día elegido (DECISIONES §3).
- Pantalla app: calendar_screen.dart:211. Solo muestra «Próximos compromisos» si el día elegido está vacío; con compromisos ese día, la sección no aparece.
- Depende de: YO
- Prioridad: P1

##### INI-22 Calendario: filas de compromisos
- Pantalla diseño: servicios.tsx:311-314.
- Pantalla app: calendar_screen.dart:242-282.
- Diseño:
  - Ícono FileClock.
  - Período en su propia línea y «Vence el dd/mm/aaaa».
  - Etiqueta «Vencido» (rojo), «Próximo» (azul) o «Pendiente» (amarillo).
  - «Ver detalle ›» en los que tienen destino.
- App hoy:
  - Ícono calendarDays.
  - «Vence el … · monto», sin período aparte.
  - Etiquetas «Pagado» (verde, el diseño no la tiene), «Próximo» y «Pendiente». Nunca «Vencido».
  - Las filas no se pueden tocar.
- Depende de: AMBOS. `GET /api/obligaciones/calendario` solo trae los próximos 12 meses (sin vencidas) y `periodo` como «202610».
- Prioridad: P2

##### INI-23 Mi RIF: «Nota de autenticidad»
- Pantalla diseño: `rif-digital` (servicios.tsx:1056): «Este comprobante es informativo. Su validez se verifica con el código QR o consultando el RIF en los servicios oficiales del SENIAT.»
- Pantalla app: `/rif`, tax_id_receipt_screen.dart:197-200. Usa el texto del PDF (tax_id_receipt_pdf.dart:133-136): «La validez de este comprobante debe verificarse a través de www.seniat.gob.ve, Sistemas en Línea…».
- Depende de: YO
- Prioridad: P2

##### INI-24 Mi RIF: texto del error de carga
- Pantalla diseño: servicios.tsx:1030-1034: título «No fue posible cargar la información del RIF» y texto «Verifica tu conexión e intenta nuevamente.»
- Pantalla app: tax_id_receipt_screen.dart:150-170. Muestra `failureOf(error).message`, el texto del servicio.
- Depende de: YO
- Prioridad: P2

##### INI-25 Comprobante de RIF (PDF): frases distintas a las del diseño
- Pantalla diseño: comprobanteRif.tsx:75 y 84-94. Dice copiar `portal-main ComprobantRIF.tsx`.
- Pantalla app: tax_id_receipt_pdf.dart:123-136, 361-367 y 413-421.
- Diseño:
  - Empresa: «Condición: …» + «…retención del 75% del impuesto causado, salvo que incurra en los supuestos establecidos para la retención del 100%.» + la validez «…Sistemas en línea, … "Consulta comprobante digital RIF"…».
  - Persona: sin «Condición», «…retención del 100% del impuesto causado, salvo que esté exento, no sujeto o demuestre ante el Agente de Retención del IVA que es un contribuyente exonerado.», «Documento emitido electrónicamente. No requiere sello húmedo.» y «(Este contribuyente no posee firmas personales)».
- App hoy:
  - Siempre «Condición: X.» y «…retención del {75|100} % del impuesto causado.», según la obligación 35.
  - Siempre la misma validez («Sistemas en Línea», «Consulta Comprobante Digital RIF»).
  - Sin firmas no dice nada; con firmas dice «Firmas personales: N».
- Depende de: YO. Antes hay que confirmar cuál es la versión vigente del portal: la app la sacó del bundle web (8ff3c4d) y el diseño de `portal-main`.
- Prioridad: P2

##### INI-26 Actualizar RIF: faltan correo y teléfono
- Pantalla diseño: `rif-actualizar` paso 2 (servicios.tsx:1141-1176). Tres casillas: «Correo electrónico», «Teléfono de contacto» y «Dirección fiscal». Errores «Selecciona al menos una opción para continuar.», «Ingresa un correo electrónico válido.» e «Ingresa un teléfono válido.»
- Pantalla app: `/perfil/rif/actualizar`, rif_update_screen.dart:285-320. Solo la dirección fiscal.
- Depende de: AMBOS
- Endpoint hoy: `PUT /api/taxpayers/addresses/me` (actualizar-direccion-me.yml) solo escribe el domicilio. El correo y el teléfono de la cuenta van por auth-service `cambio-de-contacto`, que no es el dato del RIF.
- Contrato propuesto: `PUT /api/taxpayers/contact/me` `{"email":"…","phone":"04141234567"}` → 200 con lo guardado. También se puede decidir que el correo y el teléfono vivan solo en Editar perfil y se quiten del diseño.
- Prioridad: P1

##### INI-27 Actualizar RIF: textos de los pasos
- Pantalla diseño: servicios.tsx:1177-1190 (paso 1) y 1141 (paso 2).
- Pantalla app: rif_update_screen.dart:118, 153-169 y 239-277.
- Diseño:
  - Paso 1, subtítulo: «Presiona para actualizar algún dato.» Filas «Nombre(s)», «Apellido(s)» y «Ciudad y estado».
  - Paso 2, subtítulo: «Selecciona solo la información que necesitas actualizar.»
  - Error: «Modifica al menos un dato de la dirección fiscal para continuar.»
- App hoy:
  - «Son los datos registrados. En el siguiente paso puedes actualizar tu dirección fiscal.» y «Cambia solo los datos de la dirección que necesitas actualizar.»
  - Filas «Nombre o razón social», y «Estado» y «Ciudad» por separado.
  - Error en «usted»: «Modifique al menos un dato de la dirección fiscal para continuar.»
- Depende de: YO
- Prioridad: P2

##### INI-28 Actualizar RIF: confirmación y resultado
- Pantalla diseño: servicios.tsx:1108-1138.
  - Confirmación: «Al enviar la solicitud, los cambios quedan pendientes por verificar.»
  - Resultado: «Tu solicitud fue enviada. Recibirás una notificación en …», «N.º de solicitud», «Pendiente de verificación» y el botón «Imprimir comprobante RIF».
- Pantalla app: rif_update_screen.dart:342-346 y 380-426.
  - «Al enviar la solicitud, los datos se actualizarán en el padrón del SENIAT.»
  - «Tus datos quedaron actualizados en el padrón del SENIAT.» y el botón «Ver comprobante RIF».
  - Es lo que hace el backend de verdad: escribe directo.
- Depende de: BACKEND (o decisión de producto)
- Endpoint hoy: `PUT addresses/me` escribe sin número de solicitud.
- Contrato propuesto: `POST /api/taxpayers/rif-update-requests` → `{"requestNumber":"RIF-ACT-2026-001284","status":"PENDIENTE_VERIFICACION"}`. Si se mantiene la escritura directa, se ajusta el diseño. El botón puede llamarse «Imprimir comprobante RIF» sin depender de nada.
- Prioridad: P2

##### INI-29 Alta de notificaciones: título en «usted»
- Pantalla diseño: `notif-consent` (perfil-datos.tsx:325): «Mantente al día».
- Pantalla app: `/notificaciones/alta`, notification_setup_screen.dart:69: «Manténgase al día».
- Depende de: YO
- Prioridad: P2

##### INI-30 Alta de notificaciones: qué queda encendido
- Pantalla diseño: perfil-datos.tsx:334 y 352. «Activar notificaciones» enciende todas (`PREFS_INICIALES` en true). «Ahora no» no las apaga. DECISIONES §8: todas encendidas de inicio.
- Pantalla app: notification_setup_notifier.dart:23-26 y 53-57. «Activar» guarda solo las 2 recomendadas. «Ahora no» (líneas 64-68) guarda `{}`, es decir, todas apagadas.
- Depende de: YO
- Prioridad: P1

##### INI-31 Preferencias: el aviso de arriba
- Pantalla diseño: `notif-prefs` (perfil-datos.tsx:360): «Todas las notificaciones llegan a tu bandeja de **Notificaciones**. Aquí eliges cuáles te avisan también en el teléfono.»
- Pantalla app: notification_preferences_screen.dart:87-91: «Todos los tipos son opcionales. Puedes activarlos o desactivarlos sin afectar tu estado tributario.» El TSV lo marca «Sale».
- Depende de: YO
- Prioridad: P1

##### INI-32 Preferencias: 5 interruptores en lugar de 4
- Pantalla diseño: perfil-datos.tsx:342-348:
  - «Obligaciones y vencimientos» · «Fechas límite, recordatorios y alertas fiscales»
  - «Seguridad de la cuenta» · «Actividad inusual, nuevos accesos y cambios de clave»
  - «Comunicaciones oficiales» · «Resoluciones, providencias y notificaciones del SENIAT»
  - «Campañas informativas y educativas» · «Guías, calendarios, incentivos y novedades fiscales»
- Pantalla app: notification_preferences_screen.dart:98-116 con notification_category.dart:31-51. Usa los 5 textos del alta: «Avisos de seguridad», «Información educativa tributaria» y «Campañas informativas» por separado, con otras bajadas.
- Depende de: YO. El alta sí lleva 5 (perfil-datos.tsx:311-317); solo cambian las preferencias.
- Prioridad: P1

##### INI-33 Preferencias: textos que el diseño no tiene
- Pantalla app: notification_preferences_screen.dart:72-74, 92-97 y 117-121.
  - Subtítulo «N de 5 activas» / «No estás recibiendo avisos».
  - Aviso «Con todas las categorías apagadas no recibirás…».
  - Nota final en «usted»: «Los avisos de seguridad se envían siempre que detectemos un acceso inusual, aunque desactive la categoría.»
- Diseño: solo el aviso de INI-31 y la lista.
- Depende de: YO
- Prioridad: P2

##### INI-34 El push no existe y las preferencias son solo locales
- Diseño: DECISIONES §8. Lo que llega a la bandeja va también por push, respetando las preferencias.
- App hoy: las preferencias se guardan solo en el teléfono (`AppPreferences`, app_preferences.dart:154-162). No se manda ningún token.
- Depende de: BACKEND
- Endpoint hoy:
  - notifications-service solo tiene `GET /api/notifications`, `unread-count`, `PATCH {id}/viewed`, `PATCH viewed` y `GET stream`.
  - `PushNotificationSender` es `NoOpPushNotificationSender` («TODO: … cuando existan tokens de dispositivo»).
- Contrato propuesto:
  - `POST /api/notifications/devices` `{"token":"fcm…","platform":"IOS","appVersion":"0.12.0"}` → 204, y `DELETE /api/notifications/devices/{token}`.
  - `GET` y `PUT /api/notifications/preferences` `{"push":{"OBLIGACIONES":true,"SEGURIDAD":true,"OFICIALES":true,"CAMPANAS":true}}`, todas en true por defecto.
  - Mapeo de categorías: EDUCATIVO→CAMPANAS. Falta decidir EMPRESAS, DOCUMENTOS y PAGOS.
- Ya pedido: el token, sí (backend-pendientes §11, resumen fila 11). Las preferencias, no.
- Prioridad: P1

##### INI-35 Comunicados oficiales y campañas: nadie los emite
- Diseño: DECISIONES §8. Comunicados (Gaceta, lotería, campañas) desde el backoffice; las invitaciones avisan al aceptarse, rechazarse o cancelarse; los inicios de sesión avisan con «¿Eres tú?».
- Backend hoy: solo emite «Registro completado» (dos claves), «Empresa activada» y «Nueva solicitud de relación» (auth-service y tax-payer messages.properties). No hay emisión desde el backoffice, ni del inicio de sesión, ni de invitaciones aceptadas, rechazadas o canceladas.
- Depende de: BACKEND
- Contrato propuesto: `POST /api/notifications/broadcasts` (rol funcionario) `{"category":"OFICIALES"|"EDUCATIVO","title":"…","description":"…","detail":"…","target":null,"audience":{"all":true}}`, más los eventos de invitación y de nuevo inicio de sesión (`type: SEGURIDAD`, `target: SECURITY`).
- No pude ver el Excel de las 26 notificaciones: no está en la carpeta de diseños.
- Prioridad: P1

##### INI-36 Centro: falta «Sí, soy yo» / «No soy yo»
- Pantalla diseño: `notificaciones` (servicios.tsx:915-919). En los avisos de seguridad:
  - «Sí, soy yo» → toast «Gracias por confirmar» / «El inicio de sesión queda como reconocido.»
  - «No soy yo, cambiar mi clave» → Cambiar clave.
- Pantalla app: notification_sheet.dart:31-62. Solo «Ir a la pantalla» y «Guardar comunicación».
- Depende de: AMBOS. La app puede hacerlo sola (leído + toast + ruta de cambiar clave). Backend tiene que emitir ese aviso (INI-35).
- Prioridad: P1

##### INI-37 Centro: falta «Marcar como leída» en la hoja
- Pantalla diseño: servicios.tsx:920.
- Pantalla app: notification_sheet.dart:16-18 lo omite a propósito, porque abrir el aviso ya lo marca.
- Depende de: YO
- Prioridad: P2

##### INI-38 Centro: estados vacíos
- Pantalla diseño: servicios.tsx:909-913: «Sin notificaciones» / «No hay mensajes en esta categoría.» Con filtros, solo «No hay notificaciones con estos filtros» y «Limpiar filtros».
- Pantalla app: notification_center_screen.dart:360-372: «Aquí verás los avisos del SENIAT sobre tu cuenta.» y, con filtros, además «Prueba con otra búsqueda o quita algún filtro.»
- Depende de: YO
- Prioridad: P2

##### INI-39 Centro: destinos que llevan a cosas apagadas
- Pantalla app: notifications_routes.dart:44-69.
  - `PENDING_SIGNATURES` → `/empresa/firmas`. Firmar está apagado (DECLARAR, §1).
  - `PAYMENTS` → «Mis pagos» (debe ir a Estado de cuenta).
  - Las etiquetas `FISCALIZACION` → «Fiscalización» y `CONSULTAS` (notification_format.dart:78-79) se verían si backend las manda.
- Depende de: YO
- Prioridad: P1 en firmas y pagos, P2 en las etiquetas.

##### INI-40 Centro: textos del backend en «usted»
- Backend hoy: «Su empresa recibió una nueva solicitud de relación. Revísela…», «Su registro… se completó…», «Su empresa quedó activada…».
- Depende de: BACKEND (tutear las claves `notification.*`).
- Prioridad: P2

##### INI-41 Avisos emergentes (toast)
- Pantalla diseño: kit.tsx:476-552 (`TarjetaAviso`, `ProveedorAvisos`) y DECISIONES §8.
- Pantalla app: app_toast.dart.
- Diseño:
  - Cuatro tonos con pieza de 40 px cuadrada (radio 12) de color sólido.
  - 6 s, o 9 s con acción.
  - Barra amarilla de tiempo que se detiene al tocar.
  - Botón de acción opcional.
  - El más reciente encima.
  - De una sola línea: todo centrado. Con texto: la X arriba.
- App hoy:
  - Solo éxito: círculo verde de 36 px.
  - 3,5 s, sin barra, sin pausa y sin acción.
  - El más reciente abajo (`[...kept, toast]`).
  - Fila siempre centrada.
  - Se usa con tono de éxito para un error (notification_center_screen.dart:158, «No pudimos marcar tus notificaciones»).
  - Quedan `SnackBar` de Material en home_screen.dart:182, tax_id_receipt_screen.dart:99 y push_foreground_listener.dart:78.
- Depende de: YO
- Prioridad: P2

##### INI-42 Recordatorio que dice que avisará y no avisa
- Pantalla diseño: `obligacion-detalle` (servicios.tsx:290) y acciones.tsx (`Recordatorio`).
- Pantalla app: obligation_detail_screen.dart:105-107 (`ReminderCard`). Se llega desde Cartelera › Por pagar.
- Diseño: «Recordatorio activo» / «Te avisaremos 3 días antes por notificación: …».
- App hoy: muestra la misma frase, pero solo guarda en memoria y no avisa nunca (reminders.dart: «Simulados… no avisan de verdad»). Es una promesa falsa en la app real.
- Depende de: AMBOS. «Notificación» puede ser local en la app; Correo y SMS necesitan backend.
- Contrato propuesto: `POST /api/reminders` `{"obligationId":"…","dueDate":"2026-11-16","offsetDays":3,"channel":"PUSH|EMAIL|SMS"}`, más `GET` y `DELETE /api/reminders/{id}`.
- Ya pedido: en redesign-v3-backend-gaps.md:242, no en backend-pendientes.
- Prioridad: P0. Si no se resuelve, hay que quitar el botón o dejar solo el aviso local.

##### INI-43 «Compartir» comparte texto y no el PDF
- Pantalla diseño: acciones.tsx:128-160 y DECISIONES §7. Compartir manda el PDF como archivo.
- Pantalla app: document_actions.dart:180-240 (`ShareButton` y `ShareLink` mandan texto).
- Se usa en requirement_detail, tax_portfolio y compliance_certificate (Mi cartelera fiscal, `cartelera-req`, `certificado-qr`). Esas pantallas no tienen entrada, igual que en el diseño, y arman PDFs propios con datos de demo.
- Depende de: YO
- Prioridad: P2 (no se ven hoy)

---

**Ya igual:**
- Barra inferior: 5 pestañas, íconos, textos y pastilla.
- Campana con contador «9+».
- «Perfil personal» / «Hola, {nombre}».
- Carrusel «De interés»: los 4 tonos con sus nombres (Atención, Por vencer, Buenas noticias, Para tu información); gira cada 5,2 s y se pausa 8 s.
- Título «Servicios» y la fila «Mi RIF · Datos y comprobante del RIF».
- Mi RIF: credencial, datos, domicilio, CIIU, botones «Actualizar RIF» y «Descargar», «Cargando información del RIF».
- Calendario: título, bajada, «Compromisos del día», «No tienes compromisos para esta fecha.» y la leyenda.
- Cartelera: la fila «Obligaciones del período · ¿Qué debo declarar y cuándo?»
- Alta de notificaciones: lista de 5, «Recomendado» y botones.
- Centro de notificaciones: «{n} sin leer», «Marcar todas», buscador, filtros (Sin leer, Obligaciones, Seguridad, Empresas, Educativo), grupos por fecha, punto rojo, «Ir a la pantalla» y «Guardar comunicación».
- Hoja del recordatorio.
- Facturación oculta (`AppConfig.invoicingEnabled`).
- `mi-cartelera`, `documentos`, `certificado` y `certificado-qr` sin entrada en los dos lados.

#### Resumen
- Se dicen cosas prohibidas o falsas: «RIF activo» en el saludo (INI-01) y el recordatorio que no avisa (INI-42). Son los P0.
- El Inicio y Servicios siguen con la estructura anterior al 20/11:
  - Inicio: «Mis pagos» y «Cartelera» en Accesos rápidos; faltan «Mis empresas» y «Facturación electrónica · Próximamente».
  - Servicios: «Mis pagos», «Declaraciones» y «Mi expediente» deshabilitado.
  - Casi todo esto se resuelve solo en la app, pero el destino «Estado de cuenta» depende del área Estado de cuenta.
- La Cartelera de la persona (últimas declaraciones y RIF, con `doc-detalle` y su PDF) y el carrusel del diseño (acceso aprobado, solicitud pendiente, documento por actualizar, botones propios) necesitan backend. Hoy el carrusel llega además en «usted» y con «30-IMPUESTO AL VALOR AGREGADO».
- Notificaciones:
  - El alta y las preferencias no siguen §8: no todas quedan encendidas, el aviso no es el del diseño y hay 5 interruptores en lugar de 4.
  - El push no existe en el backend (sin token, sin preferencias, `NoOp`) y nadie emite comunicados oficiales, campañas ni avisos de inicio de sesión.
- Calendario: abre en hoy en lugar del próximo compromiso y esconde «Próximos compromisos» cuando el día elegido tiene compromisos.
- El avatar todavía abre la pantalla completa de selección de perfil; el diseño pide la hoja «Cambiar de perfil».

**Dependen de backend (AMBOS o BACKEND):** INI-03, INI-06, INI-07, INI-08, INI-09, INI-17, INI-18, INI-19, INI-22, INI-26, INI-28, INI-34, INI-35, INI-36, INI-40, INI-42.

---

## Anexo 3 · Mis empresas y Cambiar de perfil (EMP)

### Área EMP: Mis empresas, Cambiar de perfil, ficha, «Cambiando a…», Solicitudes e invitaciones y Vincular otra empresa

No modifiqué ningún archivo. Revisé todo lo de abajo leyendo el código de los dos lados. Fuentes:
- Diseño: `src/app/v3/grupos/mis-empresas.tsx`, `empresa.tsx`, `perfil-datos.tsx`, `kit.tsx`, `cuenta.tsx`, `acciones.tsx`, `datos/empresa.ts`, `DECISIONES.md` §4, §10 y §11, `PANTALLAS.md` y los TSV.
- App: `lib/...` de la rama `dev`, contando lo que está sin commitear.
- Backend: `origin/develop` e8cc6afb (21/11).

**Algo raro en el propio diseño (afecta a EMP-17).** DECISIONES §11 pide en «Solicitudes e invitaciones» el texto con lo que espera y el número en rojo. El código del diseño hace otra cosa:
- `AccionesEmpresas` (mis-empresas.tsx:214) pinta el contador en azul (`bg-marca-900`).
- La frase `resumen` («Una invitación por responder y una solicitud en espera de aprobación», empresa.tsx:176-179) se calcula pero no se pinta en ningún sitio.

Como manda DECISIONES, reporto lo de DECISIONES.

---

#### A. Hoja «Cambiar de perfil»

##### EMP-01 Cambiar de perfil es una pantalla completa y debe ser solo una hoja inferior
- Pantalla diseño: `mis-empresas` (nota de la hoja), `HojaCambiarPerfil` (mis-empresas.tsx:222-244), abierta desde `AccionesCuenta` (cuenta.tsx:25-31).
- Pantalla app: ruta `/perfiles` (`Routes.profileSelector`, app_router.dart:276-287), `ProfileSelectorScreen` (profile_selector_screen.dart:37-251). Se abre con `push` desde el avatar (home_account_actions.dart:32-34 y app_router.dart:459).
- Elemento: el contenedor entero.
- Diseño: el avatar del encabezado abre una hoja inferior «Cambiar de perfil» al 90 % de alto:
  - arriba, fijo: Mi perfil personal, el buscador desde 6 empresas y los filtros desde 20;
  - en medio, la lista con scroll;
  - al pie, fijo: la pieza `AccionesEmpresas`.
  - El 21/11 se eliminó la pantalla completa `selector-perfiles` (DECISIONES §4).
- App hoy: pantalla interna completa con el título «Seleccionar perfil» y el subtítulo «Cada perfil tiene sus propias obligaciones y permisos.».
- Depende de: YO.
- Prioridad: P1.

##### EMP-02 Sin empresas, el avatar abre la pestaña Perfil en vez de la hoja
- Pantalla diseño: `AccionesCuenta` (cuenta.tsx:30): el avatar siempre abre la hoja.
- Pantalla app: home_account_actions.dart:31-34, 57 y 65 (`canSwitch ? profileSelector : profile`; con `semanticLabel: 'Perfil'`).
- Elemento: el toque del avatar.
- Diseño: siempre «Cambiar de perfil». Así se llega a **Solicitudes e invitaciones** y a **Vincular otra empresa** aunque no haya empresas.
- App hoy: sin empresas va a Perfil y se anuncia como «Perfil».
- Depende de: YO.
- Prioridad: P1.

##### EMP-03 Textos del selector viejo que el diseño quitó (TSV `selector-perfiles`, «Sale»)
- Pantalla diseño: no existen en la hoja.
- Pantalla app: profile_selector_screen.dart:120-121, 168, 177 y 243-248.
- Elementos: hay que quitar estos textos:
  - «Seleccionar perfil»;
  - «Cada perfil tiene sus propias obligaciones y permisos.»;
  - el título de sección «Mi perfil personal» (en el diseño va como fila fija, sin título);
  - «Mis empresas» como título (en el diseño: «Mi empresa» con 1, «Mis empresas» con 2 a 5, y «Favoritas»/«Todas» desde 6, mis-empresas.tsx:176-182);
  - «Los datos del perfil personal están separados de los de cada empresa. Cambiar de perfil no cambia tu sesión.»
- La fila personal también cambia:
  - Diseño: «Perfil personal», o «En uso, perfil personal» si es el perfil activo (mis-empresas.tsx:196).
  - App: «RIF V-…, persona natural activa» (profile_selector_view_data.dart:90).
- Depende de: YO.
- Prioridad: P2.

##### EMP-04 La hoja lista cada solicitud e invitación; el diseño solo lleva la pieza del pie
- Pantalla diseño: pie de la hoja con `AccionesEmpresas` (mis-empresas.tsx:208-219, 240).
- Pantalla app: profile_selector_screen.dart:191-233.
- Elemento: la sección «Solicitudes e invitaciones (N)».
- App hoy: una fila por solicitud con «Solicitud enviada, rol …. Espera la aprobación de la empresa.» y otra por invitación con «Invitación, rol …», cada una con la etiqueta «Pendiente». El TSV marca las dos como «Sale».
- Diseño: un solo botón contorno **Solicitudes e invitaciones** con su contador, que abre `perfil-empresas`, y un botón fantasma **Vincular otra empresa**.
- Depende de: YO. La app ya tiene `companyInvitationsProvider` y `pendingCompanyRequestsProvider` para el contador.
- Prioridad: P1.

##### EMP-05 Resumen fijo y falso en cada empresa: «3 tareas», «2 declaraciones», «Cartelera al día»
- Pantalla diseño: `FilaEmpresa` (kit.tsx:1207-1253). No lleva píldoras: solo un número rojo con tareas + cartelera por renovar. Las declaraciones ya no se cuentan.
- Pantalla app: profile_selector_screen.dart:311-326 (comentario «Resumen simulado de la empresa»).
- Elemento: tres `StatusTag` fijos, iguales en todas las empresas.
- Diseño: número rojo tipo notificación, sin «declaraciones» (DECISIONES §1 y §4).
- App hoy: «3 tareas», «2 declaraciones» y «Cartelera al día», inventados y repetidos en todas.
- Depende de: YO para quitarlos ya. El número real depende de BACKEND (ver EMP-11).
- Prioridad: **P0**: dice algo falso y nombra declaraciones, que están prohibidas.

##### EMP-06 Forma de la fila de empresa
- Pantalla diseño: `FilaEmpresa`, `AvatarEmpresa` y `GrupoEmpresas` (kit.tsx:1191-1264).
- Pantalla app: `_ProfileCard` y `_Avatar` (profile_selector_screen.dart:254-365) y el detalle en profile_selector_view_data.dart:77-79.
- Diseño:
  - todas en una tarjeta blanca sin borde, con la sombra mínima y el título fuera de la tarjeta;
  - filas de 64 px con separador sangrado;
  - avatar de 36 px con esquinas redondeadas, gris neutro con las iniciales (sin «C.A.», «de»…), y en azul de marca solo la empresa en uso;
  - nombre en hasta 2 líneas;
  - debajo, solo el rol, o «En uso, accionista» en azul;
  - sin RIF, salvo cuando se busca por RIF;
  - sin chevron;
  - a la derecha, la estrella (EMP-10) y el número rojo (EMP-11).
- App hoy:
  - una tarjeta con borde por empresa, separadas 12 px, con borde azul de 2 px en la activa;
  - avatar de 48 px, siempre azul (`brand900`) para las empresas;
  - detalle «RIF J-12345678-9, socio · directivo»;
  - etiqueta verde «En uso»;
  - chevron.
- Depende de: YO.
- Prioridad: P1.

##### EMP-07 El rol que se muestra no es el del diseño
- Pantalla diseño: los roles son Accionista, Representante legal y Autorizado, más Administrador de accesos (datos/empresa.ts:228; DECISIONES §5).
- Pantalla app: session_links.dart:31-56 y 86-87. Las relaciones SAREN del claim `empresas` de `/api/auth/me` se muestran tal cual, unidas con « · » («Socio · Directivo»).
- Diseño: un solo rol por empresa («Accionista», «Representante legal», «Autorizado») y el % solo en la ficha.
- App hoy: el texto crudo del catálogo 01-09 («Socio», «Directivo», «Comisario», «Autorizado uso internet»…).
- Depende de: AMBOS.
  - Hoy existe `GET /api/taxpayers/relationships/me`, con `role.code`/`role.description` y `startedOn` por relación (docs/api-docs/tax-payer/relaciones/natural/01-relaciones-me.yml).
  - También el claim `cargo` del token de `signin-switch`, que da el código menor cuando hay varias relaciones (docs/api-docs/auth-service/signin-switch.yml).
  - La app puede mapear 02 → Accionista, 01 → Representante legal y 06 → Autorizado.
  - Falta decidir (producto/backend) qué rol del diseño corresponde a 03 Directivo, 04 Comisario, 05 Administrador, 07 Pagador autorizado, 08 Apoderado y 09 Vocero cuentadante, y cuál gana cuando hay varios.
  - Propuesta: que backend devuelva `designRole` (`SHAREHOLDER` | `LEGAL_REPRESENTATIVE` | `AUTHORIZED` | `ACCESS_ADMIN`) en el contrato de EMP-11.
  - Está pedido en parte: backend-pendientes 7.2 («el cargo no viaja en el token») y 10.6 («Rol real dentro de la empresa»).
- Prioridad: P1.

##### EMP-08 La vista no crece con la cantidad de empresas
- Pantalla diseño: `CuerpoCambiar` y `ListaEmpresas` (mis-empresas.tsx:87-185 y 233-238).
- Pantalla app: profile_selector_screen.dart:175-190 (una sola columna con todas las tarjetas).
- Diseño:
  - 1 empresa: una fila;
  - 2 a 5: lista compacta sin buscador;
  - 6 o más: buscador «Busca por nombre o RIF», grupos **Favoritas** y **Todas** en orden alfabético, sin «Recientes»;
  - más de 10: el foco llega al buscador cuando la hoja termina de abrirse;
  - 20 o más: filtros rápidos «Todas N» y «Con pendientes N» en una línea (solo los que tienen cuenta > 0), y títulos por letra fijos a la izquierda, sin índice A-Z;
  - 200 o más: lista virtualizada.
- App hoy: nada de esto. Siempre es una lista plana en el orden de llegada del claim.
- Depende de: YO. «Con pendientes» necesita además EMP-11.
- Prioridad: P1.

##### EMP-09 Búsqueda y estado vacío
- Pantalla diseño: `coincide`, `Resaltado` (kit.tsx:1176-1188) y `CuerpoCambiar` (mis-empresas.tsx:166-175).
- Pantalla app: no existe.
- Diseño:
  - busca por nombre o RIF, sin tildes ni mayúsculas y con el RIF sin guiones;
  - lo encontrado va en negrita;
  - el RIF solo se ve cuando la coincidencia es por RIF;
  - el grupo se llama «Resultados (N)»;
  - sin resultados: tarjeta con lupa, «Prueba con otro nombre o con el RIF» y el enlace **Vincular otra empresa**.
- App hoy: no hay buscador.
- Depende de: YO.
- Prioridad: P1.

##### EMP-10 Favoritas
- Pantalla diseño: `FilaEmpresa`, con la estrella siempre visible, mantener presionada 550 ms o deslizar a la izquierda (kit.tsx:1219-1251); `alternarFavorita` con los avisos «Marcada como favorita» y «Quitada de favoritas» y el nombre (mis-empresas.tsx:55-59); el grupo **Favoritas**.
- Pantalla app: no existe.
- Depende de: AMBOS, según la decisión pendiente (DECISIONES §12: «en el teléfono o en la cuenta»).
  - Si es en el teléfono: YO, con almacenamiento local por usuario.
  - Si es en la cuenta: en backend no existe nada (`git grep -i favorit` sin resultados en el código). Contrato propuesto:
    - `GET /api/taxpayers/relationships/me/favorites` → `200 {"rifs":["J313371661","J070123456"]}`
    - `PUT /api/taxpayers/relationships/me/favorites/{rif}` → `204` (idempotente; `404` si no tiene relación vigente con esa empresa)
    - `DELETE /api/taxpayers/relationships/me/favorites/{rif}` → `204`
    - o, mejor, `"favorite": true|false` dentro de cada empresa del listado de EMP-11.
  - No está pedido en backend-pendientes.
- Prioridad: P1.

##### EMP-11 Número rojo de pendientes por empresa (tareas + cartelera por renovar)
- Pantalla diseño: `pendientesDe = tareas + cartelera` (datos/empresa.ts:241); el número rojo en kit.tsx:1243; los filtros «Con pendientes».
- Pantalla app: no existe; solo están los tags fijos de EMP-05.
- Depende de: BACKEND.
  - Hoy existe `GET /api/taxpayers/companies/me/tasks` (docs/api-docs/tax-payer/empresa/tareas/01-tareas.yml) y `GET /api/obligaciones/cartelera` (docs/api-docs/tax-account-service/Cartelera de obligaciones.yml).
  - Las dos son del contribuyente del token: habría que entrar con `signin-switch` a cada empresa. Con 50 o más empresas no es viable.
  - Falta un listado de las empresas de la persona con los pendientes ya calculados (DECISIONES §4: «los calcula el backend»). Contrato propuesto (también sirve para EMP-07, EMP-10, EMP-19, EMP-20 y EMP-21):
    ```
    GET /api/taxpayers/relationships/me/companies?page=0&size=500
    200 {
      "content": [{
        "company": {"taxpayerId": 7562240, "rif": "J313371661", "name": "EXICOL C.A"},
        "roles": [{"code":"02","description":"SOCIO"},{"code":"03","description":"DIRECTIVO"}],
        "designRole": "SHAREHOLDER",
        "since": "2010-05-18",
        "participationPercentage": 55.0,
        "authorized": true,
        "favorite": false,
        "pending": {"tasks": 3, "billboardToRenew": 0, "total": 3}
      }],
      "page": 0, "size": 500, "totalElements": 52, "totalPages": 1
    }
    ```
    Debe venir una fila por empresa, no por relación. `size` hasta 500, o sin paginar: el diseño virtualiza hasta 300 empresas. `pending.total` no cuenta declaraciones.
  - Ya está pedido de otra forma: backend-pendientes 10.4, «Resumen de cada empresa en el selector», todavía con «Tres tareas, Dos declaraciones, Cartelera al día». Hay que actualizarlo: sin declaraciones y con «por renovar».
- Prioridad: P1.

##### EMP-12 Pie de la hoja: la pieza «Solicitudes e invitaciones» y «Vincular otra empresa»
- Pantalla diseño: `AccionesEmpresas` (mis-empresas.tsx:208-219), la misma pieza en la hoja y en Perfil (DECISIONES §4 y §11).
- Pantalla app: profile_selector_screen.dart:236-242.
- Diseño: botón contorno mediano con el icono MailOpen y «Solicitudes e invitaciones» más el contador (en rojo según §11), que abre `perfil-empresas`. Debajo, botón fantasma con Plus, «Vincular otra empresa». Los dos se ven en cualquier perfil.
- App hoy: solo `AppButton.secondary` «Vincular otra empresa», y solo en la sesión personal propia. No hay botón Solicitudes e invitaciones.
- Depende de: YO. Desde una sesión de empresa, Vincular ya muestra «Vuelve a tu perfil personal» (link_company_screen.dart:231-247), así que el botón se puede dejar visible.
- Prioridad: P1.

##### EMP-13 Hoja inferior del kit: alto, zona fija y animación
- Pantalla diseño: `HojaInferior` con `alta`, `fija` y `alAbrir` (kit.tsx:555-621); DECISIONES §11.
- Pantalla app: `showAppBottomSheet` (app_bottom_sheet.dart:16-44 y 77-85).
- Diseño:
  - 90 % de alto con una zona fija arriba (`fija`) y el cuerpo con scroll;
  - abre en 320 ms con `cubic-bezier(0.32,0.72,0,1)` y cierra en 240 ms;
  - el foco del buscador llega cuando termina de abrir.
- App hoy:
  - alto máximo del 85 %, o fijo con `fixedHeight`;
  - sin zona fija aparte;
  - la animación por defecto de `showModalBottomSheet`: no hay `sheetAnimationStyle` en todo `lib/`.
- Depende de: YO.
- Prioridad: P2.

#### B. «Cambiando a…»

##### EMP-14 La pantalla de paso muestra el RIF y el tipo de perfil
- Pantalla diseño: `perfil-transicion` (empresa.tsx:149-158). Solo dice «Cambiando a {nombre}». El TSV marca «Sale» en «RIF {empresa.rif}, perfil de empresa» y «RIF {PERSONAL.rif}, perfil personal».
- Pantalla app: overlay `profile_switch_overlay.dart:53-63`. Los textos salen de profile_switch_notifier.dart:158-175.
- App hoy:
  - título «Cambiando a EXICOL C.A»;
  - debajo, `detail: 'RIF ${formatRif(rif)}, perfil de empresa'` o `'RIF …, perfil personal'`, con guiones;
  - si no conoce el nombre, el título dice el RIF con guiones.
- Diseño: solo el título, sin RIF.
- Depende de: YO.
- Prioridad: P1.

##### EMP-15 Al entrar a una empresa, la app no toma el rol que la persona tiene en ella
- Pantalla diseño: `cambiarA` y `entrarAEmpresa` hacen `nav.poner("emp.rol", CLAVE_ROL[e.rol])` (mis-empresas.tsx:60-66 y 257-264). La empresa se ve con el rol que la persona tiene en ella.
- Pantalla app: active_company_role.dart:17-21. Siempre `CompanyRole.administrator`, simulado.
- Depende de: AMBOS. El token de `signin-switch` ya trae el claim `cargo` (01-09, el menor; signin-switch.yml), pero «por ahora no limita lo que se puede hacer»: la app puede leerlo y mapearlo (ver EMP-07). Pedido en backend-pendientes 7.2 y 10.6. Este punto se cruza con el área de Empresa.
- Prioridad: P1.

#### C. Perfil › Mis empresas

##### EMP-16 Perfil tiene una fila suelta «Mis empresas» y el diseño una sección que crece con la cantidad
- Pantalla diseño: `MisEmpresasEnPerfil` (empresa.tsx:164-203) y `useResumenMisEmpresas` (mis-empresas.tsx:396-402).
- Pantalla app: Perfil › Mi cuenta (profile_screen.dart:213-219 y 97-103).
- Diseño: sección «Mis empresas».
  - 0 empresas: «Tus empresas aparecerán aquí cuando una te dé acceso.»
  - 1: tarjeta con avatar, nombre, «RIF J000000011, accionista» y el botón contorno **Cambiar a esta empresa** (icono ArrowLeftRight).
  - 2 o más: título «Mis empresas (N)», acción «Ver todas (N)» que abre la pantalla `mis-empresas`, y las 3 primeras como `FilaEmpresa` (favoritas primero, luego alfabético). Tocar una cambia de perfil directo.
  - Debajo, la pieza `AccionesEmpresas`.
- App hoy: una fila dentro de «Mi cuenta», «Mis empresas», con el detalle «Empresas e invitaciones», «1 empresa» o «N empresas», que abre `/perfil/empresas`.
- Depende de: YO.
- Prioridad: P1.

##### EMP-17 «Solicitudes e invitaciones» en Perfil, con lo que espera y el número en rojo
- Pantalla diseño: DECISIONES §11, último punto, y PANTALLAS `perfil`: «dice lo que espera ("Una invitación por responder", "una solicitud en espera de aprobación") con el número en rojo, y abre Mis empresas › Solicitudes». Textos «Nuevo» del TSV `MisEmpresasEnPerfil`. Recordatorio: el código del diseño no pinta la frase y usa contador azul (ver la nota del principio).
- Pantalla app: no existe en Perfil. Solo se llega desde la fila «Mis empresas» y luego la pestaña «Solicitudes».
- Diseño: botón o fila «Solicitudes e invitaciones» con el contador rojo (invitaciones pendientes + solicitudes enviadas pendientes), la frase de lo que espera, y que abra `perfil-empresas?tab=solicitudes`. Es la misma pieza que en la hoja.
- Depende de: YO.
- Prioridad: P1.

##### EMP-18 Falta la pantalla «Mis empresas» para administrar
- Pantalla diseño: `mis-empresas` (mis-empresas.tsx:339-393).
- Pantalla app: no existe.
- Diseño:
  - título «Mis empresas» y subtítulo «Toca una empresa para ver su ficha.»;
  - fijos arriba al desplazar, con sombra: el buscador «Busca por nombre o RIF» y los filtros rápidos «Todas N» y «Con pendientes N» (con más de 1 empresa);
  - desde 20 empresas, el botón de filtros con contador. Abre la hoja «Filtrar empresas» con:
    - Rol: Representante legal, Autorizado, Accionista;
    - Estado: Con pendientes, Al día;
    - Ordenar por: Nombre, Usadas recientemente, Con más pendientes;
  - sin búsqueda ni filtros: los grupos Favoritas y Todas;
  - con búsqueda o filtros: «Resultados (N)»;
  - títulos por letra con 20 o más, ordenadas por nombre;
  - sin resultados: «Prueba con otro nombre o con el RIF» y **Limpiar filtros**;
  - tocar una fila abre la ficha (EMP-19); la estrella marca favorita.
- Depende de: YO. Estado y «Con más pendientes» necesitan EMP-11, y «Usadas recientemente» guardar las empresas recientes en el teléfono.
- Prioridad: P1.

##### EMP-19 Falta la ficha de la empresa
- Pantalla diseño: `FichaEmpresa` (mis-empresas.tsx:268-310), una hoja titulada «Empresa».
- Pantalla app: no existe. Lo más parecido es la hoja «Detalle de empresa» de linked_companies_screen.dart:96-120 (Empresa, RIF, Rol, Estado e «Ir a la empresa»), que es otra pantalla (`perfil-empresas?hoja=detalle`).
- Diseño:
  - avatar de 52 px, el nombre y «RIF J000000011»;
  - Datos: «Tu rol» con el % («Accionista, 55 %») y «Desde» («15/06/2025»);
  - sin «Con tu rol puedes»;
  - sección «Pendientes»: «Tareas» (número o «Al día») y «Cartelera fiscal» («N por renovar» o «Al día»), sin «Declaraciones por presentar»;
  - al pie: **Cambiar a esta empresa** (principal, con flecha), **Marcar como favorita** / **Quitar de favoritas** (contorno, Star) y **Salir de esta empresa** (fantasma rojo, LogOut).
- Depende de: AMBOS:
  - el % → BACKEND (EMP-20);
  - «Desde» → ya existe en backend (EMP-21);
  - los pendientes → BACKEND (EMP-11);
  - salir → BACKEND (EMP-22);
  - el resto → YO.
- Prioridad: P1.

##### EMP-20 % de participación de la persona en cada empresa
- Pantalla diseño: `rolCompleto` → «Accionista, 55 %», solo en la ficha (datos/empresa.ts:242).
- Pantalla app: no existe.
- Depende de: BACKEND.
  - Hoy `participationPercentage` existe solo en `shareholders[]` de `GET /api/taxpayers/profile/me` (docs/api-docs/tax-payer/profile-me.yml:340), que es el perfil de la empresa del token: habría que entrar a cada una.
  - `GET /api/taxpayers/relationships/me` no lo trae.
  - Falta agregar `participationPercentage` (number | null, de `PORCENTAJE_PARTICIPACION_R_C`) a cada relación 02 de `relationships/me`, o al listado de EMP-11.
  - No está pedido para la persona: redesign-v3-backend-gaps.md:258 lo pide solo para «Accionistas y beneficiarios» de la empresa.
- Prioridad: P1.

##### EMP-21 «Desde cuándo»: el dato ya existe y la app no lo usa
- Pantalla diseño: «Desde» en la ficha (mis-empresas.tsx:298).
- Pantalla app: no existe. La lista sale del claim `empresas` de `/api/auth/me`, que no trae fecha (session_links.dart; profile_repository_impl.dart:91-110).
- Depende de: YO. `GET /api/taxpayers/relationships/me` devuelve `startedOn` en cada relación (01-relaciones-me.yml). Con varias relaciones con la misma empresa, tomar la más antigua. Ojo: si el destino no está en la base nueva, `counterpart` llega con `null`.
- Prioridad: P1.

##### EMP-22 «Salir de esta empresa»
- Pantalla diseño: `FichaEmpresa.salir` con `useConfirmacion` (mis-empresas.tsx:272-280; acciones.tsx:223-250).
  - Hoja «Salir de esta empresa» con la alerta roja «Dejarás de ver esta empresa en la app. Para volver, pide acceso otra vez con **Vincular otra empresa**.»
  - Datos: Empresa, RIF, Tu rol; nota «Confirmarás con tu rostro o tu huella.»
  - Botón rojo **Salir de esta empresa** con ShieldCheck y **Cancelar**.
  - Luego la verificación biométrica y el aviso «Saliste de la empresa» con el nombre.
- Pantalla app: no existe.
- Depende de: AMBOS. La biometría es local (YO).
  - En backend no hay ruta para que la persona termine su relación. RelationshipController solo tiene `cancel`/`accept`/`reject` de solicitudes de la persona, y `revoke` es de la empresa y exige una solicitud aprobada (backend-pendientes 7.3).
  - Contrato propuesto:
    ```
    POST /api/taxpayers/relationships/me/companies/{rif}/leave
    body: {"reason": "opcional, hasta 250"}
    200 {"rif":"J313371661","endedRelations":[31208282,31208292],"endedOn":"2026-11-21"}
    ```
    Errores: 403 si la cuenta no es de persona natural; 404 sin relación vigente; 409 si es el último administrador de accesos, o si la relación viene del SAREN y no se puede cerrar (decidir).
  - Efecto: `signin-switch` debe rechazar esa empresa, y el claim `empresas` debe dejar de traerla tras `refresh`. Hoy `signin-switch` no mira `AUTORIZADO`: 7.3.
  - No está pedido en backend-pendientes.
- Prioridad: P1.

#### D. Solicitudes e invitaciones (`perfil-empresas`, lado persona)

##### EMP-23 Botón «Vincular otra empresa» de más en la pestaña Mis empresas
- Pantalla diseño: `EmpresasPersona` (perfil-datos.tsx:797-877). No tiene ese botón: Vincular vive en la pieza `AccionesEmpresas`.
- Pantalla app: linked_companies_screen.dart:208-214.
- Elemento: `AppButton.secondary` «Vincular otra empresa».
- Depende de: YO. Quitarlo cuando Perfil y la hoja tengan la pieza (EMP-12 y EMP-16).
- Prioridad: P2.

##### EMP-24 Las solicitudes enviadas se titulan con el RIF y no con la empresa
- Pantalla diseño: Solicitudes › «Solicitudes enviadas» (perfil-datos.tsx:827-829). El diseño solo muestra el vacío «No tienes solicitudes enviadas.», que la app ya tiene igual.
- Pantalla app: linked_companies_screen.dart:231-252.
- App hoy: título «RIF J-…» con guiones y descripción «Rol autorizado uso internet», aunque `request.legalName` llega de `relationship-requests/me` (`company.name`, pending_company_request.dart:136).
- Diseño: nombra a la empresa en todo, por ejemplo «Inversiones Orinoco Digital, C.A., rol autorizado» en avisos.ts:18.
- Depende de: YO. Usar `companyLabel` y el RIF sin guiones.
- Prioridad: P2.

##### EMP-25 Hoja «Invitación empresarial»
- Pantalla diseño: perfil-datos.tsx:855-858.
- Pantalla app: linked_companies_screen.dart:122-137 y 476-501.
- Diseño: al pie, **Aceptar** (principal) y **Rechazar** en variante `peligro-suave` (rojo suave). «Estado» dice «Pendiente de aceptación» o «Rechazada por el destinatario».
- App hoy: **Rechazar** es `AppButton.secondary` (azul) y «Estado» dice «Pendiente»/«Rechazada» (`status.label`).
- Depende de: YO.
- Prioridad: P2.

##### EMP-26 Hoja de confirmación «¿Aceptar/Rechazar esta invitación?»
- Pantalla diseño: perfil-datos.tsx:859-873.
- Pantalla app: `_AnswerSheet` (linked_companies_screen.dart:408-472).
- Diseño:
  - Datos: Empresa, RIF, Rol ofrecido;
  - textos: «El acceso será personal y trazable. La empresa aparecerá en Mis empresas.» y «No se creará una vinculación ni se dará acceso empresarial.»;
  - al pie: **Confirmar** (rojo al rechazar) y **Cancelar** fantasma;
  - sin motivo.
- App hoy:
  - botones «Aceptar invitación» / «Rechazar invitación» y «Volver» (secondary);
  - al rechazar pide «Motivo» obligatorio (hasta 250) y el texto agrega «La empresa verá el motivo.»
- Depende de: AMBOS. `POST /api/taxpayers/relationship-requests/me/{id}/reject` exige `reason`: 400 si falta (natural/06-rechazar-invitacion.yml).
  - Propuesta: aceptar `{}` o `{"reason": null}`.
  - backend-pendientes 7.10 lo pide para `reject`/`revoke` de la empresa; hay que extenderlo a `06-rechazar-invitacion`.
  - Los nombres de los botones son solo YO.
- Prioridad: P2.

##### EMP-27 «Cancelar solicitud» existe en la app y el diseño no lo tiene
- Pantalla diseño: no existe en `perfil-empresas`.
- Pantalla app: tocar una solicitud enviada abre `showCancelPendingRequestSheet` (linked_companies_screen.dart:243-251; cancel_pending_request_sheet.dart): «¿Cancelar esta solicitud?», **Cancelar solicitud**, **Volver».
- Depende de: YO, como decisión. Lo informo para que diseño lo confirme. No recomiendo quitarlo: la API lo soporta (`04-cancelar-solicitud`).
- Prioridad: P2.

#### E. Invitación recibida (`invitacion-recibida`)

##### EMP-28 Falta la pantalla y el aviso de la invitación no abre nada
- Pantalla diseño: `InvitacionRecibida` (empresa.tsx:536-567), llamada desde Notificaciones.
  - Título «Invitación a una empresa»; Datos: Empresa, RIF, Rol propuesto, Estado.
  - Alerta «Acceso personal y trazable»: «Siempre usarás tu propia cuenta, clave y biometría. La empresa no recibirá tus datos de acceso.»
  - Con la cuenta incompleta: «Debes completar la activación de tu cuenta personal antes de aceptar.»
  - Botones **Aceptar invitación** (Check) y **Rechazar invitación** (`peligro-suave`).
  - Resultado «Invitación aceptada»: «La empresa estará en Cambiar de perfil. No cambiaremos de perfil automáticamente.» Resultado «Invitación rechazada»: «No se habilitó el acceso a la empresa.» En los dos, **Volver a notificaciones**.
- Pantalla app: no existe. `NotificationTarget.companyInvitations` da `null` (notifications_routes.dart:66-68): el aviso no lleva a ningún lado.
- Depende de: AMBOS.
  - YO: hacer la pantalla, o como mínimo llevar el destino a `ProfileRoutes.companyRequests`.
  - BACKEND: hoy no se emite ninguna notificación de invitación. En `notifications-service` y `seniat-event-contracts` no hay eventos de relaciones; solo aparece `COMPANY_ACCESS_REQUESTS` en un test. Contrato propuesto: evento `COMPANY_INVITATION_RECEIVED` con target `COMPANY_INVITATIONS` y `data: {"requestId": 9, "companyRif": "J313371661", "companyName": "EXICOL C.A", "role": {"code":"06","description":"AUTORIZADO USO INTERNET"}}`.
  - Ya pedido: backend-pendientes 7.9.
- Prioridad: P1.

#### F. Vincular otra empresa (`vincular-empresa-pn`)

##### EMP-29 Volver desde el paso 1
- Pantalla diseño: `onVolver={() => nav.atras("perfil")}` (empresa.tsx:1282); DECISIONES §4: «Volver desde el primer paso de Vincular regresa a Perfil».
- Pantalla app: `onBack: context.pop` (company_workspace_routes.dart:135). Vuelve a `/perfiles` o a `/perfil/empresas`, según de dónde vino.
- Depende de: YO.
- Prioridad: P2.

##### EMP-30 Paso 2 «Ya tienes acceso a esta empresa»
- Pantalla diseño: empresa.tsx:1268-1271: «Puedes abrir tu perfil de empresa.» y **Ir a la empresa**, que entra directo con «Cambiando a…» (`entrarAEmpresa`).
- Pantalla app: link_company_screen.dart:332-341: «Puedes abrir su perfil de empresa.» y el botón «Volver», que hace `onDone` (pop).
- Depende de: YO. Llamar a `profileSwitchProvider.select(CompanyProfileSelection(rif))`.
- Prioridad: P1.

##### EMP-31 Paso 3: rol solicitado
- Pantalla diseño: empresa.tsx:1255-1260.
  - Título «Rol solicitado».
  - Subtítulo «Se envía a los accionistas; cualquiera de ellos puede aprobarla. Podrás actuar con este rol cuando la aprueben.»
  - Un `Selector` desplegable «Rol solicitado» con solo **Autorizado** y **Representante legal** (reunión 05/11); por defecto, Autorizado.
- Pantalla app: link_company_screen.dart:380-433.
  - Título «Cargo solicitado» y subtítulo «La empresa debe aprobarlo antes de darte acceso.»
  - 9 tarjetas radio con el catálogo completo (`GET /api/taxpayers/relationships/roles`, company_link_repository_impl.dart:18-27): «Representante legal», «Socio», «Directivo», «Comisario», «Administrador», «Autorizado uso internet», «Pagador autorizado», «Apoderado», «Vocero cuentadante».
- Depende de: AMBOS.
  - YO: filtrar a los códigos 01 y 06, rotular «Representante legal» y «Autorizado», y usar el selector.
  - BACKEND: el texto de quién aprueba. La API deja aprobar solo a «la cuenta de la empresa o su representante legal» (juridica/03-aprobar-solicitud.yml), no a «cualquier accionista». Ya pedido: backend-pendientes 7.5. Mientras no cambie, el texto del diseño sería falso.
- Prioridad: P1.

##### EMP-32 Paso 4: confirmar
- Pantalla diseño: empresa.tsx:1248-1253. Filas: Empresa, RIF, «Persona» = «Mariana Salas, V-00***001» (nombre y cédula en la misma fila), «Rol solicitado».
- Pantalla app: link_company_screen.dart:448-455. Filas: Empresa, RIF (con guiones), Persona, «Cédula» aparte y «Cargo solicitado».
- Depende de: YO.
- Prioridad: P2.

##### EMP-33 Paso 5: resultado y retorno
- Pantalla diseño: empresa.tsx:1240-1246.
  - Encabezado de proceso «Autorización pendiente».
  - Resultado «Solicitud enviada»: «Se envió a los accionistas de la empresa; cualquiera de ellos puede aprobarla.»
  - Datos: Empresa, RIF, Cédula, Rol solicitado y Estado como etiqueta ámbar «Autorización pendiente».
  - Botón **Volver a Cambiar de perfil** (`abrirCambiarPerfil`): inicio personal con la hoja ya abierta.
- Pantalla app: link_company_screen.dart:472-499.
  - «La empresa debe aprobarla antes de habilitar tu acceso.»
  - Filas sin Cédula, «Cargo solicitado», Estado como texto plano.
  - Botón «Listo», que hace pop (company_workspace_routes.dart:136).
- Depende de: AMBOS. El retorno, las filas y la etiqueta son YO. La frase «a los accionistas…» depende de backend-pendientes 7.5 (ver EMP-31).
- Prioridad: P1.

##### EMP-34 RIF con guiones en toda el área
- Pantalla diseño: DECISIONES §10, «El RIF se muestra sin guiones (V123456783)»; `fmtRif` del kit.
- Pantalla app: `formatRif` (taxpayer_identity.dart:32-37) da `J-12345678-9`. Lo usan:
  - el selector (profile_selector_view_data.dart:78 y 90);
  - la transición (profile_switch_notifier.dart:162-174);
  - `SessionCompany.displayRif`, en Empresas y Detalle (session_links.dart:84);
  - las invitaciones («RIF de la empresa, con guiones», company_invitations.dart);
  - Vincular (`_rif` armado con guiones, link_company_screen.dart:104).
- Depende de: YO. El backend ya manda el RIF sin guiones.
- Prioridad: P2.

---

#### Pantallas que no hace falta portar
`empresa-solicitar-acceso` no tiene entrada en el diseño. Solo se llega desde `empresa-accion-restringida` (empresa.tsx:1060), y a esa pantalla ninguna otra la abre: no hay `nav.ir("empresa-accion-restringida")` en todo `v3/`. Que la app no la tenga no es diferencia.

#### Ya igual
- Título y subtítulo de Empresas («Empresas», «Consulta tus empresas y gestiona tus autorizaciones.»).
- Pestañas «Mis empresas»/«Solicitudes».
- Filas «{RIF}. Rol: {rol}» con la etiqueta de estado.
- Vacíos «Aún no tienes empresas vinculadas…» y «No tienes solicitudes enviadas.».
- Tarjeta de invitación con «Invitación: {fecha}», **Ver detalle**, **Aceptar** y **Rechazar**.
- Hoja «Detalle de empresa» con **Ir a la empresa**.
- Avisos «Invitación aceptada» e «Invitación rechazada».
- Vincular, pasos 1, 2 y 4: títulos, subtítulos, «Escribe los 9 dígitos del RIF.» y «No encontramos esta empresa.».
- Cambio inmediato con 1,6 s de pantalla de paso y llegada al inicio.

---

#### Resumen
- Lo más grave (**P0**, EMP-05): el selector pinta en cada empresa «3 tareas», «2 declaraciones», «Cartelera al día», fijos e iguales para todas. Es falso y nombra declaraciones. Hay que quitarlo ya.
- La app sigue con la pantalla completa «Seleccionar perfil» (`/perfiles`), que el diseño eliminó el 21/11. Falta la hoja «Cambiar de perfil» con su fila fija, el buscador, la escala por cantidad (6, 10, 20 y 200), las favoritas, la fila nueva y el pie con **Solicitudes e invitaciones** y **Vincular otra empresa** (EMP-01 a EMP-13).
- No existen ni la pantalla «Mis empresas» para administrar ni la ficha con rol y %, «Desde», Pendientes y Salir. Perfil tiene una fila suelta en lugar de la sección que crece con la cantidad, y no tiene la pieza Solicitudes e invitaciones con el número rojo (EMP-16 a EMP-22).
- «Cambiando a…» todavía muestra «RIF J-…, perfil de empresa», y el RIF va con guiones en toda el área (EMP-14 y EMP-34).
- Vincular pide 9 cargos del catálogo en lugar de Autorizado o Representante legal, no entra a la empresa cuando ya hay acceso, y termina en «Listo» en vez de **Volver a Cambiar de perfil** (EMP-29 a EMP-33).
- Del backend ya existe `startedOn` en `relationships/me`, que la app no usa (EMP-21), y el claim `cargo` en el token de `signin-switch` (EMP-15). No existen: pendientes por empresa, % por persona, favoritas en la cuenta, salir de una empresa, notificación de invitación ni el motivo opcional.

**IDs que dependen de backend:**
- BACKEND: EMP-11 y EMP-20.
- AMBOS: EMP-07, EMP-10 (según dónde se guarden las favoritas), EMP-15, EMP-19, EMP-22, EMP-26, EMP-28, EMP-31 y EMP-33.
- Sin pedir todavía en backend-pendientes: el % por persona (EMP-20), las favoritas (EMP-10), salir de una empresa (EMP-22) y el motivo opcional al rechazar una invitación (EMP-26).
- El punto 10.4 de backend-pendientes hay que actualizarlo a «tareas + cartelera por renovar», sin declaraciones.

---

## Anexo 4 · La empresa por dentro (PJ)

### PJ: la empresa por dentro (persona jurídica), diseño frente a la app

Revisé el diseño en `src/app/v3/grupos/empresa.tsx` (E), `datos/empresa.ts`, `datos/avisos.ts` y `grupos/perfil-datos.tsx:1040-1086`, más DECISIONES §5 y los 3 TSV. Lo comparé con la app en `lib/features/company`, `company_home_view.dart`, `lib/core/profile`, `lib/core/relationships` y los routers, y con el backend en `origin/develop` (e8cc6afb).

**Cómo está la app hoy, antes de los detalles:** el rol de empresa es simulado y fijo en `CompanyRole.administrator` (`lib/core/profile/active_company_role.dart:21`). Con sesión real, cualquiera que entra a la empresa administra (`company_notifier.dart:283-289`). Además, `CompanyRepositoryImpl` le pone a toda empresa real la plantilla de demo (`company_repository_impl.dart:60-71`).

---

#### Inicio de la empresa (`home-empresa`)

##### PJ-01 Encabezado con nombre y rol de demo
- Pantalla diseño: `home-empresa` (E:211-225)
- Pantalla app: `/inicio`, `company_home_view.dart:75-79`
- Elemento: etiqueta bajo el RIF
- Diseño: solo «{empresa}» y «RIF J000000011, activa», sin nombre, rol ni %.
- App hoy: además pone el `StatusTag` «${role.personName}, ${role.label}». Con sesión real dice **«Administrador PJ Demo, administrador empresarial»**.
- Depende de: YO
- Prioridad: P0 (dato falso y prohibido en §5)

##### PJ-02 «Mis tareas en esta empresa» es una fila fija falsa
- Pantalla diseño: `home-empresa` (E:230-237, `tareasDe` E:675)
- Pantalla app: `company_home_view.dart:91-103`
- Elemento: sección Mis tareas
- Diseño:
  - Muestra las dos primeras tareas del rol (`FilaTarea`: «{módulo}, {autor}. Límite: {límite}» y etiqueta de estado).
  - Tocar una abre Mis tareas con su hoja.
  - Sin tareas: «Sin tareas pendientes» / «Cuando haya algo por hacer en esta empresa, aparecerá aquí.»
- App hoy: una sola fila fija «Ver el estado de la empresa» / «Inicio, Carlos Rivas, representante. Sin fecha límite.» con etiqueta «Consulta», que abre `/empresa/estado`. Sale igual en empresas reales.
- Depende de: AMBOS. La parte de la app es reemplazar la fila. Las tareas por rol dependen de backend: ver PJ-26.
- Prioridad: P0

##### PJ-03 Quitar la pantalla «Estado de la empresa»
- Pantalla diseño: quitada (§5, «La ficha fija "Estado de la empresa"… ya no está»)
- Pantalla app: `/empresa/estado`, `company_status_screen.dart:17-35`, ruta en `company_workspace_routes.dart:100-104`
- Elemento: pantalla completa
- Diseño: no existe.
- App hoy: filas fijas «Estado del RIF: Activo», «Representante legal: Carlos Rivas», «Cartelera fiscal: 8 de 10 documentos al día», «Declaraciones: 2 por presentar», «Próximo vencimiento: IVA de julio, 05/08/2026», para cualquier empresa.
- Depende de: YO (quitar)
- Prioridad: P0

##### PJ-04 Acceso «Mis pagos» en lugar de «Estado de cuenta»
- Pantalla diseño: E:240
- Pantalla app: `company_home_view.dart:114-119`
- Elemento: segundo acceso rápido
- Diseño: «Estado de cuenta» / «Transacciones y compromisos», abre `empresa-estado-cuenta`.
- App hoy: «Mis pagos» / «Pagos y recibos», abre `/empresa/pagos` (`PaymentsScreen`).
- Depende de: YO. La pantalla Estado de cuenta la revisa otro.
- Prioridad: P1

##### PJ-05 Acceso «Declaraciones» que hay que quitar
- Pantalla diseño: §5, «Sin "Declaraciones" como consulta»
- Pantalla app: `company_home_view.dart:120-125`
- Elemento: tercer acceso rápido
- Diseño: no existe.
- App hoy: «Declaraciones» / «IVA e ISLR», abre `/empresa/declaraciones`.
- Depende de: YO
- Prioridad: P0

##### PJ-06 El tercer acceso no depende del rol como en el diseño
- Pantalla diseño: E:241-242
- Pantalla app: `company_home_view.dart:126-132`
- Elemento: acceso según rol
- Diseño:
  - Accionista y administrador de accesos: «Personas y accesos» / «Solicitudes y usuarios».
  - Los demás: «Cartelera fiscal» / «Declaradas y pagadas».
- App hoy:
  - «Personas y accesos» / «Usuarios autorizados» solo si el rol tiene el permiso `people`; con sesión real lo tiene siempre.
  - Nunca muestra Cartelera fiscal.
- Depende de: AMBOS (rol real: PJ-12)
- Prioridad: P1

##### PJ-07 Falta el acceso «Mi expediente»
- Pantalla diseño: E:243
- Pantalla app: `company_home_view.dart:106-134`
- Elemento: cuarto acceso
- Diseño: «Mi expediente» / «Actas y documentos del SAREN» (ícono Briefcase).
- App hoy: no está.
- Depende de: YO
- Prioridad: P1

##### PJ-08 Falta «Facturación electrónica · Próximamente»
- Pantalla diseño: E:244 (`AccesosRapidos.proximo`, kit.tsx:1481, a todo el ancho, deshabilitado)
- Pantalla app: no existe en ninguna parte de la app.
- Elemento: fila «Facturación electrónica» / «Próximamente»
- Depende de: YO
- Prioridad: P1

##### PJ-09 El carrusel no cambia según el rol
- Pantalla diseño: E:227 y `datos/avisos.ts:53-92`
- Pantalla app: `home_screen.dart:154-177`, `TodayCarousel` «Tu empresa hoy»
- Elemento: avisos «Tu empresa hoy»
- Diseño, por rol:
  - **Accionista:** «Una solicitud de acceso por revisar», «Cartelera: 8 de 10 documentos al día», «Comercializadora Horizonte está activa» («Ver actividad»), «Domicilio fiscal actualizado» («Ver expediente»), «Accionistas y beneficiarios» («Ver estructura»).
  - **Representante:** IVA por vencer («Ver obligaciones»), Domicilio, Cartelera.
  - **Autorizado:** Cartelera, Domicilio, «Retención de IVA de junio por conciliar» («Ver estado de cuenta», abre No conciliados).
  - **Administrador:** IVA, Domicilio, Cartelera, Solicitud.
- App hoy: solo las tarjetas de `GET /api/home/carousel` (obligaciones vencidas y por vencer, al día e informaciones globales), iguales para todos.
- Depende de: BACKEND
  - Existe `GET /api/home/carousel` (`docs/api-docs/tax-account-service/Carrusel de inicio.yml`), sin rol ni tarjetas de empresa.
  - Contrato propuesto, sin cambiar el endpoint ni la forma `{cards:[…]}`. Con sesión de empresa, sumar tarjetas según el cargo de la sesión:
    ```json
    {"cards":[
     {"code":"ACCESS_REQUESTS_PENDING","type":"INFORMATION","title":"Una solicitud de acceso por revisar","description":"Elena Suárez pidió acceso como autorizada.","link":"empresa/personas/solicitudes","linkType":"INTERNAL","actionLabel":"Revisar"},
     {"code":"FISCAL_ADDRESS_APPROVED","type":"SUCCESS","title":"Domicilio fiscal actualizado","description":"El SENIAT aprobó el cambio el 01/07/2026. Ya figura en el RIF de la empresa.","link":"empresa/expediente","linkType":"INTERNAL","actionLabel":"Ver expediente"},
     {"code":"BILLBOARD_STATUS","type":"WARNING","title":"Cartelera: 8 de 10 documentos al día","description":"La licencia municipal vence en 13 días.","link":"cartelera","linkType":"INTERNAL","actionLabel":"Ver cartelera"},
     {"code":"WITHHOLDING_UNRECONCILED","type":"INFORMATION","title":"Retención de IVA de junio por conciliar","description":"Bs. 8.100,00 pendientes de conciliación.","link":"estado-cuenta/no-conciliados","linkType":"INTERNAL","actionLabel":"Ver estado de cuenta"}]}
    ```
  - Regla: `ACCESS_REQUESTS_PENDING` solo para accionista y administrador de accesos. Ya pedido en `backend-pendientes.md` §11.1 (tabla del carrusel) y en `redesign-v3-backend-gaps.md:18` («Avisos del día por persona, empresa y rol»). La forma por rol no está pedida.
- Prioridad: P1

##### PJ-10 Falta el aviso «Una solicitud de acceso por revisar»
- Pantalla diseño: `datos/avisos.ts:50`, §5
- Pantalla app: no existe. La app tiene la ruta `CompanyWorkspaceRoutes.peopleRequests` (`company_workspace_routes.dart:54`) y el conteo `pendingRequests` de `companies/me/tasks`, pero ninguna tarjeta.
- Elemento: aviso del carrusel para accionista y administrador
- Diseño: «Una solicitud de acceso por revisar» / «Elena Suárez pidió acceso como autorizada.», botón «Revisar», abre la pestaña Solicitudes.
- Depende de: AMBOS. Backend: tarjeta `ACCESS_REQUESTS_PENDING` de PJ-09. Alternativa solo app: armarla con `GET companies/me/relationship-requests?status=PENDING`, que hoy el accionista no puede leer (PJ-33).
- Prioridad: P1

##### PJ-11 Enlaces y textos de botón del carrusel sin destinos de empresa
- Pantalla diseño: `datos/avisos.ts`
- Pantalla app: `home_card_dto.dart:55-67`, `home_card_notice.dart:41-53`
- Elemento: destinos `INTERNAL` y texto del botón
- Diseño: botones propios de cada aviso («Revisar», «Ver expediente», «Ver actividad», «Ver estructura», «Ver estado de cuenta», «Ver obligaciones»).
- App hoy: solo rutas de persona. El texto sale del destino («Ver mis pagos», «Ver declaraciones»…). No hay `empresa/personas/solicitudes`, `empresa/expediente`, `empresa/actividad`, `empresa/estructura`, `empresa/tareas` ni `estado-cuenta/no-conciliados`. «Ver declaraciones» contradice §5.
- Depende de: AMBOS. Backend: sumar las rutas al catálogo `docs/rutas-internas-carrusel.md` y mandar `actionLabel`.
- Prioridad: P2

---

#### Roles

##### PJ-12 La app no sabe el rol real de la persona en la empresa
- Pantalla diseño: §5 tabla de roles. `EMPRESA_ROLES` en `datos/empresa.ts:23-30`
- Pantalla app: `active_company_role.dart:16-27` (siempre `administrator`), `company_notifier.dart:283-289`
- Elemento: el rol decide aprobar o rechazar, invitar, revocar, Pagar por internet, el tercer acceso, las tareas y el carrusel
- Diseño:
  - Accionista: viene del SAREN y aprueba o rechaza solicitudes.
  - Representante legal: consulta y descarga, y ve Pagar por internet.
  - Autorizado: consulta y descarga.
  - Administrador de accesos: solo por invitación; invita, aprueba, revoca y ve Pagar por internet.
- App hoy: un rol simulado fijo. Con sesión real todos administran.
- Depende de: AMBOS
  - La app ya recibe el cargo de la persona en el claim `empresas` de `/api/auth/me` (`session_links.dart:31-56`: «Socio», «Representante legal», «Autorizado uso internet»). Podría mapear Socio→Accionista, 01→Representante legal, 06→Autorizado.
  - Falta lo de backend:
    - el cargo en el token de `signin-switch`, que tax-payer lo use al autorizar;
    - el cargo «Administrador de accesos»;
    - los permisos.
  - Contrato: `GET /api/taxpayers/companies/me/session`
    ```json
    {"company":{"rif":"J000000011","legalName":"Comercializadora Horizonte, C.A."},"person":{"rif":"V123456783","name":"Mariana Salas"},"role":{"code":"SHAREHOLDER","label":"Accionista"},"permissions":["APPROVE_ACCESS_REQUESTS","DOWNLOAD"]}
    ```
    - `role.code`: `SHAREHOLDER` | `LEGAL_REPRESENTATIVE` | `AUTHORIZED` | `ACCESS_ADMIN`.
    - `permissions` dentro de: `APPROVE_ACCESS_REQUESTS`, `INVITE_USERS`, `REVOKE_USERS`, `CANCEL_INVITATIONS`, `PAY_ONLINE`, `DOWNLOAD`.
    - Alternativa: los mismos campos como claims del JWT de `signin-switch` (`companyRole`, `companyPermissions`).
  - Ya pedido: `backend-pendientes.md` §7.2 («cargo en el token») y §10.6 («rol real dentro de la empresa»).
- Prioridad: P0

##### PJ-13 El enum `CompanyRole` no coincide con los roles del diseño
- Pantalla diseño: `datos/empresa.ts:24-30` y TSV `empresa-datos.tsv` (EMPRESA_ROLES)
- Pantalla app: `company_role.dart:50-113`
- Elemento: etiquetas, personas y permisos
- Diseño: «Administrador de accesos»; Representante legal, Autorizado y Accionista con la misma persona, «Mariana Salas».
- App hoy:
  - «Administrador empresarial» y «Administrador PJ Demo».
  - Representante legal es «Carlos Rivas».
  - «Contadora externa» / «Ana Pérez»: el diseño ya no tiene contador externo; es Autorizado.
  - «Operadora de facturación» siempre visible, cuando solo va con FACTURACION.
  - «Accionista, 55 %»: el diseño no muestra el %.
  - El administrador y el representante tienen los permisos `file`, `pay` y `sign`, que la app no ejerce.
- Depende de: YO
- Prioridad: P1

##### PJ-14 Los textos de los roles al cambiar rol no son los de `RESUMEN_ROL`
- Pantalla diseño: `RESUMEN_ROL` en `datos/empresa.ts:309-315`, `ROLES_INVITACION` en E:37-45
- Pantalla app: `company_access.dart:11-17` (`accessRoles`), que usa la hoja «Elige el rol» de Cambiar rol (`company_people_screens.dart:263-293`)
- Elemento: tarjetas de rol
- Diseño:
  - Autorizado: «Consulta la empresa y descarga sus documentos.»
  - Representante legal: «Representa a la empresa. En la app, consulta y descarga sus documentos.»
  - Administrador de accesos: «Invita, aprueba y revoca a los usuarios de la empresa.»
  - Sin Contador ni Accionista.
- App hoy: «Representante legal · Firma documentos y autoriza pagos.», «Contador externo · Prepara declaraciones y concilia retenciones.», «Accionista · Consulta el estado, la cartelera y la estructura.», «Autorizado · Solo consulta.» Se ve con USE_FAKE_AUTH, porque con sesión real Cambiar rol está oculto.
- Depende de: YO
- Prioridad: P1 (§5 prohíbe «firma… autoriza pagos»)

##### PJ-15 No existe el cargo «Administrador de accesos» solo por invitación
- Pantalla diseño: §5
- Pantalla app: `company_access.dart:4`; en sesión real, el catálogo de cargos
- Elemento: cargo
- Diseño: «Administrador de accesos», solo por invitación.
- App hoy: el catálogo real son los cargos 01 a 09: REPRESENTANTE LEGAL, SOCIO, DIRECTIVO, COMISARIO, ADMINISTRADOR, AUTORIZADO USO INTERNET, PAGADOR AUTORIZADO, APODERADO, VOCERO CUENTADANTE.
- Depende de: BACKEND
  - Existe `GET /api/taxpayers/relationships/roles` (`tax-payer/relaciones/cargos-solicitables.yml`), sin «Administrador de accesos».
  - Contrato:
    - Nuevo cargo `"10" ADMINISTRADOR DE ACCESOS`. `natural/03-crear-solicitud` lo rechaza con 400; solo lo acepta `juridica/06-invitar-persona`.
    - `GET /api/taxpayers/relationships/roles?purpose=INVITE` responde:
      ```json
      [{"code":"06","label":"Autorizado","summary":"Consulta la empresa y descarga sus documentos.","default":true},{"code":"01","label":"Representante legal","summary":"Representa a la empresa. En la app, consulta y descarga sus documentos."},{"code":"10","label":"Administrador de accesos","summary":"Invita, aprueba y revoca a los usuarios de la empresa."}]
      ```
    - `?purpose=REQUEST` devuelve solo 06 y 01.
  - No está pedido.
- Prioridad: P1

---

#### Servicios de la empresa (`empresa-menu-mas`)

##### PJ-16 Falta el subtítulo con nombre y rol
- Pantalla diseño: E:1111
- Pantalla app: `/servicios`, `services_menu.dart:61-62` (`CompanyMoreScreen`)
- Elemento: subtítulo bajo «Servicios»
- Diseño: «{persona que entró}, {rol}», por ejemplo «Mariana Salas, accionista», sin %.
- App hoy: solo «Servicios» (comentario «Sin bajada desde el diseño del 12/11»).
- Depende de: AMBOS. El nombre lo tiene la app (`sessionLinksProvider.origin`); el rol depende de PJ-12.
- Prioridad: P1

##### PJ-17 «Mis pagos» en lugar de «Estado de cuenta»
- Pantalla diseño: E:1092
- Pantalla app: `company_more_screen.dart:84-89`
- Elemento: fila
- Diseño: «Estado de cuenta» / «Transacciones y compromisos».
- App hoy: «Mis pagos» / «Pagos y recibos», abre `/empresa/pagos`.
- Depende de: YO
- Prioridad: P1

##### PJ-18 Fila «Declaraciones» que hay que quitar
- Pantalla diseño: E:1093-1095 (solo con DECLARAR, como «Declarar»)
- Pantalla app: `company_more_screen.dart:90-95`
- Elemento: fila
- Diseño: no existe.
- App hoy: «Declaraciones» / «Consulta las presentadas».
- Depende de: YO
- Prioridad: P0

##### PJ-19 Texto de la fila Cartelera fiscal
- Pantalla diseño: E:1096
- Pantalla app: `company_more_screen.dart:101-106`
- Elemento: texto de la fila
- Diseño: «Obligaciones declaradas y pagadas».
- App hoy: «Obligaciones y requerimientos de la empresa».
- Depende de: YO
- Prioridad: P2

##### PJ-20 Fila «Expediente societario» en lugar de «Mi expediente»
- Pantalla diseño: E:1096
- Pantalla app: `company_more_screen.dart:107-112`
- Elemento: fila
- Diseño: «Mi expediente» / «Actas y documentos del SAREN».
- App hoy: «Expediente societario» / «Datos del SAREN».
- Depende de: YO
- Prioridad: P1

##### PJ-21 Textos e íconos de las filas de la sección Empresa
- Pantalla diseño: E:1097
- Pantalla app: `company_more_screen.dart:118-129`
- Elemento: descripciones e íconos
- Diseño:
  - «Personas y accesos» / «Usuarios autorizados y solicitudes» (ícono UserCog).
  - «Accionistas y beneficiarios» / «Estructura de la empresa» (ícono Briefcase).
- App hoy:
  - «Quién opera en nombre de la empresa» (ícono user).
  - «Socios, directivos y representante legal» (ícono users).
- Depende de: YO
- Prioridad: P2

##### PJ-22 Código de «Consultas públicas» que sobra
- Pantalla diseño: §1 («fuera de la app para siempre»)
- Pantalla app: `company_more_screen.dart:37-41` y `144-161` (oculto por `helpSectionEnabled = false`)
- Elemento: destino `consultations` y sección «Ayuda y comunicación»
- Diseño: no existe.
- App hoy: no se ve, pero el destino queda en el código.
- Depende de: YO (borrar)
- Prioridad: P2

---

#### Encabezados de las pantallas internas

##### PJ-23 Subtítulo de las pantallas de empresa
- Pantalla diseño:
  - Personas y accesos (E:388): «{empresa}» y debajo «RIF {rif}».
  - Invitar (E:497), detalle de usuario (E:591), nuevo establecimiento (E:1026) y Mi expediente (E:1164): «{empresa}, {rif}».
  - Actividad (E:660), Establecimientos (E:942) y Estructura (`perfil-datos.tsx:1046`): «{empresa}».
- Pantalla app: `company_scaffold.dart:59-67`
- Elemento: subtítulo
- App hoy: con la cuenta propia de la empresa, la razón social; si no, «{empresa} · Administrador PJ Demo · Administrador empresarial» (con USE_FAKE_AUTH o un RIF distinto al de la sesión).
- Depende de: YO
- Prioridad: P1

##### PJ-24 Subtítulo de Mis tareas con la persona de demo
- Pantalla diseño: `empresa-tareas` (E:681-692): «{persona que entró}, {rol}»
- Pantalla app: `/empresa/tareas`, `company_tasks_screen.dart:166-167`
- Elemento: subtítulo
- App hoy: «Administrador PJ Demo, administrador empresarial» siempre, también con sesión real.
- Depende de: AMBOS (rol: PJ-12)
- Prioridad: P0

---

#### Mis tareas (`empresa-tareas`)

##### PJ-25 Las tareas de demo no son las del diseño
- Pantalla diseño: `TAREAS_TODAS` en `datos/empresa.ts:103-112`
- Pantalla app: `company_demo_workspace.dart:41-120`, filtradas por `tasksForRole` (`company_workspace.dart:60`)
- Elemento: lista simulada
- Diseño, con DECLARAR y FACTURACION apagados:
  - Accionista: «Registro pendiente de Andrés León».
  - Representante y autorizado: «Retenciones de IVA de julio 2026» y «Licencia municipal por renovar».
  - Administrador: ninguna.
- App hoy:
  - Tiene «Firmar la declaración de IVA de julio» (autor «Ana Pérez, contadora»), «Autorizar el pago al BCV» («Lucía Torres, operadora») y «Preparar la declaración de IVA de julio». Hay que quitarlas (§5).
  - Tiene «Actualizar la licencia municipal»; debe decir «Licencia municipal por renovar».
  - «Registro pendiente de Andrés León» va al representante y al accionista; debe ir solo al accionista.
  - Con sesión real el rol es administrador y no sale ninguna.
- Depende de: YO (datos de demo)
- Prioridad: P1

##### PJ-26 No hay tareas reales por rol
- Pantalla diseño: §5 «las dos primeras tareas reales del rol»
- Pantalla app: `company_repository_impl.dart:60-71`: la empresa real recibe la plantilla de demo.
- Elemento: origen de las tareas
- Depende de: BACKEND
  - Existe `GET /api/taxpayers/companies/me/tasks` (`tax-payer/empresa/tareas/01-tareas.yml`). Solo trae `ADD_RELATED_PERSONS` y `ADD_BRANCHES`, de la empresa y no por rol; solo la empresa o el representante legal.
  - Contrato: `GET /api/taxpayers/companies/me/tasks?view=role` responde
    ```json
    {"tasks":[{"id":"t-1","title":"Registro pendiente de Andrés León","module":"PEOPLE","moduleLabel":"Personas","origin":"Sistema","dueDate":null,"dueLabel":"Sin fecha","priority":"MEDIUM","status":"PENDING","statusLabel":"Pendiente","link":"empresa/personas"},{"id":"t-2","title":"Licencia municipal por renovar","module":"BILLBOARD","moduleLabel":"Cartelera","origin":"Cartelera fiscal","dueDate":"2026-08-10","priority":"MEDIUM","status":"IN_REVIEW","statusLabel":"En revisión","link":"cartelera"}]}
    ```
    - Filtrado por el cargo de la sesión, accesible a los cuatro roles.
    - `POST /api/taxpayers/companies/me/tasks/{id}/reviewed` para «Marcar como revisada».
  - Ya pedido: `backend-pendientes.md` §10.1 (backend dijo que no está planificado).
- Prioridad: P1

##### PJ-27 Fila real de personas y botón «Agregar sucursal» que el diseño no tiene
- Pantalla diseño: E:681-716
- Pantalla app: `company_tasks_screen.dart:177-185` y `201-207`, `_PeopleTaskRow` (248-287)
- Elemento: fila y botón extra
- Diseño: no existen.
- App hoy:
  - Fila «Una solicitud de acceso por aprobar» o «Suma a tu equipo» / «Invita a quien trabaje contigo…».
  - Botón «Agregar sucursal». En el diseño agregar va solo en Establecimientos.
- Depende de: YO (decidir si se quitan)
- Prioridad: P1

##### PJ-28 Texto del estado vacío
- Pantalla diseño: E:700
- Pantalla app: `company_tasks_screen.dart:209-213`
- Elemento: estado vacío
- Diseño: «Sin tareas pendientes» / «Cuando haya algo por hacer en esta empresa, aparecerá aquí.»
- App hoy: «No tienes acciones asignadas para este rol en este momento.»
- Depende de: YO
- Prioridad: P2

##### PJ-29 A dónde lleva «Abrir»
- Pantalla diseño: `DESTINO_MODULO` (E:671)
- Pantalla app: `company_tasks_screen.dart:79-88`, `app_router.dart:556-575`
- Elemento: botón «Abrir» de la hoja
- Diseño: Retenciones, Pagos y Declaraciones abren Estado de cuenta; Personas abre Personas y accesos; Cartelera abre la cartelera.
- App hoy: «Firmar…» abre `/empresa/firmas`; Declaraciones abre `/empresa/declaraciones`; Pagos y Retenciones abren `/empresa/pagos` («Mis pagos»).
- Depende de: YO
- Prioridad: P2

---

#### Pantallas que hay que quitar o que no existen

##### PJ-30 Quitar «Firmas pendientes»
- Pantalla diseño: `empresa-firmas`, sin entrada (§5)
- Pantalla app: `/empresa/firmas`, `company_work_screens.dart:25-167`, ruta en `company_workspace_routes.dart:125-131`
- Elemento: pantalla con «Revisar y firmar» y «Solicitar corrección»
- App hoy: se llega desde la tarea «Firmar…» del representante (en la demo).
- Depende de: YO (quitar)
- Prioridad: P1

##### PJ-31 Quitar las rutas de Declaraciones y Pagos de la empresa
- Pantalla diseño: `empresa-declaraciones` y `empresa-pagos`, sin entrada (§5 y §6)
- Pantalla app: `/empresa/declaraciones` y `/empresa/pagos` (`company_workspace_routes.dart:112-124`), `HomeDestination.companyFilings` y `companyPayments`, `CompanyDestination.filings` y `payments` (`app_router.dart:454-455`, `539-540`)
- Elemento: rutas y destinos
- Depende de: YO. Pagos se reemplaza por Estado de cuenta.
- Prioridad: P0

##### PJ-32 No hay detalle de declaración desde la Cartelera
- Pantalla diseño: `empresa-decl-detalle` (E:764-790): título, límite, estado, «Resumen tributario», «Trazabilidad» con «Preparada por» y «Firmada por»; sin «Firmar y presentar»
- Pantalla app: no existe. La Cartelera de la app no tiene «Declaradas» sino «Por pagar» (`portfolio_screen.dart:22-30`).
- Elemento: detalle de una declaración presentada
- Depende de: AMBOS. Backend no da quién preparó ni quién firmó; no existe un endpoint para eso.
- Prioridad: P2
- **Ojo, el diseño se contradice:** la fila de «Declaradas» abre `empresa-declaraciones`, la lista con «Revisar y firmar» y «Preparar declaración», no el detalle (`servicios.tsx:109`). Eso choca con §5. Hay que confirmarlo con Daniel antes de construir nada.

---

#### Personas y accesos (`personas-accesos`)

##### PJ-33 Quién aprueba, quién invita y quién solo lee
- Pantalla diseño: E:347-460, §5
- Pantalla app: `/empresa/personas`, `company_people_screens.dart:463-519`, `company_notifier.dart:283-289`
- Elemento: permisos de la pantalla
- Diseño:
  - Accionista: ve Solicitudes con «Aprobar» y «Rechazar», sin «Invitar usuario», y solo su propia fila en Usuarios.
  - Administrador de accesos: invita, aprueba, revoca y cancela invitaciones.
  - Los demás: solo lectura.
- App hoy: con sesión real, cualquier sesión de empresa es «admin». Ve «Invitar usuario», «Aprobar», «Rechazar», «Cancelar invitación» y «Revocar acceso», y la lista completa.
- Depende de: AMBOS
  - Hoy approve y reject solo los pueden la cuenta de la empresa o el representante legal (`relaciones/juridica/03-aprobar-solicitud.yml`, «Quién puede»). El accionista (02) recibe 403, igual que en `02-solicitudes-empresa`, `05-revocar`, `06-invitar` y `07-cancelar`.
  - Contrato:
    - `GET companies/me/relationship-requests` y `POST …/{id}/approve` y `…/reject`: autorizar cargo 02 (socio o accionista del SAREN) y cargo 10.
    - `POST companies/me/relationship-requests` (invitar), `…/{id}/cancel` y `…/{id}/revoke`: solo cargo 10, la cuenta de la empresa y el representante legal (por decidir).
    - El resto: 403 `COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE`.
  - Ya pedido: `backend-pendientes.md` §7.2 y §7.5 («El diseño dice cualquier accionista. La API deja solo a la empresa o a su representante legal»).
- Prioridad: P0

##### PJ-34 Falta el aviso del accionista
- Pantalla diseño: E:390
- Pantalla app: `company_people_screens.dart:483-489` (no hay caso accionista)
- Elemento: alerta arriba de la pantalla
- Diseño: «Apruebas las solicitudes de acceso» / «Como accionista, revisas, apruebas o rechazas quién pide entrar a la empresa. Invitar o revocar usuarios lo hace el administrador de accesos.»
- App hoy: no existe.
- Depende de: AMBOS (rol: PJ-12)
- Prioridad: P1

##### PJ-35 Texto de la vista de solo lectura
- Pantalla diseño: E:391
- Pantalla app: `company_people_screens.dart:484-489`
- Elemento: alerta
- Diseño: «Vista de solo lectura» / «Aquí consultas los usuarios de la empresa. Las solicitudes de acceso las aprueban los accionistas.»
- App hoy: «Tu rol no permite administrar accesos. Solo puedes consultar tus propios permisos.» El TSV lo marca como «Sale».
- Depende de: YO
- Prioridad: P2

##### PJ-36 Pestaña Solicitudes sin permiso, y su contador
- Pantalla diseño: E:393 (contador si `aprueba`) y E:423
- Pantalla app: `company_people_screens.dart:495-497` y `591-599`
- Elemento: vacío de Solicitudes y «Solicitudes (n)»
- Diseño: «Las aprueban los accionistas» / «Aquí verás las solicitudes cuando tu rol sea accionista.» El contador lo ven el accionista y el administrador.
- App hoy: «Sin permisos de administración» / «Solo quien administra los accesos ve las solicitudes.» El contador solo con `admin`.
- Depende de: YO
- Prioridad: P2

##### PJ-37 Texto sin solicitudes
- Pantalla diseño: E:431
- Pantalla app: `company_people_screens.dart:605-610`
- Elemento: tarjeta vacía
- Diseño: «Sin solicitudes por revisar».
- App hoy: «No tienes solicitudes pendientes».
- Depende de: YO
- Prioridad: P2

##### PJ-38 Avatar de las filas
- Pantalla diseño: `FilaPersona` con iniciales (E:75-87)
- Pantalla app: `ListRow` con ícono user (`company_people_screens.dart:539-548`, `573-583`, `614-627`)
- Elemento: avatar
- Depende de: YO
- Prioridad: P2

##### PJ-39 Hojas de solicitud y de invitación
- Pantalla diseño: E:438-447
- Pantalla app: `company_people_screens.dart:347-371` y `404-416`, `_EntryDetail` (644-661)
- Elemento: hojas
- Diseño:
  - Línea «Solicitud recibida» o «Invitación enviada» sobre los datos.
  - En la invitación, Estado «Pendiente de aceptación» y botones «Cancelar invitación» y «Cerrar».
- App hoy: sin esa línea; Estado «Por aceptar»; solo «Cancelar invitación».
- Depende de: YO
- Prioridad: P2

##### PJ-40 Motivo al rechazar
- Pantalla diseño: E:454 («Motivo (opcional)», 180 caracteres)
- Pantalla app: `company_people_screens.dart:390-397` («Motivo» obligatorio, 250)
- Elemento: campo
- Depende de: BACKEND
  - `POST companies/me/relationship-requests/{id}/reject` exige `reason`.
  - Contrato: `reason` opcional (`{}` válido).
  - Ya pedido: `backend-pendientes.md` §7.10.
- Prioridad: P2

##### PJ-41 Texto al cancelar una invitación
- Pantalla diseño: E:381
- Pantalla app: `company_people_screens.dart:419-426`
- Elemento: texto de confirmación
- Diseño: «La acción queda registrada en el historial.»
- App hoy: «La persona ya no podrá aceptarla. La acción queda registrada en el historial.»
- Depende de: YO
- Prioridad: P2

---

#### Invitar usuario (`invitar-operador`) e Invitación enviada

##### PJ-42 Campo «Rol propuesto»
- Pantalla diseño: E:118-140 y E:503
- Pantalla app: `/empresa/personas/invitar`, `company_people_screens.dart:771-794` y `899-905`
- Elemento: campo y hoja de roles
- Diseño:
  - Campo con la etiqueta «Rol propuesto», el rol y su descripción de `RESUMEN_ROL`.
  - Hoja «Elige el rol» con 3 tarjetas: Autorizado (predeterminado), Representante legal y Administrador de accesos.
- App hoy:
  - Fila «{cargo}» / «Cargo que se ofrece».
  - Hoja «Elige el cargo» con los 9 cargos del catálogo en mayúscula inicial («Socio», «Comisario», «Vocero cuentadante»…), sin descripción.
- Depende de: AMBOS (backend: PJ-15)
- Prioridad: P1

##### PJ-43 Falta «Verificar usuario»
- Pantalla diseño: E:463-521
- Pantalla app: `company_people_screens.dart:881-937`, que envía directo
- Elemento: paso de verificación
- Diseño:
  - «Verificar usuario» muestra uno de estos casos: «No encontramos una cuenta personal activa con esta cédula», «Activación personal pendiente», «Este usuario ya tiene acceso a la empresa», «Ya existe una invitación pendiente para esta persona», «Esta persona tiene una solicitud pendiente».
  - Si todo está bien: tarjeta con avatar, nombre y «{rol}, V-33***333» y «La invitación no habilita el acceso hasta que la persona la acepte.»
  - Después, «Enviar invitación».
- App hoy: «Enviar invitación» directo, sin nombre previo.
- Depende de: BACKEND
  - No existe una consulta previa.
  - Contrato: `GET /api/taxpayers/companies/me/invitation-candidates?document=V-33333333` responde
    ```json
    {"status":"CAN_INVITE","name":"Carla Villarroel","maskedDocument":"V-33***333"}
    ```
    `status`: `CAN_INVITE` | `NO_ACCOUNT` | `ACTIVATION_PENDING` | `HAS_ACCESS` | `INVITED` | `HAS_REQUEST`. Mismo permiso que invitar.
  - No está pedido.
- Prioridad: P1

##### PJ-44 Falta el mensaje de invitación
- Pantalla diseño: E:505 («Mensaje de invitación (opcional)», «Añade un mensaje breve», 180)
- Pantalla app: no existe (comentario en `company_people_screens.dart:666-671`)
- Elemento: campo
- Depende de: BACKEND
  - `POST companies/me/relationship-requests` solo recibe `personRif` y `relationCode`.
  - Contrato: `"message": "…"` (hasta 180) en el cuerpo, que se devuelve en `relationship-requests/me` y en la notificación.
- Prioridad: P2

##### PJ-45 Textos de los casos y de la tarjeta
- Pantalla diseño: E:487-493 y E:513
- Pantalla app: `company_people_screens.dart:913-919` y `948-969`
- Elemento: avisos y tarjeta
- Diseño:
  - Sin cuenta: «No encontramos una cuenta personal activa con esta cédula» / «La persona debe activar primero su cuenta de persona natural.»
  - Ya tiene acceso: título «Este usuario ya tiene acceso a la empresa».
  - Tarjeta: «La invitación no habilita el acceso hasta que la persona la acepte.»
- App hoy: «No encontramos una cuenta personal con esta cédula» / «La persona debe registrarse y completar…»; «Esta persona ya tiene acceso a la empresa.» como mensaje; «…hasta que la persona la acepte desde su cuenta personal.»
- Depende de: YO
- Prioridad: P2

##### PJ-46 Pantalla «Invitación enviada»
- Pantalla diseño: `invitacion-enviada` (E:524-533)
- Pantalla app: vista de resultado dentro de Invitar (`company_people_screens.dart:849-879`)
- Elemento: texto y filas
- Diseño: «{nombre} recibirá un aviso para revisar y aceptar el acceso como {rol}.» Filas Persona, Empresa, Rol y Estado (etiqueta «Pendiente de aceptación»).
- App hoy: «{nombre} la verá en Mis empresas, desde su cuenta personal, y podrá aceptar el acceso como {cargo}.» Filas extra «Identificación» y «Cargo» en lugar de «Rol».
- Depende de: AMBOS
  - La API dice que la persona invitada «no recibe aviso» (`06-invitar-persona.yml`).
  - Contrato: notificación `COMPANY_INVITATION_RECEIVED` a la persona al crear la invitación.
  - Ya pedido: `backend-pendientes.md` §7.9.
- Prioridad: P2

---

#### Detalle de usuario (`operador-detalle`)

##### PJ-47 Avisos de bloqueo al revocar
- Pantalla diseño: E:595
- Pantalla app: `company_people_screens.dart:986-994` y `1117-1125`
- Elemento: aviso
- Diseño: «No puedes revocar este acceso: la empresa quedaría sin administrador de accesos.»
- App hoy: «…sin representante legal.», además de «No puedes revocar tu propio acceso.» y «Este acceso viene del registro del SENIAT…».
- Depende de: AMBOS. La regla de backend es «último representante legal» (`RelationshipPolicy.java:79-88`); con el cargo 10 sería «último administrador de accesos».
- Prioridad: P2

##### PJ-48 «Cambiar rol» oculto en sesión real
- Pantalla diseño: E:576-586: hoja de roles, resumen y «Confirmarás con tu rostro o tu huella» (`acciones.tsx:236-244`)
- Pantalla app: `company_people_screens.dart:1004-1037` y `1126` (`canChangeRole: false` en sesión real, `api_company_people_repository.dart:198`)
- Elemento: botón y flujo
- App hoy: en sesión real no existe; en la demo, confirmación sin rostro ni huella y solo en memoria.
- Depende de: BACKEND
  - No hay endpoint.
  - Contrato: `PATCH /api/taxpayers/companies/me/relationships/{personRif}` con `{"relationCode":"10"}`; responde 200 con la relación; 409 si es el último administrador de accesos.
  - Ya pedido: `backend-pendientes.md` §7.8.
- Prioridad: P1

##### PJ-49 Hoja de revocar
- Pantalla diseño: E:606-609, sin motivo; botones «Revocar acceso» y «Cancelar»
- Pantalla app: `company_people_screens.dart:1048-1061`
- Elemento: hoja
- App hoy: pide «Motivo» obligatorio y el botón secundario dice «Volver».
- Depende de: BACKEND (`…/revoke` exige `reason`; pedir que sea opcional, §7.10)
- Prioridad: P2

---

#### Accionistas y beneficiarios (`empresa-estructura`)

##### PJ-50 Pestaña Accionistas
- Pantalla diseño: `perfil-datos.tsx:1048-1069`
- Pantalla app: `/empresa/estructura`, `company_organisation_screens.dart:112-135` y `164-177`
- Elemento: filas de accionistas
- Diseño:
  - Nombre, «{cédula}, {n} % de participación», el % grande.
  - Etiquetas «Beneficiario final» y «Activa» o «Registro pendiente».
  - Enlace «Ver relación», que abre un detalle con Persona, Cédula, Empresa, Rol, Participación, Beneficiario final, Estado de la cuenta y Última actualización, y la nota «La persona aún no completa su registro en SeniatApp.»
- App hoy:
  - Sale de `profile/me` e incluye directivos y autorizados, no solo accionistas.
  - Solo «{documento enmascarado}. {relación}», sin %, beneficiario, cuenta ni detalle.
- Depende de: BACKEND
  - Existe `GET /api/taxpayers/companies/me/shareholders` (`tax-payer/empresa/accionistas/01-accionistas-empresa.yml`, `CompanyShareholdersController.java:23`), pero **no está en el gateway** (`RouteCatalog.java` no la tiene). `porcentajeAccionario` viene siempre `null` y no trae beneficiario ni cuenta.
  - Contrato:
    - Publicar la ruta en el gateway con el scope `taxpayer:read`.
    - Respuesta:
      ```json
      {"personas":[{"rif":"V000000011","tipoDocumento":"V","documento":"00000001","nombre":"MARIANA","apellido":"SALAS","tipoRelacion":"Accionista","porcentajeAccionario":55.0,"beneficiarioFinal":true,"cuentaSeniatApp":"ACTIVE"}],"actualizado":"2026-07-28"}
      ```
      `cuentaSeniatApp`: `ACTIVE` | `PENDING_REGISTRATION` | `NO_ACCOUNT`.
    - Abrirla a los cuatro roles.
  - No está pedido (§10.6b solo habla del expediente).
- Prioridad: P1

##### PJ-51 Pestaña Representantes
- Pantalla diseño: `perfil-datos.tsx:1071-1073`
- Pantalla app: `company_organisation_screens.dart:136-157`
- Elemento: fila
- Diseño: «{cédula}. Representante legal, vigencia indefinida» con la etiqueta «Activa».
- App hoy: «{documento}. Representante legal», sin vigencia ni estado de la cuenta.
- Depende de: BACKEND. Contrato: en la misma respuesta, `representantes: [{rif, nombre, cargo, vigencia: "INDEFINITE" | "2027-01-01", cuentaSeniatApp}]`.
- Prioridad: P2

##### PJ-52 Pestaña Beneficiarios
- Pantalla diseño: `perfil-datos.tsx:1074-1079`
- Pantalla app: `company_organisation_screens.dart:77-85`
- Elemento: contenido
- Diseño: «Beneficiarios finales validados» / «Mariana Salas (55 %) y Andrés León (45 %) declarados como beneficiarios finales. Última actualización: 28/07/2026.»
- App hoy: «Beneficiarios finales» / «Esta información todavía no está disponible en la app.»
- Depende de: BACKEND
  - Contrato: `beneficiariosFinales: [{nombre, porcentaje}]` y `actualizado` en `companies/me/shareholders`, con datos del SAREN (§5: «los datos los da el SAREN»).
  - El criterio sigue por confirmar (§12).
- Prioridad: P1

---

#### Establecimientos y su alta

##### PJ-53 Botón para agregar
- Pantalla diseño: E:943
- Pantalla app: `company_organisation_screens.dart:221-228`
- Elemento: botón al pie
- Diseño: «Agregar establecimiento o sucursal».
- App hoy: «Agregar sucursal».
- Depende de: AMBOS (el alta real solo crea sucursales: PJ-55)
- Prioridad: P2

##### PJ-54 Tarjeta de establecimiento
- Pantalla diseño: E:955-969
- Pantalla app: `company_organisation_screens.dart:194-211` y `268-302`
- Elemento: tarjeta y detalle
- Diseño:
  - Bloque «Cartelera» con «Al día» o «1 documento vence pronto».
  - Botón «Ver establecimiento», que abre el detalle con Dirección, Tipo y Cartelera. PANTALLAS.md dice que lleva descargar y compartir; no lo verifiqué en `irDetalle`.
  - Los nuevos muestran la etiqueta «Por verificar» (E:948).
- App hoy: tocar la tarjeta abre una hoja con Dirección, Tipo, Referencia, Teléfono y Correo, sin cartelera ni «Por verificar».
- Depende de: BACKEND
  - `GET /api/taxpayers/addresses/me` no trae ni la cartelera ni el estado de cada establecimiento.
  - Contrato: por dirección, `nombre`, `tipoEstablecimiento`, `estadoVerificacion: "VERIFIED" | "PENDING"` y `cartelera: {estado: "UP_TO_DATE" | "EXPIRING", texto: "1 documento vence pronto"}`.
  - Ya pedido: `backend-pendientes.md` §10.8.
- Prioridad: P2

##### PJ-55 Formulario de alta
- Pantalla diseño: `empresa-establecimiento-nuevo` (E:983-1038)
- Pantalla app: `/empresa/establecimientos/nueva-sucursal`, `new_branch_screen.dart:75-203`
- Elemento: formulario, confirmación y resultado
- Diseño:
  - Título «Agregar establecimiento».
  - Campos: Tipo (Sucursal, Establecimiento comercial, Depósito o almacén, Oficina administrativa), «Nombre o denominación», Estado, Municipio, Dirección libre, «Punto de referencia (opcional)», Teléfono obligatorio y «Inicio de actividades» (dd/mm/aaaa).
  - «Confirma el establecimiento» con rostro o huella.
  - Resultado: «Establecimiento agregado» / «{nombre} quedó registrado y aparecerá en el RIF de la empresa cuando el SENIAT lo verifique.»
- App hoy:
  - Título «Agregar sucursal».
  - Aviso «Se registra como sucursal comercial… Solo la cuenta de la empresa o su representante legal pueden agregarla.»
  - Dirección por catálogos y «Teléfono (opcional)».
  - «Confirma la sucursal» sin rostro ni huella.
  - Resultado: «Sucursal agregada» / «Quedó registrada en el RIF de {empresa}.»
- Depende de: BACKEND
  - Existe `POST /api/taxpayers/companies/me/branches` (`tareas/02-agregar-sucursal.yml`), siempre tipo 02, sin nombre ni fecha, y registra directo.
  - Contrato:
    - En el cuerpo: `tipoEstablecimiento` (`"SUCURSAL"` | `"ESTABLECIMIENTO_COMERCIAL"` | `"DEPOSITO"` | `"OFICINA_ADMINISTRATIVA"`), `nombre` y `fechaInicioActividades` (`"2020-03-15"`).
    - En la respuesta 201: `estadoVerificacion: "PENDING"`.
  - Ya pedido: `backend-pendientes.md` §10.8. La dirección por catálogos es una exigencia del endpoint: hay que pedirle al diseño que la acepte.
- Prioridad: P1

---

#### Actividad y auditoría (`empresa-actividad-log`)

##### PJ-56 Filas sin rol ni resultado
- Pantalla diseño: E:657-668
- Pantalla app: `/empresa/actividad`, `company_work_screens.dart:226-245`
- Elemento: fila
- Diseño: avatar con iniciales y nombre; «{rol}. {acción}», «{módulo}, {fecha}» y la etiqueta verde de resultado.
- App hoy: ícono según quién actuó, el nombre, la acción y «{módulo deducido}, {fecha}». Sin rol ni resultado. Tiene «Cargar más».
- Depende de: BACKEND
  - Existe `GET /api/taxpayers/companies/me/activity` (`empresa/actividad/01-actividad-empresa.yml`), sin rol, módulo ni resultado.
  - Contrato: en cada fila, `actor.role: {code: "02", label: "Accionista"}`, `module: {code: "PEOPLE", label: "Personas y accesos"}` y `outcome: {code: "APPROVED", label: "Solicitud aprobada"}`.
  - Ya pedido: `backend-pendientes.md` §10.5b.
- Prioridad: P2

---

#### Mi expediente (`empresa-expediente-societario`)

##### PJ-57 Título «Expediente societario»
- Pantalla diseño: E:1164
- Pantalla app: `/empresa/expediente`, `company_organisation_screens.dart:329`
- Elemento: título
- Diseño: «Mi expediente», con subtítulo «{empresa}, {rif}».
- App hoy: «Expediente societario».
- Depende de: YO
- Prioridad: P1

##### PJ-58 Faltan las pestañas Documentos e Historial
- Pantalla diseño: E:1165 y E:1182-1215
- Pantalla app: `company_organisation_screens.dart:310-395`, solo datos y sin segmento
- Elemento: segmento «Datos SAREN», «Documentos» e «Historial»
- Diseño:
  - **Documentos:** lista con nombre, oficina e «Inscrito el {fecha}, N.º {n}, tomo {t}», y la nota «Son los documentos que el SAREN tiene inscritos de la empresa. Se actualizan solos cuando se inscribe uno nuevo.» Cada documento abre una hoja con Tipo de documento, Asunto, Oficina, Fecha de inscripción, «N.º 18, tomo 42-A», Páginas, Fuente «SAREN», y los botones **Descargar** y **Compartir**.
  - **Historial:** línea de tiempo con la acción, quién la hizo, la fecha y el resultado.
- App hoy: no existen.
- Depende de: BACKEND
  - Existe `GET /api/taxpayers/companies/me/corporate-record`, sin documentos ni historial. El puente al SAREN (`GET /api/saren/companies/record`, solo HMAC) solo da el documento constitutivo, en un formato por confirmar.
  - Contrato:
    - `GET /api/taxpayers/companies/me/corporate-record/documents` responde
      ```json
      {"documents":[{"id":"doc-1","name":"Documento constitutivo y estatutos sociales","type":"CONSTITUTIVE","typeLabel":"Documento constitutivo","subject":"Constitución de la compañía anónima…","office":"Registro Mercantil Primero del Distrito Capital","registeredOn":"2019-11-12","number":"18","volume":"42-A","pages":14,"source":"SAREN"}]}
      ```
    - `GET …/documents/{id}/file` devuelve `application/pdf`.
    - `GET /api/taxpayers/companies/me/corporate-record/history` responde
      ```json
      {"items":[{"date":"2026-07-01","action":"Actualización del domicilio fiscal","actor":"Carlos Rivas, representante legal","outcome":"Aprobado por el SENIAT"}]}
      ```
    - Los cuatro roles pueden leerlo.
  - Ya pedido en parte: `backend-pendientes.md` §10.6b (historial). Los documentos no están pedidos.
- Prioridad: P1

##### PJ-59 Lo que falta en «Datos SAREN»
- Pantalla diseño: E:1166-1180, `datos/empresa.ts:177-192`
- Pantalla app: `company_organisation_screens.dart:363-394`
- Elemento: recuadros y filas
- Diseño:
  - Recuadros «RIF activo» y «Solvente» / «Hasta 30/09/2026».
  - Fila «Fecha de constitución».
  - «Domicilio registral», «Capital social», «Capital pagado».
  - «Última actualización del SENIAT: {fecha}».
- App hoy:
  - Sin recuadros.
  - La fila se llama «Fecha de inscripción» aunque lee `incorporationDate` (`corporate_record_repository_impl.dart:27`). Cambiar la etiqueta es solo de la app.
  - Solo «Capital suscrito»; sin domicilio registral ni última actualización.
- Depende de: AMBOS
  - Contrato: sumar a `corporate-record` `registeredAddress`, `shareCapital`, `paidInCapital`, `lastUpdatedOn`, `rifStatus` y `solvency: {solvent: true, until: "2026-09-30"}`.
  - Ya pedido: `backend-pendientes.md` §10.6b.
  - Ojo: «RIF activo» choca con §3 («Sin "RIF activo"»). Confirmarlo con Daniel.
- Prioridad: P2

---

#### Calendario de la empresa (`empresa-calendario`)

Es la misma pantalla que el de la persona, que revisa otro.

##### PJ-60 Secciones y textos del calendario
- Pantalla diseño: E:266-339
- Pantalla app: `/calendario`, `calendar_screen.dart:57-60`, `193-222` y `240-283`
- Elemento: subtítulo, secciones y filas
- Diseño:
  - «Tus próximas fechas y compromisos tributarios.» y la sección «Compromisos del {dd/mm/aaaa}».
  - «Próximos compromisos» siempre, con el resto de los compromisos.
  - Filas «{período}, vence el {fecha}» con las etiquetas Próximo, Pendiente o Vencido. Las que tienen detalle abren la cartelera.
  - Abre en el mes del primer compromiso.
- App hoy:
  - «Consulta tus próximas fechas…» y «Compromisos del día» con la fecha a la derecha.
  - «Próximos compromisos» solo cuando el día elegido está vacío.
  - Filas «Vence el {fecha} · {monto}» con las etiquetas Pagado, Próximo o Pendiente; no se pueden tocar.
  - Abre en hoy (14befa2d).
- Depende de: YO
- Prioridad: P2

##### PJ-61 Falta «Próximas fechas» con responsable
- Pantalla diseño: E:333-337 (`PROXIMAS_FECHAS`): obligación, responsable, fecha y estado
- Pantalla app: no existe.
- Elemento: sección
- Depende de: BACKEND. No existe el dato de responsable por obligación. Contrato: `responsible: {name, role}` en cada obligación de `GET /api/obligaciones/cartelera`, o quitar la sección del diseño.
- Prioridad: P2

---

#### Datos de demo

##### PJ-62 Textos viejos en los datos simulados
- Pantalla diseño: TSV `empresa-datos.tsv`
- Pantalla app: `company_demo_workspace.dart:20`, `45-56`, `100`, `125-170`
- Elemento: datos simulados
- App hoy: «Ana Pérez, contadora», «Lucía Torres, operadora», rol «Contadora» en la actividad, «Firmó la declaración de IVA de junio», «Ana Pérez · Contadora» en la firma, y el RIF de demo «J-00000002-2» con guiones (§10 pide sin guiones). Según el TSV, ahora son «autorizada» y desaparecen las tareas de pago.
- Depende de: YO
- Prioridad: P2

**Ya igual:**
- El título «Usuarios autorizados» y «Usuarios activos (n)».
- Las pestañas Usuarios y Solicitudes.
- «Invitaciones por aceptar (n)» con «No hay invitaciones pendientes» y el enlace «Invitar usuario».
- La etiqueta «Tú».
- Las confirmaciones «¿Aprobar esta solicitud?» y «¿Rechazar esta solicitud?» con sus textos.
- «Revocar el acceso no elimina ni cambia la cuenta de persona natural.»
- «Eres o Es el único administrador de accesos…».
- «Revísala en Solicitudes para evitar duplicados.»
- La hoja de tareas (Módulo, Origen, Límite, Estado; «Abrir» y «Marcar como revisada»).
- «Mis tareas en esta empresa» con «Ver todo».
- «RIF {rif}, activa».
- El carrusel con la etiqueta «Tu empresa hoy» y los tonos por tipo.
- «Mi RIF · Comprobante y datos».
- Las filas Mi RIF, Establecimientos y Actividad y auditoría de Servicios.
- La sección Ayuda oculta.
- Los segmentos de Estructura.
- Las secciones «Identificación registral», «Domicilio y actividad» y «Capital social».

`empresa-accion-restringida`, `trazabilidad-empresa` y `operador-suspender` no tienen entrada en el diseño ni existen en la app: no hay nada que hacer.

---

#### Resumen

1. **Lo más grave es el rol.** La app lo simula fijo como administrador (PJ-12), así que con sesión real:
   - el inicio muestra «Administrador PJ Demo, administrador empresarial» (PJ-01) y Mis tareas lo repite en el subtítulo (PJ-24);
   - la fila fija «Ver el estado de la empresa… Carlos Rivas» y la pantalla «Estado de la empresa» con «Declaraciones: 2 por presentar» salen en cualquier empresa (PJ-02, PJ-03);
   - cualquier persona en la empresa puede invitar, aprobar, revocar y cancelar (PJ-33).
2. **Lo que §5 prohíbe y sigue a la vista:** «Declaraciones» en Inicio y en Servicios (PJ-05, PJ-18, PJ-31), «Mis pagos» en lugar de «Estado de cuenta» (PJ-04, PJ-17), y en código las tareas de firmar, preparar y autorizar pago, «Firmas pendientes» y los roles «Contador externo» y «Firma documentos y autoriza pagos» (PJ-13, PJ-14, PJ-25, PJ-30).
3. **Lo que falta del Inicio:** el carrusel por rol con «Una solicitud de acceso por revisar» (PJ-09, PJ-10), los accesos «Mi expediente» y «Facturación electrónica · Próximamente», y el tercer acceso según el rol (PJ-06 a PJ-08).
4. **Backend no deja aprobar al accionista:** hoy solo la empresa o su representante legal (PJ-33). Tampoco existe el cargo «Administrador de accesos» ni la verificación de la persona antes de invitar (PJ-15, PJ-43).
5. **Mi expediente** solo tiene «Datos SAREN»: faltan Documentos con hoja, Descargar y Compartir, e Historial (PJ-58).
6. **Accionistas y beneficiarios:** sin %, sin beneficiarios finales y sin estado de la cuenta. `companies/me/shareholders` existe en tax-payer pero no está en el gateway (PJ-50 a PJ-52).
7. **El diseño se contradice dos veces:** la fila «Declaradas» de la Cartelera abre `empresa-declaraciones` (`servicios.tsx:109`), y el recuadro «RIF activo» del expediente choca con §3. Hay que confirmarlos con Daniel.

**Dependen de backend (BACKEND o AMBOS):** PJ-02, PJ-06, PJ-09, PJ-10, PJ-11, PJ-12, PJ-15, PJ-16, PJ-24, PJ-26, PJ-32, PJ-33, PJ-34, PJ-40, PJ-42, PJ-43, PJ-44, PJ-46, PJ-47, PJ-48, PJ-49, PJ-50, PJ-51, PJ-52, PJ-53, PJ-54, PJ-55, PJ-56, PJ-58, PJ-59, PJ-61.

Ya pedidos en `docs/backend-pendientes.md`: §7.2, 7.5, 7.8, 7.9, 7.10, 10.1, 10.5b, 10.6, 10.6b, 10.8 y 11.1. No están pedidos: el cargo «Administrador de accesos», la verificación antes de invitar, el mensaje de invitación, el gateway y los campos de shareholders, los documentos SAREN con su PDF, el carrusel por rol y las tareas de consulta por rol.

No modifiqué ningún archivo.

---

## Anexo 5 · Estado de cuenta y Pagar por internet (EDC)

### EDC: Estado de cuenta (antes «Mis pagos») y Pagar por internet

En lo que hay que construir, la app está casi entera por hacer: hoy existe una sola pantalla, «Mis pagos». No modifiqué ningún archivo.

Rutas que cito:
- Diseño: `src/app/v3/...` dentro de `diseños/SeniatApp 2`.
- App: `app-contribuyente-mobile/lib/...`.
- Backend: `core-backend` en `origin/develop`, con TA = `tax-account-service/src/main/java/ve/gov/seniat/taxaccount`.

---

##### EDC-01 «Mis pagos» sigue existiendo (pantalla, título y rutas)
- Pantalla diseño: `estado-cuenta` y `empresa-estado-cuenta` (grupos/estado-cuenta.tsx:182, 238-243). `pago` y `empresa-pagos` quedan sin entrada.
- Pantalla app: `/pagos` (core/router/payments_routes.dart:9-21) y `/empresa/pagos` (company_workspace_routes.dart:36, 120-124). Las dos abren `PaymentsScreen` (features/payments/presentation/screens/payments_screen.dart:85-88).
- Elemento: título, subtítulo, ruta y feature.
- Diseño: título «Estado de cuenta». Subtítulo con el titular «{nombre}, RIF {rif}», por ejemplo «Mariana Salas, RIF V123456783» o «Comercializadora Horizonte, C.A., RIF J000000011» (estado-cuenta.tsx:97-99). §6 dice que «Mis pagos» ya no existe.
- App hoy: título «Mis pagos», subtítulo «Movimientos al día». Rutas, `HomeDestination.payments`/`companyPayments`, `CompanyDestination.payments` y la doc `docs/features/payments.md` siguen llamándose pagos.
- Depende de: YO. El nombre y el RIF ya los tiene la app: personal_home_view.dart:71-78 y company_home_view.dart:71-73.
- Prioridad: P0

##### EDC-02 Acceso rápido del Inicio personal
- Pantalla diseño: `home` (grupos/inicio.tsx:34)
- Pantalla app: Inicio personal, features/home/presentation/screens/personal_home_view.dart:125-130
- Elemento: segundo acceso rápido
- Diseño: «Estado de cuenta», «Transacciones y compromisos», ícono Wallet.
- App hoy: «Mis pagos», «Pagos y recibos». Fuera de mi área, la grilla tampoco coincide: el tercero es «Cartelera» y no «Mis empresas», y falta «Facturación electrónica · Próximamente».
- Depende de: YO
- Prioridad: P1

##### EDC-03 Acceso rápido del Inicio de empresa
- Pantalla diseño: `home-empresa` (grupos/empresa.tsx:239)
- Pantalla app: company_home_view.dart:114-119
- Elemento: segundo acceso rápido
- Diseño: «Estado de cuenta», «Transacciones y compromisos», que abre `empresa-estado-cuenta`.
- App hoy: «Mis pagos», «Pagos y recibos». Además, en company_home_view.dart:120-125 sigue «Declaraciones · IVA e ISLR», que el diseño quitó (§5, área de empresa).
- Depende de: YO
- Prioridad: P1

##### EDC-04 Servicios personal › Mi RIF y pagos
- Pantalla diseño: `servicios` (grupos/servicios.tsx:364)
- Pantalla app: features/home/presentation/screens/services_screen.dart:63-80
- Elemento: filas de la sección
- Diseño: solo «Mi RIF» y «Estado de cuenta · Transacciones y compromisos». «Declarar» está detrás de `DECLARAR` (apagado).
- App hoy: «Mis pagos · Pagos y recibos» (líneas 69-74) y además «Declaraciones · Consulta las presentadas» (líneas 75-79), que hay que quitar.
- Depende de: YO
- Prioridad: P1

##### EDC-05 Servicios de empresa › Mi RIF y pagos
- Pantalla diseño: `empresa-menu-mas` (grupos/empresa.tsx:1092-1093)
- Pantalla app: features/company/presentation/screens/company_more_screen.dart:75-95
- Elemento: filas
- Diseño: «Mi RIF» y «Estado de cuenta · Transacciones y compromisos». Sin Declaraciones.
- App hoy: «Mis pagos · Pagos y recibos» (líneas 84-89) y «Declaraciones · Consulta las presentadas» (líneas 90-94).
- Depende de: YO
- Prioridad: P1

##### EDC-06 Cartelera de empresa › Pagadas
- Pantalla diseño: `cartelera` como empresa (grupos/servicios.tsx:111-116): la fila abre `empresa-estado-cuenta`.
- Pantalla app: features/portfolio/presentation/screens/portfolio_screen.dart:150-176 (`onTap: onPayments`). Se conecta en core/router/app_router.dart:328 con `PaymentsRoutes.list` (`/pagos`).
- Elemento: destino al tocar una fila de Pagadas
- Diseño: abre Estado de cuenta en la vista Transacciones.
- App hoy: abre «Mis pagos».
- Depende de: YO
- Prioridad: P1

##### EDC-07 Aviso «Retención de IVA de junio por conciliar», que abre No conciliados
- Pantalla diseño: carrusel de `home-empresa`, rol autorizado (datos/avisos.ts:69). Usa `ir: "empresa-estado-cuenta"` y `poner: ["ec.vista","no-conciliados"]`; botón «Ver estado de cuenta» (en el TSV del carrusel, «Ver pagos» pasa a «Ver estado de cuenta»).
- Pantalla app: el carrusel viene de `GET /api/home/carousel`.
  - features/home/data/home_card_dto.dart:54-68 solo sabe abrir `'pagos'`, que va a `HomeDestination.payments`.
  - El botón dice «Ver mis pagos» (home_card_notice.dart:45).
  - No hay forma de abrir directo una vista.
- Elemento: enlace interno, texto del botón y vista inicial
- Diseño: botón «Ver estado de cuenta», que abre Estado de cuenta ya en «No conciliados».
- App hoy: «Ver mis pagos», que abre la lista única.
- Depende de: AMBOS
- Backend:
  - Hoy el carrusel solo genera el enlace interno `calendario-obligaciones` (TA/domain/logic/PoliticaCarrusel.java:28-30). Ningún aviso sale de los no conciliados.
  - El patrón de rutas internas sí acepta `estado-cuenta/no-conciliados` (PoliticaEnlace.java:19).
  - Falta una regla que emita la tarjeta cuando `/api/estado-cuenta/no-conciliados` traiga partidas, por ejemplo:
    `{"title":"Retención de IVA de junio por conciliar","description":"Bs. 8.100,00 pendientes de conciliación.","type":"INFORMATION","link":"estado-cuenta/no-conciliados","linkType":"INTERNAL"}`
  - Hay que actualizar `../docs/rutas-internas-carrusel.md:13`, donde `pagos` sigue como «Mis pagos», con `estado-cuenta`, `estado-cuenta/compromisos` y `estado-cuenta/no-conciliados`.
  - No está pedido en docs/backend-pendientes.md.
- Prioridad: P1

##### EDC-08 Tareas de empresa con módulo Pagos o Retenciones
- Pantalla diseño: `empresa-tareas` (grupos/empresa.tsx:671). `DESTINO_MODULO` manda Pagos, Retenciones y Declaraciones (con `DECLARAR` apagado) a `empresa-estado-cuenta`.
- Pantalla app: features/company/presentation/screens/company_tasks_screen.dart:80-87 y app_router.dart:568-569.
- Elemento: destino de la tarea
- Diseño: Estado de cuenta.
- App hoy: «Pagos»/«Retenciones» abren `/empresa/pagos` (Mis pagos) y «Declaraciones» abre la lista de Declaraciones, que el diseño quitó.
- Depende de: YO
- Prioridad: P2

##### EDC-09 Notificaciones PAYMENTS y COMPANY_PAYMENTS
- Pantalla diseño: Estado de cuenta, porque «Mis pagos» no existe (§6).
- Pantalla app: core/router/notifications_routes.dart:52-55 y core/notifications/notification_target.dart:51-55.
- Elemento: destino
- Diseño: Estado de cuenta.
- App hoy: `PaymentsRoutes.list` o `CompanyWorkspaceRoutes.payments`, es decir, Mis pagos.
- Depende de: YO. Conviene acordar con notifications-service un destino para No conciliados.
- Prioridad: P2

##### EDC-10 Las vistas Transacciones, Compromisos y, en empresa, No conciliados
- Pantalla diseño: estado-cuenta.tsx:107-113 y 183. `Segmento` con etiqueta «Vista» y opciones «Transacciones», «Compromisos» y «No conciliados» (esta solo en empresa). La vista inicial sale de `?vista=` o de un aviso.
- Pantalla app: payments_screen.dart:113-169. Es una sola lista, sin vistas.
- Elemento: segmento de vistas
- Diseño: tres vistas separadas, que en el portal son tres consultas.
- App hoy: mezcla en una lista los débitos conciliados y los no conciliados (payments_repository_impl.dart:64-103). No hay vista de compromisos.
- Depende de: YO. Los tres endpoints existen en develop:
  - `GET /api/estado-cuenta/transacciones` (TA/infrastructure/api/controller/EstadoCuentaController.java:84-94)
  - `GET /api/estado-cuenta/no-conciliados` (:115-125)
  - `GET /api/compromisos` (CompromisoPagoController.java:72-83)
  - Están ruteados en el api-gateway, en RouteCatalog.java:836-897.
- Prioridad: P1

##### EDC-11 Transacciones: la app solo muestra «pagos conciliados»
- Pantalla diseño: estado-cuenta.tsx:134-136 muestra todas las transacciones del período: declaraciones, retenciones, anticipos y montos negativos (datos/estado-cuenta.ts:54-61 y 72-78; e5 vale -5.400.000).
- Pantalla app: payments_repository_impl.dart:69-70 filtra con `isReconciledPayment`, que exige débito, `codSituacion 20` y monto mayor que cero (core/tax_account/tax_declaration_rules.dart:122-123).
- Elemento: qué filas salen
- Diseño: todas las filas de `/transacciones`, como el portal.
- App hoy: descarta las de `00`, los créditos y los montos en cero.
- Depende de: YO
- Prioridad: P1

##### EDC-12 La persona ve no conciliados mezclados
- Pantalla diseño: la persona solo tiene Transacciones y Compromisos (estado-cuenta.tsx:107-110 y 140: `empresa ? NO_CONCILIADOS_PJ : []`).
- Pantalla app: payments_repository_impl.dart:85-97 y la etiqueta «Por conciliar» en payments_screen.dart:214-219.
- Elemento: pagos no conciliados en el perfil personal
- Diseño: no se muestran a la persona.
- App hoy: se muestran con la etiqueta «Por conciliar».
- Depende de: YO
- Prioridad: P1

##### EDC-13 Fila del estado de cuenta
- Pantalla diseño: `FilaCuenta` (estado-cuenta.tsx:53-78, 192):
  - el título completo con todo el ancho (`descripcion`);
  - debajo, a la izquierda «{tipoDoc}, {fechaOp}» (por ejemplo «Declaración mensual, 15/10/2026») y a la derecha el monto con «Bs.» en pequeño y gris;
  - un monto negativo va en rojo;
  - el ícono depende del tipo (Retención: Receipt; Anticipo: Wallet; lo demás: FileText);
  - las filas van dentro de una sola tarjeta (`ListaMovimientos`).
- Pantalla app: `_PaymentCard` (payments_screen.dart:173-227): una tarjeta por pago.
- Elemento: fila
- Diseño: lo de arriba, sin etiqueta de estado.
- App hoy:
  - título armado como «{renta} — Período {mes año}» (payments_repository_impl.dart:124-132);
  - monto en negrita, nunca en rojo;
  - etiqueta «Conciliado» o «Por conciliar»;
  - «Fecha: dd/mm/aaaa»;
  - sin ícono y sin tocar.
- Depende de: YO, con el dato por verificar.
  - backend-api.md:940 dice que `fechaOperacion` llegaba `null` en dev.
  - Desde 91b7c468 la consulta nativa lee `p.fecha_operacion` (TA/infrastructure/persistence/EstadoCuentaRepositoryAdapter.java:136). Hay que comprobar en dev que ya llega.
- Prioridad: P1

##### EDC-14 Transacciones agrupadas por mes con su total
- Pantalla diseño: estado-cuenta.tsx:145-147 y 190-194. Cada `Seccion` lleva el mes como título (por ejemplo «Octubre 2026») y el total del mes.
- Pantalla app: no existe.
- Elemento: secciones por mes
- Depende de: YO. Necesita `fechaOperacion`; ver EDC-13.
- Prioridad: P1

##### EDC-15 Resumen arriba
- Pantalla diseño: `Resumen` (estado-cuenta.tsx:81-91, 189, 198-199, 210): etiqueta, monto a 24 px a todo el ancho (no se corta) y una línea de detalle.
  - Transacciones: «Últimos 12 meses» o «Del dd/mm/aaaa al dd/mm/aaaa», y «1 transacción» o «N transacciones».
  - Compromisos: «Por pagar» y «N compromisos», con «, N vencidos» en rojo.
  - No conciliados: «Por conciliar» y «1 pago» o «N pagos».
- Pantalla app: no existe.
- Depende de: YO
- Prioridad: P1

##### EDC-16 Buscador y línea de resultados
- Pantalla diseño:
  - `BarraBusqueda` con el marcador «Buscar» y el botón de filtros con una burbuja que cuenta los filtros activos (estado-cuenta.tsx:184; kit.tsx:1000-1025). Busca en descripción, número de documento, tipo y concepto; en No conciliados, en referencia y banco (líneas 131-140).
  - `LineaResultados`: «N resultados» y «Limpiar filtros», solo cuando hay un filtro o una búsqueda (línea 186; kit.tsx:1056-1063).
- Pantalla app: no existe. En core no hay buscador ni filtros rápidos; solo existen en notifications/presentation/widgets/inbox_filters.dart.
- Depende de: YO
- Prioridad: P1

##### EDC-17 Impuesto en chips: falta IGTF
- Pantalla diseño: `FiltrosRapidos` con etiqueta «Impuesto»: IVA, ISLR, IGTF y Retenciones. Son de selección múltiple y van en una fila deslizable (estado-cuenta.tsx:37-39 y 185).
- Pantalla app: `CatalogSelectField` con etiqueta «Impuesto» y el marcador «Todas»; opciones Todas, IVA, ISLR y Retenciones, de a una (payments_screen.dart:54-60 y 96-112).
  - `TaxGroup` no tiene IGTF (core/tax_account/tax_group.dart, `filterable = [vat, incomeTax, withholding]`).
  - Los códigos 20, 21 y 20B caen en «Otros», que no tiene chip.
- Elemento: filtro de impuesto
- Depende de: YO
- Prioridad: P1

##### EDC-18 Empresa: la lista completa de impuestos del portal, con buscador
- Pantalla diseño: en la hoja, `Selector` con etiqueta «Lista completa de impuestos (como en el portal)». Empieza en «Todos los impuestos», trae buscador y las 31 opciones de `IMPUESTOS_PJ_PORTAL` (estado-cuenta.tsx:220-222; datos/estado-cuenta.ts:91-105).
- Pantalla app: no existe.
- Depende de: YO. El backend ya lo tiene:
  - `GET /api/catalogos/impuestos` (TA/.../CatalogoController.java:28-30; docs `tax-account-service/Catalogo de impuestos.yml`).
  - Los tres listados aceptan `codImpuesto` (EstadoCuentaController.java:88 y 119; CompromisoPagoController.java:76).
  - Ojo: el catálogo viene en MAYÚSCULAS («19-DECLARACIÓN ESPECIAL PARA LA PROTECCIÓN…»); el diseño lo muestra con mayúscula inicial. Habría que formatearlo en la app o pedirlo a backend.
- Prioridad: P1

##### EDC-19 Hoja de filtros
- Pantalla diseño: `HojaFiltros` con título «Filtrar estado de cuenta» y tres grupos: «Impuesto» (chips que envuelven), la lista de empresa y «Período de las transacciones». Al pie, fijos, «Limpiar» y «Ver N resultados» o «Ver 1 resultado», con la cuenta en vivo (estado-cuenta.tsx:216-233; kit.tsx:1066-1081). Se abre con `?hoja=filtros`.
- Pantalla app: no existe. Las fechas van sueltas en la pantalla, con «Aplicar filtro» (date_range_filter.dart:146-150).
- Depende de: YO
- Prioridad: P1

##### EDC-20 Período: atajos de 3, 6 y 12 meses, Fechas con tope de un año y sus avisos
- Pantalla diseño (estado-cuenta.tsx:116-129 y 223-231):
  - Segmento «3 meses», «6 meses», «12 meses» y «Fechas»; arranca en 12.
  - Con Fechas: «Desde» y «Hasta». «Desde» empieza tres meses atrás (línea 119).
  - Avisos en rojo: «Escribe las dos fechas.», «La fecha final va después de la inicial.» y «El intervalo máximo es de un año.».
  - Sin error, la ayuda dice «Hasta un año, como en el portal web.».
  - El período solo filtra Transacciones.
- Pantalla app: `DateRangeFilter` (core/widgets/date_range_filter.dart:67-150).
  - «Desde» deja elegir hasta 1900, sin tope de un año.
  - «Hasta» acepta «Presente» y tiene la X «Quitar fecha hasta».
  - Botón «Aplicar filtro». Sin atajos y sin avisos.
  - Un rango de más de un año termina en el 400 `DATE_RANGE_TOO_LONG` del backend, que se pinta como «No pudimos cargar tus pagos».
- Depende de: YO. El backend ya valida el año y que no sea futura (docs `Estado de cuenta - transacciones.yml`).
  - No conciliados también exige `fechaDesde` y `fechaHasta`, así que la app debe mandarle una ventana aunque el diseño no la filtre.
- Prioridad: P1

##### EDC-21 Vista Compromisos
- Pantalla diseño (estado-cuenta.tsx:137-139, 197-207; kit.tsx:963-966):
  - Orden por vencimiento.
  - Bloque de fecha: día y mes en tres letras («ENE»…«DIC»), con color según la urgencia: normal en marca, pronto (7 días o menos) en ámbar, vencido en rojo.
  - Meta: «Venció hace N días», «Vence hoy», «Vence mañana» o «Vence en N días», con el mismo color.
  - Nota al pie, según el rol:
    - «Págalos por internet: abre uno y toca **Pagar por internet**. Al conciliarse, pasan a Transacciones.»
    - «Los paga por internet el representante legal. Al conciliarse, pasan a Transacciones.»
- Pantalla app: no existe. `TaxAccountSource.commitments()` sigue en core (tax_account_source.dart:72-75), pero ninguna pantalla lo usa (backend-api.md:862).
- Depende de: AMBOS, por verificar.
  - `GET /api/compromisos` existe y la consulta ya lee `cp.fecha_vencimiento_comp_pago` (TA/.../persistence/CompromisoPagoRepositoryAdapter.java:229).
  - Pero los ejemplos de `Compromisos de pago (propios).yml` siguen con `"fechaVencimiento": null`, y backend-api.md:937 dice que llegaba `null`. La planilla sí la trae («2026-09-11» en `Planilla de compromiso.yml`).
  - Si en dev sigue llegando `null`, hay que pedir a backend que `fechaVencimiento` venga lleno en la lista. Sin ella no se puede ordenar ni dar urgencia. No está en backend-pendientes.
  - Además, el DTO de la app (tax_account_dtos.dart:73-119) no lee los campos nuevos `forma`, `codigoPuc` y `descripcionPuc` (de 7f6dde1b).
- Prioridad: P1

##### EDC-22 Detalle de una transacción
- Pantalla diseño: `abrirTransaccion`, que abre el `detalle` genérico (estado-cuenta.tsx:150-156; grupos/ayuda.tsx:488-503).
  - Título: la descripción. Subtítulo: «{tipoDoc}, {fechaOp}».
  - Filas: «Contribuyente» (o «Empresa»), «RIF», «Impuesto», «Tipo de documento», «Número de documento», «Concepto contable», «Período», «Fecha de operación», «Monto» y «Origen». Son las 9 columnas del portal más el titular.
  - Nota: «Es la misma planilla que ves en el portal web.».
  - Pie con dos botones: «Descargar» y «Compartir».
- Pantalla app: no existe. Las tarjetas no se pueden tocar.
- Depende de: YO para la pantalla (todos los campos vienen en `TransaccionCuentaDto`) y BACKEND para el PDF (EDC-24).
- Prioridad: P1

##### EDC-23 Detalle de un compromiso
- Pantalla diseño: `abrirCompromiso` (estado-cuenta.tsx:157-165).
  - Etiqueta «Vencido» o «Por pagar». Subtítulo «Vence el dd/mm/aaaa».
  - Filas: titular, «Impuesto», «Tipo de documento», «Documento de origen», «Concepto contable», «Período», «Vence», «Monto» y «Origen».
  - `sinDocumento`: sin Descargar ni Compartir (§7) y sin «Descargar planilla».
  - Pie: **Pagar por internet**.
  - Nota: «Toca **Pagar por internet**, elige tu banco y paga desde su banca en línea. Cuando el banco reporte el pago, aparecerá en Transacciones.»
- Pantalla app: no existe. `ObligationDetailScreen` (features/portfolio/presentation/screens/obligation_detail_screen.dart) es la obligación de la Cartelera, no esto.
- Depende de: YO (el rol en EDC-27)
- Prioridad: P1

##### EDC-24 Descargar y Compartir la planilla del portal (transacción y no conciliado)
- Pantalla diseño: el detalle genérico con `BotonDescargar` y `BotonCompartir` (ayuda.tsx:494-497). §6 y §7: es la MISMA planilla del portal, la app no arma un PDF propio, y «Imprimir» del portal es «Descargar».
- Pantalla app: no existe. Si se usara `DownloadButton`, armaría un PDF propio (core/documents/document_pdf.dart), lo que §7 prohíbe.
- Elemento: PDF del documento
- Depende de: BACKEND
  - Hoy ningún endpoint devuelve un PDF.
  - `TransaccionCuentaDto` trae `documentoDisponible` y `sistemaDeclaracion`, pero, como dice el doc del yml, «el servicio no arma la URL (esas cinco aplicaciones no están migradas)». La app tampoco lee esos dos campos (tax_account_dtos.dart:131-194).
  - Las planillas de declaraciones (`/api/dpp/declarations/{n}/payment-slip`, `/api/islr/juridica|natural/declarations/payment-slip`) y `GET /api/compromisos/planilla` devuelven JSON y dicen «el servicio no genera el PDF».
  - Contrato propuesto:
    - `GET /api/estado-cuenta/transacciones/planilla?idDocumentoOrigen=348191602&nroDocumento=2500544970` → 200 `application/pdf`, con `Content-Disposition: attachment; filename="planilla-2500544970.pdf"`. Debe ser el mismo PDF del portal.
    - Errores: 404 `{"code":"ACCOUNT_DOCUMENT_NOT_FOUND","message":"No existe el documento indicado."}` y 403 si es ajeno.
    - Para un no conciliado: `GET /api/estado-cuenta/no-conciliados/comprobante?nroDocumento=…` → `application/pdf`.
    - Si una fila no tiene PDF, `documentoDisponible:false` y la app oculta los dos botones (§7).
  - No está pedido en docs/backend-pendientes.md.
- Prioridad: P1

##### EDC-25 Vista No conciliados (empresa)
- Pantalla diseño (estado-cuenta.tsx:166-171 y 209-214):
  - Fila con el ícono Banknote en ámbar y la meta «Pagado el {fecha}, {banco}».
  - Detalle: etiqueta «Por conciliar» y subtítulo «Pagado el {fecha}».
  - Filas del detalle: titular, «Impuesto», «Período», «Fecha de pago», «Banco», «Referencia» y «Monto».
  - Nota del detalle: «El banco registró este pago y el SENIAT lo asocia a su declaración al conciliarlo.»
  - Descargar y Compartir.
  - Vacío: «Todos tus pagos están conciliados» / «Aquí verás los pagos que el banco registró y que aún se están asociando a una declaración.».
- Pantalla app: no existe como vista. Hoy van mezclados con la etiqueta «Por conciliar».
- Depende de: AMBOS
  - `PartidaNoConciliadaDto` (TA/infrastructure/api/dto/PartidaNoConciliadaDto.java) trae `impuesto`, `renta`, `nroDocumento`, `periodo`, `fechaRecaudacion`, `fechaOperacion`, `monto` y `descripcion`. **No trae ni banco ni referencia.**
  - Contrato propuesto: sumar `"banco":"Banco de Venezuela"` y `"referencia":"PAG-2026-07-0412"`, o confirmar que `nroDocumento` es la referencia.
  - El PDF, en EDC-24. No está pedido.
- Prioridad: P1

##### EDC-26 Pagar por internet: la hoja, los 8 bancos y la banca en línea
- Pantalla diseño: `BotonPagarPorInternet` (acciones.tsx:272-297).
  - Botón «Pagar por internet» con el ícono de globo.
  - Hoja con título «Pagar por internet», `Datos` «Compromiso» y «Monto», y el texto «Elige tu banco. Te llevamos a su banca en línea con los datos de la planilla.».
  - Lista, en este orden: Bancamiga, Bancaribe, Banco de Venezuela, Banco del Tesoro, Banco Digital de los Trabajadores, Banco Plaza, Banplus y Bancrecer.
  - Al elegir, se abre la banca en línea del banco. El prototipo lo simula con el aviso «Te llevamos a la banca en línea de {banco}» / «Paga allí con los datos de la planilla. Cuando el banco reporte el pago, aparecerá en Transacciones.».
- Pantalla app: no existe (ninguna coincidencia de «Pagar por internet» ni de «banca en línea» en lib). `url_launcher` ya está, en core/device/external_link_service.dart.
- Depende de: AMBOS
  - Existe `GET /api/catalogos/bancos-recaudadores` (CatalogoController.java:33-35). Desde ca92841a devuelve una lista fija de **21** bancos, «la misma lista que publica el portal seniatenlinea, en su orden» (TA/infrastructure/persistence/CatalogoRepositoryAdapter.java:31-60).
    - No son los 8 del diseño ni van en su orden.
    - Los nombres difieren: «Bancario / BT» (bt.com.ve) en lugar de «Banco del Tesoro».
    - `direccionWeb` es la portada del banco (por ejemplo `https://www.bancamiga.com/`): no lleva ningún dato de la planilla.
    - El ejemplo del yml está desactualizado: muestra la lista vieja de la tabla BANCO.
  - La planilla sí existe en JSON: `GET /api/compromisos/planilla?idCompromiso=` (CompromisoPagoController.java:134-137; docs `tax-account-service/Planilla de compromiso.yml`). Trae `forma`, `nroDocumento`, `numeroLiquidacion`, `fechaVencimiento`, `monto` y `lineas[]`.
  - El portal `CompromisoPagoPJ.tsx` no está en ningún repositorio local: lo busqué en toda la carpeta SENIAT, también en core-backend y backoffice-funcionarios. No pude verificar qué hace su opción «Electrónica» ni qué servicio usa.
  - Hay que preguntar:
    - ¿Los 8 o los 21?
    - ¿Hay un enlace con parámetros por banco?
  - Contrato propuesto: `GET /api/compromisos/pago-electronico?idCompromiso=339752746` →
    `{"idCompromiso":339752746,"forma":"99016","planilla":"2690000072","monto":2565767,"fechaVencimiento":"2026-09-11","bancos":[{"nombre":"Bancamiga","logo":"https://…/Bancamigalogo.png","url":"https://…?planilla=2690000072&monto=2565767.00"}, …]}`.
    - Los 8 bancos van en el orden del diseño.
    - Si los bancos no aceptan parámetros, `url` es la portada y la hoja muestra la forma y el número de planilla para copiarlos.
  - No está pedido en backend-pendientes.
- Prioridad: P1

##### EDC-27 En la empresa, Pagar por internet solo para representante legal y administrador de accesos
- Pantalla diseño: estado-cuenta.tsx:102-106 y 162-164. `puedePagar` sale del permiso «pagar» (datos/empresa.ts:25-26). Quien no lo tiene ve, en el detalle, «Lo paga por internet el representante legal, desde la banca en línea de la empresa. Cuando el banco reporte el pago, aparecerá en Transacciones.» y, en Compromisos, «Los paga por internet el representante legal. Al conciliarse, pasan a Transacciones.». La persona natural siempre ve el botón.
- Pantalla app: el rol está simulado. `ActiveCompanyRole` siempre devuelve `administrator` (core/profile/active_company_role.dart). `CompanyPermission.pay` existe (core/profile/company_role.dart), pero los roles son los viejos: «Contadora externa» y «Administrador empresarial».
- Depende de: BACKEND, para el cargo real.
  - Ya está pedido: docs/backend-pendientes.md §7 punto 2 («El cargo de la persona no viaja en el token») y §10 punto 6 («Rol real dentro de la empresa»).
  - Contrato sugerido: el claim `cargo` en el JWT de `signin-switch`, o `GET /api/companies/me/role` → `{"cargo":"02","rol":"REPRESENTANTE_LEGAL","permisos":["PAGAR"]}`.
- Prioridad: P1

##### EDC-28 Logos oficiales de los bancos
- Pantalla diseño: §6 pide el logo oficial en cada fila de `BANCOS_RECAUDADORES`. Hoy el prototipo usa el ícono genérico `Landmark` (acciones.tsx:291).
- Pantalla app: no existe.
- Depende de: YO (descargarlos como recursos). El backend ya publica URLs de logos en seniatenlinea.seniat.gob.ve (CatalogoRepositoryAdapter.java:29-60), útiles como fuente.
- Prioridad: P2

##### EDC-29 Nota que manda a pagar fuera de la app
- Pantalla diseño: Estado de cuenta no la tiene. Usa las notas de Pagar por internet (EDC-21 y EDC-23). En el TSV, ese texto era de `pago`, que quedó sin entrada.
- Pantalla app: payments_screen.dart:162-169, `InfoBanner` con «Los pagos se ejecutan en tu entidad financiera o en el portal del SENIAT.».
- Elemento: banner
- Diseño: «Págalos por internet: abre uno y toca **Pagar por internet**. Al conciliarse, pasan a Transacciones.», solo en Compromisos.
- App hoy: el texto de arriba, que contradice «nunca se manda a la gente a la taquilla ni a un banco físico».
- Depende de: YO
- Prioridad: P1

##### EDC-30 Vacíos y error
- Pantalla diseño: sin resultados, «Prueba con otros filtros» con el botón **Limpiar filtros** (estado-cuenta.tsx:173-179). El vacío de No conciliados está en EDC-25.
- Pantalla app (payments_screen.dart:120-131 y 144-157):
  - «No hay pagos registrados» / «No encontramos pagos desde … hasta …».
  - «No hay pagos en esta categoría» / «Prueba con otra categoría o con «Todas».».
  - Error: «No pudimos cargar tus pagos», con «Reintentar».
- Depende de: YO. El error lo propongo como «No pudimos cargar tu estado de cuenta».
- Prioridad: P2

##### EDC-31 §7: Compartir manda solo texto, no el PDF
- Pantalla diseño: Compartir manda el PDF como archivo a la hoja del teléfono, sin «Copiar enlace». Si el equipo no comparte archivos, descarga y avisa «El PDF quedó en tus descargas» / «Adjúntalo en el correo o en el chat de WhatsApp que abras ahora.» (acciones.tsx:127-169).
- Pantalla app: `ShareButton` y `ShareLink` llaman a `shareText` (core/widgets/document_actions.dart:179-255; core/device/file_share_service.dart:60-70). `DownloadButton` sí entrega el PDF, pero también por la hoja de compartir (document_actions.dart:115-120). No hay «Copiar enlace» en ningún lado (correcto).
- Elemento: componente compartido. Hoy lo usan requirement_detail_screen.dart:147, compliance_certificate_screen.dart:126 y tax_portfolio_screen.dart:257. Esas pantallas son de otras áreas.
- Depende de: YO
- Prioridad: P1

##### EDC-32 §7: la app arma PDFs propios
- Pantalla diseño: §7 dice que lo que se descarga es la misma planilla, recibo o comprobante del portal, pedida al servicio.
- Pantalla app: `DocumentPdf` y `documentPdfBuilder` (core/documents/document_pdf.dart). Se usan en requirement_detail_screen.dart:128, compliance_certificate_screen.dart:114, tax_portfolio_screen.dart:240 («Exportar»), notification_sheet.dart:49 («Guardar comunicación») y assisted_validation_screen.dart:139. Que lo revise cada área.
- Para Estado de cuenta: no usar `DocumentPdf`; esperar EDC-24.
- Depende de: AMBOS
- Prioridad: P1

---

**Ya igual:**
- La ventana por defecto de un año (`lastYearWindow`) coincide con «Últimos 12 meses».
- No hay «Copiar enlace».
- Sin reintento automático y con «Reintentar» explícito.
- Los dos perfiles consultan la cuenta del token, como el diseño.
- Lo que la app no puede verificar del diseño: `obligacion-detalle` sigue entrando desde un aviso del Inicio y no lleva Pagar por internet, así que no hay diferencia de mi área.

#### Resumen
- «Mis pagos» sigue vivo en toda la app: título, rutas `/pagos` y `/empresa/pagos`, accesos del Inicio personal y de empresa, Servicios de los dos perfiles, Pagadas de la cartelera, tareas, notificaciones y el botón «Ver mis pagos» del carrusel. Hay que reemplazarlo por «Estado de cuenta · Transacciones y compromisos» (P0).
- La pantalla actual no se parece a la del diseño:
  - Falta: vistas, resumen, agrupación por mes, buscador, chips (le falta IGTF), hoja de filtros, atajos de 3, 6 y 12 meses con tope de un año, filas tocables y los tres detalles.
  - Sobra: filtra solo «pagos conciliados» y mezcla los no conciliados, también en la persona.
- La mayor parte es YO: transacciones, no conciliados, compromisos y el catálogo de ~30 impuestos ya existen en develop, con `codImpuesto` y la validación de un año.
- Pagar por internet no existe en la app. Backend da 21 bancos con la portada como URL, no los 8 del diseño ni un enlace con los datos de la planilla. El rol real de la empresa (quién ve el botón) sigue pendiente en backend.
- No hay PDF de la planilla del portal: el backend solo da JSON y no arma la URL del documento. En §7 la app además comparte texto en lugar del PDF y arma PDFs propios.
- Hay que verificar en dev que `fechaVencimiento` (compromisos) y `fechaOperacion` (transacciones) ya lleguen llenos: la consulta nueva los lee, pero los ejemplos del yml siguen en `null`.
- No encontré el portal (`CompromisoPagoPJ.tsx` ni el estado de cuenta) en ningún repositorio local, así que no pude verificar qué servicio usa su opción «Electrónica».

**IDs que dependen de backend (BACKEND o AMBOS):** EDC-07, EDC-21, EDC-24, EDC-25, EDC-26, EDC-27, EDC-32. Además EDC-13 y EDC-14 dependen de que `fechaOperacion` llegue en dev.

---

## Anexo 6 · Perfil, seguridad y ayuda (PER)

#### Diferencias del área PER: Perfil, seguridad, domicilios, ayuda, soporte y videos

Leí todo el código de los dos lados. La app está en la rama `dev` con su árbol actual y el backend en `origin/develop` e8cc6afb (21/11). No modifiqué nada.

Rutas cortas que uso abajo:
- **Diseño:** `src/app/v3/...` dentro de `diseños/SeniatApp 2/`.
- **App:** `lib/...` dentro de `app-contribuyente-mobile/`.
- **Backend:** `core-backend` `origin/develop`.

---

##### PER-01 Seguridad todavía muestra «Verificar identidad»
- Pantalla diseño: `perfil` (`grupos/perfil-datos.tsx:143-149`, comentario en :144)
- Pantalla app: `/home/perfil`, `lib/features/profile/presentation/screens/profile_screen.dart:231-237`
- Elemento: primera fila de la sección Seguridad.
- Diseño: Seguridad tiene solo «Cambiar clave», «Dispositivos y sesiones» y «Autenticación biométrica». DECISIONES §3 quitó «Verificar identidad».
- App hoy: fila «Verificar identidad», con el ícono de cámara y la descripción «No disponible por ahora», deshabilitada.
- Depende de: YO. Hay que borrar la fila y el `_Item.unavailable`. El punto 8.5 de `docs/backend-pendientes.md` («Verificar identidad desde Perfil») ya no hace falta pedirlo.
- Prioridad: P0

##### PER-02 Perfil no tiene la fila de videos cortos «Aprende en un minuto»
- Pantalla diseño: `perfil` (`perfil-datos.tsx:175` llama a `PildorasAyuda` de `grupos/ayuda.tsx:133-189`)
- Pantalla app: `profile_screen.dart:159-168` (no existe)
- Elemento: sección «Aprende en un minuto» con la acción «Ver todos», entre la tarjeta del perfil y Mis empresas.
- Diseño:
  - Carrusel horizontal de 7 videos destacados: usuario, registro, clave, datos, biometria, rif y cambiar-perfil.
  - Cada tarjeta mide 132×172, en azul de marca, con el ícono del video de fondo, el botón amarillo de play, la duración arriba a la derecha (por ejemplo «0:29») y el título abajo.
  - Tocar una tarjeta abre `video-ayuda`; «Ver todos» abre `videos-ayuda`.
  - En el perfil de empresa también se ve.
- App hoy: no hay nada de videos en toda la app (`grep video` solo encuentra `camera_facade.dart`).
- Depende de: YO. Los archivos `ayuda-<id>.mp4` todavía no llegan, pero la fila y las pantallas se pueden armar ya.
- Prioridad: P1

##### PER-03 Mis empresas va como fila en «Mi cuenta», no como sección propia; faltan «Solicitudes e invitaciones» y «Vincular otra empresa»
- Pantalla diseño: `perfil` (`perfil-datos.tsx:176` llama a `MisEmpresasEnPerfil` de `grupos/empresa.tsx:164-205`; `AccionesEmpresas` en `grupos/mis-empresas.tsx:208-219`)
- Pantalla app: `profile_screen.dart:200-220`
- Elemento: el bloque de empresas del Perfil.
- Diseño, en este orden:
  1. Tarjeta del perfil.
  2. Videos cortos.
  3. Sección **propia** «Mis empresas», o «Mis empresas (N)» con «Ver todas (N)». Con 1 empresa: tarjeta «Cambiar a esta empresa». Sin empresas: «Tus empresas aparecerán aquí cuando una te dé acceso.»
  4. Botón «Solicitudes e invitaciones» con su contador.
  5. Botón «Vincular otra empresa».
  6. Mi cuenta: solo «Datos personales y RIF» y «Domicilios».
- App hoy:
  - «Mis empresas» es la tercera fila de «Mi cuenta», con la descripción «Empresas e invitaciones», «1 empresa» o «N empresas».
  - No hay fila de Solicitudes e invitaciones ni de Vincular otra empresa en el Perfil.
- Depende de: YO. El contenido de la sección es del agente de Mis empresas; aquí solo cuenta el orden y que existan esas dos filas.
- Prioridad: P1

##### PER-04 La app tiene la sección «Apariencia» (Tema visual) y el diseño no
- Pantalla diseño: `perfil` (`perfil-datos.tsx:135-159`). `PerfilApariencia` está definida en :291-307, pero **no está registrada** en `pantallas` (:1314-1321) y nadie la abre. DECISIONES §3 no la incluye.
- Pantalla app:
  - Fila en `profile_screen.dart:259-266` («Apariencia» › «Tema visual», «Tema claro»).
  - Navegación en `app_router.dart:506-507`.
  - Ruta `/perfil/apariencia` en `lib/core/router/profile_routes.dart:49,228-232`.
  - Pantalla `appearance_screen.dart` completa.
- Diseño: sin Apariencia. (La nota de PANTALLAS.md todavía dice «Apariencia», pero el código y DECISIONES mandan.)
- App hoy: sección, ruta y pantalla «Apariencia y accesibilidad», con «Disponible próximamente» en dos opciones.
- Depende de: YO. Hay que quitar la sección, la ruta, la pantalla y el `ProfileDestination.appearance`.
- Prioridad: P1

##### PER-05 El perfil de empresa muestra «Gestión empresarial › Usuarios autorizados»
- Pantalla diseño: `perfil` con perfil de empresa (`perfil-datos.tsx:132-159`): las mismas secciones, sin Gestión empresarial. La nota `perfil?sesion=admin-pj` dice que «Usuarios autorizados está en Servicios y en los accesos rápidos».
- Pantalla app: `profile_screen.dart:221-229`
- Elemento: sección extra.
- App hoy: «Gestión empresarial», con la fila «Usuarios autorizados» y la descripción «Administrar accesos y solicitudes».
- Depende de: YO (quitarla).
- Prioridad: P2

##### PER-06 La barra «Completitud» sigue en el código
- Pantalla diseño: `perfil`. DECISIONES §3 dice «sin Completitud».
- Pantalla app: `profile_screen.dart:367-386` y `UserProfile.completeness` en `lib/features/profile/domain/entities/user_profile.dart:39-44`
- App hoy: está oculta porque `completeness` siempre llega `null`, pero se mostraría sola el día que backend la mande.
- Depende de: YO. Hay que quitar el bloque y el campo, y sacar el punto 12.5 de `docs/backend-pendientes.md` («Completitud del expediente»).
- Prioridad: P2

##### PER-07 «Identidad verificada» no sale en staging ni en prod
- Pantalla diseño: `perfil` (`perfil-datos.tsx:169`): la etiqueta verde «Identidad verificada» sale siempre.
- Pantalla app:
  - `profile_screen.dart:344-354`: la etiqueta sale solo si `identityVerified != null`.
  - `lib/features/profile/data/taxpayer_user_profile_mapper.dart:35`: ese valor se rellena con la demo solo en dev; fuera de dev queda `null` y la etiqueta no aparece.
- Depende de: YO. Backend ya manda el claim `onboarding` en el JWT (`JwtServiceImpl.java:126`; se calcula en `AuthServiceNewImpl.java:142` con `findOnboardingByIdentificationSerial`). La app ya lo lee (`lib/features/auth/data/dtos/auth_dtos.dart:136`). Quien llega a Perfil ya pasó cédula y rostro.
- Prioridad: P1

##### PER-08 El RIF del Perfil sale con guiones
- Pantalla diseño: `perfil` (tarjeta y fila «Datos personales y RIF» con `V123456783`, `datos/perfil-datos.ts:6`). DECISIONES §10: el RIF va sin guiones.
- Pantalla app:
  - `profile_screen.dart:205,343` muestran `profile.taxId`.
  - `TaxpayerFormat.rif` usa `formatRif`, que devuelve `V-12345678-9` (`lib/core/profile/taxpayer_identity.dart:32-37`).
- Depende de: YO.
- Prioridad: P2

##### PER-09 La fila de notificaciones en Perfil tiene otro texto
- Pantalla diseño: `perfil` (`perfil-datos.tsx:150`)
- Pantalla app: `profile_screen.dart:251-258`
- Diseño: «Preferencias de notificaciones», con la descripción «Cuáles te avisan en el teléfono».
- App hoy: «Notificaciones», con «Gestionar preferencias».
- Depende de: YO.
- Prioridad: P2

##### PER-10 «Cambiar clave» en Perfil sin «Última vez: …»
- Pantalla diseño: `perfil` (`perfil-datos.tsx:145`, «Última vez: hace 3 meses»)
- Pantalla app: `profile_screen.dart:238-243` (sin descripción; el comentario dice que backend no lo da)
- Depende de: BACKEND.
- Backend hoy:
  - Ni `GET /api/auth/me` (`AuthController.java:125`) ni `profile-me` traen la fecha.
  - `ChangePasswordServiceImpl.java:105-108` registra `PASSWORD_CHANGED` solo en la actividad de empresa.
- Contrato propuesto: `GET /api/user/security` → `{"passwordChangedAt":"2026-08-20T14:05:00-04:00","twoFactor":{"enabled":true,"channel":"SMS"}}`. La app escribe «Última vez: hace N meses».
- Ya pedido: sí, `docs/backend-pendientes.md` §12 punto 6.
- Prioridad: P2

##### PER-11 Seguridad y privacidad: falta «Segundo factor (2FA)»
- Pantalla diseño: `perfil-seguridad` (`perfil-datos.tsx:189-203`)
- Pantalla app: `/perfil/seguridad`, `lib/features/profile/presentation/screens/security_screen.dart:42-75`
- Elemento: segunda fila.
- Diseño: «Segundo factor (2FA)», con la descripción «Código por SMS o correo» y un interruptor encendido de inicio.
- App hoy: no está.
- Depende de: BACKEND.
- Backend hoy:
  - `TwoFactorController.java:23-69` (`GET /api/2fa` QR, `GET /api/2fa/secret`, `POST /api/2fa`) es TOTP con app autenticadora.
  - El secreto vive en memoria (`docs/api-docs/auth-service/Obtener 2factor.yml`).
  - No hay estado encendido o apagado, no se puede desactivar y `signin` no pide el código.
  - No es «Código por SMS o correo».
- Contrato propuesto:
  - `GET /api/user/security` → `{"twoFactor":{"enabled":true,"channel":"SMS"}}`
  - `PUT /api/user/security/two-factor` `{"enabled":false,"currentPassword":"…"}` → 204
  - Con 2FA encendido, `POST /api/auth/signin` → `202 {"challenge":"OTP_REQUIRED","challengeToken":"…","destination":"0414***4567","channel":"SMS"}`
  - `POST /api/auth/signin/otp` `{"challengeToken":"…","code":"123456"}` → 200 con el token, igual que `signin`.
- Ya pedido: sí, §8 punto 1 («2FA completo»).
- Prioridad: P1

##### PER-12 «Dispositivos y sesiones» no existe en la app
- Pantalla diseño:
  - `perfil` (`perfil-datos.tsx:146`, «Dónde está abierta tu cuenta»).
  - `perfil-seguridad` (:198, «Cuenta vinculada y últimos accesos»).
  - `perfil-sesiones` (:225-253).
- Pantalla app: no existe (ni la fila en Perfil o en Seguridad ni la pantalla).
- Diseño:
  - «Sesiones activas»: dispositivo, «App» o «Web», ciudad y cuándo; la etiqueta «Actual» o el enlace rojo «Cerrar».
  - Aviso: «En la web solo puedes tener una sesión abierta, si inicias en otro navegador, se cerrará automáticamente.»
  - «Últimos accesos»: dispositivo, canal, ciudad, fecha y hora, «Exitoso» o «Fallido».
  - Al pie: «¿No reconoces un acceso? Cambia tu clave».
  - La nota dice: «el desarrollo la oculta hasta tenerlo».
- Depende de: BACKEND.
- Backend hoy:
  - Hay una sola sesión por usuario y canal en Redis (`auth:session:{usuario}:{canal}`, docs de `signin.yml` y `session-active.yml`).
  - Existen `GET /api/auth/session/active?user=&channel=` (solo devuelve `{"active":bool}`) y `POST /api/auth/logout` (cierra solo la propia).
  - No hay lista de sesiones, ni datos del dispositivo o la ciudad, ni cerrar otra sesión, ni historial de accesos. `signin` no recibe datos del dispositivo.
  - Cambiar la clave no revoca los tokens ya emitidos (`cambiar-clave.yml:519-520`).
- Contrato propuesto:
  - `signin` acepta además `"device":{"name":"iPhone 14 Pro","os":"iOS 18.1","appVersion":"0.12.0"}`. La ciudad sale de la IP en el servidor.
  - `GET /api/auth/sessions` → `{"sessions":[{"sessionId":"s1","channel":"MOBILE","device":"iPhone 14 Pro","city":"Caracas","startedAt":"…","lastSeenAt":"…","current":true}]}`
  - `DELETE /api/auth/sessions/{sessionId}` → 204 (revoca; el gateway responde 401 a sus tokens).
  - `GET /api/auth/sessions/history?limit=20` → `{"items":[{"channel":"WEB_CONTRIBUYENTE","device":"Windows, Edge","city":"Valencia","at":"2026-11-03T21:03:00-04:00","result":"FAILED"}]}`
- Ojo: con una sola sesión por canal, el teléfono tampoco puede tener varias. La nota de PANTALLAS.md («en el teléfono pueden quedar varias») no se cumple.
- Ya pedido: sí, §8 punto 2.
- Prioridad: P1

##### PER-13 «Reconocimiento facial» en Seguridad y en Biometría
- Pantalla diseño: `perfil-seguridad` (:196) y `perfil-biometria` (:276). El diseño todavía dice «reconocimiento facial», pero DECISIONES §10 manda «Rostro».
- Pantalla app:
  - `security_screen.dart:51`: «Usar huella o reconocimiento facial».
  - `biometric_access_screen.dart:126`: «Huella o reconocimiento facial de tu dispositivo.»
- Debería decir: «Usar huella o rostro» y «Huella o rostro de tu dispositivo.»
- Depende de: YO.
- Prioridad: P2

##### PER-14 Biometría activada: la app tiene un botón «Desactivar» que el diseño no tiene
- Pantalla diseño: `perfil-biometria?estado=activa` (`perfil-datos.tsx:260-270`): solo la tarjeta.
- Pantalla app: `biometric_access_screen.dart:114-120` (`AppButton.secondary` «Desactivar»)
- Depende de: YO. Apagar ya se puede con el interruptor de Seguridad. Hay que decidir si se quita.
- Prioridad: P2

##### PER-15 «Activar acceso biométrico» tiene otra composición
- Pantalla diseño: `perfil-biometria` (:271-288)
- Pantalla app: `biometric_access_screen.dart:124-159`
- Diseño: pantalla sin barra de título, con la flecha flotante, un círculo de 96 px con la huella y el título centrado «Activar acceso biométrico» con su subtítulo.
- App hoy: `InternalScaffold` con el título en la barra, sin el círculo grande.
- Depende de: YO.
- Prioridad: P2

##### PER-16 Editar perfil: falta la foto y sobra el teléfono secundario
- Pantalla diseño: `editar-perfil` (`grupos/ayuda.tsx:617-646`)
- Pantalla app: `/perfil/editar`, `lib/features/profile/presentation/screens/edit_profile_screen.dart:113-159`
- Diseño:
  - Avatar de 64 px y el enlace «Agregar foto» o «Cambiar foto» (se elige del teléfono; aviso «Foto actualizada»).
  - Contacto con dos filas: «Correo» y «Teléfono».
- App hoy:
  - Sin foto.
  - Tres filas: «Correo», «Teléfono principal» y «Teléfono secundario».
  - Avisos extra de la ventana de 48 h.
- Depende de: AMBOS. Los nombres de las filas son de la app. La foto no tiene backend.
- Backend hoy: no existe endpoint de foto.
- Contrato propuesto (si la foto debe seguir a la cuenta y no quedarse en el teléfono):
  - `PUT /api/user/photo` (multipart, `image/jpeg` ≤ 1 MB) → `{"photoUrl":"…"}`
  - `GET /api/user/photo` → imagen.
  - `DELETE /api/user/photo` → 204
- El secundario existe en backend (`PUT /api/user/contact-change/secondary-phone`). Si se conserva, el video `contacto` dice «Toca **Correo** o **Teléfono**».
- Ya pedido: foto sí, §8 punto 4.
- Prioridad: P1

##### PER-17 Cambiar correo o teléfono: aviso de 48 h extra y comillas en el OTP
- Pantalla diseño: `editar-correo` y `editar-telefono` (`ayuda.tsx:648-654`, que usa `PasoContacto` de `pasos.tsx:20-77`)
- Pantalla app:
  - `profile_routes.dart:102-104` («Después de este cambio no podrás volver a cambiar tu correo ni tu domicilio durante 48 horas.»).
  - OTP en `lib/features/onboarding/presentation/screens/contact_verification_screens.dart:752,868`: «Este código ya no sirve: pide otro con «Reenviar».»
- Diseño: sin el aviso de 48 h. Los nombres de botones van en negrita, sin comillas.
- Depende de: YO. El aviso refleja una regla real de backend (`ContactChangeCooldownGuard`); puede quedarse, pero es una diferencia. Las comillas hay que quitarlas.
- Prioridad: P2

##### PER-18 Domicilios: falta «Otras direcciones»
- Pantalla diseño: `domicilios` (`perfil-datos.tsx:446-477`), formulario en :372-410 y `domicilios?modo=agregar`.
- Pantalla app: `/perfil/domicilio`, `lib/features/profile/presentation/screens/fiscal_address_screen.dart:102-156` (solo el domicilio fiscal)
- Diseño:
  - Sección «Otras direcciones». Vacía: «No tienes otras direcciones registradas» / «Las direcciones no sustituyen tu domicilio fiscal.»
  - Botón «Agregar dirección».
  - Formulario con estos campos:
    - Obligatorios: «Nombre o etiqueta de la dirección» (Opción 1 a 5), Estado, Municipio, Parroquia, «Sector o urbanización», «Tipo de vialidad» y «Nombre de la vía».
    - Opcionales: Edificación, «Local, piso o apartamento» y «Referencia adicional».
  - Error de dirección repetida: «Esta dirección ya está registrada.»
  - Cada tarjeta tiene «Editar» y «Eliminar». La hoja de eliminar dice «¿Deseas eliminar esta dirección?» / «Solo afecta la dirección adicional seleccionada.»
  - Avisos: «Dirección agregada», «Dirección actualizada» y «Dirección eliminada».
- App hoy: no existe.
- Depende de: BACKEND.
- Backend hoy:
  - Para el contribuyente solo hay `GET` y `PUT /api/taxpayers/addresses/me` (`TaxpayerAddressController.java:51,83`). El `PUT` reemplaza o crea la fiscal.
  - Agregar y quitar direcciones solo existe en la inscripción del funcionario (`InscriptionController.java:232,247,274`).
- Contrato propuesto:
  - `POST /api/taxpayers/addresses/me/others` con el mismo cuerpo que `actualizar-direccion-me` más `"label":"Opción 1"` → `201 {"addressId":…}`
  - `PUT /api/taxpayers/addresses/me/others/{addressId}` → 200
  - `DELETE /api/taxpayers/addresses/me/others/{addressId}` → 204
  - `GET /api/taxpayers/addresses/me` las devuelve con su `addressType` y su `label`.
  - Una repetida responde `409 {"code":"ADDRESS_DUPLICATED"}`.
- Ya pedido: sí, §8 punto 3.
- Prioridad: P1

##### PER-19 Domicilio fiscal: los textos y el estado «pendiente» no coinciden con backend
- Pantalla diseño: `domicilios` (:441-443) y `domicilios?hoja=fiscal` (:464-470)
- Pantalla app: `fiscal_address_screen.dart:83-89,198-202`
- Diseño:
  - Aviso en la tarjeta: «Cambiar tu domicilio fiscal actualiza el RIF. La nueva dirección se verifica y no se refleja en el comprobante hasta que se apruebe.»
  - Con una solicitud en curso, aviso amarillo: «Solicitud de actualización pendiente» / «Verás este domicilio hasta que se verifique la solicitud.»
  - Hoja: «Este cambio requiere una solicitud de actualización del RIF y la verificación del SENIAT.»
- App hoy:
  - Tarjeta: «Cambiar tu domicilio fiscal actualiza el RIF y aparece en el comprobante.»
  - Hoja: «Cambiar tu domicilio fiscal actualiza el RIF y renueva tu certificado electrónico.»
  - Sin estado pendiente.
- Depende de: AMBOS (decisión de producto).
- Backend hoy: `PUT /api/taxpayers/addresses/me` escribe directo en el padrón, sin aprobación (`actualizar-direccion-me.yml`, «Traza de cambios»). El texto de la app es el cierto hoy; el del diseño sería falso.
- Si el SENIAT quiere verificación previa:
  - `PUT …/addresses/me` responde `202 {"requestNumber":"DOM-26110241","status":"PENDING"}`.
  - `GET /api/taxpayers/addresses/me/update-request` → `{"status":"PENDING","requestNumber":"…","requestedAt":"…","address":{…}}`
- Si no, hay que cambiar el texto del diseño.
- Ya pedido: no.
- Prioridad: P1

##### PER-20 Mensaje en «usted» en Actualizar RIF desde Domicilios
- Pantalla diseño: `rif-actualizar?intento=domicilio` (servicios)
- Pantalla app: `lib/features/profile/presentation/screens/rif_update_screen.dart:118`
- App hoy: «Modifique al menos un dato de la dirección fiscal para continuar.» Debería ser «Modifica…».
- Depende de: YO.
- Prioridad: P2

##### PER-21 Centro de ayuda: faltan los videos cortos y sobra «Ver de nuevo qué cambia»
- Pantalla diseño: `centro-ayuda` (`ayuda.tsx:333-364`)
- Pantalla app: `/help`, `lib/features/support/presentation/screens/help_center_screen.dart:122-158`
- Diseño, en orden:
  1. `PildorasAyuda` con el título «Videos cortos» y «Ver todos».
  2. Buscador «Buscar en la ayuda».
  3. Preguntas en acordeón.
  4. «Contactar soporte».
- App hoy: buscador, preguntas, «Contactar soporte» y además el enlace «Ver de nuevo qué cambia» (:151-156). En el diseño ese enlace solo está en `primera-vez`, de `bienvenida.tsx:46`.
- Depende de: YO.
- Prioridad: P1

##### PER-22 Preguntas frecuentes: comillas en vez de negrita, respuestas distintas y dos preguntas que faltan
- Pantalla diseño: `centro-ayuda` (`ayuda.tsx:34-49`; se pinta con `conNegritas`)
- Pantalla app: `help_center_screen.dart:13-75` (`FaqAccordion` pinta texto plano, `faq_accordion.dart:113`)
- Diferencias:
  - (a) Los nombres de botones van entre «» en lugar de negrita (líneas 18, 27, 33, 39-40, 46, 51 y 66). DECISIONES §10 y §9 piden negrita sin comillas, por ejemplo «usa **Recuperar mis datos**».
  - (b) «¿Qué es la cartelera fiscal?»:
    - Diseño: «Es donde consultas tus declaraciones más recientes de IVA e ISLR y tu RIF. En una empresa, también las obligaciones que ya declaró y pagó.»
    - App (:56-57): «Son los requerimientos que tu negocio debe tener al día y a la vista. La app te avisa cuando alguno está por vencer.»
  - (c) «¿Cómo pido acceso a una empresa?»:
    - Diseño: «En Perfil, en Mis empresas, presiona **Vincular otra empresa**. Puedes pedir el rol de autorizado o de representante legal; la solicitud la aprueba cualquiera de los accionistas.»
    - App (:66-68): «…escribe el RIF y elige el cargo. La empresa debe aprobar tu solicitud, y solo puedes pedirla a una empresa que ya esté activada en SeniatApp.»
  - (d) Falta «¿Cómo le doy acceso a mi contador u otra persona?»: «Si administras los accesos de la empresa, ve a Servicios, Personas y accesos, y presiona **Invitar usuario**. Puedes asignarle el rol de autorizado, representante legal o administrador de accesos.»
  - (e) Falta «Olvidé la clave de la empresa, ¿qué hago?»: «En el acceso empresarial presiona **¿Olvidaste la clave de la empresa?** y recibe un código en el correo o el teléfono registrados de la empresa. Si ya no tienes ninguno, un socio o directivo debe activar su cuenta como persona natural: la empresa le aparecerá en su perfil.»
  - (f) «¿Mis datos están seguros?»:
    - Diseño: «Sí. La app usa cifrado y verifica tu identidad. No guardamos la imagen del rostro ni la de la cédula: solo se usan para validar que eres tú.»
    - App (:72-73): «Sí. La app usa cifrado y verificación de identidad. La imagen de la prueba de vida no se guarda.»
- Depende de: YO. En (c), la restricción «solo empresas activadas» es real de backend; hay que confirmar con producto si se conserva.
- Prioridad: P1

##### PER-23 Las pantallas «Videos de ayuda» y el reproductor no existen
- Pantalla diseño: `videos-ayuda` (`ayuda.tsx:215-245`) y `video-ayuda` (:252-331)
- Pantalla app: no existen.
- Diseño de `videos-ayuda`:
  - Título «Videos de ayuda», subtítulo «Cada proceso de la app, paso a paso, en un video corto.»
  - Buscador «Buscar un video»: busca en el título, los pasos y las claves, sin tildes.
  - Filtros rápidos «Temas».
  - Con filtros: «N resultados» y «Limpiar filtros». Sin resultados: «No hay videos con esta búsqueda» con el botón «Limpiar filtros».
  - Secciones por tema con su total («9 videos», …):
    - Tu cuenta: usuario, registro, reactivar, clave, datos, biometria, cambiar-clave, contacto, soporte.
    - RIF y obligaciones: rif, rif-actualizar, domicilio, cartelera, calendario, pagos.
    - Empresas: cambiar-perfil, empresa, invitacion, invitar, aprobar.
  - Cada fila: miniatura azul con su ícono y el play amarillo, el título y «0:29, 5 pasos».
  - Parámetro `?tema=`.
- Diseño de `video-ayuda`:
  - Antetítulo «Video de ayuda» y el título del video.
  - El reproductor ocupa toda la pantalla bajo el título, con `object-contain`. Arranca solo y en silencio.
  - Tocarlo lo pausa. Al final: «Ver de nuevo».
  - Franja de controles debajo: play o pausa, barra y «m:ss / m:ss».
  - Sin «En este video» ni «Siguiente».
  - Sin archivo: simulación con la etiqueta «Paso N de M» y el paso (con el botón en azul de marca) sincronizado con `marcas`.
- Notas para la app:
  - El diseño deja el chip «Facturación» aunque está apagado (`ayuda.tsx:62`, `TEMAS` sin filtrar por `FACTURACION`). La app no debe mostrarlo.
  - El video `pagos` todavía dice «En Inicio, toca **Mis pagos**»; DECISIONES §9 dice que se rehace para Estado de cuenta.
  - El video `soporte` dice «Toca **Chat con un asesor**», que choca con PER-25.
- Depende de: YO. Los archivos llegan aparte, en `assets/videos/ayuda/ayuda-<id>.mp4`.
- Prioridad: P1

##### PER-24 Oficinas del SENIAT abre «agendar una cita»
- Pantalla diseño: `soporte` (`ayuda.tsx:376`) y `oficinas` (:522-558)
- Pantalla app:
  - `lib/features/support/presentation/screens/support_contact_screen.dart:74-80`: «Oficinas del SENIAT», con la descripción «Agende una cita en la oficina más cercana», que además está en usted.
  - Navega a `/help/cita` (`lib/core/router/support_routes.dart:85,108-114`) y abre `assisted_validation_screen.dart`: «Validación asistida», con oficina, día y hora, «Agendar cita», «Cita agendada» y el comprobante `CITA-2026-018734`.
- Diseño:
  - Descripción: «Dónde están y su horario». PANTALLAS dice: «agendar citas todavía no existe».
  - Pantalla «Oficinas del SENIAT», con el subtítulo «Ubica la oficina más cercana y su horario de atención.» Cinco tarjetas:
    - Región Capital, Caracas
    - Región Central, Valencia
    - Región Zuliana, Maracaibo
    - Región Los Andes, **San Cristóbal** (la app dice Mérida)
    - Región Nor-Oriental, Barcelona
  - Cada tarjeta tiene la dirección, «De lunes a viernes, de 8:00 a. m. a 3:30 p. m.» y el botón «Cómo llegar», que abre el mapa.
  - Aviso al pie: «Lleva tu cédula original. Para la mayoría de los trámites no necesitas ir a una oficina: puedes hacerlos desde la app.»
- Depende de: YO. Las direcciones pueden ir fijas en la app; están por confirmar con el SENIAT.
- Backend hoy: no hay endpoint de oficinas. `catalogos/16-oficinas-registro.yml` es de registros mercantiles.
- Contrato propuesto (opcional): `GET /api/support/offices` → `[{"id":"capital","name":"Región Capital, Caracas","address":"…","hours":"De lunes a viernes, de 8:00 a. m. a 3:30 p. m.","lat":10.499,"lng":-66.88}]`.
- Hay que quitar `AssistedValidationScreen` y su ruta. El §13 punto 4 («Citas en oficinas») sobra.
- Prioridad: P0 (ofrece algo que DECISIONES y PANTALLAS dicen que no existe y entrega un comprobante falso).

##### PER-25 Chat con un asesor simulado en la app real
- Pantalla diseño: `soporte` (:373) y `soporte-chat` (:395-421). La nota de `soporte` dice: «chat con un asesor (diseñado; no está en esta entrega)».
- Pantalla app: `/help/chat`, `lib/features/support/presentation/screens/support_chat_screen.dart:8-19,96-99`
- App hoy:
  - Respuestas fijas a 1,4 s con «Andreína, asesora del SENIAT».
  - Dice «Ya revisé tu cuenta y está activa», que es falso.
  - Muestra «En línea».
- Depende de: BACKEND. Mientras no haya servicio, hay que quitar la fila en la app.
- Backend hoy: no existe nada de chat ni de soporte.
- Contrato propuesto:
  - `POST /api/support/chat/conversations` → `{"conversationId":"c1"}`
  - `GET /api/support/chat/conversations/{id}/messages?after=` → `[{"id":"m1","from":"AGENT","agentName":"Andreína","text":"…","at":"…"}]`
  - `POST /api/support/chat/conversations/{id}/messages` `{"text":"…"}` → 201
  - Mensajes nuevos por SSE `GET …/stream`, como en `notifications`.
- Ya pedido: sí, §13 punto 2.
- Prioridad: P0

##### PER-26 Reportar un problema simulado entrega un número de caso falso
- Pantalla diseño: `reportar` (`ayuda.tsx:455-484`)
- Pantalla app: `/help/reportar?tipo=`, `lib/features/support/presentation/screens/report_problem_screen.dart:63-100`
- App hoy:
  - Un temporizador de 900 ms y «Recibimos tu caso. Tu número de caso es SNT-2026-004512…».
  - No envía nada. Lo usan Perfil, Soporte, discrepancia, reclamo y corrección.
- Depende de: BACKEND.
- Backend hoy: no existe.
- Contrato propuesto:
  - `POST /api/support/reports` con `{"kind":"PROBLEM|DISCREPANCY|CLAIM|CORRECTION","subject":"Reportar un problema","reason":"La app no carga","description":"…","context":{"screen":"perfil","appVersion":"0.12.0","channel":"MOBILE"}}`
  - Respuesta: `201 {"caseNumber":"SNT-2026-004512","estimatedResponse":"48 horas hábiles","createdAt":"…"}`
  - Aviso por notificación y correo al responder.
  - Para reclamo y discrepancia sin sesión hace falta una variante con captcha.
- Ya pedido: sí, §13 punto 3 (y §3, «Reclamo sin sesión»).
- Mientras no exista, hay que ocultar las entradas.
- Detalle visual: en el diseño el resultado es una pantalla centrada sin barra, con «Volver» al pie. La app usa `InternalScaffold` con título (P2).
- Prioridad: P0

##### PER-27 Ayuda y soporte: llamar y escribir un correo
- Pantalla diseño: `soporte` (`ayuda.tsx:368-386`)
- Pantalla app: `support_contact_screen.dart:56-82`
- Diseño:
  - «Llamar al 0800-SENIAT-1», con «De lunes a viernes, de 8:00 a. m. a 5:00 p. m.»; abre `tel:08007364281`.
  - «Escribir un correo», con «Te respondemos en 48 horas hábiles»; abre `mailto:`.
- App hoy:
  - «Teléfono 0800-SENIAT-1», con «… Presiona para copiarlo.»; copia el número.
  - Sin la fila de correo, porque `url_launcher` no está aprobado y no hay un correo real.
- Depende de: YO (aprobar `url_launcher`) y el SENIAT (dirección de correo oficial).
- Prioridad: P1

##### PER-28 Preferencias de notificaciones: texto, tipos y valores de inicio distintos
- Pantalla diseño: `notif-prefs` (`perfil-datos.tsx:342-366`)
- Pantalla app: `/notificaciones/preferencias`, `lib/features/notifications/presentation/screens/notification_preferences_screen.dart:70-120` y `notification_category.dart:31-50`
- Diseño:
  - Sin subtítulo.
  - Aviso: «Todas las notificaciones llegan a tu bandeja de **Notificaciones**. Aquí eliges cuáles te avisan también en el teléfono.»
  - Cuatro interruptores, **todos encendidos de inicio**:
    - «Obligaciones y vencimientos» / «Fechas límite, recordatorios y alertas fiscales»
    - «Seguridad de la cuenta» / «Actividad inusual, nuevos accesos y cambios de clave»
    - «Comunicaciones oficiales» / «Resoluciones, providencias y notificaciones del SENIAT»
    - «Campañas informativas y educativas» / «Guías, calendarios, incentivos y novedades fiscales»
- App hoy:
  - Subtítulo «N de 5 activas».
  - Aviso viejo: «Todos los tipos son opcionales. Puedes activarlos o desactivarlos sin afectar tu estado tributario.» El TSV lo marca como «Sale».
  - Aviso de advertencia extra.
  - Cinco tipos (los del consentimiento, con «Información educativa tributaria» aparte).
  - Nota al pie en usted: «…aunque desactive la categoría.»
  - Valores de inicio vacíos (`app_preferences.dart:46`).
- Depende de: AMBOS. Los textos y los valores de inicio son de la app. Para que el push respete las preferencias hace falta el registro del token del dispositivo y guardar las preferencias en backend.
- Backend hoy: `notifications-service` solo tiene `GET /api/notifications`, `/unread-count`, `PATCH …/viewed` y `/stream` (`NotificationController.java:48-80`). No hay preferencias ni token de push.
- Contrato propuesto:
  - `PUT /api/notifications/devices` `{"token":"fcm…","platform":"IOS"}` → 204
  - `GET` y `PUT /api/notifications/preferences` `{"push":{"obligations":true,"security":true,"official":true,"campaigns":true}}`
- Ya pedido: token sí (§11); preferencias no.
- Puede solaparse con el agente de notificaciones.
- Prioridad: P1

##### PER-29 Pantallas de la app que el diseño no tiene o deja apagadas
- Consultas ciudadanas:
  - App: `/consultas` y `/consultas/:id`; `consultations_screen.dart`, `consultation_detail_screen.dart` y `support_demo_source.dart`. Su entrada está detrás de `helpSectionEnabled = false` (`services_screen.dart:57`, `company_more_screen.dart:71`).
  - DECISIONES §1: las consultas públicas quedan «fuera de la app para siempre».
  - Hay que borrar las pantallas, las rutas, `HomeDestination.consultations` y `ServicesDestination.consultations`. Depende de: YO. P2 (no se ven, pero la ruta responde a un enlace directo).
- Asesor tributario:
  - App: `/asistente`, `assistant_screen.dart`, oculto con el mismo interruptor.
  - El diseño lo deja apagado con `ASESOR = false`. Ya igual; solo conviene que la ruta no abra por enlace directo. P2.
- Validación asistida (`/help/cita`): ver PER-24.
- Apariencia: ver PER-04.

---

**Ya igual:**
- Cambiar clave: campos, ayudas, reglas de 8 a 16, «Las dos claves coinciden», «Tu usuario es …», «Guardar clave nueva», confirmación con el sello, SeniatApp y Portal web, «La clave anterior ya no funciona.» y «Continuar». Real con `PUT /api/user/password`.
- El camino Perfil › Cambiar clave › Seguridad › Cambiar clave.
- Las ventajas de la biometría y «Biometría configurada correctamente».
- Términos y privacidad (5 secciones, el mismo texto, «Actualizados el 01/10/2026.»).
- La sección Soporte del Perfil (4 filas).
- La lista de motivos y el formulario de Reportar.
- La hoja «Actualizar domicilio fiscal» con «Continuar» y «Cancelar», y la etiqueta «Principal».
- Los pasos del código de correo y teléfono («¿Cuál es tu correo?», «Enviar código», «Enviar SMS», «Ingresa el código»).
- Cerrar sesión.
- No hay preguntas secretas en la app.

#### Resumen
1. Hay cuatro cosas que no pueden publicarse: «Verificar identidad» sigue en Seguridad (PER-01); Oficinas agenda una cita que no existe y da un comprobante falso (PER-24); el chat con el asesor responde con frases fijas que afirman cosas falsas (PER-25); y Reportar da un número de caso sin enviar nada (PER-26). Las tres últimas hay que ocultarlas o cambiarlas ya.
2. El orden del Perfil no es el de DECISIONES §3. Faltan los videos cortos, la sección propia de Mis empresas con Solicitudes e invitaciones y Vincular otra empresa, y sobra Apariencia (PER-02, 03 y 04).
3. Las pantallas de videos no existen (PER-23). La fila de videos falta también en el Centro de ayuda (PER-21).
4. Las preguntas frecuentes usan «» en lugar de negrita, tres respuestas son distintas y faltan dos preguntas (PER-22).
5. «Identidad verificada» puede salir ya fuera de dev con el claim `onboarding` del JWT (PER-07). El RIF del Perfil va sin guiones (PER-08).
6. Backend no tiene, en `origin/develop`: sesiones y dispositivos con cierre remoto e historial; 2FA por SMS o correo con estado; fecha del último cambio de clave; otras direcciones; foto; chat; reportes con caso; preferencias y token de push.
7. El domicilio se actualiza al instante en el padrón, así que el texto del diseño («se verifica… hasta que se apruebe») no se cumple: hay que decidir si cambia backend o cambia el diseño (PER-19).

**Dependen de backend (BACKEND o AMBOS):** PER-10, PER-11, PER-12, PER-16 (foto), PER-18, PER-19, PER-25, PER-26, PER-28.

---

## Anexo 7 · Acceso de empresa y componentes (PRO / KIT)

### PRO + KIT: diferencias entre el diseño (SeniatApp 2, v3) y la app Flutter

Revisé los dos lados en el código: el diseño en `src/app/v3`, la app en la rama `dev` con los cambios sin commitear, y backend en `origin/develop` (solo lectura). No modifiqué ningún archivo.

Rutas que se repiten:
- `D/` = `/Users/ezequielfrias/Documents/Desarrollo/3DLINK/SENIAT/diseños/SeniatApp 2/src/app/v3/`
- `A/` = `/Users/ezequielfrias/Documents/Desarrollo/3DLINK/SENIAT/app-contribuyente-mobile/`

#### Parte 1: procesos de acceso y activación de empresa (PRO)

Cómo se llega: en el diseño, «¿Cómo has usado el SENIAT hasta hoy?» (`D/grupos/bienvenida.tsx:37-42`) lleva a «Entro por mi empresa…» → `login-pj-existente` y a «Activo mi empresa…» → `activar-empresa-rif`. En la app es igual (`A/lib/core/router/onboarding_routes.dart:484-520`, que llama a `startCompanyPath`, `company_routes.dart:226`).

##### PRO-01 El camino B pide un formulario de la empresa que el diseño no tiene
- **Pantalla diseño:** `activar-empresa-rif` (`D/grupos/procesos.tsx:648-673`). Al encontrar la empresa muestra «Cargando sus datos…» y pasa a `home-empresa-limitado` (`procesos.tsx:662`). Desde ahí sigue igual que el camino A: identificar a la persona → iniciar sesión → entra a la empresa si está vinculada, o pide acceso.
  - `empresa-encontrada-saren`, `seleccionar-activador`, `validar-activador-saime`, `empresa-resumen-activacion` y `empresa-activada-final` no tienen entrada en el diseño: nada navega a `empresa-encontrada-saren`.
- **Pantalla app:** tras el login de la persona, el B abre:
  - `/activate/juridica/:situation/empresa/datos`: «Datos de la empresa», con razón social, nombre comercial, correo, tipo de sociedad, clase, oficina, número, tomo, folio, protocolo y fecha de constitución.
  - `…/empresa/direccion`
  - `…/empresa/actividad`: el CIIU por grupo, división, clase y actividad, más sector.
  - `…/empresa/resumen`: «Resumen de activación», «Revisa antes de confirmar.», con un **Editar** por sección.
  - `…/empresa/inscripcion`: «Inscribiendo la empresa…».
  - Archivos: `company_routes.dart:1379-1515` y `company_form_screens.dart:272-785`.
- **Diseño:** la persona nunca escribe datos de la empresa. Lo que existe en el diseño es de solo lectura, sale del SAREN y no tiene entrada.
- **App hoy:** formulario completo, editable.
- **Depende de:** AMBOS.
  - Hoy existe `POST /api/onboarding/legal/unregistered/identification-company` (`docs/api-docs/auth-service/onboarding/juridica/no-existente/01-identificacion-empresa.yml`). Exige en el cuerpo la empresa entera (`razonSocial`, `tipoSociedad`, `claseEmpresa`, `registroMercantil{…}`, `direccionFiscal{…}`, `actividadEconomica{…}`, `obligaciones`).
  - `GET /api/saren/companies` (`external-bridge-service/saren/Consultar empresa.yml`) solo devuelve `denominacionm`, `rif`, `oficina`, `tomo`, `numdoctomo`, `annotomo`, `fechacreacion` y `personas[]`. Le faltan sociedad, clase, domicilio y actividad.
  - **Falta:** un alta que arme la empresa con el SAREN, sin formulario.
  - **Contrato propuesto:** `POST /api/onboarding/legal/saren/identification-company`
    - Request: `{"rif":"J000000022"}`
    - Respuesta 202: `{"legalSessionToken":"…","rif":"J000000022","razonSocial":"INVERSIONES ORINOCO DIGITAL, C.A.","estado":"EN_PROCESO","personas":[{"nombre":"…","tipoDocumento":"V","documento":"…","tipoRelacion":"Accionista"}]}`
    - Después siguen `01b`, `join-person` y `activate-company`, como hoy.
    - Si el SAREN no da domicilio ni actividad, backend tiene que decir de dónde salen.
  - No está pedido en `docs/backend-pendientes.md`. Lo más cercano es el flujo 7, punto 4.
- **Prioridad:** P1.

##### PRO-02 «Esta cuenta ya está activa» sale tarde y sin «Iniciar sesión»
- **Pantalla diseño:** `activar-empresa-rif` → `empresa-ya-activa` (`procesos.tsx:656` y `675-688`).
- **Pantalla app:** `…/empresa/inscrita` (`company_routes.dart:1076` y `1524`; `company_link_screens.dart:226-275`).
- **Elemento:** momento y contenido del aviso.
- **Diseño:** sale justo al buscar el RIF, antes de identificar a nadie.
  - Texto: «La empresa ya fue activada en SeniatApp. No necesitas activarla de nuevo: inicia sesión con el usuario y la clave de la empresa.»
  - Tarjeta de la empresa con razón social y RIF.
  - **Iniciar sesión** lleva a `login-pj-existente`; **Volver** regresa al RIF.
- **App hoy:** se entera recién después de que la persona escribió su cédula e inició sesión (`_continueActivation`, `company_routes.dart:1060-1080`).
  - Texto: «La empresa ya fue activada en SeniatApp. No necesitas activarla de nuevo.»
  - Tarjeta solo con el RIF.
  - Botones **Ir al inicio** y **Volver**, sin **Iniciar sesión** hacia el acceso empresarial.
- **Depende de:** YO. `GET /api/onboarding/legal/company-activation/{rif}` ya existe, es público y no pide token (`juridica/estado-activacion-empresa.yml`). Se puede llamar en `CompanyRifScreen` apenas el SAREN encuentra la empresa.
- **Prioridad:** P1.

##### PRO-03 En el camino B, el panel oculta la empresa y no numera el paso
- **Pantalla diseño:** `home-empresa-limitado` (`procesos.tsx:493-499`). Usa `ACCESO_PJ` paso 2, así que el encabezado dice «Paso 2 de 4 · Acceso empresarial». Muestra `TarjetaEmpresa` con «Inversiones Orinoco Digital, C.A.», el RIF y «Modo limitado».
- **Pantalla app:** `…/panel` (`company_routes.dart:305-310`).
- **App hoy:** en el B muestra «Empresa con RIF» en lugar del nombre (`company_card.dart:41`). El encabezado es el de activación, paso 1 de 5, sin el texto del paso (`showsStepLabel:false`). Lo mismo pasa en `…/su-cuenta` (`company_routes.dart:549-552`).
- **Depende de:** YO. Ocultar el nombre fue una decisión de seguridad del 2026-10-29. Hay que confirmar con diseño si se mantiene.
- **Prioridad:** P2.

##### PRO-04 «Rol solicitado» ofrece 9 cargos en lugar de 2
- **Pantalla diseño:** `acceso-autorizado-pj` (`procesos.tsx:594`). El selector solo trae «Autorizado» y «Representante legal». DECISIONES §5 dice que Accionista viene del SAREN y que Administrador de accesos llega solo por invitación.
- **Pantalla app:** `…/solicitud` (`company_access_request_screens.dart:108-124`, con `requestableRolesProvider`).
- **App hoy:**
  - Con API real: el catálogo entero de `GET /api/taxpayers/relationships/roles`, cargos 01 a 09 (`api_company_access_repository.dart:25-37`).
  - En demo: Representante legal, Socio, Directivo, Comisario, Administrador, Autorizado uso internet, Pagador autorizado, Apoderado y Vocero cuentadante (`demo_company_access_repository.dart:25-35`).
- **Depende de:** AMBOS.
  - La app puede filtrar a los códigos 01 («Representante legal») y 06 (mostrarlo como «Autorizado»).
  - Backend: `relaciones/cargos-solicitables.yml` y `natural/03-crear-solicitud.yml` aceptan del 01 al 09. Falta la regla del lado del servidor.
  - **Contrato propuesto:** `GET /api/taxpayers/relationships/roles?scope=request` → `[{"code":"01","description":"REPRESENTANTE LEGAL"},{"code":"06","description":"AUTORIZADO"}]`. Además, que `POST relationship-requests/me` rechace otros códigos con 400 `RELATIONSHIP_ROLE_NOT_REQUESTABLE`.
  - No está pedido.
- **Prioridad:** P1.

##### PRO-05 «Cualquier accionista puede aprobarla» no es cierto hoy en backend
- **Pantallas diseño:** `acceso-autorizado-pj` (`procesos.tsx:595`) y `autorizacion-pendiente-pj` (`procesos.tsx:616-621`).
- **Pantallas app:** `company_access_request_screens.dart:125-126`, `199-204` y `236-237`. Los textos son iguales al diseño.
- **Diseño y app:** «Se envía a los accionistas; cualquiera de ellos puede aprobarla.»
- **Backend hoy:** `POST /api/taxpayers/companies/me/relationship-requests/{id}/approve`. Según la sección «Quién puede» de `tax-payer/relaciones/juridica/03-aprobar-solicitud.yml`, solo aprueban «La cuenta de la empresa o su representante legal». Además, el token de `signin-switch` no lleva el cargo.
- **Depende de:** BACKEND.
  - **Falta:** que apruebe una persona con cargo 02 (Socio/Accionista) que entró con `switch`, y que el cargo viaje en el token.
  - **Contrato propuesto:** el claim `relationType:"02"` en el JWT de `POST /api/auth/signin/switch`, y que `approve`/`reject` acepten 01 y 02 (más el administrador de accesos).
  - Ya está pedido en `docs/backend-pendientes.md`, flujo 7, puntos 2 y 5.
- **Prioridad:** P0. Hoy la pantalla promete algo que el servidor no hace.

##### PRO-06 Camino B: pedir acceso a una empresa que todavía no está activada
- **Diseño:** en el B, una persona sin vínculo termina en `acceso-autorizado-pj` (`procesos.tsx:544`).
- **App hoy:** hace lo mismo (`markUnlisted`, que lleva a solicitar). Pero `POST /api/taxpayers/relationship-requests/me` responde 409 «La empresa no esta activada» si la empresa no completó el onboarding jurídico (`relaciones/natural/03-crear-solicitud.yml`). Y una empresa sin nadie activado no tiene quién apruebe.
- **Depende de:** AMBOS. Hay que decidir el destino de esa persona en el B. Propuesta: mostrarle «Esta empresa todavía no está activa en SeniatApp. La activa un accionista o el representante legal registrado en el SAREN» y no abrir la solicitud. Del lado de backend sigue abierto el punto 5 del flujo 7 (quién aprueba la primera solicitud).
- **Prioridad:** P1.

##### PRO-07 Panel con trato de usted
- **Pantalla diseño:** `home-empresa-limitado` (`procesos.tsx:495`).
- **Pantalla app:** `company_panel_screen.dart:85-88`.
- **Diseño:** «Identifica quién ingresa» / «Para proteger a la empresa, indica qué persona autorizada usa esta cuenta.»
- **App hoy:** «Identifique quién ingresa» / «…indique qué persona autorizada…»
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-08 Ayuda del RIF asignado
- **Pantalla diseño:** `activar-empresa-rif` (`procesos.tsx:667`).
- **Pantalla app:** `company_rif_screens.dart:128`.
- **Diseño:** «Los nueve dígitos, sin guiones.»
- **App hoy:** «Los 9 dígitos, sin guiones.»
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-09 «Empresa activada»: le faltan datos
- **Pantalla diseño:** `empresa-activada-final` (`procesos.tsx:798-800`). En el diseño no tiene entrada.
- **Pantalla app:** `…/activada` (`company_activated_screen.dart:66-80`).
- **Diseño:** filas «RIF activo», «Activada por: Mariana Salas, accionista» (nombre y rol), «Fecha» y «Expediente: Enviado a revisión del SENIAT».
- **App hoy:** «Activada por» lleva solo el nombre y no hay fila «Expediente». El RIF sale con guiones (ver KIT-06).
- **Depende de:** AMBOS.
  - El rol lo puede sacar la app del `relationType` de `join-person` (`juridica/vincular-personas.yml`).
  - El estado del expediente no existe: `activate-company` responde `{companyRif, companyActivated, linkedPersons}` (`juridica/activar-empresa.yml`).
  - **Contrato propuesto:** sumar `"record":{"status":"EN_REVISION"}` a esa respuesta, o quitar la fila del diseño.
- **Prioridad:** P2.

##### PRO-10 Cargador de activación con trato de usted
- **Pantalla app:** `company_link_screens.dart:78`.
- **App hoy:** «Asociándolo a la empresa y activándola ante el SENIAT…»
- **Debería decir:** «Asociándote a la empresa y activándola ante el SENIAT…»
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-11 Paso 1 de quien entra por una empresa (`rd-identidad-pj`)
- **Pantalla diseño:** `D/grupos/recuperar.tsx:90-121`.
- **Pantalla app:** `A/lib/core/router/account_recovery_routes.dart:296-323` (usa `IdentityCardScreen`).

| Elemento | Diseño | App hoy | Prioridad |
|---|---|---|---|
| Fuente | «SENIAT» | «SENIAT y SAIME» (`:311`). DECISIONES §10 lo prohíbe | P0 |
| Título | «Cédula asociada a la cuenta» | «Tu cédula asociada a la cuenta» (`identity_card_screen.dart:115`) | P2 |
| Alerta | «La información con el SAIME se validará de inmediato.» | «Validaremos con el SAIME, en vivo, que eres el titular. La imagen de la prueba no se guarda.» | P2 |

- **Depende de:** YO.

##### PRO-12 Login de quien opera la empresa (`login-pn-pj`)
- **Pantalla diseño:** `procesos.tsx:524-559`.
- **Pantalla app:** `…/acceso-personal` (`company_routes.dart:777-783`; `onboarding_login_screen.dart:290-306`).
- **Diseño:**
  - Los errores van en el campo: «El usuario no corresponde a la cuenta personal de la cédula V-…» bajo el usuario, y «Clave incorrecta para la cuenta personal.» bajo la clave, que además se borra.
  - El encabezado dice «Paso 3 de 4».
- **App hoy:**
  - Los errores van en un banner arriba: «Este usuario no corresponde a la cédula $document. Ingresa con el tuyo, o vuelve y escribe tu cédula.» (`company_onboarding_notifier.dart:87-88`).
  - El encabezado reemplaza «Paso 3 de 4» por «Cuenta de persona natural» (`stepLabel`).
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-13 Solicitud pendiente: fila del estado y nombre de la empresa
- **Pantalla diseño:** `autorizacion-pendiente-pj` (`procesos.tsx:620`): filas Empresa, Cédula, Rol solicitado y **Estado** con la etiqueta «Autorización pendiente».
- **Pantalla app:** `company_access_request_screens.dart:205-231`.
- **App hoy:** la etiqueta va sola, a la derecha, sin la palabra «Estado». En el camino B la primera fila es «RIF de la empresa» en lugar de «Empresa».
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-14 La app tiene una invitación de la empresa dentro del acceso empresarial
- **Pantalla diseño:** no existe dentro del acceso empresarial. En el diseño las invitaciones viven en «Solicitudes e invitaciones».
- **Pantalla app:** `…/invitacion` (`company_routes.dart:706`; `company_access_request_screens.dart:321-470`): «Tienes una invitación de esta empresa», con **Aceptar invitación** y **Rechazar invitación**.
- **Depende de:** YO. Hay que decidir si se queda.
- **Prioridad:** P2.

##### PRO-15 La app no tiene `validar-cuenta-pn-pj`
- **Pantalla diseño:** `procesos.tsx:561-582`: «Verifica tu cuenta personal», con la cédula fija y la clave. Solo se abre desde `identificacion-personal-pj?persona=V-44444444`: en el recorrido normal, el 4444 va directo a `rd-identidad-pj`.
- **Pantalla app:** no existe. `CompanyAccountCheck.activate` (`company_account_check_screen.dart:64`) lleva al login personal.
- **Depende de:** YO.
- **Prioridad:** P2.

##### PRO-16 Roles de la empresa fuera de DECISIONES §5 (se cruza con quien revisa Empresa)
- **Pantalla diseño:** `RESUMEN_ROL` (`D/datos/empresa.ts:309-315`):
  - Accionista: «Aprueba las solicitudes de acceso y consulta la empresa.»
  - Autorizado: «Consulta la empresa y descarga sus documentos.»
  - Representante legal: «Representa a la empresa. En la app, consulta y descarga sus documentos.»
  - Administrador de accesos: «Invita, aprueba y revoca a los usuarios de la empresa.»
- **Pantalla app:** la hoja «Elige el rol» (`company_people_screens.dart:259-288`) usa `accessRoles` (`A/lib/features/company/domain/entities/company_access.dart:11-17`):
  - «Representante legal: Firma documentos y autoriza pagos.» Es texto prohibido.
  - «Contador externo».
  - «Accionista», que se puede elegir aunque venga del SAREN.
- Además, `company_role.dart:85` sigue con «Contadora externa».
- **Depende de:** YO.
- **Prioridad:** P0, por el texto de firmar y autorizar pagos.

**Sin acción (no tienen entrada en el diseño):** `crear-pj`, `crear-activar`, la cadena `empresa-encontrada-saren` → … → `empresa-activada-final` (la app no la tiene), y `empresa-reg`/`empresa-personas`/`empresa-docs`/`empresa-ocr`/`empresa-confirm` (en el diseño, `perfil-datos.tsx:899-1366`; tampoco están en la app).

**Ya igual:**
- `login-pj-existente`: «Usuario de la empresa», «Clave de la empresa», «Acceso transitorio», **¿Olvidaste la clave de la empresa?** y **Acceder**.
- `recuperar-clave-empresa`: pide el usuario de la empresa, como manda §2 (`recovery_routes.dart:131-141` y `161-167`). Incluye los textos «¿Olvidaste todos los datos…?», «Ya no tengo acceso a ninguno de los dos», la clave nueva y la pantalla de clave actualizada. Backend `recuperacion-de-clave/01-identificar.yml` busca por usuario y sirve para persona jurídica.
- `identificacion-personal-pj` (sus 3 casos).
- «Solicita acceso», «Cédula conservada» y **Enviar solicitud de acceso**.
- `solicitud-rechazada-pj`.
- Los textos de `activar-empresa-rif`, el error «RIF no encontrado en el SAREN» y «Empresa encontrada en el SAREN. Cargando sus datos…».

#### Parte 2: componentes y reglas transversales (KIT)

##### KIT-01 El aviso emergente (toast) no es el de §8
- **Diseño:** `ProveedorAvisos` y `TarjetaAviso` (`D/kit.tsx:474-552`).
- **App:** `A/lib/core/widgets/app_toast.dart:15-178`.

| Elemento | Diseño | App hoy |
|---|---|---|
| Tonos | info, éxito, aviso y error | solo éxito (`:127-139`) |
| Pieza del tono | 40 px, `rounded-xl`, rellena con el color del tono (marca-900, verde-700, amarillo-500 o rojo-600) y trazo blanco | círculo de 36 px, verde claro, con `circleCheck` |
| Botón de acción | opcional, azul, con chevron | no existe (`showAppToast(title, text)`) |
| Duración | 6 s, o 9 s con acción | 3,5 s (`:48`) |
| Barra de tiempo | amarilla, 3 px, abajo; se detiene al tocar | no hay barra ni pausa |
| Orden | el más reciente arriba | el nuevo queda abajo (`Column` en orden de llegada, `:89`) |
| X | arriba a la derecha (`pr-11`); centrada solo si es una línea | centrada en la fila siempre |
| Borde y sombra | `ring` marca-900 al 6 % y sombra `0 22px 44px -16px rgb(16 21 79/.42)` más `0 2px 8px rgb(16 21 79/.1)`; padding 16 | `border` y una sola sombra; padding 14 |
| Animación | entra y sale | sin animación |

- **Depende de:** YO.
- **Prioridad:** P1.

##### KIT-02 Hoja inferior: tiempos y foco
- **Diseño:** `HojaInferior` (`kit.tsx:555-618`). Abre en 320 ms con `cubic-bezier(0.32,0.72,0,1)` y cierra en 240 ms con `cubic-bezier(0.4,0,1,1)`. Tiene `alAbrir`, para poner el foco al terminar de subir; `alta` al 90 % con una zona `fija`; con «reducir movimiento», sin viaje.
- **App hoy:** `showModalBottomSheet` con la animación por defecto de Flutter y sin `sheetAnimationStyle` (`app_bottom_sheet.dart:25-43`). No hay aviso de «terminó de abrir» ni zona fija. `fixedHeight` es del 85 %.
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-03 Segmento de 3 o más opciones
- **Diseño:** `kit.tsx:307-321`. Con 3 o más, cada opción ocupa el ancho de su texto (`flex-auto`, 13 px, `px-2`) y no se sale (`truncate`). Hay 4 px entre opciones y la elegida lleva sombra `0 1px 2px`.
- **App hoy:** `segmented_choice.dart:38-48` y `88-97`. Siempre reparte en anchos iguales (`Expanded`), con texto de 14 px (`fieldLabel`) que puede partirse, sin separación ni sombra.
- **Se nota en:** «Accionistas / Representantes / Beneficiarios» (`company_organisation_screens.dart:66`).
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-04 «Datos»: valores largos y una segunda versión del componente
- **Diseño:** `Datos` (`kit.tsx:1293-1312`). Un valor con 17 o más caracteres seguidos sin espacio va **debajo** de la etiqueta, alineado a la izquierda. Etiqueta y valor en 14/14, con separadores.
- **App hoy:**
  - `DataList` (`data_list.dart:99-113`) baja el valor solo si no cabe, y lo deja alineado a la derecha (`TextAlign.end`).
  - `KeyValueRow` (`option_card.dart:189-280`) es una segunda versión: sin separadores, etiqueta de 13, valor de 16 en w700 y padding de 8. La usan identidad, solicitud pendiente, empresa activada, resumen y tareas.
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-05 No existe el resumen de montos apilado
- **Diseño:** `ResumenMontos` (`kit.tsx:968-998`): un monto por fila a todo el ancho, de 24 px, con «Bs.» más chico y una nota de urgencia.
- **App hoy:** no hay ningún componente equivalente. «Mis pagos» (`payments_screen.dart`) no tiene resumen. Le toca a Estado de cuenta.
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-06 El RIF se muestra con guiones en toda la app
- **Regla:** DECISIONES §10. El diseño usa `fmtRif` (`kit.tsx:108`) para quitarlos.
- **App hoy:**
  - `formatRif` arma `J-31337166-1` (`A/lib/core/profile/taxpayer_identity.dart:28-37`), y `TaxpayerFormat.rif` lo usa (`taxpayer_format.dart:55`).
  - Se ve en Inicio, Perfil, Mi RIF, el selector de perfiles, invitaciones, la empresa activada (`company_routes.dart:1308`), el panel (`company_onboarding_notifier.dart:607`), la clave de la empresa (`recovery_routes.dart:330`) y el resumen (`company_form_screens.dart:714`). Son 23 usos.
  - Los datos de demo también traen RIF con guiones: `J-00000002-2` y otros, en `home_demo_source.dart:21,24`, `profile_demo_source.dart:33`, `portfolio_demo_source.dart:293,304`, `company_demo_source.dart:17,51`, `credentials_demo_source.dart:41` y `support_demo_source.dart:138`.
- **Depende de:** YO.
- **Prioridad:** P1.

##### KIT-07 No hay una pieza para poner nombres de botones en negrita
- **Diseño:** `u()` y la marca `**…**` (`kit.tsx:94-105`).
- **App hoy:** solo `welcome_screen.dart:446` tiene su propio parser. Los textos usan comillas. El detalle está en KIT-17.
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-08 Accesos rápidos sin la tarjeta «Próximamente»
- **Diseño:** `AccesosRapidos` con `proximo` (`kit.tsx:1451-1492`): tarjeta con borde punteado, deshabilitada, con «Próximamente», en la grilla o a todo el ancho.
- **App hoy:** `QuickAccessGrid` (`quick_access_grid.dart`) no tiene esa opción.
- **Por qué importa:** Inicio necesita «Facturación electrónica · Próximamente».
- **Depende de:** YO.
- **Prioridad:** P1.

##### KIT-09 El botón Copiar de la credencial no dice qué copia
- **Diseño:** etiqueta accesible «Copiar el usuario» (TSV de componentes).
- **App hoy:** «Copiar» (`credential_card.dart:151-155`).
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-10 `docs/design-system.md` desactualizado
- **Archivo:** `A/docs/design-system.md:43-90`.
- **Le falta mapear:** `ProveedorAvisos` (a `showAppToast`), `ResumenMontos`, `u()`/negritas y la regla del RIF sin guiones.
- **Le falta mencionar:** los tiempos de la hoja (320 ms / 240 ms) y el ancho por texto del segmento.
- **Depende de:** YO.
- **Prioridad:** P2.

##### KIT-11 a KIT-17: barrido de textos en `lib/` (sin `.g.dart`)

**KIT-11 «RIF activo» (P0, YO)**
- `personal_home_view.dart:94` («RIF activo» bajo el saludo). El TSV lo da como «home · Sale». Hay que quitarlo.
- `support_demo_source.dart:98` y `:138` («Tu RIF V-00.000.001 está activo», «El RIF J-00000002-2 está activo»): quitar «está activo». Están en el asistente, que va detrás de `ASESOR`, apagado.
- `dashboard_shared.dart:135-143` («RIF vigente hasta…», «Tu comprobante RIF venció…», «Vencido/Vigente»): no se muestra en ninguna pantalla, pero hay que borrarlo.

**KIT-12 «Mis pagos» (P1, YO)**
- Aparece en `services_screen.dart:71`, `personal_home_view.dart:127`, `company_home_view.dart:116`, `company_more_screen.dart:86` y `payments_screen.dart:86`.
- Debe decir «Estado de cuenta», con «Transacciones y compromisos» (`D/grupos/inicio.tsx:34`, `servicios.tsx:364`, `empresa.tsx:239`).

**KIT-13 «Declaraciones» con `DECLARAR` apagado (P1, YO)**
- Aparece en `services_screen.dart:77`, `company_home_view.dart:122`, `company_more_screen.dart:92`, `declarations_screen.dart:87` y `company_status_screen.dart:21` («Declaraciones, 2 por presentar»).
- Hay que quitarlo (TSV: «home-empresa · Sale Declaraciones»).

**KIT-14 Otros textos que salen (P1, YO)**
- «Completitud» en `profile_screen.dart:372`: quitar.
- «Contador externo» en `company_access.dart:14` y «Contadora externa» en `company_role.dart:85`: cambiar por «Autorizado».

**KIT-15 «reconocimiento facial» (P2, YO)**
- `biometric_access_screen.dart:126`: debería decir «Huella o rostro de tu dispositivo.»
- `security_screen.dart:51`: debería decir «Usar huella o rostro».
- Ojo: el diseño mismo todavía dice «reconocimiento facial» (`D/grupos/perfil-datos.tsx:196` y `:276`), pero DECISIONES §10 manda.

**KIT-16 «y del SAIME» y trato de usted (YO)**
- «SENIAT y SAIME» en `account_recovery_routes.dart:311` (es el mismo caso que PRO-11; P0).
- «SENIAT / SAIME» en `onboarding_demo_source.dart:26` (demo; P2): debería decir «SENIAT».
- `auth_remote_data_source.dart:281`, «…no está asociada a su usuario.» (P2): debería decir «…no está asociada a tu usuario.»
- Otros dos casos ya están arriba: PRO-07 y PRO-10.

**KIT-17 Nombres de botones entre comillas (P2, YO)**
Deben ir en negrita con `**…**` (textos del TSV `ayuda-soporte-y-videos`, `(datos: PREGUNTAS)`):

| Archivo y línea | Debería decir |
|---|---|
| `help_center_screen.dart:18` | «…usa **Recuperar mis datos**.» |
| `help_center_screen.dart:27` | «presiona **¿Olvidaste tu contraseña?**» |
| `help_center_screen.dart:33` | «presiona **Recuperar mis datos**» |
| `help_center_screen.dart:39-40` | «**Crea o reactiva tu cuenta digital** y elige **Ya tenía usuario**» |
| `help_center_screen.dart:46` | «**Activar biometría**» |
| `help_center_screen.dart:51` | «**Mi RIF** y luego **Descargar**» |
| `help_center_screen.dart:66-68` | «En Perfil, en Mis empresas, presiona **Vincular otra empresa**. Puedes pedir el rol de autorizado o de representante legal; la solicitud la aprueba cualquiera de los accionistas.» |

También van en negrita:
- `account_recovery_routes.dart:616`: «Créala con **Soy nuevo, no tengo cuenta**.»
- `new_person_repository_impl.dart:36`: «Vuelve a **Revisa tus datos**…»
- `contact_verification_screens.dart:752`: «…pide otro con **Reenviar**.»
- `contact_verification_screens.dart:868`: «…con **Reenviar código**.»
- `payments_screen.dart:155` y `declarations_screen.dart:166`: «…o con **Todas**.»

**Sin hallazgos:** «usted» literal, «Ingrese», «Face ID», «y del SAIME», «Copiar enlace», «taquilla», «Recientes», y «vencido»/«desactualizado» aplicado al RIF en pantallas visibles.

**Ya igual:**
- Colores de la marca, radios de botón (8/12/12) y de tarjeta (16).
- Fila sin borde dentro de `GroupedList` (`list_row.dart:214-244`).
- El campo Tipo + dígitos (`DocumentNumberField`, que ya usan todas las entradas V/E/J/G).
- El encabezado de proceso y sus segmentos.
- `SeniatLoader` (84 px).
- La barra de pestañas.
- Las sombras del carrusel sin recortar (`today_carousel.dart:237`).

#### Resumen
- El camino B (activar una empresa por RIF) es la diferencia más grande. El diseño va del RIF a identificar a la persona y a entrar o pedir acceso. La app agrega un formulario completo de la empresa porque `unregistered/identification-company` exige todos esos datos y el SAREN no los trae (PRO-01).
- La app avisa «Esta cuenta ya está activa» después del login de la persona, cuando el endpoint público `company-activation/{rif}` permite hacerlo enseguida (PRO-02).
- Hay dos textos falsos o prohibidos: «cualquier accionista aprueba», que backend no permite (PRO-05), y «Representante legal: Firma documentos y autoriza pagos.» (PRO-16).
- El rol que se pide al vincular ofrece 9 cargos; el diseño, solo Autorizado y Representante legal (PRO-04).
- En el kit: el aviso emergente no cumple §8 casi en nada (KIT-01) y el RIF sale con guiones en toda la app (KIT-06).
- En textos se ven «RIF activo» (P0), «Mis pagos», «Declaraciones», «Completitud», «Contador externo», «SENIAT y SAIME» y comillas en nombres de botones.
- No verifiqué en un teléfono ni en el simulador: todo sale de leer el código.

**IDs que dependen de backend:** PRO-01 (AMBOS), PRO-04 (AMBOS), PRO-05 (BACKEND; ya pedido en el flujo 7, puntos 2 y 5), PRO-06 (AMBOS; flujo 7, punto 5), PRO-09 (AMBOS).
