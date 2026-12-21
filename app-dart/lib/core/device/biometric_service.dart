import 'package:local_auth/local_auth.dart';

/// Si el dispositivo puede usar biometria, y por que no en cada caso.
enum BiometricAvailability {
  /// Hay sensor y hay al menos una huella o un rostro registrado.
  available,

  /// Hay sensor, pero el usuario no registro ninguna biometria.
  ///
  /// Es distinto de [unsupported]: aca el camino es mandarlo a registrarla en
  /// los Ajustes del sistema, no esconder la opcion.
  notEnrolled,

  /// El dispositivo no tiene sensor biometrico.
  unsupported,
}

/// Desenlace de pedir la biometria del sistema.
///
/// Antes era un `bool`, y un bloqueo por intentos fallidos se veia igual que
/// tocar «Cancelar»: la pantalla volvia a su estado sin decir nada y cada
/// toque siguiente fallaba al instante (QA, Perfil › Seguridad, 2026-12-07).
/// Cada caso pide algo distinto a la persona, por eso se distinguen.
sealed class BiometricAuthResult {
  const BiometricAuthResult();

  /// Texto de un bloqueo temporal (Android, unos 30 s).
  static const lockedOutMessage =
      'La biometría está bloqueada por demasiados intentos. Espera unos '
      'segundos e inténtalo de nuevo.';

  /// Texto de un bloqueo que solo levanta el codigo del telefono.
  static const lockedUntilUnlockMessage =
      'La biometría está bloqueada por demasiados intentos. Bloquea tu '
      'teléfono, desbloquéalo con tu código y vuelve a intentarlo.';

  /// Texto cuando el dialogo termino sin reconocer a la persona.
  static const notRecognizedMessage =
      'No reconocimos tu huella o tu rostro. Inténtalo de nuevo.';

  /// Texto cuando el telefono no puede pedir biometria ahora.
  static const unavailableMessage =
      'Este teléfono no puede usar tu huella o tu rostro ahora. Revisa que '
      'estén registrados en los ajustes del teléfono.';

  /// Texto de un fallo del sistema sin explicacion propia.
  static const failedMessage =
      'No pudimos usar la biometría de este teléfono. Intenta de nuevo.';

  /// `true` solo si el sistema confirmo la huella o el rostro.
  bool get confirmed => this is BiometricConfirmed;

  /// Lo que hay que decirle a la persona, o `null` si no hay nada que
  /// explicar: confirmo, o cerro el dialogo ella misma.
  String? get message => switch (this) {
    BiometricConfirmed() || BiometricCancelled() => null,
    BiometricNotRecognized() => notRecognizedMessage,
    BiometricLockedOut(untilDeviceUnlock: false) => lockedOutMessage,
    BiometricLockedOut(untilDeviceUnlock: true) => lockedUntilUnlockMessage,
    BiometricUnavailable() => unavailableMessage,
    BiometricFailed() => failedMessage,
  };
}

/// El sistema confirmo la huella o el rostro.
final class BiometricConfirmed extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricConfirmed();
}

/// La persona cerro el dialogo, o lo cerro el sistema (otra app, tiempo
/// agotado). No hay nada que explicar: puede volver a intentarlo.
final class BiometricCancelled extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricCancelled();
}

/// El dialogo termino sin reconocer la huella o el rostro. Lo devuelve iOS
/// cuando se agotan los intentos de un mismo dialogo sin llegar al bloqueo.
final class BiometricNotRecognized extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricNotRecognized();
}

/// El sistema bloqueo la biometria por demasiados intentos fallidos.
///
/// Mientras dure, el dialogo ni siquiera se abre: cada intento falla al
/// instante.
final class BiometricLockedOut extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricLockedOut({required this.untilDeviceUnlock});

  /// `false`: se levanta solo en unos segundos (Android, unos 30 s).
  /// `true`: no se levanta hasta desbloquear el telefono con su codigo
  /// (Android tras varios bloqueos seguidos, iOS siempre).
  final bool untilDeviceUnlock;
}

/// El telefono no puede pedir biometria ahora: sin sensor, sin huella o
/// rostro registrado, sin codigo de bloqueo o con el sensor ocupado.
final class BiometricUnavailable extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricUnavailable();
}

/// Fallo del sistema sin explicacion util para la persona.
final class BiometricFailed extends BiometricAuthResult {
  /// Crea el desenlace.
  const BiometricFailed();
}

/// Acceso a la biometria nativa del dispositivo.
///
/// La app **nunca ve ni guarda** datos biometricos: `local_auth` delega en el
/// sistema operativo, que responde solo si la autenticacion salio bien. Esa es
/// exactamente la promesa que hace la ultima pantalla del flujo ("La App no
/// almacena tu biometría"), y se cumple porque no hay forma de que sea de otra
/// manera.
///
/// **Android:** requiere que `MainActivity` extienda `FlutterFragmentActivity`.
/// Con `FlutterActivity` compila y falla en runtime.
abstract interface class BiometricService {
  /// Consulta si se puede usar biometria en este dispositivo.
  Future<BiometricAvailability> availability();

  /// Lanza el dialogo del sistema.
  ///
  /// [reason] es el texto que muestra el sistema, asi que lo lee el usuario:
  /// va en espanol. Nunca lanza: todo desenlace llega como
  /// [BiometricAuthResult].
  Future<BiometricAuthResult> authenticate({required String reason});
}

/// Implementacion sobre `local_auth`.
class PlatformBiometricService implements BiometricService {
  /// Crea el servicio.
  PlatformBiometricService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricAvailability> availability() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      if (!isSupported) return BiometricAvailability.unsupported;

      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isEmpty
          ? BiometricAvailability.notEnrolled
          : BiometricAvailability.available;
    } on LocalAuthException {
      // Un fallo al consultar se trata como "no hay biometria" en vez de
      // propagarse: la pantalla ofrece el camino alternativo y el usuario
      // puede seguir. Cortar el flujo por no poder *preguntar* seria peor.
      return BiometricAvailability.unsupported;
    }
  }

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        // El paso se llama "Activar acceso biometrico". Si el sistema aceptara
        // el PIN del telefono, el usuario creeria haber activado la huella sin
        // haberla usado nunca.
        biometricOnly: true,
        // Si la app pasa a segundo plano durante el dialogo (una notificacion,
        // por ejemplo), la autenticacion se reanuda en vez de fallar y obligar
        // a empezar de nuevo.
        persistAcrossBackgrounding: true,
      );
      // `false` sin excepcion es el «no reconocido» de iOS (o una cancelacion
      // pedida por la propia app, que esta app no hace).
      return ok ? const BiometricConfirmed() : const BiometricNotRecognized();
    } on LocalAuthException catch (error) {
      return resultFor(error.code);
    }
  }

  /// Traduce el codigo del plugin. Publico para probar el mapeo completo
  /// sin depender de que cada plataforma emita cada codigo.
  static BiometricAuthResult resultFor(LocalAuthExceptionCode code) =>
      switch (code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        // Con `biometricOnly` el dialogo no ofrece otra opcion; si un sistema
        // la ofreciera igual, elegirla es salir del dialogo.
        LocalAuthExceptionCode.userRequestedFallback =>
          const BiometricCancelled(),
        LocalAuthExceptionCode.temporaryLockout => const BiometricLockedOut(
          untilDeviceUnlock: false,
        ),
        LocalAuthExceptionCode.biometricLockout => const BiometricLockedOut(
          untilDeviceUnlock: true,
        ),
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware ||
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable =>
          const BiometricUnavailable(),
        LocalAuthExceptionCode.authInProgress ||
        LocalAuthExceptionCode.uiUnavailable ||
        LocalAuthExceptionCode.deviceError ||
        LocalAuthExceptionCode.unknownError => const BiometricFailed(),
      };
}
