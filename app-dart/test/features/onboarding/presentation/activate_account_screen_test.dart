import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';

import '../../../support/load_app_fonts.dart';
import '../../../support/tiny_png.dart';

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async {}
}

typedef _Submit = ({String letter, String number, String captcha});

Future<void> _pump(
  WidgetTester tester, {
  bool requiresCaptcha = false,
  Future<ActivateAccountError?> Function(String, String, String)? onContinue,
  VoidCallback? onSignIn,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
        home: ActivateAccountScreen(
          requiresCaptcha: requiresCaptcha,
          onContinue: onContinue ?? (_, _, _) async => null,
          onSignIn: onSignIn ?? () {},
          onBack: () {},
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder get _number => find.descendant(
  of: find.byKey(const Key('activate_number')),
  matching: find.byType(EditableText),
);

bool _canContinue(WidgetTester tester) =>
    tester
        .widget<AppButton>(find.byKey(const Key('activate_continue')))
        .onPressed !=
    null;

void main() {
  setUpAll(loadAppFonts);

  testWidgets('muestra los textos del diseño', (tester) async {
    await _pump(tester);

    const subtitle =
        'Escribe tu cédula. Con ella encontramos tu cuenta y te llevamos al '
        'paso que te toca.';
    for (final text in [
      'Activa tu cuenta',
      subtitle,
      'Cédula de identidad',
      'Si tienes empresa, también empiezas aquí, con tu cédula.',
      'Si ya tenías usuario en el portal',
      'Lo conservas y creas tu clave nueva.',
      'Si es tu primera vez',
      'Creas tu usuario y tu clave.',
      'Si eres accionista o representante',
      'Tus empresas aparecen vinculadas a tu cuenta.',
      'Continuar',
      '¿Ya activaste tu cuenta en SeniatApp?',
      'Inicia sesión',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Personas de prueba'), findsNothing);
  });

  testWidgets('continue disabled under six digits', (tester) async {
    await _pump(tester);

    await tester.enterText(_number, '12345');
    await tester.pump();
    expect(_canContinue(tester), isFalse);

    await tester.enterText(_number, '123456');
    await tester.pump();
    expect(_canContinue(tester), isTrue);
  });

  testWidgets('sends V and number to onContinue', (tester) async {
    final sent = <_Submit>[];
    await _pump(
      tester,
      onContinue: (letter, number, captcha) async {
        sent.add((letter: letter, number: number, captcha: captcha));
        return null;
      },
    );

    await tester.enterText(_number, '10000001');
    await tester.pump();
    await tester.tap(find.byKey(const Key('activate_continue')));
    await tester.pump();

    expect(sent, [(letter: 'V', number: '10000001', captcha: '')]);
  });

  testWidgets('mientras busca muestra «Buscando tu cuenta»', (tester) async {
    final answer = Completer<ActivateAccountError?>();
    await _pump(tester, onContinue: (_, _, _) => answer.future);

    await tester.enterText(_number, '10000001');
    await tester.pump();
    await tester.tap(find.byKey(const Key('activate_continue')));
    await tester.pump();

    expect(find.text('Buscando tu cuenta'), findsOneWidget);
    expect(find.text('Un momento, por favor.'), findsOneWidget);

    answer.complete(null);
    await tester.pump();
    expect(find.text('Buscando tu cuenta'), findsNothing);
  });

  testWidgets('shows the error returned by onContinue and clears it on edit', (
    tester,
  ) async {
    const error = 'Esta cédula no tiene un camino en la app.';
    await _pump(
      tester,
      onContinue: (_, _, _) async => const ActivateAccountError(error),
    );

    await tester.enterText(_number, '10000009');
    await tester.pump();
    await tester.tap(find.byKey(const Key('activate_continue')));
    await tester.pump();
    expect(find.text(error), findsOneWidget);
    // Sigue en la pantalla con el numero escrito.
    expect(find.text('10000009'), findsOneWidget);

    await tester.enterText(_number, '1000000');
    await tester.pump();
    expect(find.text(error), findsNothing);
  });

  group('error placement', () {
    Future<void> fail(
      WidgetTester tester,
      ActivateAccountError error, {
      bool requiresCaptcha = true,
    }) async {
      await _pump(
        tester,
        requiresCaptcha: requiresCaptcha,
        onContinue: (_, _, _) async => error,
      );
      await tester.pump();
      await tester.enterText(_number, '10000001');
      if (requiresCaptcha) {
        await tester.enterText(
          find.descendant(
            of: find.byType(CaptchaField),
            matching: find.byType(EditableText),
          ),
          'GRE6N8',
        );
      }
      await tester.pump();
      await tester.tap(find.byKey(const Key('activate_continue')));
      await tester.pump();
    }

    String? cedulaError(WidgetTester tester) => tester
        .widget<DocumentNumberField>(find.byType(DocumentNumberField))
        .errorText;

    String? captchaError(WidgetTester tester) =>
        tester.widget<CaptchaField>(find.byType(CaptchaField)).errorText;

    testWidgets('cedula error goes under the cedula field', (tester) async {
      const message = 'Revisa el número de tu cédula.';
      await fail(
        tester,
        const ActivateAccountError(
          message,
          field: ActivateErrorField.cedula,
        ),
      );

      expect(cedulaError(tester), message);
      expect(captchaError(tester), isNull);
      expect(find.byKey(const Key('activate_error')), findsNothing);
    });

    testWidgets('captcha error goes under the captcha field', (tester) async {
      const message = 'El código de verificación no coincide.';
      await fail(
        tester,
        const ActivateAccountError(
          message,
          field: ActivateErrorField.captcha,
        ),
      );

      expect(captchaError(tester), message);
      expect(cedulaError(tester), isNull);
      expect(find.byKey(const Key('activate_error')), findsNothing);
    });

    testWidgets('other errors go to the banner even with captcha', (
      tester,
    ) async {
      const message = 'Hay una inscripción en curso para esta cédula.';
      await fail(tester, const ActivateAccountError(message));

      expect(find.byKey(const Key('activate_error')), findsOneWidget);
      expect(captchaError(tester), isNull);
      expect(cedulaError(tester), isNull);
    });

    testWidgets('a captcha error without the field goes to the banner', (
      tester,
    ) async {
      const message = 'Por seguridad, completa el captcha.';
      await fail(
        tester,
        const ActivateAccountError(
          message,
          field: ActivateErrorField.captcha,
        ),
        requiresCaptcha: false,
      );

      expect(find.byKey(const Key('activate_error')), findsOneWidget);
      expect(cedulaError(tester), isNull);
    });
  });

  testWidgets('shows captcha only when required', (tester) async {
    await _pump(tester);
    expect(find.byType(CaptchaField), findsNothing);

    final sent = <_Submit>[];
    await _pump(
      tester,
      requiresCaptcha: true,
      onContinue: (letter, number, captcha) async {
        sent.add((letter: letter, number: number, captcha: captcha));
        return null;
      },
    );
    await tester.pump();
    expect(find.byType(CaptchaField), findsOneWidget);

    await tester.enterText(_number, '10000001');
    await tester.pump();
    expect(_canContinue(tester), isFalse);
    await tester.enterText(
      find.descendant(
        of: find.byType(CaptchaField),
        matching: find.byType(EditableText),
      ),
      'gre6n8',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('activate_continue')));
    await tester.pump();

    expect(sent.single.captcha, 'GRE6N8');
  });

  testWidgets('sign in link calls onSignIn', (tester) async {
    var signIns = 0;
    await _pump(tester, onSignIn: () => signIns++);

    await tester.ensureVisible(find.text('Inicia sesión'));
    await tester.tap(find.text('Inicia sesión'));
    expect(signIns, 1);
  });

  testWidgets('survives text scale 1.6 at 320 px', (tester) async {
    await _pump(
      tester,
      requiresCaptcha: true,
      size: const Size(320, 640),
      textScale: 1.6,
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
