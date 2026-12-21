import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';
import 'package:seniat/features/home/domain/home_repository.dart';
import 'package:seniat/features/home/presentation/home_providers.dart';
import 'package:seniat/features/home/presentation/widgets/profile_switch_sheet.dart';

class _MockHomeRepository extends Mock implements HomeRepository {}

class _MockRelationships extends Mock implements RelationshipsSource {}

/// Registra los cambios pedidos, sin cambiar nada.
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

/// Las empresas de prueba, con nombres desordenados a proposito.
List<LinkedCompany> _companies(int count) => [
  for (var i = 0; i < count; i++)
    LinkedCompany(
      rif: 'J${(100000000 + i).toString().padLeft(9, '0')}',
      legalName: _names[i % _names.length] + (i < _names.length ? '' : ' $i'),
      status: 'Vinculada',
      personRole: i.isEven ? 'Accionista' : 'Representante legal',
    ),
];

const _names = [
  'Zeta Servicios, C.A.',
  'Ávila Comercial, C.A.',
  'Bodegón El Llano, C.A.',
  'Inversiones Orinoco Digital, C.A.',
  'Distribuidora Maracay, S.A.',
  'Constructora Guayana, C.A.',
];

class _Opened {
  int requests = 0;
  int link = 0;
}

void main() {
  setUpAll(() => registerFallbackValue(<String>[]));

  Future<({_SpySwitch switcher, _Opened opened})> pump(
    WidgetTester tester, {
    List<LinkedCompany>? companies,
    List<PendingCompanyRequest> requests = const [],
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repository = _MockHomeRepository();
    final dashboard = companies == null
        ? HomeDemoSource.personal
        : PersonalDashboard(
            firstName: 'Mariana',
            fullName: 'Mariana Salas',
            taxId: 'V000000010',
            email: 'mariana@ejemplo.test',
            phone: '0412-000-0001',
            companies: companies,
          );
    when(repository.linkedCompanies).thenReturn(dashboard.companies);
    when(
      repository.personalDashboard,
    ).thenAnswer((_) async => Success(dashboard));

    final relationships = _MockRelationships();
    when(
      () => relationships.myRequests(any()),
    ).thenAnswer((_) async => const Success(<RelationshipRequestDto>[]));
    when(
      relationships.myRelationships,
    ).thenAnswer((_) async => const Success(<RelationshipDto>[]));

    final switcher = _SpySwitch();
    final opened = _Opened();
    final container = ProviderContainer(
      overrides: [
        homeRepositoryProvider.overrideWithValue(repository),
        sessionTaxpayerProvider.overrideWithValue(null),
        sessionLinksProvider.overrideWithValue(SessionLinks.none),
        relationshipsSourceProvider.overrideWithValue(relationships),
        profileSwitchProvider.overrideWith(() => switcher),
      ],
    );
    addTearDown(container.dispose);
    requests.forEach(
      container.read(pendingCompanyRequestsProvider.notifier).record,
    );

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
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showProfileSwitchSheet(
                  context,
                  onRequests: () => opened.requests++,
                  onLinkCompany: () => opened.link++,
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return (switcher: switcher, opened: opened);
  }

  testWidgets('es una hoja «Cambiar de perfil» sin los textos del selector '
      'viejo', (tester) async {
    await pump(tester);

    expect(find.text('Cambiar de perfil'), findsOneWidget);
    for (final gone in [
      'Seleccionar perfil',
      'Cada perfil tiene sus propias obligaciones y permisos.',
      'Mi perfil personal',
    ]) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    expect(find.textContaining('Cambiar de perfil no cambia'), findsNothing);
  });

  testWidgets('el perfil personal en uso y la empresa con solo su rol', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('Mariana Salas'), findsOneWidget);
    expect(find.text('En uso, perfil personal'), findsOneWidget);
    expect(find.text('Mi empresa'), findsOneWidget);
    expect(find.text('Inversiones Orinoco Digital, C.A.'), findsOneWidget);
    expect(find.text('Accionista'), findsOneWidget);
    expect(find.textContaining('RIF'), findsNothing);
  });

  testWidgets('tocar una empresa cierra la hoja y pide el cambio', (
    tester,
  ) async {
    final (:switcher, opened: _) = await pump(tester);

    await tester.tap(find.text('Inversiones Orinoco Digital, C.A.'));
    await tester.pumpAndSettle();

    expect(switcher.selected, [
      const CompanyProfileSelection(HomeDemoSource.companyRif),
    ]);
    expect(find.text('Cambiar de perfil'), findsNothing);
  });

  testWidgets('tocar el perfil en uso solo cierra', (tester) async {
    final (:switcher, opened: _) = await pump(tester);

    await tester.tap(find.text('Mariana Salas'));
    await tester.pumpAndSettle();

    expect(switcher.selected, isEmpty);
    expect(find.text('Cambiar de perfil'), findsNothing);
  });

  testWidgets('de 2 a 5 es una lista compacta sin buscador', (tester) async {
    await pump(tester, companies: _companies(3));

    expect(find.text('Mis empresas'), findsOneWidget);
    expect(find.byKey(const Key('profile_sheet_search')), findsNothing);
  });

  group('con 6 o más', () {
    testWidgets('buscador y «Todas» en orden alfabético', (tester) async {
      await pump(tester, companies: _companies(6));

      expect(find.byKey(const Key('profile_sheet_search')), findsOneWidget);
      expect(find.text('Busca por nombre o RIF'), findsOneWidget);
      expect(find.text('Todas'), findsOneWidget);
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(
        top('Ávila Comercial, C.A.'),
        lessThan(top('Bodegón El Llano, C.A.')),
      );
      expect(
        top('Constructora Guayana, C.A.'),
        lessThan(top('Distribuidora Maracay, S.A.')),
      );
    });

    testWidgets('busca sin acentos ni mayúsculas', (tester) async {
      await pump(tester, companies: _companies(6));

      await tester.enterText(
        find.byKey(const Key('profile_sheet_search')),
        'AVILA',
      );
      await tester.pumpAndSettle();

      expect(find.text('Resultados (1)'), findsOneWidget);
      expect(find.text('Ávila Comercial, C.A.'), findsOneWidget);
      expect(find.text('Zeta Servicios, C.A.'), findsNothing);
    });

    testWidgets('por RIF muestra el RIF, con o sin guiones', (tester) async {
      await pump(tester, companies: _companies(6));

      await tester.enterText(
        find.byKey(const Key('profile_sheet_search')),
        'J-10000000-3',
      );
      await tester.pumpAndSettle();

      expect(find.text('Resultados (1)'), findsOneWidget);
      expect(find.text('J100000003'), findsOneWidget);
    });

    testWidgets('sin resultados ofrece Vincular otra empresa', (tester) async {
      final (switcher: _, :opened) = await pump(
        tester,
        companies: _companies(6),
      );

      await tester.enterText(
        find.byKey(const Key('profile_sheet_search')),
        'nada que ver',
      );
      await tester.pumpAndSettle();

      expect(find.text('Prueba con otro nombre o con el RIF'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile_sheet_no_results_link')));
      await tester.pumpAndSettle();
      expect(opened.link, 1);
      expect(find.text('Cambiar de perfil'), findsNothing);
    });
  });

  testWidgets('con 20 o más, títulos por letra', (tester) async {
    await pump(tester, companies: _companies(24));

    expect(find.text('Todas'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
  });

  group('pie', () {
    testWidgets('Solicitudes e invitaciones cuenta lo que espera', (
      tester,
    ) async {
      final (switcher: _, :opened) = await pump(
        tester,
        requests: const [
          PendingCompanyRequest(
            rif: 'J313371661',
            legalName: 'EXICOL C.A',
            document: 'V-13854622',
            role: 'Autorizado',
          ),
        ],
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('profile_sheet_requests')),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('Una solicitud en espera de aprobación'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('profile_sheet_requests')));
      await tester.pumpAndSettle();
      expect(opened.requests, 1);
      expect(find.text('Cambiar de perfil'), findsNothing);
    });

    testWidgets('sin nada que esperar no hay número', (tester) async {
      await pump(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('profile_sheet_requests')),
          matching: find.text('0'),
        ),
        findsNothing,
      );
    });

    testWidgets('Vincular otra empresa avisa y cierra', (tester) async {
      final (switcher: _, :opened) = await pump(tester);

      await tester.tap(find.byKey(const Key('profile_sheet_link_company')));
      await tester.pumpAndSettle();

      expect(opened.link, 1);
    });

    testWidgets('sin empresas también están las dos acciones', (tester) async {
      await pump(tester, companies: const []);

      expect(find.byKey(const Key('profile_sheet_requests')), findsOneWidget);
      expect(
        find.byKey(const Key('profile_sheet_link_company')),
        findsOneWidget,
      );
      expect(find.text('Mi empresa'), findsNothing);
    });
  });

  testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
    await pump(
      tester,
      companies: _companies(8),
      size: const Size(320, 640),
      textScale: 1.6,
    );

    expect(tester.takeException(), isNull);
  });
}
