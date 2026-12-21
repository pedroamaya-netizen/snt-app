import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late BiometricCredentialStore store;

  setUp(() {
    storage = InMemorySecureStorage();
    store = BiometricCredentialStore(storage);
  });

  test('guarda, lee y borra el registro', () async {
    const record = BiometricDeviceRecord(
      credentialId: 'cred-1',
      username: 'msalas1985',
    );

    await store.save(record);
    final read = await store.read();

    expect(read?.credentialId, 'cred-1');
    expect(read?.username, 'msalas1985');
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('un valor que no es JSON se lee como ausente y se borra', () async {
    await storage.write(BiometricCredentialStore.recordKey, '{no es json');

    expect(await store.read(), isNull);
    expect(await storage.read(BiometricCredentialStore.recordKey), isNull);
  });

  test('un JSON sin credentialId se lee como ausente', () async {
    await storage.write(
      BiometricCredentialStore.recordKey,
      '{"username":"u"}',
    );

    expect(await store.read(), isNull);
  });

  test('clearLegacyToken borra la copia del JWT y no el registro', () async {
    await storage.write(BiometricCredentialStore.legacyTokenKey, 'jwt');
    await store.save(
      const BiometricDeviceRecord(credentialId: 'c', username: 'u'),
    );

    await store.clearLegacyToken();

    expect(await storage.read(BiometricCredentialStore.legacyTokenKey), isNull);
    expect(await store.read(), isNotNull);
  });

  test('las claves de almacenamiento son las del diseno', () {
    expect(BiometricCredentialStore.recordKey, 'auth.biometric_device');
    expect(BiometricCredentialStore.legacyTokenKey, 'auth.biometric_token');
  });
}
