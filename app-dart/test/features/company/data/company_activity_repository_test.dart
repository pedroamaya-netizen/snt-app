import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/data/company_activity_api.dart';
import 'package:seniat/features/company/data/company_activity_dtos.dart';
import 'package:seniat/features/company/data/company_activity_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';

class _MockApi extends Mock implements CompanyActivityApi {}

void main() {
  group('mapeo', () {
    final page = CompanyActivityPageDto.fromJson(
      DemoCompanyActivityRepository.example,
    ).toPage();

    test('una solicitud de relacion nombra a la persona y su cargo', () {
      expect(
        page.entries.first,
        const ActivityEntry(
          actor: ActivityActor.person,
          actorName: 'PEREZ ANA',
          action:
              'Aprobó una solicitud de relación: GOMEZ LUIS, representante '
              'legal',
          time: '15/11/2026, 10:12',
          module: 'Personas y accesos',
          outcome: 'Completada',
        ),
      );
    });

    test('el modulo del servicio gana sobre el deducido', () {
      final entry = CompanyActivityItemDto.fromJson(const {
        'occurredAt': '2026-12-07T09:00:00',
        'action': {'code': 'COMPANY_ENTERED', 'label': 'Entró a la empresa'},
        'module': {'code': 'SESSION', 'label': 'Ingreso'},
        'outcome': {'code': 'SUCCESS', 'label': 'Completada'},
        'actor': {'kind': 'PERSON', 'displayName': 'PEREZ ANA'},
      }).toEntry();

      expect(entry.module, 'Ingreso');
      expect(entry.outcome, 'Completada');
    });

    test('sin module se deduce de la accion, y sin outcome no hay', () {
      final entry = CompanyActivityItemDto.fromJson(const {
        'occurredAt': '2026-12-07T09:00:00',
        'action': {'code': 'RELATIONSHIP_LEFT', 'label': 'Salió de la empresa'},
        'module': {'code': 'PEOPLE', 'label': ' '},
        'outcome': 'no es un objeto',
        'actor': {'kind': 'PERSON', 'displayName': 'PEREZ ANA'},
      }).toEntry();

      expect(entry.module, 'Personas y accesos');
      expect(entry.outcome, isNull);
    });

    test('una accion sin persona queda con su texto', () {
      expect(page.entries.last.action, 'Registró una sucursal');
      expect(page.entries.last.actor, ActivityActor.companyAccount);
      expect(page.entries.last.module, 'Establecimientos');
      expect(page.nextCursor, isNull);
    });

    test('un actor desconocido es la cuenta de la empresa', () {
      const dto = CompanyActivityItemDto(
        actorKind: 'ALGO',
        actionLabel: 'x',
        occurredAt: '2026-11-15T10:12:04',
      );

      expect(dto.toEntry().actor, ActivityActor.companyAccount);
    });

    test('cada accion del catalogo cae en su modulo', () {
      expect(activityModule('COMPANY_ENTERED'), 'Acceso a la empresa');
      expect(activityModule('RELATIONSHIP_REVOKED'), 'Personas y accesos');
      for (final code in [
        'RELATIONSHIP_INVITATION_SENT',
        'RELATIONSHIP_INVITATION_CANCELLED',
        'RELATIONSHIP_INVITATION_ACCEPTED',
        'RELATIONSHIP_INVITATION_REJECTED',
        'RELATIONSHIP_ROLE_CHANGED',
        'RELATIONSHIP_LEFT',
      ]) {
        expect(activityModule(code), 'Personas y accesos', reason: code);
      }
      expect(activityModule('BRANCH_REGISTERED'), 'Establecimientos');
      expect(activityModule('ADDRESS_UPDATED'), 'Datos de la empresa');
      expect(activityModule('PASSWORD_CHANGED'), 'Cuenta de la empresa');
      expect(activityModule('ALGO_NUEVO'), isNull);
    });

    test('la hora se muestra tal cual, sin convertir', () {
      expect(activityTime('2026-11-15T23:59:59'), '15/11/2026, 23:59');
      expect(activityTime('mal'), isNull);
      expect(activityTime(null), isNull);
    });

    test('un cursor vacio es la ultima pagina', () {
      final last = CompanyActivityPageDto.fromJson(const {
        'items': <Object>[],
        'nextCursor': ' ',
      }).toPage();

      expect(last.nextCursor, isNull);
    });
  });

  group('ApiCompanyActivityRepository', () {
    late _MockApi api;
    late ApiCompanyActivityRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiCompanyActivityRepository(api);
    });

    test('pide 20 por pagina con el cursor', () async {
      when(
        () => api.page(size: 20, cursor: 'c-2'),
      ).thenAnswer(
        (_) async => {
          'items': <Object>[],
          'nextCursor': 'c-3',
        },
      );

      final result = await repository.page(cursor: 'c-2');

      expect((result as Success<ActivityPage>).value.nextCursor, 'c-3');
    });

    test('el 403 llega como Error con el texto del servicio', () async {
      final options = RequestOptions(path: '/activity');
      final exception = DioException(
        requestOptions: options,
        type: DioExceptionType.badResponse,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 403,
          data: {
            'message': 'No tiene acceso al historial de esta empresa.',
            'status': 403,
          },
        ),
      );
      when(
        () => api.page(size: 20),
      ).thenThrow(exception.copyWith(error: mapDioException(exception)));

      final failure = (await repository.page()).failureOrNull;

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure!.message, 'No tiene acceso al historial de esta empresa.');
    });

    test('un JSON con otra forma es UnknownFailure', () async {
      when(() => api.page(size: 20)).thenAnswer((_) async => <String>['mal']);

      expect((await repository.page()).failureOrNull, isA<UnknownFailure>());
    });
  });
}
