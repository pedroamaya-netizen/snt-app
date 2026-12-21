import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';

/// Los establecimientos de la empresa de la sesion: su sede y sus sucursales.
///
/// La empresa sale del token: al perfil de empresa se entra con
/// `signin-switch`, y para el representante legal o el autorizado son los de
/// la empresa representada. **Nunca lanza.**
abstract interface class EstablishmentsRepository {
  /// La sede primero y despues las sucursales, en el orden del padron.
  /// Vacia si el padron no tiene direcciones cargadas.
  Future<Result<List<Establishment>>> establishments();

  /// Registra una sucursal comercial con [address], que tiene que estar
  /// completa, y el telefono opcional [phoneDigits] (solo digitos).
  ///
  /// Solo la cuenta de la empresa o su representante legal pueden: el resto
  /// recibe un error con un texto que lo explica. Un `Success` significa que
  /// ya esta en el padron.
  Future<Result<void>> addBranch(FiscalAddress address, {String? phoneDigits});
}
