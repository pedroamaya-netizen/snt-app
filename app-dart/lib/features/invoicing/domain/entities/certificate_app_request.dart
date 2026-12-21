/// Mensaje cuando el QR no trae un id ni un RIF validos.
const invalidCertificateQrMessage =
    'El código QR no es válido. Vuelve a escanearlo en la web.';

/// En que punto esta una solicitud del certificado de facturacion pedida por
/// QR desde la web.
enum CertificateAppRequestStatus {
  /// La web mostro el QR y espera que la app cree la clave.
  waitingForApp,

  /// La app la confirmo: el ente certificador la revisa.
  inReview,

  /// El ente certificador la aprobo: el certificado esta activo.
  approved,

  /// El ente certificador la rechazo.
  rejected,

  /// Un estado que la app no conoce todavia.
  unknown,
}

/// Solicitud del certificado de facturacion que la web abre con un QR.
///
/// La web la crea y muestra el QR (`seniat://app/certificado?solicitud=<id>`);
/// la app la lee para mostrar a nombre de quien es, y la confirma cuando la
/// persona crea la clave y la protege con su biometria.
class CertificateAppRequest {
  /// Crea la solicitud.
  const CertificateAppRequest({
    required this.id,
    required this.taxId,
    required this.status,
    this.holderName,
    this.sentAt,
  });

  /// Id de la solicitud, el que trae el QR.
  final String id;

  /// RIF del titular del certificado, como lo da el servidor.
  final String taxId;

  /// Nombre del titular, si el servidor lo conoce.
  final String? holderName;

  /// En que punto esta.
  final CertificateAppRequestStatus status;

  /// Cuando la confirmo la app, o `null` si todavia no.
  final DateTime? sentAt;

  /// `true` mientras la web espera a que la app cree la clave.
  bool get isWaitingForApp =>
      status == CertificateAppRequestStatus.waitingForApp;
}
