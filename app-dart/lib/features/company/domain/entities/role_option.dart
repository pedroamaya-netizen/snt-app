import 'package:flutter/foundation.dart';

/// Un cargo que se puede pedir u ofrecer en una empresa, con lo que hace en
/// la app.
///
/// Sale de `relationships/roles?purpose=` (T1 MR 2, 2026-11-26): la persona
/// pide solo el 06 y la empresa ofrece del 02 al 09. El 01 ya no se pide ni
/// se ofrece desde la app.
@immutable
class RoleOption {
  /// Crea el cargo.
  const RoleOption({
    required this.code,
    required this.label,
    this.summary,
    this.preselected = false,
  });

  /// Codigo del catalogo (`06`), el que viaja al backend.
  final String code;

  /// Nombre para mostrar (`Autorizado`).
  final String label;

  /// Lo que el cargo hace en la app, si backend lo manda.
  final String? summary;

  /// `true` si es el que se propone.
  final bool preselected;

  /// El propuesto de [roles]: el marcado por backend o, si ninguno, el
  /// primero. [roles] no puede estar vacia.
  static RoleOption preselectedOf(List<RoleOption> roles) =>
      roles.firstWhere((role) => role.preselected, orElse: () => roles.first);

  @override
  bool operator ==(Object other) =>
      other is RoleOption &&
      other.code == code &&
      other.label == label &&
      other.summary == summary &&
      other.preselected == preselected;

  @override
  int get hashCode => Object.hash(code, label, summary, preselected);

  @override
  String toString() => 'RoleOption($code, $label)';
}
