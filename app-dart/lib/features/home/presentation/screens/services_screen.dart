import 'package:flutter/material.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/services_menu.dart';

/// A donde lleva cada fila de Servicios.
///
/// Enumerados uno por uno y sin `default`: sumar uno rompe el `switch` del
/// router hasta que alguien le de destino.
enum ServicesDestination {
  /// Mi RIF.
  taxId,

  /// Estado de cuenta.
  accountStatement,

  /// La pestaña Cartelera fiscal.
  portfolio,

  /// Asesor tributario.
  assistant,

  /// Facturacion electronica (inicio del modulo). Solo con
  /// `AppConfig.invoicingEnabled`.
  invoicing,

  /// Ordenes de entrega y guias de despacho. Solo con `invoicingEnabled`.
  dispatches,

  /// Comprobantes de retencion del IVA. Solo con `invoicingEnabled` y para
  /// el agente de retencion (`showWithholdings`).
  withholdings,

  /// Libros de compra y venta del IVA. Solo con `invoicingEnabled`.
  books,

  /// Catalogo de productos y combos. Solo con `invoicingEnabled`.
  catalog,
}

/// Raiz de la pestaña Servicios de la persona: el `servicios` del diseño del
/// 21/11, sin fiscalizacion. Con facturacion (interruptor `FACTURACION`),
/// «Documentos» pasa a «Documentos y facturas».
///
/// «Documentos» lleva solo a la Cartelera fiscal: «Mi expediente» es de la
/// empresa (diseño del 21/11). Las notificaciones salen de aqui: tienen la
/// campana del encabezado.
class ServicesScreen extends StatelessWidget {
  /// Crea la pantalla.
  const ServicesScreen({
    required this.actions,
    required this.onDestination,
    super.key,
    this.invoicingEnabled = AppConfig.invoicingEnabled,
    this.showWithholdings = false,
  });

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Destino pedido.
  final ValueChanged<ServicesDestination> onDestination;

  /// Si «Documentos» suma las filas de facturacion (por defecto, el
  /// interruptor `FACTURACION`). Inyectable para las pruebas.
  final bool invoicingEnabled;

  /// Si se ve «Comprobantes de retención»: solo lo es el agente de retención
  /// (el core responde que no a las demás cuentas), así que quien llama lo
  /// decide con el inicio de facturación.
  final bool showWithholdings;

  /// Si se ve "Ayuda y comunicación" (el asesor tributario).
  ///
  /// Apagada desde el 2026-11-17, como `ASESOR` en el diseño. Para volver a
  /// mostrarlo, ponerla en `true` aqui, en
  /// `CompanyMoreScreen.helpSectionEnabled` y en
  /// `SupportRoutes.assistantEnabled`. Las consultas publicas se borraron el
  /// 2026-11-22: DECISIONES §1 las deja fuera para siempre.
  static const helpSectionEnabled = false;

  /// «Documentos»; con facturacion, «Documentos y facturas» con dos filas mas
  /// (como el `servicios` del prototipo).
  static ServicesMenuSection<ServicesDestination> _documents({
    required bool invoicing,
  }) => (
    title: invoicing ? 'Documentos y facturas' : 'Documentos',
    rows: [
      (
        icon: LucideIcons.folderOpen,
        title: 'Cartelera fiscal',
        // Lo que la Cartelera muestra hoy (Por pagar / Pagadas, decision
        // de Ezequiel del 2026-11-22), no «Declaraciones recientes y RIF».
        description: 'Por pagar y pagadas',
        destination: ServicesDestination.portfolio,
      ),
      if (invoicing) ...[
        (
          icon: LucideIcons.receipt,
          title: 'Facturas',
          description: 'Emitidas, recibidas y borradores',
          destination: ServicesDestination.invoicing,
        ),
        // El lector solo lee por ahora el QR del certificado: verificar una
        // factura se ve, pero no abre nada.
        (
          icon: LucideIcons.qrCode,
          title: 'Verificar una factura',
          description: 'Escanea su código QR',
          destination: null,
        ),
      ],
    ],
  );

  /// «Facturación electrónica»: los módulos que viven en el hub de Facturas,
  /// a un toque desde Servicios (como el `servicios` del prototipo V2).
  static ServicesMenuSection<ServicesDestination> _electronicInvoicing({
    required bool withholdings,
  }) => (
    title: 'Facturación electrónica',
    rows: [
      (
        icon: LucideIcons.navigation,
        title: 'Órdenes y guías de despacho',
        description: 'Órdenes de entrega y guías',
        destination: ServicesDestination.dispatches,
      ),
      if (withholdings)
        (
          icon: LucideIcons.receipt,
          title: 'Comprobantes de retención',
          description: 'IVA · emitidos y por emitir',
          destination: ServicesDestination.withholdings,
        ),
      (
        icon: LucideIcons.bookOpen,
        title: 'Libros de compra y venta',
        description: 'Art. 70-78 del Reglamento del IVA',
        destination: ServicesDestination.books,
      ),
      (
        icon: LucideIcons.store,
        title: 'Mi catálogo',
        description: 'Productos y combos con su alícuota',
        destination: ServicesDestination.catalog,
      ),
    ],
  );

  static const _beforeDocuments = <ServicesMenuSection<ServicesDestination>>[
    (
      title: 'Mi RIF y pagos',
      rows: [
        (
          icon: LucideIcons.idCard,
          title: 'Mi RIF',
          description: 'Datos y comprobante del RIF',
          destination: ServicesDestination.taxId,
        ),
        (
          icon: LucideIcons.wallet,
          title: 'Estado de cuenta',
          description: 'Transacciones y compromisos',
          destination: ServicesDestination.accountStatement,
        ),
      ],
    ),
  ];

  static const _afterDocuments = <ServicesMenuSection<ServicesDestination>>[
    if (helpSectionEnabled)
      (
        title: 'Ayuda y comunicación',
        rows: [
          (
            icon: LucideIcons.bot,
            title: 'Asesor tributario',
            description: 'Orientación informativa',
            destination: ServicesDestination.assistant,
          ),
        ],
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return ServicesMenu<ServicesDestination>(
      sections: [
        ..._beforeDocuments,
        _documents(invoicing: invoicingEnabled),
        if (invoicingEnabled)
          _electronicInvoicing(withholdings: showWithholdings),
        ..._afterDocuments,
      ],
      actions: actions,
      onDestination: onDestination,
      scrollKey: const Key('services_scroll'),
      rowKeyPrefix: 'services_row_',
    );
  }
}
