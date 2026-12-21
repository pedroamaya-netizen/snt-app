import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_company_role.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/company/data/company_activity_repository_impl.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/data/company_relations_repository_impl.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/data/company_shareholders_repository_impl.dart';
import 'package:seniat/features/company/data/company_tasks_repository_impl.dart';
import 'package:seniat/features/company/data/corporate_record_repository_impl.dart';
import 'package:seniat/features/company/data/establishments_repository_impl.dart';
import 'package:seniat/features/company/domain/company_activity_repository.dart';
import 'package:seniat/features/company/domain/company_relations_repository.dart';
import 'package:seniat/features/company/domain/company_shareholders_repository.dart';
import 'package:seniat/features/company/domain/company_tasks_repository.dart';
import 'package:seniat/features/company/domain/corporate_record_repository.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';
import 'package:seniat/features/company/domain/entities/company_checklist.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';
import 'package:seniat/features/company/domain/establishments_repository.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/screens/company_more_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_organisation_screens.dart';
import 'package:seniat/features/company/presentation/screens/company_tasks_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_work_screens.dart';
import 'package:seniat/features/company/presentation/screens/new_branch_screen.dart';
import 'package:seniat/features/company/presentation/widgets/company_task_rows.dart';
import 'package:seniat/features/company/presentation/widgets/company_tasks_preview.dart';

import '../../../support/app_icon_finder.dart';
import '../../../support/fake_address_catalogs.dart';
import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

const String _rif = CompanyDemoWorkspace.rif;

void _noop() {}

/// Establecimientos que responden lo que diga [result], y cuentan las
/// lecturas.
/// Tareas de la API a pedido. Por defecto, nada que mostrar: asi los tests
/// de la lista simulada no dependen de la seccion real.
class _Tasks implements CompanyTasksRepository {
  _Tasks([
    this.result = const Success(CompanyChecklist(canAddBranches: false)),
  ]);

  final Result<CompanyChecklist> result;

  @override
  Future<Result<CompanyChecklist>> checklist() async => result;
}

/// Historial por paginas: la primera trae [first] y, con cursor, [next].
class _Activity implements CompanyActivityRepository {
  _Activity({required this.first, this.next});

  Result<ActivityPage> first;
  Result<ActivityPage>? next;
  final cursors = <String?>[];

  @override
  Future<Result<ActivityPage>> page({String? cursor}) async {
    cursors.add(cursor);
    return cursor == null ? first : next!;
  }
}

const _entry = ActivityEntry(
  actor: ActivityActor.person,
  actorName: 'PEREZ ANA',
  action: 'Ingresó a la empresa',
  time: '14/11/2026, 08:00',
  module: 'Acceso a la empresa',
);

/// Devuelve [results] en orden; el ultimo se repite.
class _CorporateRecords implements CorporateRecordRepository {
  _CorporateRecords(this.results);

  final List<Result<CorporateRecord>> results;
  int calls = 0;

  @override
  Future<Result<CorporateRecord>> record() async {
    calls++;
    return results[(calls - 1).clamp(0, results.length - 1)];
  }
}

class _Establishments implements EstablishmentsRepository {
  _Establishments(this.result);

  Result<List<Establishment>> result;
  int calls = 0;

  @override
  Future<Result<List<Establishment>>> establishments() async {
    calls++;
    return result;
  }

  @override
  Future<Result<void>> addBranch(
    FiscalAddress address, {
    String? phoneDigits,
  }) async => const Success(null);
}

Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  ActiveProfile profile = const CompanyProfileSelection(_rif),
  CompanyRole? role,
  double textScale = 1,
  Size? surfaceSize,
  CompanyRelationsRepository? relations,
  CompanyShareholdersRepository? shareholders,
  EstablishmentsRepository? establishments,
  CompanyTasksRepository? tasks,
  CompanyActivityRepository? activity,
  CorporateRecordRepository? corporateRecord,
  SessionLinks links = SessionLinks.none,
  Set<CompanyAction>? permissions,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      sessionLinksProvider.overrideWithValue(links),
      companySessionProvider.overrideWith(
        (ref) async => CompanySession(
          roleLabel: 'Representante legal',
          permissions: permissions ?? CompanyAction.values.toSet(),
        ),
      ),
      companyRepositoryProvider.overrideWithValue(
        const DemoCompanyRepository(latency: Duration.zero),
      ),
      companyRelationsRepositoryProvider.overrideWithValue(
        relations ??
            const DemoCompanyRelationsRepository(latency: Duration.zero),
      ),
      companyShareholdersRepositoryProvider.overrideWithValue(
        shareholders ??
            const DemoCompanyShareholdersRepository(latency: Duration.zero),
      ),
      // Los catalogos del alta en memoria: los reales pegarian a la red.
      addressCatalogRepositoryProvider.overrideWithValue(FakeAddressCatalogs()),
      establishmentsRepositoryProvider.overrideWithValue(
        establishments ?? DemoEstablishmentsRepository(latency: Duration.zero),
      ),
      companyTasksRepositoryProvider.overrideWithValue(tasks ?? _Tasks()),
      companyActivityRepositoryProvider.overrideWithValue(
        activity ?? const DemoCompanyActivityRepository(latency: Duration.zero),
      ),
      corporateRecordRepositoryProvider.overrideWithValue(
        corporateRecord ??
            const DemoCorporateRecordRepository(latency: Duration.zero),
      ),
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
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  if (role != null) {
    container.read(activeCompanyRoleProvider.notifier).select(role);
    await tester.pumpAndSettle();
  }

  return container;
}

void main() {
  group('contexto', () {
    testWidgets('toda pantalla dice la empresa, sin la persona de la demo', (
      tester,
    ) async {
      // CompanyScaffold lo centraliza. La persona y el rol eran de la demo y
      // con sesion real decian «Administrador PJ Demo» (diseno del 21/11).
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        role: CompanyRole.shareholder,
      );

      expect(find.text('Inversiones Orinoco Digital, C.A.'), findsWidgets);
      expect(find.textContaining('C.A. · '), findsNothing);
    });

    testWidgets('con perfil personal invita a cambiar de empresa', (
      tester,
    ) async {
      // Llegar aca sin empresa activa es un error de navegación; la pantalla
      // lo dice en vez de quedarse en blanco.
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        profile: const PersonalProfile(),
      );

      expect(find.text('No pudimos cargar la empresa'), findsOneWidget);
      expect(
        find.textContaining('Cambia a una empresa'),
        findsOneWidget,
      );
    });
  });

  group('CompanyMoreScreen', () {
    testWidgets('bajo el titulo, quien entro y su rol, sin %', (tester) async {
      await pumpScreen(
        tester,
        const CompanyMoreScreen(actions: []),
        links: SessionLinks(
          origin: const SessionOrigin(
            username: 'mariana',
            displayName: 'Mariana Salas',
            rif: 'V123456789',
          ),
          companies: [
            SessionCompany(
              rif: rawRif(_rif),
              legalName: 'EMPRESA',
              relations: const ['SOCIO'],
            ),
          ],
        ),
      );

      expect(find.text('Mariana Salas, accionista'), findsOneWidget);
    });

    testWidgets('la cuenta de la propia empresa va sin bajada', (
      tester,
    ) async {
      await pumpScreen(tester, const CompanyMoreScreen(actions: []));

      expect(find.byKey(const Key('services_subtitle')), findsNothing);
    });

    testWidgets('los textos del diseño del 21/11', (tester) async {
      await pumpScreen(tester, const CompanyMoreScreen(actions: []));

      for (final text in [
        'Obligaciones declaradas y pagadas',
        'Actas y documentos del SAREN',
        'Usuarios autorizados y solicitudes',
        'Estructura de la empresa',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('se ve como Servicios de la persona, con Empresa', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyMoreScreen(actions: []),
        role: CompanyRole.shareholder,
      );

      expect(find.text('Servicios'), findsOneWidget);
      expect(find.text('Todo lo que puede hacer en la app.'), findsNothing);
      for (final title in [
        'Mi RIF y pagos',
        'Documentos',
        'Empresa',
      ]) {
        expect(find.text(title), findsWidgets, reason: title);
      }
      for (final label in [
        'Mi RIF',
        'Estado de cuenta',
        'Cartelera fiscal',
        'Mi expediente',
        'Personas y accesos',
        'Accionistas y beneficiarios',
        'Establecimientos',
        'Actividad y auditoría',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Declaraciones'), findsNothing);
      // El asesor tributario, apagado; las consultas publicas, borradas.
      expect(CompanyMoreScreen.helpSectionEnabled, isFalse);
      for (final gone in [
        'Notificaciones',
        'Perfil y seguridad',
        'Ayuda',
        'Ayuda y comunicación',
        'Consultas públicas',
        'Asesor tributario',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(findAppIcon(LucideIcons.lock), findsNothing);
    });

    testWidgets('cada fila habilitada avisa su destino, con cualquier rol', (
      tester,
    ) async {
      final opened = <CompanyDestination>[];
      await pumpScreen(
        tester,
        CompanyMoreScreen(actions: const [], onDestination: opened.add),
        role: CompanyRole.shareholder,
      );

      final shown = [
        for (final section in CompanyMoreScreen.sections)
          for (final row in section.rows) ?row.destination,
      ];
      for (final destination in shown) {
        final row = find.byKey(Key('company_menu_${destination.name}'));
        await tester.ensureVisible(row);
        await tester.tap(row);
      }

      expect(opened, shown);
      expect(shown, isNot(contains(CompanyDestination.assistant)));
    });
  });

  group('CompanyTasksPreview', () {
    testWidgets('lleva las dos primeras de Mis tareas', (tester) async {
      await pumpScreen(
        tester,
        const Scaffold(body: CompanyTasksPreview()),
        role: CompanyRole.legalRepresentative,
      );

      final rows = find.byType(CompanyTaskRow);
      expect(rows, findsNWidgets(CompanyTasksPreview.maxRows));
    });

    testWidgets('la tarea real de personas va primero', (tester) async {
      await pumpScreen(
        tester,
        const Scaffold(body: CompanyTasksPreview()),
        role: CompanyRole.legalRepresentative,
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.pending,
              pendingRequests: 1,
              canAddBranches: false,
            ),
          ),
        ),
      );

      expect(
        find.byKey(const Key('company_home_task_people')),
        findsOneWidget,
      );
      expect(find.byType(CompanyTaskRow), findsOneWidget);
    });

    testWidgets('sin APPROVE_ACCESS_REQUESTS no pide aprobar solicitudes', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const Scaffold(body: CompanyTasksPreview()),
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.pending,
              pendingRequests: 1,
              canAddBranches: true,
            ),
          ),
        ),
        permissions: {CompanyAction.download},
      );

      expect(find.byKey(const Key('company_home_task_people')), findsNothing);
    });

    testWidgets(
      'Mis tareas sin permisos no ofrece aprobar ni agregar sucursal',
      (
        tester,
      ) async {
        await pumpScreen(
          tester,
          const CompanyTasksScreen(),
          tasks: _Tasks(
            const Success(
              CompanyChecklist(
                people: PeopleTaskStatus.pending,
                pendingRequests: 2,
                canAddBranches: true,
              ),
            ),
          ),
          permissions: {CompanyAction.download},
        );

        expect(find.byKey(const Key('company_tasks_people')), findsNothing);
        expect(find.byKey(const Key('company_tasks_add_branch')), findsNothing);
      },
    );

    testWidgets('«Suma a tu equipo» la ve quien invita aunque no apruebe', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.pending,
              canAddBranches: false,
            ),
          ),
        ),
        permissions: {CompanyAction.inviteUsers},
      );

      expect(find.byKey(const Key('company_tasks_people')), findsOneWidget);
    });

    testWidgets('sin tareas dice el vacío del diseño', (tester) async {
      await pumpScreen(
        tester,
        const Scaffold(body: CompanyTasksPreview()),
        role: CompanyRole.administrator,
      );

      expect(find.text('Sin tareas pendientes'), findsOneWidget);
      expect(
        find.text(
          'Cuando haya algo por hacer en esta empresa, aparecerá aquí.',
        ),
        findsOneWidget,
      );
      expect(find.text('Ver el estado de la empresa'), findsNothing);
    });
  });

  group('CompanyTasksScreen', () {
    StatusTag tagOf(WidgetTester tester, String label) =>
        tester.widget<StatusTag>(
          find.ancestor(of: find.text(label), matching: find.byType(StatusTag)),
        );

    testWidgets('lista las del rol con modulo, origen y limite', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
      );

      expect(find.text('Mis tareas en esta empresa'), findsOneWidget);
      // Sin el rol de la demo en el subtitulo: sin origen de switch, nada.
      expect(find.text('Carlos Rivas, representante legal'), findsNothing);
      expect(
        find.text('Licencia municipal por renovar'),
        findsOneWidget,
      );
      expect(
        find.text('Cartelera, Cartelera fiscal. Límite: 10/08/2026'),
        findsOneWidget,
      );
    });

    testWidgets('las de facturacion quedan ocultas', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
      );

      expect(find.text('2 facturas sin sello fiscal'), findsNothing);
      expect(find.text('Factura FE-2026-000185 observada'), findsNothing);
    });

    testWidgets('el accionista ve solo las suyas', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.shareholder,
      );

      expect(find.text('Registro pendiente de Andrés León'), findsOneWidget);
      expect(find.text('Retenciones de IVA de julio 2026'), findsNothing);
    });

    testWidgets('el administrador ve el vacio del prototipo', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.administrator,
      );

      expect(find.text('Sin tareas pendientes'), findsOneWidget);
      expect(
        find.text(
          'Cuando haya algo por hacer en esta empresa, aparecerá aquí.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('la prioridad media va en ambar', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
      );

      expect(tagOf(tester, 'Por renovar').tone, StatusTone.warning);
    });

    testWidgets('la hoja trae modulo, origen, limite y estado', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
      );

      await tester.tap(find.text('Licencia municipal por renovar'));
      await tester.pumpAndSettle();

      for (final (label, value) in [
        ('Módulo', 'Cartelera'),
        ('Origen', 'Cartelera fiscal'),
        ('Límite', '10/08/2026'),
        ('Estado', 'Por renovar'),
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
        expect(find.text(value), findsWidgets, reason: value);
      }
    });

    testWidgets('Abrir cierra la hoja y avisa el modulo', (tester) async {
      final opened = <CompanyTaskDestination>[];
      await pumpScreen(
        tester,
        CompanyTasksScreen(onOpen: opened.add),
        role: CompanyRole.legalRepresentative,
      );

      await tester.tap(find.text('Licencia municipal por renovar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      // Cartelera abre la cartelera (DESTINO_MODULO del diseno).
      expect(opened, [CompanyTaskDestination.portfolio]);
      expect(find.text('Módulo'), findsNothing);
    });

    testWidgets('las solicitudes por aprobar van arriba y abren Personas', (
      tester,
    ) async {
      final opened = <CompanyTaskDestination>[];
      await pumpScreen(
        tester,
        CompanyTasksScreen(onOpen: opened.add),
        role: CompanyRole.legalRepresentative,
        tasks: const DemoCompanyTasksRepository(latency: Duration.zero),
      );

      final people = find.byKey(const Key('company_tasks_people'));
      expect(
        find.descendant(
          of: people,
          matching: find.text('Dos solicitudes de acceso por aprobar'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: people, matching: find.text('Por aprobar')),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(people).dy,
        lessThan(
          tester.getTopLeft(find.text('Licencia municipal por renovar')).dy,
        ),
      );

      await tester.tap(people);
      await tester.pumpAndSettle();

      expect(opened, [CompanyTaskDestination.people]);
    });

    testWidgets('una sola solicitud va en singular', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.pending,
              relatedPersons: 1,
              pendingRequests: 1,
              canAddBranches: true,
            ),
          ),
        ),
      );

      expect(
        find.text('Una solicitud de acceso por aprobar'),
        findsOneWidget,
      );
    });

    testWidgets('sin solicitudes explica como se suma alguien', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        // El administrador no tiene tareas simuladas: queda solo la real, en
        // vez del vacio.
        role: CompanyRole.administrator,
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.pending,
              relatedPersons: 1,
              canAddBranches: true,
            ),
          ),
        ),
      );

      expect(find.text('Suma a tu equipo'), findsOneWidget);
      expect(find.text('Sin tareas pendientes'), findsNothing);
    });

    testWidgets('con DONE no hay tarea de personas', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.administrator,
        tasks: _Tasks(
          const Success(
            CompanyChecklist(
              people: PeopleTaskStatus.done,
              relatedPersons: 3,
              canAddBranches: true,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('company_tasks_people')), findsNothing);
      expect(find.text('Sin tareas pendientes'), findsOneWidget);
    });

    testWidgets('Agregar sucursal es un boton, no una tarea pendiente', (
      tester,
    ) async {
      final opened = <CompanyTaskDestination>[];
      await pumpScreen(
        tester,
        CompanyTasksScreen(onOpen: opened.add),
        role: CompanyRole.legalRepresentative,
        tasks: const DemoCompanyTasksRepository(latency: Duration.zero),
      );

      final button = find.byKey(const Key('company_tasks_add_branch'));
      await tester.scrollUntilVisible(button, 200);
      expect(
        find.descendant(of: button, matching: find.text('Agregar sucursal')),
        findsOneWidget,
      );
      expect(
        find.ancestor(of: button, matching: find.byType(ListRow)),
        findsNothing,
      );

      await tester.tap(button);
      await tester.pump();

      expect(opened, [CompanyTaskDestination.newBranch]);
    });

    testWidgets('el 409 del RIF repetido se muestra para reportarlo', (
      tester,
    ) async {
      const message =
          'No se pudo preparar el expediente de la empresa porque su RIF ya '
          'existe asociado a otro contribuyente. Comuniquese con el '
          'administrador del sistema.';
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
        tasks: _Tasks(const Error(UnknownFailure(message: message))),
      );

      expect(find.byKey(const Key('company_tasks_problem')), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(
        find.text('Licencia municipal por renovar'),
        findsOneWidget,
      );
    });

    testWidgets('si la API falla queda solo lo simulado', (tester) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
        tasks: _Tasks(
          const Error(
            UnauthorizedFailure(
              message:
                  'Solo la empresa o su representante legal pueden ver sus '
                  'tareas.',
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('company_tasks_people')), findsNothing);
      expect(find.byKey(const Key('company_tasks_add_branch')), findsNothing);
      expect(find.textContaining('representante legal pueden'), findsNothing);
      expect(find.byKey(const Key('company_tasks_problem')), findsNothing);
      expect(
        find.text('Licencia municipal por renovar'),
        findsOneWidget,
      );
    });

    testWidgets('marcarla la deja Revisada, con aviso, y no se repite', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyTasksScreen(),
        role: CompanyRole.legalRepresentative,
      );

      await tester.tap(find.text('Licencia municipal por renovar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar como revisada'));
      await tester.pumpAndSettle();

      expect(find.text('Tarea revisada'), findsOneWidget);
      expect(tagOf(tester, 'Revisada').tone, StatusTone.success);

      await tester.tap(find.text('Licencia municipal por renovar'));
      await tester.pumpAndSettle();
      expect(find.text('Marcar como revisada'), findsNothing);
      final button = tester.widget<AppButton>(
        find.ancestor(
          of: find.text('Revisada').last,
          matching: find.byType(AppButton),
        ),
      );
      expect(button.onPressed, isNull);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });

  group('estructura', () {
    testWidgets('lista las personas del SAREN con su relacion', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        shareholders: const _FixedShareholders(
          CompanyShareholders(
            people: [
              CompanyRelatedPerson(
                name: 'ANA PEREZ',
                document: 'V-12***678',
                relation: 'Accionista',
              ),
              CompanyRelatedPerson(
                name: 'LUIS GOMEZ',
                document: 'E-87***432',
                relation: 'Presidente',
                shareholding: 25.5,
              ),
            ],
          ),
        ),
      );

      expect(find.text('ANA PEREZ'), findsOneWidget);
      expect(find.text('V-12***678. Accionista'), findsOneWidget);
      // La participacion solo cuando el SAREN la manda.
      expect(find.text('E-87***432. Presidente. 25,5 %'), findsOneWidget);
      expect(find.text('Ver relación'), findsNothing);
    });

    testWidgets('las pestañas muestran el representante y los beneficiarios', (
      tester,
    ) async {
      await pumpScreen(tester, const CompanyStructureScreen());

      await tester.tap(find.byKey(const Key('company_tab_representatives')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('company_legal_representative')),
        findsOneWidget,
      );
      expect(find.text('Carlos Rivas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_tab_beneficiaries')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('company_beneficiaries_unavailable')),
        findsOneWidget,
      );
    });

    testWidgets('sin personas ni representante lo dice en cada pestaña', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        relations: const _FixedRelations(CompanyRelations()),
        shareholders: const _FixedShareholders(
          CompanyShareholders(people: []),
        ),
      );

      expect(find.text('Sin accionistas registrados'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_tab_representatives')));
      await tester.pumpAndSettle();
      expect(find.text('Sin representante legal registrado'), findsOneWidget);
    });

    testWidgets('una empresa que no esta en el SAREN lo dice', (tester) async {
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        shareholders: const _FixedShareholders(
          CompanyShareholders.notInRegistry,
        ),
      );

      expect(
        find.byKey(const Key('company_shareholders_not_in_saren')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('company_structure_retry')), findsNothing);
    });

    testWidgets('un fallo del SAREN ofrece reintentar y vuelve a leer', (
      tester,
    ) async {
      final shareholders = _FailingOnceShareholders();
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        shareholders: shareholders,
      );

      expect(find.text('No pudimos cargar la estructura'), findsOneWidget);
      expect(find.text('El SAREN no respondió.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_structure_retry')));
      await tester.pumpAndSettle();

      expect(shareholders.calls, 2);
      expect(find.text('ANA PEREZ'), findsOneWidget);
    });

    testWidgets('un fallo del representante solo afecta su pestaña', (
      tester,
    ) async {
      final relations = _FailingOnceRelations();
      await pumpScreen(
        tester,
        const CompanyStructureScreen(),
        relations: relations,
      );

      expect(find.text('ANA PEREZ'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_tab_representatives')));
      await tester.pumpAndSettle();
      expect(find.text('No pudimos cargar la estructura'), findsOneWidget);

      await tester.tap(find.byKey(const Key('company_structure_retry')));
      await tester.pumpAndSettle();

      expect(relations.calls, 2);
      expect(find.text('Carlos Rivas'), findsOneWidget);
    });

    test('la participacion se escribe con coma y sin ceros de mas', () {
      expect(shareholdingLabel(25.5), '25,5 %');
      expect(shareholdingLabel(100), '100 %');
      expect(shareholdingLabel(33.333), '33,33 %');
      expect(shareholdingLabel(0), '0 %');
    });
  });

  group('expediente', () {
    testWidgets('muestra los datos del SAREN, sin pestañas', (tester) async {
      await pumpScreen(tester, const CorporateFileScreen());

      expect(find.text('Identificación registral'), findsOneWidget);
      expect(find.text('INVERSIONES EL SOL C.A.'), findsOneWidget);
      expect(find.text('J123456789'), findsOneWidget);
      expect(find.text('12-A, número 34'), findsOneWidget);
      expect(find.text('Fecha de inscripción'), findsOneWidget);
      expect(find.text('09/03/2015'), findsOneWidget);
      expect(find.text('1 de enero al 31 de diciembre'), findsOneWidget);
      expect(find.text('Oficina SENIAT'), findsOneWidget);
      expect(find.text('SECTOR CARACAS'), findsOneWidget);
      expect(find.text('Capital suscrito'), findsOneWidget);
      expect(find.text('Bs. 19.515,00'), findsOneWidget);
      // Decision de Ezequiel (2026-11-17): fuera lo que el servicio no da.
      for (final gone in [
        'Docs',
        'Historial',
        'Datos SAREN',
        'Domicilio registral',
        'Capital pagado',
        'RIF activo',
      ]) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
      expect(find.textContaining('Última actualización'), findsNothing);
    });

    testWidgets('lo que el padron no tiene dice No disponible', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const CorporateFileScreen(),
        corporateRecord: _CorporateRecords(const [
          Success(CorporateRecord(legalName: 'INVERSIONES EL SOL C.A.')),
        ]),
      );

      expect(find.text('Capital suscrito'), findsOneWidget);
      expect(find.text(corporateRecordUnavailable), findsNWidgets(10));
    });

    testWidgets('el 403 muestra el texto del servicio, sin Reintentar', (
      tester,
    ) async {
      const message =
          'No tiene acceso al expediente de esta empresa. Para consultarlo, '
          'ingrese a la empresa desde su cuenta.';
      await pumpScreen(
        tester,
        const CorporateFileScreen(),
        corporateRecord: _CorporateRecords(const [
          Error(UnauthorizedFailure(message: message)),
        ]),
      );

      expect(find.text(message), findsOneWidget);
      expect(find.byKey(const Key('corporate_record_retry')), findsNothing);
    });

    testWidgets('el 500 ofrece Reintentar y vuelve a pedirlo', (
      tester,
    ) async {
      final records = _CorporateRecords([
        const Error(ServerFailure(statusCode: 500)),
        const Success(CorporateRecord(legalName: 'INVERSIONES EL SOL C.A.')),
      ]);
      await pumpScreen(
        tester,
        const CorporateFileScreen(),
        corporateRecord: records,
      );

      expect(find.text('No pudimos cargar el expediente'), findsOneWidget);
      expect(
        find.text('El servidor tuvo un problema. Intenta de nuevo más tarde.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('corporate_record_retry')));
      await tester.pumpAndSettle();

      expect(records.calls, 2);
      expect(find.text('INVERSIONES EL SOL C.A.'), findsOneWidget);
    });
  });

  group('establecimientos', () {
    testWidgets('lista la sede y la sucursal, sin cartelera', (tester) async {
      await pumpScreen(tester, const EstablishmentsScreen());

      expect(find.text('Sede principal'), findsOneWidget);
      expect(find.text('Sucursal, Maracay'), findsOneWidget);
      expect(find.text('Principal'), findsOneWidget);
      expect(find.text('Sucursal'), findsOneWidget);
      // El padron no guarda la cartelera de cada establecimiento.
      expect(find.text('Cartelera'), findsNothing);
      // Sin callback no hay boton de alta.
      expect(find.byKey(const Key('establishments_add')), findsNothing);
    });

    testWidgets('la hoja trae dirección, tipo y teléfono si lo hay', (
      tester,
    ) async {
      await pumpScreen(tester, const EstablishmentsScreen());

      await tester.tap(find.text('Sucursal, Maracay'));
      await tester.pumpAndSettle();

      expect(find.text('Dirección'), findsOneWidget);
      expect(find.text('Tipo'), findsOneWidget);
      expect(find.text('Teléfono'), findsOneWidget);
      expect(find.text('02435551234'), findsOneWidget);
      expect(find.text('Correo'), findsNothing);
      expect(find.text('Referencia'), findsNothing);
    });

    testWidgets('Agregar sucursal abre el alta', (tester) async {
      var opened = 0;
      await pumpScreen(tester, EstablishmentsScreen(onAdd: () => opened++));

      await tester.tap(find.byKey(const Key('establishments_add')));

      expect(opened, 1);
    });

    testWidgets('sin MANAGE_COMPANY_DATA no ofrece agregar sucursal', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        EstablishmentsScreen(onAdd: () {}),
        permissions: {CompanyAction.download},
      );

      expect(find.byKey(const Key('establishments_add')), findsNothing);
      expect(find.text('Sucursal, Maracay'), findsOneWidget);
    });

    testWidgets('sin direcciones lo dice', (tester) async {
      await pumpScreen(
        tester,
        const EstablishmentsScreen(),
        establishments: _Establishments(const Success([])),
      );

      expect(find.text('Sin establecimientos registrados'), findsOneWidget);
    });

    testWidgets('si falla, muestra el motivo y reintenta', (tester) async {
      final repository = _Establishments(
        const Error(
          NotFoundFailure(
            message:
                'El contribuyente solicitado no existe en nuestra Base de '
                'Datos.',
          ),
        ),
      );
      await pumpScreen(
        tester,
        const EstablishmentsScreen(),
        establishments: repository,
      );

      expect(
        find.text('No pudimos cargar los establecimientos'),
        findsOneWidget,
      );
      expect(find.textContaining('no existe en nuestra'), findsOneWidget);

      repository.result = const Success(DemoEstablishmentsRepository.demo);
      await tester.tap(find.byKey(const Key('establishments_retry')));
      await tester.pumpAndSettle();

      expect(repository.calls, 2);
      expect(find.text('Sede principal'), findsOneWidget);
    });
  });

  group('actividad', () {
    testWidgets('lista quien hizo que, con objetivo, modulo y fecha', (
      tester,
    ) async {
      await pumpScreen(tester, const CompanyActivityScreen());

      // El resultado del servicio, como la etiqueta del diseño.
      expect(find.text('Completada'), findsNWidgets(2));

      expect(find.text('Actividad y auditoría'), findsOneWidget);
      expect(find.text('PEREZ ANA'), findsOneWidget);
      expect(
        find.text(
          'Aprobó una solicitud de relación: GOMEZ LUIS, representante legal\n'
          'Personas y accesos, 15/11/2026, 10:12',
        ),
        findsOneWidget,
      );
      expect(find.text('Cuenta de la empresa'), findsOneWidget);
      expect(
        find.text('Registró una sucursal\nEstablecimientos, 15/11/2026, 09:40'),
        findsOneWidget,
      );
      // Una sola pagina: no hay mas que cargar.
      expect(find.byKey(const Key('company_activity_more')), findsNothing);
    });

    testWidgets('Cargar más suma la pagina siguiente con el cursor', (
      tester,
    ) async {
      final activity = _Activity(
        first: const Success(
          ActivityPage(entries: [_entry], nextCursor: 'c-2'),
        ),
        next: const Success(
          ActivityPage(
            entries: [
              ActivityEntry(
                actor: ActivityActor.system,
                actorName: 'Sistema',
                action: 'Acción no registrada en el catálogo',
                time: '13/11/2026, 07:00',
              ),
            ],
          ),
        ),
      );
      await pumpScreen(
        tester,
        const CompanyActivityScreen(),
        activity: activity,
      );

      final more = find.byKey(const Key('company_activity_more'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pumpAndSettle();

      expect(activity.cursors, [null, 'c-2']);
      expect(find.text('PEREZ ANA'), findsOneWidget);
      // Sin modulo conocido, solo la fecha.
      expect(
        find.text('Acción no registrada en el catálogo\n13/11/2026, 07:00'),
        findsOneWidget,
      );
      expect(more, findsNothing);
    });

    testWidgets('si falla la pagina siguiente, conserva lo cargado', (
      tester,
    ) async {
      final activity = _Activity(
        first: const Success(
          ActivityPage(entries: [_entry], nextCursor: 'c-2'),
        ),
        next: const Error(NetworkFailure()),
      );
      await pumpScreen(
        tester,
        const CompanyActivityScreen(),
        activity: activity,
      );

      final more = find.byKey(const Key('company_activity_more'));
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pump();
      await tester.pump();

      expect(find.text('PEREZ ANA'), findsOneWidget);
      expect(more, findsOneWidget);
      // El aviso con el error, y que se vaya solo.
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('sin acceso muestra el texto del servicio y Reintentar', (
      tester,
    ) async {
      const message =
          'No tiene acceso al historial de esta empresa. Para consultarlo, '
          'ingrese a la empresa desde su cuenta.';
      await pumpScreen(
        tester,
        const CompanyActivityScreen(),
        activity: _Activity(
          first: const Error(UnauthorizedFailure(message: message)),
        ),
      );

      expect(find.text('No pudimos cargar la actividad'), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.byKey(const Key('company_activity_retry')), findsOneWidget);
    });

    testWidgets('un historial vacio lo dice', (tester) async {
      await pumpScreen(
        tester,
        const CompanyActivityScreen(),
        activity: _Activity(first: const Success(ActivityPage(entries: []))),
      );

      expect(find.text('Sin actividad registrada'), findsOneWidget);
    });
  });

  testWidgets('el final de la pantalla no queda bajo la barra de navegación', (
    tester,
  ) async {
    simulateNavigationBar(tester);
    await pumpScreen(
      tester,
      const CompanyActivityScreen(),
      surfaceSize: const Size(360, 640),
    );

    expectListsClearNavigationBar(tester);
  });

  group('responsive', () {
    const cases = <String, Widget>{
      'CompanyMoreScreen': CompanyMoreScreen(actions: []),
      'CompanyTasksScreen': CompanyTasksScreen(),
      'CompanyActivityScreen': CompanyActivityScreen(),
      'CompanyStructureScreen': CompanyStructureScreen(),
      'CorporateFileScreen': CorporateFileScreen(),
      'EstablishmentsScreen': EstablishmentsScreen(onAdd: _noop),
      'NewBranchScreen': NewBranchScreen(),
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
  });

  testWidgets(
    'una cuenta de empresa ve su razón social, sin la persona de la demo',
    (tester) async {
      const identity = TaxpayerIdentity(
        rif: 'J000000035',
        displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
        personhood: Personhood.legal,
        regimeCode: '10',
      );
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          sessionTaxpayerProvider.overrideWithValue(identity),
          companyRepositoryProvider.overrideWithValue(
            const CompanyRepositoryImpl(identity: identity),
          ),
        ],
      );
      addTearDown(container.dispose);
      // Se entra como persona: a su empresa se llega desde el selector.
      container.read(activeProfileProvider.notifier).debugProfile =
          CompanyProfileSelection(identity.displayRif);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const CompanyStructureScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EMPRESA ESPECIAL DE PRUEBA C.A'), findsOneWidget);
      expect(find.textContaining('Mariana Salas'), findsNothing);
    },
  );
}

/// Relaciones fijas, para probar la pantalla con datos como los del padron.
class _FixedRelations implements CompanyRelationsRepository {
  const _FixedRelations(this.relations);

  final CompanyRelations relations;

  @override
  Future<Result<CompanyRelations>> load() async => Success(relations);
}

/// Accionistas fijos del SAREN.
class _FixedShareholders implements CompanyShareholdersRepository {
  const _FixedShareholders(this.shareholders);

  final CompanyShareholders shareholders;

  @override
  Future<Result<CompanyShareholders>> load() async => Success(shareholders);
}

/// El SAREN falla la primera vez y despues responde como la demo.
class _FailingOnceShareholders implements CompanyShareholdersRepository {
  int calls = 0;

  @override
  Future<Result<CompanyShareholders>> load() async {
    calls++;
    if (calls == 1) {
      return const Error(
        ServerFailure(statusCode: 503, message: 'El SAREN no respondió.'),
      );
    }
    return const DemoCompanyShareholdersRepository(
      latency: Duration.zero,
    ).load();
  }
}

/// Falla la primera vez y despues responde como la demo.
class _FailingOnceRelations implements CompanyRelationsRepository {
  int calls = 0;

  @override
  Future<Result<CompanyRelations>> load() async {
    calls++;
    if (calls == 1) {
      return const Error(ServerFailure(statusCode: 500));
    }
    return const DemoCompanyRelationsRepository(latency: Duration.zero).load();
  }
}
