import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/features/invoicing/data/device_certificate_store.dart';
import 'package:seniat/features/invoicing/domain/device_key_scope.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../../../support/fake_signing_key_service.dart';
import '../../../support/fiscal_documents.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

const _account = InvoicingAccount(taxId: 'V123456789', name: 'MARIANA');
const _user = 'v123456789';

void main() {
  late _MockRepository repository;
  late InMemorySecureStorage storage;
  late FakeSigningKeyService keys;
  late DeviceCertificateStore store;
  const rif = 'V123456789';
  final scope = deviceKeyScope(rif);

  ProviderContainer build({String? user = _user}) {
    final c = ProviderContainer(
      overrides: [
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        invoicingAccountProvider.overrideWithValue(_account),
        sessionUsernameProvider.overrideWithValue(user),
        signingKeyServiceProvider.overrideWithValue(keys),
        deviceCertificateStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  void moduleIs(Result<InvoicingModule> result) =>
      when(() => repository.module()).thenAnswer((_) async => result);

  setUp(() {
    repository = _MockRepository();
    storage = InMemorySecureStorage();
    keys = FakeSigningKeyService(present: {});
    store = DeviceCertificateStore(storage);
  });

  group('hasDeviceCertificateProvider', () {
    test('lo decide el core: con estadoDispositivo firma con el telefono, '
        'aunque aqui no haya PEM', () async {
      moduleIs(Success(invoicingModule(device: CertificateStatus.inProcess)));

      expect(await build().read(hasDeviceCertificateProvider.future), isTrue);
    });

    test('sin estadoDispositivo firma con la clave, aunque haya PEM', () async {
      await store.save(rif, 'PEM');
      moduleIs(Success(invoicingModule()));

      expect(await build().read(hasDeviceCertificateProvider.future), isFalse);
    });

    test('sin modulo pero con la llave en el telefono, firma con el '
        'telefono', () async {
      keys.present!.add('${scope}_k');
      await store.setKeyAlias(rif, '${scope}_k');
      moduleIs(const Error(NetworkFailure()));

      expect(await build().read(hasDeviceCertificateProvider.future), isTrue);
    });

    test('sin modulo y sin llave, falla en vez de decir que no', () async {
      moduleIs(const Error(NetworkFailure()));

      await expectLater(
        build().read(hasDeviceCertificateProvider.future),
        throwsA(isA<FailureException>()),
      );
    });

    test('no se descarta entre lecturas sin oyentes (keepAlive)', () async {
      moduleIs(Success(invoicingModule(device: CertificateStatus.active)));
      final c = build();

      await c.read(hasDeviceCertificateProvider.future);
      await Future<void>.delayed(Duration.zero);
      await c.read(hasDeviceCertificateProvider.future);

      verify(() => repository.module()).called(1);
    });
  });

  group('deviceSigningKeyProvider', () {
    test('es la llave adoptada de este RIF', () async {
      keys.present!.add('${scope}_k');
      await store.setKeyAlias(rif, '${scope}_k');

      expect(
        await build().read(deviceSigningKeyProvider.future),
        '${scope}_k',
      );
    });

    test('el alcance es el RIF, no la persona (brecha conocida de un '
        'telefono compartido)', () async {
      keys.present!.add('${scope}_k');
      await store.setKeyAlias(rif, '${scope}_k');

      final other = build(user: 'v987654321');

      expect(
        await other.read(deviceSigningKeyProvider.future),
        '${scope}_k',
      );
    });

    test('sin puntero usa la llave heredada seniat_invoicing_<RIF> y firma '
        'con ella', () async {
      keys.present!.add('seniat_invoicing_V123456789');

      final alias = await build().read(deviceSigningKeyProvider.future);
      final signed = await signFingerprintWithDevice(
        keys: keys,
        alias: alias,
        fingerprint: 'huella',
        reconfirm: () async => true,
      );

      expect(alias, 'seniat_invoicing_V123456789');
      expect(signed, isA<Success<String>>());
      expect(keys.signedAliases, ['seniat_invoicing_V123456789']);
      expect(await store.keyAlias(rif), isNull, reason: 'no crea puntero');
    });

    test(
      'el puntero manda sobre la heredada, aunque su llave ya no este',
      () async {
        keys.present!.add(scope);
        await store.setKeyAlias(rif, '${scope}_gone');

        expect(await build().read(deviceSigningKeyProvider.future), isNull);

        keys.present!.add('${scope}_gone');
        expect(
          await build().read(deviceSigningKeyProvider.future),
          '${scope}_gone',
        );
      },
    );

    test('sin puntero y sin heredada no hay llave', () async {
      keys.present!.add('seniat_invoicing_V999999999');

      expect(await build().read(deviceSigningKeyProvider.future), isNull);
    });

    test('un puntero a una llave que ya no esta no cuenta', () async {
      await store.setKeyAlias(rif, '${scope}_k');

      expect(await build().read(deviceSigningKeyProvider.future), isNull);
    });
  });

  test(
    'settleHasDeviceCertificate: un fallo no se lee como "con clave"',
    () async {
      expect(
        await settleHasDeviceCertificate(Future<bool>.error(StateError('x'))),
        isTrue,
      );
      expect(await settleHasDeviceCertificate(Future.value(false)), isFalse);
    },
  );

  test('el PEM se lee con la clave de la version anterior', () async {
    await storage.write('invoicing.device_cert.V123456789', 'PEM-VIEJO');

    expect(DeviceCertificateStore.keyFor(rif), 'invoicing.device_cert.$rif');
    expect(await store.read(rif), 'PEM-VIEJO');
    expect(
      DeviceCertificateStore.keyAliasKeyFor(rif),
      'invoicing.device_key.$rif',
    );
    expect(
      DeviceCertificateStore.pendingKeyFor(rif),
      'invoicing.device_key_pending.$rif',
    );
  });

  test('DeviceAuthorization no imprime la firma', () {
    const auth = ConversionAuthorization.device('MEUCIQsecreta==');

    expect(auth.toString(), 'DeviceAuthorization(***)');
    expect(auth.toString(), isNot(contains('MEUCIQ')));
  });
}
