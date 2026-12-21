import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late PhoneLinkStore store;
  const receipt = <String, Object?>{'taxId': 'V-12345678-3'};

  setUp(() {
    storage = InMemorySecureStorage();
    store = PhoneLinkStore(storage);
  });

  test('guarda el comprobante con fecha y lo borra con clearFor', () async {
    await store.saveReceipt('ana', receipt, now: DateTime(2026, 11, 26));
    final saved = await store.savedReceipt('ANA');
    expect(saved?.data, receipt);
    expect(saved?.savedAt, DateTime(2026, 11, 26));

    await store.setDisabledByBiometricChange('ANA');

    await store.clearFor('ana');
    expect(await store.savedReceipt('ana'), isNull);
    expect(await store.disabledByBiometricChange(), isNull);
  });

  test('un comprobante corrupto se devuelve como null y se borra', () async {
    await storage.write('phone_link.rif_receipt.ana', 'no-es-json');
    expect(await store.savedReceipt('ana'), isNull);
    expect(await storage.read('phone_link.rif_receipt.ana'), isNull);
  });

  test('la bandera de biometria cambiada guarda y limpia el usuario', () async {
    await store.setDisabledByBiometricChange('ana');
    expect(await store.disabledByBiometricChange(), 'ana');
    await store.setDisabledByBiometricChange(null);
    expect(await store.disabledByBiometricChange(), isNull);
  });
}
