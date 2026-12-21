import 'dart:convert';

import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/storage/secure_storage.dart';

/// Snapshot de la cuenta desde la que se hizo `signin-switch`.
///
/// Existe porque `/api/auth/me` en modo empresa solo trae `origenUsername`:
/// sin guardar el nombre al hacer el switch, "Volver a ..." no tendria que
/// decir, sobre todo despues de reabrir la app. No es un secreto, pero vive en
/// el almacenamiento seguro junto al token porque es estado de la misma
/// sesion y se borra con ella.
class SessionOriginStore {
  /// Crea el store sobre un [SecureStorage].
  const SessionOriginStore(this._storage);

  static const _key = 'auth.session_origin';

  final SecureStorage _storage;

  /// Lee el snapshot, o `null` si no hay o esta corrupto.
  Future<SessionOrigin?> read() async {
    final raw = await _storage.read(_key);
    if (raw == null) return null;
    try {
      return SessionOrigin.tryParse(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  /// Guarda [origin].
  Future<void> save(SessionOrigin origin) =>
      _storage.write(_key, jsonEncode(origin.toJson()));

  /// Borra el snapshot.
  Future<void> clear() => _storage.delete(_key);
}
