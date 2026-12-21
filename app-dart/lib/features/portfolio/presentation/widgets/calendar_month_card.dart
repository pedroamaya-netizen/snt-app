import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';

const _monthNames = <String>[
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// "Agosto 2026". Texto propio y no `intl`: son doce palabras fijas.
String calendarMonthTitle(CalendarDay month) =>
    '${_monthNames[month.month - 1]} ${month.year}';

String _isoKey(CalendarDay day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Tarjeta del mes: flechas, encabezado de semana, cuadricula y leyenda.
///
/// No sabe de obligaciones: recibe [countOf] y pinta un punto donde es
/// mayor que cero. Asi se puede probar sola y la pantalla decide que cuenta.
///
/// **Solo la cuadricula limita la escala de texto**, a 1,3. A 320px cada
/// celda mide unos 33px utiles, y un "30" al 160% con "Hoy" y el punto
/// debajo no entra. El titulo del mes y la leyenda escalan sin limite.
class CalendarMonthCard extends StatelessWidget {
  /// Crea la tarjeta.
  const CalendarMonthCard({
    required this.month,
    required this.selected,
    required this.today,
    required this.countOf,
    required this.onSelected,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  /// Mes a dibujar. Se usa su año y su mes; el dia se ignora.
  final CalendarDay month;

  /// Dia seleccionado.
  final CalendarDay selected;

  /// Hoy.
  final CalendarDay today;

  /// Cuantos compromisos vencen ese dia.
  final int Function(CalendarDay day) countOf;

  /// Se toco un dia.
  final ValueChanged<CalendarDay> onSelected;

  /// Ir al mes anterior, o `null` si no hay datos antes: la flecha queda
  /// apagada.
  final VoidCallback? onPrevious;

  /// Ir al mes siguiente.
  final VoidCallback onNext;

  static const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  static const _maxGridTextScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _MonthArrow(
                key: const Key('calendar_previous_month'),
                icon: LucideIcons.chevronLeft,
                tooltip: 'Mes anterior',
                onPressed: onPrevious,
              ),
              Expanded(
                child: Text(
                  calendarMonthTitle(month),
                  key: const Key('calendar_month_title'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _MonthArrow(
                key: const Key('calendar_next_month'),
                icon: LucideIcons.chevronRight,
                tooltip: 'Mes siguiente',
                onPressed: onNext,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxGridTextScale,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final weekday in _weekdays)
                      Expanded(
                        child: ExcludeSemantics(
                          child: Text(
                            weekday,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                for (final week in _weeks())
                  // IntrinsicHeight: las siete celdas de la semana miden lo
                  // mismo aunque solo una lleve "Hoy" debajo del numero.
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final day in week)
                          Expanded(
                            child: day == null
                                ? const SizedBox.shrink()
                                : _DayCell(
                                    day: day,
                                    count: countOf(day),
                                    isSelected: day == selected,
                                    isToday: day == today,
                                    onTap: () => onSelected(day),
                                  ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const _Legend(),
        ],
      ),
    );
  }

  /// Semanas del mes, de lunes a domingo, con `null` en los huecos.
  List<List<CalendarDay?>> _weeks() {
    final first = month.monthStart();
    final blanks = first.weekday - DateTime.monday;
    final length = CalendarDay.daysInMonth(first.year, first.month);
    final cells = <CalendarDay?>[
      for (var i = 0; i < blanks; i++) null,
      for (var d = 1; d <= length; d++) CalendarDay(first.year, first.month, d),
    ];
    while (cells.length % DateTime.daysPerWeek != 0) {
      cells.add(null);
    }
    return [
      for (var i = 0; i < cells.length; i += DateTime.daysPerWeek)
        cells.sublist(i, i + DateTime.daysPerWeek),
    ];
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final AppIconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: AppIcon(icon, size: 20),
      color: AppColors.brand700,
      disabledColor: AppColors.neutral300,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppSizes.minTouchTarget),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final CalendarDay day;
  final int count;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  /// Diametro del punto de compromisos.
  static const _dotSize = 6.0;

  /// "5 de agosto, 2 compromisos, hoy": lo que el color no puede decir solo.
  String get _label {
    final parts = [
      '${day.day} de ${_monthNames[day.month - 1].toLowerCase()}',
      if (count == 1) '1 compromiso',
      if (count > 1) '$count compromisos',
      if (isToday) 'hoy',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = _isoKey(day);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
      side: isToday && !isSelected
          ? const BorderSide(color: AppColors.brand500, width: 1.5)
          : BorderSide.none,
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxs / 2),
      child: Semantics(
        key: Key('calendar_day_$key'),
        // container: un nodo propio por dia, para que el lector de pantalla
        // lo anuncie solo y no fusionado con la fila.
        container: true,
        button: true,
        selected: isSelected,
        label: _label,
        // excludeSemantics descarta tambien la accion del InkWell: sin este
        // onTap, TalkBack anuncia "boton" pero el doble toque no hace nada.
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: isSelected ? AppColors.navy : AppColors.surfaceWhite,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSizes.minTouchTarget,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${day.day}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isSelected
                          ? AppColors.textOnDark
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (isToday && !isSelected)
                    Text(
                      'Hoy',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xxs / 2),
                  if (count > 0)
                    DecoratedBox(
                      key: Key('calendar_dot_$key'),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.tricolorYellow
                            : AppColors.tricolorRed,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: _dotSize),
                    )
                  else
                    const SizedBox(height: _dotSize),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
    );

    // Flexible en cada rotulo: el Wrap le pasa a cada Row el ancho de la
    // tarjeta pero no encoge a sus hijos, y al 160% el texto desborda.
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xxs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.tricolorRed,
                shape: BoxShape.circle,
              ),
              child: SizedBox.square(dimension: AppSpacing.xs),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(child: Text('Con compromisos', style: style)),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.brand500, width: 1.5),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const SizedBox.square(dimension: AppSpacing.sm),
            ),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(child: Text('Hoy', style: style)),
          ],
        ),
      ],
    );
  }
}
