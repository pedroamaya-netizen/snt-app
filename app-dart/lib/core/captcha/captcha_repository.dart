import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:seniat/core/captcha/captcha_api.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_dtos.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';

/// Desafio de captcha: pedirlo y verificarlo.
///
/// **Nunca lanza.** Todo fallo viaja como `Error<Failure>` dentro del
/// [Result], igual que en el resto de los repositorios.
abstract interface class CaptchaRepository {
  /// Pide un desafio nuevo: token + imagen.
  ///
  /// Resuelve en una sola operacion los dos primeros pasos del flujo, porque
  /// por separado no sirven de nada. Es de un solo uso: hay que pedir otro
  /// despues de cada intento que lo consuma (`signin`, abrir la sesion de
  /// onboarding).
  Future<Result<CaptchaChallenge>> requestCaptcha();

  /// Comprueba que [code] coincide con la imagen de [token].
  ///
  /// Devuelve `false` cuando el codigo no coincide; eso **no** es un fallo, y
  /// el token sigue vivo para reintentar. Un `Error` aca significa que el token
  /// no existe, ya expiro, o que la red fallo.
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  });
}

/// Implementacion contra `auth-service`.
class ApiCaptchaRepository implements CaptchaRepository {
  /// Crea el repositorio.
  const ApiCaptchaRepository(this._api);

  final CaptchaApi _api;

  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() => _guard(() async {
    // El endpoint responde el UUID en texto plano y con saltos de linea segun
    // el servidor: se recorta antes de que circule, porque un token con un
    // `\n` pegado sale del query string mal escapado. El orden importa: el
    // segundo paso es el que genera el codigo del lado del servidor.
    final token = (await _api.captchaToken()).trim();
    final image = await _api.captchaImage(token);
    return CaptchaChallenge(token: token, image: Uint8List.fromList(image));
  });

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) {
    // El backend genera el codigo en mayusculas y compara distinguiendo caja,
    // pero el teclado del telefono no garantiza nada. Normalizar aca evita
    // rechazar un codigo que el usuario leyo bien.
    return _guard(
      () => _api.verifyCaptcha(
        VerifyCaptchaRequestDto(token: token, code: code.trim().toUpperCase()),
      ),
    );
  }

  /// Ejecuta [operation] y convierte cualquier fallo en un `Error<Failure>`.
  ///
  /// Se atrapa tambien `Object`: un cambio de contrato revienta en el parseo
  /// generado con un `TypeError`, no con una `DioException`.
  Future<Result<T>> _guard<T>(Future<T> Function() operation) async {
    try {
      return Success(await operation());
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Captcha en memoria, para trabajar sin backend en el flavor dev.
///
/// **Acepta cualquier codigo.** La imagen es un patron de relleno, no un
/// codigo dibujado: generar uno legible exigiria una fuente y un rasterizador,
/// y lo que interesa ejercitar en dev es el recorrido de la pantalla —pedir
/// desafio, escribir algo, reintentar—, no la lectura. El unico codigo que
/// rechaza es la cadena vacia, para que el estado de error de la UI se vea.
class FakeCaptchaRepository implements CaptchaRepository {
  /// Crea el fake.
  ///
  /// [latency] simula la demora de red para que los estados de carga de la UI
  /// se vean de verdad durante el desarrollo.
  FakeCaptchaRepository({this.latency = const Duration(milliseconds: 600)});

  /// Demora simulada de cada llamada.
  final Duration latency;

  /// PNG de relleno que se devuelve como imagen del captcha.
  static final Uint8List _placeholderImage = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAALQAAAA8CAIAAABATAfQAAABNUlEQVR42u3csQ0C'
    'MRBE0amTIqiERk8ioQMCUi/I4OPk85PIn/Q9EYjN5Xp7fbb74w8f3ERctMO9G4d2'
    'uPY4tMMdOQ5PNSkX7XDHjMNTTc1FO1zFRTtcxUU7XMVFO1zFRTtcxUU7XMVFO1zF'
    'RTtcxUU7XMVFO9wuX597qnNz0Q43eBzarcBFO9ywcWi3DhftcAPGod1qXLTD/TQO'
    '7dbkoh3uy3FotzIX7XDd49AOF+1wHePQDtceh3a49ji0w7XHoR2uPQ7tcO1xaIdr'
    'j0M73IdxaIdrj0M73C7/W/FUm4Nx2i3IORiHO2gcnmpqzsE4XMk5GIcrOQfjcCXn'
    'YByu5ByMw5Wcg3G4knMwDudgHK6fczAO52Acrp9zMA63w28r2p2eczAON3Qc2i3C'
    'ORiHGzQO7ZbinlDYHkXxDzViAAAAAElFTkSuQmCC',
  );

  var _counter = 0;

  @override
  Future<Result<CaptchaChallenge>> requestCaptcha() async {
    await Future<void>.delayed(latency);
    return Success(
      CaptchaChallenge(
        token: 'fake-captcha-token-${++_counter}',
        image: _placeholderImage,
      ),
    );
  }

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) async {
    await Future<void>.delayed(latency);
    return Success(code.trim().isNotEmpty);
  }
}
