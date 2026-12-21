import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';

/// «¿Hay que corregir esta factura?» (07/12): reemplaza los botones
/// «Débito» y «Crédito» de «Emitir nota». Explica que una factura firmada no
/// se cambia y ofrece dos opciones con palabras del comerciante:
/// «Cobré de más» (nota de credito) y «Cobré de menos» (nota de debito).
///
/// Se pueden emitir todas las notas que hagan falta: la Ley del IVA no fija
/// un numero. Con un callback `null` esa opcion queda apagada.
class CorrectInvoiceCard extends StatelessWidget {
  /// Crea la tarjeta.
  const CorrectInvoiceCard({
    required this.onCreditNote,
    required this.onDebitNote,
    super.key,
  });

  /// Abre la nota de credito.
  final VoidCallback? onCreditNote;

  /// Abre la nota de debito.
  final VoidCallback? onDebitNote;

  @override
  Widget build(BuildContext context) {
    final options = <Widget Function({required bool fill})>[
      ({required fill}) => _Option(
        key: const Key('document_credit_note_button'),
        fill: fill,
        icon: LucideIcons.fileMinus,
        title: 'Cobré de más',
        description: 'Devolución, anulación o un precio menor.',
        noteType: 'Nota de crédito',
        onTap: onCreditNote,
      ),
      ({required fill}) => _Option(
        key: const Key('document_debit_note_button'),
        fill: fill,
        icon: LucideIcons.filePlus,
        title: 'Cobré de menos',
        description: 'Intereses, cargos o un precio mayor.',
        noteType: 'Nota de débito',
        onTap: onDebitNote,
      ),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return AppCard(
      key: const Key('document_correct_invoice'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Semantics(
            header: true,
            child: const Text(
              '¿Hay que corregir esta factura?',
              style: AppTypography.cardTitle,
            ),
          ),
          const Text(
            'Una factura firmada no se cambia: se corrige con una nota que '
            'queda unida a ella y le llega a tu cliente.',
            style: AppTypography.cardDescription,
          ),
          const SizedBox(height: AppSpacing.xs),
          LayoutBuilder(
            builder: (context, constraints) {
              // Lado a lado salvo con texto grande o muy poco ancho.
              final stacked = scale > 1.3 || constraints.maxWidth < 260;
              return stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [for (final o in options) o(fill: false)],
                    )
                  : IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.sm,
                        children: [
                          for (final o in options)
                            Expanded(child: o(fill: true)),
                        ],
                      ),
                    );
            },
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.description,
    required this.noteType,
    required this.onTap,
    required this.fill,
    super.key,
  });

  /// Lado a lado: estira la tarjeta y deja el tipo de nota abajo.
  final bool fill;

  final AppIconData icon;
  final String title;
  final String description;
  final String noteType;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$title. $description $noteType.',
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: AppColors.surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  AppIcon(icon, size: 22, color: AppColors.brand900),
                  Text(title, style: AppTypography.cardTitle),
                  Text(description, style: AppTypography.cardDescription),
                  if (fill) const Spacer(),
                  Text(
                    noteType,
                    style: AppTypography.dataLabel.copyWith(
                      color: AppColors.brand900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
