import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/entities/sent_contact_code.dart';
import 'package:seniat/features/recovery/domain/pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/domain/process_address_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/recovery_identify_step.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';

part 'account_recovery_flow_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod: los pasos pegan a la red y
/// la recuperacion de un fallo la decide la persona.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Como termina la busqueda de la persona despues del rostro.
enum PersonLookup {
  /// Ya esta en el estado: sigue a sus datos.
  found,

  /// La cedula no tiene cuenta.
  noAccount,

  /// No se pudo saber. El mensaje lo trae [AccountRecoveryFlow.lookupError].
  failed,
}

/// "Recuperar mis datos" en curso.
///
/// **Es `keepAlive`**: las pantallas se apilan y cada una lee lo que guardo la
/// anterior. Se limpia con [start] al entrar y con [reset] al salir.
///
/// Los pasos devuelven `null` si salieron bien o el mensaje para mostrar.
///
/// **La reactivacion y la recuperacion son reales** salvo con
/// `USE_FAKE_AUTH`: la primera contra `/api/onboarding/process` y la segunda
/// contra `/api/recovery`, con el mismo repositorio (ver [usesProcess]). El
/// modo empresa sigue simulado en [AccountRecoveryRepository].
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class AccountRecoveryFlow extends _$AccountRecoveryFlow {
  AccountRecoveryRepository get _repository =>
      ref.read(accountRecoveryRepositoryProvider);

  /// El proceso real, o `null` si no corresponde a este recorrido: el modo
  /// empresa, o cualquiera con `USE_FAKE_AUTH`.
  ReactivationRepository? get _process {
    if (state.company != null) return null;
    return state.reactivating
        ? ref.read(reactivationRepositoryProvider)
        : ref.read(identityRecoveryRepositoryProvider);
  }

  /// `true` si este recorrido va contra un proceso real: la reactivacion
  /// (`/api/onboarding/process`) o la recuperacion (`/api/recovery`), fuera
  /// de `USE_FAKE_AUTH` y del modo empresa.
  bool get usesProcess => _process != null;

  /// Apertura y cierre con la sesion del login, o `null` si no es el
  /// onboarding pendiente o va con `USE_FAKE_AUTH`.
  PendingOnboardingRepository? get _pendingProcess => state.pending == null
      ? null
      : ref.read(pendingOnboardingRepositoryProvider);

  /// `true` en el onboarding pendiente real (backend `8c9c4e8d`,
  /// 2026-11-17): se abre sin captcha ([openWithSession]) y se cierra sin
  /// clave ([closeWithSession]). El router no muestra ni el captcha ni la
  /// clave.
  bool get closesWithSession => _pendingProcess != null;

  /// Mensaje de la ultima busqueda que fallo.
  String? lookupError;

  /// Motivo del ultimo rechazo de [open], para que el router lleve a "No
  /// encontramos su cuenta" o a "Su cuenta ya está activa".
  RecoveryRejection? openRejection;

  /// `true` si el SAIME aprobo de verdad. El atajo del simulador no lo marca.
  bool saimeVerified = false;

  /// Token y referencia del proceso abierto.
  ReactivationTicket? _ticket;

  /// Ultimo codigo enviado por cada canal. Se borra cuando deja de servir: al
  /// acertar, con el tercer error o si el servidor dice que ya no vale.
  final Map<RecoveryChannel, SentContactCode> _verifications = {};

  /// `true` si la ultima validacion respondio que el codigo esta mal y el
  /// mismo envio admite otro intento.
  bool codeWasWrong = false;

  /// `true` si el ultimo envio se rechazo por el tope de codigos: el de la
  /// sesion por canal (`OTP_TOO_MANY_SENDS`, 2026-11-30) o el de la hora. La
  /// pantalla apaga «Reenviar».
  bool sendsExhausted = false;

  /// Canales que el proceso respondio como ya confirmados al pedir el
  /// codigo (`confirmed: true`): no hay codigo que validar.
  final Set<RecoveryChannel> _confirmedByProcess = {};

  /// Lo que responde un codigo sin envio vigente: el anterior ya se gasto.
  static const spentCodeMessage = 'Ese código ya se usó.';

  /// `true` cuando el cierre ya fijo la clave: no se repite.
  bool passwordSaved = false;

  /// `true` si el proceso respondio que su sesion vencio (30 minutos desde
  /// abrir) o dejo de existir. El token ya no sirve: hay que abrir otro con
  /// un captcha nuevo, desde la cedula. Lo lee el router.
  bool sessionExpired = false;

  /// Lo que ve la persona al volver a la cedula por una sesion vencida.
  static const expiredMessage =
      'El tiempo para completar el trámite venció. Escribe el captcha para '
      'comenzar de nuevo.';

  /// [expiredMessage], o su version sin captcha cuando el proceso se abre
  /// con una sesion —la de la empresa ([opensWithCompany]) o la del login
  /// ([closesWithSession])— o cuando la apertura no lo pide
  /// ([opensWithCaptcha]).
  String get expiredText =>
      opensWithCompany || closesWithSession || !opensWithCaptcha
      ? 'El tiempo para completar el trámite venció. Confirma tu cédula '
            'para comenzar de nuevo.'
      : expiredMessage;

  /// Sesion que devolvio el cierre, hasta que el router la adopte.
  AuthTokens? _session;

  /// `true` si hay una sesion abierta con la cuenta reactivada. Lo marca el
  /// router al adoptar la de [takeSession].
  bool hasSession = false;

  @override
  AccountRecoveryState build() => const AccountRecoveryState();

  /// Empieza de cero, descartando un recorrido anterior. Con [reactivating]
  /// es la reactivacion de "Ya tenía usuario del SENIAT".
  ///
  /// Con [companySessionToken] —se entro desde el acceso de una empresa ya
  /// identificada— el proceso se abre sin captcha: ver [opensWithCompany].
  void start({bool reactivating = false, String? companySessionToken}) {
    reset();
    state = AccountRecoveryState(
      reactivating: reactivating,
      companySessionToken: companySessionToken,
    );
  }

  /// `true` si la cedula abre el proceso con la sesion de la empresa, sin
  /// captcha (`/api/onboarding/process/legal` o `/api/recovery/open/legal`,
  /// backend `fde0049d`). Deja de serlo si el servidor ya no acepta esa
  /// sesion: [openForCompany] la descarta y se sigue con [open].
  bool get opensWithCompany => state.companySessionToken != null && usesProcess;

  /// Lo que ve la persona cuando la sesion de la empresa ya no abre
  /// procesos y el formulario pasa a pedir el captcha.
  static const companySessionMessage =
      'La identificación de la empresa ya no permite abrir el trámite. '
      'Escribe el captcha para continuar.';

  /// [companySessionMessage] cuando el formulario no pide captcha
  /// ([opensWithCaptcha]): alcanza con volver a tocar el boton.
  static const companySessionNoCaptchaMessage =
      'La identificación de la empresa ya no permite abrir el trámite. '
      'Toca «Continuar» para seguir solo con tu cédula.';

  /// Empieza el modo empresa con la cedula que ya se escribio en el panel de
  /// la empresa. No hay captcha: la empresa ya se identifico con su usuario
  /// y su clave.
  void startForCompany({
    required String letter,
    required String number,
    required RecoveryForCompany company,
  }) {
    reset();
    state = AccountRecoveryState(
      company: company,
      letter: letter,
      number: number,
    );
  }

  /// Empieza la reactivacion de quien inicio sesion con el onboarding
  /// pendiente, con la cedula de su cuenta.
  ///
  /// Es el mismo proceso que "Ya tenía usuario del SENIAT"
  /// (`/api/onboarding/process`), abierto y cerrado con la sesion: ver
  /// [closesWithSession].
  void startPending({
    required String letter,
    required String number,
    required RecoveryForPending pending,
  }) {
    reset();
    state = AccountRecoveryState(
      reactivating: true,
      pending: pending,
      letter: letter,
      number: number,
    );
  }

  /// Olvida todo.
  void reset() {
    // La clave retenida para la biometria no sobrevive al flujo.
    ref.read(pendingBiometricPasswordProvider).clear();
    saimeVerified = false;
    lookupError = null;
    openRejection = null;
    activationEntry = null;
    _ticket = null;
    _verifications.clear();
    _confirmedByProcess.clear();
    passwordSaved = false;
    addressSaved = false;
    _savedAddress = null;
    sessionExpired = false;
    sendsExhausted = false;
    _session = null;
    hasSession = false;
    state = const AccountRecoveryState();
  }

  /// `true` si [open] pide el captcha ahora. Las dos aperturas lo llevan
  /// **por riesgo**, solo cuando el backend lo pidio ([CaptchaGate]): la
  /// reactivacion (`onboarding/process`) desde el 2026-11-23 y «Recuperar mis
  /// datos» (`recovery/open`) desde el 2026-11-24
  /// (`docs/2026-11-24-captcha-por-riesgo-restantes.md`).
  bool get opensWithCaptcha => ref.read(captchaGateProvider);

  /// Verifica el captcha, si hace falta, y abre la recuperacion de la
  /// cedula, leida o escrita.
  ///
  /// Si se mando, el desafio se renueva despues de abrirla: ya quedo usado,
  /// salvo tras los `503` de [RiskCaptcha.keepsToken].
  Future<String?> open(
    String letter,
    String number,
    String captchaCode,
  ) async {
    final captcha = await _riskCaptchaToken(captchaCode);
    if (captcha.error case final error?) return error;
    final token = captcha.token;

    final next = AccountRecoveryState(
      reactivating: state.reactivating,
      pending: state.pending,
      letter: letter,
      number: number,
    );
    openRejection = null;
    final RecoveryReply<Object?> reply;
    if (_process case final process?) {
      final opened = await process.open(
        serial: next.serial,
        captchaToken: token,
      );
      if (opened case RecoveryOk(:final value)) _adoptTicket(value);
      if (opened case RecoveryRejected(:final reason)) openRejection = reason;
      reply = opened;
    } else {
      reply = await _repository.start(
        serial: next.serial,
        captchaToken: token,
      );
    }
    final error = await _afterRiskOpen(reply, sentCaptcha: token != null);
    if (error == null) state = next;
    return error;
  }

  /// `true` si «Activa tu cuenta» abre con la entrada unica
  /// ([openActivation], B-34): la reactivacion real, sin empresa ni
  /// onboarding pendiente. Con `USE_FAKE_AUTH` no hay entrada y el router
  /// sigue la cadena de [open].
  bool get usesActivationEntry =>
      state.reactivating &&
      state.company == null &&
      state.pending == null &&
      ref.read(activationEntryRepositoryProvider) != null;

  /// Caso que devolvio la ultima [openActivation], o `null` si fallo o no
  /// se llamo. Lo lee el router para repartir.
  ActivationEntry? activationEntry;

  /// Abre «Activa tu cuenta» con la entrada unica: una sola llamada decide
  /// el caso de la cedula y abre su proceso.
  ///
  /// Con [ActivationPortalAccount] el proceso queda listo para el rostro de
  /// la reactivacion. Cualquier otro caso descarta el ticket anterior: el
  /// de una persona nueva lo adopta «Soy nuevo» desde el router. Devuelve el
  /// error a mostrar en la cedula, o `null`.
  Future<String?> openActivation(
    String letter,
    String number,
    String captchaCode,
  ) async {
    final entries = ref.read(activationEntryRepositoryProvider);
    if (entries == null) return _noProcessMessage;
    activationEntry = null;
    openRejection = null;
    final captcha = await _riskCaptchaToken(captchaCode);
    if (captcha.error case final error?) {
      // Lo frena la app antes de llamar: el error es del captcha.
      openRejection = RecoveryRejection.captcha;
      return error;
    }
    final token = captcha.token;

    final next = AccountRecoveryState(
      reactivating: true,
      letter: letter,
      number: number,
    );
    activationEntry = null;
    openRejection = null;
    final reply = await entries.open(serial: next.serial, captchaToken: token);
    switch (reply) {
      case RecoveryOk(value: ActivationPortalAccount(:final ticket)):
        _adoptTicket(ticket);
        activationEntry = reply.value;
      case RecoveryOk(:final value):
        _ticket = null;
        activationEntry = value;
      case RecoveryRejected(:final reason):
        openRejection = reason;
      case RecoveryFailed():
        break;
    }
    final error = await _afterRiskOpen(reply, sentCaptcha: token != null);
    if (error == null) state = next;
    return error;
  }

  /// Verifica el captcha si el aviso lo pide y devuelve su token, o el error
  /// a mostrar. Sin aviso no hay token ni error.
  Future<({String? token, String? error})> _riskCaptchaToken(
    String captchaCode,
  ) async {
    if (!opensWithCaptcha) return (token: null, error: null);
    final challenge = ref.read(captchaProvider).value;
    if (challenge == null) {
      return (token: null, error: RecoveryIdentifyStep.missingCaptchaMessage);
    }
    final rejected = await RecoveryIdentifyStep.checkCaptcha(
      ref,
      challenge.token,
      captchaCode,
    );
    if (rejected != null) return (token: null, error: rejected.message);
    return (token: challenge.token, error: null);
  }

  /// Guarda el proceso recien abierto y olvida los envios del anterior.
  void _adoptTicket(ReactivationTicket ticket) {
    _ticket = ticket;
    _verifications.clear();
    _confirmedByProcess.clear();
    sessionExpired = false;
    // Un proceso nuevo no tiene el domicilio del anterior: su cierre tiene
    // que pasar otra vez por el.
    addressSaved = false;
    _savedAddress = null;
  }

  /// Despues de una apertura: enciende o apaga el aviso del captcha, renueva
  /// el desafio si se gasto y devuelve el error a mostrar, o `null`.
  Future<String?> _afterRiskOpen(
    RecoveryReply<Object?> reply, {
    required bool sentCaptcha,
  }) async {
    await RecoveryIdentifyStep.afterRiskAttempt(
      ref,
      reply,
      sentCaptcha: sentCaptcha,
    );
    return RecoveryIdentifyStep.captchaOutcomeOf(reply)?.message ??
        _messageOf(reply);
  }

  /// Abre el proceso del onboarding pendiente con la sesion, sin captcha. La
  /// cedula la pone el servidor: es la de la cuenta.
  Future<String?> openWithSession() async {
    final pending = _pendingProcess;
    if (pending == null) return _noProcessMessage;
    openRejection = null;
    final reply = await pending.open();
    if (reply case RecoveryOk(:final value)) _adoptTicket(value);
    if (reply case RecoveryRejected(:final reason)) openRejection = reason;
    return _messageOf(reply);
  }

  /// Abre el proceso de la cedula con la sesion de la empresa, sin captcha.
  ///
  /// Si el servidor ya no acepta esa sesion (vencio o gasto sus aperturas),
  /// la descarta y devuelve [companySessionMessage] (o su version sin
  /// captcha): [open] sigue el camino de siempre.
  Future<String?> openForCompany(String letter, String number) async {
    final process = _process;
    final token = state.companySessionToken;
    if (process == null || token == null) return _noProcessMessage;
    final next = AccountRecoveryState(
      reactivating: state.reactivating,
      companySessionToken: token,
      letter: letter,
      number: number,
    );
    openRejection = null;
    final reply = await process.openForCompany(
      serial: next.serial,
      legalSessionToken: token,
    );
    switch (reply) {
      case RecoveryOk(:final value):
        _adoptTicket(value);
        state = next;
        return null;
      case RecoveryRejected(reason: RecoveryRejection.companySession):
        state = state.withoutCompanySession();
        return opensWithCaptcha
            ? companySessionMessage
            : companySessionNoCaptchaMessage;
      case RecoveryRejected(:final reason):
        openRejection = reason;
        return _messageOf(reply);
      case RecoveryFailed():
        return _messageOf(reply);
    }
  }

  /// Crea la verificacion facial con la referencia del proceso y devuelve el
  /// codigo que abre la camara.
  Future<Result<String>> startFaceCheck() async {
    final process = _process;
    final ticket = _ticket;
    if (process == null || ticket == null) return _noProcess();
    return _resultOf(
      _noteExpiry(
        await process.startFaceCheck(
          serial: state.serial,
          referenceCode: ticket.referenceCode,
        ),
      ),
    );
  }

  /// Pregunta al proceso si el rostro ya quedo aprobado. Al confirmarse,
  /// guarda a la persona con los datos del padron.
  Future<Result<IdentityCheck>> checkIdentity() async {
    final process = _process;
    final ticket = _ticket;
    if (process == null || ticket == null) return _noProcess();
    final reply = _noteExpiry(
      await process.confirmIdentity(ticket.sessionToken),
    );
    if (reply case RecoveryOk(value: IdentityConfirmed(:final person))) {
      // Repetida con la identidad ya confirmada trae las empresas en `null`:
      // se conservan las que ya llegaron.
      final known = state.person?.companies;
      state = state.copyWith(
        person: person.companies == null && known != null
            ? person.copyWith(companies: known)
            : person,
      );
    }
    return _resultOf(reply);
  }

  /// "Saltar verificación" del flavor dev: da por verificada la identidad del
  /// proceso abierto, con [bypass], sin rostro. Devuelve el mensaje a mostrar
  /// si fallo.
  ///
  /// Despues, [findPerson] confirma la identidad y recibe los datos del
  /// padron aunque SAIME no tenga ninguna certificacion.
  Future<String?> forceIdentity(IdentityBypass bypass) async {
    final ticket = _ticket;
    if (ticket == null) return _noProcessMessage;
    final forced = state.reactivating
        ? await bypass.forceVerified(state.serial)
        : await bypass.forceRecoveryVerified(ticket.sessionToken);
    return forced.failureOrNull?.message;
  }

  /// Busca a la persona despues de aprobar el rostro.
  ///
  /// Una cedula de prueba del modo empresa no consulta nada: su persona es
  /// la de la demo.
  Future<PersonLookup> findPerson() async {
    if (state.company?.simulatedPerson case final person?) {
      state = state.copyWith(person: person);
      return PersonLookup.found;
    }
    if (usesProcess) return _findPersonInProcess();
    final reply = await _repository.personFor(
      state.serial,
      verifiedBySaime: saimeVerified,
    );
    switch (reply) {
      case RecoveryOk(:final value?):
        state = state.copyWith(person: value);
        return PersonLookup.found;
      case RecoveryOk():
        return PersonLookup.noAccount;
      case RecoveryRejected(:final message):
        lookupError = message;
        return PersonLookup.failed;
      case RecoveryFailed(:final failure):
        lookupError = failure.message;
        return PersonLookup.failed;
    }
  }

  /// En el proceso la persona llega con el rostro aprobado. Si no llego
  /// ("Saltar verificación" del flavor dev, que fuerza la fila sin rostro),
  /// se pregunta una vez: con la fila verificada el servidor la devuelve.
  Future<PersonLookup> _findPersonInProcess() async {
    if (state.person != null) return PersonLookup.found;
    switch (await checkIdentity()) {
      case Success(value: IdentityConfirmed()):
        return PersonLookup.found;
      case Success(value: IdentityRejected(:final message)):
        lookupError = message;
      case Success(value: IdentityPending()):
        lookupError = 'Aún no ha completado la verificación de identidad.';
      case Error(:final failure):
        lookupError = failure.message;
    }
    return PersonLookup.failed;
  }

  /// Dato registrado de [channel].
  String destinationOf(RecoveryChannel channel) => switch (channel) {
    RecoveryChannel.email => state.person!.email,
    RecoveryChannel.sms => state.person!.phone,
  };

  /// Manda el codigo al dato registrado, o a [newDestination] si lo cambia.
  Future<String?> sendCode(
    RecoveryChannel channel, {
    String? newDestination,
  }) async {
    final destination = newDestination ?? destinationOf(channel);
    final String? error;
    if (_process case final process?) {
      final ticket = _ticket;
      if (ticket == null) return _noProcessMessage;
      final reply = _noteExpiry(
        await process.sendCode(
          sessionToken: ticket.sessionToken,
          channel: channel,
          destination: destination,
        ),
      );
      if (reply case RecoveryOk(:final value)) {
        // `null`: ese dato ya estaba confirmado y no se envio nada.
        if (value == null) {
          _verifications.remove(channel);
          _confirmedByProcess.add(channel);
          // El proceso ya lo tiene confirmado: la secuencia sigue sin pedir
          // un codigo que no se envio.
          state = state.copyWith(verified: {...state.verified, channel});
        } else {
          _verifications[channel] = value;
          _confirmedByProcess.remove(channel);
          // Con un codigo enviado, el proceso tiene ese canal sin confirmar
          // (a otro destino lo baja a 'N'): si la persona vuelve atras sin
          // validarlo, hay que pedirlo de nuevo antes de la clave.
          if (state.verified.contains(channel)) {
            state = state.copyWith(
              verified: {...state.verified}..remove(channel),
            );
          }
        }
      }
      sendsExhausted = switch (reply) {
        RecoveryRejected(reason: RecoveryRejection.tooManyCodes) => true,
        _ => false,
      };
      error = _messageOf(reply);
    } else {
      error = _messageOf(
        await _repository.sendCode(channel: channel, destination: destination),
      );
    }
    if (error == null && newDestination != null) {
      state = state.copyWith(pendingDestination: newDestination);
    }
    return error;
  }

  /// Valida el codigo. Si era de un dato nuevo, ese pasa a ser el registrado.
  Future<String?> verifyCode(
    RecoveryChannel channel,
    String code, {
    bool isNewDestination = false,
  }) async {
    final error = _process == null
        ? _messageOf(await _repository.verifyCode(channel: channel, code: code))
        : await _verifyInProcess(channel, code);
    if (error != null) return error;

    final destination = isNewDestination ? state.pendingDestination : null;
    final person = state.person!;
    state = state.copyWith(
      verified: {...state.verified, channel},
      changed: destination == null ? null : {...state.changed, channel},
      person: destination == null
          ? null
          : switch (channel) {
              RecoveryChannel.email => person.copyWith(email: destination),
              RecoveryChannel.sms => person.copyWith(phone: destination),
            },
    );
    return null;
  }

  /// Valida contra el proceso.
  ///
  /// Sin `verificationId` no se llama: o el ultimo envio dijo que el dato ya
  /// estaba confirmado, o el codigo ya se gasto en los intentos anteriores. Dar
  /// por bueno el segundo caso dejaba el canal confirmado solo en la app, y
  /// el cierre respondia 409 «Confirme su correo y su teléfono».
  Future<String?> _verifyInProcess(RecoveryChannel channel, String code) async {
    final ticket = _ticket;
    if (ticket == null) return _noProcessMessage;
    codeWasWrong = false;
    final sent = _verifications[channel];
    if (sent == null) {
      return _confirmedByProcess.contains(channel) ? null : spentCodeMessage;
    }
    final reply = _noteExpiry(
      await _process!.verifyCode(
        sessionToken: ticket.sessionToken,
        verificationId: sent.verificationId,
        code: code,
      ),
    );
    // `_noteExpiry` ya limpio todo: no se repone el codigo.
    if (sessionExpired) return _messageOf(reply);
    // Tres intentos (2026-11-23): mientras queden, o si el servidor no dice
    // cuantos, sirve el mismo codigo. Sin respuesta (sin red, 5xx) no se sabe
    // si el intento llego a gastarse: se deja reintentar, y si el codigo ya
    // no servia el servidor lo dira.
    final kept = switch (reply) {
      RecoveryRejected(
        reason: RecoveryRejection.wrongCode,
        :final remainingAttempts,
      )
          when (remainingAttempts ?? 1) > 0 =>
        sent.withAttemptsLeft(remainingAttempts),
      RecoveryFailed(failure: NetworkFailure() || ServerFailure()) => sent,
      _ => null,
    };
    codeWasWrong = kept != null && reply is RecoveryRejected<void>;
    if (kept == null) {
      _verifications.remove(channel);
    } else {
      _verifications[channel] = kept;
    }
    return _messageOf(reply);
  }

  /// El codigo enviado por [channel] que todavia sirve, o `null`.
  SentContactCode? sentCode(RecoveryChannel channel) => _verifications[channel];

  /// `true` si el ultimo codigo de [channel] sigue vigente para otro intento:
  /// le quedan, o la validacion anterior no tuvo respuesta del servidor. Si
  /// es `false` tras un rechazo, hay que pedir un codigo nuevo.
  bool canRetryCode(RecoveryChannel channel) =>
      _verifications.containsKey(channel);

  /// Guarda la clave nueva. En el proceso, es el cierre: devuelve la sesion,
  /// que el router adopta con [takeSession]. Repetirlo tras un cierre que ya
  /// se hizo no vuelve a llamar.
  Future<String?> savePassword(String password) async {
    final process = _process;
    if (process == null) {
      return _messageOf(await _repository.savePassword(password));
    }
    if (passwordSaved) return null;
    final ticket = _ticket;
    if (ticket == null) return _noProcessMessage;
    return _afterClose(
      await process.complete(
        sessionToken: ticket.sessionToken,
        password: password,
      ),
    );
  }

  /// Cierra el onboarding pendiente sin clave: guarda los contactos
  /// verificados, marca el onboarding y devuelve la sesion nueva, que el
  /// router adopta con [takeSession]. Repetirlo tras un cierre que ya se
  /// hizo no vuelve a llamar.
  Future<String?> closeWithSession() async {
    final pending = _pendingProcess;
    if (pending == null) return _noProcessMessage;
    if (passwordSaved) return null;
    final ticket = _ticket;
    if (ticket == null) return _noProcessMessage;
    return _afterClose(await pending.complete(ticket.sessionToken));
  }

  /// Lo comun a los dos cierres: guarda la sesion y, si el proceso dice que
  /// faltan contactos, olvida los que la app creia confirmados.
  String? _afterClose(RecoveryReply<AuthTokens?> closed) {
    final reply = _noteExpiry(closed);
    if (reply case RecoveryOk(:final value)) {
      passwordSaved = true;
      _session = value;
      _ticket = null;
    }
    // El proceso no tiene los dos contactos confirmados. Lo que la app creia
    // confirmado no sirve: se olvida, y la secuencia los vuelve a pedir. El
    // envio responde `confirmed: true` por los que el proceso si tiene.
    if (reply case RecoveryRejected(
      reason: RecoveryRejection.contactsPending,
    )) {
      _verifications.clear();
      _confirmedByProcess.clear();
      state = state.copyWith(verified: const {});
    }
    return _messageOf(reply);
  }

  /// La sesion del cierre, una sola vez. `null` si no la hubo o ya se tomo.
  AuthTokens? takeSession() {
    final session = _session;
    _session = null;
    return session;
  }

  /// Guarda lo escrito en el formulario del domicilio.
  void setAddress(FiscalAddress address) =>
      state = state.copyWith(address: address);

  /// Domicilio del proceso, o `null` si este recorrido no lo guarda asi:
  /// fuera de la reactivacion (tambien la pendiente) o con `USE_FAKE_AUTH`.
  ProcessAddressRepository? get _processAddress =>
      state.reactivating && state.company == null && usesProcess
      ? ref.read(processAddressRepositoryProvider)
      : null;

  /// `true` si el domicilio se lee y se guarda con el proceso, **antes** de
  /// la clave y del cierre (B-36, backend `d5fcc6c8`): la reactivacion y el
  /// onboarding pendiente reales. Sin esto (modo empresa y `USE_FAKE_AUTH`)
  /// el domicilio va despues de la clave, contra la cuenta simulada.
  bool get savesAddressInProcess => _processAddress != null;

  /// `true` cuando el proceso ya guardo el domicilio: si el cierre pide
  /// otra vez un contacto, la secuencia vuelve a la clave (o al cierre) sin
  /// pedirlo de nuevo.
  bool addressSaved = false;

  /// El domicilio que guardo el proceso, para reconocerlo si se confirma
  /// otra vez despues del cierre.
  FiscalAddress? _savedAddress;

  /// Precarga el formulario con el domicilio que tiene el padron. Solo si
  /// todavia no hay uno escrito. Mientras espera, el estado marca
  /// [AccountRecoveryState.prefillingAddress] (se marca antes de la primera
  /// espera, asi que la ruta ya lo ve al empujarse). Un fallo deja el
  /// formulario vacio: la persona lo escribe. Una sesion vencida marca
  /// [sessionExpired].
  Future<void> loadAddress() async {
    final repository = _processAddress;
    final ticket = _ticket;
    final written = state.address != const FiscalAddress();
    if (written || repository == null || ticket == null) return;
    state = state.copyWith(prefillingAddress: true);
    final reply = _noteExpiry(await repository.load(ticket.sessionToken));
    if (!ref.mounted) return;
    final loaded = switch (reply) {
      RecoveryOk(:final value?) when state.address == const FiscalAddress() =>
        value,
      _ => null,
    };
    state = state.copyWith(address: loaded, prefillingAddress: false);
  }

  /// Lo que se responde si, con el proceso ya cerrado, se confirma un
  /// domicilio distinto del que se guardo: el proceso ya no lo acepta.
  static const addressAlreadySavedMessage =
      'Tu domicilio ya quedó guardado. Si necesitas cambiarlo, hazlo desde '
      'tu perfil cuando entres.';

  /// Confirma el domicilio y devuelve el error a mostrar, o `null`.
  ///
  /// Con [savesAddressInProcess] lo guarda en el proceso con su token: hay
  /// que esperar esta respuesta antes de cerrar. El rechazo trae el texto
  /// del servidor (un dato por corregir o un reintento) y la sesion vencida
  /// marca [sessionExpired]. Sin proceso, en la cuenta simulada.
  Future<String?> saveAddress(FiscalAddress address) async {
    final repository = _processAddress;
    if (repository == null) {
      return _messageOf(await _repository.saveAddress(address));
    }
    final ticket = _ticket;
    if (ticket == null) {
      // Ya cerrado: volver al domicilio y confirmarlo otra vez no cambia
      // nada si es el mismo.
      final saved = _savedAddress;
      if (!addressSaved || saved == null) return _noProcessMessage;
      return address.sameAs(saved) ? null : addressAlreadySavedMessage;
    }
    final reply = _noteExpiry(
      await repository.save(
        sessionToken: ticket.sessionToken,
        address: address,
      ),
    );
    if (reply is RecoveryOk) {
      addressSaved = true;
      _savedAddress = address;
    }
    return _messageOf(reply);
  }

  /// Anota la sesion vencida y suelta su token: ningun paso vuelve a
  /// llamar con el.
  RecoveryReply<T> _noteExpiry<T>(RecoveryReply<T> reply) {
    if (reply case RecoveryRejected(reason: RecoveryRejection.sessionExpired)) {
      sessionExpired = true;
      _ticket = null;
      _verifications.clear();
      _confirmedByProcess.clear();
    }
    return reply;
  }

  static const _noProcessMessage =
      'El proceso no está abierto. Comienza de nuevo con tu cédula.';

  Result<T> _noProcess<T>() =>
      const Error(UnknownFailure(message: _noProcessMessage));

  Result<T> _resultOf<T>(RecoveryReply<T> reply) => switch (reply) {
    RecoveryOk(:final value) => Success(value),
    RecoveryRejected(:final message) => Error(
      ValidationFailure(message: message),
    ),
    RecoveryFailed(:final failure) => Error(failure),
  };

  String? _messageOf<T>(RecoveryReply<T> reply) => switch (reply) {
    RecoveryOk() => null,
    RecoveryRejected(:final message) => message,
    RecoveryFailed(:final failure) => failure.message,
  };
}
