// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_tracking_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La politica de refresco del seguimiento.

@ProviderFor(trackingRefreshPolicy)
final trackingRefreshPolicyProvider = TrackingRefreshPolicyProvider._();

/// La politica de refresco del seguimiento.

final class TrackingRefreshPolicyProvider
    extends
        $FunctionalProvider<
          TrackingRefreshPolicy,
          TrackingRefreshPolicy,
          TrackingRefreshPolicy
        >
    with $Provider<TrackingRefreshPolicy> {
  /// La politica de refresco del seguimiento.
  TrackingRefreshPolicyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trackingRefreshPolicyProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trackingRefreshPolicyHash();

  @$internal
  @override
  $ProviderElement<TrackingRefreshPolicy> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TrackingRefreshPolicy create(Ref ref) {
    return trackingRefreshPolicy(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrackingRefreshPolicy value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrackingRefreshPolicy>(value),
    );
  }
}

String _$trackingRefreshPolicyHash() =>
    r'acbe778cbd0fd9720d5648c55f606c30581a5521';

/// El seguimiento del core de un documento emitido: emision, aviso por
/// correo al receptor y retencion del IVA.
///
/// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
/// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
/// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
/// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
/// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
/// refresco se detiene.

@ProviderFor(DocumentTrackingNotifier)
final documentTrackingProvider = DocumentTrackingNotifierFamily._();

/// El seguimiento del core de un documento emitido: emision, aviso por
/// correo al receptor y retencion del IVA.
///
/// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
/// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
/// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
/// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
/// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
/// refresco se detiene.
final class DocumentTrackingNotifierProvider
    extends
        $AsyncNotifierProvider<DocumentTrackingNotifier, DocumentTracking?> {
  /// El seguimiento del core de un documento emitido: emision, aviso por
  /// correo al receptor y retencion del IVA.
  ///
  /// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
  /// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
  /// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
  /// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
  /// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
  /// refresco se detiene.
  DocumentTrackingNotifierProvider._({
    required DocumentTrackingNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'documentTrackingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$documentTrackingNotifierHash();

  @override
  String toString() {
    return r'documentTrackingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DocumentTrackingNotifier create() => DocumentTrackingNotifier();

  @override
  bool operator ==(Object other) {
    return other is DocumentTrackingNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$documentTrackingNotifierHash() =>
    r'1be7df3f6037facbb65a65cc39ee18e046ca42d1';

/// El seguimiento del core de un documento emitido: emision, aviso por
/// correo al receptor y retencion del IVA.
///
/// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
/// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
/// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
/// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
/// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
/// refresco se detiene.

final class DocumentTrackingNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DocumentTrackingNotifier,
          AsyncValue<DocumentTracking?>,
          DocumentTracking?,
          FutureOr<DocumentTracking?>,
          String
        > {
  DocumentTrackingNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'documentTrackingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El seguimiento del core de un documento emitido: emision, aviso por
  /// correo al receptor y retencion del IVA.
  ///
  /// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
  /// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
  /// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
  /// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
  /// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
  /// refresco se detiene.

  DocumentTrackingNotifierProvider call(String id) =>
      DocumentTrackingNotifierProvider._(argument: id, from: this);

  @override
  String toString() => r'documentTrackingProvider';
}

/// El seguimiento del core de un documento emitido: emision, aviso por
/// correo al receptor y retencion del IVA.
///
/// Es secundario: cualquier fallo (tambien el 404 de un documento ajeno o
/// un gateway que todavia no tiene la ruta) da `null` y quien lo muestra se
/// calla. Mientras el aviso siga `PENDIENTE` lo vuelve a pedir cada
/// [TrackingRefreshPolicy.interval], hasta [TrackingRefreshPolicy.
/// maxRefreshes] veces; al salir de la pantalla el provider se descarta y el
/// refresco se detiene.

abstract class _$DocumentTrackingNotifier
    extends $AsyncNotifier<DocumentTracking?> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<DocumentTracking?> build(String id);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DocumentTracking?>, DocumentTracking?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DocumentTracking?>, DocumentTracking?>,
              AsyncValue<DocumentTracking?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
