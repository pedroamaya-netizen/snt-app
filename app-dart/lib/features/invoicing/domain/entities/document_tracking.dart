// Los campos son todos final. No se usa @immutable porque domain es Dart
// puro y package:meta no es dependencia directa del proyecto.
// ignore_for_file: avoid_equals_and_hash_code_on_mutable_classes

/// Que paso del recorrido de un documento informa el core.
enum DocumentTrackingType {
  /// El documento quedo firmado y emitido.
  issued('EMITIDO'),

  /// El aviso por correo al receptor (asincrono: puede seguir pendiente).
  receiverNotice('AVISO_RECEPTOR'),

  /// La retencion del IVA del receptor, si es agente de retencion.
  vatWithholding('RETENCION_IVA');

  const DocumentTrackingType(this.code);

  /// Codigo del core en `tipo`.
  final String code;

  /// El tipo de [code], o `null` si esta version no lo conoce.
  static DocumentTrackingType? fromCode(String code) {
    for (final type in values) {
      if (type.code == code) return type;
    }
    return null;
  }
}

/// Estado de un paso del seguimiento, tal como lo dice el core.
enum DocumentTrackingState {
  /// `HECHO`: el documento se emitio.
  done('HECHO'),

  /// `PENDIENTE`: el aviso esta en cola o la retencion falta.
  pending('PENDIENTE'),

  /// `ENVIADO`: el correo salio.
  sent('ENVIADO'),

  /// `FALLIDO`: el correo no salio tras sus reintentos.
  failed('FALLIDO'),

  /// `SIN_CORREO`: el receptor no tiene correo; lo ve en sus recibidas.
  noEmail('SIN_CORREO'),

  /// `HECHA`: el receptor emitio el comprobante de retencion.
  withheld('HECHA'),

  /// Un estado que esta version no conoce: el paso no se muestra.
  unknown('');

  const DocumentTrackingState(this.code);

  /// Codigo del core en `estado`.
  final String code;

  /// El estado de [code]; cualquier otro da [unknown], nunca lanza.
  static DocumentTrackingState fromCode(String code) {
    for (final state in values) {
      if (state != unknown && state.code == code) return state;
    }
    return unknown;
  }
}

/// Un paso del seguimiento del core. Lo que no aplica al paso viene `null`.
class DocumentTrackingEvent {
  /// Crea el paso.
  const DocumentTrackingEvent({
    required this.type,
    required this.state,
    this.at,
    this.destination,
    this.attempts,
    this.voucherId,
    this.voucherNumber,
  });

  /// Que paso es.
  final DocumentTrackingType type;

  /// En que estado esta.
  final DocumentTrackingState state;

  /// Cuando ocurrio; `null` mientras esta pendiente.
  final DateTime? at;

  /// El correo del aviso, ya enmascarado por el core (`j***@dominio.com`).
  final String? destination;

  /// Intentos de envio del aviso.
  final int? attempts;

  /// El comprobante de retencion, con la retencion hecha.
  final String? voucherId;

  /// El numero de ese comprobante.
  final String? voucherNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentTrackingEvent &&
          other.type == type &&
          other.state == state &&
          other.at == at &&
          other.destination == destination &&
          other.attempts == attempts &&
          other.voucherId == voucherId &&
          other.voucherNumber == voucherNumber;

  @override
  int get hashCode => Object.hash(
    type,
    state,
    at,
    destination,
    attempts,
    voucherId,
    voucherNumber,
  );
}

/// El seguimiento de un documento emitido
/// (`GET /api/invoicing/documents/{id}/tracking`): sus pasos en el orden del
/// flujo. Los que no aplican no vienen; la proforma no trae ninguno.
///
/// Se escribe a mano por la lista (ver las trampas de freezed en
/// `CLAUDE.md`).
class DocumentTracking {
  /// Crea el seguimiento.
  const DocumentTracking({required this.documentId, required this.events});

  /// El documento seguido.
  final String documentId;

  /// Los pasos, en orden.
  final List<DocumentTrackingEvent> events;

  /// El paso de [type], o `null` si no vino.
  DocumentTrackingEvent? eventOf(DocumentTrackingType type) {
    for (final event in events) {
      if (event.type == type) return event;
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DocumentTracking || other.documentId != documentId) {
      return false;
    }
    if (other.events.length != events.length) return false;
    for (var i = 0; i < events.length; i++) {
      if (other.events[i] != events[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(documentId, Object.hashAll(events));
}
