import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';

/// El selector «Mes»: un campo que abre una hoja inferior con los meses.
///
/// Cada mes se rotula `Noviembre 2026`; el elegido lleva una marca.
class BookPeriodField extends StatelessWidget {
  /// Crea el selector.
  const BookPeriodField({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Los meses, del mas reciente al mas antiguo.
  final List<BookPeriodOption> options;

  /// El mes elegido (`AAAAMM`).
  final String selected;

  /// Se llama al elegir un mes distinto.
  final ValueChanged<String> onChanged;

  Future<void> _open(BuildContext context) async {
    final choice = await showAppBottomSheet<String>(
      context,
      title: 'Mes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, option) in options.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppColors.neutral100),
            InkWell(
              key: Key('books_period_option_${option.period}'),
              onTap: () => Navigator.of(context).pop(option.period),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        periodName(option.period),
                        style: AppTypography.optionTitle,
                      ),
                    ),
                    if (option.period == selected)
                      const AppIcon(
                        LucideIcons.check,
                        size: 20,
                        color: AppColors.brand700,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
    if (choice != null && choice != selected) onChanged(choice);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Mes', style: AppTypography.fieldLabel),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: 'Mes, ${periodName(selected)}',
          excludeSemantics: true,
          onTap: () => _open(context),
          child: InkWell(
            key: const Key('books_period_field'),
            onTap: () => _open(context),
            borderRadius: BorderRadius.circular(AppRadius.input),
            child: InputDecorator(
              decoration: const InputDecoration(
                suffixIcon: Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: AppIcon(
                    LucideIcons.chevronDown,
                    size: 18,
                    color: AppColors.neutral500,
                  ),
                ),
              ),
              child: Text(
                periodName(selected),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.fieldInput,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
