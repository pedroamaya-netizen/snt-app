import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/notifications/notification_target.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/router/account_statement_routes.dart';
import 'package:seniat/core/router/company_workspace_routes.dart';
import 'package:seniat/core/router/credentials_routes.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_center_screen.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_preferences_screen.dart';

/// Rutas del Centro de notificaciones.
abstract final class NotificationsRoutes {
  /// Centro de notificaciones.
  static const center = '/notificaciones';

  /// Preferencias de aviso.
  static const preferences = '/notificaciones/preferencias';

  /// Parametro con el aviso que el Centro abre en su hoja.
  static const noticeParam = 'aviso';

  /// URL del Centro con la hoja del aviso [id] abierta.
  static String detailPath(String id) =>
      Uri(path: center, queryParameters: {noticeParam: id}).toString();

  /// Ruta del `target` de un aviso con el perfil [profile], o `null` si la
  /// app no tiene esa pantalla para ese perfil.
  ///
  /// Enumerados uno por uno y sin `default`: un destino nuevo rompe la
  /// compilacion hasta que alguien decida a donde va. Quedan sin ruta, a
  /// proposito:
  /// - las invitaciones (backend no las tiene; el boton esta apagado);
  /// - las firmas pendientes: firmar esta apagado (DECISIONES §1);
  /// - el detalle del propio aviso, que es la hoja que ya esta abierta;
  /// - lo de empresa con el perfil de persona, y el expediente de la persona
  ///   («Mi expediente» no esta disponible).
  ///
  /// `OBLIGATION_DETAIL` no dice cual obligacion: abre la Cartelera, donde
  /// estan todas. `RECEIVED_INVOICES` tampoco dice cual documento: abre
  /// Facturas en Recibidas. `RECEIVED_WITHHOLDINGS` abre Emitidas, porque el
  /// proveedor ve el comprobante desde la factura que emitio. Sin facturacion
  /// ([invoicingEnabled]) esas rutas no existen.
  static String? targetRoute(
    NotificationTarget target,
    ActiveProfile profile, {
    bool invoicingEnabled = AppConfig.invoicingEnabled,
  }) {
    final company = profile is CompanyProfileSelection;
    return switch (target) {
      // Un aviso de seguridad (acceso nuevo, actividad inusual) se revisa
      // donde estan las sesiones abiertas.
      NotificationTarget.security => ProfileRoutes.sessions,
      // Las sesiones son de la persona tambien con el token de una empresa.
      NotificationTarget.activeSessions => ProfileRoutes.sessions,
      NotificationTarget.rif => CredentialsRoutes.taxId,
      // En la bandeja de la empresa llega con una invitacion aceptada o
      // rechazada: la persona esta en Personas y accesos, no en una lista de
      // empresas (decision de Ezequiel, 2026-11-26).
      NotificationTarget.myCompanies =>
        company ? CompanyWorkspaceRoutes.people : ProfileRoutes.companies,
      // Invitacion recibida o cancelada, o solicitud rechazada: Empresas en
      // Solicitudes, donde estan las dos listas. En la empresa, sus
      // invitaciones estan en Personas y accesos.
      NotificationTarget.companyInvitations =>
        company ? CompanyWorkspaceRoutes.people : ProfileRoutes.companyRequests,
      // El domicilio de quien tiene la sesion: la persona o la empresa.
      NotificationTarget.taxAddress => ProfileRoutes.address,
      NotificationTarget.help => Routes.help,
      NotificationTarget.documents ||
      NotificationTarget.billboard ||
      NotificationTarget.obligationDetail => Routes.homePortfolio,
      NotificationTarget.payments => AccountStatementRoutes.screen,
      NotificationTarget.companyPayments =>
        company ? AccountStatementRoutes.screen : null,
      NotificationTarget.companyUsers || NotificationTarget.companyPeople =>
        company ? CompanyWorkspaceRoutes.people : null,
      NotificationTarget.companyAccessRequests =>
        company ? CompanyWorkspaceRoutes.peopleRequests : null,
      NotificationTarget.audits =>
        company ? CompanyWorkspaceRoutes.activity : null,
      NotificationTarget.expedient =>
        company ? CompanyWorkspaceRoutes.corporateFile : null,
      NotificationTarget.receivedInvoices =>
        invoicingEnabled ? InvoicingRoutes.receivedPath : null,
      NotificationTarget.receivedWithholdings =>
        invoicingEnabled ? InvoicingRoutes.home : null,
      // Firmar esta apagado (DECLARAR, DECISIONES §1; INI-39): el aviso se
      // lee, pero no lleva a ninguna pantalla.
      NotificationTarget.pendingSignatures ||
      NotificationTarget.notificationDetail => null,
    };
  }

  /// Construye las rutas.
  ///
  /// [profile] da el perfil activo al momento de tocar el aviso, y [open]
  /// abre una ruta con el verbo que le toca (`go` dentro del shell, `push`
  /// fuera), como el resto de los menus.
  static List<RouteBase> build({
    required ActiveProfile Function() profile,
    required void Function(BuildContext context, String route) open,
  }) => [
    GoRoute(
      path: center,
      builder: (context, state) => NotificationCenterScreen(
        onBack: context.canPop() ? context.pop : null,
        initialNotificationId: state.uri.queryParameters[noticeParam],
        canOpenTarget: (target) => targetRoute(target, profile()) != null,
        onTarget: (target) {
          if (targetRoute(target, profile()) case final route?) {
            open(context, route);
          }
        },
      ),
    ),
    GoRoute(
      path: preferences,
      builder: (context, state) => NotificationPreferencesScreen(
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
  ];
}
