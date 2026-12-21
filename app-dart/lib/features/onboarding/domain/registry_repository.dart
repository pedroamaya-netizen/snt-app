import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/registry_status.dart';

/// Busqueda del contribuyente de la sesion en el padron.
// Un solo metodo a proposito: la interfaz existe para cambiar la fuente real
// por la de `USE_FAKE_AUTH` y por mocks en los tests.
// ignore: one_member_abstracts
abstract interface class RegistryRepository {
  /// Busca en el padron al contribuyente de [rif].
  Future<Result<RegistryStatus>> searchByRif(String rif);
}
