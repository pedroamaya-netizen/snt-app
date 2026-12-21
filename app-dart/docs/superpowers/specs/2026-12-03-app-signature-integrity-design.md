# Integridad de la firma de la app en Android (SEG-APP-003-03)

**Fecha:** 2026-12-03 · **Ticket:** Plane STVULNERAC-26 [SEG-APP-003-03] · **Hallazgo:** SENIAT-MOV-003

## Para qué

El informe del pentest (págs. 6-7) muestra que un APK de SeniatApp se puede modificar, firmar con
otra llave y usar igual. El ticket pide: «APK modificado o reempaquetado falla controles
sensibles; firma oficial no genera falsos rechazos». La prueba de cierre que propone es
reempaquetar un APK de ensayo, intentar el onboarding y ver el rechazo.

La app hoy no mira su propia firma. `tool/check_release_artifact.py` solo verifica, al entregar,
que el APK no venga firmado con la clave debug.

**Qué es y qué no es.** Es un chequeo dentro de la app: encarece el ataque, pero quien reempaqueta
también puede parchearlo. Lo que no se puede saltar es la verificación en el servidor con
Play Integrity y App Attest (SEG-APP-003-02, STVULNERAC-25, pendiente de backend; pedido en
`../pedido-backend-play-integrity-2026-12-02.md`). Este diseño deja la consulta del veredicto en un
solo lugar en Dart, para que más adelante la alimente también esa señal o freeRASP (#24) sin tocar
las pantallas.

## Decisiones de Ezequiel (2026-12-03)

- **Si la firma no coincide, se bloquea solo lo sensible**, con un aviso. El resto de la app sigue
  funcionando. Se descartó bloquear la app entera: un error en la lista de huellas dejaría a todos
  los usuarios de un flavor sin app.
- **Chequeo propio, sin paquetes nuevos** (camino 1). Se descartaron:
  - freeRASP: es un paquete cerrado que necesita aprobación, y la versión gratuita envía datos del
    dispositivo a Talsec;
  - solo servidor: depende de backend y no cubre dev.

## Metas

1. La app Android sabe si la firma con la que se instaló es una de las oficiales de su flavor.
2. Con una firma que no es oficial, quedan bloqueadas las entradas previas a la sesión: iniciar
   sesión con clave o con huella, activar la cuenta, y recuperar la clave o los datos. Se muestra un
   aviso de copia no oficial.
3. Una entrega con una firma que no está en la lista oficial no sale:
   `tool/check_release_artifact.py` la corta. Es el seguro contra los falsos rechazos.
4. El cierre del ticket se prueba con un APK reempaquetado en el emulador (bloqueado) y con el
   oficial (sin bloqueo).

## No metas

- **iOS.** El hallazgo es del APK. En iOS, reempaquetar obliga a volver a firmar con otro equipo, y
  el control que corresponde es App Attest (#25). El servicio en iOS responde siempre «oficial».
- **Enviar el veredicto al backend.** No hay endpoint. Queda para #25.
- **Detección de root, Frida o depurador.** Eso es #24.
- **Anti-parcheo del propio chequeo** (checksums del dex, chequeos duplicados en nativo). Se puede
  saltar igual. Lo que lo encarece es R8 y la ofuscación, que ya están.

## Anti-metas

- **Que la app oficial bloquee a alguien.** Eso incluye una versión bajada de Play una vez que
  Google la vuelva a firmar (ver Restricciones).
- **Que el bloqueo cierre una sesión existente** o impida usar la app ya logueada.
- **Que el chequeo dependa de la red** o demore el arranque.

## Restricciones

- **Huella oficial actual:** la upload key, SHA-256
  `af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb` (CN=3dlink). Firma todos los
  APK de dev y staging entregados (comprobado en 0.22.0+33 de staging y en 0.23 a 0.25 de dev).
- **Play App Signing.** El 2026-12-02 se decidió publicar staging (pista interna) y prod por
  Play Console. Al 2026-12-03 las apps ya están creadas en Play Console, pero no se subió nada, y
  no existe un target de AAB. Play vuelve a firmar con la llave de firma de la app que guarda
  Google, así que lo que baja el usuario lleva **otra** huella, que se conoce recién con la
  primera subida. Por eso este trabajo sale con la upload key sola, y `docs/releases.md`
  §Producción gana un procedimiento obligatorio para la primera subida de cada flavor:
  1. subir el AAB como **borrador sin publicar** (en ninguna pista);
  2. copiar la huella SHA-256 de Play Console (Integridad de la app → Firma de apps) a
     `signing-certs.json`;
  3. recompilar y recién entonces publicar.

  Si se usa el «Uso compartido interno de apps» de Play, que firma con otra llave, su huella se
  agrega igual. Las entregas directas (APK por Firebase App Distribution) siguen firmadas con la
  upload key, así que esa huella se queda en la lista. `check_release_artifact.py` nunca ve el APK
  que firma Google. Cuando se cree el target de AAB (fuera de este trabajo), tendrá que negarse a
  subir staging o prod si la lista de ese flavor no tiene, además de la upload key, la huella de
  Play. Queda anotado en el mismo apartado de `docs/releases.md`.
- **Repetición del pentest (decisión de Ezequiel, 2026-12-03).** Las herramientas que instrumentan
  un APK sin root (objection `patchapk`, Frida gadget) lo vuelven a firmar, así que ese APK queda
  bloqueado. Lo resuelve el equipo de certificación: Frida en un dispositivo con root (no vuelve a
  firmar) o parcheando el chequeo. **No** se agrega una huella de ensayo a ninguna lista ni se arma
  una variante de certificación. Se avisa en `docs/security-pendientes.md` para comunicarlo cuando
  se pida la repetición.
- **Debug.** `flutter run` en debug firma con la clave debug. En `kDebugMode` el servicio responde
  «oficial» sin consultar, para no bloquear el desarrollo. Como es una constante, el AOT del
  release elimina esa rama (CLAUDE.md §5).
- **Un release sin `key.properties`** cae a la firma debug (`build.gradle.kts`). Ese APK queda
  bloqueado, y el chequeo de entregas ya lo rechaza. Es correcto.
- `minSdk` es 26. `GET_SIGNING_CERTIFICATES` existe desde la API 28. En la 26 y la 27 hay que usar
  `GET_SIGNATURES`.
- Sin paquetes nuevos (CLAUDE.md §2). Kotlin, Dart y Python solo con stdlib.

## Cómo funciona

### 1. Lista de huellas: una sola fuente

Archivo versionado `android/app/signing-certs.json`. No es secreto: una huella de certificado es
pública.

```json
{
  "dev":     ["af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb"],
  "staging": ["af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb"],
  "prod":    ["af1190ec918c338b9eb30c1e5cafe49d189414a7437b6448a1d87dfa616faedb"]
}
```

- **Gradle** la lee y la inyecta en cada flavor, en minúsculas y sin `:`. Por ejemplo como
  `resValue("string", "allowed_signing_certs", "<huellas separadas por coma>")`, o como
  `buildConfigField`. Elige el builder; `resValues` ya está activo.
- **`tool/check_release_artifact.py`** la lee y exige que la huella del APK (de
  `apksigner verify --print-certs`) esté en la lista del flavor. Si no está, sale un error que
  nombra la huella encontrada y el archivo a editar.

### 2. Nativo (Kotlin), en el canal `com.dlink.seniat/runtime` que ya existe

Va como método nuevo, `signingStatus`, junto a `isEmulator` en `MainActivity`, o en una clase
aparte como las otras `*Channel`; elige el builder. Pasos:

- Leer los certificados con los que se instaló el paquete:
  - API 28 o más: `GET_SIGNING_CERTIFICATES`. Con varios firmantes, `apkContentsSigners`. Con uno,
    `signingCertificateHistory`, que incluye la rotación de llave.
  - API 26 y 27: `GET_SIGNATURES`.
- Calcular el SHA-256 de cada certificado y compararlo con la lista inyectada.
- Devolver `"official"` si **algún** certificado del firmante actual está en la lista,
  `"unofficial"` si ninguno está, y `"unknown"` si falla la lectura (excepción, lista vacía o
  inyección rota).
- No devuelve las huellas a Dart: Dart no necesita compararlas.

### 3. Dart

- `RuntimeEnvironmentService` (`lib/core/device/runtime_environment_service.dart`) gana
  `Future<AppSignatureStatus> signatureStatus()`. Es un enum: `official`, `unofficial` y
  `unknown`. En iOS y en `kDebugMode` devuelve `official`. Si el canal lanza, devuelve `unknown`.
- `appIntegrityProvider`, un `FutureProvider`, vive en `core/device`, sin reintento automático
  (CLAUDE.md §7). Se calcula una sola vez por proceso.
- **Regla:** solo `official` habilita lo sensible. `unofficial` y `unknown` bloquean. Es el mismo
  criterio de «fallar cerrado» del servicio. Leer los certificados del propio paquete no debería
  fallar en ningún Android real; si `unknown` apareciera en la práctica, se vería en la prueba de
  QA y se revisaría.
- Mientras el provider carga (milisegundos), las acciones sensibles esperan su valor. No se
  habilitan de forma optimista.

### 4. Dónde se bloquea

Una copia reempaquetada se instala aparte de la oficial (otra firma, otros datos), así que nunca
tiene sesión. Basta con cerrar las entradas previas a la sesión:

| Entrada | Ruta | Cómo se bloquea |
|---|---|---|
| Iniciar sesión con clave | `/login` | El login se sigue mostrando (es la pantalla de llegada), con el aviso arriba y «Iniciar sesión» deshabilitado |
| Ingresar con huella | `/login` (y la variante con llave vinculada) | Igual: el botón se deshabilita |
| Activar la cuenta y onboarding (incluye la prueba de vida) | `/activate` y subrutas | Guard del router → pantalla de aviso |
| Recuperar la clave | `/forgot-password` y subrutas | Guard del router → pantalla de aviso |
| Recuperar mis datos | `/forgot-info` y subrutas | Guard del router → pantalla de aviso |

Lo que sigue abierto sin sesión: bienvenida, ayuda, privacidad y la pantalla de llegada.

**No se toca la sesión restaurada.** Si alguien ya tiene sesión (solo puede pasar en la app
oficial), el bloqueo no la cierra ni la redirige. Eso cumple la anti-meta.

Boceto del aviso: en el login va dentro de la tarjeta; en las rutas bloqueadas, como pantalla
propia con «Volver».

```
┌──────────────────────────────────────────┐
│  ⚠  Esta copia de SeniatApp no es oficial │
│                                          │
│  Por tu seguridad, no puedes iniciar     │
│  sesión, activar tu cuenta ni recuperar  │
│  tus datos desde aquí. Descarga SeniatApp│
│  desde la tienda oficial.                │
│                                          │
│  [ Volver ]                              │
└──────────────────────────────────────────┘
```

Los textos llevan acentos y tuteo, como el resto de la app. Con `unknown` se usa el mismo aviso:
para el usuario la diferencia no importa.

## Pruebas

- **Python:** tests de la regla nueva en `tool/test_check_release_artifact.py`. Huella en la lista
  → sin error; huella ajena → error con la huella; JSON sin el flavor → error.
- **Dart:**
  - el servicio con el canal simulado (cada valor, y la excepción → `unknown`);
  - el provider;
  - el guard del router con `unofficial` y con `unknown` en cada ruta de la tabla;
  - el login con el botón deshabilitado y el aviso;
  - una sesión restaurada que no se bloquea;
  - los responsive de siempre (texto al 160 % y 320 px).
- **Kotlin:** la comparación de huellas en una función pura (`ByteArray` → hex → pertenece a la
  lista). Si hay tests JVM en el módulo, se prueba ahí. Si no, la cubre la prueba en el emulador.
  Decide el builder.
- **Cierre del ticket, en el emulador SeniatQA:**
  1. APK release de dev oficial → login, activar y recuperar funcionan.
  2. El mismo APK vuelto a firmar con una llave de ensayo (`apksigner sign` con un keystore
     descartable en el scratchpad, sin tocar el código) → el login muestra el aviso, «Iniciar
     sesión» queda deshabilitado, y `/activate`, `/forgot-password` y `/forgot-info` muestran la
     pantalla de aviso.
  3. `tool/check_release_artifact.py` sobre el APK vuelto a firmar → NO APTO, nombrando la huella
     ajena.

## Documentación

- `docs/security-pendientes.md`: estado nuevo en M4 o en una sección propia para 003-03.
- `CLAUDE.md` §5: una viñeta sobre la lista de huellas y el paso de Play.
- `docs/releases.md` §Producción: agregar la huella de Play App Signing a `signing-certs.json`
  antes de la primera publicación en Play.
- `docs/features/`: no es una feature de usuario, así que no lleva doc de feature. Si el builder
  cree que hace falta, un apartado en el doc de seguridad alcanza.

## Lo que queda en manos del builder

- Dónde va el código Kotlin: en `MainActivity` o en una clase `*Channel` aparte.
- Cómo se inyecta la lista: `resValue` o `buildConfigField`.
- El nombre exacto de los providers y del widget del aviso, y si el aviso es un componente de
  `core/widgets`. Lo usan dos pantallas, así que puede serlo (CLAUDE.md, Interfaz de usuario §3).
- Si el guard va en el `redirect` global o en el de cada `GoRoute`.
