import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/format/count_in_words.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';
import 'package:seniat/features/company/domain/entities/company_work.dart';

/// Las tareas que se muestran: sin las de facturacion mientras este oculta.
///
/// La usan Mis tareas y el adelanto del Inicio, que tienen que mostrar
/// **las mismas** tareas (diseno del 21/11: el Inicio lleva las dos primeras
/// de «Ver todo»).
List<CompanyTask> visibleCompanyTasks(List<CompanyTask> all) => [
  for (final task in all)
    if (task.module != 'Facturación') task,
];

/// Una tarea de la empresa como fila: modulo, origen, limite y estado.
class CompanyTaskRow extends StatelessWidget {
  /// Crea la fila.
  const CompanyTaskRow({
    required this.task,
    super.key,
    this.reviewed = false,
    this.onTap,
  });

  /// La tarea.
  final CompanyTask task;

  /// Si ya se marco como revisada en Mis tareas.
  final bool reviewed;

  /// Que hacer al tocarla.
  final VoidCallback? onTap;

  static AppIconData _iconOf(String module) => switch (module) {
    'Personas' => LucideIcons.users,
    'Cartelera' => LucideIcons.folderOpen,
    'Pagos' => LucideIcons.wallet,
    _ => LucideIcons.fileText,
  };

  @override
  Widget build(BuildContext context) {
    final high = task.priority == WorkPriority.high;
    return ListRow(
      icon: _iconOf(task.module),
      tone: high ? IconTone.error : IconTone.warning,
      title: task.title,
      description: '${task.module}, ${task.author}. Límite: ${task.deadline}',
      trailing: reviewed
          ? const StatusTag(label: 'Revisada', tone: StatusTone.success)
          : StatusTag(
              label: task.status,
              tone: high ? StatusTone.error : StatusTone.warning,
            ),
      onTap: onTap,
    );
  }
}

/// La tarea real de sumar personas, mientras esta pendiente.
///
/// La empresa suma personas aprobando lo que piden desde su cuenta o
/// invitandolas (desde el 2026-11-18). Con solicitudes, la fila dice cuantas
/// hay por aprobar; sin ellas, explica como se suma alguien. Las dos abren
/// Personas y accesos.
class CompanyPeopleTaskRow extends StatelessWidget {
  /// Crea la fila.
  const CompanyPeopleTaskRow({
    required this.pendingRequests,
    super.key,
    this.onTap,
  });

  /// Solicitudes de acceso esperando aprobacion.
  final int pendingRequests;

  /// Abre Personas y accesos.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (pendingRequests > 0) {
      final count = countInWords(pendingRequests, feminine: true);
      return ListRow(
        icon: LucideIcons.users,
        tone: IconTone.warning,
        title: pendingRequests == 1
            ? '$count solicitud de acceso por aprobar'
            : '$count solicitudes de acceso por aprobar',
        description:
            'Personas, sistema. Apruébalas para que puedan entrar '
            'a la empresa.',
        trailing: const StatusTag(
          label: 'Por aprobar',
          tone: StatusTone.warning,
        ),
        onTap: onTap,
      );
    }
    return ListRow(
      icon: LucideIcons.userPlus,
      title: 'Suma a tu equipo',
      description:
          'Invita a quien trabaje contigo desde Personas y accesos, o '
          'aprueba su solicitud cuando la pida desde su cuenta.',
      onTap: onTap,
    );
  }
}

/// `true` si la tarea de personas va para quien mira: con solicitudes por
/// aprobar, solo si puede aprobarlas; sin ellas («Suma a tu equipo»), si
/// puede invitar o aprobar. El backend la manda a cualquier cargo (T1).
bool showsPeopleTaskFor(WidgetRef ref, CompanyChecklist checklist) {
  if (!checklist.showsPeopleTask) return false;
  final canApprove = ref.watch(
    companyCanProvider(CompanyAction.approveAccessRequests),
  );
  if (checklist.pendingRequests > 0) return canApprove;
  return canApprove || ref.watch(companyCanProvider(CompanyAction.inviteUsers));
}
