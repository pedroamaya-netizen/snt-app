/// Pantalla a la que lleva un aviso: el `target` del contrato de
/// `notifications-service`.
///
/// El vocabulario lo acordo backend y **puede crecer sin aviso**: un codigo que
/// la app no conoce da `null` en [NotificationTarget.fromCode] y el aviso se
/// muestra igual, sin «Ir a la pantalla». Que un codigo conocido tenga ruta lo
/// decide el router, segun el perfil y lo que la app ofrece hoy.
enum NotificationTarget {
  /// Seguridad de la cuenta.
  security('SECURITY'),

  /// Dispositivos y sesiones: el aviso de inicio de sesion desde un
  /// dispositivo nuevo (auth-service, 2026-11-26).
  activeSessions('ACTIVE_SESSIONS'),

  /// Documentos.
  documents('DOCUMENTS'),

  /// Mi RIF.
  rif('RIF'),

  /// Invitaciones y solicitudes de la persona con una empresa: la recibio, se
  /// la cancelaron o le rechazaron la solicitud de acceso (tax-payer,
  /// `docs/app-notifications-mobile.md`).
  companyInvitations('COMPANY_INVITATIONS'),

  /// Usuarios de la empresa.
  companyUsers('COMPANY_USERS'),

  /// Solicitudes de acceso a la empresa.
  companyAccessRequests('COMPANY_ACCESS_REQUESTS'),

  /// Personas de la empresa.
  companyPeople('COMPANY_PEOPLE'),

  /// Mis empresas. En la bandeja de una empresa llega con una invitacion
  /// aceptada o rechazada.
  myCompanies('MY_COMPANIES'),

  /// Domicilio fiscal: se actualizo el de la persona o el de la empresa.
  taxAddress('TAX_ADDRESS'),

  /// Detalle de una obligacion. El contrato no dice cual.
  obligationDetail('OBLIGATION_DETAIL'),

  /// Cartelera fiscal.
  billboard('BILLBOARD'),

  /// Actividad y auditoria.
  audits('AUDITS'),

  /// Expediente.
  expedient('EXPEDIENT'),

  /// Ayuda.
  help('HELP'),

  /// Estado de cuenta de la empresa (antes «Pagos de la empresa»).
  companyPayments('COMPANY_PAYMENTS'),

  /// Estado de cuenta (antes «Pagos»).
  payments('PAYMENTS'),

  /// Firmas pendientes.
  pendingSignatures('PENDING_SIGNATURES'),

  /// Facturas y notas recibidas (core-facturador, 2026-12-16). El contrato no
  /// dice cual documento.
  receivedInvoices('RECEIVED_INVOICES'),

  /// Comprobante de retencion de IVA recibido (core-facturador, 2026-12-16).
  receivedWithholdings('RECEIVED_WITHHOLDINGS'),

  /// Detalle de la propia notificacion.
  notificationDetail('NOTIFICATION_DETAIL');

  const NotificationTarget(this.code);

  /// Codigo del backend.
  final String code;

  /// El destino de [code], o `null` si no hay o la app no lo conoce.
  static NotificationTarget? fromCode(String? code) {
    if (code == null) return null;
    for (final target in values) {
      if (target.code == code) return target;
    }
    return null;
  }
}
