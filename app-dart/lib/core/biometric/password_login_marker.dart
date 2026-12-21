import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'password_login_marker.g.dart';

/// Usuario que acaba de entrar **con clave** en este proceso: el inicio le
/// ofrece los accesos rapidos una sola vez (Vercel: «primer ingreso con
/// usuario y clave»). Solo en memoria; nunca la clave.
///
/// Vive en `core/biometric` y no en `features/auth` porque `features/home`
/// lo lee al abrir el inicio (CLAUDE.md §3, regla 6).
@Riverpod(keepAlive: true)
class PasswordLoginMarker extends _$PasswordLoginMarker {
  @override
  String? build() => null;

  /// Marca a [username] como recien autenticado con clave.
  void mark(String username) {
    final clean = username.trim();
    if (clean.isEmpty) return;
    state = clean;
  }

  /// Devuelve el usuario marcado y lo borra.
  String? take() {
    final value = state;
    state = null;
    return value;
  }
}
