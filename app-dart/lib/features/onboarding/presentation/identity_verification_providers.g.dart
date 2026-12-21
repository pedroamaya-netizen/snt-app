// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'identity_verification_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de la verificacion facial.

@ProviderFor(saimeApi)
final saimeApiProvider = SaimeApiProvider._();

/// Cliente REST de la verificacion facial.

final class SaimeApiProvider
    extends $FunctionalProvider<SaimeApi, SaimeApi, SaimeApi>
    with $Provider<SaimeApi> {
  /// Cliente REST de la verificacion facial.
  SaimeApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'saimeApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$saimeApiHash();

  @$internal
  @override
  $ProviderElement<SaimeApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SaimeApi create(Ref ref) {
    return saimeApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SaimeApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SaimeApi>(value),
    );
  }
}

String _$saimeApiHash() => r'3686da5a881b6a30e7966e20198b9e0ad1e8b95e';

/// Datasource en memoria, para trabajar sin backend.
///
/// Una sola instancia: lleva la cuenta de cuantas veces se consulto el estado
/// para simular el `PENDING` inicial, y dos instancias verian cuentas
/// distintas.

@ProviderFor(fakeIdentityVerificationDataSource)
final fakeIdentityVerificationDataSourceProvider =
    FakeIdentityVerificationDataSourceProvider._();

/// Datasource en memoria, para trabajar sin backend.
///
/// Una sola instancia: lleva la cuenta de cuantas veces se consulto el estado
/// para simular el `PENDING` inicial, y dos instancias verian cuentas
/// distintas.

final class FakeIdentityVerificationDataSourceProvider
    extends
        $FunctionalProvider<
          FakeIdentityVerificationRemoteDataSource,
          FakeIdentityVerificationRemoteDataSource,
          FakeIdentityVerificationRemoteDataSource
        >
    with $Provider<FakeIdentityVerificationRemoteDataSource> {
  /// Datasource en memoria, para trabajar sin backend.
  ///
  /// Una sola instancia: lleva la cuenta de cuantas veces se consulto el estado
  /// para simular el `PENDING` inicial, y dos instancias verian cuentas
  /// distintas.
  FakeIdentityVerificationDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'fakeIdentityVerificationDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$fakeIdentityVerificationDataSourceHash();

  @$internal
  @override
  $ProviderElement<FakeIdentityVerificationRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FakeIdentityVerificationRemoteDataSource create(Ref ref) {
    return fakeIdentityVerificationDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FakeIdentityVerificationRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<FakeIdentityVerificationRemoteDataSource>(value),
    );
  }
}

String _$fakeIdentityVerificationDataSourceHash() =>
    r'e8bc9396ffa8369b417d78c22c9f7061f4961c74';

/// Datasource activo, real o falso segun el flavor.
///
/// Se engancha a la misma bandera que la autenticacion falsa: si se esta
/// trabajando sin backend, tampoco hay SAIME contra el cual verificar.
/// `AppConfig.useFakeAuth` ya la cruza con el flavor, asi que el fake no puede
/// colarse fuera de `dev`.

@ProviderFor(identityVerificationDataSource)
final identityVerificationDataSourceProvider =
    IdentityVerificationDataSourceProvider._();

/// Datasource activo, real o falso segun el flavor.
///
/// Se engancha a la misma bandera que la autenticacion falsa: si se esta
/// trabajando sin backend, tampoco hay SAIME contra el cual verificar.
/// `AppConfig.useFakeAuth` ya la cruza con el flavor, asi que el fake no puede
/// colarse fuera de `dev`.

final class IdentityVerificationDataSourceProvider
    extends
        $FunctionalProvider<
          IdentityVerificationRemoteDataSource,
          IdentityVerificationRemoteDataSource,
          IdentityVerificationRemoteDataSource
        >
    with $Provider<IdentityVerificationRemoteDataSource> {
  /// Datasource activo, real o falso segun el flavor.
  ///
  /// Se engancha a la misma bandera que la autenticacion falsa: si se esta
  /// trabajando sin backend, tampoco hay SAIME contra el cual verificar.
  /// `AppConfig.useFakeAuth` ya la cruza con el flavor, asi que el fake no puede
  /// colarse fuera de `dev`.
  IdentityVerificationDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityVerificationDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityVerificationDataSourceHash();

  @$internal
  @override
  $ProviderElement<IdentityVerificationRemoteDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IdentityVerificationRemoteDataSource create(Ref ref) {
    return identityVerificationDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IdentityVerificationRemoteDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<IdentityVerificationRemoteDataSource>(value),
    );
  }
}

String _$identityVerificationDataSourceHash() =>
    r'd63d15c4ca8e1361c300716d5f527bc16905abda';

/// Repositorio de verificacion de identidad.

@ProviderFor(identityVerificationRepository)
final identityVerificationRepositoryProvider =
    IdentityVerificationRepositoryProvider._();

/// Repositorio de verificacion de identidad.

final class IdentityVerificationRepositoryProvider
    extends
        $FunctionalProvider<
          IdentityVerificationRepository,
          IdentityVerificationRepository,
          IdentityVerificationRepository
        >
    with $Provider<IdentityVerificationRepository> {
  /// Repositorio de verificacion de identidad.
  IdentityVerificationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'identityVerificationRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$identityVerificationRepositoryHash();

  @$internal
  @override
  $ProviderElement<IdentityVerificationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IdentityVerificationRepository create(Ref ref) {
    return identityVerificationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IdentityVerificationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IdentityVerificationRepository>(
        value,
      ),
    );
  }
}

String _$identityVerificationRepositoryHash() =>
    r'6ed034a86c1dec4ec339a7a98def3eebc64d664f';
