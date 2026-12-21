import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';

/// Lo que el Inicio tiene para pintar, segun el perfil activo.
///
/// Es una `sealed class` y no un objeto con los dos dashboards en `null`: asi
/// la pantalla resuelve con un `switch` exhaustivo y no puede olvidarse una de
/// las dos vistas ni leer la que no corresponde.
sealed class HomeDashboard {
  /// Constructor base.
  const HomeDashboard();
}

/// Datos del Inicio de persona natural.
@immutable
final class PersonalHomeData extends HomeDashboard {
  /// Crea el estado.
  const PersonalHomeData(this.data);

  /// Panel personal.
  final PersonalDashboard data;
}

/// Datos del Inicio de persona juridica.
@immutable
final class CompanyHomeData extends HomeDashboard {
  /// Crea el estado.
  const CompanyHomeData({
    required this.data,
    required this.companies,
    this.personName,
    this.personFullName,
  });

  /// Panel de la empresa abierta.
  final CompanyDashboard data;

  /// Empresas vinculadas al usuario.
  ///
  /// Se arrastran al estado de empresa para que la hoja de seleccion de perfil
  /// las tenga sin volver a pedirlas: sin esto, abrir el selector desde el
  /// panel empresarial necesitaria otra consulta —o dejaria la lista vacia— y
  /// el usuario no podria volver a su perfil personal desde ahi.
  final List<LinkedCompany> companies;

  /// Nombre de pila de la persona que opera la empresa, para el selector.
  ///
  /// Sale del panel personal y no de [data]: el de la empresa es de demo y
  /// nombraria a la persona de la demo. `null` si el panel personal fallo.
  final String? personName;

  /// Nombre completo de la persona, para la opcion personal de la hoja.
  final String? personFullName;
}
