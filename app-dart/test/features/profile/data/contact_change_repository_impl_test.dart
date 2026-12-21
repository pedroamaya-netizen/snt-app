import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/profile/data/contact_change_api.dart';
import 'package:seniat/features/profile/data/contact_change_dtos.dart';
import 'package:seniat/features/profile/data/contact_change_repository_impl.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';

class _MockApi extends Mock implements ContactChangeApi {}

DioException _status(int statusCode, [Object? data]) {
  final request = RequestOptions(path: '/api/user/contact-change/email');
  return DioException(
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: statusCode,
      data: data,
    ),
    type: DioExceptionType.badResponse,
  );
}

Map<String, dynamic> _error(int status, String message) => {
  'message': message,
  'status': status,
  'error': 'x',
  'timestamp': '2026-11-11T10:15:30.123456789',
};

void main() {
  setUpAll(() {
    registerFallbackValue(
      const ContactChangeOtpRequestDto(channel: '', destination: ''),
    );
    registerFallbackValue(
      const ChangeEmailRequestDto(email: '', verificationId: '', code: ''),
    );
    registerFallbackValue(const ChangePhoneRequestDto(phone: ''));
  });

  late _MockApi api;
  late ApiContactChangeRepository repository;

  setUp(() {
    api = _MockApi();
    repository = ApiContactChangeRepository(api);
  });

  group('requestCode', () {
    test('pide el codigo por EMAIL y lee el envio', () async {
      when(() => api.requestOtp(any())).thenAnswer(
        (_) async => ContactChangeOtpResponseDto.fromJson(const {
          'result': 'SENT',
          'verificationId': '3401',
          'channel': 'EMAIL',
          'maskedDestination': '***********@example.com',
          'expiresAt': '2026-11-06T10:20:30.123456789Z',
          'attemptsLeft': 3,
        }),
      );

      final reply = await repository.requestCode(ContactKind.email, 'a@b.com');

      final sent =
          verify(() => api.requestOtp(captureAny())).captured.single
              as ContactChangeOtpRequestDto;
      expect(sent.toJson(), {'channel': 'EMAIL', 'destination': 'a@b.com'});
      final value = (reply as ContactChangeOk<ContactCodeRequest>).value;
      final code = value as ContactCodeSent;
      expect(code.verificationId, '3401');
      expect(code.maskedDestination, '***********@example.com');
      expect(code.expiresAt, DateTime.parse('2026-11-06T10:20:30.123456789Z'));
    });

    test('pide el codigo por SMS y reconoce UNCHANGED', () async {
      when(() => api.requestOtp(any())).thenAnswer(
        (_) async =>
            ContactChangeOtpResponseDto.fromJson(const {'result': 'UNCHANGED'}),
      );

      final reply = await repository.requestCode(
        ContactKind.phone,
        '04141234567',
      );

      final sent =
          verify(() => api.requestOtp(captureAny())).captured.single
              as ContactChangeOtpRequestDto;
      expect(sent.toJson(), {'channel': 'SMS', 'destination': '04141234567'});
      expect(
        (reply as ContactChangeOk<ContactCodeRequest>).value,
        isA<ContactUnchanged>(),
      );
    });

    test('un 503 con texto sale como rechazo con ese texto', () async {
      const message =
          'El envío de códigos no está disponible por ahora. Dirígete al canal '
          'asistido.';
      when(
        () => api.requestOtp(any()),
      ).thenThrow(_status(503, _error(503, message)));

      final reply = await repository.requestCode(ContactKind.email, 'a@b.com');

      final rejected = reply as ContactChangeRejected<ContactCodeRequest>;
      expect(rejected.reason, ContactChangeRejection.retrySave);
      expect(rejected.message, message);
    });

    test('un contrato cambiado sale como fallo y no lanza', () async {
      when(() => api.requestOtp(any())).thenThrow(TypeError());

      final reply = await repository.requestCode(ContactKind.email, 'a@b.com');

      expect(
        (reply as ContactChangeFailed<ContactCodeRequest>).failure,
        isA<UnknownFailure>(),
      );
    });
  });

  group('save', () {
    test('el correo va a changeEmail con id y codigo', () async {
      when(() => api.changeEmail(any())).thenAnswer((_) async {});

      final reply = await repository.save(
        ContactKind.email,
        'a@b.com',
        verificationId: '3401',
        code: '123456',
      );

      expect(reply, isA<ContactChangeOk<void>>());
      final sent =
          verify(() => api.changeEmail(captureAny())).captured.single
              as ChangeEmailRequestDto;
      expect(sent.toJson(), {
        'email': 'a@b.com',
        'verificationId': '3401',
        'code': '123456',
      });
    });

    test('el telefono va a changePrimaryPhone con id y codigo', () async {
      when(() => api.changePrimaryPhone(any())).thenAnswer((_) async {});

      await repository.save(
        ContactKind.phone,
        '04141234567',
        verificationId: '3402',
        code: '654321',
      );

      final sent =
          verify(() => api.changePrimaryPhone(captureAny())).captured.single
              as ChangePhoneRequestDto;
      expect(sent.toJson(), {
        'phone': '04141234567',
        'verificationId': '3402',
        'code': '654321',
      });
    });

    test('el secundario va a changeSecondaryPhone, no al principal', () async {
      when(() => api.changeSecondaryPhone(any())).thenAnswer((_) async {});

      await repository.save(
        ContactKind.secondaryPhone,
        '04241234567',
        verificationId: '3403',
        code: '111111',
      );

      final sent =
          verify(() => api.changeSecondaryPhone(captureAny())).captured.single
              as ChangePhoneRequestDto;
      expect(sent.toJson(), {
        'phone': '04241234567',
        'verificationId': '3403',
        'code': '111111',
      });
      verifyNever(() => api.changePrimaryPhone(any()));
    });

    test('el secundario pide el codigo por SMS', () async {
      when(() => api.requestOtp(any())).thenAnswer(
        (_) async =>
            ContactChangeOtpResponseDto.fromJson(const {'result': 'UNCHANGED'}),
      );

      await repository.requestCode(ContactKind.secondaryPhone, '04241234567');

      final sent =
          verify(() => api.requestOtp(captureAny())).captured.single
              as ContactChangeOtpRequestDto;
      expect(sent.toJson(), {'channel': 'SMS', 'destination': '04241234567'});
    });

    test('el telefono sin codigo no manda esas claves', () async {
      when(() => api.changePrimaryPhone(any())).thenAnswer((_) async {});

      await repository.save(ContactKind.phone, '04141234567');

      final sent =
          verify(() => api.changePrimaryPhone(captureAny())).captured.single
              as ChangePhoneRequestDto;
      expect(sent.toJson(), {'phone': '04141234567'});
    });

    test('el 409 de la ventana es stop con el texto de la fecha', () async {
      const message =
          'Ya actualizó sus datos recientemente. Podrá modificarlos nuevamente '
          'a partir del 13/11/2026 a las 10:15.';
      when(
        () => api.changeEmail(any()),
      ).thenThrow(_status(409, _error(409, message)));

      final reply = await repository.save(
        ContactKind.email,
        'a@b.com',
        verificationId: '1',
        code: '123456',
      );

      final rejected = reply as ContactChangeRejected<void>;
      expect(rejected.reason, ContactChangeRejection.stop);
      expect(rejected.message, message);
    });

    test('un 500 con texto se ve con su texto, no el generico', () async {
      const message =
          'No se pudieron guardar sus datos de contacto. Intente nuevamente.';
      when(
        () => api.changeEmail(any()),
      ).thenThrow(_status(500, _error(500, message)));

      final reply = await repository.save(
        ContactKind.email,
        'a@b.com',
        verificationId: '1',
        code: '123456',
      );

      expect((reply as ContactChangeRejected<void>).message, message);
    });

    test('un 503 sin cuerpo sale como ServerFailure', () async {
      when(() => api.changeEmail(any())).thenThrow(_status(503));

      final reply = await repository.save(
        ContactKind.email,
        'a@b.com',
        verificationId: '1',
        code: '123456',
      );

      expect(
        (reply as ContactChangeFailed<void>).failure,
        isA<ServerFailure>(),
      );
    });
  });

  group('contact', () {
    test('lee correo y los dos telefonos', () async {
      when(() => api.contact()).thenAnswer(
        (_) async => AccountContactDto.fromJson(const {
          'email': 'a@b.com',
          'primaryPhone': '+584140516499',
          'secondaryPhone': '+584241234567',
        }),
      );

      final result = await repository.contact();

      final contact = (result as Success<AccountContact>).value;
      expect(contact.email, 'a@b.com');
      expect(contact.primaryPhone, '+584140516499');
      expect(contact.secondaryPhone, '+584241234567');
    });

    test('un error sale como Error', () async {
      when(() => api.contact()).thenThrow(_status(503));

      expect(await repository.contact(), isA<Error<AccountContact>>());
    });
  });

  group('availability', () {
    test('lee la ventana de cada dato', () async {
      when(api.availability).thenAnswer(
        (_) async => ContactChangeAvailabilityDto.fromJson(const {
          'email': {'editable': true},
          'primaryPhone': {
            'editable': false,
            'retryAvailableAt': '2026-11-15T12:12:00-04:00',
          },
          'secondaryPhone': {
            'editable': false,
            'retryAvailableAt': '2026-11-16T08:00:00-04:00',
          },
        }),
      );

      final result = await repository.availability();

      final value = (result as Success<ContactChangeAvailability>).value;
      expect(value.retryAt(ContactKind.email), isNull);
      expect(
        value.retryAt(ContactKind.phone),
        DateTime.parse('2026-11-15T16:12:00Z'),
      );
      expect(
        value.retryAt(ContactKind.secondaryPhone),
        DateTime.parse('2026-11-16T12:00:00Z'),
      );
    });

    test('un dato cerrado sin fecha legible se da por abierto', () async {
      when(api.availability).thenAnswer(
        (_) async => ContactChangeAvailabilityDto.fromJson(const {
          'email': {'editable': false},
          'primaryPhone': {'editable': false, 'retryAvailableAt': 'ayer'},
          'secondaryPhone': null,
        }),
      );

      final value =
          (await repository.availability())
              as Success<ContactChangeAvailability>;

      expect(value.value.retryAt(ContactKind.email), isNull);
      expect(value.value.retryAt(ContactKind.phone), isNull);
    });

    test('el 403 de una sesion de empresa es un fallo', () async {
      when(api.availability).thenThrow(
        _status(403, {
          ..._error(
            403,
            'Su tipo de cuenta no puede cambiar los datos de contacto.',
          ),
          'code': 'CONTACT_CHANGE_FORBIDDEN_ROLE',
        }),
      );

      expect(
        await repository.availability(),
        isA<Error<ContactChangeAvailability>>(),
      );
    });
  });

  group('caracasDateTime', () {
    test('escribe la hora de Caracas sin importar la zona', () {
      expect(
        caracasDateTime(DateTime.parse('2026-11-15T16:12:00Z')),
        '15/11/2026 a las 12:12',
      );
    });

    test('redondea los segundos hacia arriba, como el servidor', () {
      expect(
        caracasDateTime(DateTime.parse('2026-11-15T12:12:01-04:00')),
        '15/11/2026 a las 12:13',
      );
    });

    test('pasa de dia cuando hace falta', () {
      expect(
        caracasDateTime(DateTime.parse('2026-11-16T03:59:30Z')),
        '16/11/2026 a las 00:00',
      );
    });
  });
}
