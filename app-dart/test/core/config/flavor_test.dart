import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/flavor.dart';

void main() {
  group('Flavor.fromName', () {
    test('resuelve los tres flavors validos', () {
      expect(Flavor.fromName('dev'), Flavor.dev);
      expect(Flavor.fromName('staging'), Flavor.staging);
      expect(Flavor.fromName('prod'), Flavor.prod);
    });

    test('falla con un nombre desconocido en lugar de elegir un default', () {
      // Preferimos romper al arrancar antes que correr contra el backend
      // equivocado por un typo en el JSON de config.
      expect(
        () => Flavor.fromName('produccion'),
        throwsA(isA<ArgumentError>()),
      );
    });
  });
}
