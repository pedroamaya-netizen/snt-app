import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart';
import 'package:seniat/features/invoicing/domain/note_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/note_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/credit_balance_bar.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_lines_picker.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_notice_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

export 'package:seniat/features/invoicing/domain/entities/fiscal_note.dart'
    show NoteKind;

/// Nota de credito o de debito sobre una factura propia.
///
/// Es el `Nota.tsx` del prototipo web, en dos pasos (motivo y monto, revisa
/// y firma) y el resultado. La de credito pide el tipo de ajuste y el motivo
/// en texto libre; la de debito, uno de sus motivos fijos. La firma es la
/// hoja compartida [SignSheet]: el core verifica la clave del certificado en
/// cada nota.
///
/// No navega: [onBack] vuelve, [onDocument] abre la nota emitida y
/// [onCertificate] lleva a la pantalla del certificado.
class NoteScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const NoteScreen({
    required this.documentId,
    required this.kind,
    super.key,
    this.onBack,
    this.onDocument,
    this.onCertificate,
  });

  /// Id de la factura del core que se ajusta.
  final String documentId;

  /// Si es nota de credito o de debito.
  final NoteKind kind;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un documento, con su id (la nota recien emitida).
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(noteProvider(documentId));
    return switch (async) {
      AsyncData(:final value) => _body(value),
      AsyncError(:final error) => _frame(
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar la factura',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('note_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(noteProvider(documentId)),
          ),
        ],
      ),
      _ => _frame(
        children: const [
          Center(
            key: Key('note_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }

  Widget _frame({
    required List<Widget> children,
    String? subtitle,
  }) => ProcessScaffold(
    processName: kind.title,
    step: 1,
    totalSteps: 2,
    title: kind.title,
    subtitle: subtitle,
    onBack: onBack,
    children: children,
  );

  Widget _body(NoteFormData data) {
    final invoice = data.invoice;
    if (!data.ownInvoice || invoice.status == FiscalDocumentStatus.annulled) {
      return _frame(
        children: [
          const EmptyStateView(
            icon: LucideIcons.fileText,
            title: 'No se puede emitir esta nota',
            message: 'Las notas se emiten sobre una factura tuya.',
          ),
          if (onBack != null)
            AppButton.secondary(
              key: const Key('note_back'),
              label: 'Volver',
              onPressed: onBack,
            ),
        ],
      );
    }
    if (!data.certificateActive) {
      return _frame(
        subtitle: 'Sobre la factura Nº ${invoice.number}',
        children: [
          const InfoBanner.info(
            key: Key('note_no_certificate'),
            title: 'Necesitas tu certificado de facturación',
            message:
                'La nota se firma con el certificado, igual que una factura. '
                'Cuando lo tengas activo, vuelve aquí.',
          ),
          AppButton.primary(
            key: const Key('note_certificate'),
            label: 'Ver el certificado',
            icon: LucideIcons.shieldCheck,
            onPressed: onCertificate,
          ),
        ],
      );
    }
    return _NoteForm(
      key: ValueKey('${documentId}_${kind.name}'),
      data: data,
      documentId: documentId,
      kind: kind,
      onBack: onBack,
      onDocument: onDocument,
    );
  }
}

class _NoteForm extends ConsumerStatefulWidget {
  const _NoteForm({
    required this.data,
    required this.documentId,
    required this.kind,
    required this.onBack,
    required this.onDocument,
    super.key,
  });

  final NoteFormData data;
  final String documentId;
  final NoteKind kind;
  final VoidCallback? onBack;
  final ValueChanged<String>? onDocument;

  @override
  ConsumerState<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends ConsumerState<_NoteForm> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  /// La hora del borrador en la vista previa. Fija: con `DateTime.now()` en
  /// cada reconstruccion el PDF de la vista se regeneraria sin parar.
  late final DateTime _previewAt = DateTime.now();

  static const _totalSteps = 2;

  /// El motivo fijo de la nota de debito.
  late String _debitReason = widget.kind.reasons.firstOrNull ?? '';

  /// El tipo de ajuste de la nota de credito; obligatorio, sin valor
  /// inicial para que la persona lo elija.
  NoteAdjustmentType? _adjustmentType;

  /// El motivo libre de la nota de credito.
  final TextEditingController _reasonText = TextEditingController();

  /// Valida el tipo y el motivo de la nota de credito al continuar.
  final GlobalKey<FormState> _reasonForm = GlobalKey<FormState>();

  /// Las lineas de la factura que se pueden ajustar.
  late final List<FiscalDocumentLine> _lines = noteSelectableLines(_invoice);

  /// Numeros de las lineas marcadas, en el orden de la factura.
  final Set<int> _selected = {};

  /// La cantidad y el precio escritos de cada linea marcada.
  final Map<int, NoteLineDraft> _drafts = {};
  int _step = 1;
  bool _showErrors = false;
  bool _confirmed = false;
  FiscalDocument? _issued;

  FiscalDocument get _invoice => widget.data.invoice;
  bool get _credit => widget.kind == NoteKind.credit;
  String get _client => nameForSentence(_invoice.receiver.name);

  /// El motivo que viaja y se firma.
  String get _reason =>
      _credit ? noteReasonText(_reasonText.text) : _debitReason;

  /// El tipo de ajuste que viaja y se firma; `null` en la de debito.
  NoteAdjustmentType? get _type => _credit ? _adjustmentType : null;

  @override
  void dispose() {
    _reasonText.dispose();
    for (final draft in _drafts.values) {
      draft.dispose();
    }
    super.dispose();
  }

  /// Los items de la nota: uno por linea marcada, con su cantidad y el
  /// precio de cada uno.
  List<ContingencyItem> get _items => [
    for (final line in _lines)
      if (_selected.contains(line.line))
        if (_drafts[line.line] case final draft?)
          ?noteItemOf(
            line,
            quantity: draft.quantityValue,
            priceCents: draft.priceCents,
          ),
  ];

  bool get _linesValid =>
      _selected.isNotEmpty &&
      _lines.where((l) => _selected.contains(l.line)).every((l) {
        final draft = _drafts[l.line];
        return draft != null &&
            noteLineError(
                  widget.kind,
                  l,
                  draft.quantityValue,
                  draft.priceCents,
                ) ==
                null;
      });

  void _toggle(FiscalDocumentLine line, {required bool selected}) {
    setState(() {
      if (selected) {
        _selected.add(line.line);
        _drafts.putIfAbsent(
          line.line,
          () => NoteLineDraft.initial(widget.kind, line),
        );
      } else {
        _selected.remove(line.line);
      }
    });
  }

  void _continue({required bool exceeds}) {
    setState(() => _showErrors = true);
    // Se valida siempre, para marcar todos los problemas a la vez.
    final reasonValid = _reasonForm.currentState?.validate() ?? true;
    if (!reasonValid || !_linesValid || exceeds) return;
    setState(() {
      _showErrors = false;
      _step = 2;
    });
  }

  void _backToFirst() => setState(() {
    _step = 1;
    _confirmed = false;
    _showErrors = false;
  });

  Future<void> _sign(ContingencyTotals totals) async {
    final notifier = ref.read(noteProvider(widget.documentId).notifier);
    final items = _items;
    final reason = _reason;
    final type = _type;
    final kind = widget.kind;
    // Con certificado del telefono la nota se firma con la llave (huella o
    // rostro), igual que la factura; sin el, con la clave.
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    final document = await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la ${kind.title.toLowerCase()}',
      rows: [
        ('Documento', kind.title),
        ('Sobre la factura', 'Nº ${_invoice.number}'),
        ('Cliente', _client),
        ('Total', formatCents(totals.totalCents)),
      ],
      onBiometrics: () => notifier.confirmBiometrics(kind),
      onSign: (key) => notifier.issue(
        kind: kind,
        reason: reason,
        items: items,
        key: key,
        adjustmentType: type,
      ),
    );
    if (document != null && mounted) setState(() => _issued = document);
  }

  @override
  Widget build(BuildContext context) {
    if (_issued case final issued?) return _done(issued);
    final totals = computeTotals(_items);
    final exceeds = _credit && totals.totalCents > widget.data.availableCents;
    return ProcessScaffold(
      processName: widget.kind.title,
      step: _step,
      totalSteps: _totalSteps,
      title: '${widget.kind.title}, factura Nº ${_invoice.number}',
      onBack: _step == 2 ? _backToFirst : widget.onBack,
      children: _step == 1 ? _first(totals, exceeds) : _second(totals),
    );
  }

  // ─── 1, motivo y monto ───────────────────────────────────────────────────

  List<Widget> _first(ContingencyTotals totals, bool exceeds) {
    final data = widget.data;
    return [
      Text(
        _credit
            ? 'Si facturaste de más: decía 100 y eran 50, la nota es por 50. '
                  'Tu cliente queda con un crédito a favor.'
            : 'Si facturaste de menos: decía 100 y eran 150, la nota es por '
                  '50. Es un cobro adicional al cliente.',
        style: AppTypography.paragraph,
      ),
      const Text('Factura que se ajusta', style: AppTypography.sectionTitle),
      NoteFacts([
        ('Factura', 'Nº ${_invoice.number}'),
        ('Nº de control', _invoice.controlNumber ?? ''),
        ('Fecha', formatShortDate(_invoice.issuedAt)),
        ('Cliente', _client),
        ('Total', formatCents(_invoice.totals.total)),
      ]),
      if (_credit)
        CreditBalanceBar(
          totalCents: _invoice.totals.total,
          creditedCents: data.creditedCents,
          thisNoteCents: totals.totalCents,
        ),
      if (_credit) _creditReason() else _reasonSelector(),
      const Text('Ítems que se ajustan', style: AppTypography.sectionTitle),
      Text(
        _credit
            ? 'Marca los ítems de la factura y escribe cuánto se acredita de '
                  'cada uno, sin IVA. El IVA se calcula solo.'
            : 'Marca los ítems de la factura y escribe cuánto se cobra de más '
                  'de cada uno, sin IVA. El IVA se calcula solo.',
        style: AppTypography.cardDescription,
      ),
      NoteLinesPicker(
        key: const Key('note_lines'),
        kind: widget.kind,
        lines: _lines,
        selected: _selected,
        drafts: _drafts,
        showErrors: _showErrors,
        onToggle: _toggle,
        onChanged: () => setState(() {}),
      ),
      if (exceeds)
        InfoBanner.error(
          key: const Key('note_exceeds'),
          title: 'Supera lo que se puede acreditar',
          message:
              'El máximo para esta factura es '
              '${formatCents(data.availableCents)}'
              '${data.creditedCents > 0 ? '; ya se acreditaron '
                        '${formatCents(data.creditedCents)}' : ''}.',
        ),
      const Text('Resumen', style: AppTypography.sectionTitle),
      NoteFacts(
        noteSummaryRows(_items, credit: _credit),
        strongLast: true,
      ),
      AppButton.primary(
        key: const Key('note_continue'),
        label: 'Continuar',
        showArrow: true,
        onPressed: () => _continue(exceeds: exceeds),
      ),
    ];
  }

  /// El `Selector` «Motivo del ajuste» del prototipo: las opciones suben en
  /// una hoja inferior. Solo la nota de debito.
  Widget _reasonSelector() => CatalogSelectField(
    fieldKey: 'note_reason',
    label: 'Motivo del ajuste',
    placeholder: 'Elige el motivo',
    options: [
      for (final reason in widget.kind.reasons)
        CatalogOption(code: reason, label: reason),
    ],
    value: CatalogOption(code: _debitReason, label: _debitReason),
    onChanged: (option) => setState(() => _debitReason = option.code),
    onRetry: () {},
  );

  /// El tipo de ajuste y el motivo libre de la nota de credito, los dos
  /// obligatorios. El motivo va en una sola linea: un salto de linea se
  /// confundiria con los items en el texto que se firma.
  Widget _creditReason() {
    final length = _reasonText.text.length;
    final type = _adjustmentType;
    return Form(
      key: _reasonForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          CatalogSelectField(
            fieldKey: 'note_adjustment_type',
            label: 'Tipo de ajuste',
            placeholder: 'Elige el tipo de ajuste',
            options: [
              for (final t in NoteAdjustmentType.values)
                CatalogOption(code: t.code, label: t.label),
            ],
            value: type == null
                ? null
                : CatalogOption(code: type.code, label: type.label),
            onChanged: (option) => setState(
              () => _adjustmentType = NoteAdjustmentType.fromCode(option.code),
            ),
            onRetry: () {},
          ),
          AppTextField(
            key: const Key('note_reason_text'),
            label: 'Motivo',
            hint: 'Cuéntale a tu cliente por qué se ajusta la factura',
            controller: _reasonText,
            isRequired: true,
            maxLines: 3,
            maxLength: noteReasonMaxLength,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
            ],
            helperText: '$length/$noteReasonMaxLength caracteres',
            validator: (value) => noteReasonError(value ?? ''),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
    );
  }

  // ─── 2, revisa y firma ───────────────────────────────────────────────────

  List<Widget> _second(ContingencyTotals totals) => [
    InfoBanner.warning(
      title: 'Revisa antes de firmar',
      message:
          'Firmada, la nota no se puede cambiar y le llega de inmediato a '
          '$_client.',
    ),
    InvoicePdfView(
      key: const Key('note_preview'),
      document: noteDraftDocument(
        invoice: _invoice,
        kind: widget.kind,
        reason: _reason,
        adjustmentType: _type,
        items: _items,
        now: _previewAt,
        issuerVatCondition: widget.data.issuerVatCondition,
      ),
    ),
    AppCheckbox(
      key: const Key('note_confirm'),
      value: _confirmed,
      onChanged: (value) => setState(() => _confirmed = value),
      label: 'Confirmo que el motivo y los montos son correctos.',
    ),
    AppButton.primary(
      key: const Key('note_sign'),
      label: 'Firmar y emitir',
      icon: LucideIcons.shieldCheck,
      onPressed: _confirmed
          ? () => unawaited(_signing.run(() => _sign(totals)))
          : null,
    ),
  ];

  // ─── resultado ───────────────────────────────────────────────────────────

  Widget _done(FiscalDocument issued) {
    final title = widget.kind.title;
    return InvoicingResultView(
      processName: title,
      totalSteps: _totalSteps,
      onClose: widget.onBack,
      title: '$title emitida',
      amountCents: issued.totals.total,
      message:
          'La firmamos con tu certificado y se la enviamos a '
          '$_client.',
      actions: [
        AppButton.primary(
          key: const Key('note_view'),
          label: 'Ver la nota',
          onPressed: () => widget.onDocument?.call(issued.id),
        ),
        AppButton.secondary(
          key: const Key('note_done_back'),
          label: 'Volver a la factura',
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
