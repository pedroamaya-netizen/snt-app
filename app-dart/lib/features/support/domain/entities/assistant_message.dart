import 'package:freezed_annotation/freezed_annotation.dart';

part 'assistant_message.freezed.dart';

/// Quien escribio un mensaje del asistente.
enum MessageAuthor {
  /// El contribuyente.
  user,

  /// El asistente.
  assistant,
}

/// A donde puede llevar la respuesta del asistente.
///
/// Es un enum acotado y no una ruta suelta: el asistente **no decide
/// navegacion**, propone un destino y el router resuelve a donde va. Con un
/// string libre, una respuesta mal escrita mandaria a una ruta inexistente.
enum AssistantAction {
  /// La Cartelera del perfil activo.
  portfolio,

  /// El RIF digital.
  taxId,
}

/// Un mensaje de la conversacion con el asistente.
@freezed
abstract class AssistantMessage with _$AssistantMessage {
  /// Crea el mensaje.
  const factory AssistantMessage({
    /// Quien lo escribio.
    required MessageAuthor author,

    /// Texto plano. **Sin markdown**: la demo mete `**negritas**` y despues las
    /// borra con una expresion regular al renderizar, que es una forma
    /// complicada de escribir texto plano.
    required String text,

    /// Destino sugerido, si la respuesta lleva a una pantalla.
    AssistantAction? action,
  }) = _AssistantMessage;
}

/// Una pregunta sugerida y su respuesta preparada.
@freezed
abstract class AssistantPreset with _$AssistantPreset {
  /// Crea la sugerencia.
  const factory AssistantPreset({
    /// La pregunta, tal como aparece en la pastilla.
    required String question,

    /// Que responde el asistente.
    required String answer,

    /// Destino sugerido, si lo hay.
    AssistantAction? action,
  }) = _AssistantPreset;
}
