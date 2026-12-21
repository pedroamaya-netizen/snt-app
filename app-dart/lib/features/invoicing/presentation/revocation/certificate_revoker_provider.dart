import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/features/invoicing/liveness_sdk/apacuana_sdk_certificate_revoker.dart';
import 'package:seniat/features/invoicing/presentation/revocation/certificate_revoker.dart';

part 'certificate_revoker_provider.g.dart';

/// La revocacion ante el ente certificador que usa esta build: el SDK de
/// Apacuana en la DEMO (`dev` con `APACUANA_LIVENESS=sdk`); si no,
/// [UnavailableCertificateRevoker].
@Riverpod(keepAlive: true)
CertificateRevoker certificateRevoker(Ref ref) {
  // Constante primero: fuera de dev el compilador descarta el SDK.
  if (AppConfig.sdkLivenessIncluded) {
    return ApacuanaSdkCertificateRevoker();
  }
  return const UnavailableCertificateRevoker();
}
