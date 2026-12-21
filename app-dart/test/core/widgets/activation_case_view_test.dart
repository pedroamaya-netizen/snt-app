import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

import '../../support/load_app_fonts.dart';

const _process = ProcessStep(name: 'Activa tu cuenta', step: 1, total: 5);

Future<void> _pump(
  WidgetTester tester, {
  String? firstName,
  String? username,
  bool existingAccount = false,
  PersonCompanies? companies,
  Future<String?> Function()? onContinue,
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
      home: ActivationCaseView(
        process: _process,
        firstName: firstName,
        username: username,
        existingAccount: existingAccount,
        companies: companies,
        onContinue: onContinue ?? () async => null,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('portal case shows username and Clave nueva', (tester) async {
    var continued = 0;
    await _pump(
      tester,
      firstName: 'Ana Maria Perez Gil',
      username: 'arodriguez',
      existingAccount: true,
      onContinue: () async {
        continued++;
        return null;
      },
    );

    for (final text in [
      'Ana, encontramos tu cuenta',
      'Ya tenías usuario en el portal. Lo conservas y creas tu clave nueva.',
      'Tu usuario',
      'arodriguez',
      'Es el mismo de siempre.',
      'Lo que sigue',
      'Correo y teléfono',
      'Confirmas que siguen siendo tuyos con un código.',
      'Domicilio fiscal',
      'Lo confirmas o lo corriges.',
      'Clave nueva',
      'Sirven en la app y en el portal web.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Paso 1 de 5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('activation_case_continue')));
    await tester.pump();
    expect(continued, 1);
  });

  testWidgets('shows the error returned by onContinue', (tester) async {
    final answer = Completer<String?>();
    await _pump(tester, firstName: 'Ana', onContinue: () => answer.future);

    await tester.tap(find.byKey(const Key('activation_case_continue')));
    await tester.pump();
    final button = find.byKey(const Key('activation_case_continue'));
    expect(
      tester.widget<AppButton>(button).isLoading,
      isTrue,
      reason: 'espera la respuesta del envio del codigo',
    );

    answer.complete('No pudimos enviar el código. Intenta de nuevo.');
    await tester.pump();
    expect(
      find.text('No pudimos enviar el código. Intenta de nuevo.'),
      findsOneWidget,
    );
    expect(tester.widget<AppButton>(button).isLoading, isFalse);
  });

  testWidgets('new case shows Usuario y clave without credential', (
    tester,
  ) async {
    await _pump(tester, firstName: 'Luis Pérez');

    for (final text in [
      'Luis, vamos a crear tu cuenta',
      'Es tu primera vez en el SENIAT en línea. Te toma pocos minutos.',
      'Los verificas con un código.',
      'Escribes dónde vives o trabajas.',
      'Usuario y clave',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(CredentialCard), findsNothing);
    expect(find.text('Clave nueva'), findsNothing);
  });

  testWidgets('existing account without username shows Clave nueva only', (
    tester,
  ) async {
    await _pump(tester, firstName: 'Ana', existingAccount: true);

    expect(find.text('Ana, encontramos tu cuenta'), findsOneWidget);
    expect(find.text('Clave nueva'), findsOneWidget);
    expect(find.byType(CredentialCard), findsNothing);
  });

  testWidgets('title without name', (tester) async {
    await _pump(tester, username: 'arodriguez', existingAccount: true);
    expect(find.text('Encontramos tu cuenta'), findsOneWidget);

    await _pump(tester, firstName: '  ');
    expect(find.text('Vamos a crear tu cuenta'), findsOneWidget);
    expect(find.textContaining('null'), findsNothing);
  });

  testWidgets('uses only the first name in title case', (tester) async {
    await _pump(tester, firstName: 'MARIANA SALAS');
    expect(find.text('Mariana, vamos a crear tu cuenta'), findsOneWidget);
  });

  testWidgets('Tu cuenta shows companies before Lo que sigue', (tester) async {
    await _pump(
      tester,
      firstName: 'Carmen',
      username: 'crivas',
      existingAccount: true,
      companies: const PersonCompanies([
        PersonCompany(
          rif: 'J000000011',
          legalName: 'COMERCIALIZADORA HORIZONTE, C.A.',
          role: 'SOCIO',
          activated: false,
        ),
      ]),
    );

    final companies = tester.getTopLeft(find.text('Tus empresas')).dy;
    expect(tester.getTopLeft(find.text('Tu usuario')).dy, lessThan(companies));
    expect(
      companies,
      lessThan(tester.getTopLeft(find.text('Lo que sigue')).dy),
    );
    expect(find.text('Sin activar'), findsOneWidget);
    expect(
      tester
          .widgetList<RichText>(find.byType(RichText))
          .map((w) => w.text.toPlainText())
          .where((t) => t.contains('Las que dicen Sin activar')),
      hasLength(1),
    );
  });

  testWidgets('unknown companies paint no section', (tester) async {
    await _pump(tester, firstName: 'Ana', existingAccount: true);
    expect(find.text('Tus empresas'), findsNothing);
  });

  testWidgets('survives text scale 1.6 at 320 px', (tester) async {
    await _pump(
      tester,
      firstName: 'Ana Maria',
      username: 'arodriguez',
      existingAccount: true,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    expect(tester.takeException(), isNull);
  });
}
