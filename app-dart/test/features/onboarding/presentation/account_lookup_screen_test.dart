import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_lookup_screen.dart';

void main() {
  testWidgets('consulta la cuenta y continúa después del resultado', (
    tester,
  ) async {
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AccountLookupScreen(
          fullName: 'Mariana Salas',
          username: 'MSALAS-DEMO',
          onFinished: () => finished++,
        ),
      ),
    );

    expect(find.text('Verificando tus credenciales…'), findsOneWidget);
    // Sin RIF en una pantalla de carga: nombre y usuario.
    expect(find.text('Mariana Salas, MSALAS-DEMO'), findsOneWidget);
    expect(find.textContaining('RIF'), findsNothing);

    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Recuperando tu cuenta SENIAT…'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('Cuenta reconocida'), findsOneWidget);
    expect(find.text('Actualizaremos tu identidad digital.'), findsOneWidget);

    // El resultado dura 1 s y sigue solo.
    await tester.pump(const Duration(milliseconds: 950));
    expect(finished, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(finished, 1);
  });

  testWidgets('sin nombre muestra solo el usuario', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AccountLookupScreen(
          username: 'MSALAS-DEMO',
          onFinished: () {},
        ),
      ),
    );

    expect(find.text('MSALAS-DEMO'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no da la cuenta por reconocida hasta que llega la identidad', (
    tester,
  ) async {
    final pending = Completer<String?>();
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AccountLookupScreen(
          onLoad: () => pending.future,
          onFinished: () => finished++,
        ),
      ),
    );

    // Paso de sobra el tiempo de la animacion: sin identidad, se sostiene en
    // la ultima fase de carga.
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Consultando el estado de tu cuenta…'), findsOneWidget);
    expect(find.text('Cuenta reconocida'), findsNothing);
    expect(finished, 0);

    pending.complete(null);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Cuenta reconocida'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(finished, 1);
  });

  testWidgets('si falla, lo dice y reintenta', (tester) async {
    var attempts = 0;
    var finished = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AccountLookupScreen(
          onLoad: () async => ++attempts == 1 ? 'El padrón no responde.' : null,
          onFinished: () => finished++,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('No pudimos recuperar tu cuenta'), findsOneWidget);
    expect(find.text('El padrón no responde.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lookup_retry')));
    // Un frame para que arranque la carga, que espera al primero.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2700));
    await tester.pump(const Duration(milliseconds: 1000));

    expect(attempts, 2);
    expect(finished, 1);
  });
}
