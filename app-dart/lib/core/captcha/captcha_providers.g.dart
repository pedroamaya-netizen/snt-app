// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'captcha_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST del captcha sobre el cliente HTTP principal.

@ProviderFor(captchaApi)
final captchaApiProvider = CaptchaApiProvider._();

/// Cliente REST del captcha sobre el cliente HTTP principal.

final class CaptchaApiProvider
    extends $FunctionalProvider<CaptchaApi, CaptchaApi, CaptchaApi>
    with $Provider<CaptchaApi> {
  /// Cliente REST del captcha sobre el cliente HTTP principal.
  CaptchaApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captchaApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captchaApiHash();

  @$internal
  @override
  $ProviderElement<CaptchaApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CaptchaApi create(Ref ref) {
    return captchaApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptchaApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CaptchaApi>(value),
    );
  }
}

String _$captchaApiHash() => r'a9917e4ca7db72924a195ea7f29c467813f3f79b';

/// Repositorio del captcha, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`. Es una sola instancia: el fake
/// numera los tokens que emite.

@ProviderFor(captchaRepository)
final captchaRepositoryProvider = CaptchaRepositoryProvider._();

/// Repositorio del captcha, real o falso segun el flavor.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
/// el fake no puede colarse fuera de `dev`. Es una sola instancia: el fake
/// numera los tokens que emite.

final class CaptchaRepositoryProvider
    extends
        $FunctionalProvider<
          CaptchaRepository,
          CaptchaRepository,
          CaptchaRepository
        >
    with $Provider<CaptchaRepository> {
  /// Repositorio del captcha, real o falso segun el flavor.
  ///
  /// `AppConfig.useFakeAuth` ya cruza la bandera del JSON con el flavor, asi que
  /// el fake no puede colarse fuera de `dev`. Es una sola instancia: el fake
  /// numera los tokens que emite.
  CaptchaRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captchaRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captchaRepositoryHash();

  @$internal
  @override
  $ProviderElement<CaptchaRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CaptchaRepository create(Ref ref) {
    return captchaRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptchaRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CaptchaRepository>(value),
    );
  }
}

String _$captchaRepositoryHash() => r'17cd1e341bab4c3b87299053a715a618ce1e0c03';
