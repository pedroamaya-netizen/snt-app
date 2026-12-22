import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/forma99030_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/purchases_book_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/sales_book_dto.dart';
import 'package:seniat/features/invoicing/data/facturador_failure.dart';
import 'package:seniat/features/invoicing/data/withholding_api.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/books_repository.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/forma99030.dart';

/// [BooksRepository] contra el core-facturador, detras del api-gateway.
///
/// El core arma el libro de ventas
/// (`GET /api/invoicing/books/sales?periodo=AAAAMM`) y, desde el 08/12, el
/// de compras (`/api/v1/me/libros/compras`; ⚠ su ruta del gateway,
/// [WithholdingPaths.purchasesBook], todavia no esta publicada). El RIF lo
/// toma del token, no de la ruta. El PDF de cada libro lo arma el core
/// (`/api/invoicing/books/<libro>/pdf`; ⚠ en la rama del gateway, pendiente
/// de despliegue). Los meses del selector se calculan en el
/// telefono mientras el core no publique los periodos. Los periodos, el
/// resumen del mes y el cierre ([periodsPath]) usan el contrato que el core ya
/// tiene en `/api/v1/libros/{rif}/periodos`; ⚠ su ruta del gateway todavia
/// no esta publicada: con 404 o 501 la app vuelve a calcular los meses y
/// no muestra el cierre. Faltantes anotados en
/// `docs/redesign-v3-backend-gaps.md`.
class BooksApi implements BooksRepository {
  /// Crea el repositorio. El cliente ya trae la URL base y la sesion;
  /// `now` decide el mes en curso (los tests lo fijan).
  BooksApi(this._dio, {this._now = DateTime.now});

  final Dio _dio;
  final DateTime Function() _now;

  static const _salesPath = '/api/invoicing/books/sales';

  /// `GET ?periodo=`: las casillas de la forma 99030 del mes. ⚠ Propuesta:
  /// el core todavia no la publica; con 404 la app oculta la planilla.
  static const forma99030Path = '/api/invoicing/books/forma-99030';

  /// `GET` → `/api/v1/me/libros/periodos`: los meses con su estado.
  static const periodsPath = '/api/invoicing/books/periods';

  /// `GET` → `/api/v1/me/libros/periodos/{AAAAMM}`: lo que se declara.
  static String periodPath(String period) => '$periodsPath/$period';

  /// `POST` → `/api/v1/me/libros/periodos/{AAAAMM}/cierre`: cierra el mes.
  static String closePath(String period) => '${periodPath(period)}/close';

  /// `GET ?periodo=` → `/api/v1/me/libros/ventas.pdf` o `compras.pdf`.
  static String pdfPath(BookKind kind) => switch (kind) {
    BookKind.sales => '$_salesPath/pdf',
    BookKind.purchases => '${WithholdingPaths.purchasesBook}/pdf',
  };

  static final _validPeriod = RegExp(r'^\d{4}(0[1-9]|1[0-2])$');

  static const _invalidPeriod = ValidationFailure(
    message: 'El mes no es válido.',
  );

  static const _closingUnavailable = ValidationFailure(
    message: 'El cierre del mes todavía no está disponible.',
  );

  @override
  Future<Result<List<BookPeriodOption>>> periods(String taxId) async {
    final result = await _sendOrNull<List<dynamic>, List<BookPeriodOption>>(
      () => _dio.get<List<dynamic>>(periodsPath),
      (body) => [
        for (final item in body)
          BookDto.option(Map<String, dynamic>.from(item as Map)),
      ]..sort((a, b) => b.period.compareTo(a.period)),
    );
    return switch (result) {
      // El core no publica los periodos: los 12 meses del telefono.
      Success(value: null) => Success(recentPeriods(_now())),
      Success(:final value?) => Success(value),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<Book?>> book(String taxId, BookKind kind, String period) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return switch (kind) {
      BookKind.sales => _send<Map<String, dynamic>, Book?>(
        () => _dio.get<Map<String, dynamic>>(
          _salesPath,
          queryParameters: {'periodo': period},
        ),
        SalesBookDto.book,
      ),
      BookKind.purchases => _send<Map<String, dynamic>, Book?>(
        () => _dio.get<Map<String, dynamic>>(
          WithholdingPaths.purchasesBook,
          queryParameters: {'periodo': period},
        ),
        PurchasesBookDto.book,
      ),
    };
  }

  @override
  Future<Result<BookPeriod?>> period(String taxId, String period) {
    if (!_validPeriod.hasMatch(period)) {
      return Future.value(const Error(_invalidPeriod));
    }
    return _sendOrNull<Map<String, dynamic>, BookPeriod>(
      () => _dio.get<Map<String, dynamic>>(periodPath(period)),
      BookDto.period,
    );
  }

  @override
  Future<Result<Forma99030?>> forma99030(String taxId, String period) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result = await _send<Map<String, dynamic>, Forma99030?>(
      () => _dio.get<Map<String, dynamic>>(
        forma99030Path,
        queryParameters: {'periodo': period},
      ),
      (body) => Forma99030Dto.forma99030(body, period),
    );
    return switch (result) {
      Error(failure: NotFoundFailure()) => const Success(null),
      _ => result,
    };
  }

  @override
  Future<Result<BookPeriod>> closePeriod(String taxId, String period) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    final result = await _sendOrNull<Map<String, dynamic>, BookPeriod>(
      () => _dio.post<Map<String, dynamic>>(
        closePath(period),
        // Un POST repetido tras un corte ya cerrado respondera
        // PERIODO_YA_CERRADO, pero el reintento no lo decide la app.
        options: Options(extra: {RetryInterceptor.noRetryFlag: true}),
      ),
      BookDto.period,
    );
    return switch (result) {
      Success(value: null) => const Error(_closingUnavailable),
      Success(:final value?) => Success(value),
      Error(:final failure) => Error(failure),
    };
  }

  @override
  Future<Result<BookPdfFile>> pdf(BookKind kind, String period) async {
    if (!_validPeriod.hasMatch(period)) return const Error(_invalidPeriod);
    try {
      final response = await _dio.get<List<int>>(
        pdfPath(kind),
        queryParameters: {'periodo': period},
        options: Options(
          responseType: ResponseType.bytes,
          // Con problem+json el 422 PERIODO_INVALIDO llega en JSON.
          headers: {'Accept': 'application/pdf, application/problem+json'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) return const Error(UnknownFailure());
      return Success(
        BookPdfFile(
          fileName:
              attachmentFileName(
                response.headers.value('content-disposition'),
              ) ??
              bookFileName(kind, period, 'pdf'),
          bytes: Uint8List.fromList(data),
        ),
      );
    } on DioException catch (e) {
      return Error(facturadorFailure(withJsonBody(e)));
    }
  }

  /// Como [_send], pero un 404 o 501 (el core no publica la ruta todavia)
  /// responde `Success(null)` en vez de un fallo.
  Future<Result<T?>> _sendOrNull<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse,
  ) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 501) return const Success(null);
      return Error(facturadorFailure(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }

  Future<Result<T>> _send<B, T>(
    Future<Response<B>> Function() request,
    T Function(B body) parse,
  ) async {
    try {
      final data = (await request()).data;
      if (data == null) return const Error(UnknownFailure());
      return Success(parse(data));
    } on DioException catch (e) {
      return Error(facturadorFailure(e));
    } on FormatException catch (e) {
      return Error(UnknownFailure(cause: e));
      // Un campo ausente o de otro tipo salta como TypeError al castear.
      // ignore: avoid_catching_errors, el JSON malformado no es un bug nuestro
    } on TypeError catch (e) {
      return Error(UnknownFailure(cause: e));
    }
  }
}
