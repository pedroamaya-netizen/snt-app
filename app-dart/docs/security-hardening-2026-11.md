# Endurecimiento de seguridad — informe de pentest del 2026-11-06

Fuente: *Informe Técnico SENIAT — App Móvil y digiconq Preproducción* (Corporación NET), páginas 1–15
(hallazgos SENIAT-MOV-001 a 010). Muestra evaluada: APK `com.dlink.seniat.dev` v0.6.1.

Cada hallazgo se contrastó con el código de `dev` (bdc2707) y con los artefactos entregados en
`../releases/app-contribuyente-mobile/` (v0.6.1+16 y v0.7.0+17) el 2026-11-09.

> **Estado 2026-11-09:** los puntos 4 y 5 (P0 de la app) están hechos en la rama `fix/security-p0`
> y verificados sobre los APK release (ver §4). Todo lo demás, con responsable y criterio de
> cierre, está en [security-pendientes.md](security-pendientes.md).

> Este documento no contiene secretos. Sí describe debilidades sin corregir: no compartirlo fuera
> del equipo.

---

## 1. Qué es cierto de cada hallazgo

| ID | Hallazgo | CVSS | ¿Se confirma? | Lo que se ve en el código |
|---|---|---|---|---|
| MOV-001 | Bypass de prueba de vida en emulador | 7.4 | **Parcial** | `emulatorLivenessBypassEnabled` = `kDebugMode && flavor == dev`, así que en release devuelve `false` y no omite nada. Pero la rama y sus textos siguen en el binario porque la llamada (`liveness_screens.dart:279`, `cedula_scan_screen.dart:131`) no es constante. Lo de fondo sí es válido: el backend tiene que exigir la prueba de vida |
| MOV-002 | `FaceVerifyActivity` (SDK BCS) exportada | 7.1 | **Sí** | Llega por el manifest del AAR de BCS. En el APK v0.7.0 es el único componente exportado sin permiso |
| MOV-003 | Sin RASP / integridad | 7.1 | **Sí** | No hay detección de root, jailbreak, Frida ni depurador, ni Play Integrity o App Attest |
| MOV-004 | Sin certificate pinning | 6.8 | **Sí** | Ya se sabía: CLAUDE.md §5 lo deja pendiente |
| MOV-005 | Config Firebase de DEV en el APK | 5.3 | **Sí, impacto bajo** | Esos archivos no son secretos. El riesgo real está en la consola: si la API key no tiene restricciones y en las reglas de Storage/Firestore |
| MOV-006 | Credenciales demo y «cualquier captcha» | 4.8 | **Sí** | Vienen del `FakeAuthRemoteDataSource` y del `demoHint`. Las cuentas solo existen en el fake, pero los textos se compilan en todos los builds porque `AppConfig.useFakeAuth` no es `const`. El APK de staging v0.7.0 también contiene `Seniat2025*` |
| MOV-007 | `allowBackup` por defecto | 4.6 | **Sí, impacto bajo** | El manifest no lo declara. La app guarda todo en `flutter_secure_storage`, con la clave en el KeyStore, y no hay `SharedPreferences` propios. Aun así se cierra |
| MOV-008 | Dart sin ofuscar | 4.0 | **No (falso positivo)** | v0.6.1 **sí** se compiló con `--obfuscate --strip`: en `libapp.so` no aparecen nombres de clase. Lo que vieron son **literales de texto**: el `name:` que riverpod_generator escribe en cada provider y los mensajes de log. La ofuscación de Dart no toca los strings |
| MOV-009 | `DebugProbesKt.bin` y metadatos de Kotlin | 4.0 | **Sí** | No hay `isMinifyEnabled` ni `packaging { excludes }` en `build.gradle.kts` |
| MOV-010 | Ruta de compilación embebida | 0.0 | **Sí** | `file:///Users/ezequielfrias/.../.dart_tool/flutter_build/dart_plugin_registrant.dart`. Es un URI que Flutter deja aunque se use `--split-debug-info` |

### Lo que el informe no lista aparte y es más grave

| ID propio | Hallazgo | Severidad estimada | Evidencia |
|---|---|---|---|
| **SEC-A** | **El secreto HMAC de `external-bridge-service` está en claro en el binario** | **Crítica** | `HMAC_CLIENT_SECRET_SAIME` (64 caracteres) entra por `--dart-define` y aparece literal en `libapp.so` en los APK dev y staging de v0.6.1 y v0.7.0. **Dev y staging comparten el mismo secreto**, y staging apunta a `apiq.seniat.gob.ve`. Con ese secreto cualquiera puede firmar llamadas a `/api/saren/*`, `/api/saime/certifications`, `/api/recovery/*` y reactivación. El informe lo nombra de pasada en MOV-003. En `docs/backend-pendientes.md` §5.2 ya figuraba como riesgo aceptado. No está en el historial de git |
| **SEC-B** | Login biométrico que depende de un booleano | Alta | `BiometricSessionStore` guarda el access token en el almacenamiento seguro **sin** control de acceso biométrico, y la app lo lee si `local_auth` devuelve `true`. Con Frida basta con forzar ese `true` (MASTG-TEST-0018). Hace falta que la biometría proteja la clave criptográfica |
| **SEC-C** | Keychain con `first_unlock` en lugar de `first_unlock_this_device` | Media | Los tokens pueden migrar a otro iPhone en una copia de seguridad cifrada |
| **SEC-D** | Sin `FLAG_SECURE` ni ocultar la pantalla al ir a segundo plano | Media | La miniatura de recientes, las capturas de pantalla y la grabación de pantalla muestran datos fiscales, la cédula y el rostro |
| **SEC-E** | CORS `Access-Control-Allow-Origin: *` (backend) | Media | Página 9 del informe: con `Origin: https://evil.example` responde `*` |
| **SEC-F** | Recuperación por preguntas de conocimiento (backend) | Media | Página 7: `/api/user/recovery/identify` y `/answers`. Hay que confirmar con backend que tienen límite de intentos y bloqueo |

---

## 2. Plan

Las prioridades van de P0 (antes de la próxima entrega a terceros) a P3.
**App** = lo hago yo en este repo. **Backend** = pedido a core-backend, que es de solo lectura para
nosotros: va a `docs/backend-pendientes.md`. **Proceso** = forma de compilar y distribuir.

### P0 — antes de volver a distribuir

| # | Qué | Dónde | Cómo |
|---|---|---|---|
| 1 | **Rotar el secreto HMAC y separar uno por ambiente** | Backend | Damos el actual por comprometido: está en APK e IPA que circularon por App Distribution, TestFlight y el equipo de pentest |
| 2 | **Sacar el HMAC del cliente** | Backend + App | Un secreto en el binario no es un secreto. Hay que reemplazarlo por algo que el servidor pueda verificar sin confiar en la app: (a) un token de Play Integrity o App Attest por petición sensible, o (b) captcha + token de proceso firmado por el backend, que ya usa `onboarding/process`. Mientras tanto, la app sigue firmando, con un secreto nuevo y distinto en cada ambiente |
| 3 | **Que la prueba de vida se exija en el servidor** | Backend | Ningún paso posterior (activar, registrar, reclamar) puede avanzar si no existe una certificación BCS **aprobada** para esa cédula y ese proceso, consultada por el servidor directamente a BCS, sin depender de lo que diga la app |
| 4 | ✅ **`FaceVerifyActivity` con `exported="false"`** | App | En `AndroidManifest.xml`: `xmlns:tools` y `<activity android:name="net.erroba.bcssdk.FaceVerifyActivity" android:exported="false" tools:node="merge" />`. Verificar en un dispositivo que BCS siga abriendo, porque usa un intent explícito interno, y con `aapt2 dump xmltree` que el componente ya no está exportado |
| 5 | ✅ **Eliminar en compilación el bypass, el fake y los textos demo** | App | Volver `const` las condiciones para que el compilador AOT las elimine: `static const bool useFakeAuth = _useFakeAuth && _flavorName == 'dev';` y, donde se usan, `if (kDebugMode && ...)`. Que el `demoHint` dependa de `AppConfig.useFakeAuth`. **Prueba de aceptación:** `strings libapp.so \| grep -E "Seniat2025\|bypass de emulador\|cualquier c"` no devuelve nada en los APK release |
| 6 | **No entregar el flavor dev a terceros** | Proceso | El pentest y cualquier auditoría reciben staging o prod |

### P1 — siguiente iteración

| # | Qué | Dónde | Cómo |
|---|---|---|---|
| 7 | **Login biométrico con clave protegida por biometría (SEC-B)** | App | En Android, clave del KeyStore con `setUserAuthenticationRequired(true)` y `setInvalidatedByBiometricEnrollment(true)`, usada con `BiometricPrompt.CryptoObject`. En iOS, ítem del Keychain con `SecAccessControl(.biometryCurrentSet)`. Lo ideal es que el backend emita una credencial de dispositivo de larga duración (no el access token) que se desbloquea con esa clave. Requiere decidir el diseño |
| 8 | **Certificate pinning (MOV-004)** | App | En Dart, `IOHttpClientAdapter(createHttpClient: …)` con un `SecurityContext(withTrustedRoots: false)` que solo confíe en la CA actual y en una de respaldo, aplicado en `buildDio` y `buildBareDio`, donde ya está el punto de engarce. El tráfico nativo de BCS no pasa por Dart: necesita `network_security_config.xml` con `<pin-set>` para `bcsidentity.com` en Android y `NSPinnedDomains` en iOS. **Antes:** confirmar el dominio definitivo de la API (hoy es `*.cloudfront.net`), pedir los pines a Erroba y definir cómo se rotan |
| 9 | **Atestación del dispositivo (MOV-003)** | App + Backend | Play Integrity (dependencia Gradle `com.google.android.play:integrity`) y App Attest (`DeviceCheck`, nativo de iOS). El veredicto lo **valida el backend** antes del onboarding, la biometría, la recuperación y los cambios de datos |
| 10 | **Detección de root, jailbreak, Frida y depurador (MOV-003)** | App | Opción A: freeRASP (Talsec), un paquete nuevo que requiere tu aprobación según CLAUDE.md §2. Opción B: comprobaciones propias en `MainActivity` y `AppDelegate` sin dependencias, más débiles. Si detecta algo, bloquea onboarding, biometría y recuperación; no cierra la app |
| 11 | **R8 + `shrinkResources` + excluir artefactos (MOV-009)** | App | `isMinifyEnabled = true`, `isShrinkResources = true` en release y `packaging { resources.excludes += ["DebugProbesKt.bin", "kotlin-tooling-metadata.json"] }`. Necesita reglas `-keep` para BCS (`net.erroba.**`), ML Kit y los canales de plataforma. Probar la prueba de vida y el OCR en dispositivo antes de entregar |
| 12 | **`allowBackup="false"` + `dataExtractionRules` (MOV-007)** | App | Una línea en el manifest, más `data_extraction_rules.xml` que excluya todo |
| 13 | **Keychain `first_unlock_this_device` (SEC-C)** | App | Cambiar `IOSOptions`. Ojo: los ítems ya guardados con la otra accesibilidad hay que migrarlos o volver a escribirlos |
| 14 | **Ocultar la pantalla en segundo plano y bloquear capturas (SEC-D)** | App | Cubrir la app al pasar a `AppLifecycleState.inactive` (Flutter, sirve para las dos plataformas) y poner `FLAG_SECURE` en `MainActivity` al menos en prod. Afecta a las capturas de QA, así que conviene activarlo por flavor |
| 15 | **CORS sin comodín (SEC-E)** | Backend | Lista explícita de orígenes del portal. La app móvil no necesita CORS |
| 16 | **Límite de intentos en la recuperación (SEC-F) y captcha validado en el servidor (MOV-006)** | Backend | Confirmar el bloqueo tras N respuestas incorrectas y que el captcha se valida en el servidor en staging y prod |
| 17 | **Cuentas demo (MOV-006)** | Backend | Confirmar que `vgonzalez12345678` y `vpendiente12345678` no existen en ningún ambiente expuesto. En la app solo vivían en el fake |

### P2 — higiene

| # | Qué | Dónde | Cómo |
|---|---|---|---|
| 18 | **Firebase (MOV-005)** | Consola | Restringir las API keys de los 3 proyectos por paquete + SHA-1 (Android) y bundle id (iOS), y por API (solo FCM e Installations). Cerrar las reglas de Storage, Firestore y RTDB, o desactivarlos si no se usan; la app solo usa FCM |
| 19 | **Ruta de compilación (MOV-010)** | Proceso | Compilar las entregas desde una ruta neutra (`/opt/build/app`, un clon limpio) o en CI |
| 20 | **Menos literales que delaten (MOV-008)** | App | Revisar los mensajes de `debugLog` que quedan como texto en release (pasan a constantes eliminables). Los `name:` de riverpod_generator no se pueden quitar: se aceptan |
| 21 | **Verificación automática en cada entrega** | Proceso | Un paso en `tool/check_qa_config.py` o un script nuevo que, tras compilar, ejecute `strings` sobre `libapp.so` y `App.framework` y corte si encuentra el secreto HMAC, `Seniat2025`, `bypass`, `/Users/` o `DebugProbes`, y que con `aapt2` falle si hay actividades exportadas sin permiso |

### P3 — más adelante

- Cierre de sesión por inactividad (por ejemplo, 5–10 min) y volver a pedir biometría al regresar
  de segundo plano en pantallas sensibles.
- `filterTouchesWhenObscured` en los botones que confirman operaciones (tapjacking).
- Un MASVS-L2 propio con MobSF sobre cada release antes de mandarlo a QA.

---

## 3. Qué responder al equipo de seguridad

- **MOV-008:** el build sí estaba ofuscado; se adjunta la evidencia (no hay nombres de clase en
  `libapp.so`). Lo que observaron son literales de texto, que se reducen con el punto 20.
- **MOV-001:** en release la rama no se ejecuta (condicionada a `kDebugMode`), pero se acepta y se
  elimina del binario (punto 5). La validación de la prueba de vida en el servidor (punto 3) es la
  corrección de fondo.
- **MOV-005, MOV-006, MOV-009 y MOV-010** se deben en parte a que recibieron el flavor dev. Las
  próximas evaluaciones se harán sobre staging o prod (punto 6).

---

## 4. Verificación de los puntos 4 y 5 (2026-11-09)

Comparación con `strings libapp.so | grep -cF <texto>` y `aapt2 dump xmltree`. Los APK nuevos se
compilaron con los mismos flags que las entregas (`--release --obfuscate --split-debug-info
--extra-gen-snapshot-options=--strip`).

| Texto buscado | v0.7.0 staging (entregado) | staging release nuevo | dev release nuevo |
|---|---|---|---|
| `Seniat2025` | 2 | 0 | 0 |
| `v123456783` | 2 | 0 | 0 |
| `cualquier c` | 1 | 0 | 0 |
| `bypass de emulador` | 1 | 0 | 0 |
| `entorno comprobado` | 1 | 0 | 0 |
| `emulatorLivenessBypassEnabledProvider` | 1 | 0 | 0 |
| `Demo: usuario` | 1 | 0 | 0 |
| `LaunchControlPanel` | 1 | 1 | 1 |
| `FaceVerifyActivity` `exported` | `true` | `false` | `false` |

`LaunchControlPanel` es un falso positivo: es el nombre de una tecla en el mapa de teclado de
Flutter (`packages/flutter/lib/src/services/keyboard_maps.g.dart`).

En el emulador `Pixel_9` (Android 17), `adb shell am start -n
com.dlink.seniat.dev/net.erroba.bcssdk.FaceVerifyActivity --es code ATACANTE-123`:

- v0.7.0 entregado: `START u0 … FaceVerifyActivity … from uid 2000 (com.android.shell) … result code=0`.
- build nuevo: `java.lang.SecurityException: Permission Denial: starting Intent { … FaceVerifyActivity
  (has extras) } from null (pid=4113, uid=2000) not exported from uid 10234`.

**Falta comprobar en un teléfono real** que la prueba de vida se abra desde la app. Android no
exige `exported` cuando la actividad la abre la misma app con un intent explícito, que es lo que
hace `BCSClient.startVerify`, pero hay que confirmarlo con una captura real antes de entregar.

## 5. «Saltar verificación» del flavor dev (2026-11-11)

El backend agregó `POST /api/test-support/force-identity-verified`, público y abierto en todos los
ambientes menos `onprem-prod` (staging incluido), que da por verificada la identidad de una
inscripción sin SAIME. La app lo usa desde un botón de dev en «Validemos que es usted» y reemplaza
el atajo del emulador de MOV-001, que se quitó de la prueba de vida.

Como el servidor de staging también lo acepta, el único cerrojo es la app: la constante
`AppConfig.identityBypassIncluded` exige `FLAVOR` = `dev` en el JSON **y** flavor nativo `dev`
(`appFlavor`), y va primero en cada condición. Verificación con los flags de entrega
(`--release --obfuscate --split-debug-info --extra-gen-snapshot-options=--strip`),
`strings libapp.so | grep -c <texto>` sobre `lib/arm64-v8a/libapp.so`:

| Texto buscado | staging release | dev release (control) |
|---|---|---|
| `force-identity-verified` | 0 | 1 |
| `test-support` | 0 | 1 |
| `Saltar verificaci` | 0 | 1 |

Igual conviene pedir a backend que el endpoint responda 404 también en staging (ver
`docs/security-pendientes.md`, B10).
