import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/presentation/books_notifier.dart';

import '../book_test_support.dart';

const _identity = TaxpayerIdentity(
  rif: 'V000000010',
  displayName: 'MARIANA SUÁREZ',
  personhood: Personhood.natural,
);

ProviderContainer _container(FakeBooksRepository repository) {
  final container = ProviderContainer(
    overrides: [
      booksRepositoryProvider.overrideWithValue(repository),
      sessionTaxpayerProvider.overrideWithValue(_identity),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('el mes por defecto es el mas reciente, llegue como llegue', () async {
    final repository = FakeBooksRepository(
      options: const [
        BookPeriodOption(
          period: '202610',
          state: PeriodState.open,
          ended: true,
        ),
        BookPeriodOption(
          period: '202611',
          state: PeriodState.open,
          ended: false,
        ),
      ],
    );
    final container = _container(repository);

    final data = await container.read(booksProvider.future);

    expect(data.period, '202611');
    expect(data.taxId, 'V000000010');
    expect(data.holderName, 'MARIANA SUÁREZ');
    expect(repository.calls, contains('book:ventas:202611'));
    expect(repository.calls, contains('book:compras:202611'));
    expect(repository.calls, contains('period:202611'));
  });

  test('cambiar de mes vuelve a pedir los libros de ese mes', () async {
    final repository = FakeBooksRepository();
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(booksProvider.future);

    await container.read(booksProvider.notifier).selectPeriod('202610');

    final data = container.read(booksProvider).requireValue;
    expect(data.period, '202610');
    expect(data.sales.count, 5);
    expect(data.purchases!.count, 3);
    expect(data.detail!.summary.balanceToPay, 2607248);
    expect(repository.calls, contains('book:ventas:202610'));
    // Los meses del selector no se piden otra vez para cada libro.
    expect(data.periods, hasLength(2));
  });

  test('un fallo de la red queda en el estado y Reintentar recupera', () async {
    final repository = FakeBooksRepository()
      ..periodsFailure = const NetworkFailure();
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      container.read(booksProvider.future),
      throwsA(isA<FailureException>()),
    );
    expect(container.read(booksProvider).hasError, isTrue);

    repository.periodsFailure = null;
    container.invalidate(booksProvider);
    final data = await container.read(booksProvider.future);
    expect(data.period, '202611');
  });

  test('cerrar el mes llama al cierre y recarga como cerrado', () async {
    final repository = FakeBooksRepository();
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(booksProvider.future);
    await container.read(booksProvider.notifier).selectPeriod('202610');

    final result = await container.read(booksProvider.notifier).closePeriod();

    expect(result, isA<Success<BookPeriod>>());
    expect(repository.calls, contains('close:202610'));
    final data = container.read(booksProvider).requireValue;
    expect(data.period, '202610');
    expect(data.detail!.state, PeriodState.closed);
  });

  test('un cierre rechazado devuelve el fallo y no recarga', () async {
    final repository = FakeBooksRepository()
      ..closeFailure = const ValidationFailure(
        message: 'El período aún no terminó.',
        code: 'PERIODO_EN_CURSO',
      );
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(booksProvider.future);
    final loads = repository.calls.length;

    final result = await container.read(booksProvider.notifier).closePeriod();

    expect((result as Error<BookPeriod>).failure.code, 'PERIODO_EN_CURSO');
    expect(repository.calls.length, loads + 1);
    expect(container.read(booksProvider).hasValue, isTrue);
  });

  test('sin libro de compras ni resumen carga igual las ventas', () async {
    final repository = FakeBooksRepository()
      ..withoutPurchases = true
      ..details.clear();
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(booksProvider.future);

    await container.read(booksProvider.notifier).selectPeriod('202610');

    final data = container.read(booksProvider).requireValue;
    expect(data.sales.count, 5);
    expect(data.purchases, isNull);
    expect(data.detail, isNull);
    expect(data.bookOf(BookKind.purchases), isNull);
  });

  test('sin RIF de sesion el estado es un fallo de validacion', () async {
    final container = ProviderContainer(
      overrides: [
        booksRepositoryProvider.overrideWithValue(FakeBooksRepository()),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);

    await expectLater(
      container.read(booksProvider.future),
      throwsA(isA<FailureException>()),
    );
  });

  test('sin resumen del core, el saldo sale de los dos libros', () async {
    final repository = FakeBooksRepository()..core = true;
    final container = _container(repository);
    final sub = container.listen(booksProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(booksProvider.future);

    await container.read(booksProvider.notifier).selectPeriod('202610');
    final data = container.read(booksProvider).value!;

    expect(data.detailFromBooks, isTrue);
    expect(data.detail!.ended, isTrue);
    expect(data.detail!.summary.fiscalDebit, 27900);
    expect(data.detail!.summary.fiscalCredit, 31000);
    expect(data.detail!.summary.excessCredit, 3100);
    expect(data.detail!.summary.balanceToPay, 0);
  });

  test('con resumen del repositorio no se arma otro', () async {
    final repository = FakeBooksRepository();
    final container = _container(repository);

    final data = await container.read(booksProvider.future);

    expect(data.detailFromBooks, isFalse);
    expect(data.detail, isNotNull);
  });
}
