import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/legal_onboarding_repository.dart';

/// `onboarding/legal` de demo para `USE_FAKE_AUTH`.
///
/// Conoce solo la empresa de demo con el onboarding pendiente. La inscripcion
/// de una empresa nueva tarda una consulta: la primera dice "en proceso" y la
/// segunda "completada", para poder ver la pantalla de espera. Vincular deja
/// a la persona lista, porque en demo ya hizo su onboarding.
class FakeLegalOnboardingRepository implements LegalOnboardingRepository {
  /// Crea la fuente con [latency] simulada.
  FakeLegalOnboardingRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Demora simulada de la red.
  final Duration latency;

  /// Mensaje del backend para un token que no existe o ya vencio.
  static const expiredMessage =
      'La identificación de la empresa no es válida o ya venció. '
      'Comience de nuevo.';

  final Map<String, NewCompanyApplication> _inscriptions = {};
  final Map<String, int> _polls = {};
  final Set<String> _identified = {};
  var _sequence = 0;

  Future<void> _wait() async {
    // Sin latencia no se crea timer: dentro del reloj falso de un test de
    // widgets, un `Future.delayed(Duration.zero)` que nadie bombea no termina
    // nunca.
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  String _token(String kind) => 'fake-legal-$kind-${_sequence++}';

  /// La empresa de demo esta registrada sin activar (tiene el onboarding
  /// pendiente); cualquier otra es nueva.
  @override
  Future<Result<CompanyRegistration>> companyRegistration(String rif) async {
    await _wait();
    final compact = rif.replaceAll('-', '').toUpperCase();
    final demo = FakeAuthRemoteDataSource.demoCompanyRif
        .replaceAll('-', '')
        .toUpperCase();
    return Success(
      compact == demo
          ? CompanyRegistration.registered
          : CompanyRegistration.notRegistered,
    );
  }

  @override
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  }) async {
    await _wait();
    if (username.trim() !=
            FakeAuthRemoteDataSource.demoPendingCompanyUsername ||
        password != FakeAuthRemoteDataSource.demoPassword) {
      return const Error(NotFoundFailure(message: 'Credenciales incorrectas.'));
    }
    final token = _token('company');
    _identified.add(token);
    return Success(
      LegalIdentification(
        token: token,
        rif: FakeAuthRemoteDataSource.demoCompanyRif,
        legalName: 'INVERSIONES ORINOCO DIGITAL, C.A.',
        expiresAt: DateTime.now().add(const Duration(minutes: 30)),
      ),
    );
  }

  @override
  Future<Result<String>> submitNewCompany(
    NewCompanyApplication application,
  ) async {
    await _wait();
    final token = _token('inscription');
    _inscriptions[token] = application;
    _polls[token] = 0;
    return Success(token);
  }

  @override
  Future<Result<InscriptionStatus>> inscriptionStatus(String token) async {
    await _wait();
    final application = _inscriptions[token];
    if (application == null) {
      return const Error(NotFoundFailure(message: expiredMessage));
    }
    final polls = _polls[token] = (_polls[token] ?? 0) + 1;
    if (polls < 2) return const Success(InscriptionInProgress());

    _identified.add(token);
    return Success(
      InscriptionCompleted(
        LegalIdentification(
          token: token,
          rif: application.rif,
          legalName: application.legalName.trim().toUpperCase(),
          expiresAt: DateTime.now().add(const Duration(minutes: 30)),
        ),
      ),
    );
  }

  /// Toda cedula tiene su cuenta al dia: las que deciden otra cosa en la demo
  /// son las de prueba, que no llegan aca.
  @override
  Future<Result<CompanyPersonNextStep>> personNextStep({
    required String token,
    required IdentityDocument document,
  }) async {
    await _wait();
    if (!_identified.contains(token)) {
      return const Error(ValidationFailure(message: expiredMessage));
    }
    return const Success(CompanyPersonNextStep.signIn);
  }

  @override
  Future<Result<PersonLink>> linkPerson({
    required String token,
    required IdentityDocument document,
  }) async {
    await _wait();
    if (!_identified.contains(token)) {
      return const Error(ValidationFailure(message: expiredMessage));
    }
    return Success(
      PersonLink(
        // Lista para activar: como el real, sin sesion de contactos.
        companyRif:
            _inscriptions[token]?.rif ??
            FakeAuthRemoteDataSource.demoCompanyRif,
        relationType: '06',
      ),
    );
  }

  @override
  Future<Result<CompanyActivation>> activateCompany(String token) async {
    await _wait();
    if (!_identified.contains(token)) {
      return const Error(ValidationFailure(message: expiredMessage));
    }
    return Success(
      CompanyActivation(
        companyRif:
            _inscriptions[token]?.rif ??
            FakeAuthRemoteDataSource.demoCompanyRif,
        linkedPersons: 1,
      ),
    );
  }
}
