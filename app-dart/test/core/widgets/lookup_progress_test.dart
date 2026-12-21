import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/lookup_progress.dart';

void main() {
  Future<void> pump(WidgetTester tester, {Duration? slowAfter}) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: LookupProgress(
            subject: 'V123456789',
            slowAfter: slowAfter ?? const Duration(seconds: 6),
          ),
        ),
      ),
    );
  }

  testWidgets('dice qué se consulta y muestra el spinner', (tester) async {
    await pump(tester);

    expect(find.text('Consultando los datos de V123456789…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(LookupProgress.slowMessage), findsNothing);
  });

  testWidgets('pasado el plazo avisa que tarda y pide revisar la conexión', (
    tester,
  ) async {
    await pump(tester, slowAfter: const Duration(seconds: 3));

    await tester.pump(const Duration(seconds: 2));
    expect(find.text(LookupProgress.slowMessage), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text(LookupProgress.slowMessage), findsOneWidget);
  });

  testWidgets('es una región viva para el lector de pantalla', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);

    final node = tester.getSemantics(find.byType(LookupProgress));
    expect(node.label, contains('Consultando los datos de V123456789'));
    semantics.dispose();
  });
}
