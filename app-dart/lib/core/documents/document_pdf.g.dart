// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_pdf.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El armador que usan "Descargar" y "Exportar".

@ProviderFor(documentPdfBuilder)
final documentPdfBuilderProvider = DocumentPdfBuilderProvider._();

/// El armador que usan "Descargar" y "Exportar".

final class DocumentPdfBuilderProvider
    extends
        $FunctionalProvider<
          DocumentPdfBuilder,
          DocumentPdfBuilder,
          DocumentPdfBuilder
        >
    with $Provider<DocumentPdfBuilder> {
  /// El armador que usan "Descargar" y "Exportar".
  DocumentPdfBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'documentPdfBuilderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$documentPdfBuilderHash();

  @$internal
  @override
  $ProviderElement<DocumentPdfBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DocumentPdfBuilder create(Ref ref) {
    return documentPdfBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DocumentPdfBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DocumentPdfBuilder>(value),
    );
  }
}

String _$documentPdfBuilderHash() =>
    r'd7f88e62dfcef913657ae371c1776dcc28c97a0d';
