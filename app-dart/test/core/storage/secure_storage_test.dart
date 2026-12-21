import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/storage/secure_storage.dart';

class _MockKeychain extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockKeychain legacy;
  late _MockKeychain current;

  setUp(() {
    legacy = _MockKeychain();
    current = _MockKeychain();
    when(
      () => legacy.delete(key: any(named: 'key')),
    ).thenAnswer((_) async {});
    when(
      () => current.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Future<void> migrate() => SecureStorage.migrateLegacyKeychainItems(
    from: legacy,
    to: current,
  );

  test('el Keychain de iOS no deja que los tokens viajen a otro iPhone', () {
    // SEG-MOV / M7: con `first_unlock` el item entra en el backup cifrado y
    // se restaura en otro telefono; `_this_device` lo ata a este.
    expect(
      SecureStorage.iOSOptions.toMap()['accessibility'],
      'first_unlock_this_device',
    );
  });

  test('en iOS mueve cada item viejo al Keychain nuevo, borrando antes '
      'el viejo', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    when(
      () => legacy.readAll(),
    ).thenAnswer((_) async => {'access': 'a1', 'refresh': 'r1'});

    await migrate();

    // Borrar primero: el Keychain identifica el item por cuenta y servicio,
    // no por accesibilidad, asi que escribir con el viejo presente daria
    // errSecDuplicateItem.
    verifyInOrder([
      () => legacy.delete(key: 'access'),
      () => current.write(key: 'access', value: 'a1'),
      () => legacy.delete(key: 'refresh'),
      () => current.write(key: 'refresh', value: 'r1'),
    ]);
  });

  test('sin items viejos no escribe nada', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    when(() => legacy.readAll()).thenAnswer((_) async => {});

    await migrate();

    verifyNever(
      () => current.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    );
  });

  test('si el Keychain falla, la migracion no corta el arranque', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    when(
      () => legacy.readAll(),
    ).thenThrow(PlatformException(code: '-25308'));

    await expectLater(migrate(), completes);
  });

  test('fuera de iOS no toca el almacenamiento', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    await migrate();

    verifyZeroInteractions(legacy);
    verifyZeroInteractions(current);
  });
}
