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
/// Prueba solo el borde: que las dos rutas nuevas existen en el gateway y
/// exigen token. El 200 no se automatiza porque exige resolver un captcha.
void main() {
  const baseUrl = 'https://d3jucipic6395b.cloudfront.net';
  final dio = buildBareDio(baseUrl: baseUrl);

  for (final path in [
    '/api/taxpayers/profile/me',
    '/api/types/contribuitor',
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
