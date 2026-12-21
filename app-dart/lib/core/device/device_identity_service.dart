import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// El telefono tal como se declara en el `signin` (`device`, auth-service
/// 2026-11-25): lo que la persona ve en «Dispositivos y sesiones» y lo que
/// dispara el aviso de dispositivo nuevo.
///
/// El aviso compara [name] + [os] sin distinguir mayusculas; [appVersion] no
/// cuenta, asi que actualizar la app no genera un aviso. Por eso [os] lleva
/// solo la version mayor.
@immutable
class DeviceIdentity {
  /// Crea la identidad. Los campos ya tienen que venir limpios
  /// ([sanitizeDeviceField]).
  const DeviceIdentity({required this.name, required this.os, this.appVersion});

  /// Nombre que la persona reconoceria: «iPhone 16 Pro», «Galaxy S23».
  final String name;

  /// Sistema con su version mayor: «iOS 18», «Android 15».
  final String os;

  /// Version de la app («0.22.0»), o `null` si no se pudo leer.
  final String? appVersion;

  /// Largo maximo de [name] que acepta el backend.
  static const maxName = 100;

  /// Largo maximo de [os] que acepta el backend.
  static const maxOs = 50;

  /// Largo maximo de [appVersion] que acepta el backend.
  static const maxAppVersion = 20;

  /// Arma la identidad limpiando y recortando cada campo. `null` si [name] u
  /// [os] quedan vacios: el backend responderia 400 `DEVICE_INVALID` y el
  /// login fallaria por un dato que no es de la persona.
  static DeviceIdentity? of({
    required String name,
    required String os,
    String? appVersion,
  }) {
    final cleanName = sanitizeDeviceField(name, maxName);
    final cleanOs = sanitizeDeviceField(os, maxOs);
    if (cleanName.isEmpty || cleanOs.isEmpty) return null;
    final version = switch (appVersion) {
      final value? => sanitizeDeviceField(value, maxAppVersion),
      null => '',
    };
    return DeviceIdentity(
      name: cleanName,
      os: cleanOs,
      appVersion: version.isEmpty ? null : version,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DeviceIdentity &&
      other.name == name &&
      other.os == os &&
      other.appVersion == appVersion;

  @override
  int get hashCode => Object.hash(name, os, appVersion);

  @override
  String toString() => 'DeviceIdentity($name, $os, $appVersion)';
}

/// Caracteres que el backend borra: de control (tambien los Unicode C1),
/// anchos cero, marcas de direccion de texto, BOM y `|`.
final _unwanted = RegExp(
  r'[\u0000-\u001F\u007F-\u009F\u00AD\u200B-\u200F\u2028-\u202E'
  r'\u2060-\u206F\uFEFF|]',
);

final _spaces = RegExp(r'\s+');

/// Limpia [value] como lo hace el backend y lo recorta a [max] caracteres,
/// para que el `signin` nunca responda 400 por el dispositivo. Un salto de
/// linea o un tabulador pasa a espacio antes de borrar lo demas, para no
/// pegar palabras; despues junta los espacios y quita los de los extremos.
String sanitizeDeviceField(String value, int max) {
  final clean = value
      .replaceAll(_spaces, ' ')
      .replaceAll(_unwanted, '')
      .replaceAll(_spaces, ' ')
      .trim();
  if (clean.length <= max) return clean;
  return clean.substring(0, max).trimRight();
}

/// Version mayor de [version]: `15`, `18.1.2` es `18`, `14.0` es `14`.
String majorVersion(String version) => version.trim().split('.').first;

/// Nombre de un Android: el que la persona le puso o ve en Ajustes
/// (`Settings.Global.DEVICE_NAME`); si no hay, la marca y el modelo, sin
/// repetir la marca cuando el modelo ya la trae («Pixel 8», no
/// «Google Google Pixel 8»).
String androidDeviceName({
  required String name,
  required String manufacturer,
  required String model,
}) {
  if (name.trim().isNotEmpty) return name.trim();
  final brand = manufacturer.trim();
  final product = model.trim();
  if (brand.isEmpty) return product;
  if (product.toLowerCase().startsWith(brand.toLowerCase())) return product;
  final capitalized = brand[0].toUpperCase() + brand.substring(1);
  return '$capitalized $product'.trim();
}

/// De donde sale la [DeviceIdentity] del telefono.
// Un solo metodo; la interfaz existe para que los tests no toquen el
// sistema.
// ignore: one_member_abstracts
abstract interface class DeviceIdentityService {
  /// La identidad del telefono, o `null` si no se pudo leer. **Nunca
  /// lanza**: sin identidad, el `signin` va sin `device` y entra igual.
  Future<DeviceIdentity?> current();
}

/// [DeviceIdentityService] con `device_info_plus` y `package_info_plus`.
///
/// Lee una sola vez: el modelo y la version no cambian mientras la app esta
/// abierta.
class PluginDeviceIdentityService implements DeviceIdentityService {
  /// Crea el servicio.
  PluginDeviceIdentityService();

  Future<DeviceIdentity?>? _cached;

  @override
  Future<DeviceIdentity?> current() => _cached ??= _read();

  Future<DeviceIdentity?> _read() async {
    try {
      final info = DeviceInfoPlugin();
      final String name;
      final String os;
      if (Platform.isIOS) {
        final ios = await info.iosInfo;
        name = ios.modelName.isNotEmpty ? ios.modelName : ios.model;
        os = '${ios.systemName} ${majorVersion(ios.systemVersion)}';
      } else if (Platform.isAndroid) {
        final android = await info.androidInfo;
        name = androidDeviceName(
          name: android.name,
          manufacturer: android.manufacturer,
          model: android.model,
        );
        os = 'Android ${majorVersion(android.version.release)}';
      } else {
        return null;
      }
      String? appVersion;
      try {
        appVersion = (await PackageInfo.fromPlatform()).version;
      } on Object {
        appVersion = null;
      }
      return DeviceIdentity.of(name: name, os: os, appVersion: appVersion);
    } on Object {
      // Un plugin que falla no puede impedir el login.
      return null;
    }
  }
}
