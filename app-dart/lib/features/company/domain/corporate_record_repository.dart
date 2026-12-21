import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/corporate_record.dart';

/// El expediente societario de la empresa de la sesion.
///
/// No hay consulta por RIF: la empresa sale del token. La leen la cuenta de
/// la empresa, su representante legal y quien entro con `signin-switch` y
/// conserva su relacion; el resto recibe 403 con el texto que orienta a
/// entrar a la empresa. **Nunca lanza.**
// Un solo metodo, como el resto de los repositorios de la app.
// ignore: one_member_abstracts
abstract interface class CorporateRecordRepository {
  /// El expediente, o el fallo traducido.
  Future<Result<CorporateRecord>> record();
}
