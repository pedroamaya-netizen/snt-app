// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_detail_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El detalle de un documento para la cuenta de facturacion activa.
///
/// Decide si el documento es recibido (su emisor es otro RIF) y pide la
/// retencion si es una factura o una nota: su estado si lo recibi (como
/// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
/// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
/// rompe la pantalla. Un 404 del documento
/// dice [documentNotFoundMessage].

@ProviderFor(DocumentDetailNotifier)
final documentDetailProvider = DocumentDetailNotifierFamily._();

/// El detalle de un documento para la cuenta de facturacion activa.
///
/// Decide si el documento es recibido (su emisor es otro RIF) y pide la
/// retencion si es una factura o una nota: su estado si lo recibi (como
/// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
/// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
/// rompe la pantalla. Un 404 del documento
/// dice [documentNotFoundMessage].
final class DocumentDetailNotifierProvider
    extends $AsyncNotifierProvider<DocumentDetailNotifier, DocumentDetail> {
  /// El detalle de un documento para la cuenta de facturacion activa.
  ///
  /// Decide si el documento es recibido (su emisor es otro RIF) y pide la
  /// retencion si es una factura o una nota: su estado si lo recibi (como
  /// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
  /// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
  /// rompe la pantalla. Un 404 del documento
  /// dice [documentNotFoundMessage].
  DocumentDetailNotifierProvider._({
    required DocumentDetailNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'documentDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$documentDetailNotifierHash();

  @override
  String toString() {
    return r'documentDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DocumentDetailNotifier create() => DocumentDetailNotifier();

  @override
  bool operator ==(Object other) {
    return other is DocumentDetailNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$documentDetailNotifierHash() =>
    r'a79a6443c2ef3367465dbce51c32e9339b822fc4';

/// El detalle de un documento para la cuenta de facturacion activa.
///
/// Decide si el documento es recibido (su emisor es otro RIF) y pide la
/// retencion si es una factura o una nota: su estado si lo recibi (como
/// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
/// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
/// rompe la pantalla. Un 404 del documento
/// dice [documentNotFoundMessage].

final class DocumentDetailNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DocumentDetailNotifier,
          AsyncValue<DocumentDetail>,
          DocumentDetail,
          FutureOr<DocumentDetail>,
          String
        > {
  DocumentDetailNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'documentDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El detalle de un documento para la cuenta de facturacion activa.
  ///
  /// Decide si el documento es recibido (su emisor es otro RIF) y pide la
  /// retencion si es una factura o una nota: su estado si lo recibi (como
  /// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
  /// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
  /// rompe la pantalla. Un 404 del documento
  /// dice [documentNotFoundMessage].

  DocumentDetailNotifierProvider call(String id) =>
      DocumentDetailNotifierProvider._(argument: id, from: this);

  @override
  String toString() => r'documentDetailProvider';
}

/// El detalle de un documento para la cuenta de facturacion activa.
///
/// Decide si el documento es recibido (su emisor es otro RIF) y pide la
/// retencion si es una factura o una nota: su estado si lo recibi (como
/// agente) o el comprobante que me emitieron si lo emiti (como proveedor).
/// La retencion es secundaria: cualquier fallo suyo la deja en `null` y no
/// rompe la pantalla. Un 404 del documento
/// dice [documentNotFoundMessage].

abstract class _$DocumentDetailNotifier extends $AsyncNotifier<DocumentDetail> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<DocumentDetail> build(String id);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<DocumentDetail>, DocumentDetail>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DocumentDetail>, DocumentDetail>,
              AsyncValue<DocumentDetail>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
