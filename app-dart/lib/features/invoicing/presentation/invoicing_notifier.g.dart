// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoicing_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La cuenta de facturacion del perfil activo, o `null` si el perfil personal
/// no tiene identidad de sesion.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// no pasa por `unauthenticated`. No lanza: Riverpod 3 envuelve lo que lanza
/// un provider al leerlo desde otro; quien la necesita usa
/// [requireInvoicingAccount].

@ProviderFor(invoicingAccount)
final invoicingAccountProvider = InvoicingAccountProvider._();

/// La cuenta de facturacion del perfil activo, o `null` si el perfil personal
/// no tiene identidad de sesion.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// no pasa por `unauthenticated`. No lanza: Riverpod 3 envuelve lo que lanza
/// un provider al leerlo desde otro; quien la necesita usa
/// [requireInvoicingAccount].

final class InvoicingAccountProvider
    extends
        $FunctionalProvider<
          InvoicingAccount?,
          InvoicingAccount?,
          InvoicingAccount?
        >
    with $Provider<InvoicingAccount?> {
  /// La cuenta de facturacion del perfil activo, o `null` si el perfil personal
  /// no tiene identidad de sesion.
  ///
  /// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
  /// no pasa por `unauthenticated`. No lanza: Riverpod 3 envuelve lo que lanza
  /// un provider al leerlo desde otro; quien la necesita usa
  /// [requireInvoicingAccount].
  InvoicingAccountProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicingAccountProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingAccountHash();

  @$internal
  @override
  $ProviderElement<InvoicingAccount?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoicingAccount? create(Ref ref) {
    return invoicingAccount(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoicingAccount? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoicingAccount?>(value),
    );
  }
}

String _$invoicingAccountHash() => r'f0e5a42822584c5b79021da512735f60ae444952';

/// El inicio de la facturacion del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// (`signin-switch`) no pasa por `unauthenticated`, asi que sin observar
/// `sessionTaxpayerProvider` se quedaria con los documentos del RIF anterior.
///
/// Carga en paralelo el modulo (de la lectura compartida, ver
/// `InvoicingModuleCache`), los emitidos, los recibidos y el estado de
/// las retenciones. Esta ultima es secundaria: un RIF que no es agente de
/// retencion recibe 422, y cualquier fallo suyo deja el mapa vacio en vez de
/// romper la pantalla.

@ProviderFor(InvoicingHomeNotifier)
final invoicingHomeProvider = InvoicingHomeNotifierProvider._();

/// El inicio de la facturacion del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// (`signin-switch`) no pasa por `unauthenticated`, asi que sin observar
/// `sessionTaxpayerProvider` se quedaria con los documentos del RIF anterior.
///
/// Carga en paralelo el modulo (de la lectura compartida, ver
/// `InvoicingModuleCache`), los emitidos, los recibidos y el estado de
/// las retenciones. Esta ultima es secundaria: un RIF que no es agente de
/// retencion recibe 422, y cualquier fallo suyo deja el mapa vacio en vez de
/// romper la pantalla.
final class InvoicingHomeNotifierProvider
    extends $AsyncNotifierProvider<InvoicingHomeNotifier, InvoicingHome> {
  /// El inicio de la facturacion del perfil activo.
  ///
  /// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
  /// (`signin-switch`) no pasa por `unauthenticated`, asi que sin observar
  /// `sessionTaxpayerProvider` se quedaria con los documentos del RIF anterior.
  ///
  /// Carga en paralelo el modulo (de la lectura compartida, ver
  /// `InvoicingModuleCache`), los emitidos, los recibidos y el estado de
  /// las retenciones. Esta ultima es secundaria: un RIF que no es agente de
  /// retencion recibe 422, y cualquier fallo suyo deja el mapa vacio en vez de
  /// romper la pantalla.
  InvoicingHomeNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'invoicingHomeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicingHomeNotifierHash();

  @$internal
  @override
  InvoicingHomeNotifier create() => InvoicingHomeNotifier();
}

String _$invoicingHomeNotifierHash() =>
    r'e1f3d9bb1363fc9a93f4df061ae3e2dc6c025526';

/// El inicio de la facturacion del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**: un cambio de identidad
/// (`signin-switch`) no pasa por `unauthenticated`, asi que sin observar
/// `sessionTaxpayerProvider` se quedaria con los documentos del RIF anterior.
///
/// Carga en paralelo el modulo (de la lectura compartida, ver
/// `InvoicingModuleCache`), los emitidos, los recibidos y el estado de
/// las retenciones. Esta ultima es secundaria: un RIF que no es agente de
/// retencion recibe 422, y cualquier fallo suyo deja el mapa vacio en vez de
/// romper la pantalla.

abstract class _$InvoicingHomeNotifier extends $AsyncNotifier<InvoicingHome> {
  FutureOr<InvoicingHome> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<InvoicingHome>, InvoicingHome>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InvoicingHome>, InvoicingHome>,
              AsyncValue<InvoicingHome>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
