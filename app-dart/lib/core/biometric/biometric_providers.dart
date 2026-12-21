import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/biometric/biometric_api.dart';
import 'package:seniat/core/biometric/biometric_credential_store.dart';
import 'package:seniat/core/biometric/biometric_repository.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/pending_biometric_password.dart';
import 'package:seniat/core/biometric/phone_link_service.dart';
import 'package:seniat/core/biometric/phone_link_store.dart';
import 'package:seniat/core/biometric/saved_rif_fetcher.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/current_password_lockout.dart';

part 'biometric_providers.g.dart';

Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Cliente REST del ingreso biometrico.
@Riverpod(keepAlive: true)
BiometricApi biometricApi(Ref ref) => BiometricApi(ref.watch(dioProvider));

/// Endpoints del ingreso biometrico. Con `USE_FAKE_AUTH` (solo dev), el fake;
/// la constante va primero para que el fake no llegue al binario de release.
@Riverpod(keepAlive: true)
BiometricRepository biometricRepository(Ref ref) => AppConfig.useFakeAuth
    ? FakeBiometricRepository()
    : ApiBiometricRepository(ref.watch(biometricApiProvider));

/// Registro local del equipo. Ver [BiometricCredentialStore].
@Riverpod(keepAlive: true)
BiometricCredentialStore biometricCredentialStore(Ref ref) =>
    BiometricCredentialStore(ref.watch(secureStorageProvider));

/// Ingreso biometrico: activar, entrar, desactivar. Ver [BiometricSignin].
@Riverpod(keepAlive: true)
BiometricSignin biometricSignin(Ref ref) => BiometricSignin(
  keys: ref.watch(deviceKeyServiceProvider),
  repository: ref.watch(biometricRepositoryProvider),
  store: ref.watch(biometricCredentialStoreProvider),
  biometrics: ref.watch(biometricServiceProvider),
  revokeSession: ref.watch(sessionRevokerProvider),
  recordRejection: (username, failure) => ref
      .read(currentPasswordLockoutProvider.notifier)
      .record(username, failure),
);

/// Clave retenida en memoria hasta el paso de biometria de los flujos de
/// alta. Ver [PendingBiometricPassword].
@Riverpod(keepAlive: true)
PendingBiometricPassword pendingBiometricPassword(Ref ref) {
  final held = PendingBiometricPassword();
  ref.onDispose(held.clear);
  return held;
}

/// Estado local de la vinculacion y comprobante del RIF guardado.
@Riverpod(keepAlive: true)
PhoneLinkStore phoneLinkStore(Ref ref) =>
    PhoneLinkStore(ref.watch(secureStorageProvider));

/// Orquestador de la vinculacion del telefono. Ver [PhoneLinkService].
@Riverpod(keepAlive: true)
PhoneLinkService phoneLinkService(Ref ref) => PhoneLinkService(
  signin: ref.watch(biometricSigninProvider),
  store: ref.watch(phoneLinkStoreProvider),
  biometrics: ref.watch(biometricServiceProvider),
  fetchRif: ref.watch(savedRifFetcherProvider),
);

/// `true` si el Inicio invita a entrar con la huella o el rostro: la
/// biometria es opcional desde el 30/11 y, mientras no este activa en este
/// telefono, el carrusel la recomienda primero. Ver
/// [BiometricSignin.shouldInvite]. Se invalida al activarla o desactivarla.
@Riverpod(retry: _noAutoRetry)
Future<bool> biometricInvite(Ref ref) => ref
    .watch(biometricSigninProvider)
    .shouldInvite(username: ref.watch(sessionUsernameProvider));
