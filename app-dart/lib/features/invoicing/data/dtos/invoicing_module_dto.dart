import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';

DateTime? _dateOrNull(Object? value) =>
    value is String ? DateTime.parse(value) : null;

/// DTO del modulo de facturacion (`GET .../modulo-facturacion`).
class InvoicingModuleDto {
  /// Crea el DTO con el JSON ya leido.
  const InvoicingModuleDto._(this._json);

  /// Envuelve el JSON. Si falta `rif` o `certificado.estado`, [toEntity]
  /// lanza `TypeError`.
  factory InvoicingModuleDto.fromJson(Map<String, dynamic> json) =>
      InvoicingModuleDto._(json);

  final Map<String, dynamic> _json;

  /// Pasa al modelo de negocio. Las acciones desconocidas se descartan.
  InvoicingModule toEntity() {
    final cert = _json['certificado']! as Map<String, dynamic>;
    final acciones = _json['accionesDisponibles'];
    final solicitud = _json['solicitud'];
    CertificateStatus? stateOrNull(Object? code) =>
        code is String ? CertificateStatus.fromCode(code) : null;
    return InvoicingModule(
      taxId: _json['rif']! as String,
      certificateStatus: CertificateStatus.fromCode(cert['estado']! as String),
      certificateSerial: cert['serie'] is String
          ? cert['serie'] as String
          : null,
      certificateValidUntil: _dateOrNull(cert['validoHasta']),
      lockedUntil: _dateOrNull(cert['bloqueadoHasta']),
      serverCertificateStatus: stateOrNull(cert['estadoServidor']),
      deviceCertificateStatus: stateOrNull(cert['estadoDispositivo']),
      actions: {
        if (acciones is List<dynamic>)
          for (final code in acciones)
            if (code is String) ?InvoicingAction.fromCode(code),
      },
      hasLogo: _json['tieneLogo'] is bool ? _json['tieneLogo'] as bool : null,
      vatCondition: IssuerVatCondition.fromCode(
        _json['condicionIva'] is String
            ? _json['condicionIva'] as String
            : null,
      ),
      special: _json['especial'] is bool ? _json['especial'] as bool : null,
      pendingRequestId: solicitud is Map<String, dynamic>
          ? (solicitud['id'] is String ? solicitud['id'] as String : null)
          : null,
    );
  }
}
