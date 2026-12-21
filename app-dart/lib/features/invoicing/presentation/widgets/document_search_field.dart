import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// Buscador de la lista de documentos: campo blanco en forma de pastilla con
/// la lupa a la izquierda y, si hay texto, un boton para borrarlo.
///
/// No se arma sobre `AppTextField`: ese campo es el de los formularios (con
/// etiqueta, radio de campo y errores) y no admite una accion tocable a la
/// derecha. El estado vive en el [controller] de quien lo usa, que tambien lo
/// vacia al cambiar de pestaña.
class DocumentSearchField extends StatelessWidget {
  /// Crea el buscador.
  const DocumentSearchField({
    required this.controller,
    required this.onChanged,
    super.key,
    this.hint = _hint,
    this.fieldKey = 'document_search_field',
  });

  /// Texto buscado.
  final TextEditingController controller;

  /// Avisa cada vez que el texto cambia, tambien al borrarlo con el boton.
  final ValueChanged<String> onChanged;

  /// Lo que se lee con el campo vacio.
  final String hint;

  /// Clave de test del campo; la del boton de borrar es `<fieldKey>_clear`
  /// (la de los documentos conserva `document_search_clear`).
  final String fieldKey;

  static const _hint = 'Buscar por número, nombre o RIF';

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
      borderSide: BorderSide(color: AppColors.border),
    );
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => TextField(
        key: Key(fieldKey),
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: AppTypography.fieldInput,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTypography.fieldInput.copyWith(
            color: AppColors.textPlaceholder,
          ),
          filled: true,
          fillColor: AppColors.surfaceWhite,
          contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: const BorderSide(color: AppColors.brand700),
          ),
          prefixIcon: const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: AppIcon(
              LucideIcons.search,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: AppSizes.minTouchTarget,
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  key: Key(
                    fieldKey == 'document_search_field'
                        ? 'document_search_clear'
                        : '${fieldKey}_clear',
                  ),
                  tooltip: 'Borrar la búsqueda',
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                  icon: const AppIcon(
                    LucideIcons.x,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ),
        ),
      ),
    );
  }
}
