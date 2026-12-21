import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

/// Catalogos del padron que pide la inscripcion de una empresa.
///
/// El arbol de actividades se recorre nivel por nivel hasta un nodo
/// terminal: su codigo es el CIIU que se envia.
abstract interface class CompanyCatalogRepository {
  /// Tipos de sociedad de una persona juridica.
  Future<Result<List<CatalogOption>>> societyTypes();

  /// Clases de empresa: privada, publica, mixta...
  Future<Result<List<CatalogOption>>> companyClasses();

  /// Oficinas de registro del padron. Sus codigos no son los de SAREN.
  Future<Result<List<CatalogOption>>> registryOffices();

  /// Primer nivel del arbol de actividades.
  Future<Result<List<ActivityNode>>> activityGroups();

  /// Divisiones de [group].
  Future<Result<List<ActivityNode>>> activityDivisions(String group);

  /// Clases de [division]. Algunas ya son terminales.
  Future<Result<List<ActivityNode>>> activityClasses(String division);

  /// Actividades de una clase que no es terminal.
  Future<Result<List<ActivityNode>>> activities(String activityClass);
}
