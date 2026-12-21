import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';

final _enrolled = BiometricEnrolled(
  BiometricCredential(id: 'c', blocked: false, createdAt: DateTime.utc(2026)),
);

/// Monta un boton que abre la hoja y guarda el desenlace.
Future<List<BiometricEnrollOutcome>> _pump(
  WidgetTester tester,
  Future<BiometricEnrollOutcome> Function(String password) enroll,
) async {
  final outcomes = <BiometricEnrollOutcome>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showBiometricPasswordSheet(context, enroll: enroll),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return outcomes;
}

Future<void> _submit(WidgetTester tester, String password) async {
  await tester.enterText(
    find.byKey(BiometricPasswordSheet.passwordKey),
    password,
  );
  await tester.tap(find.byKey(BiometricPasswordSheet.submitKey));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('explica para que pide la clave', (tester) async {
    await _pump(tester, (_) async => _enrolled);

    expect(find.text(BiometricPasswordSheet.title), findsOneWidget);
    expect(find.text(BiometricPasswordSheet.message), findsOneWidget);
    expect(BiometricPasswordSheet.title, 'Confirma tu clave');
  });

  testWidgets('activa con la clave escrita y se cierra', (tester) async {
    final passwords = <String>[];
    final outcomes = await _pump(tester, (password) async {
      passwords.add(password);
      return _enrolled;
    });

    await _submit(tester, 'Clave1*');

    expect(passwords, ['Clave1*']);
    expect(outcomes.single, isA<BiometricEnrolled>());
    expect(find.text(BiometricPasswordSheet.title), findsNothing);
  });

  testWidgets('con clave incorrecta sigue abierta y avisa del freno', (
    tester,
  ) async {
    var attempts = 0;
    final outcomes = await _pump(tester, (_) async {
      attempts++;
      return attempts == 1
          ? const BiometricEnrollRejected(
              ValidationFailure(
                message: 'Clave incorrecta, verifique e intente de nuevo.',
                code: BiometricErrors.wrongPassword,
              ),
            )
          : _enrolled;
    });

    await _submit(tester, 'mala');

    expect(outcomes, isEmpty);
    expect(
      find.text(
        'Clave incorrecta. Si te equivocas 3 veces, tendrás que esperar al '
        'menos 10 minutos para intentarlo de nuevo.',
      ),
      findsOneWidget,
    );

    await _submit(tester, 'Clave1*');

    expect(outcomes.single, isA<BiometricEnrolled>());
  });

  testWidgets('otro rechazo cierra la hoja y lo devuelve', (tester) async {
    final outcomes = await _pump(
      tester,
      (_) async => const BiometricEnrollRejected(NetworkFailure()),
    );

    await _submit(tester, 'Clave1*');

    expect(outcomes.single, isA<BiometricEnrollRejected>());
  });

  testWidgets('el freno de la clave cierra la hoja y lo devuelve', (
    tester,
  ) async {
    const locked = RateLimitedFailure(
      code: CurrentPasswordLockCodes.tooManyAttempts,
    );
    final outcomes = await _pump(
      tester,
      (_) async => const BiometricEnrollRejected(locked),
    );

    await _submit(tester, 'Clave1*');

    expect((outcomes.single as BiometricEnrollRejected).failure, locked);
  });

  testWidgets('sin clave no envia', (tester) async {
    var calls = 0;
    await _pump(tester, (_) async {
      calls++;
      return _enrolled;
    });

    await tester.tap(find.byKey(BiometricPasswordSheet.submitKey));
    await tester.pumpAndSettle();

    expect(calls, 0);
  });

  testWidgets('cerrarla es BiometricEnrollCancelled', (tester) async {
    final outcomes = await _pump(tester, (_) async => _enrolled);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(outcomes.single, isA<BiometricEnrollCancelled>());
  });
}
