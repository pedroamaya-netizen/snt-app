import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// Mapeo de las respuestas de `/api/v1/me/retenciones` del core-facturador
/// (`EstadoRetencionResponse` y `ComprobanteRetencionResponse`) a las
/// entidades. Se escribe a mano: las listas no van con freezed 3.2.5.
abstract final class WithholdingDto {
  /// `GET /retenciones/documentos`. Un estado desconocido se descarta.
  static List<WithholdingDocumentState> states(List<dynamic> json) => [
    for (final item in json) ?_state(item as Map<String, dynamic>),
  ];

  static WithholdingDocumentState? _state(Map<String, dynamic> json) {
    final status = WithholdingStatus.fromCode(json['estado']! as String);
    if (status == null) return null;
    return WithholdingDocumentState(
      documentId: json['documentoId']! as String,
      status: status,
      voucherId: json['comprobanteId'] as String?,
      voucherNumber: json['numeroComprobante'] as String?,
    );
  }

  /// Un comprobante. Un `tipoDocumento` desconocido es un
  /// `FormatException`: sin el tipo no se sabe si el ajuste suma o resta.
  static WithholdingVoucher voucher(Map<String, dynamic> json) {
    final kindCode = json['tipoDocumento']! as String;
    final kind =
        WithholdingDocumentKind.fromCode(kindCode) ??
        (throw FormatException('tipoDocumento desconocido: $kindCode'));
    // Desde el 14/12 el core manda el numero de control propio, el QR, el
    // bloque de control y el pie; los comprobantes viejos no los traen.
    final range = json['rangoControl'];
    final legends = json['leyendas'];
    return WithholdingVoucher(
      id: json['id']! as String,
      number: json['numero']! as String,
      issuedAt: DateTime.parse(json['fechaEmision']! as String),
      deliveredAt: _date(json['fechaEntrega']),
      agent: _party(json['agente']! as Map<String, dynamic>),
      supplier: _party(json['proveedor']! as Map<String, dynamic>),
      documentId: json['documentoId']! as String,
      documentKind: kind,
      documentNumber: json['numeroDocumento']! as String,
      controlNumber: json['numeroControl'] as String?,
      documentDate: _date(json['fechaDocumento']),
      affectedInvoice: json['facturaAfectada'] as String?,
      affectedVoucher: json['comprobanteAfectado'] as String?,
      documentTotalCents: centsOf(json['totalDocumento']),
      exemptCents: _centsOrZero(json['montoExento']),
      percentage: (json['porcentaje']! as num).toInt(),
      lines: [
        for (final line in json['lineas']! as List<dynamic>)
          _line(line as Map<String, dynamic>),
      ],
      taxTotalCents: centsOf(json['impuestoTotal']),
      withheldTotalCents: centsOf(json['retenidoTotal']),
      fingerprint: json['huella'] as String?,
      signatureMethod: json['metodoFirma'] as String?,
      certificateSerial: json['serieCertificado'] as String?,
      voucherControlNumber: json['numeroControlComprobante'] as String?,
      qrUrl: json['qrUrl'] as String?,
      controlRangeFrom: range is Map<String, dynamic>
          ? range['desde'] as String?
          : null,
      controlRangeTo: range is Map<String, dynamic>
          ? range['hasta'] as String?
          : null,
      controlAssignedAt: range is Map<String, dynamic>
          ? _date(range['generadoEn'])
          : null,
      legends: legends is List<dynamic>
          ? [
              for (final legend in legends)
                if (legend is String && legend.trim().isNotEmpty) legend,
            ]
          : const [],
    );
  }

  /// Una lista de comprobantes (`GET /retenciones?rol=`).
  static List<WithholdingVoucher> vouchers(List<dynamic> json) => [
    for (final item in json) voucher(item as Map<String, dynamic>),
  ];

  static WithholdingParty _party(Map<String, dynamic> json) => WithholdingParty(
    taxId: json['rif']! as String,
    name: json['nombre'] as String? ?? '',
  );

  static WithholdingLine _line(Map<String, dynamic> json) => WithholdingLine(
    rateCode: json['alicuota']! as String,
    baseCents: centsOf(json['baseImponible']),
    ratePercent: (json['porcentajeAlicuota']! as num).toDouble(),
    taxCents: centsOf(json['impuesto']),
    withheldCents: centsOf(json['retenido']),
  );

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  static int _centsOrZero(Object? value) => value == null ? 0 : centsOf(value);
}
