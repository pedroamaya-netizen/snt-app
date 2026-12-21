import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/recovery/data/recovery_rejections.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Cuando el envio del codigo no respondio a tiempo. El envio es sincrono con
/// el proveedor: un timeout no garantiza que el mensaje no haya salido.
const recoveryDeliveryUncertainMessage =
    'Puede que el código haya llegado. Si no, pide otro.';

/// Ejecuta un paso de cualquiera de las dos recuperaciones y traduce lo que
/// salga mal.
///
/// Aca muere todo `DioException`. Lo que el backend rechaza por un motivo
/// conocido sale como [RecoveryRejected] con el texto del servidor, que ya
/// esta escrito para el contribuyente; lo demas sale como [RecoveryFailed].
///
/// El texto se lee del cuerpo crudo y no de `failureFrom`: `mapDioException`
/// descarta el `message` de los 5xx, y los 503 del envio de codigos y el 500
/// del cambio de clave significan cosas distintas.
///
/// [onTimeout] es el rechazo para un timeout (el envio del codigo) y
/// [forbidden] el motivo de un 403. [sendsCode] marca un envio de codigo:
/// su `503 OTP_ATTEMPTS_UNAVAILABLE` dice que no salio nada, no que se
/// reintente con el mismo codigo.
///
/// Cada rechazo conserva `captchaRequired` (captcha por riesgo, 2026-11-23):
/// es lo que enciende el captcha para el proximo intento. El `503
/// CAPTCHA_RISK_UNAVAILABLE` sale con su propio texto: el generico de un 5xx
/// no dice que se puede reintentar. Un codigo de contacto errado
/// (`OTP_INVALID`) dice cuantos intentos quedan ([ContactOtp]).
Future<RecoveryReply<T>> guardRecoveryCall<T>(
  Future<T> Function() operation, {
  RecoveryRejected<Never>? onTimeout,
  RecoveryRejection? forbidden,
  bool sendsCode = false,
}) async {
  try {
    return RecoveryOk(await operation());
  } on DioException catch (exception) {
    final status = exception.response?.statusCode;
    final message = _serverMessage(exception);
    final code = _serverCode(exception);
    final captchaRequired = _captchaRequired(exception);

    if (onTimeout != null && _isTimeout(exception)) {
      return RecoveryRejected(onTimeout.reason, onTimeout.message);
    }
    if (forbidden != null && status == 403) {
      return RecoveryRejected(
        forbidden,
        message ?? failureFrom(exception).message,
        captchaRequired: captchaRequired,
      );
    }
    if (code == RiskCaptcha.riskUnavailableCode) {
      return RecoveryFailed(
        ServerFailure(
          statusCode: status ?? 503,
          message: RiskCaptcha.riskUnavailableMessage,
          serverMessage: message,
          cause: exception,
          code: code,
        ),
      );
    }

    final reason = recognizeRejection(
      status: status,
      message: message,
      code: code,
    );
    if (reason != null && message != null) {
      final remaining = _remainingAttempts(exception);
      return RecoveryRejected(
        reason,
        code == ContactOtp.invalidCode
            ? ContactOtp.wrongCodeMessage(remaining)
            : message,
        captchaRequired: captchaRequired,
        remainingAttempts: remaining,
      );
    }
    return RecoveryFailed(
      ContactOtp.localized(failureFrom(exception), sending: sendsCode),
    );
  } on Object catch (error, stackTrace) {
    // Un contrato que cambio revienta en el `fromJson`, que no lanza
    // `DioException`. Dejarlo escapar seria un crash por un campo renombrado.
    return RecoveryFailed(
      UnknownFailure(
        message: 'La respuesta del servidor no tiene el formato esperado.',
        cause: (error, stackTrace),
      ),
    );
  }
}

bool _isTimeout(DioException exception) => switch (exception.type) {
  DioExceptionType.connectionTimeout ||
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout => true,
  _ => false,
};

String? _serverMessage(DioException exception) =>
    _serverField(exception, 'message');

/// `code` del cuerpo crudo, por la misma razon que el texto: tambien hace
/// falta en los 5xx.
String? _serverCode(DioException exception) => _serverField(exception, 'code');

/// `remainingAttempts` del cuerpo, o `null` si falta o no es un entero.
int? _remainingAttempts(DioException exception) {
  final data = exception.response?.data;
  if (data is! Map) return null;
  final left = data['remainingAttempts'];
  return left is int ? left : null;
}

/// `captchaRequired` del cuerpo: solo cuenta con valor `true`.
bool _captchaRequired(DioException exception) {
  final data = exception.response?.data;
  return data is Map && data['captchaRequired'] == true;
}

String? _serverField(DioException exception, String name) {
  final data = exception.response?.data;
  if (data is! Map) return null;
  final value = data[name];
  return value is String && value.isNotEmpty ? value : null;
}
