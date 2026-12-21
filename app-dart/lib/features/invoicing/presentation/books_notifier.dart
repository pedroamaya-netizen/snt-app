import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/books_api.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/books_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

part 'books_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Repositorio de los libros de compra y venta.
@Riverpod(keepAlive: true)
BooksRepository booksRepository(Ref ref) =>
    BooksApi(ref.watch(invoicingDioProvider));

/// Lo que muestra la pantalla de libros: un mes con sus dos libros.
@immutable
class BooksData {
  /// Crea los datos.
  const BooksData({
    required this.taxId,
    required this.holderName,
    required this.periods,
    required this.period,
    required this.detail,
    required this.sales,
    required this.purchases,
    this.purchasesFailure,
    this.detailFromBooks = false,
    this.forma99030,
  });

  /// RIF del titular, sin guiones.
  final String taxId;

  /// Nombre del titular, para el encabezado y los archivos.
  final String holderName;

  /// Los meses del selector, del mas reciente al mas antiguo.
  final List<BookPeriodOption> periods;

  /// El mes que se ve (`AAAAMM`).
  final String period;

  /// Lo que se declara y si esta cerrado; `null` si no hay con que
  /// calcularlo (falta el libro de compras o el debito del de ventas).
  final BookPeriod? detail;

  /// [detail] lo armo la app con los dos libros del core
  /// ([coreBookPeriod]): no hay cierre del mes ni lo que paso de meses
  /// anteriores.
  final bool detailFromBooks;

  /// Libro de ventas del mes.
  final Book sales;

  /// Libro de compras del mes; `null` si no se pudo leer
  /// ([purchasesFailure]).
  final Book? purchases;

  /// Por que no hay libro de compras. El de compras es secundario: su fallo
  /// no tapa el de ventas.
  final Failure? purchasesFailure;

  /// Las casillas de la forma 99030 del mes; `null` si el core aun no las
  /// calcula o no se pudieron leer: la planilla se oculta.
  final Forma99030? forma99030;

  /// El libro de [kind], o `null` si todavia no existe.
  Book? bookOf(BookKind kind) => switch (kind) {
    BookKind.sales => sales,
    BookKind.purchases => purchases,
  };
}

/// Los libros de compra y venta del perfil activo.
///
/// **Observa el perfil y la identidad de la sesion**, igual que el inicio de
/// la facturacion: un cambio de identidad no pasa por `unauthenticated`.
/// El mes por defecto es el mas reciente de `/periodos`; cambiarlo con
/// [selectPeriod] vuelve a pedir los dos libros y el resumen.
///
/// El RIF y el titular salen de la cuenta activa de la facturacion
/// ([requireInvoicingAccount]), la misma del inicio y del detalle.
@Riverpod(retry: _noAutoRetry)
class BooksNotifier extends _$BooksNotifier {
  /// El mes pedido por el usuario; sobrevive a un `Reintentar`.
  String? _requested;

  /// Carga los meses y el mes elegido (por defecto, el mas reciente).
  @override
  Future<BooksData> build() async {
    final account = requireInvoicingAccount(ref);
    final repository = ref.watch(booksRepositoryProvider);
    final taxId = account.taxId;
    final holder = account.name;

    final periods = _valueOrThrow(await repository.periods(taxId));
    final requested = _requested;
    final period =
        requested != null && periods.any((p) => p.period == requested)
        ? requested
        : latestPeriod(periods);
    if (period == null) {
      throw const FailureException(
        ValidationFailure(message: 'Todavía no hay meses con movimiento.'),
      );
    }

    final (detail, sales, purchases, form) = await (
      repository.period(taxId, period),
      repository.book(taxId, BookKind.sales, period),
      repository.book(taxId, BookKind.purchases, period),
      repository.forma99030(taxId, period),
    ).wait;

    final salesBook =
        _valueOrThrow(sales) ??
        (throw const FailureException(UnknownFailure()));
    final purchasesBook = switch (purchases) {
      Success(:final value) => value,
      Error() => null,
    };
    final saved = _valueOrThrow(detail);
    // El core no tiene resumen del mes: el saldo sale de los dos libros
    // (guia del core §6.3).
    final derived = saved == null
        ? coreBookPeriod(
            period,
            salesBook,
            purchasesBook,
            ended: periods.any((p) => p.period == period && p.ended),
          )
        : null;

    return BooksData(
      taxId: taxId,
      holderName: holder,
      periods: periods,
      period: period,
      detail: saved ?? derived,
      detailFromBooks: derived != null,
      // La planilla es secundaria: si falla, solo se oculta.
      forma99030: switch (form) {
        Success(:final value) => value,
        Error() => null,
      },
      sales: salesBook,
      purchases: purchasesBook,
      purchasesFailure: switch (purchases) {
        Success() => null,
        Error(:final failure) => failure,
      },
    );
  }

  /// Cambia el mes que se ve y recarga los libros.
  Future<void> selectPeriod(String period) async {
    if (state.value?.period == period) return;
    _requested = period;
    ref.invalidateSelf();
    await _settle();
  }

  /// Cierra el mes que se ve y recarga. Devuelve el resultado del cierre
  /// para que la pantalla avise; en un fallo no toca lo que se ve.
  Future<Result<BookPeriod>> closePeriod() async {
    final data = state.value;
    if (data == null) return const Error(UnknownFailure());
    final result = await ref
        .read(booksRepositoryProvider)
        .closePeriod(data.taxId, data.period);
    if (result is Success<BookPeriod>) {
      ref.invalidateSelf();
      await _settle();
    }
    return result;
  }

  Future<void> _settle() async {
    try {
      await future;
      // La pantalla lee el error del estado; aca solo se espera.
    } on Object catch (_) {}
  }

  static T _valueOrThrow<T>(Result<T> result) => switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}
