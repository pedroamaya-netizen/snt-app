import 'package:seniat/core/format/search_text.dart';
import 'package:seniat/core/tax_account/tax_group.dart';

/// Periodo de las transacciones: los atajos del diseño o fechas exactas.
enum StatementPeriod {
  /// Ultimos 3 meses.
  months3(3, '3 meses'),

  /// Ultimos 6 meses.
  months6(6, '6 meses'),

  /// Ultimos 12 meses: el de entrada, como el portal.
  months12(12, '12 meses'),

  /// Desde y hasta, como mucho un año.
  custom(null, 'Fechas');

  const StatementPeriod(this.months, this.label);

  /// Meses hacia atras, o `null` con fechas exactas.
  final int? months;

  /// Rotulo del segmento.
  final String label;
}

/// Los filtros del Estado de cuenta (`estado-cuenta.tsx` del diseño del
/// 21/11).
///
/// El impuesto filtra las tres vistas; el periodo, solo las transacciones.
/// [taxCode] es la lista completa del portal, que solo tiene la empresa.
final class StatementFilters {
  /// Crea los filtros.
  const StatementFilters({
    required this.customFrom,
    required this.customTo,
    this.groups = const {},
    this.taxCode,
    this.period = StatementPeriod.months12,
  });

  /// Los filtros de entrada: 12 meses y, por si se eligen fechas, desde hace
  /// tres meses hasta hoy (como el diseño).
  factory StatementFilters.initial(DateTime today) {
    final day = _day(today);
    return StatementFilters(
      customFrom: DateTime(day.year, day.month - 3, day.day),
      customTo: day,
    );
  }

  /// Grupos elegidos en los chips; vacio es «todos».
  final Set<TaxGroup> groups;

  /// Codigo de la lista completa del portal, o `null` para todos.
  final String? taxCode;

  /// Periodo elegido.
  final StatementPeriod period;

  /// «Desde» con [StatementPeriod.custom], o `null` si se borro.
  final DateTime? customFrom;

  /// «Hasta» con [StatementPeriod.custom], o `null` si se borro.
  final DateTime? customTo;

  /// Cuantos filtros hay puestos: la burbuja del boton de filtros.
  int get activeCount =>
      groups.length +
      (period == StatementPeriod.months12 ? 0 : 1) +
      (taxCode == null ? 0 : 1);

  /// El aviso de las fechas, o `null` si estan bien o no se usan.
  ///
  /// Son los tres avisos del diseño, que son los del portal.
  String? get dateError {
    if (period != StatementPeriod.custom) return null;
    final from = customFrom;
    final to = customTo;
    if (from == null || to == null) return 'Escribe las dos fechas.';
    if (to.isBefore(from)) return 'La fecha final va después de la inicial.';
    if (to.isAfter(DateTime(from.year + 1, from.month, from.day))) {
      return 'El intervalo máximo es de un año.';
    }
    return null;
  }

  /// Si las transacciones usan las fechas exactas.
  bool get usesCustomDates =>
      period == StatementPeriod.custom && dateError == null;

  /// La ventana que se consulta. Con fechas invalidas vuelve a los 12 meses,
  /// como el diseño, en vez de pedir algo que el backend rechaza.
  ({DateTime from, DateTime to}) window(DateTime today) {
    final day = _day(today);
    if (usesCustomDates) return (from: customFrom!, to: customTo!);
    final months = period.months ?? 12;
    return (from: DateTime(day.year, day.month - months, day.day), to: day);
  }

  /// Si una fila del grupo [group] y codigo [code] pasa el impuesto.
  bool matchesTax(TaxGroup group, String? code) =>
      (groups.isEmpty || groups.contains(group)) &&
      (taxCode == null || taxCode == code?.trim());

  /// Copia con cambios. [taxCode], [customFrom] y [customTo] se pueden
  /// borrar pasando `() => null`.
  StatementFilters copyWith({
    Set<TaxGroup>? groups,
    String? Function()? taxCode,
    StatementPeriod? period,
    DateTime? Function()? customFrom,
    DateTime? Function()? customTo,
  }) => StatementFilters(
    groups: groups ?? this.groups,
    taxCode: taxCode == null ? this.taxCode : taxCode(),
    period: period ?? this.period,
    customFrom: customFrom == null ? this.customFrom : customFrom(),
    customTo: customTo == null ? this.customTo : customTo(),
  );

  /// Los mismos filtros con el grupo [group] puesto o sacado.
  StatementFilters toggle(TaxGroup group) => copyWith(
    groups: groups.contains(group)
        ? ({...groups}..remove(group))
        : {...groups, group},
  );

  /// Sin impuesto y con 12 meses; las fechas exactas se conservan.
  StatementFilters cleared() => StatementFilters(
    customFrom: customFrom,
    customTo: customTo,
  );

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

/// Si [query] aparece en alguno de [fields], sin distinguir mayusculas ni
/// acentos: quien escribe en el telefono no los pone.
bool matchesStatementQuery(String query, Iterable<String?> fields) {
  final wanted = foldForSearch(query.trim());
  if (wanted.isEmpty) return true;
  return foldForSearch(fields.whereType<String>().join(' ')).contains(wanted);
}
