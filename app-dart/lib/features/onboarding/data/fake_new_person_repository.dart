import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/personal_data.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';

/// [NewPersonRepository] en memoria, para `USE_FAKE_AUTH` y los tests.
///
/// - [registeredSerial] ya tiene RIF y usuario: va al login;
/// - [rifWithoutAccountSerial] tiene RIF sin cuenta: abre normal, el
///   registro informa ese RIF (`READY_TO_REGISTER`) y el cierre crea solo la
///   cuenta con [rifWithoutAccountRif];
/// - cualquier otra cedula abre el proceso, el rostro se aprueba, el
///   domicilio se guarda y el cierre asigna [demoRif] con [demoSession];
/// - los usuarios de [takenUsernames] ya existen (los del prototipo del
///   12/11) y se proponen otros armados con [demoName].
class FakeNewPersonRepository implements NewPersonRepository {
  /// Crea el fake.
  FakeNewPersonRepository({this.latency = const Duration(milliseconds: 400)});

  /// Demora simulada de cada llamada.
  final Duration latency;

  /// Cedula que ya tiene cuenta. La misma de la demo del onboarding.
  static const registeredSerial = 'V-11111111';

  /// Cedula con RIF y sin cuenta.
  static const rifWithoutAccountSerial = 'V-22222222';

  /// RIF que asigna el cierre de demo.
  static const demoRif = 'V000000019';

  /// RIF de [rifWithoutAccountSerial].
  static const rifWithoutAccountRif = 'V222222220';

  /// Sesion que devuelve el cierre de demo.
  static const demoSession = AuthTokens(accessToken: 'fake-new-account');

  /// Nombre que devuelve la identidad de demo.
  static const demoName = 'MARIANA SALAS';

  /// Usuarios que ya existen en la demo (`USUARIOS_TOMADOS` de `pasos.tsx`).
  static const takenUsernames = {
    'msalas',
    'mariana',
    'msalas1985',
    'marianas',
    'admin',
    'seniat',
    'usuario',
  };

  /// Lo que la demo propone cuando el usuario esta tomado: las propuestas de
  /// `pasos.tsx` con el nombre de [demoName].
  static const demoSuggestions = ['msalas85', 'marianas2026', 'marianasalas'];

  /// Lo que se pidio, para los tests.
  final List<String> calls = [];

  /// Usuario del ultimo cierre, para los tests.
  String? lastUsername;

  /// Datos personales del ultimo registro, para los tests.
  PersonalData? lastPersonalData;

  /// Cedula del ultimo proceso abierto.
  String? _openedSerial;

  Future<void> _wait() async {
    // Sin latencia no se crea timer: en el reloj falso de un test de widgets
    // un `Future.delayed(Duration.zero)` que nadie bombea no termina nunca.
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Result<NewPersonOpening>> open({
    required IdentityDocument document,
    String? captchaToken,
  }) async {
    await _wait();
    calls.add('open:${document.serial}');
    _openedSerial = document.serial;
    return Success(switch (document.serial) {
      registeredSerial => const NewPersonHasAccount(),
      _ => const NewPersonOpened(
        sessionToken: 'fake-new-person',
        referenceCode: 'N-NP-fake',
      ),
    });
  }

  @override
  Future<Result<String>> startFaceCheck({
    required IdentityDocument document,
    required String referenceCode,
  }) async {
    await _wait();
    calls.add('face:$referenceCode');
    return const Success('fake-certification');
  }

  @override
  Future<Result<ProcessIdentityCheck>> confirmIdentity(
    String sessionToken,
  ) async {
    await _wait();
    calls.add('identity');
    return const Success(ProcessIdentityConfirmed(demoName));
  }

  @override
  Future<Result<NewPersonRegistration>> register({
    required String sessionToken,
    required FiscalAddress address,
    String? nationalityCode,
    PersonalData? personalData,
  }) async {
    await _wait();
    calls.add('register:${nationalityCode ?? 'VE'}');
    lastPersonalData = personalData;
    return Success(
      _openedSerial == rifWithoutAccountSerial
          ? const NewPersonRegistrationRifWithoutAccount(rifWithoutAccountRif)
          : const NewPersonRegistrationSaved(),
    );
  }

  @override
  Future<Result<UsernameCheck>> checkUsername({
    required String sessionToken,
    required String username,
  }) async {
    await _wait();
    calls.add('username:$sessionToken:$username');
    return Success(
      takenUsernames.contains(username)
          ? const UsernameRejected(
              UsernameRejection.taken,
              suggestions: demoSuggestions,
            )
          : const UsernameFree(),
    );
  }

  @override
  Future<NewPersonCompletion> complete({
    required String sessionToken,
    required String password,
    required String username,
  }) async {
    await _wait();
    calls.add('complete');
    lastUsername = username;
    if (takenUsernames.contains(username)) {
      return const NewPersonUsernameTaken(suggestions: demoSuggestions);
    }
    return NewPersonCompleted(
      rif: _openedSerial == rifWithoutAccountSerial
          ? rifWithoutAccountRif
          : demoRif,
      session: demoSession,
      username: username,
    );
  }

  @override
  Future<NewPersonCompletion> settle(String sessionToken) async {
    await _wait();
    calls.add('settle');
    return const NewPersonCompleted();
  }
}
