import 'package:dio/dio.dart';
import 'package:seniat/core/company_session/company_session.dart';
import 'package:seniat/core/company_session/company_session_api.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';

/// De donde sale la sesion de la empresa. Nunca lanza.
// ignore: one_member_abstracts, interfaz para cambiar la fuente en los tests
abstract interface class CompanySessionSource {
  /// La sesion de la persona en la empresa del token.
  Future<Result<CompanySession>> session();
}

/// [CompanySessionSource] sobre `GET /companies/me/session`.
class ApiCompanySessionSource implements CompanySessionSource {
  /// Crea la fuente.
  const ApiCompanySessionSource(this._api);

  final CompanySessionApi _api;

  @override
  Future<Result<CompanySession>> session() async {
    try {
      final json = await _api.session();
      if (json is! Map<String, dynamic>) {
        return const Error(
          UnknownFailure(
            message: 'La respuesta del servidor no tiene el formato esperado.',
          ),
        );
      }
      return Success(CompanySession.fromJson(json));
    } on DioException catch (exception) {
      final failure = failureFrom(exception);
      // Sin cargo vigente no es un error de la pantalla: solo no puede nada.
      if (failure.code == CompanySession.membersOnlyCode) {
        return const Success(CompanySession.none);
      }
      return Error(failure);
    }
  }
}
