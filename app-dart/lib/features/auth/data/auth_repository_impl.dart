import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_token_diagnostics.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/data/dtos/auth_dtos.dart';
import 'package:seniat/features/auth/domain/auth_repository.dart';
import 'package:seniat/features/auth/domain/entities/user.dart';

/// Implementacion de [AuthRepository] sobre un [AuthRemoteDataSource].
///
/// Aca es donde **muere** cualquier `DioException`: entra una excepcion de la
/// capa de transporte y sale un `Result` con un `Failure` de dominio. Ni
/// `domain` ni `presentation` vuelven a ver nada de `dio`.
///
/// Tambien es donde ocurre el mapeo DTO -> entity, via las extensiones
/// `toEntity()` / `toTokens()` de `auth_dtos.dart`.
class AuthRepositoryImpl implements AuthRepository {
  /// Crea el repositorio.
  const AuthRepositoryImpl(this._remote);

  /// Mensaje unico para "no pudiste entrar", tal como lo escribe el diseno.
  ///
  /// Es el mismo para usuario inexistente y para clave incorrecta a proposito:
  /// distinguirlos le confirmaria a un atacante que usuarios existen.
  static const wrongCredentialsMessage =
      'Usuario o clave incorrectos. Verifica e intenta de nuevo.';

  /// Mensaje cuando el backend rechaza el captcha al momento de `signin`.
  ///
  /// Distinto de "el codigo no coincide": aca el codigo estaba bien —se
  /// verifico un instante antes— y lo que paso es que el desafio caduco o ya se
  /// habia consumido. El texto dice que hay uno nuevo, porque para cuando esto
  /// se muestra el notifier ya lo pidio.
  static const captchaExpiredMessage =
      'El código de verificación ya no es válido. '
      'Usa el nuevo e intenta otra vez.';

  /// Mensaje del bloqueo por demasiados intentos de `signin` (429).
  static const tooManyAttemptsMessage =
      'Hubo demasiados intentos fallidos. Espera unos minutos e intenta de '
      'nuevo.';

  /// `code` del 409 de `signin` para quien no esta en la lista blanca.
  static const notInvitedCode = 'WHITELIST_NOT_INVITED';

  /// Texto del 409 [notInvitedCode], con el tuteo de la app.
  ///
  /// El servicio dice «No está autorizado para usar el ambiente. Espere la
  /// invitación.»: «ambiente» es jerga interna y va en «usted».
  static const notInvitedMessage =
      'Tu cuenta todavía no tiene acceso a SeniatApp. Podrás entrar cuando '
      'recibas la invitación.';

  final AuthRemoteDataSource _remote;

  @override
  Future<Result<AuthTokens>> login({
    required String username,
    required String password,
    String? captchaToken,
  }) async {
    try {
      final response = await _remote.signIn(
        username: username,
        password: password,
        captchaToken: captchaToken,
      );
      debugLogSessionToken(
        event: 'POST /api/auth/signin respuesta',
        accessToken: response.token,
      );
      return Success(response.toTokens());
    } on DioException catch (exception) {
      return Error(_loginFailure(exception, captchaToken));
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  /// Traduce el fallo de `signin`, que no usa los codigos HTTP habituales.
  ///
  /// **Este backend no devuelve 401 ante credenciales incorrectas.** El
  /// ambiente de desarrollo responde `400` con el mensaje
  /// `Incorrect password. Please check and try again.`, y lo hace igual si la
  /// clave no coincide que si el usuario no existe —uniforme a proposito:
  /// distinguirlos le confirmaria a un atacante que usuarios existen—. La
  /// documentacion del backend menciona ademas `404 Usuario no encontrado`.
  ///
  /// El `429` era el bloqueo del padron por demasiados intentos ("Demasiados
  /// intentos, {n}", un texto sin terminar): va como [RateLimitedFailure] con
  /// un texto propio. Desde el 2026-11-25 el bloqueo es el `423
  /// USER_ACCOUNT_LOCKED` ([SignInLockoutCodes]): sale con el texto propio y
  /// la espera del servidor en `retryAfter`, o 5 minutos si no la dijo.
  ///
  /// Sin traducirlos, todos esos casos caen en `ValidationFailure` o
  /// `UnknownFailure`, la pantalla no los ancla bajo "Usuario SENIAT" —que es
  /// donde el comp los pide— y el texto que veria el usuario esta en ingles.
  ///
  /// El otro grupo de 400 son problemas del **captcha**, que no tienen nada que
  /// ver con las credenciales y pertenecen a su propio campo.
  ///
  /// **Desde el 2026-11-15 se decide primero por `code`** (`b04216b9`, rama
  /// `feat/integration-daniel`): `INVALID_CAPTCHA`/`INVALID_TOKEN`/`EXPIRED_TOKEN`,
  /// `REQUEST_*`, `USER_ACCOUNT_LOCKED`, `TOO_MANY_ATTEMPTS` y los de
  /// credenciales. Sin `code` (lo
  /// desplegado ese dia) se reconoce por estado y texto como antes. Un `code`
  /// que la app no conoce —`USER_ACCOUNT_TYPE_NOT_ENABLED` (403),
  /// `SESSION_STORE_UNAVAILABLE` (503)— sale con el texto del servicio.
  /// `SESSION_ALREADY_ACTIVE` (409) ya no existe desde el 2026-11-16: `signin`
  /// revoca la sesion anterior, y la app avisa antes con `session/active`.
  ///
  /// Desde el captcha por riesgo (2026-11-23) **todo** fallo conserva
  /// `captchaRequired`, aunque se reescriba su texto: es lo que enciende el
  /// captcha para el proximo intento. `CAPTCHA_REQUIRED` va al campo del
  /// captcha y `CAPTCHA_RISK_UNAVAILABLE` sale con su texto.
  ///
  /// La lista blanca (auth-service, rama `feat/white-list`) responde 409
  /// [notInvitedCode] **con la clave ya verificada**: no es una clave errada
  /// ni suma al bloqueo, y va a la alerta con [notInvitedMessage]. Solo la
  /// aplica `signin`: la llave del telefono y `signin-switch` no la miran.
  Failure _loginFailure(DioException exception, String? captchaToken) {
    final message = _serviceMessage(exception);
    final mapped = failureFrom(exception);

    // Sin `message` el error no lo emitio el servicio sino el gateway, que usa
    // RFC 7807: un servicio caido no es una clave incorrecta, y decirselo al
    // usuario lo mandaria a reescribir una clave que estaba bien.
    if (message == null) return mapped;

    final code = mapped.code;
    final captchaRequired = mapped.captchaRequired;

    switch (code) {
      case RiskCaptcha.requiredCode:
        return ValidationFailure(
          message: RiskCaptcha.requiredMessage,
          fieldErrors: const {
            'captcha': [RiskCaptcha.requiredMessage],
          },
          cause: exception,
          code: code,
          captchaRequired: true,
        );
      case RiskCaptcha.riskUnavailableCode:
        return ServerFailure(
          statusCode: exception.response?.statusCode ?? 503,
          message: RiskCaptcha.riskUnavailableMessage,
          serverMessage: message,
          cause: exception,
          code: code,
        );
    }

    final captchaProblem = switch (code) {
      // `EXPIRED_TOKEN` es el captcha vencido.
      'INVALID_CAPTCHA' || 'INVALID_TOKEN' || 'EXPIRED_TOKEN' => true,
      null => _isCaptchaProblem(message, captchaToken),
      _ => false,
    };
    if (captchaProblem) {
      // Viaja como error del campo `captcha` para que la pantalla lo ancle ahi
      // sin tener que reconocer el texto. El notifier ya pidio un desafio
      // nuevo, asi que cuando esto se pinta la imagen ya cambio.
      return ValidationFailure(
        message: captchaExpiredMessage,
        fieldErrors: const {
          'captcha': [captchaExpiredMessage],
        },
        code: code,
        captchaRequired: captchaRequired,
      );
    }

    // Faltan campos obligatorios. No deberia llegar —la pantalla valida antes
    // de enviar— pero si llega es un problema de formato, no de credenciales.
    final fieldProblem = switch (code) {
      'REQUEST_VALIDATION_FAILED' || 'REQUEST_FIELD_INVALID' => true,
      null => _isMissingFieldProblem(message),
      _ => false,
    };
    if (fieldProblem) return failureFrom(exception);

    switch (code) {
      case SignInLockoutCodes.locked:
        return RateLimitedFailure(
          message: SignInLockoutCodes.message,
          cause: exception,
          code: code,
          retryAfter: switch (mapped) {
            RateLimitedFailure(:final retryAfter?) => retryAfter,
            _ => SignInLockoutCodes.fallback,
          },
        );
      // Ya no llega por `signin` desde el 2026-11-25 (el padron responde
      // 400 o el 423 de arriba); queda por si vuelve.
      case 'TOO_MANY_ATTEMPTS':
        return RateLimitedFailure(
          message: tooManyAttemptsMessage,
          cause: exception,
          code: code,
          captchaRequired: captchaRequired,
        );
      // Tambien para un usuario que no existe: uniforme a proposito.
      case 'USER_INCORRECT_PASSWORD' || 'USER_NOT_FOUND' || 'DOCUMENT_INVALID':
        return UnauthorizedFailure(
          message: wrongCredentialsMessage,
          cause: exception,
          code: code,
          captchaRequired: captchaRequired,
        );
      case notInvitedCode:
        return UnknownFailure(
          message: notInvitedMessage,
          cause: exception,
          code: code,
          captchaRequired: captchaRequired,
        );
      case final String _:
        return mapped;
      case null:
        break;
    }

    return switch (exception.response?.statusCode) {
      429 => RateLimitedFailure(
        message: tooManyAttemptsMessage,
        cause: exception,
        captchaRequired: captchaRequired,
      ),
      400 || 404 => UnauthorizedFailure(
        message: wrongCredentialsMessage,
        cause: exception,
        captchaRequired: captchaRequired,
      ),
      _ => mapped,
    };
  }

  /// `message` del `ErrorResponseDto` del servicio, o `null` si el cuerpo no
  /// tiene esa forma —el gateway usa RFC 7807, que no lo trae—.
  String? _serviceMessage(DioException exception) {
    final data = exception.response?.data;
    if (data is! Map) return null;

    final message = data['message'];
    return message is String && message.isNotEmpty ? message : null;
  }

  /// `true` si el 400 se queja del captcha y no de las credenciales.
  ///
  /// Se buscan las dos marcas que se mantienen estables entre los textos que el
  /// backend usa —que cambian de idioma segun el ambiente: `invalid captcha` en
  /// dev, `captcha invalido` en su documentacion—: la palabra `captcha`, y el
  /// token que acabamos de enviar, que es lo que aparece en
  /// `token invalido, {token}` y `token expirado, {token}`.
  bool _isCaptchaProblem(String message, String? captchaToken) =>
      message.toLowerCase().contains('captcha') ||
      (captchaToken != null && message.contains(captchaToken));

  /// `true` si el 400 es la validacion de campos obligatorios de Spring.
  bool _isMissingFieldProblem(String message) =>
      message.contains('You must ') || message.contains('Debe ');

  /// Los errores salen con [failureFrom] sin traducir: el 400 de un
  /// parametro faltante o invalido es un bug de la app, y el 503
  /// `SESSION_STORE_UNAVAILABLE` lo resuelve quien llama siguiendo al login.
  @override
  Future<Result<bool>> hasActiveSession(String username) => _guard(() async {
    final active = (await _remote.sessionActive(username)).active;
    debugLog('auth.login', 'GET /api/auth/session/active: active=$active');
    return active;
  });

  @override
  Future<Result<User>> currentUser() {
    return _guard(() async {
      final dto = await _remote.me();
      _logMeResponse(dto);
      return dto.toEntity();
    });
  }

  @override
  Future<Result<AuthTokens>> switchTo(String rif) => _guard(
    () async => (await _remote.switchSession(rawRif(rif))).toTokens(),
  );

  @override
  Future<Result<AuthTokens>> back() =>
      _guard(() async => (await _remote.restoreSession()).toTokens());

  @override
  Future<Result<User>> userFor(AuthTokens tokens) => _guard(() async {
    final dto = await _remote.meWith(tokens.accessToken);
    _logMeResponse(dto);
    return dto.toEntity();
  });

  /// Registra solo los campos operativos de `/me`, sin identidad personal.
  void _logMeResponse(MeResponseDto dto) {
    debugLog(
      'auth.login',
      'GET /api/auth/me respuesta: '
          'roles=${dto.roles}, '
          'taxpayer=${dto.userRif != null}, '
          'personhood=${dto.personalidad ?? 'none'}, '
          'regime=${dto.tipoContribuyente ?? 'none'}, '
          'companies=${dto.empresas.length}, '
          'switched=${dto.origen != null && dto.origenUsername != null}, '
          'onboarding=${dto.onboarding}',
    );
  }

  /// Ejecuta [operation] y convierte cualquier fallo en un `Error<Failure>`.
  ///
  /// Se atrapa tambien `Object` y no solo `DioException` porque un cambio de
  /// contrato del backend puede reventar en el `fromJson` generado, que lanza
  /// `TypeError`, no `DioException`. Dejar escapar eso significaria un crash de
  /// la app por un campo que el backend renombro.
  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(_contractFailure(error, stackTrace));
    }
  }

  /// Fallo para cuando el backend devuelve algo que no encaja con el contrato.
  Failure _contractFailure(Object error, StackTrace stackTrace) =>
      UnknownFailure(
        message: 'La respuesta del servidor no tiene el formato esperado.',
        cause: (error, stackTrace),
      );
}
