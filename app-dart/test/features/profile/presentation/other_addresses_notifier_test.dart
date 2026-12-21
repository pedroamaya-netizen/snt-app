import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/domain/other_addresses_repository.dart';
import 'package:seniat/features/profile/presentation/other_addresses_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

/// Repositorio que cuenta las lecturas y responde [reply] a las escrituras.
class _Repository implements OtherAddressesRepository {
  Result<List<OtherAddress>> list = const Success([]);
  OtherAddressReply reply = const OtherAddressDone();
  int reads = 0;

  @override
  Future<Result<List<OtherAddress>>> otherAddresses() async {
    reads++;
    return list;
  }

  @override
  Future<OtherAddressReply> add(
    OtherAddressType type,
    FiscalAddress address,
  ) async => reply;

  @override
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  ) async => reply;

  @override
  Future<OtherAddressReply> remove(int id) async => reply;
}

void main() {
  late _Repository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _Repository();
    container = ProviderContainer(
      overrides: [
        otherAddressesRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> load() async {
    container.listen(otherAddressesProvider, (_, _) {});
    await container.read(otherAddressesProvider.future);
  }

  test('la lista sale del repositorio', () async {
    repository.list = const Success([
      OtherAddress(
        id: 1,
        type: OtherAddressType.warehouse,
        label: 'Bodega, almacenamiento o depósito',
        address: FiscalAddress(),
      ),
    ]);

    await load();

    expect(container.read(otherAddressesProvider).value!.single.id, 1);
  });

  test('un fallo de la lista queda como error, sin reintento', () async {
    repository.list = const Error(NetworkFailure());
    container.listen(otherAddressesProvider, (_, _) {});

    await expectLater(
      container.read(otherAddressesProvider.future),
      throwsA(isA<FailureException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    expect(repository.reads, 1);
  });

  group('recarga la lista', () {
    for (final (name, reply) in [
      ('al guardar', const OtherAddressDone()),
      (
        'si la direccion ya no estaba',
        const OtherAddressRejected(OtherAddressRejection.notFound, 'x'),
      ),
      (
        'si la respuesta no se entendio',
        const OtherAddressFailed(UnknownFailure(message: 'x')),
      ),
    ]) {
      test(name, () async {
        await load();
        repository.reply = reply;

        final result = await container
            .read(otherAddressesProvider.notifier)
            .remove(1);
        await container.read(otherAddressesProvider.future);

        expect(result, same(reply));
        expect(repository.reads, 2);
      });
    }
  });

  group('no recarga', () {
    for (final (name, reply) in [
      (
        'ante una repetida',
        const OtherAddressRejected(OtherAddressRejection.duplicated, 'x'),
      ),
      ('sin red', const OtherAddressFailed(NetworkFailure())),
    ]) {
      test(name, () async {
        await load();
        repository.reply = reply;

        await container
            .read(otherAddressesProvider.notifier)
            .add(OtherAddressType.warehouse, const FiscalAddress());
        await container.read(otherAddressesProvider.future);

        expect(repository.reads, 1);
      });
    }
  });
}
