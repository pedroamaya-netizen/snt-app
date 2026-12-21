import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/situation_blocked.dart';

/// Traduce una [DioException] al [Failure] de dominio correspondiente.
///
/// Este es el **unico** lugar del proyecto donde se interpreta una excepcion de
/// `dio`. Lo usa el `ErrorInterceptor`; si necesitas mapear un caso nuevo,
/// agregalo aca y no en el repositorio de turno.
Failure mapDioException(DioException exception) {
  return switch (exception.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.transformTimeout => NetworkFailure(
      message: 'La conexión tardó demasiado. Intenta de nuevo.',
      cause: exception,
    ),
    DioExceptionType.connectionError => NetworkFailure(cause: exception),
    DioExceptionType.badCertificate => NetworkFailure(
      message: 'No pudimos verificar la identidad del servidor.',
      cause: exception,
    ),
    DioExceptionType.cancel => UnknownFailure(
      message: 'La operación fue cancelada.',
      cause: exception,
    ),
    DioExceptionType.badResponse => _mapStatusCode(exception),
    // `unknown` es el cajon de sastre de dio: incluye los SocketException que
    // no clasifico como connectionError.
    DioExceptionType.unknown => _mapUnknown(exception),
  };
}

Failure _mapUnknown(DioException exception) {
  final error = exception.error;
  final looksLikeNetwork =
      error != null && error.toString().contains('SocketException');

  return looksLikeNetwork
      ? NetworkFailure(cause: exception)
      : UnknownFailure(cause: exception);
}

Failure _mapStatusCode(DioException exception) {
  final response = exception.response;
  final statusCode = response?.statusCode;

  if (statusCode == null) {
    return UnknownFailure(cause: exception);
  }

  return switch (statusCode) {
    401 || 403 => UnauthorizedFailure(
      message: _serverCode(response) == SituationBlocked.code
          ? SituationBlocked.message
          : _serverMessage(response) ??
                'Tu sesión expiró. Inicia sesión de nuevo.',
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
    ),
    400 || 422 => ValidationFailure(
      message: _serverMessage(response) ?? 'Revisa los datos ingresados.',
      fieldErrors: _fieldErrors(response),
      remainingAttempts: _remainingAttempts(response),
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
    ),
    404 => NotFoundFailure(
      message: _serverMessage(response) ?? 'No encontramos lo que buscabas.',
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
    ),
    // 423: `signin` con el usuario bloqueado por claves erradas.
    423 || 429 => RateLimitedFailure(
      message:
          _serverMessage(response) ??
          'Hiciste demasiados intentos. Vuelve a intentarlo más tarde.',
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
      retryAfter: _retryAfter(response),
    ),
    >= 500 => ServerFailure(
      statusCode: statusCode,
      serverMessage: _serverMessage(response),
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
    ),
    _ => UnknownFailure(
      message: _serverMessage(response) ?? 'Ocurrió un error inesperado.',
      cause: exception,
      code: _serverCode(response),
      captchaRequired: _captchaRequired(response),
    ),
  };
}

/// Extrae `message` del contrato de error del backend:
/// `{ "code": "...", "message": "...", "details": { ... } }`.
///
/// Devuelve `null` si el body no tiene esa forma, para que el llamador use su
/// mensaje por defecto. Nunca confiamos en que el body sea el esperado: puede
/// venir HTML de un proxy, texto plano, o nada.
String? _serverMessage(Response<dynamic>? response) {
  final data = response?.data;
  if (data is! Map<String, dynamic>) return null;

  final message = data['message'];
  return message is String && message.isNotEmpty ? message : null;
}

/// Extrae `code`, el codigo estable del error, o `null` si no viene.
///
/// Los errores de seguridad del gateway (`problem+json`) no lo traen, salvo
/// uno: el corte por situacion bloqueada se reconoce por su `type` y sale
/// como [SituationBlocked.code], el mismo que manda auth-service.
String? _serverCode(Response<dynamic>? response) {
  final data = response?.data;
  if (data is! Map<String, dynamic>) return null;

  final code = data['code'];
  if (code is String && code.trim().isNotEmpty) return code.trim();
  return data['type'] == SituationBlocked.problemType
      ? SituationBlocked.code
      : null;
}

/// `true` si el cuerpo trae `captchaRequired: true`.
///
/// El backend solo lo manda con valor `true` y en errores: si falta o trae
/// otra cosa, no se pide el captcha.
bool _captchaRequired(Response<dynamic>? response) {
  final data = response?.data;
  return data is Map<String, dynamic> && data['captchaRequired'] == true;
}

/// Cuanto falta para poder reintentar, o `null` si el servidor no lo dice.
///
/// Primero la cabecera `Retry-After` en segundos: es relativa y no depende de
/// la hora del telefono. La forma con fecha HTTP no se usa (el backend no la
/// manda). Si falta o no es un entero positivo, `retryAvailableAt` del cuerpo
/// (ISO-8601 con offset) contra la hora local. Una espera ya cumplida da
/// `null`.
Duration? _retryAfter(Response<dynamic>? response) {
  final seconds = int.tryParse(
    response?.headers.value('retry-after')?.trim() ?? '',
  );
  if (seconds != null && seconds > 0) return Duration(seconds: seconds);

  final data = response?.data;
  if (data is! Map<String, dynamic>) return null;
  final at = data['retryAvailableAt'];
  final moment = at is String ? DateTime.tryParse(at) : null;
  if (moment == null) return null;

  final left = moment.difference(DateTime.now());
  return left > Duration.zero ? left : null;
}

/// Extrae `remainingAttempts`, o `null` si falta o no es un entero.
int? _remainingAttempts(Response<dynamic>? response) {
  final data = response?.data;
  if (data is! Map<String, dynamic>) return null;

  final left = data['remainingAttempts'];
  return left is int ? left : null;
}

/// Extrae `details` como mapa de campo -> mensajes.
///
/// Tolera que `details` falte, sea de otro tipo, o que los valores vengan como
/// string suelto en vez de lista.
Map<String, List<String>> _fieldErrors(Response<dynamic>? response) {
  final data = response?.data;
  if (data is! Map<String, dynamic>) return const {};

  final details = data['details'];
  if (details is! Map<String, dynamic>) return const {};

  final result = <String, List<String>>{};
  for (final entry in details.entries) {
    final value = entry.value;
    if (value is List) {
      result[entry.key] = value.map((item) => item.toString()).toList();
    } else if (value is String) {
      result[entry.key] = [value];
    }
  }
  return result;
}
