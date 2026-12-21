# Detección de entornos comprometidos (SEG-APP-003-01) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que la app detecte root o jailbreak, inyección (Frida, Xposed), depurador y emulador, y
que con inyección, depurador o emulador en prod frene el ingreso, la activación, la recuperación,
la prueba de vida, la vinculación de la biometría, la firma con la llave del teléfono, la solicitud
del certificado y el cambio de contacto. El root solo avisa, una vez por ejecución.

**Architecture:**
- Kotlin y Swift responden `environmentSignals` por el canal `com.dlink.seniat/runtime`: una lista
  de textos (`root`, `hooking`, `debugger`, `emulator`). Cada chequeo va en su propio `try`.
- En Dart, una función pura (`verdictFor`) convierte las señales en un veredicto. Un provider
  `keepAlive` (`environmentCheckProvider`) guarda el veredicto, que nunca baja de bloqueo, y si el
  aviso de root ya se aceptó.
- `bootstrap()` lo resuelve junto a la firma. Antes de cada operación sensible, el llamador invoca
  `checkBeforeSensitive()`: vuelve a consultar el canal, muestra la hoja que toque por un
  `EnvironmentPrompter` (el Navigator del router) y devuelve si la operación sigue.
- El guard del router lee el veredicto dentro del `redirect`, solo sin sesión, como la firma.

**Tech Stack:** Kotlin (`/proc`, `android.os.Debug`), Swift (`dyld`, `sysctl`), Dart con Riverpod 3
y codegen, go_router 17, mocktail.

**Spec:** `docs/superpowers/specs/2026-12-14-runtime-environment-checks-design.md`

## Global Constraints

- **Política:**
  - `hooking`: bloquea siempre (`SEG-01`);
  - `debugger`: bloquea fuera de `kDebugMode` (`SEG-02`);
  - `emulator`: bloquea solo con flavor `prod` (`SEG-03`);
  - `root`: aviso, nunca bloquea.

  Si hay varias señales de bloqueo, el código lo elige la primera en el orden
  hooking, debugger, emulator.
- **Un fallo nunca bloquea.** Una excepción del canal, una respuesta que no es lista o un texto
  desconocido cuentan como «sin señal».
- **El bloqueo no baja en la ejecución.** Un veredicto `EnvironmentBlocked` registrado se mantiene
  aunque la consulta siguiente no vea la señal.
- **El aviso de root sale una vez por ejecución.** Se guarda en memoria, nunca en disco.
- **Firma antes que entorno.** Si los dos bloquean, se muestra el aviso de la firma.
- **No se toca una sesión abierta.** El guard del router actúa solo con
  `SessionStatus.unauthenticated`. Con sesión no redirige `/activate/...` ni `/forgot-info/...`.
- Sin paquetes nuevos (CLAUDE.md §2), sin permisos nuevos y sin `<queries>`. No hay tests JVM:
  agregarlos pediría `junit`, una dependencia nueva que no está aprobada.
- El canal no escribe en el log ni devuelve rutas o detalles: solo los cuatro textos.
- **Textos exactos** (tuteo, con tildes):
  - Bloqueo por inyección o depurador:
    - título: «No podemos continuar en este teléfono»;
    - cuerpo: «Detectamos una herramienta que puede alterar SeniatApp mientras la usas. Por tu
      seguridad, esta operación no está disponible. Cierra esa herramienta y vuelve a abrir la
      app.»
  - Bloqueo por emulador:
    - título: «SeniatApp no funciona en emuladores»;
    - cuerpo: «Para iniciar sesión y hacer operaciones sensibles, usa SeniatApp en un teléfono.»
  - Los dos avisos de bloqueo llevan la línea «Código: SEG-0N» y el botón «Entendido». La
    pantalla del router usa «Volver» en lugar de «Entendido».
  - Aviso de root:
    - título: «Tu teléfono tiene permisos de administrador»;
    - cuerpo: «Este teléfono tiene root o jailbreak. Eso hace que tus datos estén más expuestos a
      otras apps. Puedes seguir, pero te recomendamos no usar SeniatApp en un teléfono
      modificado.»;
    - botones: «Entendido, continuar» y «Cancelar».
  - Mensaje de la operación frenada, donde el llamador ya tiene un hueco de error:
    `environmentStoppedMessage = 'La operación no se completó.'`
- Comentarios en español sin tildes; textos de usuario con tildes. Identificadores y commits en
  inglés, con `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Commits en la rama `feat/runtime-environment-checks` del repo principal, no en un worktree (ver la
  memoria `worktree-hook-breaks-fvm`). Tras tocar un `@riverpod`, correr `make gen` antes de
  commitear.
- No hacer push ni tocar Plane sin la aprobación de Ezequiel.

## Review Focus

1. **Frida conectado después del arranque**, con el login ya abierto en limpio. Tocar «Iniciar
   sesión» muestra la hoja `SEG-01`, no llama al repositorio y deja el login con el aviso y el
   botón deshabilitado. Test en Task 5.
2. **Reactivación pendiente con sesión y bloqueo.** El router no redirige
   `/forgot-info/pending`. La prueba de vida no crea la transacción en SAIME y queda en
   `startFailed` con «Reintentar» y la salida de siempre. Tests en Tasks 5 y 6.
3. **Login con huella vinculada, root y lanzamiento automático.** No aparece el diálogo biométrico
   solo. Al tocar la huella sale primero la hoja de root. Con «Cancelar» no se pide la biometría.
   Test en Task 5.
4. **Firma y entorno bloqueando a la vez.** El router manda a `Routes.unofficialApp` y el login
   muestra `UnofficialAppNotice`, no el aviso de entorno. Test en Task 5.
5. **Vincular desde `link_phone_screen` con la clave retenida.** Si el chequeo frena, la clave
   retenida no se pierde, porque el chequeo va antes de `held.take()`, y un reintento después de
   reabrir la app no la vuelve a pedir. Test en Task 7.

---

### Task 1: Señales, veredicto y servicio en Dart

**Files:**
- Create: `lib/core/device/environment_signal.dart`
- Modify: `lib/core/device/runtime_environment_service.dart`: interfaz y
  `PlatformRuntimeEnvironmentService`
- Test: `test/core/device/environment_signal_test.dart`, `test/core/device/runtime_environment_service_test.dart`

**Interfaces:**
- Produces:
  ```dart
  enum EnvironmentSignal { root, hooking, debugger, emulator }
  Set<EnvironmentSignal> parseEnvironmentSignals(Object? raw);
  sealed class EnvironmentVerdict { const EnvironmentVerdict(); }
  final class EnvironmentClear extends EnvironmentVerdict
  final class EnvironmentRootWarning extends EnvironmentVerdict
  final class EnvironmentBlocked extends EnvironmentVerdict {
    const EnvironmentBlocked(this.signal);
    final EnvironmentSignal signal;
    String get code; // SEG-01 hooking, SEG-02 debugger, SEG-03 emulator
  }
  EnvironmentVerdict verdictFor(
    Set<EnvironmentSignal> signals, {
    required bool isProd,
    bool debugBuild = kDebugMode,
  });
  EnvironmentVerdict escalate(EnvironmentVerdict previous, EnvironmentVerdict next);
  // en RuntimeEnvironmentService:
  Future<Set<EnvironmentSignal>> environmentSignals();
  ```
  - Las tres clases de veredicto llevan `==` y `hashCode` por valor, para los tests.
  - `escalate` devuelve `previous` si es `EnvironmentBlocked`; si no, devuelve `next`.
  - `debugBuild` existe solo para probar la regla del depurador: en `flutter test`, `kDebugMode`
    es `true`.

- [ ] **Step 1: Escribir los tests que fallan** en `environment_signal_test.dart`:
  - `verdictFor` como tabla de casos. Cada caso es (señales, `isProd`, `debugBuild`) → esperado:

    | Señales | `isProd` | `debugBuild` | Esperado |
    |---|---|---|---|
    | `{}` | `false` | `false` | `EnvironmentClear()` |
    | `{root}` | `false` | `false` | `EnvironmentRootWarning()` |
    | `{hooking}` | `false` | `false` | `EnvironmentBlocked(hooking)` |
    | `{debugger}` | `false` | `false` | `EnvironmentBlocked(debugger)` |
    | `{debugger}` | `false` | `true` | `EnvironmentClear()` |
    | `{emulator}` | `false` | `false` | `EnvironmentClear()` |
    | `{emulator}` | `true` | `false` | `EnvironmentBlocked(emulator)` |
    | `{root, emulator}` | `true` | `false` | `EnvironmentBlocked(emulator)` |
    | `{root, hooking, debugger, emulator}` | `true` | `false` | `EnvironmentBlocked(hooking)` |
    | `{debugger, emulator}` | `true` | `false` | `EnvironmentBlocked(debugger)` |
    | `{root, debugger}` | `false` | `true` | `EnvironmentRootWarning()` |

  - `EnvironmentBlocked(hooking).code == 'SEG-01'`, `debugger` → `'SEG-02'`, `emulator` →
    `'SEG-03'`.
  - `escalate`:
    - `(Blocked(hooking), Clear())` → `Blocked(hooking)`;
    - `(Blocked(emulator), Blocked(hooking))` → `Blocked(emulator)`;
    - `(RootWarning(), Blocked(debugger))` → `Blocked(debugger)`;
    - `(Clear(), RootWarning())` → `RootWarning()`.
  - `parseEnvironmentSignals`:
    - `['root', 'hooking']` → `{root, hooking}`;
    - `['root', 'magisk', 7]` → `{root}`;
    - `null` → `{}`;
    - `'root'` → `{}`;
    - `{'a': 1}` → `{}`.
- [ ] **Step 2: Sumar los tests del servicio** en `runtime_environment_service_test.dart`, con
  `TestDefaultBinaryMessengerBinding` sobre `com.dlink.seniat/runtime`:
  - `environmentSignals` que responde `['debugger', 'emulator']` da `{debugger, emulator}`;
  - `PlatformException` da `{}`;
  - `MissingPluginException` da `{}`;
  - `null` da `{}`.
- [ ] **Step 3: Correr los tests y ver que fallan.** Correr
  `fvm flutter test test/core/device/environment_signal_test.dart test/core/device/runtime_environment_service_test.dart`.
  Esperado: FAIL, porque los símbolos no existen.
- [ ] **Step 4: Implementar** `environment_signal.dart` y el método del servicio
  (`invokeMethod<Object?>('environmentSignals')` con `on Object` que devuelve `{}`). Dentro de
  `verdictFor`, la condición del depurador es `!debugBuild && ...`.
- [ ] **Step 5: Correr los tests.** El mismo comando; esperado PASS. Después, `make analyze` con 0
  issues.
- [ ] **Step 6: Commit.** Mensaje: `feat(security): parse runtime environment signals into a verdict (SEG-APP-003-01)`.

### Task 2: Provider, hojas, prompter y arranque

**Files:**
- Create: `lib/core/device/environment_check.dart`, con el provider, `EnvironmentStatus`,
  `EnvironmentPrompter`, `isProdBuildProvider` y `environmentStoppedMessage`
- Create: `lib/core/widgets/environment_notice.dart`, con `EnvironmentBlockedNotice`,
  `showEnvironmentBlockedSheet`, `showRootWarningSheet` y `SheetEnvironmentPrompter`
- Modify: `lib/bootstrap.dart`. Sumar `resolveEnvironment(container)` al `Future.wait`, junto a
  `resolveAppSignature`, y el override del prompter en `appOverrides()`.
- Test: `test/core/device/environment_check_test.dart`, `test/core/widgets/environment_notice_test.dart`,
  `test/bootstrap_test.dart`

**Interfaces:**
- Consumes: todo lo que produce la Task 1.
- Produces:
  ```dart
  const environmentStoppedMessage = 'La operación no se completó.';
  @immutable final class EnvironmentStatus {
    const EnvironmentStatus({required this.verdict, this.rootWarningAccepted = false});
    final EnvironmentVerdict verdict;
    final bool rootWarningAccepted;
    bool get blocks => verdict is EnvironmentBlocked;
    /// Lanzar la biometria sola: sin bloqueo y sin un aviso de root pendiente.
    bool get allowsAutoPrompt;
  }
  abstract interface class EnvironmentPrompter {
    Future<void> showBlocked(EnvironmentBlocked verdict);
    Future<bool> confirmRoot(); // true = «Entendido, continuar»
  }
  @Riverpod(keepAlive: true) EnvironmentPrompter environmentPrompter(Ref ref); // lanza StateError sin override
  @Riverpod(keepAlive: true) bool isProdBuild(Ref ref); // AppConfig.flavor == Flavor.prod
  @Riverpod(keepAlive: true)
  class EnvironmentCheck extends _$EnvironmentCheck { // -> environmentCheckProvider
    EnvironmentStatus build(); // EnvironmentClear()
    void resolve(Set<EnvironmentSignal> signals); // escalate, sin hojas
    Future<bool> checkBeforeSensitive();
  }
  @visibleForTesting Future<void> resolveEnvironment(ProviderContainer container);
  // core/widgets/environment_notice.dart
  class EnvironmentBlockedNotice extends StatelessWidget { const EnvironmentBlockedNotice(this.verdict); }
  Future<void> showEnvironmentBlockedSheet(BuildContext context, EnvironmentBlocked verdict);
  Future<bool> showRootWarningSheet(BuildContext context); // false al cerrar sin elegir
  final class SheetEnvironmentPrompter implements EnvironmentPrompter {
    SheetEnvironmentPrompter(NavigatorState? Function() navigator);
  }
  ```
- `checkBeforeSensitive()` sigue este orden:
  1. Consulta `environmentSignals()`, calcula el veredicto con
     `verdictFor(isProd: ref.read(isProdBuildProvider))` y aplica `escalate`.
  2. Con `EnvironmentBlocked`, llama a `prompter.showBlocked` y devuelve `false`.
  3. Con un `EnvironmentRootWarning` no aceptado, llama a `prompter.confirmRoot()`. Si responde
     `true`, marca `rootWarningAccepted` y devuelve `true`. Si responde `false`, devuelve `false`
     y deja el aviso sin aceptar, para que vuelva a salir la próxima vez.
  4. Si no, devuelve `true`.

  El prompter se lee con `ref.read` solo cuando hace falta una hoja: con el veredicto limpio, nadie
  necesita hacerle override.
- `SheetEnvironmentPrompter` con el navigator en `null`: `showBlocked` no hace nada y `confirmRoot`
  devuelve `false`. La operación se frena sin hoja, que es lo seguro.
- Override en `appOverrides()`:
  `environmentPrompterProvider.overrideWith((ref) => SheetEnvironmentPrompter(() => ref.read(goRouterProvider).routerDelegate.navigatorKey.currentState))`.
  Es el mismo patrón que `SessionExpiryWatcher`. Si Riverpod lo rechaza como ciclo en ejecución (el
  router lee `environmentCheckProvider`), pasa a un widget del árbol de `bootstrap`. Dejarlo
  anotado en el commit.
- Las hojas usan `app_bottom_sheet.dart` y los componentes de `core/widgets`, sin colores ni
  tamaños literales.

- [ ] **Step 1: Escribir los tests que fallan** en `environment_check_test.dart`. Usar un
  `ProviderContainer` con el servicio simulado con mocktail, un prompter falso que registra las
  llamadas y responde lo que se le configure, e `isProdBuildProvider` con override.
  - `resolve({hooking})` deja `blocks == true` y no llama a ningún método del prompter.
  - `checkBeforeSensitive` con `{}` devuelve `true` y no lee el prompter: dejarlo sin override y
    esperar que no haya excepción.
  - Con `{hooking}`, devuelve `false` y llama una vez a `showBlocked(EnvironmentBlocked(hooking))`.
  - Con `{root}` y el prompter respondiendo `true`, devuelve `true`. Una segunda llamada devuelve
    `true` sin volver a llamar a `confirmRoot`: cuenta 1.
  - Con `{root}` y `false`, devuelve `false`. Una segunda llamada vuelve a llamar a `confirmRoot`.
  - Bloqueo que no baja: la primera llamada recibe `{hooking}` y devuelve `false`; la segunda
    recibe `{}` y también devuelve `false`, con `showBlocked` llamado dos veces.
  - Señal tardía: `resolve({})`, después `checkBeforeSensitive` recibe `{hooking}` y devuelve
    `false`, con `state.blocks == true`.
  - Emulador: con `isProdBuild` en `false` da `true`; con `isProdBuild` en `true` da `false`, con
    `SEG-03`.
  - Un servicio que lanza da `true` (un fallo nunca bloquea).
  - Casos de `allowsAutoPrompt`:
    - `Clear` → `true`;
    - `RootWarning` sin aceptar → `false`;
    - `RootWarning` aceptado → `true`;
    - `Blocked` → `false`.
- [ ] **Step 2: Escribir los tests de widgets** en `environment_notice_test.dart`:
  - `EnvironmentBlockedNotice` con `hooking` muestra el título y el cuerpo exactos y
    `Código: SEG-01`; con `emulator`, los textos del emulador y `SEG-03`.
  - `showRootWarningSheet`: «Entendido, continuar» devuelve `true`, «Cancelar» devuelve `false`, y
    cerrarla arrastrando devuelve `false`.
  - `showEnvironmentBlockedSheet` se cierra con «Entendido».
  - Grupo `responsive`: el aviso y las dos hojas con `textScaleFactor` 1.6 y 320 px de ancho, sin
    overflow.
- [ ] **Step 3: Escribir el test de bootstrap.** En `bootstrap_test.dart`,
  `resolveEnvironment(container)` con el servicio respondiendo `['hooking']` deja
  `environmentCheckProvider.blocks == true`. Con un servicio que lanza, queda `EnvironmentClear()`.
- [ ] **Step 4: Correr los tests y ver que fallan.** Correr los tres archivos. Esperado: FAIL.
- [ ] **Step 5: Implementar** y correr `make gen`.
- [ ] **Step 6: Correr los tests y el análisis.** Los tres archivos en PASS. Después
  `make analyze` (0 issues) y `make test` (todo en verde, para confirmar que el override de
  `appOverrides` no rompe los tests existentes).
- [ ] **Step 7: Commit.** Mensaje: `feat(security): keep a sticky environment verdict and prompt before sensitive operations`.

### Task 3: Señales en Android

**Files:**
- Create: `android/app/src/main/kotlin/com/dlink/seniat/EnvironmentSignals.kt`
- Modify: `android/app/src/main/kotlin/com/dlink/seniat/MainActivity.kt`. Sumar el caso
  `"environmentSignals"` al handler del canal runtime, junto a `isEmulator` y `signingStatus`.

**Interfaces:**
- Produces: `object EnvironmentSignals` con funciones puras sobre el texto leído de cada archivo.
  La lectura y la decisión van separadas, como en `SigningCertificateCheck.kt`.
  ```kotlin
  fun mapsShowHooking(maps: String): Boolean
  fun threadNamesShowHooking(names: List<String>): Boolean // gum-js-loop, pool-frida
  fun tracerPid(status: String): Int? // linea "TracerPid:"
  fun tcpListening(tcp: String, port: Int): Boolean // columna local_address en hex, st == "0A"
  fun collect(context: Context, isEmulator: Boolean): List<String>
  ```
- Señales:
  - **root:**
    - `su` en `/system/bin`, `/system/xbin`, `/sbin`, `/su/bin`, `/system/sbin`, `/vendor/bin` o
      `/data/local/xbin`;
    - `/data/adb/magisk` o `/sbin/.magisk`;
    - las propiedades `ro.debuggable` = `1` o `ro.secure` = `0`, leídas por reflexión con
      `android.os.SystemProperties.get`, nunca con `exec`.
  - **hooking:**
    - `/proc/self/maps` contiene `frida`, `gum-js`, `frida-gadget`, `XposedBridge`, `lspd` o
      `edxp`;
    - los nombres de hilo en `/proc/self/task/*/comm`;
    - `Class.forName("de.robv.android.xposed.XposedBridge")` resuelve;
    - el puerto 27042 está escuchando.
    - Desde Android 10, las apps no pueden leer `/proc/net/tcp`. Si la lectura falla, se intenta
      `Socket().connect(InetSocketAddress("127.0.0.1", 27042), 150)`. Una conexión que se
      establece cuenta como hooking.
    - La spec lista `gadget`; se acota a `frida-gadget` porque `gadget` solo puede coincidir con
      librerías legítimas. Es decisión nuestra.
  - **debugger:** `Debug.isDebuggerConnected()`, `Debug.waitingForDebugger()` o `tracerPid != 0`.
  - **emulator:** el `isProbablyEmulator()` que ya existe.
- `collect` corre fuera del hilo principal (un `Thread` o un `Executor`), por el socket. La
  respuesta vuelve con `Handler(Looper.getMainLooper()).post { result.success(list) }`.
- Cada chequeo va en su propio `runCatching`. Nada va a Logcat.

- [ ] **Step 1: Implementar** `EnvironmentSignals.kt` y el caso del canal.
- [ ] **Step 2: Compilar.** Correr
  `fvm flutter build apk --debug --flavor dev -t lib/main_dev.dart --dart-define-from-file config/dev.json`.
  Esperado: `Built build/app/outputs/flutter-apk/app-dev-debug.apk`.
- [ ] **Step 3: Prueba rápida en SeniatQA.** `make run-dev` en el emulador, abrir el login e
  ingresar. Esperado: ni aviso ni hoja, porque el emulador no cuenta en dev, `kDebugMode` ignora el
  depurador y la imagen `playstore` no tiene root. Revisar además que
  `adb logcat | grep -i -E "frida|xposed|magisk"` no imprima nada de la app.
- [ ] **Step 4: Commit.** Mensaje: `feat(security): report root, hooking, debugger and emulator signals on Android`.

### Task 4: Señales en iOS

**Files:**
- Create: `ios/Runner/EnvironmentSignals.swift`
- Modify: `ios/Runner/AppDelegate.swift`. Sumar el caso `"environmentSignals"` al canal runtime.
- Modify: `ios/Runner.xcodeproj/project.pbxproj`. Agregar el archivo a mano, con ids propios, como
  se agregaron `DeviceKeyChannel.swift` y `BarcodeScanChannel.swift` (`PBXBuildFile`,
  `PBXFileReference`, el grupo Runner y la fase Sources).

**Interfaces:**
- Produces: `enum EnvironmentSignals { static func collect() -> [String] }`.
- Señales:
  - **root:**
    - las rutas `/Applications/Cydia.app`, `/Applications/Sileo.app`, `/var/jb`, `/etc/apt`,
      `/usr/sbin/sshd` o `/bin/bash`;
    - una escritura en `/private/jailbreak_check` que funciona (si funciona, se borra);
    - una imagen cargada que contiene `MobileSubstrate`, `libhooker`, `TweakInject` o `ellekit`.
  - **hooking:**
    - una imagen cargada que contiene `frida` o `FridaGadget` (`_dyld_image_count` /
      `_dyld_get_image_name`);
    - una conexión TCP a `127.0.0.1:27042` que se establece, con `socket`/`connect` no bloqueante
      y 150 ms de espera.
  - **debugger:** `sysctl` con `KERN_PROC_PID` sobre el propio proceso y `P_TRACED` en
    `kp_proc.p_flag`.
  - **emulator:** `#if targetEnvironment(simulator)` o `ProcessInfo.processInfo.isiOSAppOnMac`.
- Corre en `DispatchQueue.global(qos: .userInitiated)` y responde con `result` en la cola
  principal. No llama a `print` ni a `NSLog`.

- [ ] **Step 1: Implementar** el archivo, el caso en `AppDelegate` y las entradas del pbxproj.
- [ ] **Step 2: Compilar.** Correr `fvm flutter build ios --debug --no-codesign --flavor dev -t lib/main_dev.dart --dart-define-from-file config/dev.json`.
  Esperado: `Built build/ios/iphoneos/Runner.app`.
- [ ] **Step 3: Prueba rápida en el simulador.** `make run-dev` en un simulador de iPhone.
  Esperado: login sin aviso, porque `emulator` no cuenta en dev.
- [ ] **Step 4: Commit.** Mensaje: `feat(security): report jailbreak, hooking, debugger and simulator signals on iOS`.

### Task 5: Router, pantalla de aviso y login

**Files:**
- Create: `lib/features/auth/presentation/screens/unsafe_environment_screen.dart`, armada como
  `UnofficialAppScreen`, con `EnvironmentBlockedNotice` y «Volver».
- Modify: `lib/core/router/routes.dart`. Sumar `static const unsafeEnvironment = '/entorno-no-seguro';`
  y ponerla en `publicRoutes`.
- Modify: `lib/core/router/app_router.dart`:
  - la ruta `/entorno-no-seguro`;
  - en `_guard`, la rama sin sesión;
  - los tres callbacks del login (`onCreateAccount`, olvidé la clave y recuperar datos, por las
    líneas 1119–1129).
- Modify: `lib/features/auth/presentation/auth_notifier.dart`: `login` y `loginWithBiometrics`.
- Modify: `lib/features/auth/presentation/screens/login_screen.dart` y
  `lib/features/auth/presentation/widgets/linked_login_card.dart`.
- Test: `test/core/router/app_router_test.dart`, `test/features/auth/presentation/auth_notifier_test.dart`,
  `test/features/auth/presentation/login_screen_test.dart`, `test/features/auth/presentation/unsafe_environment_screen_test.dart`

**Interfaces:**
- Consumes: `environmentCheckProvider`, `EnvironmentStatus.blocks`, `allowsAutoPrompt`,
  `EnvironmentBlockedNotice` y `checkBeforeSensitive()`, todos de la Task 2.
- Router:
  - `_guard` recibe el estado por un closure que hace `ref.read(environmentCheckProvider)` dentro
    del `redirect`. Nunca un `ref.watch` en `goRouterProvider`.
  - La rama sin sesión mira en este orden:
    1. la firma bloquea y `_isSensitiveEntry` → `Routes.unofficialApp`;
    2. el entorno bloquea y `_isSensitiveEntry` → `Routes.unsafeEnvironment`;
    3. si no, lo que hace hoy.
  - Los tres callbacks del login llaman a `await checkBeforeSensitive()` antes del `context.push`.
    Si devuelve `false`, no navegan. Son los push sin sesión que abren los flujos. Los
    `push(Routes.forgotPassword | forgotInfo | activate)` dentro de `company_routes`,
    `onboarding_routes`, `recovery_routes` y `account_recovery_routes` ya pasaron el login o tienen
    sesión, y no se tocan.
- `AuthNotifier.login` y `loginWithBiometrics` llaman primero a `checkBeforeSensitive()` (en
  `login`, antes de `_verifyCaptcha` y de `_confirmsReplace`). Si devuelve `false`, devuelven
  `false` sin tocar el repositorio ni `BiometricSignin`. En `loginWithBiometrics`, el chequeo va
  antes de `signin.record()`, así que el diálogo biométrico no se abre.
- Login:
  - `_blocked` pasa a ser «bloquea la firma o bloquea el entorno».
  - Muestra `UnofficialAppNotice` si bloquea la firma y `EnvironmentBlockedNotice` en otro caso. Eso
    cubre los tres lugares que hoy muestran el aviso: `login_screen.dart:1078` y los dos de
    `linked_login_card.dart`.
  - La pantalla observa `environmentCheckProvider`, así que un bloqueo detectado en una operación
    aparece sin reabrirla.
  - El lanzamiento automático de la biometría (líneas 402–410) exige además
    `ref.read(environmentCheckProvider).allowsAutoPrompt`.

- [ ] **Step 1: Escribir los tests del router que fallan.** En `app_router_test.dart`, sin sesión
  y con `environmentCheckProvider` resuelto con `{hooking}`, cada uno de estos redirige a
  `/entorno-no-seguro`:
  - `Routes.activate`;
  - `Routes.forgotPassword`;
  - `Routes.forgotInfo`;
  - una subruta de cada una.

  Además:
  - Con `{root}`, no hay redirección.
  - Con `{}`, no hay redirección.
  - Con la firma `unofficial` y `{hooking}`, la redirección va a `/copia-no-oficial`.
  - Con sesión y `{hooking}`, no hay redirección desde `/forgot-info/pending` ni desde
    `/activate/juridica/...`. Usar la misma ruta que el test del router ya usa para el vínculo de
    empresa.
  - Un bloqueo que aparece después de crear el router se aplica en el siguiente `go`. Eso prueba
    que la lectura ocurre dentro del `redirect`.
- [ ] **Step 2: Escribir los tests de `auth_notifier` que fallan.**
  - `login` con el chequeo respondiendo `false` devuelve `false` y verifica
    `verifyNever(() => repository.login(...))`; tampoco verifica el captcha (`_verifyCaptcha`) ni
    pregunta por la sesión activa (`_confirmsReplace`).
  - `loginWithBiometrics` con `false` nunca llama a `signin.record()` ni a `unlock`.
  - Con `true`, el flujo actual no cambia.
- [ ] **Step 3: Escribir los tests de `login_screen` que fallan.**
  - Con `{hooking}`, se ven el aviso y el código `SEG-01`, y el botón está deshabilitado.
  - Con la firma `unofficial` y `{hooking}`, solo se ve «Esta copia de SeniatApp no es oficial».
  - Frida tardío (Review Focus 1): el login abre limpio y después el servicio responde
    `{hooking}`. Al tocar «Iniciar sesión», el prompter falso recibe `showBlocked`, el repositorio
    no se llama y, tras un `pump`, el aviso está a la vista.
  - Huella vinculada con `{root}` resuelto y `biometricAutoPromptProvider` sin usar: no hay
    lanzamiento automático de la biometría (Review Focus 3). Al tocar la huella con el prompter
    respondiendo `false`, no se llama a `unlock`.
  - En `/entorno-no-seguro`, «Volver» regresa al login.
  - Grupo `responsive` en `unsafe_environment_screen_test.dart`: la pantalla al 160 % y en
    320 px, sin overflow y con `expectListsClearNavigationBar`.
- [ ] **Step 4: Correr los tests y ver que fallan.** Correr los cuatro archivos. Esperado: FAIL.
- [ ] **Step 5: Implementar.**
- [ ] **Step 6: Correr los tests.** Los cuatro archivos en PASS. Después `make analyze` y
  `make test`, los dos en verde.
- [ ] **Step 7: Commit.** Mensaje: `feat(security): block sign-in and pre-session flows on a compromised environment`.

### Task 6: Prueba de vida

**Files:**
- Modify: `lib/features/onboarding/presentation/screens/liveness_screens.dart`, en
  `_LivenessCaptureScreenState`.
- Test: `test/features/onboarding/presentation/liveness_integration_test.dart`

**Interfaces:**
- Consumes: `checkBeforeSensitive()`, `environmentStoppedMessage`.
- `_startVerification` llama a `checkBeforeSensitive()` después del guard de `_running` y antes de
  `repository.start(document)`, así no se crea ninguna transacción en SAIME.
  - Con `false`: `_running = false`, `_errorMessage = environmentStoppedMessage`,
    `_state = _CaptureState.startFailed`.
  - Funciona igual con o sin sesión. La reactivación pendiente conserva su salida de siempre, que
    cierra la sesión.
- `_openSdk` vuelve a mirar solo cuando `_captureAttempts >= 1` antes de incrementarlo, es decir,
  en un reintento que pidió SAIME. Con `false` llega al mismo estado `startFailed`. El primer
  intento ya se miró en `_startVerification`.

- [ ] **Step 1: Escribir los tests que fallan** en `liveness_integration_test.dart`:
  - Con `{hooking}`, `verifier.start` no se llama nunca (`verifyNever`), el servicio de BCS no se
    abre y la pantalla muestra `environmentStoppedMessage`.
  - Con `{root}` y el prompter respondiendo `true`, el flujo crea la transacción como hoy.
  - Con sesión y onboarding pendiente (el armado existente de `/forgot-info/pending`) más
    `{hooking}`, el router deja a la persona en la ruta y la captura no empieza
    (Review Focus 2).
  - Usar `pump` a pasos fijos, no `pumpAndSettle`, por el spinner.
- [ ] **Step 2: Correr el test y ver que falla.** Correr
  `fvm flutter test test/features/onboarding/presentation/liveness_integration_test.dart`.
  Esperado: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Correr los tests.** El mismo archivo en PASS. También `make test`.
- [ ] **Step 5: Commit.** Mensaje: `feat(security): check the environment before opening the liveness SDK`.

### Task 7: Vincular la biometría

**Files:**
- Modify: `lib/core/biometric/enroll_biometrics.dart`. Sumar el parámetro
  `required Future<bool> Function() checkEnvironment`.
- Modify: `lib/core/router/onboarding_routes.dart:1516` y
  `lib/core/router/account_recovery_routes.dart:1262`. Pasarle
  `ref.read(environmentCheckProvider.notifier).checkBeforeSensitive`.
- Modify: `lib/features/auth/presentation/screens/link_phone_screen.dart`, en el método que llama
  a `service.activate` (cerca de la línea 95).
- Modify: `lib/features/profile/presentation/screens/biometric_access_screen.dart`, antes de
  `showBiometricPasswordSheet` (cerca de la línea 85).
- Modify: `lib/features/profile/presentation/profile_notifier.dart`, en `enable` (línea 127). Hoy no
  tiene llamadores en `lib/`, pero se protege igual para que no quede un hueco.
- Test: `test/core/biometric/enroll_biometrics_test.dart` (crearlo si no existe),
  `test/features/auth/presentation/link_phone_screen_test.dart`,
  `test/features/profile/presentation/profile_screens_test.dart` y el test de `profile_notifier`.

**Interfaces:**
- Consumes: `checkBeforeSensitive()`.
- Cuando el chequeo frena, cada llamador devuelve o maneja `const BiometricEnrollCancelled()`: no
  se crea la llave y no sale un toast de más, porque la hoja ya explicó el motivo.
  - `enrollBiometrics` mira antes de `held.take()`.
  - `link_phone_screen` mira antes de `held.take()` y, con `false`, hace
    `setState(() => _busy = false)` y vuelve.

- [ ] **Step 1: Escribir los tests que fallan.** En cada caso, con el chequeo respondiendo
  `false`:
  - `enrollBiometrics` nunca llama a `signin.enroll`, y `held` conserva la clave.
  - `link_phone_screen` nunca llama a `activate`, el botón vuelve a quedar libre y la clave sigue
    retenida (Review Focus 5).
  - En `biometric_access_screen`, la hoja de la clave no se abre.
  - `profile_notifier.enable` devuelve `BiometricEnrollCancelled` sin llamar a `enroll`.

  Con `true`, cada uno se comporta como hoy.
- [ ] **Step 2: Correr los tests y ver que fallan.** Correr los cuatro archivos. Esperado: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Correr los tests.** Los cuatro archivos en PASS. También `make test`.
- [ ] **Step 5: Commit.** Mensaje: `feat(security): check the environment before enrolling biometrics`.

### Task 8: Firma y certificado de facturación

**Files:**
- Modify: `lib/features/invoicing/presentation/device_signer.dart`. Al comienzo de
  `conversionAuthorization` (línea 141), que comparten los cinco notifiers que firman
  (`document_detail`, `dispatch_wizard`, `document_draft`, `note` y `withholding`).
- Modify: `lib/features/invoicing/presentation/certificate_request_notifier.dart`. Al comienzo de
  `_deviceCsr` (línea 225), antes de `store.pending` y de `buildDeviceCsr`.
- Test: `test/features/invoicing/presentation/device_signing_mode_test.dart` o uno nuevo,
  `device_signer_environment_test.dart`; `certificate_request_notifier_test.dart`, y
  `note_notifier_test.dart` como muestra de punta a punta.

**Interfaces:**
- Consumes: `checkBeforeSensitive()`, `environmentStoppedMessage`.
- En `conversionAuthorization`, con `false`:
  `return const Error(ValidationFailure(message: environmentStoppedMessage));`. Vuelve antes de
  tocar `SigningKeyService` o el diálogo biométrico.
- En `_deviceCsr`, con `false`: `return const _DeviceCsrStop(environmentStoppedMessage);`, que el
  llamador ya convierte en `ValidationFailure` (línea 163).

- [ ] **Step 1: Escribir los tests que fallan.** Con el chequeo respondiendo `false`:
  - `conversionAuthorization` devuelve `Error(ValidationFailure(environmentStoppedMessage))` y
    nunca llama al mock de `SigningKeyService`.
  - En `note_notifier`, el documento no se envía al repositorio y el estado muestra el mensaje.
  - En `certificate_request_notifier`, nunca se llega a `buildDeviceCsr` ni a `keys.exists`, y el
    repositorio de la solicitud no recibe nada.

  Con `true`, los tests de hoy siguen en verde.
- [ ] **Step 2: Correr los tests y ver que fallan.** Correr los tres archivos. Esperado: FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Correr los tests.** Los tres archivos en PASS. También `make test`.
- [ ] **Step 5: Commit.** Mensaje: `feat(security): check the environment before device signing and certificate requests`.

### Task 9: Cambio de correo o teléfono

**Files:**
- Modify: `lib/features/profile/presentation/contact_change_flow.dart`: `submitValue` (línea 156)
  y `resend` (línea 186).
- Test: `test/features/profile/presentation/contact_change_flow_test.dart`

**Interfaces:**
- Consumes: `checkBeforeSensitive()`, `environmentStoppedMessage`.
- `submitValue` mira justo antes de `_repository.requestCode`, después de las comparaciones del
  teléfono secundario. Así, guardar un valor sin cambios (`ContactChangeStay`) no se frena. Con
  `false`: `return const ContactChangeStay(environmentStoppedMessage);`.
- `resend` mira antes de `requestCode` y, con `false`, devuelve lo mismo.

- [ ] **Step 1: Escribir los tests que fallan.**
  - Con el chequeo respondiendo `false`, `submitValue('nuevo@correo.com')` y `resend()` devuelven
    `ContactChangeStay(environmentStoppedMessage)` y nunca llaman a `requestCode`.
  - `submitValue` con el mismo teléfono secundario devuelve `sameSecondaryPhoneMessage` y nunca
    llama al chequeo (`verifyNever`).
- [ ] **Step 2: Correr el test y ver que falla.** Correr
  `fvm flutter test test/features/profile/presentation/contact_change_flow_test.dart`. Esperado:
  FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Correr los tests.** El mismo archivo en PASS. Después `make ci`, todo en verde.
- [ ] **Step 5: Commit.** Mensaje: `feat(security): check the environment before changing contact data`.

### Task 10: Documentación y pruebas de cierre

**Files:**
- Modify: `docs/security-pendientes.md`:
  - M4 pasa a hecho;
  - sumar el aviso de que la repetición del pentest con Frida también quedará bloqueada, junto al
    aviso de #26.
- Modify: `CLAUDE.md` §5. Sumar una viñeta con:
  - las cuatro señales y su política;
  - `checkBeforeSensitive()` como punto único;
  - que toda operación sensible nueva lo llama, y que la tabla de la spec lista los llamadores.
- Modify: `CLAUDE.md` §7. Sumar una trampa: en un build release sobre el emulador `google_apis`
  nuevo, `ro.debuggable=1` da el aviso de root; es lo esperado.
- Create: `changelog.d/<rama>.md` con la nota para QA, según `changelog.d/README.md`.

- [ ] **Step 1: Escribir la documentación** y correr `make ci` (en verde).
- [ ] **Step 2: Commit.** Mensaje: `docs(security): document runtime environment checks (SEG-APP-003-01)`.
- [ ] **Step 3: Crear el AVD de prueba.** Usa una imagen `google_apis` (no `playstore`), API 35,
  arm64, y se llama `SeniatRoot`. No se tocan SeniatQA ni Pixel_9. Comando:
  `avdmanager create avd -n SeniatRoot -k "system-images;android-35;google_apis;arm64-v8a"`.
  Si falta la imagen, instalarla antes con `sdkmanager`.
- [ ] **Step 4: Correr las pruebas 1–4 de la spec en emuladores**, pegando la salida real o
  capturas:
  1. Release de staging en SeniatQA: ningún aviso.
  2. Release de prod en SeniatQA: login, activación y recuperación muestran `SEG-03`.
  3. Release de staging en SeniatRoot con `frida-server` conectado: el login se bloquea con
     `SEG-01`. Después, conectar Frida con la app ya abierta y tocar «Iniciar sesión»: aparece el
     bloqueo.
  4. SeniatRoot con `su` y sin Frida: aparece la hoja de root y se puede seguir.
- [ ] **Step 5: Pedirle a Ezequiel la prueba 5**, la de falsos positivos, en su Android físico y
  en un iPhone real, los dos con release de staging:
  - ingresar;
  - vincular la biometría;
  - firmar una factura de prueba;
  - cambiar un contacto.

  Esperado: ningún aviso.
- [ ] **Step 6: Cierre (requiere la aprobación de Ezequiel).** Con su visto bueno:
  - subir la rama;
  - abrir el MR a `dev`;
  - comentar #24 en Plane con la evidencia de los Steps 4 y 5;
  - actualizar la memoria `pentest-2026-11-hardening`.
