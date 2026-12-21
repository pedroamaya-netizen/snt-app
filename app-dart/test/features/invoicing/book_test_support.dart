import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/purchases_book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/domain/books_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';

import '../../support/fixtures.dart';

const bookTaxId = 'V000000010';

Map<String, dynamic> _json(String name) =>
    Map<String, dynamic>.from(fixture('invoicing/$name') as Map);

/// El libro de ventas de octubre, tal como lo devolvio el mock.
Book salesOctober() => BookDto.book(_json('books_sales_202610.json'));

/// El libro de compras de octubre, tal como lo devolvio el mock.
Book purchasesOctober() => BookDto.book(_json('books_purchases_202610.json'));

/// El libro de ventas del core (ejemplo Bruno 26): una factura en la
/// alicuota adicional y su nota de credito, con `forma30`.
Book salesCoreNovember() =>
    SalesBookDto.book(_json('books_sales_core_202611.json'));

/// El libro de compras del core (ejemplo Bruno 33): una factura en la
/// alicuota adicional retenida.
Book purchasesCoreDecember() =>
    PurchasesBookDto.book(_json('books_purchases_core_202612.json'));

/// El libro de ventas de octubre con otros asientos.
Book salesBookWith(List<BookEntry> entries) {
  final base = salesOctober();
  return Book(
    taxId: base.taxId,
    kind: base.kind,
    period: base.period,
    state: base.state,
    count: entries.length,
    totals: base.totals,
    entries: entries,
  );
}

/// El resumen de octubre, tal como lo devolvio el mock.
BookPeriod periodOctober() => BookDto.period(_json('books_period_202610.json'));

/// Un periodo vacio, sin movimiento.
BookPeriod emptyPeriod(
  String period, {
  PeriodState state = PeriodState.open,
  bool ended = false,
}) => BookPeriod(
  period: period,
  state: state,
  ended: ended,
  entriesAfterClosing: 0,
  needsSubstitute: false,
  summary: const PeriodSummary(
    fiscalDebit: 0,
    fiscalCredit: 0,
    previousCredit: 0,
    quota: 0,
    excessCredit: 0,
    monthWithholdings: 0,
    previousWithholdings: 0,
    deductedWithholdings: 0,
    excessWithholdings: 0,
    balanceToPay: 0,
    salesCount: 0,
    purchasesCount: 0,
  ),
);

/// Un libro vacio.
Book emptyBook(BookKind kind, String period) => Book(
  taxId: bookTaxId,
  kind: kind,
  period: period,
  state: PeriodState.open,
  count: 0,
  totals: const BookAmounts(),
  entries: const [],
);

/// Repositorio en memoria: noviembre (en curso, vacio) y octubre (los
/// libros reales del mock, terminado y sin cerrar).
class FakeBooksRepository implements BooksRepository {
  FakeBooksRepository({List<BookPeriodOption>? options})
    : options =
          options ??
          const [
            BookPeriodOption(
              period: '202611',
              state: PeriodState.open,
              ended: false,
            ),
            BookPeriodOption(
              period: '202610',
              state: PeriodState.open,
              ended: true,
            ),
          ] {
    details['202611'] = emptyPeriod('202611');
    details['202610'] = periodOctober();
  }

  List<BookPeriodOption> options;
  final details = <String, BookPeriod>{};
  Failure? periodsFailure;

  /// Como el core hoy: sin libro de compras.
  bool withoutPurchases = false;

  /// Como el core del 11/12: sin resumen del mes, y octubre trae los libros
  /// del core ([salesCoreNovember] y [purchasesCoreDecember]).
  bool core = false;
  Failure? closeFailure;
  final calls = <String>[];

  /// Si no es `null`, el PDF falla con este fallo.
  Failure? pdfFailure;

  /// Si no es `null`, los periodos y los libros esperan a que se complete:
  /// la pantalla se queda cargando.
  Completer<void>? gate;

  @override
  Future<Result<List<BookPeriodOption>>> periods(String taxId) async {
    await gate?.future;
    calls.add('periods:$taxId');
    final failure = periodsFailure;
    return failure != null ? Error(failure) : Success(options);
  }

  @override
  Future<Result<Book?>> book(String taxId, BookKind kind, String period) async {
    await gate?.future;
    calls.add('book:${kind.path}:$period');
    if (kind == BookKind.purchases && withoutPurchases) {
      return const Success(null);
    }
    if (period != '202610') return Success(emptyBook(kind, period));
    if (core) {
      return Success(
        kind == BookKind.sales ? salesCoreNovember() : purchasesCoreDecember(),
      );
    }
    return Success(
      kind == BookKind.sales ? salesOctober() : purchasesOctober(),
    );
  }

  @override
  Future<Result<BookPeriod?>> period(String taxId, String period) async {
    calls.add('period:$period');
    return Success(core ? null : details[period]);
  }

  /// Las casillas por mes; sin entrada, el core aun no las calcula.
  final forma99030s = <String, Forma99030>{};

  @override
  Future<Result<Forma99030?>> forma99030(String taxId, String period) async {
    calls.add('forma99030:$period');
    return Success(forma99030s[period]);
  }

  @override
  Future<Result<BookPeriod>> closePeriod(String taxId, String period) async {
    calls.add('close:$period');
    final failure = closeFailure;
    if (failure != null) return Error(failure);
    final open = details[period]!;
    final closed = BookPeriod(
      period: period,
      state: PeriodState.closed,
      ended: true,
      closedAt: DateTime.parse('2026-11-16T10:00:00-04:00'),
      entriesAfterClosing: 0,
      needsSubstitute: false,
      summary: open.summary,
      declared: open.summary,
    );
    details[period] = closed;
    return Success(closed);
  }

  @override
  Future<Result<BookPdfFile>> pdf(BookKind kind, String period) async {
    calls.add('pdf:${kind.path}:$period');
    final failure = pdfFailure;
    if (failure != null) return Error(failure);
    return Success(
      BookPdfFile(
        fileName: 'libro-${kind.path}-$bookTaxId-$period.pdf',
        bytes: Uint8List.fromList([37, 80]),
      ),
    );
  }
}

/// Servicio de compartir que anota lo que le piden.
class FakeFileShare implements FileShareService {
  final shared = <({String fileName, String mimeType, Uint8List bytes})>[];

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async {
    shared.add((fileName: fileName, mimeType: mimeType, bytes: bytes));
  }

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async {}
}
