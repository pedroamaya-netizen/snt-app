import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/dtos/document_tracking_dto.dart';
import 'package:seniat/features/invoicing/data/fiscal_documents_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';

class _MockDio extends Mock implements Dio {}

/// La respuesta del core (§12 de la guia del front) para una factura con el
/// aviso enviado y la retencion hecha.
Map<String, dynamic> _body() => {
  'documentoId': 'doc-1',
  'eventos': [
    {
      'tipo': 'EMITIDO',
      'estado': 'HECHO',
      'fecha': '2026-12-11T09:15:02-04:00',
      'destino': null,
      'intentos': null,
      'comprobanteId': null,
      'numeroComprobante': null,
    },
    {
      'tipo': 'AVISO_RECEPTOR',
      'estado': 'ENVIADO',
      'fecha': '2026-12-11T09:15:40-04:00',
      'destino': 'j***@dominio.com',
      'intentos': 1,
      'comprobanteId': null,
      'numeroComprobante': null,
    },
    {
      'tipo': 'RETENCION_IVA',
      'estado': 'HECHA',
      'fecha': '2026-12-12T10:00:00-04:00',
      'destino': null,
      'intentos': null,
      'comprobanteId': 'ret-9',
      'numeroComprobante': '20261200000009',
    },
  ],
};

DioException _problem(int status) {
  final options = RequestOptions(path: '/x');
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      statusCode: status,
      requestOptions: options,
      data: {'detail': 'No encontrado', 'codigo': 'NO_ENCONTRADO'},
    ),
  );
  return exception.copyWith(error: failureFrom(exception));
}

void main() {
  group('DocumentTrackingDto', () {
    test('maps every event in the order of the core', () {
      final tracking = DocumentTrackingDto.fromJson(_body()).toEntity();

      expect(tracking.documentId, 'doc-1');
      expect(tracking.events.map((e) => e.type), [
        DocumentTrackingType.issued,
        DocumentTrackingType.receiverNotice,
        DocumentTrackingType.vatWithholding,
      ]);
      final notice = tracking.eventOf(DocumentTrackingType.receiverNotice)!;
      expect(notice.state, DocumentTrackingState.sent);
      expect(notice.destination, 'j***@dominio.com');
      expect(notice.attempts, 1);
      expect(
        notice.at,
        DateTime.parse('2026-12-11T09:15:40-04:00'),
      );
      final withholding = tracking.eventOf(
        DocumentTrackingType.vatWithholding,
      )!;
      expect(withholding.state, DocumentTrackingState.withheld);
      expect(withholding.voucherId, 'ret-9');
      expect(withholding.voucherNumber, '20261200000009');
    });

    test('a pending withholding has no date', () {
      final tracking = DocumentTrackingDto.fromJson({
        'documentoId': 'doc-1',
        'eventos': [
          {'tipo': 'RETENCION_IVA', 'estado': 'PENDIENTE', 'fecha': null},
        ],
      }).toEntity();

      final event = tracking.events.single;
      expect(event.state, DocumentTrackingState.pending);
      expect(event.at, isNull);
    });

    test('drops unknown types and keeps unknown states as unknown', () {
      final tracking = DocumentTrackingDto.fromJson({
        'documentoId': 'doc-1',
        'eventos': [
          {'tipo': 'OTRO', 'estado': 'HECHO'},
          {'tipo': 'AVISO_RECEPTOR', 'estado': 'REBOTADO'},
        ],
      }).toEntity();

      expect(tracking.events.single.type, DocumentTrackingType.receiverNotice);
      expect(tracking.events.single.state, DocumentTrackingState.unknown);
    });

    test('a proforma comes with no events', () {
      final tracking = DocumentTrackingDto.fromJson({
        'documentoId': 'pf-1',
        'eventos': <dynamic>[],
      }).toEntity();

      expect(tracking.events, isEmpty);
    });
  });

  group('FiscalDocumentsRepositoryImpl.tracking', () {
    late _MockDio dio;
    late FiscalDocumentsRepositoryImpl repository;

    setUp(() {
      dio = _MockDio();
      repository = FiscalDocumentsRepositoryImpl(dio);
    });

    test('calls the gateway tracking path of the document', () async {
      const path = '/api/invoicing/documents/doc-1/tracking';
      when(() => dio.get<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => Response(
          data: _body(),
          statusCode: 200,
          requestOptions: RequestOptions(path: path),
        ),
      );

      final result = await repository.tracking('doc-1');

      expect(result, isA<Success<DocumentTracking>>());
      verify(() => dio.get<Map<String, dynamic>>(path)).called(1);
    });

    test('a document of another RIF is a NotFoundFailure', () async {
      when(
        () => dio.get<Map<String, dynamic>>(any()),
      ).thenThrow(_problem(404));

      final result = await repository.tracking('doc-1');

      expect(
        switch (result) {
          Error(:final failure) => failure,
          Success() => null,
        },
        isA<NotFoundFailure>(),
      );
    });

    test('an invalid id does not reach the network', () async {
      final result = await repository.tracking('../x');

      expect(result, isA<Error<DocumentTracking>>());
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });
  });
}
