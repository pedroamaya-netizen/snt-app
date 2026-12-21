import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [demoHelpersEnabledProvider.overrideWithValue(false)],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pump();
}

bool _enabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

const _otp = Key('otp_field');
const _verify = Key('otp_verify_button');
const _resend = Key('otp_resend_button');

const _process = ProcessStep(
  name: 'Actualización de datos',
  step: 2,
  total: 7,
);

void main() {
  group('ContactInputScreen', () {
    testWidgets('muestra el error que devuelve onSubmit', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          initialValue: 'a@b.com',
          onSubmit: (_) async => 'Ya está asociado a otro contribuyente.',
        ),
      );

      await tester.tap(find.byKey(const Key('contact_send_code_button')));
      await tester.pump();

      expect(
        find.text('Ya está asociado a otro contribuyente.'),
        findsOneWidget,
      );
    });

    testWidgets('no llama a onSubmit con un dato mal formado', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          initialValue: 'sin-arroba',
          onSubmit: (_) async {
            calls++;
            return null;
          },
        ),
      );

      final send = find.byKey(const Key('contact_send_code_button'));
      expect(tester.widget<AppButton>(send).onPressed, isNull);
      await tester.tap(send);
      await tester.pump();

      expect(calls, 0);
    });

    testWidgets('consulta la disponibilidad al salir del campo', (
      tester,
    ) async {
      String? checked;
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          onSubmit: (_) async => null,
          onCheckAvailability: (value) async {
            checked = value;
            return 'No se aceptan correos temporales.';
          },
        ),
      );

      await tester.enterText(
        find.byKey(const Key('contact_input_field')),
        'x@temp.com',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump();

      expect(checked, 'x@temp.com');
      expect(find.text('No se aceptan correos temporales.'), findsOneWidget);
    });

    testWidgets('la nota va encima del boton de enviar', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          note: 'Nota de prueba.',
          onSubmit: (_) async => null,
        ),
      );

      final note = tester.getTopLeft(find.text('Nota de prueba.'));
      final button = tester.getTopLeft(
        find.byKey(const Key('contact_send_code_button')),
      );
      expect(note.dy, lessThan(button.dy));
    });

    for (final number in ['02121234567', '4140516499']) {
      testWidgets('solo celular rechaza $number sin llamar al servidor', (
        tester,
      ) async {
        var calls = 0;
        await _pump(
          tester,
          ContactInputScreen(
            process: _process,
            channel: ContactChannel.phone,
            mobileOnly: true,
            onSubmit: (_) async {
              calls++;
              return null;
            },
          ),
        );

        await tester.enterText(
          find.byKey(const Key('contact_input_field')),
          number,
        );
        await tester.pump();
        await tester.tap(find.byKey(const Key('contact_send_code_button')));
        await tester.pump();

        expect(calls, 0);
      });
    }

    testWidgets('solo celular acepta un 04 de 11 digitos', (tester) async {
      String? sent;
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.phone,
          mobileOnly: true,
          onSubmit: (value) async {
            sent = value;
            return null;
          },
        ),
      );

      await tester.enterText(
        find.byKey(const Key('contact_input_field')),
        '04141234567',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('contact_send_code_button')));
      await tester.pump();

      expect(sent, '04141234567');
    });

    testWidgets('sin valor inicial no precarga datos de demo', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          onSubmit: (_) async => null,
        ),
      );

      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, isEmpty);
    });
  });

  group('OtpVerificationScreen al aceptar el codigo', () {
    Widget screen({
      required VoidCallback? onVerified,
      Future<OtpCheck> Function(String)? onSubmitCode,
    }) => OtpVerificationScreen(
      channel: ContactChannel.phone,
      destination: '0414***4567',
      onSubmitCode: onSubmitCode ?? (_) async => const OtpAccepted(),
      onVerified: onVerified,
    );

    Future<void> verify(WidgetTester tester) async {
      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump();
      await tester.tap(find.byKey(_verify));
      await tester.pump();
    }

    testWidgets('muestra el aviso verde y sigue solo tras la espera', (
      tester,
    ) async {
      var advanced = 0;
      await _pump(tester, screen(onVerified: () => advanced++));

      await verify(tester);

      expect(find.byKey(const Key('otp_success')), findsOneWidget);
      expect(find.text('Teléfono confirmado correctamente'), findsOneWidget);
      expect(find.byKey(_verify), findsNothing);
      expect(advanced, 0);

      await tester.pump(
        OtpVerificationScreen.defaultVerifiedDelay -
            const Duration(milliseconds: 100),
      );
      expect(advanced, 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(advanced, 1);
    });

    testWidgets('"Continuar" no espera y no sigue dos veces', (tester) async {
      var advanced = 0;
      await _pump(tester, screen(onVerified: () => advanced++));

      await verify(tester);
      await tester.tap(find.byKey(const Key('otp_continue_button')));
      await tester.pump();
      expect(advanced, 1);

      await tester.pump(OtpVerificationScreen.defaultVerifiedDelay);
      expect(advanced, 1);
    });

    testWidgets('un codigo rechazado no muestra el aviso ni sigue', (
      tester,
    ) async {
      var advanced = 0;
      await _pump(
        tester,
        screen(
          onVerified: () => advanced++,
          onSubmitCode: (_) async => const OtpRejected('Código incorrecto'),
        ),
      );

      await verify(tester);
      await tester.pump(OtpVerificationScreen.defaultVerifiedDelay);

      expect(find.byKey(const Key('otp_success')), findsNothing);
      expect(advanced, 0);
    });

    testWidgets('sin onVerified no muestra el aviso: navega quien la usa', (
      tester,
    ) async {
      await _pump(tester, screen(onVerified: null));

      await verify(tester);

      expect(find.byKey(const Key('otp_success')), findsNothing);
    });
  });

  group('OtpVerificationScreen en modo real', () {
    Widget screen({
      required Future<OtpCheck> Function(String) onSubmitCode,
      Future<OtpResend> Function()? onResend,
    }) => OtpVerificationScreen(
      channel: ContactChannel.email,
      destination: '****@b.com',
      onSubmitCode: onSubmitCode,
      onResend: onResend,
      resendCooldown: const Duration(seconds: 60),
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );

    testWidgets('sin saber los intentos no avisa ninguno', (tester) async {
      await _pump(
        tester,
        screen(onSubmitCode: (_) async => const OtpAccepted()),
      );

      expect(find.byKey(const Key('otp_attempts_hint')), findsNothing);
      expect(find.textContaining('intento'), findsNothing);
    });

    testWidgets('no envia con menos de seis digitos', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async {
            calls++;
            return const OtpAccepted();
          },
        ),
      );

      await tester.enterText(find.byKey(_otp), '12345');
      await tester.pump();

      expect(_enabled(tester, _verify), isFalse);
      expect(calls, 0);
    });

    testWidgets('reenviar espera 60 s con cuenta regresiva', (tester) async {
      await _pump(
        tester,
        screen(onSubmitCode: (_) async => const OtpAccepted()),
      );

      expect(_enabled(tester, _resend), isFalse);
      expect(find.textContaining('60 s'), findsOneWidget);

      await tester.pump(const Duration(seconds: 59));
      expect(_enabled(tester, _resend), isFalse);

      await tester.pump(const Duration(seconds: 1));
      expect(_enabled(tester, _resend), isTrue);
    });

    testWidgets('muestra la vigencia y avisa al vencer', (tester) async {
      await _pump(
        tester,
        screen(onSubmitCode: (_) async => const OtpAccepted()),
      );

      expect(find.byKey(const Key('otp_expiry')), findsOneWidget);
      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump(const Duration(minutes: 5, seconds: 1));

      expect(find.textContaining('venció'), findsOneWidget);
    });

    testWidgets('el vencimiento local no bloquea: decide el servidor', (
      tester,
    ) async {
      // Un telefono con el reloj adelantado ve el codigo vencido apenas
      // llega. Si eso deshabilitara el boton, la persona no podria terminar.
      var calls = 0;
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.email,
          destination: '****@b.com',
          resendCooldown: const Duration(seconds: 60),
          expiresAt: DateTime.now().subtract(const Duration(minutes: 10)),
          onSubmitCode: (_) async {
            calls++;
            return const OtpAccepted();
          },
        ),
      );

      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump();

      expect(_enabled(tester, _verify), isTrue);
      await tester.tap(find.byKey(_verify));
      await tester.pump();
      expect(calls, 1);
    });

    testWidgets('con el guardado fallido se puede reintentar aunque venza', (
      tester,
    ) async {
      var calls = 0;
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async {
            calls++;
            return const OtpSaveFailed('Sin conexión');
          },
        ),
      );

      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump();
      await tester.tap(find.byKey(_verify));
      await tester.pump();
      await tester.pump(const Duration(minutes: 6));

      expect(_enabled(tester, _verify), isTrue);
      await tester.tap(find.byKey(_verify));
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('sin mas reenvios el boton queda apagado', (tester) async {
      var calls = 0;
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async => const OtpAccepted(),
          onResend: () async {
            calls++;
            return const OtpResendFailed(
              'Ya solicitó el máximo de códigos para este dato de contacto.',
              exhausted: true,
            );
          },
        ),
      );
      await tester.pump(const Duration(seconds: 61));

      await tester.tap(find.byKey(_resend));
      await tester.pump();

      expect(calls, 1);
      expect(
        find.text(OtpVerificationScreen.noMoreResendsLabel),
        findsOneWidget,
      );
      expect(_enabled(tester, _resend), isFalse);
      // Ni pasado el minuto vuelve a habilitarse.
      await tester.pump(const Duration(seconds: 61));
      expect(_enabled(tester, _resend), isFalse);
    });

    testWidgets('un rechazo que consume el codigo obliga a pedir otro', (
      tester,
    ) async {
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async =>
              const OtpRejected('El código es incorrecto.', needsNewCode: true),
          onResend: () async => const OtpResent(),
        ),
      );

      await tester.enterText(find.byKey(_otp), '000000');
      await tester.pump();
      await tester.tap(find.byKey(_verify));
      await tester.pump();

      expect(find.byKey(const Key('otp_error')), findsOneWidget);
      expect(find.byKey(const Key('otp_new_code_hint')), findsOneWidget);
      // Vacio y deshabilitado hasta reenviar (2026-11-24).
      TextField field() => tester.widget<TextField>(
        find.descendant(of: find.byKey(_otp), matching: find.byType(TextField)),
      );
      expect(field().enabled, isFalse);
      expect(field().controller?.text, isEmpty);
      // Reenviar pasa a ser el boton principal; verificar queda en la fila.
      expect(
        find.descendant(
          of: find.byKey(_resend),
          matching: find.byType(FilledButton),
        ),
        findsOneWidget,
      );

      expect(_enabled(tester, _verify), isFalse);

      await tester.pump(const Duration(seconds: 60));
      await tester.tap(find.byKey(_resend));
      await tester.pump();
      await tester.pump();
      expect(field().enabled, isTrue);
      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump();
      expect(_enabled(tester, _verify), isTrue);
      // El aviso «Enviamos un código nuevo» se va solo.
      await tester.pump(const Duration(seconds: 10));
    });

    group('tres intentos (2026-11-23)', () {
      Widget attempts(Future<OtpCheck> Function(String) onSubmitCode) =>
          OtpVerificationScreen(
            channel: ContactChannel.email,
            destination: '****@b.com',
            attemptsLeft: 3,
            onSubmitCode: onSubmitCode,
          );
      const hint = Key('otp_attempts_hint');

      testWidgets('avisa los intentos al llegar', (tester) async {
        await _pump(tester, attempts((_) async => const OtpAccepted()));

        expect(find.text('Tienes 3 intentos.'), findsOneWidget);
      });

      testWidgets('un error vacia, devuelve el foco y deja reintentar', (
        tester,
      ) async {
        await _pump(
          tester,
          attempts(
            (_) async => const OtpRejected(
              'El código es incorrecto. Te quedan 2 intentos.',
              retype: true,
              attemptsLeft: 2,
            ),
          ),
        );

        await tester.enterText(find.byKey(_otp), '000000');
        await tester.pump();
        await tester.tap(find.byKey(_verify));
        await tester.pump();
        await tester.pump();

        final field = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(_otp),
            matching: find.byType(EditableText),
          ),
        );
        expect(field.controller.text, isEmpty);
        expect(field.focusNode.hasFocus, isTrue);
        expect(
          find.text('El código es incorrecto. Te quedan 2 intentos.'),
          findsOneWidget,
        );
        // El rechazo ya los dice: no se repiten.
        expect(find.byKey(hint), findsNothing);

        await tester.enterText(find.byKey(_otp), '123456');
        await tester.pump();
        expect(_enabled(tester, _verify), isTrue);
        expect(find.text('Tienes 2 intentos.'), findsOneWidget);
      });

      testWidgets('sin saber cuantos quedan no avisa ninguno', (tester) async {
        await _pump(
          tester,
          attempts(
            (_) async =>
                const OtpRejected('El código es incorrecto.', retype: true),
          ),
        );

        await tester.enterText(find.byKey(_otp), '000000');
        await tester.pump();
        await tester.tap(find.byKey(_verify));
        await tester.pump();
        await tester.pump();
        await tester.enterText(find.byKey(_otp), '1');
        await tester.pump();

        expect(find.byKey(hint), findsNothing);
      });
    });

    testWidgets('un rechazo comun deja reintentar', (tester) async {
      await _pump(
        tester,
        screen(onSubmitCode: (_) async => const OtpRejected('Incorrecto')),
      );

      await tester.enterText(find.byKey(_otp), '000000');
      await tester.pump();
      await tester.tap(find.byKey(_verify));
      await tester.pump();

      expect(find.text('Incorrecto'), findsOneWidget);
      expect(_enabled(tester, _verify), isTrue);
    });

    testWidgets('reenviar actualiza el destino y reinicia la espera', (
      tester,
    ) async {
      await _pump(
        tester,
        screen(
          onSubmitCode: (_) async => const OtpAccepted(),
          onResend: () async => const OtpResent(destination: '***@nuevo.com'),
        ),
      );

      await tester.pump(const Duration(seconds: 60));
      await tester.tap(find.byKey(_resend));
      await tester.pump();

      expect(find.textContaining('***@nuevo.com'), findsWidgets);
      expect(_enabled(tester, _resend), isFalse);
    });
  });

  group('OtpVerificationScreen fuera del onboarding', () {
    testWidgets('title and change label can be overridden', (tester) async {
      // La recuperacion de datos reutiliza la pantalla: ahi no se confirma
      // un correo, se verifica un codigo, y lo que se cambia es el metodo.
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.email,
          destination: 'juan.perez@dominio.com',
          showsStep: false,
          title: 'Verifica tu código',
          changeLabel: 'Cambiar método',
          onChangeDestination: () {},
          onSubmitCode: (_) async => const OtpAccepted(),
        ),
      );

      expect(find.text('Verifica tu código'), findsOneWidget);
      expect(find.text('Cambiar método'), findsOneWidget);
      expect(find.text(ContactChannel.email.title), findsNothing);
      expect(find.text(ContactChannel.email.changeLabel), findsNothing);
    });
  });

  group('al tocar un boton baja el teclado', () {
    // Lo pidio Ezequiel al probar el onboarding: con el teclado arriba no se
    // ve la respuesta del boton.
    bool keyboardUp(WidgetTester tester) => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;

    testWidgets('al enviar el codigo', (tester) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _process,
          channel: ContactChannel.email,
          onSubmit: (_) async => 'Error del servidor.',
        ),
      );
      await tester.enterText(
        find.byKey(const Key('contact_input_field')),
        'a@b.com',
      );
      await tester.pump();
      expect(keyboardUp(tester), isTrue);

      await tester.tap(find.byKey(const Key('contact_send_code_button')));
      await tester.pumpAndSettle();

      expect(keyboardUp(tester), isFalse);
    });

    testWidgets('al verificar', (tester) async {
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.phone,
          destination: '0414***4567',
          onSubmitCode: (_) async => const OtpRejected('Código incorrecto.'),
        ),
      );
      await tester.enterText(find.byKey(_otp), '123456');
      await tester.pump();
      expect(keyboardUp(tester), isTrue);

      await tester.tap(find.byKey(_verify));
      await tester.pumpAndSettle();

      expect(keyboardUp(tester), isFalse);
    });

    testWidgets('al reenviar', (tester) async {
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.phone,
          destination: '0414***4567',
          onSubmitCode: (_) async => const OtpAccepted(),
        ),
      );
      await tester.enterText(find.byKey(_otp), '12');
      await tester.pump();
      expect(keyboardUp(tester), isTrue);

      await tester.tap(find.byKey(_resend));
      await tester.pumpAndSettle();

      expect(keyboardUp(tester), isFalse);
    });
  });
}
