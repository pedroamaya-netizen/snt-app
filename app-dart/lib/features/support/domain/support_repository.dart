import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';

/// Atencion al contribuyente: el asistente. Las consultas publicas se
/// borraron el 2026-11-22: DECISIONES §1 las deja fuera de la app para
/// siempre.
///
/// Es Dart puro y **nunca lanza**.
///
/// [assistantPresets] recibe el [ActiveProfile] porque la v10 exige que el
/// asistente responda sobre el perfil activo: preguntar "¿que tengo pendiente?"
/// como empresa y recibir las obligaciones personales seria exactamente la
/// confusion que la separacion de espacios busca evitar.
// Un repositorio con un solo metodo, por ahora: es la frontera de la capa
// de datos y la que los tests sobreescriben, como en el resto de las features.
// ignore: one_member_abstracts
abstract interface class SupportRepository {
  /// Preguntas sugeridas del asistente para este perfil.
  Future<Result<List<AssistantPreset>>> assistantPresets(
    ActiveProfile profile,
  );
}
