import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';

/// El aviso de la web cuando el rol no incluye [permission].
String missingPermissionMessage(InvoicingPermission permission) =>
    'Tu rol no incluye «${permission.label}». Pídeselo a quien gestiona las '
    'personas y accesos de la empresa.';

/// El primer permiso de [needs] que [access] no tiene, o `null` si puede con
/// todos. Sin acceso (`null`: el core no lo publica o todavia no se leyo) no
/// se restringe nada, como la web: el core valida de todos modos.
InvoicingPermission? firstMissingPermission(
  InvoicingAccess? access,
  List<InvoicingPermission> needs,
) {
  if (access == null) return null;
  for (final permission in needs) {
    if (!access.can(permission)) return permission;
  }
  return null;
}

/// Como se rotula el rol [code] del core. Un codigo desconocido se muestra
/// tal cual; sin codigo, `null`.
String? invoicingRoleLabel(String? code) => switch (code) {
  null || '' => null,
  'TITULAR' => 'Titular',
  'REPRESENTANTE_LEGAL' => 'Representante legal',
  'SOLO_VISUALIZACION' => 'Solo visualización',
  'FACTURADOR' => 'Facturador',
  'ADMINISTRADOR' => 'Administrador',
  'PERSONALIZADO' => 'Personalizado',
  _ => code,
};
