import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/config/flavor.dart';

void main() {
  group('AppConfig', () {
    // `flutter test` corre sin --dart-define-from-file, asi que estos tests
    // describen el comportamiento con los defaults: flavor dev y URL vacia.
    test('cae al flavor dev cuando no se inyecta FLAVOR', () {
      expect(AppConfig.flavor, Flavor.dev);
    });

    test('validate() falla si falta API_BASE_URL', () {
      expect(
        AppConfig.validate,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('dart-define-from-file'),
          ),
        ),
      );
    });

    test('el gateway local por http solo se admite en dev', () {
      const gateway = 'http://localhost:8080';

      expect(AppConfig.isDevLocalHttp(Flavor.dev, gateway), isTrue);
      expect(
        AppConfig.isDevLocalHttp(Flavor.dev, 'http://10.0.2.2:8080'),
        isTrue,
      );
      expect(AppConfig.isDevLocalHttp(Flavor.staging, gateway), isFalse);
      expect(AppConfig.isDevLocalHttp(Flavor.prod, gateway), isFalse);
      expect(
        AppConfig.isDevLocalHttp(Flavor.dev, 'http://api.seniat.example'),
        isFalse,
      );
    });

    test('useFakeAuth es false si no se pidio explicitamente', () {
      expect(AppConfig.useFakeAuth, isFalse);
    });

    test('analyticsEnabled es false sin flavor nativo (tests y dev)', () {
      // `flutter test` no tiene `--flavor`: si esto diera true, una build
      // sin flavor nativo mandaria datos de uso.
      expect(AppConfig.analyticsEnabled, isFalse);
    });
  });

  group('AppConfig.bcsEnvironmentProblem', () {
    test('acepta el nombre de ambiente en cualquier flavor', () {
      for (final flavor in Flavor.values) {
        expect(AppConfig.bcsEnvironmentProblem(flavor, 'staging'), isNull);
      }
    });

    test('exige el valor fuera de prod', () {
      // Vacio, el SDK va a produccion y no encuentra la transaccion creada
      // en preproduccion: es el TRANSACTION_NOT_FOUND que esto previene.
      expect(
        AppConfig.bcsEnvironmentProblem(Flavor.dev, ''),
        contains('config/dev.json'),
      );
      expect(
        AppConfig.bcsEnvironmentProblem(Flavor.staging, ''),
        contains('config/staging.json'),
      );
    });

    test('en prod permite vacio para usar el default del SDK', () {
      expect(AppConfig.bcsEnvironmentProblem(Flavor.prod, ''), isNull);
    });

    test('rechaza URL, dominio o mayusculas', () {
      for (final value in [
        'https://basprepservices.ex-cle.com',
        'basprepservices.ex-cle.com',
        'Staging',
        '-staging',
      ]) {
        expect(
          AppConfig.bcsEnvironmentProblem(Flavor.dev, value),
          contains('inválido'),
          reason: value,
        );
      }
    });
  });
}
