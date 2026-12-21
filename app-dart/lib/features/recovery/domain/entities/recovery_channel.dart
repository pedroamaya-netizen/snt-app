/// Medio por el que llega el codigo de uso unico.
///
/// El destino no lo elige la persona: lo resuelve el servidor desde el padron.
enum RecoveryChannel {
  /// Correo electronico.
  email('EMAIL'),

  /// Mensaje de texto al celular.
  sms('SMS');

  const RecoveryChannel(this.code);

  /// Codigo que espera `channel` en el backend.
  final String code;
}
