import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';

/// El espacio de trabajo de una empresa.
///
/// Es Dart puro y **nunca lanza**.
///
/// Recibe el RIF y no el `ActiveProfile` entero porque esta feature **solo
/// existe en el espacio de empresa**: llegar aca con un perfil personal es un
/// error de programacion, no un caso a contemplar, y el `switch` que lo
/// contemplara solo agregaria una rama muerta. Quien resuelve el perfil es el
/// notifier.
///
/// Contrato previsto: `GET /companies/{rif}/workspace`.
// Un solo metodo hoy: la capa `data` lo implementa con dos clases y el provider
// elige. Invitar un operador y suspenderlo son los proximos.
// ignore: one_member_abstracts
abstract interface class CompanyRepository {
  /// Espacio de trabajo de la empresa con este [rif].
  ///
  /// Devuelve un `Error` si el RIF no corresponde a una empresa vinculada al
  /// usuario. La autorizacion la valida el servidor, nunca el cliente.
  Future<Result<CompanyWorkspace>> workspace(String rif);
}
