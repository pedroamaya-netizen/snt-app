import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/presentation/screens/recover_data_done_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recover_data_intro_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_channel_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_identify_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_new_password_screen.dart';
import 'package:seniat/features/recovery/presentation/widgets/recovery_exit_dialog.dart';

import '../../../support/tiny_png.dart';

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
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
}

bool _enabled(WidgetTester tester, String key) {
  final button = tester.widget<AppButton>(find.byKey(Key(key)));
  return button.onPressed != null && !button.isLoading;
}

void main() {
  _v3Tests();
  _honestStepsTests();

  group('RecoveryIdentifyScreen', () {
    Finder usernameInput() => find.descendant(
      of: find.byKey(const Key('recovery_username')),
      matching: find.byType(EditableText),
    );

    Future<void> fill(
      WidgetTester tester, {
      String user = ' msalas1985 ',
    }) async {
      await tester.enterText(usernameInput(), user);
      await tester.enterText(
        find.descendant(
          of: find.byType(CaptchaField),
          matching: find.byType(EditableText),
        ),
        'gre6n8',
      );
      await tester.pump();
    }

    testWidgets('without the gate there is no captcha and the username is '
        'enough', (tester) async {
      final calls = <(String, String)>[];
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          title: 'Recuperación de acceso',
          onSubmit: (username, code) async {
            calls.add((username, code));
            return null;
          },
        ),
      );

      expect(find.byType(CaptchaField), findsNothing);
      await tester.enterText(usernameInput(), 'msalas1985');
      await tester.pump();
      expect(_enabled(tester, 'recovery_search_button'), isTrue);

      final search = find.byKey(const Key('recovery_search_button'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();

      expect(calls, [('msalas1985', '')]);
    });

    testWidgets('when the backend asks for it, the captcha shows up focused '
        'and is required', (tester) async {
      Widget screen({required bool showCaptcha}) => RecoveryIdentifyScreen(
        title: 'Recuperación de acceso',
        showCaptcha: showCaptcha,
        onSubmit: (_, _) async => null,
      );
      await _pump(tester, screen(showCaptcha: false));
      await tester.enterText(usernameInput(), 'msalas1985');
      await tester.pump();

      await _pump(tester, screen(showCaptcha: true));

      final captcha = find.descendant(
        of: find.byType(CaptchaField),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(captcha).focusNode.hasFocus, isTrue);
      expect(_enabled(tester, 'recovery_search_button'), isFalse);
      await tester.enterText(captcha, 'gre6n8');
      await tester.pump();
      expect(_enabled(tester, 'recovery_search_button'), isTrue);
    });

    testWidgets('identify submits the trimmed username once', (tester) async {
      final pending = Completer<String?>();
      final calls = <(String, String)>[];
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Recuperación de acceso',
          onSubmit: (username, code) {
            calls.add((username, code));
            return pending.future;
          },
        ),
      );

      await fill(tester);
      final search = find.byKey(const Key('recovery_search_button'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pump();
      await tester.tap(search);
      await tester.pump();

      expect(calls, [('msalas1985', 'GRE6N8')]);
      pending.complete(null);
      await tester.pumpAndSettle();
    });

    testWidgets('identify shows the returned message', (tester) async {
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Recuperación de acceso',
          onSubmit: (_, _) async => 'Usuario no encontrado.',
        ),
      );

      await fill(tester);
      final search = find.byKey(const Key('recovery_search_button'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();

      expect(find.text('Usuario no encontrado.'), findsOneWidget);
    });

    testWidgets('a locked username only asks for the captcha', (tester) async {
      final calls = <(String, String)>[];
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Cambiar contraseña',
          lockedUsername: 'msalas1985',
          onSubmit: (username, code) async {
            calls.add((username, code));
            return null;
          },
        ),
      );

      final field = find.descendant(
        of: find.byKey(const Key('recovery_username')),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).controller!.text, 'msalas1985');
      expect(tester.widget<TextField>(field).enabled, isFalse);
      expect(_enabled(tester, 'recovery_search_button'), isFalse);
      expect(
        find.text('Escribe el código de verificación para continuar.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.descendant(
          of: find.byType(CaptchaField),
          matching: find.byType(EditableText),
        ),
        'gre6n8',
      );
      await tester.pump();
      final search = find.byKey(const Key('recovery_search_button'));
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();

      expect(calls, [('msalas1985', 'GRE6N8')]);
    });

    group('with the username', () {
      Future<void> pumpUser(
        WidgetTester tester, {
        VoidCallback? onRecoverData,
      }) => _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Recuperación de acceso',
          onRecoverData: onRecoverData,
          onSubmit: (_, _) async => null,
        ),
      );

      testWidgets('shows the design texts, without the RIF', (tester) async {
        await pumpUser(tester, onRecoverData: () {});

        expect(find.text('Identificación'), findsOneWidget);
        expect(
          find.text(
            'Ingresa tu usuario del SENIAT. Te enviaremos un código para '
            'crear una clave nueva.',
          ),
          findsOneWidget,
        );
        expect(find.text('Usuario'), findsOneWidget);
        expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
        expect(find.text('¿No recuerdas tu usuario?'), findsOneWidget);
        expect(find.text('Recuperar mis datos'), findsOneWidget);
        expect(find.textContaining('RIF'), findsNothing);
      });

      testWidgets('a blank username does not enable the search', (
        tester,
      ) async {
        await pumpUser(tester);
        await fill(tester, user: '   ');
        expect(_enabled(tester, 'recovery_search_button'), isFalse);

        await fill(tester, user: 'x');
        expect(_enabled(tester, 'recovery_search_button'), isTrue);
      });

      testWidgets('the data recovery link opens it', (tester) async {
        var opened = 0;
        await pumpUser(tester, onRecoverData: () => opened++);

        final link = find.byKey(const Key('recovery_recover_data'));
        await tester.ensureVisible(link);
        await tester.tap(link);

        expect(opened, 1);
      });

      testWidgets('without a callback there is no link', (tester) async {
        await pumpUser(tester);

        expect(find.byKey(const Key('recovery_recover_data')), findsNothing);
      });
    });

    testWidgets('the company asks for its username', (tester) async {
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Recupera la clave de la empresa',
          heading: 'Recupera la clave de la empresa',
          usernameLabel: 'Usuario de la empresa',
          onSubmit: (_, _) async => null,
        ),
      );

      expect(find.text('Usuario de la empresa'), findsWidgets);
    });

    testWidgets('search waits for every field', (tester) async {
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Recuperación de acceso',
          onSubmit: (_, _) async => null,
        ),
      );

      expect(_enabled(tester, 'recovery_search_button'), isFalse);
      await fill(tester);
      expect(_enabled(tester, 'recovery_search_button'), isTrue);
    });
  });

  group('RecoveryChannelScreen', () {
    testWidgets('channel sends once', (tester) async {
      final pending = Completer<String?>();
      final calls = <RecoveryChannel>[];
      await _pump(
        tester,
        RecoveryChannelScreen(
          onSubmit: (channel) {
            calls.add(channel);
            return pending.future;
          },
        ),
      );

      expect(_enabled(tester, 'recovery_send_code'), isFalse);
      await tester.tap(find.byKey(const Key('recovery_channel_sms')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recovery_send_code')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recovery_send_code')));
      await tester.pump();

      expect(calls, [RecoveryChannel.sms]);
      pending.complete('No hay un medio de contacto registrado.');
      await tester.pumpAndSettle();
      expect(
        find.text('No hay un medio de contacto registrado.'),
        findsOneWidget,
      );
    });
    testWidgets('channel with one destination disables the other', (
      tester,
    ) async {
      final calls = <RecoveryChannel>[];
      await _pump(
        tester,
        RecoveryChannelScreen(
          destinations: (email: 'val********@correo.com', phone: null),
          onSubmit: (channel) async {
            calls.add(channel);
            return null;
          },
        ),
      );

      expect(find.text('val********@correo.com'), findsOneWidget);
      expect(find.text('No tienes un celular registrado.'), findsOneWidget);
      // Con un solo destino, viene elegido.
      expect(_enabled(tester, 'recovery_send_code'), isTrue);

      await tester.tap(find.byKey(const Key('recovery_channel_sms')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recovery_send_code')));
      await tester.pump();

      expect(calls, [RecoveryChannel.email]);
    });

    testWidgets('channel sends once on a double tap with destinations', (
      tester,
    ) async {
      final pending = Completer<String?>();
      final calls = <RecoveryChannel>[];
      await _pump(
        tester,
        RecoveryChannelScreen(
          destinations: (email: 'val********@correo.com', phone: '0414*****67'),
          onSubmit: (channel) {
            calls.add(channel);
            return pending.future;
          },
        ),
      );

      expect(find.text('0414*****67'), findsOneWidget);
      // Con los dos, hay que elegir.
      expect(_enabled(tester, 'recovery_send_code'), isFalse);
      await tester.tap(find.byKey(const Key('recovery_channel_sms')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recovery_send_code')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('recovery_send_code')));
      await tester.pump();

      expect(calls, [RecoveryChannel.sms]);
      pending.complete(null);
      await tester.pumpAndSettle();
    });
  });

  group('RecoveryNewPasswordScreen', () {
    Finder field(String key) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(EditableText),
    );

    Future<void> type(
      WidgetTester tester,
      String password,
      String confirmation,
    ) async {
      await tester.enterText(field('recovery_new_password'), password);
      await tester.enterText(field('recovery_confirm_password'), confirmation);
      await tester.pump();
    }

    testWidgets('new password enables accept only with the rules and a match', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (_) async => null,
        ),
      );

      await type(tester, 'Abc_123', 'Abc_123');
      expect(_enabled(tester, 'recovery_password_submit'), isFalse);
      await type(tester, 'abcdefgh', 'abcdefgh');
      expect(_enabled(tester, 'recovery_password_submit'), isFalse);
      await type(tester, 'Abc_1234', 'Abc_1235');
      expect(_enabled(tester, 'recovery_password_submit'), isFalse);
      expect(find.text('Las dos claves coinciden'), findsOneWidget);
      await type(tester, 'Abc_1234', 'Abc_1234');
      expect(_enabled(tester, 'recovery_password_submit'), isTrue);
    });

    testWidgets('the rules list has no heading, like the v3 kit', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (_) async => null,
        ),
      );

      expect(find.text('Reglas de seguridad'), findsNothing);
      expect(find.text('Tu clave debe cumplir:'), findsNothing);
    });

    testWidgets('new password shows the returned error', (tester) async {
      String? sent;
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (password) async {
            sent = password;
            return 'La clave nueva no puede ser igual a la actual.';
          },
        ),
      );

      await type(tester, 'Abc_1234', 'Abc_1234');
      final submit = find.byKey(const Key('recovery_password_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(sent, 'Abc_1234');
      expect(
        find.text('La clave nueva no puede ser igual a la actual.'),
        findsOneWidget,
      );
    });

    testWidgets('shows the usual username and confirms with Continuar', (
      tester,
    ) async {
      var saved = 0;
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          username: 'msalas1985',
          title: 'Crea tu clave nueva',
          passwordLabel: 'Clave',
          actionLabel: 'Guardar clave',
          onSubmit: (_) async => null,
          onSaved: () => saved++,
        ),
      );

      expect(find.text('Tu usuario'), findsOneWidget);
      expect(find.text('msalas1985'), findsOneWidget);
      expect(find.text('Es el mismo de siempre.'), findsOneWidget);
      await type(tester, 'Abc_1234', 'Abc_1234');
      final submit = find.byKey(const Key('recovery_password_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(
        find.text('Una sola clave para la app y la web'),
        findsOneWidget,
      );
      expect(find.text('SeniatApp'), findsOneWidget);
      expect(find.text('Portal web'), findsOneWidget);
      expect(
        find.byKey(const Key('password_ready_username')),
        findsOneWidget,
      );
      expect(
        find.text(
          'Desde ahora entras con esta clave en la app y en el portal web.',
        ),
        findsOneWidget,
      );
      // No avanza sola.
      await tester.pump(const Duration(seconds: 5));
      expect(saved, 0);
      await tester.tap(find.byKey(const Key('recovery_password_continue')));
      expect(saved, 1);
    });

    testWidgets('without a known username nothing stands in for it', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (_) async => null,
          onSaved: () {},
        ),
      );

      expect(find.byKey(const Key('recovery_username_card')), findsNothing);
      await type(tester, 'Abc_1234', 'Abc_1234');
      final submit = find.byKey(const Key('recovery_password_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('password_ready_username')), findsNothing);
    });

    testWidgets('strong rules reject a weak password', (tester) async {
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (_) async => null,
        ),
      );

      await type(tester, 'abc12345', 'abc12345');
      expect(_enabled(tester, 'recovery_password_submit'), isFalse);
      await type(tester, 'Abc_1234', 'Abc_1234');
      expect(_enabled(tester, 'recovery_password_submit'), isTrue);
      expect(find.text('Entre 8 y 16 caracteres'), findsOneWidget);
    });

    testWidgets('strong new password fits 320 px at 160 %', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          onSubmit: (_) async => null,
        ),
        textScale: 1.6,
      );

      final submit = find.byKey(const Key('recovery_password_submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('confirmRecoveryExit', () {
    Future<List<bool>> choose(WidgetTester tester, String key) async {
      final results = <bool>[];
      await _pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => results.add(
                await confirmRecoveryExit(context),
              ),
              child: const Text('Volver'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('¿Salir de la recuperación?'), findsOneWidget);
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('exit dialog returns cancel', (tester) async {
      expect(await choose(tester, 'recovery_exit_cancel'), [false]);
    });

    testWidgets('exit dialog returns leave', (tester) async {
      expect(await choose(tester, 'recovery_exit_confirm'), [true]);
    });
  });
}

void _v3Tests() {
  const passwordFlow = ProcessStep(
    name: 'Olvidé mi contraseña',
    step: 1,
    total: 4,
  );

  group('Rediseño v3', () {
    testWidgets('identificar: "Paso 1 de 4", usuario y captcha', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoveryIdentifyScreen(
          showCaptcha: true,
          title: 'Olvidé mi contraseña',
          process: passwordFlow,
          onSubmit: (_, _) async => null,
        ),
      );

      expect(find.text('Paso 1 de 4'), findsOneWidget);
      expect(find.text('Identificación'), findsOneWidget);
      expect(find.byKey(const Key('recovery_username')), findsOneWidget);
      expect(find.byType(CaptchaField), findsOneWidget);
    });

    testWidgets('la clave nueva no pide captcha y muestra las reglas', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoveryNewPasswordScreen(
          process: const ProcessStep(
            name: 'Olvidé mi contraseña',
            step: 4,
            total: 4,
          ),
          onSubmit: (_) async => null,
        ),
      );

      expect(find.text('Paso 4 de 4'), findsOneWidget);
      expect(find.text('Crea tu nueva clave'), findsOneWidget);
      expect(find.byType(CaptchaField), findsNothing);
      expect(find.text('Aceptar'), findsOneWidget);
    });

    testWidgets('el atras del sistema en el canal llama a onBack', (
      tester,
    ) async {
      var backs = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: Text('anterior')),
            routes: {
              '/canal': (_) => RecoveryChannelScreen(
                process: const ProcessStep(
                  name: 'Olvidé mi contraseña',
                  step: 2,
                  total: 4,
                ),
                onBack: () => backs++,
                onSubmit: (_) async => null,
              ),
            },
          ),
        ),
      );
      tester.state<NavigatorState>(find.byType(Navigator)).pushNamed('/canal');
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(backs, 1);
      expect(find.text('¿Dónde recibo el código?'), findsOneWidget);
    });
  });
}

/// La intro y el final solo nombran los pasos que el recorrido hace de
/// verdad (2026-11-21): Recuperar mis datos no pide el domicilio, y el
/// onboarding pendiente no pide clave.
void _honestStepsTests() {
  const process = ProcessStep(name: 'Recuperar mis datos', step: 1, total: 5);
  const person = RecoveredPerson(
    fullName: 'MARIANA SALAS',
    rif: 'V123456783',
    email: 'm***@correo.com',
    phone: '0414***4567',
    username: 'msalas1985',
  );

  group('pasos que el recorrido hace de verdad', () {
    testWidgets('Recuperar mis datos no anuncia el domicilio', (tester) async {
      await _pump(
        tester,
        RecoverDataIntroScreen(process: process, onStart: () {}),
      );

      expect(find.text('Domicilio fiscal'), findsNothing);
      expect(find.text('Clave'), findsOneWidget);
    });

    testWidgets('la reactivación sí lo anuncia', (tester) async {
      await _pump(
        tester,
        RecoverDataIntroScreen(
          process: process,
          reactivating: true,
          asksAddress: true,
          onStart: () {},
        ),
      );

      expect(find.text('Domicilio fiscal'), findsOneWidget);
    });

    testWidgets('el final de Recuperar mis datos no confirma un domicilio', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoverDataDoneScreen(
          process: process.completed,
          person: person,
          changed: const {},
          onFinish: () {},
        ),
      );

      expect(find.text('Clave nueva creada'), findsOneWidget);
      expect(find.text('Domicilio fiscal confirmado'), findsNothing);
    });

    testWidgets('el final de Activa tu cuenta lista las empresas', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoverDataDoneScreen(
          process: process.completed,
          person: person.copyWith(
            companies: const PersonCompanies([
              PersonCompany(
                rif: 'J000000019',
                legalName: 'SERVICIOS BETA, S.A.',
                role: 'SOCIO',
                activated: false,
              ),
            ]),
          ),
          changed: const {},
          activation: true,
          onFinish: () {},
        ),
      );

      expect(find.text('Tus empresas'), findsOneWidget);
      expect(find.text('Sin activar'), findsOneWidget);
    });

    testWidgets('el pendiente, sin clave, dice Seguridad configurada', (
      tester,
    ) async {
      await _pump(
        tester,
        RecoverDataDoneScreen(
          process: process.completed,
          person: person,
          changed: const {},
          createdPassword: false,
          confirmedAddress: true,
          onFinish: () {},
        ),
      );

      expect(find.text('Clave nueva creada'), findsNothing);
      expect(find.text('Seguridad configurada'), findsOneWidget);
      expect(find.text('Domicilio fiscal confirmado'), findsOneWidget);
    });
  });
}
