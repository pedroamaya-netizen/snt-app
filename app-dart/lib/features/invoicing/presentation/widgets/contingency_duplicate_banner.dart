import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';

/// El aviso de que esa factura de papel ya esta registrada, con «Ver la
/// registrada». No se registra dos veces: por la foto, el control o el numero.
class ContingencyDuplicateBanner extends StatelessWidget {
  /// Crea el aviso.
  const ContingencyDuplicateBanner({
    required this.duplicate,
    required this.onView,
    super.key,
  });

  /// La factura que ya existe.
  final ContingencyDuplicate duplicate;

  /// Abre la factura registrada, con su id.
  final ValueChanged<String> onView;

  @override
  Widget build(BuildContext context) {
    final what = switch (duplicate.reason) {
      DuplicateReason.photo => 'Esa foto ya está registrada',
      DuplicateReason.control => 'Ese número de control ya está registrado',
      DuplicateReason.number => 'Ese número de factura ya está registrado',
    };
    final number = duplicate.number;
    return InfoBanner.error(
      key: const Key('contingency_duplicate'),
      title: 'Esa factura ya está registrada',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            '$what${number == null ? '' : ' como la factura Nº $number'}. '
            'No se registra dos veces.',
          ),
          AppButton.secondary(
            key: const Key('contingency_duplicate_view'),
            label: 'Ver la registrada',
            expanded: false,
            onPressed: () => onView(duplicate.documentId),
          ),
        ],
      ),
    );
  }
}
