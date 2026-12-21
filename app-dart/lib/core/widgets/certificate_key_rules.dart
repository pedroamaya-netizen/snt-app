/// Reglas de la clave de firma del certificado de facturacion electronica.
///
/// Son las de `ReglasPin.esFuerte` del core-facturador: de 8 a 64
/// caracteres, solo ASCII imprimible sin espacios (letras sin acento,
/// numeros y cualquier simbolo), con al menos una mayuscula, una minuscula,
/// un numero y un simbolo, sin tres iguales seguidos (aaa) ni cuatro
/// seguidos que suban o bajen de uno en uno (1234, abcd). Se repiten aca
/// para avisar antes de enviar; el core las vuelve a validar.
///
/// Desde el 14/12 el simbolo es cualquier ASCII imprimible que no sea letra
/// ni numero, igual que la clave de ingreso (`StrongPasswordRule.special`):
/// antes solo valian `# $ * !` y QA no pudo usar un punto. El core y la web
/// cambiaron igual. Siguen fuera la ñ, los acentos, los espacios y lo que no
/// es ASCII (como €).
///
/// Solo valen para una clave **nueva**: al firmar, el core acepta cualquier
/// texto de hasta 64 caracteres, asi que un PIN numerico viejo sigue firmando.
enum CertificateKeyRule {
  /// De 8 a 64 caracteres.
  length('Mínimo 8 caracteres'),

  /// Al menos una letra mayuscula. Todas las reglas de caracteres dicen
  /// «al menos», como las de la clave de acceso (QA, STAPPCONTR-3).
  uppercase('Al menos una letra mayúscula'),

  /// Al menos una letra minuscula.
  lowercase('Al menos una letra minúscula'),

  /// Al menos un numero.
  digit('Al menos un número'),

  /// Al menos un simbolo ASCII imprimible (`. @ # * -`, etc.).
  symbol('Al menos un símbolo (por ejemplo . @ # * -)'),

  /// Sin repeticiones ni secuencias.
  notWeak('Sin repeticiones ni secuencias (aaa, 1234)'),

  /// Solo ASCII imprimible, sin espacios: letras sin acento, numeros y
  /// simbolos.
  charset('Solo letras sin acentos, números y símbolos, sin espacios');

  const CertificateKeyRule(this.label);

  /// Texto que se muestra al usuario.
  final String label;

  static final _upper = RegExp('[A-Z]');
  static final _lower = RegExp('[a-z]');
  static final _number = RegExp('[0-9]');
  static final _symbols = RegExp(r'[!-/:-@\[-`{-~]');
  static final _allowed = RegExp(r'^[!-~]+$');

  /// `true` si [key] cumple esta regla. Una clave vacia no cumple ninguna.
  bool isSatisfiedBy(String key) => switch (this) {
    CertificateKeyRule.length => key.length >= 8 && key.length <= 64,
    CertificateKeyRule.uppercase => key.contains(_upper),
    CertificateKeyRule.lowercase => key.contains(_lower),
    CertificateKeyRule.digit => key.contains(_number),
    CertificateKeyRule.symbol => key.contains(_symbols),
    CertificateKeyRule.notWeak =>
      key.isNotEmpty && !_hasRepetition(key) && !_hasSequence(key),
    CertificateKeyRule.charset => _allowed.hasMatch(key),
  };

  /// `true` si [key] cumple **todas** las reglas.
  static bool allSatisfiedBy(String key) =>
      values.every((rule) => rule.isSatisfiedBy(key));

  /// Tres caracteres iguales seguidos, sin distinguir mayusculas.
  static bool _hasRepetition(String key) {
    final lower = key.toLowerCase();
    for (var i = 2; i < lower.length; i++) {
      if (lower[i] == lower[i - 1] && lower[i] == lower[i - 2]) return true;
    }
    return false;
  }

  /// Cuatro letras o cuatro digitos seguidos que suben o bajan de a uno.
  ///
  /// Un simbolo, o pasar de letra a digito, corta la serie.
  static bool _hasSequence(String key) {
    final lower = key.toLowerCase().codeUnits;
    var up = 1;
    var down = 1;
    for (var i = 1; i < lower.length; i++) {
      final sameKind =
          _isLetter(lower[i]) && _isLetter(lower[i - 1]) ||
          _isDigit(lower[i]) && _isDigit(lower[i - 1]);
      final step = lower[i] - lower[i - 1];
      up = sameKind && step == 1 ? up + 1 : 1;
      down = sameKind && step == -1 ? down + 1 : 1;
      if (up >= 4 || down >= 4) return true;
    }
    return false;
  }

  static bool _isLetter(int unit) => unit >= 0x61 && unit <= 0x7a;

  static bool _isDigit(int unit) => unit >= 0x30 && unit <= 0x39;
}
