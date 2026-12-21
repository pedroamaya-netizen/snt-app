// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'captcha_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Desafio de captcha vigente en la pantalla que lo muestra (login,
/// verificacion de identidad del onboarding).
///
/// Vive aparte de `AuthNotifier` porque su ciclo de vida es otro: el captcha se
/// pide al abrir el login y se renueva varias veces —por expiracion, por error
/// del usuario, o porque un intento de `signin` lo consumio— sin que el estado
/// de la sesion cambie. Mezclarlos obligaria a representar "cargando captcha" y
/// "autenticando" en la misma union.
///
/// **Es `autoDispose`** (el default de `@riverpod`): al salir del login el
/// desafio no sirve para nada —caduca a los 300 s— y mantenerlo vivo solo
/// lograria que al volver la pantalla mostrara una imagen ya vencida.

@ProviderFor(Captcha)
final captchaProvider = CaptchaProvider._();

/// Desafio de captcha vigente en la pantalla que lo muestra (login,
/// verificacion de identidad del onboarding).
///
/// Vive aparte de `AuthNotifier` porque su ciclo de vida es otro: el captcha se
/// pide al abrir el login y se renueva varias veces —por expiracion, por error
/// del usuario, o porque un intento de `signin` lo consumio— sin que el estado
/// de la sesion cambie. Mezclarlos obligaria a representar "cargando captcha" y
/// "autenticando" en la misma union.
///
/// **Es `autoDispose`** (el default de `@riverpod`): al salir del login el
/// desafio no sirve para nada —caduca a los 300 s— y mantenerlo vivo solo
/// lograria que al volver la pantalla mostrara una imagen ya vencida.
final class CaptchaProvider
    extends $AsyncNotifierProvider<Captcha, CaptchaChallenge> {
  /// Desafio de captcha vigente en la pantalla que lo muestra (login,
  /// verificacion de identidad del onboarding).
  ///
  /// Vive aparte de `AuthNotifier` porque su ciclo de vida es otro: el captcha se
  /// pide al abrir el login y se renueva varias veces —por expiracion, por error
  /// del usuario, o porque un intento de `signin` lo consumio— sin que el estado
  /// de la sesion cambie. Mezclarlos obligaria a representar "cargando captcha" y
  /// "autenticando" en la misma union.
  ///
  /// **Es `autoDispose`** (el default de `@riverpod`): al salir del login el
  /// desafio no sirve para nada —caduca a los 300 s— y mantenerlo vivo solo
  /// lograria que al volver la pantalla mostrara una imagen ya vencida.
  CaptchaProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'captchaProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captchaHash();

  @$internal
  @override
  Captcha create() => Captcha();
}

String _$captchaHash() => r'940361df3105f4bf28aeaaeedee654c551cad229';

/// Desafio de captcha vigente en la pantalla que lo muestra (login,
/// verificacion de identidad del onboarding).
///
/// Vive aparte de `AuthNotifier` porque su ciclo de vida es otro: el captcha se
/// pide al abrir el login y se renueva varias veces —por expiracion, por error
/// del usuario, o porque un intento de `signin` lo consumio— sin que el estado
/// de la sesion cambie. Mezclarlos obligaria a representar "cargando captcha" y
/// "autenticando" en la misma union.
///
/// **Es `autoDispose`** (el default de `@riverpod`): al salir del login el
/// desafio no sirve para nada —caduca a los 300 s— y mantenerlo vivo solo
/// lograria que al volver la pantalla mostrara una imagen ya vencida.

abstract class _$Captcha extends $AsyncNotifier<CaptchaChallenge> {
  FutureOr<CaptchaChallenge> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<CaptchaChallenge>, CaptchaChallenge>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<CaptchaChallenge>, CaptchaChallenge>,
              AsyncValue<CaptchaChallenge>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
