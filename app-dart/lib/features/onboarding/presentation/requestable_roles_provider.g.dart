// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'requestable_roles_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cargos que la persona puede solicitar en una empresa (01 a 09).
///
/// Es `autoDispose`: al salir de la pantalla se descarta, y al volver se
/// pide de nuevo.

@ProviderFor(requestableRoles)
final requestableRolesProvider = RequestableRolesProvider._();

/// Cargos que la persona puede solicitar en una empresa (01 a 09).
///
/// Es `autoDispose`: al salir de la pantalla se descarta, y al volver se
/// pide de nuevo.

final class RequestableRolesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<CatalogOption>>,
          List<CatalogOption>,
          FutureOr<List<CatalogOption>>
        >
    with
        $FutureModifier<List<CatalogOption>>,
        $FutureProvider<List<CatalogOption>> {
  /// Cargos que la persona puede solicitar en una empresa (01 a 09).
  ///
  /// Es `autoDispose`: al salir de la pantalla se descarta, y al volver se
  /// pide de nuevo.
  RequestableRolesProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'requestableRolesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$requestableRolesHash();

  @$internal
  @override
  $FutureProviderElement<List<CatalogOption>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<CatalogOption>> create(Ref ref) {
    return requestableRoles(ref);
  }
}

String _$requestableRolesHash() => r'ea6f705eb49375221d527488234a86ee64bd8eee';
