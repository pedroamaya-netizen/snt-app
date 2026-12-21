import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';

/// «Domicilio fiscal» del cliente persona juridica (08/12), en el paso del
/// cliente de la factura y del cobro rapido.
///
/// El texto lo guarda [controller], que la pantalla precarga con el domicilio
/// del registro (`fiscalAddress.line` de `billing-parties`); se puede
/// corregir. Hasta [maxAddressLength] caracteres, el limite del core. La
/// pantalla decide cuando mostrarlo (solo RIF `J`, `G` o `C`) y pasa el
/// error de `receiverAddressProblem` en [errorText].
class ReceiverAddressField extends StatelessWidget {
  /// Crea el campo.
  const ReceiverAddressField({
    required this.controller,
    super.key,
    this.errorText,
    this.onChanged,
  });

  /// El domicilio escrito.
  final TextEditingController controller;

  /// El error a mostrar debajo, o `null`.
  final String? errorText;

  /// Avisa cada cambio, para quitar el error.
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: 'Domicilio fiscal',
    controller: controller,
    isRequired: true,
    helperText: 'Es obligatorio en la factura a una persona jurídica.',
    errorText: errorText,
    maxLines: 3,
    textCapitalization: TextCapitalization.sentences,
    inputFormatters: [LengthLimitingTextInputFormatter(maxAddressLength)],
    onChanged: onChanged,
  );
}
