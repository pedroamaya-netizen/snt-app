import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/taxpayer/taxpayer_api.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';

import '../../support/in_memory_secure_storage.dart';
import '../../support/taxpayer_fixtures.dart';

class _MockApi extends Mock implements TaxpayerApi {}

void main() {
  late _MockApi api;
  late SessionController session;
  late ApiTaxpayerProfileSource source;

  final dto = TaxpayerProfileDto.fromJson(naturalProfileJson);

  setUp(() async {
    api = _MockApi();
    session = SessionController(TokenStore(InMemorySecureStorage()));
    await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
    source = ApiTaxpayerProfileSource(api, session);
    addTearDown(source.dispose);
  });

  DioException serverError() {
    final options = RequestOptions(path: '/api/taxpayers/profile/me');
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(requestOptions: options, statusCode: 500),
    );
  }

  test('dos consumidores simultaneos comparten una sola request', () async {
    final completer = Completer<TaxpayerProfileDto>();
    when(api.profileMe).thenAnswer((_) => completer.future);

    final first = source.me();
    final second = source.me();
    completer.complete(dto);

    expect((await first as Success).value, dto);
    expect((await second as Success).value, dto);
    verify(api.profileMe).called(1);
  });

  test('un exito queda cacheado', () async {
    when(api.profileMe).thenAnswer((_) async => dto);

    await source.me();
    await source.me();

    verify(api.profileMe).called(1);
  });

  test('un error no se cachea: el reintento vuelve a pedir', () async {
    var calls = 0;
    when(api.profileMe).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw serverError();
      return dto;
    });

    final failed = await source.me();
    final retried = await source.me();

    expect(failed, isA<Error<TaxpayerProfileDto>>());
    expect((failed as Error).failure, isA<ServerFailure>());
    expect(retried, isA<Success<TaxpayerProfileDto>>());
    verify(api.profileMe).called(2);
  });

  test('cerrar sesion limpia la cache', () async {
    // Sin esto, entrar con otra cuenta en el mismo proceso mostraria el
    // perfil de la anterior.
    when(api.profileMe).thenAnswer((_) async => dto);
    await source.me();

    await session.logout();
    await session.onAuthenticated(const AuthTokens(accessToken: 'otro'));
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('un cambio de identidad vacia la cache', () async {
    // Un switch deja la sesion autenticada pero con otra persona: sin mirar
    // la epoca, la empresa veria el perfil del padron de quien cambio.
    when(api.profileMe).thenAnswer((_) async => dto);

    await source.me();
    await session.switchIdentity(const AuthTokens(accessToken: 'empresa'));
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('invalidar obliga a volver a pedir el perfil', () async {
    // Despues de escribir el domicilio, el telefono o el correo, el perfil
    // cacheado ya no es el del padron.
    when(api.profileMe).thenAnswer((_) async => dto);
    await source.me();

    source.invalidate();
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('una respuesta vieja no repuebla la cache tras el logout', () async {
    final slow = Completer<TaxpayerProfileDto>();
    when(api.profileMe).thenAnswer((_) => slow.future);

    final pending = source.me();
    await session.logout();
    slow.complete(dto);
    await pending;

    when(api.profileMe).thenAnswer((_) async => dto);
    await source.me();

    verify(api.profileMe).called(2);
  });

  test('un cuerpo que no encaja es un UnknownFailure, no un crash', () async {
    when(api.profileMe).thenThrow(TypeError());

    final result = await source.me();

    expect((result as Error).failure, isA<UnknownFailure>());
  });

  test('el fake devuelve a la persona natural de la demo', () async {
    const fake = FakeTaxpayerProfileSource(latency: Duration.zero);

    final result = await fake.me();

    expect(
      (result as Success<TaxpayerProfileDto>).value.personhood?.code,
      '1',
    );
  });
}
