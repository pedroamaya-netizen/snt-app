import 'package:dio/dio.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';

/// Adjunta el [Failure] de dominio a cada [DioException] que sale del cliente.
///
/// Va **ultimo** en la cadena de interceptors, para que traduzca recien cuando
/// `AuthInterceptor` y `RetryInterceptor` ya agotaron sus intentos de
/// recuperacion. Traducir antes convertiria en error definitivo algo que el
/// reintento iba a resolver.
///
/// El `Failure` viaja en `DioException.error`, asi la capa `data` lo lee con
/// [failureFrom] sin volver a interpretar codigos HTTP. Ese es el sentido de
/// tener un unico lugar de traduccion.
class ErrorInterceptor extends Interceptor {
  /// Crea el interceptor.
  const ErrorInterceptor();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err.copyWith(error: mapDioException(err)));
  }
}

/// Recupera el [Failure] que [ErrorInterceptor] adjunto a una [DioException].
///
/// Si la excepcion no paso por el interceptor (por ejemplo, un cliente armado a
/// mano en un test), traduce en el momento en vez de devolver algo generico.
///
/// Uso tipico en un datasource o repositorio:
///
/// ```dart
/// try {
///   final dto = await _api.getMe();
///   return Success(dto.toEntity());
/// } on DioException catch (e) {
///   return Error(failureFrom(e));
/// }
/// ```
Failure failureFrom(DioException exception) {
  final error = exception.error;
  return error is Failure ? error : mapDioException(exception);
}
