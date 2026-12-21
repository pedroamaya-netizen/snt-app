import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

/// Texto para cada motivo por el que un contacto no sirve.
///
/// Cada uno se corrige distinto: un dedazo, otro tipo de correo, u otro dato
/// porque ese ya es de alguien mas.
String contactUnavailableMessage(
  ContactUnavailableReason reason,
  VerificationChannel channel,
) => switch (reason) {
  ContactUnavailableReason.invalidFormat => switch (channel) {
    VerificationChannel.email => 'El formato del correo no es válido.',
    VerificationChannel.sms =>
      'Ingresa un celular venezolano (0412, 0414, 0416, 0422, 0424 o 0426).',
  },
  ContactUnavailableReason.disposableDomain =>
    'No se aceptan correos temporales. Usa uno personal o de trabajo.',
  ContactUnavailableReason.alreadyLinked =>
    'Este dato ya está asociado a otro contribuyente.',
  ContactUnavailableReason.unknown => 'No pudimos validar este dato.',
};
