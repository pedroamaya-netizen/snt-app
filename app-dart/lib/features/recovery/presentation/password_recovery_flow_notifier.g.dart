// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'password_recovery_flow_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Olvidé mi contraseña" en curso, sobre `/api/user/password-recovery/*`.
///
/// **Es `keepAlive`**: las pantallas del flujo se apilan y cada una lee lo que
/// guardo la anterior. Se limpia con [start] al entrar y con [reset] al salir,
/// para que el permiso de cambio no quede en memoria.

@ProviderFor(PasswordRecoveryFlow)
final passwordRecoveryFlowProvider = PasswordRecoveryFlowProvider._();

/// "Olvidé mi contraseña" en curso, sobre `/api/user/password-recovery/*`.
///
/// **Es `keepAlive`**: las pantallas del flujo se apilan y cada una lee lo que
/// guardo la anterior. Se limpia con [start] al entrar y con [reset] al salir,
/// para que el permiso de cambio no quede en memoria.
final class PasswordRecoveryFlowProvider
    extends $NotifierProvider<PasswordRecoveryFlow, PasswordRecoveryFlowState> {
  /// "Olvidé mi contraseña" en curso, sobre `/api/user/password-recovery/*`.
  ///
  /// **Es `keepAlive`**: las pantallas del flujo se apilan y cada una lee lo que
  /// guardo la anterior. Se limpia con [start] al entrar y con [reset] al salir,
  /// para que el permiso de cambio no quede en memoria.
  PasswordRecoveryFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'passwordRecoveryFlowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$passwordRecoveryFlowHash();

  @$internal
  @override
  PasswordRecoveryFlow create() => PasswordRecoveryFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PasswordRecoveryFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PasswordRecoveryFlowState>(value),
    );
  }
}

String _$passwordRecoveryFlowHash() =>
    r'63e4ff51b0610840747165864ffb4f490c49c64c';

/// "Olvidé mi contraseña" en curso, sobre `/api/user/password-recovery/*`.
///
/// **Es `keepAlive`**: las pantallas del flujo se apilan y cada una lee lo que
/// guardo la anterior. Se limpia con [start] al entrar y con [reset] al salir,
/// para que el permiso de cambio no quede en memoria.

abstract class _$PasswordRecoveryFlow
    extends $Notifier<PasswordRecoveryFlowState> {
  PasswordRecoveryFlowState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<PasswordRecoveryFlowState, PasswordRecoveryFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PasswordRecoveryFlowState, PasswordRecoveryFlowState>,
              PasswordRecoveryFlowState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
