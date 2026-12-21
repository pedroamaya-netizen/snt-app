import 'package:seniat/core/error/failure.dart';

/// Paso que falta de la inscripcion, segun el servidor.
///
/// La navegacion se decide con esto y no con los booleanos de cada contacto:
/// si el orden cambia del lado del servidor, la app no se entera y sigue
/// funcionando.
enum OnboardingNextStep {
  /// Falta confirmar el correo.
  confirmEmail,

  /// Falta confirmar el telefono movil.
  confirmPhone,

  /// Los dos contactos estan anotados: se puede abrir el expediente.
  readyToRegister,

  /// Un valor que esta version de la app no conoce. Se trata como
  /// [confirmEmail], que es el comienzo seguro.
  unknown,
}

/// Canal por el que se confirma un contacto.
enum VerificationChannel {
  /// Correo electronico.
  email,

  /// Telefono movil, por SMS.
  sms,
}

/// Estado de un contacto dentro de la inscripcion.
///
/// [confirmed] significa **"se le mando un codigo"**, no "esta confirmado": el
/// servidor anota el contacto al enviar y no persiste la validacion. Por eso
/// la app lleva su propio estado (`VerifiedContact.codeAccepted`).
class SessionContact {
  /// Crea el contacto.
  const SessionContact({required this.confirmed, this.masked, this.value});

  /// Si ya se le envio un codigo a este contacto.
  final bool confirmed;

  /// El contacto enmascarado (`****@dominio.com`, `*********567`).
  final String? masked;

  /// El contacto completo, para precargar el campo. Lo recibe solo quien
  /// tiene el token de la sesion.
  final String? value;
}

/// Sesion de inscripcion de `auth-service` (`/api/onboarding/session`).
///
/// Solo existe sobre una cedula que ya paso la verificacion facial de SAIME.
/// Dura 12 horas y perderla no pierde el tramite: reabrir con la misma cedula
/// lo retoma.
class OnboardingSession {
  /// Crea la sesion.
  const OnboardingSession({
    required this.token,
    required this.expiresAt,
    required this.email,
    required this.phone,
    required this.nextStep,
  });

  /// Token opaco de la sesion. Va en el cuerpo o como query param, **nunca**
  /// en `Authorization`.
  final String token;

  /// Vencimiento de la sesion, si el servidor lo informo.
  final DateTime? expiresAt;

  /// Estado del correo.
  final SessionContact email;

  /// Estado del telefono.
  final SessionContact phone;

  /// Paso que falta.
  final OnboardingNextStep nextStep;

  /// Copia con otro [nextStep], el que devuelve validar un codigo.
  OnboardingSession withNextStep(OnboardingNextStep step) => OnboardingSession(
    token: token,
    expiresAt: expiresAt,
    email: email,
    phone: phone,
    nextStep: step,
  );

  // El token autoriza a seguir el tramite: no se imprime.
  @override
  String toString() => 'OnboardingSession(<oculto>, $nextStep)';
}

/// Codigo emitido a un contacto, pendiente de validar.
class OtpChallenge {
  /// Crea el desafio.
  const OtpChallenge({
    required this.verificationId,
    required this.channel,
    required this.maskedDestination,
    required this.expiresAt,
    this.attemptsLeft,
  });

  /// Identificador opaco que consume la validacion.
  final String verificationId;

  /// Canal por el que se envio.
  final VerificationChannel channel;

  /// Destino enmascarado, para que el dueno lo reconozca.
  final String maskedDestination;

  /// Cuando vence el codigo (5 minutos desde el envio).
  final DateTime? expiresAt;

  /// Intentos que admite, o `null` si no se sabe.
  final int? attemptsLeft;

  /// El mismo codigo despues de un intento fallido.
  OtpChallenge withAttemptsLeft(int? left) => OtpChallenge(
    verificationId: verificationId,
    channel: channel,
    maskedDestination: maskedDestination,
    expiresAt: expiresAt,
    attemptsLeft: left,
  );

  @override
  String toString() => 'OtpChallenge($channel, $maskedDestination)';
}

/// Por que un contacto no sirve.
enum ContactUnavailableReason {
  /// No tiene forma de correo ni de celular venezolano.
  invalidFormat,

  /// Dominio de correo temporal.
  disposableDomain,

  /// Ya figura en otro contribuyente o en otra inscripcion en curso.
  alreadyLinked,

  /// Un motivo que esta version de la app no conoce.
  unknown,
}

/// Si un contacto se puede usar, consultado antes de gastar un mensaje.
class ContactAvailability {
  /// El contacto sirve.
  const ContactAvailability.available() : reason = null;

  /// El contacto no sirve, por [reason].
  const ContactAvailability.unavailable(ContactUnavailableReason this.reason);

  /// Motivo del rechazo, o `null` si sirve.
  final ContactUnavailableReason? reason;

  /// `true` si se puede usar.
  bool get isAvailable => reason == null;
}

/// Contribuyente que ya figura en el padron, segun `01-identificacion`.
///
/// Son los unicos tres campos que el servidor devuelve: el recorte esta en
/// su SQL.
class IdentifiedTaxpayer {
  /// Crea el contribuyente.
  const IdentifiedTaxpayer({
    required this.givenName,
    required this.surname,
    required this.rif,
  });

  /// Nombres.
  final String givenName;

  /// Apellidos.
  final String surname;

  /// RIF asignado.
  final String rif;

  // Son datos personales: no se imprimen.
  @override
  String toString() => 'IdentifiedTaxpayer(<oculto>)';
}

/// Lo que `auth-service` sabe de una cedula antes de abrir la sesion
/// (`POST /api/onboarding/identification`).
///
/// Dos criterios independientes, y las cuatro combinaciones ocurren: si la
/// cedula esta en el padron ([registered]) y si ya paso la verificacion
/// facial ([verified]).
///
/// **[taxpayer] nulo no significa que no este en el padron**: solo viaja con
/// los dos criterios en `true`, porque el nombre y el RIF exigen la
/// verificacion. Quien esta en el padron sin verificarse llega con
/// `registered: true` y sin [taxpayer] (guia de backend, `01-identificacion`).
class IdentityLookup {
  /// Crea la consulta.
  const IdentityLookup({
    required this.registered,
    required this.verified,
    this.taxpayer,
  });

  /// Si la cedula existe como contribuyente en el padron.
  final bool registered;

  /// Si paso la verificacion facial del onboarding.
  final bool verified;

  /// Nombre y RIF. Solo llega con [registered] y [verified] en `true`.
  final IdentifiedTaxpayer? taxpayer;

  /// `true` si la cedula ya esta inscrita en el RIF.
  bool get isRegistered => registered;
}

/// Desenlace de intentar abrir la sesion con un captcha.
sealed class SessionOpening {
  const SessionOpening();
}

/// La cedula ya esta inscrita en el RIF: no se abre sesion, se entra con el
/// usuario SENIAT. Solo lo produce el primer paso de "soy nuevo".
final class SessionAlreadyRegistered extends SessionOpening {
  /// Crea el desenlace.
  const SessionAlreadyRegistered();
}

/// La sesion quedo abierta (o retomada).
final class SessionOpened extends SessionOpening {
  /// Crea el desenlace con el paso que falta.
  const SessionOpened(this.nextStep);

  /// Paso que falta, segun el servidor.
  final OnboardingNextStep nextStep;
}

/// La cedula todavia no paso la verificacion facial (o no existe: el
/// servidor no los distingue a proposito).
final class SessionNotVerified extends SessionOpening {
  /// Crea el desenlace.
  const SessionNotVerified();
}

/// El codigo del captcha no coincide con la imagen. El desafio sigue vivo.
final class SessionOpeningWrongCaptcha extends SessionOpening {
  /// Crea el desenlace.
  const SessionOpeningWrongCaptcha();
}

/// Cualquier otro fallo: red, tope de intentos, servidor caido.
final class SessionOpeningFailed extends SessionOpening {
  /// Crea el desenlace con [failure].
  const SessionOpeningFailed(this.failure);

  /// El fallo a mostrar.
  final Failure failure;
}

/// Clave de `ValidationFailure.fieldErrors` con la que el repositorio marca
/// una sesion vencida o inexistente.
///
/// `Failure` es `sealed` y no se puede extender desde una feature; marcar el
/// campo es el mismo recurso que usa el login con `fieldErrors['captcha']`.
const expiredSessionField = 'sessionToken';

/// `true` si [failure] dice que la sesion de onboarding ya no sirve.
bool isExpiredSession(Failure failure) =>
    failure is ValidationFailure &&
    failure.fieldErrors.containsKey(expiredSessionField);
