import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/data/account_recovery_api.dart';
import 'package:seniat/features/recovery/data/dtos/account_recovery_dtos.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';

/// [AccountRecoveryRepository] mientras backend no tenga el flujo.
///
/// **Real:** el nombre y el RIF, con [api]. **Simulado:** abrir la
/// recuperacion, los contactos, los codigos, la clave y el domicilio. No envia
/// ni guarda nada: cuando backend
/// entregue el flujo, esta clase se reemplaza por una real sin tocar el resto.
/// Sin [api], con `USE_FAKE_AUTH`, la persona tambien es la de demo.
class SimulatedAccountRecoveryRepository implements AccountRecoveryRepository {
  /// Crea el repositorio.
  SimulatedAccountRecoveryRepository({
    this.api,
    this.delay = const Duration(milliseconds: 900),
  });

  /// Cliente de la identificacion real.
  final AccountRecoveryApi? api;

  /// Demora simulada de cada paso.
  final Duration delay;

  /// Codigo que aceptan los dos canales.
  static const demoCode = '123456';

  /// Correo que se muestra como registrado.
  static const demoEmail = 'mariana.salas@correo.com';

  /// Telefono que se muestra como registrado.
  static const demoPhone = '0414 123 4567';

  /// Persona del simulador y de `USE_FAKE_AUTH`.
  static const demoPerson = RecoveredPerson(
    fullName: 'Mariana Salas',
    rif: 'V123456783',
    email: demoEmail,
    phone: demoPhone,
    username: demoUsername,
  );

  /// Usuario de siempre de [demoPerson], el del login falso.
  static const demoUsername = 'msalas1985';

  /// Texto del codigo equivocado.
  static const wrongCodeMessage = 'Código incorrecto';

  @override
  Future<RecoveryReply<void>> start({
    required String serial,
    String? captchaToken,
  }) async {
    await Future<void>.delayed(delay);
    return const RecoveryOk(null);
  }

  @override
  Future<RecoveryReply<RecoveredPerson?>> personFor(
    String serial, {
    required bool verifiedBySaime,
  }) async {
    final api = this.api;
    if (api == null || !verifiedBySaime) {
      await Future<void>.delayed(delay);
      return const RecoveryOk(demoPerson);
    }

    final reply = await guardRecoveryCall(
      () => api.lookup(
        PersonLookupRequestDto(
          identificationCode: 'CI',
          identificationSerial: serial,
        ),
      ),
    );
    if (reply is! RecoveryOk<PersonLookupDto>) {
      return switch (reply) {
        RecoveryRejected(:final reason, :final message) => RecoveryRejected(
          reason,
          message,
        ),
        RecoveryFailed(:final failure) => RecoveryFailed(failure),
        RecoveryOk() => throw StateError('Ya se descarto'),
      };
    }
    final lookup = reply.value;
    if (!lookup.verified) {
      return const RecoveryFailed(
        UnknownFailure(
          message: 'No pudimos confirmar tu identidad. Intenta de nuevo.',
        ),
      );
    }
    final taxpayer = lookup.taxpayer;
    final rif = taxpayer?.rif;
    if (!lookup.registered || taxpayer == null || rif == null) {
      return const RecoveryOk(null);
    }
    return RecoveryOk(
      RecoveredPerson(
        fullName: [
          taxpayer.givenName,
          taxpayer.surname,
        ].whereType<String>().join(' '),
        rif: normalizeDocument(rif),
        email: demoEmail,
        phone: demoPhone,
      ),
    );
  }

  @override
  Future<RecoveryReply<void>> sendCode({
    required RecoveryChannel channel,
    required String destination,
  }) async {
    await Future<void>.delayed(delay);
    return const RecoveryOk(null);
  }

  @override
  Future<RecoveryReply<void>> verifyCode({
    required RecoveryChannel channel,
    required String code,
  }) async {
    await Future<void>.delayed(delay);
    return code == demoCode
        ? const RecoveryOk(null)
        : const RecoveryRejected(
            RecoveryRejection.wrongCode,
            wrongCodeMessage,
          );
  }

  @override
  Future<RecoveryReply<void>> savePassword(String password) async {
    await Future<void>.delayed(delay);
    return const RecoveryOk(null);
  }

  @override
  Future<RecoveryReply<void>> saveAddress(FiscalAddress address) async {
    await Future<void>.delayed(delay);
    return const RecoveryOk(null);
  }
}
