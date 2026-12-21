import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Que hace la pantalla despues de un paso de la recuperacion.
///
/// Es lo que el router necesita para decidir: avanzar, quedarse mostrando un
/// mensaje, o ir a una pantalla final.
sealed class RecoveryOutcome {
  const RecoveryOutcome();
}

/// El paso salio bien: se avanza.
final class RecoveryProceed extends RecoveryOutcome {
  /// Crea el resultado.
  const RecoveryProceed();
}

/// Se queda en la misma pantalla mostrando [message].
final class RecoveryStay extends RecoveryOutcome {
  /// Crea el resultado.
  const RecoveryStay(this.message, {this.reason});

  /// Lo que se muestra.
  final String message;

  /// El rechazo reconocido, o `null` si fue un fallo (red, servidor).
  final RecoveryRejection? reason;
}

/// El flujo termina en una pantalla final.
final class RecoveryStop extends RecoveryOutcome {
  /// Crea el resultado.
  const RecoveryStop(this.end, this.message);

  /// Como termina.
  final RecoveryEnd end;

  /// El texto del servidor, para la pantalla final.
  final String message;
}

/// Traduce la respuesta de un paso a lo que hace la pantalla, y llama a
/// [onOk] con el valor si salio bien.
///
/// Un rechazo con fin ([RecoveryRejection.end]) lleva a la pantalla final;
/// uno sin fin, y un fallo, se quedan en la pantalla con su mensaje.
RecoveryOutcome recoveryOutcomeOf<T>(
  RecoveryReply<T> reply,
  void Function(T value) onOk,
) {
  switch (reply) {
    case RecoveryOk(:final value):
      onOk(value);
      return const RecoveryProceed();
    case RecoveryRejected(:final reason, :final message):
      final end = reason.end;
      return end == null
          ? RecoveryStay(message, reason: reason)
          : RecoveryStop(end, message);
    case RecoveryFailed(:final failure):
      return RecoveryStay(failure.message);
  }
}
