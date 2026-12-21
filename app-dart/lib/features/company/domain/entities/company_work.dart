import 'package:flutter/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/profile/company_role.dart';

part 'company_work.freezed.dart';

/// Urgencia de una tarea o un vencimiento.
enum WorkPriority {
  /// Vence ya.
  high,

  /// Este mes.
  medium,

  /// Informativa.
  low,
}

/// Una tarea asignada dentro de la empresa.
///
/// **Escrita a mano** con `@immutable` y no con freezed: tiene un campo de
/// coleccion ([visibleTo]) y `freezed` 3.2.5 genera para esos casos codigo que
/// no compila. El analyzer **no lo marca** —los `.freezed.dart` estan excluidos
/// del analisis—: el error aparece recien al compilar los tests. Ver la
/// seccion 7 de CLAUDE.md.
///
/// [visibleTo] es el conjunto de roles que la ven. **No es un filtro de la
/// vista**: una tarea de facturacion no le sirve de nada a la contadora, y
/// mostrarsela para que descubra que no puede hacer nada es peor que no
/// mostrarsela.
@immutable
class CompanyTask {
  /// Crea la tarea.
  const CompanyTask({
    required this.title,
    required this.module,
    required this.author,
    required this.deadline,
    required this.status,
    required this.priority,
    required this.visibleTo,
  });

  /// Que hay que hacer.
  final String title;

  /// De que modulo viene ("Declaraciones").
  final String module;

  /// Quien la origino ("Ana Pérez · Autorizada", "Sistema").
  final String author;

  /// Fecha limite ya formateada, o "Sin fecha".
  final String deadline;

  /// Estado ("Pendiente de firma").
  final String status;

  /// Urgencia.
  final WorkPriority priority;

  /// Roles que la ven.
  final Set<CompanyRole> visibleTo;

  @override
  bool operator ==(Object other) =>
      other is CompanyTask &&
      other.title == title &&
      other.module == module &&
      other.author == author &&
      other.deadline == deadline &&
      other.status == status &&
      other.priority == priority &&
      setEquals(other.visibleTo, visibleTo);

  @override
  int get hashCode => Object.hash(
    title,
    module,
    author,
    deadline,
    status,
    priority,
    Object.hashAll(visibleTo),
  );
}

/// Un registro de la actividad de la empresa.
@freezed
abstract class CompanyActivityEntry with _$CompanyActivityEntry {
  /// Crea el registro.
  const factory CompanyActivityEntry({
    /// Quien lo hizo.
    required String person,

    /// Con que rol.
    required String role,

    /// Que hizo.
    required String action,

    /// En que modulo.
    required String module,

    /// Cuando, ya formateado.
    required String time,

    /// Como termino.
    required String outcome,
  }) = _CompanyActivityEntry;
}
