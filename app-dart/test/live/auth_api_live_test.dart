@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/auth/data/auth_api.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';

/// Comprobacion contra el ambiente de desarrollo real.
///
/// **No corre con `make test`**: esta detras del tag `live` porque pega a la
/// red. Se corre a mano con `fvm flutter test --tags live test/live`.
///
/// Prueba lo que ningun mock puede probar: que los tipos de respuesta
/// declarados en `AuthApi` coinciden con lo que el servidor manda de verdad
/// —texto plano, PNG, booleano crudo— y que los bodies se serializan bien.
void main() {
  const baseUrl = 'https://d1swf0axwk3b0j.cloudfront.net';

  late ApiAuthRemoteDataSource remote;
  late CaptchaApi captcha;

  setUp(() {
    // Se usa `buildBareDio` y no un `Dio` pelado a proposito: el cliente de la
    // app fija `contentType: application/json`, y sin esa cabecera el servicio
    // responde **500** a `POST /api/captcha` en vez de procesarlo. Un test
    // armado con un Dio por defecto pasaria a acusar al backend de un fallo que
    // es del cliente.
    remote = ApiAuthRemoteDataSource(AuthApi(buildBareDio(baseUrl: baseUrl)));
    captcha = CaptchaApi(buildBareDio(baseUrl: baseUrl));
  });

  test('el flujo de captcha responde los tipos declarados', () async {
    final token = (await captcha.captchaToken()).trim();
    expect(token, matches(RegExp(r'^[0-9a-f-]{36}$')), reason: 'UUID pelado');

    final image = await captcha.captchaImage(token);
    expect(image.take(4), [0x89, 0x50, 0x4E, 0x47], reason: 'firma PNG');
    expect(image.length, greaterThan(100));

    // Un codigo casi seguro incorrecto: interesa que devuelva `false` y no que
    // reviente al decodificar un booleano crudo.
    final verified = await captcha.verifyCaptcha(
      VerifyCaptchaRequestDto(token: token, code: 'ZZZZZZ'),
    );
    expect(verified, isFalse);
  });

  test('signin serializa el body y rechaza un captcha sin verificar', () async {
    final token = (await captcha.captchaToken()).trim();
    await captcha.captchaImage(token);

    // El captcha nunca se verifico, asi que el backend debe rechazarlo. Lo que
    // se comprueba es que llego bien formado: si el body no se serializara,
    // el error seria "falta el usuario", no "captcha".
    await expectLater(
      remote.signIn(
        username: 'usuario-inexistente-de-prueba',
        password: 'clave-de-prueba',
        captchaToken: token,
      ),
      throwsA(
        isA<DioException>()
            .having((e) => e.response?.statusCode, 'status', 400)
            .having(
              (e) => (e.response?.data as Map?)?['message'],
              'message del servicio',
              contains('captcha'),
            ),
      ),
    );
  });

  test('session-active es publico y lee active', () async {
    // Un usuario que no existe responde `false`, igual que uno sin sesion:
    // lo que se comprueba es que la ruta esta publicada en el gateway (sin
    // token) y que el cuerpo encaja con el DTO.
    final response = await remote.sessionActive(
      'usuario-inexistente-de-prueba',
    );

    expect(response.active, isFalse);
  });

  test('me sin token responde el problem+json del gateway', () async {
    await expectLater(
      remote.me(),
      throwsA(
        isA<DioException>()
            .having((e) => e.response?.statusCode, 'status', 401)
            .having(
              (e) => (e.response?.data as Map?)?['type'],
              'type RFC 7807',
              contains('authentication-required'),
            ),
      ),
    );
  });
}
