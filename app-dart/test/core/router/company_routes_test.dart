import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';
import 'package:seniat/features/auth/domain/entities/user_role.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';
import 'package:seniat/features/home/data/home_repository_impl.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/demo_company_access_repository.dart';
import 'package:seniat/features/onboarding/data/fake_legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/data/fake_onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/company_access_repository.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_account_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_link_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_not_activated_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_rif_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_session_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';

import '../../support/fake_address_catalogs.dart';
import '../../support/fake_company_catalogs.dart';
import '../../support/in_memory_device_flags.dart';
import '../../support/in_memory_secure_storage.dart';
import '../../support/tiny_png.dart';

/// Sin sesion abierta por defecto: las pantallas de ingreso consultan
/// `session/active` antes de `signin`, y un mock sin respuesta reventaria.
class _MockAuthRepository extends Mock implements AuthRepository {
  _MockAuthRepository() {
    when(
      () => hasActiveSession(any()),
    ).thenAnswer((_) async => const Success(false));
  }
}

/// Desafio siempre listo: el acceso empresarial monta el captcha real, y con
/// el provider real la pantalla quedaria esperando la red.
class _FakeCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

const _user = User(
  id: 1,
  username: 'v1111111111',
  roles: [UserRole.contribuyente],
);

/// Monta la app con el router real, ya con sesion, sobre storage en memoria.
/// Registra los cambios de perfil pedidos, sin hacerlos.
/// Activacion que responde lo que diga el test.
class _Gate implements CompanyActivationGate {
  _Gate(this.next);

  Result<bool> next;
  final asked = <String>[];

  @override
  Future<Result<bool>> isActivated(String rif) async {
    asked.add(rif);
    return next;
  }
}

/// Cambio de perfil que de verdad vuelve a la cuenta personal, sin overlay.
class _LeavingSwitch extends ProfileSwitchNotifier {
  _LeavingSwitch({this.succeeds = true});

  final bool succeeds;
  int left = 0;

  @override
  Future<bool> leaveCompany() async {
    left++;
    if (!succeeds) return false;
    return (await ref.read(authProvider.notifier).back()).isSuccess;
  }
}

class _SpySwitch extends ProfileSwitchNotifier {
  final selected = <ActiveProfile>[];

  @override
  ProfileSwitchState build() => const ProfileSwitchIdle();

  @override
  Future<bool> select(ActiveProfile target, {bool entering = false}) async {
    selected.add(target);
    return true;
  }
}

/// `01-identificacion` que responde lo que el test le pida y recuerda por
/// que serial se le pregunto. Por defecto, la cedula no paso por SAIME.
class _Identification extends Mock implements OnboardingSessionRepository {
  _Identification([this.response = const Error(NotFoundFailure())]);

  final Result<IdentityLookup> response;
  final asked = <String>[];

  @override
  Future<Result<IdentityLookup>> identify({
    required IdentityDocument document,
  }) async {
    asked.add(document.serial);
    return response;
  }
}

class _FailingAccess implements CompanyAccessRepository {
  @override
  CompanyAccessStanding? standingFor(String number) =>
      const DemoCompanyAccessRepository().standingFor(number);

  @override
  CompanyTestPerson? testPersonFor(String number) =>
      const DemoCompanyAccessRepository().testPersonFor(number);

  @override
  Future<Result<List<CatalogOption>>> requestableRoles() =>
      const DemoCompanyAccessRepository().requestableRoles();

  @override
  Future<Result<CompanyStanding>> standingIn(String companyRif) async =>
      const Success(CompanyStanding(CompanyAccessStanding.unlinked));

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async => const Error(NetworkFailure(message: 'Sin conexión'));

  /// Lo que responde [answerInvitation].
  Result<InvitationAnswer> invitationAnswer = const Success(
    InvitationAnswer.answered,
  );

  /// Las respuestas a invitaciones: id y si acepta.
  final answers = <(int, bool)>[];

  @override
  Future<Result<InvitationAnswer>> answerInvitation(
    int requestId, {
    required bool accept,
  }) async {
    answers.add((requestId, accept));
    return invitationAnswer;
  }
}

/// Relaciones de la persona: responde en orden lo que se le dio (lo ultimo
/// se repite) y cuenta las consultas. Las cedulas de prueba siguen simuladas.
class _StandingAccess extends _FailingAccess {
  _StandingAccess(List<Result<CompanyStanding>> results)
    : _results = [...results];

  final List<Result<CompanyStanding>> _results;
  final asked = <String>[];

  @override
  Future<Result<CompanyStanding>> standingIn(String companyRif) async {
    asked.add(companyRif);
    return _results.length > 1 ? _results.removeAt(0) : _results.single;
  }
}

/// Relaciones como [_StandingAccess], y la solicitud responde [answer].
class _StandingAnsweringAccess extends _StandingAccess {
  _StandingAnsweringAccess(super.results, this.answer);

  final AccessRequestResult answer;
  final sent = <CatalogOption>[];

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async {
    sent.add(role);
    return Success(answer);
  }
}

/// Responde la solicitud con lo que se le dio.
class _AnsweringAccess extends _FailingAccess {
  _AnsweringAccess(this.answer);

  final AccessRequestResult answer;
  final sent = <CatalogOption>[];

  @override
  Future<Result<AccessRequestResult>> requestAccess({
    required String companyRif,
    required CatalogOption role,
  }) async {
    sent.add(role);
    return Success(answer);
  }
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  ProfileSwitchNotifier? switcher,
  OnboardingSessionRepository? identification,
  LegalOnboardingRepository? legal,
  CompanyAccessRepository? access,
  User user = _user,
  Future<bool> Function()? reloadLinks,
  SessionLinks? links,
  _Gate? gate,
  _MockAuthRepository? authRepository,
  bool restored = false,
}) async {
  final repository = authRepository ?? _MockAuthRepository();
  when(repository.currentUser).thenAnswer((_) async => Success(user));

  final container = ProviderContainer(
    overrides: [
      identityRecoveryRepositoryProvider.overrideWithValue(null),
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      // Bienvenida ya vista: llegan al login desde el splash.
      deviceFlagsProvider.overrideWithValue(InMemoryDeviceFlags.welcomeSeen()),
      authRepositoryProvider.overrideWithValue(repository),
      captchaProvider.overrideWith(_FakeCaptcha.new),
      homeRepositoryProvider.overrideWithValue(
        const DemoHomeRepository(latency: Duration.zero),
      ),
      if (switcher != null) profileSwitchProvider.overrideWith(() => switcher),
      if (links != null) sessionLinksProvider.overrideWithValue(links),
      if (gate != null) companyActivationGateProvider.overrideWithValue(gate),
      if (reloadLinks != null)
        sessionLinksReloadProvider.overrideWithValue(reloadLinks),
      // El panel pregunta si la persona ya paso por SAIME: con el real, la
      // consulta saldria a la red.
      onboardingSessionRepositoryProvider.overrideWithValue(
        identification ?? _Identification(),
      ),
      legalOnboardingRepositoryProvider.overrideWithValue(
        legal ?? FakeLegalOnboardingRepository(latency: Duration.zero),
      ),
      companyCatalogRepositoryProvider.overrideWithValue(
        FakeCompanyCatalogs(),
      ),
      addressCatalogRepositoryProvider.overrideWithValue(
        FakeAddressCatalogs(),
      ),
      // The real repository needs USE_FAKE_AUTH off; tests want the demo.
      companyAccessRepositoryProvider.overrideWithValue(
        access ?? const DemoCompanyAccessRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);

  await container
      .read(appPreferencesProvider)
      .saveNotificationChoice(categories: const {});
  if (restored) {
    await container
        .read(tokenStoreProvider)
        .save(const AuthTokens(accessToken: 'jwt-empresa'));
  }
  await container.read(sessionControllerProvider).restore();
  await container.read(appPreferencesProvider).restore();

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: ref.watch(goRouterProvider),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Cuenta personal de la persona de SAREN (`V-15062033`).
const _sarenAccount = User(
  id: 2,
  username: 'v150620330',
  roles: [UserRole.contribuyente],
  idNumber: '15062033',
);

/// Cuenta personal de otra persona, ajena a la cedula del panel.
const _otherAccount = User(
  id: 3,
  username: 'v267778880',
  roles: [UserRole.contribuyente],
  idNumber: '26777888',
);

/// Abre la sesion como la deja un login: el token y despues `/me`, que
/// responde el usuario con que se monto la app.
Future<void> _signIn(
  ProviderContainer container, {
  OnboardingRequirement onboarding = OnboardingRequirement.none,
}) async {
  await container
      .read(sessionControllerProvider)
      .onAuthenticated(
        const AuthTokens(accessToken: 'jwt-persona'),
        onboarding: onboarding,
      );
  container.invalidate(authProvider);
  await container.read(authProvider.future);
}

/// Ruta en la que esta parado el router.
///
/// Se lee del **ultimo match** y no de `currentConfiguration.uri`: esa URI se
/// queda en la ultima navegacion declarativa, asi que un `push` no la mueve y
/// la asercion pasaria a comparar la pantalla anterior.
String _location(ProviderContainer container) => container
    .read(goRouterProvider)
    .routerDelegate
    .currentConfiguration
    .last
    .matchedLocation;

Future<void> _go(
  WidgetTester tester,
  ProviderContainer container,
  String location,
) async {
  container.read(goRouterProvider).go(location);
  await tester.pumpAndSettle();
}

/// Solicitud pendiente en otra empresa que la del flujo.
const _otherCompanyRequest = PendingCompanyRequest(
  rif: 'J000000099',
  legalName: 'OTRA EMPRESA CA',
  document: 'V-15062033',
  role: 'Socio',
);

/// En "Solicite acceso", pide el cargo de socio y envia.
/// Envia la solicitud de acceso. Desde T1 MR 2 solo se pide el 06, que
/// llega elegido.
Future<void> _requestAccess(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('company_request_submit')));
  await tester.tap(find.byKey(const Key('company_request_submit')));
  await tester.pumpAndSettle();
}

/// Persona que SAREN registra en la empresa del camino B.
const _sarenPerson = AuthorizedPerson(
  id: 'V-15062033',
  fullName: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
  role: 'Accionista',
  source: AuthorizedPersonSource.saren,
  idNumber: '15062033',
);

/// La empresa de SAREN con exactamente [people].
SarenCompany _sarenWith(List<AuthorizedPerson> people) =>
    SarenCompany(profile: CompanyDemoSource.sarenCompany, people: people);

/// Escribe [idNumber] en el panel y toca continuar.
Future<void> _writeId(WidgetTester tester, String idNumber) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('authorized_identity_field')),
      matching: find.byType(EditableText),
    ),
    idNumber,
  );
  await tester.pump();
  await tester.tap(find.byKey(const Key('authorized_identity_submit')));
  await tester.pumpAndSettle();
}

void main() {
  group('el camino A empalma con el onboarding de persona natural', () {
    testWidgets('el boton del panel anuncia el login de la persona', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser)
        ..openExistingCompany();

      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(
          CompanyRoutes.panel,
          CompanySituation.existingUser,
        ),
      );

      // En el camino A lo que sigue a la cedula es el login personal.
      expect(find.text('Verificar cédula'), findsOneWidget);
      expect(find.text('Confirmar y continuar con mi correo'), findsNothing);
    });

    testWidgets('una cedula escrita lleva al login de la persona', (
      tester,
    ) async {
      const enteredId = '26777888';
      final identification = _Identification(
        const Success(IdentityLookup(registered: false, verified: true)),
      );
      final container = await _pumpApp(
        tester,
        identification: identification,
      );

      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser)
        ..openExistingCompany();
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(
          CompanyRoutes.panel,
          CompanySituation.existingUser,
        ),
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('authorized_identity_field')),
          matching: find.byType(EditableText),
        ),
        enteredId,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('authorized_identity_submit')));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      expect(
        container.read(companyOnboardingProvider).person?.idNumber,
        enteredId,
      );
      // Antes del login ya se pregunto si esta en el padron.
      expect(identification.asked, ['V-$enteredId']);
      // Escribir la cedula no prueba nada: el flujo natural no se siembra
      // hasta que la persona inicia sesion con su usuario y esa cuenta se
      // valida contra la cedula y la empresa.
      expect(container.read(onboardingProvider).idNumber, isEmpty);
      expect(
        _location(container),
        CompanyRoutes.pathFor(
          CompanyRoutes.operatorLogin,
          CompanySituation.existingUser,
        ),
      );
    });

    testWidgets('quien opera con su propia sesion entra a la empresa', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await _pumpApp(tester, switcher: switcher);
      // La sesion de la persona, como la deja su login en el camino A.
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.personal,
          );
      container.read(onboardingProvider.notifier)
        ..startAsCompanyOperator(companyRif: 'J000000022')
        ..setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      // Sin marca local: la sesion de switch entra directo por si sola.
      expect(
        container
            .read(appPreferencesProvider)
            .hasCompletedOnboarding(
              'J000000022',
            ),
        isFalse,
      );
      expect(switcher.selected, [
        const CompanyProfileSelection('J000000022'),
      ]);
      expect(_location(container), Routes.home);
      expect(container.read(onboardingProvider).switchToCompanyRif, isNull);
    });

    testWidgets('un recorrido personal sigue cayendo en el Inicio personal', (
      tester,
    ) async {
      final container = await _pumpApp(tester);

      container
          .read(onboardingProvider.notifier)
          .setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(container.read(activeProfileProvider), const PersonalProfile());
    });
  });

  group('el camino B sigue como el A, sin empresa a la que cambiarse', () {
    // La empresa recien sale de SAREN: no esta inscrita en el SENIAT. La
    // persona escribe su cedula, inicia sesion con su usuario y hace su
    // onboarding de persona natural, igual que en el camino A. Lo unico que
    // cambia es el final: se queda en su Inicio personal.

    /// Deja el flujo del RIF con la empresa de SAREN ya encontrada.
    void openSarenCompany(ProviderContainer container) {
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(CompanyDemoSource.sarenRecord);
    }

    testWidgets('la búsqueda del RIF recibe el proceso de activación', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.rif, CompanySituation.newRif),
      );

      final screen = tester.widget<CompanyRifScreen>(
        find.byType(CompanyRifScreen),
      );
      expect(screen.process.name, companyActivationProcess.name);
      expect(screen.process.total, 5);
    });

    testWidgets('la cedula del panel pregunta si ya paso por SAIME', (
      tester,
    ) async {
      final identification = _Identification(
        const Success(IdentityLookup(registered: false, verified: true)),
      );
      final container = await _pumpApp(
        tester,
        identification: identification,
      );
      openSarenCompany(container);
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      final person = CompanyDemoSource.sarenPeople[1];
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('authorized_identity_field')),
          matching: find.byType(EditableText),
        ),
        person.idNumber,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('authorized_identity_submit')));
      await tester.pumpAndSettle();

      expect(identification.asked, ['V-${person.idNumber}']);
      // Lo que sigue a la cedula es el login de la persona, haya pasado o no
      // por SAIME, igual que en el camino A.
      expect(
        _location(container),
        CompanyRoutes.pathFor(
          CompanyRoutes.operatorLogin,
          CompanySituation.newRif,
        ),
      );
    });

    testWidgets('el boton del panel anuncia el usuario personal', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      openSarenCompany(container);

      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      expect(find.text('Verificar cédula'), findsOneWidget);
    });

    testWidgets('el RIF entra al panel sin mostrar la empresa', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      openSarenCompany(container);

      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      // Antes de validar a la persona no se muestra nada de la empresa
      // (2026-10-29): solo el RIF que ella misma escribio.
      expect(
        find.text(CompanyDemoSource.sarenCompany.legalName),
        findsNothing,
      );
      expect(
        find.text('RIF ${CompanyDemoSource.sarenCompany.rif}'),
        findsOneWidget,
      );
      expect(find.text('Identifica quién ingresa'), findsOneWidget);
    });

    testWidgets('el panel recibe las personas que trajo SAREN', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(_sarenWith(const [_sarenPerson]));

      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      await _writeId(tester, _sarenPerson.idNumber);

      expect(container.read(companyOnboardingProvider).person, _sarenPerson);
      expect(
        _location(container),
        CompanyRoutes.pathFor(
          CompanyRoutes.operatorLogin,
          CompanySituation.newRif,
        ),
      );
    });

    testWidgets('sin personas en SAREN nadie sigue: todos solicitan acceso', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(_sarenWith(const []));
      final panelPath = CompanyRoutes.pathFor(
        CompanyRoutes.panel,
        CompanySituation.newRif,
      );
      await _go(tester, container, panelPath);

      await _writeId(tester, _sarenPerson.idNumber);

      expect(find.text('Usuario no identificado'), findsOneWidget);
      expect(container.read(companyOnboardingProvider).opensRequest, isTrue);
    });

    testWidgets('la cedula que SAREN tiene sigue al login, sin pista demo', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(_sarenWith(const [_sarenPerson]));
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      await _writeId(tester, _sarenPerson.idNumber);

      expect(
        _location(container),
        CompanyRoutes.pathFor(
          CompanyRoutes.operatorLogin,
          CompanySituation.newRif,
        ),
      );
      expect(container.read(companyOnboardingProvider).person, _sarenPerson);
      final login = tester.widget<OnboardingFlowLogin>(
        find.byType(OnboardingFlowLogin),
      );
      expect(login.demoHint, isNull);
    });

    testWidgets('fuera del SAREN va al estado de la cuenta', (tester) async {
      final container = await _pumpApp(
        tester,
        identification: _Identification(
          const Success(
            IdentityLookup(
              registered: true,
              verified: true,
              taxpayer: IdentifiedTaxpayer(
                givenName: 'PEDRO',
                surname: 'PEREZ',
                rif: 'V123456784',
              ),
            ),
          ),
        ),
      );
      openSarenCompany(container);
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      await _writeId(tester, '12345678');

      expect(
        find.text('Inicia sesión con tu cuenta personal'),
        findsOneWidget,
      );
      final data = container.read(companyOnboardingProvider);
      expect(data.accessStanding, CompanyAccessStanding.unlinked);
      expect(data.isTestPerson, isFalse);
    });

    testWidgets('fuera del SAREN y del padron es usuario no identificado', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        identification: _Identification(),
      );
      openSarenCompany(container);
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );

      await _writeId(tester, '12345678');

      expect(find.text('Usuario no identificado'), findsOneWidget);
      await tester.tap(find.text('Volver a identificación'));
      await tester.pumpAndSettle();
      expect(find.text('Identifica quién ingresa'), findsOneWidget);
    });

    testWidgets(
      'fuera del SAREN, en el padron y sin verificarse pide iniciar sesion',
      (tester) async {
        // La respuesta real de dev (2026-11-10): sin `taxpayer`, pero en el
        // padron. Antes se leia como "no registrada".
        final container = await _pumpApp(
          tester,
          identification: _Identification(
            const Success(IdentityLookup(registered: true, verified: false)),
          ),
        );
        openSarenCompany(container);
        await _go(
          tester,
          container,
          CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
        );

        await _writeId(tester, '12345678');

        expect(find.text('Usuario no identificado'), findsNothing);
        expect(
          find.text('Inicia sesión con tu cuenta personal'),
          findsOneWidget,
        );
      },
    );

    testWidgets('en el B el panel y la cuenta no revelan la empresa', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      openSarenCompany(container);
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(CompanyRoutes.panel, CompanySituation.newRif),
      );
      final legalName = CompanyDemoSource.sarenRecord.profile.legalName;

      expect(find.text('Empresa con RIF'), findsOneWidget);
      expect(find.textContaining(legalName), findsNothing);

      await _writeId(tester, '33333333');

      expect(find.text('Empresa con RIF'), findsOneWidget);
      expect(find.textContaining(legalName), findsNothing);
    });

    testWidgets('quien opera con su propia sesion queda en su Inicio', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await _pumpApp(tester, switcher: switcher);
      // La sesion de la persona, como la deja su login en el camino B.
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.personal,
          );
      openSarenCompany(container);
      container.read(onboardingProvider.notifier)
        ..startAsCompanyOperator(companyRif: null)
        ..setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      // La empresa todavia no esta inscrita: no hay cambio de perfil ni marca
      // de empresa activada, y los dos flujos quedan en cero.
      expect(switcher.selected, isEmpty);
      expect(
        container
            .read(appPreferencesProvider)
            .hasCompletedOnboarding(
              rawRif(CompanyDemoSource.sarenCompany.rif),
            ),
        isFalse,
      );
      expect(_location(container), Routes.home);
      expect(container.read(activeProfileProvider), const PersonalProfile());
      expect(container.read(companyOnboardingProvider).company, isNull);
    });
  });

  group('las cedulas de prueba del panel', () {
    Future<ProviderContainer> openPanel(
      WidgetTester tester,
      _Identification identification,
    ) async {
      final container = await _pumpApp(tester, identification: identification);
      final notifier = container.read(companyOnboardingProvider.notifier);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      await _go(
        tester,
        container,
        CompanyRoutes.pathFor(
          CompanyRoutes.panel,
          CompanySituation.existingUser,
        ),
      );
      return container;
    }

    String path(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.existingUser);

    for (final (number, pattern) in [
      ('11111111', CompanyRoutes.operatorLogin),
      ('22222222', Routes.forgotInfo),
      ('33333333', CompanyRoutes.accountCheck),
      ('44444444', Routes.forgotInfo),
      ('55555555', CompanyRoutes.operatorLogin),
      ('66666666', CompanyRoutes.operatorLogin),
    ]) {
      testWidgets('$number no consulta el SAIME y va a su destino', (
        tester,
      ) async {
        final identification = _Identification();
        final container = await openPanel(tester, identification);

        await _writeId(tester, number);

        expect(
          _location(container),
          pattern.startsWith('/forgot') ? pattern : path(pattern),
        );
        expect(identification.asked, isEmpty);
        expect(container.read(companyOnboardingProvider).isTestPerson, isTrue);
      });
    }

    testWidgets('33333333 sigue al login desde el estado de la cuenta', (
      tester,
    ) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, '33333333');

      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.operatorLogin));
    });

    OnboardingFlowLogin loginOf(WidgetTester tester) =>
        tester.widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin));

    Future<ProviderContainer> loggedIn(
      WidgetTester tester,
      String number, {
      _SpySwitch? switcher,
      LegalOnboardingRepository? legal,
      CompanyAccessRepository? access,
      OnboardingRequirement onboarding = OnboardingRequirement.none,
      PendingCompanyRequest? earlier,
    }) async {
      final container = await _pumpApp(
        tester,
        switcher: switcher,
        legal: legal,
        access: access,
      );
      if (earlier != null) {
        container.read(pendingCompanyRequestsProvider.notifier).record(earlier);
      }
      await container
          .read(companyOnboardingProvider.notifier)
          .identifyCompany(
            username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
            password: FakeAuthRemoteDataSource.demoPassword,
          );
      await _go(tester, container, path(CompanyRoutes.panel));
      await _writeId(tester, number);
      if (find.byType(OnboardingFlowLogin).evaluate().isEmpty) {
        await tester.tap(
          find.byKey(const Key('company_account_check_continue')),
        );
        await tester.pumpAndSettle();
      }
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: onboarding,
          );
      loginOf(tester).onAuthenticated(onboarding);
      await tester.pump();
      await tester.pump();
      return container;
    }

    testWidgets('el login usa los textos del prototipo', (tester) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, '11111111');

      expect(_location(container), path(CompanyRoutes.operatorLogin));
      // El paso del proceso, como el diseno (PRO-12).
      expect(find.text('Paso 3 de 4'), findsOneWidget);
      expect(find.text('Cuenta de persona natural'), findsNothing);
      expect(find.text('Usa tu cuenta de persona natural'), findsOneWidget);
      expect(
        find.text(
          'Ingresa tu usuario personal y tu clave, no los de la empresa.',
        ),
        findsOneWidget,
      );
      expect(find.text('Usuario personal'), findsOneWidget);
      expect(find.text('Acceso empresarial'), findsWidgets);
    });

    /// Del panel a «Es usted»: la cedula enmascarada, sin captcha, y el
    /// rostro simulado de la cedula de prueba.
    Future<ProviderContainer> toRecoveredData(
      WidgetTester tester,
      String number,
    ) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, number);
      expect(find.text('Tu cédula asociada a la cuenta'), findsOneWidget);
      expect(find.byKey(const Key('login_captcha_field')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const Key('identity_validate_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('identity_validate_button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Validar mi rostro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validar mi rostro'));
      // El repositorio simulado de la recuperacion no se llama: la persona
      // de prueba llega sin esperar.
      await tester.pumpAndSettle();
      return container;
    }

    /// Termina «Recuperar mis datos» como lo hace su final: saca sus
    /// paginas y le devuelve el RIF a quien lo abrio.
    Future<void> finishRecovery(
      WidgetTester tester,
      ProviderContainer container,
      String rif,
    ) async {
      final router = container.read(goRouterProvider)..pop();
      await tester.pumpAndSettle();
      router.pop(rif);
      await tester.pumpAndSettle();
    }

    testWidgets('44444444 activa su cuenta con sus datos de prueba', (
      tester,
    ) async {
      final container = await toRecoveredData(tester, '44444444');

      expect(find.text('Hola Diego'), findsOneWidget);
      expect(find.text('diego.zamora@correo.com'), findsOneWidget);
      final flow = container.read(accountRecoveryFlowProvider);
      expect(flow.company?.linked, isFalse);
      expect(flow.person?.rif, 'V444444444');
    });

    testWidgets('22222222 ve su cédula enmascarada y entra a la empresa', (
      tester,
    ) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, '22222222');

      expect(find.text('Br••• Sa•••••'), findsOneWidget);
      expect(find.text('Usuario V22•••••22'), findsOneWidget);
      expect(find.text('V-22.•••.222'), findsOneWidget);
      expect(find.text('Acceso empresarial'), findsWidgets);
      expect(container.read(accountRecoveryFlowProvider).company?.linked, true);
    });

    testWidgets('al terminar vuelve al login sin escribir el RIF', (
      tester,
    ) async {
      final container = await toRecoveredData(tester, '44444444');
      await finishRecovery(tester, container, 'V444444444');

      expect(_location(container), path(CompanyRoutes.operatorLogin));
      expect(
        container.read(companyOnboardingProvider).personalAccountReady,
        isTrue,
      );
      final field = find.descendant(
        of: find.byKey(const Key('onboarding_login_user')),
        matching: find.byType(EditableText),
      );
      // La recuperacion devuelve el RIF, que ya no es el usuario.
      expect(tester.widget<EditableText>(field).controller.text, isEmpty);
    });

    testWidgets('con su cuenta lista, el login no repite el onboarding', (
      tester,
    ) async {
      final container = await toRecoveredData(tester, '44444444');
      await finishRecovery(tester, container, 'V444444444');

      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.personal,
          );
      loginOf(tester).onAuthenticated(OnboardingRequirement.personal);
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.accessRequest));
    });

    testWidgets('prueba: entra con una cuenta que no es esa cedula', (
      tester,
    ) async {
      await openPanel(tester, _Identification());
      await _writeId(tester, '11111111');

      final failure = loginOf(tester).gate!(
        const User(
          id: 1,
          username: 'otra',
          roles: [UserRole.contribuyente],
          idNumber: '26777888',
        ),
        OnboardingRequirement.none,
      );

      expect(failure, isNull);
    });

    testWidgets('prueba: la cuenta de una empresa se rechaza', (tester) async {
      await openPanel(tester, _Identification());
      await _writeId(tester, '11111111');

      final failure = loginOf(tester).gate!(
        const User(
          id: 1,
          username: 'empresa',
          roles: [UserRole.contribuyente],
          taxpayer: TaxpayerIdentity(
            rif: 'J313371661',
            displayName: 'EXICOL',
            personhood: Personhood.legal,
          ),
        ),
        OnboardingRequirement.none,
      );

      expect(failure?.message, contains('cuenta de una empresa'));
    });

    testWidgets('cedula real: la cuenta de otra persona se rechaza en usted', (
      tester,
    ) async {
      await openPanel(tester, _Identification());
      await _writeId(tester, '12345678');
      // Fuera de las personas de SAREN pasa antes por su cuenta.
      await tester.tap(find.byKey(const Key('company_account_check_continue')));
      await tester.pumpAndSettle();

      final failure = loginOf(tester).gate!(
        const User(
          id: 1,
          username: 'otra',
          roles: [UserRole.contribuyente],
          idNumber: '26777888',
        ),
        OnboardingRequirement.none,
      );

      const message =
          'El usuario no corresponde a la cuenta personal de la cédula '
          'V-12345678.';
      expect(failure?.message, message);
      // Va bajo el campo del usuario, no en el banner (PRO-12).
      expect(
        (failure! as ValidationFailure).fieldErrors[OnboardingLoginScreen
            .usernameField],
        [message],
      );
    });

    testWidgets('test_cedula_never_links', (tester) async {
      final legal = _CountingLegal();
      final switcher = _SpySwitch();
      await loggedIn(tester, '11111111', legal: legal, switcher: switcher);
      await tester.pumpAndSettle();

      expect(legal.links, 0);
      expect(legal.activations, 0);
      expect(switcher.selected, hasLength(1));
    });

    testWidgets('33333333 sin onboarding pendiente va a la solicitud', (
      tester,
    ) async {
      final legal = _CountingLegal();
      final container = await loggedIn(tester, '33333333', legal: legal);
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.accessRequest));
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('prueba con onboarding pendiente no usa la cedula de prueba', (
      tester,
    ) async {
      // Su onboarding es el de cualquier persona con la sesion abierta: el
      // recorrido de la reactivacion, que busca su cedula en el padron.
      final container = await loggedIn(
        tester,
        '11111111',
        onboarding: OnboardingRequirement.personal,
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(_location(container), AccountRecoveryRoutes.pendingLookup);
      final data = container.read(onboardingProvider);
      expect(data.idNumber, isEmpty);
      expect(data.switchToCompanyRif, isNotNull);
    });

    testWidgets(
      'solicitud enviada termina en el Inicio, con los flujos en cero',
      (
        tester,
      ) async {
        final container = await loggedIn(tester, '33333333');
        await tester.pumpAndSettle();

        // Desde T1 MR 2 solo se pide el 06, que llega elegido.
        await tester.ensureVisible(
          find.byKey(const Key('company_request_submit')),
        );
        await tester.tap(find.byKey(const Key('company_request_submit')));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(
          find.text('Solicitud enviada a la empresa'),
          findsOneWidget,
        );
        expect(find.text('Autorizado uso internet'), findsOneWidget);
        expect(
          container.read(pendingCompanyRequestsProvider).single,
          isA<PendingCompanyRequest>()
              .having((r) => r.role, 'role', 'Autorizado uso internet')
              .having(
                (r) => r.legalName,
                'legalName',
                container.read(companyOnboardingProvider).company?.legalName,
              ),
        );

        await tester.ensureVisible(find.text('Ir a mi inicio'));
        await tester.tap(find.text('Ir a mi inicio'));
        await tester.pumpAndSettle();

        expect(_location(container), Routes.home);
        expect(container.read(companyOnboardingProvider).company, isNull);
      },
    );

    testWidgets('una solicitud que falla no queda registrada', (
      tester,
    ) async {
      final container = await loggedIn(
        tester,
        '33333333',
        access: _FailingAccess(),
      );
      await tester.pumpAndSettle();

      // Desde T1 MR 2 solo se pide el 06, que llega elegido.
      await tester.ensureVisible(
        find.byKey(const Key('company_request_submit')),
      );
      await tester.tap(find.byKey(const Key('company_request_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Sin conexión'), findsOneWidget);
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    testWidgets('AccessRequestSent va a la pendiente con el cargo', (
      tester,
    ) async {
      final access = _AnsweringAccess(const AccessRequestSent('Socio'));
      final container = await loggedIn(tester, '33333333', access: access);
      await tester.pumpAndSettle();

      await _requestAccess(tester);

      expect(access.sent.single.code, '06');
      final uri = container
          .read(goRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri;
      expect(uri.path, path(CompanyRoutes.requestPending));
      expect(uri.queryParameters['rol'], 'Socio');
      expect(
        container.read(pendingCompanyRequestsProvider).firstOrNull?.role,
        'Socio',
      );
    });

    testWidgets('AccessRequestAlreadyAuthorized vuelve a resolver el estado', (
      tester,
    ) async {
      final access = _AnsweringAccess(const AccessRequestAlreadyAuthorized());
      final container = await loggedIn(tester, '33333333', access: access);
      await tester.pumpAndSettle();

      await _requestAccess(tester);

      expect(_location(container), path(CompanyRoutes.accessStanding));
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
    });

    testWidgets('55555555 inicia sesion, ve su estado y va a su Inicio', (
      tester,
    ) async {
      final container = await loggedIn(tester, '55555555');
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.requestPending));
      expect(find.text('Tu solicitud está pendiente'), findsOneWidget);
      expect(find.text('Autorizado'), findsOneWidget);
      expect(
        container.read(pendingCompanyRequestsProvider).firstOrNull?.role,
        'Autorizado',
        reason: 'el Inicio muestra el aviso de la solicitud',
      );

      await tester.ensureVisible(find.text('Ir a mi inicio'));
      await tester.tap(find.text('Ir a mi inicio'));
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
    });

    testWidgets('66666666 rechazada no borra el aviso de otra empresa', (
      tester,
    ) async {
      final container = await loggedIn(
        tester,
        '66666666',
        earlier: _otherCompanyRequest,
      );
      await tester.pumpAndSettle();

      expect(find.text('No fue posible aprobar la solicitud'), findsOneWidget);
      expect(
        container.read(pendingCompanyRequestsProvider),
        [_otherCompanyRequest],
      );
    });

    testWidgets('66666666 inicia sesion y la rechazada va a su Inicio', (
      tester,
    ) async {
      final container = await loggedIn(tester, '66666666');
      await tester.pumpAndSettle();

      expect(find.text('No fue posible aprobar la solicitud'), findsOneWidget);
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
      await tester.tap(find.text('Ir a mi inicio'));
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
    });

    testWidgets('back_without_stack_leaves_the_flow', (tester) async {
      final container = await loggedIn(tester, '33333333');
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.accessRequest));

      // Sin pila: el atras del sistema llama a la flecha, que sale del flujo.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
      expect(tester.takeException(), isNull);
      expect(find.byType(Scaffold), findsWidgets);
    });

    testWidgets('la pendiente recien enviada lleva su proceso y su atras', (
      tester,
    ) async {
      final container = await loggedIn(tester, '33333333');
      await tester.pumpAndSettle();
      // Desde T1 MR 2 solo se pide el 06, que llega elegido.
      await tester.ensureVisible(
        find.byKey(const Key('company_request_submit')),
      );
      await tester.tap(find.byKey(const Key('company_request_submit')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      // En el encabezado y en la etiqueta del estado.
      expect(find.text('Autorización pendiente'), findsNWidgets(2));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
    });

    testWidgets('el login personal pide el usuario, sin letra', (
      tester,
    ) async {
      await openPanel(tester, _Identification());
      await _writeId(tester, '11111111');

      expect(
        tester.widget<AppTextField>(
          find.byKey(const Key('onboarding_login_user')),
        ),
        isA<AppTextField>(),
      );
      expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
    });

    testWidgets('solicitud_never_shows_legal_name', (tester) async {
      final container = await _pumpApp(tester);
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(CompanyDemoSource.sarenRecord);
      final legalName = CompanyDemoSource.sarenRecord.profile.legalName;
      String pathB(String pattern) =>
          CompanyRoutes.pathFor(pattern, CompanySituation.newRif);

      await _go(tester, container, pathB(CompanyRoutes.panel));
      expect(find.textContaining(legalName), findsNothing);

      await _writeId(tester, '12345678');
      expect(find.text('Usuario no identificado'), findsOneWidget);
      expect(find.textContaining(legalName), findsNothing);

      notifier.markUnlisted();
      await _go(tester, container, pathB(CompanyRoutes.accessRequest));
      expect(find.text('Solicita acceso'), findsOneWidget);
      expect(find.textContaining(legalName), findsNothing);

      await _go(tester, container, pathB(CompanyRoutes.requestPending));
      expect(find.text('Solicitud enviada a la empresa'), findsOneWidget);
      expect(find.textContaining(legalName), findsNothing);
    });

    Future<void> finishUpdate(
      WidgetTester tester,
      ProviderContainer container,
    ) async {
      container
          .read(onboardingProvider.notifier)
          .setIdentity(OnboardingDemoSource.identity);
      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
    }

    testWidgets('unlisted_person_requests_after_update', (tester) async {
      // Su propia cuenta: antes de solicitar se consulta su acceso, y la
      // consulta exige que la sesion sea la de la cedula del panel.
      final container = await _pumpApp(tester, user: _sarenAccount);
      await _signIn(container, onboarding: OnboardingRequirement.personal);
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(CompanyDemoSource.sarenRecord)
        ..selectPerson(_sarenPerson)
        ..markUnlisted();
      container
          .read(onboardingProvider.notifier)
          .startAsCompanyOperator(companyRif: null);
      await finishUpdate(tester, container);

      expect(find.text('Solicitar acceso a la empresa'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(find.text('Solicita acceso'), findsOneWidget);
    });

    group('quien no figura en SAREN consulta su acceso antes de solicitar', () {
      String pathB(String pattern) =>
          CompanyRoutes.pathFor(pattern, CompanySituation.newRif);

      /// Camino B: la cedula no esta entre las personas de SAREN y la
      /// persona ya inicio sesion con su cuenta, sin onboarding pendiente.
      Future<ProviderContainer> signedInUnlisted(
        WidgetTester tester,
        _StandingAccess access,
      ) async {
        final container = await _pumpApp(
          tester,
          access: access,
          user: _sarenAccount,
        );
        container.read(companyOnboardingProvider.notifier)
          ..selectSituation(CompanySituation.newRif)
          ..loadCompanyFromSaren(_sarenWith(const []))
          ..selectPerson(_sarenPerson)
          ..markUnlisted();
        await _go(tester, container, pathB(CompanyRoutes.operatorLogin));
        await _signIn(container);
        tester
            .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
            .onAuthenticated(OnboardingRequirement.none);
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();
        return container;
      }

      testWidgets('con una solicitud pendiente no deja pedir otra', (
        tester,
      ) async {
        // `relationship-requests/me` con un PENDING en la empresa: pedir de
        // nuevo era posible antes del 2026-11-12.
        final access = _StandingAccess([
          const Success(
            CompanyStanding(
              CompanyAccessStanding.requestPending,
              role: 'Autorizado uso internet',
            ),
          ),
        ]);
        final container = await signedInUnlisted(tester, access);

        expect(access.asked, hasLength(1));
        expect(_location(container), pathB(CompanyRoutes.requestPending));
        expect(find.text('Tu solicitud está pendiente'), findsOneWidget);
        expect(find.text('Autorizado uso internet'), findsOneWidget);
        expect(find.text('Solicita acceso'), findsNothing);

        await tester.ensureVisible(
          find.byKey(const Key('company_request_go_home')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('company_request_go_home')));
        await tester.pumpAndSettle();
        expect(_location(container), Routes.home);
      });

      testWidgets('sin solicitud ni vínculo, solicita', (tester) async {
        final access = _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        ]);
        final container = await signedInUnlisted(tester, access);

        expect(access.asked, hasLength(1));
        expect(_location(container), pathB(CompanyRoutes.accessRequest));
        expect(find.text('Solicita acceso'), findsOneWidget);
      });

      testWidgets('con el acceso aprobado entra a la empresa', (tester) async {
        final switcher = _SpySwitch();
        final container = await _pumpApp(
          tester,
          access: _StandingAccess([
            const Success(CompanyStanding(CompanyAccessStanding.linked)),
          ]),
          user: _sarenAccount,
          switcher: switcher,
        );
        container.read(companyOnboardingProvider.notifier)
          ..selectSituation(CompanySituation.newRif)
          ..loadCompanyFromSaren(_sarenWith(const []))
          ..selectPerson(_sarenPerson)
          ..markUnlisted();
        await _go(tester, container, pathB(CompanyRoutes.operatorLogin));
        await _signIn(container);
        tester
            .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
            .onAuthenticated(OnboardingRequirement.none);
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.pumpAndSettle();

        // En el B no hay token de la empresa que vincular: entra directo.
        expect(switcher.selected, hasLength(1));
        expect(_location(container), Routes.home);
      });
    });

    testWidgets('activar la cuenta personal vuelve al login sin el RIF', (
      tester,
    ) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, '33333333');
      await tester.tap(find.byKey(const Key('company_account_check_continue')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('onboarding_login_activate_account')),
      );
      await tester.tap(
        find.byKey(const Key('onboarding_login_activate_account')),
      );
      await tester.pumpAndSettle();
      expect(_location(container), OnboardingRoutes.situation);
      expect(
        container.read(companyOnboardingProvider).returnsToCompany,
        isTrue,
      );

      // La reactivacion termina devolviendo el RIF a quien abrio la eleccion.
      container.read(goRouterProvider).pop('V333333333');
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.operatorLogin));
      expect(
        container.read(companyOnboardingProvider).returnsToCompany,
        isFalse,
      );
      final field = find.descendant(
        of: find.byKey(const Key('onboarding_login_user')),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(field).controller.text, isEmpty);
    });

    testWidgets('«Ya tenía usuario» desde la empresa abre la cédula sin '
        'captcha, con la sesión de la empresa (backend fde0049d)', (
      tester,
    ) async {
      final container = await openPanel(tester, _Identification());
      await _writeId(tester, '33333333');
      await tester.tap(find.byKey(const Key('company_account_check_continue')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('onboarding_login_activate_account')),
      );
      await tester.tap(
        find.byKey(const Key('onboarding_login_activate_account')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('situation_existing_card')));
      await tester.pumpAndSettle();

      final token = container
          .read(companyOnboardingProvider)
          .legalIdentification
          ?.token;
      expect(token, isNotNull);
      final flow = container.read(accountRecoveryFlowProvider);
      expect(flow.reactivating, isTrue);
      expect(flow.companySessionToken, token);
      expect(
        container.read(accountRecoveryFlowProvider.notifier).opensWithCompany,
        isTrue,
      );

      await tester.tap(find.byKey(const Key('recover_data_start')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cedula_manual_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_captcha_field')), findsNothing);
    });

    testWidgets('quien activa su cuenta desde la empresa sigue con ella', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(const AuthTokens(accessToken: 'jwt-persona'));
      final notifier = container.read(companyOnboardingProvider.notifier);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      notifier
        ..selectSituation(CompanySituation.existingUser)
        ..selectTestPerson(_sarenPerson, CompanyAccessStanding.unlinked)
        ..markReturnsToCompany(value: true);
      await finishUpdate(tester, container);

      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.accessRequest));
      expect(
        container.read(companyOnboardingProvider).returnsToCompany,
        isFalse,
      );
    });

    testWidgets('33333333 no ve la vinculacion en la revision', (tester) async {
      final container = await loggedIn(
        tester,
        '33333333',
        onboarding: OnboardingRequirement.personal,
      );
      await tester.pump(const Duration(milliseconds: 100));
      container
          .read(onboardingProvider.notifier)
          .setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.review,
          AccountSituation.existingUser,
        ),
      );

      expect(find.text('Vinculación empresarial'), findsNothing);
    });

    testWidgets('vinculada: al terminar entra a la empresa', (tester) async {
      final switcher = _SpySwitch();
      final legal = _CountingLegal();
      final container = await loggedIn(
        tester,
        '11111111',
        onboarding: OnboardingRequirement.personal,
        switcher: switcher,
        legal: legal,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await finishUpdate(tester, container);

      expect(find.text('Ir al inicio'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(switcher.selected, hasLength(1));
      expect(legal.links, 0);
    });

    testWidgets('una cedula cualquiera sigue el camino real', (tester) async {
      final identification = _Identification();
      final container = await openPanel(tester, identification);

      await _writeId(tester, '12345678');

      // La identificacion de demo no trae personas de SAREN: pasa antes por
      // «Inicie sesion con su cuenta personal».
      expect(_location(container), path(CompanyRoutes.accountCheck));
      expect(identification.asked, ['V-12345678']);
      expect(container.read(companyOnboardingProvider).isTestPerson, isFalse);
    });
  });

  group('el camino A pregunta por el vinculo tras el login', () {
    String path(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.existingUser);

    /// Empresa identificada, cedula real de SAREN escrita en el panel y
    /// login personal hecho, sin onboarding pendiente.
    Future<ProviderContainer> signedIn(
      WidgetTester tester, {
      required _StandingAccess access,
      required _CountingLegal legal,
      PendingCompanyRequest? earlier,
    }) async {
      final container = await _pumpApp(
        tester,
        legal: legal,
        access: access,
        user: _sarenAccount,
      );
      if (earlier != null) {
        container.read(pendingCompanyRequestsProvider.notifier).record(earlier);
      }
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      await _go(tester, container, path(CompanyRoutes.panel));
      await _writeId(tester, _sarenPerson.idNumber);
      expect(_location(container), path(CompanyRoutes.operatorLogin));

      await _signIn(container);
      tester
          .widget<OnboardingFlowLogin>(find.byType(OnboardingFlowLogin))
          .onAuthenticated(OnboardingRequirement.none);
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return container;
    }

    Uri uriOf(ProviderContainer container) => container
        .read(goRouterProvider)
        .routerDelegate
        .currentConfiguration
        .uri;

    testWidgets('linked va a la activacion: vincula y activa', (tester) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAccess([
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      ]);
      final container = await signedIn(tester, access: access, legal: legal);
      await tester.pumpAndSettle();

      expect(access.asked, ['J000000022']);
      expect(_location(container), path(CompanyRoutes.activated));
      expect(legal.links, 1);
      expect(legal.activations, 1);
    });

    testWidgets('requestPending va a la pendiente con su cargo y su aviso', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final container = await signedIn(
        tester,
        access: _StandingAccess([
          const Success(
            CompanyStanding(
              CompanyAccessStanding.requestPending,
              role: 'Socio',
            ),
          ),
        ]),
        legal: legal,
      );
      await tester.pumpAndSettle();

      final uri = uriOf(container);
      expect(uri.path, path(CompanyRoutes.requestPending));
      expect(uri.queryParameters['rol'], 'Socio');
      final pending = container
          .read(pendingCompanyRequestsProvider)
          .firstOrNull;
      expect(pending?.role, 'Socio');
      expect(pending?.document, 'V-${_sarenPerson.idNumber}');
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('requestRejected va a la rechazada y borra el aviso', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final container = await signedIn(
        tester,
        access: _StandingAccess([
          const Success(
            CompanyStanding(CompanyAccessStanding.requestRejected),
          ),
        ]),
        legal: legal,
        earlier: const PendingCompanyRequest(
          rif: 'J000000022',
          document: 'V-15062033',
          role: 'Socio',
        ),
      );
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.requestRejected));
      expect(container.read(pendingCompanyRequestsProvider), isEmpty);
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('requestRejected no borra el aviso de otra empresa', (
      tester,
    ) async {
      final container = await signedIn(
        tester,
        access: _StandingAccess([
          const Success(
            CompanyStanding(CompanyAccessStanding.requestRejected),
          ),
        ]),
        legal: _CountingLegal(people: const [_sarenPerson]),
        earlier: _otherCompanyRequest,
      );
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.requestRejected));
      expect(
        container.read(pendingCompanyRequestsProvider),
        [_otherCompanyRequest],
      );
    });

    group('invitationPending', () {
      const invited = Success(
        CompanyStanding(
          CompanyAccessStanding.invitationPending,
          role: 'Socio',
          requestId: 12,
        ),
      );

      testWidgets('va a la invitacion con su cargo, sin vincular', (
        tester,
      ) async {
        final legal = _CountingLegal(people: const [_sarenPerson]);
        final container = await signedIn(
          tester,
          access: _StandingAccess([invited]),
          legal: legal,
        );
        await tester.pumpAndSettle();

        final uri = uriOf(container);
        expect(uri.path, path(CompanyRoutes.invitation));
        expect(uri.queryParameters['rol'], 'Socio');
        expect(uri.queryParameters['id'], '12');
        expect(find.text('Tienes una invitación de esta empresa'), findsOne);
        expect(legal.links, 0);
        expect(legal.activations, 0);
      });

      testWidgets('aceptarla vuelve a consultar y sigue como vinculada', (
        tester,
      ) async {
        final legal = _CountingLegal(people: const [_sarenPerson]);
        final access = _StandingAccess([
          invited,
          const Success(CompanyStanding(CompanyAccessStanding.linked)),
        ]);
        final container = await signedIn(
          tester,
          access: access,
          legal: legal,
        );
        await tester.pumpAndSettle();

        final accept = find.byKey(const Key('company_invitation_accept'));
        await tester.ensureVisible(accept);
        await tester.tap(accept);
        await tester.pumpAndSettle();

        expect(access.answers, [(12, true)]);
        expect(access.asked, hasLength(2));
        expect(_location(container), path(CompanyRoutes.activated));
        expect(legal.links, 1);
        expect(legal.activations, 1);
      });

      testWidgets('un fallo al aceptar se queda en la invitacion', (
        tester,
      ) async {
        final access = _StandingAccess([invited])
          ..invitationAnswer = const Error(
            NetworkFailure(message: 'Sin conexión.'),
          );
        final container = await signedIn(
          tester,
          access: access,
          legal: _CountingLegal(people: const [_sarenPerson]),
        );
        await tester.pumpAndSettle();

        final accept = find.byKey(const Key('company_invitation_accept'));
        await tester.ensureVisible(accept);
        await tester.tap(accept);
        await tester.pumpAndSettle();

        expect(uriOf(container).path, path(CompanyRoutes.invitation));
        expect(find.text('Sin conexión.'), findsOneWidget);
        expect(access.asked, hasLength(1));
      });

      testWidgets('rechazarla confirma sin motivo y sale al inicio', (
        tester,
      ) async {
        final legal = _CountingLegal(people: const [_sarenPerson]);
        final access = _StandingAccess([invited]);
        final container = await signedIn(
          tester,
          access: access,
          legal: legal,
        );
        await tester.pumpAndSettle();

        final reject = find.byKey(const Key('company_invitation_reject'));
        await tester.ensureVisible(reject);
        await tester.tap(reject);
        await tester.pumpAndSettle();
        final confirm = find.byKey(
          const Key('company_invitation_reject_confirm'),
        );
        await tester.tap(confirm);
        await tester.pumpAndSettle();

        expect(access.answers, [(12, false)]);
        expect(_location(container), Routes.home);
        expect(legal.links, 0);
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('ya cancelada por la empresa vuelve a consultar', (
        tester,
      ) async {
        final access =
            _StandingAccess([
                invited,
                const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
              ])
              ..invitationAnswer = const Success(
                InvitationAnswer.noLongerPending,
              );
        final container = await signedIn(
          tester,
          access: access,
          legal: _CountingLegal(people: const [_sarenPerson]),
        );
        await tester.pumpAndSettle();

        final accept = find.byKey(const Key('company_invitation_accept'));
        await tester.ensureVisible(accept);
        await tester.tap(accept);
        await tester.pumpAndSettle();

        expect(_location(container), path(CompanyRoutes.accessRequest));
      });
    });

    testWidgets('unlinked va a solicitar acceso', (tester) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final container = await signedIn(
        tester,
        access: _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        ]),
        legal: legal,
      );
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.accessRequest));
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('un error no navega y Reintentar vuelve a consultar', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAccess([
        const Error(NetworkFailure(message: 'Sin conexión.')),
        const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
      ]);
      final container = await signedIn(tester, access: access, legal: legal);
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.accessStanding));
      expect(find.text('Sin conexión.'), findsOneWidget);
      expect(legal.links, 0);

      await tester.tap(find.byKey(const Key('company_access_standing_retry')));
      await tester.pumpAndSettle();

      expect(access.asked, hasLength(2));
      expect(_location(container), path(CompanyRoutes.accessRequest));
      expect(legal.links, 0);
    });

    testWidgets('una cedula real fuera de SAREN pide iniciar sesion', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        legal: _CountingLegal(people: const [_sarenPerson]),
      );
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '12345678');

      expect(_location(container), path(CompanyRoutes.accountCheck));
      expect(
        tester
            .widget<CompanyAccountCheckScreen>(
              find.byType(CompanyAccountCheckScreen),
            )
            .check,
        CompanyAccountCheck.signIn,
      );
      // SAREN solo elige la pantalla: no decide el vinculo.
      expect(container.read(companyOnboardingProvider).accessStanding, isNull);
    });

    testWidgets('una cedula real de SAREN va al login personal', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        legal: _CountingLegal(people: const [_sarenPerson]),
      );
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, _sarenPerson.idNumber);

      expect(_location(container), path(CompanyRoutes.operatorLogin));
      expect(container.read(companyOnboardingProvider).accessStanding, isNull);
    });

    /// Del login de la empresa a «Activar mi cuenta» y su final: la sesion
    /// es la de [account], sin pasar por el filtro del login personal.
    Future<ProviderContainer> returnFromActivation(
      WidgetTester tester, {
      required User account,
      required _StandingAccess access,
      required _CountingLegal legal,
    }) async {
      final container = await _pumpApp(
        tester,
        legal: legal,
        access: access,
        user: account,
      );
      await _signIn(container);
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      notifier
        ..selectPerson(_sarenPerson)
        ..markReturnsToCompany(value: true);
      container
          .read(onboardingProvider.notifier)
          .setIdentity(OnboardingDemoSource.identity);
      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );

      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('AccessRequestAlreadyAuthorized vuelve a consultar y, '
        'aprobada, vincula y activa', (tester) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAnsweringAccess([
        const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      ], const AccessRequestAlreadyAuthorized());
      final container = await signedIn(tester, access: access, legal: legal);
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.accessRequest));
      expect(legal.links, 0);

      await _requestAccess(tester);

      expect(access.sent, hasLength(1));
      expect(access.asked, hasLength(2));
      expect(_location(container), path(CompanyRoutes.activated));
      expect(legal.links, 1);
      expect(legal.activations, 1);
    });

    testWidgets('AccessRequestAlreadyPending vuelve a consultar y va a la '
        'pendiente con su aviso', (tester) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAnsweringAccess([
        const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        const Success(
          CompanyStanding(CompanyAccessStanding.requestPending, role: 'Socio'),
        ),
      ], const AccessRequestAlreadyPending());
      final container = await signedIn(tester, access: access, legal: legal);
      await tester.pumpAndSettle();

      await _requestAccess(tester);

      expect(access.asked, hasLength(2));
      final uri = uriOf(container);
      expect(uri.path, path(CompanyRoutes.requestPending));
      expect(uri.queryParameters['rol'], 'Socio');
      expect(
        container.read(pendingCompanyRequestsProvider).firstOrNull?.role,
        'Socio',
      );
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('un error ofrece salir al Inicio y limpia el flujo', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final container = await signedIn(
        tester,
        access: _StandingAccess([
          const Error(NetworkFailure(message: 'Sin conexión.')),
        ]),
        legal: legal,
      );
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.accessStanding));

      final exit = find.byKey(const Key('company_access_standing_exit'));
      expect(exit, findsOneWidget);
      expect(find.text('Ir a mi inicio'), findsOneWidget);
      await tester.ensureVisible(exit);
      await tester.tap(exit);
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
      expect(container.read(companyOnboardingProvider).company, isNull);
      expect(legal.links, 0);
    });

    testWidgets('quien activa su cuenta desde la empresa consulta el '
        'vinculo', (tester) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAccess([
        const Success(
          CompanyStanding(CompanyAccessStanding.requestPending, role: 'Socio'),
        ),
      ]);
      final container = await returnFromActivation(
        tester,
        account: _sarenAccount,
        access: access,
        legal: legal,
      );

      expect(access.asked, hasLength(1));
      expect(_location(container), path(CompanyRoutes.requestPending));
      expect(legal.links, 0);
    });

    testWidgets('con la sesion de otra persona no activa ni vincula', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      // La otra persona si esta aprobada: su respuesta no es de la cedula
      // del panel.
      final access = _StandingAccess([
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      ]);
      final container = await returnFromActivation(
        tester,
        account: _otherAccount,
        access: access,
        legal: legal,
      );

      expect(_location(container), path(CompanyRoutes.accessStanding));
      expect(
        find.text(CompanyOnboarding.accountMismatchMessage),
        findsOneWidget,
      );
      expect(access.asked, isEmpty);
      expect(container.read(companyOnboardingProvider).accessStanding, isNull);
      expect(legal.links, 0);
      expect(legal.activations, 0);

      // Reintentar tampoco la deja pasar.
      await tester.tap(find.byKey(const Key('company_access_standing_retry')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.accessStanding));
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });
  });

  group('un recorrido de empresa abandonado', () {
    Future<ProviderContainer> abandoned(
      WidgetTester tester,
      void Function(CompanyOnboarding notifier) leaveBehind,
    ) async {
      final container = await _pumpApp(tester);
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.personal,
          );
      leaveBehind(
        container.read(companyOnboardingProvider.notifier)
          ..selectSituation(CompanySituation.existingUser)
          ..openExistingCompany(),
      );
      // Otra persona hace su onboarding comun despues.
      container.read(onboardingProvider.notifier)
        ..selectSituation(AccountSituation.existingUser)
        ..setIdentity(OnboardingDemoSource.identity);
      return container;
    }

    String onboardingPath(String pattern) => OnboardingRoutes.pathFor(
      pattern,
      AccountSituation.existingUser,
    );

    testWidgets('no lleva a solicitar acceso al terminar', (tester) async {
      final container = await abandoned(
        tester,
        (notifier) => notifier
          ..selectPerson(_sarenPerson)
          ..markUnlisted(),
      );
      await _go(tester, container, onboardingPath(OnboardingRoutes.done));

      expect(find.text('Solicitar acceso a la empresa'), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
    });
  });

  group('los contactos de la activacion', () {
    for (final (situation, name, label) in [
      (CompanySituation.existingUser, 'Acceso empresarial', 'Paso 4 de 4'),
      (CompanySituation.newRif, 'Activación de empresa', 'Paso 5 de 5'),
    ]) {
      testWidgets('llevan el proceso de ${situation.urlSegment}', (
        tester,
      ) async {
        final container = await _pumpApp(tester);
        await _go(
          tester,
          container,
          OnboardingRoutes.companyContactPath(
            OnboardingRoutes.email,
            situation,
          ),
        );

        expect(find.text(name), findsWidgets);
        expect(find.text(label), findsOneWidget);
        expect(find.text('Actualización de datos'), findsNothing);
      });
    }
  });

  group('activacion del camino A por onboarding/legal', () {
    /// La empresa identificada y la persona escrita en el panel, como quedan
    /// antes de su login. Con [approved], ademas, su relacion con la empresa
    /// ya aprobada, como la deja la consulta tras el login.
    Future<void> identified(
      ProviderContainer container, {
      bool approved = false,
    }) async {
      final notifier = container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.existingUser);
      await notifier.identifyCompany(
        username: FakeAuthRemoteDataSource.demoPendingCompanyUsername,
        password: FakeAuthRemoteDataSource.demoPassword,
      );
      notifier.selectPerson(
        const AuthorizedPerson(
          id: 'V-12345678',
          fullName: '',
          role: '',
          source: AuthorizedPersonSource.saren,
          idNumber: '12345678',
        ),
      );
      if (approved) {
        await notifier.resolveAccessStanding(
          accountIdNumber: '12345678',
          accountRif: null,
          accountIsLegalEntity: false,
        );
      }
    }

    /// Relaciones de una persona con la empresa ya aprobada.
    _StandingAccess approvedAccess() => _StandingAccess([
      const Success(CompanyStanding(CompanyAccessStanding.linked)),
    ]);

    /// La sesion de la persona, como la deja su login.
    Future<void> personSignedIn(ProviderContainer container) => container
        .read(sessionControllerProvider)
        .onAuthenticated(
          const AuthTokens(accessToken: 'jwt-persona'),
          onboarding: OnboardingRequirement.none,
        );

    String path(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.existingUser);

    testWidgets('usuario y clave de la empresa llevan al panel', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      container
          .read(companyOnboardingProvider.notifier)
          .selectSituation(CompanySituation.existingUser);
      await _go(tester, container, path(CompanyRoutes.login));

      final credentials = tester.widget<CompanyCredentialsScreen>(
        find.byType(CompanyCredentialsScreen),
      );
      expect(credentials.process.name, companyAccessProcess.name);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('company_access_username')),
          matching: find.byType(EditableText),
        ),
        FakeAuthRemoteDataSource.demoPendingCompanyUsername,
      );
      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        FakeAuthRemoteDataSource.demoPassword,
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.panel));
      expect(
        find.textContaining('INVERSIONES ORINOCO DIGITAL'),
        findsWidgets,
      );
      expect(
        container.read(companyOnboardingProvider).legalIdentification,
        isNotNull,
      );
    });

    testWidgets('el panel no dice que personas registra SAREN', (
      tester,
    ) async {
      final container = await _pumpApp(tester, legal: _WithSarenPeople());
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      expect(find.text('Personas registradas en SAREN'), findsNothing);
      expect(find.text(_sarenPerson.fullName), findsNothing);
      expect(find.text(_sarenPerson.role), findsNothing);
    });

    testWidgets('en la activacion una cedula fuera de SAREN sigue al login '
        'por su cuenta', (tester) async {
      final container = await _pumpApp(tester);
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '99999999');

      expect(_location(container), path(CompanyRoutes.accountCheck));
      await tester.tap(find.byKey(const Key('company_account_check_continue')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.operatorLogin));
      expect(
        container.read(companyOnboardingProvider).person?.idNumber,
        '99999999',
      );
    });

    testWidgets('en la activacion una cedula sin cuenta (NEW_PERSON) es un '
        'usuario no identificado y vuelve al panel', (tester) async {
      final container = await _pumpApp(
        tester,
        legal: _WithNextStep(CompanyPersonNextStep.newPerson),
      );
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '99999999');

      expect(_location(container), path(CompanyRoutes.accountCheck));
      expect(find.text('Usuario no identificado'), findsOneWidget);
      await tester.tap(find.byKey(const Key('company_account_check_continue')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.panel));
    });

    testWidgets('en la activacion una cuenta por activar (OPEN_PROCESS) '
        'empieza su reactivacion sin captcha', (tester) async {
      final legal = _WithNextStep(CompanyPersonNextStep.openProcess);
      final container = await _pumpApp(tester, legal: legal);
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '99999999');

      expect(_location(container), Routes.forgotInfo);
      final flow = container.read(accountRecoveryFlowProvider);
      expect(flow.reactivating, isTrue);
      expect(
        flow.companySessionToken,
        container.read(companyOnboardingProvider).legalIdentification?.token,
      );
      expect(
        container.read(companyOnboardingProvider).returnsToCompany,
        isTrue,
      );
      expect(legal.asked, ['V-99999999']);
    });

    testWidgets('en la activacion una cuenta al dia (SIGN_IN) decide como '
        'antes', (tester) async {
      final container = await _pumpApp(
        tester,
        legal: _WithNextStep(CompanyPersonNextStep.signIn),
      );
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '99999999');

      expect(_location(container), path(CompanyRoutes.accountCheck));
      expect(
        find.text('Inicia sesión con tu cuenta personal'),
        findsOneWidget,
      );
    });

    testWidgets('en la activacion una vinculada aprobada fuera de SAREN va '
        'directo al login, con su nombre', (tester) async {
      final container = await _pumpApp(
        tester,
        legal: _WithLinkedPeople(const [
          LinkedCompanyPerson(
            nationality: 'V',
            idNumber: '99999999',
            fullName: 'ANA GOMEZ',
            relationCode: '06',
            relation: 'Autorizado uso internet',
            authorized: true,
          ),
        ]),
      );
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, '99999999');

      expect(_location(container), path(CompanyRoutes.operatorLogin));
      expect(
        container.read(companyOnboardingProvider).person?.fullName,
        'ANA GOMEZ',
      );
    });

    testWidgets('en la activacion, con vinculadas, figurar en SAREN no '
        'alcanza: sin aprobacion ve la pantalla intermedia', (tester) async {
      final container = await _pumpApp(
        tester,
        legal: _WithLinkedPeople(
          [
            LinkedCompanyPerson(
              nationality: _sarenPerson.nationality,
              idNumber: _sarenPerson.idNumber,
              fullName: _sarenPerson.fullName,
              relationCode: '06',
              relation: 'Autorizado uso internet',
              authorized: false,
            ),
          ],
          people: const [_sarenPerson],
        ),
      );
      await identified(container);
      await _go(tester, container, path(CompanyRoutes.panel));

      await _writeId(tester, _sarenPerson.idNumber);

      expect(_location(container), path(CompanyRoutes.accountCheck));
    });

    testWidgets('al terminar su onboarding consulta el vinculo y activa', (
      tester,
    ) async {
      final access = approvedAccess();
      final container = await _pumpApp(
        tester,
        access: access,
        user: const User(
          id: 4,
          username: 'v123456784',
          roles: [UserRole.contribuyente],
          idNumber: '12345678',
        ),
      );
      await identified(container);
      await _signIn(container, onboarding: OnboardingRequirement.personal);
      container.read(onboardingProvider.notifier)
        ..startAsCompanyOperator(
          companyRif: null,
          companyActivation: CompanySituation.existingUser,
        )
        ..setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      // Sin pantalla de confirmacion (2026-10-29): con la relacion aprobada,
      // la persona se asocia y la empresa se activa de una vez.
      expect(access.asked, hasLength(1));
      expect(_location(container), path(CompanyRoutes.activated));
    });

    testWidgets('sin la relacion aprobada la activacion no vincula', (
      tester,
    ) async {
      final legal = _CountingLegal();
      final container = await _pumpApp(tester, legal: legal);
      await identified(container);
      await personSignedIn(container);
      await _go(tester, container, path(CompanyRoutes.activation));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.activation));
      expect(
        find.text('Tu acceso a la empresa todavía no fue aprobado.'),
        findsOneWidget,
      );
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('sin la relacion aprobada se puede salir al Inicio', (
      tester,
    ) async {
      final legal = _CountingLegal();
      final container = await _pumpApp(tester, legal: legal);
      await identified(container);
      await personSignedIn(container);
      await _go(tester, container, path(CompanyRoutes.activation));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      final exit = find.byKey(const Key('company_activation_exit'));
      expect(exit, findsOneWidget);
      await tester.ensureVisible(exit);
      await tester.tap(exit);
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
      expect(container.read(companyOnboardingProvider).company, isNull);
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('activa la empresa y entra a ella', (tester) async {
      final switcher = _SpySwitch();
      final container = await _pumpApp(
        tester,
        switcher: switcher,
        access: approvedAccess(),
      );
      await identified(container, approved: true);
      await personSignedIn(container);
      await _go(tester, container, path(CompanyRoutes.activation));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.activated));
      expect(find.text('Empresa activada'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_activated_continue')));
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
      expect(switcher.selected, [
        const CompanyProfileSelection('J000000022'),
      ]);
    });

    testWidgets('si faltan contactos los confirma y vuelve a activar', (
      tester,
    ) async {
      final sessions = FakeOnboardingSessionRepository(latency: Duration.zero);
      final document = IdentityDocument.fromParts(
        nationality: 'V',
        number: '12345678',
      );
      // La primera apertura del fake es el 404 de "sin SAIME". Reloj real:
      // el fake espera un `Future.delayed` que el reloj falso no avanza.
      final opened = (await tester.runAsync(() async {
        await sessions.open(document: document);
        return (await sessions.open(document: document)).valueOrNull!;
      }))!;
      final legal = _ContactsFirst(opened);
      final container = await _pumpApp(
        tester,
        identification: sessions,
        legal: legal,
        access: approvedAccess(),
      );
      await identified(container, approved: true);
      await personSignedIn(container);
      await _go(tester, container, path(CompanyRoutes.activation));

      final uri = container
          .read(goRouterProvider)
          .routerDelegate
          .currentConfiguration
          .uri;
      expect(
        uri.path,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.email,
          AccountSituation.existingUser,
        ),
      );
      expect(
        uri.queryParameters[OnboardingRoutes.companyActivationParam],
        'existing',
      );

      Future<void> confirm(String value) async {
        await tester.enterText(
          find.byKey(const Key('contact_input_field')),
          value,
        );
        await tester.pump();
        await tester.ensureVisible(
          find.byKey(const Key('contact_send_code_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('contact_send_code_button')));
        await tester.pumpAndSettle();
        // El campo de codigo se confirma solo al completar los seis digitos.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const Key('otp_field')),
            matching: find.byType(EditableText),
          ),
          FakeOnboardingSessionRepository.demoCode,
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(milliseconds: 1900));
        await tester.pumpAndSettle();
      }

      await confirm('persona@correo.com');
      await confirm('04141234567');

      expect(_location(container), path(CompanyRoutes.activated));
      expect(legal.activations, 1);
    });

    testWidgets('el token vencido pide solo la clave y sigue', (
      tester,
    ) async {
      final legal = _ExpiresOnce();
      final container = await _pumpApp(
        tester,
        legal: legal,
        access: approvedAccess(),
      );
      await identified(container, approved: true);
      await personSignedIn(container);
      await _go(tester, container, path(CompanyRoutes.activation));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.companyPassword));
      expect(find.byKey(const Key('company_access_username')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        FakeAuthRemoteDataSource.demoPassword,
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.activated));
    });
  });

  group('el formulario de la empresa del camino B', () {
    String path(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.newRif);

    void openSaren(ProviderContainer container) {
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(
          SarenCompany(
            profile: CompanyDemoSource.sarenCompany,
            registry: SarenRegistry(
              number: '45',
              volume: '6-A',
              date: DateTime.utc(2021, 1, 15),
            ),
          ),
        );
    }

    testWidgets('al terminar su onboarding la persona ve los datos', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      openSaren(container);
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.personal,
          );
      container.read(onboardingProvider.notifier)
        ..startAsCompanyOperator(
          companyRif: null,
          companyActivation: CompanySituation.newRif,
        )
        ..setIdentity(OnboardingDemoSource.identity);

      await _go(
        tester,
        container,
        OnboardingRoutes.pathFor(
          OnboardingRoutes.done,
          AccountSituation.existingUser,
        ),
      );
      await tester.ensureVisible(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('success_go_home')));
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.companyData));
      expect(
        find.text(CompanyDemoSource.sarenCompany.legalName),
        findsOneWidget,
      );
    });

    testWidgets('datos, direccion y actividad terminan en el resumen', (
      tester,
    ) async {
      final container = await _pumpApp(tester);
      openSaren(container);
      container
          .read(companyOnboardingProvider.notifier)
          .updateApplication(
            (a) => a.copyWith(
              email: 'empresa@correo.test',
              societyType: const CatalogOption(
                code: '01',
                label: 'COMPAÑIA ANONIMA',
              ),
              companyClass: const CatalogOption(code: '1', label: 'PRIVADA'),
              registryOffice: const CatalogOption(
                code: '331',
                label: 'MERCANTIL PRIMERO DE CARABOBO',
              ),
              registryFolio: '12',
              registryProtocol: 'PRIMERO',
            ),
          );
      await _go(tester, container, path(CompanyRoutes.companyData));
      expect(find.text('Paso 2 de 5'), findsOneWidget);
      expect(find.text('Datos de la empresa'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('company_data_next')));
      await tester.tap(find.byKey(const Key('company_data_next')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companyAddress));
      expect(find.byType(AddressFormScreen), findsOneWidget);
      expect(find.text('Paso 3 de 5'), findsOneWidget);
      expect(find.text('Dirección fiscal de la empresa'), findsOneWidget);
      expect(find.text('Domicilio'), findsNothing);

      // La direccion completa la deja el notifier: el formulario de
      // domicilio tiene sus propios tests.
      container
          .read(companyOnboardingProvider.notifier)
          .updateApplication(
            (a) => a.copyWith(
              address: const FiscalAddress(
                state: CatalogOption(code: '08', label: 'CARABOBO'),
                municipality: CatalogOption(code: '14', label: 'VALENCIA'),
                parish: CatalogOption(code: '01', label: 'CATEDRAL'),
                city: CatalogOption(code: '001', label: 'VALENCIA'),
                postalZone: CatalogOption(code: '2001', label: '2001'),
                sectorType: CatalogOption(code: '01', label: 'URB'),
                sectorName: 'LA ALEGRIA',
                roadType: CatalogOption(code: '02', label: 'AVENIDA'),
                roadName: 'BOLIVAR NORTE',
                buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
                buildingName: 'TORRE PRUEBA',
                premisesType: CatalogOption.premisesNotApplicable,
              ),
              activity: const CatalogOption(code: '6010', label: 'RADIO'),
              activityIdentification: 'EMISORA',
              mainActivity: 'RADIO',
              sector: CompanySector.privateSector,
            ),
          );
      await _go(tester, container, path(CompanyRoutes.companyActivity));
      expect(find.text('Paso 4 de 5'), findsOneWidget);
      expect(find.text('Actividad económica'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('company_activity_next')),
      );
      await tester.tap(find.byKey(const Key('company_activity_next')));
      await tester.pumpAndSettle();

      expect(_location(container), path(CompanyRoutes.companySummary));
      expect(find.text('Confirmar y activar empresa'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_edit_address')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('company_summary_edit_address')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companyAddress));
    });
  });

  group('la inscripcion del camino B', () {
    String path(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.newRif);

    const address = FiscalAddress(
      state: CatalogOption(code: '08', label: 'CARABOBO'),
      municipality: CatalogOption(code: '14', label: 'VALENCIA'),
      parish: CatalogOption(code: '01', label: 'CATEDRAL'),
      city: CatalogOption(code: '001', label: 'VALENCIA'),
      postalZone: CatalogOption(code: '2001', label: '2001'),
      sectorType: CatalogOption(code: '01', label: 'URB'),
      sectorName: 'LA ALEGRIA',
      roadType: CatalogOption(code: '02', label: 'AVENIDA'),
      roadName: 'BOLIVAR NORTE',
      buildingType: CatalogOption(code: '01', label: 'EDIFICIO'),
      buildingName: 'TORRE PRUEBA',
      premisesType: CatalogOption.premisesNotApplicable,
    );

    /// La persona validada y la solicitud completa, en el resumen.
    Future<ProviderContainer> atSummary(
      WidgetTester tester, {
      _SpySwitch? switcher,
      LegalOnboardingRepository? legal,
    }) async {
      final container = await _pumpApp(
        tester,
        switcher: switcher,
        legal: legal,
      );
      container.read(companyOnboardingProvider.notifier)
        ..selectSituation(CompanySituation.newRif)
        ..loadCompanyFromSaren(
          const SarenCompany(profile: CompanyDemoSource.sarenCompany),
        )
        ..selectPerson(_sarenPerson)
        ..updateApplication(
          (a) => a.copyWith(
            email: 'empresa@correo.test',
            societyType: const CatalogOption(code: '01', label: 'C.A.'),
            companyClass: const CatalogOption(code: '1', label: 'PRIVADA'),
            registryOffice: const CatalogOption(code: '331', label: 'MERC.'),
            registryNumber: '45',
            registryVolume: '6-A',
            registryFolio: '12',
            registryProtocol: 'PRIMERO',
            incorporationDate: DateTime(2021, 1, 15),
            address: address,
            activity: const CatalogOption(code: '6010', label: 'RADIO'),
            activityIdentification: 'EMISORA',
            mainActivity: 'RADIO',
            sector: CompanySector.privateSector,
          ),
        );
      await container
          .read(sessionControllerProvider)
          .onAuthenticated(
            const AuthTokens(accessToken: 'jwt-persona'),
            onboarding: OnboardingRequirement.none,
          );
      await _go(tester, container, path(CompanyRoutes.companySummary));
      return container;
    }

    testWidgets('editar desde el resumen vuelve al resumen', (tester) async {
      final container = await atSummary(tester);

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_edit_data')),
      );
      await tester.tap(find.byKey(const Key('company_summary_edit_data')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companyData));
      expect(find.text('Paso 2 de 5'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('company_data_next')));
      await tester.tap(find.byKey(const Key('company_data_next')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companySummary));

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_edit_activity')),
      );
      await tester.tap(find.byKey(const Key('company_summary_edit_activity')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companyActivity));
      expect(find.text('Paso 4 de 5'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('company_activity_next')),
      );
      await tester.tap(find.byKey(const Key('company_activity_next')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companySummary));

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_edit_address')),
      );
      await tester.tap(find.byKey(const Key('company_summary_edit_address')));
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companyAddress));

      // El formulario tiene sus propios tests y este domicilio no sale del
      // catalogo falso: aca importa lo que el router hace al confirmar.
      final form = tester.widget<AddressFormScreen>(
        find.byType(AddressFormScreen),
      );
      expect(await form.onConfirm!(address), isNull);
      form.onConfirmed!();
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.companySummary));
      expect(
        container.read(companyOnboardingProvider).application?.address,
        address,
      );
    });

    /// Pasos fijos: la espera muestra un spinner y consulta cada 2 s.
    Future<void> waitInscription(WidgetTester tester) async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('inscribe, activa y entra a la empresa sin preguntar', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      final container = await atSummary(tester, switcher: switcher);

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_submit')),
      );
      await tester.tap(find.byKey(const Key('company_summary_submit')));
      await tester.pump();
      await tester.pump();
      expect(_location(container), path(CompanyRoutes.inscription));
      expect(find.text('Inscribiendo la empresa…'), findsOneWidget);

      await waitInscription(tester);
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(_location(container), path(CompanyRoutes.activated));

      await tester.tap(find.byKey(const Key('company_activated_continue')));
      await tester.pumpAndSettle();

      expect(_location(container), Routes.home);
      expect(switcher.selected, [
        const CompanyProfileSelection('J500733780'),
      ]);
    });

    testWidgets('rechazada vuelve al resumen con el motivo', (tester) async {
      final container = await atSummary(tester, legal: _Rejecting());

      await tester.ensureVisible(
        find.byKey(const Key('company_summary_submit')),
      );
      await tester.tap(find.byKey(const Key('company_summary_submit')));
      await tester.pump();
      await waitInscription(tester);

      expect(_location(container), path(CompanyRoutes.companySummary));
      expect(find.text(_Rejecting.message), findsOneWidget);
      expect(
        container.read(companyOnboardingProvider).application?.email,
        'empresa@correo.test',
      );
    });
  });

  group('la empresa sin activar del cambio de perfil', () {
    String pathA(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.existingUser);

    Future<ProviderContainer> open(
      WidgetTester tester, {
      User user = _sessionOwner,
      SessionLinks? links,
      ProfileSwitchNotifier? switcher,
    }) async {
      final container = await _pumpApp(
        tester,
        user: user,
        switcher: switcher,
        gate: _Gate(const Success(true)),
        links:
            links ??
            const SessionLinks(
              companies: [
                SessionCompany(
                  rif: 'J000000022',
                  legalName: 'INVERSIONES ORINOCO',
                  relations: ['Socio'],
                ),
              ],
            ),
      );
      await _signIn(container);
      // La sesion de una empresa se comprueba al salir del splash.
      await _go(tester, container, Routes.home);
      await _go(
        tester,
        container,
        CompanyRoutes.notActivatedPath('J-00000002-2'),
      );
      return container;
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('muestra la empresa de la sesion', (tester) async {
      await open(tester);

      expect(find.text('Esta empresa no está activada'), findsOneWidget);
      expect(find.text('INVERSIONES ORINOCO'), findsOneWidget);
    });

    testWidgets('«Activar ahora» abre el A para esa empresa', (tester) async {
      final container = await open(tester);

      await tap(tester, 'company_not_activated_activate');

      expect(_location(container), pathA(CompanyRoutes.login));
      final data = container.read(companyOnboardingProvider);
      expect(data.fromPersonalSession, isTrue);
      expect(data.expectedRif, 'J000000022');
    });

    /// Cuenta que, al volver de la empresa, es la de la persona.
    _MockAuthRepository leaving() {
      const tokens = AuthTokens(accessToken: 'jwt-persona');
      final repository = _MockAuthRepository();
      when(repository.back).thenAnswer((_) async => const Success(tokens));
      when(
        () => repository.userFor(tokens),
      ).thenAnswer((_) async => const Success(_sessionOwner));
      return repository;
    }

    testWidgets('desde otra empresa «Activar ahora» vuelve a la persona y '
        'abre el A', (tester) async {
      final switcher = _LeavingSwitch();
      final container = await _pumpApp(
        tester,
        user: _switchedSession,
        authRepository: leaving(),
        switcher: switcher,
        // La empresa en la que esta si esta activada.
        gate: _Gate(const Success(true)),
        links: _switchedSession.links,
      );
      await _signIn(container);
      // La sesion de una empresa se comprueba al salir del splash.
      await _go(tester, container, Routes.home);
      await _go(
        tester,
        container,
        CompanyRoutes.notActivatedPath('J500733780'),
      );

      await tap(tester, 'company_not_activated_activate');

      expect(switcher.left, 1);
      expect(_location(container), pathA(CompanyRoutes.login));
      final data = container.read(companyOnboardingProvider);
      expect(data.fromPersonalSession, isTrue);
      expect(data.expectedRif, 'J500733780');
      // Debajo quedaba la otra empresa.
      expect(container.read(goRouterProvider).canPop(), isFalse);
    });

    testWidgets('si no se pudo volver a la persona, no arranca', (
      tester,
    ) async {
      final container = await open(
        tester,
        user: _switchedSession,
        switcher: _LeavingSwitch(succeeds: false),
        links: _switchedSession.links,
      );

      await tap(tester, 'company_not_activated_activate');

      expect(find.byType(CompanyNotActivatedScreen), findsOneWidget);
      expect(
        container.read(companyOnboardingProvider).fromPersonalSession,
        isFalse,
      );
    });

    group('al reabrir la app dentro de una empresa', () {
      Future<ProviderContainer> reopen(
        WidgetTester tester,
        _Gate gate, {
        ProfileSwitchNotifier? switcher,
        _MockAuthRepository? authRepository,
      }) async {
        final container = await _pumpApp(
          tester,
          restored: true,
          user: _switchedSession,
          gate: gate,
          switcher: switcher,
          authRepository: authRepository,
          links: _switchedSession.links,
        );
        await tester.pump(SplashScreen.displayDuration);
        await tester.pumpAndSettle();
        return container;
      }

      testWidgets('activada: sigue al Inicio', (tester) async {
        final gate = _Gate(const Success(true));
        final container = await reopen(tester, gate);

        expect(gate.asked, ['J000000022']);
        expect(_location(container), Routes.home);
        expect(
          container.read(sessionControllerProvider).onboarding,
          OnboardingRequirement.none,
        );
      });

      testWidgets('sin activar: vuelve a la persona y lo explica', (
        tester,
      ) async {
        final switcher = _LeavingSwitch();
        final container = await reopen(
          tester,
          _Gate(const Success(false)),
          switcher: switcher,
          authRepository: leaving(),
        );

        expect(switcher.left, 1);
        expect(find.byType(CompanyNotActivatedScreen), findsOneWidget);
        expect(
          (container.read(authProvider).value! as AuthAuthenticated).user,
          _sessionOwner,
        );
      });

      testWidgets('sin saberlo no muestra la empresa y deja reintentar', (
        tester,
      ) async {
        final gate = _Gate(const Error(NetworkFailure(message: 'Sin red.')));
        final container = await reopen(tester, gate);

        expect(_location(container), CompanyRoutes.sessionCheck);
        expect(find.text('Sin red.'), findsOneWidget);
        // Ninguna otra ruta la esquiva.
        for (final path in [Routes.home, '/empresa/personas']) {
          await _go(tester, container, path);
          expect(_location(container), CompanyRoutes.sessionCheck);
        }

        gate.next = const Success(true);
        await tap(tester, 'company_session_check_retry');
        expect(_location(container), Routes.home);
      });

      testWidgets('si no se puede volver, lo dice y no muestra la empresa', (
        tester,
      ) async {
        final container = await reopen(
          tester,
          _Gate(const Success(false)),
          switcher: _LeavingSwitch(succeeds: false),
        );

        expect(_location(container), CompanyRoutes.sessionCheck);
        expect(
          find.textContaining('No pudimos volver a tu perfil'),
          findsOneWidget,
        );
      });

      testWidgets('«Volver a mi perfil» cambia la sesion', (tester) async {
        final switcher = _SpySwitch();
        await reopen(
          tester,
          _Gate(const Error(NetworkFailure())),
          switcher: switcher,
        );

        await tap(tester, 'company_session_check_back');

        expect(switcher.selected, [const PersonalProfile()]);
      });

      testWidgets('«Cerrar sesión» va al login', (tester) async {
        final container = await reopen(
          tester,
          _Gate(const Error(NetworkFailure())),
        );

        await tap(tester, 'company_session_check_logout');

        expect(_location(container), Routes.login);
      });

      testWidgets('la comprobacion no se abre cuando no hace falta', (
        tester,
      ) async {
        final container = await _pumpApp(tester, user: _sessionOwner);
        await _signIn(container);
        await _go(tester, container, CompanyRoutes.sessionCheck);

        expect(_location(container), Routes.home);
      });

      testWidgets('320px al 160 % no desborda', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: CompanySessionCheckScreen(
              run: () async => const NetworkFailure().message,
              onBackToProfile: () {},
              onLogout: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cerrar sesión'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });

    testWidgets('«No tengo la clave» ofrece recuperar la de la empresa', (
      tester,
    ) async {
      final container = await open(tester);

      await tap(tester, 'company_not_activated_no_password');
      expect(find.textContaining('Pídele a quien tenga'), findsOneWidget);
      await tap(tester, 'company_not_activated_recover');

      expect(_location(container), Routes.forgotPassword);
      expect(container.read(passwordRecoveryFlowProvider).forCompany, isTrue);
    });

    testWidgets('«Entendido» cierra la hoja sin salir', (tester) async {
      await open(tester);

      await tap(tester, 'company_not_activated_no_password');
      await tap(tester, 'company_not_activated_close');

      expect(find.byType(CompanyNotActivatedScreen), findsOneWidget);
    });

    testWidgets('«Volver a mi perfil» va al Inicio', (tester) async {
      final switcher = _SpySwitch();
      final container = await open(tester, switcher: switcher);

      await tap(tester, 'company_not_activated_back');

      expect(_location(container), Routes.home);
      expect(switcher.selected, isEmpty);
    });

    testWidgets('«Volver a mi perfil» desde otra empresa cambia la sesion', (
      tester,
    ) async {
      final switcher = _SpySwitch();
      await open(
        tester,
        user: _switchedSession,
        switcher: switcher,
        links: const SessionLinks(
          origin: SessionOrigin(username: 'v150620330'),
        ),
      );

      await tap(tester, 'company_not_activated_back');

      expect(switcher.selected, [const PersonalProfile()]);
    });

    testWidgets('sin RIF va al Inicio', (tester) async {
      final container = await _pumpApp(tester, user: _sessionOwner);
      await _signIn(container);
      await _go(tester, container, CompanyRoutes.notActivated);

      expect(_location(container), Routes.home);
    });

    testWidgets('320px al 160 % no desborda', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyNotActivatedScreen(
            rif: 'J000000022',
            legalName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
            onActivate: () {},
            onRecoverPassword: () {},
            onBackToProfile: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      await tap(tester, 'company_not_activated_no_password');
      expect(tester.takeException(), isNull);
      expect(find.byType(CompanyNotActivatedScreen), findsOneWidget);
    });
  });

  group('activar la empresa desde dentro de la app', () {
    String pathA(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.existingUser);
    String pathB(String pattern) =>
        CompanyRoutes.pathFor(pattern, CompanySituation.newRif);

    /// Abre la sesion de [user] y arranca el camino [situation] desde una
    /// pantalla cualquiera. Devuelve el contenedor y si arranco.
    Future<(ProviderContainer, bool)> start(
      WidgetTester tester,
      CompanySituation situation, {
      LegalOnboardingRepository? legal,
      CompanyAccessRepository? access,
      _Identification? identification,
      User user = _sessionOwner,
    }) async {
      final container = await _pumpApp(
        tester,
        legal: legal,
        access: access,
        identification: identification,
        user: user,
      );
      await _signIn(container);
      // Cualquier pantalla con `ref` sirve para llamar a la entrada.
      await _go(tester, container, pathB(CompanyRoutes.rif));
      final element = tester.element(find.byType(CompanyRifScreen));
      final started = startSessionCompanyPath(
        element,
        element as WidgetRef,
        situation,
      );
      await tester.pumpAndSettle();
      return (container, started);
    }

    /// Envia el usuario y la clave de la empresa de demo.
    Future<void> submitCompanyAccess(WidgetTester tester) async {
      final message = await tester
          .widget<CompanyCredentialsScreen>(
            find.byType(CompanyCredentialsScreen),
          )
          .onSubmit(
            FakeAuthRemoteDataSource.demoPendingCompanyUsername,
            FakeAuthRemoteDataSource.demoPassword,
          );
      expect(message, isNull);
      await tester.pumpAndSettle();
    }

    /// Da por encontrada en SAREN la empresa con [people].
    Future<void> findInSaren(
      WidgetTester tester,
      List<AuthorizedPerson> people,
    ) async {
      tester
          .widget<CompanyRifScreen>(find.byType(CompanyRifScreen).last)
          .onFound(_sarenWith(people));
      await tester.pumpAndSettle();
    }

    testWidgets('la entrada consulta el registro y abre el A si existe', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        user: _sessionOwner,
        legal: _Registered(CompanyRegistration.registered),
      );
      await _signIn(container);
      await _go(tester, container, pathB(CompanyRoutes.rif));
      final element = tester.element(find.byType(CompanyRifScreen));

      await activateCompanyFromSession(
        element,
        element as WidgetRef,
        'J500733780',
      );
      await tester.pumpAndSettle();

      expect(_location(container), pathA(CompanyRoutes.login));
      expect(
        container.read(companyOnboardingProvider).fromPersonalSession,
        isTrue,
      );
    });

    for (final (name, legal) in [
      ('empresa nueva', _Registered(CompanyRegistration.notRegistered)),
      ('empresa activada', _Registered(CompanyRegistration.activated)),
      ('consulta fallida', _RegistrationFailure()),
    ]) {
      testWidgets('la entrada con $name abre el B con el RIF', (
        tester,
      ) async {
        final container = await _pumpApp(
          tester,
          user: _sessionOwner,
          legal: legal,
        );
        await _signIn(container);
        await _go(tester, container, pathB(CompanyRoutes.rif));
        final element = tester.element(find.byType(CompanyRifScreen));

        await activateCompanyFromSession(
          element,
          element as WidgetRef,
          'J500733780',
        );
        await tester.pumpAndSettle();

        expect(_location(container), pathB(CompanyRoutes.rif));
        expect(
          tester
              .widget<CompanyRifScreen>(find.byType(CompanyRifScreen).last)
              .initialRif,
          'J500733780',
        );
        expect(
          container.read(companyOnboardingProvider).fromPersonalSession,
          isTrue,
        );
      });
    }

    for (final (name, legal) in [
      (
        'que no esta en la base nueva',
        _Registered(
          CompanyRegistration.notRegistered,
        ),
      ),
      ('con la consulta fallida', _RegistrationFailure()),
    ]) {
      testWidgets('la entrada con una empresa de la sesion $name abre el A', (
        tester,
      ) async {
        final container = await _pumpApp(
          tester,
          user: _sessionOwner,
          legal: legal,
          links: const SessionLinks(
            companies: [
              SessionCompany(
                rif: 'J500733780',
                legalName: 'EMPRESA',
                relations: ['Socio'],
              ),
            ],
          ),
        );
        await _signIn(container);
        await _go(tester, container, pathB(CompanyRoutes.rif));
        final element = tester.element(find.byType(CompanyRifScreen));

        await activateCompanyFromSession(
          element,
          element as WidgetRef,
          'J-50073378-0',
        );
        await tester.pumpAndSettle();

        expect(_location(container), pathA(CompanyRoutes.login));
        expect(
          container.read(companyOnboardingProvider).expectedRif,
          'J500733780',
        );
      });
    }

    testWidgets('la entrada con sesion de empresa avisa sin arrancar', (
      tester,
    ) async {
      final container = await _pumpApp(
        tester,
        user: _companySession,
        legal: _Registered(CompanyRegistration.registered),
      );
      await _signIn(container);
      await _go(tester, container, pathB(CompanyRoutes.rif));
      final element = tester.element(find.byType(CompanyRifScreen));

      await activateCompanyFromSession(
        element,
        element as WidgetRef,
        'J500733780',
      );
      await tester.pumpAndSettle();

      expect(_location(container), pathB(CompanyRoutes.rif));
      expect(
        container.read(companyOnboardingProvider).fromPersonalSession,
        isFalse,
      );
      expect(find.text('No pudimos identificar tu cuenta'), findsOneWidget);
    });

    testWidgets('el A vincula a la persona de la sesion, sin panel ni login', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final access = _StandingAccess([
        const Success(CompanyStanding(CompanyAccessStanding.linked)),
      ]);
      final identification = _Identification();
      final (container, started) = await start(
        tester,
        CompanySituation.existingUser,
        legal: legal,
        access: access,
        identification: identification,
      );
      expect(started, isTrue);
      expect(_location(container), pathA(CompanyRoutes.login));
      expect(
        container.read(companyOnboardingProvider).fromPersonalSession,
        isTrue,
      );

      await submitCompanyAccess(tester);

      expect(_location(container), pathA(CompanyRoutes.activated));
      expect(access.asked, ['J000000022']);
      expect(legal.linkedSerials, ['V-15062033']);
      expect(legal.activations, 1);
      // El panel habria preguntado por la cedula y abierto el login.
      expect(identification.asked, isEmpty);
      expect(find.byType(OnboardingFlowLogin), findsNothing);
    });

    testWidgets('al activar renueva la sesion antes de cambiar a la empresa', (
      tester,
    ) async {
      final events = <String>[];
      final switcher = _SpySwitch();
      final container = await _pumpApp(
        tester,
        user: _sessionOwner,
        switcher: switcher,
        legal: _CountingLegal(people: const [_sarenPerson]),
        access: _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.linked)),
        ]),
        reloadLinks: () async {
          events.add('renovar');
          return true;
        },
      );
      await _signIn(container);
      await _go(tester, container, pathB(CompanyRoutes.rif));
      final element = tester.element(find.byType(CompanyRifScreen));
      startSessionCompanyPath(
        element,
        element as WidgetRef,
        CompanySituation.existingUser,
      );
      await tester.pumpAndSettle();
      await submitCompanyAccess(tester);

      expect(_location(container), pathA(CompanyRoutes.activated));
      expect(events, ['renovar']);
      expect(switcher.selected, isEmpty);

      await tester.tap(find.byKey(const Key('company_activated_continue')));
      await tester.pumpAndSettle();

      expect(events, ['renovar']);
      expect(switcher.selected, [
        const CompanyProfileSelection('J000000022'),
      ]);
    });

    testWidgets('una activacion que falla no renueva la sesion', (
      tester,
    ) async {
      var renewals = 0;
      final container = await _pumpApp(
        tester,
        user: _sessionOwner,
        legal: _ActivationFails(),
        access: _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.linked)),
        ]),
        reloadLinks: () async {
          renewals++;
          return true;
        },
      );
      await _signIn(container);
      await _go(tester, container, pathB(CompanyRoutes.rif));
      final element = tester.element(find.byType(CompanyRifScreen));
      startSessionCompanyPath(
        element,
        element as WidgetRef,
        CompanySituation.existingUser,
      );
      await tester.pumpAndSettle();
      await submitCompanyAccess(tester);

      expect(_location(container), pathA(CompanyRoutes.activation));
      expect(renewals, 0);
    });

    testWidgets('el A sin vinculo aprobado va a solicitar acceso', (
      tester,
    ) async {
      final legal = _CountingLegal(people: const [_sarenPerson]);
      final (container, _) = await start(
        tester,
        CompanySituation.existingUser,
        legal: legal,
        access: _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        ]),
      );
      await submitCompanyAccess(tester);

      expect(_location(container), pathA(CompanyRoutes.accessRequest));
      expect(legal.links, 0);
      expect(legal.activations, 0);
    });

    testWidgets('el B con la cedula en SAREN sigue a los datos de la empresa', (
      tester,
    ) async {
      final (container, _) = await start(tester, CompanySituation.newRif);
      expect(_location(container), pathB(CompanyRoutes.rif));

      await findInSaren(tester, const [_sarenPerson]);

      expect(_location(container), pathB(CompanyRoutes.companyData));
      final person = container.read(companyOnboardingProvider).person;
      expect(person?.fullName, _sarenPerson.fullName);
      expect(find.byType(OnboardingFlowLogin), findsNothing);
    });

    testWidgets('el B compara la cedula sin los ceros a la izquierda', (
      tester,
    ) async {
      final (container, _) = await start(tester, CompanySituation.newRif);
      await findInSaren(tester, [
        _sarenPerson.copyWith(idNumber: '015062033'),
      ]);

      expect(_location(container), pathB(CompanyRoutes.companyData));
    });

    testWidgets('el B con la cedula fuera de SAREN no inscribe y solicita', (
      tester,
    ) async {
      final (container, _) = await start(
        tester,
        CompanySituation.newRif,
        access: _StandingAccess([
          const Success(CompanyStanding(CompanyAccessStanding.unlinked)),
        ]),
      );
      await findInSaren(tester, const []);

      expect(_location(container), pathB(CompanyRoutes.accessRequest));
      expect(
        container.read(companyOnboardingProvider).person?.idNumber,
        '15062033',
      );
    });

    testWidgets('registrada sin activar sigue al A sin perder la sesion', (
      tester,
    ) async {
      final (container, _) = await start(
        tester,
        CompanySituation.newRif,
        legal: _Registered(CompanyRegistration.registered),
      );
      await findInSaren(tester, const [_sarenPerson]);
      expect(_location(container), pathB(CompanyRoutes.alreadyRegistered));

      tester
          .widget<CompanyAlreadyRegisteredScreen>(
            find.byType(CompanyAlreadyRegisteredScreen),
          )
          .onGoToCompanyAccess!();
      await tester.pumpAndSettle();

      expect(_location(container), pathA(CompanyRoutes.login));
      final data = container.read(companyOnboardingProvider);
      expect(data.fromPersonalSession, isTrue);
      expect(data.situation, CompanySituation.existingUser);
    });

    testWidgets('ya activada al buscar: la salida es el Inicio, sin login', (
      tester,
    ) async {
      final (container, _) = await start(
        tester,
        CompanySituation.newRif,
        legal: _Registered(CompanyRegistration.activated),
      );
      await findInSaren(tester, const [_sarenPerson]);

      expect(_location(container), pathB(CompanyRoutes.alreadyRegistered));
      final screen = tester.widget<CompanyAlreadyRegisteredScreen>(
        find.byType(CompanyAlreadyRegisteredScreen),
      );
      expect(screen.onSignIn, isNull);
    });

    for (final (name, user) in [
      ('la sesion de una empresa', _companySession),
      ('una cuenta sin RIF', _sarenAccount),
    ]) {
      testWidgets('con $name no arranca', (tester) async {
        final (container, started) = await start(
          tester,
          CompanySituation.existingUser,
          user: user,
        );

        expect(started, isFalse);
        expect(_location(container), pathB(CompanyRoutes.rif));
        expect(
          container.read(companyOnboardingProvider).fromPersonalSession,
          isFalse,
        );
      });
    }
  });
}

/// Cuenta personal de la persona de SAREN con su RIF, como la deja `/me`.
const _sessionOwner = User(
  id: 4,
  username: 'v150620330',
  roles: [UserRole.contribuyente],
  idNumber: '15062033',
  taxpayer: TaxpayerIdentity(
    rif: 'V150620330',
    displayName: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
    personhood: Personhood.natural,
  ),
);

/// Sesion de una empresa, tras un `signin-switch`.
const _companySession = User(
  id: 5,
  username: 'v150620330',
  roles: [UserRole.contribuyente],
  idNumber: '15062033',
  taxpayer: TaxpayerIdentity(
    rif: 'J000000022',
    displayName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personhood: Personhood.legal,
  ),
);

/// La misma sesion de empresa con su cuenta de origen: se puede volver.
const _switchedSession = User(
  id: 5,
  username: 'J000000022',
  roles: [UserRole.contribuyente],
  idNumber: '15062033',
  taxpayer: TaxpayerIdentity(
    rif: 'J000000022',
    displayName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personhood: Personhood.legal,
  ),
  links: SessionLinks(origin: SessionOrigin(username: 'v150620330')),
);

/// `company-activation` que responde siempre [registration].
class _Registered extends FakeLegalOnboardingRepository {
  _Registered(this.registration) : super(latency: Duration.zero);

  final CompanyRegistration registration;

  @override
  Future<Result<CompanyRegistration>> companyRegistration(String rif) async =>
      Success(registration);
}

/// `activate-company` que falla con un motivo del backend.
class _ActivationFails extends _CountingLegal {
  _ActivationFails() : super(people: const [_sarenPerson]);

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) async =>
      const Error(ValidationFailure(message: 'No se pudo activar.'));
}

/// Simula un fallo de consulta para comprobar el respaldo del camino B.
class _RegistrationFailure extends FakeLegalOnboardingRepository {
  _RegistrationFailure() : super(latency: Duration.zero);

  @override
  Future<Result<CompanyRegistration>> companyRegistration(String rif) async =>
      const Error(NetworkFailure());
}

/// Cuenta las escrituras irreversibles: vincular y activar. La
/// identificacion de la empresa trae [people] como personas de SAREN.
class _CountingLegal extends FakeLegalOnboardingRepository {
  _CountingLegal({this.people = const []}) : super(latency: Duration.zero);

  final List<AuthorizedPerson> people;
  int links = 0;
  int activations = 0;

  /// Cedulas que se vincularon, en orden.
  final linkedSerials = <String>[];

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async => switch (await super.identifyCompany(
    username: username,
    password: password,
  )) {
    Success(:final value) => Success(
      LegalIdentification(
        token: value.token,
        rif: value.rif,
        legalName: value.legalName,
        people: people,
      ),
    ),
    final Error<LegalIdentification> error => error,
  };

  @override
  Future<Result<PersonLink>> linkPerson({
    required String token,
    required IdentityDocument document,
  }) {
    links++;
    linkedSerials.add(document.serial);
    return super.linkPerson(token: token, document: document);
  }

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) {
    activations++;
    return super.activateCompany(token);
  }
}

/// `join-person` que pide los contactos la primera vez, con la sesion de
/// onboarding [session] que el fake de contactos conoce.
class _ContactsFirst extends FakeLegalOnboardingRepository {
  _ContactsFirst(this.session) : super(latency: Duration.zero);

  final OnboardingSession session;
  var _links = 0;
  int activations = 0;

  @override
  Future<Result<PersonLink>> linkPerson({
    required String token,
    required IdentityDocument document,
  }) async {
    final result = await super.linkPerson(token: token, document: document);
    if (_links++ > 0) return result;
    return Success(
      PersonLink(
        session: session,
        companyRif: FakeAuthRemoteDataSource.demoCompanyRif,
        relationType: '06',
      ),
    );
  }

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) {
    activations++;
    return super.activateCompany(token);
  }
}

/// Activar con el primer token responde que vencio.
class _ExpiresOnce extends FakeLegalOnboardingRepository {
  _ExpiresOnce() : super(latency: Duration.zero);

  String? _firstToken;

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) {
    _firstToken ??= token;
    if (token == _firstToken) {
      return Future.value(
        const Error(
          ValidationFailure(
            message: FakeLegalOnboardingRepository.expiredMessage,
          ),
        ),
      );
    }
    return super.activateCompany(token);
  }
}

/// Inscripcion que el backend rechaza.
class _Rejecting extends FakeLegalOnboardingRepository {
  _Rejecting() : super(latency: Duration.zero);

  static const message =
      'Ha ocurrido un problema al intentar registrar la empresa en SENIAT.';

  @override
  Future<Result<InscriptionStatus>> inscriptionStatus(String token) async =>
      const Success(InscriptionRejected(message));
}

/// Empresa cuya identificacion trae las personas de SAREN y las `vinculadas`
/// de la base nueva.
class _WithLinkedPeople extends FakeLegalOnboardingRepository {
  _WithLinkedPeople(this.linked, {this.people = const []})
    : super(latency: Duration.zero);

  final List<LinkedCompanyPerson> linked;
  final List<AuthorizedPerson> people;

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async => switch (await super.identifyCompany(
    username: username,
    password: password,
  )) {
    Success(:final value) => Success(
      LegalIdentification(
        token: value.token,
        rif: value.rif,
        legalName: value.legalName,
        people: people,
        linked: linked,
      ),
    ),
    final Error<LegalIdentification> error => error,
  };
}

/// `person-status` que responde [nextStep] y anota por que cedulas se
/// pregunto.
class _WithNextStep extends FakeLegalOnboardingRepository {
  _WithNextStep(this.nextStep) : super(latency: Duration.zero);

  final CompanyPersonNextStep nextStep;
  final asked = <String>[];

  @override
  Future<Result<CompanyPersonNextStep>> personNextStep({
    required String token,
    required IdentityDocument document,
  }) async {
    asked.add(document.serial);
    return Success(nextStep);
  }
}

/// Empresa cuya identificacion trae personas de SAREN.
class _WithSarenPeople extends FakeLegalOnboardingRepository {
  _WithSarenPeople() : super(latency: Duration.zero);

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async => switch (await super.identifyCompany(
    username: username,
    password: password,
  )) {
    Success(:final value) => Success(
      LegalIdentification(
        token: value.token,
        rif: value.rif,
        legalName: value.legalName,
        people: const [_sarenPerson],
      ),
    ),
    final Error<LegalIdentification> error => error,
  };
}
