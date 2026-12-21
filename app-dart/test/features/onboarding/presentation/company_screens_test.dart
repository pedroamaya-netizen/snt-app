import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/domain/saren_repository.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/saren_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_account_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_activated_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_link_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_panel_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_rif_screens.dart';

import '../../../support/load_app_fonts.dart';

/// SAREN de prueba: responde siempre [result] y anota lo que se consulto.
class _StubSarenRepository implements SarenRepository {
  _StubSarenRepository(this.result);

  final Result<SarenCompany> result;
  final queries = <(String, String)>[];

  @override
  Future<Result<SarenCompany>> findCompany({
    required String letter,
    required String number,
  }) async {
    queries.add((letter, number));
    return result;
  }
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  bool demoHelpers = false,
  SarenRepository saren = const FakeSarenRepository(latency: Duration.zero),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoHelpersEnabledProvider.overrideWithValue(demoHelpers),
        sarenRepositoryProvider.overrideWithValue(saren),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

Finder _credentialInput() => find.descendant(
  of: find.byKey(const Key('company_access_username')),
  matching: find.byType(EditableText),
);

Future<void> _pumpSmall(WidgetTester tester, Widget screen) async {
  tester.view
    ..physicalSize = const Size(320, 640)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sarenRepositoryProvider.overrideWithValue(
          const FakeSarenRepository(latency: Duration.zero),
        ),
      ],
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
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

/// Todas las rutas del flujo, ya resueltas para una situación.
List<String> _allPathsFor(CompanySituation situation) => [
  CompanyRoutes.login,
  CompanyRoutes.panel,
  CompanyRoutes.operatorLogin,
  CompanyRoutes.rif,
].map((p) => CompanyRoutes.pathFor(p, situation)).toList();

void main() {
  setUpAll(loadAppFonts);

  group('rutas de persona jurídica', () {
    test('pathFor no deja ningún parámetro sin resolver', () {
      // Misma invariante que en persona natural, donde ya se rompió una vez:
      // un ':situation' literal matchea igual y el flujo sigue por el camino
      // equivocado sin dar error.
      for (final situation in CompanySituation.values) {
        for (final path in _allPathsFor(situation)) {
          expect(path, isNot(contains(':')), reason: '$path sin resolver');
          expect(
            path,
            startsWith('/activate/juridica/${situation.urlSegment}/'),
          );
        }
      }
    });

    test('un segmento desconocido cae en el camino con credenciales', () {
      expect(
        CompanySituation.fromUrlSegment('rif'),
        CompanySituation.newRif,
      );
      expect(
        CompanySituation.fromUrlSegment('otra-cosa'),
        CompanySituation.existingUser,
      );
    });
  });

  group('CompanyOnboarding', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    CompanyOnboarding notifier() =>
        container.read(companyOnboardingProvider.notifier);
    CompanyOnboardingData data() => container.read(companyOnboardingProvider);

    test('abrir la empresa no elige a nadie', () {
      notifier().openExistingCompany();

      // La credencial es de la empresa, no de una persona: quien opera lo
      // dice la cedula del panel, y lo prueba su login.
      expect(data().company, isNotNull);
      expect(data().person, isNull);
    });

    test(
      'el camino por RIF no preselecciona a nadie al cargar la empresa',
      () {
        // Antes se dejaba listo al representante legal de SAREN, lo que
        // dejaba fuera al resto del acta constitutiva. Ahora la persona sale
        // de la cedula que se escriba.
        notifier()
          ..selectSituation(CompanySituation.newRif)
          ..loadCompanyFromSaren(CompanyDemoSource.sarenRecord);

        expect(data().person, isNull);
      },
    );
  });

  group('CompanyPanelScreen', () {
    Finder input() => find.descendant(
      of: find.byKey(const Key('authorized_identity_field')),
      matching: find.byType(EditableText),
    );
    const submit = Key('authorized_identity_submit');

    Future<void> pumpPanel(
      WidgetTester tester, {
      String? legalName,
      void Function(String nationality, String number)? onDocument,
    }) => _pump(
      tester,
      CompanyPanelScreen(
        process: companyAccessProcess.at(2),
        rif: 'J-00000001-1',
        legalName: legalName,
        onDocument: onDocument ?? (_, _) {},
      ),
    );

    testWidgets('pide la cedula con el modo limitado', (tester) async {
      await pumpPanel(tester, legalName: 'Comercializadora Horizonte, C.A.');

      expect(find.text('Paso 2 de 4'), findsOneWidget);
      expect(find.text('Identifica quién ingresa'), findsOneWidget);
      expect(
        find.text(
          'Para proteger a la empresa, indica qué persona autorizada usa '
          'esta cuenta.',
        ),
        findsOneWidget,
      );
      expect(find.text('Comercializadora Horizonte, C.A.'), findsOneWidget);
      expect(find.text('Modo limitado'), findsOneWidget);
      expect(find.text('Número de cédula'), findsOneWidget);
      expect(find.text('Solo números, sin puntos ni guiones.'), findsOneWidget);
      expect(find.text('Verificar cédula'), findsOneWidget);
    });

    testWidgets('sin razon social no revela la empresa', (tester) async {
      await pumpPanel(tester);

      expect(find.text('Empresa con RIF'), findsOneWidget);
      expect(find.text('RIF J000000011'), findsOneWidget);
    });

    testWidgets('no precarga la cedula', (tester) async {
      await pumpPanel(tester);

      expect(tester.widget<EditableText>(input()).controller.text, isEmpty);
      expect(_isEnabled(tester, submit), isFalse);
    });

    testWidgets('Verificar cedula pide entre 6 y 8 digitos', (tester) async {
      await pumpPanel(tester);

      await tester.enterText(input(), '12345');
      await tester.pump();
      expect(_isEnabled(tester, submit), isFalse);

      await tester.enterText(input(), '123456');
      await tester.pump();
      expect(_isEnabled(tester, submit), isTrue);

      await tester.enterText(input(), '123456789');
      await tester.pump();
      expect(
        tester.widget<EditableText>(input()).controller.text,
        '12345678',
      );
    });

    testWidgets('entrega letra y numero sin navegar', (tester) async {
      final sent = <String>[];
      await pumpPanel(
        tester,
        onDocument: (n, number) => sent.add('$n-$number'),
      );

      await tester.enterText(input(), '12345678');
      await tester.pump();
      await tester.tap(find.byKey(submit));
      await tester.pumpAndSettle();

      expect(sent, ['V-12345678']);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyPanelScreen(
          process: companyAccessProcess.at(2),
          rif: 'J-00000001-1',
          legalName: 'A' * 80,
          onDocument: (_, _) {},
        ),
      );
    });
  });

  group('CompanyRifScreen', () {
    testWidgets('RIF cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyRifScreen(process: companyActivationProcess, onFound: (_) {}),
      );
    });

    testWidgets('buscar el RIF usa el proceso de activacion', (tester) async {
      await _pump(
        tester,
        CompanyRifScreen(
          process: companyActivationProcess,
          onFound: (_) {},
        ),
      );

      expect(find.text('Activación de empresa'), findsWidgets);
      expect(find.text('Paso 1 de 5'), findsOneWidget);
      expect(find.text('Activa tu empresa con RIF asignado'), findsOneWidget);
      expect(find.text('Los nueve dígitos, sin guiones.'), findsOneWidget);
    });

    /// Escribe el RIF y toca "Buscar empresa".
    Future<void> search(
      WidgetTester tester, {
      required String number,
      bool settle = true,
    }) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('company_rif_number')),
          matching: find.byType(EditableText),
        ),
        number,
      );
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('company_rif_search')));
      await tester.tap(find.byKey(const Key('company_rif_search')));
      if (settle) await tester.pumpAndSettle();
    }

    testWidgets('no sugiere un RIF aunque las ayudas demo estén activas', (
      tester,
    ) async {
      // El camino B es real de punta a punta: el RIF tiene que estar en SAREN.
      await _pump(
        tester,
        CompanyRifScreen(process: companyActivationProcess, onFound: (_) {}),
        demoHelpers: true,
      );

      expect(find.textContaining('Demo:'), findsNothing);
    });

    testWidgets('el RIF arranca vacio, solo con el ejemplo de fondo', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyRifScreen(process: companyActivationProcess, onFound: (_) {}),
      );

      const search = Key('company_rif_search');
      final field = tester.widget<DocumentNumberField>(
        find.byKey(const Key('company_rif_number')),
      );
      expect(field.controller.text, isEmpty);
      expect(field.hint, '123456789');
      expect(field.maxLength, 9);
      expect(field.types, ['J', 'G', 'V', 'E']);
      expect(_isEnabled(tester, search), isFalse);

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('company_rif_number')),
          matching: find.byType(EditableText),
        ),
        '${CompanyDemoSource.knownRifBody}'
        '${CompanyDemoSource.knownRifCheckDigit}',
      );
      await tester.pump();
      expect(_isEnabled(tester, search), isTrue);
    });

    testWidgets('el RIF inicial se escribe sin consultar hasta buscar', (
      tester,
    ) async {
      final saren = _StubSarenRepository(
        const Error(NotFoundFailure()),
      );
      await _pump(
        tester,
        CompanyRifScreen(
          process: companyActivationProcess,
          onFound: (_) {},
          initialRif: 'J500733780',
        ),
        saren: saren,
      );

      final field = tester.widget<DocumentNumberField>(
        find.byKey(const Key('company_rif_number')),
      );
      expect(field.controller.text, '500733780');
      expect(field.type, 'J');
      expect(saren.queries, isEmpty);

      final search = find.byKey(const Key('company_rif_search'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();
      expect(saren.queries, [('J', '500733780')]);
    });

    for (final rif in ['J-500733780', 'j500733780', 'J123', 'X500733780']) {
      testWidgets('un RIF inicial invalido ($rif) deja el campo vacio', (
        tester,
      ) async {
        await _pump(
          tester,
          CompanyRifScreen(
            process: companyActivationProcess,
            onFound: (_) {},
            initialRif: rif,
          ),
        );

        final field = tester.widget<DocumentNumberField>(
          find.byKey(const Key('company_rif_number')),
        );
        expect(field.controller.text, isEmpty);
        expect(field.type, 'J');
        expect(_isEnabled(tester, const Key('company_rif_search')), isFalse);
      });
    }

    testWidgets('consulta SAREN con la letra y los nueve digitos', (
      tester,
    ) async {
      final saren = _StubSarenRepository(
        Success(CompanyDemoSource.sarenRecord),
      );
      await _pump(
        tester,
        CompanyRifScreen(process: companyActivationProcess, onFound: (_) {}),
        saren: saren,
      );

      await tester.tap(find.text('J').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('G').last);
      await tester.pumpAndSettle();
      await search(tester, number: '200000031');
      await tester.pump(const Duration(seconds: 1));

      expect(saren.queries, [('G', '200000031')]);
    });

    testWidgets('un RIF desconocido muestra el error y no avanza', (
      tester,
    ) async {
      var found = false;
      await _pump(
        tester,
        CompanyRifScreen(
          process: companyActivationProcess,
          onFound: (_) => found = true,
        ),
      );

      await search(tester, number: '999999999');

      expect(
        find.text('RIF no encontrado en el SAREN'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Verifica el número o consulta si sus datos están pendientes de '
          'sincronización.',
        ),
        findsOneWidget,
      );
      expect(found, isFalse);
    });

    testWidgets('un RIF que SAREN rechaza se marca como no válido', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyRifScreen(process: companyActivationProcess, onFound: (_) {}),
        saren: _StubSarenRepository(
          const Error(ValidationFailure(message: 'El RIF debe ser un número.')),
        ),
      );

      await search(tester, number: '123456789');

      expect(find.text('RIF no válido'), findsOneWidget);
    });

    testWidgets('si SAREN no responde lo dice y deja reintentar', (
      tester,
    ) async {
      var found = false;
      await _pump(
        tester,
        CompanyRifScreen(
          process: companyActivationProcess,
          onFound: (_) => found = true,
        ),
        saren: _StubSarenRepository(
          const Error(
            ServerFailure(
              statusCode: 502,
              message: ApiSarenRepository.unavailableMessage,
            ),
          ),
        ),
      );

      await search(tester, number: '123456789');

      expect(find.text('No pudimos consultar el SAREN'), findsOneWidget);
      expect(find.text(ApiSarenRepository.unavailableMessage), findsOneWidget);
      expect(_isEnabled(tester, const Key('company_rif_search')), isTrue);
      expect(found, isFalse);
    });

    testWidgets('el RIF conocido carga la empresa de SAREN', (tester) async {
      SarenCompany? found;
      await _pump(
        tester,
        CompanyRifScreen(
          process: companyActivationProcess,
          onFound: (c) => found = c,
        ),
      );

      await search(
        tester,
        number:
            '${CompanyDemoSource.knownRifBody}'
            '${CompanyDemoSource.knownRifCheckDigit}',
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Empresa encontrada en el SAREN. Cargando sus datos…'),
        findsOneWidget,
      );
      // La pantalla deja ver la confirmación antes de avanzar.
      await tester.pump(const Duration(seconds: 1));
      expect(found, CompanyDemoSource.sarenRecord);

      // Al volver del panel se puede buscar de nuevo.
      await tester.pump();
      expect(
        find.text('Empresa encontrada en el SAREN. Cargando sus datos…'),
        findsNothing,
      );
      expect(_isEnabled(tester, const Key('company_rif_search')), isTrue);
    });
  });

  group('CompanyAccountCheckScreen', () {
    Future<void> pumpCheck(
      WidgetTester tester,
      CompanyAccountCheck check, {
      VoidCallback? onContinue,
    }) => _pump(
      tester,
      CompanyAccountCheckScreen(
        process: companyAccessProcess.at(3),
        check: check,
        rif: 'J-00000001-1',
        onContinue: onContinue ?? () {},
      ),
    );

    for (final (check, title, text, button) in const [
      (
        CompanyAccountCheck.signIn,
        'Inicia sesión con tu cuenta personal',
        'Para solicitar acceso, inicia sesión con tu cuenta de persona '
            'natural de SeniatApp.',
        'Iniciar sesión',
      ),
      (
        CompanyAccountCheck.activate,
        'Activa tu cuenta personal',
        'Primero completa la actualización de datos y la activación de tu '
            'cuenta de persona natural. Luego podrás solicitar acceso.',
        'Continuar con la activación',
      ),
      (
        CompanyAccountCheck.unknown,
        'Usuario no identificado',
        'La cédula ingresada no está registrada en SeniatApp. No se asignaron '
            'permisos de la empresa.',
        'Volver a identificación',
      ),
    ]) {
      testWidgets('caso $check', (tester) async {
        var tapped = false;
        await pumpCheck(tester, check, onContinue: () => tapped = true);

        expect(find.text(title), findsOneWidget);
        expect(find.text(text), findsOneWidget);
        expect(find.text('Modo limitado'), findsOneWidget);

        await tester.ensureVisible(find.text(button));
        await tester.tap(find.text(button));
        expect(tapped, isTrue);
      });
    }

    testWidgets('sin vinculo avisa que la cedula no esta vinculada', (
      tester,
    ) async {
      await pumpCheck(tester, CompanyAccountCheck.signIn);

      expect(
        find.text('Tu cédula no está vinculada a esta empresa'),
        findsOneWidget,
      );
    });

    testWidgets('el usuario no identificado no lleva ese titulo', (
      tester,
    ) async {
      await pumpCheck(tester, CompanyAccountCheck.unknown);

      expect(
        find.text('Tu cédula no está vinculada a esta empresa'),
        findsNothing,
      );
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyAccountCheckScreen(
          process: companyAccessProcess.at(3),
          check: CompanyAccountCheck.activate,
          rif: 'J-00000001-1',
          onContinue: () {},
        ),
      );
    });
  });

  group('CompanyCredentialsScreen', () {
    testWidgets('acceso cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (_, _) async => null,
        ),
      );
    });

    testWidgets('acceso empresarial usa los textos del prototipo', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (_, _) async => null,
        ),
      );

      expect(find.text('Acceso empresarial'), findsWidgets);
      expect(find.text('Paso 1 de 4'), findsOneWidget);
      expect(
        find.text(
          'Ingresa con el usuario y la clave de la empresa en el SENIAT.',
        ),
        findsOneWidget,
      );
      expect(find.text('Acceso transitorio'), findsOneWidget);
      expect(
        find.text(
          'Luego deberás indicar qué persona autorizada usa esta cuenta, '
          'para dejar trazabilidad.',
        ),
        findsOneWidget,
      );
      // Usuario y clave: sin RIF ni selector de letra.
      expect(find.text('Usuario de la empresa'), findsWidgets);
      expect(find.text('Clave de la empresa'), findsOneWidget);
      expect(find.text('Acceder'), findsOneWidget);
      expect(
        find.byKey(const Key('company_access_username')),
        findsOneWidget,
      );
      expect(
        tester.widget<AppTextField>(
          find.byKey(const Key('company_access_username')),
        ),
        isA<AppTextField>(),
      );
    });

    testWidgets('el usuario viaja sin espacios y con su caja, sin letra', (
      tester,
    ) async {
      final sent = <String>[];
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (username, _) async {
            sent.add(username);
            return null;
          },
        ),
      );
      await tester.enterText(
        _credentialInput(),
        ' Exicol01 ',
      );
      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        'clave',
      );
      await tester.pump();
      expect(_isEnabled(tester, const Key('company_access_submit')), isTrue);
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();
      expect(sent, ['Exicol01']);

      await tester.enterText(
        _credentialInput(),
        'exicol',
      );
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();
      expect(sent, ['Exicol01', 'exicol']);
    });

    testWidgets('clave vencida muestra solo la clave', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          fixedUsername: 'exicol',
          onSubmit: (_, _) async => null,
        ),
      );

      expect(find.text('Vuelve a ingresar la clave'), findsOneWidget);
      expect(find.byKey(const Key('company_access_username')), findsNothing);
    });

    testWidgets('envia usuario y clave tal como se escribieron', (
      tester,
    ) async {
      final sent = <(String, String)>[];
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (username, password) async {
            sent.add((username, password));
            return null;
          },
        ),
      );

      await tester.enterText(
        _credentialInput(),
        'exicol',
      );
      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        'User123*',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();

      expect(sent, [('exicol', 'User123*')]);
    });

    testWidgets('un rechazo muestra el mensaje y vacia la clave', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (_, _) async => 'Credenciales incorrectas.',
        ),
      );

      await tester.enterText(
        _credentialInput(),
        'exicol',
      );
      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        'mala',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Credenciales incorrectas.'), findsOneWidget);
      final password = tester.widget<AppTextField>(
        find.byKey(const Key('company_access_password')),
      );
      expect(password.controller?.text, isEmpty);
    });

    testWidgets('avisa antes de los campos que despues se pide la cedula', (
      tester,
    ) async {
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          onSubmit: (_, _) async => null,
        ),
      );

      final notice = tester.getTopLeft(find.text('Acceso transitorio'));
      final user = tester.getTopLeft(
        find.byKey(const Key('company_access_username')),
      );
      expect(notice.dy, lessThan(user.dy));
    });

    testWidgets('con el usuario fijo solo pide la clave', (tester) async {
      final sent = <(String, String)>[];
      await _pump(
        tester,
        CompanyCredentialsScreen(
          process: companyAccessProcess,
          fixedUsername: 'exicol',
          onSubmit: (username, password) async {
            sent.add((username, password));
            return null;
          },
        ),
      );

      expect(find.byKey(const Key('company_access_username')), findsNothing);
      expect(find.textContaining('exicol'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('company_access_password')),
        'otra',
      );
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const Key('company_access_submit')),
      );
      await tester.tap(find.byKey(const Key('company_access_submit')));
      await tester.pumpAndSettle();

      expect(sent, [('exicol', 'otra')]);
    });
  });

  group('CompanyOnboarding.companyAccessMessage', () {
    test('las credenciales incorrectas se muestran tal cual', () {
      expect(
        CompanyOnboarding.companyAccessMessage(
          const NotFoundFailure(message: 'Credenciales incorrectas.'),
        ),
        'Credenciales incorrectas.',
      );
    });

    test('la cuenta de un representante dice que use la de la empresa', () {
      expect(
        CompanyOnboarding.companyAccessMessage(
          const ValidationFailure(
            message: 'La cuenta no corresponde a una persona jurídica.',
          ),
        ),
        'Esta cuenta no es la de la empresa. Ingresa con el usuario y la clave '
        'propios de la empresa, no con los de un representante.',
      );
    });
  });

  group('CompanyActivationScreen', () {
    testWidgets('un fallo muestra el motivo y deja reintentar', (
      tester,
    ) async {
      var runs = 0;
      final outcomes = <ActivationOutcome>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyActivationScreen(
            run: () async {
              runs++;
              return runs == 1
                  ? const ActivationFailed(
                      ServerFailure(statusCode: 503, message: 'Caído.'),
                    )
                  : const ActivationDone(
                      CompanyActivation(companyRif: 'J1', linkedPersons: 1),
                    );
            },
            onOutcome: outcomes.add,
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Caído.'), findsOneWidget);
      expect(outcomes, isEmpty);

      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      await tester.pump();

      expect(runs, 2);
      expect(outcomes.single, isA<ActivationDone>());
    });
  });

  group('CompanyAccessStandingScreen', () {
    testWidgets('consulta el acceso con su espera', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyAccessStandingScreen(
            run: () => Completer<Result<CompanyStanding>>().future,
            onResolved: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Consultando tu acceso'), findsOneWidget);
      expect(
        find.text('Revisando tu vínculo con la empresa…'),
        findsOneWidget,
      );
    });

    testWidgets('un fallo muestra el motivo y Reintentar vuelve a consultar', (
      tester,
    ) async {
      var runs = 0;
      final resolved = <CompanyStanding>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyAccessStandingScreen(
            run: () async {
              runs++;
              return runs == 1
                  ? const Error(NetworkFailure(message: 'Sin conexión.'))
                  : const Success(
                      CompanyStanding(CompanyAccessStanding.linked),
                    );
            },
            onResolved: resolved.add,
          ),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('Sin conexión.'), findsOneWidget);
      expect(resolved, isEmpty);

      await tester.tap(find.byKey(const Key('company_access_standing_retry')));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(runs, 2);
      expect(resolved.single.standing, CompanyAccessStanding.linked);
    });
  });

  group('CompanyActivatedScreen', () {
    testWidgets('dice quien la activo y no inventa el expediente', (
      tester,
    ) async {
      var continued = 0;
      await _pump(
        tester,
        CompanyActivatedScreen(
          process: companyAccessProcess.completed,
          legalName: 'EXICOL',
          rif: 'J-31337166-1',
          activatedBy: 'PEDRO PÉREZ',
          activatedAt: DateTime(2026, 7, 28, 10, 5),
          onContinue: () => continued++,
        ),
      );

      expect(find.text('Completado'), findsOneWidget);
      expect(find.text('Empresa activada'), findsOneWidget);
      expect(
        find.text('EXICOL, ya puedes usar todos los servicios'),
        findsOneWidget,
      );
      expect(find.text('RIF activo'), findsOneWidget);
      expect(find.text('Activada por'), findsOneWidget);
      expect(find.text('PEDRO PÉREZ'), findsOneWidget);
      expect(find.text('28/07/2026, 10:05'), findsOneWidget);
      expect(find.textContaining('Expediente'), findsNothing);

      await tester.tap(find.text('Ir al inicio'));
      expect(continued, 1);
    });

    testWidgets('cabe a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyActivatedScreen(
          process: companyAccessProcess.completed,
          legalName: 'A' * 80,
          rif: 'J-31337166-1',
          activatedBy: 'MARITZABEL DEL VALLE REQUENA RODRIGUEZ',
          activatedAt: DateTime(2026, 7, 28, 10, 5),
          onContinue: () {},
        ),
      );
    });
  });

  group('el RIF de la empresa activada', () {
    testWidgets('no se parte a 320 px con texto al 160 %', (tester) async {
      await _pumpSmall(
        tester,
        CompanyActivatedScreen(
          process: companyAccessProcess.completed,
          legalName: 'EXICOL',
          rif: 'J-50073378-0',
          activatedBy: 'PEDRO PÉREZ',
          activatedAt: DateTime(2026, 7, 28, 10, 5),
          onContinue: () {},
        ),
      );

      // A 25,6 px una linea mide menos de 40: dos no caben ahi.
      expect(
        tester.getSize(find.text('J-50073378-0')).height,
        lessThan(40),
      );
    });
  });

  group('CompanyAlreadyRegisteredScreen', () {
    testWidgets('usa los textos del prototipo', (tester) async {
      var home = 0;
      var back = 0;
      await _pump(
        tester,
        CompanyAlreadyRegisteredScreen(
          rif: 'J-31337166-1',
          onGoHome: () => home++,
          onBack: () => back++,
        ),
      );

      expect(find.text('Esta cuenta ya está activa'), findsOneWidget);
      expect(
        find.text(
          'La empresa ya fue activada en SeniatApp. No necesitas activarla de '
          'nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.text('Empresa con RIF'), findsOneWidget);

      // La persona ya inicio sesion: no se le ofrece otro login.
      expect(find.text('Iniciar sesión'), findsNothing);
      await tester.tap(find.text('Ir al inicio'));
      await tester.tap(find.text('Volver'));
      expect(home, 1);
      expect(back, 1);
    });
  });

  group('las esperas de la empresa', () {
    testWidgets('vincular y activar tutea', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyActivationScreen(
            run: () => Completer<ActivationOutcome>().future,
            onOutcome: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Asociándote a la empresa y activándola ante el SENIAT…'),
        findsOneWidget,
      );
    });

    testWidgets('Reintentar vuelve a correr', (tester) async {
      var runs = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyActivationScreen(
            run: () async {
              runs++;
              return const ActivationFailed(
                ValidationFailure(message: 'No se pudo.'),
              );
            },
            onOutcome: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No se pudo.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('company_activation_retry')));
      await tester.pumpAndSettle();
      expect(runs, 2);
    });

    testWidgets('inscribir habla de usted', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: CompanyInscriptionScreen(
            run: () => Completer<InscriptionOutcome>().future,
            onOutcome: (_) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Inscribiendo la empresa…'), findsOneWidget);
      expect(
        find.text('Puede tardar hasta un minuto. No cierres la app.'),
        findsOneWidget,
      );
    });
  });
}
