// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Catalogo de tipos de contribuyente, real o falso segun el flavor.
///
/// `keepAlive`: la tabla es la misma para todas las sesiones y se pide una
/// vez por proceso.

@ProviderFor(contributorTypesSource)
final contributorTypesSourceProvider = ContributorTypesSourceProvider._();

/// Catalogo de tipos de contribuyente, real o falso segun el flavor.
///
/// `keepAlive`: la tabla es la misma para todas las sesiones y se pide una
/// vez por proceso.

final class ContributorTypesSourceProvider
    extends
        $FunctionalProvider<
          ContributorTypesSource,
          ContributorTypesSource,
          ContributorTypesSource
        >
    with $Provider<ContributorTypesSource> {
  /// Catalogo de tipos de contribuyente, real o falso segun el flavor.
  ///
  /// `keepAlive`: la tabla es la misma para todas las sesiones y se pide una
  /// vez por proceso.
  ContributorTypesSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contributorTypesSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contributorTypesSourceHash();

  @$internal
  @override
  $ProviderElement<ContributorTypesSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContributorTypesSource create(Ref ref) {
    return contributorTypesSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContributorTypesSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContributorTypesSource>(value),
    );
  }
}

String _$contributorTypesSourceHash() =>
    r'df94dc269946085814e53167d4cb617af6def245';

/// Repositorio del Inicio.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo, y el Inicio —que observa este provider— se recarga.

@ProviderFor(homeRepository)
final homeRepositoryProvider = HomeRepositoryProvider._();

/// Repositorio del Inicio.
///
/// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
/// nuevo, y el Inicio —que observa este provider— se recarga.

final class HomeRepositoryProvider
    extends $FunctionalProvider<HomeRepository, HomeRepository, HomeRepository>
    with $Provider<HomeRepository> {
  /// Repositorio del Inicio.
  ///
  /// Observa la identidad de sesion: entrar con otra cuenta arma un repositorio
  /// nuevo, y el Inicio —que observa este provider— se recarga.
  HomeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeRepositoryHash();

  @$internal
  @override
  $ProviderElement<HomeRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HomeRepository create(Ref ref) {
    return homeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeRepository>(value),
    );
  }
}

String _$homeRepositoryHash() => r'5bdde0ad682f647ec88a3300741c998d78738877';

/// Carrusel de Inicio del backend, o uno vacio con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el
/// repositorio vacio no puede colarse fuera de `dev`.

@ProviderFor(homeCarouselRepository)
final homeCarouselRepositoryProvider = HomeCarouselRepositoryProvider._();

/// Carrusel de Inicio del backend, o uno vacio con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el
/// repositorio vacio no puede colarse fuera de `dev`.

final class HomeCarouselRepositoryProvider
    extends
        $FunctionalProvider<
          HomeCarouselRepository,
          HomeCarouselRepository,
          HomeCarouselRepository
        >
    with $Provider<HomeCarouselRepository> {
  /// Carrusel de Inicio del backend, o uno vacio con `USE_FAKE_AUTH`.
  ///
  /// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que el
  /// repositorio vacio no puede colarse fuera de `dev`.
  HomeCarouselRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeCarouselRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeCarouselRepositoryHash();

  @$internal
  @override
  $ProviderElement<HomeCarouselRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HomeCarouselRepository create(Ref ref) {
    return homeCarouselRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeCarouselRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeCarouselRepository>(value),
    );
  }
}

String _$homeCarouselRepositoryHash() =>
    r'4a649cd0a2d86fd8ca447bc54de87dfa29b46995';
