import 'package:flutter/foundation.dart' show kIsWeb;

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:seniat/core/analytics/analytics_providers.dart';
import 'package:seniat/core/app_update/update_providers.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/push/push_service.dart';
import 'package:seniat/core/router/app_router.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/situation_gate.dart';
import 'package:seniat/core/storage/install_guard.dart';
import 'package:seniat/core/storage/secure_storage.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/environment_notice.dart';
import 'package:seniat/core/widgets/home_entry_overlay.dart';
import 'package:seniat/core/widgets/keyboard_dismiss_area.dart';
import 'package:seniat/core/widgets/privacy_cover.dart';
import 'package:seniat/core/widgets/profile_switch_overlay.dart';
import 'package:seniat/core/widgets/session_closing_overlay.dart';
import 'package:seniat/core/widgets/session_expiry_watcher.dart';
import 'package:seniat/core/widgets/splash_door.dart';
import 'package:seniat/features/auth/presentation/auth_identity_provider.dart';
import 'package:seniat/features/auth/presentation/auth_profile_switcher.dart';
import 'package:seniat/features/auth/presentation/auth_providers.dart';
import 'package:seniat/features/credentials/presentation/credentials_providers.dart';
import 'package:seniat/features/notifications/presentation/widgets/notifications_live_scope.dart';
import 'package:seniat/features/notifications/presentation/widgets/push_foreground_listener.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';

/// Punto de arranque comun a todos los flavors.
///
/// Cada `main_<flavor>.dart` delega aca. La unica diferencia entre flavors es
/// la configuracion que entra por `--dart-define-from-file`, nunca el codigo
/// de arranque. Cualquier inicializacion previa al primer frame (storage,
/// handlers de error, observers) va aca y no en los `main_*`.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Falla temprano y con mensaje accionable si falta el dart-define-from-file.
  AppConfig.validate();

  // Antes de crear el container: `pushServiceProvider` decide entre Firebase
  // y push deshabilitado segun si esto funciono.
  await _initializeFirebase();

  // Antes de cualquier lectura del almacenamiento seguro: sin esto, en iOS la
  // sesion guardada antes del cambio a `first_unlock_this_device` no se ve.
  await SecureStorage.migrateLegacyKeychainItems();

  final container = ProviderContainer(overrides: appOverrides());

  // Antes de restaurar nada: en iOS el Keychain sobrevive a la desinstalacion,
  // y una reinstalacion no puede arrancar con la sesion de la anterior.
  // Android ya lo borra al desinstalar.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await installGuardFor(container).run();
  }

  // Enciende la medicion en staging y prod, y la deja apagada en dev. Se
  // espera antes del primer frame: con la recoleccion todavia apagada, la
  // pantalla del splash se perderia.
  await _demo(
    'analytics',
    () => container.read(analyticsServiceProvider).start(),
  );

  // Se restauran sesion y preferencias antes del primer frame para que el guard
  // del router ya tenga una respuesta y no haya parpadeo de login -> home. Van
  // en paralelo porque son dos lecturas independientes del almacenamiento
  // seguro y ninguna necesita el resultado de la otra.
  //
  // Las preferencias importan para el guard tanto como la sesion: sin ellas
  // no se sabe si hay que mostrar el alta de notificaciones, y el usuario
  // veria esa pantalla una vez por arranque.
  //
  // La notificacion que abrio la app desde cerrada se lee aca por la misma
  // razon: el router la abre cuando el splash termina, y para entonces tiene
  // que estar cargada.
  await Future.wait<void>([
    _demo('session', () => container.read(sessionControllerProvider).restore()),
    _demo('prefs', () => container.read(appPreferencesProvider).restore()),
    _demo('launch', () => _loadLaunchMessage(container)),
    _demo('legacy', () => _clearLegacyBiometricToken(container)),
    _demo('signature', () => resolveAppSignature(container)),
    _demo('environment', () => resolveEnvironment(container)),
    _demo('update', () => container.read(updateGateProvider).restore()),
  ]);

  // Despues de restaurar, porque necesita saber que habia elegido el usuario;
  // antes del primer frame, porque el guard decide con esto.
  final preferences = container.read(appPreferencesProvider);
  final permission = await _demoValue(
    'permission',
    () => container.read(permissionServiceProvider).notificationStatus(),
  );
  debugLog(
    'push',
    'permiso del sistema: ${permission?.name}; '
        'alta respondida: ${preferences.hasAnsweredNotifications}; '
        'categorias: ${preferences.notificationCategories.length}',
  );
  if (permission != null) {
    await _demo(
      'reconcile',
      () => preferences.reconcileNotificationPermission(permission),
    );
  }

  // Con la sesion ya restaurada: revisa la situacion de la que haya abierta
  // y queda mirando los ingresos y el regreso a primer plano.
  container.read(situationGateProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SeniatApp(),
    ),
  );

  unawaited(
    _demo('push', () => _logPushToken(container.read(pushServiceProvider))),
  );
  // La consola, despues del primer frame: sin red no demora el arranque.
  unawaited(
    _demo('refresh', () => container.read(updateGateProvider).refresh()),
  );
}

// DEMO WEB (copia fuera del repo): en el navegador no hay servicios del
// telefono; cada paso del arranque que falle se registra y se sigue.
Future<void> _demo(String step, Future<void> Function() run) async {
  try {
    await run();
  } on Object catch (error, stack) {
    debugPrint('DEMO arranque [$step]: $error\n$stack');
  }
}

Future<T?> _demoValue<T>(String step, Future<T> Function() run) async {
  try {
    return await run();
  } on Object catch (error) {
    debugPrint('DEMO arranque [$step]: $error');
    return null;
  }
}

/// El [InstallGuard] con las piezas reales: el almacenamiento seguro, la
/// llave del ingreso biometrico y la marca de la bienvenida como prueba de una
/// version anterior.
@visibleForTesting
InstallGuard installGuardFor(ProviderContainer container) => InstallGuard(
  flags: container.read(deviceFlagsProvider),
  clearSecureStorage: container.read(secureStorageProvider).deleteAll,
  deleteDeviceKey: container.read(deviceKeyServiceProvider).deleteKey,
  previousInstallMarkers: const [AppPreferences.welcomeSeenKey],
);

/// Resuelve el veredicto de firma y lo guarda en [appSignatureProvider].
///
/// Cualquier error del servicio deja el veredicto en `unknown`, que no
/// habilita nada sensible: fallar cerrado.
@visibleForTesting
Future<void> resolveAppSignature(ProviderContainer container) async {
  var status = AppSignatureStatus.unknown;
  try {
    status = await container
        .read(runtimeEnvironmentServiceProvider)
        .signatureStatus();
  } on Object {
    // Se queda en unknown.
  }
  container.read(appSignatureProvider.notifier).resolve(status);
}

/// Registra las senales de entorno del arranque en [environmentCheckProvider].
///
/// Un fallo del servicio deja el veredicto limpio: un error nunca bloquea.
@visibleForTesting
Future<void> resolveEnvironment(ProviderContainer container) async {
  var signals = <EnvironmentSignal>{};
  try {
    signals = await container
        .read(runtimeEnvironmentServiceProvider)
        .environmentSignals();
  } on Object {
    // Se queda limpio.
  }
  container.read(environmentCheckProvider.notifier).resolve(signals);
}

/// Inicializa Firebase con la configuracion nativa del flavor.
///
/// Sin `options`: cada flavor trae su `google-services.json` /
/// `GoogleService-Info.plist`, y Firebase los lee de ahi. Ver la seccion de
/// flavors de CLAUDE.md.
///
/// Un fallo **no** corta el arranque. Sin Firebase no hay push, pero la app
/// tiene que funcionar igual: `pushServiceProvider` cae en
/// `DisabledPushService`.
Future<void> _initializeFirebase() async {
  if (kIsWeb) return; // DEMO WEB: sin Firebase en el navegador.
  try {
    await Firebase.initializeApp();
  } on Exception catch (error, stackTrace) {
    debugLog(
      'push',
      'Firebase no se inicializo; push deshabilitado: $error',
      stackTrace: stackTrace,
    );
  }
}

Future<void> _loadLaunchMessage(ProviderContainer container) async {
  final message = await container.read(pushServiceProvider).launchMessage();
  container.read(pushLaunchProvider.notifier).hold(message);
}

/// Deja el token de push en el log de debug, para enviar notificaciones de
/// prueba desde la consola de Firebase a este dispositivo.
// TODO(ezequiel): registrar el token en el backend en vez de solo
// loguearlo, cuando exista el endpoint de dispositivos.
Future<void> _logPushToken(PushService push) async {
  debugLog('push', 'token: ${await push.token()}');
  push.tokenRefreshes.listen(
    (token) => debugLog('push', 'token nuevo: $token'),
  );
}

/// Overrides que conectan `core` con las features.
///
/// Raiz de composicion: es el unico lugar autorizado a conocer `core` y
/// `features` a la vez. `core` declara lo que necesita —un `SessionRevoker`,
/// quien es el contribuyente, como cambiar de perfil— pero no puede importar
/// la feature de auth que lo implementa, asi que el cableado se hace aca.
///
/// Es una funcion aparte de [bootstrap] para que los tests puedan comprobar
/// el cableado sin arrancar la app.
List<Override> appOverrides() => [
  sessionRevokerProvider.overrideWith(
    (ref) => ref.watch(authSessionRevokerProvider),
  ),
  sessionTaxpayerProvider.overrideWith(
    (ref) => ref.watch(authTaxpayerIdentityProvider),
  ),
  sessionTaxpayerStatusProvider.overrideWith(
    (ref) => ref.watch(authTaxpayerStatusProvider),
  ),
  sessionUsernameProvider.overrideWith(
    (ref) => ref.watch(authSessionUsernameProvider),
  ),
  sessionTaxpayerRetryProvider.overrideWith(
    (ref) => ref.watch(authTaxpayerRetryProvider),
  ),
  sessionLinksProvider.overrideWith(
    (ref) => ref.watch(authSessionLinksProvider),
  ),
  sessionLinksReloadProvider.overrideWith(
    (ref) => ref.watch(authSessionLinksReloadProvider),
  ),
  profileSwitcherProvider.overrideWith(
    (ref) => ref.watch(authProfileSwitcherProvider),
  ),
  companyActivationGateProvider.overrideWith(
    (ref) => ref.watch(legalCompanyActivationGateProvider),
  ),
  savedRifFetcherProvider.overrideWith(
    (ref) => ref.watch(credentialsSavedRifFetcherProvider),
  ),
  environmentPrompterProvider.overrideWith(
    (ref) => SheetEnvironmentPrompter(
      () => ref.read(goRouterProvider).routerDelegate.navigatorKey.currentState,
    ),
  ),
];

/// Widget raiz de la aplicacion.
class SeniatApp extends ConsumerWidget {
  /// Crea el widget raiz.
  const SeniatApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Crea el navegador de push desde el primer frame, que es cuando empieza a
    // escuchar los toques. `listen` y no `watch`: tiene que existir, pero que
    // cambie no es motivo para reconstruir la app.
    ref
      ..listen(pushNavigatorProvider, (_, _) {})
      // Lo mismo con la medicion de pantallas: empieza con el splash.
      ..listen(screenTrackerProvider, (_, _) {});

    return MaterialApp.router(
      title: 'SeniatApp',
      theme: AppTheme.light,
      // El producto solo tiene un sistema visual claro. Fijarlo explicitamente
      // evita que el tema oscuro del dispositivo cambie inputs y textos.
      themeMode: ThemeMode.light,
      // La app es solo en espanol de Venezuela. Se fija el idioma y no se toma
      // el del telefono: con uno en ingles, el calendario y los botones de
      // Material quedarian en ingles en medio de pantallas en espanol.
      locale: const Locale('es', 'VE'),
      supportedLocales: const [Locale('es', 'VE')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // PrivacyCover va por fuera de todo: tiene que tapar tambien los
      // dialogos y los overlays de sesion y de cambio de perfil.
      builder: (context, child) => PrivacyCover(
        child: SplashDoor(
          child: KeyboardDismissArea(
            child: PushForegroundListener(
              // `read` en el callback y no `watch` en el build: el navegador de
              // push depende del router, y observarlo aca reconstruiria la app.
              onOpen: (message) =>
                  ref.read(pushNavigatorProvider).open(message),
              canOpen: () => ref.read(pushNavigatorProvider).canOpen,
              overlay: () => ref
                  .read(goRouterProvider)
                  .routerDelegate
                  .navigatorKey
                  .currentState
                  ?.overlay,
              child: NotificationsLiveScope(
                child: HomeEntryOverlay(
                  // Avisos y cierre por vencimiento de la sesion; la hoja y
                  // los avisos salen en el Navigator del router.
                  child: SessionExpiryWatcher(
                    navigator: () => ref
                        .read(goRouterProvider)
                        .routerDelegate
                        .navigatorKey
                        .currentState,
                    child: SessionClosingOverlay(
                      child: ProfileSwitchOverlay(
                        // Tras cambiar de identidad se vuelve al Inicio: las
                        // pestanas se recargan solas, pero un detalle abierto
                        // seguiria siendo de la identidad anterior.
                        onSwitched: () =>
                            ref.read(goRouterProvider).go(Routes.home),
                        onNeedsActivation: (rif) => unawaited(
                          ref
                              .read(goRouterProvider)
                              .push(CompanyRoutes.notActivatedPath(rif)),
                        ),
                        child: child ?? const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      routerConfig: ref.watch(goRouterProvider),
    );
  }
}

/// Borra la copia del JWT que guardaba la huella hasta 2026-11. El ingreso
/// biometrico ahora usa la llave del dispositivo; quien tenia la vieja la
/// activa de nuevo. Un fallo del Keychain no puede impedir el arranque.
Future<void> _clearLegacyBiometricToken(ProviderContainer container) async {
  try {
    await container.read(biometricCredentialStoreProvider).clearLegacyToken();
  } on Object catch (error) {
    debugLog(
      'bootstrap',
      'no se pudo borrar el token biometrico viejo: $error',
    );
  }
}
