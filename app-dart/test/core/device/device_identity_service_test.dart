import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_identity_service.dart';

void main() {
  group('sanitizeDeviceField', () {
    test('quita lo que el backend borra y junta los espacios', () {
      expect(
        sanitizeDeviceField('  Pixel\n8\t|\u200B\u202E Pro\u0007 ', 100),
        'Pixel 8 Pro',
      );
      expect(sanitizeDeviceField('\uFEFFiPhone\u00AD 16', 100), 'iPhone 16');
    });

    test('recorta al máximo sin dejar un espacio al final', () {
      expect(sanitizeDeviceField('a' * 120, 100), hasLength(100));
      expect(sanitizeDeviceField('abcd efgh', 5), 'abcd');
    });
  });

  test('majorVersion se queda con la versión mayor', () {
    expect(majorVersion('18.1.2'), '18');
    expect(majorVersion('14.0'), '14');
    expect(majorVersion('15'), '15');
  });

  group('androidDeviceName', () {
    test('usa el nombre que ve la persona en Ajustes', () {
      expect(
        androidDeviceName(
          name: 'Galaxy S23 de Ana',
          manufacturer: 'samsung',
          model: 'SM-S911B',
        ),
        'Galaxy S23 de Ana',
      );
    });

    test('sin nombre, marca y modelo sin repetir la marca', () {
      expect(
        androidDeviceName(name: '', manufacturer: 'Google', model: 'Pixel 8'),
        'Google Pixel 8',
      );
      expect(
        androidDeviceName(
          name: ' ',
          manufacturer: 'motorola',
          model: 'motorola edge 40',
        ),
        'motorola edge 40',
      );
      expect(
        androidDeviceName(name: '', manufacturer: 'xiaomi', model: '2201117TG'),
        'Xiaomi 2201117TG',
      );
    });
  });

  group('DeviceIdentity.of', () {
    test('limpia y recorta cada campo a su máximo', () {
      final identity = DeviceIdentity.of(
        name: 'x' * 150,
        os: 'Android ${'1' * 80}',
        appVersion: '0.22.0-${'b' * 30}',
      )!;

      expect(identity.name, hasLength(DeviceIdentity.maxName));
      expect(identity.os, hasLength(DeviceIdentity.maxOs));
      expect(identity.appVersion, hasLength(DeviceIdentity.maxAppVersion));
    });

    test('sin nombre o sin sistema no hay identidad: el login va sin ella', () {
      expect(DeviceIdentity.of(name: '\u200B|', os: 'iOS 18'), isNull);
      expect(DeviceIdentity.of(name: 'iPhone 16', os: '  '), isNull);
    });

    test('una versión vacía no viaja', () {
      expect(
        DeviceIdentity.of(name: 'iPhone 16', os: 'iOS 18', appVersion: ' '),
        const DeviceIdentity(name: 'iPhone 16', os: 'iOS 18'),
      );
    });
  });
}
