import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Entrada unica de «Activa tu cuenta» (`POST /api/onboarding/process/entry`,
/// B-34, backend `d5fcc6c8`): con la cedula sola el servidor decide el caso
/// y, si corresponde, abre el proceso.
///
/// Reemplaza la cadena `/process` → `/process/new-person`, que a una persona
/// nueva le gastaba dos aperturas del captcha por riesgo. Antes del rostro no
/// trae nada de la persona: solo el caso.
// ignore: one_member_abstracts, interfaz para cambiar la fuente en los tests
abstract interface class ActivationEntryRepository {
  /// Abre la entrada de [serial] (`V-12345678`) y consume [captchaToken], que
  /// va solo si el backend lo pidio. Cualquier fallo puede traer
  /// `RecoveryReply.captchaRequired`.
  ///
  /// Rechazos con arreglo fuera de la pantalla:
  /// [RecoveryRejection.processBusy] si la cedula tiene una inscripcion en
  /// curso o cerrandose.
  Future<RecoveryReply<ActivationEntry>> open({
    required String serial,
    String? captchaToken,
  });
}

/// El caso de la cedula.
sealed class ActivationEntry {
  const ActivationEntry();
}

/// Tiene RIF y usuario del portal y no termino el onboarding: sigue la
/// reactivacion (`/process`) con el proceso ya abierto.
final class ActivationPortalAccount extends ActivationEntry {
  /// Crea el caso con el proceso abierto.
  const ActivationPortalAccount(this.ticket);

  /// Token y referencia del proceso de la reactivacion.
  final ReactivationTicket ticket;
}

/// No tiene RIF, o tiene RIF sin usuario: sigue «Soy nuevo»
/// (`/process/new-person`) con el proceso ya abierto, sin volver a abrirlo.
final class ActivationNewPerson extends ActivationEntry {
  /// Crea el caso con el proceso abierto.
  const ActivationNewPerson({
    required this.sessionToken,
    required this.referenceCode,
    this.expiresAt,
  });

  /// Token del proceso de persona nueva, de 30 minutos. Los pasos de la
  /// reactivacion lo rechazan.
  final String sessionToken;

  /// Referencia de la certificacion del rostro (`N-NP-...`).
  final String referenceCode;

  /// Apertura mas 30 minutos.
  final DateTime? expiresAt;

  // El token abre un tramite de identidad: no se imprime.
  @override
  String toString() => 'ActivationNewPerson(<oculto>)';
}

/// Ya esta inscrito: entra por el login.
final class ActivationAlreadyActive extends ActivationEntry {
  /// Crea el caso.
  const ActivationAlreadyActive();
}

/// La cedula esta en el padron sin RIF. Backend todavia no define el camino
/// (B-37): la app solo informa.
final class ActivationInRegistryWithoutRif extends ActivationEntry {
  /// Crea el caso.
  const ActivationInRegistryWithoutRif();
}
