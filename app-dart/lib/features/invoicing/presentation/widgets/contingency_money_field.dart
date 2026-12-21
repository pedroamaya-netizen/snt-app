import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';

/// Los centimos que escribe [text]: solo cuentan sus digitos.
int centsOfText(String text) {
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.isEmpty ? 0 : int.parse(digits);
}

/// El texto de [cents] para el campo: `1.500,00`, o vacio si es cero.
String textOfCents(int cents) => cents == 0 ? '' : formatCentsDigits(cents);

/// Un campo de monto que «pone los decimales solo»: se teclean los digitos y
/// el formato los acomoda, `150000` queda `1.500,00`.
class CentsInputFormatter extends TextInputFormatter {
  /// Crea el formateador. [maxDigits] evita montos absurdos.
  const CentsInputFormatter({this.maxDigits = 12});

  /// Digitos maximos (con los decimales).
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > maxDigits) digits = digits.substring(0, maxDigits);
    final cents = digits.isEmpty ? 0 : int.parse(digits);
    final text = textOfCents(cents);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Campo de un monto en bolivares, en centimos.
///
/// El texto lo maneja [controller] (con [textOfCents] se le pone el valor
/// inicial) y [onChanged] avisa los centimos nuevos.
class ContingencyMoneyField extends StatelessWidget {
  /// Crea el campo.
  const ContingencyMoneyField({
    required this.label,
    required this.controller,
    super.key,
    this.onChanged,
    this.errorText,
    this.helperText,
  });

  /// Ayuda bajo el campo.
  final String? helperText;

  /// Etiqueta.
  final String label;

  /// Controlador con el texto formateado.
  final TextEditingController controller;

  /// Se llama con los centimos tras cada cambio.
  final ValueChanged<int>? onChanged;

  /// Error a mostrar bajo el campo.
  final String? errorText;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: label,
    controller: controller,
    hint: '0,00',
    keyboardType: TextInputType.number,
    inputFormatters: const [CentsInputFormatter()],
    errorText: errorText,
    helperText: helperText,
    onChanged: (text) => onChanged?.call(centsOfText(text)),
  );
}
