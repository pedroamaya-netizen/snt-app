import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

part 'profile_switcher.g.dart';

/// Cambia la identidad de la sesion a una empresa y la devuelve al origen.
///
/// **`core` declara, auth implementa.** Los endpoints son de la feature de
/// auth y `core` no puede importarla (regla 7 de CLAUDE.md): `bootstrap.dart`
/// sobreescribe [profileSwitcherProvider] con la implementacion real.
///
/// Contrato: un `Success` significa que el token nuevo ya esta guardado y la
/// identidad publicada. Un `Error` significa que **no cambio nada**.
abstract interface class ProfileSwitcher {
  /// `signin-switch` a la empresa con este RIF crudo (`J401084400`).
  Future<Result<void>> switchTo(String rif);

  /// `signin-back` al usuario de origen.
  Future<Result<void>> back();
}

/// Implementacion por defecto, sin cablear.
///
/// Falla en vez de no hacer nada: un test o un arranque que se olvide del
/// override tiene que notarlo.
class UnwiredProfileSwitcher implements ProfileSwitcher {
  /// Crea la implementacion sin cablear.
  const UnwiredProfileSwitcher();

  static const _failure = UnknownFailure(
    message: 'No es posible cambiar de perfil en este momento.',
  );

  @override
  Future<Result<void>> switchTo(String rif) async => const Error(_failure);

  @override
  Future<Result<void>> back() async => const Error(_failure);
}

/// Implementacion activa. La sobreescribe `bootstrap.dart`.
@Riverpod(keepAlive: true)
ProfileSwitcher profileSwitcher(Ref ref) => const UnwiredProfileSwitcher();
