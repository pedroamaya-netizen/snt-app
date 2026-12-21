import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/presentation/screens/personal_data_screen.dart';

const _step = ProcessStep(
  name: 'Registro de persona natural',
  step: 5,
  total: 6,
);

final _filled = PersonalData(
  firstName: 'Ana',
  secondName: 'María',
  firstSurname: 'Pérez',
  birthDate: DateTime(1990, 2, 28),
  sex: Sex.female,
  maritalStatus: MaritalStatus.married,
);

Future<List<PersonalData>> _pump(
  WidgetTester tester, {
  PersonalData? initial,
  String? saimeName,
  double textScale = 1,
  Size? size,
  Future<String?> Function(PersonalData)? onContinue,
}) async {
  if (size != null) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final sent = <PersonalData>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: PersonalDataScreen(
        process: _step,
        initial: initial,
        saimeName: saimeName,
        onContinue:
            onContinue ??
            (data) async {
              sent.add(data);
              return null;
            },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return sent;
}

AppButton _submit(WidgetTester tester) =>
    tester.widget<AppButton>(find.byKey(const Key('personal_data_submit')));

void main() {
  testWidgets('sin los obligatorios no deja continuar', (tester) async {
    await _pump(tester);

    expect(find.text('Tus datos personales'), findsOneWidget);
    expect(_submit(tester).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('personal_data_first_name')),
      'Ana',
    );
    await tester.enterText(
      find.byKey(const Key('personal_data_first_surname')),
      'Pérez',
    );
    await tester.pump();
    // Faltan nacimiento, sexo y estado civil.
    expect(_submit(tester).onPressed, isNull);
  });

  testWidgets('con los datos de antes entrega lo escrito, sin espacios', (
    tester,
  ) async {
    final sent = await _pump(tester, initial: _filled);

    expect(find.text('28/02/1990'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('personal_data_second_surname')),
      '  Gil  ',
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('personal_data_submit')));
    await tester.tap(find.byKey(const Key('personal_data_submit')));
    await tester.pump();

    expect(sent.single, _filled.copyWith(secondSurname: 'Gil'));
  });

  testWidgets('espera el envio, no deja tocar dos veces y muestra su error', (
    tester,
  ) async {
    final answer = Completer<String?>();
    var calls = 0;
    await _pump(
      tester,
      initial: _filled,
      onContinue: (_) {
        calls++;
        return answer.future;
      },
    );

    final submit = find.byKey(const Key('personal_data_submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(_submit(tester).isLoading, isTrue);
    await tester.tap(submit);
    await tester.pump();
    expect(calls, 1);

    answer.complete('No pudimos guardar tus datos. Intenta de nuevo.');
    await tester.pump();
    expect(_submit(tester).isLoading, isFalse);
    expect(
      find.text('No pudimos guardar tus datos. Intenta de nuevo.'),
      findsOneWidget,
    );
  });

  testWidgets('el segundo nombre vacio no viaja', (tester) async {
    final sent = await _pump(
      tester,
      initial: _filled.copyWith(secondName: null),
    );

    await tester.ensureVisible(find.byKey(const Key('personal_data_submit')));
    await tester.tap(find.byKey(const Key('personal_data_submit')));
    await tester.pump();

    expect(sent.single.secondName, isNull);
  });

  testWidgets('muestra el nombre que devolvio SAIME como referencia', (
    tester,
  ) async {
    await _pump(tester, saimeName: 'ANA MARIA PEREZ GIL');

    expect(
      find.byKey(const Key('personal_data_saime_name')),
      findsOneWidget,
    );
    expect(find.textContaining('ANA MARIA PEREZ GIL'), findsOneWidget);
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    await _pump(
      tester,
      initial: _filled,
      saimeName: 'ANA MARIA PEREZ GIL',
      textScale: 1.6,
      size: const Size(320, 900),
    );

    expect(tester.takeException(), isNull);
  });
}
