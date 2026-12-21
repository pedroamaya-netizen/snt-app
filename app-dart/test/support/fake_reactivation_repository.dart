import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/sent_contact_code.dart';
import 'package:seniat/features/recovery/domain/pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Proceso de reactivacion en memoria, con respuestas configurables y
/// registro de lo que se le pidio.
class FakeReactivationRepository implements ReactivationRepository {
  /// Persona que devuelve la identidad.
  static const person = RecoveredPerson(
    fullName: 'Ana Maria Perez Gil',
    rif: 'V178555506',
    email: 'ana@dominio.com',
    phone: '+584141234567',
  );

  /// Sesion que devuelve el cierre.
  static const tokens = AuthTokens(accessToken: 'jwt-process');

  /// Respuesta de [open].
  RecoveryReply<ReactivationTicket> openReply = const RecoveryOk(
    ReactivationTicket(sessionToken: 'process-1', referenceCode: 'N-ref-1'),
  );

  /// Respuesta de [openForCompany]; si es `null`, la de [open].
  RecoveryReply<ReactivationTicket>? openForCompanyReply;

  /// Respuestas de [confirmIdentity], en orden; la ultima se repite.
  List<RecoveryReply<IdentityCheck>> identityReplies = const [
    RecoveryOk(IdentityConfirmed(person)),
  ];

  /// Respuesta de [complete].
  RecoveryReply<AuthTokens?> completeReply = const RecoveryOk(tokens);

  /// Respuestas de [complete] antes de [completeReply], en orden.
  List<RecoveryReply<AuthTokens?>> completeRepliesFirst = [];

  /// Cuanto tarda [sendCode], como el proveedor real.
  Duration sendDelay = Duration.zero;

  /// Respuesta de [sendCode] en lugar del envio normal, si no es `null`.
  RecoveryReply<SentContactCode?>? sendReply;

  /// Vencimiento de los codigos que envia.
  DateTime? codeExpiresAt;

  /// Respuesta de [verifyCode].
  RecoveryReply<void> verifyReply = const RecoveryOk(null);

  /// Canales que el proceso ya tiene confirmados: pedirles un codigo
  /// responde `confirmed: true` y no envia nada.
  Set<RecoveryChannel> confirmedChannels = {};

  /// Lo que se pidio, en orden: `open:V-1`, `face:N-ref-1`, `otp:email:...`.
  final List<String> calls = [];

  var _identityCalls = 0;

  @override
  Future<RecoveryReply<ReactivationTicket>> open({
    required String serial,
    String? captchaToken,
  }) async {
    calls.add('open:$serial:$captchaToken');
    return openReply;
  }

  @override
  Future<RecoveryReply<ReactivationTicket>> openForCompany({
    required String serial,
    required String legalSessionToken,
  }) async {
    calls.add('openForCompany:$serial:$legalSessionToken');
    return openForCompanyReply ?? openReply;
  }

  @override
  Future<RecoveryReply<String>> startFaceCheck({
    required String serial,
    required String referenceCode,
  }) async {
    calls.add('face:$serial:$referenceCode');
    return const RecoveryOk('bcs-code');
  }

  @override
  Future<RecoveryReply<IdentityCheck>> confirmIdentity(
    String sessionToken,
  ) async {
    calls.add('identity:$sessionToken');
    final index = _identityCalls < identityReplies.length
        ? _identityCalls
        : identityReplies.length - 1;
    _identityCalls++;
    return identityReplies[index];
  }

  @override
  Future<RecoveryReply<SentContactCode?>> sendCode({
    required String sessionToken,
    required RecoveryChannel channel,
    required String destination,
  }) async {
    calls.add('otp:${channel.name}:$destination');
    if (sendDelay > Duration.zero) await Future<void>.delayed(sendDelay);
    if (sendReply case final reply?) return reply;
    if (confirmedChannels.contains(channel)) return const RecoveryOk(null);
    return RecoveryOk(
      SentContactCode(
        verificationId: 'verification-${channel.name}',
        expiresAt: codeExpiresAt,
        attemptsLeft: 3,
      ),
    );
  }

  @override
  Future<RecoveryReply<void>> verifyCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) async {
    calls.add('validate:$verificationId:$code');
    return verifyReply;
  }

  @override
  Future<RecoveryReply<AuthTokens?>> complete({
    required String sessionToken,
    required String password,
  }) async {
    calls.add('complete:$sessionToken');
    if (completeRepliesFirst.isNotEmpty) {
      return completeRepliesFirst.removeAt(0);
    }
    return completeReply;
  }
}

/// Apertura y cierre con sesion del onboarding pendiente sobre el mismo
/// [process]: comparte sus respuestas y su registro de llamadas
/// (`openPending`, `completePending:process-1`).
class FakePendingOnboardingRepository implements PendingOnboardingRepository {
  /// Crea el falso sobre [process].
  FakePendingOnboardingRepository(this.process);

  /// El proceso de la reactivacion.
  final FakeReactivationRepository process;

  @override
  Future<RecoveryReply<ReactivationTicket>> open() async {
    process.calls.add('openPending');
    return process.openReply;
  }

  @override
  Future<RecoveryReply<AuthTokens?>> complete(String sessionToken) async {
    process.calls.add('completePending:$sessionToken');
    if (process.completeRepliesFirst.isNotEmpty) {
      return process.completeRepliesFirst.removeAt(0);
    }
    return process.completeReply;
  }
}
