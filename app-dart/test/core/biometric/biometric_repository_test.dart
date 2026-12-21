import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_api.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_repository.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/session/auth_tokens.dart';

/// Responde siempre [status] con [body] y guarda el ultimo request.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, this.body);

  final int status;
  final Object? body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ApiBiometricRepository, _StubAdapter) _answering(int status, Object? body) {
  final adapter = _StubAdapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  return (ApiBiometricRepository(BiometricApi(dio)), adapter);
}

const Map<String, Object?> _credentialJson = {
  'credentialId': 'rG3f0qVj1o2cX8mJ6K9tY4wQ7eL5nB0aD2sF8hU1iZk',
  'deviceName': 'Pixel 8',
  'status': 'ACTIVE',
  'createdAt': '2026-11-23T14:00:00.412871Z',
  'lastUsedAt': null,
};

Map<String, Object?> _error(int status, String code) => {
  'message': 'Mensaje del backend',
  'status': status,
  'error': 'x',
  'code': code,
};

void main() {
  test('register mapea el 201 a BiometricCredential', () async {
    final (repository, adapter) = _answering(201, _credentialJson);

    final result = await repository.register(
      publicKey: 'MFkw',
      deviceName: 'Android',
      password: 'Clave1*',
    );

    final credential = (result as Success<BiometricCredential>).value;
    expect(credential.id, 'rG3f0qVj1o2cX8mJ6K9tY4wQ7eL5nB0aD2sF8hU1iZk');
    expect(credential.deviceName, 'Pixel 8');
    expect(credential.blocked, isFalse);
    expect(
      credential.createdAt,
      DateTime.utc(2026, 11, 23, 14, 0, 0, 412, 871),
    );
    expect(credential.lastUsedAt, isNull);
    final request = adapter.lastRequest!;
    expect(request.method, 'POST');
    expect(request.path, '/api/auth/biometric/credentials');
    expect(request.data, {
      'publicKey': 'MFkw',
      'deviceName': 'Android',
      'password': 'Clave1*',
    });
  });

  test('BLOCKED se mapea a blocked: true', () async {
    final (repository, _) = _answering(200, [
      {..._credentialJson, 'status': 'BLOCKED'},
    ]);

    final result = await repository.credentials();

    final list = (result as Success<List<BiometricCredential>>).value;
    expect(list.single.blocked, isTrue);
  });

  test('challenge pide el reto de la credencial', () async {
    final (repository, adapter) = _answering(200, {
      'challengeId': 'ch-1',
      'nonce': 'n-1',
      'expiresAt': '2026-11-23T14:01:00.412871Z',
    });

    final result = await repository.challenge('cred-1');

    final challenge = (result as Success<BiometricChallenge>).value;
    expect(challenge.id, 'ch-1');
    expect(challenge.nonce, 'n-1');
    expect(adapter.lastRequest!.data, {'credentialId': 'cred-1'});
  });

  test('signIn devuelve AuthTokens con el token', () async {
    final (repository, adapter) = _answering(200, {'token': 'jwt-1'});

    final result = await repository.signIn(
      credentialId: 'cred-1',
      challengeId: 'ch-1',
      signature: 'MEUC',
    );

    expect((result as Success<AuthTokens>).value.accessToken, 'jwt-1');
    expect(adapter.lastRequest!.path, '/api/auth/biometric/signin');
    expect(adapter.lastRequest!.data, {
      'credentialId': 'cred-1',
      'challengeId': 'ch-1',
      'signature': 'MEUC',
    });
  });

  test(
    'challenge y signin salen sin token (un 401 no tumba la sesion)',
    () async {
      final (repository, adapter) = _answering(200, {'token': 'jwt-1'});

      await repository.signIn(
        credentialId: 'c',
        challengeId: 'h',
        signature: 's',
      );
      expect(adapter.lastRequest!.extra[AuthInterceptor.skipAuthFlag], isTrue);

      final (challengeRepository, challengeAdapter) = _answering(200, {
        'challengeId': 'h',
        'nonce': 'n',
        'expiresAt': '2026-11-23T14:01:00Z',
      });
      await challengeRepository.challenge('c');
      expect(
        challengeAdapter.lastRequest!.extra[AuthInterceptor.skipAuthFlag],
        isTrue,
      );
    },
  );

  test('USER_INCORRECT_PASSWORD llega como Failure con ese code', () async {
    final (repository, _) = _answering(
      400,
      _error(400, BiometricErrors.wrongPassword),
    );

    final result = await repository.register(
      publicKey: 'k',
      deviceName: 'd',
      password: 'p',
    );

    final failure = (result as Error<BiometricCredential>).failure;
    expect(failure.code, BiometricErrors.wrongPassword);
    expect(failure.message, 'Mensaje del backend');
  });

  test(
    'BIOMETRIC_SIGNIN_DENIED llega como UnauthorizedFailure con ese code',
    () async {
      final (repository, _) = _answering(
        401,
        _error(401, BiometricErrors.signinDenied),
      );

      final result = await repository.signIn(
        credentialId: 'c',
        challengeId: 'h',
        signature: 's',
      );

      final failure = (result as Error<AuthTokens>).failure;
      expect(failure, isA<UnauthorizedFailure>());
      expect(failure.code, BiometricErrors.signinDenied);
    },
  );

  test('revoke 204 es Success y borra la credencial pedida', () async {
    final (repository, adapter) = _answering(204, null);

    final result = await repository.revoke('cred-1');

    expect(result, isA<Success<void>>());
    expect(adapter.lastRequest!.method, 'DELETE');
    expect(
      adapter.lastRequest!.path,
      '/api/auth/biometric/credentials/cred-1',
    );
    expect(
      adapter.lastRequest!.extra[AuthInterceptor.skipAuthFlag],
      isNot(true),
    );
  });

  test('revoke con bearer manda ese token con skipAuthFlag', () async {
    final (repository, adapter) = _answering(204, null);

    final result = await repository.revoke('cred-1', bearer: 'tok-login');

    expect(result, isA<Success<void>>());
    expect(adapter.lastRequest!.method, 'DELETE');
    expect(
      adapter.lastRequest!.path,
      '/api/auth/biometric/credentials/cred-1',
    );
    expect(adapter.lastRequest!.headers['Authorization'], 'Bearer tok-login');
    expect(adapter.lastRequest!.extra[AuthInterceptor.skipAuthFlag], isTrue);
  });

  test('una respuesta sin el formato esperado es UnknownFailure', () async {
    final (repository, _) = _answering(200, {'otro': 1});

    final result = await repository.challenge('c');

    expect(
      (result as Error<BiometricChallenge>).failure,
      isA<UnknownFailure>(),
    );
  });

  group('FakeBiometricRepository', () {
    test('registra y entra con la credencial registrada', () async {
      final fake = FakeBiometricRepository(latency: Duration.zero);

      final credential = (await fake.register(
        publicKey: 'k',
        deviceName: 'Android',
        password: 'p',
      ) as Success<BiometricCredential>).value;
      final challenge = (await fake.challenge(
        credential.id,
      ) as Success<BiometricChallenge>).value;
      final signin = await fake.signIn(
        credentialId: credential.id,
        challengeId: challenge.id,
        signature: 's',
      );

      expect(signin, isA<Success<AuthTokens>>());
      expect(
        (await fake.credentials() as Success<List<BiometricCredential>>)
            .value
            .single
            .id,
        credential.id,
      );
    });

    test('una credencial desconocida da BIOMETRIC_SIGNIN_DENIED', () async {
      final fake = FakeBiometricRepository(latency: Duration.zero);

      final signin = await fake.signIn(
        credentialId: 'otra',
        challengeId: 'h',
        signature: 's',
      );

      expect(
        (signin as Error<AuthTokens>).failure.code,
        BiometricErrors.signinDenied,
      );
    });
  });
}
