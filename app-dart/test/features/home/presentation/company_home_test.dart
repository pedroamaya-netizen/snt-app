import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/domain/home_repository.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/home/presentation/screens/home_screen.dart';

import '../../../support/load_app_fonts.dart';

class _MockHomeRepository extends Mock implements HomeRepository {}

/// El carrusel con [cards], sin pasar por la red ni la sesion.
class _Carousel extends HomeCarouselNotifier {
  _Carousel(this.cards);

  final List<HomeCard> cards;

  @override
  Future<List<HomeCard>> build() async => cards;
}

/// Lo que backend devuelve para la empresa del token de `signin-switch`.
const _companyCards = [
  HomeCard(
    status: HomeCardStatus.due,
    title: 'Obligación por vencer',
    description:
        'Su obligación de 30-IMPUESTO AL VALOR AGREGADO del período 10/2026 '
        'vence el 16/11/2026.',
    link: InternalHomeCardLink(HomeDestination.calendar),
  ),
  HomeCard(
    status: HomeCardStatus.info,
    title: 'Sin informaciones',
    description: 'No tiene informaciones que mostrar.',
  ),
];

void main() {
  setUpAll(() async {
    registerFallbackValue(const PersonalProfile());
    // Con la letra real: los desbordes con la de prueba no son los de la app.
    await loadAppFonts();
  });

  late _MockHomeRepository repository;

  setUp(() {
    repository = _MockHomeRepository();
    when(repository.linkedCompanies).thenReturn(const []);
    when(
      repository.personalDashboard,
    ).thenAnswer((_) async => const Success(HomeDemoSource.personal));
    when(
      () => repository.companyDashboard(any()),
    ).thenAnswer((_) async => const Success(HomeDemoSource.company));
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    ValueChanged<HomeDestination>? onDestination,
    Set<CompanyAction> permissions = const {
      CompanyAction.approveAccessRequests,
      CompanyAction.inviteUsers,
      CompanyAction.revokeUsers,
    },
    bool sessionFails = false,
    List<HomeCard> cards = _companyCards,
    Widget? companyTasks,
    bool biometricInvite = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        homeCarouselProvider.overrideWith(() => _Carousel(cards)),
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
        biometricInviteProvider.overrideWith((ref) async => biometricInvite),
        companySessionProvider.overrideWith((ref) async {
          if (sessionFails) throw const FailureException(NetworkFailure());
          return CompanySession(roleLabel: 'X', permissions: permissions);
        }),
      ],
    );
    addTearDown(container.dispose);
    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection(HomeDemoSource.companyRif);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: HomeScreen(
              onDestination: onDestination,
              companyTasks: companyTasks,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  List<String> noticeTitles(WidgetTester tester) => tester
      .widget<TodayCarousel>(find.byType(TodayCarousel))
      .notices
      .map((n) => n.title)
      .toList();

  testWidgets('muestra la razon social y el RIF, sin persona ni rol', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Inversiones Orinoco Digital, C.A.'), findsOneWidget);
    expect(find.text('RIF J000000022, activa'), findsOneWidget);
    expect(find.textContaining('Administrador PJ Demo'), findsNothing);
    expect(find.text('Demo: cambiar de rol'), findsNothing);
  });

  testWidgets('Tu empresa hoy trae las tarjetas del backend', (
    tester,
  ) async {
    await pump(tester);

    final carousel = tester.widget<TodayCarousel>(find.byType(TodayCarousel));
    expect(carousel.label, 'Tu empresa hoy');
    expect(noticeTitles(tester), [
      'Obligación por vencer',
      'Sin informaciones',
    ]);
    expect(carousel.notices.map((n) => n.tone), [
      TodayNoticeTone.due,
      TodayNoticeTone.info,
    ]);
  });

  testWidgets('sin biometria activa, «Recomendado» va primero', (
    tester,
  ) async {
    final destinations = <HomeDestination>[];
    await pump(tester, biometricInvite: true, onDestination: destinations.add);

    final first = find.byKey(const Key('today_notice_0'));
    expect(
      find.descendant(of: first, matching: find.text('Recomendado')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: first, matching: find.text('Activar')),
    );
    expect(destinations, [HomeDestination.biometricAccess]);
  });

  testWidgets('con el RIF de la empresa no activo, el aviso va primero', (
    tester,
  ) async {
    const base = HomeDemoSource.company;
    when(() => repository.companyDashboard(any())).thenAnswer(
      (_) async => Success(
        CompanyDashboard(
          legalName: base.legalName,
          rif: base.rif,
          personName: base.personName,
          personRole: base.personRole,
          isRifInactive: true,
        ),
      ),
    );

    await pump(tester);

    expect(noticeTitles(tester), [
      'Tu RIF no está activo',
      'Obligación por vencer',
      'Sin informaciones',
    ]);
    expect(
      tester
          .widget<TodayCarousel>(find.byType(TodayCarousel))
          .notices
          .first
          .tone,
      TodayNoticeTone.risk,
    );
  });

  testWidgets('las tarjetas no cambian con los permisos', (tester) async {
    // Antes la demo armaba avisos por rol; ahora manda el backend.
    // Las mismas que ve quien gestiona accesos (arriba).
    await pump(tester, permissions: const {CompanyAction.download});

    expect(noticeTitles(tester), [
      'Obligación por vencer',
      'Sin informaciones',
    ]);
  });

  testWidgets('el botón de una tarjeta lleva a su pantalla', (tester) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    await tester.tap(find.text('Ver calendario'));

    expect(opened, [HomeDestination.calendar]);
  });

  testWidgets('sin tarjetas no hay carrusel', (tester) async {
    await pump(tester, cards: const []);

    expect(find.byType(TodayCarousel), findsNothing);
    expect(find.text('Mis tareas en esta empresa'), findsOneWidget);
  });

  testWidgets('con permiso de personas: Mi RIF, Estado de cuenta, Personas y '
      'accesos y Mi expediente', (tester) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    for (final title in [
      'Mi RIF',
      'Estado de cuenta',
      'Personas y accesos',
      'Mi expediente',
    ]) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
    }
    expect(opened, [
      HomeDestination.taxId,
      HomeDestination.companyAccountStatement,
      HomeDestination.companyPeople,
      HomeDestination.companyDetails,
    ]);
    expect(find.text('Solicitudes y usuarios'), findsOneWidget);
    expect(find.text('Actas y documentos del SAREN'), findsOneWidget);
    // Sin Declaraciones como consulta (diseño del 21/11).
    expect(find.text('Declaraciones'), findsNothing);
    // Cuatro accesos: «Facturación electrónica» va a todo el ancho.
    final soon = tester.getSize(
      find.byKey(const Key('quick_access_coming_soon')),
    );
    final card = tester.getSize(find.byKey(const Key('quick_access_0')));
    expect(soon.width, greaterThan(card.width * 1.5));
  });

  testWidgets('quien solo invita también ve Personas y accesos', (
    tester,
  ) async {
    await pump(tester, permissions: const {CompanyAction.inviteUsers});

    expect(find.text('Personas y accesos'), findsOneWidget);
    expect(find.text('Cartelera fiscal'), findsNothing);
  });

  testWidgets('si la sesión de la empresa falla, la Cartelera fiscal', (
    tester,
  ) async {
    // Falla cerrado: un acceso que termina en 403 es peor que no mostrarlo.
    await pump(tester, sessionFails: true);

    expect(find.text('Personas y accesos'), findsNothing);
    expect(find.text('Cartelera fiscal'), findsOneWidget);
  });

  testWidgets('sin ese permiso, la Cartelera fiscal en su lugar', (
    tester,
  ) async {
    final opened = <HomeDestination>[];
    await pump(
      tester,
      permissions: const {CompanyAction.download},
      onDestination: opened.add,
    );

    expect(find.text('Personas y accesos'), findsNothing);
    await tester.ensureVisible(find.text('Cartelera fiscal'));
    await tester.tap(find.text('Cartelera fiscal'));
    expect(opened, [HomeDestination.portfolio]);
    expect(find.text('Declaradas y pagadas'), findsOneWidget);
  });

  testWidgets('Mis tareas lleva lo que arma el router y Ver todo las abre', (
    tester,
  ) async {
    final opened = <HomeDestination>[];
    await pump(
      tester,
      onDestination: opened.add,
      companyTasks: const Text('Las dos primeras tareas'),
    );

    expect(find.text('Mis tareas en esta empresa'), findsOneWidget);
    expect(find.text('Las dos primeras tareas'), findsOneWidget);
    expect(find.text('Ver el estado de la empresa'), findsNothing);
    await tester.tap(find.text('Ver todo'));

    expect(opened, [HomeDestination.tasks]);
  });

  testWidgets('con otras empresas, el avatar lleva el edificio y abre el '
      'selector', (tester) async {
    when(
      repository.linkedCompanies,
    ).thenReturn(HomeDemoSource.personal.companies);
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    expect(find.byKey(const Key('profile_avatar_company')), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));

    expect(opened, [HomeDestination.profileSelector]);
  });

  testWidgets('la cuenta propia sin otras empresas abre Cambiar de perfil', (
    tester,
  ) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));

    expect(opened, [HomeDestination.profileSelector]);
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        homeCarouselProvider.overrideWith(() => _Carousel(_companyCards)),
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
      ],
    );
    addTearDown(container.dispose);
    container.read(activeProfileProvider.notifier).debugProfile =
        const CompanyProfileSelection(HomeDemoSource.companyRif);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.6,
            maxScaleFactor: 1.6,
            child: child!,
          ),
          home: const Scaffold(body: HomeScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Un desborde hace fallar la prueba solo, con el detalle de donde.
  });
}
