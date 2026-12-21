# Diseño: onboarding "Crear o activar mi cuenta digital"

Fecha: 2026-08-18 · Estado: aprobado, en implementación

Maquetación del flujo de activación de cuenta digital para **persona natural que ya tiene usuario
SENIAT**, a partir de las 34 imágenes de `design seniat/`. **Sin integración de backend**: las
pantallas funcionan de punta a punta con datos de demo, pero la cámara, la galería y la biometría
son reales.

---

## Alcance

Dentro:

- `crear o activar mi cuenta` (persona natural / jurídica) y `Persona Natural` (ya tengo usuario /
  soy nuevo).
- Las 20 pantallas del camino "Ya tengo usuario SENIAT", incluidas sus variantes de estado.
- Cámara, galería y biometría reales, con sus permisos en Android e iOS.

Fuera:

- Persona jurídica y "Soy nuevo, no tengo cuenta SENIAT": no tienen diseño. Van a
  `PendingDesignScreen` para que ningún botón sea un callejón sin salida.
- Cualquier llamada de red. No hay DTO, ni repositorio, ni interceptores nuevos.
- Persistencia del avance. El progreso vive en memoria mientras el flujo está abierto.

---

## Decisiones tomadas antes de diseñar

Seis preguntas cuya respuesta cambiaba el diseño de raíz:

| Tema | Decisión | Motivo |
|---|---|---|
| Paquetes nativos | `camera`, `image_picker`, `local_auth`, `permission_handler` | Es el mínimo para que las pantallas 6, 10, 11 y biometría se vean y funcionen como el comp |
| Contador de pasos | Unificar a **9 pasos** | El comp es inconsistente ("de 10" en unas, "de 9" en otras). Un enum define orden y total |
| Ayudas de demo | Se mantienen, visibles **solo en flavor dev** | `AppConfig.useFakeAuth` solo puede ser `true` en dev, así que no llegan a producción |
| Bifurcación de contraseña | **Ambas ramas pasan por biometría** | El resumen final dice "Seguridad configurada · Biometría nativa" en las dos versiones |
| Mapa del paso 7 | Ilustración propia con `CustomPaint` | El comp dice "Mapa simulado". Un mapa real exigiría una API key en el cliente, prohibida por CLAUDE.md |
| Comprobante QR | Widget estilizado, sin paquete | El comp dibuja un ícono de QR, no un código escaneable |
| Login del flujo | Pantalla nueva, la `LoginScreen` actual no se toca | Son cosas distintas: este login continúa el wizard, no abre sesión |

---

## Navegación: una ruta por paso

Se evaluaron tres opciones:

- **A. Una ruta `go_router` por paso** — elegida.
- **B. Una sola ruta con un `PageView` interno.**
- **C. Híbrido:** rutas para los hitos, `PageView` dentro del wizard.

Gana **A** porque el botón atrás del sistema y el swipe de iOS funcionan sin código, cada pantalla se
monta sola en un test sin router, y el mapa completo del flujo queda legible en un archivo. Es
además lo que ya pide CLAUDE.md: las pantallas reciben callbacks y el router decide los destinos.

B parece más simple y se paga después: hay que interceptar el back con `PopScope` paso por paso, el
swipe de iOS deja de funcionar, y para testear la pantalla de revisión hay que avanzar trece pasos o
inyectar estado a mano. C mezcla los inconvenientes de las dos sin resolver ninguno del todo.

El costo de A son ~24 entradas de ruta. Se contiene agrupándolas en un helper propio dentro de
`core/router/`, para que `app_router.dart` no se convierta en un muro.

---

## Estructura

```
lib/features/onboarding/
  data/
    onboarding_demo_source.dart      # unico lugar con datos de demo
  domain/entities/
    onboarding_step.dart             # enum: orden + total. El badge se calcula
    account_profile.dart
    account_situation.dart
    identity_summary.dart
    verified_contact.dart
    captured_media.dart
    fiscal_address.dart
    onboarding_data.dart
  presentation/
    onboarding_notifier.dart         # estado del wizard, sin I/O
    onboarding_state.dart
    screens/                         # 24 pantallas
    widgets/                         # lo especifico de onboarding
```

No hay repositorio abstracto ni clases `UseCase`: CLAUDE.md prohíbe las que solo delegan, y hoy no
hay nada a lo que delegar. `onboarding_demo_source.dart` es el archivo que se reemplaza cuando
llegue la API.

`OnboardingStep` es lo que arregla el contador roto del comp: define orden y total en un solo lugar,
y el header calcula "Paso 3 de 9 · Verificar correo electrónico" a partir de él. Agregar o mover un
paso no puede desincronizar el contador.

---

## Componentización

De las 34 imágenes salen 14 componentes reutilizables. Va a `core/widgets/` lo que serviría a otra
feature; se queda en la feature lo que hoy solo tiene sentido en este flujo.

| Componente | Ubicación | Usos |
|---|---|---|
| `OnboardingScaffold` | feature | 20 |
| `OnboardingHeader` | feature | 20 |
| `StepBadge` | feature | 16 |
| `OptionCard` | `core/widgets` | 6 |
| `InfoBanner` | `core/widgets` | 12 |
| `MarkerList` | `core/widgets` | 5 |
| `TaskRow` | feature | 2 pantallas × 5 filas |
| `ConsentCheckbox` | `core/widgets` | 2 |
| `OtpField` | `core/widgets` | 2 pantallas × 5 estados |
| `ResultPanel` | `core/widgets` | 5 |
| `BottomActionBar` | `core/widgets` | 12 |
| `KeyValueRow` | `core/widgets` | 2 |
| `AddressListItem` | feature | 2 |
| `PasswordStrengthMeter` | feature | 1 |

Más tres widgets de dibujo sin paquetes: `SimulatedMap`, `CameraFrameOverlay` y `QrPlaceholder`.

### Ampliaciones al sistema de diseño

- **`AppColors`**: `infoSurface`, `successSurface`, `warningSurface`, `overlayDark`, `chipSurface` y
  los tres tonos del mapa simulado.
- **`AppButton`**: variantes `success`, `onDark` y `onDarkSecondary`, más soporte de ícono a la
  derecha ("Continuar →").
- **`AppTextField`**: `labelAbove`, `isRequired` y `helperText`. El formulario de domicilio y el
  login del flujo usan etiqueta **arriba** del campo con asterisco rojo, no la flotante actual. Se
  agrega la variante al componente existente en vez de crear un campo paralelo.

---

## Cámara, biometría y permisos

Tres piezas en `core/`, al mismo nivel en que `core/storage` envuelve al secure storage:

- `core/device/permission_service.dart` — abstracción sobre `permission_handler`. Un solo lugar
  decide qué pasa cuando el permiso quedó denegado permanentemente.
- `core/device/biometric_service.dart` — abstracción sobre `local_auth`. Expone disponibilidad y
  autenticación, que es lo que la pantalla de biometría necesita para elegir entre el botón
  principal y "Mi dispositivo no tiene biometría".
- `core/widgets/camera_capture_view.dart` — vista de captura sobre `camera`, detrás de una
  abstracción `CaptureController`.

Esa abstracción cubre dos necesidades con un solo mecanismo: la implementación falsa alimenta los
botones "Simular fallo" y "Simular sin servicio" del comp en flavor dev, **y** hace testeables las
tres pantallas de cámara sin un dispositivo. Todo se inyecta por Riverpod, así que los tests las
reemplazan con `mocktail` sin tocar las pantallas.

### Configuración nativa

| Plataforma | Cambio | Por qué |
|---|---|---|
| Android | `MainActivity` → `FlutterFragmentActivity` | Sin esto `local_auth` falla **en runtime**, sin error de compilación |
| Android | `CAMERA` y `USE_BIOMETRIC` en el manifest | |
| iOS | `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`, `NSFaceIDUsageDescription` | Sin la descripción iOS **crashea**, no deniega |
| Ambas | Verificar soporte SPM de `permission_handler` antes de agregarlo | Si no lo soporta, Flutter reintroduce CocoaPods, prohibido por CLAUDE.md |

Los textos de permiso son visibles para el usuario: van en español y con acentos.

Contingencia si `permission_handler` no soporta SPM: apoyarse en los errores que ya devuelven
`camera` e `image_picker` y sumar solo `app_settings` para el enlace a Ajustes.

---

## Tests

CLAUDE.md exige notifier con repositorio mockeado y mapeo DTO → entity. No hay repositorio ni DTO,
así que el equivalente es:

- `onboarding_notifier_test.dart`: avance de pasos, bifurcación de contraseña, y que el contador
  nunca se desincronice del enum.
- Un test por componente nuevo de `core/widgets/`.
- Widget tests de las pantallas con lógica real: OTP con su estado de error, consentimiento que
  habilita el botón, medidor de fuerza, selección de dirección.
- El test de accesibilidad que ya usa el repo (`textScaleFactor` 1.6, ancho 320) sobre las pantallas
  del flujo.

No cubren: la cámara real ni la biometría real. Ambas se ejercitan con su implementación falsa; el
camino de hardware se verifica a mano en dispositivo.

---

## Fases

1. Paquetes y configuración nativa (incluye la verificación de SPM).
2. Sistema de diseño: colores, variantes de `AppButton`, `labelAbove` en `AppTextField`.
3. Los 14 componentes + los 3 widgets de dibujo, con sus tests.
4. Entrada al flujo: selector de perfil, situación, login, checklist.
5. Wizard pasos 1–4: identidad, prueba de vida, correo, teléfono.
6. Wizard pasos 5–9: cédula, foto facial, domicilio, contraseña, biometría, éxito.
7. Documentación y `make ci` en verde.
