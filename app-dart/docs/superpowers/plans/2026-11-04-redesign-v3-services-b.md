# Rediseño v3, fase 6B (Documentos, avisos, asesor, consultas y pagos): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que Documentos, Notificaciones, el Asesor, Consultas, Mis pagos y Declaraciones se vean y se
comporten como el prototipo v3, conservando los pagos y las declaraciones reales, y cerrar la fase 6.

**Architecture:** cada pantalla se rehace en su lugar sobre `InternalScaffold`, con el kit del 6A
(`DataList`, `ListRow`, `StatusTag`, `DownloadButton`, `ShareButton`, `CatalogSelectField`). El detalle
de un aviso pasa de ruta a hoja inferior, y la ruta de push pasa a abrir esa hoja. Mis pagos y
Declaraciones no tienen pantalla en el prototipo para la persona (`pago` es pagar, que no se porta):
toman su lenguaje y siguen con las llamadas reales. Las rutas no cambian, salvo las que se indican.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, `pdf`, `share_plus`, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`: fase 6 de su tabla, fila de
Cartelera, Calendario y RIF (fase 6A), «Real y simulado por grupo» (fila servicios) y anexo B.

**Referencia visual:** `../SeniatApp-03-11/src/app/v3/grupos/servicios.tsx`: `Documentos` y `DocDetalle`
(738-825), `Notificaciones` (871-935), `Asesor` (942-1007), `Consultas` y `ConsultaDetalle`
(1278-1335), notas (1388-1414). `grupos/empresa.tsx`, `Pagos` (781-813), para la tarjeta de pago.

## Decisiones de esta fase, para el visto bueno de Ezequiel

| # | Tema | Decisión |
|---|---|---|
| 1 | «Renovar o actualizar» de un documento pendiente | **No se porta.** Los pendientes de la demo son declaraciones y comprobantes, y diría «Documento actualizado» sin que pase nada, igual que declarar y pagar. El documento pendiente lo dice con su etiqueta |
| 2 | QR del detalle de un documento | Se muestra, simulado, con «Código QR verificable.». Va al listado de backend |
| 3 | Detalle de un aviso | Hoja inferior, como el prototipo. Una notificación push abre el Centro con esa hoja. Se borra `NotificationDetailScreen` |
| 4 | Avisos de otros perfiles | Se conserva lo de hoy: el Centro junta todos los perfiles y abrir uno ajeno pide confirmación. El filtro pasa a «Categoría», como el prototipo, y la hoja dice de quién es el aviso |
| 5 | Categorías de avisos | Las de `NotificationCategory`, las mismas de las preferencias, y no la lista del prototipo |
| 6 | Agrupar por Hoy, Ayer y Esta semana | Un campo nuevo de la demo. Los avisos son simulados, así que no hay fecha real de la cual deducirlo |
| 7 | Asesor | Sigue simulado, con las preguntas y respuestas de hoy, en usted. Se llama «Asesor tributario» |
| 8 | Detalle de una consulta | Descripción, cierre, participantes y organismo, como el prototipo. Salen de la pantalla objetivo, a quién aplica, resultados y preguntas frecuentes |
| 9 | Mis pagos y Declaraciones | Pantallas nuevas en lenguaje v3 con los datos reales, sin pagar ni declarar. Las empresas usan las mismas hasta la fase 8. Los chips pasan a un selector «Impuesto» |
| 10 | Servicios | «Pagos» pasa a «Mis pagos», «Pagos y recibos». «Declarar» pasa a «Declaraciones», «Las que ha presentado» |
| 11 | `CertificateScreen` | Se borra: `certificado` es huérfana en el anexo B. El asesor que apuntaba allí lleva a Documentos |
| 12 | `FraudHelpScreen` | Se borra: se retiró con Fiscalización. `ProfileDestination.help` abre el Centro de ayuda |

## Global Constraints

- Trato de usted, títulos de 6 palabras como máximo, sin partir RIF, cédulas ni montos.
- Formatos `Bs. 1.250,00` y `30/09/2026`.
- `features/*` no se importan entre sí; las pantallas reciben callbacks y el router compone.
- Ninguna llamada real se pierde: `transacciones` y `no-conciliados`, con su rango de fechas.
- Lo que no tiene backend va simulado y se anota en `docs/redesign-v3-backend-gaps.md`.
- Riverpod 3: reintento desactivado en los providers con I/O. No correr `pub upgrade`. Usar `fvm`.
- Las pantallas de esta fase se montan en los tests a 320 px con tipografía al 160 %.

## Review Focus

1. **Push de un aviso que no existe o que aún carga:** abre el Centro y no se queda en blanco ni se
   cae. Si el aviso aparece al terminar de cargar, abre su hoja una sola vez, no en cada reconstrucción.
2. **Aviso de otro perfil abierto por push:** no cambia de perfil sin preguntar.
3. **Cuenta con sesión y sin identidad confirmada:** el detalle de un documento no muestra «Mariana
   Salas» como contribuyente; repite el patrón `demoWithoutIdentity` del 6A.
4. **Búsqueda sin tildes ni mayúsculas:** «cedula» encuentra «Cédula validada»; sin resultados dice
   «Sin resultados», y cerrar la búsqueda devuelve la lista.
5. **Mis pagos sin resultados o con error de red:** distingue vacío total de categoría vacía y
   reintenta el mismo rango aplicado.

---

### Task 1: Kit: acción del encabezado y QR compartido

**Files:**
- Modify: `lib/core/widgets/internal_scaffold.dart`
- Create: `lib/core/widgets/verification_qr.dart` (movido desde `lib/features/credentials/presentation/widgets/tax_id_qr.dart`)
- Modify: `lib/features/credentials/presentation/screens/tax_id_receipt_screen.dart`
- Test: `test/core/widgets/internal_scaffold_test.dart`, `test/core/widgets/verification_qr_test.dart`

**Interfaces:**
- Produces: `InternalScaffold(action: Widget?)`, a la derecha del título; `VerificationQr({required String data, String semanticLabel = 'Código QR de verificación', double size = 72})`.

- [ ] **Step 1: Write the failing tests**

`internal_scaffold_test`: `'la accion va a la derecha del titulo y no lo parte'` monta `action: Text('Marcar todas')` y comprueba `tester.getTopLeft(action).dx > tester.getTopLeft(title).dx`; a 320 px y 160 % `tester.takeException()` es `null`. `verification_qr_test`: `'pinta el QR con su rotulo'` comprueba `find.bySemanticsLabel('Código QR verificable.')`.

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/core/widgets/internal_scaffold_test.dart test/core/widgets/verification_qr_test.dart`
Expected: FAIL, `action` y `VerificationQr` no existen.

- [ ] **Step 3: Implement**

Mover `TaxIdQr` con `git mv` y renombrarla; el comprobante pasa `semanticLabel: 'Código QR de verificación del comprobante'`. El test congelado del PDF no se toca.

- [ ] **Step 4: Run the tests and the frozen PDF test**

Run: `fvm flutter test test/core/widgets test/features/credentials`
Expected: PASS, huella `4311a49b…` sin cambios.

- [ ] **Step 5: Commit** `feat(ui): add the header action and share the verification QR`

### Task 2: Documentos y su detalle

**Files:**
- Modify: `lib/features/documents/domain/entities/tax_document.dart`, `lib/features/documents/data/documents_repository_impl.dart`, `lib/features/documents/data/documents_demo_source.dart`, `lib/features/documents/presentation/documents_providers.dart`
- Rewrite: `lib/features/documents/presentation/screens/documents_screen.dart`, `lib/features/documents/presentation/screens/document_detail_screen.dart`
- Delete: `lib/features/documents/presentation/widgets/document_card.dart`, y `document_status_pill.dart` si queda sin uso (`documentIcon` pasa a `document_tag.dart`)
- Create: `lib/features/documents/presentation/widgets/document_tag.dart`
- Test: `test/features/documents/presentation/documents_screens_test.dart`, `test/features/documents/data/documents_repository_impl_test.dart`

**Interfaces:**
- Consumes: `InternalScaffold.action`, `VerificationQr`, `DataList`, `DownloadButton`, `ShareButton`, `DocumentPdf`.
- Produces: `DocumentWallet({required documents, required ownerName, required ownerTaxId})`; `documentTag(DocumentStatus) -> ({String label, StatusTone tone})`; `DocumentsRepositoryImpl(demoWithoutIdentity: bool = true)`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('la cartelera dice cuantos estan vigentes y el porcentaje', ...);
// 'Documentos obligatorios de la cartelera fiscal', '4 de 5 vigentes', '80 %'
testWidgets('Mi expediente lista el resto sin porcentaje', ...);
// tras tocar 'Mi expediente': 'Otros documentos del expediente', sin '%'
testWidgets('buscar ignora tildes y mayusculas', ...);
// 'cedula' deja 'Cédula validada con el SAIME' y saca 'Certificado de RIF personal'
testWidgets('sin resultados lo dice y cerrar devuelve la lista', ...);
// 'zzz' => 'Sin resultados' y 'No hay documentos con «zzz» en esta sección.'
testWidgets('el detalle trae datos, QR, Descargar y Compartir', ...);
// 'Clasificación', 'Cartelera fiscal', 'Contribuyente', 'Mariana Salas'
testWidgets('un documento pendiente no ofrece renovar', ...);
// findsNothing para 'Renovar o actualizar'; 'Disponibilidad' dice 'Pendiente'
testWidgets('un id desconocido dice que no lo encontramos', ...);
test('con sesion y sin identidad falla en vez de usar el titular demo', ...);
// demoWithoutIdentity: false, identity null => Error(sessionTaxpayerUnavailableMessage)
```

Cada pantalla añade su caso `320 px` al `160 %` y `expectListsClearNavigationBar`.

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/features/documents`
Expected: FAIL.

- [ ] **Step 3: Implement**

Copia del prototipo en usted. Sección con el selector privado reestilizado (dos opciones, `Key('wallet_section_<name>')`). Buscar vive en `action` con `HeaderRoundButton`. Normalizar con una función privada que quite las tildes del español. `demoWithoutIdentity` en el provider como en `portfolio_providers.dart`. Filas del detalle y del PDF iguales a `DocDetalle`, sin `renovar`. `VerificationQr` con `data: 'https://seniat.gob.ve/verificar/documento/<id>'` y rótulo `Código QR verificable.`. `make gen` tras el cambio del provider.

- [ ] **Step 4: Run them**

Run: `fvm flutter test test/features/documents test/core/router`
Expected: PASS.

- [ ] **Step 5: Commit** `feat(documents): rebuild the wallet on the v3 design`

### Task 3: Notificaciones con hoja de detalle

**Files:**
- Modify: `lib/features/notifications/domain/entities/tax_notification.dart`, `lib/features/notifications/data/notifications_demo_source.dart`, `lib/core/router/notifications_routes.dart`, `lib/core/router/app_router.dart`
- Rewrite: `lib/features/notifications/presentation/screens/notification_center_screen.dart`
- Create: `lib/features/notifications/presentation/widgets/notification_sheet.dart`
- Delete: `lib/features/notifications/presentation/screens/notification_detail_screen.dart`
- Test: `test/features/notifications/presentation/notification_center_test.dart`, `test/core/router/app_router_test.dart`

**Interfaces:**
- Consumes: `InternalScaffold.action`, `CatalogSelectField`, `showAppBottomSheet` de `app_bottom_sheet.dart`, `DownloadLink`.
- Produces: `enum NotificationPeriod { today('Hoy'), yesterday('Ayer'), thisWeek('Esta semana') }`; `TaxNotification.period`; `NotificationCenterScreen({onBack, onAction, initialNotificationId})`; `NotificationsRoutes.detailPath(id)` devuelve `/notificaciones?aviso=<id>`; se quita `detailPattern`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('agrupa por Hoy, Ayer y Esta semana y omite los vacios', ...);
testWidgets('Categoria filtra y sin resultados dice Sin notificaciones', ...);
testWidgets('tocar un aviso lo marca leido y abre la hoja', ...);
// fuente y hora, body, bodyExtended, 'Marcar como leída', 'Guardar comunicación'
testWidgets('Ir a la pantalla cierra la hoja y llama onAction', ...);
testWidgets('un aviso de otro perfil pide confirmar antes de abrir', ...);
testWidgets('la hoja dice de quien es un aviso de otro perfil', ...);
testWidgets('initialNotificationId abre la hoja una sola vez', ...);
// reconstruir la pantalla no apila otra hoja
testWidgets('initialNotificationId de otro perfil no cambia de perfil', ...);
testWidgets('initialNotificationId desconocido deja la lista', ...);
```

En `app_router_test`: `'un push abre el Centro con la hoja del aviso'`, con `PushNavigator.open` y `expect(_currentLocation(...), startsWith(NotificationsRoutes.center))`.

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/features/notifications test/core/router/app_router_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`initialNotificationId` se abre desde un `addPostFrameCallback` cuando `notificationsProvider` tiene datos, guardado por un `bool _openedInitial`. Por push no se cambia de perfil: la hoja se muestra con el titular a la vista, como hoy hacía el detalle. Punto rojo y título en negrita si no está leído; icono `shield` en seguridad e `info` en el resto. Demo en usted, con su `period`. `make gen`.

- [ ] **Step 4: Run them**

Run: `fvm flutter test test/features/notifications test/core/router/app_router_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit** `feat(notifications): show a notification in a sheet on the v3 center`

### Task 4: Asesor tributario

**Files:**
- Rewrite: `lib/features/support/presentation/screens/assistant_screen.dart`
- Modify: `lib/features/support/data/support_demo_source.dart`, `lib/features/support/domain/entities/assistant_message.dart`, `lib/core/router/support_routes.dart`
- Test: `test/features/support/presentation/support_screens_test.dart`

**Interfaces:**
- Consumes: `InternalScaffold.footer`, `AppTextField`.
- Produces: se quita `AssistantAction.certificate`; `AssistantScreen({onBack, onAction, replyDelay = const Duration(milliseconds: 800)})`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('saluda en usted y ofrece las cuatro preguntas', ...);
// 'Asesor tributario', 'En línea, solo orientación informativa'
testWidgets('enviar muestra la espera y luego la respuesta', ...);
// Key('assistant_typing') durante replyDelay; luego el texto de la respuesta
testWidgets('no acepta otra pregunta mientras espera', ...);
testWidgets('Enviar se apaga con el campo vacio', ...);
testWidgets('la respuesta con destino ofrece Ir a la pantalla', ...);
testWidgets('las sugerencias salen a partir de tres mensajes', ...);
```

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/features/support/presentation/support_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Footer con sugerencias en fila horizontal y el campo con «Escriba su pregunta…». Burbujas al 85-88 % de ancho. La conversación sigue siendo estado de pantalla. La respuesta que iba a `certificate` pasa a `AssistantAction.documents`.

- [ ] **Step 4: Run them**

Run: `fvm flutter test test/features/support`
Expected: PASS.

- [ ] **Step 5: Commit** `feat(support): rebuild the assistant on the v3 design`

### Task 5: Consultas y su detalle

**Files:**
- Rewrite: `lib/features/support/presentation/screens/consultations_screen.dart`, `lib/features/support/presentation/screens/consultation_detail_screen.dart`
- Modify: `lib/features/support/domain/entities/citizen_consultation.dart`, `lib/features/support/data/support_demo_source.dart`, `lib/features/support/data/support_repository_impl.dart`, `lib/features/support/presentation/support_notifier.dart`
- Test: `test/features/support/presentation/support_screens_test.dart`, `test/features/support/data/support_repository_impl_test.dart`

**Interfaces:**
- Consumes: `CatalogSelectField`, `DataList`, `OutcomeView`, `ChoiceRadioCard`, `ReadOnlyValue`.
- Produces: `consultationTag(ConsultationStatus) -> ({String label, StatusTone tone})`; la respuesta simulada devuelve la referencia: `ConsultationsNotifier.answer` pasa a `Future<Result<String>>`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('la lista dice que es voluntario y filtra por Estado', ...);
testWidgets('cada tarjeta trae tiempo, participantes y cierre si esta abierta', ...);
testWidgets('el detalle trae descripcion, Cierre, Participantes y Organismo', ...);
testWidgets('Participar abre las opciones y Confirmar empieza apagado', ...);
testWidgets('Confirmar muestra Gracias por participar con la referencia', ...);
// 'Referencia', 'PART-48210593', 'Volver a consultas' llama onBack
testWidgets('con respuesta dada no ofrece participar', ...);
// 'Su respuesta: De acuerdo', 'Puede modificarla hasta el cierre.'
testWidgets('un fallo al responder lo muestra y deja reintentar', ...);
testWidgets('una consulta cerrada no ofrece participar', ...);
```

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/features/support`
Expected: FAIL.

- [ ] **Step 3: Implement**

Tres fases en el detalle como estado de pantalla: `info`, `answering`, `done`. Borrar de la entidad y de la demo los campos que dejen de usarse (`objective`, `appliesTo`, resultados y preguntas frecuentes), con sus tests. Referencia fija de la demo. Va al listado de backend. `make gen`.

- [ ] **Step 4: Run them**

Run: `fvm flutter test test/features/support test/core/router`
Expected: PASS.

- [ ] **Step 5: Commit** `feat(support): rebuild the consultations on the v3 design`

### Task 6: Mis pagos, Declaraciones y Servicios

**Files:**
- Rewrite: `lib/features/payments/presentation/screens/payments_screen.dart`, `lib/features/declarations/presentation/screens/declarations_screen.dart`
- Modify: `lib/core/widgets/date_range_filter.dart`, `lib/features/home/presentation/screens/services_screen.dart`
- Delete: `lib/core/widgets/filter_chip_bar.dart` y su test
- Test: `test/features/payments/presentation/payments_screen_test.dart`, `test/features/declarations/presentation/declarations_screen_test.dart`, `test/features/home/presentation/services_screen_test.dart`

**Interfaces:**
- Consumes: `InternalScaffold`, `CatalogSelectField`, `StatusTag`, `paymentsProvider.notifier.load(from:, to:)`, `declarationsProvider.notifier.load(from:, to:)`.
- Produces: `CatalogSelectField` con `fieldKey` `payments_tax` y `declarations_tax`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('Impuesto filtra y Todas devuelve la lista', ...);
testWidgets('sin pagos en el rango dice No hay pagos registrados', ...);
testWidgets('sin pagos del impuesto dice No hay pagos en esta categoría', ...);
testWidgets('Reintentar repite el rango aplicado', ...);
testWidgets('el monto queda en una linea a 320 px y 160 %', ...);
testWidgets('Declaraciones no ofrece presentar ni firmar', ...);
testWidgets('Servicios dice Mis pagos y Declaraciones', ...);
// 'Pagos y recibos', 'Las que ha presentado'; findsNothing 'Declarar'
```

- [ ] **Step 2: Run them**

Run: `fvm flutter test test/features/payments test/features/declarations test/features/home`
Expected: FAIL.

- [ ] **Step 3: Implement**

Tarjeta como `Pagos` del prototipo: concepto y monto arriba, sin partir el monto; etiqueta y fecha abajo. Mensajes en usted («Pruebe con otra categoría»). `DeclarationsScreen` conserva `InlineNote` si hoy explica algo real. `ServicesDestination.payments` y `.filings` no cambian de ruta.

- [ ] **Step 4: Run them**

Run: `fvm flutter test test/features/payments test/features/declarations test/features/home test/core/router`
Expected: PASS.

- [ ] **Step 5: Commit** `feat(payments): rebuild payments and filings on the v3 design`

### Task 7: Retiros y cierre de la fase 6

**Files:**
- Delete: `lib/features/credentials/presentation/screens/certificate_screen.dart`, `lib/features/support/presentation/screens/fraud_help_screen.dart`, y sus tests y widgets sin otro uso
- Modify: `lib/core/router/credentials_routes.dart`, `lib/core/router/support_routes.dart`, `lib/core/router/app_router.dart`, `lib/features/profile/presentation/screens/profile_screen.dart`
- Modify: `docs/features/{documents,notifications,support,payments,declarations,credentials,home}.md`, `docs/design-system.md`, `docs/redesign-v3-backend-gaps.md`, la spec y `README.md` si cambia el índice

**Interfaces:**
- Consumes: `Routes.help`.
- Produces: se quitan `CredentialsRoutes.certificate`, `SupportRoutes.fraudHelp` y `ProfileDestination.certificate`; `ProfileDestination.help` abre `Routes.help`.

- [ ] **Step 1: Write the failing test**

En `app_router_test`: `'Ayuda de Perfil abre el Centro de ayuda'`, `expect(_currentLocation(...), Routes.help)`.

- [ ] **Step 2: Run it**

Run: `fvm flutter test test/core/router/app_router_test.dart`
Expected: FAIL, abre `/ayuda/antifraude`.

- [ ] **Step 3: Implement**

Borrar pantallas, rutas y casos. Anotar en el listado: QR de documentos, wallet, avisos, asesor, consultas y su referencia. Actualizar docs y spec con las decisiones de este plan.

- [ ] **Step 4: Run the whole CI**

Run: `make ci`
Expected: analyze sin issues, todos los tests en verde, APK dev compilado.

- [ ] **Step 5: Commit** `refactor(services): retire orphan screens and close the v3 services phase`
