import 'package:freezed_annotation/freezed_annotation.dart';

part 'registry_status.freezed.dart';

/// Donde esta el contribuyente de la sesion segun el padron.
///
/// Es una union y no tres booleanos como el JSON: el backend puede contestar
/// "inscrito" y "preinscrito" a la vez, y quien consume esto necesita una sola
/// respuesta sobre donde se escribe.
@freezed
sealed class RegistryStatus with _$RegistryStatus {
  /// Inscrito en el padron definitivo, sin expediente a medias.
  const factory RegistryStatus.registered({required int taxpayerId}) =
      RegisteredTaxpayer;

  /// Con un expediente temporal abierto.
  const factory RegistryStatus.preregistered({
    required int fileId,
    String? situation,
  }) = PreregisteredTaxpayer;

  /// Ni inscrito ni preinscrito.
  const factory RegistryStatus.notFound() = UnregisteredTaxpayer;
}
