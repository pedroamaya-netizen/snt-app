import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/obligation_calendar.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';
import 'package:seniat/features/portfolio/presentation/widgets/calendar_month_card.dart';
import 'package:seniat/features/portfolio/presentation/widgets/portfolio_error_view.dart';
import 'package:seniat/features/portfolio/presentation/widgets/portfolio_tab_heading.dart';
import 'package:seniat/features/portfolio/presentation/widgets/section_empty_card.dart';

/// Rama Calendario del shell: el `Calendario` de SeniatApp 2.
///
/// **Es la misma pantalla para persona natural y empresa.** Lee
/// `obligationScheduleProvider`: lo que vence hasta dentro de 12 meses segun
/// `GET /api/obligaciones/calendario`, mas lo pasado de IVA e ISLR desde
/// `coveredFrom`, con su «Vencido» o «Pagado». No se puede ir a un mes
/// anterior a ese. La Cartelera lista otra cosa, las deudas, y cambiar de
/// perfil recarga las dos.
///
/// Abre en el mes y el dia del primer compromiso no vencido; sin ninguno, en
/// hoy (diseno del 21/11, INI-20; reemplaza el «abrir en hoy» de 14befa2d).
/// Debajo del dia elegido van siempre los proximos compromisos, sin los de
/// ese dia: asi ninguno aparece dos veces (INI-21). Las filas no se tocan: el
/// calendario no tiene un detalle propio que abrir.
///
/// **Se vuelve a pedir** al tirar hacia abajo, al volver a la pestaña y al
/// volver la app a primer plano con la pestaña a la vista (QA, 2026-12-07:
/// una declaracion hecha con la pestaña abierta no aparecia). La rama vive en
/// el IndexedStack del shell y su provider no se descarta, asi que sin esto
/// el calendario se quedaba con lo de la primera carga. Si esta a la vista lo
/// dice el `TickerMode` que go_router apaga en las ramas ocultas. Mientras
/// recarga se sigue viendo lo anterior.
class CalendarScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CalendarScreen({
    required this.actions,
    super.key,
    this.clock,
    this.onOpenPortfolio,
  });

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Abre la cartelera al tocar un compromiso, como el diseno (PJ-60).
  final VoidCallback? onOpenPortfolio;

  /// De donde sale "hoy". Por defecto el reloj del sistema; los tests lo
  /// fijan para no depender del dia en que corren.
  final DateTime Function()? clock;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  /// Si la pestaña esta a la vista. `null` hasta la primera lectura: abrirla
  /// no es volver a ella, y el provider ya esta cargando.
  bool? _visible;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Solo `onShow`, no `onResume`: un aviso del sistema (Face ID, el centro
    // de control) pasa por `inactive` sin ocultar la app, y eso no es volver.
    //
    // Solo a la vista: en otra pestaña Riverpod tiene la suscripcion pausada
    // y guardaria la invalidacion para cuando se vea, y entrar a la pestaña
    // ya recarga. Las dos juntas serian dos pedidos seguidos.
    _lifecycle = AppLifecycleListener(
      onShow: () {
        if (_visible ?? false) _reload();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false) _reload();
    _visible = visible;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _reload() => ref.invalidate(obligationScheduleProvider);

  /// Tirar hacia abajo. El indicador espera la respuesta; si falla, el error
  /// ya lo muestra la pantalla con su «Reintentar».
  Future<void> _pullToRefresh() async {
    _reload();
    try {
      await ref.read(obligationScheduleProvider.future);
    } on Object {
      // El estado de error lo pinta el build.
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(activeProfileProvider);
    final schedule = ref.watch(obligationScheduleProvider);
    final owner = switch (ref.watch(taxPortfolioProvider)) {
      AsyncData(:final value) => '${value.ownerName}, ${value.ownerTaxId}',
      _ => null,
    };

    return AppTabScaffold(
      scrollKey: const Key('calendar_scroll'),
      actions: widget.actions,
      onRefresh: _pullToRefresh,
      children: [
        PortfolioTabHeading(
          title: 'Calendario',
          subtitle: 'Tus próximas fechas y compromisos tributarios.',
          extra: owner,
        ),
        ...switch (schedule) {
          AsyncLoading() => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
          ],
          AsyncError(:final error) => [
            PortfolioErrorView(
              failure: failureOf(error),
              title: 'No pudimos cargar tu calendario',
              retry: obligationScheduleProvider,
            ),
          ],
          // La key por perfil reinicia mes y seleccion al cambiar de perfil:
          // el dia elegido como persona no se arrastra a la empresa.
          AsyncData(:final value) => [
            _CalendarBody(
              key: ValueKey(profile),
              calendar: ObligationCalendar(value.obligations),
              coveredFrom: value.coveredFrom,
              coveredUntil: value.coveredUntil,
              clock: widget.clock ?? DateTime.now,
              onOpenPortfolio: widget.onOpenPortfolio,
            ),
          ],
        },
      ],
    );
  }
}

class _CalendarBody extends StatefulWidget {
  const _CalendarBody({
    required this.calendar,
    required this.clock,
    this.coveredFrom,
    this.coveredUntil,
    this.onOpenPortfolio,
    super.key,
  });

  final VoidCallback? onOpenPortfolio;
  final ObligationCalendar calendar;
  final DateTime Function() clock;
  final CalendarDay? coveredFrom;
  final CalendarDay? coveredUntil;

  @override
  State<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<_CalendarBody>
    with WidgetsBindingObserver {
  /// Hoy. Es estado y no un calculo del build: la rama vive en el
  /// IndexedStack del shell, y sin un evento que la reconstruya "hoy" se
  /// quedaria en el dia en que se abrio. Se recalcula al volver a la app.
  late CalendarDay _today = CalendarDay.of(widget.clock());

  /// Dia seleccionado. Arranca en el primer compromiso no vencido.
  late CalendarDay _selected = _opening(_today);

  /// Mes visible: siempre su dia 1.
  late CalendarDay _month = _selected.monthStart();

  /// `true` mientras la seleccion sea la que eligio la pantalla y no el
  /// usuario: solo esa se mueve sola al cambiar el dia.
  bool _automatic = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver a primer plano, si cambio el dia, mueve "hoy". La seleccion
  /// lo sigue solo si la habia elegido la pantalla.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final now = CalendarDay.of(widget.clock());
    if (now == _today) return;
    setState(() {
      _today = now;
      if (_automatic) {
        _selected = _opening(now);
        _month = _selected.monthStart();
      }
    });
  }

  /// El dia en que abre: el del primer compromiso no vencido desde [today],
  /// o [today] si no queda ninguno.
  CalendarDay _opening(CalendarDay today) =>
      widget.calendar.firstPendingDay(from: today) ?? today;

  /// Si hay datos antes del mes visible. Sin [_CalendarBody.coveredFrom] no
  /// hay limite.
  bool get _hasPreviousMonth => switch (widget.coveredFrom) {
    final from? => _month.compareTo(from.monthStart()) > 0,
    null => true,
  };

  /// Cambia de mes y elige el primer dia con compromisos; si no hay, hoy
  /// cuando cae en ese mes; si tampoco, el dia 1.
  void _changeMonth(int offset) {
    final next = _month.monthStart(offset: offset);
    final today = _today;
    final todayInMonth = today.year == next.year && today.month == next.month;
    setState(() {
      _automatic = false;
      _month = next;
      _selected =
          widget.calendar.firstDayWithObligationsIn(next.year, next.month) ??
          (todayInMonth ? today : next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final calendar = widget.calendar;
    final ofDay = calendar.on(_selected);
    // Sin los del dia elegido: ya estan arriba.
    final upcoming = [
      for (final obligation in calendar.upcoming(from: _today))
        if (obligation.dueDate != _selected) obligation,
      ...calendar.undated,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalendarMonthCard(
          month: _month,
          selected: _selected,
          today: _today,
          countOf: calendar.countOn,
          onSelected: (day) => setState(() {
            _automatic = false;
            _selected = day;
          }),
          // En el primer mes pedido no hay nada antes que mostrar.
          onPrevious: _hasPreviousMonth ? () => _changeMonth(-1) : null,
          onNext: () => _changeMonth(1),
        ),
        const SizedBox(height: 20),
        TabSection(
          key: const Key('calendar_selected_date'),
          title: 'Compromisos del ${_formatDay(_selected)}',
          child: ofDay.isEmpty
              ? const SectionEmptyCard(
                  key: Key('calendar_day_empty'),
                  text: 'No tienes compromisos para esta fecha.',
                )
              : _rows('selected', ofDay),
        ),
        const SizedBox(height: 20),
        TabSection(
          title: 'Próximos compromisos',
          child: upcoming.isEmpty
              ? const SectionEmptyCard(
                  key: Key('calendar_upcoming_empty'),
                  text: 'No tienes compromisos próximos.',
                )
              : _rows('upcoming', upcoming),
        ),
        if (widget.coveredUntil case final until?) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Fechas del calendario oficial del SENIAT hasta el '
            '${_formatDay(until)}.',
            key: const Key('calendar_covered_until'),
            textAlign: TextAlign.center,
            style: AppTypography.cardDescription,
          ),
        ],
      ],
    );
  }

  /// [section] distingue la key de la fila en cada seccion.
  Widget _rows(String section, List<TaxObligation> obligations) => GroupedList(
    rows: [
      for (final obligation in obligations)
        ListRow(
          key: Key('calendar_${section}_${obligation.id}'),
          icon: LucideIcons.calendarDays,
          title: obligation.title,
          description: [
            switch (obligation.dueDate) {
              final due? => 'Vence el ${_formatDay(due)}',
              null => 'Sin fecha de vencimiento',
            },
            ?obligation.amount,
          ].join(' · '),
          trailing: _StateTag(obligation: obligation),
          onTap: widget.onOpenPortfolio,
        ),
    ],
  );

  static String _formatDay(CalendarDay day) =>
      '${day.day.toString().padLeft(2, '0')}/'
      '${day.month.toString().padLeft(2, '0')}/${day.year}';
}

/// Etiqueta de una obligacion (decision de Ezequiel, 2026-11-06): pagada en
/// verde, proxima (prioridad alta, 7 dias o menos) en azul y pendiente en
/// ambar. Desde el contrato del 2026-11-25, vencida en rojo (INI-22): solo
/// en dias pasados, porque «Próximos compromisos» empieza hoy.
class _StateTag extends StatelessWidget {
  const _StateTag({required this.obligation});

  final TaxObligation obligation;

  @override
  Widget build(BuildContext context) {
    final (tone, label) = switch (obligation) {
      TaxObligation(status: ObligationStatus.completed) => (
        StatusTone.success,
        'Pagado',
      ),
      TaxObligation(status: ObligationStatus.overdue) => (
        StatusTone.error,
        'Vencido',
      ),
      TaxObligation(priority: ObligationPriority.high) => (
        StatusTone.info,
        'Próximo',
      ),
      _ => (StatusTone.warning, 'Pendiente'),
    };
    return StatusTag(label: label, tone: tone);
  }
}
