import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/company_session/company_session_source.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

/// Fuente que responde lo que el test pone y cuenta las llamadas.
class _FakeSource implements CompanySessionSource {
  Result<CompanySession> next = const Success(
    CompanySession(
      roleLabel: 'Accionista',
      permissions: {
        CompanyAction.approveAccessRequests,
        CompanyAction.download,
      },
    ),
  );
  int calls = 0;

  @override
  Future<Result<CompanySession>> session() async {
    calls++;
    return next;
  }
}

class _Identity extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => _company('J313371661');

  // ignore: use_setters_to_change_properties, un test cambia la identidad
  void set(TaxpayerIdentity identity) => state = identity;
}

TaxpayerIdentity _company(String rif) => TaxpayerIdentity(
  rif: rif,
  displayName: 'EMPRESA',
  personhood: Personhood.legal,
);

void main() {
  late _FakeSource source;
  final identity = NotifierProvider<_Identity, TaxpayerIdentity?>(
    _Identity.new,
  );

  setUp(() => source = _FakeSource());

  ProviderContainer container({bool company = true}) {
    final c = ProviderContainer(
      overrides: [
        companySessionSourceProvider.overrideWithValue(source),
        sessionTaxpayerProvider.overrideWith((ref) => ref.watch(identity)),
      ],
    );
    addTearDown(c.dispose);
    // El perfil se deriva de la identidad: juridica abre la empresa.
    if (!company) {
      c
          .read(identity.notifier)
          .set(
            const TaxpayerIdentity(
              rif: 'V138546221',
              displayName: 'PERSONA',
              personhood: Personhood.natural,
            ),
          );
    }
    expect(
      c.read(activeProfileProvider) is CompanyProfileSelection,
      company,
    );
    return c;
  }

  Future<CompanySession?> read(ProviderContainer c) async {
    final sub = c.listen(companySessionProvider, (_, _) {});
    addTearDown(sub.close);
    try {
      return await c.read(companySessionProvider.future);
    } on Object {
      return null;
    }
  }

  test('en el perfil personal no llama a la red y da null', () async {
    final c = container(company: false);

    expect(await read(c), isNull);
    expect(source.calls, 0);
    expect(c.read(companyCanProvider(CompanyAction.download)), isFalse);
  });

  test('en una empresa lee /session y responde por accion', () async {
    final c = container();
    final sub = c.listen(
      companyCanProvider(CompanyAction.approveAccessRequests),
      (_, _) {},
    );
    addTearDown(sub.close);

    expect((await read(c))?.roleLabel, 'Accionista');
    expect(
      c.read(companyCanProvider(CompanyAction.approveAccessRequests)),
      isTrue,
    );
    expect(c.read(companyCanProvider(CompanyAction.inviteUsers)), isFalse);
  });

  test('cargando no hay ningun permiso', () {
    final c = container();

    expect(
      c.read(companyCanProvider(CompanyAction.approveAccessRequests)),
      isFalse,
    );
  });

  test('un fallo deja todo en false, sin reintentos automaticos', () async {
    source.next = const Error(NetworkFailure());
    final c = container();

    await read(c);
    expect(c.read(companySessionProvider).hasError, isTrue);
    expect(
      c.read(companyCanProvider(CompanyAction.approveAccessRequests)),
      isFalse,
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(source.calls, 1);
  });

  test('conserva la sesion entre pantallas: no vuelve a pedirla', () async {
    final c = container();
    final first = c.listen(companySessionProvider, (_, _) {});
    await c.read(companySessionProvider.future);
    first.close();
    // Una pantalla se cierra y otra se abre.
    await Future<void>.delayed(Duration.zero);

    final second = c.listen(companySessionProvider, (_, _) {});
    addTearDown(second.close);
    await c.read(companySessionProvider.future);

    expect(source.calls, 1);
  });

  test('vuelve a leer al cambiar la identidad de la sesion', () async {
    final c = container();
    await read(c);
    expect(source.calls, 1);

    source.next = const Success(CompanySession.none);
    c.read(identity.notifier).set(_company('J000000019'));

    final after = await c.read(companySessionProvider.future);
    expect(source.calls, 2);
    expect(after?.permissions, isEmpty);
  });
}
