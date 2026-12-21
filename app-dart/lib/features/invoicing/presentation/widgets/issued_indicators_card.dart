import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/features/invoicing/domain/invoicing_home_logic.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';

/// Los indicadores de la pestaña «Emitidas» (11/12), como los de la web:
/// «Total facturado (neto) sin IGTF» y «Documentos».
///
/// Siguen a la busqueda de la lista: [searching] lo dice en las ayudas.
class IssuedIndicatorsCard extends StatelessWidget {
  /// Crea la tarjeta.
  const IssuedIndicatorsCard({
    required this.indicators,
    super.key,
    this.searching = false,
  });

  /// Lo que se muestra.
  final IssuedIndicators indicators;

  /// Si la lista esta filtrada por la busqueda.
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final scope = searching ? ' · según la búsqueda' : '';
    return Semantics(
      container: true,
      label: 'Indicadores de lo emitido',
      child: AppCard(
        padding: EdgeInsets.zero,
        showBorder: true,
        showShadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Indicator(
              label: 'Total facturado (neto) sin IGTF',
              hint: 'Facturas − notas de crédito + notas de débito$scope',
              value: BolivaresAmount(
                key: const Key('issued_indicator_net'),
                cents: indicators.netCents,
                style: AppTypography.sectionTitle,
              ),
            ),
            const Divider(
              height: 1,
              thickness: 1,
              color: AppColors.neutral100,
            ),
            _Indicator(
              label: 'Documentos',
              hint: 'Facturas, proformas y notas$scope',
              value: Text(
                '${indicators.count}',
                key: const Key('issued_indicator_count'),
                style: AppTypography.sectionTitle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un indicador: nombre y ayuda a la izquierda, valor a la derecha. Con
/// tipografia grande el valor baja a la linea de abajo.
class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.label,
    required this.hint,
    required this.value,
  });

  final String label;
  final String hint;
  final Widget value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xxs,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTypography.dataLabel),
            Text(hint, style: AppTypography.cardDescription),
          ],
        ),
        value,
      ],
    ),
  );
}
