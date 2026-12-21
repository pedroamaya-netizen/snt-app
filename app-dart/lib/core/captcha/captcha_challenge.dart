import 'dart:typed_data';

/// Desafio de captcha pendiente de resolver.
///
/// Es el resultado de los dos primeros pasos del flujo: pedir el token y bajar
/// la imagen. Se arman juntos a proposito, porque por separado no sirven —el
/// token sin la imagen no tiene codigo contra el cual comparar, y la imagen sin
/// el token no se puede verificar—.
///
/// **Vida util: 300 segundos**, y es de un solo uso: `signin` lo consume y lo
/// elimina, haya entrado el usuario o no. Tras cualquier intento fallido de
/// login hay que pedir uno nuevo.
class CaptchaChallenge {
  /// Crea el desafio.
  const CaptchaChallenge({required this.token, required this.image});

  /// UUID que identifica al desafio. Es lo que despues viaja como
  /// `captchaToken` en `signin`.
  final String token;

  /// PNG con los 6 caracteres que el usuario tiene que transcribir.
  final Uint8List image;

  // El token es una credencial de un solo uso: no se imprime.
  @override
  String toString() => 'CaptchaChallenge(<oculto>, ${image.length} bytes)';
}
