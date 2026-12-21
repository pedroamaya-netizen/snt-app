import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';

/// Verificacion de identidad en vivo contra SAIME.
///
/// Es Dart puro: no conoce `dio`, ni DTOs, ni Flutter. **Nunca lanza**: todo
/// camino de error viaja como `Error<Failure>` dentro del [Result].
abstract interface class IdentityVerificationRepository {
  /// Crea una verificacion facial para [document].
  ///
  /// El `code` de la [FaceVerification] devuelta es lo que se le pasa al SDK
  /// de BCS para que abra la camara. Al crearse, el estado es
  /// `FaceVerificationStatus.pending`.
  Future<Result<FaceVerification>> start(IdentityDocument document);

  /// Consulta en que quedo la verificacion [code].
  ///
  /// Se llama despues de que el SDK cierra la camara, y se repite mientras el
  /// estado siga siendo `pending`: el SDK solo informa que termino de capturar,
  /// no si SAIME reconocio a la persona.
  Future<Result<FaceVerification>> status(String code);
}
