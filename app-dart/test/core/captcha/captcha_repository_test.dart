import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/result.dart';

class _MockCaptchaApi extends Mock implements CaptchaApi {}

DioException _httpError(int statusCode) {
  final options = RequestOptions(path: '/api/captcha');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
    ),
  );
}

void main() {
  late _MockCaptchaApi api;
  late ApiCaptchaRepository repository;

  setUpAll(() {
    registerFallbackValue(const VerifyCaptchaRequestDto(token: '', code: ''));
  });

  setUp(() {
    api = _MockCaptchaApi();
    repository = ApiCaptchaRepository(api);
  });

  group('ApiCaptchaRepository.requestCaptcha', () {
    test('encadena token e imagen en ese orden y recorta el token', () async {
      // `GET /api/captcha` es el request que genera el codigo: sin la imagen
      // pedida, verificar falla siempre.
      when(api.captchaToken).thenAnswer((_) async => 'uuid-1\n');
      when(() => api.captchaImage('uuid-1')).thenAnswer((_) async => [1, 2]);

      final result = await repository.requestCaptcha();

      final challenge = (result as Success<CaptchaChallenge>).value;
      expect(challenge.token, 'uuid-1');
      expect(challenge.image, Uint8List.fromList([1, 2]));
      verifyInOrder([api.captchaToken, () => api.captchaImage('uuid-1')]);
    });

    test('un fallo de la imagen es un Error, no una excepcion', () async {
      when(api.captchaToken).thenAnswer((_) async => 'uuid-1');
      when(() => api.captchaImage(any())).thenThrow(_httpError(500));

      expect(
        await repository.requestCaptcha(),
        isA<Error<CaptchaChallenge>>(),
      );
    });
  });

  group('ApiCaptchaRepository.verifyCaptcha', () {
    test('manda el codigo recortado y en mayusculas', () async {
      when(() => api.verifyCaptcha(any())).thenAnswer((_) async => true);

      await repository.verifyCaptcha(token: 'uuid-1', code: ' gyq8jz ');

      verify(
        () => api.verifyCaptcha(
          const VerifyCaptchaRequestDto(token: 'uuid-1', code: 'GYQ8JZ'),
        ),
      ).called(1);
    });

    test('false es un Success: el token sigue vivo', () async {
      when(() => api.verifyCaptcha(any())).thenAnswer((_) async => false);

      final result = await repository.verifyCaptcha(token: 't', code: 'x');

      expect((result as Success<bool>).value, isFalse);
    });

    test('un fallo de red es un Error', () async {
      when(() => api.verifyCaptcha(any())).thenThrow(_httpError(500));

      final result = await repository.verifyCaptcha(token: 't', code: 'x');

      expect(result, isA<Error<bool>>());
    });
  });

  group('FakeCaptchaRepository', () {
    final fake = FakeCaptchaRepository(latency: Duration.zero);

    test('emite un token distinto en cada pedido', () async {
      final first = await fake.requestCaptcha();
      final second = await fake.requestCaptcha();

      expect(
        (first as Success<CaptchaChallenge>).value.token,
        isNot((second as Success<CaptchaChallenge>).value.token),
      );
    });

    test('la imagen es un PNG', () async {
      final result = await fake.requestCaptcha();
      final image = (result as Success<CaptchaChallenge>).value.image;

      // Firma PNG: 0x89 'P' 'N' 'G'.
      expect(image.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });

    test('solo rechaza el codigo vacio', () async {
      expect(
        await fake.verifyCaptcha(token: 't', code: 'ABC123'),
        isA<Success<bool>>().having((s) => s.value, 'value', isTrue),
      );
      expect(
        await fake.verifyCaptcha(token: 't', code: '   '),
        isA<Success<bool>>().having((s) => s.value, 'value', isFalse),
      );
    });
  });
}
