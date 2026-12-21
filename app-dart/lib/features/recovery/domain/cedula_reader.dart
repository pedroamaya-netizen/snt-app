/// Lectura del OCR de una cedula de identidad venezolana. Viene del proyecto
/// `app-demo-captura-cedula`, calibrado con cedulas reales.
///
/// Es Dart puro: decide si un texto es una cedula sin saber de camaras.
library;

/// Nombres de las señales adicionales detectables en el texto.
abstract final class CedulaSignal {
  /// Encabezado del documento.
  static const header = 'encabezado';

  /// La nacionalidad escrita.
  static const nationality = 'nacionalidad';

  /// Una fecha.
  static const date = 'fecha';
}

/// Lo que se leyo de un texto.
class CedulaReading {
  /// Crea la lectura.
  const CedulaReading({
    required this.isValid,
    required this.number,
    required this.digits,
    required this.letter,
    required this.signals,
    required this.normalizedText,
    this.otherDocument = false,
  });

  /// Número obligatorio + al menos 2 de las 3 señales + no es otro documento.
  final bool isValid;

  /// Numero normalizado, por ejemplo `V-25.244.954`.
  final String? number;

  /// Solo los digitos del numero, por ejemplo `25244954`.
  final String? digits;

  /// Letra del documento: `V` o `E`.
  final String? letter;

  /// Señales adicionales detectadas (ver [CedulaSignal]).
  final Set<String> signals;

  /// Texto OCR normalizado (mayúsculas, sin tildes, espacios colapsados).
  final String normalizedText;

  /// El texto contiene palabras clave de otro documento (licencia, pasaporte…).
  final bool otherDocument;

  /// `true` si se encontro un numero de cedula.
  bool get hasNumber => number != null;

  @override
  String toString() =>
      'CedulaReading(isValid: $isValid, number: $number, signals: $signals, '
      'otherDocument: $otherDocument)';
}

/// Decide si un texto es una cedula y extrae su numero.
class CedulaReader {
  /// Crea el lector.
  const CedulaReader();

  /// Señales adicionales mínimas (de 3) que deben acompañar al número.
  static const int minSignals = 2;

  static const Map<String, String> _diacritics = {
    'Á': 'A',
    'À': 'A',
    'Ä': 'A',
    'Â': 'A',
    'É': 'E',
    'È': 'E',
    'Ë': 'E',
    'Ê': 'E',
    'Í': 'I',
    'Ì': 'I',
    'Ï': 'I',
    'Î': 'I',
    'Ó': 'O',
    'Ò': 'O',
    'Ö': 'O',
    'Ô': 'O',
    'Ú': 'U',
    'Ù': 'U',
    'Ü': 'U',
    'Û': 'U',
    'Ñ': 'N',
  };

  static final RegExp _whitespace = RegExp(r'\s+');

  static final RegExp _cedulaVE = RegExp(
    r'\b([VE])\s*[.\-:]?\s*(\d{1,3}(?:[.\s]\d{3}){1,2}|\d{6,8})\b',
  );

  static final RegExp _fecha = RegExp(r'\b\d{2}[-/.]\d{2}[-/.]\d{2,4}\b');

  static const List<String> _encabezados = [
    'REPUBLICA BOLIVARIANA',
    'CEDULA DE IDENTIDAD',
  ];
  static const String _nacionalidad = 'VENEZOLAN';

  /// Palabras clave de otros documentos venezolanos que también llevan
  /// encabezado, número `V-` y fechas (p. ej. la licencia de conducir).
  static const List<String> _otrosDocumentos = [
    'LICENCIA',
    'CONDUCIR',
    'PASAPORTE',
    'PASSPORT',
    'REGISTRO UNICO DE INFORMACION FISCAL',
    'CERTIFICADO MEDICO',
  ];

  /// Mayúsculas, sin tildes (mapa manual) y espacios/saltos colapsados.
  static String normalize(String text) {
    final upper = text.toUpperCase();
    final buffer = StringBuffer();
    for (final rune in upper.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_diacritics[char] ?? char);
    }
    return buffer.toString().replaceAll(_whitespace, ' ').trim();
  }

  /// Formatea dígitos con separador de miles: `25244954` → `25.244.954`.
  static String formatDigits(String digits) {
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
      out.write(digits[i]);
    }
    return out.toString();
  }

  /// Lee [rawText].
  CedulaReading validate(String rawText) {
    final text = normalize(rawText);

    String? letter;
    String? digits;
    Match? numberMatch;
    for (final m in _cedulaVE.allMatches(text)) {
      final d = m.group(2)!.replaceAll(RegExp(r'\D'), '');
      if (d.length >= 6 && d.length <= 8) {
        letter = m.group(1);
        digits = d;
        numberMatch = m;
        break;
      }
    }

    final signals = <String>{};
    if (_encabezados.any(text.contains)) signals.add(CedulaSignal.header);
    if (text.contains(_nacionalidad)) signals.add(CedulaSignal.nationality);
    // La fecha se busca sin el número de cédula para que sus puntos no
    // generen un falso positivo.
    final sinNumero = numberMatch == null
        ? text
        : text.replaceRange(numberMatch.start, numberMatch.end, ' ');
    if (_fecha.hasMatch(sinNumero)) signals.add(CedulaSignal.date);

    final otherDocument = _otrosDocumentos.any(text.contains);
    final isValid =
        digits != null && signals.length >= minSignals && !otherDocument;

    return CedulaReading(
      isValid: isValid,
      number: digits == null ? null : '$letter-${formatDigits(digits)}',
      digits: digits,
      letter: letter,
      signals: signals,
      normalizedText: text,
      otherDocument: otherDocument,
    );
  }
}

/// Confirma una cedula cuando varios cuadros seguidos leen el mismo numero.
///
/// Un solo cuadro no basta: el OCR confunde digitos mientras la camara enfoca,
/// y una cedula mal leida mandaria a SAIME el documento de otra persona.
class StableCedulaReading {
  /// Crea el contador.
  StableCedulaReading({this.reader = const CedulaReader()});

  /// Lecturas iguales que hacen falta.
  static const requiredReadings = 3;

  /// Quien interpreta el texto.
  final CedulaReader reader;

  String? _lastDigits;
  int _count = 0;

  /// Agrega el texto de un cuadro. Devuelve la lectura si ya es estable.
  CedulaReading? feed(String text) {
    final reading = reader.validate(text);
    if (!reading.isValid) {
      _lastDigits = null;
      _count = 0;
      return null;
    }
    _count = reading.digits == _lastDigits ? _count + 1 : 1;
    _lastDigits = reading.digits;
    return _count >= requiredReadings ? reading : null;
  }
}
