import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/verification_qr.dart';
import 'package:seniat/features/invoicing/presentation/screens/my_code_screen.dart';

import '../../../support/navigation_bar.dart';

const _person = TaxpayerIdentity(
  rif: 'V123456789',
  displayName: 'MARÍA PÉREZ',
  personhood: Personhood.natural,
);

const _links = SessionLinks(
  companies: [
    SessionCompany(
      rif: 'J000000011',
      legalName: 'COMERCIALIZADORA HORIZONTE, C.A.',
      relations: ['Directivo'],
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  TaxpayerIdentity? identity = _person,
  SessionLinks links = SessionLinks.none,
  double textScale = 1,
  Size? surfaceSize,
  VoidCallback? onBack,
}) async {
  tester.view
    ..physicalSize = surfaceSize ?? const Size(400, 1600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionTaxpayerProvider.overrideWithValue(identity),
        sessionLinksProvider.overrideWithValue(links),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: MyCodeScreen(onBack: onBack),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _qrData(WidgetTester tester) =>
    tester.widget<VerificationQr>(find.byType(VerificationQr)).data;

void main() {
  testWidgets('muestra el encabezado, el nombre y el RIF sin guiones', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Mi código para facturas'), findsOneWidget);
    expect(find.text('Muéstralo cuando te vayan a facturar.'), findsOneWidget);
    expect(find.text('MARÍA PÉREZ'), findsOneWidget);
    expect(find.text('RIF V123456789'), findsOneWidget);
  });

  testWidgets('el QR lleva el codigo SENIAT:RIF: de la cuenta activa', (
    tester,
  ) async {
    await _pump(tester);

    expect(_qrData(tester), 'SENIAT:RIF:V123456789');
  });

  testWidgets('muestra las dos indicaciones', (tester) async {
    await _pump(tester);

    expect(find.text('Sube el brillo si cuesta leerlo'), findsOneWidget);
    expect(find.text('Así el lector lo toma al instante.'), findsOneWidget);
    expect(find.text('Solo lleva el RIF'), findsOneWidget);
    expect(find.text('No da acceso a tu cuenta.'), findsOneWidget);
  });

  testWidgets('el boton de volver llama a onBack', (tester) async {
    var backs = 0;
    await _pump(tester, onBack: () => backs++);

    await tester.tap(find.bySemanticsLabel('Volver'));

    expect(backs, 1);
  });

  testWidgets('sin empresas no ofrece Cambiar', (tester) async {
    await _pump(tester);

    expect(find.text('Cambiar'), findsNothing);
  });

  testWidgets('sin identidad avisa que no se pudo identificar el RIF', (
    tester,
  ) async {
    await _pump(tester, identity: null);

    expect(find.text('No pudimos mostrar tu código'), findsOneWidget);
    expect(find.byType(VerificationQr), findsNothing);
  });

  group('con empresas', () {
    testWidgets('Cambiar ofrece persona y empresas y cambia el QR', (
      tester,
    ) async {
      await _pump(tester, links: _links);

      expect(find.text('Cambiar'), findsOneWidget);
      await tester.tap(find.byKey(const Key('my_code_change')));
      await tester.pumpAndSettle();

      expect(find.text('¿Qué código quieres mostrar?'), findsOneWidget);
      expect(find.text('Persona natural'), findsWidgets);
      expect(find.text('Tus empresas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('my_code_option_J000000011')));
      await tester.pumpAndSettle();

      expect(_qrData(tester), 'SENIAT:RIF:J000000011');
      expect(find.text('RIF J000000011'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('my_code_name'))).data,
        'COMERCIALIZADORA HORIZONTE, C.A.',
      );
    });
  });

  group('responsive', () {
    testWidgets('con tipografia al 160 % y 320 px no desborda', (tester) async {
      await _pump(
        tester,
        links: _links,
        textScale: 1.6,
        surfaceSize: const Size(320, 640),
      );

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byType(VerificationQr),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(VerificationQr), findsOneWidget);
      final qr = tester.getSize(find.byType(VerificationQr));
      expect(qr.width, lessThanOrEqualTo(320));
      await tester.scrollUntilVisible(
        find.text('No da acceso a tu cuenta.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('la lista no queda debajo de la barra de navegacion', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester);

      expectListsClearNavigationBar(tester);
    });
  });
}
