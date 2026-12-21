import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/onboarding/data/fake_legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/data/registry_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

void main() {
  late FakeLegalOnboardingRepository repository;

  setUp(() {
    repository = FakeLegalOnboardingRepository(latency: Duration.zero);
  });

  test('la cuenta de empresa de demo se identifica', () async {
    final result = await repository.identifyCompany(
      username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
      password: FakeAuthRemoteDataSource.demoPassword,
    );

    expect(result.valueOrNull?.rif, FakeAuthRemoteDataSource.demoCompanyRif);
  });

  test('otra clave es Credenciales incorrectas', () async {
    final result = await repository.identifyCompany(
      username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
      password: 'otra',
    );

    expect(result.failureOrNull, isA<NotFoundFailure>());
    expect(result.failureOrNull?.message, 'Credenciales incorrectas.');
  });

  test('la inscripcion pasa por en proceso y termina completada', () async {
    final token = (await repository.submitNewCompany(
      const NewCompanyApplication(rif: 'J500733780', legalName: 'ACME'),
    )).valueOrNull!;

    final first = await repository.inscriptionStatus(token);
    final second = await repository.inscriptionStatus(token);

    expect(first.valueOrNull, isA<InscriptionInProgress>());
    final completed = second.valueOrNull! as InscriptionCompleted;
    expect(completed.identification.rif, 'J500733780');
    expect(completed.identification.legalName, 'ACME');
  });

  test('un token desconocido esta vencido', () async {
    final result = await repository.inscriptionStatus('inventado');

    expect(isExpiredLegalSession(result.failureOrNull!), isTrue);
  });

  test('vincular deja a la persona lista y activar responde bien', () async {
    final identification = (await repository.identifyCompany(
      username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
      password: FakeAuthRemoteDataSource.demoPassword,
    )).valueOrNull!;

    final link = await repository.linkPerson(
      token: identification.token,
      document: IdentityDocument.fromParts(nationality: 'V', number: '1'),
    );
    final activation = await repository.activateCompany(identification.token);

    expect(link.valueOrNull, isNotNull);
    expect(link.valueOrNull?.session, isNull);
    expect(activation.valueOrNull?.linkedPersons, 1);
  });

  group('FakeRegistryRepository', () {
    test('la empresa del SAREN de demo no esta en el padron', () async {
      const registry = FakeRegistryRepository(latency: Duration.zero);

      final result = await registry.searchByRif('J500733780');

      expect(result.valueOrNull, isA<UnregisteredTaxpayer>());
    });

    test('cualquier otro RIF sigue inscrito', () async {
      const registry = FakeRegistryRepository(latency: Duration.zero);

      final result = await registry.searchByRif('V000000010');

      expect(result.valueOrNull, isA<RegisteredTaxpayer>());
    });
  });
}
