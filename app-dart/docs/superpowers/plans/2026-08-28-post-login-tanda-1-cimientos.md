# Tanda 1 — Cimientos de los espacios post-login

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development
> (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use
> checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dejar el perfil activo en `core/` y el shell del Inicio en siete ramas, para que las dos
tandas siguientes puedan colgar sus pantallas sin tocar navegación ni arquitectura.

**Architecture:** `ActiveProfile` deja de ser un detalle de `features/home` y pasa a `core/profile/`,
que es donde ocho features van a poder leerlo sin violar la regla 6 de CLAUDE.md. El
`StatefulShellRoute` crece de 4 a 7 ramas conservando el mecanismo actual —ramas fijas,
`tabsFor(profile)` decide cuáles se ven— para reproducir las dos barras inferiores de la demo.

**Tech Stack:** Flutter 3.47.0 vía fvm · Riverpod 3 con codegen · go_router 17.5 · mocktail.

**Spec:** `docs/superpowers/specs/2026-08-28-post-login-workspaces-design.md`

## Global Constraints

- Flutter y Dart se invocan **siempre** con `fvm`: `fvm flutter`, `fvm dart`. Nunca pelados.
- `fvm flutter analyze` tiene que dar **0 issues**. No se commitea con warnings.
- `lines_longer_than_80_chars` está activo y aplica **también a los dartdoc**. Cortar las líneas.
- `public_member_api_docs` está activo: todo miembro público lleva `///`. Documentar el *por qué*.
- Los comentarios del código van en **ASCII sin acentos**; el texto que ve el usuario **con acentos**.
- No empezar una línea de comentario con la palabra "Todo": `flutter_style_todos` la lee como un
  `TODO` mal formado y `analyze` falla.
- Ningún widget de pantalla escribe un color, tamaño de fuente o radio literal: todo sale de
  `AppColors`, `AppTypography`, `AppSpacing`, `AppRadius`, `AppSizes`.
- Después de tocar cualquier clase con `@riverpod`, `@freezed`, `@JsonSerializable` o `@RestApi`:
  `make gen`. El código generado **se versiona** y el CI falla si no coincide.
- `fvm dart format` antes de commitear; lo fuerza el hook de pre-commit.
- El código generado (`*.g.dart`, `*.freezed.dart`) **no se edita a mano nunca**.
- `riverpod_generator` le saca el sufijo `Notifier` al nombre de la clase: `ActiveProfileNotifier`
  genera `activeProfileProvider`, no `activeProfileNotifierProvider`.

## Desviación respecto de la spec

La sección 8 de la spec lista `ProfileContextBar`, `DetailHeader`, `SegmentedTabs`, `EmptyState`,
`StatusChip` y `TimelineList` como parte de esta tanda. **Se mueven a la tanda 2.** La regla 3 del
design system dice que un componente se crea cuando lo necesitan dos pantallas, y esta tanda no
agrega ninguna: crearlos ahora sería adivinar su interfaz sin un solo consumidor que la valide. Cada
uno nace en la tanda 2 o 3, en el commit de su segundo uso.

---

### Task 1: `ActiveProfile` sube a `core/profile/`

Movimiento mecánico de la entity y su notifier, para que las features que vienen puedan leer el
perfil activo sin importar `features/home`.

**Files:**
- Create: `lib/core/profile/active_profile.dart` (contenido de la entity actual)
- Create: `lib/core/profile/active_profile_notifier.dart` (contenido del notifier actual)
- Delete: `lib/features/home/domain/entities/active_profile.dart`
- Delete: `lib/features/home/presentation/active_profile_notifier.dart`
- Delete: `lib/features/home/presentation/active_profile_notifier.g.dart`
- Modify: los archivos que importan cualquiera de los dos (los lista el paso 1)
- Test: los tests existentes actualizan su import; no se agregan casos nuevos

**Interfaces:**
- Consumes: nada.
- Produces: `package:seniat/core/profile/active_profile.dart` exporta
  `sealed class ActiveProfile`, `final class PersonalProfile`, `final class
  CompanyProfileSelection(String rif)`.
  `package:seniat/core/profile/active_profile_notifier.dart` exporta `activeProfileProvider`
  (`NotifierProvider<ActiveProfileNotifier, ActiveProfile>`, keepAlive) con
  `selectPersonal()` y `selectCompany(String rif)`.

- [ ] **Step 1: Listar quién importa los dos archivos**

```bash
grep -rln "features/home/domain/entities/active_profile.dart\|features/home/presentation/active_profile_notifier.dart" lib test
```

Anotá la lista. Al cierre de la tarea, ese mismo grep tiene que devolver vacío.

- [ ] **Step 2: Mover los archivos con git mv**

```bash
mkdir -p lib/core/profile
git mv lib/features/home/domain/entities/active_profile.dart lib/core/profile/active_profile.dart
git mv lib/features/home/presentation/active_profile_notifier.dart lib/core/profile/active_profile_notifier.dart
git rm -q lib/features/home/presentation/active_profile_notifier.g.dart
```

El `.g.dart` se borra en vez de moverse: lo regenera `make gen` en el paso 4, y moverlo a mano
dejaría dentro la directiva `part of` con la ruta vieja.

- [ ] **Step 3: Reescribir los imports en lib y en test**

```bash
grep -rl "features/home/domain/entities/active_profile.dart" lib test | xargs sed -i '' \
  's|package:seniat/features/home/domain/entities/active_profile.dart|package:seniat/core/profile/active_profile.dart|g'
grep -rl "features/home/presentation/active_profile_notifier.dart" lib test | xargs sed -i '' \
  's|package:seniat/features/home/presentation/active_profile_notifier.dart|package:seniat/core/profile/active_profile_notifier.dart|g'
```

- [ ] **Step 4: Regenerar y verificar que no quedó ninguna referencia vieja**

```bash
make gen
grep -rn "features/home/domain/entities/active_profile\|features/home/presentation/active_profile_notifier" lib test || echo "sin referencias viejas"
```

Esperado: `sin referencias viejas`, y que exista `lib/core/profile/active_profile_notifier.g.dart`.

- [ ] **Step 5: Actualizar el dartdoc del notifier**

El header actual dice que el perfil **no** se reinicia al cerrar sesión y justifica esa decisión con
que el notifier vive en `features/home`. Ese argumento ya no aplica —ahora está en `core/`— y la
Task 2 va a cambiar el comportamiento. Dejá el dartdoc así, sin el párrafo viejo:

```dart
/// Con que perfil esta operando el usuario.
///
/// Arranca siempre en [PersonalProfile]: entrar con las credenciales de una
/// persona significa que se esta operando como esa persona, y abrir la app
/// directo en el panel de una empresa seria decidir por el usuario.
///
/// **Vive en `core/` y no en la feature del Inicio**: lo leen la Cartelera, los
/// Documentos, el Centro de notificaciones y el espacio de empresa, y la regla
/// 6 de CLAUDE.md prohibe que una feature importe a otra. Conceptualmente es
/// estado de sesion —del mismo rango que `SessionController`—, no un detalle de
/// una pantalla.
///
/// `keepAlive` porque lo lee la barra inferior, que vive tanto como la sesion:
/// con autoDispose, el instante entre cambiar de pestaña y montar la siguiente
/// lo dejaria sin oyentes y el perfil volveria a personal solo.
```

- [ ] **Step 6: Analizar y correr los tests**

```bash
fvm dart format lib test
make analyze
make test
```

Esperado: 0 issues y todos los tests en verde. No cambió ningún comportamiento; si algo falla, es un
import que quedó a medias.

- [ ] **Step 7: Commit**

```bash
git add -A
git commit -m "refactor: move ActiveProfile to core/profile

Eight upcoming features need to read the active profile, and rule 6 of
CLAUDE.md forbids importing across features. The active profile is
session state, not a detail of the home screen."
```

---

### Task 2: El perfil activo vuelve a personal al cerrar sesión

Con el notifier en `core/` y con `keepAlive`, un perfil de empresa sobrevive al logout. Hoy no se
nota porque el árbol del shell se desmonta; con ocho features leyéndolo, sí: el próximo usuario que
inicie sesión en el mismo dispositivo entraría operando en nombre de una empresa ajena.

**Files:**
- Modify: `lib/core/profile/active_profile_notifier.dart`
- Test: `test/core/profile/active_profile_notifier_test.dart` (crear)

**Interfaces:**
- Consumes: `activeProfileProvider` de la Task 1; `sessionControllerProvider` y `SessionStatus` de
  `package:seniat/core/providers.dart` y `package:seniat/core/session/session_controller.dart`.
- Produces: la garantía de que tras `SessionController.logout()` o `forceLogout()`, el perfil activo
  es `PersonalProfile()`. Las tandas 2 y 3 dependen de eso.

- [ ] **Step 1: Escribir el test que falla**

Crear `test/core/profile/active_profile_notifier_test.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';

import '../../support/in_memory_secure_storage.dart';

ProviderContainer _container() {
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('arranca en el perfil personal', () {
    final container = _container();

    expect(container.read(activeProfileProvider), const PersonalProfile());
  });

  test('selectCompany cambia al perfil de esa empresa', () {
    final container = _container();

    container.read(activeProfileProvider.notifier).selectCompany('J-1');

    expect(
      container.read(activeProfileProvider),
      const CompanyProfileSelection('J-1'),
    );
  });

  test('cerrar sesion vuelve al perfil personal', () async {
    // Si el perfil de empresa sobreviviera al logout, el proximo usuario que
    // entre en el mismo dispositivo arrancaria operando en nombre de una
    // empresa que no es suya.
    final container = _container();
    final session = container.read(sessionControllerProvider);
    await session.onAuthenticated(
      const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    container.read(activeProfileProvider.notifier).selectCompany('J-1');

    await session.logout();

    expect(container.read(activeProfileProvider), const PersonalProfile());
  });

  test('una expulsion por 401 tambien lo resetea', () async {
    final container = _container();
    final session = container.read(sessionControllerProvider);
    await session.onAuthenticated(
      const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );
    container.read(activeProfileProvider.notifier).selectCompany('J-1');

    await session.forceLogout();

    expect(container.read(activeProfileProvider), const PersonalProfile());
  });

  test('iniciar sesion no toca el perfil elegido', () async {
    // El reset es solo al salir. Cambiar de perfil y que un refresh de token
    // exitoso lo devuelva a personal seria un salto inexplicable.
    final container = _container();
    final session = container.read(sessionControllerProvider);
    container.read(activeProfileProvider.notifier).selectCompany('J-1');

    await session.onAuthenticated(
      const AuthTokens(accessToken: 'a', refreshToken: 'r'),
    );

    expect(
      container.read(activeProfileProvider),
      const CompanyProfileSelection('J-1'),
    );
  });
}
```

- [ ] **Step 2: Correr el test y verificar que falla**

```bash
fvm flutter test test/core/profile/active_profile_notifier_test.dart
```

Esperado: fallan `cerrar sesion vuelve al perfil personal` y `una expulsion por 401 tambien lo
resetea`, con `CompanyProfileSelection(J-1)` donde se esperaba `PersonalProfile()`. Los otros tres
pasan.

- [ ] **Step 3: Implementar el reset**

En `lib/core/profile/active_profile_notifier.dart`, agregar los imports y reemplazar el `build()`:

```dart
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
```

```dart
  /// Perfil inicial: el personal.
  ///
  /// Se suscribe al [SessionController] con `addListener` y no con `ref.watch`:
  /// el provider devuelve el `ChangeNotifier` en si, asi que observarlo no
  /// reconstruye nada cuando notifica. Sin la suscripcion, un perfil de empresa
  /// sobrevive al logout —el provider es `keepAlive`— y el proximo usuario del
  /// dispositivo entraria operando en nombre de una empresa ajena.
  @override
  ActiveProfile build() {
    final session = ref.watch(sessionControllerProvider);

    void handleSessionChange() {
      if (session.status == SessionStatus.unauthenticated) {
        state = const PersonalProfile();
      }
    }

    session.addListener(handleSessionChange);
    ref.onDispose(() => session.removeListener(handleSessionChange));

    return const PersonalProfile();
  }
```

- [ ] **Step 4: Correr el test y verificar que pasa**

```bash
fvm flutter test test/core/profile/active_profile_notifier_test.dart
```

Esperado: los cinco en verde.

- [ ] **Step 5: Correr la suite completa**

```bash
make analyze && make test
```

Esperado: 0 issues, todo en verde. Prestá atención a
`test/core/router/app_router_test.dart`: el caso "cerrar sesion desde el Home vuelve a la
bienvenida" ahora además resetea el perfil, lo cual no debería romperlo pero conviene verlo pasar.

- [ ] **Step 6: Commit**

```bash
git add -A
git commit -m "fix: reset active profile on logout

A keepAlive company profile outlived the session, so the next user on the
same device would have started out operating on behalf of someone else's
company."
```

---

### Task 3: El shell del Inicio pasa de 4 a 7 ramas

Reproduce las dos barras inferiores de la demo: cinco pestañas en cada perfil, con dos ramas
compartidas que cambian de contenido.

| Rama | Ruta | Personal | Empresa |
|---|---|---|---|
| 0 | `/home` | Inicio | Empresa |
| 1 | `/home/cartelera` | Cartelera | Cartelera |
| 2 | `/home/facturas` | Facturas | Facturación |
| 3 | `/home/documentos` | Documentos | — |
| 4 | `/home/perfil` | Perfil | — |
| 5 | `/home/calendario` | — | Calendario |
| 6 | `/home/mas` | — | Más |

**Files:**
- Modify: `lib/core/router/routes.dart` (agregar tres constantes)
- Modify: `lib/features/home/presentation/widgets/home_shell.dart:52-70` (las dos listas y el
  dartdoc de la clase)
- Modify: `lib/core/router/app_router.dart:137-184` (las ramas del shell)
- Test: `test/features/home/presentation/home_screens_test.dart:328-352` (grupo "HomeShell:
  pestañas")
- Test: `test/core/router/app_router_test.dart:292-350` (los casos de barra inferior)

**Interfaces:**
- Consumes: `activeProfileProvider` (Task 1), `HomeShell.tabsFor(ActiveProfile)`.
- Produces: `Routes.homeInvoices` = `'/home/facturas'`, `Routes.homeCalendar` =
  `'/home/calendario'`, `Routes.homeMore` = `'/home/mas'`. Las tandas 2 y 3 cuelgan sus pantallas
  de estas ramas, con estos índices.

- [ ] **Step 1: Escribir los tests que fallan — pestañas por perfil**

En `test/features/home/presentation/home_screens_test.dart`, reemplazar el grupo `HomeShell:
pestañas` entero por:

```dart
  group('HomeShell: pestañas', () {
    test('persona natural muestra cinco', () {
      final tabs = HomeShell.tabsFor(const PersonalProfile());

      expect(tabs.map((t) => t.label), [
        'Inicio',
        'Cartelera',
        'Facturas',
        'Documentos',
        'Perfil',
      ]);
      expect(tabs.map((t) => t.branch), [0, 1, 2, 3, 4]);
    });

    test('empresa muestra cinco y oculta Documentos y Perfil', () {
      final tabs = HomeShell.tabsFor(
        const CompanyProfileSelection('J-1'),
      );

      expect(tabs.map((t) => t.label), [
        'Empresa',
        'Cartelera',
        'Calendario',
        'Facturación',
        'Más',
      ]);
      expect(
        tabs.map((t) => t.branch),
        [0, 1, 5, 2, 6],
        reason: 'las ramas son fijas; el orden visual de empresa pone '
            'Calendario antes que Facturación',
      );
    });

    test('las dos barras comparten las ramas 0, 1 y 2', () {
      // Cartelera y Facturación cambian de contenido segun el perfil pero son
      // la misma rama: duplicarlas daria nueve ramas para mostrar cinco, y la
      // pestaña perderia su estado al cambiar de perfil.
      final personal = HomeShell.tabsFor(const PersonalProfile())
          .map((t) => t.branch)
          .toSet();
      final company = HomeShell.tabsFor(const CompanyProfileSelection('J-1'))
          .map((t) => t.branch)
          .toSet();

      expect(personal.intersection(company), {0, 1, 2});
    });
  });
```

- [ ] **Step 2: Correr esos tests y verificar que fallan**

```bash
fvm flutter test test/features/home/presentation/home_screens_test.dart --plain-name "HomeShell: pestañas"
```

Esperado: los tres fallan; el primero con `['Inicio','Cartelera','Documentos','Perfil']` donde se
esperaban cinco etiquetas.

- [ ] **Step 3: Agregar las tres constantes de ruta**

En `lib/core/router/routes.dart`, después de `homePortfolio` y antes de `homeDocuments`:

```dart
  /// Facturas personales / Facturación de la empresa. Rama 2 del shell.
  ///
  /// Es una sola rama con dos contenidos: la demo hace lo mismo —redirige la
  /// cartelera empresarial a la personal— y duplicarla por perfil daria nueve
  /// ramas para mostrar cinco.
  static const homeInvoices = '/home/facturas';
```

Y después de `homeProfile`:

```dart
  /// Calendario empresarial. Rama 5 del shell, solo en perfil de empresa.
  static const homeCalendar = '/home/calendario';

  /// Todos los servicios de la empresa. Rama 6 del shell, solo en empresa.
  static const homeMore = '/home/mas';
```

Ninguna entra en `publicRoutes`: quedan protegidas por el default seguro del guard.

- [ ] **Step 4: Actualizar las dos listas de pestañas**

En `lib/features/home/presentation/widgets/home_shell.dart`, reemplazar la tabla del dartdoc de la
clase y las dos listas:

```dart
/// Esqueleto del Inicio: contenido de la rama activa y barra inferior.
///
/// Las ramas son siempre siete; lo que cambia con el perfil es cuales se
/// muestran, en que orden y como se rotulan:
///
/// | Rama | Personal | Empresa |
/// |---|---|---|
/// | 0 | Inicio | Empresa |
/// | 1 | Cartelera | Cartelera |
/// | 2 | Facturas | Facturación |
/// | 3 | Documentos | — |
/// | 4 | Perfil | — |
/// | 5 | — | Calendario |
/// | 6 | — | Más |
```

```dart
  /// Pestañas de la version de persona natural.
  static const _personalTabs = <HomeTab>[
    HomeTab(branch: 0, icon: Icons.home_rounded, label: 'Inicio'),
    HomeTab(branch: 1, icon: Icons.calendar_today_outlined, label: 'Cartelera'),
    HomeTab(branch: 2, icon: Icons.receipt_long_outlined, label: 'Facturas'),
    HomeTab(branch: 3, icon: Icons.folder_open_outlined, label: 'Documentos'),
    HomeTab(branch: 4, icon: Icons.person_outline_rounded, label: 'Perfil'),
  ];

  /// Pestañas de la version de empresa.
  ///
  /// Documentos y Perfil no aparecen: son del espacio personal. El orden visual
  /// es el de la demo —Calendario antes que Facturación— y por eso las ramas no
  /// van en orden numerico.
  static const _companyTabs = <HomeTab>[
    HomeTab(branch: 0, icon: Icons.business_rounded, label: 'Empresa'),
    HomeTab(branch: 1, icon: Icons.folder_open_outlined, label: 'Cartelera'),
    HomeTab(branch: 5, icon: Icons.calendar_today_outlined, label: 'Calendario'),
    HomeTab(branch: 2, icon: Icons.receipt_long_outlined, label: 'Facturación'),
    HomeTab(branch: 6, icon: Icons.more_horiz_rounded, label: 'Más'),
  ];
```

- [ ] **Step 5: Correr los tests de pestañas y verificar que pasan**

```bash
fvm flutter test test/features/home/presentation/home_screens_test.dart --plain-name "HomeShell: pestañas"
```

Esperado: los tres en verde.

- [ ] **Step 6: Agregar las tres ramas al router**

En `lib/core/router/app_router.dart`, actualizar el comentario del shell y las ramas. El orden de
los `StatefulShellBranch` **es** el índice de rama, así que las tres nuevas van en su posición:

```dart
      // El Inicio no es una ruta sino un shell de siete ramas, cada una con su
      // propia pila de navegacion. La barra inferior decide cuales se ven; ver
      // `HomeShell` para el mapeo perfil -> pestañas visibles. Las ramas 1 y 2
      // son compartidas: cambian de contenido segun el perfil activo.
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            NoTransitionPage<void>(
              key: state.pageKey,
              child: HomeShell(navigationShell: navigationShell),
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => HomeScreen(
                  onLogout: () => ref.read(authProvider.notifier).logout(),
                  onDestination: (destination) =>
                      _openDestination(context, destination),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homePortfolio,
                builder: (context, state) => _pending(context, 'Cartelera'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeInvoices,
                builder: (context, state) => _pending(context, 'Facturas'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeDocuments,
                builder: (context, state) => _pending(context, 'Documentos'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeProfile,
                builder: (context, state) => _pending(context, 'Perfil'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeCalendar,
                builder: (context, state) => _pending(context, 'Calendario'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeMore,
                builder: (context, state) =>
                    _pending(context, 'Todos los servicios'),
              ),
            ],
          ),
        ],
      ),
```

- [ ] **Step 7: Actualizar los tests de router**

En `test/core/router/app_router_test.dart`, reemplazar los tres casos de barra inferior —desde
`'el Inicio monta la barra inferior con sus cuatro pestañas'` hasta el cierre de `'cambiar a empresa
desde Documentos no deja rama huérfana'`— por:

```dart
    testWidgets('el Inicio monta la barra inferior con sus cinco pestañas', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      expect(_currentLocation(tester, container), Routes.home);
      for (final label in [
        'Inicio',
        'Cartelera',
        'Facturas',
        'Documentos',
        'Perfil',
      ]) {
        expect(find.text(label), findsOneWidget, reason: 'falta $label');
      }
    });

    testWidgets('tocar una pestaña cambia de rama', (tester) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_cartelera')));
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.homePortfolio);
    });

    testWidgets('la rama de facturas es la misma en los dos perfiles', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      await tester.tap(find.byKey(const Key('home_tab_facturas')));
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeInvoices);

      container
          .read(activeProfileProvider.notifier)
          .selectCompany(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(
        _currentLocation(tester, container),
        Routes.homeInvoices,
        reason: 'la rama 2 la comparten los dos perfiles, asi que cambiar de '
            'perfil parado ahi no debe expulsar a nadie',
      );
    });

    testWidgets('con perfil de empresa la barra cambia sus cinco pestañas', (
      tester,
    ) async {
      final container = await _pumpApp(tester, withSession: true);

      container
          .read(activeProfileProvider.notifier)
          .selectCompany(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      // Se busca por Key y no por texto: "Más" tambien es un acceso rapido de
      // la vista de empresa, y find.text encontraria los dos.
      for (final key in [
        'home_tab_empresa',
        'home_tab_cartelera',
        'home_tab_calendario',
        'home_tab_facturación',
        'home_tab_más',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: 'falta $key');
      }
      for (final key in ['home_tab_documentos', 'home_tab_perfil']) {
        expect(
          find.byKey(Key(key)),
          findsNothing,
          reason: '$key es del espacio personal',
        );
      }
    });

    testWidgets('cambiar a empresa desde Documentos no deja rama huérfana', (
      tester,
    ) async {
      // Pasa de verdad: se entra a Documentos como persona y se cambia de
      // perfil. Sin el salto a la rama 0, ninguna pestaña queda marcada y no
      // hay forma de volver.
      final container = await _pumpApp(tester, withSession: true);
      container.read(goRouterProvider).go(Routes.homeDocuments);
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeDocuments);

      container
          .read(activeProfileProvider.notifier)
          .selectCompany(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('cambiar a empresa desde Perfil tampoco la deja huérfana', (
      tester,
    ) async {
      // Perfil es la rama 4, nueva en esta tanda: antes no existia y el caso
      // huerfano solo podia darse desde Documentos.
      final container = await _pumpApp(tester, withSession: true);
      container.read(goRouterProvider).go(Routes.homeProfile);
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeProfile);

      container
          .read(activeProfileProvider.notifier)
          .selectCompany(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('volver al perfil personal desde Más no deja rama huérfana', (
      tester,
    ) async {
      // El caso simetrico: Más es la rama 6 y no existe en persona natural.
      final container = await _pumpApp(tester, withSession: true);
      container
          .read(activeProfileProvider.notifier)
          .selectCompany(HomeDemoSource.companyRif);
      await tester.pumpAndSettle();

      container.read(goRouterProvider).go(Routes.homeMore);
      await tester.pumpAndSettle();
      expect(_currentLocation(tester, container), Routes.homeMore);

      container.read(activeProfileProvider.notifier).selectPersonal();
      await tester.pumpAndSettle();

      expect(_currentLocation(tester, container), Routes.home);
    });

    testWidgets('las cinco pestañas entran en 320px con tipografía al 160%', (
      tester,
    ) async {
      // Cinco etiquetas y una de ellas es "Documentos". Con `Expanded` y
      // ellipsis no debe desbordar; sin eso, el RenderFlex tira overflow.
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = await _pumpApp(tester, withSession: true);
      expect(_currentLocation(tester, container), Routes.home);

      expect(tester.takeException(), isNull);
    });
```

Nota: el último caso monta la app con el `textScaler` por defecto. La cobertura de tipografía al
160% sobre la barra vive en `home_screens_test.dart`, que ya monta el shell con `MediaQuery`
propio; acá lo que se verifica es el ancho.

- [ ] **Step 8: Correr los tests de router y verificar que pasan**

```bash
fvm flutter test test/core/router/app_router_test.dart
```

Esperado: todos en verde. Si `home_tab_facturación` no se encuentra, revisá que la `Key` la arma
`_NavItem` como `'home_tab_${tab.label.toLowerCase()}'` — el acento va incluido, igual que en
`home_tab_más`.

- [ ] **Step 9: Correr la suite completa y analizar**

```bash
fvm dart format lib test
make analyze && make test
```

Esperado: 0 issues, todo en verde.

- [ ] **Step 10: Verificar a ojo en el simulador**

```bash
make run-dev
```

Recorré: login → Inicio → las cinco pestañas → cambiar a la empresa desde el selector de perfiles →
las cinco pestañas de empresa. Confirmá que ninguna etiqueta desborda y que la pestaña activa queda
marcada en los dos perfiles.

- [ ] **Step 11: Commit**

```bash
git add -A
git commit -m "feat: grow the home shell from four to seven branches

Reproduces the demo's two bottom bars: five tabs per profile, with
Cartelera and Facturación shared between them so the tab keeps its state
when the profile changes."
```

---

### Task 4: Documentación

**Files:**
- Modify: `docs/features/home.md` (secciones "Rutas" y "Decisiones de diseño")
- Modify: `CLAUDE.md` (sección 3, la línea que promete tema oscuro)
- Modify: `README.md` si el índice de features nombra las cuatro pestañas

- [ ] **Step 1: Actualizar `docs/features/home.md`**

Reemplazar la tabla de rutas y la de la barra inferior por las siete ramas y los cinco ítems de cada
perfil, tal como quedaron en la Task 3. Agregar a "Decisiones de diseño":

```markdown
**`ActiveProfile` vive en `core/profile/`, no en esta feature.** Lo leen la Cartelera, los
Documentos, el Centro de notificaciones y el espacio de empresa; la regla 6 de CLAUDE.md prohíbe que
una feature importe a otra. Conceptualmente es estado de sesión, del mismo rango que
`SessionController` —de hecho el logout lo resetea—, y no un detalle de la pantalla de Inicio.

**Siete ramas, dos de ellas compartidas.** Cartelera (rama 1) y Facturación (rama 2) cambian de
contenido según el perfil pero son la misma rama. La demo hace lo mismo: redirige la cartelera
empresarial a la personal. Duplicarlas por perfil daría nueve ramas para mostrar como mucho cinco, y
la pestaña perdería su estado al cambiar de perfil.
```

- [ ] **Step 2: Corregir la línea de CLAUDE.md sobre el tema**

En la sección 3, el árbol de `lib/` dice:

```
    theme/           # ThemeData claro y oscuro
```

Hoy es falso: `AppColors` es una paleta plana clara, `app_theme.dart` construye un solo `ThemeData`
y `bootstrap.dart` fija `ThemeMode.light`. Cambiarlo por:

```
    theme/           # ThemeData claro. No hay tema oscuro todavia
```

- [ ] **Step 3: Verificar el índice del README**

```bash
grep -n "pestaña\|Cartelera\|Documentos" README.md
```

Si nombra las cuatro pestañas, actualizalo a cinco por perfil. Si solo enlaza a
`docs/features/`, no hay nada que hacer.

- [ ] **Step 4: Commit**

```bash
git add -A
git commit -m "docs: update home docs for the seven-branch shell

Also fixes CLAUDE.md, which claimed core/theme has a dark ThemeData. It
does not: the palette is flat light and bootstrap pins ThemeMode.light."
```

---

## Verificación de cierre de la tanda

```bash
make ci
```

Tiene que pasar entero: formato, análisis, tests, codegen al día y build de APK debug del flavor
`dev`. Al terminar, la app navega a siete ramas, cinco de ellas todavía `PendingDesignScreen`, y las
tandas 2 y 3 pueden empezar en paralelo.
