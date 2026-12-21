// Fe de vida REAL con el SDK de Apacuana (`apacuana_flutter`), solo `dev` y
// para la DEMO (`APACUANA_LIVENESS=sdk`).
//
// El SDK exige la api-key del integrador en el telefono y Apacuana no ofrece
// todavia otra forma (2026-11-19): por eso queda detras de una constante que
// fuera de `dev` es `false`, y las llaves llegan por `config/local.json`
// (gitignorado), nunca por un archivo versionado. Ver docs/features/invoicing.md.

import 'dart:async';

import 'package:apacuana_flutter/apacuana_flutter.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/network/dio_client.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';

/// Pide a Apacuana el `secret-key` del dia con la api-key del integrador
/// (`POST /services/api/auth/login`). Separado para poder cambiarlo en los
/// tests.
typedef ApacuanaSecretKeyLoader = Future<String> Function();

/// El [ApacuanaSecretKeyLoader] de la app: usa `APACUANA_SECRET_KEY` si viene
/// en el config; si no, hace el login de Apacuana.
Future<String> loadApacuanaSecretKey() async {
  if (AppConfig.apacuanaSecretKey.isNotEmpty) {
    return AppConfig.apacuanaSecretKey;
  }
  final dio = buildBareDio(baseUrl: AppConfig.apacuanaApiUrl);
  final response = await dio.post<Map<String, dynamic>>(
    '/services/api/auth/login',
    options: Options(headers: {'apacuana-api-key': AppConfig.apacuanaApiKey}),
  );
  final token = response.data?['token'];
  if (token is! String || token.isEmpty) {
    throw StateError('Apacuana no devolvió el secret-key del día');
  }
  return token;
}

/// La configuracion de `initCore` del SDK para el registro [customerId].
Map<String, dynamic> apacuanaSdkConfig(String secretKey, String customerId) => {
  'apiUrl': AppConfig.apacuanaApiUrl,
  'apiKey': AppConfig.apacuanaApiKey,
  'secretKey': secretKey,
  'verificationId': AppConfig.apacuanaVerificationId,
  'customerId': customerId,
  // Alta en linea (el flujo que usa su pagina de fe de vida); la otra
  // opcion del SDK, ONPREMISE, es para firmar con un HSM propio.
  'integrationType': 'ONBOARDING',
};

/// Hace la fe de vida con el SDK de Apacuana: inicia el SDK con el
/// `customerId` del alta, crea la sesion y presenta la pagina de captura de
/// Apacuana (`/register/fl-sdk/<sessionId>`) a pantalla completa.
class ApacuanaSdkFaceLivenessLauncher implements FaceLivenessLauncher {
  /// Crea el lanzador.
  ApacuanaSdkFaceLivenessLauncher({
    this.secretKey = loadApacuanaSecretKey,
    this.notifierFactory = ApacuanaNotifier.new,
  });

  /// Obtiene el secret-key del dia.
  final ApacuanaSecretKeyLoader secretKey;

  /// Crea el notificador del SDK (los tests pasan uno falso).
  final ApacuanaNotifier Function() notifierFactory;

  @override
  bool get capturesBeforeSubmit => false;

  @override
  bool get isAvailable => true;

  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async {
    final navigator = Navigator.of(context);
    final String secret;
    try {
      secret = await secretKey();
    } on Object catch (_) {
      return const LivenessResult(
        LivenessOutcome.failed,
        message: 'No pudimos conectar con Apacuana. Inténtalo otra vez.',
      );
    }
    final notifier = notifierFactory();
    try {
      await notifier.initCore(apacuanaSdkConfig(secret, customerId));
      if (notifier.status != ApacuanaServiceStatus.ready) {
        return LivenessResult(
          LivenessOutcome.failed,
          message:
              'Apacuana no reconoció la solicitud. '
                      '${notifier.error ?? ''}'
                  .trim(),
        );
      }
      final result = await navigator.push<Map<String, dynamic>>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _ApacuanaLivenessScreen(notifier: notifier),
        ),
      );
      return livenessResultFromSdk(result);
    } finally {
      notifier.dispose();
    }
  }
}

/// Traduce la respuesta de `startLivenessCheck` del SDK
/// (`{success, code, message}`) al resultado de la app.
LivenessResult livenessResultFromSdk(Map<String, dynamic>? sdk) {
  if (sdk == null) return const LivenessResult(LivenessOutcome.canceled);
  if (sdk['success'] == true) {
    return const LivenessResult(LivenessOutcome.verified);
  }
  final code = '${sdk['code'] ?? ''}'.toUpperCase();
  final message = sdk['message']?.toString();
  if (code.contains('CANCEL')) {
    return const LivenessResult(LivenessOutcome.canceled);
  }
  if (code.contains('TIMEOUT') || code.contains('EXPIRED')) {
    return LivenessResult(LivenessOutcome.expired, message: message);
  }
  return LivenessResult(
    LivenessOutcome.rejected,
    message: message == null || message.isEmpty
        ? 'No pudimos verificar tu identidad. Inténtalo otra vez.'
        : message,
  );
}

/// Pantalla que presenta lo que el SDK pone en su modal (la pagina de
/// captura) y se cierra con el resultado de `startLivenessCheck`.
class _ApacuanaLivenessScreen extends StatefulWidget {
  const _ApacuanaLivenessScreen({required this.notifier});

  final ApacuanaNotifier notifier;

  @override
  State<_ApacuanaLivenessScreen> createState() =>
      _ApacuanaLivenessScreenState();
}

class _ApacuanaLivenessScreenState extends State<_ApacuanaLivenessScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    Map<String, dynamic> result;
    try {
      result = await widget.notifier.startLivenessCheck();
    } on Object catch (error) {
      result = {'success': false, 'message': '$error', 'code': 'SDK_ERROR'};
    }
    if (mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.notifier,
      builder: (context, _) =>
          widget.notifier.modalContent ??
          const Center(child: CircularProgressIndicator()),
    ),
  );
}
