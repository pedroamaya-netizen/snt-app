import 'package:flutter/material.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';

/// Un `Selector` del prototipo de facturacion: el campo que abre las
/// opciones de texto en una hoja.
///
/// Lo usan el asistente de la factura y «Facturar con QR» para los plazos.
/// El texto de cada opcion es tambien su codigo.
class OptionSelectField extends StatelessWidget {
  /// Crea el selector.
  const OptionSelectField({
    required this.fieldKey,
    required this.label,
    required this.placeholder,
    required this.options,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// Clave del campo (la de la hoja es `<fieldKey>_sheet`), para los tests.
  final String fieldKey;

  /// Etiqueta de arriba.
  final String label;

  /// Texto cuando no hay valor.
  final String placeholder;

  /// Las opciones, tal como se muestran.
  final List<String> options;

  /// La opcion elegida, o `null`.
  final String? value;

  /// Se llama con la opcion elegida.
  final ValueChanged<String> onChanged;

  static CatalogOption _option(String text) =>
      CatalogOption(code: text, label: text);

  @override
  Widget build(BuildContext context) => CatalogSelectField(
    fieldKey: fieldKey,
    label: label,
    placeholder: placeholder,
    options: [for (final o in options) _option(o)],
    value: value == null ? null : _option(value!),
    onChanged: (option) => onChanged(option.code),
    onRetry: () {},
  );
}
