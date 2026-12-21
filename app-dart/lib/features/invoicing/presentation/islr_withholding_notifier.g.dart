// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'islr_withholding_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Repositorio de la retencion de ISLR.

@ProviderFor(islrWithholdingRepository)
final islrWithholdingRepositoryProvider = IslrWithholdingRepositoryProvider._();

/// Repositorio de la retencion de ISLR.

final class IslrWithholdingRepositoryProvider
    extends
        $FunctionalProvider<
          IslrWithholdingRepository,
          IslrWithholdingRepository,
          IslrWithholdingRepository
        >
    with $Provider<IslrWithholdingRepository> {
  /// Repositorio de la retencion de ISLR.
  IslrWithholdingRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'islrWithholdingRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$islrWithholdingRepositoryHash();

  @$internal
  @override
  $ProviderElement<IslrWithholdingRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IslrWithholdingRepository create(Ref ref) {
    return islrWithholdingRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IslrWithholdingRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IslrWithholdingRepository>(value),
    );
  }
}

String _$islrWithholdingRepositoryHash() =>
    r'86c361f3c8fd5a9814521d11612cc910e7aa83b1';

/// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
/// responde, la cuenta retiene y el documento no esta marcado «no aplica».
/// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.

@ProviderFor(islrAvailable)
final islrAvailableProvider = IslrAvailableFamily._();

/// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
/// responde, la cuenta retiene y el documento no esta marcado «no aplica».
/// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.

final class IslrAvailableProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
  /// responde, la cuenta retiene y el documento no esta marcado «no aplica».
  /// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.
  IslrAvailableProvider._({
    required IslrAvailableFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'islrAvailableProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$islrAvailableHash();

  @override
  String toString() {
    return r'islrAvailableProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as String;
    return islrAvailable(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is IslrAvailableProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$islrAvailableHash() => r'1d5b302e7cc6c857aea1769c0cbf8b97ce658923';

/// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
/// responde, la cuenta retiene y el documento no esta marcado «no aplica».
/// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.

final class IslrAvailableFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  IslrAvailableFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'islrAvailableProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Si el core ofrece la retencion de ISLR sobre el documento [documentId]:
  /// responde, la cuenta retiene y el documento no esta marcado «no aplica».
  /// Un fallo cuenta como que no: es solo para mostrar u ocultar el boton.

  IslrAvailableProvider call(String documentId) =>
      IslrAvailableProvider._(argument: documentId, from: this);

  @override
  String toString() => r'islrAvailableProvider';
}

/// El calculo del core para un [concept] y un [percentage] del documento.

@ProviderFor(islrCalculation)
final islrCalculationProvider = IslrCalculationFamily._();

/// El calculo del core para un [concept] y un [percentage] del documento.

final class IslrCalculationProvider
    extends
        $FunctionalProvider<
          AsyncValue<IslrCalculation>,
          IslrCalculation,
          FutureOr<IslrCalculation>
        >
    with $FutureModifier<IslrCalculation>, $FutureProvider<IslrCalculation> {
  /// El calculo del core para un [concept] y un [percentage] del documento.
  IslrCalculationProvider._({
    required IslrCalculationFamily super.from,
    required (String, String, int) super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'islrCalculationProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$islrCalculationHash();

  @override
  String toString() {
    return r'islrCalculationProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $FutureProviderElement<IslrCalculation> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<IslrCalculation> create(Ref ref) {
    final argument = this.argument as (String, String, int);
    return islrCalculation(ref, argument.$1, argument.$2, argument.$3);
  }

  @override
  bool operator ==(Object other) {
    return other is IslrCalculationProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$islrCalculationHash() => r'b751d404e654eb87cb2c8b18e4439a72c1e88d8a';

/// El calculo del core para un [concept] y un [percentage] del documento.

final class IslrCalculationFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<IslrCalculation>,
          (String, String, int)
        > {
  IslrCalculationFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'islrCalculationProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// El calculo del core para un [concept] y un [percentage] del documento.

  IslrCalculationProvider call(
    String documentId,
    String concept,
    int percentage,
  ) => IslrCalculationProvider._(
    argument: (documentId, concept, percentage),
    from: this,
  );

  @override
  String toString() => r'islrCalculationProvider';
}

/// La retencion de ISLR de un documento recibido: lo que el core dice de
/// ella y, con [issue], la emision firmada. `null` si el core todavia no
/// publica el servicio.

@ProviderFor(IslrWithholdingNotifier)
final islrWithholdingProvider = IslrWithholdingNotifierFamily._();

/// La retencion de ISLR de un documento recibido: lo que el core dice de
/// ella y, con [issue], la emision firmada. `null` si el core todavia no
/// publica el servicio.
final class IslrWithholdingNotifierProvider
    extends
        $AsyncNotifierProvider<IslrWithholdingNotifier, IslrWithholdingState?> {
  /// La retencion de ISLR de un documento recibido: lo que el core dice de
  /// ella y, con [issue], la emision firmada. `null` si el core todavia no
  /// publica el servicio.
  IslrWithholdingNotifierProvider._({
    required IslrWithholdingNotifierFamily super.from,
    required String super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'islrWithholdingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$islrWithholdingNotifierHash();

  @override
  String toString() {
    return r'islrWithholdingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  IslrWithholdingNotifier create() => IslrWithholdingNotifier();

  @override
  bool operator ==(Object other) {
    return other is IslrWithholdingNotifierProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$islrWithholdingNotifierHash() =>
    r'020440e175d1e6a53554c0aae624d5a93fdfa7a0';

/// La retencion de ISLR de un documento recibido: lo que el core dice de
/// ella y, con [issue], la emision firmada. `null` si el core todavia no
/// publica el servicio.

final class IslrWithholdingNotifierFamily extends $Family
    with
        $ClassFamilyOverride<
          IslrWithholdingNotifier,
          AsyncValue<IslrWithholdingState?>,
          IslrWithholdingState?,
          FutureOr<IslrWithholdingState?>,
          String
        > {
  IslrWithholdingNotifierFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'islrWithholdingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// La retencion de ISLR de un documento recibido: lo que el core dice de
  /// ella y, con [issue], la emision firmada. `null` si el core todavia no
  /// publica el servicio.

  IslrWithholdingNotifierProvider call(String documentId) =>
      IslrWithholdingNotifierProvider._(argument: documentId, from: this);

  @override
  String toString() => r'islrWithholdingProvider';
}

/// La retencion de ISLR de un documento recibido: lo que el core dice de
/// ella y, con [issue], la emision firmada. `null` si el core todavia no
/// publica el servicio.

abstract class _$IslrWithholdingNotifier
    extends $AsyncNotifier<IslrWithholdingState?> {
  late final _$args = ref.$arg as String;
  String get documentId => _$args;

  FutureOr<IslrWithholdingState?> build(String documentId);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<IslrWithholdingState?>, IslrWithholdingState?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<IslrWithholdingState?>,
                IslrWithholdingState?
              >,
              AsyncValue<IslrWithholdingState?>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
