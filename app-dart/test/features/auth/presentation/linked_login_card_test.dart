import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_kind.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/auth/presentation/widgets/linked_login_card.dart';

Widget _card({
  LinkedLoginMode mode = LinkedLoginMode.home,
  int failures = 0,
  bool offline = false,
  bool showQuickInvoice = true,
  BiometricKind kind = BiometricKind.fingerprint,
  VoidCallback? onBiometric,
  VoidCallback? onPassword,
  VoidCallback? onOpenRif,
  VoidCallback? onQuickInvoice,
  VoidCallback? onUnlink,
  VoidCallback? onBackToHome,
  Widget? passwordForm,
  String? appVersion,
  bool withBiometrics = true,
}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: LinkedLoginCard(
      mode: mode,
      username: 'msalas1985',
      kind: kind,
      failures: failures,
      offline: offline,
      busy: false,
      showQuickInvoice: showQuickInvoice,
      onBiometric: onBiometric ?? () {},
      onPassword: onPassword ?? () {},
      onOpenRif: onOpenRif ?? () {},
      onQuickInvoice: onQuickInvoice ?? () {},
      onUnlink: onUnlink ?? () {},
      onBackToHome: onBackToHome,
      passwordForm: passwordForm,
      appVersion: appVersion,
      withBiometrics: withBiometrics,
    ),
  ),
);

/// Toca [key] despues de traerlo a la vista.
///
/// La tarjeta se desplaza, y con la pantalla de prueba por defecto (800x600)
/// los accesos rapidos quedan debajo del borde cuando el logo SVG ya cargo,
/// cosa que pasa o no segun la carga de la maquina: el tap caia afuera y el
/// test fallaba a veces en la suite completa.
Future<void> _tap(WidgetTester tester, Key key) async {
  final target = find.byKey(key);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
}

/// El formulario lo arma `LoginScreen`; aca alcanza con un campo real, que
/// tiene el `LayoutBuilder` que rompia `IntrinsicHeight`.
const _form = TextField(key: Key('test_password_form'));

void main() {
  // Un tap que no toca el widget es un error, no un aviso que se pierde en
  // el log: asi no vuelve a fallar solo a veces.
  setUp(() => WidgetController.hitTestWarningShouldBeFatal = true);
  tearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

  testWidgets(
    'FACTURACION=true: Facturar a la izquierda habilitado y Mi RIF a la '
    'derecha',
    (tester) async {
      var invoice = 0;
      var rif = 0;
      await tester.pumpWidget(
        _card(
          onQuickInvoice: () => invoice++,
          onOpenRif: () => rif++,
        ),
      );
      expect(find.byKey(const Key('linked_login_home')), findsOneWidget);
      expect(find.text('Ingresar'), findsOneWidget);
      expect(find.text('Accesos rápidos'), findsOneWidget);
      expect(find.text('Facturar'), findsOneWidget);
      expect(find.text('Mi RIF'), findsOneWidget);
      expect(find.text('Próximamente'), findsNothing);

      final invoiceRect = tester.getRect(
        find.byKey(const Key('quick_access_invoice')),
      );
      final rifRect = tester.getRect(find.byKey(const Key('quick_access_rif')));
      expect(invoiceRect.left, lessThan(rifRect.left));

      expect(
        tester.getSemantics(find.byKey(const Key('quick_access_invoice'))),
        matchesSemantics(
          label: 'Facturar. Con tu huella, directo',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );

      await _tap(tester, const Key('quick_access_invoice'));
      await _tap(tester, const Key('quick_access_rif'));
      expect(invoice, 1);
      expect(rif, 1);
    },
  );

  testWidgets(
    'FACTURACION=false: Mi RIF a la izquierda y Facturar deshabilitado a la '
    'derecha con Próximamente',
    (tester) async {
      var invoice = 0;
      var rif = 0;
      await tester.pumpWidget(
        _card(
          showQuickInvoice: false,
          onQuickInvoice: () => invoice++,
          onOpenRif: () => rif++,
        ),
      );
      expect(find.text('Mi RIF'), findsOneWidget);
      expect(find.text('Facturar'), findsOneWidget);
      expect(find.text('Próximamente'), findsOneWidget);
      expect(find.byKey(const Key('quick_access_invoice')), findsNothing);
      expect(
        find.byKey(const Key('quick_access_coming_soon')),
        findsOneWidget,
      );

      final rifRect = tester.getRect(find.byKey(const Key('quick_access_rif')));
      final soonRect = tester.getRect(
        find.byKey(const Key('quick_access_coming_soon')),
      );
      expect(rifRect.left, lessThan(soonRect.left));

      await _tap(tester, const Key('quick_access_coming_soon'));
      await _tap(tester, const Key('quick_access_rif'));
      expect(invoice, 0);
      expect(rif, 1);
    },
  );

  testWidgets('el inicio lleva el logo sintesis vertical en negativo', (
    tester,
  ) async {
    await tester.pumpWidget(_card());

    final logo = tester.widget<Image>(
      find.byKey(const Key('linked_home_logo')),
    );
    expect(
      (logo.image as AssetImage).assetName,
      'assets/logos/seniat-sintesis-vertical-negativo.png',
    );
    expect(find.bySemanticsLabel('SENIAT'), findsOneWidget);
  });

  testWidgets('el logo del inicio sigue la tabla del diseño', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final (screen, w, h) in [
      (360.0, 187.0, 131.0),
      (375.0, 195.0, 137.0),
      (390.0, 203.0, 142.0),
      (400.0, 208.0, 146.0),
      (600.0, 208.0, 146.0),
    ]) {
      tester.view.physicalSize = Size(screen, 900);
      await tester.pumpWidget(_card());
      await tester.pumpAndSettle();
      final size = tester.getSize(find.byKey(const Key('linked_home_logo')));
      expect(size.width.round(), w, reason: 'ancho en $screen');
      expect(size.height.round(), h, reason: 'alto en $screen');
    }
  });

  testWidgets('modo cuenta muestra Ingresar como, circulo y Desvincular', (
    tester,
  ) async {
    await tester.pumpWidget(
      _card(mode: LinkedLoginMode.account, kind: BiometricKind.face),
    );
    expect(find.byKey(const Key('linked_login_card')), findsOneWidget);
    expect(find.text('Ingresar como'), findsOneWidget);
    expect(find.text('ms*****5'), findsOneWidget);
    expect(find.text('Toca para ingresar con tu rostro'), findsOneWidget);
    expect(find.byKey(const Key('linked_biometric_circle')), findsOneWidget);
    expect(find.text('Ingresa con tu contraseña'), findsOneWidget);
    expect(find.text('Desvincular este teléfono'), findsOneWidget);
  });

  testWidgets('con 3 fallos el boton principal es la contraseña', (
    tester,
  ) async {
    var password = 0;
    await tester.pumpWidget(_card(failures: 3, onPassword: () => password++));
    expect(find.byKey(const Key('linked_biometric_circle')), findsNothing);
    expect(
      find.textContaining('Usa tu contraseña para continuar'),
      findsOneWidget,
    );
    await _tap(tester, const Key('linked_password_primary'));
    expect(password, 1);
  });

  testWidgets('sin senal deshabilita ingresar y Facturar pero deja Mi RIF', (
    tester,
  ) async {
    // Tamaño de telefono: en los 800x600 por defecto la franja sin señal y
    // el logo vertical bajan los botones fuera de la vista.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var biometric = 0;
    var invoice = 0;
    var rif = 0;
    await tester.pumpWidget(
      _card(
        offline: true,
        onBiometric: () => biometric++,
        onQuickInvoice: () => invoice++,
        onOpenRif: () => rif++,
      ),
    );
    expect(find.byKey(const Key('linked_offline_strip')), findsOneWidget);

    await _tap(tester, const Key('linked_biometric_button'));
    await _tap(tester, const Key('quick_access_invoice'));
    await _tap(tester, const Key('quick_access_rif'));
    expect(biometric, 0);
    expect(invoice, 0);
    expect(rif, 1);
  });

  testWidgets('modo contraseña: el campo va en la tarjeta «Ingresar como»', (
    tester,
  ) async {
    var biometric = 0;
    var back = 0;
    await tester.pumpWidget(
      _card(
        mode: LinkedLoginMode.password,
        passwordForm: _form,
        onBiometric: () => biometric++,
        onBackToHome: () => back++,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('linked_login_card')), findsOneWidget);
    expect(find.text('Ingresar como'), findsOneWidget);
    expect(find.text('ms*****5'), findsOneWidget);
    expect(find.byKey(const Key('test_password_form')), findsOneWidget);
    expect(find.byKey(const Key('linked_biometric_circle')), findsNothing);
    expect(find.text('Desvincular este teléfono'), findsOneWidget);

    await _tap(tester, const Key('linked_biometric_link'));
    await _tap(tester, const Key('linked_back_to_home'));
    expect(biometric, 1);
    expect(back, 1);
  });

  testWidgets('modo contraseña con 3 fallos no ofrece la biometria', (
    tester,
  ) async {
    await tester.pumpWidget(
      _card(
        mode: LinkedLoginMode.password,
        failures: 3,
        passwordForm: _form,
        onBackToHome: () {},
      ),
    );
    expect(find.byKey(const Key('test_password_form')), findsOneWidget);
    expect(find.byKey(const Key('linked_biometric_link')), findsNothing);
    expect(find.byKey(const Key('linked_back_to_home')), findsOneWidget);
  });

  testWidgets('modo contraseña entra en 320x640 con texto al 160 %', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.6),
        ),
        child: _card(mode: LinkedLoginMode.password, passwordForm: _form),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Desvincular este teléfono'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Desvincular este teléfono'), findsOneWidget);
  });

  testWidgets('modo contraseña deja Desvincular al pie si sobra alto', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _card(mode: LinkedLoginMode.password, passwordForm: _form),
    );
    final unlink = tester.getRect(find.byKey(const Key('linked_unlink_link')));
    final card = tester.getRect(find.byKey(const Key('linked_login_card')));
    expect(unlink.bottom, greaterThan(915 - 80));
    expect(unlink.top - card.bottom, greaterThan(100));
  });

  group('version de la app', () {
    testWidgets('va al pie de la vista inicial, bajo los accesos rapidos', (
      tester,
    ) async {
      await tester.pumpWidget(_card(appVersion: '0.22.0'));

      final label = find.byKey(const Key('app_version_label'));
      expect(find.text('Versión 0.22.0'), findsOneWidget);
      final rif = tester.getRect(find.byKey(const Key('quick_access_rif')));
      expect(tester.getRect(label).top, greaterThan(rif.bottom));
    });

    testWidgets('en «Ingresar como …» va bajo «Desvincular este teléfono»', (
      tester,
    ) async {
      await tester.pumpWidget(
        _card(mode: LinkedLoginMode.account, appVersion: '0.22.0'),
      );

      final label = find.byKey(const Key('app_version_label'));
      expect(label, findsOneWidget);
      final unlink = tester.getRect(
        find.byKey(const Key('linked_unlink_link')),
      );
      expect(tester.getRect(label).top, greaterThan(unlink.bottom));
    });

    testWidgets('tambien con el campo de contraseña', (tester) async {
      await tester.pumpWidget(
        _card(
          mode: LinkedLoginMode.password,
          passwordForm: _form,
          appVersion: '0.22.0',
        ),
      );

      expect(find.text('Versión 0.22.0'), findsOneWidget);
    });

    testWidgets('sin version no se muestra en ninguna vista', (tester) async {
      await tester.pumpWidget(_card());
      expect(find.byKey(const Key('app_version_label')), findsNothing);

      await tester.pumpWidget(_card(mode: LinkedLoginMode.account));
      expect(find.byKey(const Key('app_version_label')), findsNothing);
    });
  });

  group('vinculado sin biometria («Ahora no», 30/11)', () {
    testWidgets('Ingresar va a la contraseña, con el candado', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var password = 0;
      var biometric = 0;
      await tester.pumpWidget(
        _card(
          withBiometrics: false,
          onPassword: () => password++,
          onBiometric: () => biometric++,
        ),
      );

      expect(find.bySemanticsLabel('Ingresar con tu contraseña'), findsWidgets);
      await _tap(tester, const Key('linked_biometric_button'));
      expect(password, 1);
      expect(biometric, 0);
      expect(
        tester.getSemantics(find.byKey(const Key('quick_access_invoice'))),
        matchesSemantics(
          label: 'Facturar. Con tu contraseña',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('sin conexion, Mi RIF y Facturar se apagan', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var rif = 0;
      await tester.pumpWidget(
        _card(withBiometrics: false, offline: true, onOpenRif: () => rif++),
      );

      expect(
        find.text('Sin conexión. Para entrar a tu cuenta, conéctate.'),
        findsOneWidget,
      );
      await _tap(tester, const Key('quick_access_rif'));
      await _tap(tester, const Key('quick_access_invoice'));
      expect(rif, 0);
    });

    testWidgets('con biometria, sin conexion Mi RIF sigue', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var rif = 0;
      await tester.pumpWidget(_card(offline: true, onOpenRif: () => rif++));

      await _tap(tester, const Key('quick_access_rif'));
      expect(rif, 1);
    });

    testWidgets('la contraseña no ofrece volver a la huella', (tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _card(
          withBiometrics: false,
          mode: LinkedLoginMode.password,
          passwordForm: _form,
          onBackToHome: () {},
        ),
      );

      expect(find.byKey(const Key('test_password_form')), findsOneWidget);
      expect(find.byKey(const Key('linked_biometric_link')), findsNothing);
    });
  });
}
