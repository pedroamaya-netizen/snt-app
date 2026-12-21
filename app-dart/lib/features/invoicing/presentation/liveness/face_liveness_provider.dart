import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/invoicing/liveness_sdk/apacuana_sdk_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/apacuana_liveness_client.dart';
import 'package:seniat/features/invoicing/liveness_simulated/data/face_detection_service.dart';
import 'package:seniat/features/invoicing/liveness_simulated/local_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/liveness_simulated/simulated_face_liveness_launcher.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

part 'face_liveness_provider.g.dart';

/// La fe de vida de Apacuana que usa esta build.
///
/// Es el unico punto de cambio: hoy la simulacion (solo `dev` con
/// `APACUANA_LIVENESS=simulated`) o la local de la DEMO (`local`, sin red);
/// cuando llegue el SDK, aqui va su implementacion y se borra
/// `liveness_simulated/`. Sin ninguna de las dos,
/// [UnavailableFaceLivenessLauncher].
@Riverpod(keepAlive: true)
FaceLivenessLauncher faceLivenessLauncher(Ref ref) {
  // Constante primero: fuera de dev el compilador descarta el SDK de Apacuana
  // y su configuracion (que lleva la api-key del integrador).
  if (AppConfig.sdkLivenessIncluded) {
    return ApacuanaSdkFaceLivenessLauncher();
  }
  // Constante primero: fuera de dev el compilador descarta la fe de vida local.
  if (AppConfig.localLivenessIncluded) {
    return LocalFaceLivenessLauncher(
      cameraFactory: ref.read(cameraFacadeFactoryProvider),
      detector: const PlatformFaceDetectionService(),
    );
  }
  // Constante primero: fuera de dev el compilador descarta la simulacion.
  if (AppConfig.simulatedLivenessIncluded) {
    final dio = buildBareDio(baseUrl: AppConfig.apacuanaApiUrl);
    dio.options.headers.addAll({
      'apacuana-api-key': AppConfig.apacuanaApiKey,
      'apacuana-secret-key': AppConfig.apacuanaSecretKey,
    });
    return SimulatedFaceLivenessLauncher(
      client: ApacuanaLivenessClient(
        dio,
        verificationId: AppConfig.apacuanaVerificationId,
      ),
      cameraFactory: ref.read(cameraFacadeFactoryProvider),
      detector: const PlatformFaceDetectionService(),
    );
  }
  return const UnavailableFaceLivenessLauncher();
}
