import 'package:flutter/services.dart';

/// Pasa a mayusculas lo que se escribe, sin mover el cursor.
///
/// Lo usan el captcha y los campos de texto del domicilio fiscal, que el
/// padron guarda en mayusculas.
class UpperCaseFormatter extends TextInputFormatter {
  /// Crea el formateador.
  const UpperCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
