import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/onboarding/data/identity_verification_remote_data_source.dart';
import 'package:seniat/features/onboarding/data/identity_verification_repository_impl.dart';
import 'package:seniat/features/onboarding/data/saime_api.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';

part 'identity_verification_providers.g.dart';

/// Cliente REST de la verificacion facial.
@Riverpod(keepAlive: true)
SaimeApi saimeApi(Ref ref) => SaimeApi(ref.watch(dioProvider));

/// Datasource en memoria, para trabajar sin backend.
///
/// Una sola instancia: lleva la cuenta de cuantas veces se consulto el estado
/// para simular el `PENDING` inicial, y dos instancias verian cuentas
/// distintas.
@Riverpod(keepAlive: true)
FakeIdentityVerificationRemoteDataSource fakeIdentityVerificationDataSource(
  Ref ref,
) => FakeIdentityVerificationRemoteDataSource();

/// Datasource activo, real o falso segun el flavor.
///
/// Se engancha a la misma bandera que la autenticacion falsa: si se esta
/// trabajando sin backend, tampoco hay SAIME contra el cual verificar.
/// `AppConfig.useFakeAuth` ya la cruza con el flavor, asi que el fake no puede
/// colarse fuera de `dev`.
@Riverpod(keepAlive: true)
IdentityVerificationRemoteDataSource identityVerificationDataSource(Ref ref) {
  if (AppConfig.useFakeAuth) {
    return ref.watch(fakeIdentityVerificationDataSourceProvider);
  }

  return ApiIdentityVerificationRemoteDataSource(ref.watch(saimeApiProvider));
}

/// Repositorio de verificacion de identidad.
@Riverpod(keepAlive: true)
IdentityVerificationRepository identityVerificationRepository(Ref ref) =>
    IdentityVerificationRepositoryImpl(
      ref.watch(identityVerificationDataSourceProvider),
    );
