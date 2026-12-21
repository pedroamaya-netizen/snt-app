// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dispatch_wizard_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// El asistente de la orden de entrega o la guia de despacho.
///
/// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
/// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
/// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
/// la llave del telefono sobre `dispatchSigningIntent` o con la clave.

@ProviderFor(DispatchWizardNotifier)
final dispatchWizardProvider = DispatchWizardNotifierFamily._();

/// El asistente de la orden de entrega o la guia de despacho.
///
/// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
/// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
/// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
/// la llave del telefono sobre `dispatchSigningIntent` o con la clave.
final class DispatchWizardNotifierProvider
    extends $AsyncNotifierProvider<DispatchWizardNotifier, DispatchWizardData> {
  /// El asistente de la orden de entrega o la guia de despacho.
  ///
  /// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
  /// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
  /// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
  /// la llave del telefono sobre `dispatchSigningIntent` o con la clave.
  DispatchWizardNotifierProvider._({
    required DispatchWizardNotifierFamily super.from,
    required String? super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'dispatchWizardProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dispatchWizardNotifierHash();

  @override
  String toString() {
    return r'dispatchWizardProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DispatchWizardNotifier create() => DispatchWizardNotifier();

  @override
  bool operator ==(Object other) {
    return other is DispatchWizardNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dispatchWizardNotifierHash() =>
    r'bd2d51f8350d01559c6cc6c9bb360edbcea08241';

/// El asistente de la orden de entrega o la guia de despacho.
///
/// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
/// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
/// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
/// la llave del telefono sobre `dispatchSigningIntent` o con la clave.

final class DispatchWizardNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DispatchWizardNotifier,
          AsyncValue<DispatchWizardData>,
          DispatchWizardData,
          FutureOr<DispatchWizardData>,
          String?
        > {
  DispatchWizardNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'dispatchWizardProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El asistente de la orden de entrega o la guia de despacho.
  ///
  /// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
  /// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
  /// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
  /// la llave del telefono sobre `dispatchSigningIntent` o con la clave.

  DispatchWizardNotifierProvider call(String? invoiceId) =>
      DispatchWizardNotifierProvider._(argument: invoiceId, from: this);

  @override
  String toString() => r'dispatchWizardProvider';
}

/// El asistente de la orden de entrega o la guia de despacho.
///
/// Con [invoiceId] es la orden de una factura: carga lo pendiente de cada
/// linea. Sin el (guia o traslado interno) carga al emisor, cuyo nombre y
/// domicilio viajan en el cuerpo. [issue] firma y emite como las notas: con
/// la llave del telefono sobre `dispatchSigningIntent` o con la clave.

abstract class _$DispatchWizardNotifier
    extends $AsyncNotifier<DispatchWizardData> {
  late final _$args = ref.$arg as String?;
  String? get invoiceId => _$args;

  FutureOr<DispatchWizardData> build(String? invoiceId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<DispatchWizardData>, DispatchWizardData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<DispatchWizardData>, DispatchWizardData>,
              AsyncValue<DispatchWizardData>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
