import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Loguea requests, respuestas y errores. **Solo en debug.**
///
/// En release no se agrega al cliente (ver `buildDio`), asi que ni siquiera
/// existe el riesgo de que alguien active los logs por accidente en produccion.
///
/// Los headers sensibles se reemplazan por un marcador antes de imprimirse. Un
/// access token en los logs de la consola, en un crash report o en un bug
/// report adjuntado por un usuario es una fuga de credenciales.
class LoggingInterceptor extends Interceptor {
  /// Crea el interceptor.
  const LoggingInterceptor();

  /// Headers que nunca se imprimen con su valor real.
  static const _redactedHeaders = {
    'authorization',
    'cookie',
    'set-cookie',
    'x-hmac-client-id',
    'x-hmac-timestamp',
    'x-hmac-nonce',
    'x-hmac-signature',
  };

  static const _redaction = '***REDACTED***';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _log('--> ${options.method} ${_safeUri(options.uri)}');
    _log('    headers: ${_redact(options.headers)}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _log(
      '<-- ${response.statusCode} '
      '${response.requestOptions.method} '
      '${_safeUri(response.requestOptions.uri)}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(
      '<-- ERROR ${err.response?.statusCode ?? err.type.name} '
      '${err.requestOptions.method} ${_safeUri(err.requestOptions.uri)}',
    );
    handler.next(err);
  }

  Map<String, dynamic> _redact(Map<String, dynamic> headers) {
    return {
      for (final entry in headers.entries)
        entry.key: _redactedHeaders.contains(entry.key.toLowerCase())
            ? _redaction
            : entry.value,
    };
  }

  String _safeUri(Uri uri) {
    final safePath = uri.path.replaceFirst(
      RegExp(r'(/api/saime/verifications/)[^/]+$'),
      r'$1<transaction-code>',
    );
    return uri.replace(path: safePath).toString();
  }

  void _log(String message) {
    // Doble candado: el interceptor no se registra en release, y aun asi no
    // imprime nada si alguien lo agrega a mano.
    if (!kDebugMode) return;
    developer.log(message, name: 'http');
  }
}
