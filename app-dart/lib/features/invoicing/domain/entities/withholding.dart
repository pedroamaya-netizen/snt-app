// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'dart:typed_data';

import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// El estado de retencion de un documento recibido por el agente
/// (`GET /api/v1/me/retenciones/documentos`).
class WithholdingDocumentState {
  /// Crea el estado.
  const WithholdingDocumentState({
    required this.documentId,
    required this.status,
    this.voucherId,
    this.voucherNumber,
  });

  /// Id del documento recibido (factura o nota).
  final String documentId;

  /// En que esta su retencion.
  final WithholdingStatus status;

  /// El comprobante, solo cuando [status] es `issued`.
  final String? voucherId;

  /// El numero del comprobante, solo cuando [status] es `issued`.
  final String? voucherNumber;

  @override
  bool operator ==(Object other) =>
      other is WithholdingDocumentState &&
      other.documentId == documentId &&
      other.status == status &&
      other.voucherId == voucherId &&
      other.voucherNumber == voucherNumber;

  @override
  int get hashCode => Object.hash(documentId, status, voucherId, voucherNumber);
}

/// Desde que lado se listan los comprobantes.
enum WithholdingRole {
  /// Los que emiti como agente de retencion.
  issued('EMITIDOS'),

  /// Los que me emitieron como proveedor.
  received('RECIBIDOS');

  const WithholdingRole(this.code);

  /// Valor del query `rol` del core.
  final String code;
}

/// El tipo del documento retenido, con el codigo del formato (`01`, `02`,
/// `03`) que usan el comprobante y el TXT de la forma 35.
enum WithholdingDocumentKind {
  /// Factura.
  invoice('01', 'Factura'),

  /// Nota de debito: el ajuste suma.
  debitNote('02', 'Nota de débito'),

  /// Nota de credito: el ajuste resta.
  creditNote('03', 'Nota de crédito');

  const WithholdingDocumentKind(this.code, this.label);

  /// Codigo del core (`tipoDocumento`).
  final String code;

  /// Texto para mostrar.
  final String label;

  /// El tipo de [code], o `null` si el core manda uno desconocido.
  static WithholdingDocumentKind? fromCode(String code) {
    for (final kind in values) {
      if (kind.code == code) return kind;
    }
    return null;
  }
}

/// Agente o proveedor del comprobante.
class WithholdingParty {
  /// Crea la parte.
  const WithholdingParty({required this.taxId, required this.name});

  /// RIF sin guiones, como lo manda el core.
  final String taxId;

  /// Razon social o nombre; puede venir vacio.
  final String name;

  @override
  bool operator ==(Object other) =>
      other is WithholdingParty && other.taxId == taxId && other.name == name;

  @override
  int get hashCode => Object.hash(taxId, name);
}

/// Una linea del comprobante: una alicuota con IVA del documento.
class WithholdingLine {
  /// Crea la linea.
  const WithholdingLine({
    required this.rateCode,
    required this.baseCents,
    required this.ratePercent,
    required this.taxCents,
    required this.withheldCents,
  });

  /// Alicuota del core: `G` (16 %), `R` (8 %) o `A` (31 %).
  final String rateCode;

  /// Base imponible, en centimos.
  final int baseCents;

  /// Porcentaje de la alicuota (`16.00`).
  final double ratePercent;

  /// Impuesto causado, en centimos.
  final int taxCents;

  /// IVA retenido, en centimos.
  final int withheldCents;

  @override
  bool operator ==(Object other) =>
      other is WithholdingLine &&
      other.rateCode == rateCode &&
      other.baseCents == baseCents &&
      other.ratePercent == ratePercent &&
      other.taxCents == taxCents &&
      other.withheldCents == withheldCents;

  @override
  int get hashCode =>
      Object.hash(rateCode, baseCents, ratePercent, taxCents, withheldCents);
}

/// Un comprobante de retencion de IVA, tal como lo emite el core
/// (`ComprobanteRetencionResponse`). Los montos van en positivo: en un
/// ajuste por nota, [documentKind] dice si resta o suma.
class WithholdingVoucher {
  /// Crea el comprobante.
  const WithholdingVoucher({
    required this.id,
    required this.number,
    required this.issuedAt,
    required this.agent,
    required this.supplier,
    required this.documentId,
    required this.documentKind,
    required this.documentNumber,
    required this.documentTotalCents,
    required this.exemptCents,
    required this.percentage,
    required this.lines,
    required this.taxTotalCents,
    required this.withheldTotalCents,
    this.deliveredAt,
    this.controlNumber,
    this.documentDate,
    this.affectedInvoice,
    this.affectedVoucher,
    this.fingerprint,
    this.signatureMethod,
    this.certificateSerial,
    this.voucherControlNumber,
    this.qrUrl,
    this.controlRangeFrom,
    this.controlRangeTo,
    this.controlAssignedAt,
    this.legends = const [],
  });

  /// Id del comprobante en el core.
  final String id;

  /// Numero `AAAAMM` + correlativo de 8 digitos.
  final String number;

  /// Fecha de emision.
  final DateTime issuedAt;

  /// Fecha de entrega al proveedor.
  final DateTime? deliveredAt;

  /// Quien retuvo.
  final WithholdingParty agent;

  /// A quien se le retuvo.
  final WithholdingParty supplier;

  /// Id del documento retenido.
  final String documentId;

  /// Tipo del documento retenido.
  final WithholdingDocumentKind documentKind;

  /// Numero del documento retenido.
  final String documentNumber;

  /// Numero de control del documento retenido.
  final String? controlNumber;

  /// Fecha del documento retenido.
  final DateTime? documentDate;

  /// En una nota: el numero de la factura que ajusta.
  final String? affectedInvoice;

  /// En una nota: el numero del comprobante de esa factura.
  final String? affectedVoucher;

  /// Total del documento (con IVA), en centimos.
  final int documentTotalCents;

  /// Monto exento del documento, en centimos.
  final int exemptCents;

  /// Porcentaje retenido: 75 o 100.
  final int percentage;

  /// Una linea por alicuota con IVA.
  final List<WithholdingLine> lines;

  /// Suma del impuesto de las lineas, en centimos.
  final int taxTotalCents;

  /// Suma de lo retenido, en centimos.
  final int withheldTotalCents;

  /// Huella del XML firmado.
  final String? fingerprint;

  /// Como autorizo la persona (`DISPOSITIVO` o `PIN`).
  final String? signatureMethod;

  /// Serie del certificado que firmo el XML.
  final String? certificateSerial;

  /// Numero de control propio del comprobante (misma serie que las
  /// facturas); `null` en los comprobantes viejos. No confundir con
  /// [controlNumber], que es el del documento retenido.
  final String? voucherControlNumber;

  /// URL de verificacion del comprobante para el QR; `null` sin QR.
  final String? qrUrl;

  /// Primer numero del bloque de control del agente (`rangoControl.desde`).
  final String? controlRangeFrom;

  /// Ultimo numero del bloque de control (`rangoControl.hasta`).
  final String? controlRangeTo;

  /// Cuando se asigno el bloque de control (`rangoControl.generadoEn`).
  final DateTime? controlAssignedAt;

  /// El pie que arma el core, en orden y tal cual (providencia, SENIAT,
  /// rango de control); vacio en los comprobantes viejos.
  final List<String> legends;

  /// Si es el ajuste de una nota sobre una factura ya retenida.
  bool get isAdjustment => documentKind != WithholdingDocumentKind.invoice;

  @override
  bool operator ==(Object other) =>
      other is WithholdingVoucher &&
      other.id == id &&
      other.number == number &&
      other.issuedAt == issuedAt &&
      other.percentage == percentage &&
      other.withheldTotalCents == withheldTotalCents &&
      other.documentId == documentId;

  @override
  int get hashCode =>
      Object.hash(id, number, issuedAt, percentage, withheldTotalCents);
}

/// Quincena del TXT de la forma 35.
enum Fortnight {
  /// Del 1 al 15.
  first(1, '1 al 15'),

  /// Del 16 al fin de mes.
  second(2, '16 al fin de mes');

  const Fortnight(this.value, this.label);

  /// Valor del query `quincena`.
  final int value;

  /// Texto para mostrar.
  final String label;
}

/// El TXT de la forma 35 tal como lo devuelve el core (Windows-1252).
class WithholdingTxtFile {
  /// Crea el archivo.
  const WithholdingTxtFile({required this.fileName, required this.bytes});

  /// Nombre del `Content-Disposition`, o uno armado en la app si no vino.
  final String fileName;

  /// Contenido sin tocar: no se decodifica para no perder el Windows-1252.
  final Uint8List bytes;
}
