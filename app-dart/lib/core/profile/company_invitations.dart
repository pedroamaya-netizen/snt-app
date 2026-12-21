import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationship_dtos.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/session_controller.dart';

part 'company_invitations.g.dart';

/// Como va una invitacion.
enum CompanyInvitationStatus {
  /// Espera la respuesta de la persona.
  pending('Pendiente', 'Pendiente de aceptación'),

  /// La persona la acepto.
  accepted('Aceptada', 'Aceptada'),

  /// La persona la rechazo.
  rejected('Rechazada', 'Rechazada por el destinatario');

  const CompanyInvitationStatus(this.label, this.detail);

  /// Como se rotula en la etiqueta de la tarjeta.
  final String label;

  /// Como lo dice el «Estado» de la hoja de la invitacion.
  final String detail;
}

/// Invitacion de una empresa a la persona de la sesion.
@immutable
class CompanyInvitation {
  /// Crea la invitacion.
  const CompanyInvitation({
    required this.legalName,
    required this.rif,
    required this.role,
    required this.date,
    this.status = CompanyInvitationStatus.pending,
    this.requestId,
    this.roleCode,
  });

  /// Razon social.
  final String legalName;

  /// RIF de la empresa, formateado (sin guiones).
  final String rif;

  /// Cargo ofrecido.
  final String role;

  /// Codigo del cargo ofrecido (`06`), si se conoce.
  final String? roleCode;

  /// `true` si solo se puede rechazar: una invitacion de 01 de antes del
  /// 26/11/2026 (`RelationshipRoles`).
  bool get onlyRejectable => roleCode == RelationshipRoles.legalRepresentative;

  /// Fecha de la invitacion, ya formateada.
  final String date;

  /// Como va.
  final CompanyInvitationStatus status;

  /// Id de la invitacion en el backend (`requestId`). Sin el no se puede
  /// responder: solo pasa con las de los tests.
  final int? requestId;

  /// `true` si espera respuesta.
  bool get isPending => status == CompanyInvitationStatus.pending;

  /// Copia con otro estado.
  CompanyInvitation withStatus(CompanyInvitationStatus value) =>
      CompanyInvitation(
        legalName: legalName,
        rif: rif,
        role: role,
        date: date,
        status: value,
        requestId: requestId,
        roleCode: roleCode,
      );

  @override
  bool operator ==(Object other) =>
      other is CompanyInvitation &&
      other.legalName == legalName &&
      other.rif == rif &&
      other.role == role &&
      other.date == date &&
      other.status == status &&
      other.requestId == requestId &&
      other.roleCode == roleCode;

  @override
  int get hashCode =>
      Object.hash(legalName, rif, role, date, status, requestId, roleCode);
}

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
@Riverpod(keepAlive: true)
class CompanyInvitationsNotifier extends _$CompanyInvitationsNotifier {
  // Numero de la ultima carga: una respuesta vieja no escribe.
  int _generation = 0;

  @override
  List<CompanyInvitation> build() {
    final session = ref.watch(sessionControllerProvider);
    void onSession() {
      if (session.status != SessionStatus.authenticated) state = const [];
    }

    session.addListener(onSession);
    ref.onDispose(() => session.removeListener(onSession));

    // `listen` y no `watch`: un cambio de identidad no reinicia el estado.
    ref
      ..listen(sessionTaxpayerProvider, (_, _) => unawaited(_load()))
      ..listen(sessionLinksProvider, (_, _) => unawaited(_load()));
    unawaited(_load());
    return const [];
  }

  /// Carga invitaciones en los tests.
  @visibleForTesting
  // El nombre lleva `debug` para que se lea como lo que es en el sitio de uso.
  // ignore: avoid_setters_without_getters, el getter es `state`.
  set debugInvitations(List<CompanyInvitation> value) {
    _generation++;
    state = value;
  }

  // Solo la persona natural en su propia sesion: con la sesion cambiada a
  // una empresa, las invitaciones no son de esa cuenta.
  bool get _canLoad {
    final identity = ref.read(sessionTaxpayerProvider);
    return !AppConfig.useFakeAuth &&
        identity != null &&
        !identity.isLegalEntity &&
        !ref.read(sessionLinksProvider).isSwitched;
  }

  /// Vuelve a pedir las invitaciones. Lo llama Mis empresas al entrar: una
  /// invitacion que llego despues de la primera carga no apareceria nunca.
  Future<void> refresh() => _load();

  Future<void> _load() async {
    final generation = ++_generation;
    if (!_canLoad) return;
    final result = await ref.read(relationshipsSourceProvider).myRequests([
      RelationshipStatus.pending,
    ]);
    if (!ref.mounted || generation != _generation || !_canLoad) return;
    // Un Error deja todo como esta.
    if (result is! Success<List<RelationshipRequestDto>>) return;
    final loaded = [
      for (final request in result.value)
        if (request.isInvitation) _invitation(request),
    ];
    state = [
      ...loaded,
      // Las aceptadas no vuelven en `PENDING`; se quedan para Mis empresas.
      for (final invitation in state)
        if (invitation.status == CompanyInvitationStatus.accepted &&
            !loaded.any((i) => i.rif == invitation.rif))
          invitation,
    ];
  }

  /// Acepta [invitation] (`relationship-requests/me/{id}/accept`): crea la
  /// relacion.
  ///
  /// Aceptada, queda como [CompanyInvitationStatus.accepted] y se relee
  /// `auth/me` para que la empresa llegue a Mis empresas y al selector
  /// (`sessionLinksReloadProvider`). Si la lectura falla, la empresa aparece
  /// en la proxima.
  /// Ya respondida o cancelada por la empresa es
  /// [InvitationNoLongerPending] y se vuelve a pedir la lista.
  Future<Result<AnswerInvitationOutcome>> accept(
    CompanyInvitation invitation,
  ) async {
    final id = invitation.requestId;
    if (id == null) return const Error(UnknownFailure(message: _noIdMessage));
    final result = await ref
        .read(relationshipsSourceProvider)
        .acceptInvitation(id);
    if (!ref.mounted) return result;
    switch (result) {
      case Success(value: InvitationAnswered()):
        _generation++;
        state = [
          for (final other in state)
            if (other.rif == invitation.rif)
              other.withStatus(CompanyInvitationStatus.accepted)
            else
              other,
        ];
        await ref.read(sessionLinksReloadProvider)();
      case Success(value: InvitationNoLongerPending()):
        await _load();
      case Error():
        break;
    }
    return result;
  }

  /// Rechaza [invitation] (`relationship-requests/me/{id}/reject`), sin
  /// motivo. Rechazada, o ya no pendiente, sale de la lista.
  Future<Result<AnswerInvitationOutcome>> reject(
    CompanyInvitation invitation,
  ) async {
    final id = invitation.requestId;
    if (id == null) return const Error(UnknownFailure(message: _noIdMessage));
    final result = await ref
        .read(relationshipsSourceProvider)
        .rejectInvitation(id);
    if (!ref.mounted) return result;
    if (result case Success(value: InvitationAnswered())) {
      _generation++;
      state = [
        for (final other in state)
          if (other.requestId != id) other,
      ];
    } else if (result case Success(value: InvitationNoLongerPending())) {
      await _load();
    }
    return result;
  }

  static const _noIdMessage =
      'No pudimos identificar la invitación. Actualiza e intenta de nuevo.';

  static CompanyInvitation _invitation(RelationshipRequestDto request) =>
      CompanyInvitation(
        legalName:
            request.company.name ??
            'RIF ${formatRif(request.company.rif ?? '')}',
        rif: formatRif(request.company.rif ?? ''),
        role: companyRoleLabel([request.role.description]),
        roleCode: request.role.code,
        date: _date(request.requestedAt),
        requestId: request.requestId,
      );

  /// `2026-11-18T10:15:02` pasa a `18/11/2026`.
  static String _date(String? iso) {
    if (iso == null || iso.length < 10) return '';
    final parts = iso.substring(0, 10).split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
}
