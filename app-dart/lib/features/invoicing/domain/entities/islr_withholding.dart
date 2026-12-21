// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:seniat/features/invoicing/domain/entities/withholding.dart';

/// Un concepto del Decreto 1.808 sobre el que se puede retener ISLR, con los
/// porcentajes que el core permite para el.
class IslrConcept {
  /// Crea el concepto.
  const IslrConcept({
    required this.code,
    required this.description,
    required this.percentages,
  });

  /// El codigo del core (`053`, `055`, `071`...).
  final String code;

  /// El texto para mostrar.
  final String description;

  /// Los porcentajes de retencion permitidos para este concepto.
  final List<int> percentages;
}

/// El calculo del core para un concepto y un porcentaje:
/// `retenido = base × % − sustraendo`. La app solo lo muestra y lo firma.
class IslrCalculation {
  /// Crea el calculo.
  const IslrCalculation({
    required this.baseCents,
    required this.percentage,
    required this.grossCents,
    required this.subtrahendCents,
    required this.withheldCents,
  });

  /// La base sujeta a retencion (sin IVA), en centimos.
  final int baseCents;

  /// El porcentaje aplicado.
  final int percentage;

  /// La base por el porcentaje, antes del sustraendo.
  final int grossCents;

  /// El sustraendo (solo persona natural residente al 1 % o 3 %).
  final int subtrahendCents;

  /// Lo que se retiene.
  final int withheldCents;

  @override
  bool operator ==(Object other) =>
      other is IslrCalculation &&
      other.baseCents == baseCents &&
      other.percentage == percentage &&
      other.grossCents == grossCents &&
      other.subtrahendCents == subtrahendCents &&
      other.withheldCents == withheldCents;

  @override
  int get hashCode => Object.hash(
    baseCents,
    percentage,
    grossCents,
    subtrahendCents,
    withheldCents,
  );
}

/// El comprobante de retencion de ISLR ya emitido.
class IslrVoucher {
  /// Crea el comprobante.
  const IslrVoucher({
    required this.id,
    required this.number,
    required this.issuedAt,
    required this.conceptCode,
    required this.conceptDescription,
    required this.calculation,
    required this.beneficiary,
  });

  /// El id del core.
  final String id;

  /// El numero, `AAAAMM-000000`.
  final String number;

  /// Cuando se emitio.
  final DateTime issuedAt;

  /// El codigo del concepto retenido.
  final String conceptCode;

  /// El concepto, para mostrar.
  final String conceptDescription;

  /// Lo retenido.
  final IslrCalculation calculation;

  /// A quien se le retuvo.
  final WithholdingParty beneficiary;
}

/// En que esta la retencion de ISLR de un documento recibido.
enum IslrStatus {
  /// Se puede emitir el comprobante.
  pending,

  /// Ya tiene comprobante.
  issued,

  /// El core dice que este documento no lleva retencion de ISLR.
  notApplicable,
}

/// Lo que el core dice de la retencion de ISLR de un documento recibido:
/// el beneficiario, los conceptos que ofrece y, si ya se emitio, el
/// comprobante. La app no decide quien retiene ni cuanto.
class IslrWithholdingState {
  /// Crea el estado.
  const IslrWithholdingState({
    required this.documentId,
    required this.status,
    required this.beneficiary,
    this.documentNumber,
    this.concepts = const [],
    this.voucher,
    this.reason,
    this.justIssued = false,
  });

  /// El documento recibido.
  final String documentId;

  /// En que esta.
  final IslrStatus status;

  /// El proveedor al que se le retiene.
  final WithholdingParty beneficiary;

  /// El numero de la factura recibida, para el subtitulo.
  final String? documentNumber;

  /// Los conceptos que ofrece el core.
  final List<IslrConcept> concepts;

  /// El comprobante, si [status] es [IslrStatus.issued].
  final IslrVoucher? voucher;

  /// Por que no aplica (texto del core), si no aplica.
  final String? reason;

  /// Si se acaba de emitir en esta pantalla.
  final bool justIssued;

  /// Un estado con el [voucher] recien emitido.
  IslrWithholdingState issued(IslrVoucher voucher) => IslrWithholdingState(
    documentId: documentId,
    status: IslrStatus.issued,
    beneficiary: beneficiary,
    documentNumber: documentNumber,
    concepts: concepts,
    voucher: voucher,
    justIssued: true,
  );
}
