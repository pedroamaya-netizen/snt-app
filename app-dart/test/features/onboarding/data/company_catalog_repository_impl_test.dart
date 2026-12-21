import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/taxpayer/catalog_api.dart';
import 'package:seniat/core/taxpayer/catalog_entry_dto.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/data/company_catalog_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

class _MockApi extends Mock implements CatalogApi {}

void main() {
  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  late _MockApi api;
  late ApiCompanyCatalogRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiCompanyCatalogRepository(api);
    when(() => api.catalog(any(), any())).thenAnswer((_) async => const []);
  });

  Map<String, dynamic> parentsOf(String type) =>
      verify(() => api.catalog(type, captureAny())).captured.single
          as Map<String, dynamic>;

  test('tipos de sociedad de persona juridica', () async {
    await repository.societyTypes();
    expect(parentsOf('tipos-sociedad'), {'personalidad': '3'});
  });

  test('clases de empresa y oficinas de registro van sin padres', () async {
    await repository.companyClasses();
    await repository.registryOffices();
    expect(parentsOf('clases-empresa'), isEmpty);
    expect(parentsOf('oficinas-registro'), isEmpty);
  });

  test('el arbol de actividades pide cada nivel con su padre', () async {
    await repository.activityGroups();
    await repository.activityDivisions('J');
    await repository.activityClasses('60');
    await repository.activities('602');

    expect(parentsOf('grupos-actividad'), isEmpty);
    expect(parentsOf('divisiones-actividad'), {'grupo': 'J'});
    expect(parentsOf('clases-actividad'), {'division': '60'});
    expect(parentsOf('actividades-economicas'), {'clase': '602'});
  });

  test('la respuesta real de la division 60 distingue terminales', () async {
    when(() => api.catalog('clases-actividad', any())).thenAnswer(
      (_) async => const [
        CatalogEntryDto(
          codigo: '6010',
          descripcion: 'DIFUSION DE RADIO',
          terminal: true,
        ),
        CatalogEntryDto(
          codigo: '602',
          descripcion: 'DIFUSION DE TELEVISION Y PROGRAMACION POR CABLE',
          terminal: false,
        ),
      ],
    );

    final result = await repository.activityClasses('60');

    expect(result.valueOrNull, const [
      ActivityNode(
        option: CatalogOption(code: '6010', label: 'DIFUSION DE RADIO'),
        terminal: true,
      ),
      ActivityNode(
        option: CatalogOption(
          code: '602',
          label: 'DIFUSION DE TELEVISION Y PROGRAMACION POR CABLE',
        ),
        terminal: false,
      ),
    ]);
  });

  test('terminal ausente se lee como no terminal', () async {
    when(() => api.catalog('grupos-actividad', any())).thenAnswer(
      (_) async => const [CatalogEntryDto(codigo: 'A', descripcion: 'AGRO')],
    );

    final result = await repository.activityGroups();

    expect(result.valueOrNull?.single.terminal, isFalse);
  });
}
