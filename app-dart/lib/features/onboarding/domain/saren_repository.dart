import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/saren_company.dart';

/// Consulta de empresas en SAREN.
// Un solo metodo a proposito: la interfaz existe para cambiar la fuente real
// por la de `USE_FAKE_AUTH` y por mocks en los tests.
// ignore: one_member_abstracts
abstract interface class SarenRepository {
  /// Busca la empresa del RIF [letter] + [number].
  ///
  /// [number] son los nueve digitos del RIF, digito verificador incluido.
  /// Si SAREN no la tiene, el resultado es un `NotFoundFailure`.
  Future<Result<SarenCompany>> findCompany({
    required String letter,
    required String number,
  });
}
