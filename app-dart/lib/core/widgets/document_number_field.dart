import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';

/// Nombre de cada letra de documento, como la hoja del kit v3.
const Map<String, String> documentTypeNames = {
  'V': 'Venezolano',
  'E': 'Extranjero',
  'J': 'Jurídico',
  'G': 'Gobierno',
  'P': 'Pasaporte',
  'C': 'Comunal',
};

/// Documento en una sola linea: la letra a la izquierda y el numero, sin
/// puntos ni guiones, a la derecha. Es el `CampoDocumento` / `CampoRif` del
/// kit v3.
///
/// La letra abre una hoja inferior con los tipos de [types]. El numero lo
/// guarda [controller]; la letra la guarda quien llama, que la recibe por
/// [onTypeChanged] y la devuelve en [type].
///
/// Con [digitsOnly] en `false` el numero acepta letras y usa el teclado de
/// texto. Es el puente del acceso de empresa y la activacion mientras el
/// backend no acepte el RIF como usuario: permite escribir el usuario del
/// portal a mano. El login ya no lo usa.
class DocumentNumberField extends StatelessWidget {
  /// Crea el campo.
  const DocumentNumberField({
    required this.label,
    required this.type,
    required this.onTypeChanged,
    required this.controller,
    super.key,
    this.types = const ['V', 'E', 'J', 'G', 'P'],
    this.hint = '12345678',
    this.maxLength = 9,
    this.digitsOnly = true,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
    this.enabled = true,
    this.typeKey,
    this.numberKey,
  });

  /// Etiqueta de arriba ("Cédula o RIF").
  final String label;

  /// Letra elegida.
  final String type;

  /// Se llama con la letra nueva al elegirla en la hoja.
  final ValueChanged<String> onTypeChanged;

  /// Numero escrito.
  final TextEditingController controller;

  /// Letras que ofrece la hoja.
  final List<String> types;

  /// Ejemplo dentro del campo vacio.
  final String hint;

  /// Largo maximo del numero.
  final int maxLength;

  /// Si el numero acepta solo digitos.
  final bool digitsOnly;

  /// Error comun de la letra y el numero.
  final String? errorText;

  /// Ayuda debajo del campo; se oculta si hay error.
  final String? helperText;

  /// Se llama al escribir el numero.
  final ValueChanged<String>? onChanged;

  /// Accion del teclado.
  final TextInputAction? textInputAction;

  /// Se llama al confirmar con el teclado.
  final ValueChanged<String>? onSubmitted;

  /// Foco del numero.
  final FocusNode? focusNode;

  /// Con `false` no se puede cambiar ni la letra ni el numero.
  final bool enabled;

  /// Clave del selector de la letra (para las pruebas).
  final Key? typeKey;

  /// Clave del campo del numero (para las pruebas).
  final Key? numberKey;

  Future<void> _chooseType(BuildContext context) async {
    final chosen = await showAppBottomSheet<String>(
      context,
      title: 'Tipo de documento',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, letter) in types.indexed)
            _TypeRow(
              letter: letter,
              selected: letter == type,
              last: index == types.length - 1,
            ),
        ],
      ),
    );
    if (chosen != null && chosen != type) onTypeChanged(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final borderColor = hasError ? AppColors.error : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.fieldLabel),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // `excludeSemantics` tapa la accion del InkWell: el toque va
            // tambien en el nodo, o el lector de pantalla no puede activarlo.
            Semantics(
              key: typeKey,
              button: true,
              enabled: enabled,
              label: 'Tipo de documento: ${documentTypeNames[type] ?? type}',
              onTap: enabled ? () => _chooseType(context) : null,
              excludeSemantics: true,
              child: InkWell(
                onTap: enabled ? () => _chooseType(context) : null,
                borderRadius: BorderRadius.circular(AppRadius.input),
                child: Container(
                  width: 72,
                  height: AppSizes.field,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: enabled
                        ? AppColors.surfaceWhite
                        : AppColors.neutral50,
                    borderRadius: BorderRadius.circular(AppRadius.input),
                    border: Border.all(
                      color: borderColor,
                      width: hasError ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          type,
                          style: AppTypography.fieldInput.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const AppIcon(
                        LucideIcons.chevronDown,
                        size: 16,
                        color: AppColors.neutral500,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppTextField(
                key: numberKey,
                label: label,
                // La etiqueta ya va arriba de la fila completa.
                hideLabel: true,
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                hint: hint,
                errorText: errorText,
                // El error se pinta abajo, a todo el ancho de la fila.
                showExternalErrorText: false,
                keyboardType: digitsOnly
                    ? TextInputType.number
                    : TextInputType.visiblePassword,
                textInputAction: textInputAction,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                inputFormatters: [
                  if (digitsOnly) FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(maxLength),
                ],
              ),
            ),
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          AppFieldError(errorText!),
        ] else if (helperText != null) ...[
          const SizedBox(height: 6),
          Text(
            helperText!,
            style: AppTypography.fieldMessage.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeRow extends StatelessWidget {
  const _TypeRow({
    required this.letter,
    required this.selected,
    required this.last,
  });

  final String letter;
  final bool selected;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(letter),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        decoration: BoxDecoration(
          border: last
              ? null
              : const Border(bottom: BorderSide(color: AppColors.neutral100)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.brand50,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                letter,
                style: AppTypography.fieldLabel.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.brand900,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                documentTypeNames[letter] ?? letter,
                style: AppTypography.fieldInput,
              ),
            ),
            if (selected)
              const AppIcon(
                LucideIcons.check,
                size: 18,
                color: AppColors.brand900,
              ),
          ],
        ),
      ),
    );
  }
}
