import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/lookup_progress.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_qr.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/presentation/catalog_items_host.dart';
import 'package:seniat/features/invoicing/presentation/certificate_gate.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/document_draft_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_summary_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/payment_terms_fields.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_address_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_notice_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Lo que dice la pantalla ante el codigo del propio contribuyente.
const quickChargeOwnCode =
    'Es tu propio código. No puedes facturarte a ti mismo.';

enum _Phase { typing, looking, problem, manual, form, review, done }

/// Facturar con QR: el `cobrar` y el `emitida` del prototipo (`FacturarQR`),
/// con el `rif` para quien teclea el RIF.
///
/// Recibe el RIF del cliente que leyo el lector ([rif]) o, sin el, pide
/// escribirlo. Busca al cliente en el registro (si el SENIAT no lo conoce,
/// se escribe su nombre), pide los items y la forma de pago, muestra la
/// revision y firma con [SignSheet]: el core crea la proforma y la convierte,
/// con el mismo `DocumentDraftNotifier` (`proforma: false`) del asistente.
///
/// No navega: [onBack] vuelve, [onScan] abre el lector (para otro cliente),
/// [onDocument] abre el documento emitido, [onCertificate] lleva al
/// certificado y [onHome] al inicio de facturacion.
class QuickChargeScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const QuickChargeScreen({
    super.key,
    this.rif,
    this.onBack,
    this.onScan,
    this.onDocument,
    this.onCertificate,
    this.onHome,
  });

  /// RIF del cliente que leyo el lector. Sin el, se pide escribirlo.
  final String? rif;

  /// Que hacer al volver desde el primer paso.
  final VoidCallback? onBack;

  /// Abre el lector del codigo de un cliente.
  final VoidCallback? onScan;

  /// Abre un documento, con su id.
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Vuelve al inicio de facturacion.
  final VoidCallback? onHome;

  @override
  ConsumerState<QuickChargeScreen> createState() => _QuickChargeScreenState();
}

class _QuickChargeScreenState extends ConsumerState<QuickChargeScreen>
    with CatalogItemsHost<QuickChargeScreen> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  /// La hora del borrador en la vista previa. Fija: con `DateTime.now()` en
  /// cada reconstruccion el PDF de la vista se regeneraria sin parar.
  late final DateTime _previewAt = DateTime.now();

  static const _name = 'Nueva factura';
  static const _totalSteps = 3;
  static const _defaultConcept = 'Venta de mercancía';

  final _rif = TextEditingController();
  bool _scanUnresolved = false;
  final _manualName = TextEditingController();
  String _rifType = 'V';
  String? _rifError;

  /// Si hay una consulta del RIF en curso. No va en el estado visible: la
  /// fase `looking` ya lo pinta.
  bool _searching = false;

  late _Phase _phase = widget.rif == null ? _Phase.typing : _Phase.looking;
  String? _problem;
  String? _retryRif;
  String? _manualRif;

  /// El RIF que se esta consultando, para decirlo en el aviso de carga.
  String? _lookingRif;
  FiscalParty? _client;

  /// Domicilio fiscal del cliente persona juridica (08/12), precargado con el
  /// del registro y editable. A una persona natural no se le pide.
  final _clientAddress = TextEditingController();
  String? _addressError;

  late List<ContingencyItemDraft> _drafts = [_newDraft(first: true)];
  int _nextId = 0;
  PaymentForm _payForm = PaymentForm.bolivares;
  PaymentCondition _condition = PaymentCondition.cash;
  int _days = defaultCreditDays;

  /// Lo pagado en divisas del pago mixto, en dolares.
  final _foreignPaid = TextEditingController();
  FiscalDocument? _done;

  @override
  void initState() {
    super.initState();
    final rif = widget.rif;
    if (rif != null) unawaited(_resolveScanned(rif));
  }

  @override
  void dispose() {
    _rif.dispose();
    _manualName.dispose();
    _clientAddress.dispose();
    _foreignPaid.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  ContingencyItemDraft _newDraft({bool first = false}) {
    final draft = ContingencyItemDraft(id: _nextId++);
    if (first) draft.description.text = _defaultConcept;
    return draft;
  }

  @override
  List<ContingencyItemDraft> get catalogItems => _drafts;

  @override
  ContingencyItemDraft newBlankItem() => _newDraft(first: true);

  @override
  int nextItemId() => _nextId++;

  /// La tasa BCV de la moneda en que un producto del catalogo guarda su
  /// precio: sale del contexto cargado (`null` si hoy no hay).
  @override
  ExchangeRate? catalogRateOf(String currency) => referenceRateOf(
    currency,
    ref.read(documentDraftProvider(false)).value?.referenceChoices ?? const [],
  );

  /// El concepto propuesto cuenta como vacio: «Buscar en mi catálogo» lo
  /// reemplaza.
  @override
  bool isBlankItem(ContingencyItemDraft item) =>
      item.origin == null &&
      item.priceCents <= 0 &&
      (item.description.text.trim().isEmpty ||
          item.description.text == _defaultConcept);

  DocumentDraftNotifier get _notifier =>
      ref.read(documentDraftProvider(false).notifier);

  // ─── el cliente ──────────────────────────────────────────────────────────

  /// El RIF que trajo el lector: se descarta el propio y el mal formado antes
  /// de buscarlo.
  Future<void> _resolveScanned(String rif) async {
    final String own;
    try {
      own = (await ref.read(documentDraftProvider(false).future)).ownTaxId;
    } on Object {
      // Sin datos de la cuenta no se puede descartar el RIF propio: se
      // reintenta cuando el asistente cargue («Reintentar»).
      _scanUnresolved = true;
      return;
    }
    if (!mounted) return;
    if (taxIdProblem(rif) != null) {
      _fail(invoiceQrRejection);
    } else if (normalizeTaxId(rif) == rawRif(own)) {
      _fail(quickChargeOwnCode);
    } else {
      await _resolve(rif, typed: false);
    }
  }

  void _fail(String message, {String? retry}) => setState(() {
    _problem = message;
    _retryRif = retry;
    _phase = _Phase.problem;
  });

  Future<void> _search() async {
    // Solo se busca desde el campo: un segundo toque que llega antes de
    // redibujar (la fase ya cambio) no repite la consulta.
    if (_phase != _Phase.typing) return;
    final rif = clientTaxIdOf(_rifType, _rif.text);
    final problem = _rif.text.isEmpty
        ? 'Escribe el RIF o la cédula del cliente.'
        : taxIdProblem(rif);
    if (problem != null) {
      setState(() => _rifError = problem);
      return;
    }
    await _resolve(rif, typed: true);
  }

  Future<void> _resolve(String rif, {required bool typed}) async {
    // Un doble toque en «Buscar», o el boton y «Buscar» del teclado en el
    // mismo cuadro, no disparan dos consultas.
    if (_searching) return;
    _searching = true;
    setState(() {
      _lookingRif = rif;
      _phase = _Phase.looking;
      _rifError = null;
      _problem = null;
    });
    final Result<FiscalParty> result;
    try {
      result = await _notifier.lookupClient(rif);
    } finally {
      _searching = false;
    }
    if (!mounted) return;
    setState(() {
      switch (result) {
        case Success(:final value):
          _client = value;
          _clientAddress.text = value.address ?? '';
          _addressError = null;
          _phase = _Phase.form;
        case Error(:final failure):
          if (failure is NotFoundFailure) {
            _manualRif = normalizeTaxId(rif);
            _manualName.clear();
            _phase = _Phase.manual;
          } else if (typed) {
            _phase = _Phase.typing;
            if (failure is ValidationFailure) {
              _rifError = failure.message;
            } else {
              _problem = failure.message;
              _retryRif = rif;
            }
          } else {
            _problem = failure.message;
            _retryRif = failure is ValidationFailure ? null : rif;
            _phase = _Phase.problem;
          }
      }
    });
  }

  void _useManualClient() {
    final rif = _manualRif;
    final name = _manualName.text.trim();
    if (rif == null || name.isEmpty) return;
    setState(() {
      _client = FiscalParty(taxId: rif, name: name, special: false);
      _clientAddress.clear();
      _addressError = null;
      _manualRif = null;
      _phase = _Phase.form;
    });
  }

  // ─── la factura ──────────────────────────────────────────────────────────

  List<ContingencyItem> get _items => [
    for (final d in _drafts)
      ContingencyItem(
        description: d.description.text.trim().isEmpty
            ? 'Venta'
            : d.description.text.trim(),
        quantity: d.quantityValue,
        priceCents: d.priceCents,
        vat: d.vat,
      ),
  ];

  bool get _complete => _drafts.every((d) => d.priceCents > 0);

  ProformaRequest _request(DraftContext context) => ProformaRequest(
    issuer: context.issuer,
    receiver: receiverWithAddress(_client!, _clientAddress.text),
    place: defaultPlace,
    items: _items,
    form: _payForm,
    condition: _condition,
    creditDays: _condition == PaymentCondition.credit ? _days : null,
    bcvRate: context.exchangeRate?.rate,
    foreignPaidCents: _payForm == PaymentForm.mixed
        ? usdCentsOf(_foreignPaid.text)
        : null,
  );

  void _anotherClient() {
    _notifier.resetPending();
    for (final d in _drafts) {
      d.dispose();
    }
    setState(() {
      _drafts = [_newDraft(first: true)];
      _payForm = PaymentForm.bolivares;
      _foreignPaid.clear();
      _condition = PaymentCondition.cash;
      _days = defaultCreditDays;
      _client = null;
      _clientAddress.clear();
      _addressError = null;
      _done = null;
      _phase = _Phase.typing;
    });
    widget.onScan?.call();
  }

  Future<void> _sign(DraftContext context) async {
    final request = _request(context);
    final totals = computeTotals(request.items);
    final igtf = requestIgtfCents(request, totals.totalCents);
    final notifier = _notifier;
    final usage = catalogUsage;
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    final invoice = await SignSheet.show(
      this.context,
      title: 'Firmar la factura',
      rows: [
        ('Para', nameForSentence(request.receiver.name)),
        (
          igtf > 0 ? 'Total con IGTF' : 'Total',
          formatCents(totals.totalCents + igtf),
        ),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.signInvoice(request, key),
      requiresKey: !device,
    );
    if (invoice != null) recordCatalogUsage(usage);
    if (invoice != null && mounted) {
      setState(() {
        _done = invoice;
        _phase = _Phase.done;
      });
    }
  }

  /// Vuelve al formulario. No olvida la proforma creada: si se firma otra
  /// vez, el notifier decide si la reusa, la recupera o crea otra.
  void _toForm() => setState(() => _phase = _Phase.form);

  /// «Revisar la factura»: antes, el domicilio del cliente persona juridica.
  void _toReview() {
    final problem = receiverAddressProblem(
      _client!.taxId,
      _clientAddress.text,
    );
    setState(() {
      _addressError = problem;
      if (problem == null) _phase = _Phase.review;
    });
  }

  // ─── armado ──────────────────────────────────────────────────────────────

  ProcessScaffold _frame({
    required List<Widget> children,
    required int step,
    String? title,
    String? subtitle,
    VoidCallback? onBack,
    bool showsStepLabel = true,
  }) => ProcessScaffold(
    processName: _name,
    step: step,
    totalSteps: _totalSteps,
    title: title ?? _name,
    subtitle: subtitle,
    onBack: onBack ?? widget.onBack,
    showsStepLabel: showsStepLabel,
    children: children,
  );

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(documentDraftProvider(false));
    ref.listen(documentDraftProvider(false), (_, next) {
      final scanned = widget.rif;
      if (_scanUnresolved && scanned != null && next is AsyncData) {
        _scanUnresolved = false;
        unawaited(_resolveScanned(scanned));
      }
    });
    return switch (async) {
      AsyncData(:final value) => _body(value),
      AsyncError(:final error) => _frame(
        step: 1,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos preparar la factura',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('qc_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(documentDraftProvider(false)),
          ),
        ],
      ),
      _ => _frame(
        step: 1,
        children: const [
          Center(key: Key('qc_loading'), child: CircularProgressIndicator()),
        ],
      ),
    };
  }

  Widget _body(DraftContext context) {
    if (!context.certificateActive) {
      final texts = certificateGateTexts(context, proforma: false);
      return _frame(
        step: 1,
        title: texts.title,
        subtitle: texts.subtitle,
        showsStepLabel: false,
        children: [
          AppButton.primary(
            key: const Key('qc_certificate'),
            label: texts.button,
            icon: LucideIcons.shieldCheck,
            onPressed: widget.onCertificate,
          ),
        ],
      );
    }
    return switch (_phase) {
      _Phase.typing => _typing(),
      _Phase.looking => _looking(),
      _Phase.problem => _problemView(),
      _Phase.manual => _manual(),
      _Phase.form => _form(context),
      _Phase.review => _review(context),
      _Phase.done => _result(_done!),
    };
  }

  // ─── 1, escanear o escribir ──────────────────────────────────────────────

  /// El `EscribirRif` del prototipo.
  Widget _typing() => _frame(
    step: 1,
    title: 'Escribe el RIF o la cédula del cliente',
    subtitle: 'Lo buscamos en el registro del SENIAT.',
    children: [
      DocumentNumberField(
        typeKey: const Key('qc_rif_type'),
        numberKey: const Key('qc_rif'),
        label: 'RIF o cédula del cliente',
        type: _rifType,
        types: const ['V', 'E', 'J', 'P', 'G', 'C'],
        hint: '123456789',
        helperText: 'El RIF con sus 9 dígitos, o la cédula (V o E).',
        controller: _rif,
        errorText: _rifError,
        textInputAction: TextInputAction.search,
        onTypeChanged: (type) => setState(() {
          _rifType = type;
          _rifError = null;
        }),
        onChanged: (_) => setState(() {
          _rifError = null;
          _problem = null;
        }),
        onSubmitted: (_) => unawaited(_search()),
      ),
      if (_problem case final problem?)
        InfoBanner.error(
          key: const Key('qc_error'),
          title: 'No pudimos buscar el RIF',
          message: problem,
        ),
      AppButton.primary(
        key: const Key('qc_search'),
        label: 'Buscar',
        icon: LucideIcons.search,
        onPressed: () => unawaited(_search()),
      ),
      AppTextLink(
        key: const Key('qc_prefer_scan'),
        label: 'Prefiero escanear su código',
        onPressed: widget.onScan,
      ),
    ],
  );

  Widget _looking() => _frame(
    step: 1,
    title: 'Leyendo los datos del cliente…',
    children: [
      LookupProgress(
        key: const Key('qc_looking'),
        subject: _lookingRif ?? widget.rif ?? '',
      ),
    ],
  );

  /// Un codigo que no sirve (el propio, mal formado) o una busqueda que
  /// fallo: el aviso y la salida, como el escaner del prototipo con su error.
  Widget _problemView() => _frame(
    step: 1,
    title: 'Escanea el código del cliente',
    subtitle: 'Lo abre en su app, en «Mi código para facturas».',
    children: [
      InfoBanner.error(
        key: const Key('qc_error'),
        title: 'No pudimos usar el código',
        message: _problem ?? invoiceQrRejection,
      ),
      if (_retryRif case final rif?)
        AppButton.primary(
          key: const Key('qc_retry_lookup'),
          label: 'Reintentar',
          onPressed: () => unawaited(_resolve(rif, typed: false)),
        ),
      AppButton.secondary(
        key: const Key('qc_scan_again'),
        label: 'Escanear otro código',
        icon: LucideIcons.scanLine,
        onPressed: widget.onScan,
      ),
      AppTextLink(
        key: const Key('qc_type_instead'),
        label: 'Escribir el RIF',
        onPressed: () => setState(() => _phase = _Phase.typing),
      ),
    ],
  );

  /// El RIF que el registro no conoce: se escribe el nombre, como en el
  /// asistente.
  Widget _manual() => _frame(
    step: 1,
    title: 'Datos del cliente',
    children: [
      InfoBanner.info(
        key: const Key('qc_manual'),
        message:
            'No pudimos consultar los datos del RIF $_manualRif. Escribe el '
            'nombre o la razón social de tu cliente para seguir.',
      ),
      AppTextField(
        key: const Key('qc_manual_name'),
        label: 'Nombre o razón social del receptor',
        controller: _manualName,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [LengthLimitingTextInputFormatter(150)],
        onChanged: (_) => setState(() {}),
      ),
      AppButton.primary(
        key: const Key('qc_manual_use'),
        label: 'Usar estos datos',
        onPressed: _manualName.text.trim().isEmpty ? null : _useManualClient,
      ),
      AppTextLink(
        key: const Key('qc_manual_scan'),
        label: 'Escanear otro código',
        onPressed: widget.onScan,
      ),
    ],
  );

  // ─── 2, cobrar ───────────────────────────────────────────────────────────

  Widget _clientCard(FiscalParty client) => AppCard(
    key: const Key('qc_client_card'),
    showBorder: true,
    showShadow: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            AppIconBadge(
              icon: isLegalEntityRif(client.taxId)
                  ? LucideIcons.building2
                  : LucideIcons.user,
              background: AppColors.brand50,
              foreground: AppColors.brand900,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nameForSentence(client.name),
                    style: AppTypography.cardTitle,
                  ),
                  Text(
                    'RIF ${rawRif(client.taxId)}',
                    style: AppTypography.dataLabel,
                  ),
                  if (client.special ?? false)
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.xs),
                      child: StatusTag(
                        label: 'Contribuyente especial, retiene el IVA',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: AppTextLink(
            key: const Key('qc_client_scan'),
            label: 'Escanear otro código',
            icon: LucideIcons.scanLine,
            contentAlignment: Alignment.centerLeft,
            onPressed: widget.onScan,
          ),
        ),
      ],
    ),
  );

  Widget _form(DraftContext context) {
    final client = _client!;
    final addressOk = hasAddress(context.issuer);
    final toPay = _toPay;
    return _frame(
      step: 2,
      title: '¿Qué le facturas?',
      subtitle: 'Sus datos vienen del registro del SENIAT.',
      onBack: widget.onScan,
      children: [
        _clientCard(client),
        if (isLegalEntityRif(client.taxId))
          ReceiverAddressField(
            key: const Key('qc_client_address'),
            controller: _clientAddress,
            errorText: _addressError,
            onChanged: (_) {
              if (_addressError != null) setState(() => _addressError = null);
            },
          ),
        if (!addressOk)
          const InfoBanner.error(
            key: Key('qc_issuer_address'),
            message:
                'Tu domicilio fiscal no está registrado: sin él no se puede '
                'facturar.',
          ),
        ContingencyItemsEditor(
          items: _drafts,
          doubtful: const {},
          showErrors: false,
          addLabel: 'Agregar otro ítem',
          quickStyle: true,
          suggestVat: true,
          catalog: watchItemsCatalog(),
          onChanged: (_) => setState(() {}),
          onAdd: () => setState(() => _drafts.add(_newDraft())),
          onRemove: (id) => setState(() {
            final index = _drafts.indexWhere((d) => d.id == id);
            if (index < 0 || _drafts.length < 2) return;
            _drafts.removeAt(index).dispose();
          }),
        ),
        // Forma y condicion de pago en esta misma pagina (30/11), sin medio
        // ni banco: el core pone el medio por defecto de la forma.
        PaymentTermsFields(
          keyPrefix: 'qc',
          form: _payForm,
          condition: _condition,
          creditDays: _days,
          toPayCents: toPay,
          totalCents: computeTotals(_items).totalCents,
          rate: context.exchangeRate,
          foreignPaid: _foreignPaid,
          onForeignPaid: () => setState(() {}),
          onForm: (v) => setState(() => _payForm = v),
          onCondition: (v) => setState(() => _condition = v),
          onCreditDays: (v) => setState(() => _days = v),
        ),
        if (!context.canChargeForeign && _payForm == PaymentForm.bolivares)
          const Text(
            'Hoy no hay tasa BCV publicada: por ahora solo puedes facturar en '
            'bolívares.',
            key: Key('qc_no_rate'),
            style: AppTypography.cardDescription,
          ),
        DocumentSummaryCard(
          items: _items,
          form: _payForm,
          bcvRate: context.exchangeRate?.rate,
          foreignPaidCents: _payForm == PaymentForm.mixed
              ? usdCentsOf(_foreignPaid.text)
              : null,
        ),
        _totalRow('Total a pagar', toPay),
        AppButton.primary(
          key: const Key('qc_review'),
          label: 'Revisar la factura',
          showArrow: true,
          onPressed:
              _complete &&
                  addressOk &&
                  !PaymentTermsFields.blocked(
                    form: _payForm,
                    rate: context.exchangeRate,
                    foreignPaidText: _foreignPaid.text,
                    totalCents: computeTotals(_items).totalCents,
                  )
              ? _toReview
              : null,
        ),
      ],
    );
  }

  int get _toPay {
    final total = computeTotals(_items).totalCents;
    final rate = ref.read(documentDraftProvider(false)).value?.exchangeRate;
    final paid = usdCentsOf(_foreignPaid.text);
    return total +
        igtfCents(
          total,
          _payForm,
          foreignBolivarCents:
              _payForm == PaymentForm.mixed && paid != null && rate != null
              ? bolivarCentsOfUsd(paid, rate.rate)
              : 0,
        );
  }

  Widget _totalRow(String label, int cents) => Row(
    spacing: AppSpacing.sm,
    children: [
      Expanded(child: Text(label, style: AppTypography.dataLabel)),
      Flexible(
        child: Text(
          formatCents(cents),
          key: const Key('qc_total'),
          textAlign: TextAlign.end,
          style: AppTypography.cardTitle,
        ),
      ),
    ],
  );

  // ─── 3, revisión ─────────────────────────────────────────────────────────

  Widget _review(DraftContext context) {
    final request = _request(context);
    return _frame(
      step: 3,
      title: 'Revisa la factura',
      subtitle: 'Así le llega a tu cliente. Si todo está bien, fírmala.',
      onBack: _toForm,
      children: [
        InvoicePdfView(
          key: const Key('qc_preview'),
          document: draftDocument(request, proforma: false, now: _previewAt),
        ),
        AppTextLink(
          key: const Key('qc_edit_items'),
          label: 'Cambiar los ítems',
          onPressed: _toForm,
        ),
        _totalRow('Total a pagar', _toPay),
        AppButton.primary(
          key: const Key('qc_sign'),
          label: 'Firmar y emitir',
          icon: LucideIcons.fingerprint,
          onPressed: () => unawaited(_signing.run(() => _sign(context))),
        ),
      ],
    );
  }

  // ─── resultado ───────────────────────────────────────────────────────────

  Widget _result(FiscalDocument done) {
    final client = nameForSentence(done.receiver.name);
    return InvoicingResultView(
      processName: _name,
      totalSteps: _totalSteps,
      onClose: widget.onHome,
      title: 'Factura emitida',
      message: 'Le llegó a $client en su app.',
      amountCents: done.totals.totalToPay,
      actions: [
        AppButton.primary(
          key: const Key('qc_another'),
          label: 'Facturar a otro cliente',
          icon: LucideIcons.qrCode,
          onPressed: _anotherClient,
        ),
        AppButton.secondary(
          key: const Key('qc_view'),
          label: 'Ver la factura',
          onPressed: () => widget.onDocument?.call(done.id),
        ),
        AppButton.ghost(
          key: const Key('qc_home'),
          label: 'Volver a facturación',
          onPressed: widget.onHome,
        ),
      ],
      children: [
        ReceiverNoticeBanner(document: done),
        DataList(
          rows: [
            ('Factura Nº', done.number),
            ('Nº de control', done.controlNumber ?? ''),
            ('Cliente', rawRif(done.receiver.taxId)),
            ('Pago', paymentFormText(done)),
          ],
        ),
      ],
    );
  }
}
