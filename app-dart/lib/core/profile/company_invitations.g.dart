// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'company_invitations.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Las invitaciones que las empresas le hicieron a la persona.
///
/// Reales desde el 2026-11-18: las pendientes de
/// `relationship-requests/me?status=PENDING` con `origin: "COMPANY"` (vienen
/// en la misma lista que las solicitudes de la persona). Se cargan solo para
/// una persona natural en su propia sesion y fuera de `USE_FAKE_AUTH`; se
/// vuelven a pedir al cambiar la identidad o las empresas de la sesion, y con
/// [refresh]. Se borran al cerrar la sesion.
///
/// Una aceptada se queda en la lista como [CompanyInvitationStatus.accepted]
/// hasta cerrar la sesion: Mis empresas la muestra como empresa mientras la
/// sesion no la traiga (ver [accept]). Una rechazada sale.

@ProviderFor(CompanyInvitationsNotifier)
final companyInvitationsProvider = CompanyInvitationsNotifierProvider._();

/// Las invitaciones que las empresas le hicieron a la persona.
///
/// Reales desde el 2026-11-18: las pendientes de
/// `relationship-requests/me?status=PENDING` con `origin: "COMPANY"` (vienen
/// en la misma lista que las solicitudes de la persona). Se cargan solo para
/// una persona natural en su propia sesion y fuera de `USE_FAKE_AUTH`; se
/// vuelven a pedir al cambiar la identidad o las empresas de la sesion, y con
/// [refresh]. Se borran al cerrar la sesion.
///
/// Una aceptada se queda en la lista como [CompanyInvitationStatus.accepted]
/// hasta cerrar la sesion: Mis empresas la muestra como empresa mientras la
/// sesion no la traiga (ver [accept]). Una rechazada sale.
final class CompanyInvitationsNotifierProvider
    extends
        $NotifierProvider<CompanyInvitationsNotifier, List<CompanyInvitation>> {
  /// Las invitaciones que las empresas le hicieron a la persona.
  ///
  /// Reales desde el 2026-11-18: las pendientes de
  /// `relationship-requests/me?status=PENDING` con `origin: "COMPANY"` (vienen
  /// en la misma lista que las solicitudes de la persona). Se cargan solo para
  /// una persona natural en su propia sesion y fuera de `USE_FAKE_AUTH`; se
  /// vuelven a pedir al cambiar la identidad o las empresas de la sesion, y con
  /// [refresh]. Se borran al cerrar la sesion.
  ///
  /// Una aceptada se queda en la lista como [CompanyInvitationStatus.accepted]
  /// hasta cerrar la sesion: Mis empresas la muestra como empresa mientras la
  /// sesion no la traiga (ver [accept]). Una rechazada sale.
  CompanyInvitationsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'companyInvitationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$companyInvitationsNotifierHash();

  @$internal
  @override
  CompanyInvitationsNotifier create() => CompanyInvitationsNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<CompanyInvitation> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<CompanyInvitation>>(value),
    );
  }
}

String _$companyInvitationsNotifierHash() =>
    r'578f7083c7f6d74e3d5eb8355440a4422a23c0a8';

/// Las invitaciones que las empresas le hicieron a la persona.
///
/// Reales desde el 2026-11-18: las pendientes de
/// `relationship-requests/me?status=PENDING` con `origin: "COMPANY"` (vienen
/// en la misma lista que las solicitudes de la persona). Se cargan solo para
/// una persona natural en su propia sesion y fuera de `USE_FAKE_AUTH`; se
/// vuelven a pedir al cambiar la identidad o las empresas de la sesion, y con
/// [refresh]. Se borran al cerrar la sesion.
///
/// Una aceptada se queda en la lista como [CompanyInvitationStatus.accepted]
/// hasta cerrar la sesion: Mis empresas la muestra como empresa mientras la
/// sesion no la traiga (ver [accept]). Una rechazada sale.

abstract class _$CompanyInvitationsNotifier
    extends $Notifier<List<CompanyInvitation>> {
  List<CompanyInvitation> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<List<CompanyInvitation>, List<CompanyInvitation>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<CompanyInvitation>, List<CompanyInvitation>>,
              List<CompanyInvitation>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
