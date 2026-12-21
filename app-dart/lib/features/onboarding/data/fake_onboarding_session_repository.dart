import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/onboarding_session_repository.dart';

/// Sesion de onboarding en memoria, para el flavor dev sin backend.
///
/// Imita las reglas del servidor que cambian la UI:
/// - la **primera** consulta de cada cedula —identificarla o abrir— responde
///   404, para poder recorrer la prueba de vida; desde la segunda pasa;
/// - [registeredSerial] figura como ya inscrita en el RIF;
/// - reabrir pisa el token anterior pero conserva los contactos anotados;
/// - el SMS exige el correo anotado;
/// - el codigo valido es [demoCode], **cualquier** intento consume la
///   verificacion y pedir otro anula el anterior del mismo canal.
class FakeOnboardingSessionRepository implements OnboardingSessionRepository {
  /// Crea el fake.
  ///
  /// [latency] simula la red para que los estados de carga se vean.
  FakeOnboardingSessionRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Codigo que el fake acepta. Es el mismo de la demo.
  static const String demoCode = OnboardingDemoSource.demoOtp;

  /// Cedula que el fake trata como ya inscrita en el RIF.
  static const String registeredSerial = 'V-11111111';

  /// Demora simulada de cada llamada.
  final Duration latency;

  final _seenSerials = <String>{};
  final _sessions = <String, _FakeSession>{};
  final _codes = <String, _FakeCode>{};

  /// Intentos por codigo, como en el servidor.
  static const attemptsPerCode = 3;
  var _counter = 0;

  static const _expiredMessage =
      'La inscripción no es válida o ya venció. Comience de nuevo.';

  static const _expired = ValidationFailure(
    message: _expiredMessage,
    fieldErrors: {
      expiredSessionField: [_expiredMessage],
    },
  );

  @override
  Future<Result<IdentityLookup>> identify({
    required IdentityDocument document,
  }) async {
    await Future<void>.delayed(latency);
    if (document.serial == registeredSerial) {
      return const Success(
        IdentityLookup(
          registered: true,
          verified: true,
          taxpayer: IdentifiedTaxpayer(
            givenName: 'MARIANA',
            surname: 'SALAS',
            rif: 'V111111110',
          ),
        ),
      );
    }
    if (_seenSerials.add(document.serial)) {
      return const Error(
        NotFoundFailure(message: 'No encontramos una verificación facial.'),
      );
    }
    return const Success(IdentityLookup(registered: false, verified: true));
  }

  /// Abre la sesion de [document], o retoma la que ya tenia. La primera vez
  /// responde que no paso la verificacion facial.
  ///
  /// **Solo para tests**: la app ya no abre la sesion por aca (el token llega
  /// del proceso), pero los tests de los contactos necesitan una.
  Future<Result<OnboardingSession>> open({
    required IdentityDocument document,
  }) async {
    await Future<void>.delayed(latency);
    if (_seenSerials.add(document.serial)) {
      return const Error(
        NotFoundFailure(message: 'No encontramos una verificación facial.'),
      );
    }
    // Una persona tiene una inscripcion en curso: el token nuevo pisa al
    // anterior, pero los contactos ya anotados siguen ahi.
    final previous = _sessions.entries
        .where((entry) => entry.value.serial == document.serial)
        .firstOrNull;
    if (previous != null) _sessions.remove(previous.key);

    final token = 'fake-onboarding-${++_counter}';
    _sessions[token] = previous?.value ?? _FakeSession(document.serial);
    return Success(_toEntity(token));
  }

  @override
  Future<Result<ContactAvailability>> availability({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) async {
    await Future<void>.delayed(latency);
    if (_session(sessionToken) == null) return const Error(_expired);
    return Success(
      _looksValid(channel, destination)
          ? const ContactAvailability.available()
          : const ContactAvailability.unavailable(
              ContactUnavailableReason.invalidFormat,
            ),
    );
  }

  @override
  Future<Result<OtpChallenge>> requestCode({
    required String sessionToken,
    required VerificationChannel channel,
    required String destination,
  }) async {
    await Future<void>.delayed(latency);
    final session = _session(sessionToken);
    if (session == null) return const Error(_expired);
    if (channel == VerificationChannel.sms && !session.emailSent) {
      return const Error(
        ValidationFailure(message: 'Confirma primero tu correo electrónico'),
      );
    }
    if (!_looksValid(channel, destination)) {
      return const Error(
        ValidationFailure(message: 'El formato del contacto no es válido.'),
      );
    }

    // Pedir otro anula el anterior del mismo canal.
    _codes.removeWhere(
      (_, code) => code.sessionToken == sessionToken && code.channel == channel,
    );
    switch (channel) {
      case VerificationChannel.email:
        session.emailSent = true;
      case VerificationChannel.sms:
        session.phoneSent = true;
    }

    final id = '${++_counter}';
    _codes[id] = _FakeCode(sessionToken, channel);
    return Success(
      OtpChallenge(
        verificationId: id,
        channel: channel,
        maskedDestination: _mask(destination),
        expiresAt: DateTime.now().add(const Duration(minutes: 5)),
        attemptsLeft: attemptsPerCode,
      ),
    );
  }

  @override
  Future<Result<OnboardingNextStep>> validateCode({
    required String sessionToken,
    required String verificationId,
    required String code,
  }) async {
    await Future<void>.delayed(latency);
    if (_session(sessionToken) == null) return const Error(_expired);

    final pending = _codes[verificationId];
    if (pending == null || pending.sessionToken != sessionToken) {
      return const Error(
        ValidationFailure(
          message:
              'La verificación ya no está activa. Solicita un código nuevo.',
        ),
      );
    }
    if (code != demoCode) {
      // El tercer error consume la verificacion.
      final remaining = --pending.attemptsLeft;
      if (remaining == 0) _codes.remove(verificationId);
      return Error(
        ValidationFailure(
          message: ContactOtp.wrongCodeMessage(remaining),
          remainingAttempts: remaining,
          code: ContactOtp.invalidCode,
        ),
      );
    }
    _codes.remove(verificationId);
    return Success(_toEntity(sessionToken).nextStep);
  }

  /// La sesion de [token]. Los procesos de demo ("Soy nuevo" en
  /// `FakeNewPersonRepository` y el del usuario existente en
  /// `FakeExistingPersonProcessRepository`) abren la suya en otro fake: sus
  /// tokens se aceptan aca, como en el servidor, donde los `contacts/*`
  /// sirven a los procesos.
  _FakeSession? _session(String token) =>
      token.startsWith(newPersonToken) || token.startsWith(existingProcessToken)
      ? _sessions.putIfAbsent(token, () => _FakeSession(token))
      : _sessions[token];

  /// Prefijo de los tokens que abre el "Soy nuevo" de demo.
  static const newPersonToken = 'fake-new-person';

  /// Prefijo de los tokens que abre el proceso de demo del usuario
  /// existente.
  static const existingProcessToken = 'fake-existing-process';

  OnboardingSession _toEntity(String token) {
    final session = _sessions[token]!;
    return OnboardingSession(
      token: token,
      expiresAt: DateTime.now().add(const Duration(hours: 12)),
      email: SessionContact(confirmed: session.emailSent),
      phone: SessionContact(confirmed: session.phoneSent),
      nextStep: !session.emailSent
          ? OnboardingNextStep.confirmEmail
          : !session.phoneSent
          ? OnboardingNextStep.confirmPhone
          : OnboardingNextStep.readyToRegister,
    );
  }

  static bool _looksValid(VerificationChannel channel, String value) =>
      switch (channel) {
        VerificationChannel.email => value.contains('@') && value.contains('.'),
        VerificationChannel.sms =>
          value.replaceAll(RegExp(r'\D'), '').length >= 10,
      };

  static String _mask(String value) => value.length <= 3
      ? value
      : '${'*' * (value.length - 3)}${value.substring(value.length - 3)}';
}

class _FakeSession {
  _FakeSession(this.serial);

  final String serial;
  bool emailSent = false;
  bool phoneSent = false;
}

class _FakeCode {
  _FakeCode(this.sessionToken, this.channel);

  final String sessionToken;
  final VerificationChannel channel;

  int attemptsLeft = FakeOnboardingSessionRepository.attemptsPerCode;
}
