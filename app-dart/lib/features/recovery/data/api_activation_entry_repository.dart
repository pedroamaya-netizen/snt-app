import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [ActivationEntryRepository] contra `POST /api/onboarding/process/entry`.
///
/// Los errores pasan por [guardRecoveryCall], que decide por `code`: el
/// captcha por riesgo, el tope de intentos y la inscripcion en curso
/// ([RecoveryRejection.processBusy]) salen con el texto del servidor.
class ApiActivationEntryRepository implements ActivationEntryRepository {
  /// Crea el repositorio sobre [_api].
  const ApiActivationEntryRepository(this._api);

  final ReactivationApi _api;

  /// Lo que se responde a un caso desconocido o a un proceso sin token: el
  /// contrato cambio y no hay como seguir.
  static const formatMessage =
      'La respuesta del servidor no tiene el formato esperado.';

  @override
  Future<RecoveryReply<ActivationEntry>> open({
    required String serial,
    String? captchaToken,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.entry(
        OpenProcessRequestDto(
          identificationSerial: serial,
          captchaToken: captchaToken,
        ),
      ),
    );
    return switch (reply) {
      RecoveryOk(:final value) => _entryOf(value),
      RecoveryRejected(:final reason, :final message) => RecoveryRejected(
        reason,
        message,
        captchaRequired: reply.captchaRequired,
        remainingAttempts: reply.remainingAttempts,
      ),
      RecoveryFailed(:final failure) => RecoveryFailed(failure),
    };
  }

  RecoveryReply<ActivationEntry> _entryOf(ProcessEntryDto dto) {
    final token = dto.sessionToken?.trim() ?? '';
    final reference = dto.referenceCode?.trim() ?? '';
    final opened = token.isNotEmpty && reference.isNotEmpty;
    final entry = switch (dto.entryCase) {
      'PORTAL_ACCOUNT' when opened => ActivationPortalAccount(
        ReactivationTicket(sessionToken: token, referenceCode: reference),
      ),
      'NEW_PERSON' when opened => ActivationNewPerson(
        sessionToken: token,
        referenceCode: reference,
        expiresAt: DateTime.tryParse(dto.expiresAt ?? ''),
      ),
      'ALREADY_ACTIVE' => const ActivationAlreadyActive(),
      'IN_REGISTRY_WITHOUT_RIF' => const ActivationInRegistryWithoutRif(),
      _ => null,
    };
    if (entry == null) {
      return const RecoveryFailed(UnknownFailure(message: formatMessage));
    }
    return RecoveryOk(entry);
  }
}
