import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';

part 'code_delivery.freezed.dart';

/// Codigo enviado en "Olvidé mi contraseña". Solo vale el ultimo, y se valida
/// con su canal.
@freezed
abstract class CodeDelivery with _$CodeDelivery {
  /// Crea el envio.
  const factory CodeDelivery({
    /// Por donde salio.
    required RecoveryChannel channel,

    /// A donde salio, enmascarado por el servidor.
    required String destination,

    /// Cuando vence, si el servidor lo informo.
    DateTime? expiresAt,

    /// Reenvios que quedan en la sesion (1 envio + 3 reenvios), o `null` si
    /// el servidor no lo informo.
    int? resendsLeft,

    /// Desde cuando se puede pedir otro.
    DateTime? resendAvailableAt,
  }) = _CodeDelivery;
}
