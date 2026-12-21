import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// Nombre de cada tipo de documento para mostrar.
String documentTypeName(FiscalDocumentType type) => switch (type) {
  FiscalDocumentType.invoice => 'Factura',
  FiscalDocumentType.creditNote => 'Nota de crédito',
  FiscalDocumentType.debitNote => 'Nota de débito',
  FiscalDocumentType.proforma => 'Proforma',
};

/// Fila de un documento en la lista: la otra parte, numero y fecha, monto y
/// sus etiquetas.
///
/// [received] decide cual es la otra parte: el emisor si lo recibi, el
/// receptor si lo emiti. [withholding] es la etiqueta de retencion ya
/// resuelta (`withholdingTagFor`).
class DocumentRow extends StatelessWidget {
  /// Crea la fila.
  const DocumentRow({
    required this.document,
    required this.received,
    required this.onTap,
    super.key,
    this.withholding,
  });

  /// El documento.
  final FiscalDocument document;

  /// Si es una factura recibida.
  final bool received;

  /// Estado de la retencion; solo `pending` o `issued` dibujan etiqueta.
  final WithholdingStatus? withholding;

  /// Al tocar la fila.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final party = received ? document.issuer : document.receiver;
    final annulled = document.status == FiscalDocumentStatus.annulled;
    final tags = _tags(annulled);
    final amountStyle = AppTypography.cardTitle.copyWith(
      color: annulled ? AppColors.neutral400 : AppColors.textPrimary,
      decoration: annulled ? TextDecoration.lineThrough : null,
    );

    return Semantics(
      button: true,
      label:
          '${documentTypeName(document.type)} Nº ${document.number}, '
          '${party.name}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.brand50,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                party.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.cardTitle,
              ),
              const SizedBox(height: AppSpacing.xxs),
              // Dos Flexible con spaceBetween: el monto queda pegado a la
              // derecha. Con Expanded + Flexible se reparten el ancho a medias
              // y el monto, mas angosto, deja su mitad vacia a la derecha.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Nº ${document.number}, '
                      '${formatShortDate(document.issuedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardDescription,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: BolivaresAmount(
                      cents: signedTotalCents(document),
                      style: amountStyle,
                    ),
                  ),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: tags,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _tags(bool annulled) {
    final proformaTag = switch (document.status) {
      FiscalDocumentStatus.proformaOpen => const StatusTag(label: 'Enviada'),
      FiscalDocumentStatus.proformaConverted => const StatusTag(
        label: 'Facturada',
        tone: StatusTone.success,
      ),
      FiscalDocumentStatus.proformaExpired => const StatusTag(
        label: 'Vencida',
        tone: StatusTone.neutral,
      ),
      _ => null,
    };
    return [
      if (document.type != FiscalDocumentType.invoice)
        StatusTag(
          label: documentTypeName(document.type),
          tone: switch (document.type) {
            FiscalDocumentType.debitNote => StatusTone.warning,
            FiscalDocumentType.proforma => StatusTone.neutral,
            _ => StatusTone.info,
          },
        ),
      if (document.contingency != null)
        const StatusTag(label: 'Contingencia', tone: StatusTone.warning),
      if (annulled) const StatusTag(label: 'Anulada', tone: StatusTone.error),
      ?proformaTag,
      if (withholding == WithholdingStatus.pending)
        const StatusTag(label: 'Retención pendiente', tone: StatusTone.warning),
      if (withholding == WithholdingStatus.issued)
        const StatusTag(label: 'Retención emitida', tone: StatusTone.success),
    ];
  }
}
