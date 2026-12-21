import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';

/// Detalle de una obligacion: el `ObligacionDetalle` del prototipo v3.
///
/// Resuelve la obligacion desde `billboardProvider` por [obligationId]: asi
/// un enlace directo carga la cartelera y encuentra el elemento.
///
/// **Sin "Resolver ahora" desde el 2026-11-10:** abria el wallet fiscal, que
/// era de demostracion y se quito. Declarar y pagar tampoco existen en la app
/// (Ezequiel, 2026-11-04).
class ObligationDetailScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const ObligationDetailScreen({
    required this.obligationId,
    super.key,
    this.onBack,
  });

  /// Id de la obligacion a mostrar.
  final String obligationId;

  /// Vuelve a la Cartelera.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final obligations = ref.watch(billboardProvider);
    final obligation = switch (obligations) {
      AsyncData(:final value) =>
        value.due.where((o) => o.id == obligationId).firstOrNull,
      _ => null,
    };

    return InternalScaffold(
      eyebrow: obligation?.kind.label,
      title: obligation?.title ?? 'Obligación',
      onBack: onBack,
      children: switch ((obligations, obligation)) {
        (AsyncLoading(), _) => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
        (_, final TaxObligation found) => _body(found),
        _ => const [
          EmptyStateView(
            icon: LucideIcons.circleHelp,
            iconColor: AppColors.textSecondary,
            title: 'No encontramos esta obligación',
            message: 'Puede que ya la hayas resuelto.',
          ),
        ],
      },
    );
  }

  List<Widget> _body(TaxObligation obligation) {
    return [
      Text(obligation.description, style: AppTypography.taskSubtitle),
      TabSection(
        title: 'Detalles',
        child: DataList(
          rows: [
            if (obligation.deadline case final deadline?)
              ('Fecha límite', deadline),
            if (obligation.document case final document?)
              ('Documento', document),
            if (obligation.situation case final situation?)
              ('Situación', situation),
            // Una vencida no tiene prioridad en el servicio: el rojo de la
            // lista es por estar vencida, no por una prioridad "Alta".
            if (obligation.status != ObligationStatus.overdue)
              ('Prioridad', obligation.priority.label),
            ('Estado', obligation.status.label),
            if (obligation.amount case final amount?)
              (
                obligation.isAmountEstimate ? 'Monto estimado' : 'Monto',
                amount,
              ),
          ],
        ),
      ),
      if (obligation.benefit case final benefit?)
        InfoBanner.success(
          title: 'Beneficio por cumplimiento temprano',
          message: benefit,
        ),
      // Sin «Crear recordatorio» (2026-11-21): decia «Te avisaremos 3 dias
      // antes» y nunca avisaba, porque no hay servicio ni avisos locales
      // (B-32). `ReminderCard` se borro el 2026-11-23: guardaba recordatorios
      // simulados; esta en el historial de git.
    ];
  }
}
