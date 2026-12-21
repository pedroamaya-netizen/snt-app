import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/features/account_statement/domain/account_statement_repository.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockRepository extends Mock implements AccountStatementRepository {}

void main() {
  late _MockRepository repository;
  late ProviderContainer container;
  final from = DateTime(2025, 11, 2);
  final to = DateTime(2026, 11, 2);

  setUp(() {
    repository = _MockRepository();
    container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        accountStatementRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  test('las transacciones piden la ventana del provider', () async {
    when(() => repository.transactions(from: from, to: to)).thenAnswer(
      (_) async => const Success([
        AccountTransaction(
          id: 't',
          title: 'IVA de marzo 2025',
          group: TaxGroup.vat,
          taxLabel: 'IVA',
        ),
      ]),
    );

    final rows = await container.read(
      accountTransactionsProvider(from: from, to: to).future,
    );

    expect(rows.single.title, 'IVA de marzo 2025');
    verify(() => repository.transactions(from: from, to: to)).called(1);
  });

  test('un error queda en el estado y no se reintenta solo', () async {
    when(repository.commitments).thenAnswer(
      (_) async => const Error(NetworkFailure()),
    );

    final subscription = container.listen(
      paymentCommitmentsProvider,
      (_, _) {},
    );
    addTearDown(subscription.close);
    await expectLater(
      container.read(paymentCommitmentsProvider.future),
      throwsA(isA<FailureException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(container.read(paymentCommitmentsProvider).hasError, isTrue);
    verify(repository.commitments).called(1);
  });

  test('no conciliados y la lista de impuestos van al repositorio', () async {
    when(() => repository.unreconciled(from: from, to: to)).thenAnswer(
      (_) async => const Success([]),
    );
    when(repository.taxCatalog).thenAnswer(
      (_) async => const Success([
        TaxCatalogEntry(code: '30', label: '30-Impuesto al valor agregado'),
      ]),
    );

    expect(
      await container.read(
        unreconciledPaymentsProvider(from: from, to: to).future,
      ),
      isEmpty,
    );
    expect(
      (await container.read(statementTaxCatalogProvider.future)).single.code,
      '30',
    );
  });

  test('la planilla va al repositorio con el idCompromiso', () async {
    when(() => repository.paymentSlip(7)).thenAnswer(
      (_) async => const Success(PaymentSlip(slipNumber: '26', banks: [])),
    );

    final slip = await container.read(paymentSlipProvider(7).future);

    expect(slip.slipNumber, '26');
    verify(() => repository.paymentSlip(7)).called(1);
  });

  group('canPayOnline', () {
    ProviderContainer company(Future<CompanySession?> Function() session) {
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          companySessionProvider.overrideWith((ref) => session()),
        ],
      );
      addTearDown(container.dispose);
      container.read(activeProfileProvider.notifier).debugProfile =
          const CompanyProfileSelection('J000000011');
      return container;
    }

    Future<bool> read(ProviderContainer container) async {
      // Mantiene vivo el provider mientras la sesion carga.
      final sub = container.listen(canPayOnlineProvider, (_, _) {});
      addTearDown(sub.close);
      await container
          .read(companySessionProvider.future)
          .catchError(
            (Object _) => null,
          );
      return container.read(canPayOnlineProvider);
    }

    test('la persona paga lo suyo', () {
      expect(container.read(canPayOnlineProvider), isTrue);
    });

    test('en la empresa, solo con PAY_ONLINE', () async {
      expect(
        await read(
          company(
            () async => const CompanySession(
              roleLabel: 'Representante legal',
              permissions: {CompanyAction.payOnline},
            ),
          ),
        ),
        isTrue,
      );
      expect(
        await read(
          company(
            () async => const CompanySession(
              roleLabel: 'Autorizado',
              permissions: {CompanyAction.download},
            ),
          ),
        ),
        isFalse,
      );
    });

    test('si la sesion de la empresa falla, no', () async {
      expect(
        await read(
          company(() async => throw const FailureException(NetworkFailure())),
        ),
        isFalse,
      );
    });
  });
}
