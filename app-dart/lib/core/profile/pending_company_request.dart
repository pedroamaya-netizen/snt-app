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
import 'package:seniat/core/relationships/relationship_format.dart';
import 'package:seniat/core/relationships/relationships_providers.dart';
import 'package:seniat/core/relationships/relationships_source.dart';
import 'package:seniat/core/session/session_controller.dart';

part 'pending_company_request.g.dart';

/// Solicitud de acceso a una empresa que espera la aprobacion.
///
/// Con la razon social desde SeniatApp 2: quien solicita ya inicio sesion y
/// entro con el usuario de la empresa.
@immutable
class PendingCompanyRequest {
  /// Crea la solicitud.
  const PendingCompanyRequest({
    required this.rif,
    required this.document,
    required this.role,
    this.legalName,
    this.requestId,
  });

  /// Razon social, o `null` si no se conoce.
  final String? legalName;

  /// RIF formateado de la empresa.
  final String rif;

  /// Cedula de quien solicita (`V-12345678`).
  final String document;

  /// Rol pedido.
  final String role;

  /// Id de la solicitud en el backend, o `null` si se registro en el alta y
  /// todavia no se cargo de `relationship-requests/me`. Sin el no se puede
  /// cancelar.
  final int? requestId;

  /// Si la persona puede cancelarla desde la app.
  bool get canCancel => requestId != null;

  /// Como se nombra la empresa: su razon social, o su RIF si no se conoce.
  String get companyLabel => legalName ?? 'RIF $rif';

  @override
  bool operator ==(Object other) =>
      other is PendingCompanyRequest &&
      other.rif == rif &&
      other.legalName == legalName &&
      other.document == document &&
      other.role == role &&
      other.requestId == requestId;

  @override
  int get hashCode => Object.hash(rif, legalName, document, role, requestId);
}

/// Las solicitudes de acceso pendientes de la persona, la mas reciente
/// primero. Una por empresa.
///
/// Se guardan en memoria al enviarlas (`record`) y, para una persona natural
/// con su propia sesion, se cargan del backend (`relationship-requests/me`)
/// para que sobrevivan a cerrar la app. Una carga que responde manda, tambien
/// vacia: las aprobaron o las rechazaron y los avisos se van. Sobreviven a los
/// cambios de perfil y de identidad que no cargan (la sesion de una empresa,
/// o `USE_FAKE_AUTH`); se borran al cerrar la sesion o con `clear`.
@Riverpod(keepAlive: true)
class PendingCompanyRequestsNotifier extends _$PendingCompanyRequestsNotifier {
  // Numero de la ultima carga: una respuesta vieja no escribe.
  int _generation = 0;

  @override
  List<PendingCompanyRequest> build() {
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

  // Solo la persona natural en su propia sesion: con la sesion cambiada a
  // una empresa las solicitudes no le tocan a esa cuenta.
  bool get _canLoad {
    final identity = ref.read(sessionTaxpayerProvider);
    return !AppConfig.useFakeAuth &&
        identity != null &&
        !identity.isLegalEntity &&
        !ref.read(sessionLinksProvider).isSwitched;
  }

  Future<void> _load() async {
    final generation = ++_generation;
    if (!_canLoad) return;
    final result = await ref.read(relationshipsSourceProvider).myRequests([
      RelationshipStatus.pending,
    ]);
    // Descartado, superada por otra carga o la sesion ya es otra: no escribe.
    if (!ref.mounted || generation != _generation || !_canLoad) return;
    // Un Error deja todo como esta. Una respuesta manda, tambien vacia: las
    // aprobaron o las rechazaron y los avisos se van.
    if (result is! Success<List<RelationshipRequestDto>>) return;
    final before = state;
    final requests = <PendingCompanyRequest>[];
    for (final request in result.value) {
      // Las invitaciones de las empresas vienen en la misma lista: no son
      // solicitudes de la persona ni se cancelan desde aqui.
      if (request.isInvitation) continue;
      final rif = formatRif(request.company.rif ?? '');
      // Una por empresa: el backend no deberia mandar dos, y si las manda
      // gana la primera, que es la que la app venia mostrando.
      if (requests.any((r) => rawRif(r.rif) == rawRif(rif))) continue;
      requests.add(
        PendingCompanyRequest(
          rif: rif,
          legalName: request.company.name,
          document: personDocumentOfRif(request.solicitant.rif) ?? '',
          role: companyRoleLabel([request.role.description]),
          requestId: request.requestId,
        ),
      );
    }
    state = requests;
    final gone = [
      for (final request in before)
        if (!requests.any((r) => rawRif(r.rif) == rawRif(request.rif))) request,
    ];
    if (gone.isNotEmpty) unawaited(_renewIfApproved(gone));
  }

  /// Si alguna de las solicitudes [gone], que dejaron de estar pendientes,
  /// quedo aprobada y su empresa todavia no esta en la sesion, relee
  /// `auth/me` (`sessionLinksReloadProvider`): sin esto la aprobada no
  /// apareceria en Mis empresas ni en el selector. Aprobada es tener la
  /// relacion autorizada (`relationships/me`); una rechazada o cancelada no
  /// relee. Un fallo no hace nada: la empresa llega con la proxima lectura.
  Future<void> _renewIfApproved(List<PendingCompanyRequest> gone) async {
    final companies = ref.read(sessionLinksProvider).companies;
    final missing = [
      for (final request in gone)
        if (!companies.any((c) => c.rif == rawRif(request.rif)))
          rawRif(request.rif),
    ];
    if (missing.isEmpty) return;
    final relations = await ref
        .read(relationshipsSourceProvider)
        .myRelationships();
    if (!ref.mounted || !_canLoad) return;
    if (relations is! Success<List<RelationshipDto>>) return;
    final approved = relations.value.any(
      (relation) =>
          relation.authorized &&
          missing.contains(rawRif(relation.counterpart.rif ?? '')),
    );
    if (approved) await ref.read(sessionLinksReloadProvider)();
  }

  /// Vuelve a pedir las solicitudes. Lo llaman Mis empresas y el selector
  /// de perfiles al abrirse: este almacen vive toda la sesion, y sin esto una
  /// solicitud aprobada mientras tanto no se notaria (ver
  /// [_renewIfApproved]).
  Future<void> refresh() => _load();

  /// Guarda la solicitud recien enviada, primera de la lista. Reemplaza la
  /// que hubiera de esa misma empresa.
  ///
  /// Una carga que ya estaba en curso no la pisa: su respuesta es de antes.
  void record(PendingCompanyRequest request) {
    _generation++;
    state = [
      request,
      for (final other in state)
        if (rawRif(other.rif) != rawRif(request.rif)) other,
    ];
  }

  /// Cancela [request] (`relationship-requests/me/{id}/cancel`).
  ///
  /// Cancelada, sale de la lista enseguida. Despues de cualquier respuesta
  /// del servidor se vuelve a pedir la lista: una que ya no estaba pendiente
  /// pudo haber sido aprobada, y entonces la empresa aparece en Mis empresas.
  /// Un fallo de red o del servidor no cambia la lista.
  Future<Result<CancelRequestOutcome>> cancel(
    PendingCompanyRequest request,
  ) async {
    final id = request.requestId;
    if (id == null) return const Error(UnknownFailure(message: _noIdMessage));
    final result = await ref
        .read(relationshipsSourceProvider)
        .cancelMyRequest(
          id,
        );
    if (!ref.mounted) return result;
    if (result case Success(value: RequestCancelled())) clearFor(request.rif);
    if (result is Success) unawaited(_load());
    return result;
  }

  static const _noIdMessage =
      'Esta solicitud todavía no se puede cancelar. Intenta de nuevo en un '
      'momento.';

  /// Olvida todas las solicitudes.
  void clear() {
    _generation++;
    state = const [];
  }

  /// Olvida solo la solicitud de la empresa [companyRif]: rechazaron esa, y
  /// las demas siguen esperando.
  void clearFor(String companyRif) {
    if (!state.any((r) => rawRif(r.rif) == rawRif(companyRif))) return;
    _generation++;
    state = [
      for (final request in state)
        if (rawRif(request.rif) != rawRif(companyRif)) request,
    ];
  }
}
