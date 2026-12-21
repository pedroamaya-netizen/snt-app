import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';
import 'package:seniat/features/company/domain/entities/company_work.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_task_rows.dart';

/// A donde lleva «Abrir» de una tarea, segun su modulo.
enum CompanyTaskDestination {
  /// Personas y accesos.
  people,

  /// Cartelera.
  portfolio,

  /// Estado de cuenta: pagos, retenciones y declaraciones (`DESTINO_MODULO`
  /// del diseño del 21/11).
  accountStatement,

  /// Inicio de la empresa, para un modulo sin pantalla.
  home,

  /// El alta de una sucursal.
  newBranch,
}

/// «Mis tareas en esta empresa»: el `empresa-tareas` del prototipo v3.
///
/// **Solo lo real** de `GET …/companies/me/tasks`: la tarea de sumar
/// personas mientras este pendiente —«N solicitudes de acceso por aprobar»,
/// que abre Personas y accesos—, y «Agregar sucursal» como boton debajo,
/// porque es una accion y no una tarea pendiente. Las tareas por rol del
/// diseno no tienen backend (B-11) y no se muestran de ejemplo (decision de
/// Ezequiel, 2026-11-23); solo existen con `USE_FAKE_AUTH`. Si la consulta
/// falla (por ejemplo, el 403 de quien no es la empresa ni su representante
/// legal), queda el vacio. «Marcar como revisada» vive en la pantalla, como
/// en el prototipo: al salir se olvida.
class CompanyTasksScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const CompanyTasksScreen({super.key, this.onBack, this.onOpen});

  /// Vuelve al Inicio de la empresa.
  final VoidCallback? onBack;

  /// «Abrir»: el modulo de la tarea.
  final ValueChanged<CompanyTaskDestination>? onOpen;

  @override
  ConsumerState<CompanyTasksScreen> createState() => _CompanyTasksScreenState();
}

class _CompanyTasksScreenState extends ConsumerState<CompanyTasksScreen> {
  final _reviewed = <String>{};

  /// A donde lleva «Abrir», segun el modulo (DESTINO_MODULO del diseno del
  /// 21/11). Sin Firmas ni Declaraciones como consulta: lo presentado y lo
  /// pagado esta en el Estado de cuenta.
  static CompanyTaskDestination _destinationOf(CompanyTask task) =>
      switch (task.module) {
        'Personas' => CompanyTaskDestination.people,
        'Cartelera' => CompanyTaskDestination.portfolio,
        'Declaraciones' ||
        'Pagos' ||
        'Retenciones' => CompanyTaskDestination.accountStatement,
        _ => CompanyTaskDestination.home,
      };

  Future<void> _openSheet(CompanyTask task) async {
    final reviewed = _reviewed.contains(task.title);
    await showAppBottomSheet<void>(
      context,
      title: task.title,
      footer: Builder(
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.primary(
              label: 'Abrir',
              onPressed: () {
                Navigator.of(sheet).pop();
                widget.onOpen?.call(_destinationOf(task));
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.secondary(
              label: reviewed ? 'Revisada' : 'Marcar como revisada',
              onPressed: reviewed
                  ? null
                  : () {
                      Navigator.of(sheet).pop();
                      setState(() => _reviewed.add(task.title));
                      showAppToast(context, 'Tarea revisada');
                    },
            ),
          ],
        ),
      ),
      child: Column(
        children: [
          for (final (label, value) in [
            ('Módulo', task.module),
            ('Origen', task.author),
            ('Límite', task.deadline),
            ('Estado', task.status),
          ])
            KeyValueRow(label: label, value: value),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Quien entro a la empresa: el origen del switch. El rol no se muestra
    // hasta que backend lo mande (B-01): el que hay es simulado.
    final origin = ref.watch(sessionLinksProvider).origin;
    final workspace = ref.watch(companyWorkspaceProvider);
    // Solo lo que cargo bien: un AsyncError conserva el valor anterior, y
    // mientras carga no se adelanta nada.
    final checklistState = ref.watch(companyChecklistProvider);
    final checklist = switch (checklistState) {
      AsyncData(:final value) => value,
      _ => null,
    };
    // Un problema de datos de la empresa (el 409 «su RIF ya existe asociado a
    // otro contribuyente», o una respuesta ilegible) se muestra para que lo
    // reporten, como pide backend. El 403 de otro cargo, el 404 de una
    // empresa que no esta en el padron y un fallo de red no: la seccion real
    // simplemente no aparece.
    final checklistProblem = switch (checklistState) {
      AsyncError(:final error) => switch (failureOf(error)) {
        final UnknownFailure failure => failure.message,
        _ => null,
      },
      _ => null,
    };
    return InternalScaffold(
      title: 'Mis tareas en esta empresa',
      subtitle: origin == null || origin.isLegalEntity ? null : origin.label,
      onBack: widget.onBack,
      children: switch (workspace) {
        AsyncValue(:final value?) => [
          if (checklistProblem != null)
            InfoBanner.error(
              key: const Key('company_tasks_problem'),
              title: 'No pudimos revisar lo que le falta a la empresa',
              message: checklistProblem,
            ),
          _list(value.tasksForRole, checklist),
          // El backend la ofrece a cualquier cargo; el alta pide
          // `MANAGE_COMPANY_DATA` (T1).
          if ((checklist?.canAddBranches ?? false) &&
              ref.watch(companyCanProvider(CompanyAction.manageCompanyData)))
            AppButton.secondary(
              key: const Key('company_tasks_add_branch'),
              label: 'Agregar sucursal',
              icon: LucideIcons.store,
              onPressed: () =>
                  widget.onOpen?.call(CompanyTaskDestination.newBranch),
            ),
        ],
        AsyncValue(hasError: true, :final error) => [
          Text(failureOf(error!).message, style: AppTypography.tabSubtitle),
        ],
        _ => const [SeniatLoadingView()],
      },
    );
  }

  Widget _list(List<CompanyTask> all, CompanyChecklist? checklist) {
    final tasks = visibleCompanyTasks(all);
    final people = checklist != null && showsPeopleTaskFor(ref, checklist)
        ? CompanyPeopleTaskRow(
            key: const Key('company_tasks_people'),
            pendingRequests: checklist.pendingRequests,
            onTap: () => widget.onOpen?.call(CompanyTaskDestination.people),
          )
        : null;
    if (tasks.isEmpty && people == null) {
      return const EmptyStateView(
        icon: LucideIcons.circleCheck,
        title: 'Sin tareas pendientes',
        message: 'Cuando haya algo por hacer en esta empresa, aparecerá aquí.',
      );
    }
    return GroupedList(
      rows: [
        ?people,
        for (final task in tasks)
          CompanyTaskRow(
            task: task,
            reviewed: _reviewed.contains(task.title),
            onTap: () => _openSheet(task),
          ),
      ],
    );
  }
}
