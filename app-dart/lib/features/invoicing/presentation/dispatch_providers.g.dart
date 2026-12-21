// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dispatch_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de las ordenes de entrega y guias de despacho.

@ProviderFor(dispatchRepository)
final dispatchRepositoryProvider = DispatchRepositoryProvider._();

/// Repositorio de las ordenes de entrega y guias de despacho.

final class DispatchRepositoryProvider
    extends
        $FunctionalProvider<
          DispatchRepository,
          DispatchRepository,
          DispatchRepository
        >
    with $Provider<DispatchRepository> {
  /// Repositorio de las ordenes de entrega y guias de despacho.
  DispatchRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dispatchRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dispatchRepositoryHash();

  @$internal
  @override
  $ProviderElement<DispatchRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DispatchRepository create(Ref ref) {
    return dispatchRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DispatchRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DispatchRepository>(value),
    );
  }
}

String _$dispatchRepositoryHash() =>
    r'065e98ae0da182cdfee4a30b0934ef8f9d53e366';

/// Mis despachos con los filtros [type] y [status] (`null`: todos).
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.

@ProviderFor(dispatchList)
final dispatchListProvider = DispatchListFamily._();

/// Mis despachos con los filtros [type] y [status] (`null`: todos).
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.

final class DispatchListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Dispatch>>,
          List<Dispatch>,
          FutureOr<List<Dispatch>>
        >
    with $FutureModifier<List<Dispatch>>, $FutureProvider<List<Dispatch>> {
  /// Mis despachos con los filtros [type] y [status] (`null`: todos).
  ///
  /// Observa la cuenta de facturacion: un cambio de identidad la recarga.
  DispatchListProvider._({
    required DispatchListFamily super.from,
    required ({DispatchType? type, DispatchStatus? status}) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'dispatchListProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dispatchListHash();

  @override
  String toString() {
    return r'dispatchListProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<List<Dispatch>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Dispatch>> create(Ref ref) {
    final argument =
        this.argument as ({DispatchType? type, DispatchStatus? status});
    return dispatchList(ref, type: argument.type, status: argument.status);
  }

  @override
  bool operator ==(Object other) {
    return other is DispatchListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dispatchListHash() => r'2cdf7080fd7fb88de9b40af94bcdcd93bf4781f5';

/// Mis despachos con los filtros [type] y [status] (`null`: todos).
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.

final class DispatchListFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<Dispatch>>,
          ({DispatchType? type, DispatchStatus? status})
        > {
  DispatchListFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'dispatchListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Mis despachos con los filtros [type] y [status] (`null`: todos).
  ///
  /// Observa la cuenta de facturacion: un cambio de identidad la recarga.

  DispatchListProvider call({DispatchType? type, DispatchStatus? status}) =>
      DispatchListProvider._(
        argument: (type: type, status: status),
        from: this,
      );

  @override
  String toString() => r'dispatchListProvider';
}

/// Mis ordenes y guias vigentes pendientes de facturar (flujo unico,
/// `?facturacion=PENDIENTE` sin tipo): las que puede citar una factura o
/// proforma nueva. Un fallo deja la lista vacia (citar es opcional) y se
/// puede reintentar invalidando.

@ProviderFor(invoiceableDispatches)
final invoiceableDispatchesProvider = InvoiceableDispatchesProvider._();

/// Mis ordenes y guias vigentes pendientes de facturar (flujo unico,
/// `?facturacion=PENDIENTE` sin tipo): las que puede citar una factura o
/// proforma nueva. Un fallo deja la lista vacia (citar es opcional) y se
/// puede reintentar invalidando.

final class InvoiceableDispatchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Dispatch>>,
          List<Dispatch>,
          FutureOr<List<Dispatch>>
        >
    with $FutureModifier<List<Dispatch>>, $FutureProvider<List<Dispatch>> {
  /// Mis ordenes y guias vigentes pendientes de facturar (flujo unico,
  /// `?facturacion=PENDIENTE` sin tipo): las que puede citar una factura o
  /// proforma nueva. Un fallo deja la lista vacia (citar es opcional) y se
  /// puede reintentar invalidando.
  InvoiceableDispatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'invoiceableDispatchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$invoiceableDispatchesHash();

  @$internal
  @override
  $FutureProviderElement<List<Dispatch>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Dispatch>> create(Ref ref) {
    return invoiceableDispatches(ref);
  }
}

String _$invoiceableDispatchesHash() =>
    r'13d93f364412714eac9f8accf0644d328f788e60';

/// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
/// guias.

@ProviderFor(invoiceDeliveries)
final invoiceDeliveriesProvider = InvoiceDeliveriesFamily._();

/// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
/// guias.

final class InvoiceDeliveriesProvider
    extends
        $FunctionalProvider<
          AsyncValue<InvoiceDeliveries>,
          InvoiceDeliveries,
          FutureOr<InvoiceDeliveries>
        >
    with
        $FutureModifier<InvoiceDeliveries>,
        $FutureProvider<InvoiceDeliveries> {
  /// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
  /// guias.
  InvoiceDeliveriesProvider._({
    required InvoiceDeliveriesFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'invoiceDeliveriesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$invoiceDeliveriesHash();

  @override
  String toString() {
    return r'invoiceDeliveriesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<InvoiceDeliveries> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InvoiceDeliveries> create(Ref ref) {
    final argument = this.argument as String;
    return invoiceDeliveries(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is InvoiceDeliveriesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$invoiceDeliveriesHash() => r'4892904fccddccf3dd41bf0b51bd5e0de515d177';

/// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
/// guias.

final class InvoiceDeliveriesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<InvoiceDeliveries>, String> {
  InvoiceDeliveriesFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'invoiceDeliveriesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
  /// guias.

  InvoiceDeliveriesProvider call(String invoiceId) =>
      InvoiceDeliveriesProvider._(argument: invoiceId, from: this);

  @override
  String toString() => r'invoiceDeliveriesProvider';
}

/// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
/// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
/// emitirse, asi que ya no se registra a mano.

@ProviderFor(DispatchDetailNotifier)
final dispatchDetailProvider = DispatchDetailNotifierFamily._();

/// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
/// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
/// emitirse, asi que ya no se registra a mano.
final class DispatchDetailNotifierProvider
    extends $AsyncNotifierProvider<DispatchDetailNotifier, Dispatch> {
  /// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
  /// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
  /// emitirse, asi que ya no se registra a mano.
  DispatchDetailNotifierProvider._({
    required DispatchDetailNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'dispatchDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dispatchDetailNotifierHash();

  @override
  String toString() {
    return r'dispatchDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  DispatchDetailNotifier create() => DispatchDetailNotifier();

  @override
  bool operator ==(Object other) {
    return other is DispatchDetailNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dispatchDetailNotifierHash() =>
    r'9ae8d590ebc5c2874d3ba378294332db4b25882e';

/// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
/// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
/// emitirse, asi que ya no se registra a mano.

final class DispatchDetailNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          DispatchDetailNotifier,
          AsyncValue<Dispatch>,
          Dispatch,
          FutureOr<Dispatch>,
          String
        > {
  DispatchDetailNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'dispatchDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
  /// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
  /// emitirse, asi que ya no se registra a mano.

  DispatchDetailNotifierProvider call(String id) =>
      DispatchDetailNotifierProvider._(argument: id, from: this);

  @override
  String toString() => r'dispatchDetailProvider';
}

/// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
/// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
/// emitirse, asi que ya no se registra a mano.

abstract class _$DispatchDetailNotifier extends $AsyncNotifier<Dispatch> {
  late final _$args = ref.$arg as String;
  String get id => _$args;

  FutureOr<Dispatch> build(String id);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Dispatch>, Dispatch>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Dispatch>, Dispatch>,
              AsyncValue<Dispatch>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}

/// El envio de la entrega pendiente al salir del detalle.

@ProviderFor(dispatchDeliverySender)
final dispatchDeliverySenderProvider = DispatchDeliverySenderProvider._();

/// El envio de la entrega pendiente al salir del detalle.

final class DispatchDeliverySenderProvider
    extends
        $FunctionalProvider<
          DispatchDeliverySender,
          DispatchDeliverySender,
          DispatchDeliverySender
        >
    with $Provider<DispatchDeliverySender> {
  /// El envio de la entrega pendiente al salir del detalle.
  DispatchDeliverySenderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dispatchDeliverySenderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dispatchDeliverySenderHash();

  @$internal
  @override
  $ProviderElement<DispatchDeliverySender> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DispatchDeliverySender create(Ref ref) {
    return dispatchDeliverySender(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DispatchDeliverySender value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DispatchDeliverySender>(value),
    );
  }
}

String _$dispatchDeliverySenderHash() =>
    r'c60fd5cd7aa010673593b8ac4dadbff8be3a7851';

/// Respaldo del enlace de la factura con el despacho que cita.
///
/// Desde el flujo unico el core vincula el despacho en la misma transaccion
/// en que emite la factura, y `POST /dispatches/{id}/invoice` responde 200
/// sin cambios si ya esta vinculado a esa factura. Se conserva (decision
/// del 15/12) porque el core desplegado hoy es anterior y no vincula solo:
/// sin esta llamada la guia quedaria pendiente. Con el core nuevo es un
/// pedido de mas, inocuo, y sirve para recargar los listados. Se retira
/// cuando el flujo unico este desplegado.
///
/// Es de mejor esfuerzo: si falla, no se dice nada. Lo usan el asistente de
/// la factura y la conversion de una proforma.

@ProviderFor(guideInvoiceLinker)
final guideInvoiceLinkerProvider = GuideInvoiceLinkerProvider._();

/// Respaldo del enlace de la factura con el despacho que cita.
///
/// Desde el flujo unico el core vincula el despacho en la misma transaccion
/// en que emite la factura, y `POST /dispatches/{id}/invoice` responde 200
/// sin cambios si ya esta vinculado a esa factura. Se conserva (decision
/// del 15/12) porque el core desplegado hoy es anterior y no vincula solo:
/// sin esta llamada la guia quedaria pendiente. Con el core nuevo es un
/// pedido de mas, inocuo, y sirve para recargar los listados. Se retira
/// cuando el flujo unico este desplegado.
///
/// Es de mejor esfuerzo: si falla, no se dice nada. Lo usan el asistente de
/// la factura y la conversion de una proforma.

final class GuideInvoiceLinkerProvider
    extends
        $FunctionalProvider<
          GuideInvoiceLinker,
          GuideInvoiceLinker,
          GuideInvoiceLinker
        >
    with $Provider<GuideInvoiceLinker> {
  /// Respaldo del enlace de la factura con el despacho que cita.
  ///
  /// Desde el flujo unico el core vincula el despacho en la misma transaccion
  /// en que emite la factura, y `POST /dispatches/{id}/invoice` responde 200
  /// sin cambios si ya esta vinculado a esa factura. Se conserva (decision
  /// del 15/12) porque el core desplegado hoy es anterior y no vincula solo:
  /// sin esta llamada la guia quedaria pendiente. Con el core nuevo es un
  /// pedido de mas, inocuo, y sirve para recargar los listados. Se retira
  /// cuando el flujo unico este desplegado.
  ///
  /// Es de mejor esfuerzo: si falla, no se dice nada. Lo usan el asistente de
  /// la factura y la conversion de una proforma.
  GuideInvoiceLinkerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'guideInvoiceLinkerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$guideInvoiceLinkerHash();

  @$internal
  @override
  $ProviderElement<GuideInvoiceLinker> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GuideInvoiceLinker create(Ref ref) {
    return guideInvoiceLinker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GuideInvoiceLinker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GuideInvoiceLinker>(value),
    );
  }
}

String _$guideInvoiceLinkerHash() =>
    r'e6679811f2964354ff9d3af53bfe8067116b28cb';

/// El PDF que se descarga de un despacho, con el logo de la cuenta si es
/// propio (como los demas documentos).

@ProviderFor(dispatchPdfBuilder)
final dispatchPdfBuilderProvider = DispatchPdfBuilderProvider._();

/// El PDF que se descarga de un despacho, con el logo de la cuenta si es
/// propio (como los demas documentos).

final class DispatchPdfBuilderProvider
    extends
        $FunctionalProvider<
          DispatchPdfBuilder,
          DispatchPdfBuilder,
          DispatchPdfBuilder
        >
    with $Provider<DispatchPdfBuilder> {
  /// El PDF que se descarga de un despacho, con el logo de la cuenta si es
  /// propio (como los demas documentos).
  DispatchPdfBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dispatchPdfBuilderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dispatchPdfBuilderHash();

  @$internal
  @override
  $ProviderElement<DispatchPdfBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DispatchPdfBuilder create(Ref ref) {
    return dispatchPdfBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DispatchPdfBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DispatchPdfBuilder>(value),
    );
  }
}

String _$dispatchPdfBuilderHash() =>
    r'186fea8e9039649a2fb62e8d73691c76d9daaf1c';
