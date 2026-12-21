import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_withholding.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';

/// La retencion de ISLR sobre documentos recibidos (Decreto 1.808).
///
/// La regla fiscal (quien retiene, la base, el sustraendo, el numero) la
/// decide el core; la app muestra y firma. Nunca lanza: todo fallo vuelve
/// como `Error(Failure)` con el `detail` y el `codigo` del core.
abstract interface class IslrWithholdingRepository {
  /// El estado de la retencion de ISLR del documento recibido [documentId].
  /// `null` si el core todavia no publica este servicio. Si la cuenta no
  /// retiene ISLR, `Error` con codigo `NO_ES_AGENTE_RETENCION_ISLR`.
  Future<Result<IslrWithholdingState?>> state(String documentId);

  /// El calculo del core para el [concept] y el [percentage] sobre el
  /// documento [documentId].
  Future<Result<IslrCalculation>> calculate({
    required String documentId,
    required String concept,
    required int percentage,
  });

  /// Emite el comprobante con el [concept] y el [percentage] elegidos.
  /// [withheldCents] es lo que se vio y se firmo: si cambio, el core
  /// rechaza con `MONTO_DESACTUALIZADO`. [authorization] es la firma del
  /// telefono sobre `islrWithholdingSigningIntent` o la clave del
  /// certificado; [idempotencyKey] va en `Idempotency-Key`.
  Future<Result<IslrVoucher>> issue({
    required String documentId,
    required String concept,
    required int percentage,
    required int withheldCents,
    required ConversionAuthorization authorization,
    required String idempotencyKey,
  });
}
