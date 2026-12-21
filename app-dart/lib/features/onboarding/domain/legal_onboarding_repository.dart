import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';

/// Inscripcion y activacion de una empresa por `onboarding/legal` de
/// `auth-service`.
///
/// Publico y sin JWT. **Nunca lanza.** Un token vencido llega como el fallo
/// que reconoce [isExpiredLegalSession].
abstract interface class LegalOnboardingRepository {
  /// Identifica una empresa con su usuario y su clave del portal, sin abrir
  /// sesion. Cuenta para el tope de 5 intentos por usuario y hora.
  Future<Result<LegalIdentification>> identifyCompany({
    required String username,
    required String password,
  });

  /// Envia la empresa nueva a inscribir y devuelve el token con que se
  /// consulta el resultado. La inscripcion corre en segundo plano.
  Future<Result<String>> submitNewCompany(NewCompanyApplication application);

  /// En que va la inscripcion del [token].
  Future<Result<InscriptionStatus>> inscriptionStatus(String token);

  /// En que esta la empresa del [rif] en la base nueva. Un 404 es
  /// [CompanyRegistration.notRegistered], no un error.
  Future<Result<CompanyRegistration>> companyRegistration(String rif);

  /// Por donde sigue la persona de [document] en el acceso de la empresa del
  /// [token], sin iniciar sesion. Gasta una de las 10 consultas del token.
  Future<Result<CompanyPersonNextStep>> personNextStep({
    required String token,
    required IdentityDocument document,
  });

  /// Vincula a la persona de [document] con la empresa del [token].
  ///
  /// **No se deshace**: cada llamada aceptada deja el vinculo escrito.
  Future<Result<PersonLink>> linkPerson({
    required String token,
    required IdentityDocument document,
  });

  /// Activa la empresa del [token]. Repetirla con la empresa activa vuelve a
  /// responder bien.
  Future<Result<CompanyActivation>> activateCompany(String token);
}
