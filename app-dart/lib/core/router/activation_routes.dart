/// «Activa tu cuenta» (diseno del 26/11): la cedula decide el recorrido.
///
/// Una sola llamada a la entrada unica (`/api/onboarding/process/entry`,
/// B-34) dice el caso y abre su proceso: la reactivacion o «Soy nuevo». Con
/// `USE_FAKE_AUTH` no hay entrada y se encadenan las aperturas simuladas.
/// Vive en el router porque junta dos features.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/screens/activate_account_screen.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';

/// La pantalla de la cedula, en `/activate`.
///
/// Se llega empujada encima del login (la tarjeta del login o «Activar» de
/// la bienvenida), asi que volver e «Inicia sesión» la cierran. Sin nada
/// debajo van al login.
Widget activateAccountScreen(BuildContext context, GoRouterState state) =>
    Consumer(
      builder: (context, ref, _) {
        void toLogin() =>
            context.canPop() ? context.pop() : context.go(Routes.login);
        return ActivateAccountScreen(
          requiresCaptcha: ref.watch(captchaGateProvider),
          onBack: toLogin,
          onSignIn: toLogin,
          onContinue: (letter, number, captcha) =>
              activateWithCedula(context, ref, letter, number, captcha),
        );
      },
    );

/// Abre el recorrido de la cedula [letter]-[number] y lo empuja.
///
/// Devuelve el error a mostrar en la cedula, con su lugar (ver
/// [_errorFor]), o `null` si siguio. Nada de la
/// cuenta se muestra antes del rostro: «ya activa» y «sin RIF» son lo unico
/// que se dice con la cedula sola.
Future<ActivateAccountError?> activateWithCedula(
  BuildContext context,
  WidgetRef ref,
  String letter,
  String number,
  String captchaCode,
) async {
  // La pantalla de «ya activa» y el rostro de la reactivacion leen este
  // flujo: arranca siempre, aunque la cedula vaya a «Soy nuevo».
  final flow = ref.read(accountRecoveryFlowProvider.notifier)
    ..start(reactivating: true);
  if (!flow.usesActivationEntry) {
    return _activateWithoutEntry(context, ref, letter, number, captchaCode);
  }

  final error = await flow.openActivation(letter, number, captchaCode);
  if (!context.mounted) return null;
  if (error != null) return _errorFor(error, flow.openRejection);
  switch (flow.activationEntry) {
    case ActivationPortalAccount():
      unawaited(context.push(AccountRecoveryRoutes.liveness));
    case ActivationNewPerson(
      :final sessionToken,
      :final referenceCode,
      :final expiresAt,
    ):
      // La entrada ya abrio el proceso: «Soy nuevo» lo toma sin abrir otro
      // ni gastar un captcha.
      _newPersonOnboarding(ref, letter, number).adoptNewPersonSession(
        NewPersonOpened(
          sessionToken: sessionToken,
          referenceCode: referenceCode,
          expiresAt: expiresAt,
        ),
      );
      unawaited(context.push(_newPersonLiveness));
    case ActivationAlreadyActive():
      unawaited(context.push(AccountRecoveryRoutes.alreadyActive));
    case ActivationInRegistryWithoutRif():
      unawaited(context.push(AccountRecoveryRoutes.withoutRif));
    case null:
      break;
  }
  return null;
}

/// El lugar de [message] segun [reason]: el captcha, la cedula o el aviso.
ActivateAccountError _errorFor(String message, RecoveryRejection? reason) =>
    ActivateAccountError(
      message,
      field: switch (reason) {
        RecoveryRejection.captcha ||
        RecoveryRejection.captchaRequired => ActivateErrorField.captcha,
        RecoveryRejection.invalidDocument => ActivateErrorField.cedula,
        _ => ActivateErrorField.form,
      },
    );

/// La cadena de `USE_FAKE_AUTH`: la reactivacion simulada y, si no hay
/// cuenta que reactivar, «Soy nuevo». Sin backend no hay captcha que gastar
/// dos veces.
Future<ActivateAccountError?> _activateWithoutEntry(
  BuildContext context,
  WidgetRef ref,
  String letter,
  String number,
  String captchaCode,
) async {
  final flow = ref.read(accountRecoveryFlowProvider.notifier);
  final error = await flow.open(letter, number, captchaCode);
  if (!context.mounted) return null;
  switch (flow.openRejection) {
    case RecoveryRejection.alreadyActive:
      unawaited(context.push(AccountRecoveryRoutes.alreadyActive));
      return null;
    case RecoveryRejection.documentNotFound:
      return _startNewPerson(context, ref, letter, number);
    case _:
      if (error != null) return _errorFor(error, flow.openRejection);
      unawaited(context.push(AccountRecoveryRoutes.liveness));
      return null;
  }
}

/// Rostro de «Soy nuevo».
final String _newPersonLiveness = OnboardingRoutes.pathFor(
  OnboardingRoutes.liveness,
  AccountSituation.newUser,
);

/// «Soy nuevo» de una persona natural con la cedula [letter]-[number].
Onboarding _newPersonOnboarding(WidgetRef ref, String letter, String number) =>
    ref.read(onboardingProvider.notifier)
      ..selectProfile(AccountProfile.natural)
      ..selectSituation(AccountSituation.newUser)
      ..setValidatedIdNumber(nationality: letter, idNumber: number);

Future<ActivateAccountError?> _startNewPerson(
  BuildContext context,
  WidgetRef ref,
  String letter,
  String number,
) async {
  final outcome = await _newPersonOnboarding(ref, letter, number)
      .startNewAccount(
        document: IdentityDocument.fromParts(
          nationality: letter,
          number: number,
        ),
      );
  if (!context.mounted) return null;
  switch (outcome) {
    case SessionOpened():
      unawaited(context.push(_newPersonLiveness));
      return null;
    case SessionAlreadyRegistered():
      unawaited(context.push(AccountRecoveryRoutes.alreadyActive));
      return null;
    case SessionOpeningWrongCaptcha():
      return const ActivateAccountError(
        Onboarding.wrongCaptchaMessage,
        field: ActivateErrorField.captcha,
      );
    case SessionNotVerified():
      return const ActivateAccountError(
        missingDocumentMessage,
        field: ActivateErrorField.cedula,
      );
    case SessionOpeningFailed(:final failure):
      return ActivateAccountError(failure.message);
  }
}
