import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';
import 'package:seniat/features/onboarding/presentation/screens/identity_card_screen.dart';

import '../../../support/tiny_png.dart';

class _ReadyCaptcha extends Captcha {
  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'cap-1', image: kTinyPng);
}

Future<void> _pump(
  WidgetTester tester,
  Future<IdentityCheckFeedback?> Function(String) onSubmit, {
  VoidCallback? onReport,
}) async {
  tester.view.physicalSize = const Size(400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [captchaProvider.overrideWith(_ReadyCaptcha.new)],
      child: MaterialApp(
        theme: AppTheme.light,
        home: IdentityCardScreen(
          process: const ProcessStep(
            name: 'Actualización de datos',
            step: 1,
            total: 7,
          ),
          identity: OnboardingDemoSource.identity,
          onSubmit: onSubmit,
          onReportDiscrepancy: onReport,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

bool _enabled(WidgetTester tester) {
  final button = tester.widget<AppButton>(
    find.byKey(const Key('identity_validate_button')),
  );
  return button.onPressed != null && !button.isLoading;
}

void main() {
  const field = Key('login_captcha_field');
  const submit = Key('identity_validate_button');

  Future<void> send(WidgetTester tester, String code) async {
    await tester.enterText(find.byKey(field), code);
    await tester.pump();
    await tester.ensureVisible(find.byKey(submit));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(submit));
    await tester.pumpAndSettle();
  }

  testWidgets('identidad: tarjeta, datos, alerta y botón del SAIME', (
    tester,
  ) async {
    var reported = 0;
    await _pump(tester, (_) async => null, onReport: () => reported++);
    const identity = OnboardingDemoSource.identity;

    expect(find.text('Paso 1 de 7'), findsOneWidget);
    expect(find.text('Tu cédula asociada a la cuenta'), findsOneWidget);
    expect(
      find.text('Datos del SENIAT. No se editan aquí.'),
      findsOneWidget,
    );
    expect(find.text(identity.fullName), findsOneWidget);
    expect(find.text('Usuario ${identity.username}'), findsOneWidget);
    expect(find.text('Nacionalidad'), findsOneWidget);
    expect(find.text('Cédula'), findsOneWidget);
    expect(find.text(identity.maskedIdNumber), findsOneWidget);
    expect(find.text('Fuente'), findsOneWidget);
    expect(find.text('Estado de la cuenta'), findsOneWidget);
    expect(find.text('Activa'), findsOneWidget);
    expect(
      find.text(
        'Validaremos con el SAIME, en vivo, que eres el titular. La '
        'imagen de la prueba no se guarda.',
      ),
      findsOneWidget,
    );
    expect(find.text('Validar mi identidad con el SAIME'), findsOneWidget);
    expect(find.text('¿Los datos no te corresponden?'), findsOneWidget);

    await tester.ensureVisible(find.text('Reportar discrepancia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportar discrepancia'));
    expect(reported, 1);
  });

  testWidgets('el boton espera a que haya codigo', (tester) async {
    await _pump(tester, (_) async => null);
    expect(_enabled(tester), isFalse);

    await tester.enterText(find.byKey(field), 'ABC123');
    await tester.pump();

    expect(_enabled(tester), isTrue);
  });

  testWidgets('confirmar envia el codigo del captcha', (tester) async {
    String? sent;
    await _pump(tester, (code) async {
      sent = code;
      return null;
    });

    await send(tester, 'abc123');

    expect(sent, 'ABC123');
  });

  testWidgets('un error del captcha va bajo el campo, no en el banner', (
    tester,
  ) async {
    await _pump(tester, (_) async => const CaptchaFeedback('No coincide'));

    await send(tester, 'ABC123');

    expect(find.text('No coincide'), findsOneWidget);
    expect(find.byKey(const Key('identity_card_error')), findsNothing);
    // El codigo ya no corresponde a la imagen: hay que escribir otro.
    expect(_enabled(tester), isFalse);
  });

  testWidgets('cualquier otro fallo va en el banner', (tester) async {
    await _pump(tester, (_) async => const BannerFeedback('Sin conexión'));

    await send(tester, 'ABC123');

    expect(find.byKey(const Key('identity_card_error')), findsOneWidget);
    expect(find.text('Sin conexión'), findsOneWidget);
  });

  testWidgets('escribir de nuevo borra el aviso anterior', (tester) async {
    await _pump(tester, (_) async => const BannerFeedback('Sin conexión'));
    await send(tester, 'ABC123');

    await tester.enterText(find.byKey(field), 'X');
    await tester.pump();

    expect(find.byKey(const Key('identity_card_error')), findsNothing);
  });
}
