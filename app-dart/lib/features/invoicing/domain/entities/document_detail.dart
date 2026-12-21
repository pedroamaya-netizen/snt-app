// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// El detalle de un documento tal como lo ve la cuenta de facturacion activa:
/// el documento y lo que depende de quien lo mira.
///
/// Es de solo lectura. Se escribe a mano, sin freezed, para mantener el mismo
/// estilo que [FiscalDocument].
class DocumentDetail {
  /// Crea el detalle.
  const DocumentDetail({
    required this.document,
    required this.received,
    required this.accountName,
    this.withholding,
    this.withholdingVoucherId,
    this.withholdingVoucherNumber,
  });

  /// El documento completo.
  final FiscalDocument document;

  /// Si la cuenta activa es el receptor: el emisor es otro RIF.
  final bool received;

  /// Nombre de la cuenta activa, para el encabezado. Vacio si no se conoce.
  final String accountName;

  /// Estado de la retencion del IVA de un documento recibido, visto como
  /// agente de retencion; `null` si no es recibido, si la cuenta no es
  /// agente o si el facturador no lo pudo decir (la retencion es
  /// secundaria).
  final WithholdingStatus? withholding;

  /// El comprobante de retencion del documento: el que emiti como agente
  /// (recibido) o el que me emitio el cliente (emitido). `null` sin
  /// comprobante o si no se pudo consultar.
  final String? withholdingVoucherId;

  /// El numero de ese comprobante.
  final String? withholdingVoucherNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentDetail &&
          other.document == document &&
          other.received == received &&
          other.accountName == accountName &&
          other.withholding == withholding &&
          other.withholdingVoucherId == withholdingVoucherId &&
          other.withholdingVoucherNumber == withholdingVoucherNumber;

  @override
  int get hashCode => Object.hash(
    document,
    received,
    accountName,
    withholding,
    withholdingVoucherId,
    withholdingVoucherNumber,
  );
}
