import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/domain/portfolio_repository.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_providers.dart';
import 'package:seniat/features/portfolio/presentation/screens/calendar_screen.dart';

import '../../../support/in_memory_secure_storage.dart';

/// Repositorio con listas fijas por perfil, o un fallo.
class _FakeRepository implements PortfolioRepository {
  _FakeRepository({
    this.personal = const [],
    this.company = const [],
    this.ownerFailure = false,
    this.coveredFrom,
    this.coveredUntil,
  });

  /// Mutable: los tests de recarga cambian lo que responde el backend.
  List<TaxObligation> personal;
  final List<TaxObligation> company;
  final bool ownerFailure;
  final CalendarDay? coveredFrom;
  final CalendarDay? coveredUntil;
  int scheduleCalls = 0;
  bool failOnce = false;

  @override
  Future<Result<TaxBillboard>> billboard(ActiveProfile profile) async {
    return Success(
      TaxBillboard(
        due: profile is PersonalProfile ? personal : company,
        paid: const [],
      ),
    );
  }

  @override
  Future<Result<ObligationSchedule>> schedule(ActiveProfile profile) async {
    scheduleCalls++;
    if (failOnce) {
      failOnce = false;
      return const Error(UnknownFailure(message: 'Sin conexión.'));
    }
    return Success(
      ObligationSchedule(
        obligations: profile is PersonalProfile ? personal : company,
        coveredFrom: coveredFrom,
        coveredUntil: coveredUntil,
      ),
    );
  }

  @override
  Future<Result<TaxPortfolio>> portfolio(ActiveProfile profile) async =>
      ownerFailure
      ? const Error(UnknownFailure(message: 'Sin identidad.'))
      : Success(
          TaxPortfolio(
            ownerName: profile is PersonalProfile
                ? 'Mariana Salas'
                : 'Inversiones Orinoco Digital, C.A.',
            ownerTaxId: profile is PersonalProfile
                ? 'V-00.000.001'
                : 'J-00000002-2',
            requirements: const [],
          ),
        );
}

TaxObligation _obligation(
  String id, {
  CalendarDay? due,
  bool paid = false,
  bool overdue = false,
  String? amount,
  ObligationPriority priority = ObligationPriority.medium,
}) => TaxObligation(
  id: id,
  kind: ObligationKind.filing,
  title: 'Obligación $id',
  description: id,
  priority: priority,
  status: paid
      ? ObligationStatus.completed
      : overdue
      ? ObligationStatus.overdue
      : ObligationStatus.pending,
  deadline: due == null
      ? null
      : '${due.day.toString().padLeft(2, '0')}/'
            '${due.month.toString().padLeft(2, '0')}/${due.year}',
  dueDate: due,
  amount: amount,
);

final List<TaxObligation> _personal = [
  _obligation('retencion', due: const CalendarDay(2026, 8, 15)),
  _obligation(
    'iva',
    due: const CalendarDay(2026, 8, 5),
    priority: ObligationPriority.high,
    amount: 'Bs. 1.234,50',
  ),
  _obligation('pago-iva', due: const CalendarDay(2026, 8, 5), paid: true),
];

final List<TaxObligation> _company = [
  _obligation('empresa', due: const CalendarDay(2026, 8, 10)),
];

/// Lunes 3 de agosto de 2026, a media mañana.
DateTime _clock() => DateTime(2026, 8, 3, 10);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  PortfolioRepository? repository,
  DateTime Function() clock = _clock,
  double textScale = 1,
  Size surfaceSize = const Size(400, 2400),
  ValueListenable<bool>? visible,
}) async {
  tester.view.physicalSize = surfaceSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      portfolioRepositoryProvider.overrideWithValue(
        repository ?? _FakeRepository(personal: _personal, company: _company),
      ),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        // Una pestaña vive dentro del Scaffold del shell.
        // [visible] hace de la rama del shell: go_router apaga el
        // TickerMode de las ramas que no estan a la vista.
        home: Scaffold(
          body: ValueListenableBuilder(
            valueListenable: visible ?? ValueNotifier(true),
            builder: (context, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
            child: CalendarScreen(
              actions: const [],
              clock: clock,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// La fecha del dia elegido, del titulo «Compromisos del dd/mm/aaaa».
String _selectedDate(WidgetTester tester) => tester
    .widget<TabSection>(find.byKey(const Key('calendar_selected_date')))
    .title
    .replaceFirst('Compromisos del ', '');

/// La app pasa a segundo plano y vuelve, con los estados en el orden en que
/// los manda el sistema (`AppLifecycleListener` rechaza los saltos).
void _sendToBackgroundAndBack(WidgetTester tester) => const [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
].forEach(tester.binding.handleAppLifecycleStateChanged);

void main() {
  testWidgets('abre en el primer compromiso no vencido (INI-20)', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Calendario'), findsOneWidget);
    expect(
      find.text('Tus próximas fechas y compromisos tributarios.'),
      findsOneWidget,
    );
    expect(find.text('Agosto 2026'), findsOneWidget);
    expect(_selectedDate(tester), '05/08/2026');
    expect(find.byKey(const Key('calendar_selected_iva')), findsOneWidget);
    // Proximos va siempre, sin los del dia elegido (INI-21).
    expect(find.text('Próximos compromisos'), findsOneWidget);
    expect(find.byKey(const Key('calendar_upcoming_iva')), findsNothing);
    expect(
      find.byKey(const Key('calendar_upcoming_retencion')),
      findsOneWidget,
    );
  });

  testWidgets('un compromiso pagado no decide donde abre', (tester) async {
    await _pump(
      tester,
      repository: _FakeRepository(
        personal: [
          _obligation('pagado', due: const CalendarDay(2026, 8, 4), paid: true),
          _obligation('pendiente', due: const CalendarDay(2026, 9, 10)),
        ],
      ),
    );

    expect(find.text('Septiembre 2026'), findsOneWidget);
    expect(_selectedDate(tester), '10/09/2026');
  });

  testWidgets('lleva el nombre y el RIF de quien mira', (tester) async {
    final container = await _pump(tester);
    expect(find.text('Mariana Salas, V-00.000.001'), findsOneWidget);

    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection('J-00000002-2');
    await tester.pumpAndSettle();

    expect(
      find.text('Inversiones Orinoco Digital, C.A., J-00000002-2'),
      findsOneWidget,
    );
    expect(find.textContaining('Mariana'), findsNothing);
  });

  testWidgets('sin confirmar la identidad no muestra a nadie', (tester) async {
    await _pump(
      tester,
      repository: _FakeRepository(ownerFailure: true),
    );

    expect(find.text('Mariana Salas, V-00.000.001'), findsNothing);
    expect(find.text('Calendario'), findsOneWidget);
  });

  testWidgets('un dia sin compromisos lo dice', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('calendar_day_2026-08-03')));
    await tester.pumpAndSettle();

    expect(_selectedDate(tester), '03/08/2026');
    expect(
      find.text('No tienes compromisos para esta fecha.'),
      findsOneWidget,
    );
  });

  testWidgets('muestra vencimiento, monto y las tres etiquetas', (
    tester,
  ) async {
    await _pump(tester);

    Finder tagIn(String key, String label) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.text(label),
    );
    expect(tagIn('calendar_selected_iva', 'Próximo'), findsOneWidget);
    expect(
      tagIn('calendar_selected_iva', 'Vence el 05/08/2026 · Bs. 1.234,50'),
      findsOneWidget,
    );
    expect(tagIn('calendar_upcoming_retencion', 'Pendiente'), findsOneWidget);
    expect(tagIn('calendar_selected_pago-iva', 'Pagado'), findsOneWidget);
  });

  testWidgets('sin compromisos abre en el mes de hoy', (tester) async {
    await _pump(tester, repository: _FakeRepository());

    expect(find.text('Agosto 2026'), findsOneWidget);
    expect(_selectedDate(tester), '03/08/2026');
    expect(
      find.text('No tienes compromisos para esta fecha.'),
      findsOneWidget,
    );
    expect(find.text('No tienes compromisos próximos.'), findsOneWidget);
  });

  testWidgets('tocar un dia con dos compromisos muestra los dos', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('calendar_day_2026-08-04')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('calendar_day_2026-08-05')));
    await tester.pumpAndSettle();

    expect(_selectedDate(tester), '05/08/2026');
    expect(find.byKey(const Key('calendar_selected_iva')), findsOneWidget);
    expect(
      find.byKey(const Key('calendar_selected_pago-iva')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar_day_empty')), findsNothing);
    expect(
      find.byKey(const Key('calendar_dot_2026-08-05')),
      findsOneWidget,
    );
    // Proximos sigue, sin los del dia: el IVA no sale dos veces.
    expect(find.text('Próximos compromisos'), findsOneWidget);
    expect(find.byKey(const Key('calendar_upcoming_iva')), findsNothing);
    expect(
      find.byKey(const Key('calendar_upcoming_pago-iva')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('calendar_upcoming_retencion')),
      findsOneWidget,
    );

    // Un dia vacio los muestra todos.
    await tester.tap(find.byKey(const Key('calendar_day_2026-08-04')));
    await tester.pumpAndSettle();
    expect(find.text('Próximos compromisos'), findsOneWidget);
    expect(find.byKey(const Key('calendar_upcoming_iva')), findsOneWidget);
  });

  testWidgets('proximos conserva el orden por fecha', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('calendar_day_2026-08-04')));
    await tester.pumpAndSettle();

    final iva = find.byKey(const Key('calendar_upcoming_iva'));
    final retencion = find.byKey(const Key('calendar_upcoming_retencion'));
    expect(iva, findsOneWidget);
    expect(retencion, findsOneWidget);
    expect(
      tester.getTopLeft(iva).dy,
      lessThan(tester.getTopLeft(retencion).dy),
    );
  });

  testWidgets('navegar meses elige el primer dia con compromisos', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('calendar_next_month')));
    await tester.pumpAndSettle();
    expect(find.text('Septiembre 2026'), findsOneWidget);
    expect(_selectedDate(tester), '01/09/2026');

    await tester.tap(find.byKey(const Key('calendar_previous_month')));
    await tester.pumpAndSettle();
    expect(_selectedDate(tester), '05/08/2026');
  });

  testWidgets('muestra la cobertura oficial cuando existe', (tester) async {
    await _pump(
      tester,
      repository: _FakeRepository(
        personal: _personal,
        coveredUntil: const CalendarDay(2027, 1, 15),
      ),
    );

    expect(
      find.text(
        'Fechas del calendario oficial del SENIAT hasta el 15/01/2027.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('omite la cobertura cuando no se informa', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('calendar_covered_until')), findsNothing);
  });

  testWidgets('no lleva la nota de demostracion', (tester) async {
    await _pump(tester);

    expect(find.textContaining('No constituye un calendario'), findsNothing);
    expect(find.textContaining('Demo'), findsNothing);
  });

  testWidgets('cambiar de perfil reinicia la seleccion', (tester) async {
    final container = await _pump(tester);

    await tester.tap(find.byKey(const Key('calendar_day_2026-08-15')));
    await tester.pumpAndSettle();
    expect(_selectedDate(tester), '15/08/2026');

    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection('J-1');
    await tester.pumpAndSettle();

    expect(_selectedDate(tester), '10/08/2026');
    expect(
      find.byKey(const Key('calendar_selected_empresa')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('calendar_upcoming_retencion')), findsNothing);
  });

  testWidgets('al volver a la app pasada la medianoche, hoy se actualiza', (
    tester,
  ) async {
    var now = DateTime(2026, 8, 4, 23, 50);
    await _pump(tester, clock: () => now);
    expect(_selectedDate(tester), '05/08/2026');
    expect(find.byKey(const Key('calendar_selected_iva')), findsOneWidget);

    // La app quedo en segundo plano y vuelve dos dias despues: el IVA del 5
    // ya vencio y no puede seguir en proximos.
    now = DateTime(2026, 8, 6, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    // La seleccion era la automatica: pasa al primer compromiso que queda.
    expect(_selectedDate(tester), '15/08/2026');
    expect(find.byKey(const Key('calendar_selected_iva')), findsNothing);
    expect(find.byKey(const Key('calendar_upcoming_iva')), findsNothing);
    expect(
      find.byKey(const Key('calendar_selected_retencion')),
      findsOneWidget,
    );
  });

  testWidgets('al volver a la app no se pierde un dia elegido a mano', (
    tester,
  ) async {
    var now = DateTime(2026, 8, 4, 23, 50);
    await _pump(tester, clock: () => now);
    await tester.tap(find.byKey(const Key('calendar_day_2026-08-04')));
    await tester.pumpAndSettle();

    now = DateTime(2026, 8, 6, 9);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(_selectedDate(tester), '04/08/2026');
    expect(find.byKey(const Key('calendar_upcoming_iva')), findsNothing);
  });

  group('recarga', () {
    // Una declaracion con monto aparece en el backend despues de abrir la
    // pestaña (QA, 2026-12-07).
    final declared = _obligation(
      'declarada',
      due: const CalendarDay(2026, 8, 20),
      amount: 'Bs. 500,00',
    );

    testWidgets('tirar hacia abajo lo vuelve a pedir y muestra lo nuevo', (
      tester,
    ) async {
      final repository = _FakeRepository(personal: _personal);
      await _pump(tester, repository: repository);
      expect(
        find.byKey(const Key('calendar_upcoming_declarada')),
        findsNothing,
      );

      repository.personal = [..._personal, declared];
      await tester.fling(
        find.byKey(const Key('calendar_scroll')),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(repository.scheduleCalls, 2);
      expect(
        find.byKey(const Key('calendar_upcoming_declarada')),
        findsOneWidget,
      );
    });

    testWidgets('al volver a la pestaña lo vuelve a pedir', (tester) async {
      final repository = _FakeRepository(personal: _personal);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      await _pump(tester, repository: repository, visible: visible);
      // Abrir la pestaña no lo pide dos veces.
      expect(repository.scheduleCalls, 1);

      visible.value = false;
      await tester.pumpAndSettle();
      expect(repository.scheduleCalls, 1);

      repository.personal = [..._personal, declared];
      visible.value = true;
      await tester.pumpAndSettle();

      expect(repository.scheduleCalls, 2);
      expect(
        find.byKey(const Key('calendar_upcoming_declarada')),
        findsOneWidget,
      );
    });

    testWidgets('al volver la app a primer plano, a la vista, lo pide', (
      tester,
    ) async {
      final repository = _FakeRepository(personal: _personal);
      await _pump(tester, repository: repository);

      repository.personal = [..._personal, declared];
      _sendToBackgroundAndBack(tester);
      await tester.pumpAndSettle();

      expect(repository.scheduleCalls, 2);
      expect(
        find.byKey(const Key('calendar_upcoming_declarada')),
        findsOneWidget,
      );
    });

    testWidgets('en otra pestaña, volver la app lo deja para cuando se vea', (
      tester,
    ) async {
      final repository = _FakeRepository(personal: _personal);
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      await _pump(tester, repository: repository, visible: visible);
      visible.value = false;
      await tester.pumpAndSettle();

      _sendToBackgroundAndBack(tester);
      await tester.pumpAndSettle();
      expect(repository.scheduleCalls, 1);

      // Volver a la app y despues a la pestaña es una sola recarga.
      visible.value = true;
      await tester.pumpAndSettle();
      expect(repository.scheduleCalls, 2);
    });

    testWidgets('un aviso pasajero del sistema (inactive) no lo pide', (
      tester,
    ) async {
      // Face ID, el centro de control o un permiso pasan por inactive sin
      // ocultar la app: no son una vuelta a la app.
      final repository = _FakeRepository(personal: _personal);
      await _pump(tester, repository: repository);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(repository.scheduleCalls, 1);
    });
  });

  testWidgets('reintentar recarga el calendario', (tester) async {
    final repository = _FakeRepository(personal: _personal)..failOnce = true;
    await _pump(tester, repository: repository);

    expect(find.text('No pudimos cargar tu calendario'), findsOneWidget);
    await tester.tap(find.byKey(const Key('portfolio_retry_button')));
    await tester.pumpAndSettle();

    expect(repository.scheduleCalls, 2);
    expect(find.byKey(const Key('calendar_selected_iva')), findsOneWidget);
  });

  testWidgets('una vencida de un dia pasado dice Vencido, en rojo', (
    tester,
  ) async {
    await _pump(
      tester,
      repository: _FakeRepository(
        personal: [
          _obligation(
            'vencida',
            due: const CalendarDay(2026, 7, 15),
            overdue: true,
            priority: ObligationPriority.high,
          ),
          _obligation(
            'pagada',
            due: const CalendarDay(2026, 7, 15),
            paid: true,
          ),
          ..._personal,
        ],
        coveredFrom: const CalendarDay(2025, 8, 1),
      ),
    );

    // Abre en el primer pendiente desde hoy, no en la vencida.
    expect(_selectedDate(tester), '05/08/2026');
    expect(find.text('Vencido'), findsNothing);
    expect(
      find.byKey(const Key('calendar_upcoming_vencida')),
      findsNothing,
    );

    await tester.tap(find.byKey(const Key('calendar_previous_month')));
    await tester.pumpAndSettle();

    expect(find.text('Julio 2026'), findsOneWidget);
    expect(_selectedDate(tester), '15/07/2026');
    final tag = tester.widget<StatusTag>(
      find.descendant(
        of: find.byKey(const Key('calendar_selected_vencida')),
        matching: find.byType(StatusTag),
      ),
    );
    expect(tag.label, 'Vencido');
    expect(tag.tone, StatusTone.error);
    expect(
      find.descendant(
        of: find.byKey(const Key('calendar_selected_pagada')),
        matching: find.text('Pagado'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no deja ir antes del primer mes pedido', (tester) async {
    await _pump(
      tester,
      repository: _FakeRepository(
        personal: _personal,
        coveredFrom: const CalendarDay(2026, 7, 1),
      ),
    );

    IconButton previous() => tester.widget<IconButton>(
      find.descendant(
        of: find.byKey(const Key('calendar_previous_month')),
        matching: find.byType(IconButton),
      ),
    );

    expect(previous().onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('calendar_previous_month')));
    await tester.pumpAndSettle();

    expect(find.text('Julio 2026'), findsOneWidget);
    expect(previous().onPressed, isNull);

    await tester.tap(find.byKey(const Key('calendar_previous_month')));
    await tester.pumpAndSettle();
    expect(find.text('Julio 2026'), findsOneWidget);
  });

  testWidgets('320px con tipografia al 160% no desborda', (tester) async {
    await _pump(tester, textScale: 1.6, surfaceSize: const Size(320, 900));

    expect(tester.takeException(), isNull);
  });
}
