// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'note_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// La nota de credito o de debito sobre una factura.
///
/// Carga la factura, las notas de credito ya emitidas (para el tope) y el
/// modulo (para saber si el certificado del servidor esta activo; de la
/// lectura compartida, ver `InvoicingModuleCache`). [issue]
/// firma y emite.

@ProviderFor(NoteNotifier)
final noteProvider = NoteNotifierFamily._();

/// La nota de credito o de debito sobre una factura.
///
/// Carga la factura, las notas de credito ya emitidas (para el tope) y el
/// modulo (para saber si el certificado del servidor esta activo; de la
/// lectura compartida, ver `InvoicingModuleCache`). [issue]
/// firma y emite.
final class NoteNotifierProvider
    extends $AsyncNotifierProvider<NoteNotifier, NoteFormData> {
  /// La nota de credito o de debito sobre una factura.
  ///
  /// Carga la factura, las notas de credito ya emitidas (para el tope) y el
  /// modulo (para saber si el certificado del servidor esta activo; de la
  /// lectura compartida, ver `InvoicingModuleCache`). [issue]
  /// firma y emite.
  NoteNotifierProvider._({
    required NoteNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'noteProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$noteNotifierHash();

  @override
  String toString() {
    return r'noteProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  NoteNotifier create() => NoteNotifier();

  @override
  bool operator ==(Object other) {
    return other is NoteNotifierProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$noteNotifierHash() => r'0ad7ac5de40d670f7a11ebe76a18cdcda4c2ce8f';

/// La nota de credito o de debito sobre una factura.
///
/// Carga la factura, las notas de credito ya emitidas (para el tope) y el
/// modulo (para saber si el certificado del servidor esta activo; de la
/// lectura compartida, ver `InvoicingModuleCache`). [issue]
/// firma y emite.

final class NoteNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          NoteNotifier,
          AsyncValue<NoteFormData>,
          NoteFormData,
          FutureOr<NoteFormData>,
          String
        > {
  NoteNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'noteProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La nota de credito o de debito sobre una factura.
  ///
  /// Carga la factura, las notas de credito ya emitidas (para el tope) y el
  /// modulo (para saber si el certificado del servidor esta activo; de la
  /// lectura compartida, ver `InvoicingModuleCache`). [issue]
  /// firma y emite.

  NoteNotifierProvider call(String invoiceId) =>
      NoteNotifierProvider._(argument: invoiceId, from: this);

  @override
  String toString() => r'noteProvider';
}

/// La nota de credito o de debito sobre una factura.
///
/// Carga la factura, las notas de credito ya emitidas (para el tope) y el
/// modulo (para saber si el certificado del servidor esta activo; de la
/// lectura compartida, ver `InvoicingModuleCache`). [issue]
/// firma y emite.

abstract class _$NoteNotifier extends $AsyncNotifier<NoteFormData> {
  late final _$args = ref.$arg as String;
  String get invoiceId => _$args;

  FutureOr<NoteFormData> build(String invoiceId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<NoteFormData>, NoteFormData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<NoteFormData>, NoteFormData>,
              AsyncValue<NoteFormData>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
