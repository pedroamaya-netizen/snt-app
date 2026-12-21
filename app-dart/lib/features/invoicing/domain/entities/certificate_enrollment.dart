/// Estado del certificado de facturacion en el core.
enum CertificateEnrollmentStatus {
  /// `EN_TRAMITE`: registrado en Apacuana, esperando la fe de vida o la
  /// revision.
  inProcess,

  /// `ACTIVO`.
  active,

  /// `RECHAZADO` por Apacuana.
  rejected,

  /// Cualquier otro (`VENCIDO`, `REVOCADO` o uno nuevo).
  other,
}

/// Cual de los dos registros de un alta: cada uno tiene su `customerId` en
/// el ente certificador y su propia fe de vida.
enum RegistryUse {
  /// El certificado de facturacion (servidor, firma el XML).
  server('SERVIDOR'),

  /// El certificado del telefono (firma la proforma).
  device('DISPOSITIVO');

  const RegistryUse(this.code);

  /// Codigo que usa el facturador.
  final String code;
}

/// La fe de vida de un registro segun el core.
enum RegistryLiveness {
  /// Todavia no se tomo.
  pending,

  /// La app la termino; falta la revision del ente certificador.
  sent,

  /// El ente certificador la valido.
  validated,

  /// El ente certificador la rechazo: hay que tomarla otra vez.
  rejected,

  /// El registro no lleva fe de vida (facturacion electronica).
  notRequired,

  /// Un valor que esta version no conoce.
  unknown;

  /// El estado del codigo del core (`PENDIENTE`, `ENVIADA`...).
  static RegistryLiveness fromCode(String? code) => switch (code) {
    'PENDIENTE' => pending,
    'ENVIADA' => sent,
    'VALIDADA' => validated,
    'RECHAZADA' => rejected,
    'NO_REQUERIDA' => notRequired,
    _ => unknown,
  };
}

/// Algo que el ente certificador pidio corregir.
class ReviewNote {
  /// Crea la observacion.
  const ReviewNote({
    required this.name,
    required this.isDocument,
    this.comment,
  });

  /// Que es: «Documento de identidad», «Fecha de nacimiento».
  final String name;

  /// `true` si es un documento (se corrige enviandolo otra vez); `false` si
  /// es un dato del padron (se actualiza en el SENIAT).
  final bool isDocument;

  /// Lo que escribio el operador, si escribio algo.
  final String? comment;
}

/// Lo que falta o pidio el ente certificador sobre un registro.
class RegistryReview {
  /// Crea la revision.
  const RegistryReview({
    required this.liveness,
    this.dataRequested = false,
    this.notes = const [],
    this.revocationRequested = false,
  });

  /// La fe de vida del registro.
  final RegistryLiveness liveness;

  /// El operador pidio corregir datos o documentos.
  final bool dataRequested;

  /// Lo que pidio corregir.
  final List<ReviewNote> notes;

  /// Se pidio la revocacion y el ente certificador no la confirma todavia.
  final bool revocationRequested;

  /// Si hay que abrir (o repetir) la fe de vida de este registro.
  bool get needsLiveness =>
      liveness == RegistryLiveness.pending ||
      liveness == RegistryLiveness.rejected;
}

/// El certificado del telefono: el que se emite sobre la llave que nacio en
/// el telefono (`dispositivo` del core). Solo existe si la solicitud llevo CSR.
class DeviceCertificate {
  /// Crea el certificado del telefono.
  const DeviceCertificate({
    required this.status,
    this.customerId,
    this.serial,
    this.validFrom,
    this.validUntil,
    this.fingerprint,
    this.pem,
    this.review,
  });

  /// Estado en el core.
  final CertificateEnrollmentStatus status;

  /// Id del registro en el ente certificador.
  final String? customerId;

  /// Serie del certificado.
  final String? serial;

  /// Desde cuando es valido.
  final DateTime? validFrom;

  /// Hasta cuando es valido.
  final DateTime? validUntil;

  /// Huella del certificado.
  final String? fingerprint;

  /// El certificado en PEM, una vez emitido. Es publico, no un secreto.
  final String? pem;

  /// Lo que falta o pidio el ente certificador sobre este registro.
  final RegistryReview? review;

  /// Si esta activo y ya trae el PEM, o sea, si hay algo que guardar.
  bool get hasActivePem =>
      status == CertificateEnrollmentStatus.active &&
      (pem?.isNotEmpty ?? false);
}

/// El certificado que dejo el alta, con lo necesario para seguir.
class CertificateEnrollment {
  /// Crea el certificado.
  const CertificateEnrollment({
    required this.taxId,
    required this.status,
    this.holderName,
    this.customerId,
    this.device,
    this.review,
  });

  /// RIF del titular, sin guiones como lo devuelve el core.
  final String taxId;

  /// Estado en el core.
  final CertificateEnrollmentStatus status;

  /// Nombre del titular, del padron.
  final String? holderName;

  /// Id del registro en Apacuana. Mientras el certificado esta en tramite es
  /// lo que recibe la SDK de Apacuana para capturar la fe de vida.
  final String? customerId;

  /// El certificado del telefono, o `null` si la solicitud no llevo CSR.
  final DeviceCertificate? device;

  /// Lo que falta o pidio el ente certificador sobre el registro de
  /// facturacion; `null` con un core anterior.
  final RegistryReview? review;

  /// Los registros a los que les falta la fe de vida, con su `customerId`.
  /// Solo el del telefono la lleva: el de facturacion electronica es de firma
  /// electronica y no (Apacuana, 2026-11-20). Sin revision cuenta como
  /// pendiente.
  List<(RegistryUse, String)> get pendingLiveness => [
    if (device?.customerId case final id?
        when device?.review?.needsLiveness ?? true)
      (RegistryUse.device, id),
  ];

  /// El operador pidio corregir algo en alguno de los dos registros.
  bool get dataRequested =>
      (review?.dataRequested ?? false) ||
      (device?.review?.dataRequested ?? false);

  /// Lo que pidio corregir en los dos registros, sin repetir.
  List<ReviewNote> get notes {
    final seen = <String>{};
    return [
      for (final n in [...?review?.notes, ...?device?.review?.notes])
        if (seen.add('${n.name}|${n.comment}')) n,
    ];
  }

  /// Se pidio la revocacion y el ente certificador no la confirma todavia.
  bool get revocationRequested =>
      (review?.revocationRequested ?? false) ||
      (device?.review?.revocationRequested ?? false);
}
