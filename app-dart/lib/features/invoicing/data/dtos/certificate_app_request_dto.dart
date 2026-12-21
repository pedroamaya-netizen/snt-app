import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';

/// Solicitud del certificado por QR tal como la devuelve el facturador
/// (`GET /api/v1/certificados/solicitudes-app/{id}`). Hoy solo existe en el
/// mock local del prototipo web: el core real no tiene el enlace web -> app.
class CertificateAppRequestDto {
  /// Crea el DTO.
  const CertificateAppRequestDto({
    required this.id,
    required this.rif,
    required this.estado,
    this.titular,
    this.enviadaEl,
  });

  /// Lee el JSON del facturador. Lanza [FormatException] si falta lo minimo.
  factory CertificateAppRequestDto.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final rif = json['rif'];
    final estado = json['estado'];
    if (id is! String || rif is! String || estado is! String) {
      throw const FormatException('Solicitud del certificado incompleta.');
    }
    final titular = json['titular'];
    final enviadaEl = json['enviadaEl'];
    return CertificateAppRequestDto(
      id: id,
      rif: rif,
      estado: estado,
      titular: titular is String && titular.isNotEmpty ? titular : null,
      enviadaEl: enviadaEl is String ? enviadaEl : null,
    );
  }

  /// `id`.
  final String id;

  /// `rif`, con guiones o sin ellos.
  final String rif;

  /// `estado`: `ESPERANDO_APP`, `EN_REVISION`, `APROBADA` o `RECHAZADA`.
  final String estado;

  /// `titular`, solo en el `GET`.
  final String? titular;

  /// `enviadaEl`, ISO 8601 con desfase de Caracas.
  final String? enviadaEl;

  /// La entity del dominio.
  CertificateAppRequest toEntity() => CertificateAppRequest(
    id: id,
    taxId: rif,
    holderName: titular,
    status: switch (estado) {
      'ESPERANDO_APP' => CertificateAppRequestStatus.waitingForApp,
      'EN_REVISION' => CertificateAppRequestStatus.inReview,
      'APROBADA' => CertificateAppRequestStatus.approved,
      'RECHAZADA' => CertificateAppRequestStatus.rejected,
      _ => CertificateAppRequestStatus.unknown,
    },
    sentAt: enviadaEl == null ? null : DateTime.tryParse(enviadaEl!),
  );
}
