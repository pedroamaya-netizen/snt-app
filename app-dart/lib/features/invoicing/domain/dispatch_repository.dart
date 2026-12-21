import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Ordenes de entrega y guias de despacho del contribuyente de la sesion
/// (core-facturador, `/api/v1/me/despachos`; el emisor sale del token).
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)` con el `codigo` del
/// core y el texto de `dispatchErrorText`.
abstract interface class DispatchRepository {
  /// Mis despachos, del mas reciente al mas antiguo, filtrados por [type],
  /// [status] (el `estado` derivado) y [billing] (`facturacion`) si vienen.
  /// Uno de un tipo o estado desconocido se descarta.
  Future<Result<List<Dispatch>>> dispatches({
    DispatchType? type,
    DispatchStatus? status,
    DispatchBilling? billing,
  });

  /// El despacho [id] (emisor o destinatario).
  Future<Result<Dispatch>> dispatch(String id);

  /// El XML firmado del despacho [id], tal cual.
  Future<Result<String>> dispatchXml(String id);

  /// Emite [request]. [authorization] es la firma del telefono sobre
  /// `dispatchSigningIntent` o la clave del certificado; [idempotencyKey] va
  /// en `Idempotency-Key` (obligatoria con el telefono): la misma llave
  /// devuelve el mismo despacho.
  Future<Result<Dispatch>> issue(
    DispatchRequest request, {
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Registra la factura [invoiceId] que cita el despacho [guideId] (orden
  /// o guia). Desde el flujo unico el core vincula solo al emitir la
  /// factura y esto es idempotente (200 sin cambios si ya esta vinculada a
  /// esa factura); se conserva como respaldo para un core anterior.
  Future<Result<Dispatch>> registerInvoice(
    String guideId, {
    required String invoiceId,
  });

  /// Marca entregado el despacho [guideId], en cualquier facturacion.
  Future<Result<Dispatch>> markDelivered(String guideId);

  /// Anula el despacho [id] con el motivo [reason] (hasta 250, una linea).
  /// No lleva firma: el XML firmado se conserva.
  Future<Result<Dispatch>> voidDispatch(String id, {required String reason});

  /// Lo facturado, entregado y pendiente de la factura [invoiceId], con sus
  /// ordenes y guias.
  Future<Result<InvoiceDeliveries>> invoiceDeliveries(String invoiceId);
}
