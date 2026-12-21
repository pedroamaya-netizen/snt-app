import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';

part 'auth_profile_switcher.g.dart';

/// [ProfileSwitcher] sobre `AuthNotifier`.
///
/// Lee el notifier en cada llamada y no lo guarda: `authProvider` se puede
/// invalidar (reintento de `/me`), y una referencia guardada apuntaria a una
/// instancia descartada.
class AuthProfileSwitcher implements ProfileSwitcher {
  /// Crea el switcher sobre [_ref].
  const AuthProfileSwitcher(this._ref);

  final Ref _ref;

  @override
  Future<Result<void>> switchTo(String rif) =>
      _ref.read(authProvider.notifier).switchTo(rif);

  @override
  Future<Result<void>> back() => _ref.read(authProvider.notifier).back();
}

/// Implementacion que `bootstrap()` inyecta en `profileSwitcherProvider`.
@Riverpod(keepAlive: true)
ProfileSwitcher authProfileSwitcher(Ref ref) => AuthProfileSwitcher(ref);
