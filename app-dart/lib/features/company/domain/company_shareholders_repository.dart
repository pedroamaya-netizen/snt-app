import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

/// Accionistas y demas personas vinculadas a la empresa de la sesion, segun
/// el SAREN.
///
/// Es Dart puro y **nunca lanza**. No recibe el RIF: el backend responde por
/// la empresa del token.
// Un solo metodo: la capa `data` lo implementa con dos clases (real y demo) y
// el provider elige.
// ignore: one_member_abstracts
abstract interface class CompanyShareholdersRepository {
  /// Las personas vinculadas. Una empresa que el SAREN no tiene registrada
  /// no es un error: es [CompanyShareholders.notInRegistry].
  Future<Result<CompanyShareholders>> load();
}
