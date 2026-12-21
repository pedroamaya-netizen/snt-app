@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/network/dio_client.dart';

/// "Saltar verificación" contra el ambiente de desarrollo real.
///
/// **No corre con `make test`**: esta detras del tag `live`. Se corre con
/// `fvm flutter test --tags live test/live/identity_bypass_live_test.dart`.
///
/// Solo manda cedulas sin inscripcion abierta o mal formadas: no fuerza
/// ninguna fila. El camino feliz necesita abrir un proceso con captcha y se
/// prueba recorriendo la app.
void main() {
  // El host de `config/dev.json`.
  const baseUrl = 'https://d1swf0axwk3b0j.cloudfront.net';
  late ApiIdentityBypass bypass;

  setUp(() => bypass = ApiIdentityBypass(buildBareDio(baseUrl: baseUrl)));

  test('una cedula sin inscripcion abierta responde 404', () async {
    final result = await bypass.forceVerified('V-1');

    final failure = (result as Error<bool>).failure;
    expect(failure, isA<NotFoundFailure>());
    expect(
      failure.message,
      'No existe una inscripción en proceso para esa cédula.',
    );
  });

  test('una cedula mal formada responde 400 con su mensaje', () async {
    final result = await bypass.forceVerified('J-123');

    final failure = (result as Error<bool>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, contains('letra V o E'));
  });
}
