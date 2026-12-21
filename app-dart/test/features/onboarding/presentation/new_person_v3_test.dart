// Vistas v3 del camino "soy nuevo" (fase 2 del rediseno): las pantallas que
// comparte con "ya tengo usuario" muestran esta vista cuando reciben un
// `ProcessStep`.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/biometric/biometric_credential.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/achievement_list.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/credential_card.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/read_only_value.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/information_review_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_success_screen.dart';

import '../../../support/load_app_fonts.dart';

const _step2 = ProcessStep(
  name: 'Registro de persona natural',
  step: 2,
  total: 7,
);

const _step1 = ProcessStep(
  name: 'Registro de persona natural',
  step: 1,
  total: 7,
);

Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  BiometricService? biometrics,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (biometrics != null)
          biometricServiceProvider.overrideWithValue(biometrics),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
    return;
  }
  // Hay una animacion que no termina (la huella que respira): a pasos.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Biometria del sistema que responde lo que el test le pida.
class _Biometrics implements BiometricService {
  _Biometrics(this.status);

  final BiometricAvailability status;

  @override
  Future<BiometricAvailability> availability() async => status;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async =>
      const BiometricConfirmed();
}

bool _isEnabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

void main() {
  setUpAll(loadAppFonts);

  group('prueba de vida', () {
    testWidgets(
      'la explicacion muestra los tres consejos y la nota del SAIME',
      (
        tester,
      ) async {
        await _pump(
          tester,
          LivenessConsentScreen(process: _step1, onStart: () {}),
        );

        expect(find.text('Paso 1 de 7'), findsOneWidget);
        expect(find.text('Verificación de datos'), findsOneWidget);
        expect(
          find.text(
            'Con la cámara frontal validamos tu rostro con la cédula de '
            'identidad.',
          ),
          findsOneWidget,
        );
        for (final tip in const [
          'Ubica un lugar con buena iluminación',
          'Evita usar lentes oscuros, gorra o tapabocas',
          'Ubica tu rostro en el óvalo y sigue las indicaciones',
        ]) {
          expect(find.text(tip), findsOneWidget);
        }
        expect(
          find.text(
            'Tu imagen no será registrada, validaremos la información con el '
            'SAIME.',
          ),
          findsOneWidget,
        );
        expect(find.text('Validar mi rostro'), findsOneWidget);
      },
    );

    testWidgets('"Validar mi rostro" esta habilitado de entrada', (
      tester,
    ) async {
      var started = false;
      await _pump(
        tester,
        LivenessConsentScreen(process: _step1, onStart: () => started = true),
      );
      const button = Key('liveness_start_button');
      expect(_isEnabled(tester, button), isTrue);
      expect(find.byKey(const Key('liveness_consent_checkbox')), findsNothing);
      expect(find.textContaining('Consiento'), findsNothing);

      await tester.ensureVisible(find.byKey(button));
      await tester.tap(find.byKey(button));
      expect(started, isTrue);
    });

    testWidgets(
      'SAIME sin servicio: "El SAIME no responde" en tono pendiente',
      (
        tester,
      ) async {
        await _pump(
          tester,
          LivenessFailureView(
            process: _step1,
            outcome: LivenessOutcome.unavailable,
            onRetry: () {},
          ),
        );

        final outcome = tester.widget<OutcomeView>(find.byType(OutcomeView));
        expect(outcome.tone, OutcomeTone.pending);
        expect(find.text('El SAIME no responde'), findsOneWidget);
        expect(
          find.text(
            'Tu avance quedó guardado. Intenta de nuevo en unos minutos.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('fallo: "Validación incorrecta" e "Intentar de nuevo"', (
      tester,
    ) async {
      var retried = false;
      await _pump(
        tester,
        LivenessFailureView(
          process: _step1,
          outcome: LivenessOutcome.failed,
          onRetry: () => retried = true,
        ),
      );

      final outcome = tester.widget<OutcomeView>(find.byType(OutcomeView));
      expect(outcome.tone, OutcomeTone.error);
      expect(find.text('Validación incorrecta'), findsOneWidget);
      await tester.tap(find.text('Intentar de nuevo'));
      expect(retried, isTrue);
    });
  });

  group('contactos', () {
    testWidgets('correo: "¿Cuál es tu correo?" y "Enviar código" con flecha', (
      tester,
    ) async {
      await _pump(
        tester,
        ContactInputScreen(
          process: _step2,
          channel: ContactChannel.email,
          onSubmit: (_) async => null,
        ),
      );

      expect(find.text('Paso 2 de 7'), findsOneWidget);
      expect(find.text('¿Cuál es tu correo?'), findsOneWidget);
      expect(
        find.text('Te enviamos un código para confirmarlo.'),
        findsOneWidget,
      );
      expect(find.text('Correo personal'), findsOneWidget);
      final send = tester.widget<AppButton>(
        find.byKey(const Key('contact_send_code_button')),
      );
      expect(send.label, 'Enviar código');
      expect(send.showArrow, isTrue);
    });

    testWidgets('correo y teléfono arrancan vacíos, con el ejemplo como '
        'placeholder', (tester) async {
      for (final (channel, hint) in [
        (ContactChannel.email, 'Ej. nombre@correo.com'),
        (ContactChannel.phone, 'Ej. 0414 123 4567'),
      ]) {
        await _pump(
          tester,
          ContactInputScreen(
            key: ValueKey(channel),
            process: _step2,
            channel: channel,
            onSubmit: (_) async => null,
          ),
        );

        final field = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const Key('contact_input_field')),
            matching: find.byType(TextField),
          ),
        );
        expect(field.controller!.text, isEmpty);
        expect(find.text(hint), findsOneWidget);
      }
    });

    testWidgets('el teléfono se enmascara y se envía solo con dígitos', (
      tester,
    ) async {
      String? sent;
      await _pump(
        tester,
        ContactInputScreen(
          process: _step2.at(3),
          channel: ContactChannel.phone,
          onSubmit: (value) async {
            sent = value;
            return null;
          },
        ),
      );

      expect(find.text('¿Cuál es tu teléfono?'), findsOneWidget);
      expect(find.text('Debe estar a tu nombre.'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('contact_input_field')),
          matching: find.byType(TextField),
        ),
        '04141234567',
      );
      await tester.pump();
      expect(find.text('0414 123 4567'), findsOneWidget);

      await tester.tap(find.text('Enviar SMS'));
      await tester.pump();
      expect(sent, '04141234567');
    });

    Future<void> pumpCode(
      WidgetTester tester, {
      required Future<OtpCheck> Function(String) onSubmitCode,
      VoidCallback? onVerified,
    }) => _pump(
      tester,
      OtpVerificationScreen(
        process: _step2,
        channel: ContactChannel.email,
        destination: 'ma•••@correo.com',
        onSubmitCode: onSubmitCode,
        onVerified: onVerified ?? () {},
        verifiedDelay: const Duration(milliseconds: 1900),
        onChangeDestination: () {},
      ),
    );

    Future<void> typeCode(WidgetTester tester, String code) async {
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('otp_field')),
          matching: find.byType(TextField),
        ),
        code,
      );
      await tester.pump();
    }

    testWidgets('código aceptado: sello y "Correo verificado"; sigue a 1,9 s', (
      tester,
    ) async {
      var verified = 0;
      await pumpCode(
        tester,
        onSubmitCode: (_) async => const OtpAccepted(),
        onVerified: () => verified++,
      );

      expect(find.text('Ingresa el código'), findsOneWidget);
      expect(find.text('Enviado a ma•••@correo.com.'), findsOneWidget);
      expect(find.text('Reenviar código'), findsOneWidget);
      expect(find.text('Cambiar correo'), findsOneWidget);

      await typeCode(tester, '123456');
      await tester.pump();
      expect(find.byType(VerifiedSeal), findsOneWidget);
      expect(find.text('Correo verificado'), findsOneWidget);
      expect(find.byKey(const Key('otp_continue_button')), findsNothing);

      await tester.pump(const Duration(milliseconds: 1800));
      expect(verified, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(verified, 1);
      await tester.pump(const Duration(seconds: 2));

      // Al volver con el atras, se puede seguir.
      await tester.tap(find.byKey(const Key('otp_continue_button')));
      expect(verified, 2);
    });

    testWidgets('código rechazado: el mensaje va bajo las casillas', (
      tester,
    ) async {
      await pumpCode(
        tester,
        onSubmitCode: (_) async => const OtpRejected(
          'Código incorrecto',
        ),
      );

      await typeCode(tester, '000001');
      await tester.pump();
      expect(
        find.text('Código incorrecto'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('otp_error')), findsNothing);
      expect(find.byKey(const Key('otp_inline_error')), findsOneWidget);
    });
  });

  group('revisión', () {
    const step7 = ProcessStep(
      name: 'Registro de persona natural',
      step: 6,
      total: 6,
    );
    const data = OnboardingData(
      situation: AccountSituation.newUser,
      nationality: 'V',
      idNumber: '12345678',
      email: VerifiedContact(value: 'mariana@correo.com'),
      phone: VerifiedContact(value: '04141234567'),
      address: FiscalAddress(roadName: 'Av. Libertador'),
      saimeIdentity: SaimeIdentity(
        givenNames: 'MARIANA',
        surnames: 'SALAS',
      ),
    );

    final edits = <String>[];
    Widget review(OnboardingData data) => InformationReviewScreen(
      process: step7,
      data: data,
      onContinue: () => edits.add('continue'),
      onEditAddress: () => edits.add('address'),
      onEditEmail: () => edits.add('email'),
      onEditPhone: () => edits.add('phone'),
    );

    setUp(edits.clear);

    testWidgets('cuatro filas; la identidad no se toca', (tester) async {
      await _pump(tester, review(data));

      expect(find.text('Paso 6 de 6'), findsOneWidget);
      expect(find.text('Revisa tus datos'), findsOneWidget);
      expect(
        find.text('Presiona cualquier opción para corregir.'),
        findsOneWidget,
      );
      expect(find.byType(ListRow), findsNWidgets(4));
      expect(find.text('MARIANA SALAS'), findsOneWidget);
      expect(
        find.text('V-12.345.678, rostro validado con el SAIME'),
        findsOneWidget,
      );
      expect(find.text('0414 123 4567'), findsOneWidget);
      final identity = tester.widget<ListRow>(find.byType(ListRow).first);
      expect(identity.onTap, isNull);

      for (final (label, edit) in const [
        ('Correo', 'email'),
        ('Teléfono', 'phone'),
        ('Domicilio fiscal', 'address'),
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        expect(edits.last, edit);
      }
      await tester.ensureVisible(find.text('Todo está correcto'));
      await tester.tap(find.text('Todo está correcto'));
      expect(edits.last, 'continue');
    });

    List<ListRow> rowsOf(WidgetTester tester) =>
        tester.widgetList<ListRow>(find.byType(ListRow)).toList();

    testWidgets('los tres datos siguen editables', (tester) async {
      await _pump(tester, review(data));

      final rows = rowsOf(tester);
      expect(rows.first.onTap, isNull);
      for (final row in rows.skip(1)) {
        expect(row.onTap, isNotNull);
      }
    });
  });

  group('login tras el alta', () {
    Widget login({
      Future<void> Function(OnboardingCredentials)? onSubmit,
      VoidCallback? onBack,
      String initialUsername = 'jperez',
    }) => OnboardingLoginScreen(
      process: const ProcessStep(
        name: 'Registro de persona natural',
        step: 7,
        total: 7,
      ),
      initialUsername: initialUsername,
      onBack: onBack,
      onSubmit: onSubmit ?? (_) async {},
      showCaptcha: true,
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
            onChanged: onChanged,
          ),
    );

    testWidgets('sin usuario conocido, el campo muestra un placeholder', (
      tester,
    ) async {
      await _pump(tester, login(initialUsername: ''));

      expect(find.text('Tu usuario del SENIAT'), findsOneWidget);
    });

    testWidgets('usuario fijo, "Inicia sesión" y el envío con la clave', (
      tester,
    ) async {
      OnboardingCredentials? sent;
      await _pump(tester, login(onSubmit: (c) async => sent = c));

      expect(find.text('Paso 7 de 7'), findsOneWidget);
      expect(find.text('Inicia sesión'), findsOneWidget);
      expect(
        find.text('Con tu usuario y la clave que acabas de crear.'),
        findsOneWidget,
      );
      final user = tester.widget<ReadOnlyValue>(find.byType(ReadOnlyValue));
      expect(user.value, 'jperez');
      expect(find.byKey(const Key('onboarding_login_user')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('onboarding_login_password')),
        'abc12345',
      );
      await tester.enterText(
        find.byKey(const Key('login_captcha_field')),
        'ABC123',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('onboarding_login_submit')));
      await tester.pump();

      expect(sent?.username, 'jperez');
      expect(sent?.password, 'abc12345');
      expect(sent?.captchaCode, 'ABC123');
    });

    testWidgets('el atrás del sistema llama a la salida', (tester) async {
      var left = 0;
      await _pump(tester, login(onBack: () => left++));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(left, 1);
    });
  });

  group('biometría', () {
    final enrolled = BiometricEnrolled(
      BiometricCredential(id: 'c', blocked: false, createdAt: DateTime(2026)),
    );

    testWidgets('"Activar" con éxito muestra "Biometría activada" y termina '
        'a los 1,6 s', (tester) async {
      var activations = 0;
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async {
            activations++;
            return enrolled;
          },
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );

      expect(find.text('Ingresa con tu huella o tu rostro'), findsOneWidget);
      expect(find.text('Paso 1 de 7'), findsNothing);
      await tester.tap(find.text('Activar'));
      await tester.pump();
      await tester.pump();

      expect(activations, 1);
      expect(find.text('Biometría activada'), findsOneWidget);
      expect(
        find.text('Desde ahora puedes ingresar sin escribir tu clave.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 1500));
      expect(finished, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      expect(finished, isTrue);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('si se cancela, avisa y no termina', (tester) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => const BiometricEnrollCancelled(),
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );
      await tester.tap(find.text('Activar'));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          'No pudimos confirmar tu biometría. Puedes intentarlo de nuevo o '
          'continuar sin activarla.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(finished, isNull);
    });

    testWidgets('si el entorno la frena, no suma un error', (tester) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => const BiometricEnrollCancelled(),
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );
      // La hoja del chequeo ya explico el bloqueo.
      ProviderScope.containerOf(
        tester.element(find.byType(BiometricsScreen)),
      ).read(environmentCheckProvider.notifier).resolve({
        EnvironmentSignal.hooking,
      });
      await tester.tap(find.text('Activar'));
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('No pudimos confirmar'), findsNothing);
      expect(finished, isNull);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('si el registro falla, lo explica y "Ahora no" sigue', (
      tester,
    ) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => const BiometricEnrollRejected(NetworkFailure()),
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );
      await tester.tap(find.text('Activar'));
      await tester.pump();
      await tester.pump();

      expect(find.text(BiometricsScreen.rejectedMessage), findsOneWidget);
      expect(
        BiometricsScreen.rejectedMessage,
        'No pudimos activar la biometría. Puedes activarla después desde '
        'Perfil.',
      );
      expect(finished, isNull);
      await tester.tap(find.text('Ahora no'));
      expect(finished, isFalse);
    });

    testWidgets('sin biometria registrada al activar termina sin activar', (
      tester,
    ) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => const BiometricEnrollUnavailable(),
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );
      await tester.tap(find.text('Activar'));
      await tester.pump();
      await tester.pump();

      expect(finished, isFalse);
    });

    testWidgets('"Ahora no" termina sin activar', (tester) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => enrolled,
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.available),
        settle: false,
      );
      await tester.tap(find.text('Ahora no'));
      expect(finished, isFalse);
    });

    testWidgets('sin sensor termina sin mostrar la pantalla', (tester) async {
      bool? finished;
      await _pump(
        tester,
        BiometricsScreen(
          activate: () async => enrolled,
          onFinished: (value) => finished = value,
        ),
        biometrics: _Biometrics(BiometricAvailability.unsupported),
        settle: false,
      );
      expect(finished, isFalse);
      expect(find.text('Activar'), findsNothing);
    });
  });

  group('cuenta creada', () {
    const done = ProcessStep(
      name: 'Registro de persona natural',
      step: 8,
      total: 7,
    );
    const data = OnboardingData(
      situation: AccountSituation.newUser,
      createdUsername: 'jperez',
      saimeIdentity: SaimeIdentity(
        givenNames: 'MARIANA',
        surnames: 'SALAS',
      ),
    );

    testWidgets('encabezado completo, nombre real, usuario y cinco logros', (
      tester,
    ) async {
      var home = 0;
      await _pump(
        tester,
        OnboardingSuccessScreen(
          process: done,
          data: data,
          onGoHome: () => home++,
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Completado'), findsOneWidget);
      expect(find.text('Tu cuenta está lista'), findsOneWidget);
      expect(
        find.text('MARIANA, ya puedes usar todos los servicios'),
        findsOneWidget,
      );
      expect(
        tester.widget<CredentialCard>(find.byType(CredentialCard)).value,
        'jperez',
      );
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
      expect(
        find.text('Todos los datos mostrados son demostrativos'),
        findsNothing,
      );

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(OnboardingSuccessScreen), findsOneWidget);

      await tester.tap(find.text('Ir al inicio'));
      expect(home, 1);
    });

    testWidgets('done screen says Tu cuenta está activa', (tester) async {
      await _pump(
        tester,
        OnboardingSuccessScreen(
          process: done,
          data: data,
          activation: true,
          onGoHome: () {},
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Tu cuenta está activa'), findsOneWidget);
      expect(
        find.text(
          'Mariana, ya entras en la app y en el portal web con tu usuario y '
          'tu clave.',
        ),
        findsOneWidget,
      );
      final card = tester.widget<CredentialCard>(find.byType(CredentialCard));
      expect(card.label, 'Tu usuario');
      expect(
        tester.widget<AchievementList>(find.byType(AchievementList)).items,
        const [
          'Identidad confirmada',
          'Correo y teléfono verificados',
          'Domicilio fiscal confirmado',
          'Usuario y clave creados',
        ],
      );
    });

    testWidgets('done screen lists the companies without the notice', (
      tester,
    ) async {
      await _pump(
        tester,
        OnboardingSuccessScreen(
          process: done,
          data: data.copyWith(
            companies: const PersonCompanies([
              PersonCompany(
                rif: 'J000000022',
                legalName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
                role: 'SOCIO',
                activated: true,
              ),
            ]),
          ),
          activation: true,
          onGoHome: () {},
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Tus empresas'), findsOneWidget);
      expect(find.text('Vinculada'), findsOneWidget);
      expect(find.textContaining('SAREN'), findsNothing);
    });
  });
}
