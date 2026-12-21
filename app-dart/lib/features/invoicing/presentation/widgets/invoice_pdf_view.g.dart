// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invoice_pdf_view.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Quien pasa a imagenes el PDF del comprobante de retencion: el mismo que
/// se descarga ([buildWithholdingPdf]). Los tests lo reemplazan.

@ProviderFor(withholdingPdfRenderer)
final withholdingPdfRendererProvider = WithholdingPdfRendererProvider._();

/// Quien pasa a imagenes el PDF del comprobante de retencion: el mismo que
/// se descarga ([buildWithholdingPdf]). Los tests lo reemplazan.

final class WithholdingPdfRendererProvider
    extends
        $FunctionalProvider<
          WithholdingPdfRenderer,
          WithholdingPdfRenderer,
          WithholdingPdfRenderer
        >
    with $Provider<WithholdingPdfRenderer> {
  /// Quien pasa a imagenes el PDF del comprobante de retencion: el mismo que
  /// se descarga ([buildWithholdingPdf]). Los tests lo reemplazan.
  WithholdingPdfRendererProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'withholdingPdfRendererProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$withholdingPdfRendererHash();

  @$internal
  @override
  $ProviderElement<WithholdingPdfRenderer> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WithholdingPdfRenderer create(Ref ref) {
    return withholdingPdfRenderer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WithholdingPdfRenderer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WithholdingPdfRenderer>(value),
    );
  }
}

String _$withholdingPdfRendererHash() =>
    r'abd8858670f01c308b3a71b28d72b9bd87f9ac0f';

/// Quien pasa el PDF a imagenes. Los tests lo reemplazan: el visor nativo no
/// existe en un test.
///
/// Lleva el logo de la cuenta en los documentos propios ([issuerLogoFor]).

@ProviderFor(invoicePdfRenderer)
final invoicePdfRendererProvider = InvoicePdfRendererProvider._();

/// Quien pasa el PDF a imagenes. Los tests lo reemplazan: el visor nativo no
/// existe en un test.
///
/// Lleva el logo de la cuenta en los documentos propios ([issuerLogoFor]).

final class InvoicePdfRendererProvider
    extends
        $FunctionalProvider<
          InvoicePdfRenderer,
          InvoicePdfRenderer,
          InvoicePdfRenderer
        >
    with $Provider<InvoicePdfRenderer> {
  /// Quien pasa el PDF a imagenes. Los tests lo reemplazan: el visor nativo no
  /// existe en un test.
  ///
  /// Lleva el logo de la cuenta en los documentos propios ([issuerLogoFor]).
  InvoicePdfRendererProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'invoicePdfRendererProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoicePdfRendererHash();

  @$internal
  @override
  $ProviderElement<InvoicePdfRenderer> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  InvoicePdfRenderer create(Ref ref) {
    return invoicePdfRenderer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(InvoicePdfRenderer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<InvoicePdfRenderer>(value),
    );
  }
}

String _$invoicePdfRendererHash() =>
    r'23d01b6bc66b93a6949ab8a7aa35f4ea1f6ebf79';
