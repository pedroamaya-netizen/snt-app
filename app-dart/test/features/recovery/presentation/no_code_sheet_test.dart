import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/recovery/presentation/widgets/no_code_sheet.dart';

/// Abre la hoja desde un boton y devuelve lo que se toco.
Future<List<String>> _open(
  WidgetTester tester, {
  bool withRecoverData = true,
  double textScale = 1,
}) async {
  final taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showNoCodeSheet(
              context,
              onAssistedChannel: () => taps.add('assisted'),
              onRecoverData: withRecoverData ? () => taps.add('recover') : null,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return taps;
}

void main() {
  testWidgets('a person sees what to check and both exits', (tester) async {
    await _open(tester);

    expect(find.text(NoCodeSheet.title), findsOneWidget);
    expect(find.text(NoCodeSheet.checkMessage), findsOneWidget);
    expect(find.text(NoCodeSheet.lostContactsMessage), findsOneWidget);
    expect(find.byKey(NoCodeSheet.recoverDataKey), findsOneWidget);
    expect(find.byKey(NoCodeSheet.assistedKey), findsOneWidget);
  });

  testWidgets('without onRecoverData only the assisted channel is left', (
    tester,
  ) async {
    await _open(tester, withRecoverData: false);

    expect(find.text(NoCodeSheet.lostContactsMessage), findsNothing);
    expect(find.byKey(NoCodeSheet.recoverDataKey), findsNothing);
    expect(find.byKey(NoCodeSheet.assistedKey), findsOneWidget);
  });

  testWidgets('each button closes the sheet before going on', (tester) async {
    final taps = await _open(tester);

    await tester.tap(find.byKey(NoCodeSheet.recoverDataKey));
    await tester.pumpAndSettle();
    expect(taps, ['recover']);
    expect(find.text(NoCodeSheet.title), findsNothing);

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(NoCodeSheet.assistedKey));
    await tester.pumpAndSettle();
    expect(taps, ['recover', 'assisted']);
    expect(find.text(NoCodeSheet.title), findsNothing);
  });

  testWidgets('fits 320 px at 160 %', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _open(tester, textScale: 1.6);

    final assisted = find.byKey(NoCodeSheet.assistedKey);
    await tester.ensureVisible(assisted);
    await tester.pumpAndSettle();
    expect(assisted.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
