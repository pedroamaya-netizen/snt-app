// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'portfolio_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de la Cartelera.
///
/// Observa la identidad de la sesion: las obligaciones del contribuyente que
/// inicio sesion —persona o empresa— salen de la cuenta tributaria real. Sin
/// datos de demostracion salvo con `USE_FAKE_AUTH`.

@ProviderFor(portfolioRepository)
final portfolioRepositoryProvider = PortfolioRepositoryProvider._();

/// Repositorio de la Cartelera.
///
/// Observa la identidad de la sesion: las obligaciones del contribuyente que
/// inicio sesion —persona o empresa— salen de la cuenta tributaria real. Sin
/// datos de demostracion salvo con `USE_FAKE_AUTH`.

final class PortfolioRepositoryProvider
    extends
        $FunctionalProvider<
          PortfolioRepository,
          PortfolioRepository,
          PortfolioRepository
        >
    with $Provider<PortfolioRepository> {
  /// Repositorio de la Cartelera.
  ///
  /// Observa la identidad de la sesion: las obligaciones del contribuyente que
  /// inicio sesion —persona o empresa— salen de la cuenta tributaria real. Sin
  /// datos de demostracion salvo con `USE_FAKE_AUTH`.
  PortfolioRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'portfolioRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$portfolioRepositoryHash();

  @$internal
  @override
  $ProviderElement<PortfolioRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PortfolioRepository create(Ref ref) {
    return portfolioRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PortfolioRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PortfolioRepository>(value),
    );
  }
}

String _$portfolioRepositoryHash() =>
    r'c0278032ffdc7d1cdffeeae13ff21928a3c0109b';
