import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Domicilio fiscal dentro del proceso de la reactivacion
/// (`/api/onboarding/process/address`, B-36, backend `d5fcc6c8`): se lee y
/// se guarda con el `sessionToken`, sin JWT, **antes** de la clave y del
/// cierre.
///
/// Solo para cuenta existente: un token de persona nueva responde 409
/// `ONBOARDING_PROCESS_KIND_MISMATCH`.
abstract interface class ProcessAddressRepository {
  /// El domicilio actual, listo para precargar el formulario, o `null` si no
  /// tiene o no se pudieron leer los catalogos: el formulario queda vacio.
  Future<RecoveryReply<FiscalAddress?>> load(String sessionToken);

  /// Guarda [address] (lo crea o lo reemplaza). Hay que esperar su respuesta
  /// antes del cierre: si no, el cierre puede no ver la fila nueva.
  /// Repetirlo con el mismo domicilio es inocuo.
  ///
  /// [RecoveryRejection.addressRejected] trae el texto del servidor: un dato
  /// por corregir o un reintento.
  Future<RecoveryReply<void>> save({
    required String sessionToken,
    required FiscalAddress address,
  });
}
