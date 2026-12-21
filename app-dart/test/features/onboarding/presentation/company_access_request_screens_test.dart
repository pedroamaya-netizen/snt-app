import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_access_request_screens.dart';

import '../../../support/load_app_fonts.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _pumpSmall(WidgetTester tester, Widget screen) async {
  tester.view
    ..physicalSize = const Size(320, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.6),
          ),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  expect(tester.takeException(), isNull);
}

const _rif = 'J-00000001-1';
const _name = 'Comercializadora Horizonte, C.A.';
const _document = 'V-33333333';

const _roles = [
  CatalogOption(code: '01', label: 'Representante legal'),
  CatalogOption(code: '02', label: 'Socio'),
];

CompanyAccessRequestScreen _request({
  Future<String?> Function(CatalogOption role)? onSubmit,
  String? legalName,
  AsyncValue<List<CatalogOption>> roles = const AsyncData(_roles),
  VoidCallback? onRetryRoles,
}) => CompanyAccessRequestScreen(
  process: companyAccessProcess.at(4),
  rif: _rif,
  legalName: legalName,
  document: _document,
  roles: roles,
  onRetryRoles: onRetryRoles ?? () {},
  onSubmit: onSubmit ?? (_) async => null,
);

CompanyRequestPendingScreen _pending({
  bool alreadySent = false,
  VoidCallback? onGoHome,
  VoidCallback? onCancel,
  String? legalName,
}) => CompanyRequestPendingScreen(
  process: companyAccessProcess.completed,
  rif: _rif,
  legalName: legalName,
  document: _document,
  role: 'Director',
  alreadySent: alreadySent,
  onGoHome: onGoHome ?? () {},
  onCancel: onCancel,
);

bool _enabled(WidgetTester tester) =>
    tester
        .widget<AppButton>(find.byKey(const Key('company_request_submit')))
        .onPressed !=
    null;

Future<void> _chooseRole(WidgetTester tester, String role) async {
  await tester.tap(find.text('Selecciona tu rol'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(role).last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  group('CompanyAccessRequestScreen', () {
    testWidgets('usa los textos del prototipo', (tester) async {
      await _pump(tester, _request());

      expect(find.text('Paso 4 de 4'), findsOneWidget);
      expect(find.text('Solicita acceso'), findsOneWidget);
      expect(find.text(_rif), findsWidgets);
      expect(find.text('Identidad personal verificada'), findsOneWidget);
      expect(
        find.text(
          'Puedes solicitar acceso a esta empresa con tu cuenta personal.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Se envía a la empresa; la aprueba el representante legal, un '
          'socio, el administrador o quien administra los accesos. Podrás '
          'actuar con este rol cuando la aprueben.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cédula conservada'), findsOneWidget);
      expect(find.text(_document), findsOneWidget);
    });

    testWidgets('con la razon social, la bajada la nombra', (tester) async {
      await _pump(tester, _request(legalName: _name));

      expect(find.text('$_name, $_rif'), findsOneWidget);
    });

    testWidgets('Enviar solicitud pide elegir el rol', (tester) async {
      await _pump(tester, _request());

      expect(_enabled(tester), isFalse);
      await tester.tap(find.text('Selecciona tu rol'));
      await tester.pumpAndSettle();
      expect(find.text('Socio'), findsOneWidget);
      await tester.tap(find.text('Socio').last);
      await tester.pumpAndSettle();
      expect(_enabled(tester), isTrue);
    });

    testWidgets('envia el rol elegido', (tester) async {
      final sent = <CatalogOption>[];
      await _pump(
        tester,
        _request(
          onSubmit: (role) async {
            sent.add(role);
            return null;
          },
        ),
      );
      await _chooseRole(tester, 'Socio');

      await tester.ensureVisible(
        find.byKey(const Key('company_request_submit')),
      );
      await tester.tap(find.byKey(const Key('company_request_submit')));
      await tester.pump();

      expect(sent, [_roles[1]]);
      expect(sent.single.code, '02');
    });

    testWidgets('con un solo cargo (el 06) llega elegido y se envia', (
      tester,
    ) async {
      const authorized = CatalogOption(
        code: '06',
        label: 'Autorizado uso internet',
      );
      final sent = <CatalogOption>[];
      await _pump(
        tester,
        _request(
          roles: const AsyncData([authorized]),
          onSubmit: (role) async {
            sent.add(role);
            return null;
          },
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('company_request_submit')),
      );
      await tester.tap(find.byKey(const Key('company_request_submit')));
      await tester.pump();

      expect(sent, [authorized]);
    });

    testWidgets('un fallo se muestra junto al boton', (tester) async {
      await _pump(tester, _request(onSubmit: (_) async => 'No se pudo.'));
      await _chooseRole(tester, 'Socio');

      await tester.ensureVisible(
        find.byKey(const Key('company_request_submit')),
      );
      await tester.tap(find.byKey(const Key('company_request_submit')));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo.'), findsOneWidget);
    });

    testWidgets('mientras cargan los cargos no se puede elegir', (
      tester,
    ) async {
      await _pump(tester, _request(roles: const AsyncLoading()));

      expect(find.text('Cargando…'), findsOneWidget);
      expect(_enabled(tester), isFalse);
      await tester.tap(find.text('Cargando…'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Socio'), findsNothing);
    });

    testWidgets('si fallan los cargos ofrece Reintentar', (tester) async {
      var retries = 0;
      await _pump(
        tester,
        _request(
          roles: const AsyncError(
            FailureException(NetworkFailure(message: 'Sin conexión')),
            StackTrace.empty,
          ),
          onRetryRoles: () => retries++,
        ),
      );

      expect(find.text('Sin conexión'), findsOneWidget);
      expect(_enabled(tester), isFalse);
      await tester.ensureVisible(
        find.byKey(const Key('company_access_request_roles_retry')),
      );
      await tester.tap(
        find.byKey(const Key('company_access_request_roles_retry')),
      );
      expect(retries, 1);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(tester, _request());
    });
  });

  group('CompanyRequestPendingScreen', () {
    testWidgets('solicitud enviada', (tester) async {
      var home = 0;
      await _pump(tester, _pending(onGoHome: () => home++));

      // Lo cierto (B-02): no lo aprueba «cualquier accionista».
      expect(find.text('Solicitud enviada a la empresa'), findsOneWidget);
      expect(find.textContaining('accionista'), findsNothing);
      expect(
        find.text(
          'La aprueba la empresa o su representante legal. Mientras tanto, '
          'puedes entrar a tu cuenta personal y ver su estado.',
        ),
        findsOneWidget,
      );
      expect(find.text('Estado'), findsOneWidget);
      expect(find.text('Autorización pendiente'), findsOneWidget);
      expect(find.text('Director'), findsOneWidget);
      expect(
        find.text(
          'Podrás cambiar al perfil de la empresa cuando la empresa apruebe '
          'tu solicitud.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Ir a mi inicio'));
      await tester.tap(find.text('Ir a mi inicio'));
      expect(home, 1);
    });

    testWidgets('solicitud enviada antes', (tester) async {
      await _pump(tester, _pending(alreadySent: true));

      expect(find.text('Tu solicitud está pendiente'), findsOneWidget);
      expect(
        find.text(
          'La aprueba la empresa o su representante legal. Recibirás una '
          'notificación cuando la procesen.',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Podrá cambiar al perfil de la empresa'),
        findsNothing,
      );
    });

    testWidgets('con onCancel ofrece cancelar la solicitud', (tester) async {
      var cancel = 0;
      await _pump(
        tester,
        _pending(alreadySent: true, onCancel: () => cancel++),
      );

      await tester.ensureVisible(
        find.byKey(const Key('company_request_cancel')),
      );
      await tester.tap(find.byKey(const Key('company_request_cancel')));

      expect(cancel, 1);
    });

    testWidgets('sin onCancel no ofrece cancelar', (tester) async {
      await _pump(tester, _pending(alreadySent: true));

      expect(find.byKey(const Key('company_request_cancel')), findsNothing);
    });

    testWidgets('con la razon social muestra la empresa', (tester) async {
      await _pump(tester, _pending(legalName: _name));

      expect(find.text('Empresa'), findsOneWidget);
      expect(find.text(_name), findsOneWidget);
      expect(find.text('RIF de la empresa'), findsNothing);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(tester, _pending());
    });
  });

  group('RIF y cedula a 320 px con texto al 160 %', () {
    double heightOf(WidgetTester tester, String text) =>
        tester.getSize(find.text(text).last).height;

    testWidgets('no se parten en la pendiente', (tester) async {
      await _pumpSmall(tester, _pending());

      // A 25,6 px una linea mide menos de 40: dos no caben ahi.
      expect(heightOf(tester, _rif), lessThan(40));
      expect(heightOf(tester, _document), lessThan(40));
    });
  });

  group('CompanyRequestRejectedScreen', () {
    CompanyRequestRejectedScreen rejected({
      VoidCallback? onGoHome,
      String? legalName,
    }) => CompanyRequestRejectedScreen(
      rif: _rif,
      legalName: legalName,
      document: 'V-66666666',
      onGoHome: onGoHome ?? () {},
    );

    testWidgets('con la razon social la nombra', (tester) async {
      await _pump(tester, rejected(legalName: _name));

      expect(
        find.text(
          'La solicitud a $_name asociada a V-66666666 fue rechazada. No se '
          'habilitaron permisos de la empresa.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('rechazada', (tester) async {
      var back = 0;
      await _pump(tester, rejected(onGoHome: () => back++));

      expect(find.text('No fue posible aprobar la solicitud'), findsOneWidget);
      expect(
        find.text(
          'La solicitud a la empresa con RIF J000000011 asociada a V-66666666 '
          'fue '
          'rechazada. No se habilitaron permisos de la empresa.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Ir a mi inicio'));
      expect(back, 1);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(tester, rejected());
    });
  });

  group('CompanyInvitationScreen', () {
    CompanyInvitationScreen invitation({
      Future<String?> Function()? onAccept,
      Future<String?> Function()? onReject,
      VoidCallback? onGoHome,
      String? legalName,
    }) => CompanyInvitationScreen(
      rif: _rif,
      legalName: legalName,
      document: _document,
      role: 'Socio',
      onAccept: onAccept ?? () async => null,
      onReject: onReject ?? () async => null,
      onGoHome: onGoHome ?? () {},
    );

    testWidgets('muestra la empresa, el cargo y las tres salidas', (
      tester,
    ) async {
      await _pump(tester, invitation(legalName: _name));

      expect(find.text('Tienes una invitación de esta empresa'), findsOne);
      expect(
        find.text(
          '$_name te invitó como socio. Si la aceptas, tendrás acceso a la '
          'empresa con tu cuenta personal.',
        ),
        findsOneWidget,
      );
      expect(find.text('Socio'), findsOneWidget);
      expect(find.text('Aceptar invitación'), findsOneWidget);
      expect(find.text('Rechazar invitación'), findsOneWidget);
      expect(find.text('Ir a mi inicio'), findsOneWidget);
    });

    testWidgets('un fallo al aceptar se muestra y deja reintentar', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        invitation(
          onAccept: () async {
            calls++;
            return calls == 1 ? 'Sin conexión.' : null;
          },
        ),
      );

      final accept = find.byKey(const Key('company_invitation_accept'));
      await tester.ensureVisible(accept);
      await tester.tap(accept);
      await tester.pump();
      expect(find.text('Sin conexión.'), findsOneWidget);

      await tester.tap(accept);
      await tester.pump();
      expect(calls, 2);
      expect(find.text('Sin conexión.'), findsNothing);
    });

    testWidgets('mientras acepta, nada mas responde', (tester) async {
      final pending = Completer<String?>();
      await _pump(tester, invitation(onAccept: () => pending.future));

      final accept = find.byKey(const Key('company_invitation_accept'));
      await tester.ensureVisible(accept);
      await tester.tap(accept);
      await tester.pump();

      for (final key in [
        'company_invitation_reject',
        'company_request_go_home',
      ]) {
        expect(
          tester.widget<AppButton>(find.byKey(Key(key))).onPressed,
          isNull,
        );
      }
      pending.complete(null);
      await tester.pump();
    });

    testWidgets('rechazar confirma sin motivo; Volver no rechaza', (
      tester,
    ) async {
      var rejects = 0;
      await _pump(
        tester,
        invitation(
          onReject: () async {
            rejects++;
            return null;
          },
        ),
      );

      final reject = find.byKey(const Key('company_invitation_reject'));
      await tester.ensureVisible(reject);
      await tester.tap(reject);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(rejects, 0);

      await tester.ensureVisible(reject);
      await tester.tap(reject);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No se creará una vinculación ni se dará acceso empresarial.',
        ),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
      await tester.tap(
        find.byKey(const Key('company_invitation_reject_confirm')),
      );
      await tester.pumpAndSettle();

      expect(rejects, 1);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(tester, invitation(legalName: _name));
    });
  });
}
