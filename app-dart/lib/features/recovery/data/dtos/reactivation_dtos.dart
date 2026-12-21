import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';

part 'reactivation_dtos.freezed.dart';
part 'reactivation_dtos.g.dart';

/// Cuerpo de `POST /api/onboarding/process`.
@freezed
abstract class OpenProcessRequestDto with _$OpenProcessRequestDto {
  /// Crea el request.
  const factory OpenProcessRequestDto({
    /// Letra, guion y documento: `V-12345678`.
    required String identificationSerial,

    /// Token del captcha ya verificado. El servidor lo consume. Viaja solo
    /// si el backend lo pidio (captcha por riesgo): en la reactivacion desde
    /// el 2026-11-23 y en «Recuperar mis datos» desde el 2026-11-24.
    @JsonKey(includeIfNull: false) String? captchaToken,

    /// `CI`: cedula con su letra.
    @Default('CI') String identificationCode,
  }) = _OpenProcessRequestDto;

  /// Deserializa desde JSON.
  factory OpenProcessRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OpenProcessRequestDtoFromJson(json);
}

/// Cuerpo de `POST /api/onboarding/process/legal` y
/// `POST /api/recovery/open/legal` (backend `fde0049d`, 2026-11-17): la
/// apertura desde el acceso de una empresa ya identificada, con su
/// `legalSessionToken` en lugar del captcha. La respuesta es la misma.
@freezed
abstract class OpenLegalProcessRequestDto with _$OpenLegalProcessRequestDto {
  /// Crea el request.
  const factory OpenLegalProcessRequestDto({
    /// Token de `identification-company`. Cada uno admite 10 aperturas, y
    /// cada empresa 20 por hora.
    required String legalSessionToken,

    /// Letra, guion y documento: `V-12345678`.
    required String identificationSerial,

    /// `CI`: cedula con su letra.
    @Default('CI') String identificationCode,
  }) = _OpenLegalProcessRequestDto;

  /// Deserializa desde JSON.
  factory OpenLegalProcessRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OpenLegalProcessRequestDtoFromJson(json);
}

/// Respuesta 200 de `POST /api/onboarding/process`.
///
/// `hasRif` siempre es `true` y `onboardingDone` siempre `false` en un 200;
/// no se mapean.
@freezed
abstract class OpenProcessDto with _$OpenProcessDto {
  /// Crea el DTO.
  const factory OpenProcessDto({
    /// Token del proceso, de 30 minutos.
    required String sessionToken,

    /// Referencia de la certificacion de identidad (`N-` o `T-` y un UUID).
    required String referenceCode,

    /// Apertura mas 30 minutos, en ISO 8601.
    String? expiresAt,
  }) = _OpenProcessDto;

  /// Deserializa desde JSON.
  factory OpenProcessDto.fromJson(Map<String, dynamic> json) =>
      _$OpenProcessDtoFromJson(json);
}

/// Respuesta 200 de `POST /api/onboarding/process/entry` (B-34, backend
/// `d5fcc6c8`): el caso de la cedula y, si abrio un proceso, su token.
///
/// Sin proceso (`ALREADY_ACTIVE`, `IN_REGISTRY_WITHOUT_RIF`) solo viene el
/// caso. El mapeo a `ActivationEntry` rechaza un caso con proceso sin token.
@freezed
abstract class ProcessEntryDto with _$ProcessEntryDto {
  /// Crea el DTO.
  const factory ProcessEntryDto({
    /// `PORTAL_ACCOUNT`, `NEW_PERSON`, `ALREADY_ACTIVE` o
    /// `IN_REGISTRY_WITHOUT_RIF`. `case` es palabra reservada en Dart.
    @JsonKey(name: 'case') required String entryCase,

    /// Token del proceso, de 30 minutos. Solo con proceso.
    String? sessionToken,

    /// Referencia de la certificacion del rostro. Solo con proceso.
    String? referenceCode,

    /// Apertura mas 30 minutos, en ISO 8601.
    String? expiresAt,
  }) = _ProcessEntryDto;

  /// Deserializa desde JSON.
  factory ProcessEntryDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessEntryDtoFromJson(json);
}

/// Flujo que inicia la certificacion: el backend lo traduce al codigo de
/// operacion de BCS. Es obligatorio desde `a88b08b6` (develop, 2026-11-13);
/// sin el, `POST /api/saime/certifications` responde 400.
///
/// `REGISTRATION` no esta aca: lo manda "Soy nuevo", que arma su propio
/// cuerpo (`certificationBody` en onboarding).
enum CertificationOperation {
  /// Reactivacion y onboarding pendiente (`/api/onboarding/process`).
  @JsonValue('ONBOARDING')
  onboarding,

  /// "Recuperar mis datos" (`/api/recovery`).
  @JsonValue('DATA_RECOVERY')
  dataRecovery,
}

/// Cuerpo de `POST /api/saime/certifications`.
@freezed
abstract class StartCertificationRequestDto
    with _$StartCertificationRequestDto {
  /// Crea el request.
  const factory StartCertificationRequestDto({
    /// `V-12345678`.
    required String identificationSerial,

    /// La referencia que devolvio abrir el proceso, sin tocarla.
    required String referenceCode,

    /// El flujo. Sin valor por defecto, como en el backend: un proceso
    /// nuevo que lo olvide no compila.
    required CertificationOperation operation,

    /// `CI`: cedula con su letra.
    @Default('CI') String identificationCode,
  }) = _StartCertificationRequestDto;

  /// Deserializa desde JSON.
  factory StartCertificationRequestDto.fromJson(Map<String, dynamic> json) =>
      _$StartCertificationRequestDtoFromJson(json);
}

/// Respuesta de `POST /api/saime/certifications`: solo interesa el codigo,
/// que abre la camara del SDK.
@freezed
abstract class CertificationDto with _$CertificationDto {
  /// Crea el DTO.
  const factory CertificationDto({
    required String code,
    String? status,
  }) = _CertificationDto;

  /// Deserializa desde JSON.
  factory CertificationDto.fromJson(Map<String, dynamic> json) =>
      _$CertificationDtoFromJson(json);
}

/// Cuerpo que solo lleva el token del proceso (`process/identity`).
@freezed
abstract class ProcessTokenRequestDto with _$ProcessTokenRequestDto {
  /// Crea el request.
  const factory ProcessTokenRequestDto({
    required String sessionToken,
  }) = _ProcessTokenRequestDto;

  /// Deserializa desde JSON.
  factory ProcessTokenRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessTokenRequestDtoFromJson(json);
}

/// Un contacto del proceso: `{ confirmed, masked, value }`. Sin contacto en
/// el padron, `masked` y `value` vienen en `null`.
@freezed
abstract class ProcessContactDto with _$ProcessContactDto {
  /// Crea el DTO.
  const factory ProcessContactDto({
    @Default(false) bool confirmed,
    String? masked,
    String? value,
  }) = _ProcessContactDto;

  /// Deserializa desde JSON.
  factory ProcessContactDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessContactDtoFromJson(json);
}

/// Lo que la identidad de un proceso sabe decir de la persona.
///
/// La reactivacion manda los contactos como objetos y `/api/recovery` como
/// texto plano: cada DTO hace su propia conversion.
// Una interfaz y no una funcion suelta: la implementan dos DTO de freezed y
// el repositorio comun la recibe sin saber de cual proceso viene.
// ignore: one_member_abstracts
abstract interface class IdentityPersonDto {
  /// La persona. Un contacto que el padron no tiene queda vacio: la persona
  /// escribe uno nuevo.
  RecoveredPerson toPerson();
}

/// Respuesta 200 de `POST /api/onboarding/process/identity`.
@freezed
abstract class ProcessIdentityDto
    with _$ProcessIdentityDto
    implements IdentityPersonDto {
  /// Crea el DTO.
  const factory ProcessIdentityDto({
    /// RIF del padron, sin separadores (`V178555506`).
    required String rif,

    /// Nombre que devolvio el proveedor. `null` si no mando datos
    /// biograficos; en dev es el de muestra del proveedor.
    String? fullName,

    /// Usuario de la cuenta (contrato propuesto del 2026-11-12). `null`
    /// mientras backend no lo devuelva.
    String? username,
    ProcessContactDto? email,
    ProcessContactDto? phone,

    /// Empresas de la persona (B-35, backend `d5fcc6c8`). `null` si no se
    /// pudieron leer o la identidad ya estaba confirmada.
    @JsonKey(fromJson: PersonCompanies.fromJson, includeToJson: false)
    PersonCompanies? companies,
  }) = _ProcessIdentityDto;

  /// Deserializa desde JSON.
  factory ProcessIdentityDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessIdentityDtoFromJson(json);

  const ProcessIdentityDto._();

  @override
  RecoveredPerson toPerson() => RecoveredPerson(
    fullName: fullName?.trim() ?? '',
    rif: normalizeDocument(rif),
    email: email?.value?.trim() ?? '',
    phone: phone?.value?.trim() ?? '',
    username: _usernameOf(username),
    companies: companies,
  );
}

/// Respuesta 200 de `POST /api/recovery/identity`. A diferencia de la
/// reactivacion, los contactos vienen como texto plano.
///
/// `nextStep` y `expiresAt` no se mapean: el orden de los pasos lo lleva la
/// app por los contactos que ya confirmo.
@freezed
abstract class RecoveryIdentityDto
    with _$RecoveryIdentityDto
    implements IdentityPersonDto {
  /// Crea el DTO.
  const factory RecoveryIdentityDto({
    /// Nombre del proveedor. `null` si ya no lo devuelve.
    String? fullName,

    /// Usuario titular de la cuenta, con su caja. Desde backend `1b3b9374`
    /// (develop, 2026-11-12) siempre viene: abrir no deja pasar a quien no
    /// tiene titular. Se tolera ausente para no trabar la recuperacion.
    String? username,

    /// RIF del padron. Backend `1b3b9374` lo quito y puso [username] en su
    /// lugar; se lee solo si un servidor viejo lo manda.
    String? rif,

    /// Correo del padron, o `null` si no tiene.
    String? email,

    /// Telefono del padron, o `null` si no tiene.
    String? phone,

    /// `true` si el correo ya se confirmo en esta recuperacion.
    @Default(false) bool emailVerified,

    /// `true` si el telefono ya se confirmo en esta recuperacion.
    @Default(false) bool phoneVerified,
  }) = _RecoveryIdentityDto;

  /// Deserializa desde JSON.
  factory RecoveryIdentityDto.fromJson(Map<String, dynamic> json) =>
      _$RecoveryIdentityDtoFromJson(json);

  const RecoveryIdentityDto._();

  @override
  RecoveredPerson toPerson() => RecoveredPerson(
    fullName: fullName?.trim() ?? '',
    rif: normalizeDocument(rif ?? ''),
    email: email?.trim() ?? '',
    phone: phone?.trim() ?? '',
    username: _usernameOf(username),
  );
}

/// Cuerpo de `POST /api/onboarding/contacts/otp`.
@freezed
abstract class ProcessOtpRequestDto with _$ProcessOtpRequestDto {
  /// Crea el request.
  const factory ProcessOtpRequestDto({
    required String sessionToken,

    /// `EMAIL` o `SMS`, en cualquier orden desde `96cfda87` (develop).
    required String channel,

    /// Correo o celular. Del celular se toman los ultimos diez digitos.
    required String destination,
  }) = _ProcessOtpRequestDto;

  /// Deserializa desde JSON.
  factory ProcessOtpRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessOtpRequestDtoFromJson(json);
}

/// Respuesta 200 de `POST /api/onboarding/contacts/otp`.
@freezed
abstract class ProcessOtpDto with _$ProcessOtpDto {
  /// Crea el DTO.
  const factory ProcessOtpDto({
    /// `true` si el dato ya estaba confirmado: no se envio nada.
    @Default(false) bool confirmed,

    /// Lo pide la validacion. `null` cuando [confirmed].
    String? verificationId,

    /// Vencimiento, ISO-8601 en UTC.
    String? expiresAt,

    /// Intentos del codigo: 3 desde el 2026-11-23, antes 1.
    int? attemptsLeft,
  }) = _ProcessOtpDto;

  /// Deserializa desde JSON.
  factory ProcessOtpDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessOtpDtoFromJson(json);
}

/// Cuerpo de `POST /api/onboarding/contacts/otp/validate`.
@freezed
abstract class ProcessOtpValidationRequestDto
    with _$ProcessOtpValidationRequestDto {
  /// Crea el request.
  const factory ProcessOtpValidationRequestDto({
    required String sessionToken,
    required String verificationId,

    /// Seis digitos.
    required String code,
  }) = _ProcessOtpValidationRequestDto;

  /// Deserializa desde JSON.
  factory ProcessOtpValidationRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ProcessOtpValidationRequestDtoFromJson(json);
}

/// Cuerpo de `POST /api/onboarding/process/completion`.
@freezed
abstract class CompleteProcessRequestDto with _$CompleteProcessRequestDto {
  /// Crea el request.
  const factory CompleteProcessRequestDto({
    required String sessionToken,
    required String password,
    required String passwordConfirmation,
  }) = _CompleteProcessRequestDto;

  /// Deserializa desde JSON.
  factory CompleteProcessRequestDto.fromJson(Map<String, dynamic> json) =>
      _$CompleteProcessRequestDtoFromJson(json);
}

/// Respuesta 200 del cierre: el mismo cuerpo que `signin`.
@freezed
abstract class CompleteProcessDto with _$CompleteProcessDto {
  /// Crea el DTO.
  const factory CompleteProcessDto({required String token}) =
      _CompleteProcessDto;

  /// Deserializa desde JSON.
  factory CompleteProcessDto.fromJson(Map<String, dynamic> json) =>
      _$CompleteProcessDtoFromJson(json);
}

/// Usuario sin espacios en los extremos y con su caja, o `null` si vino
/// vacio.
String? _usernameOf(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
