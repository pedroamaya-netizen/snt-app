import 'dart:async';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/situation_blocked.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/token_store.dart';

/// Inyecta el token de sesion en cada request y cierra la sesion ante un 401.
///
/// **El token es opaco y no se renueva** (`docs/CAMBIOS_CLIENTES_WEB_MOVIL.md`
/// en la raiz del workspace, 2026-12-04). La sesion vence tras 30 minutos sin
/// solicitudes y a las 8 horas del `signin`; cada request autenticada renueva
/// la inactividad. `POST /api/auth/refresh` ya no existe. Un 401 de
/// api-gateway o de auth-service significa que la sesion termino (vencio, se
/// roto o se cerro), y no se intenta distinguir la causa, salvo una: la
/// situacion del contribuyente ya no le permite operar ([SituationBlocked],
/// APLICACION-85), que cierra con [SessionEnd.accessRestricted] y sin
/// reintento.
///
/// **La unica rotacion es la de `signin-switch` y `signin-back`**, y el token
/// anterior da 401 en cuanto el servidor la hace. Entre esa respuesta y el
/// momento en que la app guarda el token nuevo pasa un viaje mas (el `/me` de
/// la identidad nueva). Por eso:
/// - una request que sale con una rotacion en curso la espera y sale con el
///   token nuevo ([SessionController.pendingRotation]);
/// - un 401 de una request que salio antes de la rotacion tambien la espera,
///   y si el token guardado ya no es el que llevo, se reintenta una vez con
///   el guardado en vez de cerrar la sesion. Pasa igual si un login nuevo
///   reemplazo la sesion con la request en vuelo.
///
/// Las requests de la propia rotacion van marcadas con [rotatesFlag]: si
/// esperaran a la rotacion se esperarian a si mismas.
///
/// **Cada respuesta con sesion viva trae cuanto le queda** (cabeceras
/// `X-Session-*`, tambien en un 403 o un 5xx del servicio): el interceptor
/// se las pasa a [SessionExpiry], de donde salen el aviso «¿Sigues ahí?» y el
/// cierre al vencer.
class AuthInterceptor extends Interceptor {
  /// Crea el interceptor.
  ///
  /// `_retryClient` es el `Dio` con el que se reintenta la request original
  /// con el token nuevo. Puede ser el mismo cliente al que se agrega este
  /// interceptor: el reintento esta protegido contra bucles por la marca
  /// [_retriedFlag].
  ///
  /// `_sessionExpiry` recibe el tiempo restante de cada respuesta; sin el no
  /// se registra.
  AuthInterceptor({
    required this._tokenStore,
    required this._sessionController,
    required this._retryClient,
    this._sessionExpiry,
  });

  /// Marca en `RequestOptions.extra` que una request ya se reintento con otro
  /// token. Corta el bucle si el backend vuelve a responder 401.
  static const _retriedFlag = 'auth.retried';

  /// Marca en `RequestOptions.extra` que una request no debe llevar
  /// `Authorization` ni cerrar la sesion con un 401 (login, logout, el `/me`
  /// de un token todavia sin guardar).
  static const skipAuthFlag = 'auth.skip';

  /// Marca en `RequestOptions.extra` que la request **es** la rotacion
  /// (`signin-switch`, `signin-back`): no espera a la rotacion en curso.
  static const rotatesFlag = 'auth.rotates';

  final TokenStore _tokenStore;
  final SessionController _sessionController;
  final Dio _retryClient;
  final SessionExpiry? _sessionExpiry;

  /// Cierre de sesion en curso. Varias requests pueden recibir el 401 a la
  /// vez y todas comparten el mismo cierre.
  Future<void>? _expelling;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuthFlag] == true) {
      return handler.next(options);
    }

    // Con una rotacion en curso el token guardado ya no sirve: salir con el
    // daria un 401 seguro.
    if (options.extra[rotatesFlag] != true) await _rotationSettled();

    final accessToken = await _tokenStore.readAccessToken();
    if (accessToken != null) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _recordRemaining(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response case final response?) _recordRemaining(response);
    if (!_handles401(err)) return handler.next(err);

    // La situacion del contribuyente ya no le permite operar: la sesion
    // quedo cerrada en el servidor y ningun token guardado la revive.
    if (_situationBlocked(err)) {
      await _expel(SessionEnd.accessRestricted);
      return handler.next(err);
    }

    final options = err.requestOptions;
    if (options.extra[rotatesFlag] != true) await _rotationSettled();

    // La request salio con un token que una rotacion o un login nuevo ya
    // reemplazo: ese 401 no dice nada del guardado, que se prueba una vez.
    final stored = await _tokenStore.readAccessToken();
    if (stored != null && stored != _sentToken(options)) {
      return _resolveWithRetry(err, handler);
    }

    await _expel();
    handler.next(err);
  }

  /// Espera a que termine la rotacion en curso, si hay una. Su resultado no
  /// importa: si fallo, el token guardado decide.
  Future<void> _rotationSettled() async {
    final rotation = _sessionController.pendingRotation;
    if (rotation == null) return;
    try {
      await rotation;
    } on Object {
      // Ver arriba.
    }
  }

  /// Cierra la sesion una sola vez aunque varias requests reciban el 401 a la
  /// vez. El router reacciona al `notifyListeners` mandando al login.
  ///
  /// Si el cierre ya esta en curso, una situacion bloqueada solo cambia el
  /// motivo: la marca de la pasarela puede llegar despues del 401 generico
  /// de una request vecina.
  Future<void> _expel([SessionEnd reason = SessionEnd.ended]) {
    if (_expelling case final running?) {
      if (reason == SessionEnd.accessRestricted) {
        _sessionController.markAccessRestricted();
      }
      return running;
    }
    return _expelling = _sessionController
        .forceLogout(reason)
        .catchError((Object _) {})
        .whenComplete(() => _expelling = null);
  }

  /// `true` si el 401 dice que la situacion del contribuyente ya no le
  /// permite operar: el `type` de la pasarela o el `code` de auth-service,
  /// que `mapDioException` deja en el mismo codigo.
  static bool _situationBlocked(DioException err) =>
      mapDioException(err).code == SituationBlocked.code;

  Future<void> _resolveWithRetry(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      handler.resolve(await _retry(err.requestOptions));
    } on DioException catch (retryError) {
      // El token guardado tampoco sirve: la sesion termino.
      if (retryError.response?.statusCode == 401) {
        await _expel(
          _situationBlocked(retryError)
              ? SessionEnd.accessRestricted
              : SessionEnd.ended,
        );
      }
      handler.next(retryError);
    }
  }

  /// Pasa a [SessionExpiry] el tiempo restante de [response].
  ///
  /// Solo con la sesion abierta y en requests que llevan su token: una de
  /// [skipAuthFlag] (el `/me` de un token todavia sin guardar) hablaria de
  /// otra sesion. Un 401 no trae las cabeceras, asi que no hace nada.
  void _recordRemaining(Response<dynamic> response) {
    final expiry = _sessionExpiry;
    if (expiry == null) return;
    if (response.requestOptions.extra[skipAuthFlag] == true) return;
    if (_sessionController.status != SessionStatus.authenticated) return;
    expiry.recordHeaders(
      idle: response.headers.value(SessionExpiry.idleHeader),
      absolute: response.headers.value(SessionExpiry.absoluteHeader),
    );
  }

  /// Token con el que salio la request, sin el prefijo `Bearer `.
  static String? _sentToken(RequestOptions options) {
    final header = options.headers['Authorization'];
    if (header is! String || !header.startsWith('Bearer ')) return null;
    return header.substring('Bearer '.length);
  }

  bool _handles401(DioException err) {
    if (err.response?.statusCode != 401) return false;
    if (err.requestOptions.extra[skipAuthFlag] == true) return false;
    // Es el reintento con el token guardado: su 401 lo atiende quien
    // reintento ([_resolveWithRetry]), que cierra la sesion sin otro intento.
    if (err.requestOptions.extra[_retriedFlag] == true) return false;
    return true;
  }

  Future<Response<dynamic>> _retry(RequestOptions options) async {
    final accessToken = await _tokenStore.readAccessToken();

    return _retryClient.fetch<dynamic>(
      options
        ..extra[_retriedFlag] = true
        ..headers['Authorization'] = 'Bearer $accessToken',
    );
  }
}
