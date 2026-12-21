import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/profile/data/password_change_api.dart';
import 'package:seniat/features/profile/data/password_change_repository_impl.dart';

class _MockApi extends Mock implements PasswordChangeApi {}

DioException _status(int statusCode, String message) {
  final request = RequestOptions(path: '/api/user/password');
  return DioException(
    requestOptions: request,
    response: Response(
      requestOptions: request,
      statusCode: statusCode,
      data: {'message': message, 'status': statusCode},
    ),
    type: DioExceptionType.badResponse,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const ChangePasswordRequestDto(
        currentPassword: '',
        newPassword: '',
        confirmation: '',
      ),
    );
  });

  group('ApiPasswordChangeRepository', () {
    late _MockApi api;
    late ApiPasswordChangeRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiPasswordChangeRepository(api);
    });

    test('envia la actual, la nueva y la confirmacion', () async {
      when(() => api.change(any())).thenAnswer((_) async {});

      final result = await repository.change(
        currentPassword: 'Actual_123',
        newPassword: 'Nueva_123',
      );

      expect(result, isA<Success<void>>());
      final sent =
          verify(() => api.change(captureAny())).captured.single
              as ChangePasswordRequestDto;
      expect(sent.toJson(), {
        'currentPassword': 'Actual_123',
        'newPassword': 'Nueva_123',
        'confirmation': 'Nueva_123',
      });
    });

    test('la clave actual incorrecta trae el mensaje del servidor', () async {
      when(() => api.change(any())).thenThrow(
        _status(400, 'Clave incorrecta, verifica e intenta de nuevo.'),
      );

      final result = await repository.change(
        currentPassword: 'x',
        newPassword: 'Nueva_123',
      );

      expect(
        result.failureOrNull,
        isA<ValidationFailure>().having(
          (f) => f.message,
          'message',
          'Clave incorrecta, verifica e intenta de nuevo.',
        ),
      );
    });

    test('demasiados intentos es un RateLimitedFailure', () async {
      when(() => api.change(any())).thenThrow(
        _status(
          429,
          'Ha superado el número de intentos permitidos con su clave actual. '
          'Intenta de nuevo más tarde.',
        ),
      );

      final result = await repository.change(
        currentPassword: 'x',
        newPassword: 'Nueva_123',
      );

      expect(result.failureOrNull, isA<RateLimitedFailure>());
    });
  });

  group('DemoPasswordChangeRepository', () {
    const repository = DemoPasswordChangeRepository(latency: Duration.zero);

    test('acepta la clave de la cuenta demo', () async {
      final result = await repository.change(
        currentPassword: FakeAuthRemoteDataSource.demoPassword,
        newPassword: 'Nueva_123',
      );

      expect(result, isA<Success<void>>());
    });

    test('rechaza otra clave actual', () async {
      final result = await repository.change(
        currentPassword: 'otra',
        newPassword: 'Nueva_123',
      );

      expect(
        result.failureOrNull?.message,
        DemoPasswordChangeRepository.wrongCurrentMessage,
      );
    });
  });

  group('lastChangedAt', () {
    late _MockApi api;
    late ApiPasswordChangeRepository repository;

    setUp(() {
      api = _MockApi();
      repository = ApiPasswordChangeRepository(api);
    });

    test('lee passwordChangedAt en la hora del teléfono', () async {
      when(api.security).thenAnswer(
        (_) async => {'passwordChangedAt': '2026-11-20T14:35:10-04:00'},
      );

      final at = (await repository.lastChangedAt() as Success<DateTime?>).value;

      expect(at, DateTime.utc(2026, 11, 20, 18, 35, 10).toLocal());
    });

    test('null si nunca se cambió', () async {
      when(api.security).thenAnswer((_) async => {'passwordChangedAt': null});

      expect(
        (await repository.lastChangedAt() as Success<DateTime?>).value,
        isNull,
      );
    });

    test('una respuesta que no es objeto es un error de contrato', () async {
      when(api.security).thenAnswer((_) async => <Object>[]);

      expect(
        (await repository.lastChangedAt()).failureOrNull,
        isA<UnknownFailure>(),
      );
    });

    test('el 500 de la base llega como fallo', () async {
      when(api.security).thenThrow(
        _status(500, 'Ha ocurrido un error, por favor inténtelo de nuevo.'),
      );

      expect((await repository.lastChangedAt()).failureOrNull, isNotNull);
    });

    test('la demo no tiene fecha', () async {
      expect(
        (await const DemoPasswordChangeRepository(latency: Duration.zero)
                    .lastChangedAt()
                as Success<DateTime?>)
            .value,
        isNull,
      );
    });
  });
}
