import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_back_button.dart';

/// Titulo de la tarea: el `Titulo` del kit v3.
///
/// Un "Paso X" opcional, el titulo de 28 y la bajada. Con [onBack], la flecha
/// va a la izquierda del titulo; con [action], la flecha y la accion van
/// arriba y el titulo debajo, a todo el ancho.
class TaskTitle extends StatelessWidget {
  /// Crea el titulo.
  const TaskTitle({
    required this.title,
    super.key,
    this.subtitle,
    this.stepLabel,
    this.onBack,
    this.centered = false,
    this.action,
  });

  /// Titulo de la tarea.
  final String title;

  /// Bajada, de dos lineas como mucho.
  final String? subtitle;

  /// Antetitulo azul ("Paso 2 de 4").
  final String? stepLabel;

  /// Flecha de volver.
  final VoidCallback? onBack;

  /// Centra el titulo y la bajada.
  final bool centered;

  /// Accion a la derecha, arriba del titulo.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    // En pantallas angostas el titulo baja (nunca de 22) para que una palabra
    // larga no desborde, como el `clamp(22px, 7vw, 28px)` del kit.
    final width = MediaQuery.sizeOf(context).width;
    final size = (width * 0.07).clamp(22.0, 28.0);
    final heading = Semantics(
      header: true,
      child: Text(
        title,
        style: AppTypography.taskTitle.copyWith(fontSize: size),
        textAlign: centered ? TextAlign.center : TextAlign.start,
      ),
    );

    final Widget top;
    if (action != null) {
      top = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (onBack != null)
                Transform.translate(
                  offset: const Offset(-2, 0),
                  child: AppBackButton(onPressed: onBack!),
                ),
              const Spacer(),
              action!,
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          heading,
        ],
      );
    } else if (onBack != null) {
      top = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: const Offset(-2, -2),
            child: AppBackButton(onPressed: onBack!),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: heading,
            ),
          ),
        ],
      );
    } else {
      top = heading;
    }

    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.stretch,
      children: [
        if (stepLabel != null) ...[
          Text(stepLabel!, style: AppTypography.stepLabel),
          const SizedBox(height: AppSpacing.xs),
        ],
        top,
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle!,
            style: AppTypography.taskSubtitle,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
        ],
      ],
    );
  }
}
