import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// Comprobantes de retencion de IVA del contribuyente de la sesion
/// (core-facturador, `/api/v1/me/retenciones`; el RIF sale del token).
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)` con el `detail` y el
/// `codigo` del core.
abstract interface class WithholdingRepository {
  /// Los documentos recibidos con su estado de retencion. Solo agentes: si
  /// no lo es, `Error` con codigo `NO_ES_AGENTE_RETENCION`. Un estado que
  /// esta version no conoce se descarta.
  Future<Result<List<WithholdingDocumentState>>> documentStates();

  /// Emite el comprobante sobre el documento recibido [documentId].
  ///
  /// [percentage] es `null` (el que corresponde segun el padron, o en una
  /// nota el de su factura) o `100` (subirlo). [authorization] es la firma
  /// del telefono sobre `withholdingSigningIntent` o la clave del
  /// certificado. [idempotencyKey] va en `Idempotency-Key`: un reintento con
  /// la misma devuelve el mismo comprobante.
  Future<Result<WithholdingVoucher>> issue({
    required String documentId,
    required int? percentage,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });

  /// Mis comprobantes desde [role], del mas reciente al mas antiguo.
  Future<Result<List<WithholdingVoucher>>> vouchers(WithholdingRole role);

  /// El comprobante [id] (agente o proveedor).
  Future<Result<WithholdingVoucher>> voucher(String id);

  /// El XML firmado del comprobante [id], tal cual.
  Future<Result<String>> voucherXml(String id);

  /// El TXT de la forma 35 del mes [period] (`AAAAMM`), de una [fortnight]
  /// o del mes completo si es `null`. Solo agentes.
  Future<Result<WithholdingTxtFile>> form35Txt({
    required String period,
    Fortnight? fortnight,
  });
}
