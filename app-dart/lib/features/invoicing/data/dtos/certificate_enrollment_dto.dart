import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';

/// `CertificadoResponse` del core-facturador, como lo devuelve el alta
/// (`POST /api/invoicing/certificate/requests`, 202) y `GET
/// /api/invoicing/certificate`. Ver `docs/GUIA_INTEGRACION_MOVIL.md` del core.
class CertificateEnrollmentDto {
  /// Crea el DTO.
  const CertificateEnrollmentDto({
    required this.rif,
    required this.estado,
    this.titular,
    this.customerId,
    this.dispositivo,
    this.revision,
  });

  /// Lee el JSON del core. Lanza [FormatException] si falta lo minimo.
  factory CertificateEnrollmentDto.fromJson(Map<String, dynamic> json) {
    final rif = json['rif'];
    final estado = json['estado'];
    if (rif is! String || estado is! String) {
      throw const FormatException('Respuesta del certificado incompleta.');
    }
    String? text(Object? value) =>
        value is String && value.isNotEmpty ? value : null;
    return CertificateEnrollmentDto(
      rif: rif,
      estado: estado,
      titular: text(json['titular']),
      customerId: text(json['customerId']),
      revision: json['revision'],
      dispositivo: json['dispositivo'] is Map<String, dynamic>
          ? DeviceCertificateDto.fromJson(
              json['dispositivo'] as Map<String, dynamic>,
            )
          : null,
    );
  }

  /// `rif`, sin guiones.
  final String rif;

  /// `estado`: `EN_TRAMITE`, `ACTIVO`, `RECHAZADO`, `VENCIDO`, `REVOCADO`.
  final String estado;

  /// `titular`, del padron.
  final String? titular;

  /// `customerId`: id del registro en Apacuana, mientras esta en tramite.
  final String? customerId;

  /// `dispositivo`: el certificado del telefono, `null` si la solicitud no
  /// llevo `csrDispositivo`.
  final DeviceCertificateDto? dispositivo;

  /// `revision`: lo que falta o pidio el ente certificador (JSON crudo).
  final Object? revision;

  /// La entity del dominio.
  CertificateEnrollment toEntity() => CertificateEnrollment(
    taxId: rif,
    holderName: titular,
    customerId: customerId,
    status: _status(estado),
    device: dispositivo?.toEntity(),
    review: reviewFromJson(revision),
  );
}

/// `revision` de `CertificadoResponse` (y de su `dispositivo`).
RegistryReview? reviewFromJson(Object? json) {
  if (json is! Map<String, dynamic>) return null;
  final notas = json['observaciones'];
  return RegistryReview(
    liveness: RegistryLiveness.fromCode(json['feDeVida'] as String?),
    dataRequested: json['datosSolicitados'] == true,
    notes: [
      if (notas is List)
        for (final n in notas)
          if (n is Map<String, dynamic>)
            ReviewNote(
              name: (n['nombre'] as String?) ?? '',
              isDocument: n['tipo'] == 'DOCUMENTO',
              comment:
                  n['comentario'] is String &&
                      (n['comentario'] as String).isNotEmpty
                  ? n['comentario'] as String
                  : null,
            ),
    ],
    revocationRequested: json['revocacionSolicitada'] == true,
  );
}

CertificateEnrollmentStatus _status(String estado) => switch (estado) {
  'EN_TRAMITE' => CertificateEnrollmentStatus.inProcess,
  'ACTIVO' => CertificateEnrollmentStatus.active,
  'RECHAZADO' => CertificateEnrollmentStatus.rejected,
  _ => CertificateEnrollmentStatus.other,
};

/// `dispositivo` de `CertificadoResponse`: el certificado del telefono.
class DeviceCertificateDto {
  /// Crea el DTO.
  const DeviceCertificateDto({
    required this.estado,
    this.customerId,
    this.serie,
    this.validoDesde,
    this.validoHasta,
    this.huellaCertificado,
    this.certificadoPem,
    this.revision,
  });

  /// Lee el JSON. Un `estado` ausente lo trata como desconocido.
  factory DeviceCertificateDto.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) =>
        value is String && value.isNotEmpty ? value : null;
    return DeviceCertificateDto(
      estado: text(json['estado']) ?? '',
      customerId: text(json['customerId']),
      serie: text(json['serie']),
      validoDesde: text(json['validoDesde']),
      validoHasta: text(json['validoHasta']),
      huellaCertificado: text(json['huellaCertificado']),
      certificadoPem: text(json['certificadoPem']),
      revision: json['revision'],
    );
  }

  /// `estado`.
  final String estado;

  /// `customerId`.
  final String? customerId;

  /// `serie`.
  final String? serie;

  /// `validoDesde`, ISO 8601.
  final String? validoDesde;

  /// `validoHasta`, ISO 8601.
  final String? validoHasta;

  /// `huellaCertificado`.
  final String? huellaCertificado;

  /// `certificadoPem`.
  final String? certificadoPem;

  /// `revision`: lo que falta o pidio el ente certificador (JSON crudo).
  final Object? revision;

  /// La entity del dominio.
  DeviceCertificate toEntity() => DeviceCertificate(
    status: _status(estado),
    customerId: customerId,
    serial: serie,
    validFrom: validoDesde == null ? null : DateTime.tryParse(validoDesde!),
    validUntil: validoHasta == null ? null : DateTime.tryParse(validoHasta!),
    fingerprint: huellaCertificado,
    pem: certificadoPem,
    review: reviewFromJson(revision),
  );
}
