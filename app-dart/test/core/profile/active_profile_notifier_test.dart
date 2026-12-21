import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';

import '../../support/in_memory_secure_storage.dart';

const _natural = TaxpayerIdentity(
  rif: 'V000000019',
  displayName: 'JOSÉ ÁNGEL PÉREZ GÓMEZ',
  personhood: Personhood.natural,
  regimeCode: '00',
);

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
  withholdingAgent: true,
);

/// Identidad cambiable desde el test, para simular otra cuenta.
class _IdentityHolder extends Notifier<TaxpayerIdentity?> {
  @override
  TaxpayerIdentity? build() => _special;

  // Accesores propios y no `notifier.state = ...`: `state` es protegido.
  TaxpayerIdentity? get identity => state;
  set identity(TaxpayerIdentity? value) => state = value;
}

final _identityHolder = NotifierProvider<_IdentityHolder, TaxpayerIdentity?>(
  _IdentityHolder.new,
);

ProviderContainer _container({TaxpayerIdentity? identity}) {
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      sessionTaxpayerProvider.overrideWithValue(identity),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('arranca en el perfil personal', () {
    final container = _container();

    expect(container.read(activeProfileProvider), const PersonalProfile());
  });

  test('cerrar sesion vuelve al perfil personal', () {
    // El perfil sale de la identidad: al cerrar sesion la identidad pasa a
    // null y el perfil vuelve a personal, aunque se haya forzado otro. Si el
    // perfil de empresa sobreviviera al logout, el proximo usuario del
    // dispositivo arrancaria operando en nombre de una empresa ajena.
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionTaxpayerProvider.overrideWith(
          (ref) => ref.watch(_identityHolder),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(activeProfileProvider, (_, _) {});

    container.read(_identityHolder.notifier).identity = null;

    expect(container.read(activeProfileProvider), const PersonalProfile());
  });

  test('una identidad nueva rehace el perfil, aunque se haya forzado otro', () {
    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        sessionTaxpayerProvider.overrideWith(
          (ref) => ref.watch(_identityHolder),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(activeProfileProvider, (_, _) {});

    container.read(activeProfileProvider.notifier).debugProfile =
        const PersonalProfile();
    expect(container.read(activeProfileProvider), const PersonalProfile());

    container.read(_identityHolder.notifier).identity = _natural;
    expect(container.read(activeProfileProvider), const PersonalProfile());

    container.read(_identityHolder.notifier).identity = _special;
    expect(
      container.read(activeProfileProvider),
      CompanyProfileSelection(_special.displayRif),
    );
  });

  group('perfil inicial por identidad', () {
    test('una persona natural arranca en su perfil personal', () {
      final container = _container(identity: _natural);

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });

    test('una empresa arranca en su propia empresa', () {
      final container = _container(identity: _special);

      expect(
        container.read(activeProfileProvider),
        const CompanyProfileSelection('J000000035'),
      );
    });

    test('entrar con otra cuenta recalcula el perfil inicial', () {
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          sessionTaxpayerProvider.overrideWith(
            (ref) => ref.watch(_identityHolder),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(activeProfileProvider, (_, _) {});
      expect(
        container.read(activeProfileProvider),
        const CompanyProfileSelection('J000000035'),
      );

      container.read(_identityHolder.notifier).identity = _natural;

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });
  });
}
