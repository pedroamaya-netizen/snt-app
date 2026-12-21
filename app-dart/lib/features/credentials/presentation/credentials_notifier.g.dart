// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'credentials_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Comprobante de RIF del perfil activo.

@ProviderFor(TaxIdReceiptNotifier)
final taxIdReceiptProvider = TaxIdReceiptNotifierProvider._();

/// Comprobante de RIF del perfil activo.
final class TaxIdReceiptNotifierProvider
    extends $AsyncNotifierProvider<TaxIdReceiptNotifier, TaxIdReceipt> {
  /// Comprobante de RIF del perfil activo.
  TaxIdReceiptNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'taxIdReceiptProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$taxIdReceiptNotifierHash();

  @$internal
  @override
  TaxIdReceiptNotifier create() => TaxIdReceiptNotifier();
}

String _$taxIdReceiptNotifierHash() =>
    r'3d3ddc978f95bc466e20cedf0898401ed70a60a7';

/// Comprobante de RIF del perfil activo.

abstract class _$TaxIdReceiptNotifier extends $AsyncNotifier<TaxIdReceipt> {
  FutureOr<TaxIdReceipt> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<TaxIdReceipt>, TaxIdReceipt>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<TaxIdReceipt>, TaxIdReceipt>,
              AsyncValue<TaxIdReceipt>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
