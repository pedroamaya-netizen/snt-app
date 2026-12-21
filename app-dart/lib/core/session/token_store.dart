import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/storage/secure_storage.dart';

/// Persistencia de los tokens de sesion en almacenamiento seguro.
///
/// Es la unica puerta de entrada a los tokens: nadie mas conoce las claves con
/// las que se guardan. Se apoya en [SecureStorage], que en Android usa el
/// KeyStore y en iOS el Keychain.
class TokenStore {
  /// Crea el store sobre un [SecureStorage].
  const TokenStore(this._storage);

  static const _accessTokenKey = 'auth.access_token';

  /// Clave del refresh token, que el backend nunca emitio y que la app ya no
  /// usa. Se sigue borrando en [save] y [clear] para no dejar residuos de
  /// versiones anteriores en el Keychain, que sobrevive a la desinstalacion.
  static const _legacyRefreshTokenKey = 'auth.refresh_token';

  final SecureStorage _storage;

  /// Lee el access token, o `null` si no hay sesion.
  Future<String?> readAccessToken() => _storage.read(_accessTokenKey);

  /// Lee la sesion persistida, o `null` si no hay.
  Future<AuthTokens?> read() async {
    final accessToken = await readAccessToken();
    if (accessToken == null) return null;
    return AuthTokens(accessToken: accessToken);
  }

  /// Guarda la sesion en lugar de la que hubiera.
  Future<void> save(AuthTokens tokens) async {
    await _storage.write(_accessTokenKey, tokens.accessToken);
    await _storage.delete(_legacyRefreshTokenKey);
  }

  /// Borra la sesion persistida.
  Future<void> clear() async {
    await _storage.delete(_accessTokenKey);
    await _storage.delete(_legacyRefreshTokenKey);
  }
}
