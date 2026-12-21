import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/widgets/lock_countdown_banner.dart';

/// Aviso del bloqueo temporal de `signin` (423), con la cuenta regresiva.
///
/// Va sobre el formulario de los dos logins, en lugar de la alerta de error
/// (decision de Ezequiel, 2026-11-26). El texto es propio y en tuteo: el del
/// servidor dice minutos fijos. No ofrece desbloquear: el backend no tiene
/// desbloqueo anticipado.
///
/// Cuenta con `signInClockProvider` ([LockCountdownBanner]). Quien lo muestra
/// decide cuando quitarlo: al vencer, `SignInLockout` vuelve a `null`.
class SignInLockBanner extends ConsumerWidget {
  /// Crea el aviso para [lock].
  const SignInLockBanner({required this.lock, super.key = _key});

  static const _key = Key('sign_in_lock_banner');

  /// El bloqueo que se muestra.
  final SignInLock lock;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LockCountdownBanner(
    title: 'Cuenta bloqueada temporalmente',
    message: (left) =>
        'Hubo demasiados intentos fallidos. Podrás intentar de nuevo en '
        '$left.',
    until: lock.until,
    now: ref.read(signInClockProvider),
    onExpired: () => ref.read(signInLockoutProvider.notifier).expireIfDue(),
  );
}
