import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';

void main() {
  group('IdentityDocument.fromParts', () {
    test('arma el serial que exige el backend', () {
      final documento = IdentityDocument.fromParts(
        nationality: 'V',
        number: '13615115',
      );

      expect(documento.code, 'CI');
      expect(documento.serial, 'V-13615115');
      expect(documento.isValid, isTrue);
    });

    test('descarta puntos y espacios del numero', () {
      // El teclado y el formateo de la pantalla pueden dejar separadores; el
      // patron del backend solo acepta digitos.
      final documento = IdentityDocument.fromParts(
        nationality: 'v',
        number: ' 13.615.115 ',
      );

      expect(documento.serial, 'V-13615115');
    });
  });

  group('IdentityDocument.tryParse', () {
    test('interpreta la cedula formateada del perfil', () {
      // Es como llega en el camino del usuario existente.
      final documento = IdentityDocument.tryParse('V-00.000.001');

      expect(documento?.serial, 'V-00000001');
      expect(documento?.isValid, isTrue);
    });

    test('acepta la cedula de extranjero', () {
      expect(IdentityDocument.tryParse('E-1234567')?.serial, 'E-1234567');
    });

    test('devuelve null si no hay digitos', () {
      // Mejor null que un serial invalido: el backend lo rechazaria con un 400
      // que no explica nada, y el fallo aparecería recien al abrir la camara.
      expect(IdentityDocument.tryParse('V-'), isNull);
      expect(IdentityDocument.tryParse(''), isNull);
    });

    test('devuelve null si no empieza por una letra', () {
      expect(IdentityDocument.tryParse('12345678'), isNull);
      expect(IdentityDocument.tryParse('-12345678'), isNull);
    });

    test('el toString no expone la cedula completa', () {
      final documento = IdentityDocument.tryParse('V-13615115')!;

      expect(documento.toString(), isNot(contains('13615115')));
    });
  });
}
