import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/company_tasks_api.dart';
import 'package:seniat/features/company/data/company_tasks_dtos.dart';
import 'package:seniat/features/company/data/company_tasks_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';

class _MockApi extends Mock implements CompanyTasksApi {}

DioException _dioError(int status) {
  final options = RequestOptions(path: '/api/taxpayers/companies/me/tasks');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: {
        'message':
            'Solo la empresa o su representante legal pueden ver sus tareas.',
        'status': status,
        'error': 'Acceso denegado',
      },
    ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('toChecklist', () {
    test('el ejemplo de la guia: personas pendientes y sucursales', () {
      final checklist = CompanyTasksDto.fromJson(
        DemoCompanyTasksRepository.example,
      ).toChecklist();

      expect(
        checklist,
        const CompanyChecklist(
          people: PeopleTaskStatus.pending,
          relatedPersons: 1,
          pendingRequests: 2,
          canAddBranches: true,
        ),
      );
      expect(checklist.showsPeopleTask, isTrue);
    });

    test('DONE no se muestra', () {
      final checklist = CompanyTasksDto.fromJson(const {
        'tasks': [
          {
            'code': 'ADD_RELATED_PERSONS',
            'status': 'DONE',
            'relatedPersons': 3,
            'pendingRequests': 0,
          },
          {'code': 'ADD_BRANCHES', 'status': 'AVAILABLE'},
        ],
      }).toChecklist();

      expect(checklist.people, PeopleTaskStatus.done);
      expect(checklist.showsPeopleTask, isFalse);
      expect(checklist.relatedPersons, 3);
    });

    test('decide por code y no por el orden; ignora lo desconocido', () {
      final checklist = CompanyTasksDto.fromJson(const {
        'tasks': [
          {'code': 'SOMETHING_NEW', 'status': 'PENDING'},
          {'code': 'ADD_BRANCHES', 'status': 'AVAILABLE'},
          {
            'code': 'ADD_RELATED_PERSONS',
            'status': 'PENDING',
            'relatedPersons': 0,
            'pendingRequests': 0,
          },
          'no es un objeto',
        ],
      }).toChecklist();

      expect(checklist.people, PeopleTaskStatus.pending);
      expect(checklist.pendingRequests, 0);
      expect(checklist.canAddBranches, isTrue);
    });

    test('sin tareas no hay nada que mostrar', () {
      final checklist = CompanyTasksDto.fromJson(const {}).toChecklist();

      expect(checklist.people, isNull);
      expect(checklist.showsPeopleTask, isFalse);
      expect(checklist.canAddBranches, isFalse);
    });
  });

  group('ApiCompanyTasksRepository', () {
    late _MockApi api;
    late ApiCompanyTasksRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiCompanyTasksRepository(api);
    });

    test('lee la respuesta', () async {
      when(api.tasks)
          .thenAnswer((_) async => DemoCompanyTasksRepository.example);

      final result = await repository.checklist();

      expect((result as Success<CompanyChecklist>).value.pendingRequests, 2);
      verify(api.tasks).called(1);
    });

    test('el 403 llega como Error, no se lanza', () async {
      when(api.tasks).thenThrow(_dioError(403));

      final result = await repository.checklist();

      expect(result.failureOrNull, isA<UnauthorizedFailure>());
    });

    test('el 404 de una empresa fuera de la base nueva es Error', () async {
      when(api.tasks).thenThrow(_dioError(404));

      final result = await repository.checklist();

      expect(result.failureOrNull, isA<NotFoundFailure>());
    });

    test('un JSON con otra forma es UnknownFailure', () async {
      when(api.tasks).thenAnswer((_) async => <String>['mal']);

      final result = await repository.checklist();

      expect(result.failureOrNull, isA<UnknownFailure>());
    });
  });
}
