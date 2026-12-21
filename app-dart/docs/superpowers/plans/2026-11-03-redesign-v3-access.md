# Rediseño v3, fase de Acceso: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que el primer flujo de la app (abrir, ingresar, recuperar la clave o la información y elegir
qué cuenta crear o activar) se vea y se comporte como el prototipo v3, sin perder ninguna llamada
real.

**Architecture:** las piezas del kit v3 que este flujo necesita entran a `lib/core/widgets`. Donde
ya existe un equivalente se reestiliza en su lugar, conservando la API pública salvo lo indicado;
lo nuevo se crea. Después se rehacen, sobre esas piezas, las pantallas del flujo de acceso. Los
notifiers, repositorios y rutas no cambian. Solo cambia la vista y, en el login, el campo de
usuario.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, flutter_svg (íconos Lucide),
mocktail para los tests.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`. Es la fase 1 de su tabla.
Ezequiel pidió empezar por flujos, así que las piezas del kit se construyen aquí, a medida que este
flujo las usa, y no en una fase 0 aparte.

**Referencia visual:**
- Código del prototipo: `../SeniatApp-03-11/src/app/v3/`.
  - `grupos/acceso.tsx`: las pantallas.
  - `kit.tsx`: las piezas.
  - `pasos.tsx`: `Requisitos`.
  - `../ui/Cargador.tsx` y `../../styles/index.css`: la animación del cargador.
- Publicado: https://app-facturacion-26.vercel.app/#login (y `#forgot`, `#crear-activar`,
  `#crear-pn`, `#crear-pj`, `#splash`).
- Los estados se abren con parámetros: `?estado=bloqueada`, `?paso=codigo`, etc.

## Global Constraints

- Todo color, tamaño de fuente y radio sale de `AppColors`, `AppTypography`, `AppSpacing`,
  `AppRadius` o `AppSizes`. Los valores nuevos del prototipo se agregan primero como token.
  CLAUDE.md §3, interfaz 1.
- Tokens del prototipo: `marca-50 … 950` (#F1F2F9 … #0F1236), `amarillo-500` #FFC60A,
  `rojo-600` #C12037, `rojo-50` #FDF1F3, `verde-700` #1C7A4D, `verde-50` #EEF8F2,
  `neutro-50 … 900` (#F7F7FA … #181A2B). La mayoría ya existe en `app_colors.dart` desde la fase 0:
  verificar antes de agregar.
- Tipografía Georama. Pesos: 400, 500, 600, 700 y 800.
- Textos: los del prototipo, palabra por palabra, con trato de usted. Llevan acentos.
- Íconos: Lucide 0.487 vía `AppIcon`. Si falta uno, agregarlo con `tool/lucide_icons.py`.
- Reglas de la clave: las del endpoint de cada flujo, no las del diseño. «Olvidó su contraseña» usa
  `strong_password_rules.dart`.
- No se muestran pasos de seguridad que el backend no valida. Quedan fuera las preguntas secretas y
  el captcha extra del paso de la clave en «Olvidó su contraseña».
- El captcha (`CodigoSeguridad`) va donde el backend lo exige: login e identificación de las dos
  recuperaciones.
- Toda pantalla aguanta 320 px de ancho con texto al 160 %. El contenido va dentro de un scroll.
- Dartdoc en todo miembro público; comentarios en español sin acentos; líneas de 80 columnas como
  máximo.
- `fvm flutter analyze` con 0 issues y `make test` en verde al cerrar cada tarea.
- No correr `pub upgrade` ni agregar paquetes.

## Review Focus

1. **Login en 320 px con texto al 160 % y teclado abierto.** La tarjeta, el captcha y «Iniciar
   sesión» tienen que poder alcanzarse desplazando, sin desbordes. Test en la tarea 7.
2. **El usuario del portal escrito a mano** (por ejemplo `vgonzalez12345678`) en el campo de
   documento del login. El campo no puede borrar las letras, y se envía tal cual. Test en la
   tarea 7.
3. **«Atrás» del sistema o la flecha dentro de un proceso por pasos.** Vuelve al paso anterior de la
   recuperación, no al login. Test en la tarea 8.
4. **Sin conexión en el login.** Al tocar «Reintentar conexión» vuelve el formulario con el
   documento escrito, y la clave vacía. Test en la tarea 7.
5. **Un captcha vencido o rechazado.** El error se muestra en el campo del captcha y se pide otra
   imagen, sin perder el documento ni la clave. Test en la tarea 7.

---

## Mapa de archivos

| Archivo | Qué es | Pieza del prototipo |
|---|---|---|
| `lib/core/theme/app_colors.dart` | Tokens nuevos | `theme.css`, colores literales de `acceso.tsx` y `kit.tsx` |
| `lib/core/widgets/app_button.dart` (modificar) | Botón | `Boton` |
| `lib/core/widgets/app_text_field.dart` (modificar) | Campo | `Campo` |
| `lib/core/widgets/app_checkbox.dart` (modificar) | Casilla | `Casilla` |
| `lib/core/widgets/app_text_link.dart` (modificar) | Enlace | `Enlace` |
| `lib/core/widgets/info_banner.dart` (modificar) | Alerta en línea | `Alerta` |
| `lib/core/widgets/otp_field.dart` (modificar) | Código de 6 dígitos | `CodigoVerificacion` |
| `lib/core/captcha/captcha_field.dart` (modificar) | Captcha en una línea | `CodigoSeguridad` |
| `lib/core/widgets/app_bottom_sheet.dart` (crear) | Hoja inferior | `HojaInferior` |
| `lib/core/widgets/document_number_field.dart` (crear) | Letra + número | `CampoDocumento` / `CampoRif` |
| `lib/core/widgets/choice_radio_card.dart` (crear) | Tarjeta tipo radio | `TarjetaOpcion` |
| `lib/core/widgets/quick_access_card.dart` (crear) | Tarjeta de acceso | `AccesoRapido` + `PiezaIcono` |
| `lib/core/widgets/app_back_button.dart` (crear) | Flecha redonda | `BotonAtras` |
| `lib/core/widgets/task_title.dart` (crear) | Título de la tarea | `Titulo` |
| `lib/core/widgets/process_scaffold.dart` (crear) | Proceso por pasos | `PantallaProceso` + `EncabezadoProceso` + `Pantalla hoja` |
| `lib/core/widgets/verified_seal.dart` (crear) | Sello animado | `SelloVerificado` |
| `lib/core/widgets/outcome_view.dart` (crear) | Resultado | `Resultado` |
| `lib/core/widgets/seniat_loader.dart` (crear) | Isotipo animado | `IsotipoCargador` + `Cargando` |
| `lib/core/widgets/access_stage.dart` (modificar) | Splash animado que continúa en el login: se conserva y solo se ajusta el destino del vuelo | — |
| `lib/features/auth/presentation/screens/login_screen.dart` (modificar) | Login | `login` |
| `lib/features/recovery/presentation/screens/*` y `widgets/recovery_scaffold.dart` | Las dos recuperaciones | `forgot` |
| `lib/features/onboarding/presentation/screens/contact_verification_screens.dart` (`OtpVerificationScreen`) y `step_result_screen.dart` | Código y resultado compartidos | paso `codigo` y `exito` de `forgot` |
| `lib/features/onboarding/presentation/screens/account_profile_screen.dart` y `company_situation_screen.dart` | Las tres elecciones | `crear-activar`, `crear-pn`, `crear-pj` |

`OptionCard`, `ResultPanel`, `HeaderRoundButton.back` y `RecoveryChoiceCard` siguen en uso por
pantallas de fases siguientes. Se borran en la fase en que quedan sin uso, no en esta.

---

### Task 1: Tokens, botón, enlace y campo

**Files:**
- Modify: `lib/core/theme/app_colors.dart`, `lib/core/theme/app_spacing.dart`,
  `lib/core/theme/app_typography.dart`
- Modify: `lib/core/widgets/app_button.dart`, `lib/core/widgets/app_text_link.dart`,
  `lib/core/widgets/app_text_field.dart`
- Test: `test/core/widgets/app_button_test.dart`, `test/core/widgets/app_text_field_test.dart`

**Interfaces:**
- Produces (tokens nuevos, con estos nombres):
  - `AppColors.processHeader` = `#141A4A`.
  - `AppColors.loginHeaderTop` = `#131E58` y `AppColors.loginHeaderBottom` = `#2549A8`.
  - `AppColors.loginBackground` = `#F4F5F9`.
  - `AppColors.border` = el `border` de `theme.css`. Si ya existe un token equivalente, se reusa.
  - `AppColors.focusRing` = `marca-100`.
  - `AppColors.errorRing` = `#FADDE2`.
  - `AppColors.buttonDisabled` = `#8C8FA9`.
  - `AppColors.dangerDisabled` = `#E08F9B`.
  - `AppColors.warningSurface` = `#FFF8EB`, `warningBorder` = `#F6E0B0`,
    `warningText` = `#5F3806`, `warningIcon` = `#9A5B0B`.
  - `AppColors.errorBorderSoft` = `#F5C6CE`, `errorText` = `#6A1220`.
  - `AppColors.successBorder` = `#CFEBDD`, `successText` = `#11482E`.
- Produces:
  - `AppButtonSize { sm, md, lg }`, con alto 36, 44 y 48 y radio 8, 12 y 12.
  - En `AppButton`, los parámetros nuevos `size` (por defecto `lg`) y `showArrow` (por defecto
    `false`, flecha `arrow-right` de 18 al final).
  - Las variantes conservan sus constructores. Su estilo pasa a ser el de `VARIANTE` y
    `DESHABILITADO` de `kit.tsx:103-118`:

    | Constructor | Variante del prototipo |
    |---|---|
    | `primary` | institucional |
    | `tonal` | secundario |
    | `secondary` | outline |
    | `ghost` | ghost |
    | `error` | peligro |
    | `destructiveGhost` | peligro-suave |
    | `onDark` | claro |

    `success`, `alert` y `onDarkSecondary` conservan su color con la forma nueva.
  - `AppTextLink`: texto de 14, peso 600, `marca-700`, alto mínimo de 36. La variante `footer` usa
    `neutro-900`.

- [ ] **Step 1: Write the failing tests**

En `app_button_test.dart`:
- `testWidgets('loading shows spinner and "Un momento…" and disables tap')`: con `isLoading: true`,
  `find.text('Un momento…')` aparece una vez, `find.text(label)` no aparece y un tap no llama a
  `onPressed`.
- `testWidgets('showArrow renders arrow-right after label')`.
- `testWidgets('size sm/md/lg heights are 36/44/48')`: con `tester.getSize`.

En `app_text_field_test.dart`:
- `testWidgets('error shows alert-circle icon and message under the field')`.
- `testWidgets('field height is 44 and label sits above')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/app_button_test.dart test/core/widgets/app_text_field_test.dart`
Expected: FAIL. Por ejemplo, `'Un momento…'` no encontrado o alto distinto de 48.

- [ ] **Step 3: Implement**

Tokens primero, después los widgets.
- Campo (`kit.tsx:155-186`):
  - alto 44, radio 12, borde de 1 px en `border`;
  - con foco: borde `marca-500` y anillo de 4 px en `focusRing`;
  - con error: borde de 1,5 px `rojo-600`, anillo `errorRing` y el mensaje de 13 px con el ícono
    `circle-alert` de 14;
  - ayuda de 13 px en `neutro-500`;
  - etiqueta de 14, peso 500, `neutro-900`, 6 px arriba del campo;
  - el ojo de la clave es de 18.
- Se conservan `forceErrorText` y `errorBuilder`, por la trampa de CLAUDE.md.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test test/core/widgets/ && fvm flutter analyze`
Expected: PASS y «No issues found!». Los tests de pantallas que buscaban un estilo viejo se
corrigen aquí.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 tokens, button, link and text field"`

---

### Task 2: Hoja inferior, documento, casilla, tarjeta radio y alerta

**Files:**
- Create: `lib/core/widgets/app_bottom_sheet.dart`, `lib/core/widgets/document_number_field.dart`,
  `lib/core/widgets/choice_radio_card.dart`
- Modify: `lib/core/widgets/app_checkbox.dart`, `lib/core/widgets/info_banner.dart`
- Test: `test/core/widgets/document_number_field_test.dart`,
  `test/core/widgets/choice_radio_card_test.dart`, `test/core/widgets/app_checkbox_test.dart`

**Interfaces:**
- Produces:
  - `Future<T?> showAppBottomSheet<T>(BuildContext context, {String? title, required Widget child, Widget? footer})`.
    Copia el estilo de `HojaInferior` (`kit.tsx:510-545`): esquinas de arriba con radio 24, asa,
    título, cuerpo desplazable, pie fijo y respeto del inset inferior.
  - `const Map<String, String> documentTypeNames`:

    | Letra | Nombre |
    |---|---|
    | V | Venezolano |
    | E | Extranjero |
    | J | Jurídico |
    | G | Gobierno |
    | P | Pasaporte |
    | C | Comunal |

  - `DocumentNumberField({required String label, required String type, required ValueChanged<String> onTypeChanged, required TextEditingController controller, List<String> types = const ['V','E','J','G','P'], String hint = '12345678', int maxLength = 9, bool digitsOnly = true, String? errorText, String? helperText, ValueChanged<String>? onChanged, TextInputAction? textInputAction, ValueChanged<String>? onSubmitted, FocusNode? focusNode})`.
    - Botón de la letra a la izquierda, de 72 de ancho. Abre `showAppBottomSheet` con «Tipo de
      documento».
    - Cada fila de la hoja: letra en un recuadro de 32 en `marca-50` / `marca-900`, el nombre y
      una marca de chequeo en la elegida.
    - A la derecha, el número.
    - Con `digitsOnly: false` acepta letras y usa teclado de texto. Es el puente del login.
  - `ChoiceRadioCard({required String title, String? description, required bool selected, required VoidCallback onTap, bool enabled = true})`.
    Es `TarjetaOpcion` (`kit.tsx:316-330`), con `Semantics(inMutuallyExclusiveGroup: true, checked: selected)`.
  - `AppCheckbox`: cuadro de 18, radio 5 y borde de 1,5 px; marcada en `marca-900` con chequeo
    blanco de 12. El parámetro nuevo `small` (texto de 13 en `neutro-500`) es el «Recordarme».
  - `InfoBanner`: radio 12, borde, padding de 16 × 12, ícono de 18 y texto de 14. Tonos según
    `ALERTA` en `kit.tsx:416-421`. La API no cambia.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('tapping the type opens the sheet and choosing E calls onTypeChanged("E")')`.
- `testWidgets('digitsOnly strips letters; digitsOnly false keeps "vgonzalez12345678"')`.
- `testWidgets('maxLength 9 truncates the number')`.
- `testWidgets('ChoiceRadioCard exposes checked semantics when selected')`.
- `testWidgets('AppCheckbox small toggles and uses 13px text')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/document_number_field_test.dart test/core/widgets/choice_radio_card_test.dart test/core/widgets/app_checkbox_test.dart`
Expected: FAIL (`DocumentNumberField` no existe).

- [ ] **Step 3: Implement**

Seguir los estilos citados.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test test/core/widgets/ && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 bottom sheet, document field, radio card, checkbox and alert"`

---

### Task 3: Código de 6 dígitos y captcha en una línea

**Files:**
- Modify: `lib/core/widgets/otp_field.dart`, `lib/core/captcha/captcha_field.dart`
- Test: `test/core/widgets/otp_field_test.dart` (crear), `test/core/captcha/captcha_field_test.dart`
  (crear si no existe; si existe, modificar)

**Interfaces:**
- Produces:
  - `OtpField`:
    - Parámetros nuevos: `bool success = false` (casillas en `verde-700` / `verde-50`, solo
      lectura), `String? note` (texto de 13 a la izquierda) y `bool showPaste = true`.
    - Casillas de 56 de alto, radio 12, dígito de 24 en negrita y separación de 8.
    - «Pegar código» lee el portapapeles real (`Clipboard.getData`), toma los primeros 6 dígitos y
      llama a `onCompleted` si están completos.
    - Sin dígitos en el portapapeles, la nota cambia a «No encontramos un código copiado».
  - `CaptchaField`:
    - Etiqueta «Código de verificación».
    - Una fila con:
      - la imagen del backend en 112 × 44, radio 8, borde y fondo `marca-50`;
      - el botón de refrescar de 44 con `refresh-cw` y la etiqueta «Otro código»;
      - el campo flexible de 44, en mayúsculas, de 6 caracteres como máximo, con el marcador
        «Ingrese el código».
    - El error va abajo, como en `Campo`.
    - La API pública y el notifier no cambian.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('paste with "Su código es 123456" fills six boxes and calls onCompleted')`. Mockear
  el canal `SystemChannels.platform` para `Clipboard.getData`.
- `testWidgets('paste without digits shows "No encontramos un código copiado"')`.
- `testWidgets('success makes boxes read-only')`.
- `testWidgets('captcha row: image, refresh and input share one row at 360px')`. Comparar los `dy`
  de los tres con un margen de 1.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/otp_field_test.dart test/core/captcha/`
Expected: FAIL.

- [ ] **Step 3: Implement**

Estilos de `kit.tsx:332-421`. A 320 px la fila del captcha no puede desbordar: la imagen y el botón
tienen ancho fijo y el campo es `Expanded`.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 verification code and one-line captcha"`

---

### Task 4: Estructura de pantallas — flecha, título, proceso por pasos y acceso rápido

**Files:**
- Create: `lib/core/widgets/app_back_button.dart`, `lib/core/widgets/task_title.dart`,
  `lib/core/widgets/process_scaffold.dart`, `lib/core/widgets/quick_access_card.dart`
- Test: `test/core/widgets/process_scaffold_test.dart`, `test/core/widgets/quick_access_card_test.dart`

**Interfaces:**
- Produces:
  - `enum AppBackButtonTone { light, dark }`.
  - `AppBackButton({required VoidCallback onPressed, AppBackButtonTone tone = AppBackButtonTone.light, bool close = false})`.
    - Círculo de 40 con `chevron-left` (o `x` si `close`) de 22. La zona táctil es de 44.
    - Tono `light`: blanco, borde y `marca-900`.
    - Tono `dark`: blanco al 12 % y ícono blanco.
    - Semántica: «Volver» o «Cerrar».
  - `TaskTitle({required String title, String? subtitle, String? stepLabel, VoidCallback? onBack, bool centered = false, Widget? action})`.
    - Título en negrita de 28; baja a 22 cuando el ancho es menor de 360, para que una palabra larga
      no desborde.
    - Subtítulo de 16 en `neutro-500`, con interlineado de 1,5.
    - Con `onBack`, la flecha va a la izquierda del título; con `action`, flecha y acción arriba y el
      título debajo. Igual que en `kit.tsx:702-728`.
  - `ProcessScaffold({required String processName, required int step, required int totalSteps, VoidCallback? onBack, bool closeIcon = false, required String title, String? subtitle, required List<Widget> children, Widget? footer, Widget? help})`.
    - Encabezado:
      - fondo `processHeader` con la luz radial (`LUZ` en `kit.tsx`);
      - `TripleSMark` abajo a la derecha, con los tonos `#232C6E`, `#2E3A85` y `#3D4A99`;
      - padding inferior de 48 y superior de zona segura + 20;
      - una fila con `AppBackButton(tone: dark)` y, al lado, «Paso X de N» (o «Completado» si
        `step > totalSteps`) en 12, peso 500, blanco al 70 %, sobre el nombre en negrita de 16.
    - Barra de segmentos:
      - un segmento por paso, de 5 de alto, totalmente redondeado, con 6 de separación;
      - los anteriores en `amarillo-500`, el actual en blanco con la animación de llenado y los
        siguientes en blanco al 25 %;
      - semántica de barra de progreso.
    - Cuerpo: hoja `neutro-50` con radio 28 arriba, que sube 20 sobre el encabezado.
    - Contenido: padding de 24 y separación de 20. Primero `TaskTitle(title, subtitle)` y después
      los `children`.
    - Todo dentro de un único scroll. Con `footer`, pie blanco fijo con borde arriba y el inset
      inferior.
  - `QuickAccessCard({required AppIconData icon, required String title, String? description, required VoidCallback onTap})`.
    - Tarjeta blanca con radio 16, borde y padding de 16.
    - Pieza de ícono de 40 en `marca-50` / `marca-700`.
    - Título en negrita de 15 y descripción de 13 en `neutro-500`, de 2 líneas como máximo.
    - `chevron-right` de 16 arriba a la derecha, en `marca-700` al 50 %.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('header shows "Paso 2 de 4" and the process name')`.
- `testWidgets('step > total shows "Completado" and all segments yellow')`. Leer los colores de
  los `DecoratedBox` de los segmentos.
- `testWidgets('onBack is called by the arrow and by the system back (PopScope)')`. Para el atrás
  del sistema, `tester.binding.handlePopRoute()`.
- `testWidgets('320px and textScale 1.6: no overflow')`.
- `testWidgets('QuickAccessCard calls onTap and clamps description to two lines')`.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/process_scaffold_test.dart test/core/widgets/quick_access_card_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

`ProcessScaffold` envuelve el cuerpo en `PopScope(canPop: onBack == null)`. Con `onBack`, el atrás
del sistema y el gesto de borde de iOS llaman a `onBack`, el mismo destino de la flecha.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test test/core/widgets/ && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 back button, task title, process scaffold and quick access card"`

---

### Task 5: Sello, resultado y cargador de las tres S

**Files:**
- Create: `lib/core/widgets/verified_seal.dart`, `lib/core/widgets/outcome_view.dart`,
  `lib/core/widgets/seniat_loader.dart`
- Test: `test/core/widgets/outcome_view_test.dart`, `test/core/widgets/seniat_loader_test.dart`

**Interfaces:**
- Produces:
  - `VerifiedSeal({double size = 72})`: anillo verde que se dibuja, chequeo y onda. Es
    `SelloVerificado` (`kit.tsx:451-463`, animaciones en `index.css`) y dura menos de 1 s.
  - `enum OutcomeTone { success, pending, error, info }`.
  - `OutcomeView({OutcomeTone tone = OutcomeTone.success, required String title, String? message, bool centered = false})`:
    - `success` usa `VerifiedSeal(size: 88)`.
    - Los demás tonos usan un círculo de 80 con el ícono de 36:

      | Tono | Ícono | Colores |
      |---|---|---|
      | `pending` | `clock` | `warningSurface` / `warningIcon` |
      | `error` | `x` | `rojo-50` / `rojo-600` |
      | `info` | `info` | `marca-50` / `marca-700` |

    - Título en negrita de 28 y mensaje de 16 en `neutro-500`.
  - `SeniatLoader({double width = 96})`: el isotipo oficial con sus tres S y los degradados de
    `Cargador.tsx`, animado como `.cargador-isotipo`.
  - `SeniatLoadingView({String title = 'Un momento…', String? message, bool fullScreen = false})`:
    es `Cargando` (`kit.tsx:945-958`), con el loader de 84.
  - Si el isotipo de `access_stage.dart` (`IsotypeMark`) tiene el mismo dibujo, `SeniatLoader` lo reutiliza; el splash no cambia.
- Tests deterministas: la animación sigue un `AnimationController`, y con
  `MediaQuery.disableAnimations` queda quieta en su último cuadro.

- [ ] **Step 1: Write the failing tests**

- `testWidgets('success renders VerifiedSeal and title')`.
- `testWidgets('error renders x icon in red circle')`.
- `testWidgets('SeniatLoadingView shows title and loader; disableAnimations settles')`. Con
  `disableAnimations`, `pumpAndSettle` termina.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/core/widgets/outcome_view_test.dart test/core/widgets/seniat_loader_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement**

Estilos citados. Las trayectorias SVG del isotipo se copian de `Cargador.tsx` a un
`CustomPainter`, o se renderizan con `flutter_svg` desde un asset nuevo,
`assets/logos/seniat-isotype.svg`.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test test/core/widgets/ && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Commit**

`git commit -m "feat(design): v3 verified seal, outcome view and three-S loader"`

---

### Task 6: Splash (se conserva el animado)

Ezequiel decidió **conservar el splash animado** de la fase 1 anterior (`access_stage.dart`,
`AccessTimeline` y `playIntro`). En esta fase no se toca su animación. Lo único que cambia es el
**destino del vuelo**: las tres S y la palabra «seniat» tienen que aterrizar en el logo del
encabezado del login v3 (logo de 140 centrado, a 20 de la zona segura). Eso se ajusta en la tarea 7,
junto con el login, porque las dos animaciones van juntas (trampa de CLAUDE.md §7).

- [ ] **Step 1:** Ninguno aparte. Esta tarea queda absorbida por la tarea 7.

---

### Task 7: Login v3

**Files:**
- Modify: `lib/features/auth/presentation/screens/login_screen.dart`,
  `lib/core/widgets/access_stage.dart` (solo el destino del vuelo al logo nuevo),
  `lib/core/router/app_router.dart` (callbacks)
- Test: `test/features/auth/presentation/login_screen_test.dart`

**Interfaces:**
- Consumes:
  - De las tareas 1 a 5: `DocumentNumberField(digitsOnly: false)`, `AppTextField.password`,
    `AppCheckbox(small: true)`, `AppTextLink`, `CaptchaField`, `AppButton.primary`,
    `AppButton.secondary` (outline) y `OutcomeView`.
  - Las de hoy: `LoginScreen.onForgotPassword`, `onForgotInfo` y `onCreateAccount`, el
    `AuthNotifier` y la biometría.
- Produces: `static String loginUserFrom(String type, String input)`. Es el puente del usuario:
  - si `input` tiene alguna letra, devuelve `input.trim().toLowerCase()` (usuario del portal);
  - si son solo dígitos, devuelve `'$type$input'` (cédula o RIF sin guiones).

  El formato de cédula/RIF se confirma cuando backend despliegue el ingreso con documento. Se anota
  en `docs/features/auth.md` y en el listado para backend.

**Vista** (`acceso.tsx:69-136`):
- Fondo `loginBackground`.
- Detrás, un degradado de 250 de alto de `loginHeaderTop` a `loginHeaderBottom`.
- Encima, centrado:
  - logo síntesis en negativo (`AppLogo`), de 140;
  - a 24, «Bienvenido a SeniatApp», de 25, peso 800, blanco;
  - «Su actividad fiscal, en su teléfono», de 14,5, blanco al 75 %.
- La tarjeta blanca va a 24 debajo: margen lateral de 20, radio 24, padding de 24, separación de 16
  y sombra `0 10 15 rgba(13,20,64,.12)`. Contiene:
  1. «Inicie sesión» (20, peso 800, `#121A3D`) y «Con el RIF y la clave de su cuenta SENIAT» (13,
     `#5B6478`). Esos dos colores se agregan como token.
  2. `DocumentNumberField(label: 'RIF', digitsOnly: false, hint: '123456789')`, sin ayuda.
  3. Contraseña: etiqueta «Contraseña», ícono `lock`, marcador «Su contraseña».
  4. `CaptchaField`. Es lo que el backend exige; difiere del diseño y está anotado.
  5. Una fila con «Recordarme» (casilla pequeña) a la izquierda y «¿Olvidó su contraseña?» a la
     derecha. Debajo, alineado a la derecha, «¿Olvidó su información?», que abre `onForgotInfo`.
  6. «Iniciar sesión». Se habilita con documento de 8 dígitos o más (o con letras), clave y captcha
     de 6.
  7. El separador «o», con línea de 1 px `#E2E5EE` y texto de 13 `#8A93A6`.
  8. «Ingresar con llave de acceso» (outline, ícono `key-round`): el ingreso por huella o rostro de
     hoy. Se muestra solo si hay sesión biométrica guardada.
- Debajo de la tarjeta, la tarjeta «¿Primera vez en SeniatApp?»:
  - blanca, radio 20, borde de 1,5 px `#C9D3F0`, padding de 16 × 14 y la misma sombra;
  - pieza redonda de 44 en `marca-50` con `user-plus` de 22;
  - el título en negrita de 15 y la bajada «Cree o active su cuenta digital, persona natural o
    jurídica» en 13,5, peso 600, `marca-700`;
  - un círculo de 36 en `marca-900` con `arrow-right` blanco;
  - semántica «Crear o activar su cuenta digital».
- Las credenciales de demo de hoy siguen visibles solo con `useFakeAuth`.

**Estados:**
- Credenciales incorrectas (`UnauthorizedFailure`): «RIF o clave incorrectos. Verifique e intente
  de nuevo.» en el campo de documento. La clave se vacía y suena `HapticFeedback.mediumImpact`.
- **Cuenta bloqueada, simulada** (decisión de Ezequiel): el backend no informa el bloqueo, así que
  la vista aparece tras **5 rechazos de credenciales seguidos** en la misma pantalla. El contador
  vive en el estado de la pantalla y vuelve a 0 con un ingreso exitoso o al tocar «Volver».
  También aparece con `RateLimitedFailure`. La vista **Cuenta bloqueada**:
  - Contenido: `OutcomeView(tone: error, title: 'Cuenta bloqueada', message: 'Hubo demasiados intentos fallidos. Puede desbloquearla con su correo o teléfono registrado.')`.
  - Botones: «Desbloquear mi cuenta» (con flecha) llama a `onForgotPassword`; «Volver» (ghost)
    regresa al formulario.
  - Va al listado para backend: estado de cuenta bloqueada y su desbloqueo.
- `NetworkFailure`: la vista **Sin conexión**.
  - Contenido: círculo de 80 en `neutro-100` con `wifi-off` de 34, y `TaskTitle(centered: true, title: 'Sin conexión', subtitle: 'Verifique su conexión a internet e intente de nuevo.')`.
  - «Reintentar conexión» vuelve al formulario. Conserva el documento y vacía la clave y el captcha.
- Captcha rechazado: el error en `CaptchaField` y una imagen nueva. El documento y la clave se
  mantienen.
- Cargando: «Iniciar sesión» en `isLoading`.

- [ ] **Step 1: Write the failing tests** (reemplazan los del login anterior que ya no aplican)

- `test('loginUserFrom keeps portal usernames and prefixes digits')`:
  - `('V','vgonzalez12345678') → 'vgonzalez12345678'`;
  - `('V','12345678') → 'V12345678'`;
  - `('J','000000011') → 'J000000011'`.
- `testWidgets('renders v3 texts')`: «Bienvenido a SeniatApp», «Inicie sesión», «¿Olvidó su
  contraseña?», «¿Olvidó su información?», «¿Primera vez en SeniatApp?».
- `testWidgets('wrong credentials: message under RIF field, password cleared, RIF kept')`.
- `testWidgets('network failure shows "Sin conexión"; retry restores form with RIF kept')`.
- `testWidgets('rejected captcha keeps RIF and password and shows captcha error')`.
- `testWidgets('320px, textScale 1.6, keyboard inset 300: submit button reachable by scrolling, no overflow')`.
- `testWidgets('"¿Primera vez en SeniatApp?" calls onCreateAccount')`.
- `testWidgets('biometric button hidden without stored biometric session')`.
- `testWidgets('five rejected logins in a row show "Cuenta bloqueada"; "Volver" resets the count')`.
- `testWidgets('playIntro still runs and the flight ends on the new header logo')`. Con la
  línea de tiempo de `AccessTimeline` al final, comparar el centro del isotipo volador con el del
  logo del encabezado, con un margen de 2.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/auth/presentation/login_screen_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implement the view and states**

Se conservan la lógica de envío, `dismissError` (por la trampa de `forceErrorText`), el
«Recordarme», la biometría y la continuación del splash (`playIntro`). Solo se mueve el destino del
vuelo en `access_stage.dart` al logo del encabezado nuevo.

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Verify in the emulator**

Run: `make run-dev`. Ingresar con un usuario real de dev y probar error, captcha y «Recordarme».
Captura con `xcrun simctl io booted screenshot`, al lado de
https://app-facturacion-26.vercel.app/#login a 390 de ancho.

- [ ] **Step 6: Update the docs and commit**

Actualizar `docs/features/auth.md`: el puente del usuario, el captcha y el bloqueo.

`git commit -m "feat(auth): v3 login"`

---

### Task 8: «Olvidó su contraseña» y «Olvidé mi información» en v3

**Files:**
- Modify: `lib/features/recovery/presentation/widgets/recovery_scaffold.dart`. Pasa a ser una capa
  delgada sobre `ProcessScaffold`, o se reemplaza por él en cada pantalla y se borra.
- Modify: `lib/features/recovery/presentation/screens/recovery_identify_screen.dart`,
  `recovery_channel_screen.dart`, `recovery_new_password_screen.dart`,
  `recovery_questions_screen.dart`, `recovery_accounts_screen.dart`.
- Modify: `lib/features/onboarding/presentation/screens/contact_verification_screens.dart`
  (`OtpVerificationScreen`) y `step_result_screen.dart`. Se usan también en el onboarding, que
  hereda el estilo.
- Modify: `lib/core/router/recovery_routes.dart` (pasos y totales).
- Test: `test/features/recovery/presentation/recovery_screens_test.dart`

**Interfaces:**
- Consumes: `ProcessScaffold`, `DocumentNumberField`, `CaptchaField`, `ChoiceRadioCard`,
  `OtpField`, `AppTextField.password`, `PasswordRulesChecklist` con las reglas de cada flujo y
  `OutcomeView`.
- Pasos y textos (`acceso.tsx:140-250`):

  | Flujo | `processName` | Pasos | Total |
  |---|---|---|---|
  | «Olvidó su contraseña» (`/forgot-password`) | «Olvidé mi contraseña» | identificar → método → código → clave | 4 |
  | «Olvidé mi información» (`/forgot-info`) | «Olvidé mi información» | identificar → preguntas (si backend las pide) → método → código → cuentas → clave | Contar solo los pasos que el backend recorre en ese flujo; hoy la ruta los conoce |

  Los textos de cada paso:

  | Paso | Título | Subtítulo | Contenido |
  |---|---|---|---|
  | Identificar | «Identifíquese» | «Indique su cédula o su RIF.» | `DocumentNumberField(label: 'Cédula o RIF', helperText: 'Solo números, sin puntos ni guiones.')`, `CaptchaField` y «Buscar» con flecha |
  | Método | «¿Dónde recibe el código?» | «Elija su correo o su teléfono registrado.» | Dos `ChoiceRadioCard`: «Por correo» y «Por SMS», con el destino enmascarado real; «Continuar» con flecha |
  | Código | «Ingrese el código» | «Lo enviamos a {destino}.» | `OtpField`; error «El código no es válido. Verifíquelo e intente de nuevo.» en un `InfoBanner.error`; «Reenviar código» / «Código reenviado» y «Cambiar método» |
  | Clave | «Cree su nueva clave» | «La usará desde ahora para ingresar.» | «Su usuario es» y el usuario real; «Nueva clave», «Repita la clave», las reglas de cada endpoint y «Aceptar» con flecha. **Sin captcha.** |
  | Éxito | — | — | Paso `total + 1` («Completado»), `OutcomeView(title: 'Contraseña actualizada', message: 'Ya puede iniciar sesión con su nueva clave.')` y «Volver al inicio de sesión» con flecha |

  - Las salidas con error de hoy (`ended/:end`) usan `OutcomeView(tone: error)` con sus textos
    actuales, pasados a usted.
  - Las preguntas secretas de «Olvidé mi información» se muestran solo si el endpoint de hoy las
    pide: es un paso real, no simulado.
- La flecha de cada paso vuelve al paso anterior. En el primero, la flecha usa el diálogo de salida
  que ya existe (`recovery_exit_dialog.dart`).

- [ ] **Step 1: Write the failing tests**

- `testWidgets('identify step shows "Paso 1 de 4", document field and captcha')`.
- `testWidgets('password step has no captcha and shows the endpoint rules')`.
- `testWidgets('system back on the code step returns to the method step')`.
- `testWidgets('done shows "Contraseña actualizada" and "Completado"')`.
- Los tests de navegación y de los notifiers de hoy siguen pasando.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/recovery/`
Expected: FAIL en los nuevos.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues. Los tests del onboarding que miran `OtpVerificationScreen` o
`StepResultScreen` se ajustan al texto nuevo.

- [ ] **Step 5: Verify in the emulator**

Recorrer los dos flujos contra dev con una cuenta real hasta el código. Comparar con `#forgot` y
sus `?paso=`.

- [ ] **Step 6: Update the docs and commit**

Actualizar `docs/features/recovery.md`.

`git commit -m "feat(recovery): v3 password and information recovery"`

---

### Task 9: Crear o activar la cuenta (tres elecciones)

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/account_profile_screen.dart`
  (`AccountProfileScreen` y `AccountSituationScreen`) y `company_situation_screen.dart`
  (`CompanySituationScreen`).
- Test: los tests que ya montan esas pantallas, en `test/features/onboarding/presentation/`.

**Interfaces:**
- Consumes: `TaskTitle(onBack:)`, `QuickAccessCard` e `InfoBanner.info`.
- Cada pantalla tiene: fondo `neutro-50`, padding de 24, `TaskTitle` con flecha y una columna de
  `QuickAccessCard` con separación de 12. Los callbacks y las rutas de hoy no cambian.

  **`AccountProfileScreen`** (`crear-activar`)
  - Título: «Crear o activar su cuenta digital». Subtítulo: «¿Qué desea gestionar?».
  - Tarjetas:
    - `user` «Persona natural»: «Sus obligaciones y datos personales. Unos 8 minutos: cédula,
      correo, teléfono y domicilio.»
    - `building-2` «Persona jurídica»: «Activar o actualizar una empresa. Unos 15 minutos: RIF,
      representante y expediente.»
  - Al final, `InfoBanner.info(title: '¿Ya tiene usuario del SENIAT?', message: 'Inicie sesión desde la pantalla anterior.')`.

  **`AccountSituationScreen`** (`crear-pn`)
  - Título: «¿Cuál es su situación?». Subtítulo: «Persona natural.».
  - Tarjetas:
    - `lock` «Ya tengo usuario del SENIAT»: «Ingreso y completo mi perfil digital. Necesita su RIF
      y su clave, unos 3 minutos.»
    - `plus` «Soy nuevo, no tengo cuenta»: «Creo mi cuenta con mi cédula. Necesita cédula, correo y
      teléfono, unos 8 minutos.»

  **`CompanySituationScreen`** (`crear-pj`)
  - Título: «¿Cuál es la situación de la empresa?». Subtítulo: «Persona jurídica.».
  - Tarjetas:
    - `lock` «La empresa ya tiene usuario del SENIAT»: «Ingresar e identificar quién opera.
      Necesita el RIF y la clave de la empresa, unos 5 minutos.»
    - `zap` «Activar una empresa con RIF asignado»: «Ya fue constituida y tiene RIF del SAREN.
      Necesita el RIF y la cédula del representante, unos 15 minutos.»
  - Al final, `InfoBanner.info(message: 'Cada persona ingresa con sus propias credenciales. La empresa no crea un usuario genérico.')`.

- [ ] **Step 1: Write the failing tests**

- Para cada pantalla, `testWidgets('<pantalla> shows v3 copy and both cards navigate')`: que los
  textos exactos estén y que tocar cada tarjeta llame a su callback.
- `testWidgets('320px textScale 1.6 no overflow')` en las tres.

- [ ] **Step 2: Run them to verify they fail**

Run: `fvm flutter test test/features/onboarding/presentation/`
Expected: FAIL en los nuevos.

- [ ] **Step 3: Implement**

- [ ] **Step 4: Run tests**

Run: `fvm flutter test && fvm flutter analyze`
Expected: PASS y 0 issues.

- [ ] **Step 5: Verify in the emulator**

Login → «¿Primera vez?» → cada opción → que llegue a la pantalla de hoy de cada camino. Las
siguientes pantallas se rediseñan en las fases 2 a 4.

- [ ] **Step 6: Commit**

`git commit -m "feat(onboarding): v3 account choice screens"`

---

### Task 10: Cierre de la fase

- [ ] **Step 1:** `make ci`. Pegar la salida real.
- [ ] **Step 2:** Actualizar CLAUDE.md §3, interfaz 7: la fuente del diseño pasa a ser
  `../SeniatApp-03-11/src/app/v3`. Actualizar también `docs/design-system.md` con las piezas nuevas
  y sus equivalencias con el kit.
- [ ] **Step 3:** Crear `docs/redesign-v3-backend-gaps.md`, el listado vivo para backend. Lleva las
  diferencias que dejó esta fase:
  - el puente del usuario;
  - el captcha visible;
  - la cuenta bloqueada simulada (5 intentos);
  - las reglas de la clave;
  - las preguntas secretas fuera de «Olvidó su contraseña».
- [ ] **Step 4:** Commit `docs(redesign): access phase notes and backend gaps`.
- [ ] **Step 5:** Parar. Ezequiel revisa en el emulador antes de la fase 2 (persona natural
  nueva).
