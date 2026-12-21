// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contingency_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de las facturas de contingencia.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).

@ProviderFor(contingencyRepository)
final contingencyRepositoryProvider = ContingencyRepositoryProvider._();

/// Repositorio de las facturas de contingencia.
///
/// Usa el cliente compartido del facturador ([invoicingDioProvider]).

final class ContingencyRepositoryProvider
    extends
        $FunctionalProvider<
          ContingencyRepository,
          ContingencyRepository,
          ContingencyRepository
        >
    with $Provider<ContingencyRepository> {
  /// Repositorio de las facturas de contingencia.
  ///
  /// Usa el cliente compartido del facturador ([invoicingDioProvider]).
  ContingencyRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contingencyRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contingencyRepositoryHash();

  @$internal
  @override
  $ProviderElement<ContingencyRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ContingencyRepository create(Ref ref) {
    return contingencyRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContingencyRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContingencyRepository>(value),
    );
  }
}

String _$contingencyRepositoryHash() =>
    r'd1c002645817d2cfce553652e9c608d917953d77';

/// Las facturas de contingencia que registro la cuenta activa, la ultima
/// primero.
///
/// Observa la cuenta de facturacion: un cambio de perfil o de identidad la
/// recarga. Un fallo llega como `FailureException`.

@ProviderFor(ContingencyList)
final contingencyListProvider = ContingencyListProvider._();

/// Las facturas de contingencia que registro la cuenta activa, la ultima
/// primero.
///
/// Observa la cuenta de facturacion: un cambio de perfil o de identidad la
/// recarga. Un fallo llega como `FailureException`.
final class ContingencyListProvider
    extends $AsyncNotifierProvider<ContingencyList, List<FiscalDocument>> {
  /// Las facturas de contingencia que registro la cuenta activa, la ultima
  /// primero.
  ///
  /// Observa la cuenta de facturacion: un cambio de perfil o de identidad la
  /// recarga. Un fallo llega como `FailureException`.
  ContingencyListProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'contingencyListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contingencyListHash();

  @$internal
  @override
  ContingencyList create() => ContingencyList();
}

String _$contingencyListHash() => r'cf7756c9cc74eedb034a7a2501be0be0e1f2ab80';

/// Las facturas de contingencia que registro la cuenta activa, la ultima
/// primero.
///
/// Observa la cuenta de facturacion: un cambio de perfil o de identidad la
/// recarga. Un fallo llega como `FailureException`.

abstract class _$ContingencyList extends $AsyncNotifier<List<FiscalDocument>> {
  FutureOr<List<FiscalDocument>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<FiscalDocument>>, List<FiscalDocument>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<FiscalDocument>>,
                List<FiscalDocument>
              >,
              AsyncValue<List<FiscalDocument>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
