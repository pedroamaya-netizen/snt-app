# Detección de entornos comprometidos (SEG-APP-003-01) — Diseño

Ticket: Plane STVULNERAC-24, hijo de SENIAT-APP-003 (hallazgo MOV-003 del pentest de 2026-11,
«ausencia de controles de protección en tiempo de ejecución»). Compañeros del mismo hallazgo:
SEG-APP-003-03, la firma de la app (#26, hecha, ver
[2026-12-03-app-signature-integrity-design.md](2026-12-03-app-signature-integrity-design.md)), y
SEG-APP-003-02, la atestación en el servidor (#25, espera a backend).

## Para qué

El pentest mostró que la app no se da cuenta de que corre en un entorno manipulado: un teléfono con
root, un emulador, una herramienta que se inyecta en el proceso (Frida, Xposed) o un depurador.
Con eso, un atacante puede cambiar lo que la app hace mientras corre. El ticket pide que las
operaciones sensibles no se completen ante señales confirmadas de manipulación, sin castigar a
quien usa la app de forma legítima.

Este control **sube el costo del ataque, no lo impide**: todo chequeo en el cliente se puede
saltar. El veredicto que de verdad decide es la atestación validada en el servidor (#25). Por eso
este diseño prefiere no bloquear a un inocente antes que atrapar a todos los atacantes.

## Decisiones de Ezequiel (2026-12-14)

- **Comprobaciones propias, sin paquetes.** Kotlin y Swift, sin dependencias nuevas. Se descartó
  freeRASP por lo mismo que en #26: es un paquete cerrado y la versión gratuita manda datos del
  dispositivo a Talsec.
- **Qué se bloquea (opción B).** Las mismas entradas sin sesión que bloquea la firma, más tres
  operaciones dentro de la sesión: vincular la biometría, firmar facturas y cambiar el correo o el
  teléfono.
- **Cómo se trata cada señal:**
  - root (Android) o jailbreak (iOS): **solo aviso**, la persona puede seguir;
  - inyección (Frida, Xposed y similares) o depurador conectado: **bloqueo**;
  - emulador: **bloqueo solo en prod**. En dev y staging no cuenta, para que QA y el equipo sigan
    probando en emuladores (por ejemplo SeniatQA).
- **Con sesión, el router no frena; la prueba de vida sí.** El guard del router actúa solo sin
  sesión, como el de la firma. Con sesión hay dos casos que pasan por `/activate` y `/forgot-info`:
  la reactivación pendiente (`/forgot-info/pending`, obligatoria, con prueba de vida) y la
  activación y el vínculo de empresas (`/activate/juridica/...`). Bloquearlos en el router dejaría
  a la reactivación en un bucle, porque el guard manda todo destino a esa entrada, y frenaría
  vínculos de empresa que no están en la lista. En cambio, **la pantalla de la prueba de vida**,
  que comparten todos los flujos, hace su propio chequeo antes de abrir BCS, con o sin sesión. La
  reactivación pendiente se frena ahí, y la persona puede cerrar sesión. Los vínculos de empresa
  sin prueba de vida siguen libres.
- **Un bloqueo dura hasta reiniciar la app.** Una vez detectado, el veredicto de bloqueo no baja
  aunque una consulta posterior ya no vea la señal. Solo se limpia al cerrar y volver a abrir la
  app. Así coincide con el texto del aviso y evita que alguien encienda y apague Frida entre
  consultas. El aviso de root no cambia: sale una vez por ejecución.
- **iPhone en Mac cuenta como emulador.** Una app de iOS instalada en una Mac con chip Apple
  (`ProcessInfo.isiOSAppOnMac`) da la señal `emulator`: bloquea en prod y no cuenta en dev ni en
  staging.
- **Cuándo se mira (camino 2).** Al arrancar, y otra vez justo antes de cada operación sensible.
  Se descartaron mirar solo al arrancar (Frida se puede conectar después y pasaría sin aviso) y un
  vigilante periódico (gasta batería y no cubre más lo que importa: el momento de la operación).

## Metas

1. La app sabe, en Android y en iOS, si hay root o jailbreak, inyección, depurador o emulador.
2. Con inyección, depurador, o emulador en prod, no se puede:
   - iniciar sesión, con clave o con huella;
   - activar la cuenta (incluye la prueba de vida);
   - recuperar la clave o los datos;
   - vincular la biometría;
   - firmar una factura, nota o guía con la llave del teléfono, ni solicitar el certificado de
     facturación (ahí se crea esa llave);
   - cambiar el correo o el teléfono.

   En cada caso se muestra un aviso que dice por qué.
3. Con root o jailbreak, todo lo anterior sigue funcionando, con un aviso antes de la primera
   operación sensible de cada ejecución de la app.
4. Una señal que aparece después de abrir la app (Frida conectado tarde) se detecta en la
   operación siguiente.

## No metas

- **Enviar las señales al backend.** No hay endpoint. Queda para #25, que valida la atestación en
  el servidor.
- **Mandar las señales a Analytics.** Los eventos de Analytics esperan la lista acordada con SENIAT
  y su revisión de privacidad (`docs/features/analytics.md`). Se puede sumar después sin tocar este
  diseño.
- **Ganarle a las herramientas que esconden el root** (Magisk DenyList, Zygisk, Shamiko) o
  **proteger el propio chequeo** contra quien lo parchea. Se saltan igual. Lo que encarece el ataque
  es R8, la ofuscación y la firma (#26), que ya están.
- **Un vigilante en segundo plano.** Ver la decisión del camino 2.
- **Código nativo en C (NDK).** Todo en Kotlin y Swift.
- **iOS en simulador.** Un release no corre en el simulador. El chequeo de emulador en iOS sirve
  igual para dev y staging, donde no bloquea.

## Anti-metas

- **Bloquear a una persona legítima.** Por eso el root solo avisa, y un chequeo que falla cuenta
  como «sin señal».
- **Cerrar una sesión** o impedir el resto de la app. Solo se frenan las operaciones de la lista.
- **Depender de la red** o demorar el arranque más allá de unos milisegundos.
- **Pedir permisos nuevos** (por ejemplo `QUERY_ALL_PACKAGES`) o declarar paquetes ajenos en
  `<queries>` para buscar apps de root. El chequeo de entregas frenaría los permisos nuevos de todas
  formas.
- **Molestar al desarrollo.** En `kDebugMode` el depurador no cuenta (cada `flutter run` tiene
  uno).

## Restricciones

- Sin paquetes nuevos (CLAUDE.md §2). Kotlin, Swift y Dart con lo que ya hay.
- `minSdk` 26. iOS 17 como mínimo, según el proyecto.
- El canal nativo `com.dlink.seniat/runtime` ya existe en Android (`MainActivity`, con
  `isEmulator` y `signingStatus`) y en iOS (`AppDelegate`, solo `isEmulator`).
- `isProbablyEmulator()` ya existe en Android y hoy lo usa el escaneo de cédula para una
  simulación de dev. Esa función no cambia de significado: este diseño la reutiliza.
- **El flavor manda sobre el emulador:** la regla «emulador bloquea» se decide con el flavor de la
  compilación (`AppConfig`), no con una lectura de la red ni del dispositivo.
- **Un fallo nunca bloquea.** Al revés que la firma, donde lo dudoso bloquea: acá un falso positivo
  bloquearía a gente inocente. Si el canal lanza, responde algo raro o un chequeo puntual revienta,
  esa señal cuenta como ausente.
- **La firma (#26) sigue igual.** Su veredicto y el de este diseño se combinan en el mismo punto,
  pero se calculan por separado.
- **Repetición del pentest.** El equipo de certificación usa Frida en un dispositivo con root para
  no re-firmar el APK (decisión del 2026-12-03, ver #26). Con este control, esa sesión de Frida
  también queda bloqueada. Para repetir el pentest tendrán que esconder Frida o parchear el chequeo.
  Se avisa en `docs/security-pendientes.md`, junto al aviso de #26.

## Cómo funciona

### 1. Señales

| Señal | Efecto | Android (orientativo) | iOS (orientativo) |
|---|---|---|---|
| `root` | Aviso | binario `su` en las rutas habituales; rutas de Magisk (`/data/adb/magisk`, `/sbin/.magisk`); propiedades `ro.debuggable=1` o `ro.secure=0` | rutas de jailbreak (`/Applications/Cydia.app`, `/Applications/Sileo.app`, `/var/jb`, `/etc/apt`, `/usr/sbin/sshd`, `/bin/bash`); escritura fuera del sandbox; librerías de inyección de tweaks cargadas (`MobileSubstrate`, `libhooker`, `TweakInject`, `ellekit`) |
| `hooking` | Bloqueo | `/proc/self/maps` con `frida`, `gum-js`, `gadget`, `XposedBridge`, `lspd` o `edxp`; hilos del proceso llamados `gum-js-loop` o `pool-frida` (`/proc/self/task/*/comm`); `de.robv.android.xposed.XposedBridge` cargable; el puerto 27042 escuchando en `/proc/net/tcp` | imágenes cargadas (`_dyld_image_count`/`_dyld_get_image_name`) con `frida` o `FridaGadget`; el puerto 27042 escuchando en localhost |
| `debugger` | Bloqueo (solo fuera de `kDebugMode`) | `Debug.isDebuggerConnected()` o `waitingForDebugger()`; `TracerPid` distinto de 0 en `/proc/self/status` | `sysctl` con `P_TRACED` en el propio proceso |
| `emulator` | Bloqueo solo en prod | `isProbablyEmulator()` existente | `targetEnvironment(simulator)` existente, o `ProcessInfo.processInfo.isiOSAppOnMac` (iPhone en Mac) |

La columna de técnicas es una guía, no una lista cerrada. El builder puede ajustarla si una
técnica da falsos positivos en un teléfono real, y lo deja anotado.

### 2. Nativo

Un método nuevo en el canal `com.dlink.seniat/runtime`, por ejemplo `environmentSignals`, que
devuelve la lista de señales presentes como texto (`["root", "hooking"]`). Cada chequeo va en su
propio `try`: si uno revienta, esa señal no se agrega y los demás siguen. No escribe nada en el log
ni devuelve rutas o detalles a Dart.

En Android conviene una clase aparte, `EnvironmentSignals.kt`, como `SigningCertificateCheck.kt`,
con la lectura de cada archivo separada de una función pura que decide sobre el texto leído. Así
el análisis de `/proc/self/maps`, `/proc/self/status` y `/proc/net/tcp` se puede probar con texto
fijo.

### 3. Dart

- `RuntimeEnvironmentService` gana `Future<Set<EnvironmentSignal>> environmentSignals()`.
  `EnvironmentSignal` es un enum: `root`, `hooking`, `debugger`, `emulator`. Un texto desconocido
  se ignora; una excepción del canal da el conjunto vacío.
- **La política es una función pura**, en `core/device`:

  ```dart
  EnvironmentVerdict verdictFor(Set<EnvironmentSignal> signals, {required bool isProd})
  ```

  - bloquea si hay `hooking`, `debugger` fuera de `kDebugMode`, o `emulator` con `isProd`;
  - un bloqueo ya registrado en la ejecución se mantiene aunque la consulta nueva no lo vea (el
    provider solo sube de «nada» o «aviso» a «bloqueo», nunca baja);
  - avisa si hay `root` y nada bloquea;
  - si no, nada.

  El veredicto lleva la señal que bloqueó, para elegir el texto del aviso. `kDebugMode` va primero
  en la condición, para que el AOT la resuelva (CLAUDE.md §5).
- **Al arrancar**, `bootstrap` resuelve el veredicto junto al de la firma, antes del primer frame,
  y lo guarda en un provider (como `appSignatureProvider`).
- **Antes de cada operación** hay un chequeo nuevo, `checkBeforeSensitive()` o similar, que vuelve
  a consultar el canal, actualiza el provider y devuelve el veredicto. **El chequeo es uno solo,
  pero lo llaman varios lugares**: las operaciones no tienen un único llamador (ver §4). Para no
  repetir la interfaz, un helper compartido de presentación hace el chequeo, muestra la hoja que
  corresponda y devuelve si la operación sigue. Cada llamador de la tabla lo llama antes de
  ejecutar. Las capas de `core/device` y `core/biometric` (`SigningKeyService`,
  `BiometricSignin`) no tienen `BuildContext` y no muestran hojas: si se quiere un seguro abajo,
  devuelven un `Failure` nuevo de bloqueo, pero la hoja la pone el llamador. *(Decisión de diseño
  tras la revisión.)*
- **El aviso de root sale una vez por ejecución de la app.** Se guarda en memoria, no en disco: al
  cerrar y volver a abrir la app, vuelve a salir en la primera operación sensible.

### 4. Dónde se frena

| Operación | Dónde se llama el chequeo | Qué pasa con bloqueo | Qué pasa con root |
|---|---|---|---|
| Iniciar sesión con clave o con huella | `AuthNotifier.login` y `AuthNotifier.loginWithBiometrics` (los llaman `login_screen.dart` y la ruta de onboarding, `onboarding_routes.dart`) | aviso en el login y el botón deshabilitado, igual que con la firma | hoja de aviso, y sigue al tocar «Entendido, continuar» |
| Activar la cuenta, sin sesión | guard del router (`/activate` y subrutas) | pantalla de aviso | hoja de aviso al entrar |
| Recuperar la clave o los datos, sin sesión | guard del router (`/forgot-password`, `/forgot-info` y subrutas) | pantalla de aviso | hoja de aviso al entrar |
| Prueba de vida, en cualquier flujo y con o sin sesión (incluye la reactivación pendiente) | la pantalla compartida de la prueba de vida (`liveness_screens.dart`), antes de abrir BCS | hoja de aviso; no se abre BCS. Con la reactivación pendiente, la persona puede cerrar sesión | hoja de aviso y sigue |
| Vincular la biometría | los cinco llamadores de `BiometricSignin.enroll`: `enrollBiometrics` (desde `onboarding_routes` y `account_recovery_routes`), `PhoneLinkService.activate` (desde `link_phone_screen` y `biometric_access_screen`) y `profile_notifier.enable` | hoja de aviso; no se crea la llave | hoja de aviso y sigue |
| Firmar un documento con la llave del teléfono | los cinco notifiers que firman por `conversionAuthorization`: `document_detail`, `dispatch_wizard`, `document_draft`, `note` y `withholding` | hoja de aviso; no se firma | hoja de aviso y sigue |
| Pedir el certificado de facturación | `certificate_request_notifier` antes de `buildDeviceCsr` (`lib/core/crypto/device_csr.dart`), donde se crea la llave | hoja de aviso; no se crea la llave | hoja de aviso y sigue |
| Cambiar el correo o el teléfono | `contact_change_flow.dart`, en los dos lugares que piden el código (`submitValue` y `resend`). Guardar un valor sin cambios no envía nada y no se frena | hoja de aviso; no se envía nada | hoja de aviso y sigue |

El plan tiene que contar cada llamador. Si aparece una operación sensible nueva, se suma a esta
tabla y llama al mismo helper (CLAUDE.md §5).

El guard del router usa el veredicto guardado: el del arranque o el de la última consulta. **El
router no puede copiar el modelo de la firma**, que se lee una sola vez al crearlo: el veredicto
del entorno se lee dentro del `redirect`, o su provider entra al `Listenable.merge` del
`refreshListenable`. Nunca con un `ref.watch` en el provider del router, que lo recrearía y
perdería la pila. *(Decisión de diseño tras la revisión.)*

**El login lanza la biometría solo al abrirse** (`login_screen.dart`). Con root, ese lanzamiento
automático no se hace mientras el aviso de root de esa ejecución no se haya mostrado: la persona
toca el botón de la huella y ve la hoja primero. Una hoja que aparece sin tocar nada confunde.
Con bloqueo, el lanzamiento automático tampoco se hace. *(Decisión de diseño tras la revisión.)* Las
operaciones vuelven a mirar siempre, así que un Frida conectado después del arranque se ve ahí.
Cuando la consulta de una operación encuentra un bloqueo, actualiza el provider, y desde ese
momento el router y el login también lo reflejan.

**No se toca la sesión.** Con un bloqueo, la persona sigue viendo su Inicio, sus documentos y todo
lo demás. Solo no puede hacer las operaciones de la tabla.

### 5. Textos

Tuteo y acentos, como el resto de la app. Cada aviso de bloqueo lleva un código corto que soporte
puede pedirle a la persona, sin mostrar qué se detectó en detalle. Es el único «registro del
motivo» que hay hasta #25.

**Bloqueo por inyección o depurador** (código `SEG-01` para inyección, `SEG-02` para depurador):

```
┌──────────────────────────────────────────┐
│  ⚠  No podemos continuar en este teléfono │
│                                          │
│  Detectamos una herramienta que puede    │
│  alterar SeniatApp mientras la usas. Por │
│  tu seguridad, esta operación no está    │
│  disponible. Cierra esa herramienta y    │
│  vuelve a abrir la app.                  │
│                                          │
│  Código: SEG-01                          │
│  [ Entendido ]                           │
└──────────────────────────────────────────┘
```

**Bloqueo por emulador, solo en prod** (código `SEG-03`):

```
┌──────────────────────────────────────────┐
│  ⚠  SeniatApp no funciona en emuladores   │
│                                          │
│  Para iniciar sesión y hacer operaciones │
│  sensibles, usa SeniatApp en un teléfono.│
│                                          │
│  Código: SEG-03                          │
│  [ Entendido ]                           │
└──────────────────────────────────────────┘
```

**Aviso de root o jailbreak:**

```
┌──────────────────────────────────────────┐
│  Tu teléfono tiene permisos de            │
│  administrador                            │
│                                          │
│  Este teléfono tiene root o jailbreak.   │
│  Eso hace que tus datos estén más        │
│  expuestos a otras apps. Puedes seguir,  │
│  pero te recomendamos no usar SeniatApp  │
│  en un teléfono modificado.              │
│                                          │
│  [ Entendido, continuar ]  [ Cancelar ]  │
└──────────────────────────────────────────┘
```

En el login, el aviso de bloqueo va dentro de la tarjeta, como el de la firma. En las rutas del
router, como pantalla propia con «Volver». En las operaciones con sesión, como hoja
(`app_bottom_sheet.dart`). Si la firma y el entorno bloquean a la vez, se muestra el aviso de la
firma: una copia no oficial tiene que descargar la oficial, y eso resuelve más.

## Pruebas

- **Dart:**
  - `verdictFor` con cada combinación de señales, en prod y fuera de prod (tabla de casos);
  - el servicio con el canal simulado: cada texto, un texto desconocido y una excepción, que da el
    conjunto vacío;
  - el guard del router con bloqueo en cada ruta, con root (no redirige) y sin señales;
  - el login: botón deshabilitado con bloqueo, hoja de root con «Entendido, continuar» que sigue al
    envío y «Cancelar» que no envía;
  - cada una de las operaciones con sesión: con bloqueo no llama al repositorio, ni crea la llave,
    ni firma; con root muestra la hoja una sola vez por ejecución;
  - una señal que aparece entre el arranque y la operación (el fake cambia de respuesta) se detecta
    en la operación;
  - una sesión abierta no se cierra con bloqueo;
  - un bloqueo no baja si la consulta siguiente ya no ve la señal;
  - con sesión, el router no redirige `/activate/juridica/...` ni `/forgot-info/pending` por el
    entorno, y la prueba de vida de la reactivación pendiente sí se frena;
  - los responsive de siempre (texto al 160 % y 320 px) para la pantalla y las hojas nuevas.
- **Kotlin:** las funciones puras de análisis (`maps`, `status` y `tcp`) con texto fijo. No hay
  tests JVM en el módulo hoy (`android/app/src/test` no existe). Agregarlos es decisión del builder;
  si no, los cubre la prueba en el emulador.
- **Swift:** sin tests nativos en el proyecto. Se cubre con la prueba en un iPhone real (sin
  señales) y con la revisión del código.
- **Cierre del ticket, en emuladores.** SeniatQA y Pixel_9 usan la imagen
  `google_apis_playstore`, sin root y con `ro.debuggable=0`: sirven para los pasos 1 y 2. Para los
  pasos 3 y 4 hace falta un AVD nuevo con imagen `google_apis` (sin Play Store), que permite
  `adb root` y trae `su`. Lo crea el builder; no se tocan los dos existentes.
  1. Release de staging en el emulador, sin nada raro: no hay aviso ni bloqueo (el emulador no
     cuenta fuera de prod).
  2. Release de prod en el emulador: login, activar y recuperar muestran «SeniatApp no funciona en
     emuladores».
  3. Release de staging con `frida-server` corriendo y conectado a la app: el login se bloquea con
     `SEG-01`. Si Frida se conecta después de abrir la app, el bloqueo aparece al tocar «Iniciar
     sesión».
  4. Emulador con `su` disponible, sin Frida: aparece la hoja de root y se puede seguir.
  5. Teléfono Android físico de Ezequiel y un iPhone real, sin modificar: release de staging sin
     ningún aviso, ingreso, vinculación de biometría, firma de una factura de prueba y cambio de
     contacto funcionando. Es la prueba contra falsos positivos.
  - El depurador en release no se puede conectar sin re-empaquetar, que ya frena la firma. Se
    prueba con los tests de las funciones puras y, si el builder lo ve útil, con un build de prueba
    `debuggable` que no se entrega.

## Documentación

- `docs/security-pendientes.md`: estado de M4 y el aviso para la repetición del pentest.
- `CLAUDE.md` §5: una viñeta sobre las señales, su política y el punto único
  `checkBeforeSensitive`. Una operación sensible nueva tiene que pasar por ahí.
- `docs/features/`: no es una feature de usuario. Igual que #26, alcanza con el doc de seguridad.

## Lo que queda en manos del builder

- Las técnicas exactas de cada señal, dentro de la tabla de §1, y cuáles descarta por falsos
  positivos.
- El nombre del método del canal, de los providers y de los widgets, y si la pantalla de aviso
  reutiliza la de la firma con otro texto o es una propia.
- Si `UnofficialAppNotice` se generaliza a un aviso de seguridad con título, cuerpo y código.
- Si el guard del router combina firma y entorno en una sola condición o en dos.
- Si agrega tests JVM para Kotlin.
- El orden de las tareas del plan.
