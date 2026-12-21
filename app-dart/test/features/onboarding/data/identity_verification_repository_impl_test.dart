import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/saime_dtos.dart';
import 'package:seniat/features/onboarding/data/identity_verification_remote_data_source.dart';
import 'package:seniat/features/onboarding/data/identity_verification_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';

class MockRemote extends Mock implements IdentityVerificationRemoteDataSource {}

DioException _httpError(
  int statusCode, {
  Map<String, dynamic>? extra,
  Object? data,
}) {
  final options = RequestOptions(
    path: '/api/saime/verifications',
    extra: extra ?? {},
  );
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: statusCode,
      data: data,
    ),
  );
}

void main() {
  late MockRemote remote;
  late IdentityVerificationRepositoryImpl repository;

  final documento = IdentityDocument.fromParts(
    nationality: 'V',
    number: '13615115',
  );

  setUp(() {
    remote = MockRemote();
    repository = IdentityVerificationRepositoryImpl(remote);
  });

  void stubStart(Object error) {
    when(
      () => remote.start(
        identificationCode: any(named: 'identificationCode'),
        identificationSerial: any(named: 'identificationSerial'),
      ),
    ).thenThrow(error);
  }

  group('start', () {
    test('manda el documento normalizado y mapea la transaccion', () async {
      when(
        () => remote.start(
          identificationCode: 'CI',
          identificationSerial: 'V-13615115',
        ),
      ).thenAnswer(
        (_) async => const SaimeTransactionDto(
          code: 'abc-123',
          status: 'Created',
        ),
      );

      final result = await repository.start(documento);

      final verificacion = (result as Success<FaceVerification>).value;
      expect(verificacion.code, 'abc-123');
      expect(verificacion.status, FaceVerificationStatus.created);
    });

    test('un documento invalido no sale a la red', () async {
      // El backend responderia con el 400 por defecto de Spring, cuyo cuerpo no
      // dice que campo fallo. Comprobarlo aca da un mensaje accionable.
      final invalido = IdentityDocument.fromParts(
        nationality: 'V',
        number: '',
      );

      final result = await repository.start(invalido);

      final failure = (result as Error<FaceVerification>).failure;
      expect(failure, isA<ValidationFailure>());
      expect(
        failure.message,
        IdentityVerificationRepositoryImpl.invalidDocumentMessage,
      );
      verifyNever(
        () => remote.start(
          identificationCode: any(named: 'identificationCode'),
          identificationSerial: any(named: 'identificationSerial'),
        ),
      );
    });

    test('un 500 se traduce a "servicio no disponible"', () async {
      // Este servicio no captura su propia excepcion: cualquier fallo de SAIME
      // —respuesta de error, sin conexion, o su token— sale como un 500 de
      // Spring sin nada util en el cuerpo.
      stubStart(_httpError(500));

      final resultado = await repository.start(documento);
      final failure = (resultado as Error<FaceVerification>).failure;

      expect(failure, isA<ServerFailure>());
      expect(
        failure.message,
        IdentityVerificationRepositoryImpl.unavailableMessage,
      );
    });

    test(
      'un 400 por falta de conexion con SAIME no culpa al documento',
      () async {
        // Verificado contra dev el 2026-09-24: con un serial valido, el backend
        // responde 400 cuando no logra hablar con SAIME. No es un problema del
        // documento, y decirselo a la persona la mandaria a corregir algo que
        // estaba bien.
        stubStart(
          _httpError(
            400,
            data: {
              'message': 'Unable to connect to the Saime service.',
              'status': 400,
              'error': 'Bad Request',
            },
          ),
        );

        final resultado = await repository.start(documento);
        final failure = (resultado as Error<FaceVerification>).failure;

        expect(failure, isA<ServerFailure>());
        expect(
          failure.message,
          IdentityVerificationRepositoryImpl.unavailableMessage,
        );
      },
    );

    test('un 400 de validacion del serial si culpa al documento', () async {
      stubStart(
        _httpError(
          400,
          data: {
            'message': r'debe coincidir con "^[A-Z]-\d+$"',
            'status': 400,
            'error': 'Bad Request',
          },
        ),
      );

      final resultado = await repository.start(documento);
      final failure = (resultado as Error<FaceVerification>).failure;

      expect(failure, isA<ValidationFailure>());
      expect(
        failure.message,
        IdentityVerificationRepositoryImpl.invalidDocumentMessage,
      );
    });

    test('un 401 con reloj corrido culpa al reloj, no a la persona', () async {
      // La firma HMAC incluye el instante. Con la hora mal, todas las
      // verificaciones fallan y el servidor no dice por que.
      stubStart(
        _httpError(401, extra: {HmacInterceptor.clockSkewFlag: 420}),
      );

      final resultado = await repository.start(documento);
      final failure = (resultado as Error<FaceVerification>).failure;

      expect(failure, isA<UnauthorizedFailure>());
      expect(
        failure.message,
        IdentityVerificationRepositoryImpl.clockSkewMessage,
      );
    });

    test('un 401 sin desfase no menciona el reloj', () async {
      stubStart(_httpError(401));

      final resultado = await repository.start(documento);
      final failure = (resultado as Error<FaceVerification>).failure;

      expect(
        failure.message,
        IdentityVerificationRepositoryImpl.rejectedSignatureMessage,
      );
    });
  });

  group('status', () {
    test('mapea el desenlace', () async {
      when(() => remote.status('abc-123')).thenAnswer(
        (_) async => const SaimeTransactionDto(
          code: 'abc-123',
          status: 'Closed',
          result: 'Verified',
          attempts: 1,
        ),
      );

      final resultado = await repository.status('abc-123');
      final verificacion = (resultado as Success<FaceVerification>).value;

      expect(verificacion.isApproved, isTrue);
      expect(verificacion.attempts, 1);
    });

    test('un resultado desconocido NO se toma como aprobado', () async {
      // Es una verificacion de identidad: ante la duda, no dejar pasar.
      when(() => remote.status(any())).thenAnswer(
        (_) async => const SaimeTransactionDto(
          code: 'abc-123',
          status: 'Closed',
          result: 'AlgoQueNoConocemos',
        ),
      );

      final resultado = await repository.status('abc-123');
      final verificacion = (resultado as Success<FaceVerification>).value;

      expect(verificacion.result, FaceVerificationResult.unknown);
      expect(verificacion.isApproved, isFalse);
      expect(
        verificacion.rawResult,
        'AlgoQueNoConocemos',
        reason: 'el valor crudo se conserva para poder agregarlo despues',
      );
    });

    test('un cambio de contrato no crashea la app', () async {
      when(() => remote.status(any())).thenThrow(TypeError());

      final result = await repository.status('abc-123');

      expect(
        (result as Error<FaceVerification>).failure,
        isA<UnknownFailure>(),
      );
    });
  });
}
