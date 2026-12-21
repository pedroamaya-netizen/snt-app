// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Estado del certificado de firma de un contribuyente.
enum CertificateStatus {
  /// Todavia no tiene certificado.
  none('NINGUNO'),

  /// Solicitud en tramite.
  inProcess('EN_TRAMITE'),

  /// El certificado fue rechazado.
  rejected('RECHAZADO'),

  /// Certificado vigente: puede firmar.
  active('ACTIVO'),

  /// Certificado vencido.
  expired('VENCIDO'),

  /// Certificado revocado.
  revoked('REVOCADO'),

  /// Se pidio la revocacion y el ente certificador no la confirma: no se
  /// firma mientras tanto.
  revocationRequested('REVOCACION_SOLICITADA'),

  /// Un estado que esta version no conoce.
  unknown('');

  const CertificateStatus(this.code);

  /// Codigo que usa el facturador en `certificado.estado`.
  final String code;

  /// El estado de [code]; cualquier otro valor da [unknown], nunca lanza.
  static CertificateStatus fromCode(String code) {
    for (final status in values) {
      if (status != unknown && status.code == code) return status;
    }
    return unknown;
  }
}

/// Una accion que el facturador habilita al contribuyente.
enum InvoicingAction {
  /// Crear una proforma.
  createProforma('CREAR_PROFORMA'),

  /// Ver los documentos emitidos.
  viewIssued('VER_EMITIDAS'),

  /// Ver los documentos recibidos.
  viewReceived('VER_RECIBIDAS'),

  /// Ver el certificado.
  viewCertificate('VER_CERTIFICADO'),

  /// Solicitar el certificado.
  generateCertificate('GENERAR_CERTIFICADO');

  const InvoicingAction(this.code);

  /// Codigo que usa el facturador en `accionesDisponibles`.
  final String code;

  /// La accion de [code], o `null` si no la conocemos (se descarta).
  static InvoicingAction? fromCode(String code) {
    for (final action in values) {
      if (action.code == code) return action;
    }
    return null;
  }
}

/// El modulo de facturacion de un contribuyente: su certificado y lo que el
/// facturador le permite hacer.
///
/// El front **nunca decide por su cuenta** que botones mostrar: pinta lo que
/// venga en [actions] (`accionesDisponibles`, GUIA_INTEGRACION_FRONT §3).
/// Se escribe a mano porque tiene un `Set`.
class InvoicingModule {
  /// Crea el modulo.
  const InvoicingModule({
    required this.taxId,
    required this.certificateStatus,
    required this.actions,
    this.certificateSerial,
    this.certificateValidUntil,
    this.lockedUntil,
    this.pendingRequestId,
    this.serverCertificateStatus,
    this.deviceCertificateStatus,
    this.hasLogo,
    this.vatCondition,
    this.special,
  });

  /// RIF del contribuyente, como lo manda el servidor.
  final String taxId;

  /// Estado del certificado.
  final CertificateStatus certificateStatus;

  /// Serie del certificado, si ya existe.
  final String? certificateSerial;

  /// Hasta cuando es valido el certificado.
  final DateTime? certificateValidUntil;

  /// Si el certificado esta bloqueado, hasta cuando.
  final DateTime? lockedUntil;

  /// Estado del certificado del servidor (`estadoServidor`), si el core lo
  /// manda.
  final CertificateStatus? serverCertificateStatus;

  /// Estado del certificado del telefono (`estadoDispositivo`). `null` es que
  /// la cuenta no tiene certificado del telefono.
  final CertificateStatus? deviceCertificateStatus;

  /// Si la cuenta tiene certificado del telefono (aunque no este activo).
  bool get hasDeviceCertificate => deviceCertificateStatus != null;

  /// Acciones habilitadas por el servidor.
  final Set<InvoicingAction> actions;

  /// Solicitud de certificado pendiente. Solo la manda el mock local.
  final String? pendingRequestId;

  /// Si el contribuyente cargo su logo (`tieneLogo`, 11/12). `null` si el
  /// core no lo dice (anterior al 11/12): entonces se pide y un 404 es «sin
  /// logo».
  final bool? hasLogo;

  /// Condicion del contribuyente ante el IVA segun el padron
  /// (`condicionIva`, 11/12). Sirve para avisar en la vista previa, antes de
  /// firmar, lo que el core pondra en el documento. `null` si el padron no
  /// respondio o no la define: entonces no se avisa.
  final IssuerVatCondition? vatCondition;

  /// Si es sujeto pasivo especial segun el padron (`especial`, 11/12);
  /// `null` sin dato.
  final bool? special;

  /// Si puede crear proformas: lo dice el servidor, no el estado.
  bool get canIssue => actions.contains(InvoicingAction.createProforma);

  /// Si el certificado sigue bloqueado en el instante [now].
  bool isLocked(DateTime now) {
    final until = lockedUntil;
    return until != null && until.isAfter(now);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoicingModule &&
          other.taxId == taxId &&
          other.certificateStatus == certificateStatus &&
          other.certificateSerial == certificateSerial &&
          other.certificateValidUntil == certificateValidUntil &&
          other.lockedUntil == lockedUntil &&
          other.pendingRequestId == pendingRequestId &&
          other.hasLogo == hasLogo &&
          other.vatCondition == vatCondition &&
          other.special == special &&
          other.serverCertificateStatus == serverCertificateStatus &&
          other.deviceCertificateStatus == deviceCertificateStatus &&
          other.actions.length == actions.length &&
          other.actions.containsAll(actions);

  @override
  int get hashCode => Object.hash(
    taxId,
    certificateStatus,
    certificateSerial,
    certificateValidUntil,
    lockedUntil,
    pendingRequestId,
    hasLogo,
    vatCondition,
    special,
    serverCertificateStatus,
    deviceCertificateStatus,
    Object.hashAllUnordered(actions),
  );
}
