import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';

part 'auth_identity_provider.g.dart';

/// Estado de la identidad de la sesion, derivado de la sesion y de auth.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerStatusProvider` con este.
///
/// **No se lee el `.value` de `authProvider` para decidir.** Riverpod 3
/// conserva el valor anterior mientras un `AsyncValue` carga o falla: tras una
/// expulsion por 401 seguia diciendo `AuthAuthenticated` con el usuario
/// anterior, y durante un login nuevo seguia diciendo `unauthenticated`. Lo
/// que manda es el estado de la sesion, y despues si auth esta cargando o
/// fallo.
///
/// El [SessionController] es un `ChangeNotifier`: observarlo con `ref.watch`
/// no reconstruye nada cuando notifica, asi que se suscribe con `addListener`
/// e invalida el provider, igual que `ActiveProfileNotifier`.
@Riverpod(keepAlive: true)
SessionTaxpayerStatus authTaxpayerStatus(Ref ref) {
  final session = ref.watch(sessionControllerProvider);
  void handleSessionChange() => ref.invalidateSelf();
  session.addListener(handleSessionChange);
  ref.onDispose(() => session.removeListener(handleSessionChange));

  if (session.status != SessionStatus.authenticated) {
    return SessionTaxpayerStatus.signedOut;
  }

  final auth = ref.watch(authProvider);
  if (auth.isLoading) return SessionTaxpayerStatus.resolving;
  if (auth.hasError) return SessionTaxpayerStatus.failed;
  return auth.value is AuthAuthenticated
      ? SessionTaxpayerStatus.ready
      : SessionTaxpayerStatus.resolving;
}

/// Contribuyente de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionTaxpayerProvider` con este. Solo expone
/// la identidad cuando el estado es `ready`: en cualquier otro momento el
/// `.value` de `authProvider` puede ser el de la cuenta anterior.
@Riverpod(keepAlive: true)
TaxpayerIdentity? authTaxpayerIdentity(Ref ref) {
  if (ref.watch(authTaxpayerStatusProvider) != SessionTaxpayerStatus.ready) {
    return null;
  }
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final user) => user.taxpayer,
    _ => null,
  };
}

/// Usuario de la sesion, o `null` si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionUsernameProvider` con este.
@Riverpod(keepAlive: true)
String? authSessionUsername(Ref ref) {
  if (ref.watch(authTaxpayerStatusProvider) != SessionTaxpayerStatus.ready) {
    return null;
  }
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final user) => user.username,
    _ => null,
  };
}

/// Vuelve a pedir `GET /api/auth/me`.
///
/// `bootstrap()` sobreescribe `sessionTaxpayerRetryProvider` con este.
@Riverpod(keepAlive: true)
void Function() authTaxpayerRetry(Ref ref) =>
    () => ref.invalidate(authProvider);

/// Empresas y origen de la sesion, o [SessionLinks.none] si el estado no es
/// [SessionTaxpayerStatus.ready].
///
/// `bootstrap()` sobreescribe `sessionLinksProvider` con este. Mismo criterio
/// que [authTaxpayerIdentity]: fuera de `ready`, el `.value` de auth puede ser
/// el de la cuenta anterior.
@Riverpod(keepAlive: true)
SessionLinks authSessionLinks(Ref ref) {
  if (ref.watch(authTaxpayerStatusProvider) != SessionTaxpayerStatus.ready) {
    return SessionLinks.none;
  }
  return switch (ref.watch(authProvider).value) {
    AuthAuthenticated(:final user) => user.links,
    _ => SessionLinks.none,
  };
}

/// Relee `auth/me` para traer las empresas nuevas: con el token opaco lo lee
/// de la base en cada llamada, sin renovar nada.
///
/// `bootstrap()` sobreescribe `sessionLinksReloadProvider` con este. Con
/// `USE_FAKE_AUTH` no hay servidor que releer.
@Riverpod(keepAlive: true)
Future<bool> Function() authSessionLinksReload(Ref ref) => () async {
  if (AppConfig.useFakeAuth) return false;
  return ref.read(authProvider.notifier).reloadUser();
};
