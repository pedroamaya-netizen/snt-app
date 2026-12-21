import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';

part 'onboarding_data.freezed.dart';

/// Datos de identidad que la cuenta ya tiene, provenientes de SENIAT y SAIME.
///
/// Son de solo lectura en toda la app: el diseno lo dice explicitamente ("No
/// editables directamente"). Si no coinciden con la persona, el camino es
/// reportar una discrepancia, no corregirlos aca.
@freezed
abstract class IdentitySummary with _$IdentitySummary {
  /// Crea el resumen de identidad.
  const factory IdentitySummary({
    required String fullName,
    required String username,
    required String nationality,
    required String maskedIdNumber,
    required String fullIdNumber,
    required String source,
    required String accountStatus,
  }) = _IdentitySummary;
}

/// Un dato de contacto y si ya fue verificado con codigo.
@freezed
abstract class VerifiedContact with _$VerifiedContact {
  /// Crea el contacto.
  const factory VerifiedContact({
    @Default('') String value,
    @Default(false) bool isVerified,

    /// `true` cuando el servidor acepto el codigo de este contacto.
    ///
    /// Separado de [isVerified] (guardado en el padron) porque un codigo
    /// aceptado queda consumido: si guardar falla despues, reintentar tiene
    /// que saltarse la validacion, que ya no serviria.
    @Default(false) bool codeAccepted,
  }) = _VerifiedContact;
}

/// Lo que el usuario fue completando a lo largo del flujo, junto.
///
/// Vive en memoria mientras el flujo esta abierto y se pierde al cerrar la app:
/// sin backend no hay donde reanudar, y persistir datos de identidad en el
/// dispositivo para una maqueta seria guardar lo mas sensible por lo menos
/// util. El punto donde engancharia la persistencia real es este tipo.
@freezed
abstract class OnboardingData with _$OnboardingData {
  /// Crea el agregado.
  const factory OnboardingData({
    AccountProfile? profile,
    AccountSituation? situation,
    IdentitySummary? identity,
    @Default(VerifiedContact()) VerifiedContact email,
    @Default(VerifiedContact()) VerifiedContact phone,
    @Default(FiscalAddress()) FiscalAddress address,
    @Default(false) bool addressConfirmed,
    @Default(false) bool biometricsEnabled,

    /// Donde esta la persona en el padron, segun la busqueda por RIF que se
    /// hace al cargar la cuenta. `null` en el camino "soy nuevo" y antes de
    /// buscar. Decide si el correo, el
    /// telefono y el domicilio se escriben de verdad: ver [writesToRegistry].
    RegistryStatus? registryStatus,
    // Solo del camino "soy nuevo": la cedula que se valida al empezar y el
    // usuario que se crea al final. En el camino del usuario existente ambos
    // salen de `identity`, que llega ya resuelto desde el login.
    @Default('') String nationality,
    @Default('') String idNumber,
    String? createdUsername,

    /// RIF crudo de la empresa a la que la sesion se cambia al terminar, en
    /// el camino A ("la empresa ya tiene usuario SENIAT").
    ///
    /// La persona escribio su cedula en el panel de la empresa, inicio sesion
    /// con su usuario y hace el onboarding de persona natural **tal cual**,
    /// con verificacion real. Lo unico que cambia es el final: la pantalla de
    /// exito marca la empresa como activada y pide el cambio a ella. En el
    /// camino B queda en `null`: la empresa todavia no esta inscrita y la
    /// persona termina en su Inicio personal.
    String? switchToCompanyRif,

    /// `true` si este onboarding lo arranco el flujo de una empresa
    /// (`startAsCompanyOperator`). El estado de ese flujo vive mas que un
    /// recorrido: sin esta marca, lo de uno abandonado se colaria en el
    /// onboarding comun de otra persona.
    @Default(false) bool startedFromCompany,

    /// Camino de empresa que sigue cuando la persona termina su onboarding:
    /// en el A, asociarla a la empresa y activarla; en el B, inscribir la
    /// empresa. `null` fuera de una activacion de empresa (2026-10-29).
    CompanySituation? companyActivation,

    /// Lo que SAIME informo de la persona al aprobar la prueba de vida, en
    /// el camino "soy nuevo". `null` si no informo nada.
    SaimeIdentity? saimeIdentity,

    /// Code de la verificacion de SAIME aprobada, para volver a consultarla
    /// si no trajo los datos de la persona.
    String? saimeTransactionCode,

    /// Sesion de inscripcion de `auth-service`, abierta con captcha tras la
    /// verificacion facial. Solo en memoria: perderla cuesta un captcha.
    OnboardingSession? onboardingSession,

    /// Codigo pendiente del correo. Se borra cuando deja de servir: al
    /// acertar, con el tercer error o si el servidor lo da por vencido.
    OtpChallenge? emailChallenge,

    /// Codigo pendiente del telefono. Mismo criterio que [emailChallenge].
    OtpChallenge? phoneChallenge,

    /// RIF que asigno el cierre. **No se puede volver a consultar**: es lo
    /// unico que queda del expediente despues de cerrarlo.
    String? assignedRif,

    /// RIF ya asignado y sin cuenta en "soy nuevo" (el 409 de `registration`
    /// con `nextAction: COMPLETE`): "Cree su clave" lo muestra y `completion`
    /// crea la cuenta.
    String? pendingRif,

    /// Campo personal que el SAIME no trajo y el registro exige
    /// (`onboarding.new_person.field_required`), o `null`. Mientras tenga
    /// valor, «Soy nuevo» pide sus datos personales antes de la clave.
    String? missingPersonalField,

    /// Empresas de la persona que trajo `new-person/identity` (B-35), o
    /// `null` si no se pudieron leer. Una identidad repetida no las borra.
    PersonCompanies? companies,

    /// Datos personales de "soy nuevo", que viajan en `registration`.
    PersonalData? personalData,

    /// Nacionalidad de una cedula `E` en "soy nuevo", del catalogo de
    /// paises. Una `V` no la lleva: el servidor pone `VE`.
    CatalogOption? nationalityCountry,
  }) = _OnboardingData;

  const OnboardingData._();

  /// Usuario del portal de esta persona: el recien creado en "soy nuevo", o
  /// el de la cuenta con la que se inicio sesion. `null` si no hay.
  String? get accountUsername {
    final created = createdUsername;
    if (created != null && created.isNotEmpty) return created;
    final existing = identity?.username;
    return existing == null || existing.isEmpty ? null : existing;
  }

  /// `true` si el correo, el telefono y el domicilio se escriben en el padron.
  ///
  /// Solo la cuenta **inscrita** que inicio sesion de verdad: las rutas de
  /// escritura toman al contribuyente del token y editan el expediente
  /// definitivo. "Soy nuevo" no tiene sesion, y un preinscrito tiene otro
  /// expediente. Esos siguen con la demo.
  bool get writesToRegistry => registryStatus is RegisteredTaxpayer;
}
