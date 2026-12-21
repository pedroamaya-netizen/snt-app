import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/detail_header.dart';
import 'package:seniat/core/widgets/document_actions.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/data/invoice_pdf.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/document_tracking_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/document_detail.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/withholding_status.dart';
import 'package:seniat/features/invoicing/domain/proforma_qr.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/document_detail_notifier.dart';
import 'package:seniat/features/invoicing/presentation/document_tracking_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/correct_invoice_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_deliveries_section.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_skeletons.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Documento: el detalle de una factura, nota o proforma.
///
/// Arriba el resumen (estado, total, la otra parte, fecha y control), luego
/// las acciones: una principal (cuando aplica), «Descargar» y «Compartir», la
/// sección «Emitir nota» (Débito y Crédito) en facturas emitidas, y el resto
/// en «Más acciones». Debajo, el documento tal como lo ve el SENIAT, su
/// seguimiento y una nota al pie. Las acciones dependen de si la cuenta es el
/// emisor o el receptor.
///
/// Con [fromQr] la abre el QR de firma que muestra la web
/// (`seniat://app/factura?proforma=<id>`): una proforma ajena dice que no es
/// de la cuenta, una ya convertida abre su factura y una vencida avisa en vez
/// de ofrecer firmar. Desde el QR solo se firma: lo que se ve es lo que se
/// firma.
///
/// No navega: cada destino es un callback y el router decide a donde va.
class InvoiceDocumentScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const InvoiceDocumentScreen({
    required this.documentId,
    super.key,
    this.onBack,
    this.onCreditNote,
    this.onDebitNote,
    this.onWithholding,
    this.onWithholdingVoucher,
    this.onIslrWithholding,
    this.onConverted,
    this.fromQr = false,
    this.onOpenInvoice,
    this.now = DateTime.now,
    this.pdfBuilder,
    this.onNewDispatch,
    this.mayWithhold = true,
    this.onDispatch,
  });

  /// Id del documento del core que muestra la pantalla.
  final String documentId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// «Emitir nota de crédito» sobre este documento.
  final VoidCallback? onCreditNote;

  /// «Emitir nota de débito» sobre este documento.
  final VoidCallback? onDebitNote;

  /// «Generar comprobante de retención» o, si ya se emitio, «Ver
  /// comprobante de retención» (agente, documento recibido).
  final VoidCallback? onWithholding;

  /// «Retención de ISLR» sobre este documento recibido. Sin callback, el
  /// boton no se dibuja: el router lo pasa solo si el core ofrece la
  /// retencion de ISLR para este documento.
  final VoidCallback? onIslrWithholding;

  /// Abre el comprobante de retencion que el cliente emitio sobre este
  /// documento (proveedor), con el id del comprobante.
  final ValueChanged<String>? onWithholdingVoucher;

  /// Se llama con el id de la factura nueva tras firmar «Convertir en
  /// factura». Sin callback, el boton no se dibuja.
  final ValueChanged<String>? onConverted;

  /// Si la abrio el QR de firma de una proforma de la web.
  final bool fromQr;

  /// Se llama, una sola vez y solo con [fromQr], con el id de la factura
  /// cuando la proforma ya estaba convertida. Sin callback no se abre nada.
  final ValueChanged<String>? onOpenInvoice;

  /// El reloj con que se decide si la proforma vencio; los tests lo fijan.
  final DateTime Function() now;

  /// Arma el PDF que se descarga; la app lo genera con los datos del
  /// documento (el core no tiene PDF). Sin el, el de la app, con el logo de
  /// la cuenta en los propios (`invoicePdfBuilderProvider`). Los tests lo
  /// cambian.
  final InvoicePdfBuilder? pdfBuilder;

  /// «Crear orden de entrega» o «Crear guía de despacho» de una factura
  /// emitida (flujo unico: las dos nacen de la factura), con el tipo.
  final ValueChanged<DispatchType>? onNewDispatch;

  /// Si el rol de la persona incluye generar comprobantes de retencion
  /// (`GENERAR_RETENCIONES`). Sin el, no se ofrece generarlo; ver el ya
  /// emitido sigue disponible.
  final bool mayWithhold;

  /// Abre una orden o guia, con su id. Sin callback no se dibuja la
  /// seccion «Despacho de la mercancía».
  final ValueChanged<String>? onDispatch;

  @override
  ConsumerState<InvoiceDocumentScreen> createState() =>
      _InvoiceDocumentScreenState();
}

class _InvoiceDocumentScreenState extends ConsumerState<InvoiceDocumentScreen> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  bool _downloading = false;
  Failure? _downloadFailure;
  bool _invoiceOpened = false;

  @override
  void initState() {
    super.initState();
    // Desde el QR, una proforma que ya es factura lleva directo a la factura.
    // Con el id invalido no se pide nada: la pantalla lo dice sin red.
    if (widget.fromQr && proformaIdFrom(widget.documentId) != null) {
      ref.listenManual(
        documentDetailProvider(widget.documentId),
        (_, next) => _openInvoiceIfConverted(next.asData?.value),
        fireImmediately: true,
      );
    }
  }

  /// Abre la factura de una proforma ya convertida, una sola vez. Va en el
  /// siguiente cuadro: navegar mientras se construye no esta permitido.
  void _openInvoiceIfConverted(DocumentDetail? detail) {
    if (_invoiceOpened || detail == null) return;
    final state = proformaSignState(detail, now: widget.now());
    if (state is! ProformaConverted) return;
    final invoiceId = state.invoiceId;
    if (invoiceId == null) return;
    _invoiceOpened = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onOpenInvoice?.call(invoiceId);
    });
  }

  /// Las acciones de la hoja «Más acciones»: vacia, no hay «⋯».
  List<_SheetAction> _sheetActions(DocumentDetail detail) {
    final d = detail.document;
    final issuedInvoice =
        !detail.received &&
        d.type == FiscalDocumentType.invoice &&
        d.status == FiscalDocumentStatus.issued;
    if (!issuedInvoice) return const [];
    return [
      _SheetAction(
        icon: LucideIcons.refreshCw,
        label: 'Reenviar al cliente',
        run: (context) => showAppToast(
          context,
          'Le reenviamos la factura a ${nameForSentence(d.receiver.name)}',
        ),
      ),
    ];
  }

  Future<void> _openActions(List<_SheetAction> actions) async {
    final chosen = await showAppBottomSheet<_SheetAction>(
      context,
      title: 'Más acciones',
      child: Column(
        children: [
          for (final action in actions)
            _SheetActionTile(
              action: action,
              onTap: () => Navigator.of(context).pop(action),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) chosen.run(context);
  }

  Future<void> _convert(DocumentDetail detail) async {
    final d = detail.document;
    final notifier = ref.read(
      documentDetailProvider(widget.documentId).notifier,
    );
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    final invoice = await SignSheet.show(
      context,
      title: 'Convertir en factura',
      rows: [
        ('Proforma Nº', d.number),
        ('Cliente', nameForSentence(d.receiver.name)),
        ('Total', formatCents(d.totals.totalToPay)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: notifier.convert,
      requiresKey: !device,
    );
    if (invoice != null && mounted) widget.onConverted?.call(invoice.id);
  }

  /// «Descargar»: pregunta el formato y comparte el archivo. El PDF lo arma
  /// la app; el XML firmado lo da el core.
  Future<void> _download(FiscalDocument document) async {
    if (_downloading) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.zero;
    final format = await showAppBottomSheet<_DownloadFormat>(
      context,
      title: 'Descargar',
      child: Column(
        children: [
          for (final f in _DownloadFormat.values)
            _SheetActionTile(
              key: Key('document_download_${f.name}'),
              action: _SheetAction(
                icon: f.icon,
                label: f.label,
                hint: f.hint,
                run: (_) {},
              ),
              onTap: () => Navigator.of(context).pop(f),
            ),
        ],
      ),
    );
    if (format == null || !mounted) return;
    setState(() {
      _downloading = true;
      _downloadFailure = null;
    });
    final Result<Uint8List> result;
    switch (format) {
      case _DownloadFormat.pdf:
        try {
          final buildPdf = widget.pdfBuilder ?? _defaultPdfBuilder;
          result = Success(await buildPdf(document));
        } on Object catch (error, stackTrace) {
          _report(error, stackTrace, 'armando el PDF del documento');
          if (!mounted) return;
          setState(() {
            _downloading = false;
            _downloadFailure = const UnknownFailure(
              message: 'No pudimos armar el PDF. Intenta de nuevo.',
            );
          });
          return;
        }
      case _DownloadFormat.xml:
        result = switch (await ref
            .read(fiscalDocumentsRepositoryProvider)
            .documentXml(document.id)) {
          Success(:final value) => Success(utf8.encode(value)),
          Error(:final failure) => Error(failure),
        };
    }
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        setState(() => _downloading = false);
        try {
          await ref
              .read(fileShareServiceProvider)
              .share(
                bytes: value,
                fileName: format == _DownloadFormat.pdf
                    ? documentPdfFileName(document)
                    : documentXmlFileName(document),
                mimeType: format.mimeType,
                origin: origin,
              );
        } on Object catch (error, stackTrace) {
          _report(error, stackTrace, 'compartiendo el documento');
          if (!mounted) return;
          setState(
            () => _downloadFailure = const UnknownFailure(
              message: 'No pudimos compartir el documento. Intenta de nuevo.',
            ),
          );
        }
      case Error(:final failure):
        setState(() {
          _downloading = false;
          _downloadFailure = failure;
        });
    }
  }

  void _report(Object error, StackTrace stackTrace, String what) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'invoicing',
        context: ErrorDescription(what),
      ),
    );
  }

  /// El PDF de la app, con el logo de la cuenta en los documentos propios.
  InvoicePdfBuilder get _defaultPdfBuilder =>
      ref.read(invoicePdfBuilderProvider);

  @override
  Widget build(BuildContext context) {
    final invalidLink =
        widget.fromQr && proformaIdFrom(widget.documentId) == null;
    final async = invalidLink
        ? null
        : ref.watch(documentDetailProvider(widget.documentId));
    final detail = async?.asData?.value;
    // Solo el nombre: un cambio de otro dato de la cuenta o del perfil no
    // redibuja la pantalla.
    final accountName = ref.watch(
      invoicingAccountProvider.select((account) => account?.name),
    );
    final String holder;
    if (detail != null) {
      holder = detail.accountName;
    } else if (accountName != null && accountName.isNotEmpty) {
      holder = accountName;
    } else {
      holder = ref.watch(
        activeProfileProvider.select<String>(profileContextLabel),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          DetailHeader.compact(
            eyebrow: 'Facturación',
            title: holder,
            onBack: widget.onBack,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: switch (async) {
                null => _ErrorView(
                  key: const Key('document_invalid_link'),
                  title: 'Este enlace no es válido',
                  message:
                      'El código no corresponde a una proforma. Vuelve a '
                      'leerlo desde la web.',
                  onBack: widget.onBack,
                ),
                AsyncData(:final value) => _content(value),
                AsyncError(:final error) => _loadError(failureOf(error)),
                _ => const DocumentDetailSkeleton(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadError(Failure failure) {
    // Desde el QR, el 404 es que la proforma es de otro RIF: reintentar no
    // la va a traer.
    if (widget.fromQr && failure is NotFoundFailure) {
      return _ErrorView(
        key: const Key('document_not_owned'),
        title: 'Esta proforma no es de tu cuenta',
        message:
            'Si la armaste para una empresa, cambia al perfil de esa empresa '
            'y vuelve a leer el código.',
        onBack: widget.onBack,
      );
    }
    return _ErrorView(
      title: 'No pudimos cargar el documento',
      message: failure.message,
      onRetry: () => ref.invalidate(documentDetailProvider(widget.documentId)),
    );
  }

  Widget _content(DocumentDetail detail) {
    final d = detail.document;
    final actions = _sheetActions(detail);
    final proforma = d.type == FiscalDocumentType.proforma;
    final annulled = d.status == FiscalDocumentStatus.annulled;
    final issuedInvoice =
        !detail.received &&
        d.type == FiscalDocumentType.invoice &&
        d.status == FiscalDocumentStatus.issued;
    final canWithhold =
        widget.mayWithhold &&
        detail.received &&
        !proforma &&
        !annulled &&
        detail.withholding == WithholdingStatus.pending;
    final signState = proformaSignState(detail, now: widget.now());
    final canConvert =
        signState is ProformaSignable && widget.onConverted != null;
    final primary = canWithhold
        ? AppButton.primary(
            key: const Key('document_withholding_button'),
            label: 'Generar comprobante de retención',
            icon: LucideIcons.receipt,
            onPressed: widget.onWithholding,
          )
        : canConvert
        ? AppButton.primary(
            key: const Key('document_convert_button'),
            label: 'Convertir en factura',
            icon: LucideIcons.receipt,
            onPressed: () => unawaited(_signing.run(() => _convert(detail))),
          )
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.lg,
        AppSpacing.screenHorizontal,
        AppSpacing.xl,
      ),
      children: [
        Text(documentTitle(d), style: AppTypography.taskTitle),
        const SizedBox(height: AppSpacing.md),
        if (_stateBanner(detail, signState) case final banner?) ...[
          banner,
          const SizedBox(height: AppSpacing.md),
        ],
        _SummaryCard(detail: detail, expired: signState is ProformaExpired),
        const SizedBox(height: AppSpacing.md),
        if (primary != null) ...[
          primary,
          const SizedBox(height: AppSpacing.xs),
        ],
        if (_withholdingLink(detail) case final link?) ...[
          link,
          const SizedBox(height: AppSpacing.xs),
        ],
        if (detail.received &&
            !proforma &&
            !annulled &&
            widget.onIslrWithholding != null) ...[
          AppButton.secondary(
            key: const Key('document_islr_button'),
            label: 'Retención de ISLR',
            icon: LucideIcons.receipt,
            onPressed: widget.onIslrWithholding,
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (!proforma) ...[
          Row(
            children: [
              Expanded(
                child: AppButton.secondary(
                  key: const Key('document_download_button'),
                  label: 'Descargar',
                  icon: LucideIcons.download,
                  isLoading: _downloading,
                  onPressed: _downloading
                      ? null
                      : () => unawaited(_download(d)),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: ShareButton(
                  title: documentTitle(d),
                  text: documentShareText(d),
                ),
              ),
            ],
          ),
          if (_downloadFailure case final failure?) ...[
            const SizedBox(height: AppSpacing.xs),
            InfoBanner.error(
              key: const Key('document_download_error'),
              title: 'No pudimos descargar el documento',
              message: failure.message,
            ),
          ],
          // 07/12: «Más acciones» va aqui, a la vista, y no como «⋯» en el
          // encabezado, para quien no conoce ese icono.
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            AppButton.ghost(
              key: const Key('document_more_actions_button'),
              label: 'Más acciones',
              icon: LucideIcons.ellipsis,
              onPressed: () => unawaited(_openActions(actions)),
            ),
          ],
        ],
        if (issuedInvoice) ...[
          const SizedBox(height: AppSpacing.xl),
          CorrectInvoiceCard(
            onCreditNote: widget.onCreditNote,
            onDebitNote: widget.onDebitNote,
          ),
        ],
        if (issuedInvoice && widget.onDispatch != null) ...[
          const SizedBox(height: AppSpacing.xl),
          InvoiceDeliveriesSection(
            key: const Key('document_deliveries'),
            invoiceId: d.id,
            onNewDispatch: widget.onNewDispatch,
            onDispatch: widget.onDispatch,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(
          proforma ? 'Proforma' : 'Documento',
          style: AppTypography.tabSectionTitle,
        ),
        const SizedBox(height: AppSpacing.sm),
        InvoicePdfView(key: const Key('document_pdf'), document: d),
        const SizedBox(height: AppSpacing.xl),
        const Text('Seguimiento', style: AppTypography.tabSectionTitle),
        const SizedBox(height: AppSpacing.sm),
        _Tracking(
          key: const Key('document_tracking'),
          events: trackingEventsWith(
            detail,
            proforma
                ? null
                : ref.watch(documentTrackingProvider(d.id)).asData?.value,
          ),
          onVoucher: widget.onWithholdingVoucher,
        ),
        if (_footnote(detail) case final note?) ...[
          const SizedBox(height: AppSpacing.lg),
          InfoBanner.info(key: const Key('document_footnote'), message: note),
        ],
      ],
    );
  }

  /// El acceso al comprobante de retencion ya emitido: el agente lo ve en su
  /// pantalla de retencion; el proveedor, «Retención: comprobante Nº …».
  Widget? _withholdingLink(DocumentDetail detail) {
    final number = detail.withholdingVoucherNumber;
    final id = detail.withholdingVoucherId;
    if (detail.received) {
      if (detail.withholding != WithholdingStatus.issued) return null;
      return AppButton.secondary(
        key: const Key('document_withholding_view_button'),
        label: 'Ver comprobante de retención',
        icon: LucideIcons.receipt,
        onPressed: widget.onWithholding,
      );
    }
    if (number == null || id == null) return null;
    return AppButton.secondary(
      key: const Key('document_withholding_voucher_button'),
      label: 'Retención: comprobante Nº $number',
      icon: LucideIcons.receipt,
      onPressed: widget.onWithholdingVoucher == null
          ? null
          : () => widget.onWithholdingVoucher!(id),
    );
  }

  /// El aviso de una proforma que no se puede firmar: vencida, ajena o ya
  /// convertida sin que se sepa la factura. La vigente y propia no lleva.
  Widget? _stateBanner(DocumentDetail detail, ProformaSignState? state) {
    final d = detail.document;
    return switch (state) {
      ProformaExpired() => const InfoBanner.warning(
        key: Key('document_expired_banner'),
        title: 'Esta proforma venció',
        message:
            'Pasó su fecha de vigencia y ya no se puede firmar. Arma una '
            'nueva para el cliente.',
      ),
      ProformaReceived() => InfoBanner.info(
        key: const Key('document_received_banner'),
        title: 'Esta proforma es para ti',
        message:
            'La armó ${nameForSentence(d.issuer.name)}. Solo quien la emite '
            'puede firmarla; tú puedes revisarla.',
      ),
      ProformaConverted(invoiceId: null) => const InfoBanner.info(
        key: Key('document_converted_banner'),
        message:
            'Esta proforma ya se convirtió en factura. Búscala en tus '
            'documentos emitidos.',
      ),
      _ => null,
    };
  }

  String? _footnote(DocumentDetail detail) {
    final d = detail.document;
    if (d.type == FiscalDocumentType.proforma && !detail.received) {
      if (d.status == FiscalDocumentStatus.proformaConverted) return null;
      return 'Una proforma no tiene valor fiscal. Para enviarla hay que '
          'firmarla; cuando el cliente acepte, conviértela en factura.';
    }
    if (d.type == FiscalDocumentType.invoice &&
        !detail.received &&
        d.status != FiscalDocumentStatus.annulled) {
      // Una factura no se anula: se corrige con una nota (decisión del 23/11).
      return 'Una factura firmada no se modifica ni se anula. Si cobraste de '
          'más, emite una nota de crédito; si cobraste de menos, una de '
          'débito.';
    }
    return null;
  }
}

/// Una accion de la hoja «Más acciones».
class _SheetAction {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.run,
    this.hint,
  });

  final AppIconData icon;
  final String label;
  final String? hint;
  final void Function(BuildContext context) run;
}

/// Los formatos que ofrece «Descargar».
enum _DownloadFormat {
  pdf(
    label: 'PDF de la factura',
    hint: 'Para imprimir o enviar al cliente',
    mimeType: 'application/pdf',
    icon: LucideIcons.fileText,
  ),
  xml(
    label: 'XML firmado',
    hint: 'El documento electrónico con su firma',
    mimeType: 'application/xml',
    icon: LucideIcons.filePenLine,
  );

  const _DownloadFormat({
    required this.label,
    required this.hint,
    required this.mimeType,
    required this.icon,
  });

  final String label;
  final String hint;
  final String mimeType;
  final AppIconData icon;
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.action,
    required this.onTap,
    super.key,
  });

  final _SheetAction action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const color = AppColors.textPrimary;
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSizes.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                AppIcon(action.icon, size: 20, color: color),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        action.label,
                        style: AppTypography.cardTitle.copyWith(color: color),
                      ),
                      if (action.hint case final hint?)
                        Text(hint, style: AppTypography.cardDescription),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// El resumen: estado, total, la otra parte, fecha y numero de control.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.detail, this.expired = false});

  final DocumentDetail detail;

  /// Una proforma vigente en el core cuyo vencimiento ya paso.
  final bool expired;

  List<Widget> _tags() {
    final d = detail.document;
    final annulled = d.status == FiscalDocumentStatus.annulled;
    final withholding = detail.withholding;
    return [
      if (annulled)
        const StatusTag(label: 'Anulada', tone: StatusTone.error)
      else
        switch (d.status) {
          FiscalDocumentStatus.proformaOpen =>
            expired
                ? const StatusTag(label: 'Vencida', tone: StatusTone.neutral)
                : const StatusTag(label: 'Enviada'),
          FiscalDocumentStatus.proformaConverted => const StatusTag(
            label: 'Facturada',
            tone: StatusTone.success,
          ),
          FiscalDocumentStatus.proformaExpired => const StatusTag(
            label: 'Vencida',
            tone: StatusTone.neutral,
          ),
          _ =>
            detail.received
                ? const StatusTag(label: 'Recibida')
                : const StatusTag(label: 'Emitida', tone: StatusTone.success),
        },
      if (d.contingency != null)
        const StatusTag(label: 'Contingencia', tone: StatusTone.warning),
      if (d.type != FiscalDocumentType.proforma && !annulled) ...[
        if (withholding == WithholdingStatus.pending)
          const StatusTag(
            label: 'Retención pendiente',
            tone: StatusTone.warning,
          ),
        if (withholding == WithholdingStatus.issued)
          const StatusTag(label: 'Retención emitida', tone: StatusTone.success),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final d = detail.document;
    final annulled = d.status == FiscalDocumentStatus.annulled;
    final proforma = d.type == FiscalDocumentType.proforma;
    final other = detail.received ? d.issuer : d.receiver;
    final amountLabel = proforma
        ? 'Total estimado'
        : d.type == FiscalDocumentType.invoice
        ? 'Total a pagar'
        : 'Total de la ${documentKindName(d.type).toLowerCase()}';
    final cents = d.type == FiscalDocumentType.creditNote
        ? -d.totals.totalToPay
        : d.totals.totalToPay;
    final vatLine = vatSummaryLine(d);
    final rows = <(String, Widget)>[
      (
        detail.received ? 'Proveedor' : 'Cliente',
        _PartyValue(name: other.name, taxId: other.taxId.replaceAll('-', '')),
      ),
      // 08/12: el domicilio del cliente persona juridica, si el core lo
      // trae. En un documento recibido el cliente es la propia cuenta.
      if (receiverAddressOf(d.receiver) case final address?)
        (
          detail.received ? 'Tu domicilio fiscal' : 'Domicilio fiscal',
          _Value(address, key: const Key('document_receiver_address')),
        ),
      if (d.contingency case final c?)
        ('Fecha del papel', _Value(formatPaperDate(c.paperDate)))
      else
        ('Fecha', _Value(formatDateTimeLabel(d.issuedAt))),
      if (!proforma) ('Nº de control', _Value(d.controlNumber ?? '—')),
      if (proforma && d.expiresAt != null)
        ('Válida hasta', _Value(formatShortDate(d.expiresAt!))),
      if (creditDueDate(d) case final due?)
        (
          'Vence el',
          _Value(formatShortDate(due), key: const Key('document_due_date')),
        ),
      if (d.reference case final r?)
        ('Sobre la factura', _Value('Nº ${r.number}')),
    ];
    return AppCard(
      padding: EdgeInsets.zero,
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: _tags(),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(amountLabel, style: AppTypography.dataLabel),
                BolivaresAmount(
                  key: const Key('document_amount'),
                  cents: cents,
                  alignment: Alignment.centerLeft,
                  style: AppTypography.taskTitle.copyWith(
                    color: annulled
                        ? AppColors.neutral400
                        : AppColors.textPrimary,
                    decoration: annulled ? TextDecoration.lineThrough : null,
                  ),
                ),
                if (vatLine != null)
                  Text(vatLine, style: AppTypography.cardDescription),
                if (referenceEquivalentLine(d) case final reference?)
                  Text(
                    reference,
                    key: const Key('document_reference_equivalent'),
                    style: AppTypography.cardDescription,
                  ),
              ],
            ),
          ),
          for (final (label, value) in rows) ...[
            const Divider(height: 1, color: AppColors.neutral100),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.md,
                runSpacing: 2,
                children: [
                  Text(label, style: AppTypography.dataLabel),
                  value,
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTypography.dataValue);
}

class _PartyValue extends StatelessWidget {
  const _PartyValue({required this.name, required this.taxId});

  final String name;
  final String taxId;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(name, textAlign: TextAlign.end, style: AppTypography.dataValue),
        Text(taxId, style: AppTypography.cardDescription),
      ],
    );
  }
}

/// El seguimiento: una tarjeta con los pasos y su check.
class _Tracking extends StatelessWidget {
  const _Tracking({required this.events, super.key, this.onVoucher});

  final List<TrackingEvent> events;

  /// Abre el comprobante de retencion de un paso que lo trae.
  final ValueChanged<String>? onVoucher;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showBorder: true,
      showShadow: false,
      child: Column(
        children: [
          for (final (index, event) in events.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.md),
            _TrackingTile(event: event, onVoucher: onVoucher),
          ],
        ],
      ),
    );
  }
}

class _TrackingTile extends StatelessWidget {
  const _TrackingTile({required this.event, this.onVoucher});

  final TrackingEvent event;
  final ValueChanged<String>? onVoucher;

  @override
  Widget build(BuildContext context) {
    final voucherId = event.voucherId;
    final open = onVoucher;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          margin: const EdgeInsets.only(top: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: event.failed
                ? AppColors.warning
                : event.done
                ? AppColors.success
                : AppColors.surfaceWhite,
            border: event.done || event.failed
                ? null
                : Border.all(color: AppColors.neutral300, width: 1.5),
          ),
          child: event.failed
              ? const AppIcon(
                  LucideIcons.x,
                  size: 13,
                  color: AppColors.textOnDark,
                  strokeWidth: 3,
                )
              : event.done
              ? const AppIcon(
                  LucideIcons.check,
                  size: 13,
                  color: AppColors.textOnDark,
                  strokeWidth: 3,
                )
              : null,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.title,
                style: AppTypography.cardTitle.copyWith(
                  color: event.done || event.failed
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              if (event.detail case final detail?)
                Text(detail, style: AppTypography.cardDescription),
              if (voucherId != null && open != null)
                AppTextLink(
                  key: const Key('document_tracking_voucher'),
                  label: 'Ver el comprobante de retención',
                  icon: LucideIcons.receipt,
                  contentAlignment: Alignment.centerLeft,
                  onPressed: () => open(voucherId),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.title,
    required this.message,
    super.key,
    this.onRetry,
    this.onBack,
  });

  final String title;
  final String message;

  /// «Reintentar»; sin callback no se dibuja.
  final VoidCallback? onRetry;

  /// «Volver», para el error que reintentar no arregla; sin callback no se
  /// dibuja.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: title,
          message: message,
        ),
        if (onRetry != null)
          AppButton.primary(
            key: const Key('document_retry_button'),
            label: 'Reintentar',
            onPressed: onRetry,
          ),
        if (onBack != null)
          AppButton.primary(
            key: const Key('document_back_button'),
            label: 'Volver',
            onPressed: onBack,
          ),
      ],
    );
  }
}
