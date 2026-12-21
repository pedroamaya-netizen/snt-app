import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [AccountRecoveryRepository] de las builds de release: todo paso falla.
///
/// Ese repositorio solo atiende el modo empresa de "Recuperar mis datos" y
/// los recorridos de `USE_FAKE_AUTH`; la reactivacion y la recuperacion de
/// una persona van por sus procesos reales. El modo empresa solo se alcanza
/// con las cedulas de prueba de `USE_FAKE_AUTH`, asi que en release ningun
/// recorrido llega aca.
///
/// Existe para que release no construya `SimulatedAccountRecoveryRepository`:
/// sin ninguna referencia, el compilador AOT la elimina y con ella su persona
/// de demo (nombre, RIF, correo, usuario y el codigo `123456`), que el pentest
/// de 2026-11 encontraria con `strings` (SEG-MOV-006-01). Si algo llegara a
/// llamarlo, falla cerrado en vez de simular.
class UnavailableAccountRecoveryRepository
    implements AccountRecoveryRepository {
  /// Crea el repositorio.
  const UnavailableAccountRecoveryRepository();

  static const _failure = UnknownFailure(
    message:
        'Este trámite no está disponible. Intenta de nuevo con tu cédula '
        'desde el inicio.',
  );

  @override
  Future<RecoveryReply<void>> start({
    required String serial,
    String? captchaToken,
  }) async => const RecoveryFailed(_failure);

  @override
  Future<RecoveryReply<RecoveredPerson?>> personFor(
    String serial, {
    required bool verifiedBySaime,
  }) async => const RecoveryFailed(_failure);

  @override
  Future<RecoveryReply<void>> sendCode({
    required RecoveryChannel channel,
    required String destination,
  }) async => const RecoveryFailed(_failure);

  @override
  Future<RecoveryReply<void>> verifyCode({
    required RecoveryChannel channel,
    required String code,
  }) async => const RecoveryFailed(_failure);

  @override
  Future<RecoveryReply<void>> savePassword(String password) async =>
      const RecoveryFailed(_failure);

  @override
  Future<RecoveryReply<void>> saveAddress(FiscalAddress address) async =>
      const RecoveryFailed(_failure);
}
