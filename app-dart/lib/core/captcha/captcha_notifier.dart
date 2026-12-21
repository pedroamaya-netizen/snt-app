import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

part 'captcha_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod para este provider.
///
/// Mismo motivo que en `AuthNotifier`: el default de Riverpod 3 son reintentos
/// ilimitados, y sobre un `build()` que pega a la red eso deja a la app
/// golpeando el backend para siempre en segundo plano. Aca la recuperacion es
/// explicita, con el boton de refrescar de la pantalla.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Desafio de captcha vigente en la pantalla que lo muestra (login,
/// verificacion de identidad del onboarding).
///
/// Vive aparte de `AuthNotifier` porque su ciclo de vida es otro: el captcha se
/// pide al abrir el login y se renueva varias veces —por expiracion, por error
/// del usuario, o porque un intento de `signin` lo consumio— sin que el estado
/// de la sesion cambie. Mezclarlos obligaria a representar "cargando captcha" y
/// "autenticando" en la misma union.
///
/// **Es `autoDispose`** (el default de `@riverpod`): al salir del login el
/// desafio no sirve para nada —caduca a los 300 s— y mantenerlo vivo solo
/// lograria que al volver la pantalla mostrara una imagen ya vencida.
@Riverpod(retry: _noAutoRetry)
class Captcha extends _$Captcha {
  @override
  Future<CaptchaChallenge> build() => _request();

  /// Pide un desafio nuevo y descarta el anterior.
  ///
  /// Hay que llamarlo despues de **cada** intento de login, exitoso o no:
  /// `signin` consume el token y lo elimina del servidor, asi que reutilizarlo
  /// produce un error que no dice nada sobre las credenciales.
  ///
  /// Si nadie mira el captcha mientras llega la respuesta, el provider se
  /// descarta y no hay estado que actualizar. Pasa al volver de la prueba de
  /// vida: la sesion se abre sola, sin el campo en pantalla, y escribir el
  /// estado lanzaria y dejaria la pantalla cargando para siempre.
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(_request);
    if (!ref.mounted) return;
    state = next;
  }

  Future<CaptchaChallenge> _request() async {
    final result = await ref.read(captchaRepositoryProvider).requestCaptcha();

    return switch (result) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
