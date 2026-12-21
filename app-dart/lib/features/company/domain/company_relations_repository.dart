import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/company/domain/entities/company_relations.dart';

/// Representante legal, socios, directivos y autorizados de la empresa de la
/// sesion.
///
/// Es Dart puro y **nunca lanza**. No recibe el RIF: el backend responde por
/// el contribuyente del token, y el perfil de empresa solo existe cuando la
/// sesion es la empresa.
// Un solo metodo: la capa `data` lo implementa con dos clases (real y demo) y
// el provider elige.
// ignore: one_member_abstracts
abstract interface class CompanyRelationsRepository {
  /// Las relaciones de la empresa de la sesion.
  Future<Result<CompanyRelations>> load();
}
