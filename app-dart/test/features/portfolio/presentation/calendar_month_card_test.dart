import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/presentation/widgets/calendar_month_card.dart';

const _today = CalendarDay(2026, 8, 3);

Future<List<CalendarDay>> _pump(
  WidgetTester tester, {
  CalendarDay month = const CalendarDay(2026, 8, 1),
  CalendarDay selected = _today,
  Map<CalendarDay, int> counts = const {},
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final tapped = <CalendarDay>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: CalendarMonthCard(
            month: month,
            selected: selected,
            today: _today,
            countOf: (day) => counts[day] ?? 0,
            onSelected: tapped.add,
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    ),
  );
  return tapped;
}

void main() {
  testWidgets('titulo del mes y semana que empieza el lunes', (tester) async {
    await _pump(tester);

    expect(find.text('Agosto 2026'), findsOneWidget);
    // El 3 de agosto de 2026 es lunes: cae en la columna de la "L".
    expect(
      tester.getCenter(find.byKey(const Key('calendar_day_2026-08-03'))).dx,
      moreOrLessEquals(tester.getCenter(find.text('L')).dx, epsilon: 1),
    );
  });

  testWidgets('un punto por dia con compromisos, aunque sean varios', (
    tester,
  ) async {
    await _pump(
      tester,
      counts: {
        const CalendarDay(2026, 8, 5): 2,
        const CalendarDay(2026, 8, 15): 1,
      },
    );

    expect(
      find.byKey(const Key('calendar_dot_2026-08-05')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('calendar_dot_2026-08-15')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar_dot_2026-08-04')), findsNothing);
  });

  testWidgets('la semantica dice el dia, cuantos compromisos y si es hoy', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      selected: const CalendarDay(2026, 8, 5),
      counts: {const CalendarDay(2026, 8, 5): 2},
    );

    expect(
      tester.getSemantics(find.byKey(const Key('calendar_day_2026-08-05'))),
      isSemantics(
        label: '5 de agosto, 2 compromisos',
        isButton: true,
        isSelected: true,
        // Sin la accion, TalkBack anuncia "boton" pero el doble toque no
        // selecciona el dia.
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('calendar_day_2026-08-03'))),
      isSemantics(
        label: '3 de agosto, hoy',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('hoy sin seleccionar muestra "Hoy" en la celda', (tester) async {
    await _pump(tester, selected: const CalendarDay(2026, 8, 10));

    expect(
      find.descendant(
        of: find.byKey(const Key('calendar_day_2026-08-03')),
        matching: find.text('Hoy'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tocar un dia lo informa', (tester) async {
    final tapped = await _pump(tester);

    await tester.tap(find.byKey(const Key('calendar_day_2026-08-20')));

    expect(tapped, [const CalendarDay(2026, 8, 20)]);
  });

  testWidgets('un mes de seis semanas dibuja el 31', (tester) async {
    // Marzo de 2026 empieza domingo: seis filas.
    await _pump(tester, month: const CalendarDay(2026, 3, 1));

    expect(find.byKey(const Key('calendar_day_2026-03-31')), findsOneWidget);
    expect(find.byKey(const Key('calendar_day_2026-03-01')), findsOneWidget);
  });

  testWidgets('320px con tipografia al 160% no desborda', (tester) async {
    await _pump(
      tester,
      month: const CalendarDay(2026, 9, 1),
      selected: const CalendarDay(2026, 9, 30),
      counts: {const CalendarDay(2026, 9, 30): 1},
      textScale: 1.6,
      surfaceSize: const Size(320, 900),
    );

    expect(tester.takeException(), isNull);
  });
}
