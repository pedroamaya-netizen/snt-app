import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_scaffold.dart';

/// Actividad y auditoria: la `ActividadLog` del prototipo v3, sobre
/// `GET /api/taxpayers/companies/me/activity` desde el 2026-11-15.
///
/// Adaptada a lo que trae el servicio (decision de Ezequiel): por fila, quien
/// actuo, la accion con su objetivo, y el modulo —deducido de la accion— con
/// la fecha. Sin rol ni etiqueta de resultado, que el servicio no manda.
/// «Cargar más» pide la pagina siguiente.
class CompanyActivityScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const CompanyActivityScreen({super.key, this.onBack});

  /// Vuelve al menu.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(companyActivityProvider);
    return CompanyScaffold(
      title: 'Actividad y auditoría',
      onBack: onBack,
      childrenBuilder: (context, _) => _loaded(context, ref, activity),
    );
  }

  List<Widget> _loaded(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<CompanyActivityState> activity,
  ) {
    // `hasError` va primero: con un error, `value` conserva el dato anterior.
    if (activity.hasError) {
      return [
        EmptyStateView(
          icon: LucideIcons.history,
          iconColor: AppColors.error,
          title: 'No pudimos cargar la actividad',
          message: failureOf(activity.error!).message,
        ),
        AppButton.primary(
          key: const Key('company_activity_retry'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(companyActivityProvider),
        ),
      ];
    }
    final value = activity.value;
    if (value == null) return const [SeniatLoadingView()];
    if (value.entries.isEmpty) {
      return const [
        EmptyStateView(
          icon: LucideIcons.history,
          iconColor: AppColors.textSecondary,
          title: 'Sin actividad registrada',
          message: 'Aquí verás quién hizo qué en la empresa.',
        ),
      ];
    }
    return [
      GroupedList(
        rows: [
          for (final (index, entry) in value.entries.indexed)
            ListRow(
              key: Key('company_activity_$index'),
              icon: switch (entry.actor) {
                ActivityActor.person => LucideIcons.user,
                ActivityActor.companyAccount => LucideIcons.building,
                ActivityActor.official => LucideIcons.shieldCheck,
                ActivityActor.system => LucideIcons.settings,
              },
              title: entry.actorName,
              badge: switch (entry.outcome) {
                final outcome? => StatusTag(
                  label: outcome,
                  tone: StatusTone.success,
                ),
                null => null,
              },
              description: [
                entry.action,
                [?entry.module, entry.time].join(', '),
              ].join('\n'),
            ),
        ],
      ),
      if (value.hasMore)
        AppButton.secondary(
          key: const Key('company_activity_more'),
          label: 'Cargar más',
          isLoading: value.loadingMore,
          onPressed: value.loadingMore
              ? null
              : () async {
                  final error = await ref
                      .read(companyActivityProvider.notifier)
                      .loadMore();
                  if (error != null && context.mounted) {
                    showAppToast(context, error);
                  }
                },
        ),
    ];
  }
}
