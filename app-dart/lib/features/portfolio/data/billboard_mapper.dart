import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/tax_account/billboard_dtos.dart';
import 'package:seniat/core/tax_account/obligation_naming.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';

/// `GET /api/obligaciones/cartelera` como la Cartelera de la pestaña.
///
/// Conserva el orden del backend en las dos listas: ya llegan ordenadas, y la
/// guia pide no reordenarlas.
extension BillboardMapping on TaxBillboardDto {
  /// Cartelera de dominio. Un elemento sin fecha legible se descarta: sin
  /// ella no se puede decir cuando vence ni cuando se pago, y el backend
  /// siempre la manda.
  TaxBillboard toBillboard() => TaxBillboard(
    coveredUntil: switch (parseIsoDate(cubiertoHasta)) {
      final date? => CalendarDay.of(date),
      null => null,
    },
    coveredUntilLabel: formatIsoDate(cubiertoHasta),
    due: [for (final item in porPagar) ?item.toObligation()],
    paid: [for (final item in pagadas) ?item.toPaid()],
  );
}

/// Mapeo de una obligacion sin pagar.
extension BillboardDueMapping on BillboardDueDto {
  /// Id estable en la app: el `id` del servicio (`OBLIGACION-28-202611-2`)
  /// desde el 2026-11-15. Sin el (la primera version no lo mandaba), uno
  /// armado con impuesto, periodo, porcion y vencimiento, que no se repiten
  /// dentro de la cartelera.
  String get routeId => switch (id?.trim()) {
    final id? when id.isNotEmpty => id,
    _ => [
      'cartelera',
      impuesto ?? 'x',
      periodo ?? 'x',
      porcion ?? 'x',
      fechaVencimiento ?? 'x',
    ].join('-'),
  };

  /// Obligacion que representa, o `null` sin fecha de vencimiento.
  ///
  /// Una `VENCIDA` es [ObligationStatus.overdue] y va en rojo, aunque el
  /// backend no le de prioridad. Una `PROXIMA` toma la suya: `ALTA` en rojo,
  /// `MEDIA` en ambar y `BAJA` en azul, como en el Calendario.
  TaxObligation? toObligation() {
    final due = parseIsoDate(fechaVencimiento);
    if (due == null) return null;
    final overdue = estado == 'VENCIDA' || (diasRestantes ?? 0) < 0;
    return TaxObligation(
      id: routeId,
      kind: _kindOf(TaxGroup.of(impuesto)),
      title: obligationDisplayTitle(
        impuesto: impuesto,
        nombre: nombre,
        periodo: periodo,
      ),
      description: _description(),
      priority: switch (prioridad) {
        _ when overdue => ObligationPriority.high,
        'ALTA' => ObligationPriority.high,
        'MEDIA' => ObligationPriority.medium,
        _ => ObligationPriority.low,
      },
      status: overdue ? ObligationStatus.overdue : ObligationStatus.pending,
      deadline: formatIsoDate(fechaVencimiento),
      dueDate: CalendarDay.of(due),
      daysLeft: diasRestantes,
      amount: switch (montoEstimado) {
        final amount? => formatBolivaresAmount(amount),
        null => null,
      },
      // Es lo que falta pagar de una declaracion ya presentada, no un
      // calculo de la app.
      isAmountEstimate: false,
    );
  }

  /// "Declaración y pago del IVA de octubre 2026." La porcion se nombra
  /// solo si no es la primera, como en el Calendario.
  String _description() {
    final portion = porcion;
    final short = obligationShortTitle(
      impuesto: impuesto,
      nombre: nombre,
      periodo: periodo,
    );
    final base = montoEstimado == null
        ? 'Declaración y pago del $short.'
        : 'Pago del $short, ya declarado.';
    return portion != null && portion > 1 ? '$base Porción $portion.' : base;
  }
}

/// Mapeo de un pago o una declaracion pagada.
extension BillboardPaidMapping on BillboardPaidDto {
  /// Pago que representa, o `null` sin fecha.
  PaidObligation? toPaid() {
    final date = formatIsoDate(fecha);
    if (date == null) return null;
    final isDeclaration = origen == 'DECLARACION';
    return PaidObligation(
      title: obligationDisplayTitle(
        impuesto: impuesto,
        nombre: nombre,
        periodo: periodo,
      ),
      date: date,
      isDeclaration: isDeclaration,
      // Una declaracion no lleva monto aunque el backend mandara uno: la
      // guia dice que la interfaz no debe mostrarlo.
      amount: switch (monto) {
        final amount? when !isDeclaration => formatBolivaresAmount(amount),
        _ => null,
      },
    );
  }
}

/// El error de la cartelera listo para mostrar.
///
/// Se muestra el `message` del servicio tal cual, en «usted», como pide la
/// guia (decision de Ezequiel, 2026-11-15, que deshizo los textos propios en
/// «tú» de ese mismo dia). Solo se completa lo que el servicio no dice:
///
/// - el 403 del gateway (por scope) llega en `problem+json`, sin `message` ni
///   `code`, y el mapeo general diria «Tu sesión expiró»;
/// - el 504 del gateway no tiene cuerpo documentado;
/// - un 5xx del servicio trae su texto en `serverMessage` (el general lo
///   guarda aparte para no mostrar textos tecnicos; el `INTERNAL_ERROR` de
///   tax-account-service nunca trae detalle).
///
/// Se conserva el tipo de [failure]: la pantalla decide con el si ofrece
/// «Reintentar».
Failure billboardFailure(Failure failure) => switch (failure) {
  UnauthorizedFailure(code: null) => UnauthorizedFailure(
    message: forbiddenBillboardMessage,
    cause: failure,
  ),
  ServerFailure(statusCode: 504) => ServerFailure(
    statusCode: 504,
    message: billboardTimeoutMessage,
    cause: failure,
  ),
  ServerFailure(:final statusCode, :final serverMessage?, :final code) =>
    ServerFailure(
      statusCode: statusCode,
      message: serverMessage,
      serverMessage: serverMessage,
      code: code,
      cause: failure,
    ),
  _ => failure,
};

/// 403 sin texto del servicio: el token no tiene `compromisos:read`.
const forbiddenBillboardMessage =
    'Tu cuenta no tiene permiso para consultar la cartelera.';

/// 504 del gateway: el servicio no respondio en 15 s.
const billboardTimeoutMessage =
    'La consulta tardó demasiado. Intenta de nuevo en un momento.';

ObligationKind _kindOf(TaxGroup group) => switch (group) {
  TaxGroup.vat => ObligationKind.vat,
  TaxGroup.incomeTax => ObligationKind.incomeTax,
  TaxGroup.withholding => ObligationKind.withholding,
  TaxGroup.igtf || TaxGroup.other => ObligationKind.otherTax,
};
