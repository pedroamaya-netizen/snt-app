# R8 explícito y verificado en Android (SEG-APP-008-02) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que todo APK release de SeniatApp salga reducido y ofuscado con R8 de forma
explícita y comprobada, con el `mapping.txt` guardado en la entrega y una prueba en un
teléfono real que lo respalde.

**Architecture:** Hoy R8 ya corre, pero solo porque el plugin de Gradle de Flutter 3.47 lo
activa por defecto (`FlutterPlugin.kt:216-227`). Ninguna línea del repo lo declara ni lo
comprueba. La propiedad de Gradle `shrink=false` lo apaga sin aviso, y lo mismo pasaría si
Flutter cambiara ese valor por defecto. El plan tiene tres partes:
1. Una regla nueva en `tool/check_release_artifact.py`: cada `classes*.dex` debe traer el
   marcador `~~R8{"backend":"dex","compilation-mode":"release",…}` que R8 escribe en el dex.
2. La declaración explícita en `android/app/build.gradle.kts`, más un `proguard-rules.pro`
   mínimo.
3. La copia del `mapping.txt` junto a los símbolos de cada entrega.

**Tech Stack:** Python 3 (solo stdlib, `unittest`), Gradle Kotlin DSL (AGP 9.1, R8 9.1.31
en modo full), Make, build-tools 36.0.0 y adb.

**Spec:**
- Ticket Plane STVULNERAC-43 [SEG-APP-008-02]. Pide: «Activar minifyEnabled/shrinkResources
  release y ajustar keep rules para BCS, Flutter y demás SDK críticos». DoD: «APK release
  reducido/obfuscado y operaciones biométricas/registro sin regresiones». Prueba: «Inspección
  classes.dex y smoke test de plugins y SDK». Evidencia: «Gradle y pruebas de compatibilidad».
- `docs/security-pendientes.md` §M5. «Hecho cuando»: la prueba de vida, el OCR de la cédula,
  los push y la biometría funcionan en un dispositivo real.

## Hallazgos que fijan el plan (medidos el 2026-12-02)

- `build/app/outputs/mapping/stagingRelease/` tiene `mapping.txt`, `resources.txt`,
  `seeds.txt` y `usage.txt`: R8 y `shrinkResources` ya corrieron en los builds release.
- En el mapping, `com.dlink.seniat.BarcodeScanChannel -> tk` y `FaceDetectionChannel -> at0`;
  `MainActivity` conserva su nombre porque la declara el manifest.
- El AAR de BCS trae su propio `proguard.txt` con `-keep` para `BCSClient`,
  `FaceVerifyActivity`, `CustomWebView$JSBridge`, protobuf y Neurotec. ML Kit, Firebase,
  biometric_signature e inappwebview también traen reglas propias. Todas aparecen en
  `configuration.txt`. **No hace falta ningún `-keep` propio para BCS ni para ML Kit**, y
  agregarlos de más desharía parte de la ofuscación.
- Marcadores en los dex:
  - APK release de staging: `~~R8{"backend":"dex","compilation-mode":"release",…,"r8-mode":"full","version":"9.1.31"}`.
  - APK debug de dev: `~~D8{"backend":"dex","compilation-mode":"debug",…}`.
  - Los dos APK traen además marcadores `~~R8{"backend":"cf",…}` de bibliotecas que ya
    venían reducidas. **Esos no cuentan.**
- `flutter build apk --no-shrink` no tiene efecto: el flag dice «This flag has no effect». Lo
  que apaga R8 es la propiedad de Gradle `shrink=false`, por ejemplo con
  `ORG_GRADLE_PROJECT_shrink=false`.
- El Makefile guarda los símbolos de Dart en `$(RELEASE_DIR)/symbols/<flavor>`, pero no el
  `mapping.txt`. Hoy un stack trace de Kotlin de una entrega no se puede leer.

## Global Constraints

- Python solo con stdlib. Los mensajes del informe van en español y sin tildes, como el resto
  del script.
- No tocar core-backend.
- No pisar entregas ya hechas: toda compilación de prueba usa
  `RELEASES_DIR=<scratchpad>` o queda en `build/`.
- No subir nada a Firebase ni a TestFlight, y no hacer push ni tocar Plane sin la aprobación
  de Ezequiel.
- Los commits van en `dev`, en inglés con prefijo convencional y con la línea
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Pre-push de lefthook: `make test-tools` y `make test` en verde.

## Review Focus

1. APK multidex con un solo dex reducido. `classes2.dex` sin el marcador R8 de dex tiene que
   dar error aunque `classes.dex` lo tenga (test `test_dex_one_without_r8_fails`).
2. Dex que solo trae marcadores `~~R8{"backend":"cf"…}` de bibliotecas: es un build sin R8 y
   tiene que dar error (test `test_dex_with_only_library_cf_marker_fails`).
3. Marcador R8 de dex en modo `debug`: también es error, porque no es un release
   (test `test_dex_r8_debug_mode_fails`).
4. Alguien apaga el shrink con `shrink=false`. La declaración explícita en Gradle tiene que
   ganar. Lo prueba la Task 2: RED antes del cambio y GREEN después.
5. El `mapping.txt` no existe donde el Makefile lo busca, porque cambió la ruta de AGP o
   porque el build falló. El `cp` sin `-` corta el target con error; no se entrega un APK sin
   su mapping (Task 2, Step 7).

---

### Task 1: Regla de R8 en la revisión del binario

**Files:**
- Modify: `tool/check_release_artifact.py`: la función nueva, la llamada en `check_apk` y el
  docstring del módulo, si enumera las reglas.
- Test: `tool/test_check_release_artifact.py`
- Modify: `docs/releases.md` §4 (una viñeta en la lista de lo que revisa el chequeo) y
  `CLAUDE.md` §5 (la viñeta de `check_release_artifact.py` suma «y que el dex pasó por R8»).

**Interfaces:**
- Produces:
  - `check_dex(dex_files: dict[str, bytes]) -> list[Finding]`. La clave es el nombre de la
    entrada del ZIP.
  - `_is_dex(name: str) -> bool`: verdadero solo para `classes.dex` y `classesN.dex` en la
    raíz del APK.
  - `check_apk` la llama con `{n: z.read(n) for n in names if _is_dex(n)}`.

- [ ] **Step 1: Escribir los tests que fallan**

En `BinaryRulesTest`, con constantes de módulo copiadas de la forma real de los marcadores:

```python
R8_DEX = b'~~R8{"backend":"dex","compilation-mode":"release","has-checksums":false,"min-api":26,"pg-map-id":"b29c","r8-mode":"full","version":"9.1.31"}'
R8_CF = b'~~R8{"backend":"cf","compilation-mode":"release","has-checksums":false,"pg-map-id":"d139","r8-mode":"full","version":"8.13.19"}'
D8_DEX = b'~~D8{"backend":"dex","compilation-mode":"debug","has-checksums":true,"min-api":26,"version":"9.1.31"}'

def test_dex_from_r8_release_passes(self):
    self.assertEqual(cra.check_dex({"classes.dex": b"x" + R8_CF + R8_DEX + b"x"}), [])

def test_dex_from_d8_fails(self):
    found = cra.check_dex({"classes.dex": D8_DEX + R8_CF})
    self.assertEqual(len(errors(found)), 1)
    self.assertIn("classes.dex", found[0].message)
    self.assertIn("R8", found[0].message)

def test_dex_with_only_library_cf_marker_fails(self):
    self.assertEqual(len(errors(cra.check_dex({"classes.dex": R8_CF}))), 1)

def test_dex_r8_debug_mode_fails(self):
    debug = R8_DEX.replace(b'"release"', b'"debug"')
    self.assertEqual(len(errors(cra.check_dex({"classes.dex": debug}))), 1)

def test_dex_one_without_r8_fails(self):
    found = cra.check_dex({"classes.dex": R8_DEX, "classes2.dex": D8_DEX})
    self.assertEqual(len(errors(found)), 1)
    self.assertIn("classes2.dex", found[0].message)

def test_apk_without_dex_fails(self):
    self.assertEqual(len(errors(cra.check_dex({}))), 1)

def test_is_dex_only_matches_root_classes(self):
    self.assertTrue(cra._is_dex("classes.dex"))
    self.assertTrue(cra._is_dex("classes12.dex"))
    self.assertFalse(cra._is_dex("assets/classes.dex"))
    self.assertFalse(cra._is_dex("classesX.dex"))
```

En `CliTest`, `make_apk` pasa a escribir `classes.dex` con `R8_DEX`, para que
`test_clean_fake_apk_passes` siga representando un APK sano. `make_apk` recibe además un
parámetro opcional `dex=R8_DEX`. Test nuevo:

```python
def test_fake_apk_without_r8_fails(self):
    code, report, _ = self.run_main(self.make_apk(dex=D8_DEX))
    self.assertEqual(code, 1)
    self.assertIn("classes.dex", report)
```

- [ ] **Step 2: Correr y verlos fallar**

Run: `python3 -m unittest discover -s tool -p 'test_*.py' 2>&1 | tail -5`
Expected: FAILED, con `AttributeError` por `check_dex` y `_is_dex` en los tests nuevos.
`test_fake_apk_without_r8_fails` falla porque da 0 en lugar de 1. Los 36 tests anteriores
siguen pasando.

- [ ] **Step 3: Implementar `check_dex` y `_is_dex`, y llamarla desde `check_apk`**

Cómo hacerlo:
- Buscar los marcadores con `re.finditer(rb"~~(D8|R8|L8)(\{[^}]*\})", data)` y leer el JSON
  con `json.loads`. Un JSON roto se ignora.
- Un dex está bien si tiene al menos un marcador `R8` con `backend == "dex"` y
  `compilation-mode == "release"`.
- Si no lo tiene, va un error por dex: `"<nombre> no paso por R8 en modo release: el codigo
  Java/Kotlin no esta reducido ni ofuscado"`.
- Sin ningún dex: `"el APK no tiene classes.dex: no se pudo revisar si paso por R8"`.
- `_is_dex` usa `re.fullmatch(r"classes\d*\.dex", name)`.

- [ ] **Step 4: Correr y verlos pasar**

Run: `python3 -m unittest discover -s tool -p 'test_*.py' 2>&1 | tail -3`
Expected: `Ran 44 tests` … `OK`.

- [ ] **Step 5: Probar contra APK reales**

Run:
```bash
python3 tool/check_release_artifact.py --flavor staging --version "$(sed -n 's/^version: *//p' pubspec.yaml)" build/app/outputs/flutter-apk/app-staging-release.apk; grep -i "dex\|R8" build/app/outputs/flutter-apk/app-staging-release.apk.check.txt
python3 tool/check_release_artifact.py --flavor dev --version "$(sed -n 's/^version: *//p' pubspec.yaml)" build/app/outputs/flutter-apk/app-dev-debug.apk; grep -i "dex\|R8" build/app/outputs/flutter-apk/app-dev-debug.apk.check.txt
```
Expected:
- Staging release: ninguna línea de dex ni R8. Puede salir NO APTO por la versión o por la
  ruta de compilación, porque ese APK es viejo y se compiló desde el repo; eso no importa acá.
- Debug de dev: una línea `classes.dex no paso por R8 en modo release…` por cada dex.
- Borrar los dos `.check.txt` después.

- [ ] **Step 6: Docs y commit**

Agregar la viñeta en `docs/releases.md` §4 y la mención en `CLAUDE.md` §5.

```bash
git add tool/check_release_artifact.py tool/test_check_release_artifact.py docs/releases.md CLAUDE.md
git commit -m "feat(release): require R8 release markers in every APK dex"
```

---

### Task 2: R8 declarado en Gradle, reglas propias y mapping en la entrega

**Files:**
- Modify: `android/app/build.gradle.kts`, en `buildTypes.release`.
- Create: `android/app/proguard-rules.pro`
- Modify: `Makefile`: `build-apk-dev-release`, `build-apk-staging-release`, `build-apk-prod`
  y el comentario de `RELEASES_DIR`.
- Modify: `docs/releases.md` (dónde queda el mapping y cómo leer un stack trace con
  `retrace`) y `docs/security-pendientes.md` (estado de §M5 y fila MOV-009 de la tabla).

**Interfaces:**
- Consumes: la regla de dex de la Task 1, que el chequeo corre en `build-apk-*-release`.
- Produces: `$(RELEASE_DIR)/symbols/<flavor>/mapping.txt` en cada entrega APK, y
  `build/symbols/mapping.txt` en `build-apk-prod`.

- [ ] **Step 1: RED. Con el shrink apagado, el build actual sale sin R8**

Run, desde la raíz del repo:
```bash
ORG_GRADLE_PROJECT_shrink=false fvm flutter build apk --release --flavor dev -t lib/main_dev.dart --dart-define-from-file config/dev.json
unzip -p build/app/outputs/flutter-apk/app-dev-release.apk 'classes*.dex' | LC_ALL=C grep -a -o '~~[DR]8{"backend":"dex"[^}]*}' | sort -u
```
Expected:
- Solo marcadores `~~D8{"backend":"dex",…}` y ningún `~~R8{"backend":"dex"`.
- `build/app/outputs/mapping/devRelease/mapping.txt` no se actualiza; mirarlo con `ls -l`.
- Si en cambio sale R8, la propiedad no se aplicó: registrarlo como Ruling y probar con
  `-Pshrink=false` vía `android/gradle.properties` temporal, sin commitearlo.

- [ ] **Step 2: Declarar R8 en `buildTypes.release`**

```kotlin
// R8 (SEG-APP-008-02). El plugin de Flutter ya lo activa, pero solo por defecto: la
// propiedad shrink=false lo apaga sin aviso. Declararlo aca lo deja fijo, y
// tool/check_release_artifact.py corta la entrega si algun dex no paso por R8.
isMinifyEnabled = true
isShrinkResources = true
proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
```

- [ ] **Step 3: Crear `android/app/proguard-rules.pro`**

Lleva tres bloques comentados, en español y sin tildes como el resto de `android/`:
1. Por qué no hay `-keep` para BCS, ML Kit ni Firebase: sus AAR traen reglas propias,
   verificadas en `configuration.txt`, y un `-keep` de más desharía parte de la ofuscación.
2. La regla `-if class * implements io.flutter.embedding.engine.plugins.FlutterPlugin` /
   `-keep,allowshrinking,allowobfuscation class <1>`, copiada de
   `flutter_proguard_rules.pro`. Flutter solo agrega ese archivo cuando el shrink está en su
   valor por defecto, y sin ella R8 puede quitar plugins (flutter/flutter#154580).
3. Quitar los logs de depuración de la app y de los SDK en release:
   ```
   -assumenosideeffects class android.util.Log {
       public static int v(...);
       public static int d(...);
       public static int i(...);
   }
   ```
   `w` y `e` se conservan para diagnóstico.

- [ ] **Step 4: GREEN. Con el shrink apagado, ahora sale con R8**

Run: el mismo comando del Step 1.
Expected:
- Aparece `~~R8{"backend":"dex","compilation-mode":"release",…}` y ningún
  `~~D8{"backend":"dex"`.
- `build/app/outputs/mapping/devRelease/configuration.txt` incluye
  `android/app/proguard-rules.pro`: `grep -c "proguard-rules.pro"` da 1 o más.

- [ ] **Step 5: Guardar el mapping en la entrega**

En el Makefile, después del `cp` del APK y antes de `$(CHECK_ARTIFACT)`:
- `build-apk-dev-release` y `build-apk-staging-release` copian
  `$(NEUTRAL_BUILD_DIR)/build/app/outputs/mapping/<flavor>Release/mapping.txt` a
  `$(RELEASE_DIR)/symbols/<flavor>/mapping.txt`.
- `build-apk-prod` lo copia a `build/symbols/mapping.txt`.
- El comentario de `RELEASES_DIR` agrega que `symbols/<flavor>` guarda también el
  `mapping.txt` de R8, para leer los stack traces de Kotlin.

- [ ] **Step 6: Entrega completa en una carpeta de prueba**

Run:
```bash
make build-apk-dev-release RELEASES_DIR=/private/tmp/claude-501/-Users-ezequielfrias-Documents-Desarrollo-3DLINK-SENIAT/62665160-ffe7-4427-ba9a-4dd12f1590fd/scratchpad/r8-check
```
Expected:
- `Resultado: APTO`.
- Existe `…/r8-check/v<version>/symbols/dev/mapping.txt`.
- En ese mapping, `grep -E "^com\.dlink\.seniat\.(BarcodeScanChannel|FaceDetectionChannel|DeviceKeyChannel) ->"`
  muestra nombres cortos en las que aparezcan, no `com.dlink.seniat.…`. R8 puede fusionar o
  quitar alguna; en el mapping de staging del 2026-11-26 `DeviceKeyChannel` no figura.
- El APK no contiene `mapping.txt`: `unzip -l … | grep -c mapping` da 0.

- [ ] **Step 7: Prueba del corte por mapping ausente**

Run: `make -n build-apk-staging-release | grep mapping`
Expected: el `cp` del mapping aparece sin `-` delante, antes de la línea de
`check_release_artifact.py`.

- [ ] **Step 8: Docs, suite y commit**

Actualizar `docs/releases.md`:
- dónde queda el mapping;
- cómo leer un stack trace:
  `~/Library/Android/sdk/cmdline-tools/latest/bin/retrace <mapping.txt> <stacktrace.txt>`.
  Si esa herramienta no está, decirlo y dejar la ruta a confirmar.

En `docs/security-pendientes.md` §M5 va «Estado (2026-12-02)»:
- R8 declarado;
- la regla de dex en la revisión del binario;
- el mapping guardado en la entrega;
- falta la prueba en el teléfono de la Task 3.

Run: `make test-tools && make ci 2>&1 | tail -3`
Expected: los dos con exit 0.

```bash
git add android/app/build.gradle.kts android/app/proguard-rules.pro Makefile docs/releases.md docs/security-pendientes.md
git commit -m "build(android): declare R8 for release and keep its mapping with each delivery"
```

---

### Task 3: Prueba en un Android físico (la hace Ezequiel con el teléfono)

**Files:** ninguno. El resultado va al ledger y, después, al comentario de Plane.

**Interfaces:**
- Consumes: el APK de `…/scratchpad/r8-check/v<version>/SeniatApp-dev-v<version>.apk` del
  Step 6 de la Task 2.

- [ ] **Step 1: Instalar**

Run: `~/Library/Android/sdk/platform-tools/adb devices` y después
`adb install -r "<apk de r8-check>"`.
Expected: `Success`. Va firmado con la upload key, así que actualiza la instalación de QA sin
borrar datos.

- [ ] **Step 2: Recorrido, en el ambiente dev**

| # | Qué probar | SDK o plugin que ejercita |
|---|---|---|
| 1 | Arranque e inicio de sesión con usuario y clave | Flutter, dio, flutter_secure_storage |
| 2 | Cerrar la app del todo y volver a abrir: la sesión sigue | flutter_secure_storage |
| 3 | Prueba de vida (BCS) en un flujo que la pida | `net.erroba.bcssdk`, Neurotec, protobuf |
| 4 | Foto y lectura de la cédula | ML Kit text-recognition, camera, image_picker |
| 5 | Fe de vida simulada: rostro, ojos y giro | ML Kit face-detection (`FaceDetectionChannel`) |
| 6 | Lector QR de facturación | ML Kit barcode (`BarcodeScanChannel`) |
| 7 | Vincular la huella y entrar con ella | biometric_signature, local_auth (`DeviceKeyChannel`) |
| 8 | Recibir un push con la app cerrada y abrirlo | firebase_messaging |
| 9 | Compartir un PDF (comprobante RIF) y abrir un enlace externo | pdf, share_plus, url_launcher |
| 10 | Pantallas con video o webview, si la versión las muestra | video_player, flutter_inappwebview |

Expected: las 10 funcionan como en el APK de QA de la misma versión.

- [ ] **Step 3: Si algo falla**

Juntar `adb logcat -d | grep -E "ClassNotFound|NoSuchMethod|NoSuchField|R8|proguard"`.
- Si aparece una clase que falta, se agrega el `-keep` más angosto que la cubra, con
  comentario, y se repite la Task 2 desde el Step 6.
- El fallo de vinculación ya conocido en Android (memoria `android-phone-link-key-failure`)
  existía antes de este cambio; R8 ya corría en esos builds. Si el punto 7 falla igual que
  antes, se anota y no bloquea este ticket.

---

### Task 4: Cierre (solo con la aprobación de Ezequiel)

- [ ] **Step 1:** `git push` de `dev`, con el pre-push en verde.
- [ ] **Step 2:** Comentario en STVULNERAC-43 y pase a Done. El comentario lleva:
  - el diff de Gradle;
  - la prueba RED→GREEN con `shrink=false`;
  - los marcadores R8 del dex;
  - la muestra del mapping con las clases propias renombradas;
  - el informe APTO del chequeo;
  - la tabla de la Task 3 con su resultado.
- [ ] **Step 3:** Actualizar la memoria `pentest-2026-11-hardening.md` y borrar
  `scratchpad/r8-check` y el área `.superpowers/sdd/` de este plan.
