import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';

/// Estado de la transaccion de verificacion facial.
///
/// Son los tres que documenta el proveedor. Dicen **si hay un desenlace**, no
/// cual: eso lo dice [FaceVerificationResult].
enum FaceVerificationStatus {
  /// Transaccion creada, pendiente de captura. Es el estado inicial.
  created,

  /// Captura en progreso. La persona esta interactuando con la camara.
  inProgress,

  /// Transaccion finalizada. El resultado es definitivo y no admite reintentos.
  closed,

  /// El backend devolvio un estado que esta app no conoce.
  ///
  /// **Nunca se trata como una verificacion aprobada.** Si empieza a aparecer
  /// en los logs, falta agregar el valor aca.
  unknown;

  /// Traduce el valor crudo del backend.
  ///
  /// Se compara en mayusculas y sin separadores porque el proveedor los escribe
  /// en `PascalCase` (`InProgress`) y no hay garantia de que no cambie a
  /// `IN_PROGRESS` o a minusculas en otro ambiente.
  static FaceVerificationStatus fromName(String? value) {
    return switch (_normalize(value)) {
      'CREATED' => created,
      'INPROGRESS' => inProgress,
      'CLOSED' => closed,
      _ => unknown,
    };
  }

  /// `true` mientras la transaccion siga abierta.
  bool get isOpen => this == created || this == inProgress;
}

/// Desenlace de la verificacion facial.
///
/// Son los cinco que documenta el proveedor. Los tres primeros cierran la
/// transaccion; los dos ultimos la dejan abierta para otra captura.
enum FaceVerificationResult {
  /// Verificacion exitosa. **El unico que deja pasar.**
  verified,

  /// La biometria no coincide con la persona.
  notVerified,

  /// La persona no esta en la base de datos del SAIME.
  ///
  /// No es lo mismo que [notVerified]: aca el problema es la cedula, no la
  /// cara. Decirle "no eres tu" a alguien cuyo documento no esta registrado lo
  /// manda a repetir una captura que nunca va a servir.
  personNotFound,

  /// La imagen no tuvo calidad suficiente. Se puede repetir la captura.
  poorQuality,

  /// No se pudo verificar. Se puede repetir la captura, hasta 3 veces.
  notVerifiable,

  /// Todavia no hay resultado.
  none,

  /// El backend devolvio un resultado que esta app no conoce.
  ///
  /// **Nunca se trata como aprobado.**
  unknown;

  /// Traduce el valor crudo del backend.
  static FaceVerificationResult fromName(String? value) {
    final normalized = _normalize(value);
    if (normalized.isEmpty) return none;

    return switch (normalized) {
      'VERIFIED' => verified,
      'NOTVERIFIED' => notVerified,
      'PERSONNOTFOUND' => personNotFound,
      'POORQUALITY' => poorQuality,
      'NOTVERIFIABLE' => notVerifiable,
      _ => unknown,
    };
  }

  /// `true` si conviene repetir la captura con la **misma** transaccion.
  ///
  /// El proveedor deja la transaccion `InProgress` en estos dos casos
  /// justamente para eso: no hace falta crear una nueva.
  bool get allowsAnotherCapture => this == poorQuality || this == notVerifiable;
}

String _normalize(String? value) =>
    (value ?? '').trim().toUpperCase().replaceAll(RegExp('[^A-Z]'), '');

/// Una verificacion facial en curso o terminada, tal como la reporta SAIME.
@immutable
class FaceVerification {
  /// Crea la verificacion.
  const FaceVerification({
    required this.code,
    required this.status,
    required this.result,
    required this.rawStatus,
    required this.rawResult,
    this.attempts = 0,
    this.identity,
  });

  /// Identificador de la transaccion.
  ///
  /// Es lo que se le pasa al SDK de BCS para que abra la camara, y lo que
  /// despues se usa para consultar el desenlace. **Se reutiliza** al repetir
  /// una captura: la transaccion sigue siendo la misma.
  final String code;

  /// Estado de la transaccion.
  final FaceVerificationStatus status;

  /// Desenlace, cuando lo hay.
  final FaceVerificationResult result;

  /// Estado tal cual lo devolvio el backend, para los logs.
  final String rawStatus;

  /// Resultado tal cual lo devolvio el backend, para los logs.
  final String rawResult;

  /// Intentos consumidos, segun SAIME.
  final int attempts;

  /// Lo que SAIME informo de la persona, o `null` si no informo nada.
  ///
  /// Solo tiene sentido en una verificacion aprobada; en las demas se ignora.
  final SaimeIdentity? identity;

  /// `true` si la persona quedo verificada.
  ///
  /// Exige **las dos cosas**: que la transaccion este cerrada y que el
  /// resultado sea [FaceVerificationResult.verified]. Un `Verified` sobre una
  /// transaccion abierta seria una contradiccion del backend, y ante una
  /// contradiccion en una verificacion de identidad no se deja pasar.
  bool get isApproved =>
      status == FaceVerificationStatus.closed &&
      result == FaceVerificationResult.verified;

  /// `true` si hay que seguir consultando.
  ///
  /// La transaccion sigue abierta y todavia no informo nada que permita
  /// decidir: ni un desenlace, ni un motivo para repetir la captura.
  bool get isPending =>
      status.isOpen &&
      (result == FaceVerificationResult.none ||
          result == FaceVerificationResult.unknown);

  /// `true` si corresponde ofrecer otra captura con esta misma transaccion.
  bool get allowsAnotherCapture => status.isOpen && result.allowsAnotherCapture;

  // El codigo identifica un tramite de identidad en curso: no se imprime.
  @override
  String toString() =>
      'FaceVerification(<codigo oculto>, $rawStatus/$rawResult, '
      'intentos: $attempts)';
}
