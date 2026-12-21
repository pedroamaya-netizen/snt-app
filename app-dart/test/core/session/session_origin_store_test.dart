import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/session/session_origin_store.dart';

import '../../support/in_memory_secure_storage.dart';

void main() {
  late InMemorySecureStorage storage;
  late SessionOriginStore store;

  setUp(() {
    storage = InMemorySecureStorage();
    store = SessionOriginStore(storage);
  });

  test('guarda, lee y borra', () async {
    const origin = SessionOrigin(username: 'u', displayName: 'U', rif: 'V1');
    await store.save(origin);
    expect(await store.read(), origin);
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('un valor corrupto se lee como ausente', () async {
    await storage.write('auth.session_origin', '{no es json');
    expect(await store.read(), isNull);
  });
}
