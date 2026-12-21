// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'withholding_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El comprobante de retencion de un documento recibido por el agente.
///
/// Carga el documento, su estado de retencion, el comprobante si ya existe
/// y el modulo (para saber si el certificado esta activo). [issue] firma y
/// emite. Si la cuenta no es agente, el `build` falla con el texto de
/// `withholdingFailureMessage`.

@ProviderFor(WithholdingNotifier)
final withholdingProvider = WithholdingNotifierFamily._();

/// El comprobante de retencion de un documento recibido por el agente.
///
/// Carga el documento, su estado de retencion, el comprobante si ya existe
/// y el modulo (para saber si el certificado esta activo). [issue] firma y
/// emite. Si la cuenta no es agente, el `build` falla con el texto de
/// `withholdingFailureMessage`.
final class WithholdingNotifierProvider
    extends $AsyncNotifierProvider<WithholdingNotifier, WithholdingData> {
  /// El comprobante de retencion de un documento recibido por el agente.
  ///
  /// Carga el documento, su estado de retencion, el comprobante si ya existe
  /// y el modulo (para saber si el certificado esta activo). [issue] firma y
  /// emite. Si la cuenta no es agente, el `build` falla con el texto de
  /// `withholdingFailureMessage`.
  WithholdingNotifierProvider._({
    required WithholdingNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'withholdingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$withholdingNotifierHash();

  @override
  String toString() {
    return r'withholdingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  WithholdingNotifier create() => WithholdingNotifier();

  @override
  bool operator ==(Object other) {
    return other is WithholdingNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$withholdingNotifierHash() =>
    r'938c2c9800ca4ed045a8cf95cc19faa09af7c054';

/// El comprobante de retencion de un documento recibido por el agente.
///
/// Carga el documento, su estado de retencion, el comprobante si ya existe
/// y el modulo (para saber si el certificado esta activo). [issue] firma y
/// emite. Si la cuenta no es agente, el `build` falla con el texto de
/// `withholdingFailureMessage`.

final class WithholdingNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          WithholdingNotifier,
          AsyncValue<WithholdingData>,
          WithholdingData,
          FutureOr<WithholdingData>,
          String
        > {
  WithholdingNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'withholdingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El comprobante de retencion de un documento recibido por el agente.
  ///
  /// Carga el documento, su estado de retencion, el comprobante si ya existe
  /// y el modulo (para saber si el certificado esta activo). [issue] firma y
  /// emite. Si la cuenta no es agente, el `build` falla con el texto de
  /// `withholdingFailureMessage`.

  WithholdingNotifierProvider call(String documentId) =>
      WithholdingNotifierProvider._(argument: documentId, from: this);

  @override
  String toString() => r'withholdingProvider';
}

/// El comprobante de retencion de un documento recibido por el agente.
///
/// Carga el documento, su estado de retencion, el comprobante si ya existe
/// y el modulo (para saber si el certificado esta activo). [issue] firma y
/// emite. Si la cuenta no es agente, el `build` falla con el texto de
/// `withholdingFailureMessage`.

abstract class _$WithholdingNotifier extends $AsyncNotifier<WithholdingData> {
  late final _$args = ref.$arg as String;
  String get documentId => _$args;

  FutureOr<WithholdingData> build(String documentId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<WithholdingData>, WithholdingData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<WithholdingData>, WithholdingData>,
              AsyncValue<WithholdingData>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// Los documentos recibidos que esperan comprobante, o `null` si la cuenta
/// no es agente de retencion. El core no emite en lote: la pantalla abre
/// cada uno en `WithholdingScreen`.

@ProviderFor(withholdingBatch)
final withholdingBatchProvider = WithholdingBatchProvider._();

/// Los documentos recibidos que esperan comprobante, o `null` si la cuenta
/// no es agente de retencion. El core no emite en lote: la pantalla abre
/// cada uno en `WithholdingScreen`.

final class WithholdingBatchProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PendingWithholding>?>,
          List<PendingWithholding>?,
          FutureOr<List<PendingWithholding>?>
        >
    with
        $FutureModifier<List<PendingWithholding>?>,
        $FutureProvider<List<PendingWithholding>?> {
  /// Los documentos recibidos que esperan comprobante, o `null` si la cuenta
  /// no es agente de retencion. El core no emite en lote: la pantalla abre
  /// cada uno en `WithholdingScreen`.
  WithholdingBatchProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'withholdingBatchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$withholdingBatchHash();

  @$internal
  @override
  $FutureProviderElement<List<PendingWithholding>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<PendingWithholding>?> create(Ref ref) {
    return withholdingBatch(ref);
  }
}

String _$withholdingBatchHash() => r'29157bd57b884612e9510ef2e76b7df3cbe0ad9a';
