import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/onboarding/presentation/screens/cedula_without_rif_screen.dart';

import '../../../support/load_app_fonts.dart';

Future<void> _pump(
  WidgetTester tester, {
  required VoidCallback onDone,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: CedulaWithoutRifScreen(onDone: onDone),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('says the cedula has no RIF and Entendido leaves', (
    tester,
  ) async {
    var done = 0;
    await _pump(tester, onDone: () => done++);

    expect(find.text('Tu cédula ya está en el SENIAT'), findsOneWidget);
    expect(
      find.text(
        'Figura en el registro, pero todavía sin RIF. Por ahora no puedes '
        'activar tu cuenta desde la app.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('cedula_without_rif_done')));
    await tester.pump();
    expect(done, 1);
  });

  testWidgets('CedulaWithoutRifScreen survives text scale 1.6 at 320 px', (
    tester,
  ) async {
    await _pump(
      tester,
      onDone: () {},
      size: const Size(320, 640),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });
}
