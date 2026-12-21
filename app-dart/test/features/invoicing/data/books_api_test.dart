import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/books_api.dart';
import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/purchases_book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';

import '../../../support/fixtures.dart';

class _MockDio extends Mock implements Dio {}

Response<T> _ok<T>(T data, String path) => Response<T>(
  data: data,
  statusCode: 200,
  requestOptions: RequestOptions(path: path),
);

T _valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => fail('se esperaba exito: $failure'),
};

Map<String, dynamic> _json(String name) =>
    Map<String, dynamic>.from(fixture('invoicing/$name') as Map);

void main() {
  late _MockDio dio;
  late BooksApi api;

  setUp(() {
    dio = _MockDio();
    api = BooksApi(dio);
  });

  group('centsOf', () {
    test('redondea los decimales de coma flotante', () {
      expect(centsOf(0.29), 29);
      expect(centsOf(1.15), 115);
      expect(centsOf(13687.52), 1368752);
      expect(centsOf(-98.6), -9860);
      expect(centsOf(318260), 31826000);
    });
  });

  group('BookDto con las respuestas reales del mock', () {
    test('el libro de compras pasa los decimales a centimos', () {
      final book = BookDto.book(_json('books_purchases_202610.json'));

      expect(book.kind, BookKind.purchases);
      expect(book.count, 3);
      expect(book.totals.vat16, 1368752);
      expect(book.totals.total, 10139452);
      expect(book.entries.last.amounts.total, 5550252);
      expect(book.entries.last.amounts.vat16, 765552);
      expect(book.entries.first.counterpartyName, 'PAPELERÍA CENTRAL C.A.');
    });

    test('el libro de ventas trae la nota de credito en negativo', () {
      final book = BookDto.book(_json('books_sales_202610.json'));

      expect(book.entries, hasLength(5));
      final note = book.entries[2];
      expect(note.type, BookEntryType.creditNote);
      expect(note.amounts.total, -986000);
      expect(note.affectsNumber, '000001');
      expect(book.entries[4].type, BookEntryType.debitNote);
      expect(book.state, PeriodState.open);
      expect(book.closedAt, isNull);
    });

    test('el periodo trae el resumen en centimos', () {
      final period = BookDto.period(_json('books_period_202610.json'));

      expect(period.ended, isTrue);
      expect(period.state, PeriodState.open);
      expect(period.declared, isNull);
      expect(period.summary.balanceToPay, 2607248);
      expect(period.summary.fiscalCredit, 1368752);
      expect(period.summary.salesCount, 5);
      expect(period.summary.purchasesCount, 3);
    });

    test('un asiento de tipo desconocido se descarta', () {
      final json = _json('books_sales_202610.json');
      (json['asientos'] as List<dynamic>)
              .cast<Map<String, dynamic>>()
              .first['tipo'] =
          'OTRO';

      expect(BookDto.book(json).entries, hasLength(4));
    });
  });

  group('SalesBookDto con la respuesta del core', () {
    test('junta los renglones de cada documento en un asiento', () {
      final book = SalesBookDto.book(_json('books_sales_core_202607.json'));

      expect(book.kind, BookKind.sales);
      expect(book.period, '202607');
      expect(book.count, 3);
      expect(book.entries, hasLength(3));

      final invoice = book.entries[0];
      expect(invoice.type, BookEntryType.invoice);
      expect(invoice.number, '00000001');
      expect(invoice.controlNumber, '00-00000001');
      expect(invoice.date, DateTime.utc(2026, 7, 10, 4));
      expect(invoice.counterpartyTaxId, 'J200000972');
      expect(invoice.amounts.total, 180000);
      expect(invoice.amounts.exempt, 10000);
      expect(invoice.amounts.base16, 100000);
      expect(invoice.amounts.vat16, 16000);
      expect(invoice.amounts.base8, 50000);
      expect(invoice.amounts.vat8, 4000);
    });

    test('la nota de credito viene en negativo y anula la factura', () {
      final book = SalesBookDto.book(_json('books_sales_core_202607.json'));

      final note = book.entries[1];
      expect(note.type, BookEntryType.creditNote);
      expect(note.number, '00000002');
      expect(note.affectsNumber, '00000001');
      expect(note.isAnnulmentNote, isTrue);
      expect(note.amounts.total, -11600);
      expect(note.amounts.vat16, -1600);

      final debit = book.entries[2];
      expect(debit.type, BookEntryType.debitNote);
      expect(debit.isAnnulmentNote, isFalse);
      expect(debit.amounts.exempt, 5000);
      expect(debit.amounts.taxableBase, 0);
    });

    test('los totales salen de los bloques y del resumen del core', () {
      final totals = SalesBookDto.book(
        _json('books_sales_core_202607.json'),
      ).totals;

      expect(totals.total, 173400);
      expect(totals.exempt, 15000);
      expect(totals.base16, 90000);
      expect(totals.vat16, 14400);
      expect(totals.base8, 50000);
      expect(totals.vat8, 4000);
      expect(totals.base31, 0);
      expect(totals.withheld, 0);
    });

    test('la alicuota adicional va en su propia columna', () {
      final json = _json('books_sales_core_202607.json');
      final row = (json['renglones'] as List<dynamic>)
          .cast<Map<String, dynamic>>()[1];
      row['alicuota'] = 31.00;
      row['impuesto'] = 155.00;

      final invoice = SalesBookDto.book(json).entries.first;

      expect(invoice.amounts.base8, 0);
      expect(invoice.amounts.base31, 50000);
      expect(invoice.amounts.vat31, 15500);
      expect(invoice.amounts.vat, 31500);
      // Sin el desglose del core (libros anteriores al 11/12) se deriva:
      // round2(500 x 16 %) = 80,00 y el resto en el 15 %.
      expect(invoice.amounts.vat31General, 8000);
      expect(invoice.amounts.vat31Additional, 7500);
      expect(invoice.additionalRateLabel, '16 % + 15 % adic.');
    });

    test('la adicional trae su rotulo y su IVA en dos partes (11/12)', () {
      final book = SalesBookDto.book(_json('books_sales_core_202611.json'));

      final invoice = book.entries.first;
      expect(invoice.additionalRateLabel, '16 % + 15 % adic.');
      expect(invoice.amounts.base31, 100000);
      expect(invoice.amounts.vat31, 31000);
      expect(invoice.amounts.vat31General, 16000);
      expect(invoice.amounts.vat31Additional, 15000);
      final note = book.entries[1];
      expect(note.amounts.vat31General, -1600);
      expect(note.amounts.vat31Additional, -1500);

      expect(book.totals.base31, 90000);
      expect(book.totals.vat31General, 14400);
      expect(book.totals.vat31Additional, 13500);
    });

    test('el debito, lo retenido y la Forma 30 salen del libro', () {
      final book = SalesBookDto.book(_json('books_sales_core_202611.json'));

      expect(book.fiscalDebit, 27900);
      expect(book.withheldByBuyers, 0);
      final forma30 = book.forma30!;
      expect(forma30.total.fiscalDebit, 27900);
      expect(forma30.total.additional.invoices.base, 100000);
      expect(forma30.total.additional.creditNotes.vat, -3100);
      expect(forma30.total.additional.net.vatGeneralPart, 14400);
      expect(forma30.total.additional.net.vatAdditionalPart, 13500);
      expect(forma30.total.general.net.vatGeneralPart, isNull);
      expect(forma30.nonContributors.fiscalDebit, 0);
    });

    test('un libro sin forma30 ni debito total no los inventa', () {
      final book = SalesBookDto.book(_json('books_sales_core_202607.json'));

      expect(book.forma30, isNull);
    });
  });

  group('PurchasesBookDto con la respuesta del core', () {
    test('trae la retencion del renglon y los totales del resumen', () {
      final book = PurchasesBookDto.book(
        _json('books_purchases_core_202607.json'),
      );

      expect(book.kind, BookKind.purchases);
      expect(book.period, '202607');
      final entry = book.entries.single;
      expect(entry.type, BookEntryType.invoice);
      expect(entry.counterpartyTaxId, 'V200000971');
      expect(entry.amounts.total, 126000);
      expect(entry.amounts.exempt, 10000);
      expect(entry.amounts.base16, 100000);
      expect(entry.amounts.vat16, 16000);
      expect(entry.amounts.withheld, 12000);
      expect(entry.withholdingNumber, '20260700000001');
      expect(entry.withholdingDate, DateTime.utc(2026, 7, 12, 4));

      expect(book.totals.total, 126000);
      expect(book.totals.base16, 100000);
      expect(book.totals.vat16, 16000);
      expect(book.totals.withheld, 12000);
    });

    test('la adicional y los creditos deducibles (11/12)', () {
      final book = PurchasesBookDto.book(
        _json('books_purchases_core_202612.json'),
      );

      final entry = book.entries.single;
      expect(entry.additionalRateLabel, '16 % + 15 % adic.');
      expect(entry.amounts.vat31General, 16000);
      expect(entry.amounts.vat31Additional, 15000);
      expect(entry.withholdingDate, DateTime.utc(2026, 12, 8, 4));
      expect(book.totals.vat31General, 16000);
      expect(book.totals.vat31Additional, 15000);
      expect(book.deductibleCredit, 31000);
      expect(book.fiscalDebit, isNull);
    });
  });

  group('BooksApi', () {
    const salesPath = '/api/invoicing/books/sales';

    test('el libro de ventas pide la ruta del gateway con el mes', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          salesPath,
          queryParameters: {'periodo': '202607'},
        ),
      ).thenAnswer(
        (_) async => _ok(_json('books_sales_core_202607.json'), salesPath),
      );

      final book = _valueOf(
        await api.book(bookTaxIdForTest, BookKind.sales, '202607'),
      );

      expect(book!.count, 3);
    });

    test('el libro de compras pide la ruta propuesta con el mes', () async {
      const purchasesPath = '/api/invoicing/books/purchases';
      when(
        () => dio.get<Map<String, dynamic>>(
          purchasesPath,
          queryParameters: {'periodo': '202607'},
        ),
      ).thenAnswer(
        (_) async =>
            _ok(_json('books_purchases_core_202607.json'), purchasesPath),
      );

      final book = _valueOf(
        await api.book(bookTaxIdForTest, BookKind.purchases, '202607'),
      );

      expect(book!.kind, BookKind.purchases);
      expect(book.count, 1);
    });

    DioException notPublished(String path, int status) => DioException(
      requestOptions: RequestOptions(path: path),
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        statusCode: status,
        requestOptions: RequestOptions(path: path),
      ),
    );

    test('el resumen del mes se pide al core', () async {
      final path = BooksApi.periodPath('202610');
      when(
        () => dio.get<Map<String, dynamic>>(path),
      ).thenAnswer((_) async => _ok(_json('books_period_202610.json'), path));

      final period = _valueOf(await api.period(bookTaxIdForTest, '202610'));

      expect(period!.period, '202610');
      expect(period.summary.balanceToPay, 2607248);
    });

    test('sin la ruta del resumen (404) no hay resumen', () async {
      final path = BooksApi.periodPath('202607');
      when(
        () => dio.get<Map<String, dynamic>>(path),
      ).thenThrow(notPublished(path, 404));

      expect(_valueOf(await api.period(bookTaxIdForTest, '202607')), isNull);
    });

    test('cerrar el mes hace POST sin reintento y trae lo declarado', () async {
      final path = BooksApi.closePath('202610');
      final closed = _json('books_period_202610.json')
        ..['estado'] = 'CERRADO'
        ..['cerradoEl'] = '2026-12-19T10:00:00-04:00'
        ..['declarado'] = _json('books_period_202610.json')['resumen'];
      when(
        () => dio.post<Map<String, dynamic>>(
          path,
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok(closed, path));

      final period = _valueOf(
        await api.closePeriod(bookTaxIdForTest, '202610'),
      );

      expect(period.state, PeriodState.closed);
      expect(period.declared!.balanceToPay, 2607248);
      final options =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  path,
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.extra?[RetryInterceptor.noRetryFlag], isTrue);
    });

    test('cerrar sin la ruta del core (404) avisa que no esta', () async {
      final path = BooksApi.closePath('202610');
      when(
        () => dio.post<Map<String, dynamic>>(
          path,
          options: any(named: 'options'),
        ),
      ).thenThrow(notPublished(path, 404));

      final close = await api.closePeriod(bookTaxIdForTest, '202610');

      expect((close as Error<BookPeriod>).failure, isA<ValidationFailure>());
    });

    test('un mes mal escrito no llama al servidor al cerrar', () async {
      final close = await api.closePeriod(bookTaxIdForTest, '2026-10');

      expect((close as Error<BookPeriod>).failure, isA<ValidationFailure>());
      verifyZeroInteractions(dio);
    });

    test('los meses salen del core, el mas reciente primero', () async {
      when(
        () => dio.get<List<dynamic>>(BooksApi.periodsPath),
      ).thenAnswer(
        (_) async => _ok(<dynamic>[
          {
            'periodo': '202609',
            'estado': 'CERRADO',
            'terminado': true,
            'cerradoEl': '2026-10-10T09:00:00-04:00',
          },
          {'periodo': '202611', 'estado': 'ABIERTO', 'terminado': true},
        ], BooksApi.periodsPath),
      );

      final options = _valueOf(await api.periods(bookTaxIdForTest));

      expect(options.map((o) => o.period), ['202611', '202609']);
      expect(options.last.state, PeriodState.closed);
      expect(options.last.closedAt, isNotNull);
    });

    test(
      'un cierre de periodo del core con 422 llega con su mensaje',
      () async {
        final path = BooksApi.closePath('202612');
        final request = RequestOptions(path: path);
        when(
          () => dio.post<Map<String, dynamic>>(
            path,
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response<dynamic>(
              statusCode: 422,
              requestOptions: request,
              data: {
                'detail': 'El período 12/2026 no ha terminado.',
                'codigo': 'PERIODO_EN_CURSO',
              },
            ),
          ),
        );

        final close = await api.closePeriod(bookTaxIdForTest, '202612');

        expect(
          (close as Error<BookPeriod>).failure.message,
          contains('no ha terminado'),
        );
      },
    );

    test('sin periodos en el core, los meses se calculan en Caracas', () async {
      when(() => dio.get<List<dynamic>>(BooksApi.periodsPath)).thenThrow(
        notPublished(BooksApi.periodsPath, 404),
      );
      final caracas = BooksApi(
        dio,
        now: () => DateTime.utc(2026, 12, 1, 2),
      );

      final options = _valueOf(await caracas.periods(bookTaxIdForTest));

      expect(options, hasLength(12));
      expect(options.first.period, '202611');
      expect(options.first.ended, isFalse);
      expect(options[1].period, '202610');
      expect(options.last.period, '202512');
    });

    test('un mes invalido no llama al servidor', () async {
      final badPeriod = await api.book(
        bookTaxIdForTest,
        BookKind.sales,
        '2026-10',
      );

      expect((badPeriod as Error<Book?>).failure, isA<ValidationFailure>());
      verifyZeroInteractions(dio);
    });

    test('el detail del problema+json llega como mensaje', () async {
      final options = RequestOptions(path: salesPath);
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response(
          statusCode: 422,
          requestOptions: options,
          data: {
            'detail': 'El período debe tener el formato AAAAMM.',
            'codigo': 'PERIODO_INVALIDO',
          },
        ),
      );
      when(
        () => dio.get<Map<String, dynamic>>(
          salesPath,
          queryParameters: {'periodo': '202607'},
        ),
      ).thenThrow(exception.copyWith(error: failureFrom(exception)));

      final result = await api.book(bookTaxIdForTest, BookKind.sales, '202607');

      final failure = (result as Error<Book?>).failure;
      expect(failure.message, 'El período debe tener el formato AAAAMM.');
      expect(failure.code, 'PERIODO_INVALIDO');
    });

    group('pdf', () {
      const pdfPath = '/api/invoicing/books/sales/pdf';

      void answer(Response<List<int>> Function(Invocation) reply) => when(
        () => dio.get<List<int>>(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((invocation) async => reply(invocation));

      setUpAll(() => registerFallbackValue(Options()));

      test('pide el PDF con Accept y toma el nombre del adjunto', () async {
        answer(
          (_) => Response<List<int>>(
            data: [37, 80, 68, 70],
            statusCode: 200,
            headers: Headers.fromMap({
              'content-disposition': [
                'attachment; filename="libro-ventas-V200000971-202611.pdf"',
              ],
            }),
            requestOptions: RequestOptions(path: pdfPath),
          ),
        );

        final file = _valueOf(await api.pdf(BookKind.sales, '202611'));

        expect(file.fileName, 'libro-ventas-V200000971-202611.pdf');
        expect(file.bytes, [37, 80, 68, 70]);
        final call = verify(
          () => dio.get<List<int>>(
            captureAny(),
            queryParameters: captureAny(named: 'queryParameters'),
            options: captureAny(named: 'options'),
          ),
        ).captured;
        expect(call[0], pdfPath);
        expect(call[1], {'periodo': '202611'});
        final options = call[2] as Options;
        expect(options.responseType, ResponseType.bytes);
        expect(
          options.headers?['Accept'],
          'application/pdf, application/problem+json',
        );
      });

      test('el de compras usa su ruta y sin adjunto arma el nombre', () async {
        answer(
          (_) => Response<List<int>>(
            data: [37, 80],
            statusCode: 200,
            requestOptions: RequestOptions(path: '/x'),
          ),
        );

        final file = _valueOf(await api.pdf(BookKind.purchases, '202612'));

        expect(file.fileName, 'libro-de-compras-2026-12.pdf');
        verify(
          () => dio.get<List<int>>(
            '/api/invoicing/books/purchases/pdf',
            queryParameters: {'periodo': '202612'},
            options: any(named: 'options'),
          ),
        ).called(1);
      });

      test('el 422 llega en bytes y se lee su detail', () async {
        final options = RequestOptions(path: pdfPath);
        final exception = DioException(
          requestOptions: options,
          type: DioExceptionType.badResponse,
          response: Response<List<int>>(
            statusCode: 422,
            requestOptions: options,
            data: utf8.encode(
              jsonEncode({
                'detail': 'El período va como AAAAMM.',
                'codigo': 'PERIODO_INVALIDO',
              }),
            ),
          ),
        );
        when(
          () => dio.get<List<int>>(
            any(),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          ),
        ).thenThrow(exception);

        final result = await api.pdf(BookKind.sales, '202611');

        final failure = (result as Error<BookPdfFile>).failure;
        expect(failure.message, 'El período va como AAAAMM.');
        expect(failure.code, 'PERIODO_INVALIDO');
      });

      test('un mes invalido no llama al servidor', () async {
        final result = await api.pdf(BookKind.sales, '2026-11');

        expect(
          (result as Error<BookPdfFile>).failure,
          isA<ValidationFailure>(),
        );
        verifyZeroInteractions(dio);
      });
    });

    test('un JSON incompleto es un fallo, no una excepcion', () async {
      when(
        () => dio.get<Map<String, dynamic>>(
          salesPath,
          queryParameters: {'periodo': '202607'},
        ),
      ).thenAnswer(
        (_) async => _ok(<String, dynamic>{'rif': 'V200000971'}, salesPath),
      );

      final result = await api.book(bookTaxIdForTest, BookKind.sales, '202607');

      expect((result as Error<Book?>).failure, isA<UnknownFailure>());
    });
  });
}

const bookTaxIdForTest = 'V000000010';
