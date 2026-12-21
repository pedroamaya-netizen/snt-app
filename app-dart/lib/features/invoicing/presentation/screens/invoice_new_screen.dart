import 'package:flutter/material.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/presentation/screens/document_wizard.dart';

/// Nueva factura: el asistente de cuatro pasos (cliente, items, pago y
/// revision) que firma y emite con el certificado.
///
/// Es [DocumentWizard] para una factura; no navega, ver sus callbacks.
class InvoiceNewScreen extends StatelessWidget {
  /// Crea la pantalla.
  const InvoiceNewScreen({
    super.key,
    this.onBack,
    this.onDocument,
    this.onCertificate,
    this.onHome,
    this.onScanClient,
    this.fromGuide,
  });

  /// Abre el lector del codigo del cliente y devuelve su RIF.
  final Future<String?> Function()? onScanClient;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un documento, con su id (la factura recien emitida).
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Vuelve al inicio de facturacion.
  final VoidCallback? onHome;

  /// La guia de despacho de la que sale la factura («Facturar esta guía»);
  /// `null` para empezar en blanco.
  final Dispatch? fromGuide;

  @override
  Widget build(BuildContext context) => DocumentWizard(
    proforma: false,
    onBack: onBack,
    onDocument: onDocument,
    onCertificate: onCertificate,
    onHome: onHome,
    onScanClient: onScanClient,
    fromGuide: fromGuide,
  );
}
