import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';

import '../../../support/in_memory_secure_storage.dart';

/// Guarda las cabeceras de cada peticion y responde 200 con un JSON vacio.
class _CapturingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('el cliente de facturacion es el autenticado de la app', () async {
    final tokenStore = TokenStore(InMemorySecureStorage());
    await tokenStore.save(
      const AuthTokens(accessToken: 'token-de-sesion'),
    );
    final container = ProviderContainer(
      overrides: [tokenStoreProvider.overrideWithValue(tokenStore)],
    );
    addTearDown(container.dispose);

    final dio = container.read(invoicingDioProvider);
    final adapter = _CapturingAdapter();
    dio.httpClientAdapter = adapter;
    await dio.get<dynamic>('/api/invoicing/module');

    // Sin INVOICING_API_BASE_URL es el mismo cliente que usa el resto.
    expect(identical(dio, container.read(dioProvider)), isTrue);
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer token-de-sesion',
    );
    expect(adapter.requests.single.headers, isNot(contains('X-API-Key')));
  });
}
