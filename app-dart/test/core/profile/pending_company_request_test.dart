import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';

import '../../support/in_memory_secure_storage.dart';

class _MockSource extends Mock implements RelationshipsSource {}

class _Identity extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => null;

  // Un metodo de prueba: emite la identidad como lo haria un /me nuevo.
  // ignore: use_setters_to_change_properties
  void emit(TaxpayerIdentity? value) => state = value;
}

class _Links extends Notifier<SessionLinks> {
  @override
  SessionLinks build() => SessionLinks.none;

  // Mismo motivo que arriba.
  // ignore: use_setters_to_change_properties
  void emit(SessionLinks value) => state = value;
}

final _identityProvider = NotifierProvider<_Identity, TaxpayerIdentity?>(
  _Identity.new,
);
final _linksProvider = NotifierProvider<_Links, SessionLinks>(_Links.new);

void main() {
  late ProviderContainer container;
  late SessionController session;
  late _MockSource source;
  var reloads = 0;

  const request = PendingCompanyRequest(
    rif: 'J000000011',
    document: 'V-33333333',
    role: 'Autorizado',
  );

  const person = TaxpayerIdentity(
    rif: 'V133333331',
    displayName: 'Ana',
    personhood: Personhood.natural,
  );
  const company = TaxpayerIdentity(
    rif: 'J000000011',
    displayName: 'Empresa',
    personhood: Personhood.legal,
  );

  const remote = RelationshipRequestDto(
    requestId: 7,
    solicitant: RelationshipPartyDto(rif: 'V133333331'),
    company: RelationshipPartyDto(rif: 'J000000011', name: 'EMPRESA CA'),
    role: RelationshipRoleDto(
      code: '02',
      description: 'AUTORIZADO USO INTERNET',
    ),
    status: RelationshipStatus.pending,
  );

  void build({
    TaxpayerIdentity? identity = person,
    SessionLinks links = SessionLinks.none,
    Result<List<RelationshipRequestDto>>? result,
  }) {
    when(() => source.myRequests(any())).thenAnswer(
      (_) async => result ?? const Success([remote]),
    );
    container = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWithValue(session),
        sessionTaxpayerProvider.overrideWith(
          (ref) => ref.watch(_identityProvider),
        ),
        sessionLinksProvider.overrideWith((ref) => ref.watch(_linksProvider)),
        relationshipsSourceProvider.overrideWithValue(source),
        sessionLinksReloadProvider.overrideWithValue(() async {
          reloads++;
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.read(_identityProvider.notifier).emit(identity);
    container.read(_linksProvider.notifier).emit(links);
  }

  setUp(() {
    session = SessionController(TokenStore(InMemorySecureStorage()));
    source = _MockSource();
    reloads = 0;
    // Una solicitud que deja de estar pendiente consulta las relaciones.
    when(
      () => source.myRelationships(),
    ).thenAnswer((_) async => const Success(<RelationshipDto>[]));
    build();
  });

  group('aprobada mientras tanto', () {
    RelationshipDto relation({required bool authorized}) => RelationshipDto(
      relationId: 1,
      counterpart: const RelationshipPartyDto(rif: 'J000000011'),
      role: const RelationshipRoleDto(code: '02', description: 'SOCIO'),
      authorized: authorized,
    );

    Future<void> loadThenEmpty() async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(pendingCompanyRequestsProvider), hasLength(1));
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));
      await container.read(pendingCompanyRequestsProvider.notifier).refresh();
      await Future<void>.delayed(Duration.zero);
    }

    test('renueva la sesion si la relacion quedo autorizada', () async {
      when(
        () => source.myRelationships(),
      ).thenAnswer((_) async => Success([relation(authorized: true)]));

      await loadThenEmpty();

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
      expect(reloads, 1);
    });

    test('rechazada o cancelada no renueva', () async {
      when(
        () => source.myRelationships(),
      ).thenAnswer((_) async => Success([relation(authorized: false)]));

      await loadThenEmpty();

      expect(reloads, 0);
    });

    test('si la empresa ya esta en la sesion no consulta', () async {
      container
          .read(_linksProvider.notifier)
          .emit(
            const SessionLinks(
              companies: [
                SessionCompany(
                  rif: 'J000000011',
                  legalName: 'EMPRESA CA',
                  relations: ['Socio'],
                ),
              ],
            ),
          );

      await loadThenEmpty();

      expect(reloads, 0);
      verifyNever(() => source.myRelationships());
    });

    test('un fallo de relaciones no renueva', () async {
      when(
        () => source.myRelationships(),
      ).thenAnswer((_) async => const Error(NetworkFailure()));

      await loadThenEmpty();

      expect(reloads, 0);
    });
  });

  group('solicitud pendiente real', () {
    test('carga la pendiente real de la persona', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), const [
        PendingCompanyRequest(
          rif: 'J000000011',
          legalName: 'EMPRESA CA',
          document: 'V-13333333',
          // El nombre del diseño (`companyRoleLabel`).
          role: 'Autorizado',
          requestId: 7,
        ),
      ]);
      expect(
        container.read(pendingCompanyRequestsProvider).single.canCancel,
        isTrue,
      );
      verify(
        () => source.myRequests([RelationshipStatus.pending]),
      ).called(1);
    });

    test('no consulta con la sesion cambiada a una empresa', () async {
      build(
        links: const SessionLinks(
          origin: SessionOrigin(username: 'ana', rif: 'V133333331'),
        ),
      );
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      verifyNever(() => source.myRequests(any()));
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('no consulta con una identidad de persona juridica', () async {
      build(identity: company);
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      verifyNever(() => source.myRequests(any()));
    });

    test('un Error deja la lista vacia', () async {
      build(result: const Error(NetworkFailure()));
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('una respuesta que llega despues de cambiar a la empresa no se '
        'escribe', () async {
      final completer = Completer<Result<List<RelationshipRequestDto>>>();
      build();
      when(() => source.myRequests(any())).thenAnswer((_) => completer.future);
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      container
          .read(_linksProvider.notifier)
          .emit(
            const SessionLinks(
              origin: SessionOrigin(username: 'ana', rif: 'V133333331'),
            ),
          );
      completer.complete(const Success([remote]));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('la registrada sobrevive al cambio de identidad', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      container.read(pendingCompanyRequestsProvider.notifier).record(request);

      container.read(_identityProvider.notifier).emit(company);
      container
          .read(_linksProvider.notifier)
          .emit(const SessionLinks(origin: SessionOrigin(username: 'ana')));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), [request]);
    });

    test('una carga que empezo antes de registrar no la pisa', () async {
      final completer = Completer<Result<List<RelationshipRequestDto>>>();
      when(() => source.myRequests(any())).thenAnswer((_) => completer.future);
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      container.read(pendingCompanyRequestsProvider.notifier).record(request);
      // Vacia: si se escribiera, borraria la recien registrada.
      completer.complete(const Success([]));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), [request]);
    });

    test('una carga vacia borra la que se habia cargado', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      expect(container.read(pendingCompanyRequestsProvider), isNotEmpty);

      // La empresa la aprobo: ya no hay PENDING.
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));
      container
          .read(_identityProvider.notifier)
          .emit(
            const TaxpayerIdentity(
              rif: 'V133333331',
              displayName: 'Ana María',
              personhood: Personhood.natural,
            ),
          );
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('una carga vacia borra tambien la registrada', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      container.read(pendingCompanyRequestsProvider.notifier).record(request);

      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));
      container
          .read(_identityProvider.notifier)
          .emit(
            const TaxpayerIdentity(
              rif: 'V133333331',
              displayName: 'Ana María',
              personhood: Personhood.natural,
            ),
          );
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('un Error no borra la que habia', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      final loaded = container.read(pendingCompanyRequestsProvider);
      expect(loaded, isNotEmpty);

      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      container
          .read(_identityProvider.notifier)
          .emit(
            const TaxpayerIdentity(
              rif: 'V133333331',
              displayName: 'Ana María',
              personhood: Personhood.natural,
            ),
          );
      await Future<void>.delayed(Duration.zero);

      expect(container.read(pendingCompanyRequestsProvider), loaded);
    });
  });

  test('sin solicitud al empezar', () {
    expect(container.read(pendingCompanyRequestsProvider), isEmpty);
  });

  test('sobrevive al cambio de perfil', () {
    container.read(pendingCompanyRequestsProvider.notifier).record(request);

    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection('J000000022');

    expect(container.read(pendingCompanyRequestsProvider), [request]);
  });

  group('varias empresas', () {
    const other = PendingCompanyRequest(
      rif: 'J000000022',
      document: 'V-33333333',
      role: 'Socio',
    );

    test('carga todas las pendientes, una por empresa', () async {
      build(
        result: const Success([
          remote,
          RelationshipRequestDto(
            requestId: 8,
            solicitant: RelationshipPartyDto(rif: 'V133333331'),
            company: RelationshipPartyDto(rif: 'J000000022', name: 'OTRA CA'),
            role: RelationshipRoleDto(code: '06', description: 'SOCIO'),
            status: RelationshipStatus.pending,
          ),
          // Repetida: gana la primera de esa empresa.
          RelationshipRequestDto(
            requestId: 9,
            solicitant: RelationshipPartyDto(rif: 'V133333331'),
            company: RelationshipPartyDto(
              rif: 'J000000011',
              name: 'EMPRESA CA',
            ),
            role: RelationshipRoleDto(code: '06', description: 'SOCIO'),
            status: RelationshipStatus.pending,
          ),
        ]),
      );
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      final loaded = container.read(pendingCompanyRequestsProvider);
      expect(loaded.map((r) => r.rif), ['J000000011', 'J000000022']);
      expect(loaded.last.legalName, 'OTRA CA');
      expect(loaded.last.role, 'Accionista');
    });

    test('no carga las invitaciones de las empresas', () async {
      build(
        result: const Success([
          RelationshipRequestDto(
            requestId: 12,
            solicitant: RelationshipPartyDto(rif: 'V133333331'),
            company: RelationshipPartyDto(rif: 'J000000022', name: 'OTRA CA'),
            role: RelationshipRoleDto(code: '02', description: 'SOCIO'),
            status: RelationshipStatus.pending,
            origin: RelationshipOrigin.company,
          ),
          remote,
        ]),
      );
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);

      final loaded = container.read(pendingCompanyRequestsProvider);
      expect(loaded.map((r) => r.requestId), [7]);
    });

    test('registrar otra empresa conserva la anterior, primero la nueva', () {
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(request)
        ..record(other);

      expect(container.read(pendingCompanyRequestsProvider), [other, request]);
    });

    test('registrar la misma empresa reemplaza su solicitud', () {
      const again = PendingCompanyRequest(
        rif: 'J000000011',
        document: 'V-33333333',
        role: 'Socio',
      );
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(request)
        ..record(other)
        ..record(again);

      expect(container.read(pendingCompanyRequestsProvider), [again, other]);
    });

    test('clearFor deja las de las otras empresas', () {
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(request)
        ..record(other)
        ..clearFor('J000000011');

      expect(container.read(pendingCompanyRequestsProvider), [other]);
    });
  });

  group('clearFor', () {
    test('borra la de esa empresa, con o sin guiones', () {
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(request)
        ..clearFor('J000000011');

      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('no borra la de otra empresa', () {
      container.read(pendingCompanyRequestsProvider.notifier)
        ..record(request)
        ..clearFor('J000000022');

      expect(container.read(pendingCompanyRequestsProvider), [request]);
    });
  });

  test('se borra al cerrar la sesion', () async {
    container.read(pendingCompanyRequestsProvider.notifier).record(request);

    await session.logout();

    expect(container.read(pendingCompanyRequestsProvider), isEmpty);
  });

  group('cancel', () {
    Future<PendingCompanyRequest> loaded() async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      await Future<void>.delayed(Duration.zero);
      return container.read(pendingCompanyRequestsProvider).single;
    }

    test('cancelada sale de la lista y se vuelve a pedir', () async {
      final pending = await loaded();
      when(
        () => source.cancelMyRequest(7),
      ).thenAnswer((_) async => const Success(RequestCancelled()));
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));

      final result = await container
          .read(pendingCompanyRequestsProvider.notifier)
          .cancel(pending);

      expect(result, isA<Success<CancelRequestOutcome>>());
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
      await Future<void>.delayed(Duration.zero);
      verify(() => source.myRequests(any())).called(2);
    });

    test('ya respondida: no la quita a mano, la lista la trae el '
        'servidor', () async {
      final pending = await loaded();
      when(
        () => source.cancelMyRequest(7),
      ).thenAnswer((_) async => const Success(RequestNoLongerPending()));
      when(
        () => source.myRequests(any()),
      ).thenAnswer((_) async => const Success([]));

      final result = await container
          .read(pendingCompanyRequestsProvider.notifier)
          .cancel(pending);

      expect(
        (result as Success<CancelRequestOutcome>).value,
        isA<RequestNoLongerPending>(),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    test('un fallo deja la lista como esta y no vuelve a pedir', () async {
      final pending = await loaded();
      when(() => source.cancelMyRequest(7)).thenAnswer(
        (_) async => const Error(NetworkFailure()),
      );

      final result = await container
          .read(pendingCompanyRequestsProvider.notifier)
          .cancel(pending);

      expect(result, isA<Error<CancelRequestOutcome>>());
      expect(container.read(pendingCompanyRequestsProvider), [pending]);
      verify(() => source.myRequests(any())).called(1);
    });

    test('sin id no llama al servidor', () async {
      container.listen(pendingCompanyRequestsProvider, (_, _) {});
      expect(request.canCancel, isFalse);

      final result = await container
          .read(pendingCompanyRequestsProvider.notifier)
          .cancel(request);

      expect(result, isA<Error<CancelRequestOutcome>>());
      verifyNever(() => source.cancelMyRequest(any()));
    });
  });
}
