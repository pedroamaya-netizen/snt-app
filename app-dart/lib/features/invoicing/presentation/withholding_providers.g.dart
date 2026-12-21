// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'withholding_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de los comprobantes de retencion de IVA.

@ProviderFor(withholdingRepository)
final withholdingRepositoryProvider = WithholdingRepositoryProvider._();

/// Repositorio de los comprobantes de retencion de IVA.

final class WithholdingRepositoryProvider
    extends
        $FunctionalProvider<
          WithholdingRepository,
          WithholdingRepository,
          WithholdingRepository
        >
    with $Provider<WithholdingRepository> {
  /// Repositorio de los comprobantes de retencion de IVA.
  WithholdingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'withholdingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$withholdingRepositoryHash();

  @$internal
  @override
  $ProviderElement<WithholdingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WithholdingRepository create(Ref ref) {
    return withholdingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WithholdingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WithholdingRepository>(value),
    );
  }
}

String _$withholdingRepositoryHash() =>
    r'e985e597abcd40c99216bc5c80f1f84f75b4500a';

/// Los documentos recibidos con su estado de retencion, o `null` si la
/// cuenta no es agente de retencion (`NO_ES_AGENTE_RETENCION`). Cualquier
/// otro fallo se lanza.
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.

@ProviderFor(withholdingStates)
final withholdingStatesProvider = WithholdingStatesProvider._();

/// Los documentos recibidos con su estado de retencion, o `null` si la
/// cuenta no es agente de retencion (`NO_ES_AGENTE_RETENCION`). Cualquier
/// otro fallo se lanza.
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.

final class WithholdingStatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<WithholdingDocumentState>?>,
          List<WithholdingDocumentState>?,
          FutureOr<List<WithholdingDocumentState>?>
        >
    with
        $FutureModifier<List<WithholdingDocumentState>?>,
        $FutureProvider<List<WithholdingDocumentState>?> {
  /// Los documentos recibidos con su estado de retencion, o `null` si la
  /// cuenta no es agente de retencion (`NO_ES_AGENTE_RETENCION`). Cualquier
  /// otro fallo se lanza.
  ///
  /// Observa la cuenta de facturacion: un cambio de identidad la recarga.
  WithholdingStatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'withholdingStatesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$withholdingStatesHash();

  @$internal
  @override
  $FutureProviderElement<List<WithholdingDocumentState>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<WithholdingDocumentState>?> create(Ref ref) {
    return withholdingStates(ref);
  }
}

String _$withholdingStatesHash() => r'70c9b4b5c02d18ea3fa0e2c779ba1d210658edc0';

/// Si la cuenta es agente de retencion, segun el core. Un fallo al saberlo
/// cuenta como que no: es solo para mostrar u ocultar opciones (la
/// autorizacion la hace el core).

@ProviderFor(isWithholdingAgent)
final isWithholdingAgentProvider = IsWithholdingAgentProvider._();

/// Si la cuenta es agente de retencion, segun el core. Un fallo al saberlo
/// cuenta como que no: es solo para mostrar u ocultar opciones (la
/// autorizacion la hace el core).

final class IsWithholdingAgentProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Si la cuenta es agente de retencion, segun el core. Un fallo al saberlo
  /// cuenta como que no: es solo para mostrar u ocultar opciones (la
  /// autorizacion la hace el core).
  IsWithholdingAgentProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'isWithholdingAgentProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isWithholdingAgentHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return isWithholdingAgent(ref);
  }
}

String _$isWithholdingAgentHash() =>
    r'dea1cb23cd8bbe420c182bc7be52f20bc3ab3c95';

/// El comprobante [id], para el agente o para el proveedor.

@ProviderFor(withholdingVoucher)
final withholdingVoucherProvider = WithholdingVoucherFamily._();

/// El comprobante [id], para el agente o para el proveedor.

final class WithholdingVoucherProvider
    extends
        $FunctionalProvider<
          AsyncValue<WithholdingVoucher>,
          WithholdingVoucher,
          FutureOr<WithholdingVoucher>
        >
    with
        $FutureModifier<WithholdingVoucher>,
        $FutureProvider<WithholdingVoucher> {
  /// El comprobante [id], para el agente o para el proveedor.
  WithholdingVoucherProvider._({
    required WithholdingVoucherFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'withholdingVoucherProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$withholdingVoucherHash();

  @override
  String toString() {
    return r'withholdingVoucherProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<WithholdingVoucher> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<WithholdingVoucher> create(Ref ref) {
    final argument = this.argument as String;
    return withholdingVoucher(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is WithholdingVoucherProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$withholdingVoucherHash() =>
    r'2803c7281022cd33e724153f37f9af5d64420f51';

/// El comprobante [id], para el agente o para el proveedor.

final class WithholdingVoucherFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<WithholdingVoucher>, String> {
  WithholdingVoucherFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'withholdingVoucherProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El comprobante [id], para el agente o para el proveedor.

  WithholdingVoucherProvider call(String id) =>
      WithholdingVoucherProvider._(argument: id, from: this);

  @override
  String toString() => r'withholdingVoucherProvider';
}
