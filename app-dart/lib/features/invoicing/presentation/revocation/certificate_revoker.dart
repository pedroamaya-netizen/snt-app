import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

/// Un motivo de revocacion del catalogo del ente certificador.
class RevocationReason {
  /// Crea el motivo.
  const RevocationReason({required this.code, required this.label});

  /// Codigo que espera el ente certificador.
  final int code;

  /// Texto para la persona.
  final String label;
}

/// Que registros quedaron con la revocacion pedida y el primer fallo, si
/// alguno no se pudo pedir.
class RevocationAttempt {
  /// Crea el resultado.
  const RevocationAttempt({required this.revoked, this.failure});

  /// Los `customerId` con la revocacion pedida.
  final List<String> revoked;

  /// El primer fallo, o `null` si se pidieron todos.
  final Failure? failure;
}

/// Pide al ente certificador la revocacion de los certificados de un alta.
///
/// Es la costura del SDK de Apacuana (`getRevocationReasons` y
/// `requestRevocation`): la pantalla no lo conoce. Despues de pedirla, la app
/// avisa al core, que lleva el estado hasta que el ente la confirma.
abstract interface class CertificateRevoker {
  /// `false` si esta version no puede revocar (sin SDK).
  bool get isAvailable;

  /// Los motivos de revocacion, leidos con la sesion del registro
  /// [customerId].
  Future<Result<List<RevocationReason>>> reasons(String customerId);

  /// Pide la revocacion de cada registro de [customerIds] con [reasonCode].
  /// Intenta todos aunque uno falle: lo pedido no se deshace.
  Future<RevocationAttempt> revoke({
    required List<String> customerIds,
    required int reasonCode,
  });
}

/// Sin revocacion en esta version.
class UnavailableCertificateRevoker implements CertificateRevoker {
  /// Crea el revocador.
  const UnavailableCertificateRevoker();

  static const _failure = UnknownFailure(
    message: 'La revocación todavía no está disponible en esta versión.',
  );

  @override
  bool get isAvailable => false;

  @override
  Future<Result<List<RevocationReason>>> reasons(String customerId) async =>
      const Error(_failure);

  @override
  Future<RevocationAttempt> revoke({
    required List<String> customerIds,
    required int reasonCode,
  }) async => const RevocationAttempt(revoked: [], failure: _failure);
}
