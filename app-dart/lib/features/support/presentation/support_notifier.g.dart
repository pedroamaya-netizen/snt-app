// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'support_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Sugerencias del asistente para el perfil activo.
///
/// **Si observa el perfil**: la v10 exige que el asistente responda sobre el
/// contribuyente activo, no sobre la persona.

@ProviderFor(AssistantPresetsNotifier)
final assistantPresetsProvider = AssistantPresetsNotifierProvider._();

/// Sugerencias del asistente para el perfil activo.
///
/// **Si observa el perfil**: la v10 exige que el asistente responda sobre el
/// contribuyente activo, no sobre la persona.
final class AssistantPresetsNotifierProvider
    extends
        $AsyncNotifierProvider<
          AssistantPresetsNotifier,
          List<AssistantPreset>
        > {
  /// Sugerencias del asistente para el perfil activo.
  ///
  /// **Si observa el perfil**: la v10 exige que el asistente responda sobre el
  /// contribuyente activo, no sobre la persona.
  AssistantPresetsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'assistantPresetsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$assistantPresetsNotifierHash();

  @$internal
  @override
  AssistantPresetsNotifier create() => AssistantPresetsNotifier();
}

String _$assistantPresetsNotifierHash() =>
    r'73335c7b8767517c0dc3673dfa8fb8beb4efd3d4';

/// Sugerencias del asistente para el perfil activo.
///
/// **Si observa el perfil**: la v10 exige que el asistente responda sobre el
/// contribuyente activo, no sobre la persona.

abstract class _$AssistantPresetsNotifier
    extends $AsyncNotifier<List<AssistantPreset>> {
  FutureOr<List<AssistantPreset>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<List<AssistantPreset>>, List<AssistantPreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<List<AssistantPreset>>,
                List<AssistantPreset>
              >,
              AsyncValue<List<AssistantPreset>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
