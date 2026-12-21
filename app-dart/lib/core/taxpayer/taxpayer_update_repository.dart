import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';

/// Escritura del domicilio fiscal de quien inicio sesion, y la lectura que
/// la precarga.
///
/// La usan el paso 7 del onboarding, el domicilio de Perfil y el asistente
/// "Actualizar RIF". Ninguna recibe identificador: el contribuyente sale de
/// la sesion y se lee y escribe siempre su domicilio fiscal. El correo y el
/// telefono se cambian en auth-service (`ContactChangeRepository`).
abstract interface class TaxpayerUpdateRepository {
  /// El domicilio fiscal tal como esta en el padron, con los codigos del
  /// formulario. `null` si el padron no tiene domicilio fiscal.
  Future<Result<FiscalAddress?>> fiscalAddress();

  /// Reemplaza la ubicacion del domicilio fiscal, conservando los telefonos,
  /// el correo de la direccion y la pagina web.
  Future<Result<void>> updateFiscalAddress(FiscalAddress address);
}
