import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_company_role.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/company/data/company_access_demo.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/data/demo_company_people_repository.dart';
import 'package:seniat/features/company/domain/company_people_repository.dart';
import 'package:seniat/features/company/domain/entities/company_access.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/screens/company_people_screens.dart';

import '../../../support/in_memory_secure_storage.dart';

class _MockPeople extends Mock implements CompanyPeopleRepository {}

/// El representante legal: los siete permisos.
final _allPermissions = CompanySession(
  roleLabel: 'Representante legal',
  permissions: CompanyAction.values.toSet(),
);

/// Un cargo que solo consulta (03, 04, 06, 08, 09).
const _readOnly = CompanySession(
  roleLabel: 'Autorizado',
  permissions: {CompanyAction.download},
);

/// El accionista o el administrador (02, 05): aprueba y rechaza.
const _approver = CompanySession(
  roleLabel: 'Accionista',
  permissions: {
    CompanyAction.approveAccessRequests,
    CompanyAction.download,
  },
);

const _readOnlyBanner =
    'Tu cargo en la empresa te permite consultar. Aprobar, invitar y revocar '
    'accesos depende del cargo de cada persona.';

/// Cuantas veces se pidio la sesion de la empresa en el test.
int sessionCalls = 0;

Future<ProviderContainer> _pump(
  WidgetTester tester,
  Widget screen, {
  CompanyRole role = CompanyRole.administrator,
  bool admin = true,
  CompanySession? session,
  bool sessionFails = false,
  int failSessionTimes = 0,
  Completer<CompanySession>? pendingSession,
  bool demo = true,
  CompanyPeopleRepository? people,
  double textScale = 1,
  Size? surfaceSize,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  sessionCalls = 0;
  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      if (people == null)
        // Con `overrideWith` el repositorio se recrea al restablecer.
        companyPeopleRepositoryProvider.overrideWith(
          (ref) => DemoCompanyPeopleRepository(),
        )
      else
        companyPeopleRepositoryProvider.overrideWithValue(people),
      companySessionProvider.overrideWith((ref) async {
        sessionCalls++;
        if (pendingSession != null) return pendingSession.future;
        if (sessionFails || sessionCalls <= failSessionTimes) {
          throw const FailureException(NetworkFailure());
        }
        return session ?? (admin ? _allPermissions : _readOnly);
      }),
      demoHelpersEnabledProvider.overrideWithValue(demo),
      companyRepositoryProvider.overrideWithValue(
        const DemoCompanyRepository(latency: Duration.zero),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(activeProfileProvider.notifier).debugProfile =
      const CompanyProfileSelection(CompanyDemoWorkspace.rif);
  container.read(activeCompanyRoleProvider.notifier).select(role);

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
  // Con la sesion pendiente se ve la carga, que no se asienta nunca.
  if (pendingSession != null) {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  } else {
    await tester.pumpAndSettle();
  }
  return container;
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Finder _key(String key) => find.byKey(Key(key));

Future<void> _reason(WidgetTester tester, String text) async {
  await tester.enterText(
    find.descendant(
      of: _key('people_reason'),
      matching: find.byType(TextField),
    ),
    text,
  );
  await tester.pumpAndSettle();
}

/// Un acceso real: viene de una solicitud aprobada.
const _realMember = CompanyMember(
  id: 'rel-V138546221',
  rif: 'V138546221',
  name: 'Mariana Salas',
  document: 'V-13***221',
  role: 'Autorizado uso internet',
  since: '18/05/2010',
  approvedRequestIds: [70],
  canChangeCargo: true,
);

/// Un acceso que viene solo del padron del SENIAT.
const _registryMember = CompanyMember(
  id: 'rel-V200000001',
  rif: 'V200000001',
  name: 'Pedro Padron',
  document: 'V-20***001',
  role: 'Socio',
  since: '18/05/2010',
  hasRegistryRoles: true,
);

const _realRequest = AccessEntry(
  id: '90',
  requestId: 90,
  person: 'V-55555555',
  name: 'Elena Suárez',
  document: 'V-55***555',
  role: 'Autorizado uso internet',
  date: '06/11/2026',
);

const _realAccess = CompanyAccess(
  members: [_realMember, _registryMember],
  requests: [_realRequest],
  invitations: [],
);

const _representative = RoleOption(
  code: '01',
  label: 'Representante legal',
  summary: 'Representa a la empresa.',
);
const _authorized = RoleOption(
  code: '06',
  label: 'Autorizado uso internet',
  summary: 'Consulta la empresa y descarga sus documentos.',
  preselected: true,
);

_MockPeople _people({CompanyAccess access = _realAccess}) {
  final people = _MockPeople();
  when(() => people.load(any())).thenAnswer((_) async => Success(access));
  when(people.invitableRoles).thenAnswer(
    (_) async => const Success([_representative, _authorized]),
  );
  registerFallbackValue(_realRequest);
  registerFallbackValue(_realMember);
  registerFallbackValue(_authorized);
  return people;
}

Future<void> _number(WidgetTester tester, String number) async {
  await tester.enterText(
    find.descendant(
      of: _key('people_invite_number'),
      matching: find.byType(TextField),
    ),
    number,
  );
  await tester.pump();
}

Future<void> _sendInvite(WidgetTester tester, String number) async {
  await _number(tester, number);
  await _tap(tester, _key('people_invite_send'));
}

const _invite = InviteUserScreen();

CompanyAccessNotifierProvider _access(ProviderContainer c) =>
    companyAccessProvider(c.read(companyScopeProvider));

void main() {
  group('anexo C: invitar', () {
    test('quien entro por una solicitud aprobada ya tiene acceso', () {
      const empty = CompanyAccess(members: [], requests: [], invitations: []);
      const approved = CompanyAccess(
        members: [
          CompanyMember(
            id: 'mem-sol-elena',
            person: 'V-55555555',
            name: 'Elena Suárez',
            document: 'V-55***555',
            role: 'Autorizado',
            since: '01/11/2026',
          ),
        ],
        requests: [],
        invitations: [],
      );

      expect(
        CompanyAccessDemo.check('V-55555555', empty),
        InviteCheck.canInvite,
      );
      expect(
        CompanyAccessDemo.check('V-55555555', approved),
        InviteCheck.hasAccess,
      );
    });

    const initial = CompanyAccessDemo.initial;

    test('cada cedula da su caso', () {
      expect(
        CompanyAccessDemo.check('V-33333333', initial),
        InviteCheck.canInvite,
      );
      expect(
        CompanyAccessDemo.check('V-66666666', initial),
        InviteCheck.canInvite,
      );
      expect(
        CompanyAccessDemo.check('V-11111111', initial),
        InviteCheck.hasAccess,
      );
      expect(
        CompanyAccessDemo.check('V-22222222', initial),
        InviteCheck.pendingActivation,
      );
      expect(
        CompanyAccessDemo.check('V-44444444', initial),
        InviteCheck.pendingActivation,
      );
      expect(
        CompanyAccessDemo.check('V-55555555', initial),
        InviteCheck.hasRequest,
      );
      expect(
        CompanyAccessDemo.check('V-12345678', initial),
        InviteCheck.noAccount,
      );
    });

    test('quien ya fue invitado queda como pendiente', () {
      const access = CompanyAccess(
        members: [],
        requests: [],
        invitations: [
          AccessEntry(
            id: 'i',
            person: 'V-33333333',
            name: 'Carla',
            document: 'V-33***333',
            role: 'Autorizado',
            date: '01/01/2026',
          ),
        ],
      );

      expect(
        CompanyAccessDemo.check('V-33333333', access),
        InviteCheck.invited,
      );
    });

    test('la cedula se enmascara', () {
      expect(maskDocument('V-33333333'), 'V-33***333');
    });
  });

  group('AuthorizedUsersScreen', () {
    const screen = AuthorizedUsersScreen();

    testWidgets('el administrador ve todo y, con destino, puede invitar', (
      tester,
    ) async {
      await _pump(tester, AuthorizedUsersScreen(onInvite: () {}));

      expect(find.text('Usuarios autorizados'), findsOneWidget);
      expect(find.text('Usuarios activos (3)'), findsOneWidget);
      expect(find.text('Tú'), findsOneWidget);
      expect(find.text('Solicitudes (1)'), findsOneWidget);
      expect(find.text('No hay invitaciones pendientes'), findsOneWidget);
      expect(
        tester.widget<AppButton>(_key('people_invite_button')).onPressed,
        isNotNull,
      );
    });

    testWidgets('sin destino, Invitar usuario queda deshabilitado y no se '
        'ven las invitaciones', (tester) async {
      await _pump(tester, screen);

      expect(
        tester.widget<AppButton>(_key('people_invite_button')).onPressed,
        isNull,
      );
      expect(find.textContaining('Invitaciones por aceptar'), findsNothing);
      expect(find.text('No hay invitaciones pendientes'), findsNothing);
    });

    testWidgets('otro rol ve solo lectura y solo su acceso', (tester) async {
      await _pump(tester, screen, admin: false);

      expect(find.text('Vista de solo lectura'), findsOneWidget);
      expect(find.text(_readOnlyBanner), findsOneWidget);
      expect(find.text('Usuarios activos (1)'), findsOneWidget);
      expect(_key('people_invite_button'), findsNothing);
      expect(find.text('No hay invitaciones pendientes'), findsNothing);

      await _tap(tester, _key('people_tab_requests'));
      expect(find.text('Las aprueba la empresa'), findsOneWidget);
    });

    testWidgets('el representante tampoco administra', (tester) async {
      await _pump(tester, screen, admin: false);

      expect(find.text('Vista de solo lectura'), findsOneWidget);
    });

    testWidgets('cada persona lleva sus iniciales, no un icono (PJ-38)', (
      tester,
    ) async {
      await _pump(tester, screen);
      await _tap(tester, _key('people_tab_requests'));

      final row = _key('people_request_sol-elena');
      expect(
        find.descendant(of: row, matching: find.byType(AppInitialsAvatar)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.byType(IconTile)),
        findsNothing,
      );
    });

    testWidgets('aprobar da acceso y avisa', (tester) async {
      final c = await _pump(tester, screen);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_sol-elena'));
      await _tap(tester, _key('people_approve'));
      expect(find.text('¿Aprobar esta solicitud?'), findsOneWidget);
      await _tap(tester, _key('people_confirm'));

      expect(c.read(_access(c)).requireValue.requests, isEmpty);
      expect(c.read(_access(c)).requireValue.activeMembers, hasLength(4));
      expect(find.text('Solicitud aprobada'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('rechazar la saca sin dar acceso', (tester) async {
      final c = await _pump(tester, screen);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_sol-elena'));
      await _tap(tester, _key('people_reject'));
      await _reason(tester, 'No la conozco');
      await _tap(tester, _key('people_confirm'));

      expect(c.read(_access(c)).requireValue.requests, isEmpty);
      expect(c.read(_access(c)).requireValue.activeMembers, hasLength(3));
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Volver no responde la solicitud', (tester) async {
      final c = await _pump(tester, screen);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_sol-elena'));
      await _tap(tester, _key('people_approve'));
      await _tap(tester, find.text('Volver'));

      expect(c.read(_access(c)).requireValue.requests, hasLength(1));
    });

    testWidgets('cancelar una invitacion la quita', (tester) async {
      // La lista de invitaciones solo se ve con destino para invitar.
      final c = await _pump(tester, AuthorizedUsersScreen(onInvite: () {}));
      await c
          .read(_access(c).notifier)
          .invite(
            document: 'V-33333333',
            role: const RoleOption(code: '05', label: 'Autorizado'),
          );
      await tester.pumpAndSettle();
      expect(find.text('Invitaciones por aceptar (1)'), findsOneWidget);

      await _tap(tester, _key('people_invitation_inv-V-33333333'));
      await _tap(tester, _key('people_cancel_invitation'));
      await _tap(tester, _key('people_confirm'));

      expect(c.read(_access(c)).requireValue.invitations, isEmpty);
      expect(find.text('Invitación cancelada'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('restablecer vuelve a los datos de prueba', (tester) async {
      final c = await _pump(tester, screen);
      final request = c.read(_access(c)).requireValue.requests.single;
      await c.read(_access(c).notifier).reject(request, reason: 'x');
      await tester.pumpAndSettle();

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_reset'));
      await _tap(tester, _key('people_confirm'));

      expect(c.read(_access(c)).requireValue.requests, hasLength(1));
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('InviteUserScreen', () {
    testWidgets('sin cedula valida no se puede enviar', (tester) async {
      await _pump(tester, _invite);

      expect(_key('people_invite_verify'), findsNothing);
      expect(find.text('Mensaje de invitación (opcional)'), findsNothing);
      await tester.ensureVisible(_key('people_invite_send'));
      expect(
        tester.widget<AppButton>(_key('people_invite_send')).onPressed,
        isNull,
      );

      await _number(tester, '12345');
      expect(
        tester.widget<AppButton>(_key('people_invite_send')).onPressed,
        isNull,
      );
    });

    testWidgets('una cedula valida se envia y queda enviada', (tester) async {
      final c = await _pump(tester, _invite);

      await _sendInvite(tester, '33333333');

      expect(find.text('Invitación enviada'), findsWidgets);
      expect(find.text('Carla Villarroel'), findsOneWidget);
      expect(find.text('Pendiente de aceptación'), findsOneWidget);
      expect(c.read(_access(c)).requireValue.invitations, hasLength(1));
    });

    testWidgets('sin cuenta lo explica y no envia', (tester) async {
      final c = await _pump(tester, _invite);

      await _sendInvite(tester, '12345678');

      expect(
        find.textContaining('No encontramos una cuenta personal'),
        findsOneWidget,
      );
      expect(find.text('Invitar usuario'), findsOneWidget);
      expect(c.read(_access(c)).requireValue.invitations, isEmpty);
    });

    testWidgets('cambiar la cedula borra el aviso', (tester) async {
      await _pump(tester, _invite);

      await _sendInvite(tester, '12345678');
      expect(
        find.textContaining('No encontramos una cuenta personal'),
        findsOneWidget,
      );

      await _number(tester, '33333333');
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No encontramos una cuenta personal'),
        findsNothing,
      );
    });

    group('con la API', () {
      const invited = AccessEntry(
        id: '12',
        requestId: 12,
        person: 'V-13854622',
        name: 'CANO PIRA FABIOLA',
        document: 'V-13***622',
        role: 'Representante legal',
        date: '18/11/2026',
      );

      testWidgets('propone autorizado, deja elegir el cargo y lo manda', (
        tester,
      ) async {
        final people = _people();
        when(
          () => people.invite(
            document: any(named: 'document'),
            role: any(named: 'role'),
          ),
        ).thenAnswer((_) async => const Success(InviteSent(invited)));
        await _pump(tester, _invite, people: people);

        expect(find.text('Autorizado uso internet'), findsOneWidget);
        await _tap(tester, _key('people_invite_role'));
        // Cada cargo con lo que hace en la app (`summary`).
        expect(
          find.text('Consulta la empresa y descarga sus documentos.'),
          findsOneWidget,
        );
        expect(find.text('Representa a la empresa.'), findsOneWidget);
        await _tap(tester, _key('people_invite_role_01'));
        expect(find.text('Representante legal'), findsOneWidget);

        // Otra cedula que la de `_realMember`, que ya tiene acceso.
        await _sendInvite(tester, '20111222');

        verify(
          () => people.invite(document: 'V-20111222', role: _representative),
        ).called(1);
        expect(find.text('CANO PIRA FABIOLA'), findsOneWidget);
        expect(find.text('V-13***622'), findsOneWidget);
      });

      testWidgets('ya invitada: lo avisa sin llamar al backend', (
        tester,
      ) async {
        final people = _people(
          access: const CompanyAccess(
            members: [],
            requests: [],
            invitations: [invited],
          ),
        );
        await _pump(tester, _invite, people: people);

        await _sendInvite(tester, '13854622');

        expect(
          find.text('Ya existe una invitación pendiente para esta persona.'),
          findsOneWidget,
        );
        verifyNever(
          () => people.invite(
            document: any(named: 'document'),
            role: any(named: 'role'),
          ),
        );
      });

      testWidgets('ya es miembro: lo avisa por su RIF', (tester) async {
        final people = _people();
        await _pump(tester, _invite, people: people);

        // `_realMember` tiene el RIF V138546221.
        await _sendInvite(tester, '13854622');

        expect(
          find.text('Este usuario ya tiene acceso a la empresa.'),
          findsOneWidget,
        );
      });

      for (final (reason, text) in [
        (InviteCheck.noAccount, 'No encontramos una cuenta personal'),
        (InviteCheck.invited, 'Ya existe una invitación pendiente'),
        (InviteCheck.hasAccess, 'ya tiene acceso a la empresa'),
      ]) {
        testWidgets('el backend responde $reason', (tester) async {
          final people = _people();
          when(
            () => people.invite(
              document: any(named: 'document'),
              role: any(named: 'role'),
            ),
          ).thenAnswer((_) async => Success(InviteRefused(reason)));
          await _pump(tester, _invite, people: people);

          await _sendInvite(tester, '33333333');

          expect(find.textContaining(text), findsOneWidget);
          expect(find.text('Invitar usuario'), findsOneWidget);
        });
      }

      testWidgets('un fallo del servidor se muestra y se puede reintentar', (
        tester,
      ) async {
        final people = _people();
        when(
          () => people.invite(
            document: any(named: 'document'),
            role: any(named: 'role'),
          ),
        ).thenAnswer(
          (_) async => const Error(
            ServerFailure(statusCode: 500, message: 'Algo falló.'),
          ),
        );
        await _pump(tester, _invite, people: people);

        await _sendInvite(tester, '33333333');

        expect(_key('people_invite_error'), findsOneWidget);
        expect(find.text('Algo falló.'), findsOneWidget);
        expect(
          tester.widget<AppButton>(_key('people_invite_send')).onPressed,
          isNotNull,
        );
      });

      testWidgets('si los cargos no cargan ofrece Reintentar', (tester) async {
        final people = _people();
        var calls = 0;
        when(people.invitableRoles).thenAnswer((_) async {
          calls++;
          return calls == 1
              ? const Error(NetworkFailure())
              : const Success([_authorized]);
        });
        await _pump(tester, _invite, people: people);

        expect(find.text('No pudimos cargar los cargos'), findsOneWidget);
        await _tap(tester, _key('people_invite_roles_retry'));

        expect(find.text('Autorizado uso internet'), findsOneWidget);
      });

      testWidgets('cancelar una invitacion ya respondida lo dice', (
        tester,
      ) async {
        final people = _people(
          access: const CompanyAccess(
            members: [_realMember],
            requests: [],
            invitations: [invited],
          ),
        );
        when(() => people.cancelInvitation(any())).thenAnswer(
          (_) async => const Success(CancelInvitationResult.noLongerPending),
        );
        await _pump(
          tester,
          AuthorizedUsersScreen(onInvite: () {}),
          people: people,
        );

        await _tap(tester, _key('people_invitation_12'));
        await _tap(tester, _key('people_cancel_invitation'));
        await _tap(tester, _key('people_confirm'));

        verify(() => people.cancelInvitation(invited)).called(1);
        expect(
          find.text('La invitación ya no estaba pendiente'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));
      });
    });

    testWidgets('sin ser administrador no invita, ni por enlace', (
      tester,
    ) async {
      await _pump(tester, _invite, admin: false);

      expect(find.text('Sin permisos de administración'), findsOneWidget);
      expect(
        find.text('Tu cargo en la empresa no permite invitar usuarios.'),
        findsOneWidget,
      );
      expect(_key('people_invite_number'), findsNothing);
    });
  });

  group('MemberDetailScreen', () {
    testWidgets('el acceso propio no se revoca y lo dice', (tester) async {
      await _pump(tester, const MemberDetailScreen(memberId: 'mem-admin'));

      expect(find.text('No puedes revocar tu propio acceso.'), findsOneWidget);
      expect(find.textContaining('sin representante legal'), findsNothing);
      // Nadie cambia su propio rol (409 RELATIONSHIP_MEMBER_CHANGE_OWN).
      expect(_key('people_change_role'), findsNothing);
      await _tap(tester, _key('people_revoke'));
      expect(find.textContaining('¿Revocar'), findsNothing);
    });

    testWidgets('al ultimo representante legal no se le revoca', (
      tester,
    ) async {
      final c = await _pump(
        tester,
        const MemberDetailScreen(memberId: 'mem-carlos'),
      );
      final self = c
          .read(_access(c))
          .requireValue
          .members
          .firstWhere((m) => m.id == 'mem-admin');
      await c.read(_access(c).notifier).revoke(self);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No puedes revocar este acceso: la empresa quedaría sin '
          'representante legal.',
        ),
        findsOneWidget,
      );
      expect(find.text('No puedes revocar tu propio acceso.'), findsNothing);
      await _tap(tester, _key('people_revoke'));
      expect(find.textContaining('¿Revocar'), findsNothing);
    });

    testWidgets('cambiar el rol pide confirmar y lo cambia', (tester) async {
      final c = await _pump(
        tester,
        const MemberDetailScreen(memberId: 'mem-mariana'),
      );

      await _tap(tester, _key('people_change_role'));
      await _tap(tester, _key('people_change_role_02'));
      await _tap(tester, _key('people_change_save'));
      await _tap(tester, _key('people_confirm'));

      final member = c
          .read(_access(c))
          .requireValue
          .members
          .firstWhere((m) => m.id == 'mem-mariana');
      expect(member.role, 'Socio');
      expect(find.text('Rol actualizado'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('revocar saca el acceso y vuelve', (tester) async {
      var back = 0;
      final c = await _pump(
        tester,
        MemberDetailScreen(memberId: 'mem-mariana', onBack: () => back++),
      );

      await _tap(tester, _key('people_revoke'));
      // Sin motivo, como el diseño SeniatApp 3.
      expect(_key('people_reason'), findsNothing);
      await _tap(tester, _key('people_confirm'));

      expect(c.read(_access(c)).requireValue.activeMembers, hasLength(2));
      expect(back, 1);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('quitar la marca al unico administrador no se bloquea', (
      tester,
    ) async {
      final c = await _pump(
        tester,
        const MemberDetailScreen(memberId: 'mem-carlos'),
      );

      await _tap(tester, _key('people_change_role'));
      expect(find.textContaining('único administrador'), findsNothing);
      await _tap(tester, _key('people_access_admin'));
      await _tap(tester, _key('people_change_save'));
      await _tap(tester, _key('people_confirm'));

      final member = c
          .read(_access(c))
          .requireValue
          .members
          .firstWhere((m) => m.id == 'mem-carlos');
      expect(member.accessAdmin, isFalse);
      await tester.pump(const Duration(seconds: 4));
    });

    group('con la API', () {
      testWidgets('dar la marca llama al PATCH y lo avisa', (tester) async {
        final people = _people();
        when(
          () => people.changeMember(
            any(),
            role: any(named: 'role'),
            accessAdmin: any(named: 'accessAdmin'),
          ),
        ).thenAnswer((_) async => const Success(null));
        await _pump(
          tester,
          const MemberDetailScreen(memberId: 'rel-V138546221'),
          people: people,
        );

        await _tap(tester, _key('people_change_role'));
        // Con una sola relacion de la app, tambien los cargos de INVITE.
        expect(_key('people_change_role_06'), findsOneWidget);
        await _tap(tester, _key('people_access_admin'));
        await _tap(tester, _key('people_change_save'));
        await _tap(tester, _key('people_confirm'));

        verify(
          () => people.changeMember(
            _realMember,
            role: any(named: 'role'),
            accessAdmin: true,
          ),
        ).called(1);
        expect(find.text('Rol actualizado'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('con cargos del padron marca el de la app y no guarda sin '
          'cambios', (tester) async {
        const mixed = CompanyMember(
          id: 'rel-V300000001',
          rif: 'V300000001',
          name: 'Mixto',
          document: 'V-30***001',
          role: 'Socio, Autorizado uso internet',
          since: '',
          approvedRequestIds: [72],
          hasRegistryRoles: true,
          canChangeCargo: true,
          changeableRoleCode: '06',
        );
        await _pump(
          tester,
          const MemberDetailScreen(memberId: 'rel-V300000001'),
          people: _people(
            access: const CompanyAccess(
              members: [mixed],
              requests: [],
              invitations: [],
            ),
          ),
        );

        await _tap(tester, _key('people_change_role'));
        expect(
          tester
              .widget<ChoiceRadioCard>(_key('people_change_role_06'))
              .selected,
          isTrue,
        );

        // Tocar el cargo que ya tiene no es un cambio.
        await _tap(tester, _key('people_change_role_06'));
        expect(
          tester.widget<AppButton>(_key('people_change_save')).onPressed,
          isNull,
        );
      });

      testWidgets('sin cargo cambiable solo ofrece la marca', (tester) async {
        await _pump(
          tester,
          const MemberDetailScreen(memberId: 'rel-V200000001'),
          people: _people(),
        );

        await _tap(tester, _key('people_change_role'));

        expect(_key('people_access_admin'), findsOneWidget);
        expect(_key('people_change_role_06'), findsNothing);
      });

      testWidgets('un rechazo del servidor sale en rojo con su texto', (
        tester,
      ) async {
        final people = _people();
        when(
          () => people.changeMember(
            any(),
            role: any(named: 'role'),
            accessAdmin: any(named: 'accessAdmin'),
          ),
        ).thenAnswer(
          (_) async => const Error(
            UnknownFailure(
              message: 'La persona ya tiene ese cargo.',
              code: 'RELATIONSHIP_INVITATION_ALREADY_AUTHORIZED',
            ),
          ),
        );
        await _pump(
          tester,
          const MemberDetailScreen(memberId: 'rel-V138546221'),
          people: people,
        );

        await _tap(tester, _key('people_change_role'));
        await _tap(tester, _key('people_access_admin'));
        await _tap(tester, _key('people_change_save'));
        await _tap(tester, _key('people_confirm'));

        expect(find.text('No se pudo completar'), findsOneWidget);
        expect(find.text('La persona ya tiene ese cargo.'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
      });

      testWidgets('la fila de quien administra lo dice', (tester) async {
        await _pump(
          tester,
          const AuthorizedUsersScreen(),
          people: _people(
            access: const CompanyAccess(
              members: [
                CompanyMember(
                  id: 'rel-V138546221',
                  rif: 'V138546221',
                  name: 'Mariana Salas',
                  document: 'V-13***221',
                  role: 'Autorizado uso internet',
                  since: '18/05/2010',
                  accessAdmin: true,
                ),
              ],
              requests: [],
              invitations: [],
            ),
          ),
        );

        expect(
          find.text(
            'Autorizado uso internet, Administrador de accesos, V-13***221',
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('otro rol ve el detalle sin administrar', (tester) async {
      await _pump(
        tester,
        const MemberDetailScreen(memberId: 'mem-mariana'),
        admin: false,
      );

      expect(_key('people_revoke'), findsNothing);
      expect(_key('people_change_role'), findsNothing);
    });

    testWidgets('un id desconocido lo dice', (tester) async {
      await _pump(tester, const MemberDetailScreen(memberId: 'no-existe'));

      expect(find.text('No encontramos este usuario'), findsOneWidget);
    });
  });

  group('con la API', () {
    testWidgets('rechazar manda el motivo escrito', (tester) async {
      final people = _people();
      when(
        () => people.reject(any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async => const Success(null));
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_reject'));

      expect(find.text('Motivo (opcional)'), findsOneWidget);
      await _reason(tester, 'No la conozco');
      await _tap(tester, _key('people_confirm'));

      verify(() => people.reject(_realRequest, reason: 'No la conozco'))
          .called(1);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('rechazar sin motivo, o en blanco, lo manda sin motivo', (
      tester,
    ) async {
      final people = _people();
      when(
        () => people.reject(any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async => const Success(null));
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_reject'));
      await _reason(tester, '   ');

      expect(
        tester.widget<AppButton>(_key('people_confirm')).onPressed,
        isNotNull,
      );
      await _tap(tester, _key('people_confirm'));

      verify(() => people.reject(_realRequest)).called(1);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('aprobar deshabilita los botones mientras espera', (
      tester,
    ) async {
      final people = _people();
      final gate = Completer<Result<void>>();
      when(() => people.approve(any())).thenAnswer((_) => gate.future);
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_approve'));
      await tester.tap(_key('people_confirm'));
      await tester.pump();

      expect(
        tester.widget<AppButton>(_key('people_confirm')).onPressed,
        isNull,
      );
      expect(tester.widget<AppButton>(_key('people_cancel')).onPressed, isNull);
      verify(() => people.approve(_realRequest)).called(1);

      gate.complete(const Success(null));
      await tester.pumpAndSettle();
      expect(find.text('Solicitud aprobada'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('un 409 avisa y recarga', (tester) async {
      final people = _MockPeople();
      var loads = 0;
      when(() => people.load(any())).thenAnswer((_) async {
        loads++;
        return Success(
          loads == 1
              ? _realAccess
              : const CompanyAccess(
                  members: [_realMember],
                  requests: [],
                  invitations: [],
                ),
        );
      });
      when(() => people.approve(any())).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'La solicitud ya fue resuelta.'),
        ),
      );
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_approve'));
      await _tap(tester, _key('people_confirm'));

      expect(find.text('La solicitud ya fue resuelta.'), findsOneWidget);
      expect(loads, 2);
      expect(_key('people_request_90'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('una solicitud de 01 anterior al 26/11 solo se rechaza', (
      tester,
    ) async {
      const legacy = AccessEntry(
        id: '41',
        requestId: 41,
        person: 'V-55555555',
        name: 'Elena Suárez',
        document: 'V-55***555',
        role: 'Representante legal',
        roleCode: '01',
        date: '20/11/2026',
      );
      await _pump(
        tester,
        const AuthorizedUsersScreen(),
        people: _people(
          access: const CompanyAccess(
            members: [_realMember],
            requests: [legacy],
            invitations: [],
          ),
        ),
      );

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_41'));

      expect(
        find.text(RelationshipRoles.legacyLegalRepresentativeMessage),
        findsOneWidget,
      );
      expect(_key('people_approve'), findsNothing);
      expect(_key('people_reject'), findsOneWidget);
    });

    testWidgets('un rechazo del servidor sale con el aviso de error', (
      tester,
    ) async {
      final people = _people();
      when(() => people.approve(any())).thenAnswer(
        (_) async => const Error(
          UnauthorizedFailure(
            code: 'COMPANY_ACTION_NOT_ALLOWED_FOR_ROLE',
            message: 'Su cargo no permite esta acción.',
          ),
        ),
      );
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_approve'));
      await _tap(tester, _key('people_confirm'));

      Finder piece(Color color) => find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == color,
      );
      expect(find.text('No se pudo completar'), findsOneWidget);
      expect(piece(AppColors.red600), findsOneWidget);
      expect(piece(AppColors.green700), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('una recarga fallida muestra el error y Reintentar', (
      tester,
    ) async {
      final people = _MockPeople();
      var loads = 0;
      when(() => people.load(any())).thenAnswer((_) async {
        loads++;
        return switch (loads) {
          1 => const Success(_realAccess),
          2 => const Error(NetworkFailure()),
          _ => const Success(
            CompanyAccess(
              members: [_realMember],
              requests: [],
              invitations: [],
            ),
          ),
        };
      });
      when(
        () => people.approve(any()),
      ).thenAnswer((_) async => const Success(null));
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_approve'));
      await _tap(tester, _key('people_confirm'));

      expect(_key('people_retry'), findsOneWidget);
      expect(_key('people_request_90'), findsNothing);
      expect(find.text('Usuarios activos (2)'), findsNothing);

      await _tap(tester, _key('people_retry'));
      expect(_key('people_retry'), findsNothing);
      await _tap(tester, _key('people_tab_users'));
      expect(find.text('Usuarios activos (1)'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('dos toques seguidos mandan una sola solicitud', (
      tester,
    ) async {
      final people = _people();
      final gate = Completer<Result<void>>();
      when(() => people.approve(any())).thenAnswer((_) => gate.future);
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_90'));
      await _tap(tester, _key('people_approve'));
      await tester.tap(_key('people_confirm'));
      await tester.tap(_key('people_confirm'), warnIfMissed: false);
      await tester.pump();

      verify(() => people.approve(_realRequest)).called(1);
      gate.complete(const Success(null));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('al volver a entrar recarga y muestra la solicitud nueva', (
      tester,
    ) async {
      final people = _MockPeople();
      var loads = 0;
      when(() => people.load(any())).thenAnswer((_) async {
        loads++;
        return Success(
          loads == 1
              ? const CompanyAccess(
                  members: [_realMember, _registryMember],
                  requests: [],
                  invitations: [],
                )
              : _realAccess,
        );
      });
      final c = await _pump(
        tester,
        const AuthorizedUsersScreen(),
        people: people,
      );
      expect(loads, 1);
      expect(find.text('Solicitudes'), findsOneWidget);

      // Sale de la pantalla; la solicitud llega mientras tanto.
      Future<void> show(Widget screen) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp(theme: AppTheme.light, home: screen),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(const SizedBox());
      await show(const AuthorizedUsersScreen());

      expect(loads, 2);
      await _tap(tester, _key('people_tab_requests'));
      expect(_key('people_request_90'), findsOneWidget);
    });

    testWidgets('un error de carga ofrece Reintentar', (tester) async {
      final people = _MockPeople();
      var calls = 0;
      when(() => people.load(any())).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? const Error(NetworkFailure())
            : const Success(_realAccess);
      });
      await _pump(tester, const AuthorizedUsersScreen(), people: people);

      expect(_key('people_retry'), findsOneWidget);
      await _tap(tester, _key('people_retry'));

      expect(find.text('Usuarios activos (2)'), findsOneWidget);
    });

    testWidgets('quien no administra solo ve su fila', (tester) async {
      final people = _people(
        access: const CompanyAccess(
          members: [
            CompanyMember(
              id: 'rel-yo',
              name: 'Yo',
              document: 'V-11***111',
              role: 'Socio',
              since: '',
              isSelf: true,
            ),
            _realMember,
          ],
          requests: [_realRequest],
          invitations: [],
        ),
      );
      await _pump(
        tester,
        const AuthorizedUsersScreen(),
        people: people,
        admin: false,
      );

      expect(find.text('Usuarios activos (1)'), findsOneWidget);
      await _tap(tester, _key('people_tab_requests'));
      expect(find.text('Las aprueba la empresa'), findsOneWidget);
      expect(_key('people_request_90'), findsNothing);
    });

    testWidgets('sin demo no muestra restablecer', (tester) async {
      await _pump(
        tester,
        const AuthorizedUsersScreen(),
        people: _people(),
        demo: false,
      );

      await _tap(tester, _key('people_tab_requests'));
      expect(_key('people_reset'), findsNothing);
    });

    testWidgets('revocar deshabilitado con aviso en un acceso del padron', (
      tester,
    ) async {
      await _pump(
        tester,
        MemberDetailScreen(memberId: _registryMember.id),
        people: _people(),
      );

      expect(
        find.textContaining('viene del registro del SENIAT'),
        findsOneWidget,
      );
      expect(tester.widget<AppButton>(_key('people_revoke')).onPressed, isNull);
    });

    testWidgets('revocar confirma sin motivo y llama a revoke', (tester) async {
      final people = _people();
      when(
        () => people.revoke(any()),
      ).thenAnswer((_) async => const Success(null));
      var back = 0;
      await _pump(
        tester,
        MemberDetailScreen(memberId: _realMember.id, onBack: () => back++),
        people: people,
      );

      await _tap(tester, _key('people_revoke'));
      expect(_key('people_reason'), findsNothing);
      await _tap(tester, _key('people_confirm'));

      verify(() => people.revoke(_realMember)).called(1);
      expect(back, 1);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('con cargos del padron avisa que se mantienen', (tester) async {
      const mixed = CompanyMember(
        id: 'rel-mix',
        name: 'Mixto',
        document: 'V-20***002',
        role: 'Socio, Autorizado',
        since: '',
        approvedRequestIds: [71],
        hasRegistryRoles: true,
      );
      await _pump(
        tester,
        const MemberDetailScreen(memberId: 'rel-mix'),
        people: _people(
          access: const CompanyAccess(
            members: [mixed],
            requests: [],
            invitations: [],
          ),
        ),
      );

      await _tap(tester, _key('people_revoke'));

      expect(
        find.text(
          'Los cargos que vienen del registro del SENIAT se mantienen.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('un miembro real tiene Cambiar rol (T1 MR 2)', (tester) async {
      await _pump(
        tester,
        MemberDetailScreen(memberId: _realMember.id),
        people: _people(),
      );

      expect(_key('people_change_role'), findsOneWidget);
      expect(_key('people_revoke'), findsOneWidget);
    });
  });

  group('permisos por cargo (T1)', () {
    const screen = AuthorizedUsersScreen();

    testWidgets('quien solo aprueba ve las solicitudes, sin invitar', (
      tester,
    ) async {
      await _pump(
        tester,
        AuthorizedUsersScreen(onInvite: () {}),
        session: _approver,
      );

      expect(find.text('Vista de solo lectura'), findsNothing);
      expect(_key('people_invite_button'), findsNothing);
      expect(find.textContaining('Invitaciones por aceptar'), findsNothing);
      expect(find.text('Solicitudes (1)'), findsOneWidget);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_sol-elena'));
      expect(_key('people_approve'), findsOneWidget);
      expect(_key('people_reject'), findsOneWidget);
    });

    testWidgets('quien solo aprueba no revoca', (tester) async {
      await _pump(
        tester,
        const MemberDetailScreen(memberId: 'mem-mariana'),
        session: _approver,
      );

      expect(find.text('Administrar acceso'), findsNothing);
      expect(_key('people_revoke'), findsNothing);
    });

    testWidgets('si /session falla lo dice, sin acciones y sin culpar al '
        'cargo', (tester) async {
      await _pump(
        tester,
        AuthorizedUsersScreen(onInvite: () {}),
        sessionFails: true,
      );

      expect(
        find.textContaining('No pudimos revisar tus permisos en la empresa'),
        findsOneWidget,
      );
      expect(_key('company_session_retry'), findsOneWidget);
      expect(find.text(_readOnlyBanner), findsNothing);
      expect(_key('people_invite_button'), findsNothing);
      expect(find.text('Usuarios activos (1)'), findsOneWidget);
      await _tap(tester, _key('people_tab_requests'));
      expect(_key('people_request_sol-elena'), findsNothing);
      expect(find.text('Las aprueba la empresa'), findsNothing);
    });

    testWidgets('Reintentar vuelve a pedir los permisos', (tester) async {
      await _pump(
        tester,
        AuthorizedUsersScreen(onInvite: () {}),
        failSessionTimes: 1,
      );
      expect(_key('people_invite_button'), findsNothing);

      await _tap(tester, _key('company_session_retry'));
      await tester.pumpAndSettle();

      expect(sessionCalls, 2);
      expect(_key('company_session_retry'), findsNothing);
      expect(_key('people_invite_button'), findsOneWidget);
    });

    testWidgets('mientras llegan los permisos no se ve «solo lectura»', (
      tester,
    ) async {
      await _pump(
        tester,
        AuthorizedUsersScreen(onInvite: () {}),
        pendingSession: Completer<CompanySession>(),
      );

      expect(find.text('Vista de solo lectura'), findsNothing);
      expect(find.textContaining('Usuarios activos'), findsNothing);
      expect(find.byType(SeniatLoadingView), findsOneWidget);
    });

    testWidgets('invitar sin CANCEL_INVITATIONS no ofrece cancelar', (
      tester,
    ) async {
      final c = await _pump(
        tester,
        AuthorizedUsersScreen(onInvite: () {}),
        session: const CompanySession(
          roleLabel: 'X',
          permissions: {CompanyAction.inviteUsers},
        ),
      );
      await c
          .read(_access(c).notifier)
          .invite(
            document: 'V-33333333',
            role: const RoleOption(code: '05', label: 'Autorizado'),
          );
      await tester.pumpAndSettle();

      await _tap(tester, _key('people_invitation_inv-V-33333333'));

      expect(_key('people_cancel_invitation'), findsNothing);
      expect(_key('people_close_invitation'), findsOneWidget);
    });

    testWidgets('la propia solicitud se ve sin aprobar ni rechazar', (
      tester,
    ) async {
      const own = AccessEntry(
        id: '91',
        requestId: 91,
        person: 'V-13854622',
        name: 'Fabiola Cano',
        document: 'V-13***622',
        role: 'Autorizado uso internet',
        date: '26/11/2026',
        isOwn: true,
      );
      final people = _people(
        access: const CompanyAccess(
          members: [_realMember],
          requests: [own],
          invitations: [],
        ),
      );
      await _pump(tester, screen, people: people);

      await _tap(tester, _key('people_tab_requests'));
      await _tap(tester, _key('people_request_91'));

      expect(
        find.text('Es tu solicitud: la aprueba otra persona de la empresa.'),
        findsOneWidget,
      );
      expect(_key('people_approve'), findsNothing);
      expect(_key('people_reject'), findsNothing);
    });
  });

  group('responsive', () {
    final cases = <String, Widget>{
      'AuthorizedUsersScreen': const AuthorizedUsersScreen(),
      'InviteUserScreen': _invite,
      'MemberDetailScreen': const MemberDetailScreen(memberId: 'mem-mariana'),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await _pump(
          tester,
          entry.value,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }
  });
}
