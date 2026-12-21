import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/hmac_signer.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/session/session_origin_store.dart';
import 'package:seniat/core/session/session_revoker.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/storage/device_flags.dart';
import 'package:seniat/core/storage/secure_storage.dart';

part 'providers.g.dart';

/// Almacenamiento seguro compartido por toda la app.
@Riverpod(keepAlive: true)
SecureStorage secureStorage(Ref ref) => SecureStorage.withDefaults();

/// Marcas del telefono que se borran al desinstalar. Ver [DeviceFlags].
@Riverpod(keepAlive: true)
DeviceFlags deviceFlags(Ref ref) => SharedPreferencesDeviceFlags();

/// Persistencia de los tokens de sesion.
@Riverpod(keepAlive: true)
TokenStore tokenStore(Ref ref) => TokenStore(ref.watch(secureStorageProvider));

/// Snapshot del origen de un switch. Ver [SessionOriginStore].
@Riverpod(keepAlive: true)
SessionOriginStore sessionOriginStore(Ref ref) =>
    SessionOriginStore(ref.watch(secureStorageProvider));

/// Cierre de la sesion en el servidor (`POST /api/auth/logout`).
///
/// Aca no cierra nada: devuelve `false`, "no se sabe si quedo cerrada", que
/// deja intacta la huella. La implementacion real vive en la feature de auth
/// y `bootstrap()` sobreescribe este provider.
@Riverpod(keepAlive: true)
SessionRevoker sessionRevoker(Ref ref) {
  return (String accessToken) async => false;
}

/// Estado de sesion de la app. Lo escucha el router y lo dispara el
/// `AuthInterceptor` cuando una request recibe 401.
@Riverpod(keepAlive: true)
SessionController sessionController(Ref ref) {
  final controller = SessionController(
    ref.watch(tokenStoreProvider),
    originStore: ref.watch(sessionOriginStoreProvider),
    revoker: ref.watch(sessionRevokerProvider),
  );
  ref.onDispose(controller.dispose);
  return controller;
}

/// Cuanto le queda a la sesion, segun las cabeceras `X-Session-*` que el
/// `AuthInterceptor` le pasa. Ver [SessionExpiry].
///
/// Se vacia cuando la sesion se cierra o cambia de identidad: los
/// vencimientos son de una sesion, y la siguiente trae los suyos con su
/// primera respuesta.
@Riverpod(keepAlive: true)
SessionExpiry sessionExpiry(Ref ref) {
  final expiry = SessionExpiry();
  final session = ref.watch(sessionControllerProvider);
  var epoch = session.identityEpoch;
  void onSession() {
    if (session.status != SessionStatus.authenticated ||
        session.identityEpoch != epoch) {
      epoch = session.identityEpoch;
      expiry.clear();
    }
  }

  session.addListener(onSession);
  ref.onDispose(() {
    session.removeListener(onSession);
    expiry.dispose();
  });
  return expiry;
}

/// «Seguir conectado»: `GET /api/auth/session/status` con el cliente de la
/// sesion. Lo responde el propio api-gateway, renueva la inactividad y no
/// rota el token; su respuesta trae las cabeceras con el tiempo nuevo. Un 401
/// cierra la sesion como cualquier otro.
@Riverpod(keepAlive: true)
SessionKeepAlive sessionKeepAlive(Ref ref) {
  final dio = ref.watch(dioProvider);
  return () async {
    try {
      await dio.get<void>('/api/auth/session/status');
      return true;
    } on Object {
      return false;
    }
  };
}

/// Firmador HMAC de `external-bridge-service`.
///
/// Sus credenciales salen de `AppConfig`, que las recibe del JSON del flavor.
@Riverpod(keepAlive: true)
HmacSigner hmacSigner(Ref ref) => HmacSigner(
  clientId: AppConfig.hmacClientId,
  secret: AppConfig.hmacClientSecretSaime,
);

/// Interceptor que firma lo marcado con `HmacInterceptor.signFlag`.
///
/// Se expone como provider propio —y no se arma dentro de [dio]— porque guarda
/// el desfase de reloj observado, y la capa `data` lo consulta para distinguir
/// "la firma no coincide" de "el telefono tiene la hora mal".
@Riverpod(keepAlive: true)
HmacInterceptor hmacInterceptor(Ref ref) =>
    HmacInterceptor(signer: ref.watch(hmacSignerProvider));

/// Cliente HTTP de la app, con sus interceptors.
@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final dio = buildDio(
    tokenStore: ref.watch(tokenStoreProvider),
    sessionController: ref.watch(sessionControllerProvider),
    sessionExpiry: ref.watch(sessionExpiryProvider),
    hmac: ref.watch(hmacInterceptorProvider),
  );
  ref.onDispose(dio.close);
  return dio;
}

/// Tokens persistidos, o `null` si no hay sesion. Util para el arranque.
@riverpod
Future<AuthTokens?> persistedTokens(Ref ref) =>
    ref.watch(tokenStoreProvider).read();
