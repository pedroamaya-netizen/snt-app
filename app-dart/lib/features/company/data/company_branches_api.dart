import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/company/data/new_branch_request_dto.dart';

part 'company_branches_api.g.dart';

/// Cliente REST de las sucursales de la empresa de la sesion (`tax-payer`,
/// por el gateway).
@RestApi()
// Un solo endpoint; retrofit necesita la clase abstracta igual.
// ignore: one_member_abstracts
abstract class CompanyBranchesApi {
  /// Crea el cliente sobre [dio].
  factory CompanyBranchesApi(Dio dio, {String? baseUrl}) = _CompanyBranchesApi;

  /// `POST /api/taxpayers/companies/me/branches`: registra una sucursal
  /// comercial (tipo `02`) en el padron. Devuelve la fila creada, que la app
  /// no usa: la lista se vuelve a pedir.
  ///
  /// **Nunca se reintenta**: escribe en el padron y audita. [options] trae
  /// el `receiveTimeout` propio, porque el servicio puede tardar hasta 30 s.
  @POST('/api/taxpayers/companies/me/branches')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<dynamic> addBranch(
    @Body() NewBranchRequestDto body,
    @DioOptions() Options options,
  );
}
