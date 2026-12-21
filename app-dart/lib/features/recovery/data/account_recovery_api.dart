import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/auth_interceptor.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/recovery/data/dtos/account_recovery_dtos.dart';

part 'account_recovery_api.g.dart';

/// Lo unico de "Recuperar mis datos" que ya tiene servicio despues del rostro.
@RestApi()
// El cliente crece con el flujo cuando backend lo entregue.
// ignore: one_member_abstracts
abstract class AccountRecoveryApi {
  /// Crea el cliente sobre [dio].
  factory AccountRecoveryApi(Dio dio, {String? baseUrl}) = _AccountRecoveryApi;

  /// El nombre y el RIF de una cedula que ya paso por SAIME. Publica y sin
  /// captcha. Comparte el tope por cedula con el onboarding: no se reintenta.
  @POST('/api/onboarding/identification')
  @Headers(<String, dynamic>{'Accept-Language': 'es'})
  @Extra({
    AuthInterceptor.skipAuthFlag: true,
    RetryInterceptor.noRetryFlag: true,
  })
  Future<PersonLookupDto> lookup(@Body() PersonLookupRequestDto body);
}
