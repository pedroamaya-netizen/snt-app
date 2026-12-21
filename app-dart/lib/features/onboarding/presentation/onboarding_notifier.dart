import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_session_providers.dart';

part 'onboarding_notifier.g.dart';

/// Estado del flujo de activacion de la cuenta digital.
///
/// Es un `Notifier` sincronico y **no** un `AsyncNotifier`: su `build` no hace
/// I/O. Eso lo deja fuera del problema del reintento automatico de Riverpod 3
/// que documenta CLAUDE.md.
///
/// Sirve a "Soy nuevo" y a los contactos que pide la activacion de una
/// empresa. Quien ya tenia cuenta hace su onboarding por la reactivacion
/// (`AccountRecoveryFlow`, decision del 2026-11-11); de el aca solo queda
/// [startAsCompanyOperator], que guarda a que empresa volver al terminar.
///
/// Sostiene los datos mientras el usuario recorre las pantallas. Al terminar o
/// al salir del flujo, [reset] lo devuelve a cero: sin eso, volver a entrar
/// mostraria el correo y las fotos de la vez anterior.
@Riverpod(keepAlive: true)
class Onboarding extends _$Onboarding {
  @override
  OnboardingData build() => const OnboardingData();

  /// Vuelve el flujo a su estado inicial.
  void reset() {
    // La clave retenida para la biometria no sobrevive al flujo.
    ref.read(pendingBiometricPasswordProvider).clear();
    _processReference = null;
    _completionUncertain = false;
    state = const OnboardingData();
  }

  /// Reemplaza el estado con lo que devuelva [update]. **Solo para pruebas**:
  /// arma un punto del flujo sin recorrerlo.
  @visibleForTesting
  void debugSeed(OnboardingData Function(OnboardingData) update) =>
      state = update(state);

  /// Registra el tipo de persona elegido.
  void selectProfile(AccountProfile profile) =>
      state = state.copyWith(profile: profile);

  /// Registra la situacion elegida dentro de persona natural.
  void selectSituation(AccountSituation situation) =>
      state = state.copyWith(situation: situation);

  /// Fija la identidad asociada a la cuenta.
  void setIdentity(IdentitySummary identity) =>
      state = state.copyWith(identity: identity);

  /// Arranca el onboarding de persona natural de quien se identifico en el
  /// panel de una empresa, ya con su propia sesion abierta.
  ///
  /// La persona escribio su cedula en el panel de la empresa e inicio sesion
  /// con su usuario. Su onboarding es la reactivacion, sin nada de la
  /// empresa; esto solo guarda a donde volver al terminar
  /// (`finishPendingOnboarding`): [companyRif] es la empresa a la que cambiar
  /// la sesion, `null` en el camino B, donde la empresa todavia no esta
  /// inscrita, y [companyActivation] la activacion que sigue.
  ///
  /// **Arranca el agregado de cero**: es otra persona y otra sesion, y nada
  /// de un recorrido anterior le corresponde.
  void startAsCompanyOperator({
    required String? companyRif,
    CompanySituation? companyActivation,
  }) {
    _processReference = null;
    state = OnboardingData(
      profile: AccountProfile.natural,
      situation: AccountSituation.existingUser,
      switchToCompanyRif: companyRif,
      companyActivation: companyActivation,
      startedFromCompany: true,
    );
  }

  /// Adopta la sesion que abrio `join-person` para confirmar los contactos
  /// que le falten a la persona que activa una empresa.
  ///
  /// Reemplaza la sesion anterior: es la que el backend mira al activar. Los
  /// contactos que la sesion ya trae se precargan en los campos.
  void adoptLegalSession(OnboardingSession session) => state = state.copyWith(
    onboardingSession: session,
    email: VerifiedContact(value: session.email.value ?? ''),
    phone: VerifiedContact(value: session.phone.value ?? ''),
    emailChallenge: null,
    phoneChallenge: null,
  );

  /// Guarda la cedula validada del camino "soy nuevo".
  ///
  /// Tambien arma un [IdentitySummary] con lo que SAIME devolveria, para que
  /// las pantallas compartidas —copia de cedula, foto facial, revision del
  /// domicilio— funcionen igual en los dos caminos sin preguntar cual es.
  void setValidatedIdNumber({
    required String nationality,
    required String idNumber,
  }) {
    // Otra cedula es otra persona: se arranca de cero, conservando solo el
    // camino elegido. `Onboarding` vive mas que la pantalla, y sin esto la
    // segunda persona heredaria el correo confirmado, la sesion y el
    // expediente de la primera.
    final isOtherPerson =
        state.idNumber.isNotEmpty &&
        (state.nationality != nationality || state.idNumber != idNumber);
    if (isOtherPerson) {
      _processReference = null;
      state = OnboardingData(
        profile: state.profile,
        situation: state.situation,
      );
    }
    state = state.copyWith(
      nationality: nationality,
      idNumber: idNumber,
      identity: IdentitySummary(
        // El nombre real llega con la identidad del SAIME; hasta entonces
        // va vacio. El de ejemplo, solo con `USE_FAKE_AUTH`.
        fullName: AppConfig.useFakeAuth
            ? OnboardingDemoSource.newUserFullName
            : '',
        // Todavia no hay usuario: se crea en el paso 8.
        username: '',
        nationality: nationality == 'V' ? 'Venezolana' : 'Extranjera',
        maskedIdNumber: _maskIdNumber(nationality, idNumber),
        fullIdNumber: '$nationality-$idNumber',
        source: 'SAIME',
        accountStatus: 'En registro',
      ),
    );
  }

  /// Guarda el usuario creado en el paso 8 del camino "soy nuevo".
  void setCreatedUsername(String username) => state = state.copyWith(
    createdUsername: username,
    identity: state.identity?.copyWith(username: username),
  );

  /// Guarda la verificacion aprobada: su code y lo que SAIME informo.
  void setSaimeVerification(FaceVerification verification) =>
      state = state.copyWith(
        saimeTransactionCode: verification.code,
        saimeIdentity: verification.identity,
      );

  /// Paso 1 de "Soy nuevo": abre el proceso de persona nueva
  /// (`/api/onboarding/process/new-person`).
  ///
  /// **El captcha va solo si [CaptchaGate] esta encendido** (captcha por
  /// riesgo, 2026-11-23): entonces se verifica antes y se renueva despues de
  /// llamar, salga bien o mal, salvo tras los `503` de
  /// [RiskCaptcha.keepsToken]. Todo error pasa por [CaptchaGate.observe].
  ///
  /// El token del proceso es tambien el de los codigos, asi que queda como
  /// [OnboardingData.onboardingSession]; la referencia del SAIME, en el
  /// notifier.
  Future<SessionOpening> startNewAccount({
    required IdentityDocument document,
    String captchaCode = '',
  }) async {
    String? token;
    if (ref.read(captchaGateProvider)) {
      switch (await _verifyCaptcha(captchaCode)) {
        case (final verified?, _):
          token = verified;
        case (_, final rejection):
          return rejection!;
      }
    }

    final result = await _newPerson.open(
      document: document,
      captchaToken: token,
    );
    if (result case Error(:final failure)) {
      ref.read(captchaGateProvider.notifier).observe(failure);
    }
    final keepsToken = switch (result) {
      Error(:final failure) => RiskCaptcha.keepsToken(failure),
      Success() => false,
    };
    if (token != null && !keepsToken) await _refreshCaptcha();

    switch (result) {
      case Success(value: NewPersonHasAccount()):
        return const SessionAlreadyRegistered();
      case Success(value: final NewPersonOpened opened):
        adoptNewPersonSession(opened);
        return const SessionOpened(OnboardingNextStep.unknown);
      case Error(:final failure):
        return SessionOpeningFailed(failure);
    }
  }

  /// Toma el proceso de «Soy nuevo» que ya abrio otro, sin llamar a
  /// [NewPersonRepository.open] ni gastar un captcha: la entrada unica de
  /// «Activa tu cuenta» (B-34) lo abre y el router se lo pasa.
  ///
  /// Deja el token como [OnboardingData.onboardingSession] y la referencia
  /// del SAIME en el notifier, igual que [startNewAccount].
  void adoptNewPersonSession(NewPersonOpened opened) {
    _processReference = opened.referenceCode;
    _completionUncertain = false;
    state = state.copyWith(
      onboardingSession: OnboardingSession(
        token: opened.sessionToken,
        expiresAt: opened.expiresAt,
        email: const SessionContact(confirmed: false),
        phone: const SessionContact(confirmed: false),
        nextStep: OnboardingNextStep.unknown,
      ),
      emailChallenge: null,
      phoneChallenge: null,
      addressConfirmed: false,
      pendingRif: null,
    );
  }

  /// Referencia del SAIME del proceso abierto de "Soy nuevo".
  String? _processReference;

  NewPersonRepository get _newPerson => ref.read(newPersonRepositoryProvider);

  /// Crea la verificacion facial del proceso abierto con su referencia y
  /// devuelve el codigo que abre la camara.
  Future<Result<String>> startProcessFaceCheck(
    IdentityDocument document,
  ) async {
    final reference = _processReference;
    if (reference == null || state.onboardingSession == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    return _newPerson.startFaceCheck(
      document: document,
      referenceCode: reference,
    );
  }

  /// Pregunta si el rostro quedo aprobado en el proceso abierto.
  ///
  /// Deja el nombre del proveedor en la identidad, que es lo que muestran la
  /// revision y el final.
  Future<Result<ProcessIdentityCheck>> checkProcessIdentity() async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final result = await _newPerson.confirmIdentity(session.token);
    if (result case Success(
      value: ProcessIdentityConfirmed(fullName: final name, :final companies),
    )) {
      if (companies != null) state = state.copyWith(companies: companies);
      // Repetirla con la identidad ya confirmada puede traer el nombre en
      // `null`: no borra el que ya llego.
      // El nombre de demo que deja `setValidatedIdNumber` no se muestra
      // como si fuera el de la persona. Solo existe con `USE_FAKE_AUTH`, y la
      // constante va primero para que el nombre no quede en el binario de
      // release (SEG-MOV-006-01).
      final current = state.identity?.fullName;
      final fullName =
          name ??
          (AppConfig.useFakeAuth &&
                  current == OnboardingDemoSource.newUserFullName
              ? ''
              : null);
      if (fullName != null) {
        state = state.copyWith(
          identity: state.identity?.copyWith(fullName: fullName),
        );
      }
    }
    return result;
  }

  /// Mensaje cuando se intenta abrir la sesion sin desafio cargado.
  static const missingCaptchaMessage =
      'Espera a que cargue la imagen de verificación.';

  /// Mensaje cuando el codigo no coincide con la imagen.
  static const wrongCaptchaMessage =
      'El código no coincide con la imagen. Intenta de nuevo.';

  /// Mensaje cuando un paso de contactos llega sin sesion abierta.
  static const missingSessionMessage =
      'Tu verificación de identidad venció. Vuelve a verificarla.';

  /// Mensaje cuando se valida sin un codigo pendiente.
  static const missingChallengeMessage =
      'Este código ya no sirve. Solicita uno nuevo.';

  OnboardingSessionRepository get _sessions =>
      ref.read(onboardingSessionRepositoryProvider);

  /// Verifica [captchaCode] contra el desafio en pantalla.
  ///
  /// Devuelve el token verificado, o el desenlace que corta el intento.
  Future<(String?, SessionOpening?)> _verifyCaptcha(String captchaCode) async {
    final challenge = ref.read(captchaProvider).value;
    if (challenge == null) {
      return (
        null,
        const SessionOpeningFailed(
          ValidationFailure(message: missingCaptchaMessage),
        ),
      );
    }

    switch (await ref
        .read(captchaRepositoryProvider)
        .verifyCaptcha(token: challenge.token, code: captchaCode)) {
      case Success(value: false):
        return (null, const SessionOpeningWrongCaptcha());
      case Error(:final failure):
        await _refreshCaptcha();
        return (null, SessionOpeningFailed(failure));
      case Success():
        return (challenge.token, null);
    }
  }

  Future<void> _refreshCaptcha() =>
      ref.read(captchaProvider.notifier).refresh();

  /// Pregunta si [destination] sirve, sin gastar un mensaje.
  Future<Result<ContactAvailability>> checkContactAvailability(
    VerificationChannel channel,
    String destination,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    return _sessions.availability(
      sessionToken: session.token,
      channel: channel,
      destination: destination,
    );
  }

  /// Envia un codigo a [destination] y lo deja pendiente de validar.
  ///
  /// Guarda el contacto **sin** marcarlo: un dato nuevo arranca sin codigo
  /// aceptado. El desafio nuevo reemplaza al anterior, que el servidor anulo.
  Future<Result<OtpChallenge>> requestContactCode(
    VerificationChannel channel,
    String destination,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      // No sale a la red, asi que el repositorio no lo ve.
      debugLog(
        'onboarding.otp',
        'POST otp: channel=${channel.name} no enviado: no hay sesion de '
            'inscripcion abierta',
      );
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final result = await _sessions.requestCode(
      sessionToken: session.token,
      channel: channel,
      destination: destination,
    );
    if (result case Success(value: final challenge)) {
      state = switch (channel) {
        VerificationChannel.email => state.copyWith(
          email: VerifiedContact(value: destination),
          emailChallenge: challenge,
        ),
        VerificationChannel.sms => state.copyWith(
          phone: VerifiedContact(value: destination),
          phoneChallenge: challenge,
        ),
      };
    }
    return result;
  }

  /// Valida [code] contra el desafio pendiente de [channel].
  ///
  /// El codigo admite tres intentos (2026-11-23): un `OTP_INVALID` con
  /// intentos por delante conserva el desafio ([ContactOtp.canRetry]). Se
  /// descarta con el acierto, con el ultimo error y con cualquier otro 400.
  /// Tambien se conserva si no hubo respuesta (sin red, 5xx): ahi el codigo
  /// puede seguir vivo, y si no lo esta, el reintento recibe su 400.
  Future<Result<void>> validateContactCode(
    VerificationChannel channel,
    String code,
  ) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final challenge = switch (channel) {
      VerificationChannel.email => state.emailChallenge,
      VerificationChannel.sms => state.phoneChallenge,
    };
    if (challenge == null) {
      return const Error(ValidationFailure(message: missingChallengeMessage));
    }

    final result = await _sessions.validateCode(
      sessionToken: session.token,
      verificationId: challenge.verificationId,
      code: code,
    );
    final left = switch (result) {
      Success() => null,
      Error(:final ValidationFailure failure) =>
        ContactOtp.canRetry(failure)
            ? challenge.withAttemptsLeft(failure.remainingAttempts)
            : null,
      Error() => challenge,
    };
    state = switch (channel) {
      VerificationChannel.email => state.copyWith(emailChallenge: left),
      VerificationChannel.sms => state.copyWith(phoneChallenge: left),
    };

    switch (result) {
      case Success(value: final next):
        state = state.copyWith(
          // En "Soy nuevo" un contacto nuevo despues del domicilio deja el
          // registro vencido: el servidor pide reenviarlo antes del cierre.
          addressConfirmed:
              state.addressConfirmed &&
              state.situation != AccountSituation.newUser,
          onboardingSession: state.onboardingSession?.withNextStep(next),
          email: channel == VerificationChannel.email
              ? state.email.copyWith(codeAccepted: true)
              : state.email,
          phone: channel == VerificationChannel.sms
              ? state.phone.copyWith(codeAccepted: true)
              : state.phone,
        );
        return const Success(null);
      case Error(:final failure):
        return Error(failure);
    }
  }

  /// Guarda los datos personales de "Soy nuevo". Si cambian, el registro
  /// queda por reenviar: viajan en el mismo `registration` que el domicilio.
  void setPersonalData(PersonalData data) {
    if (data == state.personalData) return;
    state = state.copyWith(personalData: data, addressConfirmed: false);
  }

  /// Nacionalidad de una cedula `E` en "Soy nuevo". Cambiarla deja el
  /// registro por reenviar.
  void setNationalityCountry(CatalogOption country) {
    if (country == state.nationalityCountry) return;
    state = state.copyWith(
      nationalityCountry: country,
      addressConfirmed: false,
    );
  }

  /// `true` si `registration` informo un RIF ya asignado y sin cuenta
  /// ([OnboardingData.pendingRif]): la fila quedo `READY_TO_REGISTER` y la
  /// cuenta se crea con `completion` y la clave, sin `signup` (2026-11-11).
  bool get hasRifWithoutAccount =>
      state.situation == AccountSituation.newUser && state.pendingRif != null;

  /// `true` si el registro de «Soy nuevo» pidio un dato personal que el
  /// SAIME no trajo ([OnboardingData.missingPersonalField]): hay que pedir
  /// los datos personales y reenviar el mismo domicilio.
  bool get needsPersonalData => state.missingPersonalField != null;

  /// Enmascara la cedula igual que la muestra el camino del usuario existente.
  ///
  /// Se oculta el medio y no el final: los ultimos digitos son los que la
  /// persona reconoce como propios de un vistazo.
  static String _maskIdNumber(String nationality, String number) {
    if (number.length <= 4) return '$nationality-$number';
    final visible = number.substring(number.length - 3);
    return '$nationality-00.•••.$visible';
  }

  /// Guarda el correo sin marcarlo verificado.
  ///
  /// En "soy nuevo" se puede corregir aun con el expediente abierto: el
  /// servidor reemplaza el contacto del expediente al validar el codigo nuevo
  /// (contrato de SeniatApp 2).
  void setEmail(String value) =>
      state = state.copyWith(email: VerifiedContact(value: value));

  /// Marca verificado el correo cuyo codigo se acepto.
  ///
  /// No escribe en el padron: el cierre del proceso guarda los contactos
  /// verificados (backend, 2026-11-09), y la ruta de tax-payer que lo hacia
  /// paso a paso se retiro el 2026-11-11. Devuelve un [Result] porque la
  /// pantalla del codigo admite un guardado que falle; hoy no falla nunca.
  Future<Result<void>> confirmEmail() async {
    state = state.copyWith(email: state.email.copyWith(isVerified: true));
    return const Success(null);
  }

  /// Guarda el telefono sin marcarlo verificado. Mismo criterio que
  /// [setEmail].
  void setPhone(String value) =>
      state = state.copyWith(phone: VerifiedContact(value: value));

  /// Marca verificado el telefono cuyo codigo se acepto. Mismo criterio
  /// que [confirmEmail].
  Future<Result<void>> confirmPhone() async {
    state = state.copyWith(phone: state.phone.copyWith(isVerified: true));
    return const Success(null);
  }

  /// Reemplaza el domicilio del formulario.
  ///
  /// Si cambia un domicilio ya enviado, deja de estar confirmado: el resumen
  /// y el cierre no pueden afirmar una direccion que el backend no recibio.
  /// Guardar el mismo no toca nada, para que pasar por el formulario sin
  /// cambiar un dato no obligue a reenviar.
  void setAddress(FiscalAddress address) {
    if (address == state.address) return;
    state = state.copyWith(address: address, addressConfirmed: false);
  }

  /// Envia el domicilio y solo con un `Success` lo da por confirmado.
  ///
  /// En "soy nuevo" va al expediente, con el telefono y el correo
  /// confirmados: la primera vez lo agrega y guarda su id; despues lo
  /// reemplaza (`PUT`), porque `direcciones` agrega y corregir con otro
  /// `POST` dejaria dos domicilios fiscales. En el resto va a la ficha
  /// (`addresses/me`), donde viaja solo la ubicacion: el correo y el telefono
  /// ya se guardaron en sus pasos. El backend no devuelve numero de
  /// solicitud, asi que el comprobante no muestra ninguno.
  Future<Result<void>> submitAddress() async {
    final address = state.address;
    // El mismo domicilio ya confirmado no se manda dos veces: en la ficha cada
    // `PUT` audita y renueva el certificado. (`setAddress` baja
    // `addressConfirmed` si el domicilio cambia.)
    if (state.addressConfirmed) return const Success(null);
    final updates = _updates;
    final result = _registersNewPerson
        ? await _registerNewPerson(address)
        : updates == null
        ? const Error<void>(UnknownFailure(message: addressNotSavedMessage))
        : await updates.updateFiscalAddress(address);
    // Si el SAIME no trajo un dato personal, el registro no guardo nada.
    if (result.isSuccess &&
        state.address == address &&
        state.missingPersonalField == null) {
      state = state.copyWith(addressConfirmed: true);
    }
    return result;
  }

  /// Guarda el domicilio de "Soy nuevo" en su proceso, con la nacionalidad
  /// de una cedula `E`. Si el servidor informa un RIF sin cuenta, lo deja en
  /// [OnboardingData.pendingRif] ([hasRifWithoutAccount]) y sale bien: el
  /// router sigue directo a "Cree su clave", que cierra con `completion`.
  Future<Result<void>> _registerNewPerson(FiscalAddress address) async {
    final session = state.onboardingSession;
    if (session == null) {
      return const Error(ValidationFailure(message: missingSessionMessage));
    }
    final result = await _newPerson.register(
      sessionToken: session.token,
      address: address,
      nationalityCode: state.nationality == 'E'
          ? state.nationalityCountry?.code
          : null,
      personalData: state.personalData,
    );
    switch (result) {
      case Success(value: NewPersonRegistrationRifWithoutAccount(:final rif)):
        state = state.copyWith(pendingRif: rif, missingPersonalField: null);
        return const Success(null);
      case Success(
        value: NewPersonRegistrationMissingPersonalData(:final field),
      ):
        // No se guardo nada: el domicilio sigue sin confirmar hasta el
        // reenvio con los datos personales.
        state = state.copyWith(missingPersonalField: field);
        return const Success(null);
      case Success():
        state = state.copyWith(missingPersonalField: null);
        return const Success(null);
      case Error(:final failure):
        return Error(failure);
    }
  }

  /// `true` si el domicilio va al proceso de "Soy nuevo" y no a la ficha.
  bool get _registersNewPerson =>
      state.situation == AccountSituation.newUser &&
      state.onboardingSession != null;

  /// Si [username] sirve para la cuenta nueva, o `null` si no se pudo revisar
  /// (sin red, el tope por hora, el proceso vencido). No impide cerrar: el
  /// cierre decide.
  Future<UsernameCheck?> checkUsername(String username) async {
    final session = state.onboardingSession;
    if (session == null) return null;
    final result = await _newPerson.checkUsername(
      sessionToken: session.token,
      username: username,
    );
    return result.valueOrNull;
  }

  /// `true` si el ultimo cierre no se supo como termino: el siguiente
  /// intento lee el estado antes de volver a cerrar.
  bool _completionUncertain = false;

  /// Cierra "Soy nuevo" con [username] y [password]: el servidor asigna el
  /// RIF, crea la cuenta y devuelve la sesion.
  ///
  /// Si el registro quedo vencido (cambio un contacto), lo reenvia y vuelve
  /// a cerrar una vez. Tras un cierre sin respuesta clara, lee el estado
  /// antes de reintentar: la guia de backend pide no repetirlo a ciegas.
  Future<NewPersonCompletion> completeNewAccount({
    required String password,
    required String username,
  }) async {
    final rif = state.assignedRif;
    if (rif != null) return NewPersonCompleted(rif: rif);
    final session = state.onboardingSession;
    if (session == null) {
      return const NewPersonCompletionFailed(
        ValidationFailure(message: missingSessionMessage),
      );
    }

    if (_completionUncertain) {
      final settled = await _newPerson.settle(session.token);
      if (settled is! NewPersonCompletionFailed) {
        return _afterCompletion(settled);
      }
    }
    if (!state.addressConfirmed) {
      final blocked = await _resubmitRegistration();
      if (blocked != null) return blocked;
    }

    var outcome = await _newPerson.complete(
      sessionToken: session.token,
      password: password,
      username: username,
    );
    if (outcome is NewPersonAddressStale) {
      state = state.copyWith(addressConfirmed: false);
      final blocked = await _resubmitRegistration();
      if (blocked != null) return blocked;
      outcome = await _newPerson.complete(
        sessionToken: session.token,
        password: password,
        username: username,
      );
    }
    return _afterCompletion(outcome);
  }

  /// Reenvia el domicilio antes de cerrar. Devuelve el desenlace que corta
  /// el cierre, o `null` si se puede seguir.
  ///
  /// Si el registro informa el RIF sin cuenta, se sigue igual: el cierre de
  /// una fila `READY_TO_REGISTER` crea solo la cuenta.
  Future<NewPersonCompletion?> _resubmitRegistration() async {
    final saved = await submitAddress();
    if (saved case Error(:final failure)) {
      return NewPersonCompletionFailed(failure);
    }
    return null;
  }

  NewPersonCompletion _afterCompletion(NewPersonCompletion outcome) {
    _completionUncertain = outcome is NewPersonCompletionUncertain;
    switch (outcome) {
      case NewPersonCompleted(:final rif?):
        state = state.copyWith(assignedRif: rif);
      case NewPersonCompleted():
      case NewPersonUsernameTaken():
      case NewPersonUsernameInvalid():
      case NewPersonAddressStale():
      case NewPersonCompletionUncertain():
      case NewPersonCompletionFailed():
        break;
    }
    return outcome;
  }

  /// Donde escriben los pasos de contacto y domicilio en este recorrido.
  ///
  /// Se decide en cada llamada y no una vez: [OnboardingData.writesToRegistry]
  /// depende de la busqueda en el padron, que llega despues del login.
  ///
  /// `null` si no hay donde escribir de verdad: fuera de `USE_FAKE_AUTH` la
  /// app no finge que guardo (decision de Ezequiel, 2026-11-23).
  TaxpayerUpdateRepository? get _updates => state.writesToRegistry
      ? ref.read(taxpayerUpdateRepositoryProvider)
      : AppConfig.useFakeAuth
      ? ref.read(demoTaxpayerUpdateRepositoryProvider)
      : null;

  /// Lo que ve quien no puede guardar el domicilio en este recorrido.
  static const addressNotSavedMessage =
      'No podemos guardar tu domicilio en este paso. Actualízalo desde '
      'Perfil cuando termines.';

  /// Registra si quedo activado el acceso biometrico.
  void setBiometricsEnabled({required bool enabled}) =>
      state = state.copyWith(biometricsEnabled: enabled);
}
