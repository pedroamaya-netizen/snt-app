// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_change_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cambio de correo o de un telefono en dos pasos: el dato nuevo y el
/// codigo que llega a ese dato.
///
/// `keepAlive` porque vive entre dos rutas: [start] lo reinicia al entrar, y
/// se vacia solo al cerrar la sesion o cambiar de identidad, para que la
/// proxima cuenta no vea el intento ni el error de esta.
///
/// El `UNCHANGED` del telefono significa "ya es el destino de los SMS", que
/// no siempre es el principal que se muestra. Si coincide con el principal,
/// no hay nada que hacer; si no, se guarda sin codigo, que el backend acepta
/// para ese caso (spec 2026-11-11).

@ProviderFor(ContactChangeFlow)
final contactChangeFlowProvider = ContactChangeFlowProvider._();

/// Cambio de correo o de un telefono en dos pasos: el dato nuevo y el
/// codigo que llega a ese dato.
///
/// `keepAlive` porque vive entre dos rutas: [start] lo reinicia al entrar, y
/// se vacia solo al cerrar la sesion o cambiar de identidad, para que la
/// proxima cuenta no vea el intento ni el error de esta.
///
/// El `UNCHANGED` del telefono significa "ya es el destino de los SMS", que
/// no siempre es el principal que se muestra. Si coincide con el principal,
/// no hay nada que hacer; si no, se guarda sin codigo, que el backend acepta
/// para ese caso (spec 2026-11-11).
final class ContactChangeFlowProvider
    extends $NotifierProvider<ContactChangeFlow, ContactChangeState> {
  /// Cambio de correo o de un telefono en dos pasos: el dato nuevo y el
  /// codigo que llega a ese dato.
  ///
  /// `keepAlive` porque vive entre dos rutas: [start] lo reinicia al entrar, y
  /// se vacia solo al cerrar la sesion o cambiar de identidad, para que la
  /// proxima cuenta no vea el intento ni el error de esta.
  ///
  /// El `UNCHANGED` del telefono significa "ya es el destino de los SMS", que
  /// no siempre es el principal que se muestra. Si coincide con el principal,
  /// no hay nada que hacer; si no, se guarda sin codigo, que el backend acepta
  /// para ese caso (spec 2026-11-11).
  ContactChangeFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'contactChangeFlowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$contactChangeFlowHash();

  @$internal
  @override
  ContactChangeFlow create() => ContactChangeFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ContactChangeState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ContactChangeState>(value),
    );
  }
}

String _$contactChangeFlowHash() => r'd27694e89435e54ad6161d063709a70c0d80288e';

/// Cambio de correo o de un telefono en dos pasos: el dato nuevo y el
/// codigo que llega a ese dato.
///
/// `keepAlive` porque vive entre dos rutas: [start] lo reinicia al entrar, y
/// se vacia solo al cerrar la sesion o cambiar de identidad, para que la
/// proxima cuenta no vea el intento ni el error de esta.
///
/// El `UNCHANGED` del telefono significa "ya es el destino de los SMS", que
/// no siempre es el principal que se muestra. Si coincide con el principal,
/// no hay nada que hacer; si no, se guarda sin codigo, que el backend acepta
/// para ese caso (spec 2026-11-11).

abstract class _$ContactChangeFlow extends $Notifier<ContactChangeState> {
  ContactChangeState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<ContactChangeState, ContactChangeState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ContactChangeState, ContactChangeState>,
              ContactChangeState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
