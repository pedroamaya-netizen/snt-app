import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/sent_contact_code.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Un proceso con verificacion de identidad. Sirve a dos:
///
/// - "Ya tenía usuario del SENIAT" (reactivacion): la inscripcion de quien ya
///   tiene RIF y titular en el padron (`/api/onboarding/process`).
/// - "Recuperar mis datos": quien ya hizo esa inscripcion y perdio el acceso
///   (`/api/recovery`). Su cierre tambien guarda el correo y el telefono.
///
/// Los pasos van en este orden y el servidor lo hace cumplir: abrir con el
/// captcha, rostro con la referencia del proceso, identidad, correo,
/// telefono y cierre con la clave, que devuelve la sesion.
///
/// El token del proceso dura 30 minutos y no es una credencial de cuenta: lo
/// guarda quien orquesta el flujo y se pasa en cada paso.
abstract interface class ReactivationRepository {
  /// Abre (o reabre) el proceso de [serial] (`V-12345678`) y consume
  /// [captchaToken]. Reabrir invalida el token anterior.
  ///
  /// [captchaToken] va solo si el backend lo pidio (captcha por riesgo), y
  /// cualquier fallo puede traer `RecoveryReply.captchaRequired`: en la
  /// reactivacion (`onboarding/process`) desde el 2026-11-23 y en «Recuperar
  /// mis datos» (`recovery/open`) desde el 2026-11-24.
  ///
  /// Rechazos con arreglo fuera de la pantalla:
  /// [RecoveryRejection.documentNotFound] si la cedula no tiene RIF o titular
  /// (en la recuperacion, tambien funcionario o cuenta inhabilitada),
  /// [RecoveryRejection.alreadyActive] si ya completo la reactivacion y
  /// [RecoveryRejection.needsReactivation] si quiere recuperar sin haberla
  /// hecho.
  Future<RecoveryReply<ReactivationTicket>> open({
    required String serial,
    String? captchaToken,
  });

  /// Abre el proceso de [serial] desde el acceso de una empresa ya
  /// identificada: [legalSessionToken] reemplaza al captcha (backend
  /// `fde0049d`). Los demas pasos son los mismos.
  ///
  /// Ademas de los rechazos de [open], [RecoveryRejection.companySession]
  /// si la sesion de la empresa vencio o agoto sus aperturas: se sigue con
  /// [open] y un captcha.
  Future<RecoveryReply<ReactivationTicket>> openForCompany({
    required String serial,
    required String legalSessionToken,
  });

  /// Crea la verificacion facial del SAIME atada a [referenceCode] y
  /// devuelve el codigo de la transaccion, que es lo que abre la camara.
  Future<RecoveryReply<String>> startFaceCheck({
    required String serial,
    required String referenceCode,
  });

  /// Pregunta si el rostro ya quedo aprobado para el proceso de
  /// [sessionToken]. Se repite mientras responda [IdentityPending].
  Future<RecoveryReply<IdentityCheck>> confirmIdentity(String sessionToken);

  /// Manda un codigo por [channel] a [destination].
  ///
  /// Devuelve el codigo enviado, cuyo `verificationId` pide [verifyCode], o
  /// `null` si ese dato ya estaba confirmado en el proceso y no se envio nada.
  Future<RecoveryReply<SentContactCode?>> sendCode({
    required String sessionToken,
    required RecoveryChannel channel,
    required String destination,
  });

  /// Valida el [code] de [verificationId]. Admite tres intentos
  /// (2026-11-23): `RecoveryRejected.remainingAttempts` dice cuantos quedan, y
  /// con 0 la verificacion queda consumida.
  Future<RecoveryReply<void>> verifyCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  });

  /// Fija la clave del titular del RIF y cierra el proceso.
  ///
  /// Devuelve la sesion, o `null` si la clave quedo creada pero el servidor
  /// no pudo emitirla: la persona entra desde el login.
  Future<RecoveryReply<AuthTokens?>> complete({
    required String sessionToken,
    required String password,
  });
}

/// Lo que devuelve abrir el proceso.
class ReactivationTicket {
  /// Crea el ticket.
  const ReactivationTicket({
    required this.sessionToken,
    required this.referenceCode,
  });

  /// Token del proceso. Viaja en el cuerpo o en la URL de cada paso.
  final String sessionToken;

  /// Referencia con la que se crea la verificacion del SAIME. El servidor
  /// solo acepta el rostro de esa referencia.
  final String referenceCode;

  // El token abre un tramite de identidad: no se imprime.
  @override
  String toString() => 'ReactivationTicket(<oculto>)';
}

/// En que quedo el rostro para el proceso.
sealed class IdentityCheck {
  const IdentityCheck();
}

/// Aprobado. Trae a la persona con los datos del padron.
final class IdentityConfirmed extends IdentityCheck {
  /// Crea la confirmacion.
  const IdentityConfirmed(this.person);

  /// Nombre del SAIME (puede venir vacio), RIF y contactos del padron.
  final RecoveredPerson person;
}

/// El SAIME todavia no decide: seguir preguntando.
final class IdentityPending extends IdentityCheck {
  /// Crea el estado.
  const IdentityPending({this.retakeResult});

  /// `POOR_QUALITY` o `NOT_VERIFIABLE` si el proveedor pidio repetir la
  /// captura (el `result` del 409, desde el 2026-11-15); `null` si solo esta
  /// en curso. Ver `ProcessIdentityPending.retakeResult`.
  final String? retakeResult;
}

/// Rechazado o vencido. Es definitivo para el proceso: hay que abrir otro,
/// con un captcha nuevo, desde la cedula.
final class IdentityRejected extends IdentityCheck {
  /// Crea el rechazo con el texto del servidor.
  const IdentityRejected(this.message);

  /// Texto para mostrar.
  final String message;
}
