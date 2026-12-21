@Tags(['live'])
library;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/network/dio_client.dart';

/// Comprobacion contra el ambiente de desarrollo real.
///
/// **No corre con `make test`**: va detras del tag `live`. Se corre con
/// `make test-live`.
///
/// Prueba solo el borde: que las rutas del domicilio y del cambio de
/// contacto estan publicadas en la pasarela y que las retiradas ya no.
///
/// La pasarela responde 401 a una ruta publicada y 404 a una que no lo esta
/// (no le da un mapa de la API a quien prueba sin token: `EdgeSecurity` de
/// `api-gateway`). Sin token corta antes del servicio, asi que **no escribe
/// nada**. El camino con token exige resolver un captcha y no se automatiza:
/// se verifico a mano el 2026-11-11 (ver `docs/backend-api.md`).
///
/// El 2026-11-11 dev alternaba 401 y 404 en una misma ruta publicada,
/// probablemente instancias de la pasarela con versiones distintas: si este
/// test falla, repetirlo antes de concluir que la ruta no esta.
void main() {
  // El host de `config/dev.json`. El otro (d3jucipic6395b) ya no responde.
  const baseUrl = 'https://d1swf0axwk3b0j.cloudfront.net';
  final dio = buildBareDio(baseUrl: baseUrl);

  for (final (method, path) in [
    ('GET', '/api/taxpayers/addresses/me'),
    ('PUT', '/api/taxpayers/addresses/me'),
    ('GET', '/api/user/contact/me'),
    ('POST', '/api/user/contact-change/otp'),
    ('PUT', '/api/user/contact-change/email'),
    ('PUT', '/api/user/contact-change/primary-phone'),
  ]) {
    test('$method $path sin token responde 401, no 404', () async {
      // Un 404 del gateway significaria que la ruta no esta desplegada.
      await expectLater(
        dio.request<dynamic>(
          path,
          data: method == 'GET' ? null : <String, dynamic>{},
          options: Options(method: method),
        ),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            401,
          ),
        ),
      );
    });
  }

  // Retiradas por backend el 2026-11-11: la app ya no las llama.
  for (final (method, path) in [
    ('PUT', '/api/user/contact-change/mobile'),
    ('PUT', '/api/taxpayers/email/me'),
    ('PATCH', '/api/taxpayers/phones/me'),
  ]) {
    test('$method $path ya no existe (404)', () async {
      await expectLater(
        dio.request<dynamic>(
          path,
          data: <String, dynamic>{},
          options: Options(method: method),
        ),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });
  }
}
