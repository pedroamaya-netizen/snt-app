# Rediseño v3, fase 3 (persona existente): plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que «Ya tengo usuario» se vea y se comporte como el proceso `ACTUALIZA` del prototipo v3
(login → consulta → intro → identidad → SAIME → correo → teléfono → fotos → domicilio → revisión →
clave → biometría → confirmación), sin perder ninguna llamada real.

**Architecture:** el camino reutiliza las vistas v3 de la fase 2: `_processFor` deja de devolver
`null`, y las pantallas que solo tenían la vista anterior se rehacen en su lugar. A diferencia de
«soy nuevo», **las escrituras siguen en cada paso, sobre la ficha real**: no hay espera final ni
bloqueo por expediente. Al terminar se quitan las vistas anteriores que nadie use.

**Tech Stack:** Flutter 3.47 con fvm, Riverpod 3, go_router 17, íconos Lucide, mocktail.

**Spec:** `docs/superpowers/specs/2026-11-03-redesign-v3-design.md`, fase 3 de su tabla. El plan de
la fase 2 (`docs/superpowers/plans/2026-11-03-redesign-v3-new-natural-person.md`) define las vistas
que este reutiliza.

**Referencia visual:**
- `../SeniatApp-03-11/src/app/v3/grupos/procesos.tsx`: pantallas en las líneas 148-355 y notas en
  las 780-802.
- `../SeniatApp-03-11/src/app/v3/pasos.tsx`: `PasoContacto`, `PasoPruebaVida`, `PasoDomicilio`,
  `PasoBiometria`.
- Publicado: https://app-facturacion-26.vercel.app/#ob-ex-login, y los demás `#ob-ex-*`.
- Si el código del prototipo y sus notas no coinciden, manda el código. Por eso no hay avisos
  emergentes, igual que en la fase 2.

## Decisiones de Ezequiel para esta fase (2026-11-03)

| Tema | Decisión |
|---|---|
| «Actualizar mi clave» | **Real.** Abre el flujo de código que ya usa Perfil y vuelve al proceso. Reemplaza lo que decía la spec («simulada»). Sin campo «Clave actual»: nadie la valida |
| Validación | **Solo con el SAIME.** No hay «Validación asistida»: ni botones ni el texto «…o solicite validación asistida». `ob-ex-saime-result` no depende de la fase 10 |
| Datos precargados | Correo, teléfono y domicilio arrancan con los datos reales del padrón. El placeholder aparece si el padrón no trae el dato. Nunca hay datos de ejemplo |

## Decisiones del plan

| Tema | Decisión |
|---|---|
| Variantes `pj-vinculada` y `pj-autorizada` | Quien llega desde una empresa (`startAsCompanyOperator`) recorre las mismas pantallas v3. Quedan para la fase 4: la fila «Vinculación empresarial», «Cree su clave personal», «Solicitar acceso a la empresa» y el destino de la flecha de la intro |
| Contactos de la activación de empresa | `companyContactPath` conserva la vista anterior hasta la fase 4: decirle «Paso 2 de 7» de una actualización a quien activa una empresa sería falso. `_processFor` devuelve `null` con `_companyActivationOf(state)` |
| Login de operador | `OnboardingLoginVariant.operator` conserva su vista hasta la fase 4 |
| Usuario en login y confirmación | Campo con letra y número, como el login general, y el mismo puente del usuario del portal. La confirmación muestra `accountUsername` hasta que backend habilite el ingreso con RIF |
| «Identidad» | Se agrega el captcha que exige `identifyAndOpenSession`, como en la cédula de «soy nuevo». Quien ya pasó por SAIME va directo al correo: no repite la prueba |
| Fecha «Validada con el SAIME el…» | No se muestra: el backend no la da para una verificación anterior. Va al listado |
| «Preparando su inicio» | Llega en la fase 5, como dice la tabla de fases |
| Fuera de alcance | Los menores de las fases 1 y 2 que este plan no toca, entre ellos el gesto de borde de iOS (`canPop`), el mínimo de 8 dígitos del login general y los datos de «Confirme sus datos» |

## Global Constraints

- Todo color, tamaño de fuente y radio sale de `AppColors`, `AppTypography`, `AppSpacing`,
  `AppRadius` o `AppSizes`. Un valor nuevo del prototipo entra primero como token.
- Textos del prototipo palabra por palabra, con trato de usted y acentos. Los mensajes propios que
  alcance este camino pasan a usted.
- Títulos de 6 palabras como máximo. RIF, cédulas, teléfonos y códigos nunca se parten.
- Íconos Lucide 0.487 vía `AppIcon`.
- Toda pantalla sobrevive a 320 px con texto al 160 %.
- No se toca `core-backend`, no se corre `pub upgrade` y siempre se usa `fvm`.
- No se lanza otra instancia de la app: Ezequiel hace hot restart en el emulador.
- Proceso del camino: nombre «Actualización de datos», **7 pasos**, y «Completado» al final:

  | Paso | Pantallas |
  |---|---|
  | sin numerar | login y consulta |
  | 1 (sin el texto del paso) | intro, resultado del SAIME |
  | 1 | identidad, prueba de vida |
  | 2 | correo y su código |
  | 3 | teléfono y su código |
  | 4 | foto de la cédula y su captura |
  | 5 | foto del rostro y su captura |
  | 6 | domicilio |
  | 7 | revisión, clave |
  | sin encabezado | biometría |
  | Completado | confirmación |

## Review Focus

1. **Tocar «Domicilio fiscal» en la revisión y confirmar sin cambiar nada.** No sale un segundo
   `PUT`: cada intento audita y renueva el certificado. Test en la tarea 6.
2. **El `PUT` del domicilio falla.** Sigue el formulario con el error, sin sello y sin avanzar, y
   reintentar manda el mismo domicilio. Test en la tarea 6.
3. **Abandonar el cambio de clave a mitad de camino.** Se vuelve a «¿Desea actualizar su clave?» con
   `passwordChoice` en `null`, sin afirmar nada. Test en la tarea 8.
4. **Padrón incompleto.** Teléfono `NO INDICA`, sin correo, sin domicilio o con los catálogos caídos:
   los campos arrancan vacíos con su placeholder y el flujo sigue. Tests en las tareas 2 y 6.
5. **Sesión vencida a mitad del camino.** `_reopenSession` llega con `go` a la identidad y deja la
   pila sin revisión. Corregir un paso desde ahí sigue funcionando y el atrás de Android no cierra
   la app. Test en la tarea 1.

---

## Mapa de archivos

| Archivo | Qué cambia |
|---|---|
| `lib/core/widgets/process_scaffold.dart` | `showsStepLabel` (`pasoTexto={false}`) |
| `lib/core/router/onboarding_routes.dart` | Proceso, destinos, escrituras del domicilio y clave |
| `lib/core/router/recovery_routes.dart` | Avisa que la clave cambió al volver |
| `lib/core/router/app_router.dart` | `sessionRecoveryAccount` pasa a ser público |
| `lib/features/onboarding/presentation/onboarding_notifier.dart` | Carga el domicilio y evita repetir el `PUT` |
| `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart` | Vista v3 de `person` |
| `lib/features/onboarding/presentation/screens/account_lookup_screen.dart` | Vista v3 |
| `lib/features/onboarding/presentation/screens/activation_checklist_screen.dart` | Vista v3 de la intro |
| `lib/features/onboarding/presentation/screens/identity_card_screen.dart` | Vista v3 |
| `lib/features/onboarding/presentation/screens/liveness_screens.dart` | `LivenessFailureView` con textos por camino |
| `lib/features/onboarding/presentation/screens/address_form_screen.dart` | Confirmación asíncrona |
| `lib/features/onboarding/presentation/screens/information_review_screen.dart` | Vista v3 de existente |
| `lib/features/onboarding/presentation/screens/password_screens.dart` | Vista v3; se borra `PasswordUpdateScreen` |
| `lib/features/onboarding/presentation/screens/onboarding_success_screen.dart` | Vista v3 de existente; se borra la anterior |
| `test/features/onboarding/presentation/existing_person_v3_test.dart` (crear) | Tests de las vistas |
| `test/core/router/onboarding_order_test.dart` | Orden y navegación del camino |
| `docs/features/onboarding.md`, `docs/redesign-v3-backend-gaps.md`, spec | Documentación |

---

### Task 1: Encender el proceso en las vistas compartidas

**Files:**
- Modify: `lib/core/router/onboarding_routes.dart`, `lib/core/widgets/process_scaffold.dart`
- Test: `test/core/router/onboarding_order_test.dart`, `test/core/widgets/process_scaffold_test.dart`

**Interfaces:**
- Produces: `const _updateProcess = ProcessStep(name: 'Actualización de datos', step: 1, total: 7)`;
  `ProcessScaffold(showsStepLabel: true)`, también en `ProcessScaffold.at`.

- [ ] **Step 1: Commit de los ajustes previos.** Captcha y placeholders ya están en el árbol, en
  verde. Van en su propio commit, antes de empezar:

```bash
git add lib test docs/superpowers/plans/2026-11-03-redesign-v3-existing-person.md
git commit -m "fix(v3): wider captcha image and missing field placeholders"
```

- [ ] **Step 2: Escribir los tests que fallan**

En `onboarding_order_test.dart`, armando la pila real del camino existente:

```dart
testWidgets('correo de "ya tengo usuario": Paso 2 de 7 del proceso', ...);
// expect(find.text('Paso 2 de 7'), findsOneWidget);
// expect(find.text('Actualización de datos'), findsOneWidget);
testWidgets('foto de la cédula: Paso 4; rostro: 5; domicilio: 6', ...);
testWidgets('contactos de una activación conservan la vista anterior', ...);
// expect(find.byType(ProcessScaffold), findsNothing);
testWidgets('corregir un contacto desde la revisión vuelve a ella y el atrás '
    'no cierra la app', ...);
// Tras el código del teléfono: expect(router.canPop(), isTrue) y la revisión
// en pantalla.
testWidgets('con la sesión vencida, la revisión se alcanza con go y sigue '
    'funcionando', ...);
// Arranca en la identidad tras `_reopenSession`: sin revisión en la pila, el
// camino termina en ella y sin excepción.
```

En `process_scaffold_test.dart`:

```dart
testWidgets('showsStepLabel en false oculta "Paso X de N" y deja la barra', ...);
```

- [ ] **Step 3: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/router/onboarding_order_test.dart test/core/widgets/process_scaffold_test.dart`
Expected: FAIL; hoy `_processFor` devuelve `null` en este camino y `showsStepLabel` no existe.

- [ ] **Step 4: Implementar**

- `_processFor(state, step)`: `newUser` → `_newAccountProcess`; `existingUser` con
  `_companyActivationOf(state) != null` → `null`; el resto → `_updateProcess`. Se renombra el
  parámetro `newUserStep` a `step`, y el dartdoc deja de hablar de la fase 3.
- `_verifiedDelayFor`: 1,9 s en los dos caminos cuando `_processFor` no es `null`.
- `_goToReview`: quitar el `if` de la situación. Los dos caminos vuelven a la revisión de la pila,
  y sin ella van con `go`.
- `_afterEmailVerified`: con `returnTo`, «soy nuevo» sigue volviendo y «ya tengo usuario» sigue al
  teléfono, porque la fila «Contactos» recorre los dos.
- `ProcessScaffold`: con `showsStepLabel` en `false` no se pinta ni se anuncia «Paso X de N».
- Los mensajes de este camino en `onboarding_routes.dart` y `onboarding_notifier.dart` pasan a
  usted: `_missingDocumentMessage`, `_livenessNotRecordedMessage`, `missingIdNumberMessage`,
  `missingRifMessage`, `missingSaimeVerificationMessage`, `missingCaptchaMessage`,
  `wrongCaptchaMessage`, `missingSessionMessage`, `missingChallengeMessage`, `missingFileMessage`.

- [ ] **Step 5: Actualizar los tests que dependían de la vista anterior y correr**

Run: `fvm flutter test test/core/router test/features/onboarding test/core/widgets/process_scaffold_test.dart`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 process on the existing person path"
```

### Task 2: Login, `ob-ex-login`

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`,
  `lib/core/router/onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/existing_person_v3_test.dart` (crear)

**Interfaces:**
- Consumes: `DocumentNumberField`, `TaskTitle`, `InfoBanner`.
- Produces: `OnboardingLoginScreen` con `variant: person` y sin `process`: vista v3. La entrega sigue
  siendo `OnboardingCredentials`; `username` lleva la letra más el número (ver Step 3).

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('título, subtítulo, RIF, clave, captcha y enlaces', (t) async {
  // 'Persona natural, usuario existente' sobre el título
  // 'Ingrese con su cuenta SENIAT'
  // 'Su usuario es su RIF y conserva su clave actual.'
  // 'RIF', 'Clave', 'Recordar sesión', 'Recuperar acceso', 'Iniciar sesión'
  // placeholders '123456789' y 'Su clave'
});
testWidgets('"Iniciar sesión" espera usuario, clave y captcha', ...);
testWidgets('una cédula se manda con su letra', ...);
// V + 12345678 => credentials.username == 'V12345678'
testWidgets('el usuario del portal escrito a mano pasa sin letra', ...);
// vgonzalez12 => credentials.username == 'vgonzalez12'
testWidgets('5 rechazos seguidos muestran "Cuenta bloqueada temporalmente"', ...);
// 'Demasiados intentos fallidos. Contacte al SENIAT o recupere su acceso.'
testWidgets('"¿Necesita ayuda para ingresar?" abre el Centro de ayuda', ...);
testWidgets('320 px al 160 %: sin desbordes', ...);
```

Más uno de `loadAccountIdentity` en `onboarding_notifier_test.dart`:

```dart
test('un teléfono NO INDICA y un correo vacío quedan en blanco', ...);
// expect(data.phone.value, isEmpty); expect(data.email.value, isEmpty);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL; el título todavía es el de la vista anterior.

- [ ] **Step 3: Implementar**

- Vista `_person` con el armazón de `ChoiceScreen`: fondo claro y `TaskTitle` con `stepLabel`.
- Campo RIF: el mismo `DocumentNumberField` del login general (`hint: '123456789'`,
  `digitsOnly: false`, `maxLength: 40`). `onboarding` no puede importar `auth`: la pantalla recibe
  `String Function(String type, String text) composeUsername`, y `OnboardingFlowLogin`, que vive en
  el router, le pasa `LoginScreen.loginUserFrom`.
- Bloqueo: `OnboardingFlowLogin` pasa `blockedAfter: LoginScreen.blockedAfterFailures`. La pantalla
  cuenta los rechazos de `errorMessage` y muestra la alerta en vez de la genérica.
- Error de credenciales: `InfoBanner.error` con título «Usuario o clave incorrectos» y texto
  «Verifique sus datos e intente de nuevo.».
- `onRecoverAccess`: `context.push(Routes.forgotPassword)` en vez de `_pushPending`, también para el
  operador.
- `onNeedHelp`: `¿Necesita ayuda para ingresar?` con enlace «Centro de ayuda», en `help:`.
- `OnboardingLoginVariant.operator` no cambia.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router/onboarding_order_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 existing person login"
```

### Task 3: Consulta e intro, `ob-ex-consultando` y `ob-ex-intro`

**Files:**
- Modify: `account_lookup_screen.dart`, `activation_checklist_screen.dart`, `onboarding_routes.dart`
- Test: `test/features/onboarding/presentation/account_lookup_screen_test.dart`,
  `existing_person_v3_test.dart`

**Interfaces:**
- Produces: `ActivationChecklistScreen({required ProcessStep process, required VoidCallback onStart, VoidCallback? onBack})`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('consulta: tres mensajes y "Cuenta reconocida"', ...);
// 'Verificando sus credenciales…', 'Recuperando su cuenta SENIAT…',
// 'Consultando el estado de su cuenta…'
// Debajo: '<nombre>, RIF <rif>'
// Al final: 'Cuenta reconocida' y 'Actualizaremos su identidad digital.'
testWidgets('el resultado dura 1 s y sigue solo', ...);
testWidgets('fallo: "No pudimos recuperar su cuenta" e "Intentar de nuevo"', ...);
testWidgets('intro: cinco bloques, cuatro promesas y "Comenzar actualización"', ...);
// 'Antes de empezar'
// 'Ya reconocimos su cuenta. Validaremos su identidad, contactos y domicilio fiscal.'
// Identidad / Validación biométrica con el SAIME
// Contactos / Correo y teléfono verificados
// Documentos / Cédula y foto del rostro al expediente
// Domicilio / Registro y confirmación de su dirección
// Seguridad / Clave y biometría del teléfono
// Se conserva su usuario actual, No se crea una cuenta nueva,
// No necesita crear una clave nueva, Su avance se guarda y puede seguir después
// expect(find.textContaining('Paso'), findsNothing);
testWidgets('la consulta no queda en el historial del atrás', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/account_lookup_screen_test.dart test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL por los textos en tú.

- [ ] **Step 3: Implementar**

- `AccountLookupScreen`: fondo `AppColors.neutral50`, `SeniatLoader` de ancho 84 y textos en usted.
  El resultado usa el ícono `shieldCheck` en círculo `brand50`. Recibe `String? rif`, que el router
  toma de `data.registryStatus`.
- En el router, `onFinished` siempre usa `pushReplacement` o `go`: nunca deja la consulta debajo.
- `ActivationChecklistScreen`: `ProcessScaffold.at(process, showsStepLabel: false, ...)` con
  `ListRow` sin borde y la lista de promesas en una caja `neutral100`. Se quitan los pasos numerados
  y los parámetros que ya no se usen.
- `onStart` lleva a `OnboardingRoutes.identity`.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router/onboarding_order_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 account lookup and intro"
```

### Task 4: Identidad y resultado del SAIME

**Files:**
- Modify: `identity_card_screen.dart`, `liveness_screens.dart`, `onboarding_routes.dart`
- Test: `existing_person_v3_test.dart`, `new_person_v3_test.dart`

**Interfaces:**
- Produces: `IdentityCardScreen({required ProcessStep process, ...})`;
  `LivenessFailureView({required process, required outcome, required onRetry, VoidCallback? onBack, bool forUpdate = false})`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('identidad: tarjeta, datos, alerta y botón del SAIME', ...);
// 'Su cédula asociada a la cuenta'
// 'Datos del SENIAT y del SAIME. No se editan aquí.'
// 'Usuario <usuario>', 'Nacionalidad', 'Cédula', 'Fuente', 'Estado de la cuenta'
// 'Validaremos con el SAIME, en vivo, que usted es el titular. La imagen de la prueba no se guarda.'
// 'Validar mi identidad con el SAIME'
// '¿Los datos no le corresponden?' y 'Reportar discrepancia'
testWidgets('el botón espera el captcha', ...);
testWidgets('ya verificada, sigue al correo sin prueba de vida', ...);
testWidgets('sin verificar, sigue a la prueba de vida', ...);
testWidgets('SAIME sin servicio: textos e "Intentar de nuevo"', ...);
// 'Servicio del SAIME no disponible'
// 'No está disponible en este momento. Intente más tarde.'
// expect(find.textContaining('asistida'), findsNothing);
// expect(find.text('Volver'), findsNothing);
testWidgets('sin coincidencia: "Reintentar" y "Volver"', ...);
// 'No hubo coincidencia'
// 'La prueba de vida no pudo verificar su identidad con el SAIME.'
// expect(find.textContaining('asistida'), findsNothing);
testWidgets('el resultado no muestra "Paso 1 de 7"', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

- `IdentityCardScreen` sobre `ProcessScaffold.at`, en el orden del prototipo y con `CaptchaField`
  antes del botón. `onSubmit` no cambia. Sale la vista anterior: esta pantalla solo la usa este
  camino.
- `LivenessFailureView`: con `forUpdate`, los textos de arriba, `showsStepLabel: false`, botón
  primario «Intentar de nuevo» o «Reintentar» y, sin coincidencia, un secundario «Volver» que llama
  a `onBack`. «Soy nuevo» no cambia.
- Router: `_livenessResultScreen` pasa `forUpdate` y un `onBack` que vuelve a
  `OnboardingRoutes.liveness` con `pushReplacement`. Se borra la rama de `StepResultScreen`, salvo
  para `_processFor` en `null`.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router/onboarding_order_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 identity and SAIME result"
```

### Task 5: Contactos con los datos del padrón

**Files:**
- Modify: `contact_verification_screens.dart`, `onboarding_routes.dart`
- Test: `existing_person_v3_test.dart`

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('el correo del padrón arranca en el campo y "Enviar código" activo', ...);
testWidgets('el teléfono del padrón arranca enmascarado', ...);
// initialValue '04141234567' => controller.text == '0414 123 4567'
testWidgets('sin dato en el padrón queda el placeholder', ...);
testWidgets('con el código aceptado se escribe en la ficha', ...);
// verify(() => updates.updateEmail('a@b.com')).called(1);
testWidgets('si el PUT falla, el error va en la pantalla del código', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL en el teléfono, que hoy llega sin máscara.

- [ ] **Step 3: Implementar**

En `_ContactInputScreenState`, el `initialValue` de un teléfono pasa por `PhoneMaskFormatter.mask` al
crear el controlador. El comentario de `_emailScreen` y `_phoneScreen` deja de decir «Solo lo que
ya escribió la persona»: en este camino es el dato del padrón. `confirmEmail` y `confirmPhone` no
cambian.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router/onboarding_order_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): prefill contacts from the registry"
```

### Task 6: Domicilio, `ob-ex-domicilio`

**Files:**
- Modify: `onboarding_notifier.dart`, `address_form_screen.dart`, `onboarding_routes.dart`
- Test: `onboarding_notifier_test.dart`, `existing_person_v3_test.dart`, `onboarding_order_test.dart`

**Interfaces:**
- Produces: en `AddressFormScreen`, `Future<String?> Function(FiscalAddress)? onConfirm`: devuelve
  `null` o el mensaje de error. `submitAddress` no repite un domicilio ya confirmado.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
// onboarding_notifier_test.dart
test('loadAccountIdentity precarga el domicilio del padrón sin confirmarlo', ...);
// data.address == registrado; data.addressConfirmed == false
test('sin domicilio o con los catálogos caídos, el formulario queda vacío y la '
    'cuenta carga igual', ...);
// La identidad se carga; data.address == const FiscalAddress()
test('confirmar dos veces el mismo domicilio manda un solo PUT', ...);
// verify(() => updates.updateFiscalAddress(any())).called(1);
test('con otro domicilio manda otro PUT', ...);

// existing_person_v3_test.dart
testWidgets('confirma en el lugar: sello, y a los 1,8 s sigue', ...);
testWidgets('mientras se guarda, el botón carga y no se envía dos veces', ...);
testWidgets('si el PUT falla: error, sin sello, y reintentar funciona', ...);
// expect(find.byKey(const Key('address_form_error')), findsOneWidget);
// expect(find.byType(AddressConfirmedCard), findsNothing);
// onConfirmed nunca se llamó

// onboarding_order_test.dart
testWidgets('el domicilio no pasa por la constancia ni por la firma', ...);
// La siguiente pantalla es la revisión.
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/onboarding_notifier_test.dart test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

- `loadAccountIdentity`: después de guardar la identidad, si `writesToRegistry`, pide
  `taxpayerUpdateRepositoryProvider.fiscalAddress()` y guarda el resultado en `address` con
  `addressConfirmed: false`. Un `Error` o un `null` no cortan: quedan los campos vacíos. Va antes de
  devolver `Success`, porque `FiscalAddressFields` lee `initial` una sola vez al montarse.
- `submitAddress`: en este camino, con `addressConfirmed` en `true` devuelve `Success` sin escribir.
  `setAddress` ya baja la marca si el domicilio cambia.
- `AddressFormScreen._submit`: con `onConfirm`, marca `_isSaving`, espera, y con mensaje lo muestra
  en un `InfoBanner.error` con `Key('address_form_error')`; sin mensaje sigue como hoy. El botón
  usa `isLoading: _isSaving`.
- Router: `onReview` guarda con `setAddress`; `onConfirm`, solo en `existingUser`, llama a
  `submitAddress` y devuelve `failureOrNull?.message`.
- Se borran `addressReview`, `addressDone`, `_addressReviewScreen` y `_AddressDoneScreen` de
  `onboarding_routes.dart`. `AddressReviewScreen` y `AddressReceiptCard` siguen: los usa Perfil.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router test/features/profile`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): in-place address confirmation on the registry"
```

### Task 7: Revisión, `ob-ex-revision`

**Files:**
- Modify: `information_review_screen.dart`, `onboarding_routes.dart`
- Test: `existing_person_v3_test.dart`, `onboarding_order_test.dart`

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('cinco filas, y solo tres se pueden tocar', ...);
// 'Revise su información'
// 'Puede editar cualquier sección antes de confirmar.'
// Identidad: '<cédula>, <nombre>' / 'Validada con el SAIME'
// Contactos: '<correo>, verificado' / '<teléfono>, verificado'
// Expediente: 'Cédula adjuntada al expediente' / 'Fotografía del rostro incorporada'
// Domicilio fiscal
// Seguridad: 'Usuario: <usuario>' / 'Clave sin cambios'
// Identidad y Expediente sin onTap; Contactos, Domicilio y Seguridad con él
testWidgets('un contacto sin confirmar dice "pendiente"', ...);
testWidgets('con la clave cambiada, Seguridad dice "Clave actualizada"', ...);
testWidgets('alerta de términos y "Todo está correcto"', ...);
// 'Al confirmar acepta los términos de uso de datos, expediente digital y servicios del SENIAT.'
testWidgets('"Contactos" recorre correo y teléfono y vuelve', ...);
testWidgets('"Seguridad" abre la clave y vuelve al conservar', ...);
testWidgets('"Todo está correcto" lleva a la clave', ...);
testWidgets('con la clave ya elegida lleva a la biometría', ...);
testWidgets('con el domicilio sin confirmar lo pide antes de seguir', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

- `_v3` se parte en `_newPersonBody` y `_updateBody`, elegidos por `data.situation`.
- El router da `process: _updateProcess.at(7)` y conserva la lógica actual de `onContinue`.
- Se borra la rama con `OnboardingScaffold`, `_ReviewCard`, `_securitySummary` y `_hasSecurity`.
- Se limpian los callbacks vacíos: `onEditSecurity` pasa a nullable y deja de llamarse en «soy
  nuevo», y se borra el parámetro `error`, que nadie pasa.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router/onboarding_order_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 review for the existing person"
```

### Task 8: Clave, `ob-ex-contrasena`

**Files:**
- Modify: `password_screens.dart`, `onboarding_routes.dart`, `recovery_routes.dart`, `app_router.dart`
- Test: `existing_person_v3_test.dart`, `onboarding_order_test.dart`,
  `test/core/router/recovery_routes_test.dart`

**Interfaces:**
- Produces: `PasswordChoiceScreen({required process, required username, required onChoice, onBack})`;
  `RecoveryRoutes.passwordChanged`, el valor con que el flujo se cierra si la clave cambió;
  `RecoveryDocument? sessionRecoveryAccount(Ref ref)`.

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('textos y dos opciones', ...);
// '¿Desea actualizar su clave?', 'Su usuario es su RIF <usuario>.'
// 'Conservar mi clave actual' / 'Siga con la misma clave.'
// 'Actualizar mi clave' / 'Elija una clave nueva más segura.'
// 'Cambiar la clave cierra las sesiones en otros dispositivos y actualiza su acceso biométrico.'
testWidgets('"Conservar" sigue a la biometría', ...);
testWidgets('"Actualizar" abre el flujo de código con la cuenta de la sesión', ...);
// passwordRecoveryFlowProvider.fromSession == true
testWidgets('con la clave cambiada sigue a la biometría y la marca', ...);
// data.passwordChoice == PasswordChoice.update
testWidgets('desde la revisión, al cambiarla vuelve a la revisión', ...);
testWidgets('si abandona el flujo vuelve aquí sin marcar nada', ...);
// data.passwordChoice == null; '¿Desea actualizar su clave?' en pantalla
testWidgets('con el onboarding pendiente el guard deja entrar al flujo', ...);
testWidgets('sin RIF en la sesión usa la cédula de la identidad', ...);
// RecoveryDocument(type: RecoveryDocumentType.cedula, number: '12345678')
```

En `recovery_routes_test.dart`:

```dart
testWidgets('desde la sesión, al terminar cierra con passwordChanged', ...);
testWidgets('sin sesión, al terminar sigue devolviendo el usuario al login', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/core/router/recovery_routes_test.dart test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

- `app_router.dart`: `_sessionAccount` pasa a `sessionRecoveryAccount` en `recovery_routes.dart`.
- `recovery_routes.dart`: en `done`, con `fromSession`, `leave()` llama a `_finishAtLogin` con el
  resultado `passwordChanged`. El cierre desde Perfil no cambia porque nadie lee ese valor.
- `PasswordChoiceScreen` sobre `ProcessScaffold.at`, con `ListRow` para las opciones y
  `InfoBanner.info`. Se borran la vista anterior y `PasswordUpdateScreen`.
- Router, rama `update`, sin marcar nada antes de volver:

```dart
ref.read(passwordRecoveryFlowProvider.notifier).start(account: account);
final result = await context.push<Object?>(Routes.forgotPassword);
if (result != RecoveryRoutes.passwordChanged || !context.mounted) return;
notifier.choosePassword(PasswordChoice.update);
_afterPasswordChoice(context, state);
```

- `account` es `sessionRecoveryAccount(ref)` o, sin RIF, la cédula de `data.identity`.
- `_afterPasswordChoice`: vuelve a la revisión con `returnTo`; si no, va a la biometría.
- Se borran `passwordUpdate`, `_passwordUpdateScreen` y `password_strength_meter.dart` si nadie más
  lo usa.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router test/features/recovery test/features/profile`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): real password change from the v3 process"
```

### Task 9: Biometría y confirmación

**Files:**
- Modify: `biometrics_screen.dart`, `onboarding_success_screen.dart`, `onboarding_routes.dart`
- Test: `existing_person_v3_test.dart`, `new_person_v3_test.dart`

- [ ] **Step 1: Escribir los tests que fallan**

```dart
testWidgets('confirmación: textos, usuario, logros e "Ir al inicio"', ...);
// 'Su cuenta está actualizada'
// '<nombre>, ya puede usar todos los servicios'
// 'Su usuario para ingresar' con accountUsername
// Identidad validada, Contactos verificados, Expediente actualizado,
// Domicilio confirmado, Seguridad configurada
// 'Completado'
testWidgets('"soy nuevo" sigue diciendo "Su cuenta está lista"', ...);
testWidgets('el atrás no sale de la confirmación', ...);
testWidgets('biometría v3 en este camino, y "Ahora no" sigue', ...);
testWidgets('quien activa una empresa sigue a la empresa al terminar', ...);
```

- [ ] **Step 2: Correrlos y ver que fallan**

Run: `fvm flutter test test/features/onboarding/presentation/existing_person_v3_test.dart`
Expected: FAIL.

- [ ] **Step 3: Implementar**

- `OnboardingSuccessScreen`: `process` pasa a `required`; el título sale de `data.situation`. Se
  borran la vista con `GradientHeader`, `_addressSummary`, `_usernameLabel` y el texto «Todos los
  datos mostrados son demostrativos».
- `BiometricsScreen`: se quitan el parámetro `v3` y la vista anterior.
- Router: `process: (…newUser ? _newAccountProcess : _updateProcess).completed`. `onGoHome` no cambia.

- [ ] **Step 4: Correr**

Run: `fvm flutter test test/features/onboarding test/core/router`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(onboarding): v3 biometrics and update confirmation"
```

### Task 10: Limpieza y cierre de la fase

**Files:**
- Modify: pantallas con rama `process == null`, `docs/features/onboarding.md`, `README.md` si cambia
  el índice, `docs/redesign-v3-backend-gaps.md`, la spec
- Delete: `address_picker_screen.dart` y lo que solo ella use, tras verificar con `grep`

- [ ] **Step 1: Listar lo que quedó sin uso**

Run: `grep -rn "OnboardingHeader(\|OnboardingScaffold(\|StepResultScreen(" lib | cut -d: -f1 | sort | uniq -c`

Por cada pantalla decidir con este criterio:
- La usa solo este camino: se borra la rama anterior y `process` pasa a `required`.
- La usa una empresa o Perfil (`OnboardingScaffold`, `ContactInputScreen`, `OtpVerificationScreen`,
  `AddressFormScreen`, `StepResultScreen`): se conserva hasta su fase.
- `AddressPickerScreen`, `SimulatedMap`, `AddressListItem`, `QrPlaceholder` y `TaskRow`: se borran
  si `grep` confirma que nadie los usa. Con ellos sale `registeredFiscalAddress`, si queda sin
  lectores.

- [ ] **Step 2: Actualizar la documentación**

- `docs/features/onboarding.md`: sección «"Ya tengo usuario" en el rediseño v3», con el proceso, los
  datos precargados, la clave real y el domicilio confirmado en el lugar. Corregir o quitar las
  decisiones que dejaron de ser ciertas: «Sin pantallas de solo captcha», «Confirmar el domicilio es
  un envío», «Ambas ramas de contraseña pasan por biometría».
- `docs/redesign-v3-backend-gaps.md`, sección «Persona existente (fase 3, 2026-11-03)»: captcha en
  login e identidad, usuario del portal, fecha de la validación, fotos sin endpoint, domicilio de 14
  campos, clave por código sin «Clave actual», aviso de seguridad por correo. En la fase 2, la fila
  de «Validación asistida» pasa a: la validación es solo con el SAIME; no se muestra.
- Spec, tabla «Real y simulado»: la fila `ob-ex-*` deja de tener la clave como simulada. Se anota
  que `cita-asistida` de la fase 10 no se enlaza desde el resultado del SAIME.

- [ ] **Step 3: Verificar**

Run: `make ci`
Expected: formato sin cambios, `No issues found!`, todos los tests en verde y APK compilado.

- [ ] **Step 4: Commit**

```bash
git add lib test docs README.md
git commit -m "docs(onboarding): close the v3 existing person phase"
```

- [ ] **Step 5: Revisión independiente.** Corre sobre el diff de la fase, con el foco de este plan.
  Lo que encuentre se corrige antes de cerrar. Después se presenta a Ezequiel la lista de huérfanas
  (P1, anexo B de la spec) y **se para**.
