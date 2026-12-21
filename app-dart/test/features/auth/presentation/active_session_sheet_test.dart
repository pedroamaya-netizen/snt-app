import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/auth/presentation/widgets/active_session_sheet.dart';

import '../../../support/load_app_fonts.dart';

/// Monta un boton que abre la hoja real y guarda lo que responde.
Future<List<bool>> _pump(
  WidgetTester tester, {
  double width = 390,
  double height = 844,
  double scale = 1,
}) async {
  tester.view
    ..physicalSize = Size(width, height)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final answers = <bool>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () async =>
                  answers.add(await confirmActiveSessionReplace(context)),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
  return answers;
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('«Continuar» responde true', (tester) async {
    final answers = await _pump(tester);

    expect(find.text(ActiveSessionSheet.title), findsOneWidget);
    await tester.tap(find.byKey(ActiveSessionSheet.continueKey));
    await tester.pumpAndSettle();

    expect(answers, [true]);
  });

  testWidgets('«Cancelar» responde false', (tester) async {
    final answers = await _pump(tester);

    await tester.tap(find.byKey(ActiveSessionSheet.cancelKey));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('la X del titulo tambien es cancelar', (tester) async {
    final answers = await _pump(tester);

    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });

  testWidgets('no dice «otro dispositivo»: puede ser este telefono', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.textContaining('otro dispositivo'), findsNothing);
    expect(find.textContaining('en este u otro teléfono'), findsOneWidget);
  });

  testWidgets('a 320x568 con texto al 160 % se lee y se puede responder', (
    tester,
  ) async {
    final answers = await _pump(tester, width: 320, height: 568, scale: 1.6);

    expect(tester.takeException(), isNull);
    expect(find.text(ActiveSessionSheet.message), findsOneWidget);
    await tester.tap(find.byKey(ActiveSessionSheet.cancelKey));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });
}
