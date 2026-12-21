import 'package:freezed_annotation/freezed_annotation.dart';

part 'password_reset_ticket.freezed.dart';

/// Permiso para fijar la clave nueva, emitido al acertar el codigo.
///
/// Vive 5 minutos y solo sirve para el ultimo paso. Una clave que no cumple
/// las reglas no lo gasta.
@freezed
abstract class PasswordResetTicket with _$PasswordResetTicket {
  /// Crea el permiso.
  const factory PasswordResetTicket({
    /// Token del permiso (`passwordResetToken`).
    required String token,

    /// Usuario cuya clave se va a fijar. El contribuyente tiene uno solo.
    String? username,

    /// Cuando vence, si el servidor lo informo.
    DateTime? expiresAt,
  }) = _PasswordResetTicket;
}
