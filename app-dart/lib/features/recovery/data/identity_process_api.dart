import 'package:dio/dio.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';

/// Los pasos que comparten la reactivacion (`/api/onboarding/process`) y
/// "Recuperar mis datos" (`/api/recovery`): mismos cuerpos y mismas
/// respuestas, otras rutas.
///
/// Existe para que un solo repositorio sirva a los dos procesos; cada
/// cliente retrofit la implementa con sus rutas.
abstract interface class IdentityProcessApi {
  /// Abre el proceso. Consume el captcha.
  Future<OpenProcessDto> open(OpenProcessRequestDto body);

  /// Abre el proceso desde el acceso de una empresa ya identificada: su
  /// `legalSessionToken` reemplaza al captcha.
  Future<OpenProcessDto> openForCompany(OpenLegalProcessRequestDto body);

  /// Crea la verificacion facial atada a la referencia del proceso.
  Future<CertificationDto> startCertification(
    StartCertificationRequestDto body,
  );

  /// Confirma el rostro. Responde 409 mientras el SAIME no decide.
  Future<IdentityPersonDto> identity(ProcessTokenRequestDto body);

  /// Envia un codigo al correo o al celular. [options] trae el
  /// `receiveTimeout`: el envio puede pasar de los 20 s por defecto.
  Future<ProcessOtpDto> sendCode(ProcessOtpRequestDto body, Options options);

  /// Valida el codigo.
  Future<void> verifyCode(ProcessOtpValidationRequestDto body);

  /// Fija la clave y devuelve el JWT. [options] trae el `receiveTimeout`.
  Future<CompleteProcessDto> complete(
    CompleteProcessRequestDto body,
    Options options,
  );
}
