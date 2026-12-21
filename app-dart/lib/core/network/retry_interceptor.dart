import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';

/// Reintenta requests que fallaron por causas transitorias.
///
/// Politica, deliberadamente conservadora:
/// - **Solo** errores de conexion (sin red, DNS, timeouts) y respuestas 5xx.
/// - **Nunca** 4xx: un 400 o un 422 van a fallar igual la segunda vez, y
///   reintentar un 401 pisaria el trabajo del `AuthInterceptor`.
/// - **Nunca** metodos no idempotentes por defecto. Un `POST` reintentado puede
///   duplicar un pago o un tramite; que el server haya respondido 503 no
///   garantiza que no haya procesado la operacion.
/// - Maximo [maxAttempts] intentos en total (el original mas los reintentos).
/// - Backoff exponencial: 400ms, 800ms, 1600ms.
class RetryInterceptor extends Interceptor {
  /// Crea el interceptor.
  RetryInterceptor({
    required this._client,
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 400),
  });

  /// Marca en `RequestOptions.extra` con la cantidad de intentos consumidos.
  static const _attemptKey = 'retry.attempt';

  /// Marca en `RequestOptions.extra` para habilitar reintentos en un metodo no
  /// idempotente puntual, cuando se sabe que el endpoint es seguro de repetir.
  static const idempotentFlag = 'retry.idempotent';

  /// Marca en `RequestOptions.extra` para que una request **nunca** se
  /// reintente, aunque su metodo sea idempotente.
  ///
  /// Existe para escrituras que el protocolo da por repetibles y el negocio
  /// no: un `PUT` al padron audita y renueva el certificado electronico en
  /// cada intento. Gana sobre [idempotentFlag].
  static const noRetryFlag = 'retry.never';

  /// Metodos que se pueden repetir sin efectos secundarios.
  static const _idempotentMethods = {'GET', 'HEAD', 'OPTIONS', 'PUT', 'DELETE'};

  /// Cantidad total de intentos, incluyendo el original.
  final int maxAttempts;

  /// Demora del primer reintento. Se duplica en cada intento siguiente.
  final Duration baseDelay;

  final Dio _client;

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;

    if (!_shouldRetry(err) || attempt + 1 >= maxAttempts) {
      return handler.next(err);
    }

    await Future<void>.delayed(_delayFor(attempt));

    try {
      final response = await _client.fetch<dynamic>(
        err.requestOptions..extra[_attemptKey] = attempt + 1,
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Backoff exponencial: baseDelay * 2^intento.
  Duration _delayFor(int attempt) => Duration(
    milliseconds: baseDelay.inMilliseconds * pow(2, attempt).toInt(),
  );

  bool _shouldRetry(DioException err) {
    if (!_isRetryableMethod(err.requestOptions)) return false;

    final statusCode = err.response?.statusCode;
    if (statusCode != null) {
      // Solo 5xx. Cualquier 4xx es un problema del pedido y no se arregla
      // repitiendolo.
      return statusCode >= 500;
    }

    return switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout ||
      DioExceptionType.connectionError => true,
      DioExceptionType.badCertificate ||
      DioExceptionType.cancel ||
      DioExceptionType.badResponse => false,
      // `unknown` incluye SocketException sin clasificar.
      DioExceptionType.unknown =>
        err.error?.toString().contains('SocketException') ?? false,
    };
  }

  bool _isRetryableMethod(RequestOptions options) {
    if (options.extra[noRetryFlag] == true) return false;
    if (options.extra[idempotentFlag] == true) return true;
    return _idempotentMethods.contains(options.method.toUpperCase());
  }
}
