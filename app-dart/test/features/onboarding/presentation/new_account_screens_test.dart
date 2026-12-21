import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/password_ready_view.dart';
import 'package:seniat/core/widgets/password_rules_checklist.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_step.dart';
import 'package:seniat/features/onboarding/domain/entities/username_check.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';
import 'package:seniat/features/onboarding/presentation/screens/create_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/new_account_intro_screen.dart';

import '../../../support/load_app_fonts.dart';
import '../../../support/tiny_png.dart';

/// Desafio siempre listo: la cedula y las credenciales montan el captcha.
class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  bool demoHelpers = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoHelpersEnabledProvider.overrideWithValue(demoHelpers),
        captchaProvider.overrideWith(_ReadyCaptcha.new),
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

void main() {
  setUpAll(loadAppFonts);

  group('rutas de los dos caminos', () {
    test('pathFor resuelve el segmento de cada situación', () {
      expect(
        OnboardingRoutes.pathFor(
          OnboardingRoutes.liveness,
          AccountSituation.existingUser,
        ),
        '/activate/natural/existing/liveness',
      );
      expect(
        OnboardingRoutes.pathFor(
          OnboardingRoutes.liveness,
          AccountSituation.newUser,
        ),
        '/activate/natural/new/liveness',
      );
    });

    test('ninguna ruta resuelta conserva el parámetro sin reemplazar', () {
      // Un ':situation' que sobreviva llegaria literal a la barra de
      // direcciones y la ruta no matchearia con ninguna pantalla.
      for (final situation in AccountSituation.values) {
        final resolved = OnboardingRoutes.pathFor(
          OnboardingRoutes.credentials,
          situation,
        );
        expect(resolved, isNot(contains(':situation')));
      }
    });

    test('fromUrlSegment cae en el camino más restrictivo si no reconoce', () {
      expect(
        AccountSituation.fromUrlSegment('new'),
        AccountSituation.newUser,
      );
      expect(
        AccountSituation.fromUrlSegment('existing'),
        AccountSituation.existingUser,
      );
      // Un segmento desconocido no puede habilitar el camino que salta el
      // login: cae en el que exige credenciales.
      expect(
        AccountSituation.fromUrlSegment('cualquiera'),
        AccountSituation.existingUser,
      );
      expect(
        AccountSituation.fromUrlSegment(null),
        AccountSituation.existingUser,
      );
    });
  });

  group('OnboardingStep con etiqueta propia', () {
    test('cambiar el tema no altera el contador', () {
      // Es la garantia que sostiene tener dos caminos: cada uno nombra el paso
      // 1 y el 8 a su manera, pero "de 9" lo sigue derivando el enum.
      expect(
        OnboardingStep.identity.progressLabelWith('Número de cédula'),
        'Paso 1 de 9 · Número de cédula',
      );
      expect(
        OnboardingStep.password.progressLabelWith('Crear credenciales'),
        'Paso 8 de 9 · Crear credenciales',
      );
    });
  });

  group('NewAccountIntroScreen', () {
    const process = ProcessStep(
      name: 'Registro de persona natural',
      step: 1,
      total: 6,
    );

    testWidgets('muestra el alcance y Empezar abre la cedula', (tester) async {
      var started = false;
      await _pump(
        tester,
        NewAccountIntroScreen(
          process: process,
          onStart: () => started = true,
        ),
      );

      expect(find.text('Paso 1 de 6'), findsOneWidget);
      expect(find.text('Crea tu cuenta digital'), findsOneWidget);
      for (final text in [
        'Cédula',
        'Rostro',
        'Correo y teléfono',
        'Domicilio fiscal',
        'Usuario y clave',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('new_account_start')));
      expect(started, isTrue);
    });

    testWidgets('a 320 con texto al 160 % no desborda', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.6),
            ),
            child: child!,
          ),
          home: NewAccountIntroScreen(process: process, onStart: () {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('PasswordRule', () {
    test('cada regla evalúa lo que dice su etiqueta', () {
      expect(PasswordRule.minLength.isSatisfiedBy('1234567'), isFalse);
      expect(PasswordRule.minLength.isSatisfiedBy('12345678'), isTrue);
      expect(PasswordRule.uppercase.isSatisfiedBy('abc123!'), isFalse);
      expect(PasswordRule.uppercase.isSatisfiedBy('Abc123!'), isTrue);
      expect(PasswordRule.digit.isSatisfiedBy('Abcdefg!'), isFalse);
      expect(PasswordRule.digit.isSatisfiedBy('Abcdefg1'), isTrue);
      expect(PasswordRule.symbol.isSatisfiedBy('Abcdefg1'), isFalse);
      expect(PasswordRule.symbol.isSatisfiedBy('Abcdefg1!'), isTrue);
    });

    test('allSatisfiedBy exige las cuatro', () {
      expect(PasswordRule.allSatisfiedBy('Clave123!'), isTrue);
      expect(PasswordRule.allSatisfiedBy('clave123!'), isFalse);
      expect(PasswordRule.allSatisfiedBy('Clave!'), isFalse);
    });
  });

  group('CreateCredentialsScreen', () {
    const step6 = ProcessStep(
      name: 'Registro de persona natural',
      step: 6,
      total: 6,
    );

    Widget credentials({
      Future<IdentityCheckFeedback?> Function(String, String)? onSubmit,
      VoidCallback? onCreated,
      VoidCallback? onGoToLogin,
      String? createdUsername,
      Future<UsernameCheck?> Function(String)? onCheckUsername,
    }) => CreateCredentialsScreen(
      process: step6,
      createdUsername: createdUsername,
      documentNumbers: const ['12345678', '123456783'],
      onCheckUsername: onCheckUsername ?? (_) async => const UsernameFree(),
      onSubmit: onSubmit ?? (_, _) async => null,
      onCreated: onCreated ?? () {},
      onGoToLogin: onGoToLogin,
    );

    // La pausa antes de revisar el usuario, y un poco mas.
    const checked = Duration(milliseconds: 650);

    Future<void> typeUser(WidgetTester tester, String user) async {
      await tester.enterText(
        find.byKey(const Key('credentials_username_field')),
        user,
      );
      await tester.pump();
    }

    Future<void> fill(
      WidgetTester tester, {
      String user = 'msalas85',
      String password = 'Abc_1234',
      String repeat = 'Abc_1234',
    }) async {
      await typeUser(tester, user);
      await tester.enterText(
        find.byKey(const Key('credentials_password_field')),
        password,
      );
      await tester.enterText(
        find.byKey(const Key('credentials_repeat_field')),
        repeat,
      );
      await tester.pump(checked);
    }

    Future<void> submit(WidgetTester tester) async {
      final button = find.byKey(const Key('create_credentials_submit'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
    }

    testWidgets('crea su usuario y su clave, sin captcha ni preguntas', (
      tester,
    ) async {
      await _pump(tester, credentials());

      expect(find.text('Paso 6 de 6'), findsOneWidget);
      expect(find.text('Crea tu usuario y tu clave'), findsOneWidget);
      expect(
        find.text('Con ellos entras en la app y en el portal web.'),
        findsOneWidget,
      );
      expect(find.text('Por ejemplo, msalas85'), findsOneWidget);
      final order = [
        'Usuario',
        'De 6 a 20 caracteres',
        'Solo letras y números, sin espacios',
        'Sin tu cédula ni tu RIF',
        'Clave',
        'Repite la clave',
        'Entre 8 y 16 caracteres',
        'Las dos claves coinciden',
      ].map((label) => tester.getTopLeft(find.text(label).first).dy).toList();
      for (var i = 1; i < order.length; i++) {
        expect(order[i], greaterThan(order[i - 1]));
      }
      expect(find.text('Nombre de usuario'), findsNothing);
      expect(find.text('Pregunta de seguridad'), findsNothing);
      expect(find.text('Código de verificación'), findsNothing);
      expect(
        tester
            .widget<AppButton>(
              find.byKey(const Key('create_credentials_submit')),
            )
            .label,
        'Crear mi cuenta',
      );
    });

    testWidgets('"Crear mi cuenta" espera las reglas del backend y que '
        'coincidan', (tester) async {
      await _pump(tester, credentials());
      const key = Key('create_credentials_submit');

      // La clave del portal viejo ya no sirve.
      await fill(tester, password: 'abc12345', repeat: 'abc12345');
      expect(_isEnabled(tester, key), isFalse);
      await fill(tester, repeat: 'Abc_1235');
      expect(_isEnabled(tester, key), isFalse);
      await fill(tester);
      expect(_isEnabled(tester, key), isTrue);
    });

    testWidgets('el usuario sigue las reglas del diseño', (tester) async {
      await _pump(tester, credentials());
      const submitKey = Key('create_credentials_submit');

      // En minusculas y sin espacios mientras se escribe.
      await typeUser(tester, 'MSalas 85');
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('credentials_username_field')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        'msalas85',
      );

      for (final bad in ['msal5', 'msalas_85', 'mariana12345678']) {
        await fill(tester, user: bad);
        expect(
          find.byKey(const Key('credentials_username_rules')),
          findsOneWidget,
          reason: bad,
        );
        expect(_isEnabled(tester, submitKey), isFalse, reason: bad);
      }

      await fill(tester);
      expect(
        find.byKey(const Key('credentials_username_rules')),
        findsNothing,
      );
      expect(_isEnabled(tester, submitKey), isTrue);
    });

    group('disponibilidad mientras se escribe', () {
      const submitKey = Key('create_credentials_submit');
      const checkingText = 'Revisando si está disponible';

      Future<void> fillPassword(WidgetTester tester) async {
        await tester.enterText(
          find.byKey(const Key('credentials_password_field')),
          'Abc_1234',
        );
        await tester.enterText(
          find.byKey(const Key('credentials_repeat_field')),
          'Abc_1234',
        );
        await tester.pump();
      }

      testWidgets('revisa tras 0,6 s y lo dice libre', (tester) async {
        final asked = <String>[];
        final answer = Completer<UsernameCheck?>();
        await _pump(
          tester,
          credentials(
            onCheckUsername: (user) {
              asked.add(user);
              return answer.future;
            },
          ),
        );
        await fillPassword(tester);
        await typeUser(tester, 'msalas85');

        expect(find.text(checkingText), findsOneWidget);
        expect(_isEnabled(tester, submitKey), isFalse);
        await tester.pump(const Duration(milliseconds: 500));
        expect(asked, isEmpty);
        await tester.pump(const Duration(milliseconds: 150));
        expect(asked, ['msalas85']);
        expect(_isEnabled(tester, submitKey), isFalse);

        answer.complete(const UsernameFree());
        await tester.pump();
        expect(find.text(checkingText), findsNothing);
        expect(find.text('Disponible'), findsOneWidget);
        expect(_isEnabled(tester, submitKey), isTrue);
      });

      testWidgets('no revisa lo que no cumple las reglas', (tester) async {
        var asked = 0;
        await _pump(
          tester,
          credentials(
            onCheckUsername: (_) async {
              asked++;
              return const UsernameFree();
            },
          ),
        );

        await typeUser(tester, 'msal');
        await tester.pump(checked);

        expect(asked, 0);
        expect(find.text(checkingText), findsNothing);
      });

      testWidgets('solo pregunta por lo ultimo que se escribio', (
        tester,
      ) async {
        final asked = <String>[];
        await _pump(
          tester,
          credentials(
            onCheckUsername: (user) async {
              asked.add(user);
              return const UsernameFree();
            },
          ),
        );

        await typeUser(tester, 'msalas8');
        await tester.pump(const Duration(milliseconds: 300));
        await typeUser(tester, 'msalas85');
        await tester.pump(checked);

        expect(asked, ['msalas85']);
      });

      testWidgets('una respuesta vieja no cambia lo que se ve', (
        tester,
      ) async {
        final answers = {
          'mariana': Completer<UsernameCheck?>(),
          'msalas85': Completer<UsernameCheck?>(),
        };
        await _pump(
          tester,
          credentials(onCheckUsername: (user) => answers[user]!.future),
        );
        await fillPassword(tester);

        await typeUser(tester, 'mariana');
        await tester.pump(checked);
        await typeUser(tester, 'msalas85');
        await tester.pump(checked);
        answers['mariana']!.complete(
          const UsernameRejected(UsernameRejection.taken),
        );
        await tester.pump();

        // Lo escrito despues se sigue revisando.
        expect(find.text(checkingText), findsOneWidget);
        expect(find.textContaining('Ese usuario ya existe'), findsNothing);
        expect(_isEnabled(tester, submitKey), isFalse);

        answers['msalas85']!.complete(const UsernameFree());
        await tester.pump();
        expect(find.text('Disponible'), findsOneWidget);
        expect(_isEnabled(tester, submitKey), isTrue);
      });

      testWidgets('tomado: error, propuestas y sin enviar', (tester) async {
        await _pump(
          tester,
          credentials(
            onCheckUsername: (user) async => user == 'mariana'
                ? const UsernameRejected(
                    UsernameRejection.taken,
                    suggestions: ['mariana85'],
                  )
                : const UsernameFree(),
          ),
        );
        await fill(tester, user: 'mariana');

        expect(
          find.text('Ese usuario ya existe. Prueba con otro.'),
          findsOneWidget,
        );
        expect(find.text('Prueba con:'), findsOneWidget);
        expect(_isEnabled(tester, submitKey), isFalse);

        // La propuesta tambien se revisa: pudo ocuparse.
        final pick = find.byKey(const Key('credentials_suggestion_mariana85'));
        await tester.ensureVisible(pick);
        await tester.tap(pick);
        await tester.pump();
        expect(find.text(checkingText), findsOneWidget);
        await tester.pump(checked);
        expect(find.text('Disponible'), findsOneWidget);
        expect(_isEnabled(tester, submitKey), isTrue);
      });

      testWidgets('con la cedula: dice el motivo', (tester) async {
        await _pump(
          tester,
          credentials(
            onCheckUsername: (_) async =>
                const UsernameRejected(UsernameRejection.containsDocument),
          ),
        );
        await fill(tester);

        expect(
          find.text('Tu usuario no puede llevar tu cédula. Prueba con otro.'),
          findsOneWidget,
        );
        expect(_isEnabled(tester, submitKey), isFalse);
      });

      testWidgets('si no se pudo revisar, deja crear: decide el cierre', (
        tester,
      ) async {
        await _pump(tester, credentials(onCheckUsername: (_) async => null));
        await fill(tester);

        expect(find.text(checkingText), findsNothing);
        expect(find.text('Disponible'), findsNothing);
        expect(_isEnabled(tester, submitKey), isTrue);
      });

      testWidgets('no repite la consulta de un nombre ya revisado', (
        tester,
      ) async {
        final asked = <String>[];
        await _pump(
          tester,
          credentials(
            onCheckUsername: (user) async {
              asked.add(user);
              return const UsernameFree();
            },
          ),
        );

        for (final user in ['msalas85', 'msalas86', 'msalas85']) {
          await typeUser(tester, user);
          await tester.pump(checked);
        }

        expect(asked, ['msalas85', 'msalas86']);
        expect(find.text('Disponible'), findsOneWidget);
      });

      testWidgets('volver a un nombre que ya se consulta no lo repite', (
        tester,
      ) async {
        final asked = <String>[];
        final answer = Completer<UsernameCheck?>();
        await _pump(
          tester,
          credentials(
            onCheckUsername: (user) {
              asked.add(user);
              return answer.future;
            },
          ),
        );

        await typeUser(tester, 'msalas85');
        await tester.pump(checked);
        await typeUser(tester, 'msalas8');
        await typeUser(tester, 'msalas85');
        answer.complete(const UsernameFree());
        await tester.pump();
        expect(find.text('Disponible'), findsOneWidget);
        await tester.pump(checked);

        expect(asked, ['msalas85']);
      });

      testWidgets('cabe a 320 px con la letra al 160 %', (tester) async {
        tester.view
          ..physicalSize = const Size(320, 640)
          ..devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, credentials());

        await typeUser(tester, 'msalas85');
        expect(find.text(checkingText), findsOneWidget);
        await tester.pump(checked);
        expect(find.text('Disponible'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('salir durante la espera no consulta', (tester) async {
        var asked = 0;
        await _pump(
          tester,
          credentials(
            onCheckUsername: (_) async {
              asked++;
              return null;
            },
          ),
        );
        await typeUser(tester, 'msalas85');
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(checked);

        expect(asked, 0);
      });
    });

    testWidgets('el cierre rechaza el usuario por sus reglas: va al campo', (
      tester,
    ) async {
      await _pump(
        tester,
        credentials(
          onSubmit: (_, _) async => const UsernameInvalidFeedback(),
        ),
      );

      await fill(tester);
      await submit(tester);

      expect(
        find.text(
          'Usa de 6 a 20 letras o números, sin espacios y sin tu cédula.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('credentials_error')), findsNothing);
      expect(
        _isEnabled(tester, const Key('create_credentials_submit')),
        isFalse,
      );
    });

    test('el usuario no puede contener la cedula ni el RIF', () {
      bool allowed(String user) => CreateCredentialsScreen.usernameRules(
        user,
        ['12345678', '123456783'],
      ).last.isSatisfied;

      expect(allowed('v123456783'), isFalse);
      expect(allowed('ms12345678'), isFalse);
      expect(allowed('msalas85'), isTrue);
    });

    testWidgets('si el cierre dice que ya existe, vuelve al campo', (
      tester,
    ) async {
      await _pump(
        tester,
        credentials(
          onSubmit: (_, _) async =>
              const UsernameTakenFeedback(suggestions: ['msalas86']),
        ),
      );

      await fill(tester);
      await submit(tester);

      expect(
        find.text('Ese usuario ya existe. Prueba con otro.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('credentials_suggestion_msalas86')),
        findsOneWidget,
      );
      expect(find.byType(PasswordReadyView), findsNothing);
      // Con el mismo usuario no se puede volver a enviar.
      expect(
        _isEnabled(tester, const Key('create_credentials_submit')),
        isFalse,
      );

      // Tocar una propuesta la escribe, borra el error y deja enviar.
      final pick = find.byKey(const Key('credentials_suggestion_msalas86'));
      await tester.ensureVisible(pick);
      await tester.tap(pick);
      await tester.pump(checked);

      expect(
        find.text('Ese usuario ya existe. Prueba con otro.'),
        findsNothing,
      );
      expect(
        _isEnabled(tester, const Key('create_credentials_submit')),
        isTrue,
      );
    });

    testWidgets('el 409 de backend, sin propuestas, solo marca el campo', (
      tester,
    ) async {
      await _pump(
        tester,
        credentials(
          onSubmit: (_, _) async => const UsernameTakenFeedback(),
        ),
      );

      await fill(tester);
      await submit(tester);

      expect(
        find.text('Ese usuario ya existe. Prueba con otro.'),
        findsOneWidget,
      );
      expect(find.text('Prueba con:'), findsNothing);

      // Al cambiar el usuario el error se va.
      await tester.enterText(
        find.byKey(const Key('credentials_username_field')),
        'msalas86',
      );
      await tester.pump();
      expect(
        find.text('Ese usuario ya existe. Prueba con otro.'),
        findsNothing,
      );
    });

    testWidgets('manda la clave y el usuario', (tester) async {
      (String, String)? sent;
      await _pump(
        tester,
        credentials(
          onSubmit: (password, user) async {
            sent = (password, user);
            return null;
          },
        ),
      );

      await fill(tester);
      await submit(tester);

      expect(sent, ('Abc_1234', 'msalas85'));

      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('creada: una sola clave, su usuario y «Continuar»', (
      tester,
    ) async {
      var created = 0;
      await _pump(
        tester,
        credentials(onCreated: () => created++, createdUsername: 'msalas85'),
      );

      await fill(tester);
      await submit(tester);
      await tester.pumpAndSettle();

      // El titulo del formulario se va.
      expect(find.text('Crea tu usuario y tu clave'), findsNothing);
      expect(
        find.text('Una sola clave para la app y la web'),
        findsOneWidget,
      );
      expect(find.text('SeniatApp'), findsOneWidget);
      expect(find.text('Portal web'), findsOneWidget);
      expect(
        find.textContaining('msalas85', findRichText: true),
        findsOneWidget,
      );
      // Persona nueva: no tenia clave anterior.
      expect(
        find.text(
          'Desde ahora entras con esta clave en la app y en el portal web.',
        ),
        findsNothing,
      );
      // No avanza sola.
      await tester.pump(const Duration(seconds: 5));
      expect(created, 0);
      await tester.tap(find.byKey(const Key('credentials_continue')));
      expect(created, 1);
    });

    testWidgets('un rechazo queda en el formulario con el banner', (
      tester,
    ) async {
      var created = 0;
      await _pump(
        tester,
        credentials(
          onSubmit: (_, _) async => const BannerFeedback(
            'Debe completar la verificación de identidad antes de '
            'registrarse.',
          ),
          onCreated: () => created++,
        ),
      );

      await fill(tester);
      await submit(tester);

      expect(find.byKey(const Key('credentials_error')), findsOneWidget);
      expect(find.byType(PasswordReadyView), findsNothing);
      expect(created, 0);
    });

    testWidgets('sin error no ofrece el login (ACC-08)', (tester) async {
      await _pump(tester, credentials(onGoToLogin: () {}));

      expect(find.byKey(const Key('credentials_go_to_login')), findsNothing);
    });

    testWidgets('con el correo ocupado no ofrece el login', (tester) async {
      await _pump(
        tester,
        credentials(
          onGoToLogin: () {},
          onSubmit: (_, _) async => const BannerFeedback(
            'Ese correo ya pertenece a otra cuenta.',
          ),
        ),
      );
      await fill(tester);
      await submit(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('credentials_error')), findsOneWidget);
      expect(find.byKey(const Key('credentials_go_to_login')), findsNothing);
    });

    testWidgets('tras «ya registrada», el login es la salida', (
      tester,
    ) async {
      var wentToLogin = false;
      await _pump(
        tester,
        credentials(
          onGoToLogin: () => wentToLogin = true,
          onSubmit: (_, _) async =>
              const AlreadyRegisteredFeedback('Esta cédula ya tiene cuenta.'),
        ),
      );
      await fill(tester);
      await submit(tester);
      await tester.pumpAndSettle();

      final link = find.byKey(const Key('credentials_go_to_login'));
      await tester.ensureVisible(link);
      await tester.tap(link);

      expect(wentToLogin, isTrue);
    });

    testWidgets('el atras del sistema no la cierra', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => credentials()),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(CreateCredentialsScreen), findsOneWidget);
    });

    testWidgets('a 320 con texto al 160 % no desborda', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: credentials(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
