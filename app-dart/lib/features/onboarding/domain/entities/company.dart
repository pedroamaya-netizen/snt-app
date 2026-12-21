import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';

part 'company.freezed.dart';

/// Situacion de la empresa al entrar al flujo de persona juridica.
enum CompanySituation {
  /// La empresa ya tiene un usuario del modelo SENIAT anterior.
  existingUser(urlSegment: 'existing'),

  /// La empresa esta constituida y tiene RIF de SAREN, pero no expediente.
  ///
  /// Desde el panel sigue igual que [existingUser]: la persona inicia sesion
  /// con su usuario SENIAT personal.
  newRif(urlSegment: 'rif');

  const CompanySituation({required this.urlSegment});

  /// Segmento que identifica a este camino en la URL.
  final String urlSegment;

  /// Situacion cuyo [urlSegment] coincide con [segment].
  ///
  /// Cae en [existingUser] ante un segmento desconocido, por la misma razon
  /// que en persona natural: es el camino que exige credenciales.
  static CompanySituation fromUrlSegment(String? segment) => values.firstWhere(
    (situation) => situation.urlSegment == segment,
    orElse: () => CompanySituation.existingUser,
  );
}

/// De donde vienen los datos de una persona autorizada.
enum AuthorizedPersonSource {
  /// Del expediente SENIAT de la empresa.
  seniat,

  /// De la integracion con SAREN.
  saren,
}

/// Una persona habilitada para operar en nombre de la empresa.
@freezed
abstract class AuthorizedPerson with _$AuthorizedPerson {
  /// Crea la persona.
  const factory AuthorizedPerson({
    required String id,
    required String fullName,
    required String role,
    required AuthorizedPersonSource source,

    /// Cedula real, para poder validar lo que la persona escribe. No se
    /// dibuja nunca: se compara contra lo que la persona escribe.
    required String idNumber,

    /// Usuario SENIAT personal de esta persona.
    ///
    /// Es su credencial **propia**, distinta de la empresarial con la que se
    /// abrio el panel. Hace falta porque tras identificarse el flujo continua
    /// en el onboarding de persona natural, que la muestra en el paso 1 y en
    /// el paso de contrasena.
    @Default('') String username,

    /// Nacionalidad de la cedula: `V` o `E`.
    ///
    /// La identificacion se resuelve escribiendo la cedula, y el par
    /// nacionalidad+numero es lo que se compara.
    @Default('V') String nationality,
  }) = _AuthorizedPerson;

  const AuthorizedPerson._();

  /// Si [nationality] y [number] corresponden a esta persona.
  ///
  /// La comparacion del numero es exacta y sin espacios: el campo de entrada
  /// ya descarta cualquier caracter que no sea un digito.
  bool matches(String nationality, String number) =>
      this.nationality == nationality && idNumber == number.trim();
}

/// Los datos de una empresa tal como los devuelve SAREN.
///
/// Son de solo lectura: la app los muestra para que la persona confirme que es
/// la empresa correcta, no para editarlos. Cualquier correccion es un tramite
/// ante el registro, no un campo de formulario.
@freezed
abstract class CompanyProfile with _$CompanyProfile {
  /// Crea el perfil.
  const factory CompanyProfile({
    required String legalName,
    required String tradeName,
    required String rif,
    required String kind,
    required String acronym,
    required String companyClass,
    required String nationality,
    required String society,
    required String office,
    required String document,
    required String folio,
    required String protocol,
    required String registrationDate,
    required String incorporationDate,
    required String activityStartDate,
    required String economicActivity,
  }) = _CompanyProfile;
}

/// Perfil de la empresa de una sesion real: solo razon social y RIF.
///
/// El resto del expediente no tiene endpoint y va vacio, en lugar de
/// rellenarse con datos de ejemplo (decision de Ezequiel, 2026-11-23).
CompanyProfile sessionCompanyProfile({
  required String legalName,
  required String rif,
}) => CompanyProfile(
  legalName: legalName,
  tradeName: legalName,
  rif: rif,
  kind: '',
  acronym: '',
  companyClass: '',
  nationality: '',
  society: '',
  office: '',
  document: '',
  folio: '',
  protocol: '',
  registrationDate: '',
  incorporationDate: '',
  activityStartDate: '',
  economicActivity: '',
);

/// Estado del flujo de persona juridica.
@freezed
abstract class CompanyOnboardingData with _$CompanyOnboardingData {
  /// Crea el estado.
  const factory CompanyOnboardingData({
    CompanySituation? situation,
    CompanyProfile? company,

    /// Lo que devolvio SAREN en el camino del RIF, personas incluidas.
    ///
    /// Su perfil es el mismo que [company]; lo que agrega son las personas,
    /// que es contra quien se compara la cedula en los pasos siguientes. En
    /// el camino A queda en `null`: ahi la empresa sale de su sesion.
    SarenCompany? sarenCompany,
    AuthorizedPerson? person,

    /// Si la cedula del panel esta en el padron: `false` si no esta, y `null`
    /// si no se sabe. Con `false`, quien no figura en SAREN es un usuario no
    /// identificado.
    bool? personRegistered,

    /// Estado de la persona respecto a la empresa: el simulado de una cedula
    /// de prueba, el que resolvio el backend en el camino A, o `null` si no
    /// se sabe. Ver [CompanyAccessStanding].
    CompanyAccessStanding? accessStanding,

    /// RIF sin guiones de la empresa para la que el backend resolvio
    /// [accessStanding], o `null` si no lo resolvio el backend. Vincular en
    /// el camino A exige que sea el de la empresa identificada.
    String? accessStandingRif,

    /// Persona del panel para la que el backend resolvio [accessStanding].
    /// Vincular en el camino A exige que siga siendo la del panel.
    AuthorizedPerson? accessStandingPerson,

    /// `true` si [accessStanding] es `linked` por la relacion que la persona
    /// ya tiene en las empresas de su sesion y no por una aprobacion: la
    /// empresa no esta activada y no tiene quien apruebe (2026-11-25). Antes
    /// de vincular se comprueba otra vez que siga sin activar.
    @Default(false) bool linkedByRegistry,

    /// `true` si la cedula del panel es de prueba. La cuenta que inicia sesion
    /// no tiene por que ser esa cedula, y nada de esa persona llega al
    /// backend: ni SAIME, ni `join-person`, ni `activate-company`.
    @Default(false) bool isTestPerson,

    /// `true` mientras la persona activa su cuenta de persona natural desde
    /// el login de la empresa: al terminar sigue con la empresa (`retomar`
    /// de SeniatApp 2) y no va a su Inicio.
    @Default(false) bool returnsToCompany,

    /// `true` si la persona ya hizo «Recuperar mis datos» en modo empresa:
    /// despues de su login no se le vuelve a pedir el onboarding.
    @Default(false) bool personalAccountReady,

    /// La empresa identificada por `onboarding/legal`, con su token. Si no
    /// es `null`, el recorrido es una **activacion**: en el camino A tras
    /// el usuario y la clave de la empresa, en el B tras la inscripcion. Sin
    /// ella, el panel es el del login con el usuario de la empresa.
    LegalIdentification? legalIdentification,

    /// Usuario del portal de la empresa (camino A), para pedir solo la clave
    /// si el token vence o si hay que activarla. **La clave no se guarda.**
    String? companyUsername,

    /// `true` si el panel es el del login con el usuario de la empresa (la
    /// sesion era de la empresa): tras el login de la persona se consulta
    /// su vinculo como en el camino A, y la empresa sin activar se activa
    /// pidiendo otra vez su clave.
    @Default(false) bool fromCompanySession,

    /// `true` si la persona arranco la activacion desde dentro de la app,
    /// con su sesion personal ya abierta y su onboarding hecho
    /// («Activar mi empresa», 2026-11-23). No hay panel ni login personal:
    /// la persona es la de la sesion, y su cedula sale de ella, nunca de un
    /// campo escrito.
    @Default(false) bool fromPersonalSession,

    /// RIF sin guiones de la empresa que la persona eligio activar desde su
    /// sesion, o `null` si no eligio una. El usuario y la clave de otra
    /// empresa se rechazan: vincular no se deshace.
    String? expectedRif,

    /// Token con el que ya se vinculo a la persona; con otro token hay que
    /// vincularla de nuevo, porque activar solo ve las personas de su token.
    String? linkedWithToken,

    /// Datos de la empresa nueva del camino B.
    NewCompanyApplication? application,

    /// Por que no se pudo inscribir la empresa en el ultimo intento; lo
    /// muestra el resumen. `null` antes de intentar o mientras se intenta.
    String? inscriptionError,
  }) = _CompanyOnboardingData;

  const CompanyOnboardingData._();

  /// `true` si la persona no pertenece a la empresa: termina solicitando
  /// acceso o, con una invitacion pendiente, respondiendola. En los dos
  /// casos no entra a la empresa, y la invitacion se muestra al volver a
  /// consultar su estado ([CompanyAccessStanding.invitationPending]).
  bool get opensRequest =>
      accessStanding == CompanyAccessStanding.unlinked ||
      accessStanding == CompanyAccessStanding.unlinkedPending ||
      accessStanding == CompanyAccessStanding.invitationPending;
}
