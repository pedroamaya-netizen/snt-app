import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository_impl.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/onboarding/data/identity_verification_repository_impl.dart';
import 'package:seniat/features/onboarding/data/legal_onboarding_repository_impl.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/contact_verification_messages.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';

/// Formas de usted que aparecian en los mensajes de este camino. Desde el
/// diseno del 12/11 toda la app va en tuteo.
final _usted = RegExp(
  r'\b(usted|le|intente|revise|revíselo|comuníquese|pídale|ingrese|use|'
  r'refrésquelo|actívele|pidió|editaba|vuelva|espere|envíela|pida)\b',
  caseSensitive: false,
);

void main() {
  test('los mensajes del flujo de empresa van en tuteo', () {
    final messages = [
      ApiSarenRepository.unavailableMessage,
      ApiLegalOnboardingRepository.inscriptionRejectedMessage,
      CompanyOnboarding.notCompanyAccountMessage,
      CompanyOnboarding.identifyAgainMessage,
      CompanyOnboarding.reloadDataMessage,
      CompanyOnboarding.inscriptionInProgressMessage,
      CompanyOnboarding.inscriptionExpiredMessage,
      CompanyOnboarding.inscriptionSlowMessage,
      for (final check in CompanyOperatorCheck.values)
        ?CompanyOnboarding.operatorRejectionMessage(
          check,
          companyName: 'EXICOL',
          document: 'V-12345678',
        ),
    ];

    for (final message in messages) {
      expect(_usted.hasMatch(message), isFalse, reason: message);
    }
  });

  test('los mensajes del camino de actualización van en tuteo', () {
    final messages = [
      ApiTaxpayerUpdateRepository.forbiddenMessage,
      ApiTaxpayerUpdateRepository.missingFiscalAddressMessage,
      ApiTaxpayerUpdateRepository.conflictMessage,
      AuthNotifier.wrongCaptchaMessage,
      AuthNotifier.missingCaptchaMessage,
      PasswordRecoveryFlow.noResendsLeftMessage,
      IdentityVerificationRepositoryImpl.invalidDocumentMessage,
      IdentityVerificationRepositoryImpl.unavailableMessage,
      IdentityVerificationRepositoryImpl.clockSkewMessage,
      for (final reason in ContactUnavailableReason.values)
        for (final channel in VerificationChannel.values)
          contactUnavailableMessage(reason, channel),
    ];

    for (final message in messages) {
      expect(_usted.hasMatch(message), isFalse, reason: message);
    }
  });
}
