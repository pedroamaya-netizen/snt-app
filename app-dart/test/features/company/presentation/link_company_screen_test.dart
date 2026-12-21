import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/features/company/domain/company_link_repository.dart';
import 'package:seniat/features/company/domain/entities/role_option.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';
import 'package:seniat/features/company/presentation/screens/link_company_screen.dart';

import '../../../support/in_memory_secure_storage.dart';

const _companyName = 'Comercial MG, C.A.';

const _person = TaxpayerIdentity(
  rif: 'V123456789',
  displayName: 'Mariana Salas',
  personhood: Personhood.natural,
);

const _representative = RoleOption(
  code: '01',
  label: 'Representante legal',
  summary: 'Representa a la empresa.',
);
const _authorized = RoleOption(
  code: '06',
  label: 'Autorizado',
  summary: 'Consulta la empresa y descarga sus documentos.',
  preselected: true,
);

/// Repositorio de Vincular que responde lo que se le da y anota lo pedido.
class _FakeLink implements CompanyLinkRepository {
  Result<List<RoleOption>> rolesResult = const Success([
    _authorized,
    _representative,
  ]);
  Result<CompanyLookup> found = const Success(
    CompanyLookupFound(name: _companyName, relation: LinkRelation.none),
  );
  Result<LinkRequestResult> answer = const Success(
    LinkRequestSent(requestId: 31, role: 'Representante legal'),
  );
  final checked = <String>[];
  final sent = <(String, RoleOption)>[];

  @override
  Future<Result<List<RoleOption>>> roles() async => rolesResult;

  @override
  Future<Result<CompanyLookup>> lookup(String rif) async {
    checked.add(rif);
    return found;
  }

  /// Responde que la persona ya tiene [relation] con la empresa.
  void relates(LinkRelation relation) => found = Success(
    CompanyLookupFound(name: _companyName, relation: relation),
  );

  @override
  Future<Result<LinkRequestResult>> request({
    required String rif,
    required RoleOption role,
  }) async {
    sent.add((rif, role));
    return answer;
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  _FakeLink? link,
  VoidCallback? onBack,
  VoidCallback? onRequests,
  ValueChanged<String>? onEnterCompany,
  Future<void> Function(String rif)? onActivateCompany,
  VoidCallback? onBackToProfiles,
  SessionLinks links = SessionLinks.none,
  TaxpayerIdentity? identity = _person,
  double textScale = 1,
  Size? surfaceSize,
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
      sessionTaxpayerProvider.overrideWithValue(identity),
      companyLinkRepositoryProvider.overrideWithValue(link ?? _FakeLink()),
    ],
  );
  addTearDown(container.dispose);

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
        home: LinkCompanyScreen(
          onBack: onBack,
          onRequests: onRequests,
          onEnterCompany: onEnterCompany,
          onActivateCompany: onActivateCompany,
          onBackToProfiles: onBackToProfiles,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String digits) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const Key('link_rif')),
      matching: find.byType(TextField),
    ),
    digits,
  );
  await tester.pump();
  await _tap(tester, 'link_verify');
}

/// Del RIF hasta la confirmacion, con el rol por defecto.
Future<void> _toConfirm(WidgetTester tester, String digits) async {
  await _search(tester, digits);
  await _tap(tester, 'link_confirm_company');
  await _tap(tester, 'link_role_continue');
}

void main() {
  testWidgets('un RIF incompleto pide los nueve digitos', (tester) async {
    final link = _FakeLink();
    await _pump(tester, link: link);

    await _search(tester, '123');

    expect(find.text('Escribe los 9 dígitos del RIF.'), findsOneWidget);
    expect(link.checked, isEmpty);
  });

  testWidgets('una empresa no activada no recibe solicitudes', (tester) async {
    final link = _FakeLink()
      ..found = const Success(CompanyLookupNotActivated());
    await _pump(tester, link: link);

    await _search(tester, '409876542');

    expect(link.checked, ['J409876542']);
    expect(find.textContaining('no está activada en SeniatApp'), findsOne);
    expect(find.byKey(const Key('link_confirm_company')), findsNothing);
  });

  testWidgets('una empresa no activada permite iniciar su activacion', (
    tester,
  ) async {
    final activated = <String>[];
    final link = _FakeLink()
      ..found = const Success(CompanyLookupNotActivated());
    await _pump(
      tester,
      link: link,
      onActivateCompany: (rif) async => activated.add(rif),
    );

    await _search(tester, '409876542');

    expect(find.byKey(const Key('link_not_activated')), findsOneWidget);
    expect(find.byKey(const Key('link_activate_company')), findsOneWidget);
    expect(find.textContaining('no está activada en SeniatApp'), findsNothing);
    await _tap(tester, 'link_activate_company');
    expect(activated, ['J409876542']);
  });

  testWidgets('editar el RIF descarta la oferta de activacion', (
    tester,
  ) async {
    final link = _FakeLink()
      ..found = const Success(CompanyLookupNotActivated());
    await _pump(tester, link: link, onActivateCompany: (_) async {});
    await _search(tester, '409876542');

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('link_rif')),
        matching: find.byType(TextField),
      ),
      '409876543',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('link_not_activated')), findsNothing);
    expect(find.byKey(const Key('link_activate_company')), findsNothing);
  });

  testWidgets('cambiar la letra descarta la oferta de activacion', (
    tester,
  ) async {
    final link = _FakeLink()
      ..found = const Success(CompanyLookupNotActivated());
    await _pump(tester, link: link, onActivateCompany: (_) async {});
    await _search(tester, '409876542');

    await tester.tap(find.text('J').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('G').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('link_not_activated')), findsNothing);
    expect(find.byKey(const Key('link_activate_company')), findsNothing);
  });

  testWidgets('la activacion espera el callback y evita dobles toques', (
    tester,
  ) async {
    final pending = Completer<void>();
    var calls = 0;
    final link = _FakeLink()
      ..found = const Success(CompanyLookupNotActivated());
    await _pump(
      tester,
      link: link,
      onActivateCompany: (_) {
        calls++;
        return pending.future;
      },
    );
    await _search(tester, '409876542');
    final target = find.byKey(const Key('link_activate_company'));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    // Conserva el callback anterior al rebuild para probar tambien el guard.
    final activate = tester.widget<AppButton>(target).onPressed!;
    activate();
    activate();
    await tester.pump();

    expect(calls, 1);
    expect(tester.widget<AppButton>(target).isLoading, isTrue);
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<AppButton>(target).isLoading, isFalse);
  });

  testWidgets('un RIF que no es de una empresa no se encuentra', (
    tester,
  ) async {
    final link = _FakeLink()..found = const Success(CompanyLookupNotFound());
    await _pump(tester, link: link);

    await _search(tester, '409876542');

    expect(find.text('No encontramos esta empresa.'), findsOneWidget);
    expect(find.byKey(const Key('link_confirm_company')), findsNothing);
  });

  testWidgets('un fallo al verificar se muestra en el campo', (tester) async {
    final link = _FakeLink()
      ..found = const Error(NetworkFailure(message: 'Sin conexión.'));
    await _pump(tester, link: link);

    await _search(tester, '409876542');

    expect(find.text('Sin conexión.'), findsOneWidget);
  });

  testWidgets('se puede pedir: cuatro pasos, rol elegido y queda '
      'pendiente con su id', (tester) async {
    var backToProfiles = 0;
    final link = _FakeLink();
    final c = await _pump(
      tester,
      link: link,
      onBackToProfiles: () => backToProfiles++,
    );

    await _search(tester, '409876542');
    expect(find.text('¿Es esta empresa?'), findsOneWidget);
    expect(find.text(_companyName), findsOneWidget);

    await _tap(tester, 'link_confirm_company');
    expect(find.text('Rol solicitado'), findsWidgets);
    // Sin la promesa del diseño: hoy no aprueba «cualquier accionista».
    expect(find.textContaining('accionistas'), findsNothing);
    expect(find.text('Autorizado'), findsOneWidget);
    expect(
      find.text('Consulta la empresa y descarga sus documentos.'),
      findsOneWidget,
    );
    await _tap(tester, 'link_role_01');
    await _tap(tester, 'link_role_continue');
    expect(find.text('Confirma la solicitud'), findsOneWidget);
    expect(find.text('Representante legal'), findsOneWidget);
    expect(find.text('Mariana Salas, V-12***678'), findsOneWidget);
    expect(find.text('Cédula'), findsNothing);
    expect(find.text(_companyName), findsOneWidget);

    await _tap(tester, 'link_send');
    expect(link.sent, [('J409876542', _representative)]);
    expect(find.text('Solicitud enviada'), findsOneWidget);
    // El encabezado del proceso y la etiqueta del Estado.
    expect(find.text('Autorización pendiente'), findsNWidgets(2));
    expect(find.text('V-12***678'), findsOneWidget);
    expect(find.textContaining('accionistas'), findsNothing);
    final pending = c.read(pendingCompanyRequestsProvider).single;
    expect(pending.rif, 'J409876542');
    expect(pending.legalName, _companyName);
    expect(pending.requestId, 31);
    expect(pending.role, 'Representante legal');
    expect(pending.document, 'V-12345678');

    await _tap(tester, 'link_back_to_profiles');
    expect(backToProfiles, 1);
  });

  testWidgets('propone el rol Autorizado', (tester) async {
    final link = _FakeLink()
      ..answer = const Success(
        LinkRequestSent(requestId: 31, role: 'Autorizado'),
      );
    await _pump(tester, link: link);

    await _toConfirm(tester, '409876542');
    await _tap(tester, 'link_send');

    expect(link.sent.single.$2, _authorized);
  });

  testWidgets('volver desde el paso 1 avisa', (tester) async {
    var back = 0;
    await _pump(tester, onBack: () => back++);

    await tester.tap(find.bySemanticsLabel('Volver').first);
    await tester.pumpAndSettle();

    expect(back, 1);
  });

  for (final (answer, text) in <(Result<LinkRequestResult>, String)>[
    (
      const Success(LinkRequestAlreadyPending()),
      'Ya tienes una solicitud pendiente para ese rol en esta empresa.',
    ),
    (
      const Success(LinkRequestAlreadyAuthorized()),
      'Ya tienes ese rol en esta empresa.',
    ),
    (
      const Success(LinkCompanyNotActivated()),
      'no está activada en SeniatApp',
    ),
    (const Error(NetworkFailure(message: 'Sin conexión.')), 'Sin conexión.'),
  ]) {
    testWidgets('al enviar, $text se queda en la confirmacion', (
      tester,
    ) async {
      final link = _FakeLink()..answer = answer;
      final c = await _pump(tester, link: link);
      // Su carga corre ahora y no al final, cuando dejaria un timer.
      c.read(pendingCompanyRequestsProvider);

      await _toConfirm(tester, '409876542');
      await _tap(tester, 'link_send');

      expect(find.byKey(const Key('link_send_error')), findsOneWidget);
      expect(find.textContaining(text), findsOneWidget);
      expect(find.text('Solicitud enviada'), findsNothing);
      expect(c.read(pendingCompanyRequestsProvider), isEmpty);
      expect(
        tester.widget<AppButton>(find.byKey(const Key('link_send'))).onPressed,
        isNotNull,
      );
    });
  }

  testWidgets('con un solo cargo llega elegido, con su resumen', (
    tester,
  ) async {
    final link = _FakeLink()..rolesResult = const Success([_authorized]);
    await _pump(tester, link: link);

    await _search(tester, '409876542');
    await _tap(tester, 'link_confirm_company');

    final card = tester.widget<ChoiceRadioCard>(
      find.byKey(const Key('link_role_06')),
    );
    expect(card.selected, isTrue);
    expect(card.description, 'Consulta la empresa y descarga sus documentos.');
    await _tap(tester, 'link_role_continue');
    await _tap(tester, 'link_send');
    expect(link.sent, [('J409876542', _authorized)]);
  });

  testWidgets('si los roles no cargan ofrece Reintentar', (tester) async {
    final link = _FakeLink()
      ..rolesResult = const Error(NetworkFailure(message: 'Sin conexión.'));
    await _pump(tester, link: link);

    await _search(tester, '409876542');
    await _tap(tester, 'link_confirm_company');
    expect(find.text('Sin conexión.'), findsOneWidget);
    expect(
      tester
          .widget<AppButton>(find.byKey(const Key('link_role_continue')))
          .onPressed,
      isNull,
    );

    link.rolesResult = const Success([_authorized]);
    await _tap(tester, 'link_role_retry');
    expect(find.text('Autorizado'), findsOneWidget);
  });

  testWidgets('con acceso entra directo a la empresa', (tester) async {
    final entered = <String>[];
    final link = _FakeLink()..relates(LinkRelation.member);
    await _pump(tester, link: link, onEnterCompany: entered.add);

    await _search(tester, '409876542');

    expect(find.text('Ya tienes acceso a esta empresa'), findsOneWidget);
    expect(find.text('Puedes abrir tu perfil de empresa.'), findsOneWidget);
    expect(find.text(_companyName), findsOneWidget);
    expect(find.byKey(const Key('link_confirm_company')), findsNothing);
    expect(link.checked, ['J409876542']);

    await _tap(tester, 'link_enter_company');
    expect(entered, ['J409876542']);
  });

  testWidgets('con una invitacion la lleva a verla', (tester) async {
    var opened = 0;
    final link = _FakeLink()..relates(LinkRelation.invited);
    await _pump(tester, link: link, onRequests: () => opened++);

    await _search(tester, '409876542');

    expect(find.text('Tienes una invitación de esta empresa'), findsOneWidget);
    await _tap(tester, 'link_view_requests');
    expect(opened, 1);
  });

  testWidgets('con solicitud pendiente no crea otra', (tester) async {
    final link = _FakeLink()..relates(LinkRelation.requested);
    await _pump(tester, link: link);

    await _search(tester, '409876542');

    expect(find.text('Ya tienes una solicitud pendiente'), findsOneWidget);
    expect(find.byKey(const Key('link_confirm_company')), findsNothing);
  });

  testWidgets('una solicitud a otra empresa no reemplaza la anterior', (
    tester,
  ) async {
    final c = await _pump(tester);
    c
        .read(pendingCompanyRequestsProvider.notifier)
        .record(
          const PendingCompanyRequest(
            rif: 'J111111111',
            document: 'V-12345678',
            role: 'Autorizado',
          ),
        );

    await _toConfirm(tester, '409876542');
    await _tap(tester, 'link_send');

    expect(
      c.read(pendingCompanyRequestsProvider).map((r) => r.rif),
      ['J409876542', 'J111111111'],
    );
  });

  testWidgets('con la sesion de una empresa pide volver al perfil personal', (
    tester,
  ) async {
    await _pump(
      tester,
      links: const SessionLinks(
        origin: SessionOrigin(username: 'mariana', rif: 'V123456789'),
      ),
    );

    expect(find.byKey(const Key('link_personal_only')), findsOneWidget);
    expect(find.byKey(const Key('link_rif')), findsNothing);
  });

  testWidgets('entra en 320px con tipografía al 160%', (tester) async {
    await _pump(tester, textScale: 1.6, surfaceSize: const Size(320, 900));
    expect(tester.takeException(), isNull);

    await _search(tester, '409876542');
    expect(tester.takeException(), isNull);
    await _tap(tester, 'link_confirm_company');
    expect(tester.takeException(), isNull);
    await _tap(tester, 'link_role_continue');
    expect(tester.takeException(), isNull);
  });
}
