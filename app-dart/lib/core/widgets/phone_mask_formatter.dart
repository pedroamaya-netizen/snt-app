import 'package:flutter/services.dart';

/// Mascara de telefono del kit v3 (`mascaraTelefono`): `0414 123 4567`.
///
/// Solo deja digitos, a lo sumo 11, y agrupa 4, 3 y 4 con espacios. Quien la
/// usa manda el valor sin espacios ([digitsOf]).
class PhoneMaskFormatter extends TextInputFormatter {
  /// Crea la mascara.
  const PhoneMaskFormatter();

  /// Digitos de un telefono enmascarado.
  static String digitsOf(String value) => value.replaceAll(RegExp(r'\D'), '');

  /// [digits] con la mascara aplicada.
  static String mask(String digits) {
    final d = digits.length > 11 ? digits.substring(0, 11) : digits;
    return [
      if (d.isNotEmpty) d.substring(0, d.length < 4 ? d.length : 4),
      if (d.length > 4) d.substring(4, d.length < 7 ? d.length : 7),
      if (d.length > 7) d.substring(7),
    ].join(' ');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final masked = mask(digitsOf(newValue.text));
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: masked.length),
    );
  }
}
