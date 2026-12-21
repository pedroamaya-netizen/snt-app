import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_errors.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/leave_company_outcome.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/current_password_lockout.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/biometric_password_sheet.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/domain/other_addresses_repository.dart';
import 'package:seniat/features/profile/domain/password_change_repository.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/screens/biometric_access_screen.dart';
import 'package:seniat/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:seniat/features/profile/presentation/screens/fiscal_address_screen.dart';
import 'package:seniat/features/profile/presentation/screens/linked_companies_screen.dart';
import 'package:seniat/features/profile/presentation/screens/my_companies_screen.dart';
import 'package:seniat/features/profile/presentation/screens/profile_screen.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

/// Repositorio que devuelve un perfil fijo y delega el resto en la demo.
class _FixedProfileRepository implements ProfileRepository {
  const _FixedProfileRepository(this._profile);

  final UserProfile _profile;
  static const _demo = DemoProfileRepository(latency: Duration.zero);

  @override
  Future<Result<UserProfile>> profile() async => Success(_profile);

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() => _demo.companies();

  @override
  Future<Result<Map<String, DateTime>>> companiesSince() =>
      _demo.companiesSince();

  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif) =>
      _demo.leaveCompany(rif);
}

/// Biometria a pedido.
class _Biometrics implements BiometricService {
  const _Biometrics({
    this._availability = BiometricAvailability.available,
    this.confirms = true,
    this.result,
  });

  final BiometricAvailability _availability;

  /// Lo que responde el aviso del sistema.
  final bool confirms;

  /// Si no es nulo, gana sobre [confirms]: un desenlace concreto.
  final BiometricAuthResult? result;

  @override
  Future<BiometricAvailability> availability() async => _availability;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      result ??
      (confirms ? const BiometricConfirmed() : const BiometricCancelled());
}

class _MockSignin extends Mock implements BiometricSignin {}

/// Ingreso biometrico con el estado [status] y desactivacion exitosa.
_MockSignin _signin({
  BiometricDeviceStatus status = const BiometricDeviceStatus(active: false),
}) {
  final signin = _MockSignin();
  when(
    () => signin.status(
      queryServer: any(named: 'queryServer'),
      username: any(named: 'username'),
    ),
  ).thenAnswer((_) async => status);
  when(signin.deactivate).thenAnswer((_) async => const Success(null));
  return signin;
}

final _thisPhone = BiometricCredential(
  id: 'cred-1',
  deviceName: 'Android',
  blocked: false,
  createdAt: DateTime.utc(2026, 11, 20),
  lastUsedAt: DateTime.utc(2026, 11, 23, 12),
);

/// Sin empresas vinculadas.
class _NoCompanies extends DemoProfileRepository {
  const _NoCompanies() : super(latency: Duration.zero);

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() async =>
      const Success([]);
}

/// Las empresas que se le pasen, con roles alternados.
class _Companies extends DemoProfileRepository {
  const _Companies(this.names) : super(latency: Duration.zero);

  final List<String> names;

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() async => Success([
    for (final (index, name) in names.indexed)
      LinkedCompanyDetail(
        legalName: name,
        rif: 'J${300000000 + index}',
        status: 'Activo',
        role: index.isEven ? 'Accionista' : 'Representante legal',
      ),
  ]);

  @override
  Future<Result<Map<String, DateTime>>> companiesSince() async =>
      Success({'J300000000': DateTime(2024, 3, 9)});
}

/// [_Companies] que sale de la empresa con [outcome] y anota el RIF.
class _Leaving extends _Companies {
  _Leaving(super.names, this.outcome);

  final Result<LeaveCompanyOutcome> outcome;
  final left = <String>[];

  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif) async {
    left.add(rif);
    return outcome;
  }
}

/// Nombres desordenados a proposito.
const _companyNames = [
  'Zeta Servicios, C.A.',
  'Ávila Comercial, C.A.',
  'Bodegón El Llano, C.A.',
  'Constructora Guayana, C.A.',
  'Distribuidora Maracay, S.A.',
];

/// Perfil que siempre falla.
class _FailingProfileRepository implements ProfileRepository {
  const _FailingProfileRepository();

  @override
  Future<Result<UserProfile>> profile() async =>
      const Error(UnknownFailure(message: sessionTaxpayerUnavailableMessage));

  @override
  Future<Result<List<LinkedCompanyDetail>>> companies() =>
      throw UnimplementedError();

  @override
  Future<Result<Map<String, DateTime>>> companiesSince() =>
      throw UnimplementedError();

  @override
  Future<Result<LeaveCompanyOutcome>> leaveCompany(String rif) =>
      throw UnimplementedError();
}

/// `contact/me` fijo; sin [contact], la lectura falla. Solo lee.
class _FixedContact implements ContactChangeRepository {
  const _FixedContact([
    this.value,
    this.windows = ContactChangeAvailability.open,
  ]);

  final AccountContact? value;

  final ContactChangeAvailability windows;

  @override
  Future<Result<AccountContact>> contact() async => switch (value) {
    final AccountContact value => Success(value),
    null => const Error(ServerFailure(statusCode: 503)),
  };

  @override
  Future<Result<ContactChangeAvailability>> availability() async =>
      Success(windows);

  @override
  Future<ContactChangeReply<ContactCodeRequest>> requestCode(
    ContactKind kind,
    String value,
  ) => throw UnimplementedError();

  @override
  Future<ContactChangeReply<void>> save(
    ContactKind kind,
    String value, {
    String? verificationId,
    String? code,
  }) => throw UnimplementedError();
}

/// Domicilio fijo que cuenta las lecturas. Las escrituras no se usan aca.
class _FixedAddresses implements TaxpayerUpdateRepository {
  _FixedAddresses(this.result);

  Result<FiscalAddress?> result;
  int reads = 0;

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async {
    reads++;
    return result;
  }

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) =>
      throw UnimplementedError();
}

class _MockRelationships extends Mock implements RelationshipsSource {}

/// Otras direcciones en memoria. [reply] responde las escrituras; con
/// [OtherAddressDone], la de eliminar saca la fila.
class _FakeOtherAddresses implements OtherAddressesRepository {
  _FakeOtherAddresses([List<OtherAddress> items = const []])
    : items = [...items];

  final List<OtherAddress> items;
  Result<List<OtherAddress>>? failure;
  OtherAddressReply reply = const OtherAddressDone();
  final removed = <int>[];

  @override
  Future<Result<List<OtherAddress>>> otherAddresses() async =>
      failure ?? Success(List.of(items));

  @override
  Future<OtherAddressReply> add(OtherAddressType type, FiscalAddress address) =>
      throw UnimplementedError();

  @override
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  ) => throw UnimplementedError();

  @override
  Future<OtherAddressReply> remove(int id) async {
    removed.add(id);
    if (reply is OtherAddressDone) items.removeWhere((item) => item.id == id);
    return reply;
  }
}

const _otherLocation = FiscalAddress(
  state: CatalogOption(code: '15', label: 'MIRANDA'),
  municipality: CatalogOption(code: '07', label: 'CHACAO'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  roadType: CatalogOption(code: '02', label: 'AVENIDA'),
  roadName: 'FRANCISCO DE MIRANDA',
  buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
  buildingName: 'TORRE LIDO',
  reference: 'FRENTE A LA PLAZA ALTAMIRA',
);

/// Una sucursal, una de notificacion y una de un tipo que la app no
/// administra.
const _others = [
  OtherAddress(
    id: 11,
    type: OtherAddressType.commercialBranch,
    label: 'Sucursal comercial',
    address: _otherLocation,
  ),
  OtherAddress(
    id: 12,
    type: OtherAddressType.physicalNotification,
    label: 'Dirección de notificación física',
    address: _otherLocation,
  ),
  OtherAddress(
    id: 14,
    type: null,
    label: 'Oficina administrativa',
    address: _otherLocation,
  ),
];

/// La invitacion respondida que devuelve la API simulada.
const _answered = RelationshipRequestDto(
  requestId: 12,
  solicitant: RelationshipPartyDto(rif: 'V133333331'),
  company: RelationshipPartyDto(rif: 'J000000022'),
  role: RelationshipRoleDto(code: '06', description: 'AUTORIZADO'),
  status: RelationshipStatus.approved,
  origin: RelationshipOrigin.company,
);

/// Solo responde la fecha del ultimo cambio de clave.
class _FixedPasswordDate implements PasswordChangeRepository {
  const _FixedPasswordDate(this.at);

  final DateTime? at;

  @override
  Future<Result<void>> change({
    required String currentPassword,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<DateTime?>> lastChangedAt() async => Success(at);
}

Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
  Size? surfaceSize,
  ProfileRepository repository = const DemoProfileRepository(
    latency: Duration.zero,
  ),
  TaxpayerIdentity? identity,
  TaxpayerUpdateRepository addresses = const DemoTaxpayerUpdateRepository(
    latency: Duration.zero,
  ),
  ActiveProfile activeProfile = const PersonalProfile(),
  SessionTaxpayerStatus status = SessionTaxpayerStatus.signedOut,
  VoidCallback? onIdentityRetry,
  InMemorySecureStorage? storage,
  BiometricSignin? signin,
  BiometricService biometrics = const _Biometrics(),
  String? username = 'vgonzalez',
  SessionLinks links = SessionLinks.none,
  List<CompanyInvitation> invitations = const [],
  ContactChangeRepository contacts = const _FixedContact(),
  RelationshipsSource? relationships,
  Future<bool> Function()? reloadLinks,
  OnboardingRequirement? onboarding,
  DateTime? passwordChangedAt,
  SavedRifFetcher? savedRifFetcher,
  OtherAddressesRepository? otherAddresses,
  Set<EnvironmentSignal> environment = const {},
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(
        storage ?? InMemorySecureStorage(),
      ),
      biometricSigninProvider.overrideWithValue(signin ?? _signin()),
      biometricServiceProvider.overrideWithValue(biometrics),
      if (savedRifFetcher != null)
        savedRifFetcherProvider.overrideWithValue(savedRifFetcher),
      sessionUsernameProvider.overrideWithValue(username),
      runtimeEnvironmentServiceProvider.overrideWithValue(
        FakeRuntimeEnvironment(environment),
      ),
      environmentPrompterProvider.overrideWithValue(
        FakeEnvironmentPrompter(),
      ),
      sessionLinksProvider.overrideWithValue(links),
      profileRepositoryProvider.overrideWithValue(repository),
      sessionTaxpayerProvider.overrideWithValue(identity),
      profileAddressRepositoryProvider.overrideWithValue(addresses),
      otherAddressesRepositoryProvider.overrideWithValue(
        otherAddresses ?? _FakeOtherAddresses(),
      ),
      contactChangeRepositoryProvider.overrideWithValue(contacts),
      sessionTaxpayerStatusProvider.overrideWithValue(status),
      sessionTaxpayerRetryProvider.overrideWithValue(
        onIdentityRetry ?? () {},
      ),
      relationshipsSourceProvider.overrideWithValue(
        relationships ?? _MockRelationships(),
      ),
      sessionLinksReloadProvider.overrideWithValue(
        reloadLinks ?? () async => true,
      ),
      passwordChangeRepositoryProvider.overrideWithValue(
        _FixedPasswordDate(passwordChangedAt),
      ),
    ],
  );
  addTearDown(container.dispose);
  if (onboarding != null) {
    await tester.runAsync(
      () => container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt'),
            onboarding: onboarding,
          ),
    );
  }
  if (activeProfile is CompanyProfileSelection) {
    container.read(activeProfileProvider.notifier).debugProfile = activeProfile;
  }
  if (invitations.isNotEmpty) {
    container.read(companyInvitationsProvider.notifier).debugInvitations =
        invitations;
  }

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  return container;
}

void main() {
  group('ProfileScreen', () {
    const screen = ProfileScreen(actions: []);

    testWidgets('Cambiar clave dice cuándo se cambió por última vez', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], clock: () => DateTime(2026, 11, 26)),
        passwordChangedAt: DateTime(2026, 8, 20, 14, 5),
      );

      expect(find.text('Última vez: hace 3 meses'), findsOneWidget);
    });

    testWidgets('sin fecha, Cambiar clave va sin «Última vez»', (tester) async {
      await pumpScreen(tester, screen);

      expect(find.textContaining('Última vez'), findsNothing);
      expect(find.text('Cambiar clave'), findsOneWidget);
    });

    test('passwordAgeLabel cuenta días, meses y años', () {
      final now = DateTime(2026, 11, 26, 9);
      expect(passwordAgeLabel(DateTime(2026, 11, 26, 8), now), 'hoy');
      expect(passwordAgeLabel(DateTime(2026, 11, 25, 23), now), 'ayer');
      expect(passwordAgeLabel(DateTime(2026, 11, 10), now), 'hace 16 días');
      expect(passwordAgeLabel(DateTime(2026, 10, 20), now), 'hace 1 mes');
      expect(passwordAgeLabel(DateTime(2025, 11, 2), now), 'hace 1 año');
      expect(passwordAgeLabel(DateTime(2023), now), 'hace 3 años');
      // Un reloj del telefono atrasado no da una fecha futura.
      expect(passwordAgeLabel(DateTime(2026, 11, 28), now), 'hoy');
    });

    testWidgets('sin identidad no muestra un domicilio simulado', (
      tester,
    ) async {
      await pumpScreen(tester, screen);

      expect(find.text('CARACAS, MUNICIPIO LIBERTADOR'), findsNothing);
      expect(find.text('NO REGISTRADO'), findsOneWidget);
    });

    testWidgets('la tarjeta trae identidad verificada, sin completitud', (
      tester,
    ) async {
      // Con el onboarding hecho (PER-07): en todos los ambientes, no solo dev.
      await pumpScreen(
        tester,
        screen,
        onboarding: OnboardingRequirement.none,
      );

      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Mariana Salas'), findsOneWidget);
      expect(find.text('V000000010'), findsWidgets);
      expect(find.text('MS'), findsOneWidget);
      expect(find.text('Identidad verificada'), findsOneWidget);
      expect(find.text('Completitud'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('sin saber si hizo el onboarding no afirma la identidad', (
      tester,
    ) async {
      await pumpScreen(tester, screen);

      expect(find.text('Mariana Salas'), findsOneWidget);
      expect(find.text('Identidad verificada'), findsNothing);
    });

    testWidgets('sin videos que ver, no hay fila de videos', (tester) async {
      await pumpScreen(tester, const ProfileScreen(actions: []));

      expect(find.text('Aprende en un minuto'), findsNothing);
      expect(find.text('Mi cuenta'), findsOneWidget);
    });

    testWidgets('Aprende en un minuto: los videos destacados y Ver todos', (
      tester,
    ) async {
      debugAvailableHelpVideos = helpVideos;
      addTearDown(() => debugAvailableHelpVideos = null);
      final videos = <String>[];
      ProfileDestination? opened;
      await pumpScreen(
        tester,
        ProfileScreen(
          actions: const [],
          onOpenVideo: videos.add,
          onDestination: (d) => opened = d,
        ),
      );

      // PER-02: entre la tarjeta y Mis empresas.
      expect(find.text('Aprende en un minuto'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Aprende en un minuto')).dy,
        lessThan(tester.getTopLeft(find.text('Mi cuenta')).dy),
      );
      await tester.tap(find.byKey(const Key('help_video_card_usuario')));
      await tester.tap(find.text('Ver todos'));

      expect(videos, ['usuario']);
      expect(opened, ProfileDestination.helpVideos);
    });

    testWidgets('el perfil de empresa tambien lleva los videos', (
      tester,
    ) async {
      debugAvailableHelpVideos = helpVideos;
      addTearDown(() => debugAvailableHelpVideos = null);
      await pumpScreen(
        tester,
        screen,
        activeProfile: const CompanyProfileSelection('J000000022'),
      );

      expect(find.text('Aprende en un minuto'), findsOneWidget);
    });

    testWidgets('el lapiz abre Editar perfil', (tester) async {
      var opened = 0;
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], onEdit: () => opened++),
      );

      await tester.tap(find.byKey(const Key('profile_edit_button')));

      expect(opened, 1);
    });

    testWidgets('los grupos y las filas del prototipo', (tester) async {
      await pumpScreen(tester, screen);

      for (final title in [
        'Mi cuenta',
        'Seguridad',
        'Comunicación',
        'Soporte',
        'Datos personales y RIF',
        'Domicilios',
        'Mis empresas',
        'Cambiar clave',
        'Autenticación biométrica',
        'Preferencias de notificaciones',
        'Cuáles te avisan en el teléfono',
        'Centro de ayuda',
        'Ayuda y soporte',
        'Términos y privacidad',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.text('Gestión empresarial'), findsNothing);
      expect(find.text('Apariencia'), findsNothing);
      expect(find.text('Tema visual'), findsNothing);
      // Sin servicio que reciba el reporte (2026-11-21).
      expect(find.text('Reportar un problema'), findsNothing);
    });

    testWidgets('la fila de biometria dice que entra con la clave', (
      tester,
    ) async {
      await pumpScreen(tester, screen);

      expect(find.text('Entras con tu clave'), findsOneWidget);
    });

    testWidgets('la fila de biometria dice si esta activada', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        screen,
        signin: _signin(status: const BiometricDeviceStatus(active: true)),
      );
      expect(find.text('Activada'), findsOneWidget);
    });

    testWidgets('el perfil de empresa cambia sus filas', (tester) async {
      await pumpScreen(
        tester,
        screen,
        activeProfile: const CompanyProfileSelection('J000000022'),
      );

      expect(find.text('Mis empresas'), findsNothing);
      // Usuarios autorizados esta en Servicios y en los accesos (PER-05).
      expect(find.text('Gestión empresarial'), findsNothing);
      expect(find.text('Usuarios autorizados'), findsNothing);
    });

    testWidgets('Cambiar clave no inventa cuando se cambio por ultima vez', (
      tester,
    ) async {
      await pumpScreen(tester, screen);

      expect(find.text('Cambiar clave'), findsOneWidget);
      expect(find.textContaining('Última vez'), findsNothing);
    });

    testWidgets(
      'sin datos de relleno oculta las metricas y los detalles inventados',
      (tester) async {
        const bare = UserProfile(
          fullName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
          taxId: 'J000000035',
          email: 'ESPECIAL@EJEMPLO.TEST',
          phone: '0251-0000003',
          address: 'BARQUISIMETO, Municipio IRIBARREN',
        );
        await pumpScreen(
          tester,
          screen,
          repository: const _FixedProfileRepository(bare),
          identity: const TaxpayerIdentity(
            rif: 'J000000035',
            displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
            personhood: Personhood.legal,
            regimeCode: '10',
          ),
        );

        expect(find.text('Completitud'), findsNothing);
        expect(find.text('Identidad verificada'), findsNothing);
        expect(find.textContaining('Última vez'), findsNothing);
      },
    );

    testWidgets('Seguridad no lleva Verificar identidad', (tester) async {
      await pumpScreen(tester, screen);

      expect(find.text('Verificar identidad'), findsNothing);
      expect(find.byKey(const Key('profile_menu_identity')), findsNothing);
    });

    testWidgets('un item del menu avisa con su destino', (tester) async {
      ProfileDestination? opened;
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], onDestination: (d) => opened = d),
      );

      final item = find.byKey(const Key('profile_menu_changePassword'));
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();

      expect(opened, ProfileDestination.changePassword);
    });

    testWidgets('con la identidad caida, Reintentar la pide de nuevo', (
      tester,
    ) async {
      var retries = 0;
      await pumpScreen(
        tester,
        screen,
        repository: const _FailingProfileRepository(),
        status: SessionTaxpayerStatus.failed,
        onIdentityRetry: () => retries++,
      );

      await tester.tap(find.byKey(const Key('profile_retry_button')));
      await tester.pumpAndSettle();

      expect(retries, 1);
    });

    testWidgets('cerrar sesion avisa', (tester) async {
      var loggedOut = false;
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], onLogout: () => loggedOut = true),
      );

      final button = find.byKey(const Key('profile_logout_button'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(loggedOut, isTrue);
    });
  });

  group('BiometricAccessScreen', () {
    Future<void> tapActivate(WidgetTester tester) async {
      final button = find.byKey(const Key('biometric_activate_button'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Future<void> typePassword(WidgetTester tester, String password) async {
      await tester.enterText(
        find.byKey(BiometricPasswordSheet.passwordKey),
        password,
      );
      await tester.tap(find.byKey(BiometricPasswordSheet.submitKey));
      await tester.pumpAndSettle();
    }

    void stubEnroll(_MockSignin signin, BiometricEnrollOutcome outcome) => when(
      () => signin.enroll(
        username: any(named: 'username'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => outcome);

    testWidgets('inactiva: invita con las garantias, Activar y Ahora no', (
      tester,
    ) async {
      var back = 0;
      await pumpScreen(tester, BiometricAccessScreen(onBack: () => back++));

      expect(find.text('Autenticación biométrica'), findsOneWidget);
      expect(find.text('Entra con tu huella'), findsOneWidget);
      expect(find.text('Sin escribir tu clave.'), findsOneWidget);
      expect(find.text('Tu huella se queda en tu teléfono'), findsOneWidget);
      expect(find.text('El SENIAT no la recibe ni la guarda'), findsOneWidget);
      expect(find.text('Tu contraseña sigue funcionando'), findsOneWidget);
      expect(find.text('Puedes desactivarla cuando quieras'), findsOneWidget);
      expect(find.text('Activar mi huella'), findsOneWidget);

      final notNow = find.byKey(const Key('biometric_not_now_button'));
      await tester.ensureVisible(notNow);
      await tester.tap(notNow);
      expect(back, 1);
    });

    testWidgets('activar pide la clave, registra el equipo y guarda el RIF', (
      tester,
    ) async {
      final storage = InMemorySecureStorage();
      var currentStatus = const BiometricDeviceStatus(active: false);
      final signin = _MockSignin();
      when(
        () => signin.status(
          queryServer: any(named: 'queryServer'),
          username: any(named: 'username'),
        ),
      ).thenAnswer((_) async => currentStatus);
      when(
        () => signin.enroll(username: 'vgonzalez', password: 'Clave1*'),
      ).thenAnswer((_) async {
        currentStatus = BiometricDeviceStatus(active: true, device: _thisPhone);
        return BiometricEnrolled(_thisPhone);
      });

      final container = await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        storage: storage,
        signin: signin,
        savedRifFetcher: (_) async => const Success({'taxId': 'V-12345678-3'}),
      );

      await tapActivate(tester);
      expect(find.text(BiometricPasswordSheet.title), findsOneWidget);
      await typePassword(tester, 'Clave1*');

      verify(
        () => signin.enroll(username: 'vgonzalez', password: 'Clave1*'),
      ).called(1);
      expect(find.text('Listo: entras con tu huella'), findsOneWidget);
      expect(find.byKey(const Key('biometric_active_card')), findsOneWidget);
      expect(
        await container.read(phoneLinkStoreProvider).savedReceipt('vgonzalez'),
        isNotNull,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('con el chequeo frenado no abre la hoja de la clave', (
      tester,
    ) async {
      final signin = _signin();
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: signin,
        environment: {EnvironmentSignal.hooking},
      );

      await tapActivate(tester);

      expect(find.text(BiometricPasswordSheet.title), findsNothing);
      verifyNever(
        () => signin.enroll(
          username: any(named: 'username'),
          password: any(named: 'password'),
        ),
      );
      final button = tester.widget<AppButton>(
        find.byKey(const Key('biometric_activate_button')),
      );
      expect(button.onPressed, isNotNull);
    });

    testWidgets('con clave incorrecta la hoja sigue y avisa del freno', (
      tester,
    ) async {
      final signin = _signin();
      stubEnroll(
        signin,
        const BiometricEnrollRejected(
          ValidationFailure(
            message: 'Clave incorrecta, verifique e intente de nuevo.',
            code: BiometricErrors.wrongPassword,
          ),
        ),
      );
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: signin,
      );

      await tapActivate(tester);
      await typePassword(tester, 'mala');

      expect(find.text(BiometricPasswordSheet.title), findsOneWidget);
      expect(
        find.text(CurrentPasswordLockCodes.wrongPasswordMessage),
        findsOneWidget,
      );
    });

    testWidgets(
      'el freno cierra la hoja, apaga Activar y cuenta lo que falta',
      (
        tester,
      ) async {
        late ProviderContainer container;
        final signin = _signin();
        when(
          () => signin.enroll(
            username: any(named: 'username'),
            password: any(named: 'password'),
          ),
        ).thenAnswer((_) async {
          // Lo que hace `BiometricSignin` real con el 429.
          await container
              .read(currentPasswordLockoutProvider.notifier)
              .lock('vgonzalez', const Duration(hours: 1));
          return const BiometricEnrollRejected(
            RateLimitedFailure(
              message: 'Ha superado el número de intentos permitidos.',
              code: CurrentPasswordLockCodes.tooManyAttempts,
            ),
          );
        });
        container = await pumpScreen(
          tester,
          const BiometricAccessScreen(),
          signin: signin,
        );

        await tapActivate(tester);
        await typePassword(tester, 'Clave1*');

        expect(find.text(BiometricPasswordSheet.title), findsNothing);
        expect(
          find.byKey(const Key('current_password_lock_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('en 60:00.'), findsOneWidget);
        expect(find.byKey(const Key('biometric_error')), findsNothing);
        expect(
          tester
              .widget<AppButton>(
                find.byKey(const Key('biometric_activate_button')),
              )
              .onPressed,
          isNull,
        );
        // Desmonta antes del tearDown: el aviso y el freno tienen timers.
        await tester.pumpWidget(const SizedBox());
        container.dispose();
      },
    );

    testWidgets('con el freno guardado de antes, Activar arranca apagado', (
      tester,
    ) async {
      final storage = InMemorySecureStorage();
      storage.values[CurrentPasswordLockout.storageKey] = jsonEncode({
        'vgonzalez': DateTime.now()
            .add(const Duration(minutes: 30))
            .toUtc()
            .toIso8601String(),
      });
      final container = await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        storage: storage,
      );

      expect(
        find.byKey(const Key('current_password_lock_banner')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppButton>(
              find.byKey(const Key('biometric_activate_button')),
            )
            .onPressed,
        isNull,
      );
      await tester.pumpWidget(const SizedBox());
      container.dispose();
    });

    testWidgets('otro rechazo cierra la hoja y se explica en la pantalla', (
      tester,
    ) async {
      final signin = _signin();
      stubEnroll(
        signin,
        const BiometricEnrollRejected(
          ServerFailure(statusCode: 409, message: 'Intente de nuevo.'),
        ),
      );
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: signin,
      );

      await tapActivate(tester);
      await typePassword(tester, 'Clave1*');

      expect(find.text(BiometricPasswordSheet.title), findsNothing);
      expect(find.byKey(const Key('biometric_error')), findsOneWidget);
      expect(find.text('Intente de nuevo.'), findsOneWidget);
    });

    testWidgets('operando como empresa no pide la clave y lo explica', (
      tester,
    ) async {
      final signin = _signin();
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: signin,
        links: const SessionLinks(
          origin: SessionOrigin(username: 'vgonzalez'),
        ),
      );

      await tapActivate(tester);

      expect(find.text(BiometricPasswordSheet.title), findsNothing);
      expect(find.textContaining('perfil personal'), findsOneWidget);
      verify(
        () => signin.status(queryServer: false, username: 'vgonzalez'),
      ).called(1);
      verifyNever(() => signin.status(username: 'vgonzalez'));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('sin biometria registrada lo explica sin pedir la clave', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        biometrics: const _Biometrics(
          availability: BiometricAvailability.notEnrolled,
        ),
      );

      await tapActivate(tester);

      expect(find.text(BiometricPasswordSheet.title), findsNothing);
      expect(
        find.textContaining('no tiene biometría registrada'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('activa en otro telefono: lo avisa con su nombre', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: _signin(
          status: BiometricDeviceStatus(
            active: false,
            otherDevice: BiometricCredential(
              id: 'otro',
              deviceName: 'iPhone',
              blocked: false,
              createdAt: DateTime.utc(2026, 11),
            ),
          ),
        ),
      );

      expect(
        find.text(
          'Tu cuenta tiene la biometría activa en iPhone. Si la activas '
          'aquí, se desactiva allá.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('activa: solo muestra la tarjeta informativa', (tester) async {
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: _signin(
          status: BiometricDeviceStatus(active: true, device: _thisPhone),
        ),
      );

      expect(find.byKey(const Key('biometric_active_card')), findsOneWidget);
      expect(find.text('Entras con tu huella'), findsOneWidget);
      expect(
        find.text(
          'Tu huella se queda en tu teléfono: el SENIAT no la recibe ni la '
          'guarda.',
        ),
        findsOneWidget,
      );
      expect(find.text('Desactivar el acceso con huella'), findsOneWidget);
      expect(find.text('Desvincular este teléfono'), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('desactivar se confirma con la huella, revoca y deja el '
        'telefono vinculado con la clave', (tester) async {
      final storage = InMemorySecureStorage();
      final signin = _signin(
        status: BiometricDeviceStatus(active: true, device: _thisPhone),
      );
      var back = 0;
      final container = await pumpScreen(
        tester,
        BiometricAccessScreen(onBack: () => back++),
        storage: storage,
        signin: signin,
      );

      await tester.tap(find.byKey(const Key('biometric_deactivate_button')));
      await tester.pumpAndSettle();

      verify(signin.deactivate).called(1);
      expect(find.text('Acceso con tu huella desactivado'), findsOneWidget);
      expect(
        find.text('Desde ahora entras con tu contraseña.'),
        findsOneWidget,
      );
      expect(back, 1);
      expect(
        await container.read(phoneLinkStoreProvider).passwordLinkedUser(),
        'vgonzalez',
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('si cancela el aviso del sistema, no desactiva nada', (
      tester,
    ) async {
      final signin = _signin(
        status: BiometricDeviceStatus(active: true, device: _thisPhone),
      );
      await pumpScreen(
        tester,
        const BiometricAccessScreen(),
        signin: signin,
        biometrics: const _Biometrics(confirms: false),
      );

      await tester.tap(find.byKey(const Key('biometric_deactivate_button')));
      await tester.pumpAndSettle();

      verifyNever(signin.deactivate);
      expect(find.byKey(const Key('biometric_active_card')), findsOneWidget);
      expect(find.byKey(const Key('biometric_error')), findsNothing);
    });

    // QA 2026-12-07: tras varias huellas fallidas el sistema bloquea la
    // biometria, cada toque fallaba al instante y la pantalla no decia nada.
    for (final (lock, text) in [
      (
        const BiometricLockedOut(untilDeviceUnlock: false),
        BiometricAuthResult.lockedOutMessage,
      ),
      (
        const BiometricLockedOut(untilDeviceUnlock: true),
        BiometricAuthResult.lockedUntilUnlockMessage,
      ),
    ]) {
      testWidgets('si el sistema bloqueo la biometria (hasta desbloquear: '
          '${lock.untilDeviceUnlock}), lo explica y deja el boton listo '
          'para reintentar', (tester) async {
        final signin = _signin(
          status: BiometricDeviceStatus(active: true, device: _thisPhone),
        );
        await pumpScreen(
          tester,
          const BiometricAccessScreen(),
          signin: signin,
          biometrics: _Biometrics(result: lock),
        );

        await tester.tap(find.byKey(const Key('biometric_deactivate_button')));
        await tester.pumpAndSettle();

        verifyNever(signin.deactivate);
        expect(find.byKey(const Key('biometric_active_card')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('biometric_error')),
            matching: find.text(text),
          ),
          findsOneWidget,
        );
        final button = tester.widget<AppButton>(
          find.byKey(const Key('biometric_deactivate_button')),
        );
        expect(button.onPressed, isNotNull);
        expect(button.isLoading, isFalse);
      });
    }

    testWidgets('si el backend falla, sigue activa y lo explica', (
      tester,
    ) async {
      final signin = _signin(
        status: BiometricDeviceStatus(active: true, device: _thisPhone),
      );
      when(signin.deactivate).thenAnswer(
        (_) async => const Error(
          NetworkFailure(message: 'Sin conexión. Intenta de nuevo.'),
        ),
      );
      await pumpScreen(tester, const BiometricAccessScreen(), signin: signin);

      await tester.tap(find.byKey(const Key('biometric_deactivate_button')));
      await tester.pumpAndSettle();

      expect(find.text('Sin conexión. Intenta de nuevo.'), findsOneWidget);
      expect(find.byKey(const Key('biometric_active_card')), findsOneWidget);
    });
  });

  group('EditProfileScreen', () {
    testWidgets('trae nombre, correo, telefono y la nota, sin foto', (
      tester,
    ) async {
      await pumpScreen(tester, const EditProfileScreen());

      expect(find.text('Editar perfil'), findsOneWidget);
      expect(find.text('Mariana Salas'), findsOneWidget);
      expect(find.text('Correo'), findsOneWidget);
      expect(find.text('Teléfono principal'), findsOneWidget);
      expect(find.text('Teléfono secundario'), findsOneWidget);
      expect(find.text('Agregar foto'), findsNothing);
      expect(
        find.text(
          'El nombre, la cédula y el RIF vienen del SAIME y del SENIAT; no se '
          'cambian desde aquí.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Por ahora el correo'), findsNothing);
    });

    testWidgets('muestra el contacto de contact/me', (tester) async {
      await pumpScreen(
        tester,
        const EditProfileScreen(),
        contacts: const _FixedContact(
          AccountContact(
            email: 'nuevo@correo.com',
            primaryPhone: '+584141234567',
          ),
        ),
      );

      expect(find.text('nuevo@correo.com'), findsOneWidget);
      expect(find.text('0414 123 4567'), findsOneWidget);
      // contact/me sin secundario: se dice que no tiene.
      expect(find.text('No registrado'), findsOneWidget);
    });

    testWidgets('muestra el secundario de contact/me', (tester) async {
      await pumpScreen(
        tester,
        const EditProfileScreen(),
        contacts: const _FixedContact(
          AccountContact(
            email: 'nuevo@correo.com',
            primaryPhone: '+584141234567',
            secondaryPhone: '+584241112233',
          ),
        ),
      );

      expect(find.text('0424 111 2233'), findsOneWidget);
      expect(find.text('No registrado'), findsNothing);
    });

    testWidgets('si contact/me falla, muestra el del perfil', (tester) async {
      await pumpScreen(tester, const EditProfileScreen());

      expect(find.text('mariana.salas@ejemplo.test'), findsOneWidget);
      // Sin contact/me no se sabe si tiene secundario: no se afirma que no.
      expect(find.text('No registrado'), findsNothing);
    });

    testWidgets('muestra el error de un cambio que no se pudo', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const EditProfileScreen(errorMessage: 'Ya actualizó sus datos.'),
      );

      expect(find.text('Ya actualizó sus datos.'), findsOneWidget);
    });

    testWidgets('el correo y el telefono abren su cambio', (tester) async {
      var email = 0;
      var phone = 0;
      var secondary = 0;
      await pumpScreen(
        tester,
        EditProfileScreen(
          onEditEmail: () => email++,
          onEditPhone: () => phone++,
          onEditSecondaryPhone: () => secondary++,
        ),
      );

      await tester.tap(find.byKey(const Key('edit_profile_email')));
      await tester.tap(find.byKey(const Key('edit_profile_phone')));
      await tester.tap(find.byKey(const Key('edit_profile_secondary_phone')));

      expect((email, phone, secondary), (1, 1, 1));
    });

    group('ventana de 48 h', () {
      // 17/11/2026 12:12 en Caracas.
      final until = DateTime.parse('2026-11-17T12:12:00-04:00');
      DateTime before() => DateTime.parse('2026-11-16T09:00:00-04:00');

      testWidgets('el correo cerrado no se abre y dice desde cuando', (
        tester,
      ) async {
        var email = 0;
        var phone = 0;
        await pumpScreen(
          tester,
          EditProfileScreen(
            onEditEmail: () => email++,
            onEditPhone: () => phone++,
            now: before,
          ),
          contacts: _FixedContact(
            null,
            ContactChangeAvailability({ContactKind.email: until}),
          ),
        );

        await tester.tap(find.byKey(const Key('edit_profile_email')));
        await tester.tap(find.byKey(const Key('edit_profile_phone')));

        expect((email, phone), (0, 1));
        expect(
          find.text(
            'Cambiaste datos hace poco. Podrás cambiar tu correo desde el '
            '17/11/2026 a las 12:12.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('edit_profile_phone_locked')),
          findsNothing,
        );
      });

      testWidgets('el telefono cerrado dice desde cuando', (tester) async {
        var phone = 0;
        await pumpScreen(
          tester,
          EditProfileScreen(onEditPhone: () => phone++, now: before),
          contacts: _FixedContact(
            null,
            ContactChangeAvailability({ContactKind.phone: until}),
          ),
        );

        await tester.tap(find.byKey(const Key('edit_profile_phone')));

        expect(phone, 0);
        expect(
          find.text(
            'Cambiaste datos hace poco. Podrás cambiar tu teléfono principal '
            'desde el 17/11/2026 a las 12:12.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('el secundario cerrado no cierra el principal', (
        tester,
      ) async {
        var phone = 0;
        var secondary = 0;
        await pumpScreen(
          tester,
          EditProfileScreen(
            onEditPhone: () => phone++,
            onEditSecondaryPhone: () => secondary++,
            now: before,
          ),
          contacts: _FixedContact(
            null,
            ContactChangeAvailability({ContactKind.secondaryPhone: until}),
          ),
        );

        await tester.tap(find.byKey(const Key('edit_profile_phone')));
        await tester.tap(find.byKey(const Key('edit_profile_secondary_phone')));

        expect((phone, secondary), (1, 0));
        expect(
          find.text(
            'Cambiaste datos hace poco. Podrás cambiar tu teléfono secundario '
            'desde el 17/11/2026 a las 12:12.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('una ventana que ya paso no cierra nada', (tester) async {
        var email = 0;
        await pumpScreen(
          tester,
          EditProfileScreen(
            onEditEmail: () => email++,
            now: () => DateTime.parse('2026-11-18T09:00:00-04:00'),
          ),
          contacts: _FixedContact(
            null,
            ContactChangeAvailability({ContactKind.email: until}),
          ),
        );

        await tester.tap(find.byKey(const Key('edit_profile_email')));

        expect(email, 1);
        expect(
          find.byKey(const Key('edit_profile_email_locked')),
          findsNothing,
        );
      });
    });
  });

  group('LinkedCompaniesScreen', () {
    const company = Key('linked_company_J000000022');

    // La invitacion que antes traia la demo: ahora la carga cada test.
    const orinoco = CompanyInvitation(
      legalName: 'Inversiones Orinoco Digital, C.A.',
      rif: 'J000000022',
      role: 'Autorizado',
      date: '16/10/2026',
      requestId: 12,
    );

    late _MockRelationships relationships;
    late int reloads;

    setUp(() {
      relationships = _MockRelationships();
      reloads = 0;
      when(() => relationships.acceptInvitation(12)).thenAnswer(
        (_) async => const Success(InvitationAnswered(_answered)),
      );
      when(
        () => relationships.rejectInvitation(12),
      ).thenAnswer((_) async => const Success(InvitationAnswered(_answered)));
    });

    Future<ProviderContainer> requests(WidgetTester tester) async {
      final c = await pumpScreen(
        tester,
        const LinkedCompaniesScreen(),
        invitations: const [orinoco],
        relationships: relationships,
        reloadLinks: () async {
          reloads++;
          return true;
        },
      );
      await tester.tap(find.byKey(const Key('companies_view_requests')));
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('lista las empresas con RIF y rol', (tester) async {
      await pumpScreen(tester, const LinkedCompaniesScreen());

      expect(find.text('Empresas'), findsOneWidget);
      expect(find.text('Inversiones Orinoco Digital, C.A.'), findsOneWidget);
      expect(find.text('J000000022. Rol: Accionista'), findsOneWidget);
      expect(find.text('Activo'), findsOneWidget);
    });

    testWidgets('tocar una abre su detalle e Ir a la empresa cambia', (
      tester,
    ) async {
      String? rif;
      await pumpScreen(
        tester,
        LinkedCompaniesScreen(onSwitchProfile: (r) => rif = r),
      );

      await tester.tap(find.byKey(company));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de empresa'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_detail_go')));
      await tester.pumpAndSettle();

      expect(rif, 'J000000022');
    });

    testWidgets('sin empresas lo dice', (tester) async {
      await pumpScreen(
        tester,
        const LinkedCompaniesScreen(),
        repository: const _NoCompanies(),
      );

      expect(find.text('Aún no tienes empresas vinculadas'), findsOneWidget);
    });

    testWidgets('sin el Vincular otra empresa de más', (tester) async {
      // Vive en la pieza de Perfil y de la hoja «Cambiar de perfil».
      await pumpScreen(
        tester,
        const LinkedCompaniesScreen(),
        repository: const _NoCompanies(),
      );

      expect(find.text('Vincular otra empresa'), findsNothing);
    });

    testWidgets('una solicitud enviada lleva el nombre de la empresa', (
      tester,
    ) async {
      final c = await pumpScreen(
        tester,
        const LinkedCompaniesScreen(initialView: CompaniesView.requests),
      );
      c
          .read(pendingCompanyRequestsProvider.notifier)
          .record(
            const PendingCompanyRequest(
              rif: 'J313371661',
              legalName: 'EXICOL C.A',
              document: 'V-13854622',
              role: 'Autorizado',
            ),
          );
      await tester.pumpAndSettle();

      expect(find.text('EXICOL C.A'), findsOneWidget);
      expect(find.text('RIF J313371661, rol autorizado'), findsOneWidget);
      expect(find.text('RIF J313371661'), findsNothing);
    });

    testWidgets('las hojas de la invitacion hablan como el diseño', (
      tester,
    ) async {
      await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_detail')));
      await tester.pumpAndSettle();
      expect(find.text('Pendiente de aceptación'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invitation_sheet_reject')));
      await tester.pumpAndSettle();

      expect(find.text('¿Rechazar esta invitación?'), findsOneWidget);
      expect(find.text('Confirmar'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Rechazar invitación'), findsNothing);
    });

    testWidgets('Solicitudes trae enviadas e invitaciones', (tester) async {
      await requests(tester);

      expect(find.text('No tienes solicitudes enviadas.'), findsOneWidget);
      expect(find.text('Invitaciones recibidas'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Invitación: 16/10/2026'), findsOneWidget);
    });

    testWidgets('abre directo en Solicitudes', (tester) async {
      await pumpScreen(
        tester,
        const LinkedCompaniesScreen(initialView: CompaniesView.requests),
        invitations: const [orinoco],
      );

      expect(find.text('Invitaciones recibidas'), findsOneWidget);
    });

    testWidgets('sin invitaciones no muestra la seccion', (tester) async {
      await pumpScreen(
        tester,
        const LinkedCompaniesScreen(initialView: CompaniesView.requests),
      );

      expect(find.text('No tienes solicitudes enviadas.'), findsOneWidget);
      expect(find.text('Invitaciones recibidas'), findsNothing);
    });

    testWidgets('aceptar pide confirmar, acepta en la API y renueva', (
      tester,
    ) async {
      final c = await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_accept')));
      await tester.pumpAndSettle();
      expect(find.text('¿Aceptar esta invitación?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('invitation_confirm')));
      await tester.pumpAndSettle();

      verify(() => relationships.acceptInvitation(12)).called(1);
      expect(reloads, 1);
      expect(
        c.read(companyInvitationsProvider).single.status,
        CompanyInvitationStatus.accepted,
      );
      expect(find.text('Invitación aceptada'), findsOneWidget);
      expect(find.byKey(const Key('invitation_accept')), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('un fallo al aceptar se queda en la hoja', (tester) async {
      when(() => relationships.acceptInvitation(12)).thenAnswer(
        (_) async => const Error(NetworkFailure(message: 'Sin conexión.')),
      );
      final c = await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_accept')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invitation_confirm')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('invitation_error')), findsOneWidget);
      expect(find.text('Sin conexión.'), findsOneWidget);
      expect(reloads, 0);
      expect(c.read(companyInvitationsProvider).single.isPending, isTrue);
    });

    testWidgets('una cancelada por la empresa lo dice', (tester) async {
      when(() => relationships.acceptInvitation(12)).thenAnswer(
        (_) async => const Success(InvitationNoLongerPending()),
      );
      await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_accept')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invitation_confirm')));
      await tester.pumpAndSettle();

      expect(find.text('La invitación ya no está pendiente'), findsOneWidget);
      expect(find.text('¿Aceptar esta invitación?'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('una aceptada sale en Mis empresas sin ofrecer entrar', (
      tester,
    ) async {
      final c = await pumpScreen(
        tester,
        const LinkedCompaniesScreen(),
        repository: const _NoCompanies(),
        invitations: [orinoco.withStatus(CompanyInvitationStatus.accepted)],
      );
      expect(c.read(companyInvitationsProvider), hasLength(1));

      await tester.tap(find.byKey(company));
      await tester.pumpAndSettle();

      expect(find.text('Detalle de empresa'), findsNothing);
    });

    testWidgets('rechazar confirma sin motivo y la saca', (tester) async {
      final c = await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_reject')));
      await tester.pumpAndSettle();
      expect(find.text('¿Rechazar esta invitación?'), findsOneWidget);
      final confirm = find.byKey(const Key('invitation_confirm'));
      await tester.ensureVisible(confirm);
      // Sin campo de motivo, como el diseño SeniatApp 3.
      expect(find.byKey(const Key('invitation_reason')), findsNothing);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      verify(() => relationships.rejectInvitation(12)).called(1);
      expect(c.read(companyInvitationsProvider), isEmpty);
      expect(find.text('Invitación rechazada'), findsOneWidget);
      expect(reloads, 0);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Volver no responde la invitacion', (tester) async {
      final c = await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_accept')));
      await tester.pumpAndSettle();
      final back = find.byKey(const Key('invitation_back'));
      await tester.ensureVisible(back);
      await tester.tap(back);
      await tester.pumpAndSettle();

      expect(c.read(companyInvitationsProvider).single.isPending, isTrue);
      verifyNever(() => relationships.acceptInvitation(any()));
    });

    testWidgets('una invitacion de 01 anterior al 26/11 solo se rechaza', (
      tester,
    ) async {
      const legacy = CompanyInvitation(
        legalName: 'Inversiones Orinoco Digital, C.A.',
        rif: 'J000000022',
        role: 'Representante legal',
        roleCode: '01',
        date: '20/11/2026',
        requestId: 12,
      );
      await pumpScreen(
        tester,
        const LinkedCompaniesScreen(),
        invitations: const [legacy],
        relationships: relationships,
      );
      await tester.tap(find.byKey(const Key('companies_view_requests')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('invitation_accept')), findsNothing);
      expect(find.byKey(const Key('invitation_reject')), findsOneWidget);

      await tester.tap(find.byKey(const Key('invitation_detail')));
      await tester.pumpAndSettle();
      expect(
        find.text(RelationshipRoles.legacyLegalRepresentativeMessage),
        findsOneWidget,
      );
      expect(find.byKey(const Key('invitation_sheet_accept')), findsNothing);
      expect(find.byKey(const Key('invitation_sheet_reject')), findsOneWidget);
    });

    testWidgets('Ver detalle permite aceptar desde la hoja', (tester) async {
      await requests(tester);

      await tester.tap(find.byKey(const Key('invitation_detail')));
      await tester.pumpAndSettle();
      expect(find.text('Invitación empresarial'), findsOneWidget);

      await tester.tap(find.byKey(const Key('invitation_sheet_accept')));
      await tester.pumpAndSettle();

      expect(find.text('¿Aceptar esta invitación?'), findsOneWidget);
    });
  });

  group('FiscalAddressScreen', () {
    testWidgets('muestra el domicilio fiscal como Principal', (tester) async {
      await pumpScreen(tester, const FiscalAddressScreen());

      expect(find.text('Domicilios'), findsOneWidget);
      expect(find.text('Domicilio fiscal'), findsOneWidget);
      expect(find.text('Principal'), findsOneWidget);
      expect(find.byKey(const Key('fiscal_address_summary')), findsOneWidget);
      expect(find.textContaining('actualiza el RIF'), findsOneWidget);
    });

    testWidgets('sin otras direcciones: el vacio y Agregar', (tester) async {
      var added = 0;
      await pumpScreen(tester, FiscalAddressScreen(onAddOther: () => added++));

      expect(find.text('Otras direcciones'), findsOneWidget);
      expect(
        find.text('No tienes otras direcciones registradas'),
        findsOneWidget,
      );
      expect(
        find.text('Las direcciones no sustituyen tu domicilio fiscal.'),
        findsOneWidget,
      );

      final add = find.byKey(const Key('other_address_add'));
      await tester.ensureVisible(add);
      await tester.tap(add);
      expect(added, 1);
    });

    testWidgets('cada direccion con su tipo, la ubicacion y la referencia', (
      tester,
    ) async {
      final edited = <int>[];
      await pumpScreen(
        tester,
        FiscalAddressScreen(onEditOther: edited.add),
        otherAddresses: _FakeOtherAddresses(_others),
      );

      expect(find.text('Sucursal comercial'), findsOneWidget);
      expect(find.text(_otherLocation.oneLine), findsNWidgets(3));
      expect(
        find.text('Referencia: FRENTE A LA PLAZA ALTAMIRA'),
        findsNWidgets(3),
      );

      final edit = find.byKey(const Key('other_address_edit_12'));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      expect(edited, [12]);
    });

    testWidgets('la de un tipo que no se administra no tiene botones', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        FiscalAddressScreen(onEditOther: (_) {}),
        otherAddresses: _FakeOtherAddresses(_others),
      );

      expect(find.byKey(const Key('other_address_edit_11')), findsOneWidget);
      expect(find.byKey(const Key('other_address_edit_14')), findsNothing);
      expect(find.byKey(const Key('other_address_remove_14')), findsNothing);
      expect(
        find.text('Esta dirección no se puede modificar desde la app.'),
        findsOneWidget,
      );
    });

    testWidgets('Eliminar pide confirmar; Cancelar no borra', (tester) async {
      final repository = _FakeOtherAddresses(_others);
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        otherAddresses: repository,
      );

      final remove = find.byKey(const Key('other_address_remove_11'));
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();

      expect(find.text('¿Deseas eliminar esta dirección?'), findsOneWidget);
      expect(
        find.text(FiscalAddressScreen.removeSheetMessage),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repository.removed, isEmpty);
      expect(find.byKey(const Key('other_address_11')), findsOneWidget);
    });

    testWidgets('confirmar elimina, avisa y recarga la lista', (tester) async {
      final repository = _FakeOtherAddresses(_others);
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        otherAddresses: repository,
      );

      final remove = find.byKey(const Key('other_address_remove_11'));
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('other_address_remove_confirm')));
      await tester.pumpAndSettle();

      expect(repository.removed, [11]);
      expect(find.text('Dirección eliminada'), findsOneWidget);
      expect(find.byKey(const Key('other_address_11')), findsNothing);
      expect(find.byKey(const Key('other_address_12')), findsOneWidget);
    });

    testWidgets('si no se pudo eliminar, avisa y la deja', (tester) async {
      final repository = _FakeOtherAddresses(_others)
        ..reply = const OtherAddressFailed(
          UnauthorizedFailure(message: 'Sin permiso para eso.'),
        );
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        otherAddresses: repository,
      );

      final remove = find.byKey(const Key('other_address_remove_11'));
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('other_address_remove_confirm')));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo eliminar la dirección'), findsOneWidget);
      expect(find.text('Sin permiso para eso.'), findsOneWidget);
      expect(find.byKey(const Key('other_address_11')), findsOneWidget);
    });

    testWidgets('sin permiso: se ven, sin botones y con el motivo', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const FiscalAddressScreen(otherBlockedMessage: 'Tu cargo no puede.'),
        otherAddresses: _FakeOtherAddresses(_others),
      );

      expect(find.byKey(const Key('other_address_11')), findsOneWidget);
      expect(find.byKey(const Key('other_address_edit_11')), findsNothing);
      expect(find.byKey(const Key('other_address_remove_11')), findsNothing);
      expect(find.byKey(const Key('other_address_add')), findsNothing);
      expect(find.text('Tu cargo no puede.'), findsOneWidget);
    });

    testWidgets('con direcciones entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        otherAddresses: _FakeOtherAddresses(_others),
        textScale: 1.6,
        surfaceSize: const Size(320, 900),
      );

      expect(find.byKey(const Key('other_address_remove_12')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('si la lista falla, reintentar vuelve a pedirla', (
      tester,
    ) async {
      final repository = _FakeOtherAddresses(_others)
        ..failure = const Error(
          ServerFailure(statusCode: 503, message: 'Caído'),
        );
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        otherAddresses: repository,
      );

      expect(find.text('No pudimos cargar tus direcciones'), findsOneWidget);
      expect(find.byKey(const Key('other_address_add')), findsNothing);

      repository.failure = null;
      final retry = find.byKey(const Key('other_addresses_retry'));
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('other_address_11')), findsOneWidget);
    });

    testWidgets('Actualizar pide confirmar y Continuar avisa', (tester) async {
      var opened = 0;
      await pumpScreen(
        tester,
        FiscalAddressScreen(onUpdateFiscal: () => opened++),
      );

      await tester.tap(find.byKey(const Key('fiscal_address_edit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Actualizar domicilio fiscal'), findsNWidgets(2));
      expect(opened, 0);

      await tester.tap(find.byKey(const Key('fiscal_address_continue')));
      await tester.pumpAndSettle();

      expect(opened, 1);
    });

    testWidgets('Cancelar cierra la hoja sin avisar', (tester) async {
      var opened = 0;
      await pumpScreen(
        tester,
        FiscalAddressScreen(onUpdateFiscal: () => opened++),
      );

      await tester.tap(find.byKey(const Key('fiscal_address_edit_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(opened, 0);
      expect(find.byKey(const Key('fiscal_address_continue')), findsNothing);
    });

    testWidgets('sin domicilio fiscal ofrece registrarlo, con confirmacion', (
      tester,
    ) async {
      var opened = 0;
      await pumpScreen(
        tester,
        FiscalAddressScreen(onUpdateFiscal: () => opened++),
        addresses: _FixedAddresses(const Success(null)),
      );

      expect(find.text('Domicilio no registrado'), findsOneWidget);
      expect(find.byKey(const Key('fiscal_address_edit_button')), findsNothing);

      await tester.tap(
        find.byKey(const Key('fiscal_address_register_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Registrar domicilio fiscal'), findsWidgets);
      expect(opened, 0);

      await tester.tap(find.byKey(const Key('fiscal_address_continue')));
      await tester.pumpAndSettle();

      expect(opened, 1);
    });

    testWidgets('un fallo ofrece reintentar y reintentar vuelve a leer', (
      tester,
    ) async {
      final addresses = _FixedAddresses(
        const Error(ServerFailure(statusCode: 503, message: 'Caído')),
      );
      await pumpScreen(
        tester,
        const FiscalAddressScreen(),
        addresses: addresses,
      );

      expect(find.text('Caído'), findsOneWidget);
      addresses.result = const Success(null);
      await tester.tap(find.byKey(const Key('fiscal_address_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Domicilio no registrado'), findsOneWidget);
    });
  });

  group('Mis empresas en Perfil', () {
    testWidgets('sin empresas: el texto de espera y las dos acciones', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const ProfileScreen(actions: []),
        repository: const _NoCompanies(),
      );

      expect(
        find.text('Tus empresas aparecerán aquí cuando una te dé acceso.'),
        findsOneWidget,
      );
      expect(find.textContaining('Ver todas'), findsNothing);
      expect(find.byKey(const Key('profile_companies_requests')), findsOne);
      expect(find.byKey(const Key('profile_companies_link_company')), findsOne);
      // La fila suelta de «Mi cuenta» ya no esta.
      expect(find.text('Empresas e invitaciones'), findsNothing);
    });

    testWidgets('con una: su tarjeta y Cambiar a esta empresa', (
      tester,
    ) async {
      final switched = <String>[];
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], onSwitchCompany: switched.add),
      );

      expect(find.text('Mis empresas'), findsOneWidget);
      expect(find.text('Inversiones Orinoco Digital, C.A.'), findsOneWidget);
      expect(find.text('RIF J000000022, accionista'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('profile_company_switch')),
      );
      await tester.tap(find.byKey(const Key('profile_company_switch')));

      expect(switched, ['J000000022']);
    });

    testWidgets('con varias: cuantas, las tres primeras por nombre y Ver '
        'todas', (tester) async {
      final switched = <String>[];
      final opened = <ProfileDestination>[];
      await pumpScreen(
        tester,
        ProfileScreen(
          actions: const [],
          onSwitchCompany: switched.add,
          onDestination: opened.add,
        ),
        repository: const _Companies(_companyNames),
      );

      expect(find.text('Mis empresas (5)'), findsOneWidget);
      for (final shown in [
        'Ávila Comercial, C.A.',
        'Bodegón El Llano, C.A.',
        'Constructora Guayana, C.A.',
      ]) {
        expect(find.text(shown), findsOneWidget, reason: shown);
      }
      expect(find.text('Zeta Servicios, C.A.'), findsNothing);
      expect(find.text('Distribuidora Maracay, S.A.'), findsNothing);

      await tester.tap(find.text('Ávila Comercial, C.A.'));
      expect(switched, ['J300000001']);

      await tester.tap(find.text('Ver todas (5)'));
      expect(opened, [ProfileDestination.myCompanies]);
    });

    testWidgets('Solicitudes e invitaciones dice lo que espera y abre', (
      tester,
    ) async {
      final opened = <ProfileDestination>[];
      await pumpScreen(
        tester,
        ProfileScreen(actions: const [], onDestination: opened.add),
        repository: const _NoCompanies(),
        invitations: const [
          CompanyInvitation(
            legalName: 'EXICOL C.A',
            rif: 'J313371661',
            role: 'Autorizado',
            date: '16/10/2026',
            requestId: 12,
          ),
        ],
      );

      expect(find.text('Una invitación por responder'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('profile_companies_requests')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('profile_companies_requests')));
      await tester.ensureVisible(
        find.byKey(const Key('profile_companies_link_company')),
      );
      await tester.tap(find.byKey(const Key('profile_companies_link_company')));

      expect(opened, [
        ProfileDestination.companyRequests,
        ProfileDestination.linkCompany,
      ]);
    });

    testWidgets('en el perfil de empresa no esta', (tester) async {
      await pumpScreen(
        tester,
        const ProfileScreen(actions: []),
        activeProfile: const CompanyProfileSelection('J000000022'),
      );

      expect(find.byKey(const Key('profile_companies_section')), findsNothing);
    });
  });

  group('MyCompaniesScreen', () {
    Future<List<String>> pumpList(
      WidgetTester tester,
      List<String> names, {
      Size? size,
    }) async {
      final switched = <String>[];
      await pumpScreen(
        tester,
        MyCompaniesScreen(onSwitchCompany: switched.add),
        repository: _Companies(names),
        surfaceSize: size,
      );
      return switched;
    }

    List<String> many(int count) => [
      for (var i = 0; i < count; i++)
        '${String.fromCharCode(65 + i % 26)}empresa $i, C.A.',
    ];

    testWidgets('título, bajada, buscador y «Todas» por nombre', (
      tester,
    ) async {
      await pumpList(tester, _companyNames);

      expect(find.text('Mis empresas'), findsOneWidget);
      expect(find.text('Toca una empresa para ver su ficha.'), findsOneWidget);
      expect(find.text('Busca por nombre o RIF'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(
        top('Ávila Comercial, C.A.'),
        lessThan(top('Bodegón El Llano, C.A.')),
      );
      expect(
        top('Distribuidora Maracay, S.A.'),
        lessThan(top('Zeta Servicios, C.A.')),
      );
      // Con menos de 20 no hay filtros.
      expect(
        find.byKey(const Key('my_companies_search_filters')),
        findsNothing,
      );
    });

    testWidgets('busca por nombre sin acentos y por RIF', (tester) async {
      await pumpList(tester, _companyNames);

      await tester.enterText(
        find.byKey(const Key('my_companies_search')),
        'bodegon',
      );
      await tester.pumpAndSettle();
      expect(find.text('Resultados (1)'), findsOneWidget);
      expect(find.text('Zeta Servicios, C.A.'), findsNothing);

      await tester.enterText(
        find.byKey(const Key('my_companies_search')),
        'J-30000000-4',
      );
      await tester.pumpAndSettle();
      expect(find.text('Resultados (1)'), findsOneWidget);
      expect(find.text('J300000004'), findsOneWidget);
    });

    testWidgets('sin resultados: Limpiar filtros vuelve a todas', (
      tester,
    ) async {
      await pumpList(tester, _companyNames);

      await tester.enterText(
        find.byKey(const Key('my_companies_search')),
        'nada que ver',
      );
      await tester.pumpAndSettle();
      expect(find.text('Prueba con otro nombre o con el RIF'), findsOneWidget);

      await tester.tap(find.byKey(const Key('my_companies_clear')));
      await tester.pumpAndSettle();
      expect(find.text('Todas'), findsOneWidget);
      expect(find.text('Zeta Servicios, C.A.'), findsOneWidget);
    });

    testWidgets('tocar una abre la ficha, y la ficha cambia de perfil', (
      tester,
    ) async {
      final switched = await pumpList(tester, _companyNames);

      await tester.tap(find.text('Zeta Servicios, C.A.'));
      await tester.pumpAndSettle();

      expect(find.text('Empresa'), findsOneWidget);
      expect(find.text('RIF J300000000'), findsOneWidget);
      expect(find.text('Tu rol'), findsOneWidget);
      expect(find.text('Accionista'), findsWidgets);
      expect(find.text('Desde'), findsOneWidget);
      expect(find.text('09/03/2024'), findsOneWidget);
      expect(find.byKey(const Key('company_sheet_leave')), findsOneWidget);
      // Fuera hasta tener backend o decision.
      for (final gone in [
        'Pendientes',
        'Marcar como favorita',
        'Con tu rol puedes',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }

      await tester.tap(find.byKey(const Key('company_sheet_switch')));
      await tester.pumpAndSettle();
      expect(switched, ['J300000000']);
      expect(find.byKey(const Key('company_sheet')), findsNothing);
    });

    group('salir de la empresa', () {
      Future<(_Leaving, List<int>)> openLeave(
        WidgetTester tester,
        Result<LeaveCompanyOutcome> outcome, {
        SessionLinks links = SessionLinks.none,
      }) async {
        final repository = _Leaving(_companyNames, outcome);
        final reloads = <int>[];
        await pumpScreen(
          tester,
          const MyCompaniesScreen(onSwitchCompany: _ignore),
          repository: repository,
          links: links,
          reloadLinks: () async {
            reloads.add(1);
            return true;
          },
        );
        await tester.tap(find.text('Zeta Servicios, C.A.'));
        await tester.pumpAndSettle();
        return (repository, reloads);
      }

      testWidgets('confirma con la empresa, sale y relee las empresas', (
        tester,
      ) async {
        final (repository, reloads) = await openLeave(
          tester,
          const Success(LeaveCompanyOutcome.left),
        );

        await tester.tap(find.byKey(const Key('company_sheet_leave')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('company_sheet')), findsNothing);
        expect(
          find.textContaining('Dejarás de ver esta empresa'),
          findsOneWidget,
        );
        expect(find.text('Zeta Servicios, C.A.'), findsWidgets);
        expect(find.text('J300000000'), findsOneWidget);
        expect(repository.left, isEmpty);

        await tester.tap(find.byKey(const Key('leave_company_confirm')));
        await tester.pumpAndSettle();

        expect(repository.left, ['J300000000']);
        expect(reloads, hasLength(1));
        expect(find.text('Saliste de la empresa'), findsOneWidget);
        expect(find.byKey(const Key('leave_company_confirm')), findsNothing);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('cancelar no sale', (tester) async {
        final (repository, reloads) = await openLeave(
          tester,
          const Success(LeaveCompanyOutcome.left),
        );

        await tester.tap(find.byKey(const Key('company_sheet_leave')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('leave_company_cancel')));
        await tester.pumpAndSettle();

        expect(repository.left, isEmpty);
        expect(reloads, isEmpty);
        expect(find.byKey(const Key('leave_company_confirm')), findsNothing);
      });

      testWidgets('si ya no estaba, lo dice y relee', (tester) async {
        final (_, reloads) = await openLeave(
          tester,
          const Success(LeaveCompanyOutcome.notLinked),
        );

        await tester.tap(find.byKey(const Key('company_sheet_leave')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('leave_company_confirm')));
        await tester.pumpAndSettle();

        expect(find.text('Ya no estabas en esta empresa'), findsOneWidget);
        expect(reloads, hasLength(1));
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('el único representante legal no sale', (tester) async {
        final (_, reloads) = await openLeave(
          tester,
          const Success(LeaveCompanyOutcome.onlyLegalRepresentative),
        );

        await tester.tap(find.byKey(const Key('company_sheet_leave')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('leave_company_confirm')));
        await tester.pumpAndSettle();

        expect(find.text('No puedes salir de la empresa'), findsOneWidget);
        expect(
          find.textContaining('Eres su único representante legal'),
          findsOneWidget,
        );
        expect(reloads, isEmpty);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('un fallo muestra el texto del servicio', (tester) async {
        final (_, reloads) = await openLeave(
          tester,
          const Error(NetworkFailure()),
        );

        await tester.tap(find.byKey(const Key('company_sheet_leave')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('leave_company_confirm')));
        await tester.pumpAndSettle();

        expect(find.text('No se pudo completar'), findsOneWidget);
        expect(find.text(const NetworkFailure().message), findsOneWidget);
        expect(reloads, isEmpty);
        await tester.pump(const Duration(seconds: 5));
      });

      testWidgets('dentro de una empresa no se ofrece', (tester) async {
        await openLeave(
          tester,
          const Success(LeaveCompanyOutcome.left),
          links: const SessionLinks(
            origin: SessionOrigin(username: 'vgonzalez'),
          ),
        );

        expect(find.byKey(const Key('company_sheet_switch')), findsOneWidget);
        expect(find.byKey(const Key('company_sheet_leave')), findsNothing);
      });
    });

    testWidgets('sin fecha conocida no hay fila Desde', (tester) async {
      await pumpList(tester, _companyNames);

      await tester.tap(find.text('Ávila Comercial, C.A.'));
      await tester.pumpAndSettle();

      expect(find.text('Tu rol'), findsOneWidget);
      expect(find.text('Desde'), findsNothing);
    });

    testWidgets('con 20 o más: letras y el filtro de Rol', (tester) async {
      await pumpList(tester, many(24));

      expect(find.text('A'), findsOneWidget);
      expect(find.text('B'), findsOneWidget);
      await tester.tap(find.byKey(const Key('my_companies_search_filters')));
      await tester.pumpAndSettle();
      expect(find.text('Filtrar empresas'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('my_companies_role_Representante legal')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ver 12 resultados'), findsOneWidget);
      await tester.tap(find.byKey(const Key('my_companies_filters_apply')));
      await tester.pumpAndSettle();

      expect(find.text('Resultados (12)'), findsOneWidget);
      expect(find.text('Filtros, 1 activos'), findsNothing);
      expect(find.bySemanticsLabel('Filtros, 1 activos'), findsOneWidget);
    });

    testWidgets('el buscador queda fijo y la letra en curso debajo', (
      tester,
    ) async {
      // Una seccion «A» larga: a mitad de ella, la «A» solo se ve si queda
      // fija.
      await pumpList(tester, [
        for (var i = 0; i < 25; i++) 'Aempresa $i, C.A.',
        for (var i = 0; i < 5; i++) 'Bempresa $i, C.A.',
      ], size: const Size(390, 700));

      await tester.drag(find.text('Todas'), const Offset(0, -600));
      await tester.pumpAndSettle();

      final search = tester.getRect(
        find.byKey(const Key('my_companies_search')),
      );
      expect(search.top, greaterThan(0));
      expect(search.bottom, lessThan(260));
      final letter = tester.getRect(find.text('A'));
      expect(letter.top, greaterThanOrEqualTo(search.bottom));
      expect(letter.top, lessThan(search.bottom + 48));
    });
  });

  group('responsive', () {
    final cases = <String, Widget>{
      'ProfileScreen': const ProfileScreen(actions: []),
      'BiometricAccessScreen': const BiometricAccessScreen(),
      'EditProfileScreen': const EditProfileScreen(),
      'EditProfileScreen con error': const EditProfileScreen(
        errorMessage:
            'Ya actualizó sus datos recientemente. Podrá modificarlos '
            'nuevamente a partir del 13/11/2026 a las 10:15.',
      ),
      'LinkedCompaniesScreen': const LinkedCompaniesScreen(),
      'MyCompaniesScreen': const MyCompaniesScreen(onSwitchCompany: _ignore),
      'FiscalAddressScreen': const FiscalAddressScreen(),
      'FiscalAddressScreen sin permiso': const FiscalAddressScreen(
        otherBlockedMessage:
            'Tu cargo en la empresa no permite cambiar sus datos ni '
            'registrar sucursales.',
      ),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'EditProfileScreen con los tres datos cerrados entra en 320px con '
      'tipografía al 160%',
      (tester) async {
        final until = DateTime.parse('2026-11-17T12:12:00-04:00');
        await pumpScreen(
          tester,
          EditProfileScreen(
            now: () => DateTime.parse('2026-11-16T09:00:00-04:00'),
          ),
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
          contacts: _FixedContact(
            null,
            ContactChangeAvailability({
              ContactKind.email: until,
              ContactKind.phone: until,
              ContactKind.secondaryPhone: until,
            }),
          ),
        );

        expect(find.byKey(const Key('edit_profile_email_locked')), findsOne);
        expect(find.byKey(const Key('edit_profile_phone_locked')), findsOne);
        expect(
          find.byKey(const Key('edit_profile_secondary_phone_locked')),
          findsOne,
        );
        expect(tester.takeException(), isNull);
      },
    );

    // ProfileScreen es pestaña del shell: la barra inferior consume el inset.
    for (final entry in cases.entries.where((e) => e.key != 'ProfileScreen')) {
      testWidgets('${entry.key} no queda bajo la barra de navegación', (
        tester,
      ) async {
        simulateNavigationBar(tester);
        await pumpScreen(
          tester,
          entry.value,
          surfaceSize: const Size(360, 640),
        );

        expectListsClearNavigationBar(tester);
      });
    }
  });
}

void _ignore(String _) {}
