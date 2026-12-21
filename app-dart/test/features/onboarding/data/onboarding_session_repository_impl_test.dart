import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/onboarding/data/dtos/onboarding_session_dtos.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_api.dart';
import 'package:seniat/features/onboarding/data/onboarding_session_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

class _MockApi extends Mock implements OnboardingSessionApi {}

DioException _httpError(int statusCode, {Object? body}) {
  final options = RequestOptions(path: '/api/onboarding');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
    ),
  );
}

void main() {
  late _MockApi api;
  late ApiOnboardingSessionRepository repository;
  final document = IdentityDocument.fromParts(
    nationality: 'V',
    number: '17855550',
  );

  setUpAll(() {
    registerFallbackValue(
      const IdentificationRequestDto(
        identificationCode: '',
        identificationSerial: '',
      ),
    );
    registerFallbackValue(
      const ContactRequestDto(sessionToken: '', channel: '', destination: ''),
    );
    registerFallbackValue(
      const ValidateOtpRequestDto(
        sessionToken: '',
        verificationId: '',
        code: '',
      ),
    );
  });

  setUp(() {
    api = _MockApi();
    repository = ApiOnboardingSessionRepository(api);
  });

  group('identify', () {
    test('manda CI + serial sin captcha', () async {
      when(() => api.identify(any())).thenAnswer(
        (_) async => IdentificationResponseDto.fromJson(const {
          'verified': true,
          'taxpayer': null,
        }),
      );

      await repository.identify(document: document);

      verify(
        () => api.identify(
          const IdentificationRequestDto(
            identificationCode: 'CI',
            identificationSerial: 'V-17855550',
          ),
        ),
      ).called(1);
      expect(
        const IdentificationRequestDto(
          identificationCode: 'CI',
          identificationSerial: 'V-17855550',
        ).toJson().containsKey('captchaToken'),
        isFalse,
      );
    });

    test('con bloque taxpayer esta inscrita y trae nombre y RIF', () async {
      when(() => api.identify(any())).thenAnswer(
        (_) async => IdentificationResponseDto.fromJson(const {
          'verified': true,
          'taxpayer': {
            'givenName': 'VICTOR JOSE',
            'surname': 'RIVERO VELASQUEZ',
            'rif': 'V178555509',
          },
        }),
      );

      final result = await repository.identify(document: document);

      final lookup = (result as Success<IdentityLookup>).value;
      expect(lookup.verified, isTrue);
      expect(lookup.isRegistered, isTrue);
      expect(lookup.taxpayer?.givenName, 'VICTOR JOSE');
      expect(lookup.taxpayer?.surname, 'RIVERO VELASQUEZ');
      expect(lookup.taxpayer?.rif, 'V178555509');
    });

    test(
      'en el padron sin verificarse: inscrita aunque taxpayer sea null',
      () async {
        // La respuesta real de dev (2026-11-10): `taxpayer` solo viaja con los
        // dos criterios en `true`, asi que nulo no dice que no este.
        when(() => api.identify(any())).thenAnswer(
          (_) async => IdentificationResponseDto.fromJson(const {
            'registered': true,
            'verified': false,
            'taxpayer': null,
          }),
        );

        final result = await repository.identify(document: document);

        final lookup = (result as Success<IdentityLookup>).value;
        expect(lookup.registered, isTrue);
        expect(lookup.isRegistered, isTrue);
        expect(lookup.verified, isFalse);
        expect(lookup.taxpayer, isNull);
      },
    );

    test(
      'registered false y taxpayer null: verificada y todavia sin RIF',
      () async {
        when(() => api.identify(any())).thenAnswer(
          (_) async => IdentificationResponseDto.fromJson(const {
            'registered': false,
            'verified': true,
            'taxpayer': null,
          }),
        );

        final result = await repository.identify(document: document);

        final lookup = (result as Success<IdentityLookup>).value;
        expect(lookup.verified, isTrue);
        expect(lookup.isRegistered, isFalse);
      },
    );

    test('sin el campo taxpayer tampoco esta inscrita', () async {
      when(() => api.identify(any())).thenAnswer(
        (_) async =>
            IdentificationResponseDto.fromJson(const {'verified': true}),
      );

      final result = await repository.identify(document: document);

      expect((result as Success<IdentityLookup>).value.isRegistered, isFalse);
    });

    test('404 es NotFoundFailure: no paso la verificacion facial', () async {
      when(() => api.identify(any())).thenThrow(_httpError(404));

      final result = await repository.identify(document: document);

      expect(result.failureOrNull, isA<NotFoundFailure>());
    });

    test('429 es RateLimitedFailure', () async {
      when(() => api.identify(any())).thenThrow(_httpError(429));

      final result = await repository.identify(document: document);

      expect(result.failureOrNull, isA<RateLimitedFailure>());
    });
  });

  // La apertura (`POST /api/onboarding/session`) se quito el 2026-11-26; el
  // mapeo de la sesion sigue, lo usa el onboarding juridico.
  group('OnboardingSessionDto.toEntity', () {
    test('mapea token, vencimiento, contactos y paso siguiente', () {
      final session = OnboardingSessionDto.fromJson(const {
        'sessionToken': 'tok-1',
        'expiresAt': '2026-10-17T01:42:10Z',
        'email': {'confirmed': true, 'masked': '****@dominio.com'},
        'phone': {'confirmed': false, 'masked': null},
        'nextStep': 'CONFIRM_PHONE',
      }).toEntity();

      expect(session.token, 'tok-1');
      expect(session.nextStep, OnboardingNextStep.confirmPhone);
      expect(session.email.confirmed, isTrue);
      expect(session.email.masked, '****@dominio.com');
      expect(session.phone.confirmed, isFalse);
      expect(session.expiresAt, DateTime.utc(2026, 10, 17, 1, 42, 10));
    });

    test('un nextStep desconocido no revienta: es unknown', () {
      expect(
        OnboardingSessionDto.fromJson(const {
          'sessionToken': 'tok-1',
          'nextStep': 'ALGO_NUEVO',
        }).toEntity().nextStep,
        OnboardingNextStep.unknown,
      );
    });

    test('una sesion sin token es un fallo de contrato', () {
      expect(
        () => OnboardingSessionDto.fromJson(const {
          'nextStep': 'CONFIRM_EMAIL',
        }).toEntity(),
        throwsFormatException,
      );
    });
  });

  group('requestCode', () {
    test('acepta un verificationId numerico y lo trata como texto', () async {
      when(() => api.requestCode(any())).thenAnswer(
        (_) async => OtpChallengeDto.fromJson(const {
          'verificationId': 4821,
          'channel': 'EMAIL',
          'maskedDestination': '****@dominio.com',
          'expiresAt': '2026-10-16T13:47:10Z',
          'attemptsLeft': 3,
        }),
      );

      final result = await repository.requestCode(
        sessionToken: 'tok-1',
        channel: VerificationChannel.email,
        destination: 'juan@dominio.com',
      );

      final challenge = (result as Success<OtpChallenge>).value;
      expect(challenge.verificationId, '4821');
      expect(challenge.channel, VerificationChannel.email);
      expect(challenge.maskedDestination, '****@dominio.com');
      expect(challenge.expiresAt, DateTime.utc(2026, 10, 16, 13, 47, 10));
      verify(
        () => api.requestCode(
          const ContactRequestDto(
            sessionToken: 'tok-1',
            channel: 'EMAIL',
            destination: 'juan@dominio.com',
          ),
        ),
      ).called(1);
    });

    test('el SMS viaja como canal SMS', () async {
      when(() => api.requestCode(any())).thenAnswer(
        (_) async => OtpChallengeDto.fromJson(const {
          'verificationId': '7',
          'maskedDestination': '*********567',
        }),
      );

      await repository.requestCode(
        sessionToken: 'tok-1',
        channel: VerificationChannel.sms,
        destination: '04141234567',
      );

      verify(
        () => api.requestCode(
          const ContactRequestDto(
            sessionToken: 'tok-1',
            channel: 'SMS',
            destination: '04141234567',
          ),
        ),
      ).called(1);
    });

    test('la sesion vencida se marca en fieldErrors', () async {
      when(() => api.requestCode(any())).thenThrow(
        _httpError(
          400,
          body: {
            'message':
                'La inscripción no es válida o ya venció. Comience de nuevo.',
          },
        ),
      );

      final result = await repository.requestCode(
        sessionToken: 'viejo',
        channel: VerificationChannel.sms,
        destination: '04141234567',
      );

      expect(isExpiredSession(result.failureOrNull!), isTrue);
    });

    test('otro 400 no se confunde con la sesion vencida', () async {
      when(() => api.requestCode(any())).thenThrow(
        _httpError(
          400,
          body: {'message': 'Confirme primero su correo electrónico'},
        ),
      );

      final result = await repository.requestCode(
        sessionToken: 'tok-1',
        channel: VerificationChannel.sms,
        destination: '04141234567',
      );

      expect(isExpiredSession(result.failureOrNull!), isFalse);
      expect(
        result.failureOrNull!.message,
        'Confirme primero su correo electrónico',
      );
    });
  });

  group('availability', () {
    test('mapea cada reason', () async {
      for (final (raw, reason) in [
        ('INVALID_FORMAT', ContactUnavailableReason.invalidFormat),
        ('DISPOSABLE_DOMAIN', ContactUnavailableReason.disposableDomain),
        ('ALREADY_LINKED', ContactUnavailableReason.alreadyLinked),
        ('OTRO', ContactUnavailableReason.unknown),
      ]) {
        when(() => api.availability(any())).thenAnswer(
          (_) async => ContactAvailabilityDto.fromJson({
            'available': false,
            'reason': raw,
          }),
        );

        final result = await repository.availability(
          sessionToken: 't',
          channel: VerificationChannel.email,
          destination: 'x@y.com',
        );

        expect(
          (result as Success<ContactAvailability>).value.reason,
          reason,
          reason: raw,
        );
      }
    });

    test('disponible no trae reason', () async {
      when(() => api.availability(any())).thenAnswer(
        (_) async => ContactAvailabilityDto.fromJson(const {
          'available': true,
          'reason': null,
        }),
      );

      final result = await repository.availability(
        sessionToken: 't',
        channel: VerificationChannel.email,
        destination: 'x@y.com',
      );

      expect(
        (result as Success<ContactAvailability>).value.isAvailable,
        isTrue,
      );
    });
  });

  group('validateCode', () {
    test('devuelve el paso siguiente', () async {
      when(() => api.validateCode(any())).thenAnswer(
        (_) async => OtpValidationDto.fromJson(const {
          'confirmed': true,
          'nextStep': 'READY_TO_REGISTER',
        }),
      );

      final result = await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '482913',
      );

      expect(
        (result as Success<OnboardingNextStep>).value,
        OnboardingNextStep.readyToRegister,
      );
      verify(
        () => api.validateCode(
          const ValidateOtpRequestDto(
            sessionToken: 't',
            verificationId: '4821',
            code: '482913',
          ),
        ),
      ).called(1);
    });

    test('codigo incorrecto llega con el mensaje del servicio', () async {
      when(() => api.validateCode(any())).thenThrow(
        _httpError(400, body: {'message': 'El código es incorrecto.'}),
      );

      final result = await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '000000',
      );

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(result.failureOrNull!.message, 'El código es incorrecto.');
      expect(isExpiredSession(result.failureOrNull!), isFalse);
    });

    test('con intentos por delante dice cuantos quedan', () async {
      when(() => api.validateCode(any())).thenThrow(
        _httpError(
          400,
          body: {
            'message': 'El código es incorrecto.',
            'code': 'OTP_INVALID',
            'remainingAttempts': 2,
          },
        ),
      );

      final failure = (await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '000000',
      )).failureOrNull!;

      expect(failure.message, ContactOtp.wrongCodeMessage(2));
      expect(ContactOtp.canRetry(failure), isTrue);
    });

    test('el 503 del contador tiene su texto', () async {
      when(() => api.validateCode(any())).thenThrow(
        _httpError(
          503,
          body: {
            'message': 'El servicio de verificación no está disponible.',
            'code': 'OTP_ATTEMPTS_UNAVAILABLE',
          },
        ),
      );

      final failure = (await repository.validateCode(
        sessionToken: 't',
        verificationId: '4821',
        code: '123456',
      )).failureOrNull!;

      expect(failure, isA<ServerFailure>());
      expect(failure.message, ContactOtp.unavailableMessage);
    });
  });
}
