import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/widgets/lock_countdown_banner.dart';

/// Aviso del freno de la clave actual (429
/// `CURRENT_PASSWORD_TOO_MANY_ATTEMPTS`), con la cuenta regresiva.
///
/// Lo muestran Perfil › Biometria, la vinculacion del telefono y «Cambiar
/// clave» mientras su boton de envio esta deshabilitado. Aclara que la clave
/// sigue sirviendo para entrar: el freno es solo de las pantallas que piden
/// la clave actual, y sin eso la persona cree que su cuenta se bloqueo.
class CurrentPasswordLockBanner extends ConsumerWidget {
  /// Crea el aviso hasta [until].
  const CurrentPasswordLockBanner({required this.until, super.key = _key});

  static const _key = Key('current_password_lock_banner');

  /// Titulo del aviso.
  static const title = 'Espera para volver a intentarlo';

  /// Texto con lo que falta ([left]).
  static String message(String left) =>
      'Escribiste mal tu clave ${CurrentPasswordLockCodes.maxAttempts} '
      'veces. Por tu seguridad, podrás intentarlo de nuevo en $left. '
      'Puedes seguir entrando a la app con tu clave.';

  /// Cuando termina el bloqueo.
  final DateTime until;

  @override
  Widget build(BuildContext context, WidgetRef ref) => LockCountdownBanner(
    title: title,
    message: message,
    until: until,
    now: ref.read(currentPasswordClockProvider),
    onExpired: () =>
        ref.read(currentPasswordLockoutProvider.notifier).expireIfDue(),
  );
}
