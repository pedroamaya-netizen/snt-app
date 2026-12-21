// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'environment_check.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Quien muestra las hojas. Sin override lanza: solo se lee cuando hace falta
/// una hoja.

@ProviderFor(environmentPrompter)
final environmentPrompterProvider = EnvironmentPrompterProvider._();

/// Quien muestra las hojas. Sin override lanza: solo se lee cuando hace falta
/// una hoja.

final class EnvironmentPrompterProvider
    extends
        $FunctionalProvider<
          EnvironmentPrompter,
          EnvironmentPrompter,
          EnvironmentPrompter
        >
    with $Provider<EnvironmentPrompter> {
  /// Quien muestra las hojas. Sin override lanza: solo se lee cuando hace falta
  /// una hoja.
  EnvironmentPrompterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'environmentPrompterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$environmentPrompterHash();

  @$internal
  @override
  $ProviderElement<EnvironmentPrompter> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  EnvironmentPrompter create(Ref ref) {
    return environmentPrompter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EnvironmentPrompter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EnvironmentPrompter>(value),
    );
  }
}

String _$environmentPrompterHash() =>
    r'3b6877c96b210566fcd9f79020804dd30c29712b';

/// `true` en el flavor prod, donde el emulador bloquea.

@ProviderFor(isProdBuild)
final isProdBuildProvider = IsProdBuildProvider._();

/// `true` en el flavor prod, donde el emulador bloquea.

final class IsProdBuildProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// `true` en el flavor prod, donde el emulador bloquea.
  IsProdBuildProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isProdBuildProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isProdBuildHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isProdBuild(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isProdBuildHash() => r'3c1a5e1fe09ff85c4ea36f5ff53e0419d5af020a';

/// Veredicto del entorno de ejecucion, pegajoso: un bloqueo no baja.
///
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.

@ProviderFor(EnvironmentCheck)
final environmentCheckProvider = EnvironmentCheckProvider._();

/// Veredicto del entorno de ejecucion, pegajoso: un bloqueo no baja.
///
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
final class EnvironmentCheckProvider
    extends $NotifierProvider<EnvironmentCheck, EnvironmentStatus> {
  /// Veredicto del entorno de ejecucion, pegajoso: un bloqueo no baja.
  ///
  /// Es sincrono, asi que el reintento automatico de Riverpod no aplica.
  EnvironmentCheckProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'environmentCheckProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$environmentCheckHash();

  @$internal
  @override
  EnvironmentCheck create() => EnvironmentCheck();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EnvironmentStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EnvironmentStatus>(value),
    );
  }
}

String _$environmentCheckHash() => r'3402eab5159b75d5fa5342496dfb8ffa20c44b43';

/// Veredicto del entorno de ejecucion, pegajoso: un bloqueo no baja.
///
/// Es sincrono, asi que el reintento automatico de Riverpod no aplica.

abstract class _$EnvironmentCheck extends $Notifier<EnvironmentStatus> {
  EnvironmentStatus build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<EnvironmentStatus, EnvironmentStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<EnvironmentStatus, EnvironmentStatus>,
              EnvironmentStatus,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
