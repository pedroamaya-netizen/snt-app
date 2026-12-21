import 'package:flutter/material.dart';
import 'package:seniat/features/invoicing/presentation/screens/document_wizard.dart';

/// Nueva proforma: el mismo asistente de cuatro pasos que la factura, que
/// al final guarda la proforma en el core.
///
/// Es [DocumentWizard] para una proforma; no navega, ver sus callbacks.
class ProformaNewScreen extends StatelessWidget {
  /// Crea la pantalla.
  const ProformaNewScreen({
    super.key,
    this.onBack,
    this.onDocument,
    this.onCertificate,
    this.onHome,
    this.onScanClient,
  });

  /// Abre el lector del codigo del cliente y devuelve su RIF.
  final Future<String?> Function()? onScanClient;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un documento, con su id (la proforma recien guardada).
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Vuelve al inicio de facturacion.
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) => DocumentWizard(
    proforma: true,
    onBack: onBack,
    onDocument: onDocument,
    onCertificate: onCertificate,
    onHome: onHome,
    onScanClient: onScanClient,
  );
}
