import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/company/domain/corporate_record_repository.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';

class _MockRepository extends Mock implements CorporateRecordRepository {}

const _record = CorporateRecord(legalName: 'INVERSIONES EL SOL C.A.');

void main() {
  late _MockRepository repository;

  setUp(() => repository = _MockRepository());

  ProviderContainer container({TaxpayerIdentity? identity}) {
    final container = ProviderContainer(
      overrides: [
        corporateRecordRepositoryProvider.overrideWithValue(repository),
        if (identity != null)
          sessionTaxpayerProvider.overrideWithValue(identity),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('carga el expediente del repositorio', () async {
    when(
      () => repository.record(),
    ).thenAnswer((_) async => const Success(_record));
    final c = container();
    final sub = c.listen(corporateRecordProvider, (_, _) {});
    addTearDown(sub.close);

    expect(await c.read(corporateRecordProvider.future), _record);
  });

  test('un fallo queda como error, sin reintentos automaticos', () async {
    when(() => repository.record()).thenAnswer(
      (_) async => const Error(
        UnauthorizedFailure(message: 'No tiene acceso al expediente.'),
      ),
    );
    final c = container();
    final sub = c.listen(corporateRecordProvider, (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      c.read(corporateRecordProvider.future),
      throwsA(isA<FailureException>()),
    );
    // Si Riverpod reintentara, volveria a llamar en segundo plano.
    await Future<void>.delayed(const Duration(milliseconds: 500));

    expect(
      failureOf(c.read(corporateRecordProvider).error!).message,
      'No tiene acceso al expediente.',
    );
    verify(() => repository.record()).called(1);
  });

  test('reintentar a mano vuelve a pedirlo', () async {
    var calls = 0;
    when(() => repository.record()).thenAnswer((_) async {
      calls++;
      return calls == 1
          ? const Error<CorporateRecord>(ServerFailure(statusCode: 500))
          : const Success(_record);
    });
    final c = container();
    final sub = c.listen(corporateRecordProvider, (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      c.read(corporateRecordProvider.future),
      throwsA(isA<FailureException>()),
    );
    c.invalidate(corporateRecordProvider);

    expect(await c.read(corporateRecordProvider.future), _record);
  });
}
