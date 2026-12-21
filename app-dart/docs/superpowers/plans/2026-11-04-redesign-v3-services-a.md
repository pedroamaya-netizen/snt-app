# Rediseño v3, fase 6A (Cartelera, Calendario y RIF): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la Cartelera, Mi cartelera, el requerimiento, la obligación, el Calendario, Mi RIF y
Actualizar RIF se vean y se comporten como el prototipo v3, sin perder sus integraciones reales.

**Architecture:** la fase 6 va en dos planes. Este, el 6A, cubre lo que tiene integración real:
obligaciones y compromisos de `tax-account-service`, comprobante del RIF de `profile/me` y los `PUT`
de correo, teléfono y domicilio. El 6B cubre documentos, notificaciones, asesor, consultas y Mis
pagos. Primero se agregan al kit las acciones de documento del prototipo (`acciones.tsx`); luego
cada pantalla se rehace en su lugar sobre `AppTabScaffold`, `InternalScaffold` y `ProcessScaffold`.
Las rutas no cambian.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, `pdf`, `share_plus`, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`: fase 6 de su tabla, «Real y
simulado por grupo» (fila servicios), «Decidido» (comprobante del RIF, pasos que exige el backend) y
anexo B.

**Referencia visual:** `../SeniatApp-03-11/src/app/v3/grupos/servicios.tsx` (líneas 82-374 y
1011-1190, notas en 1355-1418), `acciones.tsx` (16-197) y `datos/servicios.ts`. Publicado:
`#cartelera`, `#mi-cartelera`, `#cartelera-req`, `#obligacion-detalle`, `#calendario`,
`#rif-digital` y `#rif-actualizar`.

## Decisiones de esta fase, para el visto bueno de Ezequiel

| # | Tema | Decisión |
|---|---|---|
| 1 | Pagar y declarar | **No se portan** (Ezequiel, 2026-11-04): el backend no los tiene. «Mis pagos» sigue mostrando los pagos reales de hoy (lo hace el 6B) |
| 2 | «Resolver ahora» de la obligación | En una declaración no se muestra, porque declarar no existe. En una retención o un documento abre Documentos, como en el prototipo |
| 3 | Filas fijas del prototipo en «Declaraciones» | «ISLR personal 2026» y «Actividad económica» no se muestran: son de ejemplo y quedarían al lado de las obligaciones reales |
| 4 | Encabezado de la Cartelera | El mes actual y la cantidad real de pendientes, en vez de «Julio 2025, N pendientes» |
| 5 | Resumen de la cartelera | Sale de los requerimientos de `Mi cartelera`, que siguen siendo de demostración: «4 de 5» persona, «8 de 10» empresa |
| 6 | «Generar certificado QR» | Solo con el 100 %, como el prototipo. Abre la pantalla pendiente hasta la fase 10, que porta `certificado-qr` |
| 7 | Descargar y compartir | «Descargar» arma el PDF de una página del prototipo y abre la hoja del sistema, como ya hace la app. «Compartir» abre la hoja del sistema con el texto |
| 8 | Recordatorio | Hoja de cuándo y por dónde; se guarda en memoria y no avisa de verdad. Va al listado |
| 9 | Mi RIF | El PDF descargado queda exactamente como hoy («Decidido»). La pantalla toma el diseño v3 |
| 10 | Actualizar RIF | Tres pasos y el resultado del prototipo. Entre el paso 2 y el 3 quedan los códigos de correo y teléfono que exige el backend. El resultado no muestra número de solicitud: el backend no lo devuelve. Si un cambio falla, el resultado lo dice por campo |
| 11 | Calendario | Sin la nota «Demo: información de ejemplo»: los compromisos son reales |

## Global Constraints

- Trato de usted, títulos de 6 palabras como máximo, sin partir RIF, cédulas ni montos.
- Formatos `Bs. 1.250,00` y `30/09/2026`. El RIF nunca «vence»: su requerimiento dice «Disponible».
- `features/*` no se importan entre sí; las pantallas reciben callbacks y el router compone.
- Ninguna llamada real se pierde: `/api/compromisos`, `profile/me`, `PUT email/phones/addresses` y
  sus códigos.
- Riverpod 3: reintento desactivado en los providers con I/O. No correr `pub upgrade`. Usar `fvm`.

## Review Focus

1. **Sin obligaciones o sin compromisos:** la Cartelera dice «No tiene obligaciones pendientes» y el
   Calendario abre en el mes actual con «No tiene compromisos para esta fecha», sin romperse.
2. **Compromisos sin fecha:** los reales pueden venir sin fecha; no aparecen en la grilla, pero sí en
   «Próximos compromisos», y nunca caen en el 01/01/1970.
3. **Fallo de red:** la Cartelera, el Calendario y Mi RIF muestran el error con «Reintentar» y no
   dejan el botón de descargar activo.
4. **Actualizar RIF a medias:** si el correo se guarda y el teléfono falla, el resultado lo dice por
   campo y no anuncia «Actualización enviada» a secas.
5. **Perfil de empresa:** Mi RIF y la Cartelera muestran la empresa activa, y nada de la persona.

---

## Mapa de archivos

| Archivo | Responsabilidad |
|---|---|
| `lib/core/documents/document_pdf.dart` | `DocumentPdf` y `buildDocumentPdf`: el PDF de una página del prototipo |
| `lib/core/widgets/document_actions.dart` | `DownloadButton`, `DownloadLink`, `ShareButton`, `ShareLink` |
| `lib/core/widgets/reminder_card.dart` | `ReminderCard`: el `Recordatorio` del prototipo |
| `lib/core/device/file_share_service.dart` | Suma `shareText` |
| `lib/features/portfolio/presentation/screens/*.dart` | Cartelera, Mi cartelera, requerimiento, obligación y Calendario |
| `lib/features/credentials/presentation/screens/tax_id_receipt_screen.dart` | Mi RIF |
| `lib/features/profile/presentation/screens/rif_update_screen.dart` | Actualizar RIF |

---

### Task 1: Acciones de documento del kit

**Files:**
- Create: `lib/core/documents/document_pdf.dart`, `lib/core/widgets/document_actions.dart`, `lib/core/widgets/reminder_card.dart`
- Modify: `lib/core/device/file_share_service.dart`
- Test: `test/core/documents/document_pdf_test.dart`, `test/core/widgets/document_actions_test.dart`, `test/core/widgets/reminder_card_test.dart`

**Interfaces:**
- Produces:
  - `DocumentPdf({required String title, required String fileName, required List<(String, String)> rows, String? subtitle, String? rif, String? note})`.
  - `Future<Uint8List> buildDocumentPdf(DocumentPdf doc, {DateTime? issuedAt})`.
  - `FileShareService.shareText({required String title, required String text, Rect? origin})`.
  - `DownloadButton({required DocumentPdf doc, String label = 'Descargar', bool enabled = true})` y `DownloadLink({required DocumentPdf doc, String label = 'Descargar'})`.
  - `ShareButton({required String title, required String text, String label = 'Compartir'})` y `ShareLink`, con los mismos campos.
  - `ReminderCard({required String subject})`.

- [ ] **Step 1: Write the failing tests**

```dart
test('the pdf has one page with title, rif, every row and the note', ...);
// extraer el texto con `pdf` en memoria, o comparar que los bytes empiezan con %PDF y
// que el builder recibió las filas, si el texto no se puede leer
testWidgets('download shows Preparando N %, then Descargado for 2.5 s', ...);
testWidgets('download hands the pdf to the share service with fileName.pdf', ...);
testWidgets('a disabled download does nothing', ...);
testWidgets('share opens the system sheet with the text', ...);
testWidgets('reminder opens the sheet with 3 días antes and Notificación chosen', ...);
testWidgets('saving shows Recordatorio activo with the sentence and Cambiar', ...);
// «Le avisaremos 1 semana antes por correo: IVA, vence el 22/07/2025.»
```

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/documents test/core/widgets/document_actions_test.dart test/core/widgets/reminder_card_test.dart`
Expected: FAIL, las clases no existen.

- [ ] **Step 3: Implement**

PDF carta de una página como `descargarPdf`: logo positivo de 150 de ancho, línea `brand900` a 118,
título 20 negrita, subtítulo y `RIF …` en gris 11, filas en dos columnas (la etiqueta en gris, el
valor en negrita a 190 del margen, con línea fina debajo) y el pie «Documento generado desde
SeniatApp.» con la fecha de emisión, o `note` si viene. El avance sube de 20 en 20 cada 160 ms. Las
opciones de la hoja: «1 día antes», «3 días antes» y «1 semana antes»; canales «Notificación»,
«Correo» y «SMS».

- [ ] **Step 4: Run them to verify they pass** — mismo comando. Expected: PASS.

- [ ] **Step 5: Commit** — `feat(core): add the v3 document actions`

### Task 2: Cartelera

**Files:**
- Modify: `portfolio_screen.dart`, `obligation_card.dart`, `compliance_summary.dart`
- Test: `test/features/portfolio/presentation/portfolio_screens_test.dart`

**Interfaces:**
- Produces: `PortfolioScreen({required List<Widget> actions, VoidCallback? onRequirements, ValueChanged<String>? onObligation})`. El router le pasa `HomeAccountActions`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('header says Cartelera fiscal, the month and the pending count', ...);
testWidgets('the summary card and Ver mi cartelera open my portfolio', ...);
testWidgets('the company profile adds its name and RIF under the header', ...);
testWidgets('each obligation shows priority tag, due date, days left, benefit and amount', ...);
testWidgets('category Retenciones keeps only withholdings', ...);
testWidgets('RIF or Documentos with nothing says No tiene obligaciones pendientes', ...);
testWidgets('no obligations at all shows the same empty state', ...);
testWidgets('a failure shows Reintentar and retries', ...);
testWidgets('fits 320 px at 160 %', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Run: `fvm flutter test test/features/portfolio`. Expected: FAIL.

- [ ] **Step 3: Implement**

`AppTabScaffold` con el encabezado de 28, la tarjeta de resumen (cifra verde de 24, barra, «Documentos
al día, N %» y el aviso con triángulo), «Ver mi cartelera» secundario, el `CatalogSelectField` de
«Categoría» con «Todas», «Declaraciones», «RIF», «Documentos», «Retenciones» e «Incentivos», y las
tarjetas de obligación con la pieza de prioridad (alta en rojo, media en ámbar, baja en azul).

- [ ] **Step 4: Run them to verify they pass.** Expected: PASS.

- [ ] **Step 5: Commit** — `feat(portfolio): rebuild the Cartelera tab on the v3 design`

### Task 3: Mi cartelera y el requerimiento

**Files:**
- Modify: `tax_portfolio_screen.dart`, `requirement_detail_screen.dart`, `requirement_card.dart`
- Test: `test/features/portfolio/presentation/portfolio_screens_test.dart`

**Interfaces:**
- Consumes: `DownloadLink`, `ShareLink`, `DownloadButton`, `ShareButton` (tarea 1).
- Produces: `TaxPortfolioScreen({VoidCallback? onBack, ValueChanged<String>? onRequirement, VoidCallback? onCertificate})`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('shows the percentage with fulfilled, pending and not applicable', ...);
testWidgets('the RIF requirement says Disponible and never Vigente', ...);
testWidgets('a warning requirement shows its amber notice', ...);
testWidgets('under 100 % the certificate button says Cumplimiento incompleto, disabled', ...);
testWidgets('at 100 % Generar certificado QR reports onCertificate', ...);
testWidgets('Exportar builds the pdf with the percentage and every requirement', ...);
testWidgets('requirement detail shows details, documents, Descargar and Compartir', ...);
testWidgets('a not applicable requirement shows its reason and no documents', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** sobre `InternalScaffold`: tarjeta de estado (porcentaje de 28, pieza
verde o ámbar, barra y leyenda), «N requerimientos obligatorios» con «Exportar» y «Compartir»
debajo, tarjetas por grupo y la tarjeta «Certificado de cumplimiento». El detalle lleva antetítulo
«Grupo N», etiqueta de estado, aviso ámbar, «Detalles del cumplimiento», «Documentos (N)» y los
dos botones.

- [ ] **Step 4: Run them to verify they pass.** Expected: PASS.

- [ ] **Step 5: Commit** — `feat(portfolio): rebuild my portfolio and requirement detail`

### Task 4: Detalle de la obligación

**Files:**
- Modify: `obligation_detail_screen.dart`, `lib/core/router/portfolio_routes.dart`
- Test: `test/features/portfolio/presentation/portfolio_screens_test.dart`

**Interfaces:**
- Consumes: `ReminderCard` (tarea 1).
- Produces: `ObligationDetailScreen({required String id, VoidCallback? onBack, VoidCallback? onResolve})`. `onResolve` solo se usa si la obligación no es una declaración.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('shows kind, title, description and the four detail rows', ...);
// Fecha límite, Prioridad, Estado, Monto estimado
testWidgets('the early payment benefit shows in a green alert', ...);
testWidgets('a declaration hides Resolver ahora', ...);
testWidgets('a withholding shows Resolver ahora and reports it', ...);
testWidgets('the reminder sentence names the obligation and its due date', ...);
testWidgets('an unknown id shows the not found state', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** sobre `InternalScaffold` con antetítulo del tipo. El router cablea
`onResolve` a `DocumentsRoutes.list`.

- [ ] **Step 4: Run them to verify they pass.** Expected: PASS.

- [ ] **Step 5: Commit** — `feat(portfolio): rebuild the obligation detail`

### Task 5: Calendario

**Files:**
- Modify: `calendar_screen.dart`, `calendar_month_card.dart`
- Test: `test/features/portfolio/presentation/calendar_screen_test.dart`

**Interfaces:**
- Produces: `CalendarScreen({required List<Widget> actions, ValueChanged<String>? onObligation})`.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('opens on the month of the next commitment with that day chosen', ...);
testWidgets('days with commitments carry a red dot and today a blue border', ...);
testWidgets('tapping a day lists its commitments under Compromisos del día', ...);
testWidgets('a day without commitments says No tiene compromisos para esta fecha', ...);
testWidgets('the arrows change month and choose its first commitment', ...);
testWidgets('commitments without a date are listed but not on the grid', ...);
testWidgets('no commitments opens the current month', ...);
testWidgets('the company profile shows its name and RIF under the header', ...);
testWidgets('fits 320 px at 160 %', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** sobre `AppTabScaffold`: encabezado «Calendario» con la bajada y el
nombre y RIF; tarjeta del mes (flechas de 44, nombre del mes en minúscula con mayúscula inicial,
semana de lunes a domingo, días de 44, punto rojo o amarillo si está elegido, leyenda); «Compromisos
del día» con la fecha a la derecha; «Próximos compromisos». Estados: vencido rojo, próximo azul,
pendiente ámbar.

- [ ] **Step 4: Run them to verify they pass.** Expected: PASS.

- [ ] **Step 5: Commit** — `feat(portfolio): rebuild the calendar tab on the v3 design`

### Task 6: Mi RIF

**Files:**
- Modify: `tax_id_receipt_screen.dart`
- Test: `test/features/credentials/presentation/tax_id_receipt_screen_test.dart` (el test congelado del PDF no se toca)

**Interfaces:**
- Produces: `TaxIdReceiptScreen({VoidCallback? onBack, Future<bool?> Function()? onUpdate})` (sin cambios).

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('title is Datos personales y RIF with Actualizar RIF and Descargar', ...);
testWidgets('both buttons stay disabled while loading', ...);
testWidgets('the brand credential shows the RIF, the name, the receipt number and a QR', ...);
testWidgets('shows fiscal data, Domicilio fiscal, the CIIU activity and the authenticity note', ...);
testWidgets('a load failure shows the error with Reintentar', ...);
testWidgets('Descargar still builds the frozen receipt pdf', ...);
testWidgets('the company profile shows the company RIF', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** sobre `InternalScaffold`. La credencial va en `BrandPanel`, con
«Registro de Información Fiscal» en amarillo 12, el RIF de 28 y el QR del comprobante en un cuadro
blanco. «Descargar» sigue llamando a `buildTaxIdReceiptPdf`.

- [ ] **Step 4: Run them to verify they pass**, incluido el test congelado del PDF. Expected: PASS.

- [ ] **Step 5: Commit** — `feat(credentials): rebuild Mi RIF on the v3 design`

### Task 7: Actualizar RIF

**Files:**
- Modify: `rif_update_screen.dart`, `lib/core/router/profile_routes.dart`
- Test: `test/features/profile/presentation/rif_update_screen_test.dart`, `test/core/router/app_router_test.dart`

**Interfaces:**
- Produces: `RifUpdateScreen` con los mismos callbacks de hoy.

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('step 1 shows the current fiscal data and address, read only', ...);
testWidgets('step 2 enables each field only when its box is checked', ...);
testWidgets('continuing with nothing checked says Seleccione al menos una opción para continuar', ...);
testWidgets('an invalid email says Ingrese un correo electrónico válido.', ...);
testWidgets('checking the address without changing it asks to modify one field', ...);
testWidgets('a new email or phone goes through its code before step 3', ...);
testWidgets('step 3 shows each change with Valor anterior and Valor nuevo', ...);
testWidgets('a send failure shows the error and the button says Reintentar', ...);
testWidgets('all saved shows Actualización enviada with Volver al inicio', ...);
testWidgets('a partial failure says which field failed', ...);
```

- [ ] **Step 2: Run them to verify they fail.** Expected: FAIL.

- [ ] **Step 3: Implement** sobre `ProcessScaffold` con el proceso «Actualizar RIF» de 3 pasos y el
nombre del contribuyente. Los códigos usan las pantallas de verificación de contacto que ya existen.
El domicilio usa los catálogos reales y `FiscalAddressFields`.

- [ ] **Step 4: Run them to verify they pass.** Expected: PASS.

- [ ] **Step 5: Commit** — `feat(profile): rebuild the RIF update process on the v3 design`

### Task 8: Limpieza, documentación y cierre

**Files:**
- Delete: los widgets de `portfolio` y `credentials` que queden sin uso (`grep` antes de borrar)
- Modify: `docs/features/portfolio.md`, `docs/features/credentials.md`, `docs/features/profile.md`, `docs/redesign-v3-backend-gaps.md`, la spec («Decidido»)

- [ ] **Step 1:** Comprobar con `grep` que `/api/compromisos`, `profile/me` y los tres `PUT` se siguen llamando.
- [ ] **Step 2:** Documentar y anotar en el listado el recordatorio, los requerimientos y el certificado QR.
- [ ] **Step 3:** Run `make ci`. Expected: analyze sin avisos, tests en verde y APK dev compilado.
- [ ] **Step 4: Commit** — `refactor(portfolio): close the v3 services phase, part A`

## Reparto con Codex

Van a `codex:codex-rescue`: los tests de responsive de la tarea 2 a la 5 y los borrados de la tarea 8,
con el aviso de que no corra `flutter test`. Los corro yo al revisar. El kit, la Cartelera y
Actualizar RIF los hago yo.

## Cierre

Revisión independiente con el Review Focus. Después sigue el plan 6B, y la fase 6 se cierra con
los dos.
