import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/widgets/company_task_rows.dart';

/// Las dos primeras tareas de Mis tareas, para el Inicio de la empresa.
///
/// Diseno del 21/11 (`home-empresa`): «las dos primeras de la lista del rol
/// (las mismas de Ver todo)». Reemplaza la fila fija «Ver el estado de la
/// empresa», que era igual para todas las empresas y abria datos de demo.
///
/// Vive en `company` porque lee sus providers; el Inicio no puede importar
/// otra feature, asi que el router se la pasa ya armada.
///
/// Mientras carga no muestra nada, y si la consulta falla tampoco: la accion
/// de la seccion sigue llevando a Mis tareas, que explica el error. Decir
/// «Sin tareas pendientes» sin saberlo seria afirmar algo que no se sabe.
class CompanyTasksPreview extends ConsumerWidget {
  /// Crea el adelanto.
  const CompanyTasksPreview({
    super.key,
    this.onOpenTasks,
    this.onOpenPeople,
  });

  /// Abre Mis tareas.
  final VoidCallback? onOpenTasks;

  /// Abre Personas y accesos (la tarea de sumar personas).
  final VoidCallback? onOpenPeople;

  /// Cuantas filas lleva el Inicio.
  static const maxRows = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(companyWorkspaceProvider);
    final checklist = ref.watch(companyChecklistProvider);
    // La tarea de personas es opcional: si su consulta falla (el 403 de otro
    // cargo), Mis tareas tampoco la muestra.
    if (workspace.isLoading || checklist.isLoading) {
      return const SizedBox.shrink();
    }
    final value = workspace.value;
    if (workspace.hasError || value == null) return const SizedBox.shrink();

    final peopleState = checklist.hasError ? null : checklist.value;
    final rows = <Widget>[
      if (peopleState != null && showsPeopleTaskFor(ref, peopleState))
        CompanyPeopleTaskRow(
          key: const Key('company_home_task_people'),
          pendingRequests: peopleState.pendingRequests,
          onTap: onOpenPeople,
        ),
      for (final task in visibleCompanyTasks(value.tasksForRole))
        CompanyTaskRow(task: task, onTap: onOpenTasks),
    ];
    if (rows.isEmpty) {
      return const EmptyStateView(
        key: Key('company_home_tasks_empty'),
        icon: LucideIcons.circleCheck,
        title: 'Sin tareas pendientes',
        message: 'Cuando haya algo por hacer en esta empresa, aparecerá aquí.',
      );
    }
    return GroupedList(rows: rows.take(maxRows).toList());
  }
}
