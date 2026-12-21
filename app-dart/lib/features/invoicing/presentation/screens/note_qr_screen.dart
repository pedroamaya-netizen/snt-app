import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/domain/note_qr.dart';
import 'package:seniat/features/invoicing/presentation/note_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_notice_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Lo que dice la pantalla cuando la factura no es de la cuenta (el core
/// responde 404 o el emisor es otro RIF).
const noteQrNotOwnMessage = 'Esta factura no es de tu cuenta.';

/// Revisar y firmar la nota de credito o de debito que armo la web.
///
/// La abre el QR `seniat://app/nota?d=...` ([payload] es el `d`). La nota no
/// se edita: se muestra tal cual y se firma con la llave del telefono (la
/// biometria) o se cierra. Reusa [noteProvider] (la factura, el modulo y el
/// saldo), la hoja [SignSheet] y las filas de la nota normal.
///
/// Una cuenta sin llave del telefono no firma aqui: se le avisa y se le
/// ofrece la pantalla de la nota de la app ([onNoteInApp]), nunca otro modo
/// de firma.
///
/// No navega: [onBack] vuelve, [onDocument] abre la nota emitida,
/// [onCertificate] lleva al certificado y [onNoteInApp] a la nota de la app
/// sobre la factura.
class NoteQrScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const NoteQrScreen({
    required this.payload,
    super.key,
    this.onBack,
    this.onDocument,
    this.onCertificate,
    this.onNoteInApp,
  });

  /// El parametro `d` del enlace, sin interpretar.
  final String? payload;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un documento, con su id (la nota recien emitida).
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Abre la pantalla de la nota de la app sobre la factura y el tipo.
  final void Function(String invoiceId, NoteKind kind)? onNoteInApp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parsed = parseNoteQr(payload);
    if (parsed case NoteQrBad(:final message)) {
      return _problem(
        'No pudimos leer el código',
        message,
        key: const Key('note_qr_invalid'),
      );
    }
    final data = (parsed as NoteQrOk).data;
    final async = ref.watch(noteProvider(data.invoiceId));
    return switch (async) {
      AsyncData(:final value) => _body(data, value),
      AsyncError(:final error) => _loadError(ref, data, error),
      _ => _frame(
        data.kind,
        children: const [
          Center(
            key: Key('note_qr_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }

  Widget _frame(
    NoteKind? kind, {
    required List<Widget> children,
    String? subtitle,
  }) => ProcessScaffold(
    processName: kind?.title ?? 'Nota',
    step: 1,
    totalSteps: 2,
    title: kind?.title ?? 'Nota',
    subtitle: subtitle,
    onBack: onBack,
    children: children,
  );

  Widget _problem(
    String title,
    String message, {
    required Key key,
    NoteKind? kind,
    List<Widget> actions = const [],
  }) => _frame(
    kind,
    children: [
      EmptyStateView(
        key: key,
        icon: LucideIcons.fileText,
        iconColor: AppColors.error,
        title: title,
        message: message,
      ),
      ...actions,
      if (onBack != null)
        AppButton.secondary(
          key: const Key('note_qr_back'),
          label: 'Volver',
          onPressed: onBack,
        ),
    ],
  );

  Widget _loadError(WidgetRef ref, NoteQrData data, Object error) {
    final failure = failureOf(error);
    if (failure is NotFoundFailure) {
      return _problem(
        'No se puede firmar esta nota',
        noteQrNotOwnMessage,
        key: const Key('note_qr_not_own'),
        kind: data.kind,
      );
    }
    return _frame(
      data.kind,
      children: [
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: 'No pudimos cargar la factura',
          message: failure.message,
        ),
        AppButton.primary(
          key: const Key('note_qr_retry'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(noteProvider(data.invoiceId)),
        ),
      ],
    );
  }

  Widget _body(NoteQrData data, NoteFormData form) {
    final invoice = form.invoice;
    final kind = data.kind;
    if (invoice.type != FiscalDocumentType.invoice) {
      return _problem(
        'No se puede firmar esta nota',
        'El código no apunta a una factura.',
        key: const Key('note_qr_not_invoice'),
        kind: kind,
      );
    }
    if (!form.ownInvoice) {
      return _problem(
        'No se puede firmar esta nota',
        noteQrNotOwnMessage,
        key: const Key('note_qr_not_own'),
        kind: kind,
      );
    }
    if (invoice.status == FiscalDocumentStatus.annulled) {
      return _problem(
        'No se puede firmar esta nota',
        'Esta factura ya está anulada.',
        key: const Key('note_qr_annulled'),
        kind: kind,
      );
    }
    if (form.deviceCertificateStatus == null) {
      return _frame(
        kind,
        subtitle: 'Sobre la factura Nº ${invoice.number}',
        children: [
          const InfoBanner.warning(
            key: Key('note_qr_no_phone_key'),
            title: 'Tu cuenta no firma con el teléfono',
            message:
                'Este código es para cuentas con la llave del teléfono. '
                'Emite la nota desde la app, con tu clave.',
          ),
          AppButton.primary(
            key: const Key('note_qr_open_note'),
            label: 'Ir a la nota de la app',
            onPressed: () => onNoteInApp?.call(invoice.id, kind),
          ),
        ],
      );
    }
    if (form.deviceCertificateStatus != CertificateStatus.active) {
      return _frame(
        kind,
        subtitle: 'Sobre la factura Nº ${invoice.number}',
        children: [
          const InfoBanner.warning(
            key: Key('note_qr_phone_not_active'),
            title: 'El certificado de tu teléfono no está activo',
            message:
                'La nota se firma con la llave del teléfono y el core no la '
                'acepta mientras el certificado no esté activo.',
          ),
          AppButton.primary(
            key: const Key('note_qr_certificate'),
            label: 'Ver el certificado',
            icon: LucideIcons.shieldCheck,
            onPressed: onCertificate,
          ),
        ],
      );
    }
    if (!form.certificateActive) {
      return _frame(
        kind,
        subtitle: 'Sobre la factura Nº ${invoice.number}',
        children: [
          const InfoBanner.info(
            key: Key('note_qr_no_certificate'),
            title: 'Necesitas tu certificado de facturación',
            message:
                'La nota se firma con el certificado, igual que una factura. '
                'Cuando lo tengas activo, vuelve aquí.',
          ),
          AppButton.primary(
            key: const Key('note_qr_certificate_server'),
            label: 'Ver el certificado',
            icon: LucideIcons.shieldCheck,
            onPressed: onCertificate,
          ),
        ],
      );
    }
    final review = noteItemsFromQr(invoice, data);
    if (review is NoteQrItemsRejected) {
      return _problem(
        'No se puede firmar esta nota',
        review.message,
        key: const Key('note_qr_mismatch'),
        kind: kind,
      );
    }
    return _Review(
      key: ValueKey(data.key),
      data: data,
      form: form,
      review: review as NoteQrItemsOk,
      onBack: onBack,
      onDocument: onDocument,
    );
  }
}

class _Review extends ConsumerStatefulWidget {
  const _Review({
    required this.data,
    required this.form,
    required this.review,
    required this.onBack,
    required this.onDocument,
    super.key,
  });

  final NoteQrData data;
  final NoteFormData form;
  final NoteQrItemsOk review;
  final VoidCallback? onBack;
  final ValueChanged<String>? onDocument;

  @override
  ConsumerState<_Review> createState() => _ReviewState();
}

class _ReviewState extends ConsumerState<_Review> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  FiscalDocument? _issued;

  FiscalDocument get _invoice => widget.form.invoice;
  NoteKind get _kind => widget.data.kind;
  String get _client => nameForSentence(_invoice.receiver.name);

  Future<void> _sign() async {
    final notifier = ref.read(noteProvider(widget.data.invoiceId).notifier);
    final data = widget.data;
    final review = widget.review;
    final document = await SignSheet.show(
      context,
      requiresKey: false,
      title: 'Firmar la ${_kind.title.toLowerCase()}',
      rows: [
        ('Documento', _kind.title),
        ('Sobre la factura', 'Nº ${_invoice.number}'),
        ('Cliente', _client),
        ('Total', formatCents(review.totalCents)),
      ],
      onBiometrics: () => notifier.confirmBiometrics(_kind),
      onSign: (_) => notifier.issueFromQr(data: data, review: review),
    );
    if (document != null && mounted) setState(() => _issued = document);
  }

  @override
  Widget build(BuildContext context) {
    if (_issued case final issued?) return _done(issued);
    final data = widget.data;
    final review = widget.review;
    final credit = _kind == NoteKind.credit;
    return ProcessScaffold(
      processName: _kind.title,
      step: 1,
      totalSteps: 2,
      title: '${_kind.title}, factura Nº ${_invoice.number}',
      onBack: widget.onBack,
      children: [
        InfoBanner.warning(
          key: const Key('note_qr_notice'),
          title: 'Revisa antes de firmar',
          message:
              'La nota viene de la web y no se puede cambiar aquí. Firmada, '
              'le llega de inmediato a $_client.',
        ),
        NoteFacts([
          ('Factura', 'Nº ${_invoice.number}'),
          ('Nº de control', _invoice.controlNumber ?? ''),
          ('Fecha', formatShortDate(_invoice.issuedAt)),
          ('Cliente', _client),
          if (data.adjustmentType case final type?)
            ('Tipo de ajuste', type.label),
          ('Motivo', data.reason),
        ]),
        const Text('Ítems que se ajustan', style: AppTypography.sectionTitle),
        if (data.annulment)
          const Text(
            'Se anulan todos los ítems de la factura.',
            style: AppTypography.cardDescription,
          ),
        NoteFacts(
          key: const Key('note_qr_items'),
          [
            for (final item in review.items)
              (
                item.quantity == 1
                    ? item.description
                    : '${item.description} x ${formatQuantity(item.quantity)}',
                formatCents(item.amountCents),
              ),
          ],
        ),
        const Text('Resumen', style: AppTypography.sectionTitle),
        NoteFacts(
          key: const Key('note_qr_summary'),
          review.pricesIncludeVat
              ? [('Total con IVA', formatCents(review.totalCents))]
              : noteSummaryRows(review.items, credit: credit),
          strongLast: true,
        ),
        AppButton.primary(
          key: const Key('note_qr_sign'),
          label: 'Firmar y emitir',
          icon: LucideIcons.shieldCheck,
          onPressed: () => unawaited(_signing.run(_sign)),
        ),
      ],
    );
  }

  Widget _done(FiscalDocument issued) {
    final title = _kind.title;
    return InvoicingResultView(
      processName: title,
      totalSteps: 2,
      onClose: widget.onBack,
      title: '$title emitida',
      amountCents: issued.totals.total,
      message:
          'La firmamos con tu certificado y se la enviamos a '
          '$_client.',
      actions: [
        AppButton.primary(
          key: const Key('note_qr_view'),
          label: 'Ver la nota',
          onPressed: () => widget.onDocument?.call(issued.id),
        ),
        if (widget.onBack != null)
          AppButton.secondary(
            key: const Key('note_qr_done_back'),
            label: 'Cerrar',
            onPressed: widget.onBack,
          ),
      ],
      children: [
        ReceiverNoticeBanner(document: issued),
        NoteFacts([
          ('$title Nº', issued.number),
          ('Nº de control', issued.controlNumber ?? ''),
          ('Sobre la factura', 'Nº ${_invoice.number}'),
          ('Total', formatCents(issued.totals.total)),
        ]),
      ],
    );
  }
}
