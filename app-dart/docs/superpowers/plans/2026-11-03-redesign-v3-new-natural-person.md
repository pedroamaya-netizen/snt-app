# Rediseño v3, fase 2 (persona natural nueva): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el camino «Soy nuevo, no tengo cuenta» se vea y se comporte como el grupo `pn-nueva`
del prototipo v3 (cédula → prueba de vida → correo → teléfono → foto de la cédula → foto del rostro
→ domicilio → revisión → clave → biometría → cuenta creada → notificaciones), sin perder ninguna
llamada real.

**Architecture:** las pantallas del camino se rehacen en su lugar sobre `ProcessScaffold` y las
piezas del kit. Las que comparte con «Ya tengo usuario» reciben un `ProcessStep? process`: con él se
dibuja la vista v3 y sin él la de hoy, que la fase 3 quita (es el patrón que ya usa
`OtpVerificationScreen`). El router decide el paso de cada pantalla. El cambio de fondo está en el
notifier: **ninguna escritura real ocurre antes de «Todo está correcto»**. La apertura del
expediente, el domicilio, el ISLR, la completitud y el cierre van juntos en una sola espera
después de la revisión, que por eso se puede corregir entera, como en el diseño.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, flutter_svg (íconos Lucide),
`camera` e `image_picker` (ya están), `local_auth`, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`, fase 2 de su tabla. El plan de
la fase 1 (`docs/superpowers/plans/2026-11-03-redesign-v3-access.md`) define las piezas que este
consume.

**Referencia visual:**
- Código del prototipo: `../SeniatApp-03-11/src/app/v3/`.
  - `grupos/pn-nueva.tsx`: las pantallas y sus `notas`.
  - `pasos.tsx`: `PasoContacto`, `PasoPruebaVida`, `PasoFotoCedula` (`Visor`), `PasoFotoRostro`,
    `PasoDomicilio`, `DomicilioConfirmado`, `Requisitos`, `PasoClave`, `ClaveLista` y `PasoBiometria`.
  - `kit.tsx`: `Fila`, `Lista`, `Etiqueta`, `TextoVerificado`, `SoloLectura`, `Selector`,
    `CredencialRif` y `Logros`.
  - `grupos/perfil-datos.tsx:269-299`: `notif-consent` (`CONSENTIMIENTO`).
- Publicado: https://app-facturacion-26.vercel.app/#ob-cedula-nueva (y `#ob-saime-info`,
  `#ob-saime-prueba`, `#ob-saime-result`, `#ob-email-nuevo`, `#ob-telefono-nuevo`,
  `#ob-foto-cedula-nueva`, `#ob-foto-facial`, `#ob-domicilio-nuevo`, `#ob-revision-nueva`,
  `#ob-credenciales-nueva`, `#ob-biometria`, `#ob-cuenta-creada`, `#notif-consent`).
- Estados por parámetro: `?otp=error`, `?estado=ok`, `?pausa=1`, `?quieto=1`.
- Cuando el código del prototipo y sus `notas` no coinciden, manda el código. Por eso **no hay aviso
  emergente** en esta fase: las notas prometen «Identidad validada» y «Cédula lista» como aviso, pero
  el código solo navega.

## Decisiones de Ezequiel para esta fase (2026-11-03)

| Tema | Decisión |
|---|---|
| Escrituras reales | Ninguna antes de la revisión. «Todo está correcto» abre el expediente, manda el domicilio, declara el ISLR, consulta la completitud y cierra, todo en una espera. Después sigue la clave |
| `auth/signup` | Debajo de las dos claves del diseño van «Nombre de usuario», la pregunta y la respuesta de seguridad y el captcha. El correo alternativo no se muestra y viaja el principal. «Cuenta creada» muestra el usuario elegido hasta que backend habilite el ingreso con RIF |
| Fotos | Cámara real (la captura que ya existe) y galería real. La revisión de la foto y el sello son simulados: las fotos no llegan al expediente |

## Global Constraints

- Todo color, tamaño de fuente y radio sale de `AppColors`, `AppTypography`, `AppSpacing`,
  `AppRadius` o `AppSizes`. Un valor nuevo del prototipo entra primero como token. Antes de agregar
  uno, buscar si la fase 1 ya lo creó.
- Textos del prototipo palabra por palabra, con trato de usted y acentos. Los textos propios de hoy
  que se conservan (errores del backend, pasos que el diseño no tiene) pasan a usted.
- Títulos de 6 palabras como máximo. Sin palabras sueltas al final. RIF, cédulas, teléfonos y
  códigos nunca se parten (`NonBreaking`/`Dato` de la fase 1).
- Íconos Lucide 0.487 vía `AppIcon`. Si falta uno, se agrega con `tool/lucide_icons.py`.
- Proceso del camino: nombre «Registro de persona natural», **7 pasos**:

  | Paso | Pantallas |
  |---|---|
  | 1 | cédula, prueba de vida (explicación, captura y fallo), «Verificar identidad» |
  | 2 | correo y su código |
  | 3 | teléfono y su código, «Confirme sus datos» |
  | 4 | foto de la cédula y su captura |
  | 5 | foto del rostro y su captura |
  | 6 | domicilio |
  | 7 | revisión, espera del expediente, clave, inicio de sesión |
  | 8 («Completado») | cuenta creada |

  La biometría y las notificaciones no llevan encabezado de proceso.
- Pasos que el backend exige y el diseño no muestra: se agregan con piezas del kit y cada uno entra
  al listado para backend (tarea 11).
- Reglas de la clave: las del padrón (`PortalPasswordRule`, de 8 a 10), con el aspecto de
  `Requisitos`.
- Toda pantalla aguanta 320 px de ancho con texto al 160 %. El contenido va dentro de un scroll.
- Los avances solos del diseño (1,8 s tras un sello, 2 s tras la prueba de vida) usan un `Timer`
  que se cancela en `dispose` y al volver. Con `MediaQuery.disableAnimations` el sello queda quieto,
  pero el avance igual ocurre.
- Trampas de CLAUDE.md que pegan aquí: `pumpAndSettle` no termina con un spinner; `go` a una ruta
  que sigue en la pila reutiliza su estado; `OnboardingRoutes.pathFor` es el único constructor de
  URLs; `forceErrorText` tiene que poder descartarse.
- Dartdoc en todo miembro público; comentarios en español sin acentos; 80 columnas.
- `fvm flutter analyze` con 0 issues y `make test` en verde al cerrar cada tarea.
- No correr `pub upgrade` ni agregar paquetes. No tocar `core-backend`.

## Review Focus

1. **Correo ocupado que aparece recién en la espera tras la revisión.** «Cambiar correo» lleva al
   correo con `returnTo=review`; al aceptar el código vuelve a la revisión, y «Todo está correcto»
   reintenta sin repetir la prueba de vida ni abrir un segundo expediente. Test en la tarea 8.
2. **El cierre falla después de abrir el expediente y mandar el domicilio.** Reintentar no reenvía
   el domicilio (`direcciones` agrega) ni declara el ISLR otra vez, y la revisión deja de ofrecer
   corregir correo, teléfono y domicilio, que ya están en el expediente. Tests en las tareas 2 y 8.
3. **El atrás del sistema o el gesto de borde** durante la espera del expediente, en la clave y en
   «Cuenta creada». No vuelve a un paso ya escrito (`PopScope`). Tests en las tareas 8, 9 y 10.
4. **Cédulas de 6 o 7 dígitos.** «Continuar» se habilita desde 6 dígitos más el captcha. Test en la
   tarea 3.
5. **Corregir un paso desde la revisión.** Al terminar ese paso (foto, domicilio o contacto) se
   vuelve a la revisión y no se sigue al paso siguiente del camino. Tests en las tareas 5, 6 y 7.

---

## Mapa de archivos

| Archivo | Qué es | Pieza del prototipo |
|---|---|---|
| `lib/core/widgets/list_row.dart` (crear) | Fila y lista agrupada | `Fila`, `Lista`, `PiezaIcono` |
| `lib/core/widgets/status_tag.dart` (crear) | Etiqueta de estado | `Etiqueta` |
| `lib/core/widgets/verified_seal.dart` (modificar) | Texto bajo el sello | `TextoVerificado` |
| `lib/core/widgets/read_only_value.dart` (crear) | Dato de solo lectura | `SoloLectura` |
| `lib/core/widgets/credential_card.dart` (crear) | Credencial para ingresar | `CredencialRif` |
| `lib/core/widgets/achievement_list.dart` (crear) | Lo que quedó listo | `Logros` |
| `lib/core/widgets/password_rules_checklist.dart` (modificar) | Requisitos y «Las dos claves coinciden» | `Requisitos` |
| `lib/core/widgets/catalog_select_field.dart` (modificar) | Selector con hoja inferior | `Selector` |
| `lib/features/onboarding/domain/entities/new_account_file.dart` (crear) | Desenlace de la espera del expediente | — |
| `lib/features/onboarding/presentation/onboarding_notifier.dart` (modificar) | Escrituras después de la revisión | — |
| `lib/features/onboarding/presentation/widgets/capture_frame.dart` (crear) | Marco de captura | `Visor` |
| `lib/features/onboarding/presentation/widgets/address_confirmed_card.dart` (crear) | Domicilio confirmado | `DomicilioConfirmado` |
| `lib/features/onboarding/presentation/screens/*` (modificar) | Las pantallas del camino | `pn-nueva` |
| `lib/features/onboarding/presentation/screens/file_opening_screen.dart` (borrar) | Sus estados pasan a la espera del expediente | — |
| `lib/features/notifications/presentation/screens/notification_setup_screen.dart` (modificar) | Consentimiento | `notif-consent` |
| `lib/core/router/onboarding_routes.dart` (modificar) | Pasos, orden y destinos del camino | — |

`OnboardingScaffold`, `OnboardingHeader`, `AddressReviewScreen`, `_AddressDoneScreen`,
`StepResultScreen` y la vista de hoy de cada pantalla compartida siguen en uso en «Ya tengo
usuario». Se borran en la fase 3, no en esta.

---

### Task 1: Piezas del kit para esta fase

**Files:**
- Create: `lib/core/widgets/list_row.dart`, `status_tag.dart`, `read_only_value.dart`,
  `credential_card.dart`, `achievement_list.dart`
- Modify: `lib/core/widgets/verified_seal.dart`, `password_rules_checklist.dart`,
  `catalog_select_field.dart`
- Test: `test/core/widgets/list_row_test.dart`, `credential_card_test.dart`,
  `password_rules_checklist_test.dart`, `catalog_select_field_test.dart` (crear los que falten)

**Interfaces:**
- Consumes: `showAppBottomSheet`, `VerifiedSeal`, `AppIcon` y los tokens de la fase 1.
- Produces:
  - `enum IconTone { brand, success, warning, error, neutral }`, con los pares de
    `PiezaIcono` (`kit.tsx:858-862`): `marca-50`/`marca-700`, `verde-50`/`verde-700`,
    `warningSurface`/`warningIcon`, `rojo-50`/`rojo-600` y `neutro-100`/`neutro-600`.
  - `IconTile({required AppIconData icon, IconTone tone = IconTone.brand, double size = 40})`:
    radio 12 y el ícono a la mitad del tamaño.
  - `ListRow({required String title, AppIconData? icon, IconTone? tone, String? description, Widget? trailing, VoidCallback? onTap, bool bordered = true})`
    (`kit.tsx:864-881`):
    - padding de 16 × 14, separación de 12;
    - título de 15 en peso 600 y descripción de 13 en `neutro-500`;
    - con `onTap` y sin `trailing`, `chevron-right` de 18 en `neutro-400`;
    - con `bordered`, tarjeta blanca de radio 16 con borde;
    - semántica de botón solo con `onTap`.
  - `GroupedList({required List<ListRow> rows})`: una tarjeta con las filas sin borde y
    separadores de 1 px en `neutro-100`. Las filas que recibe se dibujan con `bordered: false`.
  - `enum StatusTone { info, success, warning, error, neutral }` y
    `StatusTag({required String label, StatusTone tone = StatusTone.info, bool dot = true})`:
    alto 24, radio completo, texto de 12 en peso 600 y los colores de `ETIQUETA`
    (`kit.tsx:438-449`).
  - `VerifiedText({required String title, String? message, bool centered = true})`: título de 20
    en negrita `verde-700` y mensaje de 14 en `neutro-500`, con
    `Semantics(liveRegion: true)`. Va en `verified_seal.dart`, junto al sello.
  - `ReadOnlyValue({required String label, required String value, bool emphasized = false})`:
    etiqueta de 13 en `neutro-500` y el valor de 15 en peso 600, o de 22 en negrita con
    `emphasized`. El valor no se parte.
  - `CredentialCard({required String value, String label = 'Su usuario para ingresar', String note = 'Úselo con su clave cada vez que ingrese'})`
    (`kit.tsx:803-824`):
    - fondo `marca-50`, borde de 1,5 px en el token de `#C9D3F0` que creó la fase 1 y radio 20;
    - un círculo de 36 en `marca-900` con `id-card` blanco de 18;
    - el botón «Copiar» escribe `value` en el portapapeles y muestra «Copiado» con `check` durante
      2 s. Por debajo de 380 de ancho queda solo el ícono, con semántica «Copiar» o «Copiado»;
    - el valor va en negrita, en una sola línea, y se achica en vez de partirse (`FittedBox`).
  - `AchievementList({required List<String> items})`: tarjeta con una fila por logro,
    `circle-check` de 18 en `verde-700` y texto de 15.
  - `PasswordRulesChecklist`: parámetro nuevo `String? confirmation`. Con él, la última fila es
    «Las dos claves coinciden» y se cumple con `password.isNotEmpty && password == confirmation`.
    Cada fila: `circle-check` de 16, en `verde-700` si se cumple y en `neutro-300` si no, con texto
    de 13 (`neutro-900` o `neutro-500`). Si la fase 1 ya le dio este aspecto, solo se agrega el
    parámetro.
  - `CatalogSelectField`: misma API. Pasa a ser el `Selector` del kit (`kit.tsx:198-232`): un campo
    de 44 con el valor (o el marcador en `neutro-400`) y `chevron-down` de 18. Al tocarlo abre
    `showAppBottomSheet` con el título igual a la etiqueta; con más de 8 opciones, un buscador
    «Buscar» arriba. Cada fila mide al menos 48, con `check` de 18 en la elegida. Sin resultados
    dice «Sin resultados». La carga, el error y «Reintentar» de hoy se conservan. Se deja de usar
    `DropdownButton`.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('ListRow with onTap shows chevron and calls back; without onTap has no button semantics')`.
- `testWidgets('GroupedList draws rows without border and with separators')`.
- `testWidgets('CredentialCard copies the value and shows "Copiado" for 2 s')`: mockear
  `SystemChannels.platform` para `Clipboard.setData`, verificar el texto copiado y que «Copiado»
  desaparece después de `pump(Duration(seconds: 2))`.
- `testWidgets('CredentialCard at 320px shows only the copy icon and keeps the value on one line')`.
- `testWidgets('checklist with confirmation adds "Las dos claves coinciden"')`: con `'abc12345'` y
  `'abc12345'` la fila se cumple; con `''` y `''` no.
- `testWidgets('select field opens a sheet, filters with "Buscar" when there are more than 8 options and returns the choice')`.
- `testWidgets('select field shows "Sin resultados" when the search matches nothing')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/`
Expected: FAIL (`ListRow` y `CredentialCard` no existen; el selector abre un menú desplegable).

- [ ] **Step 3: Implement**

Seguir los estilos citados. `GroupedList` y `ListRow` comparten el color del separador con
`AppColors`.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y «No issues found!». Los tests del domicilio que abrían el menú desplegable se
corrigen aquí, para tocar la fila de la hoja.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 list row, tag, credential card, achievements and sheet selector"`

---

### Task 2: Las escrituras reales pasan a después de la revisión

**Files:**
- Create: `lib/features/onboarding/domain/entities/new_account_file.dart`
- Modify: `lib/features/onboarding/presentation/onboarding_notifier.dart`,
  `lib/features/onboarding/domain/entities/onboarding_data.dart`
- Test: `test/features/onboarding/presentation/registration_notifier_test.dart`,
  `test/features/onboarding/domain/onboarding_data_test.dart`

**Interfaces:**
- Consumes: `Onboarding.openPreregistration`, `submitAddress` y `closeRegistration` de hoy, que ya
  son idempotentes (`preregistrationId`, `addressConfirmed`, `obligationDeclared`, `assignedRif`).
- Produces:
  - En `domain`, Dart puro:
    ```dart
    sealed class NewAccountFileOutcome { const NewAccountFileOutcome(); }
    final class NewAccountFileEmailTaken extends NewAccountFileOutcome {}
    final class NewAccountFileAlreadyRegistered extends NewAccountFileOutcome {}
    final class NewAccountFileFailed extends NewAccountFileOutcome {
      const NewAccountFileFailed(this.failure);
      final Failure failure;
    }
    final class NewAccountFileClosing extends NewAccountFileOutcome {
      const NewAccountFileClosing(this.closing);
      final ClosingOutcome closing;
    }
    ```
    `NewAccountFileFailed` cubre el fallo al abrir y el fallo al mandar el domicilio.
  - `void Onboarding.setApplicant(NewTaxpayerApplicant applicant)`: guarda el solicitante y pone su
    nombre en la identidad, sin llamar a nada. Es la primera mitad de `openPreregistration`, que la
    pasa a usar.
  - `Future<NewAccountFileOutcome> Onboarding.createNewAccountFile(NewTaxpayerApplicant applicant)`,
    en este orden y cortando en el primer desenlace que no sea éxito:
    1. `openPreregistration(applicant)`: `FileOpening.emailTaken` → `NewAccountFileEmailTaken`;
       `alreadyRegistered` → `NewAccountFileAlreadyRegistered`; `Error` → `NewAccountFileFailed`;
    2. `submitAddress()`: `Error` → `NewAccountFileFailed`;
    3. `closeRegistration()` → `NewAccountFileClosing(outcome)`.
  - `bool OnboardingData.newFileStarted`: `true` con `preregistrationId != null`. Desde ahí el
    correo, el teléfono y el domicilio ya están en el expediente y la revisión no los deja
    corregir.
- `submitAddress` y `closeRegistration` no cambian. `openPreregistration` sigue existiendo, pero
  en «soy nuevo» ya no la llama ninguna pantalla directamente.

- [ ] **Step 1: Write the failing tests**

Con los repositorios mockeados (mocktail), igual que los tests de hoy:
- `test('createNewAccountFile opens, sends the address, declares ISLR and closes in that order')`:
  `verifyInOrder` sobre `openNaturalPersonFile`, `addFiscalAddress`, `declareObligation`,
  `completeness` y `closeNatural`. El desenlace es `NewAccountFileClosing(ClosedWithRif(...))`.
- `test('email taken stops before the address and leaves newFileStarted false')`.
- `test('retry after a failed close does not reopen, resend the address or redeclare')`: el primer
  intento termina en `ClosingFailed`; el segundo llama solo a `completeness` y `closeNatural`.
- `test('address failure returns NewAccountFileFailed and the retry resends only the address')`.
- `test('setApplicant writes nothing and puts the confirmed name in the identity')`.
- `test('newFileStarted is true only with a preregistration id')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/registration_notifier_test.dart test/features/onboarding/domain/onboarding_data_test.dart`
Expected: FAIL (`createNewAccountFile` no existe).

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues. El router todavía no lo usa: los tests del flujo de hoy siguen pasando.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): defer new-person file writes until review"`

---

### Task 3: Paso 1, la cédula

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/id_number_screen.dart`,
  `identity_check_screen.dart`, `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/new_account_screens_test.dart`,
  `identity_check_screen_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `ProcessStep`, `DocumentNumberField`, `CaptchaField`,
  `AppButton.primary(showArrow:)`, `InfoBanner.error`, `showAppBottomSheet`, `SeniatLoadingView`.
- Produces, en `onboarding_routes.dart`:
  - `const _newAccountProcess = ProcessStep(name: 'Registro de persona natural', step: 1, total: 7);`
  - `ProcessStep? _processFor(GoRouterState state, int newUserStep)`: `_newAccountProcess.at(newUserStep)`
    en «soy nuevo» y `null` en el otro camino. Las tareas 4 a 10 lo usan para cada pantalla.
- `IdNumberScreen` (`ob-cedula-nueva`, `pn-nueva.tsx:12-25`). Siempre es de «soy nuevo», así que
  recibe `required ProcessStep process`:
  - título «¿Cuál es su cédula?» y subtítulo «La validamos con el SAIME.»;
  - `DocumentNumberField(label: 'Cédula de identidad', types: ['V', 'E'], maxLength: 8, helperText: 'Solo números, sin puntos ni guiones.')`;
  - `CaptchaField`, que exige el backend;
  - «Continuar» con flecha, habilitado con 6 dígitos o más y el captcha de 6;
  - `E`: el aviso de hoy, pasado a usted: «Por ahora el registro en línea es solo para cédula
    venezolana (V). Acuda a una oficina del SENIAT.»;
  - `AlreadyRegisteredFeedback` abre la hoja «Usted ya tiene cuenta» (anexo B, punto 2), con el
    texto «Esta cédula ya tiene RIF. Ingrese con su usuario y su clave.» y «Ingresar» con flecha,
    que llama a `onGoToLogin`.
- `IdentityCheckScreen`, con `ProcessStep? process`. Con él y con `autoSubmit`, se muestra
  `SeniatLoadingView(title: 'Un momento…', message: 'Estamos retomando su trámite.')` en lugar de la
  pantalla de hoy. Solo si el captcha reservado no sirve, aparece el formulario v3: título
  «Verifique su identidad», `CaptchaField` y «Continuar». Los textos de error pasan a usted.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('id number step shows "Paso 1 de 7", the v3 copy and the captcha')`.
- `testWidgets('continue enables with 6 digits and a 6-char captcha')`: con `123456` habilitado; con
  `12345` no.
- `testWidgets('already registered opens "Usted ya tiene cuenta" and "Ingresar" calls onGoToLogin')`.
- `testWidgets('E shows the foreigner banner without calling onSubmit twice')`.
- `testWidgets('identity check with reserved captcha shows the loader, not the form')`. Avanzar con
  `pump` a pasos fijos: hay un spinner.
- `testWidgets('320px textScale 1.6 no overflow')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/new_account_screens_test.dart test/features/onboarding/presentation/identity_check_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the screens and pass `_processFor(state, 1)` from the router**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 id number step"`

---

### Task 4: Paso 1, la prueba de vida

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/liveness_screens.dart`,
  `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/liveness_integration_test.dart`,
  `onboarding_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `InfoBanner.info`, `OutcomeView`, `VerifiedSeal`, `VerifiedText`,
  `AppBackButton(tone: dark, close: true)` y `_processFor`.
- `LivenessConsentScreen` (`ob-saime-info`, `pasos.tsx:76-89`), con `ProcessStep? process`:
  - título «Validemos que es usted» y subtítulo «Una prueba rápida con la cámara frontal.»;
  - tres pasos numerados en círculos de 26 (`marca-50`/`marca-900`, número de 12 en peso 600) con
    texto de 16: «Busque un lugar con buena luz», «Quítese lentes oscuros y gorra» y «Mire al frente
    y siga las indicaciones»;
  - `InfoBanner.info(message: 'La imagen va directo al SAIME. El SENIAT no la guarda.')`;
  - «Empezar» con `camera` y flecha. El permiso de la cámara se pide al tocar, como hoy.
- `LivenessCaptureScreen` (`ob-saime-prueba`), con `ProcessStep? process`. La cámara la dibuja el
  SDK de BCS a pantalla completa: eso no cambia y va al listado. Lo que dibuja Flutter, antes y
  después del SDK, pasa a la vista v3 (`pasos.tsx:90-119`):
  - fondo `neutro-50` y «Paso 1 de 7» de 12 en peso 600, `marca-700`;
  - un visor `neutro-900` con proporción 382/500, radio 28, el óvalo y la cruz para cerrar arriba a
    la izquierda;
  - debajo, el estado de hoy en una línea de 20 en negrita y otra de 14 («Preparando la
    verificación», etc., pasados a usted);
  - **éxito en el lugar:** con `LivenessOutcome.success`, el óvalo pasa a verde, `VerifiedSeal(size: 88)`
    encima y `VerifiedText(title: 'Identidad validada', message: 'Su rostro coincide con su cédula.')`.
    A los 2 s llama a `onOutcome(success)`. Esto aplica a los dos caminos: el `ob-ex` del
    prototipo usa el mismo paso.
  - `setColors` del SDK pasa a `AppColors.processHeader` y blanco.
- Resultado (`ob-saime-result`, `pn-nueva.tsx:36-48`), **solo para fallas**. En «soy nuevo» lo
  dibuja `ProcessScaffold.at(process, title: null)` con `OutcomeView`:

  | Desenlace | Tono | Título | Mensaje |
  |---|---|---|---|
  | `unavailable` | `pending` | «El SAIME no responde» | «Su avance quedó guardado. Intente de nuevo en unos minutos.» |
  | `failed` | `error` | «No pudimos validarle» | «La foto no coincide con su cédula. Puede intentarlo otra vez o pedir ayuda.» |

  Tiene «Intentar de nuevo» con flecha, que vuelve a la captura con `pushReplacement` como hoy.
  «Validación asistida» se agrega en la fase 10, cuando exista `cita-asistida`.
- Router: el éxito va directo a `identityCheckAfterLivenessPath` con `go`, en los dos caminos. La
  rama de éxito de `_livenessResultScreen` se borra.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('consent shows the three numbered tips and the SAIME note')`.
- `testWidgets('success shows "Identidad validada" in place and calls onOutcome after 2 s')`:
  `onOutcome` no se llama a los 1,9 s y sí a los 2,1 s.
- `testWidgets('leaving during the 2 s success does not call onOutcome')`: desmontar antes y
  verificar que el `Timer` se canceló.
- `testWidgets('unavailable shows "El SAIME no responde" with pending tone')` y
  `testWidgets('failed shows "No pudimos validarle"; "Intentar de nuevo" returns to capture')`.
- Los tests de `liveness_integration_test.dart` que esperaban la pantalla «Identidad validada» de
  `StepResultScreen` pasan a esperar el sello en la captura y la llegada a «Verificar identidad».

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/liveness_integration_test.dart test/features/onboarding/presentation/onboarding_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 liveness check with in-place success"`

---

### Task 5: Pasos 2 y 3, correo, teléfono y «Confirme sus datos»

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
  (`ContactInputScreen` y `OtpVerificationScreen`), `personal_data_screen.dart`,
  `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/contact_screens_test.dart`,
  `personal_data_screen_test.dart`, `new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `AppTextField`, `OtpField(success:)`, `VerifiedSeal`,
  `VerifiedText`, `AppTextLink`, `ReadOnlyValue`, `Onboarding.setApplicant` (tarea 2) y
  `_processFor`.
- `ContactChannel` gana los textos v3 (`pasos.tsx:17-66`):

  | Campo | Correo | Teléfono |
  |---|---|---|
  | Título del dato | «¿Cuál es su correo?» | «¿Cuál es su teléfono?» |
  | Subtítulo | «Le enviaremos un código para confirmarlo.» | «Le enviaremos un SMS con un código.» |
  | Etiqueta | «Correo personal» | «Teléfono celular» |
  | Ayuda | — | «Debe estar a su nombre.» |
  | Botón | «Enviar código» | «Enviar SMS» |
  | Verificado | «Correo verificado» | «Teléfono verificado» |
  | Cambiar | «Cambiar correo» | «Cambiar teléfono» |

  Los textos de hoy se conservan para la vista sin `process`.
- `ContactInputScreen`, con `ProcessStep? process`: un solo campo con ícono (`mail` o `phone`), la
  máscara `0414 123 4567` en el teléfono y el botón con flecha. La consulta de disponibilidad de hoy
  sigue al salir del campo y su error va bajo el campo.
- `OtpVerificationScreen` con `process` (ya existe; se completa):
  - título «Ingrese el código» y subtítulo «Lo enviamos a {destino enmascarado}.»;
  - el error bajo las casillas: «Código incorrecto. Verifíquelo e intente de nuevo.», con `x` de
    14;
  - al aceptar: casillas en verde, `VerifiedSeal`, `VerifiedText(title: <Verificado>, message: <dato>)`
    y, a los 1,9 s, `onVerified`. Sin el «Continuar» extra ni el `InfoBanner.success` de hoy en
    esta vista;
  - debajo, una fila con «¿No le llegó? Reenviar» (con la espera de 60 s de hoy) y «Cambiar
    correo» o «Cambiar teléfono», y «Verificar» con flecha, habilitado con 6 dígitos;
  - la flecha vuelve al dato.
- `PersonalDataScreen` («Confirme sus datos», paso 3), con `ProcessStep? process`:
  - los datos que el SAIME sí informó van como `ReadOnlyValue`, con la etiqueta «Validado por el
    SAIME»;
  - lo que falta, con `AppTextField`, el selector de la tarea 1 y el calendario de hoy;
  - el botón pasa a ser «Continuar» con flecha. Llama a `onContinue(NewTaxpayerApplicant)` y **no
    abre el expediente**;
  - se quitan `onSubmit`, `onOpened`, `onChangeEmail` y `onGoToLogin`, que pasan a la espera del
    expediente (tarea 8);
  - los textos de hoy pasan a usted.
- Router, en «soy nuevo»:
  - correo y su código: `_processFor(state, 2)`; teléfono y su código: `_processFor(state, 3)`;
  - después del teléfono: «Confirme sus datos» si `_readinessOf` es `MissingSaimeData`, y si no, la
    foto de la cédula (tarea 6). Lo mismo al salir de «Confirme sus datos»;
  - `_returnToFile` y `_returnToPersonalData` se borran, con sus ramas;
  - con `returnTo=review`, al verificar se vuelve a la revisión, como hoy.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('email step v3: "¿Cuál es su correo?" and "Enviar código" with arrow')`.
- `testWidgets('phone field masks 04141234567 as "0414 123 4567"')`.
- `testWidgets('accepted code shows the seal and "Correo verificado", then calls onVerified at 1.9 s')`.
- `testWidgets('wrong code shows "Código incorrecto. Verifíquelo e intente de nuevo." under the boxes')`.
- `testWidgets('personal data continue calls onContinue and never opens a file')`.
- `testWidgets('new user after phone goes to the id photo step')` y
  `testWidgets('with returnTo=review the email code returns to review')`, con la pila real del
  router (la trampa de `go` y la pila).

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/contact_screens_test.dart test/features/onboarding/presentation/personal_data_screen_test.dart test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues. Los tests de «ya tengo usuario» que miran la vista de hoy siguen
pasando, porque ese camino no pasa `process`.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 contact steps and personal data without opening the file"`

---

### Task 6: Pasos 4 y 5, las fotos

**Files:**
- Create: `lib/features/onboarding/presentation/widgets/capture_frame.dart`
- Modify: `lib/features/onboarding/presentation/screens/id_document_screen.dart`,
  `face_photo_screen.dart`, `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/onboarding_screens_test.dart`,
  `new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `StatusTag(tone: neutral)`, `AppCheckbox`, `VerifiedSeal`,
  `VerifiedText`, las capturas de hoy (`IdDocumentCaptureScreen`, `FacePhotoCaptureScreen`) y la
  galería de hoy (`onAttached`).
- Produces:
  - `enum CaptureStage { ready, reviewing, done }`.
  - `CaptureFrame({required CaptureStage stage, required double height, required Widget child})`
    (`Visor`, `pasos.tsx:147-156`):
    - en `ready`, borde punteado de 1,5 px `marca-500` sobre `marca-50`;
    - en `reviewing`, un barrido que baja;
    - en `done`, borde sólido `verde-700` sobre `verde-50` y `VerifiedSeal(size: 80)` encima.
- La revisión es simulada: al recibir la foto (cámara o galería), `reviewing` durante 1,5 s (1,4 s en
  el rostro), después `done` con `HapticFeedback.lightImpact`, y a los 1,8 s el callback de avance
  de cada pantalla (`onContinue` en la cédula, `onConfirm` en el rostro). Con la foto ya guardada,
  la pantalla abre en `done`, sin avanzar sola.
- `IdDocumentScreen` (`ob-foto-cedula-nueva`, `pasos.tsx:123-144`), con `ProcessStep? process`:
  - título «Foto de su cédula» y subtítulo «Solo el frente, completa y nítida.»;
  - `CaptureFrame(height: 176)` con `id-card` de 56 y «Encuadre su cédula aquí» (o «Revisando la
    foto…»);
  - etiquetas «Sin reflejos», «Fondo liso» y «Buena luz»;
  - «Tomar foto» (`camera`), que abre la captura de hoy, y «Subir desde la galería» (outline,
    `upload`);
  - en `done`, `VerifiedText(title: 'Cédula validada', message: 'La foto se lee bien.')`.
- `FacePhotoScreen` (`ob-foto-facial`, `pasos.tsx:159-182`), con `ProcessStep? process`:
  - título «Una foto de su rostro» y subtítulo «Para su expediente. Sin lentes oscuros ni gorra.»;
  - un recuadro de 190 de alto (`marca-50`, o `verde-50` en `done`) con un óvalo blanco de 130 × 150
    de borde punteado y `user` de 56; en `done`, `VerifiedSeal(size: 76)`;
  - `AppCheckbox` marcada de entrada: «Acepto que esta foto se guarde en mi expediente.»;
  - «Tomar foto», habilitado solo con la casilla marcada;
  - en `done`, `VerifiedText(title: 'Foto guardada', message: 'Ya está en su expediente.')`.
- Router: la cédula es el paso 4 y el rostro, el 5. La foto de la cédula sigue con el rostro, y el
  rostro con el domicilio. Con `returnTo=review`, las dos vuelven a la revisión. Las fotos quedan en
  `OnboardingData.idDocument` y `facePhoto`, como hoy, y no viajan al backend.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('id photo: attaching a photo reviews 1.5 s, shows "Cédula validada" and continues at 1.8 s')`.
- `testWidgets('id photo already taken opens done and does not advance by itself')`.
- `testWidgets('face photo: unchecking the consent disables "Tomar foto"')`.
- `testWidgets('face photo with returnTo=review returns to review')`.
- `testWidgets('id photo step 4 of 7 and face step 5 of 7 in the new path')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_screens_test.dart test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 id and face photo steps"`

---

### Task 7: Paso 6, el domicilio

**Files:**
- Create: `lib/features/onboarding/presentation/widgets/address_confirmed_card.dart`
- Modify: `lib/features/onboarding/presentation/screens/address_form_screen.dart`,
  `lib/core/widgets/fiscal_address_fields.dart` (solo el acomodo),
  `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/onboarding_screens_test.dart`,
  `new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `CatalogSelectField` (tarea 1), `AppTextField`, `VerifiedSeal` y
  `VerifiedText`.
- Produces: `AddressConfirmedCard({required List<String> lines})` (`DomicilioConfirmado`,
  `pasos.tsx:215-228`):
  - una tarjeta `verde-50` con borde de 1,5 px `verde-700` y radio 16;
  - «Domicilio fiscal» de 13 en peso 600, `verde-700`, con `map-pin` de 14, y las líneas de 15;
  - `VerifiedSeal(size: 76)` montado sobre el borde de arriba;
  - debajo, `VerifiedText(title: 'Domicilio confirmado', message: 'Guardamos su domicilio fiscal')`.
- `AddressFormScreen` (`ob-domicilio-nuevo`, `pasos.tsx:189-212`), con `ProcessStep? process`:
  - título «¿Dónde vive?» y subtítulo «Será su domicilio fiscal.»;
  - **los campos reales de hoy** (los 14 de `FiscalAddress`, que exige `RN-DIR-04`), no los 6 del
    diseño. Va al listado;
  - el acomodo del diseño: estado, municipio, parroquia y la zona postal en una grilla de dos
    columnas (una sola columna por debajo de 360 de ancho); el resto, uno por fila;
  - «Continuar» con flecha, habilitado con `hasRequiredFields`. Al tocarlo llama a
    `onReview(address)`.
  - Parámetro nuevo `VoidCallback? onConfirmed`. Con `process`, la pantalla confirma en el lugar:
    arriba aparece
    `AddressConfirmedCard(lines: [<vía y edificación>, <parroquia, municipio, estado y código postal>])`,
    el formulario baja al 35 % de opacidad y deja de responder, y a los 1,8 s llama a
    `onConfirmed`.
- Router, en «soy nuevo»: `onReview` hace `setAddress` y **no** manda nada (tarea 2).
  `onConfirmed` va a la revisión, o vuelve a ella con `returnTo=review`. La revisión, la firma y la
  constancia del domicilio (`addressReview` y `addressDone`) dejan de usarse en este camino: se
  borran sus ramas de «soy nuevo», incluido `_AddressDoneScreenState._close`.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('address v3: "¿Dónde vive?", grid of four selectors and continue disabled until required fields')`.
- `testWidgets('continue shows "Domicilio confirmado" in place and calls onConfirmed at 1.8 s')`.
- `testWidgets('the form is not tappable while confirmed')`.
- `testWidgets('new user address does not call addFiscalAddress')`: con el repositorio de
  registro mockeado, `verifyNever`.
- `testWidgets('320px textScale 1.6: selectors fall to one column, no overflow')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_screens_test.dart test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 fiscal address step with in-place confirmation"`

---

### Task 8: Paso 7, la revisión y la espera del expediente

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/information_review_screen.dart`,
  `registration_closing_screen.dart`, `lib/core/router/onboarding_routes.dart`
- Delete: `lib/features/onboarding/presentation/screens/file_opening_screen.dart` y la ruta
  `OnboardingRoutes.fileOpening`
- Test: `test/features/onboarding/presentation/registration_closing_screen_test.dart` (absorbe los
  casos de `file_opening_screen_test.dart`, que se borra), `new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `ListRow`, `SeniatLoadingView`, `OutcomeView`, `InfoBanner.error`,
  `Onboarding.createNewAccountFile`, `NewAccountFileOutcome`, `OnboardingData.newFileStarted`
  (tarea 2) y `NewFileReadiness`.
- `InformationReviewScreen` (`ob-revision-nueva`, `pn-nueva.tsx:50-64`), con
  `ProcessStep? process`. Con él:
  - título «Revise sus datos» y subtítulo «Toque cualquiera para corregirlo.»;
  - una columna de `ListRow` con separación de 8:

    | Ícono | Título | Descripción | Al tocar |
    |---|---|---|---|
    | `id-card` | nombre real | «{cédula con puntos}, validada con el SAIME» | nada |
    | `mail` | «Correo» | el correo | `onEditEmail` |
    | `phone` | «Teléfono» | el teléfono en `0414 123 4567` | `onEditPhone` |
    | `file-text` | «Cédula y rostro» | «2 fotos guardadas» | `onEditPhotos` |
    | `map-pin` | «Domicilio fiscal» | `address.oneLine` | `onEditAddress` |

  - con `data.newFileStarted`, correo, teléfono y domicilio no se pueden tocar (Review Focus 2);
  - `String? error` opcional, que se dibuja como `InfoBanner.error` arriba de las filas;
  - «Todo está correcto» con flecha llama a `onContinue`.
  - Parámetros nuevos: `onEditEmail`, `onEditPhone`, `onEditPhotos` y `String? error`. Los de hoy
    (`onEditContacts`, `onEditSecurity`) siguen para la vista sin `process`.
- `RegistrationClosingScreen`: es la espera del expediente, un paso que el diseño no tiene. Recibe
  `required ProcessStep process`, `required Future<NewAccountFileOutcome> Function() onCreate`,
  `required VoidCallback onCreated`, `required VoidCallback onChangeEmail`,
  `required VoidCallback onGoToLogin` y `required VoidCallback onExit`. Además, el bloqueo que
  viene de `NewFileReadiness` (`ForeignerNotSupported`, `BornBeforeMinimum` o `MissingSaimeData`)
  entra como `NewFileReadiness readiness`: si no es `FileReady`, no se llama a `onCreate`.
  - Mientras espera: `SeniatLoadingView(title: 'Creando su cuenta…', message: 'Puede tardar hasta 30 segundos. No cierre la app.')`,
    sin flecha y con `PopScope(canPop: false)`.
  - Con `ClosedWithRif`, `onCreated`.
  - Cualquier otro desenlace se muestra en la misma pantalla con `OutcomeView` y flecha (vuelve a
    la revisión). Los textos son los de hoy de `FileOpeningScreen` y `closingFailureMessage`,
    pasados a usted:

    | Desenlace | Tono y título | Acción principal |
    |---|---|---|
    | `NewAccountFileEmailTaken` | error, «Correo en uso» | «Cambiar correo» → `onChangeEmail` |
    | `NewAccountFileAlreadyRegistered` | info, «Ya está inscrito en el RIF» | «Ingresar» → `onGoToLogin` |
    | `NewAccountFileFailed` y `ClosingFailed` | error, «No pudimos crear su cuenta» | «Reintentar» |
    | `ClosingIncomplete` | pending, con la lista de reglas | «Reintentar» |
    | `ClosingNeedsOfficer` | info, «Acuda a una oficina del SENIAT» | «Salir» → `onExit` |
    | `ClosingTimedOut` | pending, «Pudo haberse completado» | «Reintentar» |
    | bloqueos de `readiness` | los de hoy | «Salir» → `onExit` |

    «Reintentar» vuelve a llamar a `onCreate`, que no repite lo ya hecho (tarea 2). Cada desenlace
    que no es un bloqueo ofrece también «Salir» (ghost).
- Router, en «soy nuevo»:
  - revisión con `_processFor(state, 7)`. Las ediciones van con `returnTo=review`: el correo, el
    teléfono, la foto de la cédula (que sigue con el rostro) y el domicilio;
  - «Todo está correcto» abre la espera con `push`. `onCreate` lee el solicitante de
    `_readinessOf(ref)` y llama a `createNewAccountFile`;
  - `onCreated` va a la clave con `go`, y `onChangeEmail` va al correo con `returnTo=review` y
    `retryPath`, para que la espera vuelva a empezar al regresar;
  - `onGoToLogin` va con `go` al login de «ya tengo usuario», como hoy;
  - `onExit` es `_leaveNewUserFlow`.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('review shows the five rows; identity is not tappable')`.
- `testWidgets('review after newFileStarted locks email, phone and address but not photos')`.
- `testWidgets('closing shows the loader and ignores system back')`: `handlePopRoute` no saca de la
  pantalla. Avanzar con `pump` a pasos fijos.
- `testWidgets('email taken: "Cambiar correo" → code → review → "Todo está correcto" retries without a second file')`,
  con la pila real del router y los repositorios mockeados (Review Focus 1).
- `testWidgets('closing failed then retry calls only completeness and close')` (Review Focus 2).
- `testWidgets('ClosedWithRif goes to credentials with go; back does not return to the loader')`.
- `testWidgets('foreigner readiness never calls onCreate and offers "Salir"')`.
- Los casos de `file_opening_screen_test.dart` que siguen valiendo pasan aquí, ajustados a la
  pantalla nueva. Después se borra ese archivo.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/registration_closing_screen_test.dart test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement, wire the router and delete `FileOpeningScreen` and its route**

Run after deleting: `grep -rn "FileOpeningScreen\|fileOpening\b" lib test`
Expected: sin resultados.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 review and single file wait after review"`

---

### Task 9: Paso 7, la clave y el inicio de sesión

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/create_credentials_screen.dart`,
  `onboarding_login_screen.dart` (`OnboardingFlowLogin`), `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold.at`, `AppTextField` y `AppTextField.password` (ícono `lock`),
  `PasswordRulesChecklist.portal(confirmation:)` (tarea 1), `CaptchaField`, `ReadOnlyValue`,
  `VerifiedSeal`, `VerifiedText` y `_createAccount` de hoy.
- `CreateCredentialsScreen` (`ob-credenciales-nueva`, `pasos.tsx:253-273`). Siempre es de «soy
  nuevo»: recibe `required ProcessStep process`. Orden:
  1. título «Cree su clave» y subtítulo «Con su usuario y esta clave ingresará a la app.». El
     diseño dice «su RIF», que todavía no sirve para ingresar;
  2. «Nombre de usuario», con el mínimo de hoy (lo exige `signup`);
  3. «Clave», con el marcador «Escriba su clave», y «Repita la clave», con «Escríbala otra vez»;
  4. `PasswordRulesChecklist.portal(password:, confirmation:)`;
  5. «Pregunta de seguridad» y «Respuesta», que exige `signup`;
  6. `CaptchaField`;
  7. «Crear mi cuenta» con flecha, habilitado cuando se cumplen las reglas, coinciden las claves y
     están el usuario, la pregunta, la respuesta y el captcha.
  - El correo principal y el alternativo **no se muestran**. `NewAccountForm.alternativeEmail`
    lleva el principal.
  - Al crear, en el lugar: `VerifiedSeal(size: 88)` y
    `VerifiedText(title: 'Clave guardada', message: 'Ahora inicie sesión con su usuario.')`. A los
    1,8 s, `onCreated`. El texto del diseño («Le enviamos un aviso de seguridad a su correo.») no se
    usa, porque nadie confirmó que `signup` mande ese correo.
  - «Ya tengo usuario: iniciar sesión» pasa a ser un `AppTextLink`: «¿Ya tiene usuario? Inicie
    sesión».
  - `PopScope(canPop: false)` como hoy: sin flecha.
- `OnboardingFlowLogin`, con `ProcessStep? process`. Es el login después del `signup`, que el diseño
  no tiene:
  - título «Inicie sesión» y subtítulo «Con su usuario y la clave que acaba de crear.»;
  - `ReadOnlyValue(label: 'Su usuario', value: initialUsername, emphasized: true)` en lugar del
    campo, cuando el router lo precarga;
  - «Clave», `CaptchaField` e «Iniciar sesión» con flecha;
  - la flecha y el atrás del sistema siguen con `_leaveAfterSignUp`.
- Router: `_createAccount` ya no navega; devuelve `null` en el éxito, la pantalla muestra el sello y
  `onCreated` hace `go` al login. Clave y login: `_processFor(state, 7)`.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('credentials v3: order and no email fields')`: los textos de los pasos 1 a 7, en ese
  orden por `dy`; `find.text('Correo alternativo')` no está.
- `testWidgets('"Crear mi cuenta" enables only with rules, matching passwords, username, question, answer and captcha')`.
- `testWidgets('signup sends the primary email as alternative')`: capturar el
  `PortalAccountRequest` del repositorio mockeado.
- `testWidgets('created shows "Clave guardada" and goes to login at 1.8 s')`.
- `testWidgets('signup error stays on the form with the banner and a new captcha')`.
- `testWidgets('flow login shows the created username read-only; back leaves the flow')`.
- `testWidgets('320px textScale 1.6 no overflow')` en las dos pantallas.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/new_account_screens_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(onboarding): v3 password and post-signup login"`

---

### Task 10: Biometría, cuenta creada y notificaciones

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/biometrics_screen.dart`,
  `onboarding_success_screen.dart`,
  `lib/features/notifications/presentation/screens/notification_setup_screen.dart`,
  `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/new_account_screens_test.dart`,
  `test/features/notifications/presentation/notification_setup_screen_test.dart` (crear si no
  existe; si existe, modificar)

**Interfaces:**
- Consumes: `TaskTitle(centered: true)`, `AppButton.primary`, `AppButton.ghost`,
  `AppButton.secondary`, `VerifiedSeal`, `VerifiedText`, `OutcomeView`, `CredentialCard`,
  `AchievementList`, `GroupedList`, `ListRow`, `StatusTag` y `ProcessScaffold.at`.
- `BiometricsScreen` (`ob-biometria`, `pasos.tsx:286-324`), con `bool v3 = false` (el router lo
  pone en «soy nuevo»). En v3:
  - sin encabezado, contenido centrado sobre `neutro-50`;
  - un ícono vivo de 120: el círculo `marca-50` respira, dos anillos `marca-500` al 15 % se
    expanden y la huella de 56 se dibuja. Queda quieto con `disableAnimations`;
  - `TaskTitle(centered: true, title: 'Ingrese con su huella o su rostro', subtitle: 'Es más rápido y seguro. Puede cambiarlo cuando quiera en Perfil.')`;
  - «Activar» llama a la biometría real del sistema (`biometricServiceProvider.authenticate`, con la
    razón «Confirme su identidad para activar el acceso biométrico»). El aviso biométrico del
    prototipo lo pone el sistema;
  - con éxito, `VerifiedSeal(size: 120)` y
    `VerifiedText(title: 'Biometría activada', message: 'Desde ahora puede ingresar sin escribir su clave.')`,
    y a los 1,6 s `onFinished(true)`;
  - «Ahora no» (ghost) llama a `onFinished(false)`;
  - el error del sistema se muestra en `InfoBanner.error`, pasado a usted;
  - si `availability()` dice que el teléfono no tiene biometría, llama a `onFinished(false)` sin
    dibujar el contenido. El diseño dice «Solo si el teléfono tiene huella o rostro».
- `OnboardingSuccessScreen` (`ob-cuenta-creada`, `pn-nueva.tsx:66-76`), con `ProcessStep? process`
  (el router pasa `_newAccountProcess.completed`):
  - encabezado «Completado» con todos los segmentos en amarillo y sin flecha;
    `PopScope(canPop: false)`;
  - `OutcomeView(centered: true, title: 'Su cuenta está lista', message: '{nombre}, ya puede usar todos los servicios')`,
    con el nombre real;
  - `CredentialCard(value: data.accountUsername)`. Es el usuario elegido, hasta el ingreso con RIF.
    Si `accountUsername` es `null` (se entró directo a la ruta), la tarjeta no se dibuja;
  - `AchievementList(items: ['Identidad validada', 'Contactos verificados', 'Expediente actualizado', 'Domicilio confirmado', 'Seguridad configurada'])`;
  - pie fijo con «Ir al inicio» con flecha, que llama a `onGoHome`;
  - `HapticFeedback.mediumImpact` al aparecer;
  - sin la línea «Todos los datos mostrados son demostrativos».
- `NotificationSetupScreen` (`notif-consent`, `perfil-datos.tsx:269-299`):
  - un círculo de 88 en `marca-50` con `bell` de 40 en `marca-900`;
  - `TaskTitle(centered: true, title: 'Manténgase al día', subtitle: 'Active las notificaciones para recibir lo que más le importa. Puede cambiarlas cuando quiera.')`;
  - `GroupedList` con las seis filas de `CONSENTIMIENTO`, con sus íconos (`triangle-alert`,
    `shield`, `file-text`, `book-open`, `chart-column`, `message-circle`). Las dos primeras llevan
    `StatusTag(label: 'Recomendado', dot: false)`;
  - «Rechazarlas no bloquea ninguna función. Puede cambiarlo en Mi perfil.», de 13 en
    `neutro-500`, centrado;
  - «Activar notificaciones» (`bell`), «Configurar qué recibir» (outline) y «Ahora no» (ghost), con
    los callbacks de hoy;
  - aplica a cualquier persona que la vea, no solo a la recién creada: es la misma pantalla. La
    transición «Preparando su inicio, …» llega en la fase 5.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('biometrics v3: "Activar" success shows "Biometría activada" and finishes true at 1.6 s')`,
  con `biometricServiceProvider` sobrescrito.
- `testWidgets('biometrics without hardware finishes false without showing the screen')`.
- `testWidgets('account ready: completed header, real name, username card, five achievements; back does nothing')`.
- `testWidgets('notification consent shows six rows, two "Recomendado", and the three buttons call back')`.
- `testWidgets('320px textScale 1.6 no overflow')` en las tres.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/new_account_screens_test.dart test/features/notifications/`
Expected: FAIL.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Verify the whole path in the simulator**

Run: `make run-dev`. Recorrer «Soy nuevo» con una cédula de dev hasta la cuenta creada: cédula,
prueba de vida, correo, teléfono, fotos, domicilio, revisión, espera, clave, login, biometría,
cuenta creada y notificaciones. Tomar capturas con `xcrun simctl io booted screenshot` al lado de
cada `#id` del prototipo a 390 de ancho, con `?quieto=1`.

- [ ] **Step 6: Commit**

`git commit -m "feat(onboarding): v3 biometrics, account ready and notification consent"`

---

### Task 11: Cierre de la fase

- [ ] **Step 1:** `make ci`. Pegar la salida real.
- [ ] **Step 2:** Actualizar `docs/features/onboarding.md`:
  - el orden nuevo de «Soy nuevo» y las escrituras después de la revisión. Reemplaza «"Soy nuevo"
    hasta el RIF» y «"Soy nuevo": el expediente se abre con los datos de SAIME» donde ya no aplican;
  - las fotos simuladas con cámara real;
  - la clave con los campos de `signup`;
  - la cuenta creada con el usuario elegido;
  - el borrado de `FileOpeningScreen`.

  Actualizar también `docs/features/notifications.md` (consentimiento) y `docs/design-system.md`
  (piezas nuevas y su equivalente en el kit).
- [ ] **Step 3:** Agregar a `docs/redesign-v3-backend-gaps.md` la sección «Persona natural nueva
  (fase 2, 2026-11-03)», con estas filas:

  | Qué pide el diseño | Qué hace hoy la app | Qué necesita backend |
  |---|---|---|
  | La cédula sin captcha | Captcha en el paso 1 | Quitar el captcha de `onboarding/session` o pedirlo solo ante riesgo |
  | Prueba de vida dentro de la app, con el óvalo y el sello | La cámara la dibuja el SDK de BCS a pantalla completa. El sello va después | Nada de backend; depende del SDK |
  | «Validación asistida» tras un fallo del SAIME | No está: llega con `cita-asistida` en la fase 10 | El agendamiento de citas |
  | Cédula `E` | Solo `V`; la `E` ve un aviso | Inscripción en línea de extranjeros |
  | Sin «Confirme sus datos» | Aparece cuando el SAIME no trae nombres, fecha y sexo (en dev, siempre) | Que la transacción del SAIME traiga los datos biográficos completos |
  | Fotos de la cédula y del rostro al expediente | Se toman con la cámara, pero no se envían; la revisión es simulada | Un endpoint para adjuntarlas al expediente y validarlas |
  | Domicilio con estado, municipio, parroquia, código postal, calle y edificio | Los 14 campos de `RN-DIR-04` | Aceptar el domicilio corto del diseño, o confirmar que se quedan los 14 |
  | Sin espera entre la revisión y la clave | «Creando su cuenta…», de hasta 30 s (apertura, domicilio, ISLR, completitud y cierre) | Una sola llamada de alta, o un cierre más rápido |
  | La clave sola; «Su usuario es su RIF» | Se piden nombre de usuario, pregunta y respuesta de seguridad y captcha. El correo alternativo viaja igual al principal | Un `signup` con el RIF como usuario, sin pregunta ni captcha, y el alternativo opcional |
  | Clave de 8 a 14 con mayúscula, número y símbolo | Las del padrón: de 8 a 10, minúsculas y números | Unificar las reglas (ya figura en Acceso) |
  | «Le enviamos un aviso de seguridad a su correo» al crear la clave | «Ahora inicie sesión con su usuario.» | Confirmar si `signup` manda ese correo |
  | Sin login después de crear la clave | «Inicie sesión», con el usuario fijo, la clave y otro captcha | Que `signup` devuelva la sesión |
  | «Cuenta creada» con el RIF como usuario | Muestra el usuario elegido | Llega con el ingreso por RIF |

- [ ] **Step 4:** Commit `docs(redesign): new natural person phase notes and backend gaps`.
- [ ] **Step 5:** Revisión independiente de toda la fase, con su informe y las correcciones
  aplicadas.
- [ ] **Step 6:** Parar. Ezequiel recorre el camino en el emulador antes de la fase 3 (persona
  existente).
