import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

import '../../../../support/document_detail_fixtures.dart';

void main() {
  late FiscalDocument document;
  late int signCalls;
  late SignResult result;
  late String? biometricsProblem;
  FiscalDocument? popped;

  Future<void> open(WidgetTester tester, {bool requiresKey = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            key: const Key('open'),
            onPressed: () async {
              popped = await SignSheet.show(
                context,
                title: 'Firmar la nota',
                rows: const [('Documento', 'Nota de crédito')],
                onBiometrics: () async => biometricsProblem,
                onSign: (key) async {
                  signCalls++;
                  return result;
                },
                requiresKey: requiresKey,
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
  }

  Future<void> toKeyStep(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('sign_sheet_start')));
    await tester.pumpAndSettle();
  }

  Future<void> sign(WidgetTester tester, String key) async {
    await tester.enterText(find.byKey(const Key('sign_sheet_key')), key);
    await tester.pump();
    await tester.tap(find.byKey(const Key('sign_sheet_confirm')));
    await tester.pumpAndSettle();
  }

  setUp(() {
    document = fullDoc(id: 'nota-1');
    signCalls = 0;
    popped = null;
    biometricsProblem = null;
    result = SignDone(document);
  });

  testWidgets('biometrics refused shows the error and never calls onSign', (
    tester,
  ) async {
    biometricsProblem =
        'No pudimos confirmar tu biometría. Inténtalo de nuevo.';
    await open(tester);

    await toKeyStep(tester);

    expect(find.byKey(const Key('sign_sheet_error')), findsOneWidget);
    expect(find.text(biometricsProblem!), findsOneWidget);
    expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
    expect(signCalls, 0);
  });

  testWidgets('wrong key shows the attempts left and clears the field', (
    tester,
  ) async {
    result = const SignWrongKey(message: 'PIN incorrecto.', attemptsLeft: 3);
    await open(tester);
    await toKeyStep(tester);

    await sign(tester, 'mala');

    expect(
      find.text('La clave no es correcta. Te quedan 3 intentos.'),
      findsOneWidget,
    );
    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('sign_sheet_key')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, isEmpty);
  });

  testWidgets('locked disables the confirm button', (tester) async {
    result = const SignLocked(message: 'Firma bloqueada.');
    await open(tester);
    await toKeyStep(tester);

    await sign(tester, 'mala');

    expect(find.text('Firma bloqueada.'), findsOneWidget);
    final button = tester.widget<AppButton>(
      find.byKey(const Key('sign_sheet_confirm')),
    );
    expect(button.onPressed, isNull);
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('sign_sheet_key')),
        matching: find.byType(TextField),
      ),
    );
    expect(field.enabled, isFalse);
  });

  group('keyless mode', () {
    testWidgets('shows the face or fingerprint text and no key field', (
      tester,
    ) async {
      await open(tester, requiresKey: false);

      expect(
        find.text('Confirmarás con tu rostro o tu huella.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
    });

    testWidgets('signs right after the biometrics, without a key field', (
      tester,
    ) async {
      await open(tester, requiresKey: false);

      await toKeyStep(tester);

      expect(signCalls, 1);
      expect(popped, same(document));
      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
    });

    testWidgets('biometrics refused never calls onSign', (tester) async {
      biometricsProblem = 'No pudimos confirmar tu biometría.';
      await open(tester, requiresKey: false);

      await toKeyStep(tester);

      expect(signCalls, 0);
      expect(find.text(biometricsProblem!), findsOneWidget);
      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
    });

    testWidgets('a failure stays in the sheet and can be retried', (
      tester,
    ) async {
      result = const SignFailed('Vuelve a confirmar con tu huella.');
      await open(tester, requiresKey: false);

      await toKeyStep(tester);

      expect(find.text('Vuelve a confirmar con tu huella.'), findsOneWidget);
      expect(find.text('Intentar de nuevo'), findsOneWidget);
      expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
      expect(popped, isNull);

      result = SignDone(document);
      await toKeyStep(tester);

      expect(signCalls, 2);
      expect(popped, same(document));
    });
  });

  testWidgets('SignDone pops returning the document', (tester) async {
    await open(tester);
    await toKeyStep(tester);

    await sign(tester, 'Clave-123');

    expect(signCalls, 1);
    expect(popped, same(document));
    expect(find.byKey(const Key('sign_sheet_key')), findsNothing);
  });
}
