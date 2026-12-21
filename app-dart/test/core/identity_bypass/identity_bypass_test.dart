import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/network/auth_interceptor.dart';

/// Responde siempre [status] con [body] y guarda el ultimo request.
class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status, this.body);

  final int status;
  final Map<String, Object?> body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

(ApiIdentityBypass, _StubAdapter) _bypassAnswering(
  int status,
  Map<String, Object?> body,
) {
  final adapter = _StubAdapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  return (ApiIdentityBypass(dio), adapter);
}

void main() {
  test('en flutter test la constante vale true: el atajo es de dev', () {
    // Sin dart-define, FLAVOR cae en dev y no hay flavor nativo. Si esto
    // cambia, los tests del boton dejan de ejercitar la rama real.
    expect(AppConfig.identityBypassIncluded, isTrue);
  });

  group('ApiIdentityBypass.forceVerified', () {
    test('manda la cedula al endpoint publico y lee changed', () async {
      final (bypass, adapter) = _bypassAnswering(200, {
        'identificationSerial': 'V-12345678',
        'status': 'IDENTITY_VERIFIED',
        'changed': true,
      });

      final result = await bypass.forceVerified('V-12345678');

      expect((result as Success<bool>).value, isTrue);
      final request = adapter.lastRequest!;
      expect(request.method, 'POST');
      expect(request.path, '/api/test-support/force-identity-verified');
      expect(request.data, {'nationalId': 'V-12345678'});
      expect(request.extra[AuthInterceptor.skipAuthFlag], isTrue);
    });

    test('ya verificada es un Success con false', () async {
      final (bypass, _) = _bypassAnswering(200, {
        'identificationSerial': 'V-12345678',
        'status': 'IDENTITY_VERIFIED',
        'changed': false,
      });

      final result = await bypass.forceVerified('V-12345678');

      expect((result as Success<bool>).value, isFalse);
    });

    test('sin inscripcion abierta devuelve el mensaje del servidor', () async {
      final (bypass, _) = _bypassAnswering(404, {
        'message': 'No existe una inscripción en proceso para esa cédula.',
        'status': 404,
      });

      final result = await bypass.forceVerified('V-1');

      final failure = (result as Error<bool>).failure;
      expect(failure, isA<NotFoundFailure>());
      expect(
        failure.message,
        'No existe una inscripción en proceso para esa cédula.',
      );
    });

    test('sesion vencida (409) tambien llega con su mensaje', () async {
      const message =
          'La sesión de inscripción de esta cédula ya no está vigente. '
          'Inicie el proceso de nuevo.';
      final (bypass, _) = _bypassAnswering(409, {
        'message': message,
        'status': 409,
      });

      final result = await bypass.forceVerified('V-12345678');

      expect((result as Error<bool>).failure.message, message);
    });
  });

  group('ApiIdentityBypass.forceRecoveryVerified', () {
    test('manda el token de la recuperacion y lee changed', () async {
      final (bypass, adapter) = _bypassAnswering(200, {
        'status': 'IDENTITY_VERIFIED',
        'nextStep': 'CONFIRM_EMAIL',
        'changed': true,
      });

      final result = await bypass.forceRecoveryVerified('tok-1');

      expect((result as Success<bool>).value, isTrue);
      final request = adapter.lastRequest!;
      expect(request.method, 'POST');
      expect(
        request.path,
        '/api/test-support/force-recovery-identity-verified',
      );
      expect(request.data, {'sessionToken': 'tok-1'});
      expect(request.extra[AuthInterceptor.skipAuthFlag], isTrue);
    });

    test('una sesion vencida llega con su mensaje', () async {
      const message =
          'La recuperación no es válida o ya venció. Comience de nuevo.';
      final (bypass, _) = _bypassAnswering(400, {
        'message': message,
        'status': 400,
        'code': 'IDENTITY_RECOVERY_SESSION_INVALID',
      });

      final result = await bypass.forceRecoveryVerified('tok-1');

      expect((result as Error<bool>).failure.message, message);
    });
  });

  test('FakeIdentityBypass aprueba sin red', () async {
    const bypass = FakeIdentityBypass();

    expect((await bypass.forceVerified('V-1')).valueOrNull, isTrue);
    expect((await bypass.forceRecoveryVerified('tok')).valueOrNull, isTrue);
  });
}
