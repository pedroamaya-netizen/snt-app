import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/recovery/data/account_recovery_api.dart';
import 'package:seniat/features/recovery/data/api_activation_entry_repository.dart';
import 'package:seniat/features/recovery/data/api_password_recovery_repository.dart';
import 'package:seniat/features/recovery/data/api_pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/data/api_process_address_repository.dart';
import 'package:seniat/features/recovery/data/api_reactivation_repository.dart';
import 'package:seniat/features/recovery/data/dtos/reactivation_dtos.dart';
import 'package:seniat/features/recovery/data/fake_password_recovery_repository.dart';
import 'package:seniat/features/recovery/data/identity_recovery_api.dart';
import 'package:seniat/features/recovery/data/password_recovery_api.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/data/simulated_account_recovery_repository.dart';
import 'package:seniat/features/recovery/data/unavailable_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/password_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/pending_onboarding_repository.dart';
import 'package:seniat/features/recovery/domain/process_address_repository.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';

part 'recovery_providers.g.dart';

/// Cliente de la identificacion de "Recuperar mis datos".
@Riverpod(keepAlive: true)
AccountRecoveryApi accountRecoveryApi(Ref ref) =>
    AccountRecoveryApi(ref.watch(dioProvider));

/// Repositorio del modo empresa de "Recuperar mis datos", que solo se alcanza
/// con las cedulas de prueba de `USE_FAKE_AUTH` (la API real no da estados de
/// prueba). La reactivacion y la recuperacion de una persona van por sus
/// procesos reales (`AccountRecoveryFlow.usesProcess`).
///
/// En release es [UnavailableAccountRecoveryRepository]: la constante va
/// primero para que el AOT elimine el simulado y su persona de demo del
/// binario (SEG-MOV-006-01).
@Riverpod(keepAlive: true)
AccountRecoveryRepository accountRecoveryRepository(Ref ref) =>
    AppConfig.demoCodeIncluded
    ? SimulatedAccountRecoveryRepository(
        api: AppConfig.useFakeAuth
            ? null
            : ref.watch(accountRecoveryApiProvider),
      )
    : const UnavailableAccountRecoveryRepository();

/// Cliente REST de la reactivacion (`/api/onboarding/process`).
@Riverpod(keepAlive: true)
ReactivationApi reactivationApi(Ref ref) =>
    ReactivationApi(ref.watch(dioProvider));

/// Repositorio de "Ya tenía usuario del SENIAT", o `null` con
/// `USE_FAKE_AUTH`: ahi la reactivacion sigue el recorrido simulado de
/// "Recuperar mis datos", que se puede recorrer sin backend.
@Riverpod(keepAlive: true)
ReactivationRepository? reactivationRepository(Ref ref) => AppConfig.useFakeAuth
    ? null
    : ApiReactivationRepository(
        ref.watch(reactivationApiProvider),
        operation: CertificationOperation.onboarding,
      );

/// Entrada unica de «Activa tu cuenta» (`/api/onboarding/process/entry`,
/// B-34), o `null` con `USE_FAKE_AUTH`: ahi el router sigue la cadena de
/// aperturas simuladas.
@Riverpod(keepAlive: true)
ActivationEntryRepository? activationEntryRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? null
    : ApiActivationEntryRepository(ref.watch(reactivationApiProvider));

/// Domicilio fiscal dentro del proceso de la reactivacion
/// (`/api/onboarding/process/address`, B-36), o `null` con `USE_FAKE_AUTH`:
/// ahi el domicilio sigue despues de la clave, contra la cuenta simulada.
@Riverpod(keepAlive: true)
ProcessAddressRepository? processAddressRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? null
    : ApiProcessAddressRepository(
        ref.watch(reactivationApiProvider),
        ref.watch(addressCatalogRepositoryProvider),
      );

/// Apertura y cierre con sesion del onboarding pendiente
/// (`/api/onboarding/process/pending`), o `null` con `USE_FAKE_AUTH`: ahi
/// no hay un JWT que el backend acepte.
@Riverpod(keepAlive: true)
PendingOnboardingRepository? pendingOnboardingRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? null
    : ApiPendingOnboardingRepository(ref.watch(reactivationApiProvider));

/// Cliente REST de "Recuperar mis datos" (`/api/recovery`).
@Riverpod(keepAlive: true)
IdentityRecoveryApi identityRecoveryApi(Ref ref) =>
    IdentityRecoveryApi(ref.watch(dioProvider));

/// Repositorio real de "Recuperar mis datos", o `null` con `USE_FAKE_AUTH`:
/// ahi sigue el recorrido simulado de [accountRecoveryRepository]. Es el
/// mismo repositorio de la reactivacion sobre otras rutas.
@Riverpod(keepAlive: true)
ReactivationRepository? identityRecoveryRepository(Ref ref) =>
    AppConfig.useFakeAuth
    ? null
    : ApiReactivationRepository(
        ref.watch(identityRecoveryApiProvider),
        operation: CertificationOperation.dataRecovery,
      );

/// Cliente REST de "Olvidé mi contraseña", sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
PasswordRecoveryApi passwordRecoveryApi(Ref ref) =>
    PasswordRecoveryApi(ref.watch(dioProvider));

/// Repositorio de "Olvidé mi contraseña": el de demo con `USE_FAKE_AUTH`, el
/// real si no.
@Riverpod(keepAlive: true)
PasswordRecoveryRepository passwordRecoveryRepository(Ref ref) {
  if (AppConfig.useFakeAuth) return FakePasswordRecoveryRepository();

  return ApiPasswordRecoveryRepository(ref.watch(passwordRecoveryApiProvider));
}
