import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';

part 'legal_onboarding.freezed.dart';

/// La empresa identificada por `onboarding/legal`, con el token que autoriza
/// a vincularle personas y activarla.
///
/// Sale de `identification-company` (camino A) o de la inscripcion terminada
/// (camino B). El token vale 30 minutos y es el mismo para vincular y para
/// activar: activar con otro token no ve a las personas vinculadas.
///
/// **Escrita a mano y no con freezed** por el campo [people]: freezed 3.2.5
/// genera codigo que no compila con campos de coleccion (ver CLAUDE.md).
@immutable
class LegalIdentification {
  /// Crea la identificacion.
  const LegalIdentification({
    required this.token,
    required this.rif,
    required this.legalName,
    this.expiresAt,
    this.people = const [],
    this.linked,
  });

  /// `legalSessionToken`. No se imprime: autoriza a vincular personas.
  final String token;

  /// RIF crudo de la empresa (`J313371661`).
  final String rif;

  /// Razon social.
  final String legalName;

  /// Vencimiento del token, si el servidor lo informo.
  final DateTime? expiresAt;

  /// Personas que SAREN registra para la empresa.
  ///
  /// **Solo informativo**: el servidor no exige que quien activa este en la
  /// lista, y sus documentos pueden venir vacios.
  final List<AuthorizedPerson> people;

  /// Las relaciones vigentes con la empresa en la base nueva (`vinculadas`,
  /// desde backend `aea250aa`, 2026-11-17): el vinculo real, no SAREN.
  ///
  /// `null` si no se sabe —la base nueva no respondio, o el ambiente todavia
  /// no lo manda—: no es "nadie vinculado". Vacia si nadie lo esta.
  final List<LinkedCompanyPerson>? linked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LegalIdentification &&
          other.token == token &&
          other.rif == rif &&
          other.legalName == legalName &&
          other.expiresAt == expiresAt &&
          _sameList(other.people, people) &&
          _sameLinked(other.linked, linked);

  @override
  int get hashCode => Object.hash(
    token,
    rif,
    legalName,
    expiresAt,
    Object.hashAll(people),
    linked == null ? null : Object.hashAll(linked!),
  );

  @override
  String toString() => 'LegalIdentification(<oculto>, $rif, $legalName)';

  static bool _sameLinked(
    List<LinkedCompanyPerson>? a,
    List<LinkedCompanyPerson>? b,
  ) => a == null || b == null ? a == b : _sameList(a, b);

  static bool _sameList<T>(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Una persona con una relacion vigente (cargo 01 a 09) con la empresa en la
/// base nueva: las mismas que `signin-switch` deja entrar.
@immutable
class LinkedCompanyPerson {
  /// Crea la persona.
  const LinkedCompanyPerson({
    required this.nationality,
    required this.idNumber,
    required this.fullName,
    required this.relationCode,
    required this.relation,
    required this.authorized,
  });

  /// Letra de la cedula: `V` o `E`.
  final String nationality;

  /// Numero de la cedula, sin letra.
  final String idNumber;

  /// Nombres y apellidos.
  final String fullName;

  /// Codigo del cargo (`01` a `09`).
  final String relationCode;

  /// Nombre del cargo, para mostrar.
  final String relation;

  /// `AUTORIZADO = 'S'`: la empresa aprobo el vinculo. Es lo que la app
  /// llama "vinculada" (igual que en `relationships/me`). Una relacion
  /// replicada del padron o creada por `join-person` llega en `false`.
  final bool authorized;

  /// Si [nationality] y [number] son los de esta persona.
  bool matches(String nationality, String number) =>
      this.nationality == nationality && idNumber == number.trim();

  /// La persona como la usa el onboarding de empresa.
  AuthorizedPerson toAuthorizedPerson() => AuthorizedPerson(
    id: '$nationality-$idNumber',
    fullName: fullName,
    role: relation,
    source: AuthorizedPersonSource.seniat,
    idNumber: idNumber,
    nationality: nationality,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinkedCompanyPerson &&
          other.nationality == nationality &&
          other.idNumber == idNumber &&
          other.fullName == fullName &&
          other.relationCode == relationCode &&
          other.relation == relation &&
          other.authorized == authorized;

  @override
  int get hashCode => Object.hash(
    nationality,
    idNumber,
    fullName,
    relationCode,
    relation,
    authorized,
  );

  // La cedula no se imprime.
  @override
  String toString() => 'LinkedCompanyPerson($relationCode, $authorized)';
}

/// En que va la inscripcion asincrona de una empresa nueva.
sealed class InscriptionStatus {
  const InscriptionStatus();
}

/// Sigue corriendo: hay que volver a consultar.
final class InscriptionInProgress extends InscriptionStatus {
  /// Crea el estado.
  const InscriptionInProgress();
}

/// La empresa quedo inscrita; su token ya sirve para vincular personas.
final class InscriptionCompleted extends InscriptionStatus {
  /// Crea el estado.
  const InscriptionCompleted(this.identification);

  /// La empresa inscrita, con su token.
  final LegalIdentification identification;
}

/// No se pudo inscribir. Se corrigen los datos y se vuelve a enviar.
final class InscriptionRejected extends InscriptionStatus {
  /// Crea el estado.
  const InscriptionRejected(this.message);

  /// Motivo, tal como lo dice el backend.
  final String message;
}

/// La persona vinculada a la empresa y la sesion de su onboarding natural.
class PersonLink {
  /// Crea el vinculo.
  const PersonLink({
    required this.companyRif,
    required this.relationType,
    this.session,
  });

  /// Sesion de contactos de la persona, solo si le falta confirmar correo o
  /// celular. `null` si ya esta lista para activar: en ese caso el backend
  /// puede no abrir sesion (llega sin `sessionToken`).
  final OnboardingSession? session;

  /// RIF crudo de la empresa.
  final String companyRif;

  /// Codigo de relacion con que quedo vinculada (`06` si no tenia otra).
  final String relationType;
}

/// En que esta una empresa en la base nueva, segun
/// `GET /api/onboarding/legal/company-activation/{rif}` (backend `10f41121`,
/// 2026-11-17).
///
/// Es lo que decide, en el camino B, si la empresa se puede inscribir: la
/// inscripcion rechaza cualquier empresa que ya este en la base nueva,
/// activada o no.
enum CompanyRegistration {
  /// Esta y ya fue activada (`companyActivated: true`): no hay nada que
  /// activar.
  activated,

  /// Esta pero no fue activada (`companyActivated: false`): se activa con el
  /// usuario y la clave de la empresa, por el camino A.
  registered,

  /// No esta (404): es nueva y sigue el camino B.
  notRegistered,
}

/// Por donde sigue una persona en el acceso de una empresa identificada,
/// segun `POST /api/onboarding/legal/person-status` (backend `92afc4f0`,
/// 2026-11-17). La regla es del backend: la app no la deriva.
enum CompanyPersonNextStep {
  /// Sin cuenta del portal (`NEW_PERSON`): «Usuario no identificado».
  newPerson,

  /// Con cuenta y la inscripcion con verificacion de identidad pendiente
  /// (`OPEN_PROCESS`): activa su cuenta personal desde la empresa.
  openProcess,

  /// Con cuenta e inscripcion cerrada (`SIGN_IN`): inicia sesion.
  signIn,
}

/// Resultado de activar la empresa.
class CompanyActivation {
  /// Crea el resultado.
  const CompanyActivation({
    required this.companyRif,
    required this.linkedPersons,
  });

  /// RIF crudo de la empresa.
  final String companyRif;

  /// Cuantas personas vinculadas con el token se comprobaron.
  final int linkedPersons;
}

/// Como termino el intento de vincular a la persona y activar la empresa.
sealed class ActivationOutcome {
  const ActivationOutcome();
}

/// La empresa quedo activa.
final class ActivationDone extends ActivationOutcome {
  /// Crea el resultado.
  const ActivationDone(this.activation);

  /// Lo que respondio el backend.
  final CompanyActivation activation;
}

/// La persona quedo vinculada pero le falta confirmar correo o celular.
final class ActivationNeedsContacts extends ActivationOutcome {
  /// Crea el resultado.
  const ActivationNeedsContacts(this.session);

  /// Sesion con que se confirman los contactos; su `nextStep` dice cual.
  final OnboardingSession session;
}

/// El token de la empresa vencio: hay que identificarla otra vez.
final class ActivationTokenExpired extends ActivationOutcome {
  /// Crea el resultado.
  const ActivationTokenExpired();
}

/// Otro fallo; se puede reintentar.
final class ActivationFailed extends ActivationOutcome {
  /// Crea el resultado.
  const ActivationFailed(this.failure);

  /// Por que.
  final Failure failure;
}

/// Como termino el intento de inscribir la empresa nueva.
sealed class InscriptionOutcome {
  const InscriptionOutcome();
}

/// Quedo inscrita; su identificacion ya esta cargada para vincular.
final class InscriptionDone extends InscriptionOutcome {
  /// Crea el resultado.
  const InscriptionDone();
}

/// Hay que volver al resumen, con [message] y los datos como estaban.
final class InscriptionBackToSummary extends InscriptionOutcome {
  /// Crea el resultado.
  const InscriptionBackToSummary(this.message);

  /// Que paso.
  final String message;
}

/// La empresa ya esta en el padron: se activa por el camino A.
final class InscriptionCompanyExists extends InscriptionOutcome {
  /// Crea el resultado.
  const InscriptionCompanyExists();
}

/// Sector de la empresa, como lo pide la actividad economica.
enum CompanySector {
  /// Privado.
  privateSector('privado', 'Privado'),

  /// Publico.
  publicSector('publico', 'Público'),

  /// Mixto.
  mixedSector('mixto', 'Mixto');

  const CompanySector(this.wireValue, this.label);

  /// Valor que viaja al backend.
  final String wireValue;

  /// Texto que lee la persona.
  final String label;
}

/// Un nodo del arbol de actividades economicas.
///
/// [terminal] dice si se puede elegir: el CIIU que se envia es el codigo del
/// nodo terminal elegido, que puede ser una clase o una actividad.
@immutable
class ActivityNode {
  /// Crea el nodo.
  const ActivityNode({required this.option, required this.terminal});

  /// Codigo y texto.
  final CatalogOption option;

  /// `true` si no tiene hijos y su codigo es un CIIU.
  final bool terminal;

  @override
  bool operator ==(Object other) =>
      other is ActivityNode &&
      other.option == option &&
      other.terminal == terminal;

  @override
  int get hashCode => Object.hash(option, terminal);
}

/// Los datos con que el camino B inscribe una empresa que no esta en el
/// padron.
///
/// Se llena por partes —datos, direccion, actividad— y por eso todo es
/// opcional en el tipo: los obligatorios los dice [isComplete].
@freezed
abstract class NewCompanyApplication with _$NewCompanyApplication {
  /// Crea la solicitud.
  const factory NewCompanyApplication({
    /// RIF crudo (`J456789004`), el que se escribio en el camino B.
    required String rif,
    @Default('') String legalName,

    /// Opcional: sin el, el backend usa la razon social.
    @Default('') String tradeName,

    /// Correo **de la empresa**. No puede ser el de otro contribuyente.
    @Default('') String email,
    CatalogOption? societyType,
    CatalogOption? companyClass,

    /// Oficina del catalogo del padron, no la de SAREN: sus codigos no
    /// coinciden.
    CatalogOption? registryOffice,
    @Default('') String registryNumber,
    @Default('') String registryVolume,
    @Default('') String registryFolio,
    @Default('') String registryProtocol,
    DateTime? incorporationDate,
    @Default(FiscalAddress()) FiscalAddress address,

    /// Nodo terminal del arbol de actividades: su codigo es el CIIU.
    CatalogOption? activity,
    @Default('') String activityIdentification,
    @Default('') String mainActivity,
    CompanySector? sector,
  }) = _NewCompanyApplication;

  const NewCompanyApplication._();

  /// `true` cuando estan todos los datos que el backend exige.
  bool get isComplete =>
      rif.trim().isNotEmpty &&
      legalName.trim().isNotEmpty &&
      email.trim().isNotEmpty &&
      societyType != null &&
      companyClass != null &&
      registryOffice != null &&
      registryNumber.trim().isNotEmpty &&
      registryVolume.trim().isNotEmpty &&
      registryFolio.trim().isNotEmpty &&
      registryProtocol.trim().isNotEmpty &&
      incorporationDate != null &&
      address.hasRequiredFields &&
      activity != null &&
      activityIdentification.trim().isNotEmpty &&
      mainActivity.trim().isNotEmpty &&
      sector != null;
}

/// `true` si [failure] dice que el `legalSessionToken` ya no sirve.
///
/// El backend lo dice con un 400 (`join-person`, `activate-company`) o un 404
/// (estado de la inscripcion) y siempre con el mismo texto; no hay un codigo
/// que lo distinga de otro 400.
bool isExpiredLegalSession(Failure failure) =>
    (failure is ValidationFailure || failure is NotFoundFailure) &&
    failure.message.contains('no es válida o ya venció');
