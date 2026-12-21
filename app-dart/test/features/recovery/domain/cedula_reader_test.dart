import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/domain/cedula_reader.dart';

String cedula(String number, {bool tildes = true}) => tildes
    ? '''
REPÚBLICA BOLIVARIANA DE VENEZUELA
CÉDULA DE IDENTIDAD
$number
APELLIDOS
PÉREZ GONZÁLEZ
NOMBRES
JUAN CARLOS
F. NACIMIENTO 12/05/1990
EDO. CIVIL SOLTERO
VENEZOLANO
'''
    : '''
REPUBLICA BOLIVARIANA DE VENEZUELA
CEDULA DE IDENTIDAD
$number
APELLIDOS
PEREZ GONZALEZ
NOMBRES
JUAN CARLOS
F. NACIMIENTO 12/05/1990
VENEZOLANO
''';

void main() {
  const validator = CedulaReader();

  group('normalize', () {
    test('mayúsculas, sin tildes y espacios colapsados', () {
      expect(
        CedulaReader.normalize(
          'República  Bolivariana\n\nde  Venezuela  Ñandú',
        ),
        'REPUBLICA BOLIVARIANA DE VENEZUELA NANDU',
      );
    });
  });

  group('número de cédula', () {
    const aceptados = {
      'V 25.244.954': 'V-25.244.954',
      'V25244954': 'V-25.244.954',
      'V 5.123.456': 'V-5.123.456',
      'V-123.456': 'V-123.456',
      'V 25 244 954': 'V-25.244.954',
      'V.30.111.222': 'V-30.111.222',
      'V: 12345678': 'V-12.345.678',
    };
    aceptados.forEach((entrada, esperado) {
      test('acepta "$entrada"', () {
        final r = validator.validate(cedula(entrada));
        expect(r.number, esperado);
        expect(r.isValid, isTrue, reason: r.toString());
      });
    });

    test('rechaza "V 1234" (muy corto)', () {
      final r = validator.validate(cedula('V 1234'));
      expect(r.number, isNull);
      expect(r.isValid, isFalse);
    });

    test('rechaza número de 9 dígitos', () {
      final r = validator.validate(cedula('V 123456789'));
      expect(r.number, isNull);
      expect(r.isValid, isFalse);
    });

    test('acepta la cedula de extranjero', () {
      final texto = cedula('E 81.234.567')
          .replaceAll('VENEZOLANO', 'COLOMBIANO');
      final r = const CedulaReader().validate(texto);
      expect(r.number, 'E-81.234.567');
      expect(r.letter, 'E');
      expect(r.digits, '81234567');
      expect(r.isValid, isTrue);
    });

    test('no confunde palabras que empiezan por V', () {
      final r = validator.validate('VENEZOLANO 123456 VIGENTE 12/05/2030');
      expect(r.number, isNull);
    });
  });

  group('señales y regla de decisión', () {
    test('cédula con tildes detecta las 3 señales', () {
      final r = validator.validate(cedula('V 25.244.954'));
      expect(r.signals, {
        CedulaSignal.header,
        CedulaSignal.nationality,
        CedulaSignal.date,
      });
    });

    test('cédula sin tildes (OCR) también es válida', () {
      final r = validator.validate(cedula('V 25.244.954', tildes: false));
      expect(r.isValid, isTrue);
    });

    test('válida con número + 2 de 3 señales (sin fecha legible)', () {
      final r = validator.validate(
        'REPUBLICA BOLIVARIANA DE VENEZUELA V 25.244.954 VENEZOLANA',
      );
      expect(r.isValid, isTrue);
    });

    test('el número con puntos no cuenta como fecha', () {
      final r = validator.validate('V 25.244.954 VENEZOLANO');
      expect(r.signals.contains(CedulaSignal.date), isFalse);
      expect(r.isValid, isFalse);
    });

    test('número sin encabezado ni fecha es inválido', () {
      final r = validator.validate('V-25.244.954 VENEZOLANO');
      expect(r.hasNumber, isTrue);
      expect(r.isValid, isFalse);
    });

    test('encabezado y señales sin número es inválido', () {
      final r = validator.validate(cedula(''));
      expect(r.isValid, isFalse);
    });
  });

  group('cédulas modelo (texto tipo OCR)', () {
    test('modelo actual, bloques en orden de lectura', () {
      const texto = '''
REPUBLICA BOLIVARIANA DE VENEZUELA
CEDULA DE IDENTIDAD
V 29.532.180
014
Juan Dugarte
Director
APELLIDOS
CAGUAMO MARCANO
NOMBRES
VERNIS JOSUE
FIRMA TITULAR
22-05-2001 SOLTERO
F. NACIMIENTO EDO CIVIL
27-01-2019 01-2024
F. EXPEDICION F. VENCIMIENTO
VENEZOLANO
''';
      final r = validator.validate(texto);
      expect(r.isValid, isTrue);
      expect(r.number, 'V-29.532.180');
      expect(r.signals, hasLength(3));
    });

    test('modelo con año de 2 dígitos y bloques desordenados', () {
      const texto = '''
MM683
Juan Dugarte Director
V 22.222.222
REPUBLICA BOLIVARIANA DE VENEZUELA
10-12-98 SOLTERO
CEDULA DE IDENTIDAD
08-05-17 05-2027
VENEZOLANO
''';
      final r = validator.validate(texto);
      expect(r.isValid, isTrue);
      expect(r.number, 'V-22.222.222');
    });

    test('modelo antiguo sin encabezado legible', () {
      const texto = '''
V 14.076.215
MM206 Hugo Cabezas Director
14-01-80 SOLTERA
12-06-04 06-2014
VENEZOLANO
''';
      final r = validator.validate(texto);
      expect(r.isValid, isTrue);
      expect(r.signals, {CedulaSignal.nationality, CedulaSignal.date});
    });
  });

  group('negativos', () {
    test('texto aleatorio', () {
      expect(
        validator.validate('Lorem ipsum dolor sit amet 2024 café').isValid,
        isFalse,
      );
    });

    test('texto vacío', () {
      expect(validator.validate('').isValid, isFalse);
    });

    test('factura / otro documento con fecha y número', () {
      const factura = '''
FACTURA N° 000123
FECHA: 12/05/2024
RIF J-12345678-9
TOTAL BS. 1.234.567
''';
      expect(validator.validate(factura).isValid, isFalse);
    });

    test('licencia de conducir venezolana', () {
      const licencia = '''
REPÚBLICA BOLIVARIANA DE VENEZUELA
INTT
LICENCIA PARA CONDUCIR
V 25.244.954
PÉREZ GONZÁLEZ JUAN CARLOS
F. NAC 12/05/1990
VENCE 12/05/2030
''';
      final r = validator.validate(licencia);
      expect(r.otherDocument, isTrue);
      expect(r.isValid, isFalse);
    });

    test('pasaporte venezolano', () {
      const pasaporte = '''
REPUBLICA BOLIVARIANA DE VENEZUELA
PASAPORTE PASSPORT
V 25.244.954 VENEZOLANA 12/05/1990
''';
      expect(validator.validate(pasaporte).isValid, isFalse);
    });
  });

  group('StableCedulaReading', () {
    String texto(String numero) => cedula(numero);

    test('confirma tras tres lecturas iguales seguidas', () {
      final stable = StableCedulaReading();

      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed(texto('V 25.244.954'))?.digits, '25244954');
    });

    test('un numero distinto empieza la cuenta de nuevo', () {
      final stable = StableCedulaReading();

      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed(texto('V 25.244.984')), isNull);
      expect(stable.feed(texto('V 25.244.984')), isNull);
      expect(stable.feed(texto('V 25.244.984'))?.digits, '25244984');
    });

    test('un cuadro que no es cedula empieza la cuenta de nuevo', () {
      final stable = StableCedulaReading();

      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed(texto('V 25.244.954')), isNull);
      expect(stable.feed('una foto cualquiera'), isNull);
      expect(stable.feed(texto('V 25.244.954')), isNull);
    });
  });
}
