import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/notifications/notification_target.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/router/account_statement_routes.dart';
import 'package:seniat/core/router/company_workspace_routes.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/notifications_routes.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/core/router/routes.dart';

void main() {
  const person = PersonalProfile();
  const company = CompanyProfileSelection('J-12345678-9');

  String? route(NotificationTarget target, ActiveProfile profile) =>
      NotificationsRoutes.targetRoute(target, profile);

  test('los avisos de dev llevan a su pantalla', () {
    // Lo que dispara hoy Kafka en dev (docs/notificaciones-mobile.md).
    expect(
      route(NotificationTarget.companyAccessRequests, company),
      CompanyWorkspaceRoutes.peopleRequests,
    );
    expect(
      route(NotificationTarget.myCompanies, person),
      ProfileRoutes.companies,
    );
  });

  test('un aviso de seguridad abre Dispositivos y sesiones', () {
    // La pantalla intermedia «Seguridad y privacidad» ya no existe
    // (QA 2026-12-02).
    expect(route(NotificationTarget.security, person), ProfileRoutes.sessions);
    expect(
      route(NotificationTarget.security, company),
      ProfileRoutes.sessions,
    );
  });

  // docs/app-notifications-mobile.md (tax-payer, 2026-11-26).
  test('invitación aceptada o rechazada, en la empresa, abre Personas', () {
    expect(
      route(NotificationTarget.myCompanies, company),
      CompanyWorkspaceRoutes.people,
    );
  });

  test('invitación recibida, cancelada o solicitud rechazada abre '
      'Empresas en Solicitudes', () {
    expect(
      route(NotificationTarget.companyInvitations, person),
      ProfileRoutes.companyRequests,
    );
    expect(
      route(NotificationTarget.companyInvitations, company),
      CompanyWorkspaceRoutes.people,
    );
  });

  test(
    'domicilio fiscal actualizado abre el domicilio en los dos perfiles',
    () {
      expect(
        NotificationTarget.fromCode('TAX_ADDRESS'),
        NotificationTarget.taxAddress,
      );
      expect(
        route(NotificationTarget.taxAddress, person),
        ProfileRoutes.address,
      );
      expect(
        route(NotificationTarget.taxAddress, company),
        ProfileRoutes.address,
      );
    },
  );

  test('lo de empresa no tiene pantalla con el perfil de persona', () {
    for (final target in [
      NotificationTarget.companyAccessRequests,
      NotificationTarget.companyUsers,
      NotificationTarget.companyPeople,
      NotificationTarget.companyPayments,
      NotificationTarget.audits,
      NotificationTarget.expedient,
    ]) {
      expect(route(target, person), isNull, reason: target.code);
      expect(route(target, company), isNotNull, reason: target.code);
    }
  });

  test('las firmas pendientes no llevan a ninguna pantalla (INI-39)', () {
    expect(route(NotificationTarget.pendingSignatures, person), isNull);
    expect(route(NotificationTarget.pendingSignatures, company), isNull);
  });

  test('pagos lleva al Estado de cuenta de los dos perfiles', () {
    expect(
      route(NotificationTarget.payments, person),
      AccountStatementRoutes.screen,
    );
    expect(
      route(NotificationTarget.payments, company),
      AccountStatementRoutes.screen,
    );
    expect(route(NotificationTarget.companyPayments, person), isNull);
    expect(
      route(NotificationTarget.companyPayments, company),
      AccountStatementRoutes.screen,
    );
  });

  test('una obligación sin id abre la Cartelera', () {
    expect(
      route(NotificationTarget.obligationDetail, person),
      Routes.homePortfolio,
    );
  });

  test('el aviso de dispositivo nuevo abre Dispositivos y sesiones', () {
    expect(
      NotificationTarget.fromCode('ACTIVE_SESSIONS'),
      NotificationTarget.activeSessions,
    );
    expect(
      route(NotificationTarget.activeSessions, person),
      ProfileRoutes.sessions,
    );
    // Con el token de una empresa las sesiones son las de la persona.
    expect(
      route(NotificationTarget.activeSessions, company),
      ProfileRoutes.sessions,
    );
  });

  test('el propio aviso no lleva a ningún lado', () {
    expect(route(NotificationTarget.notificationDetail, company), isNull);
    expect(route(NotificationTarget.notificationDetail, person), isNull);
  });

  test('fromCode ignora un código que no conoce', () {
    expect(
      NotificationTarget.fromCode('COMPANY_ACCESS_REQUESTS'),
      NotificationTarget.companyAccessRequests,
    );
    expect(NotificationTarget.fromCode('PANTALLA_NUEVA'), isNull);
    // Las consultas publicas se borraron: su aviso queda sin destino.
    expect(NotificationTarget.fromCode('CONSULTATION_DETAIL'), isNull);
    expect(NotificationTarget.fromCode(null), isNull);
  });

  // core-facturador, 2026-12-16.
  test('una factura recibida abre Recibidas y una retención, Emitidas', () {
    final received = NotificationTarget.fromCode('RECEIVED_INVOICES')!;
    final withheld = NotificationTarget.fromCode('RECEIVED_WITHHOLDINGS')!;

    for (final profile in [person, company]) {
      expect(
        NotificationsRoutes.targetRoute(
          received,
          profile,
          invoicingEnabled: true,
        ),
        '/facturas?pestana=recibidas',
      );
      expect(
        NotificationsRoutes.targetRoute(
          withheld,
          profile,
          invoicingEnabled: true,
        ),
        InvoicingRoutes.home,
      );
    }
  });

  test('sin facturación, sus avisos no llevan a ninguna pantalla', () {
    for (final target in [
      NotificationTarget.receivedInvoices,
      NotificationTarget.receivedWithholdings,
    ]) {
      expect(
        NotificationsRoutes.targetRoute(
          target,
          person,
          // El valor por defecto depende de FACTURACION al compilar.
          // ignore: avoid_redundant_argument_values
          invoicingEnabled: false,
        ),
        isNull,
      );
    }
  });
}
