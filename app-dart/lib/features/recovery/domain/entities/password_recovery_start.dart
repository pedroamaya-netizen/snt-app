import 'package:freezed_annotation/freezed_annotation.dart';

part 'password_recovery_start.freezed.dart';

/// Lo que devuelve el primer paso de "Olvidé mi contraseña": la sesion
/// abierta y por donde se puede mandar el codigo.
///
/// Desde el 2026-12-04 el backend responde igual exista o no el usuario: a
/// uno inexistente o no recuperable le abre una sesion senuelo con destinos
/// inventados. Nada de esto prueba que la cuenta exista, y no trae el nombre
/// del titular.
@freezed
abstract class PasswordRecoveryStart with _$PasswordRecoveryStart {
  /// Crea el inicio.
  const factory PasswordRecoveryStart({
    /// Token de la sesion. Vive 15 minutos y se cierra al acertar las
    /// preguntas.
    required String token,

    /// Correo enmascarado (`vic********@gmail.com`), o `null` si el padron
    /// no tiene correo: ese canal no se puede elegir.
    String? maskedEmail,

    /// Celular enmascarado (`0414*****34`), o `null` si el padron no tiene.
    String? maskedPhone,
  }) = _PasswordRecoveryStart;
}
