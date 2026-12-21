import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/invoicing/data/certificate_request_repository_impl.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_app_request_dto.dart';
import 'package:seniat/features/invoicing/data/dtos/certificate_enrollment_dto.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';

class _MockDio extends Mock implements Dio {}

const _id = 'acf20315-6866-4683-a9be-93cc3e688dc5';
const _path = '/api/v1/certificados/solicitudes-app/$_id';
const _applications = '/api/invoicing/certificate/requests';
const _customerId = '6f40c48b-0942-494b-8207-71f99114a1ed';

final _application = CertificateApplication(
  idDocument: Uint8List.fromList([1, 2, 3]),
  pin: 'Fact#2026x',
  acceptsCustody: true,
);

Map<String, dynamic> _json({
  String estado = 'ESPERANDO_APP',
  String? titular = 'MARIANA ALEJANDRA SALAS ROJAS',
  String? enviadaEl,
}) => {
  'id': _id,
  'rif': 'V-12345678-9',
  'estado': estado,
  'codigoQr': 'seniat://app/certificado?solicitud=$_id',
  'titular': ?titular,
  'enviadaEl': enviadaEl,
};

/// `CertificadoResponse` del alta (202), como en la guia del core.
Map<String, dynamic> _enrollment({
  String estado = 'EN_TRAMITE',
  String? customerId = _customerId,
}) => {
  'rif': 'V123456789',
  'serie': null,
  'titular': 'MARIANA ALEJANDRA SALAS ROJAS',
  'estado': estado,
  'customerId': customerId,
  'validoDesde': null,
  'validoHasta': null,
  'huellaCertificado': null,
};

Response<Map<String, dynamic>> _ok(Map<String, dynamic> data, String path) =>
    Response(
      data: data,
      statusCode: 202,
      requestOptions: RequestOptions(path: path),
    );

/// El error tal como lo deja el `ErrorInterceptor`: con el `Failure` adjunto.
DioException _problem(int status, String codigo, String detail) {
  final options = RequestOptions(path: _path);
  final exception = DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(
      statusCode: status,
      requestOptions: options,
      data: {'status': status, 'codigo': codigo, 'detail': detail},
    ),
  );
  return exception.copyWith(error: failureFrom(exception));
}

void main() {
  group('CertificateAppRequestDto', () {
    test('mapea cada estado del facturador', () {
      CertificateAppRequestStatus status(String estado) =>
          CertificateAppRequestDto.fromJson(
            _json(estado: estado),
          ).toEntity().status;

      expect(
        status('ESPERANDO_APP'),
        CertificateAppRequestStatus.waitingForApp,
      );
      expect(status('EN_REVISION'), CertificateAppRequestStatus.inReview);
      expect(status('APROBADA'), CertificateAppRequestStatus.approved);
      expect(status('RECHAZADA'), CertificateAppRequestStatus.rejected);
      expect(status('OTRO'), CertificateAppRequestStatus.unknown);
    });

    test('lleva el titular y la fecha de envio', () {
      final entity = CertificateAppRequestDto.fromJson(
        _json(estado: 'EN_REVISION', enviadaEl: '2026-11-11T16:36:43-04:00'),
      ).toEntity();

      expect(entity.id, _id);
      expect(entity.taxId, 'V-12345678-9');
      expect(entity.holderName, 'MARIANA ALEJANDRA SALAS ROJAS');
      expect(entity.sentAt, DateTime.utc(2026, 11, 11, 20, 36, 43));
      expect(entity.isWaitingForApp, isFalse);
    });

    test('rechaza un JSON sin lo minimo', () {
      expect(
        () => CertificateAppRequestDto.fromJson(const {'id': 'x'}),
        throwsFormatException,
      );
    });
  });

  group('CertificateEnrollmentDto', () {
    test('mapea los estados del core y trae el customerId', () {
      CertificateEnrollment entity(String estado) =>
          CertificateEnrollmentDto.fromJson(
            _enrollment(estado: estado),
          ).toEntity();

      expect(
        entity('EN_TRAMITE').status,
        CertificateEnrollmentStatus.inProcess,
      );
      expect(entity('ACTIVO').status, CertificateEnrollmentStatus.active);
      expect(entity('RECHAZADO').status, CertificateEnrollmentStatus.rejected);
      expect(entity('REVOCADO').status, CertificateEnrollmentStatus.other);
      expect(entity('EN_TRAMITE').customerId, _customerId);
      expect(entity('EN_TRAMITE').holderName, 'MARIANA ALEJANDRA SALAS ROJAS');
    });

    test('sin customerId queda en null', () {
      final entity = CertificateEnrollmentDto.fromJson(
        _enrollment(estado: 'ACTIVO', customerId: null),
      ).toEntity();
      expect(entity.customerId, isNull);
    });

    test('rechaza un JSON sin rif ni estado', () {
      expect(
        () => CertificateEnrollmentDto.fromJson(const {'rif': 'V1'}),
        throwsFormatException,
      );
    });
  });

  group('CertificateRequestRepositoryImpl', () {
    late _MockDio dio;
    late CertificateRequestRepositoryImpl repository;

    setUp(() {
      dio = _MockDio();
      repository = CertificateRequestRepositoryImpl(dio);
    });

    test('lee la solicitud del QR', () async {
      when(
        () => dio.get<Map<String, dynamic>>(_path),
      ).thenAnswer((_) async => _ok(_json(), _path));

      final result = await repository.fetch(_id);

      expect(result, isA<Success<CertificateAppRequest>>());
      final value = (result as Success<CertificateAppRequest>).value;
      expect(value.isWaitingForApp, isTrue);
    });

    test('la subida del alta tiene 60 s para enviar la cedula', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          _applications,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok(_enrollment(), _applications));

      await repository.apply(_application);

      final options =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  _applications,
                  data: any(named: 'data'),
                  options: captureAny(named: 'options'),
                ),
              ).captured.single
              as Options;
      expect(options.sendTimeout, kUploadSendTimeout);
      expect(kUploadSendTimeout, const Duration(seconds: 60));
    });

    test('pide el certificado con el contrato del core', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          _applications,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => _ok(_enrollment(), _applications));

      final result = await repository.apply(_application);

      final enrollment = (result as Success<CertificateEnrollment>).value;
      expect(enrollment.customerId, _customerId);
      expect(enrollment.status, CertificateEnrollmentStatus.inProcess);

      final form =
          verify(
                () => dio.post<Map<String, dynamic>>(
                  _applications,
                  data: captureAny(named: 'data'),
                  options: any(named: 'options'),
                ),
              ).captured.single
              as FormData;
      expect(form.fields, isEmpty);
      final files = {for (final f in form.files) f.key: f.value};
      expect(files.keys, unorderedEquals(['datos', 'cedula']));
      expect(files['cedula']!.filename, 'cedula.jpg');
      expect(files['cedula']!.length, 3);
      expect(files['cedula']!.contentType.toString(), 'image/jpeg');
      expect(
        files['datos']!.contentType.toString(),
        startsWith('application/json'),
      );
      final datos = await utf8.decodeStream(files['datos']!.finalize());
      expect(jsonDecode(datos), {
        'pin': 'Fact#2026x',
        'pinConfirmacion': 'Fact#2026x',
        'aceptaCustodia': true,
      });
    });

    test(
      'el formulario tiene solo datos y cedula, sin rif ni feDeVida',
      () async {
        final form = CertificateRequestRepositoryImpl.applicationForm(
          _application,
        );

        expect(form.fields, isEmpty);
        expect(
          form.files.map((f) => f.key),
          unorderedEquals(['datos', 'cedula']),
        );
        final datos = await utf8.decodeStream(
          form.files.firstWhere((f) => f.key == 'datos').value.finalize(),
        );
        final json = jsonDecode(datos) as Map<String, dynamic>;
        expect(
          json.keys,
          unorderedEquals(['pin', 'pinConfirmacion', 'aceptaCustodia']),
        );
        expect(json, isNot(contains('rif')));
      },
    );

    test(
      'la activacion de una empresa solo acepta la custodia: sin cedula, '
      'clave ni llave',
      () async {
        final form = CertificateRequestRepositoryImpl.companyActivationForm();

        expect(form.files.map((f) => f.key), ['datos']);
        final datos = await utf8.decodeStream(
          form.files.single.value.finalize(),
        );
        expect(jsonDecode(datos), {'aceptaCustodia': true});
      },
    );

    test('un id armado a mano no llega al servidor', () async {
      for (final id in ['', '../certificados', 'a/b', 'x?y=1', 'a' * 65]) {
        final result = await repository.fetch(id);
        expect(result, isA<Error<CertificateAppRequest>>(), reason: id);
        expect(
          (result as Error<CertificateAppRequest>).failure,
          isA<ValidationFailure>(),
        );
      }
      verifyNever(() => dio.get<Map<String, dynamic>>(any()));
    });

    test('el detail en español del core llega como mensaje', () async {
      when(
        () => dio.post<Map<String, dynamic>>(
          _applications,
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        _problem(
          422,
          'PIN_DEBIL',
          'La clave debe tener de 8 a 64 caracteres, con al menos una '
              r'mayúscula, una minúscula, un número y un símbolo (# $ * !). '
              'Solo se admiten letras sin acentos, números y esos símbolos, '
              'sin repeticiones (aaa) ni secuencias (1234, abcd).',
        ),
      );

      final result = await repository.apply(_application);

      final failure = (result as Error<CertificateEnrollment>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(failure.message, startsWith('La clave debe tener de 8 a 64'));
    });

    test('una solicitud que no existe es NotFound', () async {
      when(
        () => dio.get<Map<String, dynamic>>(_path),
      ).thenThrow(_problem(404, 'NO_ENCONTRADO', 'La solicitud no existe.'));

      final result = await repository.fetch(_id);

      final failure = (result as Error<CertificateAppRequest>).failure;
      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'La solicitud no existe.');
    });
  });
}
