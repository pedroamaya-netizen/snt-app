// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'captcha_gate.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Si las pantallas de los flujos con captcha por riesgo tienen que
/// mostrarlo: inicio de sesion, «Olvidé mi contraseña», «Soy nuevo», la
/// reactivacion y, desde el 2026-11-24, «Recuperar mis datos».
///
/// El captcha ya no se pide de entrada. El backend avisa con
/// `captchaRequired: true` en un error (o con `400 CAPTCHA_REQUIRED`) y desde
/// ahi hace falta en el siguiente intento. Es **uno solo para todos**
/// porque el contador por IP del backend tambien lo es: quien fallo dos veces
/// en el login va a necesitar el captcha en «Olvidé mi contraseña»
/// (decision de Ezequiel, 2026-11-24).
///
/// Dura [window] desde el ultimo aviso, en memoria. La ventana del backend son
/// 15 minutos desde el **primer** intento, asi que contarla desde el aviso
/// la cubre siempre; a lo sumo el captcha se muestra unos minutos de mas. Si
/// se apaga antes de tiempo, el backend responde `CAPTCHA_REQUIRED` sin
/// contar el intento y esto lo vuelve a encender.
///
/// No se apaga con un exito: el contador por IP no se borra con eso.
///
/// `keepAlive`: el aviso tiene que sobrevivir al cambio de pantalla, que es
/// justo cuando sirve.

@ProviderFor(CaptchaGate)
final captchaGateProvider = CaptchaGateProvider._();

/// Si las pantallas de los flujos con captcha por riesgo tienen que
/// mostrarlo: inicio de sesion, «Olvidé mi contraseña», «Soy nuevo», la
/// reactivacion y, desde el 2026-11-24, «Recuperar mis datos».
///
/// El captcha ya no se pide de entrada. El backend avisa con
/// `captchaRequired: true` en un error (o con `400 CAPTCHA_REQUIRED`) y desde
/// ahi hace falta en el siguiente intento. Es **uno solo para todos**
/// porque el contador por IP del backend tambien lo es: quien fallo dos veces
/// en el login va a necesitar el captcha en «Olvidé mi contraseña»
/// (decision de Ezequiel, 2026-11-24).
///
/// Dura [window] desde el ultimo aviso, en memoria. La ventana del backend son
/// 15 minutos desde el **primer** intento, asi que contarla desde el aviso
/// la cubre siempre; a lo sumo el captcha se muestra unos minutos de mas. Si
/// se apaga antes de tiempo, el backend responde `CAPTCHA_REQUIRED` sin
/// contar el intento y esto lo vuelve a encender.
///
/// No se apaga con un exito: el contador por IP no se borra con eso.
///
/// `keepAlive`: el aviso tiene que sobrevivir al cambio de pantalla, que es
/// justo cuando sirve.
final class CaptchaGateProvider extends $NotifierProvider<CaptchaGate, bool> {
  /// Si las pantallas de los flujos con captcha por riesgo tienen que
  /// mostrarlo: inicio de sesion, «Olvidé mi contraseña», «Soy nuevo», la
  /// reactivacion y, desde el 2026-11-24, «Recuperar mis datos».
  ///
  /// El captcha ya no se pide de entrada. El backend avisa con
  /// `captchaRequired: true` en un error (o con `400 CAPTCHA_REQUIRED`) y desde
  /// ahi hace falta en el siguiente intento. Es **uno solo para todos**
  /// porque el contador por IP del backend tambien lo es: quien fallo dos veces
  /// en el login va a necesitar el captcha en «Olvidé mi contraseña»
  /// (decision de Ezequiel, 2026-11-24).
  ///
  /// Dura [window] desde el ultimo aviso, en memoria. La ventana del backend son
  /// 15 minutos desde el **primer** intento, asi que contarla desde el aviso
  /// la cubre siempre; a lo sumo el captcha se muestra unos minutos de mas. Si
  /// se apaga antes de tiempo, el backend responde `CAPTCHA_REQUIRED` sin
  /// contar el intento y esto lo vuelve a encender.
  ///
  /// No se apaga con un exito: el contador por IP no se borra con eso.
  ///
  /// `keepAlive`: el aviso tiene que sobrevivir al cambio de pantalla, que es
  /// justo cuando sirve.
  CaptchaGateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captchaGateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captchaGateHash();

  @$internal
  @override
  CaptchaGate create() => CaptchaGate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$captchaGateHash() => r'836b46bf1ba9e81f84a98726f3ac0cfad02b0dcd';

/// Si las pantallas de los flujos con captcha por riesgo tienen que
/// mostrarlo: inicio de sesion, «Olvidé mi contraseña», «Soy nuevo», la
/// reactivacion y, desde el 2026-11-24, «Recuperar mis datos».
///
/// El captcha ya no se pide de entrada. El backend avisa con
/// `captchaRequired: true` en un error (o con `400 CAPTCHA_REQUIRED`) y desde
/// ahi hace falta en el siguiente intento. Es **uno solo para todos**
/// porque el contador por IP del backend tambien lo es: quien fallo dos veces
/// en el login va a necesitar el captcha en «Olvidé mi contraseña»
/// (decision de Ezequiel, 2026-11-24).
///
/// Dura [window] desde el ultimo aviso, en memoria. La ventana del backend son
/// 15 minutos desde el **primer** intento, asi que contarla desde el aviso
/// la cubre siempre; a lo sumo el captcha se muestra unos minutos de mas. Si
/// se apaga antes de tiempo, el backend responde `CAPTCHA_REQUIRED` sin
/// contar el intento y esto lo vuelve a encender.
///
/// No se apaga con un exito: el contador por IP no se borra con eso.
///
/// `keepAlive`: el aviso tiene que sobrevivir al cambio de pantalla, que es
/// justo cuando sirve.

abstract class _$CaptchaGate extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
