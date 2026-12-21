// Vistas v3 del camino "ya tengo usuario" (`ACTUALIZA` de `procesos.tsx`). Lo
// que se navega entre pantallas va en `onboarding_order_test.dart`.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/achievement_list.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_success_screen.dart';
import 'package:seniat/features/onboarding/presentation/widgets/address_confirmed_card.dart';

import '../../../support/fake_address_catalogs.dart';
import '../../../support/load_app_fonts.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  double width = 400,
  double textScale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width, 900) * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(theme: AppTheme.light, home: screen),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

/// Domicilio completo con los codigos de [FakeAddressCatalogs].
const _registeredAddress = FiscalAddress(
  state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
  municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
  parish: CatalogOption(code: '10', label: 'EL VALLE'),
  city: CatalogOption(code: '001', label: 'CARACAS'),
  postalZone: CatalogOption(code: '1001', label: '1001'),
  sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
  sectorName: 'Los Jardines',
  roadType: CatalogOption(code: '01', label: 'CALLE'),
  roadName: '9 Corta',
  buildingType: CatalogOption(code: '04', label: 'CASA'),
  buildingName: 'Nro 278',
  premisesType: CatalogOption.premisesNotApplicable,
);

const _update = ProcessStep(
  name: 'Actualización de datos',
  step: 1,
  total: 7,
);

bool _isEnabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

void main() {
  setUpAll(loadAppFonts);

  group('resultado del SAIME', () {
    Widget failure(LivenessOutcome outcome, {VoidCallback? onBack}) =>
        LivenessFailureView(
          process: _update,
          outcome: outcome,
          forUpdate: true,
          onRetry: () {},
          onBack: onBack,
        );

    testWidgets('SAIME sin servicio: textos e "Intentar de nuevo"', (
      tester,
    ) async {
      await _pump(tester, failure(LivenessOutcome.unavailable, onBack: () {}));

      final outcome = tester.widget<OutcomeView>(find.byType(OutcomeView));
      expect(outcome.tone, OutcomeTone.pending);
      expect(find.text('Servicio del SAIME no disponible'), findsOneWidget);
      expect(
        find.text('No está disponible en este momento. Intenta más tarde.'),
        findsOneWidget,
      );
      expect(find.text('Intentar de nuevo'), findsOneWidget);
      expect(find.textContaining('asistida'), findsNothing);
      expect(find.text('Volver'), findsNothing);
    });

    testWidgets('sin coincidencia: "Reintentar" y "Volver"', (tester) async {
      var back = 0;
      await _pump(
        tester,
        failure(LivenessOutcome.failed, onBack: () => back++),
      );

      final outcome = tester.widget<OutcomeView>(find.byType(OutcomeView));
      expect(outcome.tone, OutcomeTone.error);
      expect(find.text('No hubo coincidencia'), findsOneWidget);
      expect(
        find.text(
          'La prueba de vida no pudo verificar tu identidad con el SAIME.',
        ),
        findsOneWidget,
      );
      expect(find.text('Reintentar'), findsOneWidget);
      expect(find.textContaining('asistida'), findsNothing);

      await tester.tap(find.text('Volver'));
      expect(back, 1);
    });

    testWidgets('el resultado no muestra "Paso 1 de 7"', (tester) async {
      await _pump(tester, failure(LivenessOutcome.failed));

      expect(find.textContaining('Paso'), findsNothing);
    });
  });

  group('contactos', () {
    TextEditingController field(WidgetTester tester) => tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(const Key('contact_input_field')),
            matching: find.byType(TextField),
          ),
        )
        .controller!;

    testWidgets('el correo del padrón arranca en el campo y "Enviar código" '
        'activo', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _update.at(2),
          channel: ContactChannel.email,
          initialValue: 'victor@ejemplo.test',
          onSubmit: (_) async => null,
        ),
      );

      expect(field(tester).text, 'victor@ejemplo.test');
      expect(
        _isEnabled(tester, const Key('contact_send_code_button')),
        isTrue,
      );
    });

    testWidgets('el teléfono del padrón arranca enmascarado', (tester) async {
      String? sent;
      await _pump(
        tester,
        ContactInputScreen(
          process: _update.at(3),
          channel: ContactChannel.phone,
          initialValue: '0414-1234567',
          onSubmit: (value) async {
            sent = value;
            return null;
          },
        ),
      );

      expect(field(tester).text, '0414 123 4567');

      await tester.tap(find.byKey(const Key('contact_send_code_button')));
      await tester.pump();
      expect(sent, '04141234567');
    });

    testWidgets('sin dato en el padrón queda el placeholder', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _update.at(3),
          channel: ContactChannel.phone,
          initialValue: '',
          onSubmit: (_) async => null,
        ),
      );

      expect(field(tester).text, isEmpty);
      expect(find.text('Ej. 0414 123 4567'), findsOneWidget);
    });
  });

  group('domicilio', () {
    Widget form({
      required Future<String?> Function(FiscalAddress) onConfirm,
      VoidCallback? onConfirmed,
    }) => AddressFormScreen(
      process: _update.at(6),
      address: _registeredAddress,
      catalogs: FakeAddressCatalogs(),
      onReview: (_) {},
      onConfirm: onConfirm,
      onConfirmed: onConfirmed,
    );

    Future<void> confirm(WidgetTester tester) async {
      await tester.ensureVisible(
        find.byKey(const Key('address_form_review')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('address_form_review')));
    }

    testWidgets('confirma en el lugar: sello, y a los 1,8 s sigue', (
      tester,
    ) async {
      var confirmed = 0;
      await _pump(
        tester,
        form(onConfirm: (_) async => null, onConfirmed: () => confirmed++),
      );

      await confirm(tester);
      await tester.pump();

      expect(find.byType(AddressConfirmedCard), findsOneWidget);
      expect(confirmed, 0);
      await tester.pump(AddressFormScreen.confirmedFor);
      expect(confirmed, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('mientras se guarda, el botón carga y no se envía dos veces', (
      tester,
    ) async {
      final pending = Completer<String?>();
      var sent = 0;
      await _pump(
        tester,
        form(
          onConfirm: (_) {
            sent++;
            return pending.future;
          },
        ),
      );

      await confirm(tester);
      await tester.pump();

      expect(_isEnabled(tester, const Key('address_form_review')), isFalse);
      await tester.tap(
        find.byKey(const Key('address_form_review')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(sent, 1);

      pending.complete('Sin conexión');
      await tester.pumpAndSettle();
    });

    testWidgets('si el PUT falla: error, sin sello, y reintentar funciona', (
      tester,
    ) async {
      var confirmed = 0;
      var attempts = 0;
      await _pump(
        tester,
        form(
          onConfirm: (_) async => ++attempts == 1 ? 'Sin conexión' : null,
          onConfirmed: () => confirmed++,
        ),
      );

      await confirm(tester);
      await tester.pump();

      expect(find.byKey(const Key('address_form_error')), findsOneWidget);
      expect(find.text('Sin conexión'), findsOneWidget);
      // Junto al boton: en un formulario de 14 campos, arriba no se veria.
      expect(
        tester.getRect(find.byKey(const Key('address_form_error'))).bottom,
        lessThanOrEqualTo(
          tester.getRect(find.byKey(const Key('address_form_review'))).top,
        ),
      );
      expect(
        tester.getRect(find.byKey(const Key('address_form_error'))).top,
        greaterThan(
          tester.getRect(find.byKey(const Key('address_field_reference'))).top,
        ),
      );
      expect(find.byType(AddressConfirmedCard), findsNothing);
      await tester.pump(AddressFormScreen.confirmedFor);
      expect(confirmed, 0);

      await confirm(tester);
      await tester.pump();

      expect(find.byKey(const Key('address_form_error')), findsNothing);
      expect(find.byType(AddressConfirmedCard), findsOneWidget);
      await tester.pump(AddressFormScreen.confirmedFor);
      expect(confirmed, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('si no se puede escribir, la salida reemplaza a "Continuar"', (
      tester,
    ) async {
      // La ventana de 48 h: quien la recibe le pasa la salida a la pantalla.
      const message =
          'Ya actualizó sus datos recientemente. Podrá modificarlos '
          'nuevamente a partir del 13/11/2026 a las 10:15 a. m.';
      VoidCallback? onExit;
      var exits = 0;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => AddressFormScreen(
            process: _update.at(6),
            address: _registeredAddress,
            catalogs: FakeAddressCatalogs(),
            onReview: (_) {},
            onConfirm: (_) async {
              setState(() => onExit = () => exits++);
              return message;
            },
            onExit: onExit,
          ),
        ),
      );

      await confirm(tester);
      await tester.pump();

      expect(find.text(message), findsOneWidget);
      expect(find.byKey(const Key('address_form_review')), findsNothing);
      final exit = find.byKey(const Key('address_form_exit'));
      expect(
        find.descendant(
          of: exit,
          matching: find.text('Ir al inicio de sesión'),
        ),
        findsOneWidget,
      );
      // Debajo del error, como estaba "Continuar".
      expect(
        tester.getRect(find.byKey(const Key('address_form_error'))).bottom,
        lessThanOrEqualTo(tester.getRect(exit).top),
      );

      await tester.ensureVisible(exit);
      await tester.pumpAndSettle();
      await tester.tap(exit);
      expect(exits, 1);
    });
  });

  group('confirmación', () {
    const data = OnboardingData(
      situation: AccountSituation.existingUser,
      identity: OnboardingDemoSource.identity,
    );

    Widget success(OnboardingData data, {VoidCallback? onGoHome}) =>
        OnboardingSuccessScreen(
          process: _update.completed,
          data: data,
          onGoHome: onGoHome ?? () {},
        );

    testWidgets('confirmación: textos, usuario, logros e "Ir al inicio"', (
      tester,
    ) async {
      var home = 0;
      await _pump(tester, success(data, onGoHome: () => home++));
      const identity = OnboardingDemoSource.identity;

      expect(find.text('Completado'), findsOneWidget);
      // Ya no hay variante "actualizada": quien tenia cuenta cierra en la
      // reactivacion, y esta pantalla es la de "Soy nuevo".
      expect(find.text('Tu cuenta está lista'), findsOneWidget);
      // Solo el primer nombre, como en el diseno.
      expect(
        find.text(
          '${identity.fullName.split(' ').first}, ya puedes usar todos los '
          'servicios',
        ),
        findsOneWidget,
      );
      expect(find.text('Usuario para ingresar'), findsOneWidget);
      expect(find.text(identity.username), findsOneWidget);
      expect(
        tester.widget<AchievementList>(find.byType(AchievementList)).items,
        const [
          'Identidad validada',
          'Contactos verificados',
          'Expediente actualizado',
          'Domicilio confirmado',
          'Seguridad configurada',
        ],
      );

      await tester.tap(find.text('Ir al inicio'));
      expect(home, 1);
    });

    testWidgets('el atrás no sale de la confirmación', (tester) async {
      await _pump(tester, success(data));

      expect(
        find.byWidgetPredicate((w) => w is PopScope && !w.canPop),
        findsOneWidget,
      );
    });

    testWidgets('320 px al 160 %: sin desbordes', (tester) async {
      await _pump(tester, success(data), width: 320, textScale: 1.6);

      expect(tester.takeException(), isNull);
    });
  });

  group('confirmación desde una empresa', () {
    testWidgets('quien solicita ve su propia accion', (tester) async {
      await _pump(
        tester,
        OnboardingSuccessScreen(
          process: const ProcessStep(
            name: 'Actualización de datos',
            step: 8,
            total: 7,
          ),
          data: const OnboardingData(situation: AccountSituation.existingUser),
          actionLabel: 'Solicitar acceso a la empresa',
          onGoHome: () {},
        ),
      );

      expect(find.text('Solicitar acceso a la empresa'), findsOneWidget);
      expect(find.text('Ir al inicio'), findsNothing);
    });
  });

  group('login', () {
    Widget login({
      Future<void> Function(OnboardingCredentials)? onSubmit,
      VoidCallback? onNeedHelp,
      Future<String?> Function()? onRecoverAccess,
      bool credentialsRejected = false,
      SignInLock? signInLock,
      String? errorMessage,
      bool showCaptcha = true,
      bool Function()? attemptStopped,
    }) => OnboardingLoginScreen(
      onSubmit: onSubmit ?? (_) async {},
      attemptStopped: attemptStopped,
      onBack: () {},
      onNeedHelp: onNeedHelp,
      onRecoverAccess: onRecoverAccess ?? () async => null,
      credentialsRejected: credentialsRejected,
      signInLock: signInLock,
      errorMessage: errorMessage,
      showCaptcha: showCaptcha,
      captchaBuilder:
          ({
            required controller,
            required focusNode,
            required enabled,
            required onChanged,
            required onSubmitted,
            errorText,
          }) => TextField(
            key: const Key('login_captcha_field'),
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
          ),
    );

    Future<void> fill(
      WidgetTester tester, {
      String user = 'msalas1985',
    }) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_login_user')),
          matching: find.byType(TextField),
        ),
        user,
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('onboarding_login_password')),
          matching: find.byType(TextField),
        ),
        'Clave123*',
      );
      final captcha = find.byKey(const Key('login_captcha_field'));
      if (captcha.evaluate().isNotEmpty) {
        await tester.enterText(captcha, 'ABC123');
      }
      await tester.pump();
    }

    testWidgets('quien opera la empresa: el paso y el error del usuario en '
        'su campo (PRO-12)', (tester) async {
      const message =
          'El usuario no corresponde a la cuenta personal de la cédula '
          'V-12345678.';
      await _pump(
        tester,
        OnboardingLoginScreen(
          process: const ProcessStep(
            name: 'Acceso empresarial',
            step: 3,
            total: 4,
          ),
          companyTexts: const OnboardingCompanyLoginTexts(
            title: 'Usa tu cuenta de persona natural',
            subtitle: 'Ingresa tu usuario personal y tu clave.',
            button: 'Iniciar sesión',
            userLabel: 'Usuario personal',
          ),
          onSubmit: (_) async {},
          onBack: () {},
          onRecoverAccess: () async => null,
          userErrorMessage: message,
          captchaBuilder: ({
            required controller,
            required focusNode,
            required enabled,
            required onChanged,
            required onSubmitted,
            errorText,
          }) => TextField(controller: controller),
        ),
      );

      expect(find.text('Paso 3 de 4'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('onboarding_login_user')),
          matching: find.text(message),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('onboarding_login_error')), findsNothing);
    });

    testWidgets('título, subtítulo, usuario, clave, captcha y enlaces', (
      tester,
    ) async {
      await _pump(tester, login(onNeedHelp: () {}));

      expect(find.text('Persona natural, usuario existente'), findsOneWidget);
      expect(find.text('Ingresa con tu cuenta SENIAT'), findsOneWidget);
      expect(
        find.text('Usa tu usuario y tu clave de siempre.'),
        findsOneWidget,
      );
      expect(find.text('Usuario'), findsOneWidget);
      expect(find.text('Clave'), findsOneWidget);
      expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
      expect(find.text('Tu clave'), findsOneWidget);
      expect(find.text('Recordar sesión'), findsOneWidget);
      expect(find.text('Recuperar acceso'), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsOneWidget);
    });

    testWidgets('"Iniciar sesión" espera usuario, clave y captcha', (
      tester,
    ) async {
      await _pump(tester, login());
      const submit = Key('onboarding_login_submit');

      expect(_isEnabled(tester, submit), isFalse);
      await fill(tester);
      expect(_isEnabled(tester, submit), isTrue);
    });

    testWidgets('sin el aviso no hay captcha: bastan usuario y clave', (
      tester,
    ) async {
      OnboardingCredentials? sent;
      await _pump(
        tester,
        login(showCaptcha: false, onSubmit: (c) async => sent = c),
      );
      const submit = Key('onboarding_login_submit');

      expect(find.byKey(const Key('login_captcha_field')), findsNothing);
      await fill(tester);
      expect(_isEnabled(tester, submit), isTrue);

      await tester.tap(find.byKey(submit));
      await tester.pump();
      expect(sent?.captchaCode, isEmpty);
    });

    testWidgets('al pedirlo el backend, el captcha aparece con el foco y el '
        'botón lo espera', (tester) async {
      await _pump(tester, login(showCaptcha: false));
      await fill(tester);
      const submit = Key('onboarding_login_submit');

      await _pump(tester, login());

      final captcha = find.byKey(const Key('login_captcha_field'));
      expect(captcha, findsOneWidget);
      expect(
        tester.widget<TextField>(captcha).focusNode?.hasFocus,
        isTrue,
      );
      expect(_isEnabled(tester, submit), isFalse);
      await tester.enterText(captcha, 'ABC123');
      await tester.pump();
      expect(_isEnabled(tester, submit), isTrue);
    });

    testWidgets('el usuario viaja sin espacios y con su caja', (
      tester,
    ) async {
      OnboardingCredentials? sent;
      await _pump(tester, login(onSubmit: (c) async => sent = c));

      await fill(tester, user: ' vGonzalez12 ');
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pump();

      expect(sent?.username, 'vGonzalez12');
    });

    testWidgets('un doble toque mientras se revisa el entorno envia una sola '
        'vez', (tester) async {
      final gate = Completer<void>();
      var sends = 0;
      await _pump(
        tester,
        login(
          onSubmit: (_) async {
            sends++;
            await gate.future;
          },
        ),
      );

      await fill(tester);
      final submit = find.byKey(const Key('onboarding_login_submit'));
      await tester.tap(submit);
      await tester.pump();
      expect(_isEnabled(tester, const Key('onboarding_login_submit')), isFalse);
      await tester.tap(submit, warnIfMissed: false);
      await tester.pump();

      expect(sends, 1);

      // Al volver, la marca se libera: con el captcha otra vez escrito se
      // puede enviar de nuevo.
      gate.complete();
      await tester.pump();
      await fill(tester);
      expect(_isEnabled(tester, const Key('onboarding_login_submit')), isTrue);
    });

    testWidgets('si el entorno freno el intento, el captcha se conserva', (
      tester,
    ) async {
      await _pump(tester, login(attemptStopped: () => true));

      await fill(tester);
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pump();

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('login_captcha_field')))
            .controller!
            .text,
        'ABC123',
      );
    });

    testWidgets('si el intento corrio, el captcha se limpia', (tester) async {
      await _pump(tester, login(attemptStopped: () => false));

      await fill(tester);
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pump();

      expect(
        tester
            .widget<TextField>(find.byKey(const Key('login_captcha_field')))
            .controller!
            .text,
        isEmpty,
      );
    });

    testWidgets('un rechazo dice "Usuario o clave incorrectos"', (
      tester,
    ) async {
      await _pump(tester, login());
      await _pump(
        tester,
        login(credentialsRejected: true, errorMessage: 'Bad credentials'),
      );

      expect(find.text('Usuario o clave incorrectos'), findsOneWidget);
      expect(
        find.text('Verifica tus datos e intenta de nuevo.'),
        findsOneWidget,
      );
      expect(find.text('Bad credentials'), findsNothing);
    });

    testWidgets('muchos rechazos no inventan un bloqueo', (tester) async {
      await _pump(tester, login());
      for (var i = 0; i < 6; i++) {
        await _pump(
          tester,
          login(credentialsRejected: true, errorMessage: 'Bad credentials'),
        );
        await _pump(tester, login());
      }

      expect(find.text('Cuenta bloqueada temporalmente'), findsNothing);
      expect(find.byKey(const Key('sign_in_lock_banner')), findsNothing);
    });

    group('bloqueo temporal (423)', () {
      SignInLock lockFor(String username) => SignInLock(
        username: username,
        until: DateTime.now().add(const Duration(minutes: 5)),
      );

      bool submitEnabled(WidgetTester tester) =>
          tester
              .widget<AppButton>(
                find.byKey(const Key('onboarding_login_submit')),
              )
              .onPressed !=
          null;

      testWidgets('el del usuario escrito muestra el aviso y deshabilita el '
          'envío', (tester) async {
        await _pump(tester, login());
        await fill(tester);
        expect(submitEnabled(tester), isTrue);

        await _pump(
          tester,
          login(signInLock: lockFor('msalas1985')),
          settle: false,
        );
        await tester.pump();

        expect(find.byKey(const Key('sign_in_lock_banner')), findsOneWidget);
        expect(find.text('Cuenta bloqueada temporalmente'), findsOneWidget);
        expect(
          find.textContaining('Contacta al SENIAT o recupera tu acceso'),
          findsNothing,
        );
        expect(submitEnabled(tester), isFalse);
      });

      testWidgets('otro usuario escrito no queda bloqueado', (tester) async {
        await _pump(tester, login());
        await fill(tester);

        await _pump(
          tester,
          login(signInLock: lockFor('MSALAS1985')),
          settle: false,
        );
        await tester.pump();

        expect(find.byKey(const Key('sign_in_lock_banner')), findsNothing);
        expect(submitEnabled(tester), isTrue);
      });
    });

    testWidgets('otro fallo muestra su propio mensaje', (tester) async {
      await _pump(tester, login(errorMessage: 'Sin conexión'));

      expect(find.text('Sin conexión'), findsOneWidget);
      expect(find.text('Usuario o clave incorrectos'), findsNothing);
    });

    testWidgets('"¿Necesitas ayuda para ingresar?" abre el Centro de ayuda', (
      tester,
    ) async {
      var opened = 0;
      await _pump(tester, login(onNeedHelp: () => opened++));

      expect(find.text('¿Necesitas ayuda para ingresar?'), findsOneWidget);
      await tester.ensureVisible(find.text('Centro de ayuda'));
      await tester.tap(find.text('Centro de ayuda'));

      expect(opened, 1);
    });

    testWidgets('320 px al 160 %: sin desbordes', (tester) async {
      await _pump(
        tester,
        login(onNeedHelp: () {}),
        width: 320,
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
