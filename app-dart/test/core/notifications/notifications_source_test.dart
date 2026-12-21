import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/notification_dto.dart';
import 'package:seniat/core/notifications/notifications_api.dart';
import 'package:seniat/core/notifications/notifications_source.dart';

class _MockApi extends Mock implements NotificationsApi {}

/// El ejemplo de `docs/notificaciones-mobile.md`, tal cual.
Map<String, dynamic> _welcome({
  int id = 1,
  String createdAt = '2026-11-01T12:00:00Z',
  Object? viewedAt,
  Object? icon = 'info',
}) => {
  'id': id,
  'title': 'Bienvenido al nuevo SENIAT',
  'description':
      'Le damos la bienvenida al nuevo portal del SENIAT. Desde aquí podrá '
      'consultar sus trámites y recibir avisos sobre su cuenta.',
  'type': 'INFORMATIVA',
  'icon': icon,
  'createdAt': createdAt,
  'viewedAt': viewedAt,
};

/// Replica lo que hace `ErrorInterceptor`: adjuntar el `Failure`. El cuerpo
/// es el `problem+json` del gateway.
DioException _dioError(int status) {
  final options = RequestOptions(path: '/api/notifications');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: {
        'type': 'https://seniat.gob.ve/problems/unexpected',
        'title': 'Error',
        'status': status,
        'detail': 'Detalle interno que no debe verse.',
        'instance': '/api/notifications',
      },
    ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('NotificationDto', () {
    test('mapea el ejemplo del contrato', () {
      final entity = NotificationDto.fromJson(_welcome()).toEntity();

      expect(
        entity,
        InboxNotification(
          id: '1',
          title: 'Bienvenido al nuevo SENIAT',
          description:
              'Le damos la bienvenida al nuevo portal del SENIAT. Desde aquí '
              'podrá consultar sus trámites y recibir avisos sobre su cuenta.',
          type: 'INFORMATIVA',
          icon: 'info',
          createdAt: DateTime.utc(2026, 11, 1, 12),
        ),
      );
      expect(entity.isRead, isFalse);
    });

    test('viewedAt con valor la da por leída', () {
      final entity = NotificationDto.fromJson(
        _welcome(viewedAt: '2026-11-02T08:30:00Z'),
      ).toEntity();

      expect(entity.viewedAt, DateTime.utc(2026, 11, 2, 8, 30));
      expect(entity.isRead, isTrue);
    });

    test('lee los campos nuevos del contrato', () {
      final entity = NotificationDto.fromJson({
        ..._welcome(),
        'type': 'SOLICITUD',
        'category': 'EMPRESAS',
        'target': 'COMPANY_ACCESS_REQUESTS',
        'detail': 'Revisa la solicitud.',
        'source': 'SENIAT_DIGITAL',
      }).toEntity();

      expect(entity.category, 'EMPRESAS');
      expect(entity.target, 'COMPANY_ACCESS_REQUESTS');
      expect(entity.detail, 'Revisa la solicitud.');
      expect(entity.source, 'SENIAT_DIGITAL');
    });

    test('sin los campos nuevos (el mock de auth-service) quedan en null', () {
      final entity = NotificationDto.fromJson(_welcome()).toEntity();

      expect(entity.category, isNull);
      expect(entity.target, isNull);
      expect(entity.detail, isNull);
      expect(entity.source, isNull);
    });

    test('un type o una categoría desconocidos no fallan', () {
      final entity = NotificationDto.fromJson({
        ..._welcome(),
        'type': 'NUEVO_TIPO',
        'category': 'NUEVA',
        'target': 'PANTALLA_NUEVA',
      }).toEntity();

      expect(entity.type, 'NUEVO_TIPO');
      expect(entity.category, 'NUEVA');
    });

    test('icon puede venir nulo', () {
      expect(NotificationDto.fromJson(_welcome(icon: null)).icon, isNull);
    });

    test('un campo obligatorio con otro tipo lanza FormatException', () {
      expect(
        () => NotificationDto.fromJson({..._welcome(), 'id': '1'}),
        throwsFormatException,
      );
      expect(
        () => NotificationDto.fromJson({..._welcome(), 'title': null}),
        throwsFormatException,
      );
      expect(
        () => NotificationDto.fromJson(
          _welcome(createdAt: 'ayer'),
        ).toEntity(),
        throwsFormatException,
      );
    });
  });

  group('ApiNotificationsSource', () {
    late _MockApi api;
    late ApiNotificationsSource source;

    void answerList(Object? json) => when(
      () => api.list(
        page: any(named: 'page'),
        size: any(named: 'size'),
        unread: any(named: 'unread'),
        category: any(named: 'category'),
        query: any(named: 'query'),
      ),
    ).thenAnswer((_) async => json);

    void failList(DioException error) => when(
      () => api.list(
        page: any(named: 'page'),
        size: any(named: 'size'),
        unread: any(named: 'unread'),
        category: any(named: 'category'),
        query: any(named: 'query'),
      ),
    ).thenThrow(error);

    setUp(() {
      api = _MockApi();
      source = ApiNotificationsSource(api);
    });

    test('devuelve la página, más nuevos primero', () async {
      answerList([
        _welcome(),
        _welcome(id: 2, createdAt: '2026-11-10T09:00:00Z'),
      ]);

      final result = await source.page(InboxFilter.none, page: 0);

      final value = (result as Success<List<InboxNotification>>).value;
      expect(value.map((n) => n.id), ['2', '1']);
    });

    test('sin filtros no manda unread, category ni q', () async {
      answerList(<dynamic>[]);

      await source.page(InboxFilter.none, page: 2);

      verify(
        () => api.list(page: 2, size: NotificationsSource.pageSize),
      ).called(1);
    });

    test('manda los filtros como los pide el servicio', () async {
      answerList(<dynamic>[]);

      await source.page(
        const InboxFilter(
          unreadOnly: true,
          category: 'EMPRESAS',
          query: '  factura  ',
        ),
        page: 0,
      );

      verify(
        () => api.list(
          page: 0,
          size: NotificationsSource.pageSize,
          unread: true,
          category: 'EMPRESAS',
          query: 'factura',
        ),
      ).called(1);
    });

    test('recorta la búsqueda a 100 caracteres: con más, el servicio da '
        '400', () async {
      answerList(<dynamic>[]);

      await source.page(InboxFilter(query: 'a' * 150), page: 0);

      final query =
          verify(
                () => api.list(
                  page: any(named: 'page'),
                  size: any(named: 'size'),
                  unread: any(named: 'unread'),
                  category: any(named: 'category'),
                  query: captureAny(named: 'query'),
                ),
              ).captured.single
              as String;
      expect(query.length, InboxFilter.maxQueryLength);
    });

    test('un arreglo vacío es una lista vacía', () async {
      answerList(<dynamic>[]);

      expect(
        (await source.page(
          InboxFilter.none,
          page: 0,
        ) as Success<List<InboxNotification>>).value,
        isEmpty,
      );
    });

    test('un 5xx llega como ServerFailure, sin el detail', () async {
      failList(_dioError(503));

      final failure =
          (await source.page(InboxFilter.none, page: 0) as Error).failure;

      expect(failure, isA<ServerFailure>());
      expect(failure.message, isNot(contains('Detalle interno')));
    });

    test('un 403 llega como UnauthorizedFailure, sin el detail', () async {
      failList(_dioError(403));

      final failure =
          (await source.page(InboxFilter.none, page: 0) as Error).failure;

      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.message, isNot(contains('Detalle interno')));
    });

    test('una respuesta que no es arreglo es un error de contrato', () async {
      answerList({'content': <dynamic>[]});

      final failure =
          (await source.page(InboxFilter.none, page: 0) as Error).failure;

      expect(failure, isA<UnknownFailure>());
    });

    test('unreadCount lee count', () async {
      when(() => api.unreadCount()).thenAnswer((_) async => {'count': 3});

      expect((await source.unreadCount() as Success<int>).value, 3);
    });

    test('unreadCount sin un entero es un error de contrato', () async {
      when(() => api.unreadCount()).thenAnswer((_) async => {'count': '3'});

      expect(
        (await source.unreadCount() as Error).failure,
        isA<UnknownFailure>(),
      );
    });

    test('markViewed y markAllViewed llaman a sus PATCH', () async {
      when(() => api.markViewed(any())).thenAnswer((_) async {});
      when(() => api.markAllViewed()).thenAnswer((_) async {});

      expect(await source.markViewed('1024'), isA<Success<void>>());
      expect(await source.markAllViewed(), isA<Success<void>>());
      verify(() => api.markViewed('1024')).called(1);
      verify(() => api.markAllViewed()).called(1);
    });

    test('un 404 al marcar llega como fallo', () async {
      when(() => api.markViewed(any())).thenThrow(_dioError(404));

      expect(await source.markViewed('9'), isA<Error<void>>());
    });
  });

  test('EmptyNotificationsSource no inventa avisos', () async {
    const source = EmptyNotificationsSource();

    expect(
      (await source.page(
        InboxFilter.none,
        page: 0,
      ) as Success<List<InboxNotification>>).value,
      isEmpty,
    );
    expect((await source.unreadCount() as Success<int>).value, 0);
  });
}
