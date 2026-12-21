import 'package:seniat/core/identity/person_company.dart';

/// En que quedo el rostro en un proceso de inscripcion.
///
/// Lo comparten los dos procesos que validan el rostro contra el SAIME con la
/// referencia del proceso: "Soy nuevo" (`process/new-person/identity`) y el
/// del usuario existente (`process/identity`). Responden igual: aprobado,
/// todavia sin decidir (409) o rechazado (400).
sealed class ProcessIdentityCheck {
  const ProcessIdentityCheck();
}

/// Aprobado.
final class ProcessIdentityConfirmed extends ProcessIdentityCheck {
  /// Crea la confirmacion.
  const ProcessIdentityConfirmed(this.fullName, {this.companies});

  /// Nombre del proveedor, o `null` si no lo mando.
  final String? fullName;

  /// Empresas de la persona (B-35), o `null` si no se pudieron leer o la
  /// identidad ya estaba confirmada.
  final PersonCompanies? companies;
}

/// El SAIME todavia no decide, o pide repetir la captura.
final class ProcessIdentityPending extends ProcessIdentityCheck {
  /// Crea el estado.
  const ProcessIdentityPending({this.retakeResult});

  /// `POOR_QUALITY` o `NOT_VERIFIABLE` si el proveedor cerro la verificacion
  /// pidiendo otra captura (el `result` del 409, desde el 2026-11-15); `null`
  /// si solo esta en curso. La captura lo traduce con
  /// `FaceVerificationResult.fromName` y ofrece repetir enseguida, en vez de
  /// esperar.
  final String? retakeResult;
}

/// Rechazado, vencido o con datos ilegibles: hay que empezar de nuevo
/// desde la cedula, con un captcha nuevo.
final class ProcessIdentityRejected extends ProcessIdentityCheck {
  /// Crea el rechazo con el texto del servidor.
  const ProcessIdentityRejected(this.message);

  /// Texto para mostrar.
  final String message;
}
