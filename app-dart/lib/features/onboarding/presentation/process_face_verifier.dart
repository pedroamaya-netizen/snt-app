import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';

/// La prueba de vida de "Soy nuevo": la transaccion se crea con la
/// referencia del proceso (`/api/saime/certifications`) y el desenlace lo
/// dice el proceso (`new-person/identity`), no el SAIME.
///
/// Traduce esas respuestas al modelo que entiende la captura: aprobado sale
/// como `Closed/Verified`, "aun no decide" como transaccion abierta (la
/// captura sigue preguntando) y un rechazo como `NotVerified`.
class ProcessFaceVerifier implements IdentityVerificationRepository {
  /// Crea el verificador sobre el flujo [_flow].
  ProcessFaceVerifier(this._flow);

  final Onboarding _flow;

  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) async =>
      switch (await _flow.startProcessFaceCheck(document)) {
        Success(:final value) => Success(
          _face(value, FaceVerificationStatus.created, 'Created', 'None'),
        ),
        Error(:final failure) => Error(failure),
      };

  @override
  Future<Result<FaceVerification>> status(String code) async =>
      switch (await _flow.checkProcessIdentity()) {
        Success(value: ProcessIdentityConfirmed()) => Success(
          _face(code, FaceVerificationStatus.closed, 'Closed', 'Verified'),
        ),
        // Con `retakeResult` la transaccion sigue abierta pero el proveedor
        // pide otra captura: la pantalla la ofrece enseguida.
        Success(value: ProcessIdentityPending(:final retakeResult)) => Success(
          _face(
            code,
            FaceVerificationStatus.inProgress,
            'InProgress',
            retakeResult ?? 'None',
          ),
        ),
        Success(value: ProcessIdentityRejected()) => Success(
          _face(code, FaceVerificationStatus.closed, 'Closed', 'NotVerified'),
        ),
        Error(:final failure) => Error(failure),
      };

  static FaceVerification _face(
    String code,
    FaceVerificationStatus status,
    String rawStatus,
    String rawResult,
  ) => FaceVerification(
    code: code,
    status: status,
    result: FaceVerificationResult.fromName(rawResult),
    rawStatus: rawStatus,
    rawResult: rawResult,
  );
}
