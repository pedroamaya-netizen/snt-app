import 'package:flutter/foundation.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

/// La Cartelera fiscal: lo que hay que pagar y lo que ya se pago.
///
/// Escrita a mano y no con freezed: tiene listas, y freezed 3.2.5 genera
/// codigo que no compila con campos de coleccion (CLAUDE.md, seccion 7).
///
/// Ventana fija del servicio: [due] es lo que vence en los proximos 30 dias o
/// vencio en los ultimos 30, y [paid], lo pagado en los ultimos 30. Cada una
/// trae hasta 10, sin paginas.
@immutable
class TaxBillboard {
  /// Crea la cartelera.
  const TaxBillboard({
    required this.due,
    required this.paid,
    this.coveredUntil,
    this.coveredUntilLabel,
  });

  /// Obligaciones sin pagar, vencidas primero y despues por vencimiento.
  final List<TaxObligation> due;

  /// Pagos y declaraciones pagadas, del mas reciente al mas viejo.
  final List<PaidObligation> paid;

  /// Hasta que dia tiene fechas el calendario oficial. `null` si no tiene
  /// ninguna en los proximos 12 meses: la cartelera puede no mostrar todo.
  final CalendarDay? coveredUntil;

  /// [coveredUntil] ya formateado ("15/01/2027"), o `null`.
  final String? coveredUntilLabel;

  /// `true` si el calendario oficial no llega a cubrir la ventana de 30 dias
  /// desde [today]: una obligacion que falta en [due] puede existir igual.
  bool isIncompleteFrom(CalendarDay today) {
    final covered = coveredUntil;
    if (covered == null) return true;
    final windowEnd = CalendarDay.of(
      DateTime(today.year, today.month, today.day + 30),
    );
    return covered.compareTo(windowEnd) < 0;
  }
}

/// Un pago, o una declaracion pagada, de la Cartelera.
@immutable
class PaidObligation {
  /// Crea el pago.
  const PaidObligation({
    required this.title,
    required this.date,
    required this.isDeclaration,
    this.amount,
  });

  /// "IVA — Período septiembre 2026".
  final String title;

  /// Fecha del pago o de la declaracion, ya formateada ("30/10/2026").
  final String date;

  /// `true` si es una declaracion pagada y no un pago: es un hecho sin monto
  /// ni porcion, y la app no le inventa uno.
  final bool isDeclaration;

  /// Monto pagado ya formateado ("Bs. 840,75"). Siempre `null` en una
  /// declaracion.
  final String? amount;

  /// "Pagado el 30/10/2026, Bs. 840,75" o "Declarada y pagada el
  /// 14/10/2026".
  String get summary => switch ((isDeclaration, amount)) {
    (true, _) => 'Declarada y pagada el $date',
    (false, final String amount) => 'Pagado el $date, $amount',
    (false, null) => 'Pagado el $date',
  };

  @override
  bool operator ==(Object other) =>
      other is PaidObligation &&
      other.title == title &&
      other.date == date &&
      other.isDeclaration == isDeclaration &&
      other.amount == amount;

  @override
  int get hashCode => Object.hash(title, date, isDeclaration, amount);
}
