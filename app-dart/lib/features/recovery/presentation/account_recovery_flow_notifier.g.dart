// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_recovery_flow_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// "Recuperar mis datos" en curso.
///
/// **Es `keepAlive`**: las pantallas se apilan y cada una lee lo que guardo la
/// anterior. Se limpia con [start] al entrar y con [reset] al salir.
///
/// Los pasos devuelven `null` si salieron bien o el mensaje para mostrar.
///
/// **La reactivacion y la recuperacion son reales** salvo con
/// `USE_FAKE_AUTH`: la primera contra `/api/onboarding/process` y la segunda
/// contra `/api/recovery`, con el mismo repositorio (ver [usesProcess]). El
/// modo empresa sigue simulado en [AccountRecoveryRepository].

@ProviderFor(AccountRecoveryFlow)
final accountRecoveryFlowProvider = AccountRecoveryFlowProvider._();

/// "Recuperar mis datos" en curso.
///
/// **Es `keepAlive`**: las pantallas se apilan y cada una lee lo que guardo la
/// anterior. Se limpia con [start] al entrar y con [reset] al salir.
///
/// Los pasos devuelven `null` si salieron bien o el mensaje para mostrar.
///
/// **La reactivacion y la recuperacion son reales** salvo con
/// `USE_FAKE_AUTH`: la primera contra `/api/onboarding/process` y la segunda
/// contra `/api/recovery`, con el mismo repositorio (ver [usesProcess]). El
/// modo empresa sigue simulado en [AccountRecoveryRepository].
final class AccountRecoveryFlowProvider
    extends $NotifierProvider<AccountRecoveryFlow, AccountRecoveryState> {
  /// "Recuperar mis datos" en curso.
  ///
  /// **Es `keepAlive`**: las pantallas se apilan y cada una lee lo que guardo la
  /// anterior. Se limpia con [start] al entrar y con [reset] al salir.
  ///
  /// Los pasos devuelven `null` si salieron bien o el mensaje para mostrar.
  ///
  /// **La reactivacion y la recuperacion son reales** salvo con
  /// `USE_FAKE_AUTH`: la primera contra `/api/onboarding/process` y la segunda
  /// contra `/api/recovery`, con el mismo repositorio (ver [usesProcess]). El
  /// modo empresa sigue simulado en [AccountRecoveryRepository].
  AccountRecoveryFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'accountRecoveryFlowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountRecoveryFlowHash();

  @$internal
  @override
  AccountRecoveryFlow create() => AccountRecoveryFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AccountRecoveryState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AccountRecoveryState>(value),
    );
  }
}

String _$accountRecoveryFlowHash() =>
    r'1278893c12929dccd16bc7bde7348d73936a6ca5';

/// "Recuperar mis datos" en curso.
///
/// **Es `keepAlive`**: las pantallas se apilan y cada una lee lo que guardo la
/// anterior. Se limpia con [start] al entrar y con [reset] al salir.
///
/// Los pasos devuelven `null` si salieron bien o el mensaje para mostrar.
///
/// **La reactivacion y la recuperacion son reales** salvo con
/// `USE_FAKE_AUTH`: la primera contra `/api/onboarding/process` y la segunda
/// contra `/api/recovery`, con el mismo repositorio (ver [usesProcess]). El
/// modo empresa sigue simulado en [AccountRecoveryRepository].

abstract class _$AccountRecoveryFlow extends $Notifier<AccountRecoveryState> {
  AccountRecoveryState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AccountRecoveryState, AccountRecoveryState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AccountRecoveryState, AccountRecoveryState>,
              AccountRecoveryState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
