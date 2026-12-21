import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/external_link_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';
import 'package:seniat/features/home/domain/home_repository.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/home/presentation/screens/home_screen.dart';
import 'package:seniat/features/home/presentation/widgets/home_skeleton.dart';

import '../../../support/load_app_fonts.dart';

class _MockHomeRepository extends Mock implements HomeRepository {}

/// El carrusel con lo que diga [_load], sin pasar por la red ni la sesion.
class _Carousel extends HomeCarouselNotifier {
  _Carousel(this._load);

  final Future<List<HomeCard>> Function() _load;

  @override
  Future<List<HomeCard>> build() => _load();
}

class _Links implements ExternalLinkService {
  _Links({this.result = true});

  final bool result;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return result;
  }

  @override
  Future<bool> dial(String number) async => result;
}

/// Las cuatro tarjetas de `docs/home-carousel-mobile.md`, una por tipo.
final _cards = [
  const HomeCard(
    status: HomeCardStatus.risk,
    title: 'Obligación vencida',
    description:
        'Su obligación de 30-IMPUESTO AL VALOR AGREGADO del período 09/2026 '
        'venció el 15/10/2026.',
    link: InternalHomeCardLink(HomeDestination.calendar),
  ),
  const HomeCard(
    status: HomeCardStatus.due,
    title: 'Obligación por vencer',
    description:
        'Su obligación de 30-IMPUESTO AL VALOR AGREGADO del período 10/2026 '
        'vence el 16/11/2026.',
    link: InternalHomeCardLink(HomeDestination.calendar),
  ),
  const HomeCard(
    status: HomeCardStatus.achievement,
    title: 'Está al día',
    description: 'No tiene pendientes registrados, está actualmente al día.',
  ),
  HomeCard(
    status: HomeCardStatus.info,
    title: 'Jornada de atención',
    description: 'Atención especial a los contribuyentes durante esta semana.',
    link: ExternalHomeCardLink(Uri.parse('https://seniat.gob.ve/jornada')),
  ),
];

PersonalDashboard _personal({
  List<LinkedCompany>? companies,
  bool isRifInactive = false,
}) {
  const base = HomeDemoSource.personal;
  return PersonalDashboard(
    firstName: base.firstName,
    fullName: base.fullName,
    taxId: base.taxId,
    email: base.email,
    phone: base.phone,
    companies: companies ?? base.companies,
    isRifInactive: isRifInactive,
  );
}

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
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    PersonalDashboard? data,
    ValueChanged<HomeDestination>? onDestination,
    bool settle = true,
    Future<List<HomeCard>> Function()? carousel,
    ExternalLinkService? links,
    int unread = 0,
    bool biometricInvite = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(
      repository.personalDashboard,
    ).thenAnswer((_) async => Success(data ?? _personal()));

    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        homeCarouselProvider.overrideWith(
          () => _Carousel(carousel ?? () async => _cards),
        ),
        externalLinkServiceProvider.overrideWithValue(links ?? _Links()),
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
        // La campana cuenta los avisos del Centro, no un dato del panel.
        unreadNotificationsProvider.overrideWithValue(unread),
        biometricInviteProvider.overrideWith((ref) async => biometricInvite),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: HomeScreen(onDestination: onDestination)),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
    return container;
  }

  group('RIF no activo', () {
    Finder inFirst(String text) => find.descendant(
      of: find.byKey(const Key('today_notice_0')),
      matching: find.text(text),
    );

    testWidgets('va primero, antes que «Recomendado», sin la situacion', (
      tester,
    ) async {
      await pump(
        tester,
        biometricInvite: true,
        data: _personal(isRifInactive: true),
      );

      expect(inFirst('Tu RIF no está activo'), findsOneWidget);
      expect(inFirst('Atención'), findsOneWidget);
      expect(
        inFirst('Acude a tu oficina del SENIAT para regularizarlo.'),
        findsOneWidget,
      );
      // La situacion del padron es un control interno (QA, 2026-12-07).
      expect(find.textContaining('Situación'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('today_notice_1')),
          matching: find.text('Recomendado'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('no lleva boton', (tester) async {
      await pump(tester, data: _personal(isRifInactive: true));

      final notices = tester
          .widget<TodayCarousel>(find.byType(TodayCarousel))
          .notices;
      expect(notices.first.actionLabel, isNull);
      expect(notices.first.onAction, isNull);
    });

    testWidgets('sale aunque el carrusel falle', (tester) async {
      await pump(
        tester,
        data: _personal(isRifInactive: true),
        carousel: () async => throw const FailureException(NetworkFailure()),
      );

      expect(inFirst('Tu RIF no está activo'), findsOneWidget);
    });

    testWidgets('con el RIF activo no sale', (tester) async {
      await pump(tester);

      expect(find.text('Tu RIF no está activo'), findsNothing);
    });
  });

  group('invitacion a la biometria', () {
    testWidgets('sin biometria activa, «Recomendado» va primero y abre '
        'Autenticación biométrica', (tester) async {
      final destinations = <HomeDestination>[];
      await pump(
        tester,
        biometricInvite: true,
        onDestination: destinations.add,
      );

      final first = find.byKey(const Key('today_notice_0'));
      expect(
        find.descendant(of: first, matching: find.text('Recomendado')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: first,
          matching: find.text('Sin escribir tu clave.'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('today_notice_1')),
          matching: find.text('Obligación vencida'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: first, matching: find.text('Activar')),
      );
      expect(destinations, [HomeDestination.biometricAccess]);
    });

    testWidgets('con la biometria activa no sale', (tester) async {
      await pump(tester);

      expect(find.text('Recomendado'), findsNothing);
    });

    testWidgets('sale aunque el carrusel falle', (tester) async {
      await pump(
        tester,
        biometricInvite: true,
        carousel: () async => throw const FailureException(NetworkFailure()),
      );

      expect(find.text('Recomendado'), findsOneWidget);
    });
  });

  testWidgets('saluda con el nombre, el RIF y las empresas', (tester) async {
    await pump(tester);

    expect(find.text('Perfil personal'), findsOneWidget);
    expect(find.text('Hola, Mariana'), findsOneWidget);
    expect(
      find.text('RIF V000000010, una empresa vinculada'),
      findsOneWidget,
    );
  });

  testWidgets('sin empresas dice sin empresas vinculadas', (tester) async {
    await pump(tester, data: _personal(companies: const []));

    expect(
      find.text('RIF V000000010, sin empresas vinculadas'),
      findsOneWidget,
    );
  });

  testWidgets('el RIF va sin estado: no dice activo, vigente ni vencido', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('RIF activo'), findsNothing);
    expect(find.textContaining('Vigente'), findsNothing);
    expect(find.textContaining('Vencido'), findsNothing);
  });

  testWidgets('De interés trae las tarjetas del backend, en su orden', (
    tester,
  ) async {
    await pump(tester);

    final carousel = tester.widget<TodayCarousel>(find.byType(TodayCarousel));
    expect(carousel.label, 'De interés');
    expect(carousel.notices.map((n) => n.title), [
      'Obligación vencida',
      'Obligación por vencer',
      'Está al día',
      'Jornada de atención',
    ]);
    expect(carousel.notices.first.text, startsWith('Su obligación de 30-'));
  });

  testWidgets('cada tipo lleva el color que dio diseño', (tester) async {
    await pump(tester);

    final notices = tester
        .widget<TodayCarousel>(find.byType(TodayCarousel))
        .notices;
    expect(notices.map((n) => n.tone), [
      TodayNoticeTone.risk,
      TodayNoticeTone.due,
      TodayNoticeTone.achievement,
      TodayNoticeTone.info,
    ]);
  });

  testWidgets('solo las tarjetas con enlace llevan botón', (tester) async {
    await pump(tester);

    final notices = tester
        .widget<TodayCarousel>(find.byType(TodayCarousel))
        .notices;
    expect(notices.map((n) => n.actionLabel), [
      'Ver calendario',
      'Ver calendario',
      null,
      'Ver más',
    ]);
    expect(notices[2].onAction, isNull);
  });

  testWidgets('un enlace interno lleva a su pantalla', (tester) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    await tester.tap(find.text('Ver calendario').first);

    expect(opened, [HomeDestination.calendar]);
  });

  testWidgets('un enlace externo se abre fuera de la app', (tester) async {
    final links = _Links();
    await pump(tester, links: links);

    tester
        .widget<TodayCarousel>(find.byType(TodayCarousel))
        .notices
        .last
        .onAction!();
    await tester.pump();

    expect(links.opened, [Uri.parse('https://seniat.gob.ve/jornada')]);
    expect(find.text('No pudimos abrir el enlace'), findsNothing);
  });

  testWidgets('si el enlace externo no abre, lo dice', (tester) async {
    await pump(tester, links: _Links(result: false));

    tester
        .widget<TodayCarousel>(find.byType(TodayCarousel))
        .notices
        .last
        .onAction!();
    await tester.pumpAndSettle();

    expect(find.text('No pudimos abrir el enlace'), findsOneWidget);
  });

  testWidgets('sin tarjetas no hay carrusel', (tester) async {
    await pump(tester, carousel: () async => const []);

    expect(find.byType(TodayCarousel), findsNothing);
    expect(find.text('Accesos rápidos'), findsOneWidget);
  });

  group('errores del carrusel', () {
    const unavailable =
        'En este momento no podemos mostrarle su resumen de inicio. Intente '
        'de nuevo en unos minutos.';

    Future<List<HomeCard>> fail(Failure failure) async =>
        throw FailureException(failure);

    testWidgets('un 503 muestra el message del servicio con Reintentar', (
      tester,
    ) async {
      await pump(
        tester,
        carousel: () => fail(
          const ServerFailure(statusCode: 503, serverMessage: unavailable),
        ),
      );

      final notices = tester
          .widget<TodayCarousel>(find.byType(TodayCarousel))
          .notices;
      expect(notices, hasLength(1));
      expect(notices.single.title, 'Resumen no disponible');
      expect(notices.single.text, unavailable);
      expect(notices.single.actionLabel, 'Reintentar');
      expect(notices.single.tone, TodayNoticeTone.info);
    });

    testWidgets('Reintentar lo vuelve a pedir y muestra las tarjetas', (
      tester,
    ) async {
      var calls = 0;
      await pump(
        tester,
        carousel: () async {
          calls++;
          if (calls == 1) {
            throw const FailureException(
              ServerFailure(statusCode: 503, serverMessage: unavailable),
            );
          }
          return _cards;
        },
      );

      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.text('Resumen no disponible'), findsNothing);
      expect(
        tester
            .widget<TodayCarousel>(find.byType(TodayCarousel))
            .notices
            .map((n) => n.title),
        contains('Obligación vencida'),
      );
    });

    testWidgets('un 503 sin message usa un texto genérico', (tester) async {
      await pump(
        tester,
        carousel: () => fail(const ServerFailure(statusCode: 503)),
      );

      expect(
        find.text(
          'En este momento no podemos mostrar tu resumen. Intenta de nuevo '
          'en unos minutos.',
        ),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
    });

    for (final (name, failure) in <(String, Failure)>[
      ('500', const ServerFailure(statusCode: 500)),
      ('502', const ServerFailure(statusCode: 502)),
      ('403', const UnauthorizedFailure()),
      ('sin red', const NetworkFailure()),
      ('contrato', const UnknownFailure()),
    ]) {
      testWidgets('un error $name oculta el carrusel', (tester) async {
        await pump(tester, carousel: () => fail(failure));

        expect(find.byType(TodayCarousel), findsNothing);
        expect(find.text('Hola, Mariana'), findsOneWidget);
      });
    }
  });

  testWidgets('con empresas: Mi RIF, Estado de cuenta, Mis empresas y '
      'Facturación en la grilla', (tester) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    expect(find.text('Accesos rápidos'), findsOneWidget);
    for (final title in ['Mi RIF', 'Estado de cuenta', 'Mis empresas']) {
      await tester.ensureVisible(find.text(title));
      await tester.tap(find.text(title));
    }
    expect(opened, [
      HomeDestination.taxId,
      HomeDestination.accountStatement,
      HomeDestination.profileCompanies,
    ]);
    // Sin Cartelera, que repite la pestaña (diseño del 21/11).
    expect(find.text('Documentos y compromisos'), findsNothing);
    expect(find.text('Su expediente'), findsNothing);

    // Tres accesos: «Próximamente» ocupa el cuarto lugar de la grilla.
    final soon = find.byKey(const Key('quick_access_coming_soon'));
    expect(find.text('Facturación electrónica'), findsOneWidget);
    expect(find.text('Próximamente'), findsOneWidget);
    expect(
      tester.getSize(soon).width,
      moreOrLessEquals(
        tester.getSize(find.byKey(const Key('quick_access_0'))).width,
      ),
    );
    await tester.tap(soon, warnIfMissed: false);
    expect(opened, hasLength(3));
  });

  testWidgets('sin empresas: sin Mis empresas y Facturación a todo el ancho', (
    tester,
  ) async {
    await pump(tester, data: _personal(companies: const []));

    expect(find.text('Mis empresas'), findsNothing);
    final soon = tester.getSize(
      find.byKey(const Key('quick_access_coming_soon')),
    );
    final card = tester.getSize(find.byKey(const Key('quick_access_0')));
    expect(soon.width, greaterThan(card.width * 1.5));
  });

  testWidgets('con empresas, el avatar abre el selector', (tester) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add);

    await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));

    expect(opened, [HomeDestination.profileSelector]);
    expect(find.text('MS'), findsOneWidget);
  });

  testWidgets('sin empresas, el avatar también abre Cambiar de perfil', (
    tester,
  ) async {
    final opened = <HomeDestination>[];
    await pump(
      tester,
      data: _personal(companies: const []),
      onDestination: opened.add,
    );

    await tester.tap(find.bySemanticsLabel('Cambiar de perfil'));

    expect(opened, [HomeDestination.profileSelector]);
  });

  testWidgets('la campana muestra los no leidos y abre los avisos', (
    tester,
  ) async {
    final opened = <HomeDestination>[];
    await pump(tester, onDestination: opened.add, unread: 2);

    await tester.tap(find.bySemanticsLabel('Notificaciones, 2 sin leer'));

    expect(opened, [HomeDestination.notifications]);
  });

  testWidgets('mientras carga muestra la forma del Inicio, no un cargador', (
    tester,
  ) async {
    await pump(tester, settle: false);

    expect(find.byType(HomeSkeleton), findsOneWidget);
    expect(find.byType(SeniatLoader), findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(HomeSkeleton), findsNothing);
  });

  testWidgets('mientras llegan los avisos, el carrusel se ve en esqueleto y '
      'no empuja nada al llegar', (tester) async {
    final cards = Completer<List<HomeCard>>();
    await pump(tester, settle: false, carousel: () => cards.future);
    await tester.pump(const Duration(milliseconds: 500));

    final skeleton = find.byKey(const Key('today_carousel_skeleton'));
    expect(skeleton, findsOneWidget);
    expect(find.text('Hola, Mariana'), findsOneWidget);
    final accessBefore = tester.getTopLeft(find.text('Accesos rápidos')).dy;

    cards.complete(_cards);
    await tester.pumpAndSettle();

    expect(skeleton, findsNothing);
    expect(find.byType(TodayCarousel), findsOneWidget);
    final accessAfter = tester.getTopLeft(find.text('Accesos rápidos')).dy;
    // Casi el mismo lugar: el esqueleto no adivina el texto de cada aviso.
    expect((accessAfter - accessBefore).abs(), lessThan(80));
  });

  testWidgets('si el carrusel falla, el esqueleto se va', (tester) async {
    await pump(
      tester,
      carousel: () async =>
          throw const FailureException(ServerFailure(statusCode: 500)),
    );

    expect(find.byKey(const Key('today_carousel_skeleton')), findsNothing);
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(
      repository.personalDashboard,
    ).thenAnswer((_) async => Success(_personal()));
    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        homeCarouselProvider.overrideWith(() => _Carousel(() async => _cards)),
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
      ],
    );
    addTearDown(container.dispose);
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

    expect(tester.takeException(), isNull);
  });
}
