import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/simulated_captcha_risk.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_identity_service.dart';
import 'package:seniat/features/auth/data/auth_api.dart';
import 'package:seniat/features/auth/data/auth_repository_impl.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';

/// Origen remoto de los datos de autenticacion.
///
/// Existe la interfaz —y no se usa [AuthApi] directamente— para poder cambiar
/// la implementacion real por [FakeAuthRemoteDataSource] cuando el backend no
/// esta disponible, sin tocar el repositorio.
///
/// **Contrato de errores:** las implementaciones lanzan [DioException], igual
/// que retrofit. El repositorio es el que traduce a `Failure`. El fake respeta
/// esto a proposito: si devolviera errores de otra forma, el camino de error
/// que se ejercita en dev no seria el mismo que corre en produccion, que es
/// justo el que mas interesa probar.
abstract interface class AuthRemoteDataSource {
  /// `POST /api/auth/signin`.
  ///
  /// [username] es el usuario del portal SENIAT, no un correo.
  Future<SignInResponseDto> signIn({
    required String username,
    required String password,
    String? captchaToken,
  });

  /// `GET /api/auth/session/active` de [username] en el canal de la app.
  ///
  /// [username] va tal como viajaria a [signIn]: el backend no lo pasa a
  /// minusculas.
  Future<SessionActiveResponseDto> sessionActive(String username);

  /// `GET /api/auth/me`.
  Future<MeResponseDto> me();

  /// `POST /api/auth/signin/switch`. [rif] va crudo (`J401084400`).
  Future<SignInResponseDto> switchSession(String rif);

  /// `POST /api/auth/signin/back`.
  Future<SignInResponseDto> restoreSession();

  /// `GET /api/auth/me` con [accessToken] y no con el token guardado.
  Future<MeResponseDto> meWith(String accessToken);
}

/// Implementacion contra la API real.
class ApiAuthRemoteDataSource implements AuthRemoteDataSource {
  /// Crea el datasource sobre el cliente REST generado. Con `device`, el
  /// `signin` declara el telefono; sin el (tests, scripts), va sin `device`.
  const ApiAuthRemoteDataSource(this._api, {this._device});

  final AuthApi _api;
  final DeviceIdentityService? _device;

  @override
  Future<SignInResponseDto> signIn({
    required String username,
    required String password,
    String? captchaToken,
  }) async {
    final device = await _device?.current();
    return _api.signIn(
      SignInRequestDto(
        user: username,
        password: password,
        captchaToken: captchaToken,
        device: switch (device) {
          final identity? => SignInDeviceDto(
            name: identity.name,
            os: identity.os,
            appVersion: identity.appVersion,
          ),
          null => null,
        },
      ),
    );
  }

  @override
  Future<SessionActiveResponseDto> sessionActive(String username) =>
      _api.sessionActive(username, SignInRequestDto.mobileChannel);

  @override
  Future<MeResponseDto> me() => _api.me();

  @override
  Future<SignInResponseDto> switchSession(String rif) =>
      _api.switchSession(SwitchSessionRequestDto(rif: rif));

  @override
  Future<SignInResponseDto> restoreSession() => _api.restoreSession();

  @override
  Future<MeResponseDto> meWith(String accessToken) =>
      _api.meWith('Bearer $accessToken');
}

/// Implementacion en memoria, para trabajar sin backend.
///
/// Se activa con `USE_FAKE_AUTH: true` en `config/dev.json`. `AppConfig` cruza
/// esa bandera con el flavor, asi que **no puede quedar activa fuera de `dev`**
/// aunque alguien la ponga en `staging.json` o `prod.json`.
///
/// Credenciales validas: el par [demoUsername] / [demoPassword], que es el que
/// muestran las maquetas del login. Cualquier otra combinacion produce el mismo
/// 401 que devolveria el backend, con el mensaje que pide el diseno.
///
/// **Que mas no simula, y por que.** El fake no ve el token de sesion: vive en
/// el almacenamiento seguro y lo agrega el `AuthInterceptor`. Por eso [me]
/// asume que el token presentado es valido, igual que haria el backend real,
/// que solo deja llegar a ese endpoint con una sesion vigente. Gracias a eso la
/// restauracion de sesion funciona en dev: al reabrir la app el token sigue
/// persistido aunque este objeto se haya recreado vacio.
class FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  /// Crea el fake.
  ///
  /// [latency] simula la demora de red para que los estados de carga de la UI
  /// se vean de verdad durante el desarrollo. Un fake instantaneo esconde
  /// spinners que nunca se pintan y carreras que si existen en produccion.
  FakeAuthRemoteDataSource({
    this.latency = const Duration(milliseconds: 600),
    this.anyCredentials = AppConfig.demoAnyLogin,
  });

  /// Acepta cualquier usuario y clave; el usuario desconocido entra como
  /// [demoUsername].
  final bool anyCredentials;

  /// Usuario de demostracion: el de Mariana en el prototipo del 12/11. Desde
  /// entonces ningun ingreso usa el RIF.
  static const demoUsername = 'msalas1985';

  /// Clave de demostracion. Tambien sale de las maquetas.
  static const demoPassword = 'Seniat2025*';

  /// Usuario de demostracion que **todavia no hizo el onboarding**.
  ///
  /// Entra con [demoPassword] y responde `onboarding: false`, para poder
  /// recorrer en dev sin backend el desvio obligatorio al flujo de activacion.
  static const demoPendingUsername = 'dzamora44';

  /// Empresa de demostracion que **todavia no hizo el onboarding**.
  ///
  /// Entra con [demoPassword] y es la cuenta del acceso empresarial ("la
  /// empresa ya tiene usuario SENIAT"): lleva al panel de la empresa, donde se
  /// identifica quien la opera.
  static const demoPendingCompanyUsername = 'jpendiente000000022';

  /// Mensaje del rechazo, tal como lo escribe el diseno.
  ///
  /// Se toma del repositorio en vez de repetirlo: es el mismo texto que la app
  /// muestra contra el backend real, y tenerlo dos veces garantiza que un dia
  /// dejen de coincidir.
  static const String wrongCredentialsMessage =
      AuthRepositoryImpl.wrongCredentialsMessage;

  /// Captcha por riesgo simulado: pide el captcha desde el segundo rechazo.
  final _risk = SimulatedCaptchaRisk();

  /// Usuario que devuelve el fake.
  ///
  /// Imita lo que responde `GET /api/auth/me` para una persona natural
  /// ordinaria, con RIF y nombre coherentes con los datos de demostracion de
  /// Inicio y Perfil: asi `dev` sin backend sigue entrando al Inicio personal.
  static const _demoUser = MeResponseDto(
    userId: 1,
    username: demoUsername,
    roles: ['CONTRIBUYENTE'],
    userRif: 'V123456789',
    nombreCompleto: 'MARIANA SALAS',
    personalidad: '1',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
    empresas: _demoEmpresas,
    documentoIdentidad: '1',
  );

  /// Igual que [_demoUser], pero sin la verificacion facial hecha.
  ///
  /// Tambien es accionista de la empresa demo: es quien la opera en el
  /// camino A, escribiendo en el panel su cedula (`V-00000001`).
  static const _demoPendingUser = MeResponseDto(
    userId: 3,
    username: demoPendingUsername,
    roles: ['CONTRIBUYENTE'],
    userRif: 'V123456789',
    nombreCompleto: 'MARIANA SALAS',
    personalidad: '1',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
    empresas: _demoEmpresas,
    onboarding: false,
    documentoIdentidad: '1',
  );

  /// La empresa demo, con su propia cuenta y sin la verificacion hecha.
  static const _demoPendingCompanyUser = MeResponseDto(
    userId: 4,
    username: demoPendingCompanyUsername,
    roles: ['CONTRIBUYENTE'],
    userRif: demoCompanyRif,
    nombreCompleto: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personalidad: '3',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
    onboarding: false,
  );

  /// RIF de la empresa demo. Formateado es `HomeDemoSource.companyRif`
  /// (`J000000022`), asi el Inicio empresarial de demo sigue apareciendo.
  static const demoCompanyRif = 'J000000022';

  static const _demoEmpresas = [
    EmpresaDto(
      razonSocial: 'MARIANA SALAS',
      tipoRelacion: 'ACCIONISTA',
      rifRelacion: demoCompanyRif,
      relacionRazonSocial: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    ),
  ];

  /// Lo que responde `/me` despues de cambiarse a la empresa demo.
  static const _demoCompanyUser = MeResponseDto(
    userId: 2,
    username: demoCompanyRif,
    roles: ['CONTRIBUYENTE'],
    userRif: demoCompanyRif,
    nombreCompleto: 'INVERSIONES ORINOCO DIGITAL, C.A.',
    personalidad: '3',
    tipoContribuyente: '00',
    indAgenteRet: 'N',
    empresas: _demoEmpresas,
    origen: 1,
    origenUsername: demoUsername,
  );

  /// Demora simulada de cada llamada.
  final Duration latency;

  /// Sesion vigente en memoria. `null` mientras no haya login en este proceso.
  MeResponseDto? _currentUser;

  var _tokenCounter = 0;

  /// Siempre `false`: el fake no lleva la cuenta de las sesiones abiertas
  /// porque no ve el `logout`, que va por `SessionController`. Si las contara
  /// aca, volver a entrar despues de cerrar sesion avisaria de una sesion que
  /// ya no existe.
  @override
  Future<SessionActiveResponseDto> sessionActive(String username) async {
    await Future<void>.delayed(latency);
    return const SessionActiveResponseDto(active: false);
  }

  @override
  Future<SignInResponseDto> signIn({
    required String username,
    required String password,
    String? captchaToken,
  }) async {
    await Future<void>.delayed(latency);

    // El usuario se compara sin distinguir mayusculas ni espacios de mas: el
    // teclado de un telefono capitaliza la primera letra sin que el usuario lo
    // pida, y rechazar por eso seria un error inventado por la maqueta.
    if (!anyCredentials && _risk.demandsCaptcha(captchaToken)) {
      throw _error(
        '/api/auth/signin',
        status: 400,
        message: 'Por seguridad, debe completar el captcha para continuar.',
        code: RiskCaptcha.requiredCode,
        captchaRequired: true,
      );
    }

    final normalized = username.trim().toLowerCase();
    final user = switch (normalized) {
      demoUsername => _demoUser,
      demoPendingUsername => _demoPendingUser,
      demoPendingCompanyUsername => _demoPendingCompanyUser,
      _ => anyCredentials ? _demoUser : null,
    };
    if (user == null || (!anyCredentials && password != demoPassword)) {
      throw _error(
        '/api/auth/signin',
        status: 401,
        message: wrongCredentialsMessage,
        captchaRequired: _risk.fail(),
      );
    }

    _risk.succeed();
    _currentUser = user;

    return SignInResponseDto(token: 'fake-jwt-${++_tokenCounter}');
  }

  @override
  Future<MeResponseDto> me() async {
    await Future<void>.delayed(latency);

    // Si el proceso se reinicio, el login quedo fuera de memoria pero el token
    // sigue en el almacenamiento seguro: solo se llega aca con sesion.
    return _currentUser ??= _demoUser;
  }

  @override
  Future<SignInResponseDto> switchSession(String rif) async {
    await Future<void>.delayed(latency);
    if (rif != demoCompanyRif) {
      throw _error(
        '/api/auth/signin/switch',
        status: 403,
        message: 'La empresa seleccionada no está asociada a su usuario.',
      );
    }
    _currentUser = _demoCompanyUser;
    return SignInResponseDto(token: 'fake-jwt-${++_tokenCounter}');
  }

  @override
  Future<SignInResponseDto> restoreSession() async {
    await Future<void>.delayed(latency);
    if (_currentUser?.origenUsername == null) {
      throw _error(
        '/api/auth/signin/back',
        status: 400,
        message: 'La sesión actual no proviene de un cambio de empresa.',
      );
    }
    _currentUser = _demoUser;
    return SignInResponseDto(token: 'fake-jwt-${++_tokenCounter}');
  }

  /// Igual que [me]: el fake no ve tokens, responde por la sesion en memoria.
  /// Tras un reinicio del proceso vuelve a la persona demo aunque el token
  /// guardado sea el de la empresa; es una limitacion aceptada del fake.
  @override
  Future<MeResponseDto> meWith(String accessToken) => me();

  /// Arma el mismo `DioException` que produciria el backend real, con el
  /// cuerpo `ErrorResponseDto` que usa el servicio.
  DioException _error(
    String path, {
    required int status,
    required String message,
    String? code,
    bool captchaRequired = false,
  }) {
    final options = RequestOptions(path: path);
    return DioException(
      requestOptions: options,
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: status,
        data: <String, dynamic>{
          'message': message,
          'status': status,
          'error': switch (status) {
            400 => 'Bad Request',
            401 => 'Unauthorized',
            403 => 'Forbidden',
            _ => 'Error',
          },
          'timestamp': DateTime.now().toIso8601String(),
          'code': ?code,
          // Como el backend: solo aparece con valor `true`.
          if (captchaRequired) 'captchaRequired': true,
        },
      ),
    );
  }
}
