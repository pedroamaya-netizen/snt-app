import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';

/// Mensaje del codigo incorrecto de [demoOtpCheck].
const demoWrongCodeMessage = 'Código incorrecto — verifica e intenta de nuevo';

/// Comprobacion para montar `OtpVerificationScreen` sin servidor.
///
/// Solo existe en los tests: en la app, todo OTP se comprueba contra el
/// servidor. Se puede reintentar, y si el codigo es
/// [OnboardingDemoSource.demoOtp] llama a [onVerified], que devuelve `null` o
/// el error de guardado.
Future<OtpCheck> Function(String code) demoOtpCheck(
  Future<String?> Function() onVerified,
) => (code) async {
  await Future<void>.delayed(const Duration(milliseconds: 400));
  if (code != OnboardingDemoSource.demoOtp) {
    return const OtpRejected(demoWrongCodeMessage);
  }
  final error = await onVerified();
  return error == null ? const OtpAccepted() : OtpSaveFailed(error);
};
