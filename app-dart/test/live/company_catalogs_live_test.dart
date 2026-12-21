@Tags(['live'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/features/onboarding/data/company_catalog_repository_impl.dart';

/// Catalogos de la inscripcion de una empresa en el ambiente de desarrollo.
///
/// Se corre con `make test-live`. Solo lee. Los codigos son los que dev
/// respondio el 2026-10-29.
void main() {
  late ApiCompanyCatalogRepository repository;

  setUp(() {
    repository = ApiCompanyCatalogRepository(
      CatalogApi(buildBareDio(baseUrl: AppConfig.apiBaseUrl)),
    );
  });

  test('tipos de sociedad, clases y oficinas cargan', () async {
    final societies = await repository.societyTypes();
    final classes = await repository.companyClasses();
    final offices = await repository.registryOffices();

    expect(societies.valueOrNull, isNotEmpty, reason: '$societies');
    expect(classes.valueOrNull, isNotEmpty, reason: '$classes');
    expect(offices.valueOrNull?.map((o) => o.code), contains('331'));
  });

  test('el arbol llega a un CIIU terminal', () async {
    final classes = await repository.activityClasses('60');

    final nodes = classes.valueOrNull!;
    expect(
      nodes.singleWhere((n) => n.option.code == '6010').terminal,
      isTrue,
    );
    expect(nodes.singleWhere((n) => n.option.code == '602').terminal, isFalse);
    final activities = await repository.activities('602');
    expect(activities.valueOrNull?.single.option.code, '6021');
  });
}
