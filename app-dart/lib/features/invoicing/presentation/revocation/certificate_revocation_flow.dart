import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';

/// Revoca los dos certificados de un alta (facturacion y telefono).
///
/// Existe porque combina dos fuentes: el ente certificador (via
/// [CertificateRevoker], una solicitud por `customerId`) y el core, que lleva
/// el estado «revocacion en curso» hasta que el ente la confirma y mientras
/// tanto no deja firmar.
class CertificateRevocationFlow {
  /// Crea el flujo.
  const CertificateRevocationFlow({
    required this.revoker,
    required this.repository,
  });

  /// El ente certificador.
  final CertificateRevoker revoker;

  /// El core.
  final FiscalDocumentsRepository repository;

  /// Los `customerId` del alta: facturacion primero.
  static List<String> customerIdsOf(CertificateEnrollment enrollment) => [
    ?enrollment.customerId,
    ?enrollment.device?.customerId,
  ];

  /// Los motivos del ente certificador, con la sesion del primer registro.
  Future<Result<List<RevocationReason>>> reasons(
    CertificateEnrollment enrollment,
  ) async {
    final ids = customerIdsOf(enrollment);
    if (ids.isEmpty) return const Error(_noRegistry);
    return revoker.reasons(ids.first);
  }

  /// Pide la revocacion de los dos registros y se la anota al core.
  ///
  /// Si el ente acepto al menos una, el core la registra igual (lo pedido no
  /// se deshace y no se debe seguir firmando); el [RevocationAttempt] dice
  /// si alguna fallo. Si no acepto ninguna, el core no se entera.
  Future<Result<RevocationAttempt>> revoke(
    CertificateEnrollment enrollment,
    RevocationReason reason,
  ) async {
    final ids = customerIdsOf(enrollment);
    if (ids.isEmpty) return const Error(_noRegistry);
    final attempt = await revoker.revoke(
      customerIds: ids,
      reasonCode: reason.code,
    );
    if (attempt.revoked.isEmpty) {
      return Error(attempt.failure ?? _noRegistry);
    }
    switch (await repository.requestRevocation(reason.label)) {
      case Success():
        return Success(attempt);
      case Error(:final failure):
        return Error(failure);
    }
  }

  static const _noRegistry = UnknownFailure(
    message: 'Tu certificado no tiene registro ante el ente certificador.',
  );
}
