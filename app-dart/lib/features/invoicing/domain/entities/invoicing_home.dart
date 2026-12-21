import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';

/// Lo que muestra el inicio de la facturacion: el modulo del contribuyente y
/// sus documentos.
///
/// Se escribe a mano porque lleva colecciones (CLAUDE.md, seccion 7). Es de
/// solo lectura y no se compara: el notifier la reemplaza entera al recargar.
class InvoicingHome {
  /// Crea el inicio.
  const InvoicingHome({
    required this.taxId,
    required this.holderName,
    required this.module,
    required this.issued,
    required this.proformas,
    required this.received,
    required this.withholding,
  });

  /// RIF normalizado, sin guiones: `J000000011`.
  final String taxId;

  /// Nombre del titular de la sesion; vacio si no se conoce.
  final String holderName;

  /// Certificado y acciones habilitadas.
  final InvoicingModule module;

  /// Documentos fiscales emitidos (sin proformas).
  final List<FiscalDocument> issued;

  /// Proformas emitidas.
  final List<FiscalDocument> proformas;

  /// Facturas y notas recibidas.
  final List<FiscalDocument> received;

  /// Estado de la retencion de las facturas recibidas, por id. Vacio si el
  /// RIF no es agente de retencion o si no se pudo consultar.
  final Map<String, WithholdingStatus> withholding;
}
