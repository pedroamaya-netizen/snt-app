import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:seniat/core/network/hmac_signer.dart';

/// Firma con HMAC las peticiones marcadas para ello.
///
/// Solo toca las que llevan [signFlag] en `Options.extra`: el resto de la API
/// se autentica con el JWT del usuario y firmarlas ademas no aportaria nada.
///
/// **Firma exactamente lo que envia.** El cuerpo se serializa aca, una sola
/// vez, y se reemplaza `options.data` por esa misma cadena. Sin eso habria dos
/// serializaciones —la que se firma y la que dio manda despues— y bastaria una
/// diferencia de espaciado o de orden de claves para que el backend calculara
/// otro hash y respondiera 401 sin decir por que.
class HmacInterceptor extends Interceptor {
  /// Crea el interceptor.
  HmacInterceptor({
    required this.signer,
    this.maxClockSkew = defaultSkew,
  });

  /// Marca en `Options.extra` que una peticion debe ir firmada.
  static const signFlag = 'hmac.sign';

  /// Marca que deja el interceptor cuando sospecha del reloj del dispositivo.
  ///
  /// La lee la capa `data` para elegir el mensaje: "revisa la hora de tu
  /// telefono" es accionable, "no autorizado" no.
  static const clockSkewFlag = 'hmac.clock_skew_seconds';

  /// Desfase a partir del cual se sospecha del reloj.
  ///
  /// La ventana que acepta el backend no esta documentada. Se toma un minuto
  /// como umbral porque cualquier servidor razonable acepta mas que eso, asi
  /// que por debajo el rechazo no se explica por la hora.
  static const defaultSkew = Duration(minutes: 1);

  /// Firmador que construye las cabeceras.
  final HmacSigner signer;

  /// Desfase tolerado antes de culpar al reloj.
  final Duration maxClockSkew;

  /// Diferencia observada entre el reloj del dispositivo y el del servidor.
  ///
  /// Sale de la cabecera `Date` de la ultima respuesta, que es la referencia
  /// mas barata que hay: no hace falta pedir la hora a ningun lado.
  Duration? get observedSkew => _observedSkew;
  Duration? _observedSkew;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) {
    if (options.extra[signFlag] != true) return handler.next(options);

    final body = _serializeBody(options);
    if (body.isNotEmpty) options.data = body;

    final uri = options.uri;
    final headers = signer.sign(
      method: options.method,
      path: uri.path,
      query: uri.query,
      body: body,
    );

    options.headers.addAll(headers.toMap());
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _recordSkew(response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _recordSkew(err.response);

    final skew = _observedSkew;
    if (err.requestOptions.extra[signFlag] == true &&
        skew != null &&
        skew.abs() > maxClockSkew) {
      err.requestOptions.extra[clockSkewFlag] = skew.inSeconds;
    }

    handler.next(err);
  }

  /// Serializa el cuerpo a la cadena que se va a firmar y enviar.
  ///
  /// Un cuerpo ausente es cadena vacia, igual que en el script de referencia:
  /// el hash de `''` tambien forma parte de la cadena canonica.
  String _serializeBody(RequestOptions options) {
    final data = options.data;
    return switch (data) {
      null => '',
      final String text => text,
      _ => jsonEncode(data),
    };
  }

  /// Guarda el desfase contra la cabecera `Date` de la respuesta.
  void _recordSkew(Response<dynamic>? response) {
    final header = response?.headers.value('date');
    if (header == null) return;

    final serverTime = _parseHttpDate(header);
    if (serverTime == null) return;

    _observedSkew = DateTime.now().toUtc().difference(serverTime);
  }

  /// Interpreta la fecha de una cabecera HTTP, sin lanzar si viene rara.
  DateTime? _parseHttpDate(String value) {
    try {
      return HttpDate.parse(value);
    } on Object {
      return null;
    }
  }
}
