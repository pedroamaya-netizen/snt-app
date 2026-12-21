import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

part 'company_onboarding_notifier.g.dart';

/// Estado del flujo de activacion de persona juridica.
///
/// Vive aparte de `Onboarding` a proposito: aunque los dos son "activar una
/// cuenta", el de persona natural gestiona *una persona* y este gestiona *una
/// empresa y quien opera en su nombre*. Meterlos en el mismo agregado obligaria
/// a que la mitad de los campos estuvieran siempre en `null`.
///
/// Como el otro, es un `Notifier` sincronico: su `build` no hace I/O. Las
/// consultas ([checkPersonRegistration], [resolveAccessStanding]) se invocan
/// a mano, asi que el reintento automatico de Riverpod 3 no aplica.
@Riverpod(keepAlive: true)
class CompanyOnboarding extends _$CompanyOnboarding {
  /// La clave de un representante en el acceso de la empresa.
  static const notCompanyAccountMessage =
      'Esta cuenta no es la de la empresa. Ingresa con el usuario y la clave '
      'propios de la empresa, no con los de un representante.';

  /// Se perdio el usuario de la empresa a mitad del recorrido.
  static const identifyAgainMessage = 'Vuelve a identificar la empresa.';

  /// Se perdio la solicitud a mitad del recorrido.
  static const reloadDataMessage = 'Vuelve a cargar los datos de la empresa.';

  /// El RIF ya tiene una inscripcion corriendo.
  static const inscriptionInProgressMessage =
      'Ya hay una inscripción en curso para este RIF. Espera unos minutos.';

  /// El token de la inscripcion vencio.
  static const inscriptionExpiredMessage =
      'La inscripción venció. Envíala de nuevo.';

  /// La persona del camino A todavia no tiene la relacion aprobada: no se
  /// la vincula ni se activa la empresa.
  static const notApprovedMessage =
      'Tu acceso a la empresa todavía no fue aprobado.';

  /// El usuario y la clave son de otra empresa que la elegida.
  static const otherCompanyMessage =
      'Ese usuario es de otra empresa. Ingresa con el usuario y la clave de '
      'la empresa que quieres activar.';

  /// Otra persona activo la empresa antes de vincular a esta.
  static const activatedMeanwhileMessage =
      'Otra persona acaba de activar esta empresa. Vuelve a tu perfil y entra '
      'a la empresa desde ahí.';

  /// La persona o la empresa del flujo cambiaron mientras se consultaba el
  /// vinculo: la respuesta ya no es de ellas.
  static const standingChangedMessage =
      'Los datos cambiaron mientras consultábamos tu acceso. Intenta de nuevo.';

  /// La sesion abierta no es la de la cedula del panel: su vinculo con la
  /// empresa no dice nada de esa persona.
  static const accountMismatchMessage =
      'La cuenta con la que iniciaste sesión no corresponde a la cédula que '
      'escribiste en el panel.';

  /// La inscripcion paso del tiempo de espera.
  static const inscriptionSlowMessage =
      'La inscripción está tardando más de lo normal. Intenta de nuevo en '
      'unos minutos.';

  /// Por que se rechaza la cuenta con que inicio sesion la persona que opera
  /// la empresa, o `null` si se acepta.
  ///
  /// Cada mensaje dice que hacer: entrar con el usuario propio, volver a
  /// escribir la cedula, o pedir que la asocien. [document] es la cedula
  /// escrita en el panel (`V-12345678`).
  static String? operatorRejectionMessage(
    CompanyOperatorCheck check, {
    required String companyName,
    required String document,
  }) => switch (check) {
    CompanyOperatorCheck.accepted => null,
    CompanyOperatorCheck.legalEntityAccount =>
      'Ingresaste con la cuenta de una empresa. Usa tu usuario personal del '
          'SENIAT.',
    CompanyOperatorCheck.otherPerson =>
      'El usuario no corresponde a la cuenta personal de la cédula '
          '$document.',
    CompanyOperatorCheck.notAssociated =>
      'Tu usuario no está asociado a $companyName. Si deberías poder '
          'operarla, comunícate con el SENIAT.',
  };

  /// Que mostrar cuando el usuario y la clave de la empresa no sirven.
  ///
  /// El 400 «no corresponde a una persona juridica» es una cuenta de
  /// representante o de autorizado: tiene el RIF de la empresa pero la clave
  /// es de una persona. El texto del backend no dice que hacer; este si. El
  /// resto se muestra tal cual.
  static String companyAccessMessage(Failure failure) =>
      failure is ValidationFailure &&
          failure.message.contains('no corresponde a una persona jurídica')
      ? notCompanyAccountMessage
      : failure.message;

  @override
  CompanyOnboardingData build() => const CompanyOnboardingData();

  /// Vuelve el flujo a cero. Corre al salir.
  void reset() => state = const CompanyOnboardingData();

  /// Registra el camino elegido.
  void selectSituation(CompanySituation situation) =>
      state = state.copyWith(situation: situation);

  /// Empieza de cero el camino [situation] desde dentro de la app, con la
  /// sesion personal abierta (`fromPersonalSession`). Con [expectedRif], solo
  /// vale el usuario de esa empresa.
  void startFromPersonalSession(
    CompanySituation situation, {
    String? expectedRif,
  }) => state = CompanyOnboardingData(
    situation: situation,
    fromPersonalSession: true,
    expectedRif: expectedRif == null ? null : rawRif(expectedRif),
  );

  /// Abre la empresa del camino "ya tiene usuario".
  ///
  /// Entrar con la credencial de la empresa **no** identifica a nadie: eso
  /// lo hace el login de la persona despues de la cedula.
  ///
  /// [company] es la de demo salvo con una sesion de empresa real —la del
  /// acceso empresarial o la del onboarding obligatorio—: ahi el panel pasa su
  /// razon social y su RIF al identificarse la persona.
  void openExistingCompany({
    CompanyProfile company = CompanyDemoSource.existingCompany,
  }) => state = state.copyWith(company: company);

  /// Abre la empresa de la sesion del login con su usuario.
  ///
  /// [username] es el de esa sesion: si la empresa no esta activada, se
  /// identifica con el y la clave que se pide entonces.
  void openSessionCompany({
    required CompanyProfile company,
    required String? username,
  }) => state = state.copyWith(
    company: company,
    companyUsername: username,
    fromCompanySession: true,
  );

  /// Carga la empresa que devolvio SAREN en el camino del RIF.
  ///
  /// Guarda tambien sus personas, para compararlas con la cedula despues.
  ///
  /// Siembra ademas la solicitud de inscripcion con lo que SAREN sabe (razon
  /// social, numero, tomo y fecha). La oficina no: su codigo en SAREN no es
  /// el del padron.
  void loadCompanyFromSaren(SarenCompany found) {
    final registry = found.registry;
    final date = registry?.date;
    state = state.copyWith(
      company: found.profile,
      sarenCompany: found,
      application: NewCompanyApplication(
        rif: rawRif(found.profile.rif),
        legalName: found.profile.legalName,
        registryNumber: registry?.number ?? '',
        registryVolume: registry?.volume ?? '',
        incorporationDate: date == null
            ? null
            : DateTime(date.year, date.month, date.day),
      ),
    );
  }

  /// Cambia la solicitud de inscripcion de la empresa nueva (camino B).
  void updateApplication(
    NewCompanyApplication Function(NewCompanyApplication) update,
  ) {
    final application = state.application;
    if (application == null) return;
    state = state.copyWith(application: update(application));
  }

  /// En que esta la empresa en la base nueva (`company-activation`,
  /// backend `10f41121`, 2026-11-17).
  ///
  /// En el camino B se pregunta despues del login de la persona y antes de
  /// su onboarding y del formulario: la inscripcion rechazaria al final una
  /// empresa que ya esta. Reemplaza a la busqueda en el padron
  /// (`searchByRif`), que era la validacion anterior. Un fallo de la
  /// consulta devuelve `null` y no bloquea: el rechazo de la inscripcion
  /// hace de respaldo.
  ///
  /// En el login con el usuario de la empresa
  /// ([CompanyOnboardingData.fromCompanySession]) se pregunta por el RIF de
  /// la sesion, para saber si a la persona vinculada le toca activarla.
  Future<CompanyRegistration?> companyRegistration() async {
    final company = state.company;
    final rif =
        state.application?.rif ??
        (state.fromCompanySession && company != null
            ? rawRif(company.rif)
            : null);
    if (rif == null) return null;
    final result = await ref
        .read(legalOnboardingRepositoryProvider)
        .companyRegistration(rif);
    return switch (result) {
      Success(:final value) => value,
      Error() => null,
    };
  }

  /// Por donde sigue la persona del panel en la activacion del camino A
  /// (`person-status`, backend `92afc4f0`, 2026-11-17), sin iniciar sesion.
  ///
  /// `null` sin empresa identificada, sin persona, con una cedula de prueba o
  /// si la consulta falla: entonces el panel decide como antes. Un fallo no
  /// bloquea porque el login de la persona y la consulta de su vinculo
  /// deciden igual despues.
  Future<CompanyPersonNextStep?> personNextStep() async {
    final identification = state.legalIdentification;
    final person = state.person;
    if (identification == null || person == null || state.isTestPerson) {
      return null;
    }
    final result = await ref
        .read(legalOnboardingRepositoryProvider)
        .personNextStep(
          token: identification.token,
          document: IdentityDocument.fromParts(
            nationality: person.nationality,
            number: person.idNumber,
          ),
        );
    // Mientras se consultaba pudo cambiar la persona: la respuesta seria de
    // otra cedula.
    if (state.person != person) return null;
    return switch (result) {
      Success(:final value) => value,
      Error() => null,
    };
  }

  /// Registra a que persona apunto la cedula que se escribio.
  ///
  /// **No la da por identificada**: eso lo hace su login. Saber el numero de
  /// cedula de alguien no prueba ser esa persona. Tambien olvida lo que se
  /// sabia de la verificacion de la persona anterior.
  void selectPerson(AuthorizedPerson person) => state = state.copyWith(
    person: person,
    personRegistered: null,
    accessStanding: null,
    accessStandingRif: null,
    accessStandingPerson: null,
    linkedByRegistry: false,
    isTestPerson: false,
    personalAccountReady: false,
  );

  /// Registra una cedula de prueba con su estado simulado.
  void selectTestPerson(
    AuthorizedPerson person,
    CompanyAccessStanding standing,
  ) {
    selectPerson(person);
    state = state.copyWith(accessStanding: standing, isTestPerson: true);
  }

  /// Marca si la persona salio a activar su cuenta personal y tiene que
  /// volver a la empresa al terminar.
  void markReturnsToCompany({required bool value}) =>
      state = state.copyWith(returnsToCompany: value);

  /// La persona termino «Recuperar mis datos» en modo empresa.
  void markPersonalAccountReady() =>
      state = state.copyWith(personalAccountReady: true);

  /// La cedula del panel no figura entre las personas de SAREN: no pertenece
  /// a la empresa y termina solicitando acceso.
  void markUnlisted() =>
      state = state.copyWith(accessStanding: CompanyAccessStanding.unlinked);

  /// Pregunta a `auth-service` (`01-identificacion`) si la cedula elegida
  /// esta en el padron y lo deja en `personRegistered`.
  ///
  /// Un fallo —sin red, tope de intentos, servidor caido— deja
  /// `null`: el panel nunca se bloquea por esta consulta, y el recorrido
  /// sigue como si no se supiera.
  Future<void> checkPersonRegistration() async {
    final person = state.person;
    if (person == null || state.isTestPerson) return;

    final result = await ref
        .read(onboardingSessionRepositoryProvider)
        .identify(
          document: IdentityDocument.fromParts(
            nationality: person.nationality,
            number: person.idNumber,
          ),
        );
    // Mientras se consultaba pudo cambiar la persona: la respuesta seria de
    // otra cedula.
    if (state.person != person) return;

    state = state.copyWith(
      personRegistered: switch (result) {
        Success(:final value) => value.isRegistered,
        Error(failure: NotFoundFailure()) => false,
        Error() => null,
      },
    );
  }

  /// Pregunta al backend como esta la persona que inicio sesion respecto a
  /// la empresa del flujo y, si responde, lo deja en `accessStanding`.
  ///
  /// La respuesta es de **la sesion**, y se guarda como la de la persona del
  /// panel, que es a quien `linkAndActivate` vincula. Por eso antes se
  /// comprueba que la cuenta abierta sea la de esa cedula, con la misma regla
  /// que el filtro del login personal ([CompanyOperatorCheck.evaluate]): no
  /// todos los caminos que llegan aca pasaron por ese filtro (la vuelta de
  /// «Activar mi cuenta», por ejemplo). [accountIdNumber], [accountRif] y
  /// [accountIsLegalEntity] son los de la cuenta abierta; todos `null` si no
  /// se sabe cual es, y entonces tampoco se consulta.
  ///
  /// Un fallo no escribe nada: la pantalla lo muestra con «Reintentar» y no
  /// manda a solicitar acceso por error. Si mientras se consultaba cambio la
  /// persona o la empresa, tampoco: devuelve un `Error`, porque la respuesta
  /// era de otra.
  ///
  /// Lo resuelto queda atado a esa empresa y a esa persona
  /// (`accessStandingRif`, `accessStandingPerson`): `linkAndActivate` lo
  /// exige.
  Future<Result<CompanyStanding>> resolveAccessStanding({
    required String? accountIdNumber,
    required String? accountRif,
    required bool accountIsLegalEntity,
  }) async {
    final company = state.company;
    if (company == null) {
      return const Error(ValidationFailure(message: identifyAgainMessage));
    }
    final person = state.person;
    final check = person == null
        ? CompanyOperatorCheck.otherPerson
        : CompanyOperatorCheck.evaluate(
            idNumber: person.idNumber,
            accountIdNumber: accountIdNumber,
            accountRif: accountRif,
            accountIsLegalEntity: accountIsLegalEntity,
            associatedCompanyRifs: const [],
            companyRif: company.rif,
            // La asociacion es justo lo que se pregunta despues.
            requireAssociation: false,
          );
    if (check != CompanyOperatorCheck.accepted) {
      return const Error(ValidationFailure(message: accountMismatchMessage));
    }
    final companyRif = rawRif(company.rif);
    final (result, linkedByRegistry) = await _standingOrRegistryLink(
      companyRif,
      await ref.read(companyAccessRepositoryProvider).standingIn(company.rif),
    );
    // Mientras se consultaba pudo cambiar la persona o la empresa: la
    // respuesta seria de otra cedula u otro RIF.
    if (state.person != person ||
        rawRif(state.company?.rif ?? '') != companyRif) {
      return const Error(ValidationFailure(message: standingChangedMessage));
    }
    if (result case Success(:final value)) {
      state = state.copyWith(
        accessStanding: value.standing,
        accessStandingRif: companyRif,
        accessStandingPerson: person,
        linkedByRegistry: linkedByRegistry,
      );
    }
    return result;
  }

  /// [standing], o `linked` (con `true`) si a la persona le basta la relacion
  /// que ya tiene en las empresas de su sesion (2026-11-25).
  ///
  /// Una empresa sin activar no tiene quien apruebe, y la relacion del padron
  /// llega sin autorizar: el dueño no podia activarla nunca. Vale solo si no
  /// hay ninguna solicitud de por medio (`unlinked`), el recorrido es el A
  /// desde la sesion personal —la empresa ya se identifico con su clave—, la
  /// empresa esta entre las de la sesion y sigue sin activar. Si no se sabe,
  /// es un `Error`: no se toma como sin activar.
  Future<(Result<CompanyStanding>, bool)> _standingOrRegistryLink(
    String companyRif,
    Result<CompanyStanding> standing,
  ) async {
    final identification = state.legalIdentification;
    final applies =
        standing is Success<CompanyStanding> &&
        standing.value.standing == CompanyAccessStanding.unlinked &&
        state.fromPersonalSession &&
        state.situation == CompanySituation.existingUser &&
        identification != null &&
        rawRif(identification.rif) == companyRif &&
        ref
            .read(sessionLinksProvider)
            .companies
            .any((company) => rawRif(company.rif) == companyRif);
    if (!applies) return (standing, false);
    final registration = await ref
        .read(legalOnboardingRepositoryProvider)
        .companyRegistration(companyRif);
    return switch (registration) {
      Success(value: CompanyRegistration.activated) => (standing, false),
      Success() => (
        const Success<CompanyStanding>(
          CompanyStanding(CompanyAccessStanding.linked),
        ),
        true,
      ),
      Error(:final failure) => (Error<CompanyStanding>(failure), false),
    };
  }

  /// `true` si el recorrido activa una empresa por `onboarding/legal`, y no
  /// es el panel del login con el usuario de la empresa.
  bool get isActivation => state.legalIdentification != null;

  /// Identifica la empresa con su usuario y su clave del portal (camino A).
  ///
  /// Guarda la empresa y el usuario; **la clave no**: si el token vence se le
  /// vuelve a pedir a la persona ([reidentifyCompany]).
  ///
  /// La clave de otra empresa que la elegida (`expectedRif`) se rechaza sin
  /// guardar nada.
  ///
  /// Con otro RIF olvida el vinculo resuelto, que era de la empresa anterior.
  /// Con el mismo lo conserva: [reidentifyCompany] pasa por aca y sigue
  /// derecho a la activacion.
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async {
    final result = await ref
        .read(legalOnboardingRepositoryProvider)
        .identifyCompany(username: username, password: password);
    if (result case Success(:final value)) {
      final expectedRif = state.expectedRif;
      if (expectedRif != null && rawRif(value.rif) != expectedRif) {
        return const Error(ValidationFailure(message: otherCompanyMessage));
      }
      final sameCompany = rawRif(state.company?.rif ?? '') == rawRif(value.rif);
      state = state.copyWith(
        legalIdentification: value,
        companyUsername: username.trim(),
        company: _profileOf(value),
        linkedWithToken: null,
      );
      if (!sameCompany) {
        state = state.copyWith(
          accessStanding: null,
          accessStandingRif: null,
          accessStandingPerson: null,
          linkedByRegistry: false,
        );
      }
    }
    return result;
  }

  /// Vuelve a identificar la empresa con [password] y el usuario guardado,
  /// cuando su token vencio. Con el token nuevo hay que vincular de nuevo.
  Future<Result<void>> reidentifyCompany(String password) async {
    final username = state.companyUsername;
    if (username == null) {
      return const Error(
        ValidationFailure(message: identifyAgainMessage),
      );
    }
    return switch (await identifyCompany(
      username: username,
      password: password,
    )) {
      Success() => const Success(null),
      Error(:final failure) => Error(failure),
    };
  }

  /// Vincula a la persona del panel con la empresa y la activa.
  ///
  /// No repite la vinculacion con el mismo token. Si el backend dice que la
  /// persona no confirmo sus contactos, la vincula otra vez —sin efecto en
  /// la base— solo para saber cual le falta.
  ///
  /// Las dos escrituras no se deshacen: fuera del camino B, solo corren con
  /// la relacion aprobada (`accessStanding == linked`) de una cedula real.
  Future<ActivationOutcome> linkAndActivate() async {
    if (!_mayLink) {
      return const ActivationFailed(
        ValidationFailure(message: notApprovedMessage),
      );
    }
    final identification = state.legalIdentification;
    final person = state.person;
    if (identification == null || person == null) {
      return const ActivationTokenExpired();
    }
    final token = identification.token;

    if (state.linkedWithToken != token) {
      final stopped = await _registryLinkStopped(identification.rif);
      if (stopped != null) return ActivationFailed(stopped);
      final linked = await _link(token, person);
      if (linked != null) return linked;
    }

    final activated = await ref
        .read(legalOnboardingRepositoryProvider)
        .activateCompany(token);
    switch (activated) {
      case Success(:final value):
        return ActivationDone(value);
      case Error(:final failure) when isExpiredLegalSession(failure):
        return const ActivationTokenExpired();
      case Error(:final failure) when _missingContacts(failure):
        state = state.copyWith(linkedWithToken: null);
        return await _link(token, person) ?? ActivationFailed(failure);
      case Error(:final failure):
        return ActivationFailed(failure);
    }
  }

  /// Por que ya no alcanza la relacion de la sesion (`linkedByRegistry`) para
  /// vincular a la persona, o `null` si alcanza o no es el caso: otro pudo
  /// activar la empresa despues de resolver el vinculo, y entonces manda la
  /// aprobacion.
  Future<Failure?> _registryLinkStopped(String companyRif) async {
    if (!state.linkedByRegistry) return null;
    final registration = await ref
        .read(legalOnboardingRepositoryProvider)
        .companyRegistration(rawRif(companyRif));
    return switch (registration) {
      Success(value: CompanyRegistration.activated) => const ValidationFailure(
        message: activatedMeanwhileMessage,
      ),
      Success() => null,
      Error(:final failure) => failure,
    };
  }

  /// `true` si se puede vincular a la persona: en el B siempre (la empresa
  /// es nueva y quien la inscribe la activa); en el A solo con la relacion
  /// aprobada, y resuelta para la empresa identificada y la persona del
  /// panel. Sin camino elegido, o con una cedula de prueba, nunca.
  bool get _mayLink =>
      !state.isTestPerson &&
      (state.situation == CompanySituation.newRif ||
          (state.situation == CompanySituation.existingUser &&
              _approvedForCurrent));

  /// `true` si el backend dio la relacion aprobada para la empresa
  /// identificada y para la persona que esta en el panel.
  bool get _approvedForCurrent {
    final identification = state.legalIdentification;
    final person = state.person;
    return state.accessStanding == CompanyAccessStanding.linked &&
        identification != null &&
        person != null &&
        state.accessStandingRif == rawRif(identification.rif) &&
        state.accessStandingPerson == person;
  }

  /// Vincula y devuelve el resultado que corta el recorrido, o `null` si la
  /// persona quedo lista para activar.
  Future<ActivationOutcome?> _link(
    String token,
    AuthorizedPerson person,
  ) async {
    final result = await ref
        .read(legalOnboardingRepositoryProvider)
        .linkPerson(
          token: token,
          document: IdentityDocument.fromParts(
            nationality: person.nationality,
            number: person.idNumber,
          ),
        );
    switch (result) {
      case Success(:final value):
        state = state.copyWith(linkedWithToken: token);
        if (value.session case final session?
            when session.nextStep != OnboardingNextStep.readyToRegister) {
          return ActivationNeedsContacts(session);
        }
        return null;
      case Error(:final failure) when isExpiredLegalSession(failure):
        return const ActivationTokenExpired();
      case Error(:final failure):
        return ActivationFailed(failure);
    }
  }

  /// Inscribe la empresa nueva del camino B y espera el resultado.
  ///
  /// La inscripcion corre en segundo plano en el backend: se envia y se
  /// consulta su estado cada [interval] hasta que termine o pase [timeout].
  /// Ningun fallo toca la solicitud: el resumen vuelve con los datos como
  /// estaban y con el motivo en `inscriptionError`.
  Future<InscriptionOutcome> inscribeCompany({
    Duration interval = const Duration(seconds: 2),
    Duration timeout = const Duration(minutes: 3),
  }) async {
    final application = state.application;
    if (application == null) {
      return _backToSummary(reloadDataMessage);
    }
    state = state.copyWith(inscriptionError: null);
    final repository = ref.read(legalOnboardingRepositoryProvider);

    final String token;
    switch (await repository.submitNewCompany(application)) {
      case Success(:final value):
        token = value;
      case Error(:final failure) when _companyExists(failure):
        return const InscriptionCompanyExists();
      case Error(:final failure) when _inscriptionInProgress(failure):
        return _backToSummary(inscriptionInProgressMessage);
      case Error(:final failure):
        return _backToSummary(failure.message);
    }

    final deadline = DateTime.now().add(timeout);
    while (true) {
      switch (await repository.inscriptionStatus(token)) {
        case Success(value: InscriptionCompleted(:final identification)):
          state = state.copyWith(
            legalIdentification: identification,
            linkedWithToken: null,
          );
          return const InscriptionDone();
        case Success(value: InscriptionRejected(:final message)):
          return _backToSummary(message);
        case Success(value: InscriptionInProgress()):
          break;
        case Error(:final failure) when isExpiredLegalSession(failure):
          return _backToSummary(inscriptionExpiredMessage);
        case Error(:final failure):
          return _backToSummary(failure.message);
      }
      if (!DateTime.now().isBefore(deadline)) {
        return _backToSummary(inscriptionSlowMessage);
      }
      await Future<void>.delayed(interval);
    }
  }

  /// El token de la inscripcion vencio antes de activar: hay que inscribir
  /// de nuevo. Vuelve al resumen con el aviso; la solicitud queda igual.
  void expireInscription() => state = state.copyWith(
    legalIdentification: null,
    linkedWithToken: null,
    inscriptionError: inscriptionExpiredMessage,
  );

  InscriptionOutcome _backToSummary(String message) {
    state = state.copyWith(inscriptionError: message);
    return InscriptionBackToSummary(message);
  }

  /// El 400 de la inscripcion cuando la empresa ya esta en el padron.
  static bool _companyExists(Failure failure) =>
      failure is ValidationFailure &&
      failure.message.startsWith('La empresa existe');

  /// El 409: el RIF ya tiene una inscripcion corriendo. `mapDioException`
  /// no tiene caso para el 409 y lo deja como `UnknownFailure` con el texto.
  static bool _inscriptionInProgress(Failure failure) =>
      failure.message.contains('identificación en curso');

  static bool _missingContacts(Failure failure) =>
      failure is ValidationFailure &&
      failure.message.contains('no han confirmado su correo');

  /// Perfil para el encabezado del panel: solo razon social y RIF, que es lo
  /// que la identificacion trae.
  static CompanyProfile _profileOf(LegalIdentification company) =>
      CompanyProfile(
        legalName: company.legalName,
        tradeName: company.legalName,
        rif: formatRif(company.rif),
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
}
