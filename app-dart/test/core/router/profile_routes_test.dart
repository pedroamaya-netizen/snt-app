import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/features/profile/data/other_addresses_repository_impl.dart';
import 'package:seniat/features/profile/data/profile_repository_impl.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/other_address.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

import '../../support/fake_address_catalogs.dart';
import '../../support/fake_runtime_environment.dart';
import '../../support/in_memory_device_flags.dart';
import '../../support/in_memory_secure_storage.dart';

class _MockContacts extends Mock implements ContactChangeRepository {}

class _MockSource extends Mock implements TaxpayerProfileSource {}

/// Domicilio en memoria: el paso 1 de Actualizar RIF no sale a la red.
class _NoAddress implements TaxpayerUpdateRepository {
  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => const Success(null);

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async =>
      const Success(null);
}

const _contactField = Key('contact_input_field');
const _sendCode = Key('contact_send_code_button');
const _otp = Key('otp_field');

void main() {
  setUpAll(() => registerFallbackValue(ContactKind.email));

  late _MockContacts contacts;

  setUp(() {
    contacts = _MockContacts();
    when(contacts.contact).thenAnswer(
      (_) async => const Success(
        AccountContact(email: 'a@b.com', primaryPhone: '+584140516499'),
      ),
    );
    when(
      contacts.availability,
    ).thenAnswer((_) async => const Success(ContactChangeAvailability.open));
  });

  /// Inicio con un boton que empuja Editar perfil: la pila es la real, y se
  /// puede comprobar a donde vuelve cada salida.
  Future<GoRouter> pumpAtEditProfile(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = _MockSource();
    when(source.invalidate).thenReturn(null);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(context.push(ProfileRoutes.edit)),
              child: const Text('Inicio'),
            ),
          ),
        ),
        ...ProfileRoutes.build(onSwitchProfile: (_) {}),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          // Bienvenida ya vista: llegan al login desde el splash.
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
          demoHelpersEnabledProvider.overrideWithValue(false),
          profileRepositoryProvider.overrideWithValue(
            const DemoProfileRepository(latency: Duration.zero),
          ),
          contactChangeRepositoryProvider.overrideWithValue(contacts),
          taxpayerProfileSourceProvider.overrideWithValue(source),
          runtimeEnvironmentServiceProvider.overrideWithValue(
            FakeRuntimeEnvironment(),
          ),
          environmentPrompterProvider.overrideWithValue(
            FakeEnvironmentPrompter(),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();
    return router;
  }

  /// Rutas de la pila, de abajo hacia arriba.
  List<String> stackOf(GoRouter router) => [
    for (final match in router.routerDelegate.currentConfiguration.matches)
      match.matchedLocation,
  ];

  Future<void> settle(WidgetTester tester) async {
    // La pantalla del codigo tiene cuentas regresivas: `pumpAndSettle` no
    // terminaria nunca.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> sendEmail(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('edit_profile_email')));
    await settle(tester);
    await tester.enterText(find.byKey(_contactField), 'n@b.com');
    await tester.pump();
    await tester.tap(find.byKey(_sendCode));
    await settle(tester);
  }

  // En la vista v3 el codigo se envia solo al completar los seis digitos.
  Future<void> enterCode(WidgetTester tester) async {
    await tester.enterText(find.byKey(_otp), '123456');
    await settle(tester);
  }

  void whenSent() =>
      when(
        () => contacts.requestCode(ContactKind.email, 'n@b.com'),
      ).thenAnswer(
        (_) async => const ContactChangeOk(
          ContactCodeSent(
            verificationId: '3401',
            maskedDestination: 'n***@b.com',
          ),
        ),
      );

  void whenSave(ContactChangeReply<void> reply) => when(
    () => contacts.save(
      any(),
      any(),
      verificationId: any(named: 'verificationId'),
      code: any(named: 'code'),
    ),
  ).thenAnswer((_) async => reply);

  testWidgets('el correo abre el dato nuevo con la nota de 48 h', (
    tester,
  ) async {
    await pumpAtEditProfile(tester);

    await tester.tap(find.byKey(const Key('edit_profile_email')));
    await settle(tester);

    expect(find.byKey(_contactField), findsOneWidget);
    expect(
      find.text(ProfileRoutes.contactChangeNote(ContactKind.email)),
      findsOneWidget,
    );
    // Cada dato tiene su ventana; el domicilio queda bloqueado igual.
    expect(
      ProfileRoutes.contactChangeNote(ContactKind.email),
      'Después de este cambio no podrás volver a cambiar tu correo ni tu '
      'domicilio durante 48 horas.',
    );
    expect(
      ProfileRoutes.contactChangeNote(ContactKind.phone),
      'Después de este cambio no podrás volver a cambiar tu teléfono ni tu '
      'domicilio durante 48 horas.',
    );
  });

  testWidgets('el codigo enviado abre su pantalla con el destino', (
    tester,
  ) async {
    whenSent();
    await pumpAtEditProfile(tester);

    await sendEmail(tester);

    expect(find.byKey(_otp), findsOneWidget);
    expect(find.textContaining('n***@b.com'), findsOneWidget);
  });

  testWidgets('guardado vuelve a Editar perfil con el aviso', (tester) async {
    whenSent();
    whenSave(const ContactChangeOk(null));
    final router = await pumpAtEditProfile(tester);
    await sendEmail(tester);
    expect(stackOf(router), [
      '/',
      ProfileRoutes.edit,
      ProfileRoutes.editEmail,
      ProfileRoutes.editEmailCode,
    ]);

    await enterCode(tester);

    expect(stackOf(router), ['/', ProfileRoutes.edit]);
    expect(find.byKey(_otp), findsNothing);
    expect(find.byKey(_contactField), findsNothing);
    expect(find.byKey(const Key('edit_profile_email')), findsOneWidget);
    expect(find.text('Correo actualizado'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('sin salida vuelve a Editar perfil con el error', (
    tester,
  ) async {
    const message =
        'Ya actualizó sus datos recientemente. Podrá modificarlos '
        'nuevamente a partir del 13/11/2026 a las 10:15.';
    whenSent();
    whenSave(
      const ContactChangeRejected(ContactChangeRejection.stop, message),
    );

    final router = await pumpAtEditProfile(tester);
    await sendEmail(tester);

    await enterCode(tester);

    expect(find.byKey(_otp), findsNothing);
    expect(find.byKey(const Key('edit_profile_email')), findsOneWidget);
    expect(find.text(message), findsOneWidget);

    // Salir como lo hace el gesto del sistema, sin el boton de la pantalla, y
    // volver a entrar: el error de la visita anterior ya no esta.
    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inicio'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit_profile_email')), findsOneWidget);
    expect(find.text(message), findsNothing);
  });

  testWidgets('el telefono que ya recibe SMS vuelve sin pedir codigo', (
    tester,
  ) async {
    when(
      () => contacts.requestCode(ContactKind.phone, '04241112233'),
    ).thenAnswer((_) async => const ContactChangeOk(ContactUnchanged()));
    when(
      () => contacts.save(ContactKind.phone, '04241112233'),
    ).thenAnswer((_) async => const ContactChangeOk(null));
    await pumpAtEditProfile(tester);

    await tester.tap(find.byKey(const Key('edit_profile_phone')));
    await settle(tester);
    await tester.enterText(find.byKey(_contactField), '04241112233');
    await tester.pump();
    await tester.tap(find.byKey(_sendCode));
    await settle(tester);

    expect(find.byKey(_contactField), findsNothing);
    expect(find.byKey(const Key('edit_profile_phone')), findsOneWidget);
    expect(find.text('Teléfono actualizado'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('el secundario pide su codigo y vuelve con su aviso', (
    tester,
  ) async {
    when(
      () => contacts.requestCode(ContactKind.secondaryPhone, '04121234567'),
    ).thenAnswer(
      (_) async => const ContactChangeOk(
        ContactCodeSent(
          verificationId: '3405',
          maskedDestination: '*******4567',
        ),
      ),
    );
    whenSave(const ContactChangeOk(null));
    final router = await pumpAtEditProfile(tester);

    await tester.tap(find.byKey(const Key('edit_profile_secondary_phone')));
    await settle(tester);
    expect(
      find.text(ProfileRoutes.contactChangeNote(ContactKind.secondaryPhone)),
      findsOneWidget,
    );
    expect(
      ProfileRoutes.contactChangeNote(ContactKind.secondaryPhone),
      'Después de este cambio no podrás volver a cambiar tu teléfono '
      'secundario ni tu domicilio durante 48 horas.',
    );
    await tester.enterText(find.byKey(_contactField), '04121234567');
    await tester.pump();
    await tester.tap(find.byKey(_sendCode));
    await settle(tester);
    expect(stackOf(router), [
      '/',
      ProfileRoutes.edit,
      ProfileRoutes.editSecondaryPhone,
      ProfileRoutes.editSecondaryPhoneCode,
    ]);

    await enterCode(tester);

    expect(stackOf(router), ['/', ProfileRoutes.edit]);
    verify(
      () => contacts.save(
        ContactKind.secondaryPhone,
        '04121234567',
        verificationId: '3405',
        code: '123456',
      ),
    ).called(1);
    expect(find.text('Teléfono secundario actualizado'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  group('Actualizar RIF con la sesion de una empresa (T1)', () {
    const blocked = Key('rif_update_blocked');

    Future<void> pumpRifUpdate(
      WidgetTester tester, {
      required ActiveProfile profile,
      Set<CompanyAction> permissions = const {},
      bool sessionFails = false,
    }) async {
      final source = _MockSource();
      when(source.invalidate).thenReturn(null);
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
          demoHelpersEnabledProvider.overrideWithValue(false),
          profileRepositoryProvider.overrideWithValue(
            const DemoProfileRepository(latency: Duration.zero),
          ),
          taxpayerProfileSourceProvider.overrideWithValue(source),
          profileAddressRepositoryProvider.overrideWithValue(_NoAddress()),
          companySessionProvider.overrideWith((ref) async {
            if (sessionFails) throw const FailureException(NetworkFailure());
            return CompanySession(roleLabel: 'X', permissions: permissions);
          }),
        ],
      );
      addTearDown(container.dispose);
      container.read(activeProfileProvider.notifier).debugProfile = profile;
      final router = GoRouter(
        initialLocation: ProfileRoutes.rifUpdate,
        routes: ProfileRoutes.build(onSwitchProfile: (_) {}),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('sin MANAGE_COMPANY_DATA muestra el motivo', (tester) async {
      await pumpRifUpdate(
        tester,
        profile: const CompanyProfileSelection('J313371661'),
        permissions: {CompanyAction.download},
      );

      expect(find.byKey(blocked), findsOneWidget);
      expect(
        find.text(ProfileRoutes.rifUpdateNoPermissionMessage),
        findsOneWidget,
      );
    });

    testWidgets('si /session falla bloquea con su motivo y Reintentar', (
      tester,
    ) async {
      await pumpRifUpdate(
        tester,
        profile: const CompanyProfileSelection('J313371661'),
        sessionFails: true,
      );

      expect(find.byKey(blocked), findsOneWidget);
      expect(
        find.textContaining('No pudimos revisar tus permisos en la empresa'),
        findsOneWidget,
      );
      expect(
        find.text(ProfileRoutes.rifUpdateNoPermissionMessage),
        findsNothing,
      );
      expect(find.byKey(const Key('company_session_retry')), findsOneWidget);
    });

    testWidgets('con MANAGE_COMPANY_DATA abre el asistente', (tester) async {
      await pumpRifUpdate(
        tester,
        profile: const CompanyProfileSelection('J313371661'),
        permissions: {CompanyAction.manageCompanyData},
      );

      expect(find.byKey(blocked), findsNothing);
    });

    testWidgets('en el perfil personal no bloquea', (tester) async {
      await pumpRifUpdate(tester, profile: const PersonalProfile());

      expect(find.byKey(blocked), findsNothing);
    });
  });

  group('Otras direcciones', () {
    Future<DemoOtherAddressesRepository> pumpDomiciles(
      WidgetTester tester, {
      ActiveProfile profile = const PersonalProfile(),
      Set<CompanyAction> permissions = const {},
      String start = ProfileRoutes.address,
      List<OtherAddressType> seeded = const [],
    }) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final source = _MockSource();
      when(source.invalidate).thenReturn(null);
      final others = DemoOtherAddressesRepository();
      for (final type in seeded) {
        await others.add(type, _complete);
      }
      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
          deviceFlagsProvider.overrideWithValue(
            InMemoryDeviceFlags.welcomeSeen(),
          ),
          demoHelpersEnabledProvider.overrideWithValue(false),
          profileRepositoryProvider.overrideWithValue(
            const DemoProfileRepository(latency: Duration.zero),
          ),
          taxpayerProfileSourceProvider.overrideWithValue(source),
          profileAddressRepositoryProvider.overrideWithValue(_NoAddress()),
          otherAddressesRepositoryProvider.overrideWithValue(others),
          addressCatalogRepositoryProvider.overrideWithValue(
            FakeAddressCatalogs(),
          ),
          companySessionProvider.overrideWith(
            (ref) async =>
                CompanySession(roleLabel: 'X', permissions: permissions),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(activeProfileProvider.notifier).debugProfile = profile;
      // Inicio con un boton que empuja [start]: la pila es la real.
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => unawaited(context.push(start)),
                child: const Text('Inicio'),
              ),
            ),
          ),
          ...ProfileRoutes.build(onSwitchProfile: (_) {}),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.tap(find.text('Inicio'));
      await tester.pumpAndSettle();
      return others;
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      final target = find.byKey(Key(key));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String key, {bool last = false}) {
      final select = tester
          .widgetList<CatalogSelectField>(find.byType(CatalogSelectField))
          .firstWhere((field) => field.fieldKey == key);
      final options = select.options!;
      select.onChanged!(last ? options.last : options.first);
      return tester.pumpAndSettle();
    }

    Future<void> enter(WidgetTester tester, String key, String text) async {
      final field = find.descendant(
        of: find.byKey(Key(key)),
        matching: find.byType(TextFormField),
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pump();
    }

    testWidgets('agregar vuelve a Domicilios con el aviso y la direccion', (
      tester,
    ) async {
      await pumpDomiciles(tester);

      await tapKey(tester, 'other_address_add');
      expect(find.text('Agregar dirección'), findsOneWidget);

      await choose(tester, 'other_address_type', last: true);
      for (final name in [
        'state',
        'municipality',
        'parish',
        'city',
        'postalZone',
        'sectorType',
        'roadType',
        'buildingType',
      ]) {
        await choose(tester, 'address_select_$name');
      }
      await choose(tester, 'address_select_premisesType');
      await enter(tester, 'address_field_sectorName', 'EL RECREO');
      await enter(tester, 'address_field_roadName', 'LIBERTADOR');
      await enter(tester, 'address_field_buildingName', 'TORRE B');
      await tapKey(tester, 'other_address_save');

      expect(find.text('Domicilios'), findsOneWidget);
      expect(find.text('Dirección agregada'), findsOneWidget);
      expect(find.text('Dirección de notificación física'), findsOneWidget);
      // El aviso dura 6 s.
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('editar abre la fila con su tipo y guarda el cambio', (
      tester,
    ) async {
      await pumpDomiciles(tester, seeded: [OtherAddressType.warehouse]);

      await tapKey(tester, 'other_address_edit_1');
      expect(find.text('Editar dirección'), findsOneWidget);
      expect(find.text(OtherAddressType.warehouse.label), findsOneWidget);

      await choose(tester, 'other_address_type');
      await tapKey(tester, 'other_address_save');

      expect(find.text('Dirección actualizada'), findsOneWidget);
      expect(
        find.text(OtherAddressType.mainEstablishment.label),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 7));
    });

    testWidgets('editar una que ya no esta lo dice y no muestra campos', (
      tester,
    ) async {
      await pumpDomiciles(
        tester,
        start: ProfileRoutes.editOtherAddressPath(99),
      );

      expect(find.text('Editar dirección'), findsOneWidget);
      expect(
        find.text(ProfileRoutes.otherAddressMissingMessage),
        findsOneWidget,
      );
      expect(find.byKey(const Key('other_address_save')), findsNothing);
    });

    testWidgets('empresa sin MANAGE_COMPANY_DATA: sin botones, con motivo', (
      tester,
    ) async {
      await pumpDomiciles(
        tester,
        profile: const CompanyProfileSelection('J313371661'),
        permissions: {CompanyAction.download},
        seeded: [OtherAddressType.commercialBranch],
      );

      expect(
        find.text(ProfileRoutes.rifUpdateNoPermissionMessage),
        findsOneWidget,
      );
      expect(find.byKey(const Key('other_address_add')), findsNothing);
      expect(find.byKey(const Key('other_address_edit_1')), findsNothing);
      expect(find.byKey(const Key('other_address_remove_1')), findsNothing);
    });

    testWidgets('empresa con MANAGE_COMPANY_DATA: puede agregar', (
      tester,
    ) async {
      await pumpDomiciles(
        tester,
        profile: const CompanyProfileSelection('J313371661'),
        permissions: {CompanyAction.manageCompanyData},
      );

      expect(find.byKey(const Key('other_address_add')), findsOneWidget);
      expect(
        find.text(ProfileRoutes.rifUpdateNoPermissionMessage),
        findsNothing,
      );
    });
  });
}

/// Ubicacion completa con los codigos de [FakeAddressCatalogs].
const _complete = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
  city: CatalogOption(code: '001', label: 'CIUDAD 01'),
  postalZone: CatalogOption(code: '1001', label: '1001'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'EL RECREO',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: 'LIBERTADOR',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'QUINTA ANA',
  premisesType: CatalogOption.premisesNotApplicable,
);
