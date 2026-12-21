import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/profile/domain/other_address.dart';

/// Las direcciones del contribuyente que no son su domicilio fiscal
/// (`addresses/me/others`, B-30).
///
/// Como el domicilio, ninguna ruta lleva identificador del contribuyente:
/// sale de la sesion, sea la de una persona o la de una empresa. Las
/// escrituras tienen las mismas reglas de quien puede modificar que el
/// domicilio fiscal y renuevan el certificado electronico.
///
/// **Nunca lanza.**
abstract interface class OtherAddressesRepository {
  /// Las direcciones, sin el domicilio fiscal, en el orden del padron.
  Future<Result<List<OtherAddress>>> otherAddresses();

  /// Registra una direccion nueva de [type] en [address].
  Future<OtherAddressReply> add(OtherAddressType type, FiscalAddress address);

  /// Reemplaza la direccion [id]: viaja la ubicacion completa.
  Future<OtherAddressReply> replace(
    int id,
    OtherAddressType type,
    FiscalAddress address,
  );

  /// Borra la direccion [id] del padron. No se puede deshacer.
  Future<OtherAddressReply> remove(int id);
}
