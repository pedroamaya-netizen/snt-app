import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

void main() {
  group('RecoveryRejection.end', () {
    // Mapa completo y no solo los casos terminales: agregar un rechazo sin
    // decidir si corta el flujo tiene que romper este test.
    const expected = <RecoveryRejection, RecoveryEnd?>{
      RecoveryRejection.captcha: null,
      // Se sigue en la misma pantalla, ahora con el captcha.
      RecoveryRejection.captchaRequired: null,
      RecoveryRejection.companyAccount: null,
      RecoveryRejection.cannotStart: null,
      RecoveryRejection.noQuestions: null,
      RecoveryRejection.wrongAnswers: null,
      RecoveryRejection.noContact: null,
      RecoveryRejection.waitBeforeResend: null,
      RecoveryRejection.tooManyCodes: RecoveryEnd.tooManyCodes,
      RecoveryRejection.otpUnavailable: RecoveryEnd.assistedChannel,
      RecoveryRejection.deliveryFailed: null,
      RecoveryRejection.deliveryUncertain: null,
      RecoveryRejection.wrongCode: null,
      RecoveryRejection.codeExpired: null,
      RecoveryRejection.accountsUnavailable: RecoveryEnd.assistedChannel,
      RecoveryRejection.sameAsCurrent: null,
      RecoveryRejection.sessionExpired: RecoveryEnd.expired,
      RecoveryRejection.tooManyAttempts: RecoveryEnd.expired,
      RecoveryRejection.documentNotFound: null,
      RecoveryRejection.channelMismatch: null,
      RecoveryRejection.cannotVerifyIdentity: RecoveryEnd.assistedChannel,
      RecoveryRejection.passwordRules: null,
      RecoveryRejection.passwordMismatch: null,
      RecoveryRejection.credentialsDiverged: RecoveryEnd.assistedChannel,
      RecoveryRejection.updateFailed: null,
      RecoveryRejection.userNotOwned: null,
      RecoveryRejection.alreadyActive: null,
      RecoveryRejection.contactsPending: null,
      RecoveryRejection.needsReactivation: null,
      RecoveryRejection.outcomeUncertain: null,
      // Se sigue en la misma pantalla, con el captcha.
      RecoveryRejection.companySession: null,
      // Inscripcion en curso (B-34): se queda en la cedula con el texto.
      RecoveryRejection.processBusy: null,
      // Domicilio rechazado (B-36): se corrige o se reintenta en el paso.
      RecoveryRejection.addressRejected: null,
      // Documento invalido: se corrige en la cedula.
      RecoveryRejection.invalidDocument: null,
    };

    test('every rejection decides whether it ends the flow', () {
      expect(
        RecoveryRejection.values.toSet(),
        expected.keys.toSet(),
        reason: 'un rechazo nuevo necesita su fila en este mapa',
      );
      for (final rejection in RecoveryRejection.values) {
        expect(rejection.end, expected[rejection], reason: rejection.name);
      }
    });
  });
}
