// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_access_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Vinculo y solicitudes de acceso a una empresa. Simulado con
/// `USE_FAKE_AUTH`; en cualquier otro caso lee el backend.

@ProviderFor(companyAccessRepository)
final companyAccessRepositoryProvider = CompanyAccessRepositoryProvider._();

/// Vinculo y solicitudes de acceso a una empresa. Simulado con
/// `USE_FAKE_AUTH`; en cualquier otro caso lee el backend.

final class CompanyAccessRepositoryProvider
    extends
        $FunctionalProvider<
          CompanyAccessRepository,
          CompanyAccessRepository,
          CompanyAccessRepository
        >
    with $Provider<CompanyAccessRepository> {
  /// Vinculo y solicitudes de acceso a una empresa. Simulado con
  /// `USE_FAKE_AUTH`; en cualquier otro caso lee el backend.
  CompanyAccessRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyAccessRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyAccessRepositoryHash();

  @$internal
  @override
  $ProviderElement<CompanyAccessRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CompanyAccessRepository create(Ref ref) {
    return companyAccessRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CompanyAccessRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CompanyAccessRepository>(value),
    );
  }
}

String _$companyAccessRepositoryHash() =>
    r'e2ad1511c4807ca206b9ed01e9f8809562a5bbdd';
