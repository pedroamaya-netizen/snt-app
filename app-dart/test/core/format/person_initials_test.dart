import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/format/person_initials.dart';

void main() {
  group('personInitials con el nombre completo', () {
    test('dos nombres y dos apellidos: primer nombre y primer apellido', () {
      expect(personInitials('Víctor José Pérez García'), 'VP');
      expect(personInitials('CARLOS ALBERTO RIVAS PÉREZ'), 'CR');
    });

    test('un nombre y dos apellidos: primer nombre y primer apellido', () {
      expect(personInitials('Mariana Salas Pérez'), 'MS');
    });

    test('un nombre y un apellido', () {
      expect(personInitials('Mariana Salas'), 'MS');
    });

    test('las particulas no cuentan como nombre ni como apellido', () {
      expect(personInitials('María de los Ángeles Pérez García'), 'MP');
      expect(personInitials('Juan Pérez de la Cruz'), 'JP');
    });

    test('con un solo termino no inventa una segunda inicial', () {
      expect(personInitials('Mariana'), 'M');
    });

    test('tolera espacios de mas y cadenas vacias', () {
      expect(personInitials('  Mariana   Salas  '), 'MS');
      expect(personInitials('   '), '');
    });
  });

  group('personInitials con nombres y apellidos separados', () {
    test('usa el primero de cada uno sin adivinar', () {
      // Con solo el nombre completo, "Juan Carlos Rivas" daria "JC".
      expect(
        personInitials(
          'Juan Carlos Rivas',
          givenNames: 'JUAN CARLOS',
          surnames: 'RIVAS',
        ),
        'JR',
      );
    });

    test('salta las particulas del apellido', () {
      expect(
        personInitials(
          'Ana de la Cruz',
          givenNames: 'Ana',
          surnames: 'de la Cruz',
        ),
        'AC',
      );
    });

    test('sin apellidos vuelve al nombre completo', () {
      expect(
        personInitials('Mariana Salas', givenNames: 'Mariana'),
        'MS',
      );
    });
  });
}
