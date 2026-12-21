import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/tax_account/billboard_dtos.dart';
import 'package:seniat/core/tax_account/obligation_calendar_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_api.dart';
import 'package:seniat/core/tax_account/tax_account_dtos.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';

class _MockApi extends Mock implements TaxAccountApi {}

Map<String, dynamic> _page(
  List<Map<String, dynamic>> content, {
  required int page,
  required int totalPages,
}) => {
  'contenido': content,
  'pagina': page,
  'tamano': ApiTaxAccountSource.pageSize,
  'totalItems': content.length,
  'totalPaginas': totalPages,
};

void main() {
  late _MockApi api;
  late ApiTaxAccountSource source;

  final from = DateTime(2025, 9, 27);
  final to = DateTime(2026, 9, 27);

  setUp(() {
    api = _MockApi();
    source = ApiTaxAccountSource(api);
  });

  DioException serverError() {
    final options = RequestOptions(path: '/api/compromisos');
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(requestOptions: options, statusCode: 500),
    );
  }

  test('pide sin identificador y con el tamaño maximo de pagina', () async {
    when(
      () => api.commitments(page: 0, size: 200),
    ).thenAnswer((_) async => _page(const [], page: 0, totalPages: 0));

    final result = await source.commitments();

    expect(result, isA<Success<List<PaymentCommitmentDto>>>());
    verify(() => api.commitments(page: 0, size: 200)).called(1);
  });

  test('recorre todas las paginas y junta los elementos', () async {
    const examples = FakeTaxAccountSource.commitmentsExample;
    when(() => api.commitments(page: 0, size: 200)).thenAnswer(
      (_) async => _page(examples.sublist(0, 4), page: 0, totalPages: 2),
    );
    when(() => api.commitments(page: 1, size: 200)).thenAnswer(
      (_) async => _page(examples.sublist(4), page: 1, totalPages: 2),
    );

    final result = await source.commitments();

    final items = (result as Success<List<PaymentCommitmentDto>>).value;
    expect(items, hasLength(6));
    expect(items.last.nroDocumento, '2600000090');
    verifyNever(() => api.commitments(page: 2, size: 200));
  });

  test('corta en maxPages aunque el backend diga que hay mas', () async {
    when(
      () => api.commitments(page: any(named: 'page'), size: 200),
    ).thenAnswer((_) async => _page(const [], page: 0, totalPages: 1000));

    await source.commitments();

    verify(
      () => api.commitments(page: any(named: 'page'), size: 200),
    ).called(ApiTaxAccountSource.maxPages);
  });

  test('un DioException sale como Failure, no se lanza', () async {
    when(
      () => api.commitments(page: 0, size: 200),
    ).thenThrow(serverError());

    final result = await source.commitments();

    expect((result as Error).failure, isA<ServerFailure>());
  });

  test('un JSON con otra forma es UnknownFailure, no un crash', () async {
    when(
      () => api.commitments(page: 0, size: 200),
    ).thenAnswer((_) async => ['no', 'es', 'una', 'pagina']);

    final result = await source.commitments();

    expect((result as Error).failure, isA<UnknownFailure>());
  });

  test('el calendario devuelve cobertura y obligaciones', () async {
    when(api.obligationCalendar).thenAnswer(
      (_) async => FakeTaxAccountSource.obligationCalendarExample,
    );

    final result = await source.obligationCalendar();

    final calendar = (result as Success<ObligationCalendarDto>).value;
    expect(calendar.coveredUntil, '2027-01-15');
    expect(calendar.obligations, hasLength(3));
    verify(api.obligationCalendar).called(1);
  });

  test('el desde del calendario viaja como fecha ISO', () async {
    when(
      () => api.obligationCalendar(from: '2025-11-01'),
    ).thenAnswer((_) async => FakeTaxAccountSource.obligationCalendarExample);

    final result = await source.obligationCalendar(
      from: DateTime(2025, 11),
    );

    expect(result, isA<Success<ObligationCalendarDto>>());
    verify(() => api.obligationCalendar(from: '2025-11-01')).called(1);
  });

  test('un fallo de red del calendario se traduce a Failure', () async {
    when(api.obligationCalendar).thenThrow(serverError());

    final result = await source.obligationCalendar();

    expect(result.failureOrNull, isA<ServerFailure>());
  });

  test('una respuesta invalida del calendario es UnknownFailure', () async {
    when(api.obligationCalendar).thenAnswer((_) async => <String>['mal']);

    final result = await source.obligationCalendar();

    expect(result.failureOrNull, isA<UnknownFailure>());
    expect(
      result.failureOrNull?.message,
      'La respuesta del servidor no tiene el formato esperado.',
    );
  });

  test('la cartelera devuelve cobertura, por pagar y pagadas', () async {
    when(
      api.billboard,
    ).thenAnswer((_) async => FakeTaxAccountSource.billboardExample);

    final result = await source.billboard();

    final billboard = (result as Success<TaxBillboardDto>).value;
    expect(billboard.rif, 'J313371661');
    expect(billboard.cubiertoHasta, '2027-01-15');
    expect(billboard.porPagar, hasLength(2));
    expect(billboard.porPagar.first.id, 'OBLIGACION-29-202610-1');
    expect(billboard.porPagar.first.estado, 'VENCIDA');
    expect(billboard.porPagar.first.diasRestantes, -19);
    expect(billboard.porPagar.first.montoEstimado, 1250);
    expect(billboard.pagadas, hasLength(3));
    expect(billboard.pagadas.last.origen, 'DECLARACION');
    expect(billboard.pagadas.last.monto, isNull);
    verify(api.billboard).called(1);
  });

  test('la clave vieja declaradas se sigue leyendo', () async {
    // La primera version del servicio, la que esta en dev el 2026-11-15.
    when(api.billboard).thenAnswer(
      (_) async => <String, dynamic>{
        'cubiertoHasta': null,
        'declaradas': [
          {'impuesto': '30', 'fechaVencimiento': '2026-11-10'},
        ],
        'pagadas': <Object>[],
      },
    );

    final billboard =
        (await source.billboard() as Success<TaxBillboardDto>).value;

    expect(billboard.porPagar, hasLength(1));
    expect(billboard.porPagar.single.id, isNull);
  });

  test('una cartelera vacia trae las dos listas vacias, no null', () async {
    when(api.billboard).thenAnswer(
      (_) async => <String, dynamic>{
        'cubiertoHasta': null,
        'porPagar': <Object>[],
        'pagadas': <Object>[],
      },
    );

    final billboard =
        (await source.billboard() as Success<TaxBillboardDto>).value;

    expect(billboard.cubiertoHasta, isNull);
    expect(billboard.porPagar, isEmpty);
    expect(billboard.pagadas, isEmpty);
  });

  test('un fallo de la cartelera se traduce a Failure', () async {
    when(api.billboard).thenThrow(serverError());

    final result = await source.billboard();

    expect(result.failureOrNull, isA<ServerFailure>());
  });

  test('una respuesta invalida de la cartelera es UnknownFailure', () async {
    when(api.billboard).thenAnswer((_) async => <String>['mal']);

    final result = await source.billboard();

    expect(result.failureOrNull, isA<UnknownFailure>());
  });

  test('el estado de cuenta manda las fechas en ISO', () async {
    when(
      () => api.transactions(
        from: '2025-09-27',
        to: '2026-09-27',
        page: 0,
        size: 200,
      ),
    ).thenAnswer(
      (_) async => _page(
        FakeTaxAccountSource.transactionsExample,
        page: 0,
        totalPages: 1,
      ),
    );
    when(
      () => api.unreconciled(
        from: '2025-09-27',
        to: '2026-09-27',
        page: 0,
        size: 200,
      ),
    ).thenAnswer((_) async => _page(const [], page: 0, totalPages: 0));

    final transactions = await source.transactions(from: from, to: to);
    final unreconciled = await source.unreconciled(from: from, to: to);

    expect(
      (transactions as Success<List<AccountTransactionDto>>).value,
      hasLength(2),
    );
    expect(
      (unreconciled as Success<List<UnreconciledPaymentDto>>).value,
      isEmpty,
    );
  });

  test('el catalogo de impuestos se lee como una lista', () async {
    when(api.taxCatalog).thenAnswer(
      (_) async => [
        {'codigo': '30', 'descripcion': '30-IMPUESTO AL VALOR AGREGADO'},
        {'codigo': '20B', 'descripcion': 'IMPUESTO A LAS TRANSACCIONES'},
      ],
    );

    final result = await source.taxCatalog();
    final entries = (result as Success<List<TaxCatalogEntryDto>>).value;

    expect(entries.map((entry) => entry.codigo), ['30', '20B']);
    expect(entries.first.descripcion, '30-IMPUESTO AL VALOR AGREGADO');
  });

  test('un catalogo con otra forma es un fallo, no un crash', () async {
    when(api.taxCatalog).thenAnswer(
      (_) async => <String, dynamic>{'contenido': <dynamic>[]},
    );

    expect(await source.taxCatalog(), isA<Error<List<TaxCatalogEntryDto>>>());
  });

  group('pago electronico', () {
    test('pide el compromiso por idCompromiso y lee la planilla', () async {
      when(
        () => api.electronicPayment(commitmentId: 339757845),
      ).thenAnswer((_) async => FakeTaxAccountSource.electronicPaymentExample);

      final result = await source.electronicPayment(339757845);
      final dto = (result as Success<ElectronicPaymentDto>).value;

      expect(dto.idCompromiso, 339757845);
      expect(dto.forma, '99030');
      expect(dto.planilla, '2600001165');
      expect(dto.monto, 10000);
      expect(dto.fechaVencimiento, '2024-05-15');
      expect(dto.bancos, hasLength(8));
      expect(dto.bancos.first.nombre, 'Bancamiga');
      expect(dto.bancos.first.url, 'https://www.bancamiga.com/');
    });

    test('un banco que no es objeto se descarta', () {
      final dto = ElectronicPaymentDto.fromJson(const {
        'planilla': 7,
        'bancos': [
          'Bancamiga',
          {'nombre': 'Banplus', 'url': 3},
        ],
      });

      expect(dto.planilla, isNull);
      expect(dto.bancos.single.nombre, 'Banplus');
      expect(dto.bancos.single.url, isNull);
    });

    test('un fallo del servicio sale como Failure', () async {
      when(
        () => api.electronicPayment(commitmentId: 1),
      ).thenThrow(serverError());

      expect(
        await source.electronicPayment(1),
        isA<Error<ElectronicPaymentDto>>(),
      );
    });
  });

  group('FakeTaxAccountSource', () {
    test('trae el catalogo publicado de 31 impuestos', () async {
      const fake = FakeTaxAccountSource(latency: Duration.zero);
      final result = await fake.taxCatalog();

      expect(
        (result as Success<List<TaxCatalogEntryDto>>).value,
        hasLength(31),
      );
    });

    const fake = FakeTaxAccountSource(latency: Duration.zero);

    test('devuelve los ejemplos publicados', () async {
      final commitments = await fake.commitments();
      final calendar = await fake.obligationCalendar();
      final transactions = await fake.transactions(from: from, to: to);
      final unreconciled = await fake.unreconciled(from: from, to: to);

      expect((commitments as Success).value, hasLength(6));
      expect(
        (calendar as Success<ObligationCalendarDto>).value.obligations,
        hasLength(3),
      );
      expect((transactions as Success).value, hasLength(2));
      expect((unreconciled as Success).value, isEmpty);
      final payment = await fake.electronicPayment(1);
      expect(
        (payment as Success<ElectronicPaymentDto>).value.bancos,
        hasLength(8),
      );
    });
  });
}
