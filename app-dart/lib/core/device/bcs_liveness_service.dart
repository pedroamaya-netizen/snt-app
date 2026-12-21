import 'package:flutter/services.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';

/// Resultado tecnico devuelto por el SDK BCS.
///
/// [done] no significa que SAIME aprobo la identidad: solo confirma que el SDK
/// termino y que el backend ya puede consultar el resultado de la transaccion.
enum BcsVerificationResult {
  /// BCS termino de procesar la captura.
  done,

  /// La persona cerro la experiencia antes de terminar.
  canceled,

  /// Faltan permisos de camara o microfono.
  permissionsError,

  /// El SDK no pudo comunicarse con BCS.
  connectionError,

  /// El codigo no existe o ya vencio.
  transactionNotFound,
}

/// Abstraccion de la prueba de vida provista por BCS.
///
/// Mantener el canal detras de esta interfaz permite probar el flujo sin cargar
/// el framework nativo dentro de un widget test.
abstract interface class BcsLivenessService {
  /// Configura los colores de la experiencia presentada por el SDK.
  Future<void> setColors(Color primary, Color onPrimary);

  /// Abre BCS con un codigo temporal emitido para esta transaccion.
  Future<BcsVerificationResult> verify(String transactionCode);
}

/// Implementacion sobre el bridge nativo incluido en la aplicacion.
class PlatformBcsLivenessService implements BcsLivenessService {
  /// Crea el cliente BCS.
  const PlatformBcsLivenessService({required this.environment});

  /// Ambiente que el bridge aplica con `setEnvironment` antes de abrir BCS.
  ///
  /// Vacio deja el default del SDK (produccion). Viene de
  /// `AppConfig.bcsEnvironment`.
  final String environment;

  static const _channel = MethodChannel('com.dlink.seniat/bcs');

  @override
  Future<void> setColors(Color primary, Color onPrimary) async {
    debugLog('identity.sdk', 'MethodChannel setColors: enviando');
    try {
      final applied = await _channel.invokeMethod<bool>('setColors', {
        'primary': _toHex(primary),
        'onPrimary': _toHex(onPrimary),
      });
      debugLog(
        'identity.sdk',
        'MethodChannel setColors: respuesta=$applied',
      );
    } on PlatformException catch (error, stackTrace) {
      debugLog(
        'identity.sdk',
        'MethodChannel setColors: PlatformException '
            'code=${error.code}, message=${error.message}',
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<BcsVerificationResult> verify(String transactionCode) async {
    debugLog(
      'identity.sdk',
      'MethodChannel faceVerify: enviando; '
          'codeLength=${transactionCode.length}, environment=$environment',
    );

    final String? response;
    try {
      response = await _channel.invokeMethod<String>('faceVerify', {
        'code': transactionCode,
        'environment': environment,
      });
      debugLog(
        'identity.sdk',
        'MethodChannel faceVerify: respuesta=$response',
      );
    } on PlatformException catch (error, stackTrace) {
      debugLog(
        'identity.sdk',
        'MethodChannel faceVerify: PlatformException '
            'code=${error.code}, message=${error.message}',
        stackTrace: stackTrace,
      );
      rethrow;
    }

    return switch (response) {
      'DONE' => BcsVerificationResult.done,
      'CANCELED' => BcsVerificationResult.canceled,
      'PERMISSIONS_ERROR' => BcsVerificationResult.permissionsError,
      'CONNECTION_ERROR' => BcsVerificationResult.connectionError,
      'TRANSACTION_NOT_FOUND' => BcsVerificationResult.transactionNotFound,
      _ => throw PlatformException(
        code: 'BCS_UNKNOWN_RESULT',
        message: 'BCS devolvio un resultado desconocido.',
      ),
    };
  }

  String _toHex(Color color) {
    final value = color.toARGB32() & 0x00FFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0')}';
  }
}
