import 'package:flutter/foundation.dart';

/// Una empresa vinculada a la persona de la sesion.
@immutable
class LinkedCompanyDetail {
  /// Crea la empresa.
  const LinkedCompanyDetail({
    required this.legalName,
    required this.rif,
    required this.status,
    required this.role,
  });

  /// Razon social.
  final String legalName;

  /// RIF ya formateado.
  final String rif;

  /// Estado del vinculo.
  final String status;

  /// Relacion de la persona con la empresa.
  final String role;

  @override
  bool operator ==(Object other) =>
      other is LinkedCompanyDetail &&
      other.legalName == legalName &&
      other.rif == rif &&
      other.status == status &&
      other.role == role;

  @override
  int get hashCode => Object.hash(legalName, rif, status, role);
}
