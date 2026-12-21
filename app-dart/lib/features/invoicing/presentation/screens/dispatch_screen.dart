import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/data/dispatch_pdf.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/dispatch_widgets.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';

/// Una orden de entrega o guia de despacho: su estado (vigencia,
/// facturacion y entrega), sus datos, el transporte, las lineas con precio
/// y peso, los totales y las descargas (PDF armado en el telefono y XML
/// firmado).
///
/// Acciones del flujo unico, iguales en orden y guia, solo en un despacho
/// propio: «Facturar esta orden/guía» en la venta pendiente de facturar
/// (con [onInvoiceGuide]; si salio en un mes ya cerrado, espera a que se
/// acepte el riesgo); «Marcar entregada» con confirmacion y 15 s para
/// deshacer (U22: recien al vencer se llama al core, o al salir de la
/// pantalla); y «Anular» con motivo, solo cuando el core lo permitiria. La
/// factura que lo cita lo vincula sola al emitirse: ya no hay «Registrar
/// factura».
///
/// No navega: [onBack] vuelve, [onInvoice] abre la factura citada y
/// [onInvoiceGuide] abre la factura nueva que sale del despacho.
class DispatchScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const DispatchScreen({
    required this.dispatchId,
    super.key,
    this.onBack,
    this.onInvoice,
    this.onInvoiceGuide,
    this.pdfBuilder,
    this.now = DateTime.now,
  });

  /// Id del despacho en el core.
  final String dispatchId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre una factura, con su id.
  final ValueChanged<String>? onInvoice;

  /// «Facturar esta orden/guía»: abre la factura nueva con el despacho. Sin
  /// callback, no se dibuja el boton.
  final ValueChanged<Dispatch>? onInvoiceGuide;

  /// El reloj del aviso de periodo cerrado; los tests lo fijan.
  final DateTime Function() now;

  /// Arma el PDF; sin el, el de la app con el logo de la cuenta
  /// (`dispatchPdfBuilderProvider`). Los tests lo cambian.
  final DispatchPdfBuilder? pdfBuilder;

  @override
  ConsumerState<DispatchScreen> createState() => _DispatchScreenState();
}

class _DispatchScreenState extends ConsumerState<DispatchScreen> {
  final SingleFlight _busyFlight = SingleFlight();
  bool _busy = false;
  bool _downloading = false;
  String? _problem;

  /// «Entiendo el riesgo…» del despacho de un mes ya cerrado.
  bool _riskAccepted = false;

  /// La entrega confirmada que espera «Deshacer»: vence con el reloj y
  /// solo entonces se manda.
  Timer? _deliveryTimer;

  /// Quien manda la entrega pendiente si la pantalla se cierra antes de
  /// que venza; se toma al confirmar, mientras el `ref` sirve.
  DispatchDeliverySender? _pendingDelivery;

  ScaffoldMessengerState? _messenger;

  bool get _deliveryPending => _pendingDelivery != null;

  DispatchDetailNotifierProvider get _provider =>
      dispatchDetailProvider(widget.dispatchId);

  DispatchPdfBuilder get _defaultPdfBuilder =>
      ref.read(dispatchPdfBuilderProvider);

  @override
  void dispose() {
    _deliveryTimer?.cancel();
    // Se sale antes de que venza «Deshacer»: la entrega se manda ya.
    if (_pendingDelivery case final send?) {
      unawaited(send(widget.dispatchId));
    }
    super.dispose();
  }

  Rect _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return Rect.zero;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _download(
    BuildContext context,
    Dispatch d, {
    required bool pdf,
  }) async {
    if (_downloading) return;
    final origin = _originOf(context);
    setState(() {
      _downloading = true;
      _problem = null;
    });
    Uint8List? bytes;
    String? problem;
    if (pdf) {
      try {
        final builder = widget.pdfBuilder ?? _defaultPdfBuilder;
        bytes = await builder(d);
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
        problem = 'No pudimos armar el PDF. Intenta de nuevo.';
      }
    } else {
      switch (await ref.read(dispatchRepositoryProvider).dispatchXml(d.id)) {
        case Success(:final value):
          bytes = Uint8List.fromList(utf8.encode(value));
        case Error(:final failure):
          problem = failure.message;
      }
    }
    if (!mounted) return;
    if (bytes != null) {
      try {
        await ref
            .read(fileShareServiceProvider)
            .share(
              bytes: bytes,
              fileName: pdf ? dispatchPdfFileName(d) : dispatchXmlFileName(d),
              mimeType: pdf ? 'application/pdf' : 'application/xml',
              origin: origin,
            );
      } on Object catch (error, stackTrace) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: error, stack: stackTrace),
        );
        problem = 'No pudimos compartir el documento. Intenta de nuevo.';
      }
    }
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _problem = problem;
    });
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final problem = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  /// «Marcar entregada»: pide confirmacion y la muestra entregada con
  /// «Deshacer» durante [markDeliveredUndoWindow] antes de mandarla.
  Future<void> _confirmDelivered(Dispatch d) async {
    final confirmed = await showAppBottomSheet<bool>(
      context,
      title: '¿Marcar como entregada?',
      scrollable: true,
      child: const _ConfirmDeliveredSheet(),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() {
      _problem = null;
      _pendingDelivery = ref.read(dispatchDeliverySenderProvider);
      _messenger = messenger;
    });
    _deliveryTimer = Timer(markDeliveredUndoWindow, _commitDelivery);
    messenger?.showSnackBar(
      SnackBar(
        key: const Key('dispatch_delivered_snackbar'),
        content: const Text('Marcada como entregada'),
        duration: markDeliveredUndoWindow,
        action: SnackBarAction(
          key: const Key('dispatch_delivered_undo'),
          label: 'Deshacer',
          onPressed: _undoDelivery,
        ),
      ),
    );
  }

  void _undoDelivery() {
    _deliveryTimer?.cancel();
    _deliveryTimer = null;
    if (!mounted) return;
    setState(() => _pendingDelivery = null);
  }

  /// Vencio «Deshacer»: ahora si se llama al core.
  Future<void> _commitDelivery() async {
    _deliveryTimer = null;
    if (!mounted) return;
    _messenger?.hideCurrentSnackBar();
    await _run(() async {
      final problem = await ref.read(_provider.notifier).markDelivered();
      if (mounted) setState(() => _pendingDelivery = null);
      return problem;
    });
  }

  /// «Anular»: pide el motivo y lo anula.
  Future<void> _confirmVoid(Dispatch d) async {
    final reason = await showAppBottomSheet<String>(
      context,
      title: 'Anular ${_the(d.type)}',
      scrollable: true,
      child: _VoidSheet(type: d.type),
    );
    if (reason == null || !mounted) return;
    await _run(() => ref.read(_provider.notifier).voidDispatch(reason));
  }

  static String _the(DispatchType type) => switch (type) {
    DispatchType.deliveryOrder => 'la orden de entrega',
    DispatchType.dispatchGuide => 'la guía de despacho',
  };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(_provider);
    return switch (async) {
      AsyncData(:final value) => _content(value),
      AsyncError(:final error) => dispatchFrame(
        onBack: widget.onBack,
        title: 'Despacho',
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar el despacho',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('dispatch_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(_provider),
          ),
        ],
      ),
      _ => dispatchFrame(
        onBack: widget.onBack,
        title: 'Despacho',
        children: const [
          Center(
            key: Key('dispatch_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }

  Widget _content(Dispatch d) {
    final account = ref.watch(invoicingAccountProvider);
    final own =
        account != null && isOwnDocumentIssuer(d.issuer.taxId, account.taxId);
    final invoice = d.invoice;
    final pending = own && canInvoiceDispatch(d);
    final closed = pending && guideFromClosedPeriod(d, widget.now());
    // Con el periodo cerrado, facturar espera a que se acepte el riesgo.
    final canInvoice = !_busy && (!closed || _riskAccepted);
    final invoiceGuide = widget.onInvoiceGuide;
    final delivering = _deliveryPending;
    final canDeliver = own && !delivering && canMarkDelivered(d);
    final canVoid = own && !delivering && canVoidDispatch(d);
    return dispatchFrame(
      onBack: widget.onBack,
      title: dispatchTitle(d),
      subtitle: d.controlNumber == null
          ? null
          : 'Nº de control ${d.controlNumber}',
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: DispatchStatusTag(
            d,
            key: const Key('dispatch_status'),
            assumeDelivered: delivering,
          ),
        ),
        if (d.isVoided)
          InfoBanner.error(
            key: const Key('dispatch_voided'),
            title: 'Documento anulado',
            message: [
              if (d.voidedAt case final at?)
                'Se anuló el ${formatShortDate(at)}.',
              if (d.voidReason case final reason? when reason.isNotEmpty)
                'Motivo: $reason',
            ].join(' '),
          ),
        if (closed) ...[
          InfoBanner.warning(
            key: const Key('dispatch_closed_period'),
            title:
                'La mercancía salió en ${guideIssueMonthLabel(d)}, un mes ya '
                'cerrado.',
            message:
                'La factura debe emitirse en el mismo período de imposición '
                'en que salió la mercancía. Si la emites ahora, consulta '
                'antes con tu contador.',
          ),
          AppCheckbox(
            key: const Key('dispatch_closed_period_accept'),
            value: _riskAccepted,
            onChanged: (value) => setState(() => _riskAccepted = value),
            label: 'Entiendo el riesgo y quiero facturar igualmente',
          ),
        ],
        if (pending && invoiceGuide != null)
          AppButton.primary(
            key: const Key('dispatch_invoice_guide'),
            label: invoiceDispatchLabel(d.type),
            icon: LucideIcons.receipt,
            onPressed: canInvoice ? () => invoiceGuide(d) : null,
          ),
        if (canDeliver)
          AppButton.secondary(
            key: const Key('dispatch_mark_delivered'),
            label: 'Marcar entregada',
            icon: LucideIcons.circleCheck,
            isLoading: _busy,
            onPressed: _busy
                ? null
                : () => unawaited(
                    _busyFlight.run(() => _confirmDelivered(d)),
                  ),
          ),
        if (_problem case final problem?)
          InfoBanner.error(key: const Key('dispatch_error'), message: problem),
        Row(
          spacing: AppSpacing.xs,
          children: [
            Expanded(
              child: Builder(
                builder: (context) => AppButton.secondary(
                  key: const Key('dispatch_pdf'),
                  label: 'PDF',
                  icon: LucideIcons.download,
                  isLoading: _downloading,
                  onPressed: _downloading
                      ? null
                      : () => unawaited(_download(context, d, pdf: true)),
                ),
              ),
            ),
            Expanded(
              child: Builder(
                builder: (context) => AppButton.secondary(
                  key: const Key('dispatch_xml'),
                  label: 'XML',
                  icon: LucideIcons.fileText,
                  onPressed: _downloading
                      ? null
                      : () => unawaited(_download(context, d, pdf: false)),
                ),
              ),
            ),
          ],
        ),
        const Text('Estado', style: AppTypography.sectionTitle),
        NoteFacts(
          key: const Key('dispatch_state_facts'),
          dispatchStateFacts(d, assumeDelivered: delivering),
        ),
        const Text('Datos del traslado', style: AppTypography.sectionTitle),
        NoteFacts(dispatchFacts(d)),
        if (invoice != null && widget.onInvoice != null)
          AppButton.ghost(
            key: const Key('dispatch_open_invoice'),
            label: 'Ver la factura Nº ${invoice.number}',
            icon: LucideIcons.receipt,
            onPressed: () => widget.onInvoice!(invoice.id),
          ),
        const Text('Transporte', style: AppTypography.sectionTitle),
        NoteFacts(dispatchTransportFacts(d.transport)),
        const Text('Mercancía', style: AppTypography.sectionTitle),
        for (final line in d.lines)
          AppCard(
            key: Key('dispatch_line_${line.line}'),
            showBorder: true,
            showShadow: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xxs,
              children: [
                Text(line.description, style: AppTypography.cardTitle),
                Text(
                  dispatchLineDetail(line),
                  style: AppTypography.cardDescription,
                ),
              ],
            ),
          ),
        if (dispatchTotalsFacts(d) case final totals when totals.isNotEmpty)
          NoteFacts(key: const Key('dispatch_totals'), totals),
        if (d.signature case final s?)
          Text(
            'Firmado por ${s.signer} el ${formatShortDate(s.signedAt)}.',
            style: AppTypography.cardDescription,
          ),
        InfoBanner.info(
          message: d.withPrices
              ? 'Este documento ampara el traslado de la mercancía. Los '
                    'precios son referenciales, sin IVA: no sustituye a la '
                    'factura.'
              : 'Este documento ampara el traslado de la mercancía: no lleva '
                    'precios ni IVA.',
        ),
        if (canVoid)
          AppButton.destructiveGhost(
            key: const Key('dispatch_void'),
            label: 'Anular',
            icon: LucideIcons.x,
            onPressed: _busy
                ? null
                : () => unawaited(_busyFlight.run(() => _confirmVoid(d))),
          ),
      ],
    );
  }
}

/// La confirmacion de «Marcar entregada»: dice la consecuencia (U22) y
/// devuelve `true` con `pop` si se confirma.
class _ConfirmDeliveredSheet extends StatelessWidget {
  const _ConfirmDeliveredSheet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      const Text(markDeliveredWarning, style: AppTypography.paragraph),
      AppButton.primary(
        key: const Key('dispatch_delivered_confirm'),
        label: 'Marcar entregada',
        icon: LucideIcons.circleCheck,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      AppButton.secondary(
        key: const Key('dispatch_delivered_cancel'),
        label: 'Cancelar',
        onPressed: () => Navigator.of(context).pop(false),
      ),
    ],
  );
}

/// El motivo de la anulacion (obligatorio, una linea, hasta 250): lo
/// devuelve recortado con `pop`.
class _VoidSheet extends StatefulWidget {
  const _VoidSheet({required this.type});

  final DispatchType type;

  @override
  State<_VoidSheet> createState() => _VoidSheetState();
}

class _VoidSheetState extends State<_VoidSheet> {
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Escribe el motivo de la anulación.');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      const Text(
        'El documento anulado se conserva, pero deja de amparar la '
        'mercancía. No se puede deshacer.',
        style: AppTypography.paragraph,
      ),
      AppTextField(
        key: const Key('dispatch_void_reason'),
        label: 'Motivo de la anulación',
        controller: _reason,
        isRequired: true,
        maxLength: dispatchVoidReasonMax,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          FilteringTextInputFormatter.deny(dispatchControlChars),
        ],
        errorText: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      AppButton.error(
        key: const Key('dispatch_void_confirm'),
        label: 'Anular',
        onPressed: _submit,
      ),
      AppButton.secondary(
        key: const Key('dispatch_void_cancel'),
        label: 'Cancelar',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}
