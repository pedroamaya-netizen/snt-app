import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/home_repository.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/home/presentation/screens/home_screen.dart';
import 'package:seniat/features/home/presentation/widgets/home_shell.dart';
import 'package:seniat/features/home/presentation/widgets/home_skeleton.dart';

import '../../../support/load_app_fonts.dart';

class MockHomeRepository extends Mock implements HomeRepository {}

/// Registra los cambios de perfil pedidos, sin hacerlos.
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

/// Origen de una persona que se cambio a la empresa de la demo.
const _personOrigin = SessionLinks(
  origin: SessionOrigin(username: 'msalas', displayName: 'MARIANA SALAS'),
);

void main() {
  setUpAll(() async {
    registerFallbackValue(const PersonalProfile());
    await loadAppFonts();
  });

  late MockHomeRepository repository;

  setUp(() {
    repository = MockHomeRepository();
    when(repository.personalDashboard)
        .thenAnswer((_) async => const Success(HomeDemoSource.personal));
    when(() => repository.companyDashboard(any()))
        .thenAnswer((_) async => const Success(HomeDemoSource.company));
    when(
      repository.linkedCompanies,
    ).thenReturn(HomeDemoSource.personal.companies);
  });

  /// Monta el Inicio con el repositorio mockeado.
  ///
  /// Sin barra inferior: esa vive en el shell del router y se prueba aparte.
  /// Aca interesa el contenido de la pantalla.
  Future<ProviderContainer> pumpHome(
    WidgetTester tester, {
    ActiveProfile profile = const PersonalProfile(),
    double textScale = 1,
    Size? surfaceSize,
    VoidCallback? onLogout,
    TaxpayerIdentity? identity,
    SessionLinks links = SessionLinks.none,
    _SpySwitch? switcher,
    ValueChanged<String>? onObligation,
    bool settle = true,
  }) async {
    if (surfaceSize != null) {
      tester.view.physicalSize = surfaceSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        sessionTaxpayerProvider.overrideWithValue(identity),
        sessionLinksProvider.overrideWithValue(links),
        if (switcher != null)
          profileSwitchProvider.overrideWith(() => switcher),
      ],
    );
    addTearDown(container.dispose);

    if (profile is CompanyProfileSelection) {
      container.read(activeProfileProvider.notifier).debugProfile =
          CompanyProfileSelection(profile.rif);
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
          home: Scaffold(
            body: HomeScreen(onLogout: onLogout),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();

    return container;
  }

  group('HomeScreen: estados', () {
    testWidgets('un fallo ofrece reintentar', (tester) async {
      when(repository.personalDashboard)
          .thenAnswer((_) async => const Error(NetworkFailure()));

      await pumpHome(tester);

      expect(find.byKey(const Key('home_retry_button')), findsOneWidget);
      expect(
        find.text('No pudimos conectarnos. Revisa tu conexión a internet.'),
        findsOneWidget,
      );
    });

    testWidgets('si falla una empresa tras un switch se puede volver', (
      tester,
    ) async {
      when(
        () => repository.companyDashboard(any()),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      final switcher = _SpySwitch();
      await pumpHome(
        tester,
        profile: const CompanyProfileSelection(HomeDemoSource.companyRif),
        links: _personOrigin,
        switcher: switcher,
      );

      expect(find.text('Volver a MARIANA SALAS'), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_back_to_personal_button')));
      await tester.pumpAndSettle();

      expect(switcher.selected, [const PersonalProfile()]);
    });

    testWidgets('si falla una empresa sin switch no ofrece volver', (
      tester,
    ) async {
      when(
        () => repository.companyDashboard(any()),
      ).thenAnswer((_) async => const Error(NetworkFailure()));
      await pumpHome(
        tester,
        profile: const CompanyProfileSelection(HomeDemoSource.companyRif),
      );

      expect(
        find.byKey(const Key('home_back_to_personal_button')),
        findsNothing,
      );
    });

    testWidgets('en el perfil personal el error no ofrece volver', (
      tester,
    ) async {
      when(repository.personalDashboard)
          .thenAnswer((_) async => const Error(NetworkFailure()));
      await pumpHome(tester);

      expect(
        find.byKey(const Key('home_back_to_personal_button')),
        findsNothing,
      );
    });

    testWidgets('reintentar vuelve a consultar', (tester) async {
      when(repository.personalDashboard)
          .thenAnswer((_) async => const Error(NetworkFailure()));
      await pumpHome(tester);

      when(repository.personalDashboard)
          .thenAnswer((_) async => const Success(HomeDemoSource.personal));
      await tester.tap(find.byKey(const Key('home_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Hola, Mariana'), findsOneWidget);
    });
  });

  test('la barra tiene las cinco pestañas del diseño, en orden', () {
    expect(HomeShell.tabs.map((t) => t.label), [
      'Inicio',
      'Cartelera',
      'Calendario',
      'Servicios',
      'Perfil',
    ]);
  });

  group('cuenta de empresa', () {
    const special = TaxpayerIdentity(
      rif: 'J000000035',
      displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
      personhood: Personhood.legal,
      regimeCode: '10',
      withholdingAgent: true,
    );

    const specialDashboard = CompanyDashboard(
      legalName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
      rif: 'J-00000003-5',
      personName: null,
      personRole: null,
      isSpecial: true,
      regimeLabel: 'Contribuyente especial',
      isWithholdingAgent: true,
    );

    setUp(() {
      when(() => repository.companyDashboard(any()))
          .thenAnswer((_) async => const Success(specialDashboard));
    });

    testWidgets('si falla su empresa no ofrece volver al perfil personal', (
      tester,
    ) async {
      when(() => repository.companyDashboard(any()))
          .thenAnswer((_) async => const Error(NetworkFailure()));

      await pumpHome(
        tester,
        identity: special,
        profile: const CompanyProfileSelection('J-00000003-5'),
      );

      expect(
        find.byKey(const Key('home_back_to_personal_button')),
        findsNothing,
      );
    });
  });

  testWidgets(
    'mientras la identidad resuelve no pinta el Inicio personal de demo',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          homeRepositoryProvider.overrideWithValue(repository),
          sessionTaxpayerStatusProvider.overrideWithValue(
            SessionTaxpayerStatus.resolving,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: HomeScreen()),
          ),
        ),
      );
      // `pump` y no `pumpAndSettle`: el esqueleto late sin parar.
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('Hola,'), findsNothing);
      expect(find.byType(HomeSkeleton), findsOneWidget);
    },
  );

  testWidgets(
    'si la identidad no llega, ofrece reintentar en vez de quedarse girando',
    (tester) async {
      var retries = 0;
      final container = ProviderContainer(
        overrides: [
          homeRepositoryProvider.overrideWithValue(repository),
          sessionTaxpayerStatusProvider.overrideWithValue(
            SessionTaxpayerStatus.failed,
          ),
          sessionTaxpayerRetryProvider.overrideWithValue(() => retries++),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: HomeScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(HomeScreen.identityUnavailableMessage), findsOneWidget);
      expect(find.text('Hola,'), findsNothing);

      await tester.tap(find.text('Reintentar'));
      expect(retries, 1);
    },
  );
}
