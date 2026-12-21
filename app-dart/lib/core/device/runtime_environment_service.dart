import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/device/environment_signal.dart';

/// Veredicto sobre el certificado con el que esta firmada la app instalada.
enum AppSignatureStatus {
  /// Firmada con un certificado de la lista permitida.
  official,

  /// Firmada con otro certificado: un APK re-empaquetado.
  unofficial,

  /// No se pudo determinar. Se trata igual que [unofficial].
  unknown;

  /// Solo la firma oficial habilita ingreso, activacion y recuperacion.
  bool get allowsSensitive => this == official;
}

/// Convierte la respuesta cruda del canal nativo en un veredicto.
///
/// Cualquier valor que no sea exactamente `official` o `unofficial` (incluido
/// `null`) es [AppSignatureStatus.unknown]: una respuesta rara nunca puede
/// pasar por oficial.
@visibleForTesting
AppSignatureStatus parseSignatureStatus(Object? raw) => switch (raw) {
  'official' => AppSignatureStatus.official,
  'unofficial' => AppSignatureStatus.unofficial,
  _ => AppSignatureStatus.unknown,
};

/// Informa del entorno de ejecucion: dispositivo virtual y firma de la app.
///
/// La respuesta viene de cada plataforma nativa. Si el canal falla, el flujo
/// que consume este servicio debe asumir un dispositivo fisico y fallar
/// cerrado: una deteccion incierta nunca puede habilitar una simulacion.
abstract interface class RuntimeEnvironmentService {
  /// Devuelve `true` solamente cuando la plataforma reconoce un simulador.
  Future<bool> isEmulator();

  /// Veredicto sobre la firma de la app instalada.
  Future<AppSignatureStatus> signatureStatus();

  /// Senales de entorno inseguro que ve la capa nativa.
  ///
  /// Un fallo del canal devuelve un conjunto vacio: un error nunca bloquea.
  Future<Set<EnvironmentSignal>> environmentSignals();
}

/// Implementacion que consulta Android o iOS mediante un canal nativo.
class PlatformRuntimeEnvironmentService implements RuntimeEnvironmentService {
  /// Crea el detector de entorno nativo.
  const PlatformRuntimeEnvironmentService();

  static const _channel = MethodChannel('com.dlink.seniat/runtime');

  @override
  Future<bool> isEmulator() async {
    return await _channel.invokeMethod<bool>('isEmulator') ?? false;
  }

  @override
  Future<AppSignatureStatus> signatureStatus() async {
    // `kDebugMode` primero: el AOT elimina la rama en release. En debug la
    // firma es la de depuracion y no hay nada que comprobar. iOS firma la
    // App Store, no hay re-empaquetado por este camino.
    if (kDebugMode || kIsWeb || !Platform.isAndroid) {
      return AppSignatureStatus
          .official; // DEMO WEB: sin firma en el navegador.
    }
    try {
      return parseSignatureStatus(
        await _channel.invokeMethod<String>('signingStatus'),
      );
    } on PlatformException {
      return AppSignatureStatus.unknown;
    }
  }

  /// Tope de espera de [environmentSignals]. Un lado nativo que no responde
  /// cuenta como «sin senal»: un fallo nunca bloquea.
  static const signalsTimeout = Duration(seconds: 2);

  @override
  Future<Set<EnvironmentSignal>> environmentSignals() async {
    try {
      return parseEnvironmentSignals(
        await _channel
            .invokeMethod<Object?>('environmentSignals')
            .timeout(signalsTimeout),
      );
    } on Object {
      return const {};
    }
  }
}
