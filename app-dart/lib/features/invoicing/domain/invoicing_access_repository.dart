import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';

/// El acceso de la persona a la facturacion de la empresa con la que entro
/// (`/api/v1/accesos/mi-acceso`). El RIF y la persona salen del token.
///
/// Nunca lanza: todo fallo vuelve como `Error(Failure)`.
abstract interface class InvoicingAccessRepository {
  /// Quien entra, en que estado esta su acceso, su rol y sus permisos, o
  /// `null` si el core no publica el acceso (404): sin restricciones, el core
  /// valida cada accion.
  Future<Result<InvoicingAccess?>> myAccess();

  /// Vuelve a pedir acceso despues de que el representante legal lo rechazo
  /// (`POST /api/v1/accesos/mi-acceso/solicitud`). Devuelve el acceso como
  /// queda.
  Future<Result<InvoicingAccess>> requestAgain();
}
