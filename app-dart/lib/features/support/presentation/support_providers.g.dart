// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de atencion al contribuyente.
///
/// `keepAlive` **y con estado**: el repositorio de demostracion guarda las
/// respuestas a las consultas en memoria, asi que recrearlo perderia lo que el
/// usuario acaba de responder.

@ProviderFor(supportRepository)
final supportRepositoryProvider = SupportRepositoryProvider._();

/// Repositorio de atencion al contribuyente.
///
/// `keepAlive` **y con estado**: el repositorio de demostracion guarda las
/// respuestas a las consultas en memoria, asi que recrearlo perderia lo que el
/// usuario acaba de responder.

final class SupportRepositoryProvider
    extends
        $FunctionalProvider<
          SupportRepository,
          SupportRepository,
          SupportRepository
        >
    with $Provider<SupportRepository> {
  /// Repositorio de atencion al contribuyente.
  ///
  /// `keepAlive` **y con estado**: el repositorio de demostracion guarda las
  /// respuestas a las consultas en memoria, asi que recrearlo perderia lo que el
  /// usuario acaba de responder.
  SupportRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supportRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supportRepositoryHash();

  @$internal
  @override
  $ProviderElement<SupportRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SupportRepository create(Ref ref) {
    return supportRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SupportRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SupportRepository>(value),
    );
  }
}

String _$supportRepositoryHash() => r'3af787e86d9f5a26be24af091b29421f6fc02fe8';
