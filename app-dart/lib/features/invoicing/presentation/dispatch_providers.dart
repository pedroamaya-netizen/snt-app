import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dispatch_api.dart';
import 'package:seniat/features/invoicing/data/dispatch_pdf.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/dispatch_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'dispatch_providers.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

T _valueOrThrow<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => throw FailureException(failure),
};

/// Repositorio de las ordenes de entrega y guias de despacho.
@Riverpod(keepAlive: true)
DispatchRepository dispatchRepository(Ref ref) =>
    DispatchApi(ref.watch(invoicingDioProvider));

/// Mis despachos con los filtros [type] y [status] (`null`: todos).
///
/// Observa la cuenta de facturacion: un cambio de identidad la recarga.
@Riverpod(retry: _noAutoRetry)
Future<List<Dispatch>> dispatchList(
  Ref ref, {
  DispatchType? type,
  DispatchStatus? status,
}) async {
  requireInvoicingAccount(ref);
  return _valueOrThrow(
    await ref
        .watch(dispatchRepositoryProvider)
        .dispatches(type: type, status: status),
  );
}

/// Mis ordenes y guias vigentes pendientes de facturar (flujo unico,
/// `?facturacion=PENDIENTE` sin tipo): las que puede citar una factura o
/// proforma nueva. Un fallo deja la lista vacia (citar es opcional) y se
/// puede reintentar invalidando.
@Riverpod(retry: _noAutoRetry)
Future<List<Dispatch>> invoiceableDispatches(Ref ref) async {
  requireInvoicingAccount(ref);
  final result = await ref
      .watch(dispatchRepositoryProvider)
      .dispatches(billing: DispatchBilling.pending);
  return switch (result) {
    Success(:final value) => pickInvoiceableDispatches(value),
    Error() => const [],
  };
}

/// Lo pendiente de entregar de la factura [invoiceId] y sus ordenes y
/// guias.
@Riverpod(retry: _noAutoRetry)
Future<InvoiceDeliveries> invoiceDeliveries(Ref ref, String invoiceId) async {
  requireInvoicingAccount(ref);
  return _valueOrThrow(
    await ref.watch(dispatchRepositoryProvider).invoiceDeliveries(invoiceId),
  );
}

/// El despacho [id] y sus transiciones del flujo unico: marcarlo entregado
/// y anularlo (orden o guia). La factura que lo cita lo vincula sola al
/// emitirse, asi que ya no se registra a mano.
@Riverpod(retry: _noAutoRetry)
class DispatchDetailNotifier extends _$DispatchDetailNotifier {
  @override
  Future<Dispatch> build(String id) async {
    requireInvoicingAccount(ref);
    return _valueOrThrow(
      await ref.watch(dispatchRepositoryProvider).dispatch(id),
    );
  }

  /// Lo marca entregado. `null` si salio bien; si no, el texto a mostrar.
  /// La pantalla lo llama recien al vencer «Deshacer» (U22).
  Future<String?> markDelivered() =>
      _transition(() => ref.read(dispatchRepositoryProvider).markDelivered(id));

  /// Lo anula con [reason]. `null` si salio bien; si no, el texto a
  /// mostrar.
  Future<String?> voidDispatch(String reason) => _transition(
    () => ref.read(dispatchRepositoryProvider).voidDispatch(id, reason: reason),
  );

  /// Hace la transicion y deja el despacho nuevo en el estado. Si otro
  /// pedido lo cambio a la vez (`DESPACHO_MODIFICADO`) o ya estaba en otro
  /// estado, lo vuelve a cargar para que la pantalla muestre lo de ahora.
  Future<String?> _transition(
    Future<Result<Dispatch>> Function() request,
  ) async {
    final result = await request();
    switch (result) {
      case Success(:final value):
        state = AsyncData(value);
        _refreshLists();
        return null;
      case Error(:final failure):
        if (failure.code
            case 'DESPACHO_MODIFICADO' ||
                'DESPACHO_YA_ENTREGADO' ||
                'DESPACHO_ANULADO' ||
                'DESPACHO_ENTREGADO' ||
                'DESPACHO_FACTURADO') {
          ref.invalidateSelf();
          _refreshLists();
        }
        return failure.message;
    }
  }

  void _refreshLists() {
    final current = state.value;
    ref
      ..invalidate(dispatchListProvider)
      ..invalidate(invoiceableDispatchesProvider);
    if (current?.invoice case final invoice? when current!.bornFromInvoice) {
      ref.invalidate(invoiceDeliveriesProvider(invoice.id));
    }
  }
}

/// Marca entregado el despacho [id] sin depender de la pantalla: la usa el
/// detalle cuando se cierra antes de que venza «Deshacer» (U22), con el
/// notifier ya desechado. Recarga los listados y el detalle.
typedef DispatchDeliverySender = Future<Result<Dispatch>> Function(String id);

/// El envio de la entrega pendiente al salir del detalle.
@Riverpod(keepAlive: true)
DispatchDeliverySender dispatchDeliverySender(Ref ref) => (id) async {
  final result = await ref.read(dispatchRepositoryProvider).markDelivered(id);
  ref
    ..invalidate(dispatchListProvider)
    ..invalidate(invoiceableDispatchesProvider)
    ..invalidate(dispatchDetailProvider(id));
  return result;
};

/// Registra en el despacho [guideId] (orden o guia) la factura [invoiceId]
/// recien emitida que lo cita. `true` si quedo registrada.
typedef GuideInvoiceLinker = Future<bool> Function({
  required String guideId,
  required String invoiceId,
});

/// Respaldo del enlace de la factura con el despacho que cita.
///
/// Desde el flujo unico el core vincula el despacho en la misma transaccion
/// en que emite la factura, y `POST /dispatches/{id}/invoice` responde 200
/// sin cambios si ya esta vinculado a esa factura. Se conserva (decision
/// del 15/12) porque el core desplegado hoy es anterior y no vincula solo:
/// sin esta llamada la guia quedaria pendiente. Con el core nuevo es un
/// pedido de mas, inocuo, y sirve para recargar los listados. RESPALDO
/// TEMPORAL: se retira en web y app (`linkGuideAfterIssue`) cuando el core
/// del flujo unico este en dev (ver HANDOFF).
///
/// Es de mejor esfuerzo: si falla, no se dice nada. Lo usan el asistente de
/// la factura y la conversion de una proforma.
@Riverpod(keepAlive: true)
GuideInvoiceLinker guideInvoiceLinker(Ref ref) =>
    ({required guideId, required invoiceId}) async {
      final Result<Dispatch> result;
      try {
        result = await ref
            .read(dispatchRepositoryProvider)
            .registerInvoice(guideId, invoiceId: invoiceId);
      } on Object {
        return false;
      }
      if (result is! Success<Dispatch>) return false;
      ref
        ..invalidate(invoiceableDispatchesProvider)
        ..invalidate(dispatchListProvider)
        ..invalidate(dispatchDetailProvider(guideId));
      return true;
    };

/// El PDF que se descarga de un despacho, con el logo de la cuenta si es
/// propio (como los demas documentos).
@Riverpod(keepAlive: true)
DispatchPdfBuilder dispatchPdfBuilder(Ref ref) => (dispatch) async {
  Uint8List? logo;
  final account = ref.read(invoicingAccountProvider);
  if (account != null &&
      isOwnDocumentIssuer(dispatch.issuer.taxId, account.taxId)) {
    try {
      logo = (await ref.read(invoiceLogoProvider.future))?.bytes;
    } on Object {
      logo = null;
    }
  }
  return buildDispatchPdf(dispatch, issuerLogo: logo);
};
