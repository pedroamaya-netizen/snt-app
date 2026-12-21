import 'dart:convert';

import 'package:seniat/core/storage/secure_storage.dart';

/// Comprobante del RIF guardado en el telefono para verlo sin sesion ni senal.
///
/// [data] es opaco para `core` (CLAUDE.md §3, regla 7): lo escribe y lo lee
/// `TaxIdReceiptCodec` desde `features/credentials`.
final class SavedRifSnapshot {
  /// Crea la copia guardada.
  const SavedRifSnapshot({required this.data, required this.savedAt});

  /// El comprobante serializado como JSON.
  final Map<String, Object?> data;

  /// Cuando se guardo («Guardado en este teléfono el ...»).
  final DateTime savedAt;
}

/// Estado local de la vinculacion del telefono (`seniatapp.telefono` del
/// prototipo de Vercel). Con biometria, `vinculado` y `usuario` son el
/// `BiometricDeviceRecord`; sin ella (eligio «Ahora no», 30/11), el usuario
/// queda en [passwordLinkedUser].
///
/// Vive en [SecureStorage] porque el comprobante contiene datos personales;
/// las banderas viven junto a el para borrarse en una sola operacion.
class PhoneLinkStore {
  /// Crea el almacenamiento.
  const PhoneLinkStore(this._storage);

  static const _prefix = 'phone_link';
  static const _changedKey = '$_prefix.disabled_by_biometric_change';
  static const _passwordKey = '$_prefix.password_user';

  static String _norm(String username) => username.trim().toLowerCase();
  static String _receiptKey(String u) => '$_prefix.rif_receipt.${_norm(u)}';

  final SecureStorage _storage;

  /// Usuario cuyos accesos rapidos se desactivaron por un cambio de la
  /// biometria del telefono, o `null`.
  Future<String?> disabledByBiometricChange() => _storage.read(_changedKey);

  /// Guarda —o borra, con `null`— la bandera de cambio de biometria.
  Future<void> setDisabledByBiometricChange(String? username) =>
      _storage.write(_changedKey, username);

  /// Usuario vinculado a este telefono **sin** biometria, o `null`: el
  /// ingreso vinculado sigue (Ingresar, Mi RIF, Facturar) pero todo pide la
  /// contraseña. Nunca se guarda la contraseña.
  Future<String?> passwordLinkedUser() => _storage.read(_passwordKey);

  /// Guarda —o borra, con `null`— el usuario vinculado sin biometria.
  Future<void> setPasswordLinkedUser(String? username) =>
      _storage.write(_passwordKey, username?.trim());

  /// El comprobante guardado de [username], o `null`. Uno ilegible se borra.
  Future<SavedRifSnapshot?> savedReceipt(String username) async {
    final raw = await _storage.read(_receiptKey(username));
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      final data = json['receipt'];
      final savedAt = DateTime.tryParse(json['savedAt'] as String? ?? '');
      if (data is Map<String, Object?> && savedAt != null) {
        return SavedRifSnapshot(data: data, savedAt: savedAt);
      }
    } on Object {
      // Ilegible: se borra abajo.
    }
    await clearReceipt(username);
    return null;
  }

  /// Guarda el comprobante de [username] junto con la fecha [now].
  Future<void> saveReceipt(
    String username,
    Map<String, Object?> data, {
    DateTime? now,
  }) => _storage.write(
    _receiptKey(username),
    jsonEncode({
      'receipt': data,
      'savedAt': (now ?? DateTime.now()).toIso8601String(),
    }),
  );

  /// Borra el comprobante guardado de [username].
  Future<void> clearReceipt(String username) =>
      _storage.delete(_receiptKey(username));

  /// Borra lo guardado para [username] al desvincular o al olvidar su llave.
  Future<void> clearFor(String username) async {
    await clearReceipt(username);
    final linked = await passwordLinkedUser();
    if (linked != null && _norm(linked) == _norm(username)) {
      await setPasswordLinkedUser(null);
    }
    final changed = await disabledByBiometricChange();
    if (changed != null && _norm(changed) == _norm(username)) {
      await setDisabledByBiometricChange(null);
    }
  }
}
