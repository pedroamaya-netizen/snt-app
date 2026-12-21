import 'package:seniat/core/tax_account/tax_group.dart';

/// Un movimiento de la vista Transacciones: una fila de
/// `GET /api/estado-cuenta/transacciones`.
///
/// Son las 9 columnas de la tabla del portal. La app las reparte: el titulo,
/// el tipo, la fecha y el monto en la fila; el resto en el detalle.
final class AccountTransaction {
  /// Crea el movimiento.
  const AccountTransaction({
    required this.id,
    required this.title,
    required this.group,
    required this.taxLabel,
    this.taxCode,
    this.documentType,
    this.documentNumber,
    this.concept,
    this.period,
    this.date,
    this.amount,
    this.origin,
  });

  /// Identificador estable dentro de la lista.
  final String id;

  /// Que es, con el impuesto y el periodo («IVA de marzo 2025»).
  final String title;

  /// Grupo de impuesto, para los chips.
  final TaxGroup group;

  /// Codigo de impuesto del backend ("30"), para la lista del portal.
  final String? taxCode;

  /// Impuesto legible («IVA», «ISLR estimada»).
  final String taxLabel;

  /// Tipo de documento («Declaración»).
  final String? documentType;

  /// Numero de documento.
  final String? documentNumber;

  /// Concepto contable («Total A Pagar Iva»).
  final String? concept;

  /// Periodo `MM/YYYY`, tal como lo muestra el portal.
  final String? period;

  /// Fecha de operacion, o `null` si el backend no la trae.
  final DateTime? date;

  /// Monto en bolivares; negativo es un saldo a favor.
  final num? amount;

  /// Canal de origen («Internet»).
  final String? origin;
}

/// Un compromiso de la vista Compromisos: una fila de `GET /api/compromisos`.
final class PaymentCommitment {
  /// Crea el compromiso.
  const PaymentCommitment({
    required this.id,
    required this.title,
    required this.group,
    required this.taxLabel,
    this.commitmentId,
    this.taxCode,
    this.documentType,
    this.originDocument,
    this.concept,
    this.period,
    this.dueDate,
    this.amount,
    this.origin,
  });

  /// Identificador estable dentro de la lista.
  final String id;

  /// Que es («IVA de octubre 2026»).
  final String title;

  /// Grupo de impuesto, para los chips.
  final TaxGroup group;

  /// `idCompromiso` del backend: lo pide «Pagar por internet». Sin el, no
  /// se ofrece.
  final int? commitmentId;

  /// Codigo de impuesto del backend.
  final String? taxCode;

  /// Impuesto legible.
  final String taxLabel;

  /// Tipo de documento.
  final String? documentType;

  /// Documento de origen (`nroDocumento`).
  final String? originDocument;

  /// Concepto contable.
  final String? concept;

  /// Periodo `MM/YYYY`.
  final String? period;

  /// Vencimiento, o `null` si el backend no lo trae.
  final DateTime? dueDate;

  /// Monto en bolivares.
  final num? amount;

  /// Canal de origen.
  final String? origin;
}

/// Un pago de la vista No conciliados (solo empresa): el banco lo registro y
/// todavia no se asocia a su declaracion.
///
/// Desde T6 el backend trae el banco; la referencia del pago es su numero
/// de documento.
final class UnreconciledPayment {
  /// Crea el pago.
  const UnreconciledPayment({
    required this.id,
    required this.title,
    required this.group,
    required this.taxLabel,
    this.taxCode,
    this.period,
    this.paymentDate,
    this.documentNumber,
    this.bank,
    this.amount,
  });

  /// Identificador estable dentro de la lista.
  final String id;

  /// Que es («Retenciones de IVA de junio 2026»).
  final String title;

  /// Grupo de impuesto, para los chips.
  final TaxGroup group;

  /// Codigo de impuesto del backend.
  final String? taxCode;

  /// Impuesto legible.
  final String taxLabel;

  /// Periodo `MM/YYYY`.
  final String? period;

  /// Cuando el banco lo recaudo.
  final DateTime? paymentDate;

  /// Referencia del pago (`nroDocumento`).
  final String? documentNumber;

  /// Banco del pago, legible («Banco Nacional de Credito C.A.»), o `null`
  /// si el pago no tiene banco.
  final String? bank;

  /// Monto en bolivares.
  final num? amount;
}

/// Un banco donde se paga por internet.
final class CollectingBank {
  /// Crea el banco.
  const CollectingBank({required this.name, required this.site});

  /// Nombre del banco («Bancamiga»).
  final String name;

  /// Su pagina, siempre `https`. Es el inicio del banco, no la banca en
  /// linea con la planilla: la persona entra y paga con el numero de
  /// planilla.
  final Uri site;
}

/// La planilla de un compromiso para pagarla por internet: lo que el banco
/// pide y donde pagarla.
final class PaymentSlip {
  /// Crea la planilla.
  const PaymentSlip({
    required this.banks,
    this.slipNumber,
    this.amount,
    this.dueDate,
  });

  /// Numero de planilla, el dato que se escribe en el banco.
  final String? slipNumber;

  /// Monto en bolivares.
  final num? amount;

  /// Vencimiento.
  final DateTime? dueDate;

  /// Bancos recaudadores, en el orden del portal.
  final List<CollectingBank> banks;
}

/// Un impuesto de la lista completa del portal (filtro de la empresa).
final class TaxCatalogEntry {
  /// Crea el impuesto.
  const TaxCatalogEntry({required this.code, required this.label});

  /// Codigo del backend ("30").
  final String code;

  /// Como se muestra («30-Impuesto al valor agregado»).
  final String label;
}
