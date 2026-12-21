import 'package:flutter/widgets.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// La fe de vida de un alta: la de cada registro que la lleva, con su
/// `customerId`. Hoy solo el del telefono; el de facturacion electronica no
/// la lleva (ver `CertificateEnrollment.pendingLiveness`).
///
/// La fuente de verdad es el core: lee que registros siguen pendientes, abre
/// la captura de cada uno en orden y solo le avisa al core del que el SDK
/// termino con exito. Si una captura se corta o falla, devuelve ese resultado
/// y el registro sigue pendiente: al volver a entrar se retoma donde quedo.
class RegistryLivenessFlow {
  /// Crea el flujo.
  const RegistryLivenessFlow({
    required this.launcher,
    required this.repository,
  });

  /// La fe de vida de Apacuana de esta build.
  final FaceLivenessLauncher launcher;

  /// El core: estado del certificado y aviso de cada fe de vida terminada.
  final FiscalDocumentsRepository repository;

  /// Hace las fe de vida pendientes. [onProgress] recibe cuantas faltan antes
  /// de cada captura, para que la pantalla diga «1 de 2».
  Future<LivenessResult> run(
    BuildContext context, {
    void Function(int done, int total)? onProgress,
  }) async {
    final CertificateEnrollment enrollment;
    switch (await repository.certificate()) {
      case Success(:final value):
        enrollment = value;
      case Error(:final failure):
        return LivenessResult(LivenessOutcome.failed, message: failure.message);
    }
    final pending = enrollment.pendingLiveness;
    for (var i = 0; i < pending.length; i++) {
      final (use, customerId) = pending[i];
      onProgress?.call(i, pending.length);
      if (!context.mounted) {
        return const LivenessResult(LivenessOutcome.canceled);
      }
      final result = await launcher.start(context, customerId: customerId);
      if (result.outcome != LivenessOutcome.verified) return result;
      switch (await repository.markLiveness(use)) {
        case Success():
          break;
        case Error(:final failure):
          return LivenessResult(
            LivenessOutcome.failed,
            message: failure.message,
          );
      }
    }
    return const LivenessResult(LivenessOutcome.verified);
  }
}
