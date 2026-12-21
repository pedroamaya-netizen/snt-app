import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/entities/rif_update.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/rif_update_notifier.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockProfile extends Mock implements ProfileRepository {}

class _MockWrites extends Mock implements TaxpayerUpdateRepository {}

const FiscalAddress _address = DemoTaxpayerUpdateRepository.demoAddress;

void main() {
  late _MockProfile profile;
  late _MockWrites writes;

  setUpAll(() => registerFallbackValue(const FiscalAddress()));

  setUp(() {
    profile = _MockProfile();
    writes = _MockWrites();
    when(profile.profile).thenAnswer(
      (_) async => const Success(ProfileDemoSource.profile),
    );
    when(writes.fiscalAddress).thenAnswer((_) async => const Success(_address));
    when(() => writes.updateFiscalAddress(any())).thenAnswer(
      (_) async => const Success(null),
    );
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        profileRepositoryProvider.overrideWithValue(profile),
        profileAddressRepositoryProvider.overrideWithValue(writes),
      ],
    );
    addTearDown(c.dispose);
    // autoDispose: sin un oyente, el estado se descartaria entre lecturas.
    c.listen(rifUpdateProvider, (_, _) {});
    return c;
  }

  test('sin nada pedido no escribe nada', () async {
    final c = container();

    await c.read(rifUpdateProvider.notifier).submit();

    verifyNever(() => writes.updateFiscalAddress(any()));
  });

  test('escribe el domicilio', () async {
    final c = container();
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);

    final result = await c.read(rifUpdateProvider.notifier).submit();

    verify(() => writes.updateFiscalAddress(_address)).called(1);
    expect(result.isComplete, isTrue);
    expect(result.isSubmitting, isFalse);
  });

  test('una falla queda en el domicilio', () async {
    when(() => writes.updateFiscalAddress(any())).thenAnswer(
      (_) async =>
          const Error(ServerFailure(statusCode: 503, message: 'caido')),
    );
    final c = container();
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);

    final result = await c.read(rifUpdateProvider.notifier).submit();

    expect(result.addressOutcome, const WriteFailed('caido'));
    expect(result.hasFailure, isTrue);
  });

  test('reintentar vuelve a escribir lo que fallo, y nada mas', () async {
    when(() => writes.updateFiscalAddress(any())).thenAnswer(
      (_) async =>
          const Error(ServerFailure(statusCode: 503, message: 'caido')),
    );
    final c = container();
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);
    await c.read(rifUpdateProvider.notifier).submit();

    when(() => writes.updateFiscalAddress(any())).thenAnswer(
      (_) async => const Success(null),
    );
    final result = await c.read(rifUpdateProvider.notifier).submit();
    await c.read(rifUpdateProvider.notifier).submit();

    verify(() => writes.updateFiscalAddress(any())).called(2);
    expect(result.isComplete, isTrue);
  });

  test('si guardo algo, recarga el perfil', () async {
    // Con un oyente, el perfil no se descarta entre lecturas y la segunda
    // carga solo puede venir de la invalidacion.
    final c = container()..listen(profileProvider, (_, _) {});
    await c.read(profileProvider.future);
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);

    await c.read(rifUpdateProvider.notifier).submit();
    await c.read(profileProvider.future);

    verify(profile.profile).called(2);
  });

  test('si la escritura lanza, falla el dato y libera el envio', () async {
    when(
      () => writes.updateFiscalAddress(any()),
    ).thenAnswer((_) async => throw StateError('inesperado'));
    final c = container();
    c.read(rifUpdateProvider.notifier).setRequest(address: _address);

    final result = await c.read(rifUpdateProvider.notifier).submit();

    expect(result.addressOutcome, isA<WriteFailed>());
    expect(result.isSubmitting, isFalse);
  });
}
