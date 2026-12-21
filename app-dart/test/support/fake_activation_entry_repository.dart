import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Entrada unica de «Activa tu cuenta» (`process/entry`) en memoria, con
/// respuesta configurable y registro de lo que se le pidio.
class FakeActivationEntryRepository implements ActivationEntryRepository {
  /// Caso de quien tenia usuario del portal, con el ticket que usa
  /// `FakeReactivationRepository`.
  static const portal = RecoveryOk<ActivationEntry>(
    ActivationPortalAccount(
      ReactivationTicket(sessionToken: 'process-1', referenceCode: 'N-ref-1'),
    ),
  );

  /// Caso de una persona nueva.
  static final newPerson = RecoveryOk<ActivationEntry>(
    ActivationNewPerson(
      sessionToken: 'np-token-1',
      referenceCode: 'N-NP-ref-1',
      expiresAt: DateTime.utc(2026, 11, 30, 13),
    ),
  );

  /// Respuesta de [open].
  RecoveryReply<ActivationEntry> reply = portal;

  /// Lo que se pidio, en orden: `entry:V-1:captcha-1`.
  final List<String> calls = [];

  @override
  Future<RecoveryReply<ActivationEntry>> open({
    required String serial,
    String? captchaToken,
  }) async {
    calls.add('entry:$serial:$captchaToken');
    return reply;
  }
}
