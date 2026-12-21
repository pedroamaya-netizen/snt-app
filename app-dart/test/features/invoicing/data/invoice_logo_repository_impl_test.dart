import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/invoicing/data/invoice_logo_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';

import '../../../support/logo_bytes.dart';
import '../../../support/tiny_png.dart';

class _MockDio extends Mock implements Dio {}

const String _path = InvoiceLogoRepositoryImpl.path;

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _problem(int status, Object? body) {
  final options = RequestOptions(path: _path);
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(statusCode: status, requestOptions: options, data: body),
  );
  return exception.copyWith(error: failureFrom(exception));
}

Failure _failureOf<T>(Result<T> result) => switch (result) {
  Error(:final failure) => failure,
  Success() => fail('se esperaba un fallo'),
};

T _valueOf<T>(Result<T> result) => switch (result) {
  Success(:final value) => value,
  Error(:final failure) => fail('se esperaba exito: $failure'),
};

void main() {
  late _MockDio dio;
  late InvoiceLogoRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(Options()));

  setUp(() {
    dio = _MockDio();
    repository = InvoiceLogoRepositoryImpl(dio);
  });

  void stubPut(Future<Response<Map<String, dynamic>>> Function() answer) =>
      when(
        () => dio.put<Map<String, dynamic>>(
          _path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => answer());

  Response<Map<String, dynamic>> putOk(String tipo) => Response(
    data: {'tipo': tipo, 'tamano': 70, 'actualizadoEn': '2026-12-11'},
    statusCode: 200,
    requestOptions: RequestOptions(path: _path),
  );

  group('logo', () {
    test('reads the bytes and the type from the image itself', () async {
      when(
        () => dio.get<List<int>>(_path, options: any(named: 'options')),
      ).thenAnswer(
        (_) async => Response(
          data: kTinyPng,
          statusCode: 200,
          headers: Headers.fromMap({
            Headers.contentTypeHeader: ['image/png'],
          }),
          requestOptions: RequestOptions(path: _path),
        ),
      );

      final logo = _valueOf(await repository.logo());

      expect(logo, isA<InvoiceLogo>());
      expect(logo!.bytes, kTinyPng);
      expect(logo.contentType, 'image/png');
      final options =
          verify(
                () => dio.get<List<int>>(
                  _path,
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.responseType, ResponseType.bytes);
    });

    test('404 LOGO_NO_CONFIGURADO means no logo', () async {
      when(
        () => dio.get<List<int>>(_path, options: any(named: 'options')),
      ).thenThrow(
        _problem(
          404,
          utf8.encode(jsonEncode({'codigo': 'LOGO_NO_CONFIGURADO'})),
        ),
      );

      expect(_valueOf(await repository.logo()), isNull);
    });

    test('another error reads the JSON body sent as bytes', () async {
      when(
        () => dio.get<List<int>>(_path, options: any(named: 'options')),
      ).thenThrow(
        _problem(
          500,
          utf8.encode(jsonEncode({'detail': 'Se cayó', 'codigo': 'X'})),
        ),
      );

      final failure = _failureOf(await repository.logo());

      expect(failure.code, 'X');
      expect(failure.message, 'Se cayó');
    });
  });

  group('upload', () {
    test('sends the part logo as multipart, without automatic retry', () async {
      stubPut(() async => putOk('image/png'));

      final logo = _valueOf(await repository.upload(kTinyPng));

      expect(logo.contentType, 'image/png');
      expect(logo.bytes, kTinyPng);
      final captured = verify(
        () => dio.put<Map<String, dynamic>>(
          _path,
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;
      final form = captured[0] as FormData;
      expect(form.files.single.key, 'logo');
      expect(form.files.single.value.filename, 'logo.png');
      expect(form.files.single.value.contentType.toString(), 'image/png');
      final options = captured[1] as Options;
      expect(options.extra?[RetryInterceptor.noRetryFlag], isTrue);
    });

    test('a JPEG goes as logo.jpg', () async {
      stubPut(() async => putOk('image/jpeg'));

      await repository.upload(jpegHeader(10, 10));

      final form =
          verify(
                () => dio.put<Map<String, dynamic>>(
                  _path,
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as FormData;
      expect(form.files.single.value.filename, 'logo.jpg');
    });

    test('409 CONFLICTO retries once with a new multipart', () async {
      var calls = 0;
      stubPut(() async {
        calls++;
        if (calls == 1) {
          throw _problem(409, {'codigo': 'CONFLICTO', 'detail': 'x'});
        }
        return putOk('image/png');
      });

      expect(
        _valueOf(await repository.upload(kTinyPng)).contentType,
        'image/png',
      );
      expect(calls, 2);
    });

    test('422 LOGO_MUY_GRANDE reads the app message', () async {
      stubPut(
        () async => throw _problem(422, {
          'codigo': 'LOGO_MUY_GRANDE',
          'detail': 'El logo excede',
        }),
      );

      final failure = _failureOf(await repository.upload(kTinyPng));

      expect(failure.code, 'LOGO_MUY_GRANDE');
      expect(failure.message, contains('2 MB'));
      verify(
        () => dio.put<Map<String, dynamic>>(
          _path,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).called(1);
    });
  });

  group('delete', () {
    test('204 is success', () async {
      when(() => dio.delete<void>(_path)).thenAnswer(
        (_) async => Response<void>(
          statusCode: 204,
          requestOptions: RequestOptions(path: _path),
        ),
      );

      expect(await repository.delete(), isA<Success<void>>());
    });

    test('an error comes back as failure', () async {
      when(() => dio.delete<void>(_path)).thenThrow(_problem(500, null));

      expect(await repository.delete(), isA<Error<void>>());
    });
  });
}
