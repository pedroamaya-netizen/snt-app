import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:seniat/core/device/permission_service.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/storage/device_flags.dart';
import 'package:seniat/core/storage/secure_storage.dart';

/// Preferencias del usuario que sobreviven al cierre de la app.
///
/// Es un [ChangeNotifier] por la misma razon que `SessionController`: el guard
/// de `go_router` decide con esto —si el usuario ya contesto la pantalla de
/// notificaciones— y necesita re-evaluarse cuando cambia. El router los toma a
/// los dos juntos con `Listenable.merge`.
///
/// **Por que vive en `SecureStorage` y no en `SharedPreferences`.** Nada de lo
/// que hay aca es un secreto: son un flag, una lista de categorias y el nombre
/// de usuario recordado. `SharedPreferences` seria el lugar natural, pero
/// agregarlo es agregar un paquete, y las reglas del proyecto piden aprobarlo
/// antes. Guardar un flag en el cajon blindado no hace daño —solo cuesta un
/// viaje al Keychain— y evita la dependencia. Si algun dia entra
/// `SharedPreferences` por otro motivo, esto se muda y ninguna pantalla se
/// entera, porque todas leen a traves de esta clase.
///
/// **El usuario recordado no es una credencial.** Es lo que el comp llama
/// "Recordar usuario": precarga el campo y habilita el reingreso biometrico. La
/// contrasena no se guarda nunca, en ningun lado.
///
/// **La marca de la bienvenida es la excepcion: va en [DeviceFlags].** Es del
/// telefono y tiene que borrarse al desinstalar, y en iOS el Keychain no se
/// borra. Ver [hasSeenWelcome].
class AppPreferences extends ChangeNotifier {
  /// Crea las preferencias sobre un [SecureStorage] y las marcas del telefono.
  AppPreferences(this._storage, {required this._deviceFlags});

  static const _answeredKey = 'prefs.notifications_answered';
  static const _categoriesKey = 'prefs.notification_categories';
  static const _usernameKey = 'prefs.remembered_username';
  static const _onboardedKey = 'prefs.onboarding_completed_rifs';

  /// Marca de [DeviceFlags] de "ya vio la bienvenida". Publica porque
  /// `InstallGuard` la usa para distinguir una actualizacion de una
  /// reinstalacion.
  static const welcomeSeenKey = 'seniatapp-bienvenida-vista';

  final SecureStorage _storage;
  final DeviceFlags _deviceFlags;

  bool _hasAnsweredNotifications = false;
  Set<String> _notificationCategories = const {};
  String? _rememberedUsername;
  Set<String> _onboardedRifs = const {};
  bool _hasSeenWelcome = false;

  /// `true` cuando el usuario ya respondio la pantalla de notificaciones.
  ///
  /// Responder incluye "Ahora no": lo que se registra es que se le pregunto, no
  /// que haya aceptado.
  bool get hasAnsweredNotifications => _hasAnsweredNotifications;

  /// Categorias de notificacion activas, por su nombre de enum.
  ///
  /// Se guardan como cadenas y no como el enum para que agregar o renombrar una
  /// categoria no invalide lo que ya esta persistido: una clave desconocida se
  /// ignora al leer, en vez de romper la deserializacion.
  Set<String> get notificationCategories => _notificationCategories;

  /// Usuario que el login precarga, o `null` si no se pidio recordarlo.
  String? get rememberedUsername => _rememberedUsername;

  /// `true` si en este dispositivo [rif] ya termino el flujo de activacion.
  ///
  /// Existe porque el claim `onboarding` del JWT se calcula al emitirlo: quien
  /// termina el flujo sigue con un token que dice `false` hasta su proximo
  /// login, y sin esta marca reabrir la app lo devolveria al onboarding.
  bool hasCompletedOnboarding(String rif) => _onboardedRifs.contains(rif);

  /// `true` si en este telefono ya se vio la bienvenida.
  ///
  /// Cuenta como vista al salir por cualquiera de sus botones o al llegar a
  /// la ultima lamina. Es del telefono y no de la cuenta: otra persona que
  /// entre en el mismo telefono va directo al login. Se pierde al reinstalar,
  /// y entonces se vuelve a mostrar (reglas del diseno del 19/11).
  bool get hasSeenWelcome => _hasSeenWelcome;

  /// Lee todo lo persistido y fija el estado inicial.
  ///
  /// Se llama una vez desde `bootstrap()`, antes del primer frame.
  ///
  /// **Nunca propaga.** El Keychain falla de verdad —entitlement faltante,
  /// dispositivo bloqueado, item corrupto tras restaurar un backup— y una
  /// excepcion aca dejaria la app en negro sin ninguna pista. Ante cualquier
  /// fallo los valores quedan en su default, que es el comportamiento correcto:
  /// se vuelve a preguntar por las notificaciones y no hay usuario recordado.
  Future<void> restore() async {
    try {
      _hasAnsweredNotifications = await _storage.read(_answeredKey) == 'true';
      _notificationCategories = _decodeCategories(
        await _storage.read(_categoriesKey),
      );
      _rememberedUsername = await _storage.read(_usernameKey);
      _onboardedRifs = _decodeCategories(await _storage.read(_onboardedKey));
    } on Object catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'core/preferences',
          context: ErrorDescription(
            'leyendo las preferencias persistidas al arrancar',
          ),
        ),
      );
      _hasAnsweredNotifications = false;
      _notificationCategories = const {};
      _rememberedUsername = null;
      _onboardedRifs = const {};
    }
    _hasSeenWelcome = await _readWelcomeSeen();
  }

  /// Registra que la bienvenida ya se vio en este telefono.
  ///
  /// No notifica: el router decide con la marca solo al salir del splash, y
  /// avisarle a mitad del carrusel lo haria reevaluar sin motivo. Nunca
  /// propaga: no poder guardarla solo significa volver a mostrarla.
  Future<void> markWelcomeSeen() async {
    if (_hasSeenWelcome) return;
    _hasSeenWelcome = true;
    try {
      await _deviceFlags.write(welcomeSeenKey, value: true);
    } on Object catch (error) {
      _report(error, 'guardando la marca de la bienvenida');
    }
  }

  /// Lee la marca de la bienvenida aparte del resto: es otro almacenamiento,
  /// y un fallo suyo no tiene por que borrar las demas preferencias. Ante un
  /// fallo, se muestra: verla dos veces es menos grave que no verla nunca.
  Future<bool> _readWelcomeSeen() async {
    try {
      return await _deviceFlags.read(welcomeSeenKey);
    } on Object catch (error) {
      _report(error, 'leyendo la marca de la bienvenida');
      return false;
    }
  }

  /// Solo una traza de debug, no `FlutterError.reportError`: en un test sin
  /// el plugin registrado leer la marca falla siempre, y reportarlo haria
  /// fallar a cualquier test que restaure las preferencias.
  void _report(Object error, String context) =>
      debugLog('preferences', '$context: $error');

  /// Guarda la respuesta a la pantalla de notificaciones.
  ///
  /// Un [categories] vacio es una respuesta valida: es lo que deja "Ahora no".
  Future<void> saveNotificationChoice({
    required Set<String> categories,
  }) async {
    _notificationCategories = Set.unmodifiable(categories);
    _hasAnsweredNotifications = true;
    await _storage.write(_answeredKey, 'true');
    await _storage.write(_categoriesKey, jsonEncode(categories.toList()));
    notifyListeners();
  }

  /// Vuelve a preguntar por las notificaciones si el usuario las habia
  /// activado pero el sistema ya no tiene el permiso.
  ///
  /// Pasa al reinstalar en iOS: desinstalar borra el permiso del sistema pero
  /// **no** el Keychain, donde vive esta preferencia. Sin esto, la app
  /// recuerda que ya pregunto, no vuelve a pedir el permiso, y el usuario se
  /// queda sin notificaciones para siempre —ni siquiera puede activarlas desde
  /// Ajustes, porque iOS no muestra la opcion de un permiso que nunca se pidio.
  ///
  /// Solo con [PermissionOutcome.denied], que es cuando el sistema todavia
  /// muestra el dialogo. Con el permiso bloqueado volver a preguntar seria un
  /// boton muerto, y quien eligio "Ahora no" no lo activo: no hay nada que
  /// recuperar y volver a preguntarle seria insistir.
  ///
  /// No notifica: se llama desde `bootstrap()` antes del primer frame, cuando
  /// todavia no hay router escuchando.
  Future<void> reconcileNotificationPermission(PermissionOutcome status) async {
    if (!_hasAnsweredNotifications || _notificationCategories.isEmpty) return;
    if (status != PermissionOutcome.denied) return;

    _hasAnsweredNotifications = false;
    await _storage.write(_answeredKey, 'false');
  }

  /// Guarda —o borra, con `null`— el usuario recordado del login.
  Future<void> saveRememberedUsername(String? username) async {
    _rememberedUsername = username;
    await _storage.write(_usernameKey, username);
    notifyListeners();
  }

  /// Registra —o borra, con [completed] en `false`— que [rif] termino el
  /// flujo de activacion en este dispositivo.
  ///
  /// No notifica: el guard decide con el requisito de la sesion, no con esta
  /// marca, y quien la escribe actualiza ese requisito por su lado.
  Future<void> saveOnboardingCompleted(
    String rif, {
    bool completed = true,
  }) async {
    if (_onboardedRifs.contains(rif) == completed) return;
    _onboardedRifs = Set.unmodifiable({
      ..._onboardedRifs.where((saved) => saved != rif),
      if (completed) rif,
    });
    await _storage.write(_onboardedKey, jsonEncode(_onboardedRifs.toList()));
  }

  /// Decodifica una lista de cadenas guardada, tolerando basura.
  ///
  /// Un JSON invalido devuelve el set vacio en vez de lanzar: perder las
  /// preferencias de notificacion es molesto, no arrancar es peor.
  Set<String> _decodeCategories(String? raw) {
    if (raw == null || raw.isEmpty) return const {};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const {};
      return decoded.whereType<String>().toSet();
    } on FormatException {
      return const {};
    }
  }
}
