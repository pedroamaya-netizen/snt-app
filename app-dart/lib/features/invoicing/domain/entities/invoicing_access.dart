import 'package:flutter/foundation.dart';

/// Lo que una persona puede hacer con la facturacion de una empresa: los
/// seis permisos de «Personas y accesos» (los mismos de la web).
enum InvoicingPermission {
  /// Consultar las facturas emitidas y recibidas, el catalogo y los libros.
  viewInvoices('VER_FACTURAS', 'Ver facturas'),

  /// Emitir facturas y proformas a nombre de la empresa.
  createInvoices('CREAR_FACTURAS', 'Crear y firmar facturas'),

  /// Corregir facturas ya emitidas con notas de credito y de debito.
  issueNotes('EMITIR_NOTAS', 'Emitir notas de crédito y débito'),

  /// Retener el IVA a los proveedores.
  generateWithholdings(
    'GENERAR_RETENCIONES',
    'Generar comprobantes de retención',
  ),

  /// Solicitar o revocar el certificado de facturacion.
  manageCertificate('ADMINISTRAR_CERTIFICADO', 'Administrar el certificado'),

  /// Aprobar y cambiar los permisos de otras personas.
  managePeople('GESTIONAR_PERSONAS', 'Gestionar personas y accesos');

  const InvoicingPermission(this.code, this.label);

  /// Codigo del core.
  final String code;

  /// Como se rotula.
  final String label;

  /// El permiso de [code], o `null` si la app no lo conoce (se descarta).
  static InvoicingPermission? fromCode(Object? code) {
    for (final permission in values) {
      if (permission.code == code) return permission;
    }
    return null;
  }
}

/// En que esta el acceso de la persona a la facturacion de la empresa.
enum InvoicingAccessStatus {
  /// Ya puede operar con los permisos de su rol.
  active,

  /// Pidio acceso y el representante legal todavia no lo aprueba.
  pending,

  /// El representante legal rechazo la solicitud.
  rejected;

  /// El estado de [code] (`ACTIVO`, `PENDIENTE`, `RECHAZADO`). Un codigo que
  /// la app no conoce se trata como pendiente: ante la duda, sin permisos.
  static InvoicingAccessStatus fromCode(Object? code) => switch (code) {
    'ACTIVO' => active,
    'RECHAZADO' => rejected,
    _ => pending,
  };
}

/// El acceso de la persona a la facturacion de la empresa con la que entro:
/// `GET /api/v1/accesos/mi-acceso`.
///
/// **La app no es el control de seguridad**: esto decide que botones y
/// pantallas se muestran; el core vuelve a validar cada accion y responde
/// 403 (`PERMISO_DENEGADO`, `ACCESO_EN_ESPERA`) a quien no puede.
@immutable
class InvoicingAccess {
  /// Crea el acceso.
  const InvoicingAccess({
    required this.taxId,
    required this.status,
    required this.permissions,
    this.companyName,
    this.roleCode,
    this.legalRepresentative = false,
    this.representativeName,
  });

  /// RIF de la empresa (o de la persona que factura por si misma).
  final String taxId;

  /// Razon social de la empresa, si el core la trae.
  final String? companyName;

  /// En que esta el acceso.
  final InvoicingAccessStatus status;

  /// Codigo del rol: `TITULAR`, `REPRESENTANTE_LEGAL`, `SOLO_VISUALIZACION`,
  /// `FACTURADOR`, `ADMINISTRADOR` o `PERSONALIZADO`. Es solo una etiqueta.
  final String? roleCode;

  /// Si es el representante legal de la empresa.
  final bool legalRepresentative;

  /// A quien hay que pedirle el acceso, cuando esta en espera.
  final String? representativeName;

  /// Lo que puede hacer.
  final Set<InvoicingPermission> permissions;

  /// `true` si el acceso todavia no esta activo: solo se ve el inicio.
  bool get isLimited => status != InvoicingAccessStatus.active;

  /// `true` si puede [permission]: acceso activo y permiso concedido.
  bool can(InvoicingPermission permission) =>
      !isLimited && permissions.contains(permission);

  @override
  bool operator ==(Object other) =>
      other is InvoicingAccess &&
      other.taxId == taxId &&
      other.companyName == companyName &&
      other.status == status &&
      other.roleCode == roleCode &&
      other.legalRepresentative == legalRepresentative &&
      other.representativeName == representativeName &&
      setEquals(other.permissions, permissions);

  @override
  int get hashCode => Object.hash(
    taxId,
    companyName,
    status,
    roleCode,
    legalRepresentative,
    representativeName,
    Object.hashAllUnordered(permissions),
  );
}
