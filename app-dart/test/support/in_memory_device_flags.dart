import 'package:seniat/core/storage/device_flags.dart';

/// [DeviceFlags] en memoria, para tests que no pueden tocar el plugin de
/// `shared_preferences`.
class InMemoryDeviceFlags implements DeviceFlags {
  /// Crea las marcas, opcionalmente con algunas ya puestas.
  InMemoryDeviceFlags([Map<String, bool>? initial]) : values = {...?initial};

  /// Marcas con la bienvenida ya vista: lo que necesita un test que quiere
  /// llegar al login desde el splash.
  InMemoryDeviceFlags.welcomeSeen() : values = {welcomeSeenKey: true};

  /// Clave de la marca de la bienvenida, la del diseno.
  static const welcomeSeenKey = 'seniatapp-bienvenida-vista';

  /// Contenido actual, expuesto para afirmar sobre lo que se guardo.
  final Map<String, bool> values;

  @override
  Future<bool> read(String key) async => values[key] ?? false;

  @override
  Future<void> write(String key, {required bool value}) async =>
      values[key] = value;
}

/// [DeviceFlags] que falla siempre, como el plugin sin registrar.
class ThrowingDeviceFlags implements DeviceFlags {
  @override
  Future<bool> read(String key) async => throw StateError('sin plugin');

  @override
  Future<void> write(String key, {required bool value}) async =>
      throw StateError('sin plugin');
}
