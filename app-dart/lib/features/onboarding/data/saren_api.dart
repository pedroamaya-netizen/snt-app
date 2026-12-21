import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/hmac_interceptor.dart';
import 'package:seniat/features/onboarding/data/dtos/saren_dtos.dart';

part 'saren_api.g.dart';

/// Cliente REST de la consulta a SAREN de `external-bridge-service`.
///
/// Va firmado con HMAC y sin JWT, como SAIME: la empresa se busca durante la
/// activacion, cuando todavia no hay sesion.
@RestApi()
// Un solo metodo a proposito: es un cliente de retrofit.
// ignore: one_member_abstracts
abstract class SarenApi {
  /// Crea el cliente sobre [dio].
  factory SarenApi(Dio dio, {String? baseUrl}) = _SarenApi;

  /// Busca una empresa por su RIF.
  ///
  /// [rif] son los nueve digitos, sin letra ni guiones (`500733780`); con
  /// letra o guiones SAREN responde 400. [letter] es la letra (`J`): sin ella
  /// SAREN tambien responde 400.
  @GET('/api/saren/companies')
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    HmacInterceptor.signFlag: true,
  })
  Future<SarenCompanyResponseDto> findCompany({
    @Query('rif') required String rif,
    @Query('letter') required String letter,
  });
}
