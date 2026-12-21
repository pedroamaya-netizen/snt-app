import 'package:dio/dio.dart' hide Headers;
import 'package:retrofit/retrofit.dart';
import 'package:seniat/core/network/retry_interceptor.dart';
import 'package:seniat/features/profile/data/contact_change_dtos.dart';

part 'contact_change_api.g.dart';

/// Cambio de correo y de los dos telefonos de la cuenta de la sesion
/// (`auth-service`). La cuenta sale del token.
///
/// Sin reintento automatico: cada `otp` envia un correo o un SMS y cuenta
/// para los limites del servidor, y cada guardado fallido gasta un intento
/// del codigo.
@RestApi()
abstract class ContactChangeApi {
  /// Crea el cliente sobre [dio].
  factory ContactChangeApi(Dio dio, {String? baseUrl}) = _ContactChangeApi;

  /// `GET /api/user/contact/me`: contacto vigente.
  @GET('/api/user/contact/me')
  Future<AccountContactDto> contact();

  /// `GET /api/user/contact-change/availability`: que datos estan en su
  /// ventana de 48 h.
  @GET('/api/user/contact-change/availability')
  Future<ContactChangeAvailabilityDto> availability();

  /// `POST /api/user/contact-change/otp`: codigo al dato nuevo.
  @POST('/api/user/contact-change/otp')
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<ContactChangeOtpResponseDto> requestOtp(
    @Body() ContactChangeOtpRequestDto body,
  );

  /// `PUT /api/user/contact-change/email`.
  @PUT('/api/user/contact-change/email')
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> changeEmail(@Body() ChangeEmailRequestDto body);

  /// `PUT /api/user/contact-change/primary-phone`.
  @PUT('/api/user/contact-change/primary-phone')
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> changePrimaryPhone(@Body() ChangePhoneRequestDto body);

  /// `PUT /api/user/contact-change/secondary-phone`. Solo escribe el
  /// segundo telefono: el destino de los SMS no cambia.
  @PUT('/api/user/contact-change/secondary-phone')
  @Extra({RetryInterceptor.noRetryFlag: true})
  Future<void> changeSecondaryPhone(@Body() ChangePhoneRequestDto body);
}
