import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/markup_text.dart';

/// Lista de preguntas con una sola respuesta abierta a la vez.
class FaqAccordion extends StatefulWidget {
  /// Crea la lista con [items] y, si se indica, [initialOpen] abierta.
  const FaqAccordion({required this.items, super.key, this.initialOpen});

  /// Pregunta y respuesta de cada fila.
  final List<(String, String)> items;

  /// Indice de la que empieza abierta.
  final int? initialOpen;

  @override
  State<FaqAccordion> createState() => _FaqAccordionState();
}

class _FaqAccordionState extends State<FaqAccordion> {
  // Por pregunta y no por indice: al filtrar la lista, los indices cambian y
  // quedaria abierta otra respuesta.
  late String? _open = switch (widget.initialOpen) {
    final index? => widget.items[index].$1,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, (question, answer)) in widget.items.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppColors.neutral100),
            _Item(
              question: question,
              answer: answer,
              isOpen: _open == question,
              onTap: () => setState(
                () => _open = _open == question ? null : question,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.question,
    required this.answer,
    required this.isOpen,
    required this.onTap,
  });

  final String question;
  final String answer;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: isOpen,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(question, style: AppTypography.optionTitle),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: const AppIcon(
                      LucideIcons.chevronDown,
                      size: 18,
                      color: AppColors.neutral400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            child: MarkupText(answer, style: AppTypography.cardDescription),
          ),
      ],
    );
  }
}
