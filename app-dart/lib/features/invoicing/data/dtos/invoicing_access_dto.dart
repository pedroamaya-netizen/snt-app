import 'package:seniat/features/invoicing/domain/entities/invoicing_access.dart';

/// JSON de `GET /api/v1/accesos/mi-acceso` y su mapeo a la entity. Los
/// nombres son los del servidor. Tolera campos ausentes o de otro tipo: un
/// permiso que no es un codigo conocido se descarta.
abstract final class InvoicingAccessDto {
  static String? _text(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  /// El acceso de la respuesta.
  static InvoicingAccess access(Map<String, dynamic> json) {
    final raw = json['permisos'];
    final representative = json['representante'];
    return InvoicingAccess(
      taxId: _text(json['rif']) ?? '',
      companyName: _text(json['razonSocial']),
      status: InvoicingAccessStatus.fromCode(json['estado']),
      roleCode: _text(json['rol']),
      legalRepresentative: json['representanteLegal'] == true,
      representativeName: representative is Map
          ? _text(representative['nombre'])
          : null,
      permissions: {
        if (raw is List)
          for (final code in raw) ?InvoicingPermission.fromCode(code),
      },
    );
  }
}
