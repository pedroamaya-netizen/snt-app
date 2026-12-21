import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_activity.dart';

/// El historial de actividad de la empresa de la sesion: quien hizo que y
/// cuando.
///
/// La empresa sale del token. Lo leen la cuenta de la empresa, su
/// representante legal y cualquiera que entro con `signin-switch` y conserva
/// su relacion; el resto recibe 403. **Nunca lanza.**
// Un solo metodo, como el resto de los repositorios de la app.
// ignore: one_member_abstracts
abstract interface class CompanyActivityRepository {
  /// Una pagina; [cursor] es el `nextCursor` de la anterior.
  Future<Result<ActivityPage>> page({String? cursor});
}
