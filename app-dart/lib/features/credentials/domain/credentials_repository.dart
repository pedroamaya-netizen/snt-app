import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Las credenciales del perfil que este operando.
///
/// Es Dart puro y **nunca lanza**.
///
/// Recibe el [ActiveProfile] porque el RIF es **del contribuyente activo**, no
/// de la persona: operando como empresa, "Mi RIF" pasa a ser el de la empresa.
/// Es lo contrario de `ProfileRepository`, que siempre habla de quien inicio
/// sesion.
///
/// Contrato: el comprobante propio sale de `GET /api/taxpayers/profile/me`. El RIF de
/// otra empresa no tiene endpoint todavia.
// Una sola operacion hoy, pero es la frontera entre dominio y datos: la
// implementacion se sustituye por una demo en los tests.
// ignore: one_member_abstracts
abstract interface class CredentialsRepository {
  /// Comprobante de RIF del perfil.
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile);
}
