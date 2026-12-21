import 'package:flutter/foundation.dart';
import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_work.dart';

/// Lo que el espacio de empresa muestra, ya resuelto para un rol dado.
///
/// **Escrito a mano** con `@immutable`: tiene colecciones.
///
/// Es una sola entity y no ocho porque las pantallas del espacio de empresa
/// comparten casi todo el contexto —razon social, RIF, rol activo— y pedirlo
/// por separado en cada una significaria repetir ese encabezado en ocho
/// respuestas del backend. Cada pantalla lee la lista que le toca.
@immutable
class CompanyWorkspace {
  /// Crea el espacio de trabajo.
  const CompanyWorkspace({
    required this.legalName,
    required this.taxId,
    required this.role,
    required this.tasks,
    required this.activity,
    required this.structure,
    this.isOwnAccount = false,
  });

  /// Razon social.
  final String legalName;

  /// `true` si la sesion es de la propia empresa, sin persona detras.
  ///
  /// En ese caso [role] sigue decidiendo permisos, pero su persona es de la
  /// demo y no se muestra: la cabecera dice solo la razon social.
  final bool isOwnAccount;

  /// RIF de la empresa.
  final String taxId;

  /// Rol con el que se esta operando.
  final CompanyRole role;

  /// Tareas de la empresa, sin filtrar por rol.
  final List<CompanyTask> tasks;

  /// Pagos y compromisos.
  final List<CompanyActivityEntry> activity;

  /// Estructura societaria.
  final CompanyStructure structure;

  /// Las tareas que le corresponden al rol activo.
  ///
  /// Filtrar aca y no en la vista es lo que permite que "Mis tareas" diga la
  /// verdad: una tarea de facturacion no le sirve a la contadora, y mostrarsela
  /// para que descubra que no puede hacer nada es peor que no mostrarsela.
  List<CompanyTask> get tasksForRole =>
      tasks.where((t) => t.visibleTo.contains(role)).toList();

  /// `true` si el rol activo tiene [permission].
  bool can(CompanyPermission permission) => role.can(permission);

  /// Copia con otro rol activo.
  ///
  /// Es lo que usa el selector de rol de la demo. Solo cambia el rol: los datos
  /// de la empresa son los mismos, lo que cambia es que se puede hacer con
  /// ellos.
  CompanyWorkspace withRole(CompanyRole value) => CompanyWorkspace(
    legalName: legalName,
    taxId: taxId,
    role: value,
    tasks: tasks,
    activity: activity,
    structure: structure,
    isOwnAccount: isOwnAccount,
  );

  @override
  bool operator ==(Object other) =>
      other is CompanyWorkspace &&
      other.legalName == legalName &&
      other.taxId == taxId &&
      other.isOwnAccount == isOwnAccount &&
      other.role == role &&
      listEquals(other.tasks, tasks) &&
      listEquals(other.activity, activity) &&
      other.structure == structure;

  @override
  int get hashCode => Object.hash(
    legalName,
    taxId,
    isOwnAccount,
    role,
    Object.hashAll(tasks),
    Object.hashAll(activity),
    structure,
  );
}
