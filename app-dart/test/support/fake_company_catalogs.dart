import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/domain/company_catalog_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

ActivityNode _node(String code, String label, {bool terminal = false}) =>
    ActivityNode(
      option: CatalogOption(code: code, label: label),
      terminal: terminal,
    );

/// Catalogos con la rama real de la division 60 (2026-10-29).
class FakeCompanyCatalogs implements CompanyCatalogRepository {
  @override
  Future<Result<List<CatalogOption>>> societyTypes() async => const Success([
    CatalogOption(code: '01', label: 'COMPAÑIA ANONIMA'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> companyClasses() async => const Success([
    CatalogOption(code: '1', label: 'PRIVADA'),
  ]);

  @override
  Future<Result<List<CatalogOption>>> registryOffices() async => const Success([
    CatalogOption(code: '331', label: 'MERCANTIL PRIMERO DE CARABOBO'),
  ]);

  @override
  Future<Result<List<ActivityNode>>> activityGroups() async =>
      Success([_node('J', 'INFORMACION Y COMUNICACIONES')]);

  @override
  Future<Result<List<ActivityNode>>> activityDivisions(String group) async =>
      Success([_node('60', 'PROGRAMACION Y TRANSMISION')]);

  @override
  Future<Result<List<ActivityNode>>> activityClasses(String division) async =>
      Success([
        _node('6010', 'DIFUSION DE RADIO', terminal: true),
        _node('602', 'DIFUSION DE TELEVISION'),
      ]);

  @override
  Future<Result<List<ActivityNode>>> activities(String activityClass) async =>
      Success([_node('6021', 'DIFUSION DE TELEVISION', terminal: true)]);
}
