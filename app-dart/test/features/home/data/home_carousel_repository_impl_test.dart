import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/error_mapper.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/home/data/home_card_dto.dart';
import 'package:seniat/features/home/data/home_carousel_api.dart';
import 'package:seniat/features/home/data/home_carousel_repository_impl.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';

class _MockApi extends Mock implements HomeCarouselApi {}

/// Los ejemplos de `../docs/2026-11-25-carrusel-y-calendario.md`, tal cual.
const _example = {
  'cards': [
    {
      'title': 'Obligación vencida',
      'description': 'El IVA de septiembre 2026 venció el 15/10/2026.',
      'type': 'ALERT',
      'link': 'calendario-obligaciones',
      'linkType': 'INTERNAL',
      'code': 'OBLIGATION_OVERDUE',
      'actionLabel': 'Ver calendario',
    },
    {
      'title': 'Pagos sin conciliar',
      'description':
          'Tienes 3 pagos pendientes de conciliar. Revísalos en tu estado de '
          'cuenta.',
      'type': 'WARNING',
      'link': 'estado-cuenta/no-conciliados',
      'linkType': 'INTERNAL',
      'code': 'WITHHOLDING_UNRECONCILED',
      'actionLabel': 'Ver estado de cuenta',
    },
    {
      'title': 'Jornada de atención',
      'description':
          'Atención especial a los contribuyentes durante esta semana.',
      'type': 'INFORMATION',
      'link': 'https://seniat.gob.ve/jornada',
      'linkType': 'EXTERNAL',
      'code': 'NOTICE',
      'actionLabel': 'Conocer más',
    },
  ],
};

Map<String, dynamic> _card({
  String type = 'INFORMATION',
  Object? link,
  Object? linkType,
}) => {
  'title': 'Título',
  'description': 'Texto',
  'type': type,
  'link': link,
  'linkType': linkType,
};

HomeCardLink? _linkOf(Map<String, dynamic> json) =>
    HomeCardDto.fromJson(json).toEntity().link;

/// Replica lo que hace `ErrorInterceptor`: adjuntar el `Failure`.
DioException _dioError(int status, Object? body) {
  final options = RequestOptions(path: '/api/home/carousel');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
  return exception.copyWith(error: mapDioException(exception));
}

void main() {
  group('HomeCardDto', () {
    test('mapea el ejemplo del contrato, en el mismo orden', () {
      final cards = [
        for (final json in _example['cards']!)
          HomeCardDto.fromJson(json).toEntity(),
      ];

      expect(cards, [
        const HomeCard(
          status: HomeCardStatus.risk,
          title: 'Obligación vencida',
          description: 'El IVA de septiembre 2026 venció el 15/10/2026.',
          code: 'OBLIGATION_OVERDUE',
          link: InternalHomeCardLink(HomeDestination.calendar),
          actionLabel: 'Ver calendario',
        ),
        const HomeCard(
          status: HomeCardStatus.due,
          title: 'Pagos sin conciliar',
          description:
              'Tienes 3 pagos pendientes de conciliar. Revísalos en tu estado '
              'de cuenta.',
          code: 'WITHHOLDING_UNRECONCILED',
          link: InternalHomeCardLink(
            HomeDestination.accountStatementUnreconciled,
          ),
          actionLabel: 'Ver estado de cuenta',
        ),
        HomeCard(
          status: HomeCardStatus.info,
          title: 'Jornada de atención',
          description:
              'Atención especial a los contribuyentes durante esta semana.',
          code: 'NOTICE',
          link: ExternalHomeCardLink(
            Uri.parse('https://seniat.gob.ve/jornada'),
          ),
          actionLabel: 'Conocer más',
        ),
      ]);
    });

    test('la tarjeta «al día» llega sin enlace ni texto de botón', () {
      final card = HomeCardDto.fromJson({
        'title': 'Estás al día',
        'description': 'No tienes pendientes registrados, estás al día.',
        'type': 'SUCCESS',
        'link': null,
        'linkType': null,
        'code': 'UP_TO_DATE',
        'actionLabel': null,
      }).toEntity();

      expect(card.status, HomeCardStatus.achievement);
      expect(card.code, 'UP_TO_DATE');
      expect(card.link, isNull);
      expect(card.actionLabel, isNull);
    });

    test('sin code ni actionLabel (backend anterior) quedan en null', () {
      final card = HomeCardDto.fromJson(
        _card(link: 'cartelera', linkType: 'INTERNAL'),
      ).toEntity();

      expect(card.code, isNull);
      expect(card.actionLabel, isNull);
    });

    test('un actionLabel o code en blanco cuenta como ausente', () {
      final card = HomeCardDto.fromJson({
        ..._card(link: 'cartelera', linkType: 'INTERNAL'),
        'code': ' ',
        'actionLabel': '  ',
      }).toEntity();

      expect(card.code, isNull);
      expect(card.actionLabel, isNull);
    });

    test('un actionLabel que no es texto es un error de contrato', () {
      expect(
        () => HomeCardDto.fromJson({..._card(), 'actionLabel': 3}),
        throwsFormatException,
      );
    });

    test('cada type tiene el tono del diseño; uno desconocido es info', () {
      HomeCardStatus statusOf(String type) =>
          HomeCardDto.fromJson(_card(type: type)).toEntity().status;

      expect(statusOf('ALERT'), HomeCardStatus.risk);
      expect(statusOf('WARNING'), HomeCardStatus.due);
      expect(statusOf('SUCCESS'), HomeCardStatus.achievement);
      expect(statusOf('INFORMATION'), HomeCardStatus.info);
      expect(statusOf('URGENTE'), HomeCardStatus.info);
      expect(statusOf('alert'), HomeCardStatus.info);
    });

    test('sin link ni linkType, la tarjeta no lleva botón', () {
      expect(_linkOf(_card()), isNull);
    });

    test('todas las rutas del catálogo abren su destino', () {
      for (final MapEntry(key: route, value: destination)
          in HomeCardDto.internalRoutes.entries) {
        expect(
          _linkOf(_card(link: route, linkType: 'INTERNAL')),
          InternalHomeCardLink(destination),
          reason: route,
        );
      }
      expect(HomeCardDto.internalRoutes, hasLength(15));
    });

    test('pagos y estado-cuenta abren el Estado de cuenta en su vista', () {
      expect(
        _linkOf(_card(link: 'pagos', linkType: 'INTERNAL')),
        const InternalHomeCardLink(HomeDestination.accountStatement),
      );
      expect(
        _linkOf(
          _card(link: 'estado-cuenta/no-conciliados', linkType: 'INTERNAL'),
        ),
        const InternalHomeCardLink(
          HomeDestination.accountStatementUnreconciled,
        ),
      );
    });

    test('declaraciones ya no abre nada: no hay consulta de declaraciones', () {
      expect(
        _linkOf(_card(link: 'declaraciones', linkType: 'INTERNAL')),
        isNull,
      );
    });

    test('una ruta interna desconocida deja la tarjeta sin botón', () {
      expect(
        _linkOf(_card(link: 'inscripcion/rif', linkType: 'INTERNAL')),
        isNull,
      );
    });

    test('un enlace externo que no es https con host se descarta', () {
      for (final url in [
        'http://seniat.gob.ve/jornada',
        'https:///sin-host',
        'javascript:alert(1)',
        'seniat.gob.ve',
      ]) {
        expect(
          _linkOf(_card(link: url, linkType: 'EXTERNAL')),
          isNull,
          reason: url,
        );
      }
    });

    test('un linkType desconocido o a medias deja la tarjeta sin botón', () {
      expect(_linkOf(_card(link: 'cartelera', linkType: 'APP')), isNull);
      expect(_linkOf(_card(link: 'cartelera')), isNull);
      expect(_linkOf(_card(linkType: 'INTERNAL')), isNull);
    });

    test('sin title o description lanza FormatException', () {
      expect(
        () => HomeCardDto.fromJson({..._card(), 'title': null}),
        throwsFormatException,
      );
      expect(
        () => HomeCardDto.fromJson({..._card(), 'description': 3}),
        throwsFormatException,
      );
    });
  });

  group('ApiHomeCarouselRepository', () {
    late _MockApi api;
    late ApiHomeCarouselRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiHomeCarouselRepository(api);
    });

    Future<Failure> failure() async =>
        (await repository.cards() as Error).failure;

    test('cards vacía es una lista vacía, no un error', () async {
      when(() => api.carousel()).thenAnswer((_) async => {'cards': <Object>[]});

      final cards = (await repository.cards() as Success<List<HomeCard>>).value;
      expect(cards, isEmpty);
    });

    test('devuelve las tarjetas en el orden en que llegan', () async {
      when(() => api.carousel()).thenAnswer((_) async => _example);

      final cards = (await repository.cards() as Success<List<HomeCard>>).value;

      expect(cards.map((c) => c.title), [
        'Obligación vencida',
        'Pagos sin conciliar',
        'Jornada de atención',
      ]);
    });

    test('un 503 trae el message del servicio en serverMessage', () async {
      when(() => api.carousel()).thenThrow(
        _dioError(503, {
          'message':
              'En este momento no podemos mostrarle su resumen de inicio. '
              'Intente de nuevo en unos minutos.',
          'status': 503,
          'error': 'Servicio no disponible',
          'timestamp': '2026-11-13T09:15:42.318204117',
        }),
      );

      final failure = (await repository.cards() as Error).failure;

      expect(failure, isA<ServerFailure>());
      expect(
        (failure as ServerFailure).serverMessage,
        startsWith('En este momento no podemos mostrarle'),
      );
    });

    test('un 500 sin message no tiene serverMessage', () async {
      when(() => api.carousel()).thenThrow(_dioError(500, null));

      final failure = (await repository.cards() as Error).failure;

      expect((failure as ServerFailure).serverMessage, isNull);
    });

    test('el 403 de funcionario llega como UnauthorizedFailure', () async {
      when(() => api.carousel()).thenThrow(
        _dioError(403, {
          'message':
              'Su tipo de cuenta no puede consultar el calendario de '
              'obligaciones.',
          'status': 403,
        }),
      );

      final failure = (await repository.cards() as Error).failure;

      expect(failure, isA<UnauthorizedFailure>());
    });

    test('una respuesta sin cards es un error de contrato', () async {
      when(() => api.carousel()).thenAnswer((_) async => <dynamic>[]);
      expect(await failure(), isA<UnknownFailure>());

      when(() => api.carousel()).thenAnswer((_) async => {'cards': null});
      expect(await failure(), isA<UnknownFailure>());
    });

    test('una tarjeta sin title es un error de contrato', () async {
      when(() => api.carousel()).thenAnswer(
        (_) async => {
          'cards': [
            {..._card(), 'title': null},
          ],
        },
      );

      expect(await failure(), isA<UnknownFailure>());
    });
  });

  test('EmptyHomeCarouselRepository no inventa tarjetas', () async {
    final result = await const EmptyHomeCarouselRepository().cards();

    expect((result as Success<List<HomeCard>>).value, isEmpty);
  });
}
