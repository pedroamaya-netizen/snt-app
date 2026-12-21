@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/core/network/hmac_signer.dart';

/// Comprueba la firma HMAC contra el ambiente de desarrollo real.
///
/// Se corre con `make test-live`, que inyecta `config/dev.json`. El secreto
/// **nunca se imprime**: lo que se afirma es el codigo de respuesta.
///
/// **No crea ninguna verificacion facial.** El cuerpo que manda es invalido a
/// proposito: si la firma sirve, el backend llega a validar el cuerpo y
/// responde 400; si no sirviera, cortaria antes con 401. Esa es justamente la
/// distincion que interesa, y sale gratis.
void main() {
  late Dio dio;

  setUp(() {
    dio = buildBareDio(baseUrl: AppConfig.apiBaseUrl)
      ..interceptors.insert(
        0,
        HmacInterceptor(
          signer: HmacSigner(
            clientId: AppConfig.hmacClientId,
            secret: AppConfig.hmacClientSecretSaime,
          ),
        ),
      );
  });

  Future<Response<dynamic>> post(Object body, {bool sign = true}) =>
      dio.post<dynamic>(
        '/api/saime/verifications',
        data: body,
        options: Options(
          extra: {if (sign) HmacInterceptor.signFlag: true},
          // Interesa el codigo de respuesta, no que dio lance.
          validateStatus: (_) => true,
        ),
      );

  test('la configuracion de HMAC llego a la build', () {
    expect(AppConfig.hmacClientId, isNotEmpty);
    expect(
      AppConfig.hmacClientSecretSaime,
      isNotEmpty,
      reason: 'falta HMAC_CLIENT_SECRET_SAIME en config/dev.json',
    );
  });

  test('sin firmar, el gateway responde 401', () async {
    // Precondicion del test siguiente: si esto no diera 401, el 400 de abajo
    // no probaria que la firma sirve.
    final response = await post(
      {'identificationCode': 'CI', 'identificationSerial': 'no-cumple'},
      sign: false,
    );

    expect(response.statusCode, 401);
  });

  test('firmada, el gateway la deja pasar hasta la validacion', () async {
    final response = await post({
      'identificationCode': 'CI',
      'identificationSerial': 'no-cumple-el-patron',
    });

    expect(
      response.statusCode,
      isNot(401),
      reason: 'un 401 aca significa que la firma no coincide',
    );
    expect(
      response.statusCode,
      400,
      reason: 'llego a validar el cuerpo, que es lo que se queria comprobar',
    );
  });
}
