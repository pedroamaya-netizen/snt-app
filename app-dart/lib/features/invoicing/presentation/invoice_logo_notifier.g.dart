// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoice_logo_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio del logo del contribuyente.

@ProviderFor(invoiceLogoRepository)
final invoiceLogoRepositoryProvider = InvoiceLogoRepositoryProvider._();

/// Repositorio del logo del contribuyente.

final class InvoiceLogoRepositoryProvider
    extends
        $FunctionalProvider<
          InvoiceLogoRepository,
          InvoiceLogoRepository,
          InvoiceLogoRepository
        >
    with $Provider<InvoiceLogoRepository> {
  /// Repositorio del logo del contribuyente.
  InvoiceLogoRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoiceLogoRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoiceLogoRepositoryHash();

  @$internal
  @override
  $ProviderElement<InvoiceLogoRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoiceLogoRepository create(Ref ref) {
    return invoiceLogoRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoiceLogoRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoiceLogoRepository>(value),
    );
  }
}

String _$invoiceLogoRepositoryHash() =>
    r'8db82561ff9e25efba886e8d229fec69bfb87f57';

/// El logo del contribuyente (Personalizacion, 11/12), guardado en memoria
/// mientras dure la sesion de la cuenta: el core lo sirve con `no-store` y
/// cada PDF lo necesita.
///
/// - Observa la cuenta y la sesion: otra identidad pide el suyo.
/// - Solo lo pide si el modulo dice `tieneLogo`; si el modulo no lo dice o
///   no se pudo leer, lo pide igual y un 404 es «sin logo».
/// - Sin reintento automatico: la pantalla ofrece «Reintentar».

@ProviderFor(InvoiceLogoNotifier)
final invoiceLogoProvider = InvoiceLogoNotifierProvider._();

/// El logo del contribuyente (Personalizacion, 11/12), guardado en memoria
/// mientras dure la sesion de la cuenta: el core lo sirve con `no-store` y
/// cada PDF lo necesita.
///
/// - Observa la cuenta y la sesion: otra identidad pide el suyo.
/// - Solo lo pide si el modulo dice `tieneLogo`; si el modulo no lo dice o
///   no se pudo leer, lo pide igual y un 404 es «sin logo».
/// - Sin reintento automatico: la pantalla ofrece «Reintentar».
final class InvoiceLogoNotifierProvider
    extends $AsyncNotifierProvider<InvoiceLogoNotifier, InvoiceLogo?> {
  /// El logo del contribuyente (Personalizacion, 11/12), guardado en memoria
  /// mientras dure la sesion de la cuenta: el core lo sirve con `no-store` y
  /// cada PDF lo necesita.
  ///
  /// - Observa la cuenta y la sesion: otra identidad pide el suyo.
  /// - Solo lo pide si el modulo dice `tieneLogo`; si el modulo no lo dice o
  ///   no se pudo leer, lo pide igual y un 404 es «sin logo».
  /// - Sin reintento automatico: la pantalla ofrece «Reintentar».
  InvoiceLogoNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'invoiceLogoProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoiceLogoNotifierHash();

  @$internal
  @override
  InvoiceLogoNotifier create() => InvoiceLogoNotifier();
}

String _$invoiceLogoNotifierHash() =>
    r'726042e0f9ed692091c384584f6e23000ec1a05a';

/// El logo del contribuyente (Personalizacion, 11/12), guardado en memoria
/// mientras dure la sesion de la cuenta: el core lo sirve con `no-store` y
/// cada PDF lo necesita.
///
/// - Observa la cuenta y la sesion: otra identidad pide el suyo.
/// - Solo lo pide si el modulo dice `tieneLogo`; si el modulo no lo dice o
///   no se pudo leer, lo pide igual y un 404 es «sin logo».
/// - Sin reintento automatico: la pantalla ofrece «Reintentar».

abstract class _$InvoiceLogoNotifier extends $AsyncNotifier<InvoiceLogo?> {
  FutureOr<InvoiceLogo?> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<InvoiceLogo?>, InvoiceLogo?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InvoiceLogo?>, InvoiceLogo?>,
              AsyncValue<InvoiceLogo?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// El PDF que se descarga de un documento, con el logo de la cuenta si es
/// propio ([issuerLogoFor]).

@ProviderFor(invoicePdfBuilder)
final invoicePdfBuilderProvider = InvoicePdfBuilderProvider._();

/// El PDF que se descarga de un documento, con el logo de la cuenta si es
/// propio ([issuerLogoFor]).

final class InvoicePdfBuilderProvider
    extends
        $FunctionalProvider<
          InvoicePdfBuilder,
          InvoicePdfBuilder,
          InvoicePdfBuilder
        >
    with $Provider<InvoicePdfBuilder> {
  /// El PDF que se descarga de un documento, con el logo de la cuenta si es
  /// propio ([issuerLogoFor]).
  InvoicePdfBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicePdfBuilderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicePdfBuilderHash();

  @$internal
  @override
  $ProviderElement<InvoicePdfBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoicePdfBuilder create(Ref ref) {
    return invoicePdfBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoicePdfBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoicePdfBuilder>(value),
    );
  }
}

String _$invoicePdfBuilderHash() => r'fbe339bfa7cc6ff08f57f13079e0d28035f13f37';
