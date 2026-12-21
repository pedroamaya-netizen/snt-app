import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/app_update/update_gate.dart';
import 'package:seniat/core/app_update/update_policy_source.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';

part 'update_providers.g.dart';

/// Fuente de la version minima.
///
/// Si Firebase no se inicializo —fallo la configuracion, o es un test que no
/// lo arranca— no hay consola y nada se bloquea, igual que con el push.
///
/// En `dev` la consola se consulta cada 5 minutos como mucho, para probar un
/// cambio sin esperar; en `staging` y `prod`, cada 30.
@Riverpod(keepAlive: true)
UpdatePolicySource updatePolicySource(Ref ref) => Firebase.apps.isEmpty
    ? const DisabledUpdatePolicySource()
    : RemoteConfigUpdatePolicySource(
        FirebaseRemoteConfig.instance,
        minimumFetchInterval: AppConfig.isDev
            ? const Duration(minutes: 5)
            : const Duration(minutes: 30),
      );

/// Lee el numero de build instalado (el `+N` del `pubspec.yaml`).
@Riverpod(keepAlive: true)
InstalledBuildReader installedBuild(Ref ref) =>
    () async => int.tryParse((await PackageInfo.fromPlatform()).buildNumber);

/// Si esta version todavia puede usarse. Ver [UpdateGate].
///
/// Vuelve a preguntar a la consola cada vez que la app vuelve a primer
/// plano: quien la deja abierta el dia del corte no espera a reabrirla.
@Riverpod(keepAlive: true)
UpdateGate updateGate(Ref ref) {
  final gate = UpdateGate(
    ref.watch(updatePolicySourceProvider),
    installedBuild: ref.watch(installedBuildProvider),
  );
  ref
    ..listen(appForegroundProvider, (previous, foreground) {
      if (foreground && previous == false) unawaited(gate.refresh());
    })
    ..onDispose(gate.dispose);
  return gate;
}
