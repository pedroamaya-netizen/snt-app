import 'package:freezed_annotation/freezed_annotation.dart';

/// Datos completos del Inicio de persona juridica.
///
/// Escrita a mano por la misma razon que `PersonalDashboard`: tiene campos de
/// coleccion y `freezed` 3.2.5 genera codigo invalido para ellos. Ver el
/// dartdoc de esa clase.
@immutable
class CompanyDashboard {
  /// Crea el dashboard.
  const CompanyDashboard({
    required this.legalName,
    required this.rif,
    required this.personName,
    required this.personRole,
    this.isSpecial = false,
    this.regimeLabel,
    this.isWithholdingAgent = false,
    this.isRifInactive = false,
  });

  /// Razon social completa.
  final String legalName;

  /// RIF de la empresa, ya formateado.
  final String rif;

  /// Persona que esta operando la cuenta, o `null` si la cuenta es de la
  /// propia empresa: ahi no hay persona detras, y la fila no se muestra.
  final String? personName;

  /// Su rol en la empresa ("Accionista"). `null` junto con [personName].
  final String? personRole;

  /// `true` si la empresa es contribuyente especial.
  final bool isSpecial;

  /// Rotulo de la pastilla de regimen ("Contribuyente especial"), o `null`
  /// si no hay que mostrarla.
  final String? regimeLabel;

  /// `true` si la empresa es agente de retencion (`indAgenteRet` de `/me`).
  final bool isWithholdingAgent;

  /// `true` solo si el `profile/me` de la empresa dice que su RIF no esta
  /// activo. Igual que en `PersonalDashboard.isRifInactive`: sin la
  /// situacion del padron.
  final bool isRifInactive;
}
