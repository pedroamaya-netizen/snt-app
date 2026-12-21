import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/features/company/presentation/screens/company_more_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_organisation_screens.dart';
import 'package:seniat/features/company/presentation/screens/company_people_screens.dart';
import 'package:seniat/features/company/presentation/screens/company_tasks_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_work_screens.dart';
import 'package:seniat/features/company/presentation/screens/link_company_screen.dart';
import 'package:seniat/features/company/presentation/screens/new_branch_screen.dart';

/// Rutas internas del espacio de empresa.
///
/// El Inicio, el Calendario y el menu Más viven en el shell; aca estan las
/// pantallas que se empujan sobre el navigator raiz.
///
/// **Ninguna lleva el RIF en la URL**, por lo mismo que las credenciales: la
/// empresa que muestran es la del perfil activo. Ponerlo como parametro
/// permitiria abrir el expediente societario de una empresa ajena escribiendo
/// la direccion, y la v10 lo prohibe explicitamente.
abstract final class CompanyWorkspaceRoutes {
  /// Mis tareas en esta empresa.
  static const tasks = '/empresa/tareas';

  /// Actividad y auditoria.
  static const activity = '/empresa/actividad';

  /// Vincular otra empresa.
  static const link = '/empresa/vincular';

  /// Usuarios autorizados.
  static const people = '/empresa/personas';

  /// Parametro de [people] que la abre en la pestaña Solicitudes.
  static const peopleViewParam = 'vista';

  /// Personas y accesos, abierta en la pestaña Solicitudes.
  static const peopleRequests = '$people?$peopleViewParam=solicitudes';

  /// Invitar usuario.
  static const invite = '/empresa/personas/invitar';

  /// Detalle de un acceso. Patron, no URL: usar [memberPath].
  static const memberPattern = '/empresa/personas/:id';

  /// URL del detalle del acceso [id].
  static String memberPath(String id) {
    final path = memberPattern.replaceFirst(':id', Uri.encodeComponent(id));
    assert(
      !path.contains(':'),
      'La ruta $path quedo con un parametro sin resolver',
    );
    return path;
  }

  /// Accionistas, representantes y beneficiarios.
  static const structure = '/empresa/estructura';

  /// Expediente societario.
  static const corporateFile = '/empresa/expediente';

  /// Establecimientos.
  static const establishments = '/empresa/establecimientos';

  /// Agregar una sucursal.
  static const newBranch = '/empresa/establecimientos/nueva-sucursal';

  /// Construye las rutas.
  ///
  /// [onDestination] lo inyecta el router porque el menu Más lleva a pantallas
  /// de otras features —Cartelera, notificaciones, asistente— y esta feature no
  /// puede conocerlas. Lo mismo las salidas de Vincular: [onLinkBack] (a
  /// Perfil), [onEnterCompany] (cambiar de perfil) y [onBackToProfiles] (el
  /// Inicio con la hoja "Cambiar de perfil"). [onActivateCompany] elige el
  /// camino de activacion de la empresa con la sesion personal abierta.
  static List<RouteBase> build({
    required void Function(BuildContext context, CompanyDestination destination)
    onDestination,
    required void Function(
      BuildContext context,
      CompanyTaskDestination destination,
    )
    onTask,
    required void Function(BuildContext context) onLinkRequests,
    required void Function(BuildContext context) onLinkBack,
    required void Function(String rif) onEnterCompany,
    required Future<void> Function(
      BuildContext context,
      WidgetRef ref,
      String rif,
    )
    onActivateCompany,
    required void Function(BuildContext context) onBackToProfiles,
  }) => [
    GoRoute(
      path: tasks,
      builder: (context, state) => CompanyTasksScreen(
        onBack: context.canPop() ? context.pop : null,
        onOpen: (destination) => onTask(context, destination),
      ),
    ),
    GoRoute(
      path: link,
      builder: (context, state) => Consumer(
        builder: (context, ref, _) => LinkCompanyScreen(
          onBack: () => onLinkBack(context),
          onRequests: () => onLinkRequests(context),
          onEnterCompany: onEnterCompany,
          onActivateCompany: (rif) => onActivateCompany(context, ref, rif),
          onBackToProfiles: () => onBackToProfiles(context),
        ),
      ),
    ),
    GoRoute(
      path: people,
      builder: (context, state) => AuthorizedUsersScreen(
        onBack: context.canPop() ? context.pop : null,
        // Invitaciones reales desde 2026-11-18 (`juridica/06-invitar-persona`).
        onInvite: () => unawaited(context.push(invite)),
        onMember: (id) => unawaited(context.push(memberPath(id))),
        showRequests:
            state.uri.queryParameters[peopleViewParam] == 'solicitudes',
      ),
    ),
    GoRoute(
      path: invite,
      builder: (context, state) =>
          InviteUserScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: memberPattern,
      builder: (context, state) => MemberDetailScreen(
        memberId: state.pathParameters['id'] ?? '',
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
    GoRoute(
      path: activity,
      builder: (context, state) =>
          CompanyActivityScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: structure,
      builder: (context, state) =>
          CompanyStructureScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: corporateFile,
      builder: (context, state) =>
          CorporateFileScreen(onBack: context.canPop() ? context.pop : null),
    ),
    GoRoute(
      path: establishments,
      builder: (context, state) => EstablishmentsScreen(
        onBack: context.canPop() ? context.pop : null,
        onAdd: () => unawaited(context.push(newBranch)),
      ),
    ),
    GoRoute(
      path: newBranch,
      builder: (context, state) => NewBranchScreen(
        onBack: context.canPop() ? context.pop : null,
        onDone: context.canPop() ? context.pop : null,
      ),
    ),
  ];
}
