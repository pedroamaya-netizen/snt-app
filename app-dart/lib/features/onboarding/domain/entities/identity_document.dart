/// Documento de identidad con el que se pide la verificacion facial.
///
/// El backend exige `identificationSerial` con el patron `^[A-Z]-\d+$` —una
/// letra mayuscula, guion y solo digitos—, y los datos de la app no vienen asi:
/// el camino "soy nuevo" guarda la nacionalidad y el numero por separado, y el
/// de usuario existente trae la cedula formateada con puntos (`V-00.000.001`).
/// Esta clase es el unico lugar donde se resuelve esa diferencia.
class IdentityDocument {
  const IdentityDocument._(this.code, this.serial);

  /// Arma el documento a partir de la nacionalidad y el numero por separado.
  ///
  /// Es el camino "soy nuevo": la persona elige `V` o `E` y escribe su cedula.
  factory IdentityDocument.fromParts({
    required String nationality,
    required String number,
  }) => IdentityDocument._(
    _cedula,
    '${nationality.trim().toUpperCase()}-${_onlyDigits(number)}',
  );

  /// Arma el documento a partir de una cedula ya formateada.
  ///
  /// Es el camino del usuario existente, donde el dato llega como
  /// `V-00.000.001`. Devuelve `null` si no se puede interpretar, en vez de
  /// construir un serial invalido que el backend rechazaria con un 400 que no
  /// explica nada.
  static IdentityDocument? tryParse(String value) {
    final trimmed = value.trim().toUpperCase();
    final letter = trimmed.isEmpty ? '' : trimmed[0];
    final digits = _onlyDigits(trimmed);

    if (!_letterPattern.hasMatch(letter) || digits.isEmpty) return null;

    return IdentityDocument._(_cedula, '$letter-$digits');
  }

  /// Tipo de documento, tal como lo espera el backend.
  ///
  /// Siempre `CI`: la app solo ofrece cedula venezolana (`V`) o de extranjero
  /// (`E`), que son las dos cedulas. El valor `P`, pasaporte, existe en el
  /// contrato pero ninguna pantalla lo ofrece todavia.
  final String code;

  /// Serial normalizado, con el patron que exige el backend.
  final String serial;

  static const _cedula = 'CI';
  static final _letterPattern = RegExp(r'^[A-Z]$');

  static String _onlyDigits(String value) =>
      value.replaceAll(RegExp('[^0-9]'), '');

  /// `true` si el serial cumple el patron `^[A-Z]-\d+$`.
  bool get isValid => _serialPattern.hasMatch(serial);

  static final _serialPattern = RegExp(r'^[A-Z]-\d+$');

  // La cedula es un dato personal: no se imprime completa.
  @override
  String toString() => 'IdentityDocument($code, ${serial[0]}-***)';
}
