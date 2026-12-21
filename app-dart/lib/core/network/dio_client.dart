import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/logging_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/token_store.dart';

/// Timeout para establecer la conexion TCP/TLS.
const kConnectTimeout = Duration(seconds: 10);

/// Timeout entre bytes recibidos de la respuesta.
const kReceiveTimeout = Duration(seconds: 20);

/// Timeout para terminar de enviar el body.
const kSendTimeout = Duration(seconds: 20);

/// Timeout para enviar el body de una subida de archivos (la foto de la
/// cedula en multipart). Con [kSendTimeout] una foto de varios MB por una
/// red movil lenta se cortaba antes de terminar de subir. Se pasa por
/// `Options(sendTimeout: ...)` solo en esas peticiones.
const kUploadSendTimeout = Duration(seconds: 60);

/// Construye un [Dio] "pelado": timeouts, headers base y traduccion de errores,
/// pero **sin** [AuthInterceptor].
///
/// Es el cliente de lo que no lleva la sesion guardada: `POST /auth/logout`
/// con un token explicito (si pasara por el [AuthInterceptor], su 401 haria
/// el `forceLogout` que vuelve a llamarlo) y los servicios ajenos al gateway.
Dio buildBareDio({String? baseUrl}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
      // Timeouts explicitos: los defaults de dio son "sin limite", con lo cual
      // una request contra un servidor que no responde queda colgada para
      // siempre y el usuario ve un spinner eterno.
      connectTimeout: kConnectTimeout,
      receiveTimeout: kReceiveTimeout,
      sendTimeout: kSendTimeout,
      contentType: Headers.jsonContentType,
    ),
  );

  dio.interceptors.addAll([
    RetryInterceptor(client: dio),
    if (kDebugMode) const LoggingInterceptor(),
    const ErrorInterceptor(),
  ]);

  return dio;
}

/// Construye el [Dio] que usa toda la app.
///
/// Orden de los interceptors, que importa:
///
/// 0. [HmacInterceptor] — solo si se lo pasa, y solo sobre las peticiones
///    marcadas. Va primero porque firma el cuerpo definitivo: cualquier
///    interceptor que lo modificara despues invalidaria la firma.
/// 1. [AuthInterceptor] — pone el token antes que nadie mire la request, y en
///    `onError` es el primero en ver un 401: reintenta con el token guardado
///    si una rotacion lo cambio, o cierra la sesion.
/// 2. [RetryInterceptor] — despues de auth: un 401 no se reintenta por
///    backoff.
/// 3. [LoggingInterceptor] — solo en debug, y despues de auth para que loguee
///    la request tal como sale (con el header ya redactado).
/// 4. [ErrorInterceptor] — ultimo: traduce a `Failure` recien cuando los dos
///    mecanismos de recuperacion se dieron por vencidos.
Dio buildDio({
  required TokenStore tokenStore,
  required SessionController sessionController,
  SessionExpiry? sessionExpiry,
  HmacInterceptor? hmac,
  String? baseUrl,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
      connectTimeout: kConnectTimeout,
      receiveTimeout: kReceiveTimeout,
      sendTimeout: kSendTimeout,
      contentType: Headers.jsonContentType,
    ),
  );

  dio.interceptors.addAll([
    // Va primero de todos: firma sobre el cuerpo definitivo, y ningun otro
    // interceptor debe poder tocarlo despues. Si `RetryInterceptor` reintenta,
    // la peticion vuelve a pasar por aca y se firma de nuevo — que es lo
    // correcto, porque el nonce es de un solo uso y el timestamp caduca.
    ?hmac,
    AuthInterceptor(
      tokenStore: tokenStore,
      sessionController: sessionController,
      // El reintento con el token rotado sale por este mismo cliente. No hay
      // bucle: AuthInterceptor marca la request como ya reintentada.
      retryClient: dio,
      sessionExpiry: sessionExpiry,
    ),
    RetryInterceptor(client: dio),
    if (kDebugMode) const LoggingInterceptor(),
    const ErrorInterceptor(),
  ]);

  return dio;
}

// ---------------------------------------------------------------------------
// Certificate pinning (no implementado todavia)
// ---------------------------------------------------------------------------
//
// El punto de enganche es aca, sobre el HttpClientAdapter del Dio que devuelve
// buildDio(), y tambien sobre el de buildBareDio(): si se pinea uno solo, el
// logout y los servicios que van por el cliente pelado quedan como agujero.
//
// Boceto con IOHttpClientAdapter:
//
//   dio.httpClientAdapter = IOHttpClientAdapter(
//     createHttpClient: () => HttpClient(
//       context: SecurityContext(withTrustedRoots: false)
//         ..setTrustedCertificatesBytes(certificateBytes),
//     ),
//     validateCertificate: (cert, host, port) =>
//         cert != null && sha256.convert(cert.der).toString() == kPinnedSpki,
//   );
//
// Antes de implementarlo hay que resolver la rotacion: pinear un solo
// certificado deja la app inutilizable el dia que el backend lo renueve. Lo
// habitual es pinear la clave publica (SPKI) e incluir al menos un pin de
// respaldo, mas una fecha de caducidad del pin. Ver la seccion de seguridad del
// README.
