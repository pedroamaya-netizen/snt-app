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
/// Prueba solo el borde: que las tres rutas de `tax-account-service` que usa
/// la app estan desplegadas y exigen token. Una ruta que el gateway no conoce
/// responde 404, no 401. El 200 no se automatiza porque exige resolver un
/// captcha.
void main() {
  const baseUrl = 'https://d3jucipic6395b.cloudfront.net';
  final dio = buildBareDio(baseUrl: baseUrl);

  const window = 'fechaDesde=2025-09-27&fechaHasta=2026-09-27&page=0&size=200';

  for (final path in [
    '/api/compromisos?page=0&size=200',
    '/api/estado-cuenta/transacciones?$window',
    '/api/estado-cuenta/no-conciliados?$window',
  ]) {
    test('$path sin token responde 401', () async {
      await expectLater(
        dio.get<dynamic>(path),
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
}
