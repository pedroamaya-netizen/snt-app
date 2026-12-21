// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_company_request.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Las solicitudes de acceso pendientes de la persona, la mas reciente
/// primero. Una por empresa.
///
/// Se guardan en memoria al enviarlas (`record`) y, para una persona natural
/// con su propia sesion, se cargan del backend (`relationship-requests/me`)
/// para que sobrevivan a cerrar la app. Una carga que responde manda, tambien
/// vacia: las aprobaron o las rechazaron y los avisos se van. Sobreviven a los
/// cambios de perfil y de identidad que no cargan (la sesion de una empresa,
/// o `USE_FAKE_AUTH`); se borran al cerrar la sesion o con `clear`.

@ProviderFor(PendingCompanyRequestsNotifier)
final pendingCompanyRequestsProvider =
    PendingCompanyRequestsNotifierProvider._();

/// Las solicitudes de acceso pendientes de la persona, la mas reciente
/// primero. Una por empresa.
///
/// Se guardan en memoria al enviarlas (`record`) y, para una persona natural
/// con su propia sesion, se cargan del backend (`relationship-requests/me`)
/// para que sobrevivan a cerrar la app. Una carga que responde manda, tambien
/// vacia: las aprobaron o las rechazaron y los avisos se van. Sobreviven a los
/// cambios de perfil y de identidad que no cargan (la sesion de una empresa,
/// o `USE_FAKE_AUTH`); se borran al cerrar la sesion o con `clear`.
final class PendingCompanyRequestsNotifierProvider
    extends
        $NotifierProvider<
          PendingCompanyRequestsNotifier,
          List<PendingCompanyRequest>
        > {
  /// Las solicitudes de acceso pendientes de la persona, la mas reciente
  /// primero. Una por empresa.
  ///
  /// Se guardan en memoria al enviarlas (`record`) y, para una persona natural
  /// con su propia sesion, se cargan del backend (`relationship-requests/me`)
  /// para que sobrevivan a cerrar la app. Una carga que responde manda, tambien
  /// vacia: las aprobaron o las rechazaron y los avisos se van. Sobreviven a los
  /// cambios de perfil y de identidad que no cargan (la sesion de una empresa,
  /// o `USE_FAKE_AUTH`); se borran al cerrar la sesion o con `clear`.
  PendingCompanyRequestsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingCompanyRequestsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingCompanyRequestsNotifierHash();

  @$internal
  @override
  PendingCompanyRequestsNotifier create() => PendingCompanyRequestsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<PendingCompanyRequest> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<PendingCompanyRequest>>(value),
    );
  }
}

String _$pendingCompanyRequestsNotifierHash() =>
    r'f2920fb92ee5260b07f65fb371c7d02ca23d5733';

/// Las solicitudes de acceso pendientes de la persona, la mas reciente
/// primero. Una por empresa.
///
/// Se guardan en memoria al enviarlas (`record`) y, para una persona natural
/// con su propia sesion, se cargan del backend (`relationship-requests/me`)
/// para que sobrevivan a cerrar la app. Una carga que responde manda, tambien
/// vacia: las aprobaron o las rechazaron y los avisos se van. Sobreviven a los
/// cambios de perfil y de identidad que no cargan (la sesion de una empresa,
/// o `USE_FAKE_AUTH`); se borran al cerrar la sesion o con `clear`.

abstract class _$PendingCompanyRequestsNotifier
    extends $Notifier<List<PendingCompanyRequest>> {
  List<PendingCompanyRequest> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref
            as $Ref<List<PendingCompanyRequest>, List<PendingCompanyRequest>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                List<PendingCompanyRequest>,
                List<PendingCompanyRequest>
              >,
              List<PendingCompanyRequest>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
