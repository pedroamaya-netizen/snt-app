# Plan de implementación: inicio de sesión y pantalla principal

> **Estado: ejecutado.** Las 15 tareas están hechas. Cierre verificado con `make ci`: formato sin
> cambios, `flutter analyze` en 0 issues, 325 tests en verde y el APK debug del flavor `dev`
> compilando. Las desviaciones respecto del spec están al final de
> [el documento de diseño](../specs/2026-08-18-login-home-design.md).
>
> Las cajas de verificación quedan como registro de los pasos, no como pendientes.

**Objetivo:** maquetar las cinco pantallas de `design seniat/Iniciar Sesion/` y las dos de
`design seniat/Home/`, con biometría y permiso de notificaciones reales, sin backend.

**Arquitectura:** dos features nuevas (`home`, `notifications`), reescritura de `LoginScreen`, y un
`AppPreferences` en `core` para lo que no es secreto. El Home no importa ninguna otra feature: los
datos que necesita salen de su propio repositorio y el logout entra como callback desde el router.

**Stack:** Flutter 3.47.0 vía fvm · Riverpod 3 con codegen · go_router 17 · freezed 3 ·
flutter_secure_storage 11 · local_auth 3 · permission_handler 13.

**Spec:** [2026-08-18-login-home-design.md](../specs/2026-08-18-login-home-design.md)

## Restricciones globales

- `fvm flutter` / `fvm dart`, nunca pelados. Regenerar con `make gen` tras tocar `@freezed`,
  `@riverpod`, `@JsonSerializable` o `@RestApi`.
- **No agregar paquetes.** Ninguna tarea de este plan lo necesita.
- `fvm flutter analyze` en **0 issues**. `public_member_api_docs` está activo: todo miembro público
  lleva dartdoc. `lines_longer_than_80_chars` aplica también a los dartdoc.
- Documentación y comentarios en **español**; identificadores y nombres de archivo en **inglés**.
  Comentarios en ASCII; **el texto que ve el usuario lleva acentos**.
- No empezar una línea de comentario con la palabra "Todo": `flutter_style_todos` la lee como un
  TODO mal formado y `analyze` falla.
- Ningún widget de pantalla escribe un color, tamaño de fuente, espaciado o radio literal: sale de
  `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`.
- Las pantallas **no navegan**: reciben callbacks y el router decide.
- Toda pantalla sobrevive a `textScaleFactor` 1.6 y a 320px de ancho.
- `riverpod_generator` le saca el sufijo `Notifier` al nombre: `class HomeNotifier` genera
  `homeProvider`.
- Todo provider que haga I/O lleva `@Riverpod(retry: _noAutoRetry)`.
- En tests: `pump()` y no `pumpAndSettle()` si hay un `CircularProgressIndicator`;
  `loadAppFonts()` de `test/support/load_app_fonts.dart` para medir layout.

---

## Estructura de archivos

**Core (tokens y componentes compartidos)**

| Archivo | Responsabilidad |
|---|---|
| `lib/core/theme/app_colors.dart` | +`dashboardGradient`, +`onDarkSurface` |
| `lib/core/widgets/app_icon_badge.dart` | `AppChip` gana `icon` y `AppChip.onDark` |
| `lib/core/widgets/app_checkbox.dart` | **nuevo** — casilla cuadrada con etiqueta, 44px táctiles |
| `lib/core/widgets/app_text_field.dart` | error con ícono vía el slot `error:` |
| `lib/core/widgets/section_header.dart` | **nuevo** — título de sección + enlace opcional |
| `lib/core/widgets/stat_tile.dart` | **nuevo** — métrica tintada tocable |
| `lib/core/preferences/app_preferences.dart` | **nuevo** — `ChangeNotifier` sobre `SecureStorage` |
| `lib/core/preferences/preferences_providers.dart` | **nuevo** — provider de lo anterior |
| `lib/core/session/biometric_session_store.dart` | **nuevo** — refresh token para reingreso biométrico |

**Auth**

| Archivo | Responsabilidad |
|---|---|
| `lib/features/auth/data/dtos/auth_dtos.dart` | `LoginRequestDto.username` |
| `lib/features/auth/data/auth_remote_data_source.dart` | firma y fake con `username` |
| `lib/features/auth/domain/auth_repository.dart` | `login({username, password})` |
| `lib/features/auth/data/auth_repository_impl.dart` | idem |
| `lib/features/auth/presentation/auth_notifier.dart` | `login({username, password, rememberUser})`, `loginWithBiometrics()` |
| `lib/features/auth/presentation/screens/login_screen.dart` | reescritura completa |
| `lib/features/auth/presentation/widgets/login_hero.dart` | **nuevo** — hero con logo, titular y chips |
| `lib/features/auth/presentation/widgets/network_backdrop.dart` | **nuevo** — patrón decorativo |
| `lib/features/auth/presentation/widgets/login_footer_links.dart` | **nuevo** — los cinco enlaces |

**Notifications**

| Archivo | Responsabilidad |
|---|---|
| `lib/features/notifications/domain/entities/notification_category.dart` | enum con las 5 categorías |
| `lib/features/notifications/presentation/notification_setup_notifier.dart` | selección + permiso + persistencia |
| `lib/features/notifications/presentation/screens/notification_setup_screen.dart` | la pantalla |
| `lib/features/notifications/presentation/widgets/notification_category_card.dart` | una fila |

**Home**

| Archivo | Responsabilidad |
|---|---|
| `lib/features/home/domain/entities/active_profile.dart` | `sealed ActiveProfile` |
| `lib/features/home/domain/entities/personal_dashboard.dart` | datos del Home natural |
| `lib/features/home/domain/entities/company_dashboard.dart` | datos del Home jurídico |
| `lib/features/home/domain/entities/dashboard_shared.dart` | `StatusLine`, `QuickAction`, `DashboardTask`, `LinkedCompany` |
| `lib/features/home/domain/home_repository.dart` | interfaz |
| `lib/features/home/data/home_demo_source.dart` | único archivo con datos inventados |
| `lib/features/home/data/home_repository_impl.dart` | sobre el demo source |
| `lib/features/home/presentation/active_profile_notifier.dart` | perfil activo |
| `lib/features/home/presentation/home_notifier.dart` | dashboard del perfil activo |
| `lib/features/home/presentation/screens/home_screen.dart` | elige vista según perfil |
| `lib/features/home/presentation/screens/personal_home_view.dart` | Home natural |
| `lib/features/home/presentation/screens/company_home_view.dart` | Home jurídico |
| `lib/features/home/presentation/widgets/home_shell.dart` | shell + barra inferior |
| `lib/features/home/presentation/widgets/dashboard_hero.dart` | hero azul de las dos vistas |
| `lib/features/home/presentation/widgets/situation_card.dart` | tarjeta translúcida de estado |
| `lib/features/home/presentation/widgets/quick_action_grid.dart` | accesos rápidos |
| `lib/features/home/presentation/widgets/portfolio_card.dart` | cartelera personal |
| `lib/features/home/presentation/widgets/identity_card.dart` | identidad digital |
| `lib/features/home/presentation/widgets/task_card.dart` | tarea / vencimiento |
| `lib/features/home/presentation/widgets/profile_switcher_sheet.dart` | hoja de selección de perfil |

**Router y arranque**

| Archivo | Responsabilidad |
|---|---|
| `lib/core/router/routes.dart` | rutas nuevas |
| `lib/core/router/app_router.dart` | shell, guard de notificaciones, cableado de callbacks |
| `lib/bootstrap.dart` | restaura `AppPreferences` antes del primer frame |

---

## Tarea 1: Tokens y `AppChip`

**Archivos:**
- Modificar: `lib/core/theme/app_colors.dart`
- Modificar: `lib/core/widgets/app_icon_badge.dart`
- Test: `test/core/widgets/app_chip_test.dart`

**Interfaces producidas:**

```dart
// AppColors
static const onDarkSurface = Color(0x26FFFFFF);
static const dashboardGradient = LinearGradient(...); // #0E1F52 -> #1B3A80

// AppChip
const AppChip({required String label, Key? key, IconData? icon,
    Color background, Color foreground});
const AppChip.onDark({required String label, Key? key, IconData? icon});
```

- [ ] **Paso 1: test que falla** — `AppChip.onDark` muestra la etiqueta y el ícono, y
      `AppChip` sin ícono no dibuja ningún `Icon`.
- [ ] **Paso 2:** `fvm flutter test test/core/widgets/app_chip_test.dart` → falla por parámetro
      inexistente.
- [ ] **Paso 3:** agregar los dos tokens; `AppIconBadge.onDark` deja de usar el literal
      `0x26FFFFFF` y usa `AppColors.onDarkSurface`; `AppChip` gana `icon` y `.onDark`.
- [ ] **Paso 4:** test en verde + `make analyze`.

---

## Tarea 2: `AppCheckbox` y muerte del `_RememberRow` duplicado

**Archivos:**
- Crear: `lib/core/widgets/app_checkbox.dart`
- Modificar: `lib/features/onboarding/presentation/screens/onboarding_login_screen.dart`
- Test: `test/core/widgets/app_checkbox_test.dart`

**Interfaces producidas:**

```dart
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    required bool value,
    required ValueChanged<bool>? onChanged,
    required String label,
    Key? key,
  });
}
```

Cuadrado de 20px con radio `AppRadius.sm` —el comp del login usa cuadrado, no el círculo de
`ConsentCheckbox`—, altura táctil `AppSizes.minTouchTarget`, `Semantics(checked:)` para que el lector
de pantalla anuncie el rol y el estado.

- [ ] **Paso 1: tests que fallan**

```dart
testWidgets('AppCheckbox notifica el valor invertido al tocar', (tester) async {
  bool? received;
  await tester.pumpWidget(_wrap(AppCheckbox(
    value: false,
    label: 'Recordar usuario',
    onChanged: (v) => received = v,
  )));
  await tester.tap(find.text('Recordar usuario'));
  expect(received, isTrue);
});

testWidgets('AppCheckbox expone el estado en la semantica', (tester) async {
  await tester.pumpWidget(_wrap(const AppCheckbox(
    value: true, label: 'Recordar usuario', onChanged: null,
  )));
  expect(tester.getSemantics(find.text('Recordar usuario')).hasFlag(
    SemanticsFlag.isChecked), isTrue);
});
```

- [ ] **Paso 2:** correr y ver que falla por clase inexistente.
- [ ] **Paso 3:** implementar `AppCheckbox`.
- [ ] **Paso 4:** reemplazar el `_RememberRow` privado de `OnboardingLoginScreen` por
      `AppCheckbox` + el enlace, borrando la clase privada. Verificar que
      `test/features/onboarding/presentation/onboarding_screens_test.dart` sigue verde.
- [ ] **Paso 5:** `make analyze` y `make test`.

---

## Tarea 3: error con ícono en `AppTextField`

**Archivos:**
- Modificar: `lib/core/widgets/app_text_field.dart`
- Test: `test/core/widgets/app_text_field_test.dart`

El comp dibuja los errores como "⊙ Ingresa tu usuario SENIAT". `TextFormField.errorText` no admite
ícono; el slot `error:` de `InputDecoration` sí, pero **es excluyente con `errorText`**, y el error
del `validator` llega por `errorText` interno. La forma que funciona para los dos casos es usar
`InputDecoration.error` cuando hay un error externo, y un `errorStyle` con `TextStyle(height:)`
consistente cuando el error viene del `validator`; para unificar, el widget se queda con el error del
`validator` en su `State` (vía `onChanged` + `_formFieldKey.currentState?.errorText`) y lo pinta
siempre por el mismo camino.

**Interfaces producidas:** sin cambios de API. `AppTextField` pinta todo error —externo o de
`validator`— con `Icons.error_outline_rounded` a la izquierda, tamaño 15, color `AppColors.error`.

- [ ] **Paso 1: test que falla** — con `errorText` presente aparece un `Icon` cuyo
      `color` es `AppColors.error` junto al texto del error.
- [ ] **Paso 2:** correr, falla.
- [ ] **Paso 3:** implementar. Los tests existentes de `app_text_field_test.dart` tienen que seguir
      verdes: el texto del error se sigue encontrando con `find.text`.
- [ ] **Paso 4:** `make analyze` y `make test`.

---

## Tarea 4: `SectionHeader` y `StatTile`

**Archivos:**
- Crear: `lib/core/widgets/section_header.dart`
- Crear: `lib/core/widgets/stat_tile.dart`
- Test: `test/core/widgets/home_components_test.dart`

**Interfaces producidas:**

```dart
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required String title,
    Key? key,
    String? actionLabel,      // "Ver mi cartelera"
    VoidCallback? onAction,
    bool isOverline = false,  // "¿QUÉ NECESITAS HACER?" en mayuscula y gris
  });
}

class StatTile extends StatelessWidget {
  const StatTile({
    required IconData icon,
    required String value,      // "3" / "8/10"
    required String valueLabel, // "pendientes" / "documentos al día"
    required String title,      // "Obligaciones" / "Cartelera"
    required Color background,
    required Color accent,
    required VoidCallback? onTap,
    Key? key,
  });
}
```

`SectionHeader` usa `Wrap` con `spaceBetween`, no `Row`: con tipografía al 160% el título y el enlace
no entran en una línea. `StatTile` no fija ancho: se usa dentro de un `Row` con dos `Expanded`.

- [ ] **Paso 1: tests que fallan** — `SectionHeader` sin `actionLabel` no dibuja enlace; con él,
      tocarlo llama a `onAction`. `StatTile` con `onTap: null` no responde al tap.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** implementar los dos.
- [ ] **Paso 4:** verde + `make analyze`.

---

## Tarea 5: `AppPreferences` en core

**Archivos:**
- Crear: `lib/core/preferences/app_preferences.dart`
- Crear: `lib/core/preferences/preferences_providers.dart`
- Modificar: `lib/bootstrap.dart`
- Test: `test/core/preferences/app_preferences_test.dart`

**Interfaces producidas:**

```dart
class AppPreferences extends ChangeNotifier {
  AppPreferences(SecureStorage storage);

  /// Lee todo lo persistido. Se llama una vez desde `bootstrap()`. Nunca lanza.
  Future<void> restore();

  /// `true` cuando el usuario ya respondio la pantalla de notificaciones.
  bool get hasAnsweredNotifications;

  /// Categorias de notificacion activas.
  Set<String> get notificationCategories;

  /// Usuario recordado en el login, o `null`.
  String? get rememberedUsername;

  Future<void> saveNotificationChoice({required Set<String> categories});
  Future<void> saveRememberedUsername(String? username);
}
```

Va en `SecureStorage` y no en `SharedPreferences` para no agregar un paquete (ver spec). Claves:
`prefs.notifications_answered`, `prefs.notification_categories` (JSON), `prefs.remembered_username`.
`restore()` **nunca propaga**: corre antes del primer frame y una excepción del Keychain dejaría la
app en negro. Ante cualquier fallo, los valores quedan en su default.

- [ ] **Paso 1: tests que fallan** — `restore()` con storage vacío deja
      `hasAnsweredNotifications` en `false`; `saveNotificationChoice` lo pone en `true` y notifica;
      `restore()` con un JSON corrupto no lanza y deja el default.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** implementar `AppPreferences` + `appPreferencesProvider` (`keepAlive`).
- [ ] **Paso 4:** en `bootstrap()`, `await container.read(appPreferencesProvider).restore();` junto
      al `restore()` de la sesión. Actualizar `test/bootstrap_test.dart` si mira los awaits.
- [ ] **Paso 5:** verde + `make gen` + `make analyze`.

---

## Tarea 6: contrato `username`

**Archivos:**
- Modificar: `lib/features/auth/data/dtos/auth_dtos.dart`
- Modificar: `lib/features/auth/data/auth_remote_data_source.dart`
- Modificar: `lib/features/auth/domain/auth_repository.dart`
- Modificar: `lib/features/auth/data/auth_repository_impl.dart`
- Modificar: `lib/features/auth/presentation/auth_notifier.dart`
- Modificar: `docs/features/auth.md`
- Test: `test/features/auth/data/auth_repository_impl_test.dart`,
  `test/features/auth/data/fake_auth_remote_data_source_test.dart`,
  `test/features/auth/presentation/auth_notifier_test.dart`

**Interfaces producidas:**

```dart
// DTO
const factory LoginRequestDto({required String username, required String password});

// Repositorio
Future<Result<AuthSession>> login({required String username, required String password});

// Notifier
Future<void> login({
  required String username,
  required String password,
  bool rememberUser = false,
});

// Fake
static const demoUsername = 'vgonzalez12345678';
static const demoPassword = 'Seniat2025*';
```

El fake acepta **solo** ese par y devuelve el 401 del comp para cualquier otro, con
`details: {'username': ['Usuario o clave incorrectos. Verifica e intenta de nuevo.']}` para que el
error se ancle al campo, como en la captura `1.3`. El usuario que devuelve es Mariana Salas
(`mariana.salas@ejemplo.test`), que es la identidad que usan todos los demás assets de demo del repo.

- [ ] **Paso 1:** actualizar los tests existentes a `username` y agregar el caso "credenciales
      incorrectas devuelve `ValidationFailure` con el error en `username`".
- [ ] **Paso 2:** correr, fallan por parámetro inexistente.
- [ ] **Paso 3:** renombrar en DTO, datasource, repositorio, impl y notifier. `make gen`.
- [ ] **Paso 4:** en `AuthNotifier.login`, si `rememberUser` es `true`, guardar el usuario con
      `appPreferences.saveRememberedUsername(username)`; si es `false`, guardar `null`.
- [ ] **Paso 5:** actualizar la tabla de endpoints y la sección de decisiones de
      `docs/features/auth.md`.
- [ ] **Paso 6:** `make test` y `make analyze`.

---

## Tarea 7: reingreso biométrico

**Archivos:**
- Crear: `lib/core/session/biometric_session_store.dart`
- Modificar: `lib/core/providers.dart` (provider del store)
- Modificar: `lib/features/auth/presentation/auth_notifier.dart`
- Test: `test/features/auth/presentation/auth_notifier_test.dart`

**Interfaces producidas:**

```dart
class BiometricSessionStore {
  const BiometricSessionStore(SecureStorage storage);
  Future<String?> readRefreshToken();
  Future<void> save(String refreshToken);
  Future<void> clear();
}

// AuthNotifier
/// `true` si hay una sesion guardada que la biometria puede desbloquear.
Future<bool> canUnlockWithBiometrics();

/// Pide la huella y, si pasa, canjea el refresh token guardado por una sesion.
Future<void> loginWithBiometrics();
```

Cómo funciona, y por qué así: al hacer login con "Recordar usuario" marcado, el refresh token se
copia a `prefs.biometric_refresh_token` del Keychain. `loginWithBiometrics()` pide la huella con
`BiometricService`, y con el resultado positivo llama al `TokenRefresher` de `core` para canjear ese
refresh token por un par nuevo. **Nunca se guarda una contraseña.** Si el refresh devuelve `null`
—token rotado o vencido— se borra el bundle y el estado queda en `AsyncError` con
`UnauthorizedFailure`, cuyo mensaje manda a ingresar la clave.

- [ ] **Paso 1: tests que fallan**

```dart
test('loginWithBiometrics abre sesion cuando la huella y el refresh salen bien', ...);
test('loginWithBiometrics no toca la sesion si la huella falla', ...);
test('loginWithBiometrics borra el bundle si el refresh devuelve null', ...);
test('canUnlockWithBiometrics es false sin refresh token guardado', ...);
```

- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** implementar el store, su provider y los dos métodos del notifier.
- [ ] **Paso 4:** `make gen`, `make test`, `make analyze`.

---

## Tarea 8: reescritura de `LoginScreen`

**Archivos:**
- Reescribir: `lib/features/auth/presentation/screens/login_screen.dart`
- Crear: `lib/features/auth/presentation/widgets/login_hero.dart`
- Crear: `lib/features/auth/presentation/widgets/network_backdrop.dart`
- Crear: `lib/features/auth/presentation/widgets/login_footer_links.dart`
- Modificar: `lib/core/router/routes.dart`, `lib/core/router/app_router.dart`
- Test: `test/features/auth/presentation/login_screen_test.dart`

**Interfaces consumidas:** `AppCheckbox` (T2), error con ícono (T3), `AppChip.onDark` (T1),
`AuthNotifier.login(username:, password:, rememberUser:)` (T6), `loginWithBiometrics` (T7).

**Interfaces producidas:**

```dart
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    this.onForgotPassword,
    this.onBlockedAccount,
    this.onNoConnection,
    this.onFooterLink,   // ValueChanged<WelcomeFooterLink>
  });
}

enum LoginFooterLink { blockedAccount, noConnection, help, privacy, accessibility }
```

Se reusa `LoginFooterLink` propio en vez de `WelcomeFooterLink`: el pie del login tiene cinco
enlaces y el de bienvenida tres, y compartir el enum obligaría a que `welcome` conociera destinos que
no tiene.

Textos exactos del comp: titular "Tu actividad fiscal,\nclara y segura"; subtítulo "Usa las
credenciales de tu portal SENIAT para acceder."; chips "Conexión protegida" y "Datos validados de
forma segura"; etiquetas "Usuario SENIAT" y "Clave"; hint "Ej. vgonzalez12345678"; botones "Entrar de
forma segura" y "Acceso con biometría"; enlaces "Cuenta bloqueada", "Sin conexión", "Ayuda",
"Privacidad", "Accesibilidad" y "¿Olvidaste tu clave?".

- [ ] **Paso 1: tests que fallan**

```dart
testWidgets('muestra el error de usuario vacio al enviar', ...);       // captura 1.1
testWidgets('muestra el error de clave vacia al enviar', ...);          // captura 1.2
testWidgets('ancla el error del 401 al campo de usuario', ...);         // captura 1.3
testWidgets('el banner de demo no aparece si demoHelpersEnabled es false', ...);
testWidgets('la biometria queda deshabilitada sin sesion recordada', ...);
testWidgets('entra a 320px con textScaleFactor 1.6 sin desbordes', ...);
```

- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** `NetworkBackdrop` — `CustomPainter` con líneas y nodos en `AppColors.ring`,
      envuelto en `ExcludeSemantics` porque es decoración.
- [ ] **Paso 4:** `LoginHero` — `GradientHeader` + `AppLogo(width: 108)` + titular + subtítulo +
      los dos `AppChip.onDark`, con `Wrap` para los chips.
- [ ] **Paso 5:** `LoginFooterLinks` — dos `Wrap` de `AppTextLink.footer`.
- [ ] **Paso 6:** `LoginScreen` — `Stack` con el backdrop detrás del `SingleChildScrollView`
      (`ClampingScrollPhysics`), formulario, `AppCheckbox` + enlace, los dos botones y el pie.
- [ ] **Paso 7:** cablear en `app_router.dart` los cinco destinos a `PendingDesignScreen` mediante
      las rutas nuevas `Routes.blockedAccount`, `Routes.noConnection` y `Routes.forgotPassword`,
      agregándolas a `Routes.publicRoutes`.
- [ ] **Paso 8:** `make test`, `make analyze`.

---

## Tarea 9: feature de notificaciones

**Archivos:**
- Crear: `lib/features/notifications/domain/entities/notification_category.dart`
- Crear: `lib/features/notifications/presentation/notification_setup_notifier.dart`
- Crear: `lib/features/notifications/presentation/screens/notification_setup_screen.dart`
- Crear: `lib/features/notifications/presentation/widgets/notification_category_card.dart`
- Modificar: `lib/core/router/routes.dart`, `lib/core/router/app_router.dart`
- Crear: `docs/features/notifications.md`
- Test: `test/features/notifications/presentation/notification_setup_test.dart`

**Interfaces producidas:**

```dart
enum NotificationCategory {
  obligations, security, official, education, campaigns;

  String get title;        // "Obligaciones y vencimientos"
  String get description;  // "Alertas de fechas límite y recordatorios fiscales"
  IconData get icon;
  bool get isRecommended;  // obligations y security
}

class NotificationSetupNotifier extends _$NotificationSetupNotifier {
  @override Set<NotificationCategory> build();   // arranca con las recomendadas
  void toggle(NotificationCategory category);
  Future<void> activate();   // pide permiso + persiste + marca respondido
  Future<void> skip();       // persiste vacio + marca respondido
  PermissionOutcome? get lastOutcome;
}
```

El guard del router: con `SessionStatus.authenticated` y `!prefs.hasAnsweredNotifications`, todo
destino protegido redirige a `Routes.notificationSetup`. `refreshListenable` pasa a
`Listenable.merge([session, preferences])`. `skip()` **también** escribe el flag: si no lo hiciera,
la pantalla volvería en el siguiente arranque y no habría forma de entrar a la app.

Si el permiso queda en `permanentlyDenied`, la pantalla ofrece "Abrir Ajustes"
(`PermissionService.openSystemSettings`) en vez de reintentar un diálogo que el sistema ya no muestra.

- [ ] **Paso 1: tests que fallan**

```dart
test('arranca con las dos categorias recomendadas marcadas', ...);
test('activate persiste las categorias y marca respondido', ...);
test('skip marca respondido con el set vacio', ...);
test('permiso permanentemente denegado expone el desenlace para ofrecer Ajustes', ...);
testWidgets('la pantalla lista las cinco categorias con dos "Recomendado"', ...);
testWidgets('entra a 320px con textScaleFactor 1.6', ...);
```

- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** enum, notifier (`@Riverpod(retry: _noAutoRetry)`), tarjeta de categoría.
- [ ] **Paso 4:** pantalla: `GradientHeader` con `AppIconBadge.onDark(icon: Icons.notifications_none_rounded)`,
      título "Mantente al día", las cinco tarjetas, y `BottomActionBar` con
      `AppButton.primary('Activar notificaciones')` + fila de `AppButton.secondary('Configurar qué
      recibir')` y `AppButton.ghost('Ahora no')`.
- [ ] **Paso 5:** guard + ruta + `Listenable.merge`. Actualizar `test/core/router/app_router_test.dart`.
- [ ] **Paso 6:** `docs/features/notifications.md` con la plantilla de `docs/features/_template.md`.
- [ ] **Paso 7:** `make gen`, `make test`, `make analyze`.

---

## Tarea 10: dominio y datos del Home

**Archivos:**
- Crear: `lib/features/home/domain/entities/dashboard_shared.dart`
- Crear: `lib/features/home/domain/entities/active_profile.dart`
- Crear: `lib/features/home/domain/entities/personal_dashboard.dart`
- Crear: `lib/features/home/domain/entities/company_dashboard.dart`
- Crear: `lib/features/home/domain/home_repository.dart`
- Crear: `lib/features/home/data/home_demo_source.dart`
- Crear: `lib/features/home/data/home_repository_impl.dart`
- Test: `test/features/home/data/home_repository_impl_test.dart`

**Interfaces producidas:**

```dart
// dashboard_shared.dart
enum StatusTone { ok, warning, pending }

@freezed abstract class StatusLine with _$StatusLine {
  const factory StatusLine({required String text, required StatusTone tone}) = _StatusLine;
}

@freezed abstract class LinkedCompany with _$LinkedCompany {
  const factory LinkedCompany({
    required String rif, required String legalName,
    required String status, required String personRole,
  }) = _LinkedCompany;
}

@freezed abstract class DashboardTask with _$DashboardTask {
  const factory DashboardTask({
    required String title, required String context,
    required String deadline, required String kind,
    required StatusTone tone,
  }) = _DashboardTask;
}

// active_profile.dart — Dart puro, sin freezed: dos variantes sin campos comunes
sealed class ActiveProfile { const ActiveProfile(); }
final class PersonalProfile extends ActiveProfile { const PersonalProfile(); }
final class CompanyProfileSelection extends ActiveProfile {
  const CompanyProfileSelection(this.rif);
  final String rif;
}

// personal_dashboard.dart
@freezed abstract class PersonalDashboard with _$PersonalDashboard {
  const factory PersonalDashboard({
    required String firstName, required String fullName,
    required String taxId, required String accountStatus,
    required List<StatusLine> situation,
    required int documentsUpToDate, required int documentsTotal,
    required String email, required String phone, required String identitySource,
    required List<LinkedCompany> companies,
  }) = _PersonalDashboard;
}

// company_dashboard.dart
@freezed abstract class CompanyDashboard with _$CompanyDashboard {
  const factory CompanyDashboard({
    required String legalName, required String rif, required String status,
    required String personName, required String personRole,
    required int pendingActions, required String todayLabel,
    required List<StatusLine> summary,
    required int obligationsPending,
    required int documentsUpToDate, required int documentsTotal,
    required List<DashboardTask> tasks,
    required List<DashboardTask> deadlines,
    required int unreadNotifications,
  }) = _CompanyDashboard;
}

// home_repository.dart — nunca lanza, todo error viaja como Error<Failure>
abstract interface class HomeRepository {
  Future<Result<PersonalDashboard>> personalDashboard();
  Future<Result<CompanyDashboard>> companyDashboard(String rif);
}
```

`HomeDemoSource` lleva los valores literales de los comps: Mariana Salas, `V-00.000.001`, 3/3
documentos, `mariana.salas@ejemplo.test`; e `Inversiones Orinoco Digital, C.A.`, `J-00000002-2`, 3
acciones pendientes, 8/10 documentos, la tarea "Ver estado de la empresa" y los tres vencimientos.
`HomeRepositoryImpl` agrega una latencia simulada de 400ms para que los estados de carga se vean, y
devuelve `Error(UnknownFailure(...))` si el RIF pedido no existe.

- [ ] **Paso 1: tests que fallan** — `personalDashboard()` devuelve `Success` con el RIF del comp;
      `companyDashboard('J-00000002-2')` devuelve `Success`; `companyDashboard('J-9')` devuelve
      `Error`.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** entidades + `make gen` + demo source + impl.
- [ ] **Paso 4:** verde + `make analyze`.

---

## Tarea 11: notifiers del Home

**Archivos:**
- Crear: `lib/features/home/presentation/home_providers.dart`
- Crear: `lib/features/home/presentation/active_profile_notifier.dart`
- Crear: `lib/features/home/presentation/home_notifier.dart`
- Test: `test/features/home/presentation/home_notifier_test.dart`

**Interfaces producidas:**

```dart
@Riverpod(keepAlive: true) HomeRepository homeRepository(Ref ref);

@Riverpod(keepAlive: true)
class ActiveProfileNotifier extends _$ActiveProfileNotifier {
  @override ActiveProfile build();          // PersonalProfile
  void selectPersonal();
  void selectCompany(String rif);
}
// genera activeProfileProvider

@Riverpod(keepAlive: true, retry: _noAutoRetry)
class HomeNotifier extends _$HomeNotifier {
  @override Future<HomeDashboard> build();  // observa activeProfileProvider
}
// genera homeProvider

sealed class HomeDashboard {}
final class PersonalHomeData extends HomeDashboard { final PersonalDashboard data; }
final class CompanyHomeData extends HomeDashboard {
  final CompanyDashboard data; final List<LinkedCompany> companies;
}
```

`HomeNotifier.build()` hace `ref.watch(activeProfileProvider)` y despacha con `switch` sobre la
variante. Cambiar de perfil reconstruye el provider, que es exactamente lo que se quiere: la vista
nueva entra por su estado de carga en vez de mostrar los datos del perfil anterior. La lista de
empresas se arrastra al estado de empresa para que la hoja de selección la tenga sin pedirla de nuevo.

- [ ] **Paso 1: tests que fallan** — con repositorio mockeado: `build()` devuelve
      `PersonalHomeData`; `selectCompany('J-00000002-2')` lleva a `CompanyHomeData`;
      `selectPersonal()` vuelve; un `Error` del repositorio deja el provider en `AsyncError` con el
      `Failure` dentro (usando `FailureException`).
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** implementar + `make gen`.
- [ ] **Paso 4:** verde + `make analyze`.

---

## Tarea 12: shell, barra inferior y rutas del Home

**Archivos:**
- Crear: `lib/features/home/presentation/widgets/home_shell.dart`
- Modificar: `lib/core/router/routes.dart`
- Modificar: `lib/core/router/app_router.dart`
- Borrar: nada — `HomeScreen` se reescribe en la tarea 13
- Test: `test/core/router/app_router_test.dart`, `test/features/home/presentation/home_shell_test.dart`

**Interfaces producidas:**

```dart
class HomeShell extends ConsumerWidget {
  const HomeShell({required this.navigationShell, super.key});
  final StatefulNavigationShell navigationShell;
}

// Routes
static const home = '/home';               // ya existe
static const homePortfolio = '/home/cartelera';
static const homeDocuments = '/home/documentos';
static const homeProfile = '/home/perfil';
static const notificationSetup = '/notifications/setup';
```

La barra deriva sus ítems del perfil activo: con `PersonalProfile` cuatro (Inicio, Cartelera,
Documentos, Perfil); con `CompanyProfileSelection` tres (Empresa, Cartelera, Más), ocultando la rama
de Documentos. Las ramas del `StatefulShellRoute.indexedStack` son siempre cuatro: lo que cambia es
qué ítems se dibujan y cómo se rotulan, así la pestaña de Cartelera conserva su estado al cambiar de
perfil.

**Trampa a evitar:** si el perfil activo es empresa y el usuario estaba en la rama de Documentos, esa
rama queda sin ítem. `HomeShell` detecta ese caso y salta a la rama 0 — sin eso, la barra no marca
ninguna pestaña y no hay forma de volver.

- [ ] **Paso 1: tests que fallan** — la barra muestra 4 ítems con perfil personal y 3 con empresa;
      tocar "Cartelera" cambia de rama; con perfil de empresa parado en Documentos, salta a la
      rama 0.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** `HomeShell` + las cuatro ramas en `app_router.dart`, con las tres sin diseño
      resueltas por `PendingDesignScreen`.
- [ ] **Paso 4:** verde + `make analyze`.

---

## Tarea 13: Home de persona natural

**Archivos:**
- Reescribir: `lib/features/auth/presentation/screens/home_screen.dart` → **mover** a
  `lib/features/home/presentation/screens/home_screen.dart`
- Crear: `lib/features/home/presentation/screens/personal_home_view.dart`
- Crear: `lib/features/home/presentation/widgets/dashboard_hero.dart`
- Crear: `lib/features/home/presentation/widgets/situation_card.dart`
- Crear: `lib/features/home/presentation/widgets/quick_action_grid.dart`
- Crear: `lib/features/home/presentation/widgets/portfolio_card.dart`
- Crear: `lib/features/home/presentation/widgets/identity_card.dart`
- Test: `test/features/home/presentation/personal_home_test.dart`

**Interfaces producidas:**

```dart
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    required this.onLogout,
    super.key,
    this.onOpenNotifications,
    this.onQuickAction,   // ValueChanged<HomeQuickAction>
  });
}

enum HomeQuickAction { taxId, portfolio, more, people, services }

class DashboardHero extends StatelessWidget {
  const DashboardHero({
    required String eyebrow, required IconData eyebrowIcon,
    required String title, required String subtitle,
    required Widget profileChip, required Widget card,
    String? greeting, int unreadCount = 0,
    VoidCallback? onNotifications, VoidCallback? onBack, Key? key,
  });
}
```

El logout entra por callback: el router lo cablea con
`ref.read(authProvider.notifier).logout()`, y así `features/home` no importa `features/auth`.

Textos del comp: "Perfil personal", "Hola,", "Mariana", "RIF V-00.000.001 · Activo",
"Cambiar perfil / 1 empresa vinculada", "MI SITUACIÓN TRIBUTARIA", "Ver mis obligaciones urgentes",
"¿QUÉ NECESITAS HACER?", "Mi RIF", "Mi Cartelera", "Más", "Mi Cartelera personal",
"Ver mi cartelera", "documentos al día", "Todos tus documentos personales están al día",
"Mi identidad digital", "SAIME".

- [ ] **Paso 1: tests que fallan** — la vista muestra el nombre, el RIF, las dos líneas de
      situación, los tres accesos y la tarjeta de identidad; el estado de error del provider muestra
      "Reintentar"; entra a 320px con `textScaleFactor` 1.6.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** los cinco widgets.
- [ ] **Paso 4:** `PersonalHomeView` + `HomeScreen` que despacha con `switch` sobre `HomeDashboard`
      y conserva los estados de carga y de error que ya tenía el Home viejo.
- [ ] **Paso 5:** actualizar el import de `HomeScreen` en `app_router.dart`.
- [ ] **Paso 6:** verde + `make analyze`.

---

## Tarea 14: Home de persona jurídica y selector de perfil

**Archivos:**
- Crear: `lib/features/home/presentation/screens/company_home_view.dart`
- Crear: `lib/features/home/presentation/widgets/task_card.dart`
- Crear: `lib/features/home/presentation/widgets/profile_switcher_sheet.dart`
- Test: `test/features/home/presentation/company_home_test.dart`

**Interfaces producidas:**

```dart
class ProfileSwitcherSheet extends StatelessWidget {
  /// Abre la hoja y devuelve el perfil elegido, o `null` si se cerro sin elegir.
  static Future<ActiveProfile?> show(
    BuildContext context, {
    required String personName,
    required List<LinkedCompany> companies,
    required ActiveProfile current,
  });
}
```

Textos del comp: "Tu empresa hoy", "3 acciones pendientes", "28/07", "Ver todas las tareas",
"pendientes", "Obligaciones", "documentos al día", "Cartelera", "¿Qué deseas hacer?",
"Ver Cartelera", "Ver RIF", "Personas", "Más servicios", "Mis tareas en esta empresa", "Ver todo",
"Ver estado de la empresa", "Límite: Sin fecha", "Consulta", "Abrir tarea",
"Próximos vencimientos".

- [ ] **Paso 1: tests que fallan** — la vista muestra la razón social, el RIF, las tres líneas del
      resumen, las dos métricas, los cuatro accesos y la tarea; la hoja lista "Perfil personal" y la
      empresa vinculada, y elegir la empresa deja el `activeProfileProvider` en
      `CompanyProfileSelection`; entra a 320px con `textScaleFactor` 1.6.
- [ ] **Paso 2:** correr, fallan.
- [ ] **Paso 3:** `TaskCard`, `ProfileSwitcherSheet`, `CompanyHomeView`.
- [ ] **Paso 4:** conectar el chip de perfil de las dos vistas a la hoja.
- [ ] **Paso 5:** verde + `make analyze`.

---

## Tarea 15: documentación

**Archivos:**
- Crear: `docs/features/home.md`
- Modificar: `docs/features/auth.md`, `docs/design-system.md`, `README.md`, `CLAUDE.md`

- [ ] **Paso 1:** `docs/features/home.md` según `docs/features/_template.md`: qué resuelve, el
      contrato previsto de endpoints, entidades, estados del notifier, rutas, decisiones —el azul en
      lugar del verde para la empresa, el perfil activo, la barra de cuatro ramas— y **la lista
      explícita de lo que se completó sobre las capturas cortadas**.
- [ ] **Paso 2:** en `docs/design-system.md`, agregar `AppCheckbox`, `SectionHeader`, `StatTile`, los
      dos tokens nuevos, el error con ícono de `AppTextField`, y la nota de que el Home jurídico usa
      azul y por qué.
- [ ] **Paso 3:** índice de features del `README.md` con las dos entradas nuevas.
- [ ] **Paso 4:** en `CLAUDE.md`, las trampas nuevas que valga la pena registrar (el guard con
      `Listenable.merge`, la rama huérfana de la barra inferior).
- [ ] **Paso 5:** `make ci`.

---

## Autorevisión del plan

- **Cobertura del spec:** login (T6-T8), notificaciones (T5, T9), Home natural (T10-T13), Home
  jurídico (T14), componentes compartidos (T1-T4), docs (T15). El renombre a `username` está en T6;
  la biometría en T7; el guard en T9; la barra inferior en T12.
- **Consistencia de tipos:** `ActiveProfile` / `PersonalProfile` / `CompanyProfileSelection` se usan
  con esos nombres en T10, T11, T12 y T14. `HomeDashboard` / `PersonalHomeData` / `CompanyHomeData`
  se definen en T11 y se consumen en T13 y T14. `AppChip.onDark` se define en T1 y se usa en T8 y
  T13.
- **Orden:** T5 (`AppPreferences`) va antes de T6 porque "Recordar usuario" persiste ahí, y antes de
  T9 porque el guard lee su flag.
