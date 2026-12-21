# Cambios de seguridad pendientes — después del pentest de 2026-11

Este documento es para quienes van a implementar los cambios de seguridad que siguen: backend,
la app móvil en iteraciones siguientes, la consola de Firebase/GCP y el proceso de entregas.

- **Origen:** *Informe Técnico SENIAT — App Móvil y digiconq Preproducción* (Corporación NET,
  2026-11-06), hallazgos SENIAT-MOV-001 a 010, más lo que se encontró al verificarlos. El análisis
  completo y la evidencia están en [security-hardening-2026-11.md](security-hardening-2026-11.md).
- **Ya hecho en la app** (rama `fix/security-p0`, 2026-11-09):
  - `FaceVerifyActivity` dejó de estar exportada (MOV-002).
  - El bypass de emulador, el login falso y las credenciales demo ya no llegan al binario de release (MOV-001 y MOV-006).
  - Verificado con `strings` y `aapt2` sobre los APK de dev y staging, y con un intento de apertura externa en el emulador, que ahora devuelve `Permission Denial`.
- **No contiene secretos.** Sí describe debilidades sin corregir: no compartirlo fuera del equipo.

Cada tarea indica responsable, prioridad, qué hacer y cómo se comprueba que quedó hecha.
Prioridades: **P0** bloquea la próxima entrega a terceros; **P1** la siguiente iteración; **P2**
higiene; **P3** más adelante.

---

## Backend (core-backend)

### B1 · P0 · Rotar el secreto HMAC de `external-bridge-service` y usar uno por ambiente

**Por qué.** El secreto con el que la app firma `/api/saren/*`, `/api/saime/certifications`,
`/api/recovery/*` y la reactivación va dentro de la app, porque entra por `--dart-define`, y se lee
en claro en `libapp.so`. Está en todos los APK e IPA de v0.6.1 y v0.7.0 que circularon (Firebase App
Distribution, TestFlight y el equipo de pentest). Además **dev y staging usan el mismo valor**, y
staging apunta a `apiq.seniat.gob.ve`.

**Qué hacer.**
1. Darlo por comprometido y rotarlo.
2. Emitir un secreto distinto para dev, staging y prod, y un `client_id` propio de la app móvil
   en lugar de `saime-integration`, que comparte con herramientas internas. Así se puede revocar
   sin romper esas herramientas.
3. Avisar al equipo móvil para recompilar con el valor nuevo.

**Hecho cuando** el secreto viejo devuelve 401 en todos los ambientes y ningún par de ambientes
comparte secreto.

### B2 · P0 · Dejar de depender de un secreto en el cliente

**Por qué.** Rotarlo (B1) solo reinicia el reloj: el secreto nuevo vuelve a ir dentro del binario.
Un secreto que se entrega a todos los teléfonos no autentica a nadie.

**Qué hacer** (elegir una opción y acordarla con el equipo móvil):
- **(a) Firma del lado servidor.** La app se autentica con lo que ya tiene en cada paso: el JWT de
  sesión o el token de proceso de `onboarding/process`, emitido tras el captcha. El backend firma
  hacia `external-bridge-service`. Es la opción recomendada.
- **(b) Atestación del dispositivo** (ver B4) como condición para aceptar la petición, además de
  la firma.

**Hecho cuando** la app ya no necesita `HMAC_CLIENT_SECRET_SAIME` y ese valor se elimina de
`AppConfig` y de los `config/*.json`.

### B3 · P0 · Exigir la prueba de vida en el servidor

**Por qué.** MOV-001: el pentest encontró una ruta en la app que simulaba la prueba de vida. Ya no
está en el binario, pero el problema de fondo es que el control no puede depender del cliente.

**Qué hacer.** Ningún paso posterior (activar, registrar, reclamar empresa, recuperar cuenta) avanza
si el backend no comprueba **él mismo, consultando a BCS**, que existe una certificación **aprobada**
para esa cédula y ese proceso. Además:
- La certificación es de un solo uso: no se puede reutilizar en otro proceso.
- Tiene vencimiento.
- Su `code` o referencia está ligado al proceso que lo creó, para que no se pueda presentar el
  `code` de otra transacción (MOV-002).

**Hecho cuando** una llamada al paso siguiente sin certificación aprobada, con una vencida o con la
de otro proceso responde 4xx. Se prueba con curl, sin la app.

**Estado (2026-11-30, develop).** Parcial.
- El registro de «Soy nuevo» exige la certificación `Verified` de esa cédula y esa referencia en PRE
  y producción (400 `ONBOARDING_NEW_PERSON_IDENTITY_DATA_INVALID`); en aws-dev-bench todavía no.
- En «Recuperar mis datos» la certificación sirve una sola vez (409
  `IDENTITY_RECOVERY_CERTIFICATION_ALREADY_USED`).
- La app reconoce los dos desde `aea3622d`.
- Falta confirmar lo mismo en la reactivación («Ya tenía usuario») y en el onboarding pendiente.

### B4 · P1 · Verificar Play Integrity y App Attest

**Por qué.** MOV-003: no hay forma de saber si la petición viene de la app original en un
dispositivo sin manipular.

**Qué hacer.**
1. Exponer un endpoint de nonce.
2. Verificar en el servidor el token de Play Integrity (Android) y la aserción de App Attest (iOS).
3. Exigirlo en el onboarding, la prueba de vida, la recuperación, el login biométrico y los cambios
   de datos.
4. Definir la respuesta según el veredicto: bloquear, o pedir un paso extra.

La parte de la app es M3.

**Hecho cuando** una petición sensible sin atestación válida se rechaza en staging.

**Estado (2026-12-02).** Pedido entregado: `../pedido-backend-play-integrity-2026-12-02.md` (desafío propio, App Attest, política `OFF`/`MONITOR`/`ENFORCE` por operación, `UNAVAILABLE` con captcha obligatorio en vez de bloqueo). Android se publicará por Play Console (producción y pista interna de staging); dev sigue por App Distribution y sin atestación. En `develop` no hay nada todavía.

### B5 · P1 · CORS sin comodín

**Por qué.** En la página 9 del informe, con `Origin: https://evil.example` la API responde
`Access-Control-Allow-Origin: *`.

**Qué hacer.** Permitir solo la lista explícita de orígenes del portal (`digiconq`). La app móvil no
usa CORS.

**Hecho cuando** `curl -H 'Origin: https://evil.example' -I <api>/api/auth/me` no devuelve ese
encabezado.

### B6 · P1 · Límite de intentos en la recuperación por preguntas

**Por qué.** En la página 7 del informe, `/api/user/recovery/identify` y `/answers` responden preguntas
de conocimiento (número de certificado, fecha de nacimiento, zona postal…) que se pueden adivinar
por fuerza bruta.

**Qué hacer.**
- Limitar los intentos por cédula, por IP y por dispositivo.
- Bloquear temporalmente tras N fallos.
- Usar un captcha de un solo uso en cada intento.
- Registrar los intentos y alertar.

**Hecho cuando** el intento N+1 responde 429 o bloqueo, y el captcha usado no sirve dos veces.

### B7 · P1 · Validar el captcha en el servidor y eliminar las cuentas demo

**Por qué.** MOV-006: la app tenía el texto «clave Seniat2025* y cualquier captcha». En la app solo
era el login simulado, pero hay que descartar que el backend acepte captchas inválidos o tenga esas
cuentas.

**Qué hacer.**
- Confirmar que staging y prod rechazan un captcha incorrecto.
- Confirmar que no existen `vgonzalez12345678`, `vpendiente12345678` ni otras cuentas con
  `Seniat2025*` en ningún ambiente accesible desde internet.

**Hecho cuando** el login con captcha inválido devuelve error y esas cuentas no existen.

### B8 · P1 · Credencial biométrica de dispositivo

**Por qué.** Hoy el login biométrico reutiliza el access token. La app lo guarda y lo entrega si
`local_auth` responde `true`, algo que se puede falsear con Frida.

**Qué hacer.** Emitir al activar la biometría una credencial de dispositivo propia, revocable y
ligada a una clave pública que genera la app (ver M1). El login biométrico la presenta junto con una
firma sobre un desafío del servidor.

**Hecho cuando** existe el endpoint de registro de la clave y el de login por desafío firmado, y la
credencial se puede revocar desde el backend.

### B9 · P2 · Minimizar datos en las respuestas

**Por qué.** SENIAT-WEB-001 (página 16) muestra que `/api/taxpayers/family-dependents/me` devuelve
más datos de los necesarios. La app móvil consume endpoints del mismo estilo.

**Qué hacer.** Usar DTOs de respuesta por caso de uso y enmascarar los identificadores de terceros.

---

### B10 · P1 · Cerrar `test-support` fuera de dev

`POST /api/test-support/force-identity-verified` (y `POST /api/test-support/reset`) son públicos y
responden en todos los ambientes menos `onprem-prod`, staging incluido. Quien conozca la ruta puede
dar por verificada una inscripción abierta de cualquier cédula sin pasar por SAIME. La app solo lo
usa en el flavor dev y lo elimina del binario de staging y prod (ver
`docs/security-hardening-2026-11.md`, sección 5), pero eso no protege el servidor.

Desde `092e3add` (develop, 2026-11-24) se suma `POST /api/test-support/force-recovery-identity-verified`,
con la misma condición. Es más grave: con la cédula de alguien que ya hizo el onboarding y el captcha
se abre `/api/recovery`, se fuerza la identidad, se confirman un correo y un teléfono propios y se
escribe la clave, que deja la sesión abierta. Antes de llegar a staging hay que cerrarlo allí.

**Pedido:** que respondan 404 en todo ambiente que no sea dev (lista de permitidos, no de excluidos),
y que se eliminen antes de producción como dice su documentación.

**Estado (2026-11-30).** Hecho en backend: las tres rutas existen solo en aws-dev-bench; en PRE y
producción el gateway no las publica y responde 404. La app las sigue usando solo en el flavor dev.

## App móvil

### M1 · P1 · Login biométrico con clave protegida por biometría

**Por qué.** `BiometricSessionStore` guarda el access token sin control de acceso biométrico; la
biometría solo decide un `if`.

**Qué hacer.**
- **Android:** clave del KeyStore con `setUserAuthenticationRequired(true)` y
  `setInvalidatedByBiometricEnrollment(true)`, usada a través de `BiometricPrompt.CryptoObject`.
- **iOS:** ítem del Keychain con `SecAccessControl(.biometryCurrentSet)`.
- La clave firma el desafío de B8, o cifra la credencial de dispositivo.
- Requiere un canal de plataforma nuevo en `MainActivity` y `AppDelegate`: no hay un paquete de la
  tabla de CLAUDE.md que lo haga.

**Hecho cuando** forzar `authenticate() == true` con Frida no alcanza para entrar.

### M2 · P1 · Certificate pinning (MOV-004)

**Qué hacer.**
- **Dart:** en `buildDio` y `buildBareDio` (donde ya está el punto de engarce), usar
  `IOHttpClientAdapter(createHttpClient: …)` con `SecurityContext(withTrustedRoots: false)` que
  confíe solo en la CA actual y en una de respaldo.
- **SDK de BCS (tráfico nativo, no pasa por Dart):**
  - Android: `res/xml/network_security_config.xml` con `<pin-set>` para `bcsidentity.com` (dos pines
    y una fecha de vencimiento).
  - iOS: `NSPinnedDomains` en `Info.plist`.

**Bloqueado por:**
- El dominio definitivo de la API, que hoy es `*.cloudfront.net` y cuyo certificado controla AWS.
- Los pines de BCS, que tiene que dar Erroba.
- Un procedimiento de rotación acordado con infraestructura.

**Hecho cuando** con un proxy y una CA instalada por el usuario la app no completa ninguna petición
y muestra un error de red.

**Estado (2026-12-03).** Inventario de hosts, cadenas TLS y capacidades del SDK de BCS en
[pinning-inventario.md](pinning-inventario.md) (SEG-APP-004-01). Siguen bloqueando: el host de prod
(`config/prod.json` tiene un placeholder), la CA de `apiq.seniat.gob.ve` y la respuesta de Erroba.

### M3 · P1 · Atestación (MOV-003)

**Qué hacer.**
- Android: Play Integrity (`com.google.android.play:integrity`, dependencia Gradle).
- iOS: App Attest (`DeviceCheck`).
- Pedir un nonce (B4) y adjuntar el token a las peticiones sensibles.

**Hecho cuando** las peticiones sensibles llevan el token y el backend lo valida.

### M4 · P1 · HECHO · Detección de root, jailbreak, Frida y depurador (MOV-003)

**Qué hacer.** Hay dos opciones:
- **freeRASP** (Talsec): es un paquete nuevo y **requiere la aprobación de Ezequiel**
  (CLAUDE.md §2).
- **Comprobaciones propias** en Kotlin y Swift, sin dependencias, más fáciles de evadir.

Si detecta algo, bloquea el onboarding, la biometría y la recuperación, y avisa al usuario, sin
cerrar la app. El veredicto que importa es el de M3, validado en el servidor; esta capa solo sube el
costo del ataque.

**Estado (2026-12-14).** Hecho con comprobaciones propias en Kotlin y Swift, sin dependencias
(SEG-APP-003-01, #24): hooking → `SEG-01`, depurador → `SEG-02` (se ignora en debug), emulador →
`SEG-03` (solo prod) y root/jailbreak → aviso una vez por ejecución. Bloquea el ingreso, la
activación, la recuperación, la prueba de vida, la biometría, la firma, la solicitud de
certificado y el cambio de contacto; una falla de consulta nunca bloquea. Detalle en CLAUDE.md §5
y en `docs/superpowers/specs/2026-12-14-runtime-environment-checks-design.md`. El veredicto real
sigue dependiendo de la atestación en el servidor (#25), pendiente en backend.

**Aviso al equipo de certificación.** Repetir el pentest con Frida, incluso en su dispositivo con
root, ahora queda bloqueado con `SEG-01`: tendrán que ocultar Frida o parchear el chequeo. Va junto
al aviso de #26 (firma). Un build iOS Release lanzado desde Xcode o lldb muestra `SEG-02`.

### M5 · P1 · R8, `shrinkResources` y artefactos de depuración (MOV-009)

**Qué hacer.**
- En `android/app/build.gradle.kts`, release: `isMinifyEnabled = true` e
  `isShrinkResources = true`.
- `packaging { resources.excludes += listOf("DebugProbesKt.bin", "kotlin-tooling-metadata.json") }`.
- `proguard-rules.pro` con `-keep` para `net.erroba.**` (BCS), ML Kit y los canales de
  `MainActivity`.

**Hecho cuando** `unzip -l` del APK no muestra esos archivos, y la prueba de vida, el OCR de la
cédula, los push y la biometría funcionan en un dispositivo real.

**Estado (2026-11-26).** La exclusión de `DebugProbesKt.bin` y `kotlin-tooling-metadata.json`
está hecha (SEG-MOV-009-01): `unzip -l` del APK release de staging ya no los muestra. Faltan R8 y
`shrinkResources` (SEG-MOV-008-02).

**Estado (2026-12-02).** R8 ya corría, pero solo porque el plugin de Flutter 3.47 lo activa por
defecto; la propiedad `shrink=false` lo apagaba sin aviso (comprobado: el APK salía con D8 y
223 MB). Ahora `build.gradle.kts` declara `isMinifyEnabled`, `isShrinkResources` y
`proguard-rules.pro` (regla de plugins de Flutter y sin `Log.v/d/i` en release); con
`shrink=false` el dex sale igual de R8. No hay `-keep` propios para BCS ni ML Kit: sus AAR
traen reglas. `tool/check_release_artifact.py` corta la entrega si algún `classes*.dex` no
tiene el marcador de R8 en modo release, y `symbols/<flavor>/mapping.txt` queda en cada
entrega.

**Estado (2026-12-03). Cerrado (SEG-APP-008-02, Plane STVULNERAC-43).** Recorrido con el APK dev
release 0.25.0+36 (chequeo APTO, dex solo con R8): login, sesión tras cierre forzado, huella
(alta e ingreso), PDF y compartir, enlace externo y lector QR en el emulador; prueba de vida BCS,
OCR de la cédula, fe de vida con ML Kit y lectura de QR en un Android físico. Sin `ClassNotFound`
ni `MissingPlugin`. `retrace` con el `mapping.txt` de la entrega desofusca las trazas. El push de
punta a punta no se puede probar en release mientras la app no registre el token FCM en el
backend; sus componentes conservan el nombre en el mapping.

### M6 · P1 · `allowBackup="false"` (MOV-007) — hecho el 2026-11-20

**Qué hacer.** Declarar `android:allowBackup="false"` y
`android:dataExtractionRules="@xml/data_extraction_rules"`, que excluya todo de la nube y de la
transferencia entre dispositivos.

**Hecho cuando** `aapt2 dump xmltree` muestra `allowBackup=false`.

**Estado.** Hecho junto con la bienvenida, que también lo necesitaba (la marca de «ya vista» no
debe volver con un respaldo). `aapt2 dump xmltree` del APK de dev muestra `allowBackup=false` y
`dataExtractionRules=@xml/data_extraction_rules`.

### M7 · P1 · Keychain `first_unlock_this_device`

**Qué hacer.** En `SecureStorage.withDefaults()`, cambiar `KeychainAccessibility.first_unlock` por
`first_unlock_this_device`, para que los tokens no viajen en una copia de seguridad a otro iPhone.
Reescribir los ítems existentes al arrancar: la accesibilidad no cambia sola.

**Estado (2026-12-03).** Hecho. `SecureStorage.iOSOptions` usa `first_unlock_this_device`, y
`SecureStorage.migrateLegacyKeychainItems()` corre en `bootstrap()` antes de leer nada: mueve
cada ítem guardado con `first_unlock` (lo borra y lo vuelve a escribir). Es obligatorio: el
plugin pone la accesibilidad en la consulta, así que sin migrar la sesión guardada no se ve y
escribir encima falla con `-25299 errSecDuplicateItem`. Ambas cosas se comprobaron en el Keychain
del simulador de iOS, junto con que la migración deja el token y que repetirla no cambia nada.

### M8 · P1 · Ocultar contenido en segundo plano y en capturas

**Qué hacer.**
- Cubrir la UI al pasar a `AppLifecycleState.inactive`, con un widget en `SeniatApp`. Sirve para
  las dos plataformas y para la miniatura de recientes.
- `FLAG_SECURE` en `MainActivity`, al menos en prod. En dev y staging rompería las capturas de QA,
  así que conviene activarlo por flavor.

**Estado (2026-12-03).** Hecho. `PrivacyCover` (fuera de todo, en el `builder` de `SeniatApp`)
tapa la app con el fondo del splash desde `inactive` hasta volver a `resumed`; también queda
tapada detrás del diálogo de Face ID o de la huella. `FLAG_SECURE` lo pone `SeniatApplication` en
todas las actividades del proceso, incluida `FaceVerifyActivity` de BCS, y sale de
`R.bool.secure_screen`, un `resValue` por flavor: `true` en staging y prod, `false` en dev (staging
también, por decisión del 2026-12-03: es donde se certifica y se repite el pentest; QA saca capturas
en dev). Verificado con `aapt2`. Falta verlo en un dispositivo: captura negra en staging y prod, y
miniatura tapada en el selector de apps de iOS.

### M9 · P2 · Verificación automática del binario en cada entrega

**Qué hacer.** Un script que corra después de `build-apk-*-release` y `build-ipa-*` y corte la
entrega si:
- `strings` de `libapp.so` o de `App.framework/App` contiene el secreto HMAC, `Seniat2025`,
  `bypass de emulador`, `Demo: usuario`, `/Users/` o `DebugProbes`;
- `aapt2 dump xmltree` muestra una `activity`, `service` o `receiver` con `exported=true` sin
  permiso, salvo `MainActivity`.

Es la misma verificación que se hizo a mano el 2026-11-09 (ver la tabla en
security-hardening-2026-11.md).

**Estado (2026-12-02).** Hecho en `tool/check_release_artifact.py` (SEG-APP-009-02 y
SEG-APP-005-04, STVULNERAC-45 y STVULNERAC-35 en Plane). Lo corren `build-apk-*-release` y
`build-ipa-*` después de compilar, y `distribute-apk-*` y `upload-ipa-*` antes de subir. Deja
`<artefacto>.check.txt` y corta si hay un error. Además de lo de arriba revisa:
- paquete o bundle id y versión del flavor;
- que el binario apunte a la API de su ambiente y no a la de otro;
- los textos de «Saltar verificación» fuera de dev;
- `debuggable`, `allowBackup`, el tráfico sin cifrar y la firma con la clave debug.

Diferencias con lo planeado:
- **No busca el secreto HMAC.** Hoy va dentro de todo binario por diseño y el chequeo fallaría
  siempre. Se agrega cuando se cierre B2.
- **En iOS, `/Users/` y `3DLINK` son aviso, no error.** El IPA todavía se compila desde el repo
  (P2-proc).
- **Corre en los targets locales.** El CI de GitLab (`.gitlab-ci.yml`, desde 2026-12-09) solo
  verifica los MR; todavía no compila entregas.

Probado sobre binarios reales:
- dev v0.25.0+36: APTO.
- staging v0.7.0+17 (el que vio el pentest): NO APTO, con 14 errores.
- APK de dev renombrado como staging en `distribute-apk-staging`: NO APTO, corta antes de
  `firebase`.

### M10 · P2 · Menos literales que delaten (MOV-008)

**Contexto.** El build sí está ofuscado (MOV-008 es falso positivo). Quedan como texto los `name:`
que escribe riverpod_generator y que no se pueden quitar, y algunos mensajes de `debugLog` que
sobreviven aunque no se impriman.

**Qué hacer.** Pasar esos mensajes detrás de `if (kDebugMode)` en el punto de la llamada.

### M11 · P3 · Más endurecimiento

- Cierre de sesión por inactividad y volver a pedir biometría al regresar de segundo plano en
  pantallas sensibles.
- `filterTouchesWhenObscured` en los botones de confirmación (tapjacking).
- Análisis con MobSF (MASVS-L2) de cada release antes de mandarlo a QA.

### M12 · Antes de prod · Funciones simuladas

Los textos «Demo: …» de empresa, vinculación y recuperación (casos de prueba de funciones que
backend todavía no tiene) siguen en el binario a propósito mientras esas funciones estén simuladas.
No son credenciales. Antes de prod, cada función simulada tiene que estar integrada o apagada.

**Estado (2026-11-26).** En el APK de staging v0.17.0+27 todavía quedaban `msalas1985`, «Mariana
Salas», su correo, su RIF y «Demo: use 123456.», que venían del modo empresa simulado de «Recuperar
mis datos» y de una comparación sin constante en el onboarding. Se quitaron (SEG-MOV-006-01). En
release ese repositorio es `UnavailableAccountRecoveryRepository`, y `strings` sobre un APK release
de staging nuevo da 0 para todos esos textos.

### M13 · P1 · Firma de la app (SEG-APP-003-03)

**Por qué.** MOV-003: un APK modificado y vuelto a firmar con otra llave se comporta como la app
original frente al backend.

**Qué.** La lista de huellas SHA-256 oficiales por flavor vive en `android/app/signing-certs.json`.
La leen el verificador de entregas (`tool/check_release_artifact.py`, que da NO APTO con una huella
ajena) y la app en ejecución: Gradle la inyecta como recurso y `SigningCertificateCheck.kt` la
compara con la firma instalada (canal `signingStatus`, resuelto en el arranque, sin red). Solo
`official` habilita; `unofficial` y `unknown` bloquean igual. Sin sesión se bloquean el ingreso,
«Activa tu cuenta», «¿Olvidaste tu contraseña?» y «Recuperar mis datos» (pantalla «Esta copia de
SeniatApp no es oficial»). Una sesión abierta no se toca. En `kDebugMode` y en iOS siempre es oficial.

**Hecho cuando** una copia re-firmada no puede ingresar ni empezar activación o recuperación, y el
APK oficial no muestra aviso.

**Estado (2026-12-03).** Hecho en dev (13efc82c, 732d7c15, 61e4d316, 9cdf1c65, 97203e9d), probado en
el emulador SeniatQA con v0.25.0+36 (97203e9d). `make build-apk-dev-release`: APTO. APK oficial: el
ingreso con una cuenta de dev entra, los tres accesos abren su primera pantalla y no hay aviso en
ningún lado. El mismo APK firmado con una llave descartable (SHA-256
`39ecbecb6a3b1f21f43e79676186c0e5669c7d2b32a395b0e7f3fc03713486c7`): el login muestra el aviso y
«Iniciar sesión» queda deshabilitado con usuario y clave escritos, los tres accesos llevan a «Esta
copia de SeniatApp no es oficial», y el verificador da NO APTO con la huella ajena.

**Pendiente antes de publicar en Play.** Play App Signing vuelve a firmar con otra llave: la huella
se agrega a `signing-certs.json` antes de la primera publicación de cada flavor (procedimiento en
`docs/releases.md` §Producción).

**Aviso al equipo de certificación.** Para repetir el pentest sobre un APK re-firmado (objection
`patchapk`, Frida gadget) el chequeo lo bloquea: necesitan Frida en un dispositivo con root (no
vuelve a firmar) o parchear el chequeo. No hay huella de ensayo ni variante de certificación. La lista de huellas vive en un recurso visible con apktool, así que el chequeo de la app disuade la re-firma casual pero no es anti-manipulación: el control real es la atestación en el servidor (B4/M3, #25).

---

## Consola de Firebase y GCP

### F1 · P2 · Restringir las API keys (MOV-005)

En los tres proyectos (`app-contribuyente-dev`, `-staging` y `app-contribuyente`):
- **Android:** restringir la key por paquete y huella SHA-1 de la clave de firma (upload y Play App
  Signing).
- **iOS:** restringir la key por bundle id.
- En los dos casos, limitar la key a las APIs que se usan (FCM, Firebase Installations).

**Estado (2026-12-14).** Valores, procedimiento y prueba en
[firebase-api-keys.md](firebase-api-keys.md). Aplicado y verificado en las seis keys (Android e
iOS de los tres proyectos), por app y por API. Antes, las seis aceptaban llamadas sin cabeceras de
app y tenían la lista por defecto de Firebase (25 APIs). Ahora tienen cinco: las dos de arriba, más
Remote Config, Firebase Management y Cloud Logging. La «Browser key» de cada proyecto, que la app no
usa, quedó restringida a los dominios propios del proyecto y a las mismas cinco APIs. Cerrado
(STVULNERAC-32 y SENIAT-APP-005).

### F2 · P2 · Reglas de Storage, Firestore y Realtime Database

La app solo usa FCM. Si Storage, Firestore o RTDB no se usan, desactivarlos o dejarlos con reglas
`deny all`. Revisar el bucket `app-contribuyente-dev.firebasestorage.app`.

**Estado (2026-12-14).** Cerrado (STVULNERAC-33): en los tres proyectos, Firestore tiene la API
apagada, no hay Realtime Database y no existe ningún bucket de Storage (un pedido anónimo da 404).

---

## Proceso de entregas

### P1-proc · P0 · No entregar el flavor dev a terceros

Las auditorías y cualquier persona fuera del equipo reciben **staging o prod**. El APK evaluado era
`com.dlink.seniat.dev`, y MOV-005, MOV-006, MOV-009 y MOV-010 se deben en parte a eso.

### P2-proc · P2 · Compilar desde una ruta neutra (MOV-010)

`libapp.so` lleva el URI de `dart_plugin_registrant.dart` con la ruta absoluta de la máquina que
compila (usuario y nombre del proveedor). Hay que compilar las entregas desde un clon en una ruta
neutra (`/opt/build/app`) o en CI.

**Estado (2026-11-26).** Hecho para Android (SEG-MOV-010-01). Los targets de APK release copian el
árbol de trabajo a `/private/tmp/seniatapp-build/app` y compilan ahí. `strings` da 0 para `/Users/`,
el usuario y `3DLINK`. La vía de `filesystem-roots` no sirve: el plugin de Gradle de Flutter 3.47 la
lee, pero no se la pasa a `flutter assemble`. iOS sigue compilando desde el repo.

---

## Qué responder al equipo de pentest

| Hallazgo | Respuesta |
|---|---|
| MOV-001 | En release la ruta ya no se ejecutaba (dependía de `kDebugMode`); desde `fix/security-p0` además se elimina del binario. La validación en el servidor queda como B3 |
| MOV-002 | Corregido: `exported=false`, y la apertura externa devuelve `Permission Denial` |
| MOV-003 | Mitigado en la app (M13: bloquea copias con otra firma; la repetición del pentest necesita Frida con root o parchear el chequeo); la verificación en servidor sigue en B4 y M3 (#25). M4 hecho (SEG-APP-003-01, #24) |
| MOV-004 | Planificado: M2, bloqueado por el dominio definitivo y los pines de BCS |
| MOV-005 | Planificado: F1, F2 y P1-proc |
| MOV-006 | Corregido en la app: las credenciales demo, el texto del captcha y la persona demo de la recuperación ya no están en el binario de release (2026-11-26). Pendiente de backend: B7 |
| MOV-007 | Corregido (2026-11-20): `allowBackup=false` y `dataExtractionRules`, verificado con `aapt2` en el APK de dev |
| MOV-008 | **Falso positivo**: el build estaba ofuscado (`--obfuscate`) y no aparecen nombres de clase. Lo observado son literales de texto. Mejora menor en M10 |
| MOV-009 | Corregido (2026-11-26): `DebugProbesKt.bin` y `kotlin-tooling-metadata.json` excluidos del APK. R8 declarado y exigido en cada entrega desde el 2026-12-02, probado en teléfono el 2026-12-03 (M5) |
| MOV-010 | Corregido en Android (2026-11-26): los APK release se compilan desde una ruta neutra y `libapp.so` no lleva rutas locales |
| `LaunchControlPanel` (MOV-006) | **Falso positivo**: es el nombre de una tecla de macOS en el mapa de teclado de Flutter (`keyboard_maps.g.dart`), no un panel de la app. `/activate/juridica/:situation/panel` es el panel real de la empresa, no una demo |
