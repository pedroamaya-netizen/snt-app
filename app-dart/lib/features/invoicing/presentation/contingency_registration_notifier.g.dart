// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contingency_registration_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cuanto dura cada etapa de la lectura. Los tests lo achican.

@ProviderFor(contingencyStageDelay)
final contingencyStageDelayProvider = ContingencyStageDelayProvider._();

/// Cuanto dura cada etapa de la lectura. Los tests lo achican.

final class ContingencyStageDelayProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// Cuanto dura cada etapa de la lectura. Los tests lo achican.
  ContingencyStageDelayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contingencyStageDelayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contingencyStageDelayHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return contingencyStageDelay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$contingencyStageDelayHash() =>
    r'd12b3aef72be7a0e4047e89b5bc147d5a1066d66';

/// El registro de una factura de papel: foto, lectura, revision y firma.
///
/// Es la maquina de estados del flujo; los campos del formulario viven en la
/// pantalla y le llegan como [ContingencyRequest]. **La foto nunca se
/// envia**: se calcula su sha256 y solo viajan `nombre`, `tamano` y `sha256`.
///
/// La firma es la version minima local del chunk B11 (biometria y luego
/// clave); el chunk A3 la reemplaza por la hoja de firma compartida.

@ProviderFor(ContingencyRegistration)
final contingencyRegistrationProvider = ContingencyRegistrationProvider._();

/// El registro de una factura de papel: foto, lectura, revision y firma.
///
/// Es la maquina de estados del flujo; los campos del formulario viven en la
/// pantalla y le llegan como [ContingencyRequest]. **La foto nunca se
/// envia**: se calcula su sha256 y solo viajan `nombre`, `tamano` y `sha256`.
///
/// La firma es la version minima local del chunk B11 (biometria y luego
/// clave); el chunk A3 la reemplaza por la hoja de firma compartida.
final class ContingencyRegistrationProvider
    extends $NotifierProvider<ContingencyRegistration, ContingencyFlowState> {
  /// El registro de una factura de papel: foto, lectura, revision y firma.
  ///
  /// Es la maquina de estados del flujo; los campos del formulario viven en la
  /// pantalla y le llegan como [ContingencyRequest]. **La foto nunca se
  /// envia**: se calcula su sha256 y solo viajan `nombre`, `tamano` y `sha256`.
  ///
  /// La firma es la version minima local del chunk B11 (biometria y luego
  /// clave); el chunk A3 la reemplaza por la hoja de firma compartida.
  ContingencyRegistrationProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'contingencyRegistrationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contingencyRegistrationHash();

  @$internal
  @override
  ContingencyRegistration create() => ContingencyRegistration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContingencyFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContingencyFlowState>(value),
    );
  }
}

String _$contingencyRegistrationHash() =>
    r'7a8e0ab59e00bc0f5769c05378c063554d8bd2bb';

/// El registro de una factura de papel: foto, lectura, revision y firma.
///
/// Es la maquina de estados del flujo; los campos del formulario viven en la
/// pantalla y le llegan como [ContingencyRequest]. **La foto nunca se
/// envia**: se calcula su sha256 y solo viajan `nombre`, `tamano` y `sha256`.
///
/// La firma es la version minima local del chunk B11 (biometria y luego
/// clave); el chunk A3 la reemplaza por la hoja de firma compartida.

abstract class _$ContingencyRegistration
    extends $Notifier<ContingencyFlowState> {
  ContingencyFlowState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ContingencyFlowState, ContingencyFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ContingencyFlowState, ContingencyFlowState>,
              ContingencyFlowState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
