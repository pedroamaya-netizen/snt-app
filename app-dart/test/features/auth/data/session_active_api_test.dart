import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_identity_service.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/auth/data/auth_api.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';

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

/// Devuelve siempre [identity].
class _FixedDevice implements DeviceIdentityService {
  const _FixedDevice(this.identity);

  final DeviceIdentity? identity;

  @override
  Future<DeviceIdentity?> current() async => identity;
}

(ApiAuthRemoteDataSource, _StubAdapter) _remoteAnswering(
  int status,
  Map<String, Object?> body, {
  DeviceIdentityService? device,
}) {
  final adapter = _StubAdapter(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
    ..httpClientAdapter = adapter;
  return (ApiAuthRemoteDataSource(AuthApi(dio), device: device), adapter);
}

/// El cuerpo JSON que salio en [request].
Map<String, Object?> _bodyOf(RequestOptions request) =>
    jsonDecode(jsonEncode(request.data)) as Map<String, Object?>;

void main() {
  group('ApiAuthRemoteDataSource.signIn con dispositivo', () {
    test('declara el teléfono en el cuerpo', () async {
      final (remote, adapter) = _remoteAnswering(
        200,
        {'token': 'jwt'},
        device: const _FixedDevice(
          DeviceIdentity(
            name: 'Pixel 8',
            os: 'Android 15',
            appVersion: '0.22.0',
          ),
        ),
      );

      await remote.signIn(username: 'msalas', password: 'Clave123*');

      expect(_bodyOf(adapter.lastRequest!)['device'], {
        'name': 'Pixel 8',
        'os': 'Android 15',
        'appVersion': '0.22.0',
      });
    });

    test('sin versión, appVersion no viaja', () async {
      final (remote, adapter) = _remoteAnswering(
        200,
        {'token': 'jwt'},
        device: const _FixedDevice(
          DeviceIdentity(name: 'iPhone 16', os: 'iOS 18'),
        ),
      );

      await remote.signIn(username: 'msalas', password: 'Clave123*');

      expect(_bodyOf(adapter.lastRequest!)['device'], {
        'name': 'iPhone 16',
        'os': 'iOS 18',
      });
    });

    test('sin identidad el signin sale sin device', () async {
      final (remote, adapter) = _remoteAnswering(
        200,
        {'token': 'jwt'},
        device: const _FixedDevice(null),
      );

      await remote.signIn(username: 'msalas', password: 'Clave123*');

      expect(_bodyOf(adapter.lastRequest!).containsKey('device'), isFalse);
    });
  });

  group('ApiAuthRemoteDataSource.sessionActive', () {
    test('pregunta por el usuario en el canal de la app', () async {
      final (remote, adapter) = _remoteAnswering(200, {'active': true});

      final response = await remote.sessionActive('MSalas1985');

      expect(response.active, isTrue);
      final request = adapter.lastRequest!;
      expect(request.method, 'GET');
      expect(request.path, '/api/auth/session/active');
      // Con sus mayusculas: el backend compara exacto, igual que signin.
      expect(request.queryParameters, {
        'user': 'MSalas1985',
        'channel': 'MOBILE',
      });
    });

    test('sale sin token y sin reintentos', () async {
      final (remote, adapter) = _remoteAnswering(200, {'active': false});

      await remote.sessionActive('msalas1985');

      final extra = adapter.lastRequest!.extra;
      expect(extra[AuthInterceptor.skipAuthFlag], isTrue);
      expect(extra[RetryInterceptor.noRetryFlag], isTrue);
    });
  });

  test('el DTO lee active', () {
    expect(
      SessionActiveResponseDto.fromJson(const {'active': true}).active,
      isTrue,
    );
    expect(
      SessionActiveResponseDto.fromJson(const {'active': false}).active,
      isFalse,
    );
  });

  test('el fake nunca avisa de una sesion abierta', () async {
    final fake = FakeAuthRemoteDataSource(latency: Duration.zero);

    final response = await fake.sessionActive(
      FakeAuthRemoteDataSource.demoUsername,
    );

    expect(response.active, isFalse);
  });
}
