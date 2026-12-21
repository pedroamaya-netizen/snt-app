import 'package:seniat/features/onboarding/data/dtos/inscription_dtos.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

/// Traduce la busqueda del padron a una sola respuesta.
extension PreregistrationSearchDtoMapper on PreregistrationSearchDto {
  /// Donde esta el contribuyente.
  ///
  /// El expediente gana sobre el padron definitivo porque es el unico que
  /// trae donde escribir. Un flag sin su id no se cree: seria un "inscrito"
  /// sin a quien apuntar.
  RegistryStatus toEntity() {
    final fileId = expedienteId;
    if (yaPreinscrito && fileId != null) {
      return RegistryStatus.preregistered(
        fileId: fileId,
        situation: situacionExpediente,
      );
    }
    final taxpayerId = contribuyenteId;
    if (yaInscrito && taxpayerId != null) {
      return RegistryStatus.registered(taxpayerId: taxpayerId);
    }
    return const RegistryStatus.notFound();
  }
}
