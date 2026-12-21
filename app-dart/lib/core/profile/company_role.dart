/// Lo que una persona puede hacer dentro de una empresa.
///
/// Es un enum y no un `String` porque el permiso decide si un boton existe o
/// deriva a "acción restringida": con texto libre, un tilde de mas en el
/// backend habilita o bloquea la funcion equivocada.
///
/// **La app no es el control de seguridad.** Estos permisos deciden que se
/// muestra, y esconder un boton es una comodidad de UX; quien valida de verdad
/// que una persona pueda firmar una declaracion es el backend. Lo dice la
/// seccion 5 de CLAUDE.md y aca importa mas que en ningun otro lado, porque es
/// la unica feature de la app cuya UI depende de permisos.
enum CompanyPermission {
  /// Preparar y presentar declaraciones.
  file,

  /// Autorizar pagos.
  pay,

  /// Firmar documentos en nombre de la empresa.
  sign,

  /// Emitir facturas.
  invoice,

  /// Consultar la Cartelera Fiscal.
  portfolio,

  /// Ver la estructura societaria.
  structure,

  /// Preparar retenciones.
  withholdings,

  /// Consultar el estado general de la empresa.
  consult,

  /// Gestionar las personas y los accesos de la empresa.
  people,
}

/// Con que rol esta operando la persona dentro de la empresa.
///
/// Los roles y sus permisos son los de la demo (`EMPRESA_ROLES`). Ya no traen
/// el nombre de una persona: con sesion real aparecian como «Administrador PJ
/// Demo» (diseno del 21/11). El rol real llega con B-01.
enum CompanyRole {
  /// Administrador de la empresa. Puede todo. Es el rol con el que arranca la
  /// demo.
  administrator(
    label: 'Administrador de accesos',
    permissions: {
      CompanyPermission.file,
      CompanyPermission.pay,
      CompanyPermission.sign,
      CompanyPermission.invoice,
      CompanyPermission.portfolio,
      CompanyPermission.structure,
      CompanyPermission.withholdings,
      CompanyPermission.consult,
      CompanyPermission.people,
    },
  ),

  /// Representante legal. Puede todo.
  legalRepresentative(
    label: 'Representante legal',
    permissions: {
      CompanyPermission.people,
      CompanyPermission.file,
      CompanyPermission.pay,
      CompanyPermission.sign,
      CompanyPermission.invoice,
      CompanyPermission.portfolio,
      CompanyPermission.structure,
      CompanyPermission.withholdings,
      CompanyPermission.consult,
    },
  ),

  /// Autorizado: consulta la empresa y descarga sus documentos. Era la
  /// «Contadora externa» de la demo, que el diseno del 21/11 quito.
  accountant(
    label: 'Autorizado',
    permissions: {
      CompanyPermission.file,
      CompanyPermission.portfolio,
      CompanyPermission.withholdings,
      CompanyPermission.consult,
    },
  ),

  /// Operadora de facturacion. Solo factura.
  invoicingOperator(
    label: 'Operadora de facturación',
    permissions: {
      CompanyPermission.invoice,
      CompanyPermission.consult,
    },
  ),

  /// Accionista. Consulta y ve la estructura, nada mas.
  shareholder(
    label: 'Accionista',
    permissions: {
      CompanyPermission.consult,
      CompanyPermission.structure,
    },
  );

  const CompanyRole({
    required this.label,
    required this.permissions,
  });

  /// Como se rotula el rol.
  final String label;

  /// Que puede hacer.
  final Set<CompanyPermission> permissions;

  /// `true` si el rol tiene [permission].
  bool can(CompanyPermission permission) => permissions.contains(permission);

  /// Quien puede autorizar lo que este rol no puede.
  ///
  /// Siempre el representante legal: es el unico que tiene todos los permisos,
  /// y por eso es a quien apunta la pantalla de accion restringida.
  static const CompanyRole authoriser = CompanyRole.legalRepresentative;
}
