/// Accesos rapidos que la pantalla puede pedir al router.
///
/// Es un enum y no el `String` del `QuickAction` para que el router no adivine
/// identificadores: si se agrega un acceso, el `switch` del router deja de
/// compilar hasta que alguien le de un destino.
enum HomeDestination {
  /// "Mi RIF" / "Ver RIF".
  taxId,

  /// "Mi Cartelera" / "Ver Cartelera".
  portfolio,

  /// Campana de avisos.
  notifications,

  /// Obligaciones urgentes o pendientes.
  obligations,

  /// Tareas de la empresa.
  tasks,

  /// Datos de la empresa (el maletin).
  companyDetails,

  /// Perfil digital personal.
  profile,

  /// Calendario de vencimientos.
  calendar,

  /// Estado de cuenta, en Transacciones (antes «Mis pagos»).
  accountStatement,

  /// Estado de cuenta, en Compromisos.
  accountStatementCommitments,

  /// Estado de cuenta, en No conciliados (solo empresa).
  accountStatementUnreconciled,

  /// Estado de la solicitud de acceso a una empresa.
  requestStatus,

  /// Personas y accesos de la empresa.
  companyPeople,

  /// Estado de cuenta de la empresa.
  companyAccountStatement,

  /// Actividad y auditoria de la empresa.
  companyActivity,

  /// Accionistas y beneficiarios.
  companyStructure,

  /// Selector de perfiles.
  profileSelector,

  /// Empresas de la persona, en su perfil.
  profileCompanies,

  /// Actualizacion del RIF.
  taxIdUpdate,

  /// Preferencias de notificaciones.
  notificationPreferences,

  /// Editar perfil (correo y telefono).
  profileEdit,

  /// Domicilio fiscal.
  profileAddress,

  /// Seguridad de la cuenta (clave y biometria).
  profileSecurity,

  /// Perfil › Autenticacion biometrica: activarla o desactivarla.
  biometricAccess,

  /// Facturacion electronica (inicio del modulo). Solo con
  /// `AppConfig.invoicingEnabled`.
  invoicing,

  /// Lector QR de la facturacion. Solo con `AppConfig.invoicingEnabled`.
  invoicingQrReader,
}
