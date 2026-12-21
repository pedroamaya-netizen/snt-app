import 'package:seniat/core/router/routes.dart';

/// Decide cuando una navegacion es «entrar al Inicio».
///
/// Es entrar cuando se llega al Inicio desde el login, desde el alta o la
/// activacion, o desde el alta de avisos. El arranque de la app con la sesion
/// guardada no lo es, ni volver al Inicio desde una pantalla apilada.
abstract final class HomeEntryTracker {
  /// `true` si ir de [from] a [to] es entrar al Inicio.
  static bool isEntry({required String? from, required String to}) {
    if (to != Routes.home || from == null) return false;
    return from == Routes.login ||
        from == Routes.notificationSetup ||
        from.startsWith('${Routes.activate}/');
  }
}
