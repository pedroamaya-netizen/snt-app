import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';

/// Burbuja de un mensaje: la de quien escribe, a la derecha en azul claro.
class ChatBubble extends StatelessWidget {
  /// Crea la burbuja.
  const ChatBubble({
    required this.text,
    required this.isUser,
    super.key,
    this.action,
  });

  /// Texto del mensaje.
  final String text;

  /// `true` si lo escribio quien usa la app.
  final bool isUser;

  /// Enlace debajo del texto, si el mensaje propone algo.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * (isUser ? 0.75 : 0.8),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isUser ? AppColors.brand50 : AppColors.surfaceWhite,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(AppRadius.lg),
              topRight: const Radius.circular(AppRadius.lg),
              bottomLeft: Radius.circular(isUser ? AppRadius.lg : AppRadius.sm),
              bottomRight: Radius.circular(
                isUser ? AppRadius.sm : AppRadius.lg,
              ),
            ),
            border: Border.all(
              color: isUser ? AppColors.brand100 : AppColors.border,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  text,
                  style: AppTypography.paragraph.copyWith(
                    color: isUser ? AppColors.brand900 : AppColors.textPrimary,
                  ),
                ),
                ?action,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Los tres puntos de "esta escribiendo".
class ChatTyping extends StatelessWidget {
  /// Crea el indicador.
  const ChatTyping({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: 'El asesor está escribiendo',
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var dot = 0; dot < 3; dot++)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brand300,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: 8),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo y boton de enviar de una conversacion.
class ChatComposer extends StatelessWidget {
  /// Crea el compositor.
  const ChatComposer({
    required this.inputKey,
    required this.sendKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    required this.onSend,
    super.key,
  });

  /// Clave del campo.
  final Key inputKey;

  /// Clave del boton de enviar.
  final Key sendKey;

  /// Rotulo oculto del campo, para el lector de pantalla.
  final String label;

  /// Texto de ayuda dentro del campo.
  final String hint;

  /// Texto escrito.
  final TextEditingController controller;

  /// `false` mientras se espera la respuesta.
  final bool enabled;

  /// Avisa que cambio el texto, para encender o apagar el boton.
  final VoidCallback onChanged;

  /// Envia lo escrito.
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final canSend = enabled && controller.text.trim().isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: AppTextField(
            key: inputKey,
            label: label,
            hint: hint,
            hideLabel: true,
            controller: controller,
            textInputAction: TextInputAction.send,
            onChanged: (_) => onChanged(),
            onSubmitted: (_) => onSend(),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        IconButton.filled(
          key: sendKey,
          onPressed: canSend ? onSend : null,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.brand900,
            disabledBackgroundColor: AppColors.neutral300,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          icon: const AppIcon(
            LucideIcons.send,
            size: 18,
            color: AppColors.textOnDark,
          ),
          tooltip: 'Enviar',
        ),
      ],
    );
  }
}
