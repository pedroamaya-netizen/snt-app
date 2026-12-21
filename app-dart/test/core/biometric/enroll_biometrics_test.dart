import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/enroll_biometrics.dart';
import 'package:seniat/core/biometric/pending_biometric_password.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';

class _MockSignin extends Mock implements BiometricSignin {}

void main() {
  late _MockSignin signin;
  late PendingBiometricPassword held;

  setUp(() {
    signin = _MockSignin();
    held = PendingBiometricPassword();
    when(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    ).thenAnswer(
      (_) async => BiometricEnrolled(
        BiometricCredential(id: 'c', blocked: false, createdAt: DateTime(2026)),
      ),
    );
  });

  /// Monta un boton que llama a [enrollBiometrics] y guarda el desenlace.
  Future<List<BiometricEnrollOutcome>> pump(
    WidgetTester tester, {
    bool allowed = true,
  }) async {
    final outcomes = <BiometricEnrollOutcome>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => outcomes.add(
                await enrollBiometrics(
                  context,
                  signin: signin,
                  held: held,
                  username: 'msalas85',
                  checkEnvironment: () async => allowed,
                ),
              ),
              child: const Text('activar'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('activar'));
    await tester.pumpAndSettle();
    return outcomes;
  }

  testWidgets('con clave retenida registra sin pedirla y la descarta', (
    tester,
  ) async {
    held.hold('Abc_1234');

    final outcomes = await pump(tester);

    expect(find.text(BiometricPasswordSheet.title), findsNothing);
    expect(outcomes.single, isA<BiometricEnrolled>());
    verify(
      () => signin.enroll(username: 'msalas85', password: 'Abc_1234'),
    ).called(1);
    expect(held.take(), isNull);
  });

  testWidgets('sin clave retenida la pide en la hoja', (tester) async {
    final outcomes = await pump(tester);

    expect(find.text(BiometricPasswordSheet.title), findsOneWidget);
    await tester.enterText(
      find.byKey(BiometricPasswordSheet.passwordKey),
      'Escrita_1',
    );
    await tester.tap(find.byKey(BiometricPasswordSheet.submitKey));
    await tester.pumpAndSettle();

    expect(outcomes.single, isA<BiometricEnrolled>());
    verify(
      () => signin.enroll(username: 'msalas85', password: 'Escrita_1'),
    ).called(1);
  });

  testWidgets('con el chequeo frenado no crea la llave y conserva la clave', (
    tester,
  ) async {
    held.hold('Abc_1234');

    final outcomes = await pump(tester, allowed: false);

    expect(outcomes.single, isA<BiometricEnrollCancelled>());
    verifyNever(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    );
    expect(held.take(), 'Abc_1234');
  });

  testWidgets('con el chequeo frenado y sin clave no abre la hoja', (
    tester,
  ) async {
    final outcomes = await pump(tester, allowed: false);

    expect(outcomes.single, isA<BiometricEnrollCancelled>());
    expect(find.text(BiometricPasswordSheet.title), findsNothing);
  });
}
