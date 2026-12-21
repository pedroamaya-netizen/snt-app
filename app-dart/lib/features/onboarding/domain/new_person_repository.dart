import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/process_identity_check.dart';
import 'package:seniat/features/onboarding/domain/entities/username_check.dart';

export 'package:seniat/features/onboarding/domain/entities/process_identity_check.dart';
export 'package:seniat/features/onboarding/domain/entities/username_check.dart';

/// `code` del `400` con que el registro rechaza una certificacion que no esta
/// verificada para esta cedula y esta referencia, o cuyos datos no se pueden
/// leer (PRE y produccion desde el 2026-11-30; tambien al confirmar la
/// identidad). El proceso no tiene arreglo: se vuelve al inicio.
const identityDataInvalidCode = 'ONBOARDING_NEW_PERSON_IDENTITY_DATA_INVALID';

/// `true` si [failure] es el rechazo de [identityDataInvalidCode].
bool isIdentityDataInvalid(Failure failure) =>
    failure.code == identityDataInvalidCode;

/// "Soy nuevo": inscripcion de una persona natural que no esta en el padron
/// (`/api/onboarding/process/new-person`, guia de backend del 2026-11-08).
///
/// El orden lo hace cumplir el servidor: abrir con el captcha, rostro con la
/// referencia del proceso, identidad, correo y telefono (con los
/// `contacts/*` de `OnboardingSessionRepository`), registro del domicilio y
/// cierre con la clave, que asigna el RIF y devuelve la sesion.
///
/// La app **nunca manda datos personales**: el servidor los toma de la
/// certificacion del SAIME. **Nunca lanza.** Una sesion vencida llega como
/// `ValidationFailure` marcada con `expiredSessionField`.
abstract interface class NewPersonRepository {
  /// Abre (o retoma) el proceso de [document] y consume [captchaToken], que
  /// va solo si el backend lo pidio (captcha por riesgo, 2026-11-23).
  /// Cualquier fallo puede traer `Failure.captchaRequired`.
  Future<Result<NewPersonOpening>> open({
    required IdentityDocument document,
    String? captchaToken,
  });

  /// Crea la verificacion facial atada a [referenceCode] y devuelve el
  /// codigo que abre la camara.
  Future<Result<String>> startFaceCheck({
    required IdentityDocument document,
    required String referenceCode,
  });

  /// Pregunta si el rostro quedo aprobado. Se repite mientras responda
  /// [ProcessIdentityPending].
  Future<Result<ProcessIdentityCheck>> confirmIdentity(String sessionToken);

  /// Guarda el domicilio fiscal, la nacionalidad de una cedula `E` y los
  /// [personalData] que completan lo que SAIME no devolvio. Reenviarlo
  /// reemplaza el anterior.
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  });

  /// Pregunta si [username] sirve, antes del cierre.
  ///
  /// El servidor admite 30 consultas por cedula en la hora. Un fallo (el tope
  /// incluido) solo dice que no se pudo revisar: no impide cerrar.
  Future<Result<UsernameCheck>> checkUsername({
    required String sessionToken,
    required String username,
  });

  /// Cierra con [username] y [password]: asigna el RIF, crea la cuenta y
  /// abre la sesion. Si el usuario ya existe, [NewPersonUsernameTaken]; si no
  /// cumple las reglas, [NewPersonUsernameInvalid].
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  });

  /// Lee el estado tras un cierre sin respuesta clara: dice si la cuenta
  /// quedo creada, si el RIF quedo sin cuenta o si se puede volver a
  /// intentar.
  Future<NewPersonCompletion> settle(String sessionToken);
}

/// Desenlace de abrir el proceso.
sealed class NewPersonOpening {
  const NewPersonOpening();
}

/// Abierto: la persona no esta en el padron.
final class NewPersonOpened extends NewPersonOpening {
  /// Crea el desenlace.
  const NewPersonOpened({
    required this.sessionToken,
    required this.referenceCode,
    this.expiresAt,
  });

  /// Token del proceso, de 30 minutos. Sirve tambien en `contacts/*`.
  final String sessionToken;

  /// Referencia de la certificacion del SAIME (`N-NP-...`).
  final String referenceCode;

  /// Apertura mas 30 minutos.
  final DateTime? expiresAt;

  @override
  String toString() => 'NewPersonOpened(<oculto>)';
}

/// La cedula ya tiene RIF y usuario (409 `already_completed`): entra por el
/// login.
final class NewPersonHasAccount extends NewPersonOpening {
  /// Crea el desenlace.
  const NewPersonHasAccount();
}

/// Desenlace de guardar el domicilio.
sealed class NewPersonRegistration {
  const NewPersonRegistration();
}

/// Guardado: sigue la clave.
final class NewPersonRegistrationSaved extends NewPersonRegistration {
  /// Crea el desenlace.
  const NewPersonRegistrationSaved();
}

/// El RIF ya existe y la cuenta no (409 `rif_without_account` con
/// `nextAction: COMPLETE`): la fila quedo `READY_TO_REGISTER` y la cuenta se
/// crea con `completion` y la clave, sin `signup` (guia de backend,
/// 2026-11-11).
final class NewPersonRegistrationRifWithoutAccount
    extends NewPersonRegistration {
  /// Crea el desenlace.
  const NewPersonRegistrationRifWithoutAccount(this.rif);

  /// RIF sin separadores.
  final String rif;
}

/// Al SAIME le falto un dato personal obligatorio y el cuerpo no lo trajo
/// (400 `onboarding.new_person.field_required`): no se guardo nada. Se pide
/// [field] y se reenvia el mismo domicilio con los datos personales.
final class NewPersonRegistrationMissingPersonalData
    extends NewPersonRegistration {
  /// Crea el desenlace.
  const NewPersonRegistrationMissingPersonalData(this.field);

  /// Nombre del campo en el cuerpo (`birthDate`, `civilState`…).
  final String field;
}

/// Desenlace del cierre.
sealed class NewPersonCompletion {
  const NewPersonCompletion();
}

/// Cuenta creada con su RIF. [session] es `null` si la clave quedo creada
/// pero el servidor no pudo iniciar la sesion: la persona entra por el login.
final class NewPersonCompleted extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonCompleted({this.rif, this.session, this.username});

  /// RIF asignado, sin separadores. `null` solo sin sesion.
  final String? rif;

  /// Usuario de la cuenta, si el servidor lo mando (contrato propuesto).
  final String? username;

  /// Sesion de la cuenta nueva.
  final AuthTokens? session;
}

/// El usuario elegido ya existe (409): la persona elige otro, con las
/// [suggestions] del servidor.
final class NewPersonUsernameTaken extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonUsernameTaken({this.suggestions = const []});

  /// Usuarios libres que propone el servidor.
  final List<String> suggestions;
}

/// El usuario elegido no cumple las reglas del servidor (400): de 6 a 20
/// letras o numeros, sin la cedula.
final class NewPersonUsernameInvalid extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonUsernameInvalid();
}

/// El servidor ya no tiene el domicilio vigente (cambio un contacto o no se
/// guardo): hay que reenviar el registro y volver a cerrar.
final class NewPersonAddressStale extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonAddressStale(this.message);

  /// Texto del servidor.
  final String message;
}

/// No se sabe si se completo: no hay que reintentar a ciegas.
final class NewPersonCompletionUncertain extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonCompletionUncertain(this.message);

  /// Texto para mostrar.
  final String message;
}

/// Cualquier otro rechazo o fallo, con el texto del servidor.
final class NewPersonCompletionFailed extends NewPersonCompletion {
  /// Crea el desenlace.
  const NewPersonCompletionFailed(this.failure);

  /// El fallo a mostrar.
  final Failure failure;
}
