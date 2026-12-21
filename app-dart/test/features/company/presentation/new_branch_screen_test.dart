import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/data/company_relations_repository_impl.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/establishments_repository.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/screens/new_branch_screen.dart';

import '../../../support/fake_address_catalogs.dart';
import '../../../support/in_memory_secure_storage.dart';

/// Registra lo que se agrego y responde lo que diga [result].
class _Branches implements EstablishmentsRepository {
  Result<void> result = const Success(null);
  final added = <(FiscalAddress, String?)>[];
  int reads = 0;

  @override
  Future<Result<List<Establishment>>> establishments() async {
    reads++;
    return const Success([]);
  }

  @override
  Future<Result<void>> addBranch(
    FiscalAddress address, {
    String? phoneDigits,
  }) async {
    added.add((address, phoneDigits));
    return result;
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Branches branches, {
  VoidCallback? onDone,
  Set<CompanyAction>? permissions,
  bool sessionFails = false,
}) async {
  tester.view
    ..physicalSize = const Size(400, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      companyRepositoryProvider.overrideWithValue(
        const DemoCompanyRepository(latency: Duration.zero),
      ),
      companyRelationsRepositoryProvider.overrideWithValue(
        const DemoCompanyRelationsRepository(latency: Duration.zero),
      ),
      addressCatalogRepositoryProvider.overrideWithValue(FakeAddressCatalogs()),
      establishmentsRepositoryProvider.overrideWithValue(branches),
      companySessionProvider.overrideWith((ref) async {
        if (sessionFails) throw const FailureException(NetworkFailure());
        return CompanySession(
          roleLabel: 'Representante legal',
          permissions: permissions ?? CompanyAction.values.toSet(),
        );
      }),
    ],
  );
  addTearDown(container.dispose);
  container.read(activeProfileProvider.notifier).debugProfile =
      const CompanyProfileSelection(CompanyDemoWorkspace.rif);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        home: NewBranchScreen(onDone: onDone),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Elige la primera opcion del selector [name] del domicilio.
Future<void> _choose(WidgetTester tester, String name) async {
  final select = tester
      .widgetList<CatalogSelectField>(find.byType(CatalogSelectField))
      .firstWhere((field) => field.fieldKey == 'address_select_$name');
  final options = select.options!;
  select.onChanged!(
    name == 'premisesType' ? options.last : options.first,
  );
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

/// Llena el domicilio entero, con un local que si aplica.
Future<void> _fillAddress(WidgetTester tester) async {
  for (final name in [
    'state',
    'municipality',
    'parish',
    'city',
    'postalZone',
    'sectorType',
    'roadType',
    'buildingType',
    'premisesType',
  ]) {
    await _choose(tester, name);
  }
  await _enter(tester, 'address_field_sectorName', 'EL RECREO');
  await _enter(tester, 'address_field_roadName', 'LIBERTADOR');
  await _enter(tester, 'address_field_buildingName', 'TORRE B');
  await _enter(tester, 'address_field_premisesName', 'OFICINA 4-B');
}

Future<void> _tap(WidgetTester tester, String key) async {
  final button = find.byKey(Key(key));
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin MANAGE_COMPANY_DATA no muestra el formulario', (
    tester,
  ) async {
    await _pump(tester, _Branches(), permissions: {CompanyAction.download});

    expect(
      find.text(
        'Tu cargo en la empresa no permite cambiar sus datos ni registrar '
        'sucursales.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('branch_continue')), findsNothing);
    expect(find.byType(CatalogSelectField), findsNothing);
  });

  testWidgets('si /session falla lo dice con Reintentar, sin culpar al cargo', (
    tester,
  ) async {
    await _pump(tester, _Branches(), sessionFails: true);

    expect(
      find.textContaining('No pudimos revisar tus permisos en la empresa'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('company_session_retry')), findsOneWidget);
    expect(find.text(NewBranchScreen.noPermissionMessage), findsNothing);
    expect(find.byKey(const Key('branch_continue')), findsNothing);
  });

  testWidgets('sin la dirección completa no sigue y lo dice', (tester) async {
    final branches = _Branches();
    await _pump(tester, branches);

    expect(find.text('Agregar sucursal'), findsOneWidget);
    await _tap(tester, 'branch_continue');

    expect(find.byKey(const Key('branch_error')), findsOneWidget);
    expect(find.text(NewBranchScreen.incompleteMessage), findsOneWidget);
    expect(find.text('Confirma la sucursal'), findsNothing);
    expect(branches.added, isEmpty);
  });

  testWidgets('un teléfono a medias no deja seguir', (tester) async {
    final branches = _Branches();
    await _pump(tester, branches);
    await _fillAddress(tester);
    await _enter(tester, 'branch_phone', '0241123');

    await _tap(tester, 'branch_continue');

    expect(
      find.text('Escribe los 11 dígitos, por ejemplo 0241 123 4567.'),
      findsOneWidget,
    );
    expect(branches.added, isEmpty);
  });

  testWidgets('confirma, agrega y muestra el resultado', (tester) async {
    final branches = _Branches();
    var done = 0;
    final container = await _pump(tester, branches, onDone: () => done++);
    // La lista esta montada: tiene que volver a pedirse al terminar.
    container.listen(establishmentsProvider, (_, _) {});
    await container.read(establishmentsProvider.future);
    await _fillAddress(tester);
    await _enter(tester, 'branch_phone', '02411234567');

    await _tap(tester, 'branch_continue');
    expect(find.text('Confirma la sucursal'), findsOneWidget);
    expect(find.text('Sucursal comercial'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DataList),
        matching: find.text('0241 123 4567'),
      ),
      findsOneWidget,
    );

    await _tap(tester, 'branch_confirm');

    expect(branches.added, hasLength(1));
    final (address, phone) = branches.added.single;
    expect(address.hasRequiredFields, isTrue);
    expect(address.roadName, 'LIBERTADOR');
    expect(phone, '02411234567');
    expect(find.text('Sucursal agregada'), findsWidgets);
    expect(branches.reads, 2);

    await _tap(tester, 'branch_done');
    expect(done, 1);
  });

  testWidgets('Volver en la confirmación no agrega nada', (tester) async {
    final branches = _Branches();
    await _pump(tester, branches);
    await _fillAddress(tester);

    await _tap(tester, 'branch_continue');
    await _tap(tester, 'branch_cancel');

    expect(branches.added, isEmpty);
    expect(find.byKey(const Key('branch_continue')), findsOneWidget);
  });

  testWidgets('si el servicio rechaza, muestra su texto y se queda', (
    tester,
  ) async {
    final branches = _Branches()
      ..result = const Error(
        UnknownFailure(
          message: 'La empresa ya tiene una sucursal con estos mismos datos.',
        ),
      );
    await _pump(tester, branches);
    await _fillAddress(tester);

    await _tap(tester, 'branch_continue');
    await _tap(tester, 'branch_confirm');

    expect(
      find.text('La empresa ya tiene una sucursal con estos mismos datos.'),
      findsOneWidget,
    );
    expect(find.text('Sucursal agregada'), findsNothing);
    expect(find.byKey(const Key('branch_continue')), findsOneWidget);
  });
}
