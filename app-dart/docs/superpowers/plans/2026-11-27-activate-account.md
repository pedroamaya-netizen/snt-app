# «Activa tu cuenta» (diseño del 26/11): plan de implementación

> **Superado el 2026-11-30** por [2026-11-30-activate-account-seniatapp3.md](2026-11-30-activate-account-seniatapp3.md): las fases 1 y 2 de este plan están hechas (hasta `58996c61`); la 3 y la 4 siguen allá, según SeniatApp 3.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reemplazar «¿Cómo has usado el SENIAT hasta hoy?» por «Activa tu cuenta»: la persona escribe solo su cédula, la app decide si reactiva o crea la cuenta y le muestra su caso después del rostro.

**Architecture:** Los dos recorridos que ya existen no se reescriben. La reactivación (`AccountRecoveryFlow` sobre `/api/onboarding/process`) y «Soy nuevo» (`Onboarding.startNewAccount` sobre `/process/new-person`) se quedan como están. Una pantalla nueva en `/activate` recoge la cédula. El router la reparte encadenando las dos aperturas: primero `/process` y, ante 404, `/process/new-person`. Después del rostro, una vista compartida («Tu cuenta») presenta el caso, y cada recorrido sigue con sus pasos y los textos del diseño.

**Tech Stack:** Flutter 3.47 (fvm), Riverpod 3 con codegen, go_router 17, mocktail.

**Spec:** `../diseños/SeniatApp 2/CAMBIOS.md` (punto 1 y punto 3) y `src/app/v3/grupos/activar.tsx`, con los textos exactos en `SeniatApp - Cambios de textos desde el ZIP del 21-11 (26-11).xlsx`. Las decisiones de Ezequiel del 2026-11-27 están en *Global Constraints*. Los pedidos a backend son B-34, B-35 y B-36 (`docs/backend-pendientes.md`, sección 17).

## Global Constraints

- Reparto por cédula con la cadena `/process` → `/process/new-person` hasta que exista B-34 (Ezequiel, 2026-11-27).
- Nada del caso (nombre, usuario, empresas) se muestra antes del rostro. La pantalla de la cédula solo dice «ya activa» y, en otro caso, sigue al rostro.
- Las empresas en «Tu cuenta» esperan a B-35. Hasta entonces la sección no se pinta: nada simulado ([[no-demo-data-in-app]]). Cuando lleguen, se muestra el estado real: una empresa sin activar no dice «Vinculada».
- El domicilio antes de la clave, para quien tenía usuario, espera a B-36. Hasta entonces va después de la clave, como hoy.
- Datos personales de «Soy nuevo»: se piden **solo** si el registro responde que al SAIME le falta un campo.
- Accesos rápidos sin sesión y la lámina 6 de la bienvenida: **no se implementan** (`ACCESOS_RAPIDOS = false`).
- Los caminos de empresa (`startCompanyPath` con `existingUser` y `newRif`) quedan **sin entrada**, pero no se borran en este plan. La activación de la empresa desde la sesión (`/empresa/sin-activar`) sigue igual.
- Cédula solo `V` o `E`, de 6 a 8 dígitos.
- Encabezado de proceso de los dos recorridos: `ProcessStep(name: 'Activa tu cuenta', step: n, total: 5)`. Los pasos se numeran en el orden en que se ven: «Tu cuenta», correo, teléfono, y luego domicilio y clave en el orden de cada recorrido.
- Captcha: el mismo captcha por riesgo de hoy (`captchaGateProvider`). La pantalla lo muestra solo cuando el backend lo pidió.
- Reglas de CLAUDE.md: textos con acentos, nada de colores ni tamaños literales, las pantallas no navegan solas, dartdoc en todo miembro público y `make ci` en verde antes de cada commit (`make gen` si se toca un notifier).
- Trabajo por fases: al cerrar cada fase, `make ci` con la salida real y parar a revisar con Ezequiel ([[phased-work-with-real-output]]).

## Review Focus

1. **Persona nueva que reintenta:** cada apertura gasta del contador de captcha (tope de 2 por cédula en 15 min). Si en el segundo intento se repite `/process`, gasta dos aperturas y le pide dos captchas seguidos. Lo que se espera: después de un 404 de `/process` para esa cédula, los reintentos van directo a `new-person`. Lo cubre el test `remembers new person per serial` (Task 2.2).
2. **El captcha se pide en la segunda apertura de la cadena:** `/process` respondió 404 con el token ya gastado y `new-person` responde `CAPTCHA_REQUIRED`. Lo que se espera: el campo muestra el captcha con su aviso, y el siguiente «Continuar» abre solo `new-person`. Test `asks captcha again when new-person requires it` (Task 2.2).
3. **Atrás desde el rostro:** la pantalla del rostro se apila sobre `/activate` y ya no sobre la intro de cada recorrido. Lo que se espera: «Atrás» vuelve a la cédula con el número escrito, y salir del recorrido lleva al login, no a una pantalla vacía. Test `back from liveness returns to activate` (Task 2.2).
4. **SAIME sin nombre:** `fullName` puede llegar en `null` en las dos identidades. Lo que se espera: «Encontramos tu cuenta» y «Vamos a crear tu cuenta», sin «null,» ni una coma suelta. Tests `title without name` (Task 3.1).
5. **Cédula en el padrón sin RIF** (409 `already_in_registry`, pendiente 5.1): lo que se espera es el texto del servidor en el campo de la cédula, sin avanzar ni quedar trabado. Test `registry without rif shows server message` (Task 2.2).

---

## Fase 1 · Textos que no dependen de nada

### Task 1.1: Tarjeta del login

**Files:**
- Modify: `lib/features/auth/presentation/screens/login_screen.dart` (líneas 37, 73, 452, 865-905, en los textos y los dartdoc)
- Modify: `test/features/auth/presentation/login_screen_test.dart` (líneas 244, 282, 532)
- Modify: `test/core/widgets/featured_card_test.dart` (líneas 12, 16, 101)

- [ ] **Step 1:** En los tests, cambia los textos esperados. Título y `semanticLabel`: `'Activa tu cuenta'`. Subtítulo: `'Con tu cédula, en pocos minutos'`.
- [ ] **Step 2:** `fvm flutter test test/features/auth/presentation/login_screen_test.dart test/core/widgets/featured_card_test.dart`. Expected: FAIL, porque no encuentra «Activa tu cuenta».
- [ ] **Step 3:** En `login_screen.dart` cambia el título, el `semanticLabel` y el subtítulo de la tarjeta, y los dartdoc que citan el texto viejo.
- [ ] **Step 4:** Corre los mismos tests. Expected: PASS.
- [ ] **Step 5:** Commit `feat(auth): rename the login card to Activa tu cuenta`.

### Task 1.2: Bienvenida

**Files:**
- Modify: `lib/features/welcome/presentation/screens/welcome_screen.dart:70-100` (`slides`) y el dartdoc de las líneas 450-451
- Modify: `lib/features/welcome/presentation/widgets/welcome_scenes.dart` (`WelcomeImages.firstTime` → `activate`, y las piezas y fichas de la lámina 2)
- Create: `assets/welcome/app-activar.webp` (copia de `../diseños/SeniatApp 2/public/bienvenida/app-activar.webp`)
- Delete: `assets/welcome/app-primera-vez-3.webp`, si ninguna otra escena la usa (comprobar con grep)
- Modify: `test/features/welcome/presentation/welcome_screen_test.dart` (líneas 170 y 423)

Textos exactos (`eyebrow` / `title` / `body`):
1. `Nuevo: SeniatApp` / `Lo primero: activa tu cuenta` / `Al abrir la app, toca **Activa tu cuenta** y escribe tu cédula. Toma pocos minutos.`
2. `Paso a paso` / `Tu cédula te lleva al paso que te toca` / `Si ya tenías usuario en el portal, lo conservas. Si es tu primera vez, lo creas.`
3. `Tu clave` / `Una sola clave para la app y el portal web` / `Al activar tu cuenta creas tu clave nueva. Desde ese momento entras con ella en los dos.`
4 y 5: sin cambios.

Lámina 2, en el sistema de coordenadas del diseño (`caja [x, y, w, h]` → `Rect.fromLTWH`, `frente` → `Offset`):
- Piezas: `(20,184,350,100)` en frente `(98,150)` con radio 16; `(24,299,342,70)` en `(98,160)`, radio 18; `(24,369,342,70)` en `(98,170)`, radio 18; `(24,439,342,87)` en `(98,180)`, radio 18.
- Fichas: `user` en `(58,132)`, arriba «Escribe tu cédula», abajo «Un solo dato». `scanFace` verde en `(196,300)`, arriba «Confirmas que eres tú», abajo «Con tu rostro».
- La lámina 2 del diseño anima las piezas en cascada (`cascada`). Si `WelcomePhoneSetup` no la tiene, ver cómo la resuelve `bienvenida-perspectiva.tsx` y agregarla como opción de la escena.

- [ ] **Step 1:** En los tests, cambia los textos esperados: `'2 de 5: Tu cédula te lleva al paso que te toca'` y `'Lo primero: activa tu cuenta'`. Agrega un test `slide two shows the activate capture` que busque un `Image` con `WelcomeImages.activate`.
- [ ] **Step 2:** `fvm flutter test test/features/welcome`. Expected: FAIL.
- [ ] **Step 3:** Cambia los textos, la imagen, las piezas y las fichas. Revisa el corte de línea del título 1 (el dartdoc de la línea 450 explica por qué está forzado) contra `https://app-facturacion-26.vercel.app/?lamina=1`.
- [ ] **Step 4:** `fvm flutter test test/features/welcome`. Expected: PASS. Mira la lámina 2 en el simulador y compárala con `?lamina=2&quieto=1`.
- [ ] **Step 5:** Commit `feat(welcome): adopt the 26/11 activation copy and capture`.

### Task 1.3: Ayuda (videos y preguntas)

**Files:**
- Modify: `lib/core/help/help_videos.dart:137-175` (videos `registro` y `reactivar`)
- Modify: `lib/features/support/presentation/screens/help_center_screen.dart:35-55`
- Test: el test existente de `help_videos` y el de `help_center_screen`

Valores exactos, de `grupos/ayuda.tsx` líneas 36-39 y 72-75:
- `registro`: título `Activar tu cuenta por primera vez`. Pasos: `Toca **Activa tu cuenta**.` · `Escribe tu cédula y toca **Continuar**.` · `Confirma que eres tú con tu rostro.` · `La app te dice que vas a crear tu cuenta.` · `Confirma tu correo y tu teléfono con un código.` · `Crea tu usuario y tu clave.` · `Listo: tu cuenta está activa y ves tu usuario.` Marcas: `[0, 5.2, 8.4, 11.6, 16.0, 19.4, 24.0]`.
- `reactivar`: el título no cambia. Pasos: `Toca **Activa tu cuenta**.` · `Escribe tu cédula y toca **Continuar**.` · `Confirma que eres tú con tu rostro.` · `Aquí ves tu usuario de siempre.` · `Confirma tu correo y tu teléfono con un código.` · `Crea tu clave nueva: sirve para la app y el portal web.` · `Listo: entras con tu usuario de siempre.` Marcas: `[0, 5.2, 8.4, 11.8, 16.2, 19.8, 24.6]`.
- Preguntas: la de «Ya tenía usuario del SENIAT, ¿cómo entro?» y la de «¿Mi clave de la app sirve en la web?» llevan el texto de las líneas 36 y 39 de `ayuda.tsx`.

- [ ] **Step 1:** Agrega asserts a los tests: el video `registro` tiene el título nuevo y 7 pasos, y la pregunta contiene `**Activa tu cuenta** y escribe tu cédula`.
- [ ] **Step 2:** Corre esos tests. Expected: FAIL.
- [ ] **Step 3:** Cambia los datos.
- [ ] **Step 4:** Corre esos tests. Expected: PASS.
- [ ] **Step 5:** Commit `feat(help): describe activation with the cedula`.

### Task 1.4: Textos de los pasos compartidos

**Files:**
- Modify: `lib/core/router/account_recovery_routes.dart:903-904` → `'Uso otro correo'` / `'Uso otro teléfono'`. Busca con grep los mismos textos en el onboarding y cámbialos igual.
- Modify: `lib/features/recovery/presentation/screens/recovery_new_password_screen.dart:172` → `'Es el mismo de siempre.'`
- Modify: `lib/core/widgets/password_ready_view.dart:170` → `'Desde ahora entras con esta clave en la app y en el portal web.'` (aplica también al cambio de clave del Perfil)
- Tests: `test/core/router/account_recovery_routes_test.dart:444,502,507`, `test/features/recovery/presentation/recovery_screens_test.dart:502,520`, `test/core/widgets/password_ready_view_test.dart:44,65`, `test/features/profile/presentation/change_password_screen_test.dart:96` y `test/features/onboarding/presentation/new_account_screens_test.dart:769`

- [ ] **Step 1:** Cambia los textos esperados en esos tests.
- [ ] **Step 2:** Corre esos tests. Expected: FAIL.
- [ ] **Step 3:** Cambia los textos en el código y en los dartdoc que los citan.
- [ ] **Step 4:** `make ci`. Expected: verde. Esto cierra la fase 1.
- [ ] **Step 5:** Commit `feat(onboarding): align shared step copy with the 26/11 design`. **Parar y revisar con Ezequiel.**

---

## Fase 2 · La pantalla de la cédula y el reparto

### Task 2.1: `ActivateAccountScreen`

**Files:**
- Create: `lib/features/onboarding/presentation/screens/activate_account_screen.dart`
- Delete: `lib/features/onboarding/presentation/screens/account_path_screen.dart` y su test
- Test: `test/features/onboarding/presentation/activate_account_screen_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ActivateAccountScreen extends StatefulWidget {
    const ActivateAccountScreen({
      required this.requiresCaptcha,
      required this.onContinue, // (letter 'V'|'E', number, captchaCode) -> error o null
      required this.onSignIn,
      this.onBack,
      super.key,
    });
    final bool requiresCaptcha;
    final Future<String?> Function(String letter, String number, String captchaCode) onContinue;
    final VoidCallback onSignIn;
    final VoidCallback? onBack;
  }
  ```

Contenido (`activar.tsx`, `Activar`):
- Título `Activa tu cuenta`. Subtítulo `Escribe tu cédula. Con ella encontramos tu cuenta y te llevamos al paso que te toca.`
- Campo «Cédula de identidad» con tipo `V`/`E` y número de hasta 8 dígitos. Ayuda: `Si tienes empresa, también empiezas aquí, con tu cédula.`
- Tres filas: (`userRound`, `Si ya tenías usuario en el portal`, `Lo conservas y creas tu clave nueva.`), (`keyRound`, `Si es tu primera vez`, `Creas tu usuario y tu clave.`), (`building2`, `Si eres accionista o representante`, `Tus empresas aparecen vinculadas a tu cuenta.`).
- `CaptchaField` solo si `requiresCaptcha`.
- Pie: «Continuar», deshabilitado con menos de 6 dígitos. Mientras espera la respuesta, la vista de carga dice `Buscando tu cuenta` / `Un momento, por favor.`. Ayuda del pie: `¿Ya activaste tu cuenta en SeniatApp?` + enlace `Inicia sesión`.
- El error que devuelve `onContinue` se pinta en el campo. Al editar, se borra (ver la trampa de `forceErrorText` en CLAUDE.md).
- Con menos de 6 dígitos, el error local es `Escribe tu número de cédula completo, de 6 a 8 números.`
- Sin «Personas de prueba»: es de la demo del diseño.

- [ ] **Step 1:** Tests:
  - `continue disabled under six digits`
  - `sends V and number to onContinue`
  - `shows the error returned by onContinue and clears it on edit`
  - `shows captcha only when required`
  - `sign in link calls onSignIn`
  - `survives text scale 1.6 at 320 px` (patrón de los tests `responsive` existentes)
- [ ] **Step 2:** Corre el test. Expected: FAIL, porque la clase no existe.
- [ ] **Step 3:** Implementa la pantalla con los componentes de `core/widgets` (mira cómo arman el campo de cédula `CedulaScanScreen` y la pantalla de cédula de «Soy nuevo»).
- [ ] **Step 4:** Corre el test. Expected: PASS.
- [ ] **Step 5:** Commit `feat(onboarding): add the Activa tu cuenta cedula screen`.

### Task 2.2: Reparto en el router

**Files:**
- Create: `lib/core/router/activation_routes.dart`, que reúne el reparto. Es composición de dos features, así que va en el router.
- Modify: `lib/core/router/onboarding_routes.dart:480-552`: `_pathScreen` monta `ActivateAccountScreen`. Se borran `AccountPath`, `_reactivateAccount` (si nadie más lo usa) y la rama de empresa de esa pantalla.
- Modify: `lib/core/router/account_recovery_routes.dart`: `_alreadyActiveScreen` toma los textos del diseño (ver abajo) y hace públicas las rutas que el reparto necesita empujar (`liveness`, `alreadyActive`, que ya lo son).
- Modify: `lib/core/router/onboarding_routes.dart:1623-1640`: el «Ya tienes una cuenta» de «Soy nuevo» lleva a la misma pantalla de «ya activa».
- Test: `test/core/router/activation_routes_test.dart` (armar con el patrón de `account_recovery_routes_test.dart`, repositorios con mocktail)

**Interfaces:**
- Consumes: `ActivateAccountScreen` (Task 2.1). Además `AccountRecoveryFlow.start(reactivating: true)`, `AccountRecoveryFlow.open(letter, number, captchaCode)` y `openRejection`, `Onboarding.selectProfile`, `selectSituation(AccountSituation.newUser)`, `setValidatedIdNumber` y `startNewAccount(document:, captchaCode:)`, que devuelve un `SessionOpening`.
- Produces:
  ```dart
  /// Recuerda, mientras viva la app, las cedulas que /process rechazo con
  /// 404: los reintentos van directo a new-person (Review Focus 1).
  @Riverpod(keepAlive: true)
  class ActivationRouteMemory extends _$ActivationRouteMemory {
    Set<String> build() => {};
    void rememberNewPerson(String serial);
  }
  Future<String?> activateWithCedula(BuildContext context, WidgetRef ref,
      String letter, String number, String captchaCode);
  ```

Algoritmo de `activateWithCedula` (`serial = '$letter-$number'`):
1. Si `serial` está en la memoria, ir al paso 4.
2. `start(reactivating: true)` y luego `open(...)`. Si `openRejection` es `alreadyActive`, empujar `AccountRecoveryRoutes.alreadyActive` y devolver `null`. Si es `documentNotFound`, `rememberNewPerson(serial)` e ir al paso 4 con `captchaCode: ''`: el token ya se gastó. Si hay otro error, devolverlo. Si no hay error, empujar `AccountRecoveryRoutes.liveness`.
3. (Fin de la rama de reactivación.)
4. «Soy nuevo»: `selectProfile(natural)`, `selectSituation(newUser)`, `setValidatedIdNumber` y `startNewAccount`. Según el resultado:
   - `SessionOpened` → empujar la ruta del rostro de «Soy nuevo» (`OnboardingRoutes.pathFor(OnboardingRoutes.liveness, AccountSituation.newUser)`).
   - `SessionAlreadyRegistered` → la pantalla de «ya activa».
   - `SessionOpeningWrongCaptcha` y `SessionOpeningFailed` → devolver el mensaje. Si es `captchaRequired`, el gate ya se encendió y la pantalla muestra el captcha.

Textos de «ya activa» (`act-ya-activa`):
- Título `Tu cuenta ya está activa`. Mensaje `Entra con tu usuario y tu clave. Son los mismos de la app y del portal web.`
- Botón principal `Iniciar sesión` (al login). Secundario `Recuperar mis datos de acceso` (lleva a `_restartAs(reactivating: false)`).

- [ ] **Step 1:** Tests:
  - `portal account goes to liveness`
  - `already active shows the screen without name`
  - `not found opens new person and goes to its liveness`
  - `remembers new person per serial` (el segundo intento no llama a `process.open`)
  - `asks captcha again when new-person requires it`
  - `registry without rif shows server message`
  - `back from liveness returns to activate`
  - `welcome Activar lands on activate`
- [ ] **Step 2:** Corre el test. Expected: FAIL.
- [ ] **Step 3:** Implementa `activation_routes.dart` y conecta `_pathScreen`. Después `make gen`.
- [ ] **Step 4:** `make test`. Expected: PASS. Ajusta los tests de rutas viejos que entraban por «¿Cómo has usado…?»; los que usaban la rama de empresa se borran con ella.
- [ ] **Step 5:** Docs: en `docs/features/onboarding.md` y `docs/features/recovery.md`, el reparto, la memoria por cédula, los caminos de empresa sin entrada y los pendientes B-34 a B-36. Después `make ci` y commit `feat(onboarding): route activation by cedula through the existing processes`. **Parar y revisar con Ezequiel; probar en el simulador con una cédula de cada caso en dev.**

---

## Fase 3 · «Tu cuenta» y el orden de los pasos

### Task 3.1: Vista compartida «Tu cuenta»

**Files:**
- Create: `lib/core/widgets/activation_case_view.dart`. Va en `core` porque la usan dos features.
- Test: `test/core/widgets/activation_case_view_test.dart`

**Interfaces:**
- Produces:
  ```dart
  class ActivationCaseView extends StatelessWidget {
    const ActivationCaseView({
      required this.process,     // ProcessStep 'Activa tu cuenta', paso 1 de 5
      required this.firstName,   // String?, puede faltar
      required this.username,    // String?: con valor = tenía usuario
      required this.onContinue,
      this.onBack,
      super.key,
    });
  }
  ```

Textos (`activar.tsx`, `Cuenta`). Llamamos «tenía usuario» al caso con `username` presente:
- Título, si tenía usuario: `'$firstName, encontramos tu cuenta'`; sin nombre, `Encontramos tu cuenta`. Si es nueva: `'$firstName, vamos a crear tu cuenta'`; sin nombre, `Vamos a crear tu cuenta`.
- Subtítulo, si tenía usuario: `Ya tenías usuario en el portal. Lo conservas y creas tu clave nueva.` Si es nueva: `Es tu primera vez en el SENIAT en línea. Te toma pocos minutos.`
- Si tenía usuario, `CredentialCard` con la etiqueta `Tu usuario` y la nota `Es el mismo de siempre.`
- Sección `Lo que sigue`:
  - `Correo y teléfono` — si tenía usuario: `Confirmas que siguen siendo tuyos con un código.`; si es nueva: `Los verificas con un código.`
  - `Domicilio fiscal` — `Lo confirmas o lo corriges.` / `Escribes dónde vives o trabajas.`
  - Si tenía usuario: `Clave nueva`; si es nueva: `Usuario y clave`. Descripción en los dos casos: `Sirven en la app y en el portal web.`
- Sin sección de empresas hasta B-35.

- [ ] **Step 1:** Tests:
  - `portal case shows username and Clave nueva`
  - `new case shows Usuario y clave without credential`
  - `title without name` (los dos casos)
  - `responsive` (escala 1.6 a 320 px)
- [ ] **Step 2:** Corre el test. Expected: FAIL.
- [ ] **Step 3:** Implementa la vista.
- [ ] **Step 4:** Corre el test. Expected: PASS.
- [ ] **Step 5:** Commit `feat(core): add the shared Tu cuenta activation view`.

### Task 3.2: Reactivación con el encabezado y los textos del diseño

**Files:**
- Modify: `lib/core/router/account_recovery_routes.dart`:
  - `_reactivateProcess` pasa a `ProcessStep(name: 'Activa tu cuenta', step: 1, total: 5)`.
  - Con `flow.reactivating` y sin `company` ni `pending`, la ruta `data` monta `ActivationCaseView`. En la recuperación y en el modo empresa sigue `RecoveredDataScreen`.
  - El paso de la clave dice `Crea tu clave nueva` / `Desde ahora entras con ella en la app y en el portal web.`, con el botón `Guardar mi clave`.
  - El final dice `Tu cuenta está activa` / `$firstName, ya entras en la app y en el portal web con tu usuario y tu clave.`, con la credencial (`Tu usuario` / `Úsalo con tu clave en la app y en el portal web.`), los logros `Identidad confirmada`, `Correo y teléfono verificados`, `Domicilio fiscal confirmado` y `Clave nueva creada`, y el botón `Ir al inicio`.
- Test: `test/core/router/account_recovery_routes_test.dart`

**Interfaces:**
- Consumes: `ActivationCaseView` (Task 3.1). `RecoveredPerson` da el nombre y el usuario; leer sus campos.

- [ ] **Step 1:** Tests:
  - `reactivation shows Tu cuenta after liveness`
  - `recovery still shows recovered data`
  - `password step uses Guardar mi clave`
  - `done screen says Tu cuenta está activa`
- [ ] **Step 2:** Corre los tests. Expected: FAIL.
- [ ] **Step 3:** Implementa.
- [ ] **Step 4:** Corre los tests. Expected: PASS.
- [ ] **Step 5:** Commit `feat(recovery): present reactivation as Activa tu cuenta`.

### Task 3.3: «Soy nuevo»: «Tu cuenta», datos personales solo si faltan y textos

**Files:**
- Modify: `lib/features/onboarding/domain/new_person_repository.dart`: nueva variante `NewPersonRegistrationMissingPersonalData` de `NewPersonRegistration`, con `field` (el nombre del campo en el cuerpo).
- Modify: `lib/features/onboarding/data/new_person_repository_impl.dart:124-150`: un 400 cuyo mensaje, normalizado, contiene `'su verificacion de identidad no lo incluye'` se convierte en esa variante. Es la clave `onboarding.new_person.field_required` de auth-service, que llega sin `code`; el campo va entre comillas en el texto. La constante se agrega a `ProcessErrors`.
- Modify: `lib/core/router/onboarding_routes.dart`:
  - Ruta nueva `OnboardingRoutes.account`, después de la identidad confirmada, con `ActivationCaseView` sin usuario.
  - Tras el teléfono, se va al domicilio (ya no a `personalData`).
  - El domicilio registra sin datos personales. Ante `NewPersonRegistrationMissingPersonalData`, empuja `personalData` y, al guardar, vuelve a registrar con el mismo domicilio y los datos.
  - `_newAccountProcess` pasa a `ProcessStep(name: 'Activa tu cuenta', total: 5)`.
  - La clave dice `Crea tu usuario y tu clave` / `Con ellos entras en la app y en el portal web.`, con el botón `Crear mi cuenta`.
  - El final usa los textos de la Task 3.2, con el logro `Usuario y clave creados`.
- Tests: `test/features/onboarding/data/new_person_repository_impl_test.dart` (o el que mapea `register`), `test/features/onboarding/presentation/new_person_v3_test.dart` y `new_account_screens_test.dart`

**Interfaces:**
- Consumes: `ActivationCaseView` (Task 3.1) y `Onboarding.checkProcessIdentity()`, que deja `fullName` en `state.identity`.
- Produces: `final class NewPersonRegistrationMissingPersonalData extends NewPersonRegistration { const NewPersonRegistrationMissingPersonalData(this.field); final String field; }`

- [ ] **Step 1:** Tests:
  - DTO: `field_required maps to missing personal data` (el cuerpo es el de `messages.properties:149` con `'birthDate'`).
  - Flujo:
    - `new person shows Tu cuenta after liveness`
    - `phone goes to address without personal data`
    - `missing personal data asks for it and resubmits the same address`
    - `complete SAIME data never shows personal data`
- [ ] **Step 2:** Corre los tests. Expected: FAIL.
- [ ] **Step 3:** Implementa. Después `make gen` si tocaste el notifier.
- [ ] **Step 4:** `make ci`. Expected: verde.
- [ ] **Step 5:** Docs: actualiza `docs/features/onboarding.md` con el orden nuevo y los datos personales condicionales. Commit `feat(onboarding): present new person as Activa tu cuenta and ask personal data only when missing`. **Parar y revisar con Ezequiel; probar «Soy nuevo» y la reactivación de punta a punta en dev.**

---

## Fase 4 · Lo que espera a backend

No se planea en detalle hasta que el contrato esté en `origin/develop` (revisar `docs/api-docs`). Lo que sí está decidido:

- **B-35 · Empresas:** `ActivationCaseView` y el final suman la sección `Tus empresas`. Cada fila lleva razón social, `RIF …, cargo` y la etiqueta del estado real: `Vinculada` solo si la empresa está activada; si no, `Sin activar`. Debajo va la alerta `Las encontramos en el SAREN con tu cédula. Al terminar, las ves en **Mis empresas** con tu rol.` Cada empresa entra en `Mis empresas` con su estado. Para entrar a una sin activar sigue el bloqueo `/empresa/sin-activar`.
- **B-36 · Domicilio antes de la clave:** en la reactivación, el domicilio pasa antes de la clave y se manda con el `sessionToken`. Se quita el `PUT addresses/me` posterior en ese caso, y se cierra el 4.2.
- **B-34 · Servicio único:** `activateWithCedula` llama una sola vez y reparte por el caso que devuelva. Se borra `ActivationRouteMemory`.
