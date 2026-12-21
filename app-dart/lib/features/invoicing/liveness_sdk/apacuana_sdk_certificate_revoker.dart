// Revocacion con el SDK de Apacuana, solo `dev` y para la DEMO
// (`APACUANA_LIVENESS=sdk`), por la misma razon que la fe de vida: el SDK
// exige la api-key del integrador en el telefono.

import 'package:apacuana_flutter/apacuana_flutter.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/liveness_sdk/apacuana_sdk_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';

/// Pide la revocacion a Apacuana con `requestRevocation` del SDK, una vez por
/// cada registro del alta: cada `customerId` necesita su propia sesion.
class ApacuanaSdkCertificateRevoker implements CertificateRevoker {
  /// Crea el revocador.
  ApacuanaSdkCertificateRevoker({
    this.secretKey = loadApacuanaSecretKey,
    this.notifierFactory = ApacuanaNotifier.new,
  });

  /// Obtiene el secret-key del dia.
  final ApacuanaSecretKeyLoader secretKey;

  /// Crea el notificador del SDK (los tests pasan uno falso).
  final ApacuanaNotifier Function() notifierFactory;

  static const _connection = UnknownFailure(
    message: 'No pudimos conectar con Apacuana. Inténtalo otra vez.',
  );

  @override
  bool get isAvailable => true;

  @override
  Future<Result<List<RevocationReason>>> reasons(String customerId) =>
      _withSession(customerId, (notifier) async {
        final reasons = revocationReasonsFromSdk(
          await notifier.getRevocationReasons(),
        );
        if (reasons.isEmpty) {
          return const Error(
            UnknownFailure(
              message: 'Apacuana no devolvió motivos de revocación.',
            ),
          );
        }
        return Success(reasons);
      });

  @override
  Future<RevocationAttempt> revoke({
    required List<String> customerIds,
    required int reasonCode,
  }) async {
    final revoked = <String>[];
    Failure? failure;
    for (final customerId in customerIds) {
      final result = await _withSession<void>(customerId, (notifier) async {
        await notifier.requestRevocation(reasonCode);
        return const Success(null);
      });
      switch (result) {
        case Success():
          revoked.add(customerId);
        case Error(failure: final f):
          failure ??= f;
      }
    }
    return RevocationAttempt(revoked: revoked, failure: failure);
  }

  /// Abre una sesion del SDK para [customerId], corre [action] y la cierra.
  /// Los errores del SDK (`ApacuanaAPIError`) no salen de aqui.
  Future<Result<T>> _withSession<T>(
    String customerId,
    Future<Result<T>> Function(ApacuanaNotifier notifier) action,
  ) async {
    final String secret;
    try {
      secret = await secretKey();
    } on Object catch (_) {
      return const Error(_connection);
    }
    final notifier = notifierFactory();
    try {
      await notifier.initCore(apacuanaSdkConfig(secret, customerId));
      if (notifier.status != ApacuanaServiceStatus.ready) {
        return Error(
          UnknownFailure(
            message:
                'Apacuana no reconoció el registro. ${notifier.error ?? ''}'
                    .trim(),
          ),
        );
      }
      return await action(notifier);
    } on Object catch (error) {
      return Error(
        UnknownFailure(
          message: 'Apacuana no aceptó la solicitud de revocación.',
          cause: error,
        ),
      );
    } finally {
      notifier.dispose();
    }
  }
}

/// Lee los motivos de `getRevocationReasons` del SDK
/// (`ApacuanaSuccess<RevocationReasonsResponse>`, con los `records` de
/// `/config/api/revocation/reasonsonboarding`).
///
/// Staging responde `{id, reason}` (visto el 2026-11-20: `{"id": 1, "reason":
/// "Compromiso de Clave"}`). El SDK no tipa cada registro, asi que tambien se
/// acepta `code`/`value` como codigo y `dsc`/`description`/`name` como texto.
/// Un registro sin codigo numerico se descarta.
List<RevocationReason> revocationReasonsFromSdk(Object? sdk) {
  var raw = sdk;
  if (raw is ApacuanaSuccess) raw = raw.data;
  if (raw != null && raw is! Map && raw is! List) {
    // RevocationReasonsResponse no se exporta: se lee su campo `reasons`.
    try {
      raw = (raw as dynamic).reasons;
    } on Object catch (_) {
      return const [];
    }
  }
  if (raw is Map) raw = raw['records'] ?? raw['reasons'] ?? raw['data'];
  if (raw is! List) return const [];
  final out = <RevocationReason>[];
  for (final record in raw) {
    if (record is! Map) continue;
    final code = int.tryParse(
      '${record['id'] ?? record['code'] ?? record['value'] ?? ''}',
    );
    if (code == null) continue;
    final label =
        record['reason'] ??
        record['dsc'] ??
        record['description'] ??
        record['name'];
    out.add(
      RevocationReason(
        code: code,
        label: label == null ? 'Motivo $code' : '$label',
      ),
    );
  }
  return out;
}
