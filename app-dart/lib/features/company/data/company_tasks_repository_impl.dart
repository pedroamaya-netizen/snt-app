import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/company/data/company_tasks_api.dart';
import 'package:seniat/features/company/data/company_tasks_dtos.dart';
import 'package:seniat/features/company/domain/company_tasks_repository.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';

/// Mapeo de la respuesta de tareas.
extension CompanyTasksMapping on CompanyTasksDto {
  /// Lo que le falta a la empresa. Se decide por `code` y no por la posicion:
  /// la guia promete el orden, pero un cambio de orden no tiene que
  /// confundir una tarea con otra. Un `code` desconocido se ignora.
  CompanyChecklist toChecklist() {
    final people = tasks
        .where((task) => task.code == 'ADD_RELATED_PERSONS')
        .firstOrNull;
    final branches = tasks
        .where((task) => task.code == 'ADD_BRANCHES')
        .firstOrNull;
    return CompanyChecklist(
      people: switch (people?.status) {
        'PENDING' => PeopleTaskStatus.pending,
        'DONE' => PeopleTaskStatus.done,
        _ => null,
      },
      relatedPersons: people?.relatedPersons ?? 0,
      pendingRequests: people?.pendingRequests ?? 0,
      canAddBranches: branches?.status == 'AVAILABLE',
    );
  }
}

/// [CompanyTasksRepository] sobre `tax-payer`.
class ApiCompanyTasksRepository implements CompanyTasksRepository {
  /// Crea el repositorio.
  const ApiCompanyTasksRepository(this._api);

  final CompanyTasksApi _api;

  @override
  Future<Result<CompanyChecklist>> checklist() async {
    try {
      final json = await _api.tasks() as Map<String, dynamic>;
      return Success(CompanyTasksDto.fromJson(json).toChecklist());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// [CompanyTasksRepository] del modo `USE_FAKE_AUTH`.
///
/// **No inventa datos**: devuelve el ejemplo de la guia de backend (una
/// persona con acceso y dos solicitudes por aprobar).
class DemoCompanyTasksRepository implements CompanyTasksRepository {
  /// Crea el repositorio. [latency] simula la red; cero en los tests.
  const DemoCompanyTasksRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada.
  final Duration latency;

  /// El ejemplo de respuesta de la guia (2026-11-15).
  static const example = <String, dynamic>{
    'tasks': [
      {
        'code': 'ADD_RELATED_PERSONS',
        'status': 'PENDING',
        'relatedPersons': 1,
        'pendingRequests': 2,
        'flow': '/api/taxpayers/companies/me/relationship-requests',
      },
      {
        'code': 'ADD_BRANCHES',
        'status': 'AVAILABLE',
        'action': '/api/taxpayers/companies/me/branches',
      },
    ],
  };

  @override
  Future<Result<CompanyChecklist>> checklist() async {
    await Future<void>.delayed(latency);
    return Success(CompanyTasksDto.fromJson(example).toChecklist());
  }
}
