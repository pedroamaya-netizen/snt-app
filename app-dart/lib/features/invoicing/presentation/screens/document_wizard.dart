import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/data_list.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/lookup_progress.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/document_detail_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/exchange_rate.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/domain/local_invoice_draft.dart';
import 'package:seniat/features/invoicing/domain/reference_currency.dart';
import 'package:seniat/features/invoicing/domain/signing.dart';
import 'package:seniat/features/invoicing/presentation/catalog_items_host.dart';
import 'package:seniat/features/invoicing/presentation/certificate_gate.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_providers.dart';
import 'package:seniat/features/invoicing/presentation/document_draft_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/local_draft_providers.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/charge_sheet.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/document_summary_card.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoice_pdf_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/option_select_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/payment_terms_fields.dart';
import 'package:seniat/features/invoicing/presentation/widgets/promotions_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_address_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/receiver_notice_banner.dart';
import 'package:seniat/features/invoicing/presentation/widgets/reference_currency_field.dart';

/// Factura nueva o proforma nueva: el `NuevaFactura.tsx` del prototipo y el
/// resultado.
///
/// Desde el 07/12 el paso 1 pregunta si la factura es **general** (a nombre
/// de «Cliente», sin datos del cliente) o **personalizada** (se busca por
/// cedula o RIF, o se escanea su codigo). Del cliente solo se muestran el
/// nombre y el RIF. La factura tiene dos pasos: cliente e items; «Cobrar»
/// abre la [ChargeSheet] con la forma de pago (Bolivares, Divisas o Mixto),
/// la condicion, el resumen y la firma: el core crea la proforma y la
/// convierte. La proforma tiene un tercer paso, la revision con la forma de
/// pago, y solo se guarda.
///
/// No navega: [onBack] vuelve, [onDocument] abre el documento creado,
/// [onCertificate] lleva al certificado, [onHome] al inicio de facturación y
/// [onScanClient] abre el lector del código del cliente.
///
/// Con [fromGuide] («Facturar esta orden/guía», flujo unico) la factura nace
/// de esa orden de entrega o guia de despacho: la cita, copia sus lineas 1:1
/// (descripcion y cantidad fijas, sin agregar ni quitar, U13) con sus
/// precios precargados y editables (U5), y busca a su destinatario como
/// cliente. Una cantidad con decimales se copia tal cual (hasta 6, 18/12). Al
/// emitirse, el core vincula el despacho.
class DocumentWizard extends ConsumerStatefulWidget {
  /// Crea el asistente.
  const DocumentWizard({
    required this.proforma,
    super.key,
    this.onBack,
    this.onDocument,
    this.onCertificate,
    this.onHome,
    this.onScanClient,
    this.fromGuide,
  });

  /// La orden o guia propia, pendiente de facturar, de la que sale la
  /// factura; `null` si se empieza en blanco.
  final Dispatch? fromGuide;

  /// Abre el lector del codigo del cliente y devuelve su RIF, o `null` si se
  /// volvio sin leer. Sin callback, el paso 1 solo ofrece escribir el RIF.
  final Future<String?> Function()? onScanClient;

  /// `true` para una proforma; `false` para una factura.
  final bool proforma;

  /// Que hacer al volver desde el primer paso. Sin callback, no hay boton.
  final VoidCallback? onBack;

  /// Abre un documento, con su id.
  final ValueChanged<String>? onDocument;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// Vuelve al inicio de facturacion.
  final VoidCallback? onHome;

  @override
  ConsumerState<DocumentWizard> createState() => _DocumentWizardState();
}

class _DocumentWizardState extends ConsumerState<DocumentWizard>
    with CatalogItemsHost<DocumentWizard> {
  /// Evita abrir dos hojas de firma con un doble toque (cada una
  /// pediria la huella).
  final SingleFlight _signing = SingleFlight();

  /// La hora del borrador en la vista previa. Fija: con `DateTime.now()` en
  /// cada reconstruccion el PDF de la vista se regeneraria sin parar.
  late final DateTime _previewAt = DateTime.now();

  /// La factura se cobra desde los items; la proforma se revisa antes.
  int get _totalSteps => _proforma ? 3 : 2;

  /// Factura general (a nombre de «Cliente») o personalizada.
  _ClientKind _kind = _ClientKind.personalized;

  /// Lo pagado en divisas en el pago mixto de la proforma, en dolares.
  final _foreignPaid = TextEditingController();

  final _rif = TextEditingController();
  String _rifType = 'V';
  final _place = TextEditingController(text: defaultPlace);
  late List<ContingencyItemDraft> _drafts = [_newDraft()];
  int _nextId = 0;

  /// Promociones y regalos (10/12): uno por item como maximo.
  final List<PromotionDraft> _promotions = [];
  int _nextPromotionId = 0;

  int _step = 1;
  bool _showErrors = false;
  bool _confirmed = false;
  bool _searching = false;
  bool _scanning = false;

  bool _saving = false;
  FiscalParty? _receiver;

  /// Si el cliente salio de un nombre escrito a mano (el directorio no lo
  /// conoce): no lleva la etiqueta del registro del SENIAT.
  bool _manualClient = false;
  String? _rifError;
  Failure? _lookupFailure;

  /// RIF que el directorio de tax-payer no conoce (404): se conserva y el
  /// nombre se escribe a mano, como en la web (`ReceiverCard`).
  String? _manualRif;
  final _manualName = TextEditingController();

  /// Domicilio fiscal del cliente persona juridica (08/12), precargado con el
  /// del registro y editable. A una persona natural no se le pide.
  final _receiverAddress = TextEditingController();
  String? _addressError;

  PaymentForm _form = PaymentForm.bolivares;
  PaymentCondition _condition = PaymentCondition.cash;
  int _days = defaultCreditDays;
  int _validity = defaultValidityDays;

  /// La moneda de referencia que eligio el usuario (11/12); `null`, USD.
  String? _referenceCurrency;

  /// El despacho (orden o guia) que cita el documento; `null`, ninguno.
  Dispatch? _guide;

  String? _error;
  FiscalDocument? _done;

  /// Factura o proforma: arranca con lo que pide la pantalla y cambia con el
  /// enlace de la revision, sin perder lo escrito.
  late bool _proformaMode = widget.proforma;

  bool get _proforma => _proformaMode;
  String get _name => _proforma ? 'Nueva proforma' : 'Nueva factura';
  String get _doc => _proforma ? 'la proforma' : 'la factura';

  @override
  void initState() {
    super.initState();
    if (widget.fromGuide case final guide?) {
      _prefillFrom(guide);
    } else {
      unawaited(_loadSavedDraft());
    }
  }

  /// El borrador local guardado en este telefono (18/12), si hay uno y el
  /// asistente todavia esta en blanco.
  LocalInvoiceDraft? _savedDraft;

  /// Lo que se avisa tras guardar el borrador; `null` si no se acaba de
  /// guardar.
  String? _draftNotice;

  String? get _ownerTaxId => ref.read(invoicingAccountProvider)?.taxId;

  Future<void> _loadSavedDraft() async {
    final taxId = _ownerTaxId;
    if (taxId == null) return;
    final saved = await ref
        .read(localDraftStoreProvider)
        .read(taxId, proforma: _proforma);
    if (!mounted || saved == null || !saved.hasContent) return;
    setState(() => _savedDraft = saved);
  }

  /// Si el asistente ya tiene algo escrito: un item con descripcion o precio.
  bool get _hasWork => _drafts.any(
    (d) =>
        d.description.text.trim().isNotEmpty || d.price.text.trim().isNotEmpty,
  );

  /// Lo que hay escrito, listo para guardarse.
  LocalInvoiceDraft _currentDraft() {
    final taxId = _receiver != null && _kind == _ClientKind.personalized
        ? _receiver!.taxId
        : (_rif.text.trim().isEmpty ? '' : _fullRif);
    return LocalInvoiceDraft(
      savedAt: DateTime.now(),
      proforma: _proforma,
      general: _kind == _ClientKind.general,
      clientTaxId: taxId,
      place: _place.text,
      items: [
        for (final d in _drafts)
          LocalDraftItem(
            description: d.description.text,
            quantity: d.quantity.text,
            price: d.price.text,
            vat: d.vat,
          ),
      ],
      promotions: [
        for (final p in _promotions)
          LocalDraftPromotion(
            itemIndex: _drafts.indexWhere((d) => d.id == p.itemId) >= 0
                ? _drafts.indexWhere((d) => d.id == p.itemId)
                : null,
            amount: p.amount.text,
            description: p.description.text,
          ),
      ],
    );
  }

  /// «Guardar como borrador»: lo escrito queda en este telefono.
  Future<void> _saveLocalDraft() async {
    final taxId = _ownerTaxId;
    if (taxId == null) return;
    final ok = await ref
        .read(localDraftStoreProvider)
        .write(taxId, _currentDraft());
    if (!mounted) return;
    setState(
      () => _draftNotice = ok
          ? 'Borrador guardado en este teléfono. Lo retomas al abrir '
                '${_proforma ? 'una proforma' : 'una factura'} nueva.'
          : 'No pudimos guardar el borrador.',
    );
  }

  /// Borra el borrador guardado (al emitir, al guardar la proforma o al
  /// descartarlo).
  void _clearSavedDraft() {
    final taxId = _ownerTaxId;
    if (taxId != null) {
      unawaited(
        ref.read(localDraftStoreProvider).delete(taxId, proforma: _proforma),
      );
    }
    if (mounted) {
      setState(() {
        _savedDraft = null;
        _draftNotice = null;
      });
    }
  }

  /// «Retomar»: vuelve a poner lo guardado. Una factura general sigue en los
  /// items; con un cliente, se vuelve a buscar su RIF y se sigue desde ahi.
  void _resumeSavedDraft() {
    final saved = _savedDraft;
    if (saved == null) return;
    for (final draft in _drafts) {
      draft.dispose();
    }
    for (final promotion in _promotions) {
      promotion.dispose();
    }
    _promotions.clear();
    _drafts = [
      for (final item in saved.items)
        _newDraft()
          ..description.text = item.description
          ..quantity.text = item.quantity
          ..price.text = item.price
          ..vat = item.vat
          ..typed = item.description.isNotEmpty,
    ];
    if (_drafts.isEmpty) _drafts = [_newDraft()];
    for (final p in saved.promotions) {
      final index = p.itemIndex;
      _promotions.add(
        PromotionDraft(
            id: _nextPromotionId++,
            itemId: index != null && index < _drafts.length
                ? _drafts[index].id
                : null,
          )
          ..amount.text = p.amount
          ..description.text = p.description,
      );
    }
    _place.text = saved.place.isEmpty ? defaultPlace : saved.place;
    setState(() {
      _savedDraft = null;
      _draftNotice = null;
      _confirmed = false;
      _error = null;
      _showErrors = false;
      if (saved.general) {
        _kind = _ClientKind.general;
        _receiver = generalClient;
        _step = 2;
      } else {
        _kind = _ClientKind.personalized;
        _receiver = null;
        _step = 1;
      }
    });
    final taxId = saved.clientTaxId;
    if (!saved.general && taxId.length > 1) {
      _rifType = taxId.substring(0, 1);
      _rif.text = taxId.substring(1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_lookup());
      });
    }
  }

  /// Arranca con el despacho [guide]: lo cita, un item por linea con su
  /// precio si lo trae (IVA general) y su destinatario en el RIF, que se
  /// busca en el directorio tras el primer cuadro (como uno escrito). El
  /// destinatario que es el propio emisor no se carga.
  void _prefillFrom(Dispatch guide) {
    _guide = guide;
    final items = guideInvoiceItems(guide);
    if (items.isNotEmpty) {
      _drafts = [
        for (final item in items)
          _newDraft()
            ..description.text = item.description
            ..quantity.text = item.quantity
            ..price.text = textOfCents(item.priceCents ?? 0),
      ];
    }
    final rif = guideInvoiceClientTaxId(guide);
    if (rif == null) return;
    _rifType = rif.substring(0, 1);
    _rif.text = rif.substring(1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_lookup());
    });
  }

  /// Si el despacho viaja con el documento: el elegido en la proforma o el
  /// de «Facturar esta orden/guía».
  bool get _citesGuide =>
      _guide != null && (_proforma || widget.fromGuide != null);

  /// Las lineas copian las del despacho 1:1 («Facturar esta orden/guía»).
  bool get _fixedLines => widget.fromGuide != null && _guide != null;

  @override
  void dispose() {
    _rif.dispose();
    _place.dispose();
    _manualName.dispose();
    _receiverAddress.dispose();
    _foreignPaid.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    for (final promotion in _promotions) {
      promotion.dispose();
    }
    super.dispose();
  }

  ContingencyItemDraft _newDraft() => ContingencyItemDraft(id: _nextId++);

  @override
  List<ContingencyItemDraft> get catalogItems => _drafts;

  @override
  ContingencyItemDraft newBlankItem() => _newDraft();

  @override
  int nextItemId() => _nextId++;

  /// La tasa BCV de la moneda en que un producto del catalogo guarda su
  /// precio: sale del contexto cargado (`null` si hoy no hay).
  @override
  ExchangeRate? catalogRateOf(String currency) => referenceRateOf(
    currency,
    ref.read(documentDraftProvider(_proforma)).value?.referenceChoices ??
        const [],
  );

  /// Los items; el bien regalado va como uno normal.
  List<ContingencyItem> get _items => itemsOf(_drafts);

  /// Las promociones y regalos como lineas en negativo.
  List<DocumentPromotion> get _promotionLines =>
      promotionsOf(_drafts, _promotions);

  DocumentDraftNotifier get _notifier =>
      ref.read(documentDraftProvider(_proforma).notifier);

  /// La forma de pago de la revision de la proforma.
  PaymentChoice get _choice => PaymentChoice(
    form: _form,
    condition: _condition,
    creditDays: _condition == PaymentCondition.credit ? _days : null,
    foreignPaidCents: _form == PaymentForm.mixed
        ? usdCentsOf(_foreignPaid.text)
        : null,
  );

  /// La moneda de referencia con que queda el documento: la elegida si
  /// sigue teniendo tasa; si no, USD y `fellBack` (hay que avisar). `rate`
  /// es su tasa, o `null` si no hay ninguna (entonces no viaja y el core usa
  /// la suya).
  ({String currency, bool fellBack, ExchangeRate? rate}) _reference(
    DraftContext context,
  ) {
    final options = context.referenceChoices;
    final resolved = resolveReferenceCurrency(_referenceCurrency, options);
    return (
      currency: resolved.currency,
      fellBack: resolved.fellBack,
      rate: referenceRateOf(resolved.currency, options),
    );
  }

  /// El aviso de que la moneda elegida se quedo sin tasa, o `null`.
  String? _fallbackNotice(DraftContext context) => _reference(context).fellBack
      ? referenceFallbackNotice(
          _referenceCurrency!,
          context.referenceRates ?? const [],
        )
      : null;

  /// Si el selector de la moneda de referencia tiene algo que mostrar.
  bool _showsReference(DraftContext context) => ReferenceCurrencyField.shows(
    context.referenceChoices,
    _fallbackNotice(context),
  );

  /// El selector de la moneda de referencia, para la banda del total del
  /// resumen (14/12): debajo del equivalente, que se recalcula al cambiarlo.
  /// `null` si no hay nada que mostrar.
  Widget? _referenceControl(DraftContext context) =>
      _showsReference(context) ? _referenceField(context) : null;

  /// El selector de la moneda de referencia.
  Widget _referenceField(DraftContext context) => ReferenceCurrencyField(
    key: const Key('draft_reference_currency'),
    currency: _reference(context).currency,
    options: context.referenceChoices,
    fallbackNotice: _fallbackNotice(context),
    onChanged: (currency) => setState(() => _referenceCurrency = currency),
  );

  /// Las tasas de ahora: tras un rechazo por tasa el notifier las relee, y
  /// la hoja de cobro, abierta antes, no se entera.
  DraftContext _latest(DraftContext fallback) =>
      ref.read(documentDraftProvider(_proforma)).value ?? fallback;

  /// La solicitud con la forma de pago [choice] (la de la hoja de cobro) o,
  /// sin ella, la de la revision.
  ProformaRequest _request(DraftContext context, [PaymentChoice? choice]) {
    final pay = choice ?? _choice;
    return ProformaRequest(
      issuer: context.issuer,
      receiver: receiverWithAddress(_receiver!, _receiverAddress.text),
      place: _place.text.trim().isEmpty ? defaultPlace : _place.text.trim(),
      items: _items,
      promotions: _promotionLines,
      form: pay.form,
      condition: pay.condition,
      creditDays: pay.condition == PaymentCondition.credit
          ? pay.creditDays
          : null,
      validityDays: _proforma ? _validity : null,
      bcvRate: context.exchangeRate?.rate,
      foreignPaidCents: pay.form == PaymentForm.mixed
          ? pay.foreignPaidCents
          : null,
      reference: _reference(context).rate,
      dispatchGuide: switch (_guide) {
        final g? when _citesGuide => DispatchDocumentRef(
          id: g.id,
          number: g.number,
          controlNumber: g.controlNumber,
          issuedAt: g.issuedAt,
          dispatchType: g.type,
        ),
        _ => null,
      },
    );
  }

  /// La orden o guia que cita la proforma: solo las propias vigentes y
  /// pendientes de facturar. Sin ninguna (o si no se pudieron leer) no se
  /// muestra: citar es opcional. Sus lineas tienen que coincidir 1:1 con
  /// las de la proforma; si no, el core lo rechaza
  /// (`FACTURA_NO_COINCIDE_DESPACHO`).
  Widget _guideField() {
    final guides =
        ref.watch(invoiceableDispatchesProvider).asData?.value ??
        const <Dispatch>[];
    if (guides.isEmpty) return const SizedBox.shrink();
    const none = CatalogOption(code: '', label: 'Sin orden ni guía');
    CatalogOption option(Dispatch g) => CatalogOption(
      code: g.id,
      label: '${g.type.label} Nº ${g.number} · ${g.recipient.name}',
    );
    final selected = _guide;
    return CatalogSelectField(
      fieldKey: 'draft_dispatch_guide',
      label: 'Orden de entrega o guía de despacho (opcional)',
      placeholder: 'Elige el documento que ampara la mercancía',
      options: [none, for (final g in guides) option(g)],
      value: selected == null ? none : option(selected),
      onChanged: (picked) => setState(() {
        _guide = guides.where((g) => g.id == picked.code).firstOrNull;
        _confirmed = false;
      }),
      onRetry: () => ref.invalidate(invoiceableDispatchesProvider),
    );
  }

  /// El aviso de la factura que sale de un despacho: lo cita, sin poder
  /// cambiarlo (en la proforma se elige en la revision), y copia sus
  /// lineas.
  Widget _guideNotice() => InfoBanner.info(
    key: const Key('draft_from_guide'),
    message:
        'Esta factura cita la ${_guide!.type.label} Nº ${_guide!.number}. '
        'Sus líneas son las del documento: puedes cambiar los precios, no '
        'la descripción ni la cantidad. Al emitirla, queda registrada en '
        'el documento.',
  );

  /// «Tienes un borrador»: lo guardado en este telefono, con «Retomar» y
  /// «Descartar».
  Widget _savedDraftBanner() {
    final saved = _savedDraft!;
    final count = saved.itemCount;
    return InfoBanner.info(
      key: const Key('draft_saved_banner'),
      title: 'Tienes un borrador',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            'Del ${formatShortDate(saved.savedAt)} · '
            '${count == 1 ? '1 ítem' : '$count ítems'}'
            '${saved.general
                ? ' · factura general'
                : saved.clientTaxId.isEmpty
                ? ''
                : ' · ${saved.clientTaxId}'}. '
            'Está guardado solo en este teléfono.',
            style: AppTypography.cardDescription,
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton.secondary(
                key: const Key('draft_resume'),
                label: 'Retomar',
                size: AppButtonSize.sm,
                expanded: false,
                onPressed: _resumeSavedDraft,
              ),
              AppTextLink(
                key: const Key('draft_discard'),
                label: 'Descartar',
                onPressed: _clearSavedDraft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Cambia entre factura general y personalizada. La general ya tiene su
  /// cliente; la personalizada vuelve a la busqueda.
  void _selectKind(_ClientKind kind) {
    if (kind == _kind) return;
    setState(() {
      _kind = kind;
      _receiver = kind == _ClientKind.general ? generalClient : null;
      _manualClient = false;
      _rifError = null;
      _lookupFailure = null;
      _manualRif = null;
      _confirmed = false;
    });
  }

  // ─── acciones ────────────────────────────────────────────────────────────

  /// El RIF buscado: la letra elegida y los digitos escritos.
  String get _fullRif => clientTaxIdOf(_rifType, _rif.text);

  Future<void> _search() async {
    final problem = _rif.text.isEmpty
        ? 'Escribe el RIF o la cédula del cliente.'
        : taxIdProblem(_fullRif);
    if (problem != null) {
      setState(() {
        _rifError = problem;
        _lookupFailure = null;
      });
      return;
    }
    await _lookup();
  }

  /// «Escanear su código»: el lector devuelve el RIF y se busca igual que uno
  /// escrito. Si no se encuentra, queda a la vista en el campo para
  /// corregirlo o escribir el nombre.
  Future<void> _scan() async {
    final scan = widget.onScanClient;
    if (scan == null || _scanning) return;
    setState(() => _scanning = true);
    final read = await scan();
    if (!mounted) return;
    final rif = read == null ? '' : normalizeTaxId(read);
    setState(() => _scanning = false);
    if (rif.isEmpty) return;
    setState(() {
      _rifType = rif.substring(0, 1);
      _rif.text = rif.substring(1);
    });
    final problem = taxIdProblem(rif);
    if (problem != null) {
      setState(() => _rifError = problem);
      return;
    }
    await _lookup();
  }

  Future<void> _lookup() async {
    // El boton se apaga mientras busca, pero «Buscar» del teclado
    // (`onSubmitted`) y el escaner siguen llegando: una sola busqueda.
    if (_searching) return;
    setState(() {
      _searching = true;
      _rifError = null;
      _lookupFailure = null;
      _manualRif = null;
    });
    final result = await _notifier.lookupClient(_fullRif);
    if (!mounted) return;
    setState(() {
      _searching = false;
      switch (result) {
        case Success(:final value):
          _receiver = value;
          _manualClient = false;
          _rif.clear();
          _receiverAddress.text = value.address ?? '';
          _addressError = null;
        case Error(:final failure):
          if (failure is ValidationFailure) {
            _rifError = failure.message;
          } else if (failure is NotFoundFailure) {
            _manualRif = normalizeTaxId(_fullRif);
            _manualName.clear();
          } else {
            _lookupFailure = failure;
          }
      }
    });
  }

  /// «Usar estos datos»: el cliente con el RIF que no esta en el directorio
  /// y el nombre escrito a mano.
  void _useManualClient() {
    final rif = _manualRif;
    final name = _manualName.text.trim();
    if (rif == null || name.isEmpty) return;
    setState(() {
      _receiver = FiscalParty(taxId: rif, name: name, special: false);
      _manualClient = true;
      _manualRif = null;
      _rif.clear();
      _receiverAddress.clear();
      _addressError = null;
    });
  }

  void _changeClient() => setState(() {
    _receiver = null;
    _receiverAddress.clear();
    _addressError = null;
    _manualClient = false;
    _rifError = null;
    _lookupFailure = null;
    _manualRif = null;
    _confirmed = false;
  });

  /// «Hacer una proforma» / «Emitir como factura»: cambia el tipo de
  /// documento y se queda en la revision con todo lo escrito.
  void _switchMode() {
    setState(() {
      _proformaMode = !_proformaMode;
      // La factura no tiene revision: se cobra desde los items.
      if (!_proformaMode && _step > 2) _step = 2;
      _confirmed = false;
      _error = null;
    });
  }

  void _goTo(int step) {
    setState(() {
      _step = step;
      _showErrors = false;
      _confirmed = false;
      _error = null;
    });
  }

  void _back() {
    if (_step > 1) {
      _goTo(_step - 1);
    } else {
      widget.onBack?.call();
    }
  }

  /// Si el cliente persona juridica tiene domicilio; si no, muestra el
  /// error en su campo.
  bool _receiverAddressReady() {
    final receiver = _receiver;
    if (receiver == null) return false;
    final problem = receiverAddressProblem(
      receiver.taxId,
      _receiverAddress.text,
    );
    setState(() => _addressError = problem);
    return problem == null;
  }

  /// Si los items y sus promociones estan completos; si no, muestra sus
  /// errores.
  bool _itemsReady() {
    setState(() => _showErrors = true);
    return _drafts.every((d) => d.isValid) &&
        _promotions.every((p) => promotionProblem(p, _drafts) == null);
  }

  void _addPromotion() => setState(
    () => _promotions.add(PromotionDraft(id: _nextPromotionId++)),
  );

  void _removePromotion(int id) => setState(() {
    final index = _promotions.indexWhere((p) => p.id == id);
    if (index >= 0) _promotions.removeAt(index).dispose();
  });

  void _continue() {
    if (_step == 1 && !_receiverAddressReady()) return;
    if (_step == 2 && !_itemsReady()) return;
    _goTo(_step + 1);
  }

  /// «Cobrar»: la hoja con la forma de pago, el resumen y la firma.
  Future<void> _charge(DraftContext context) async {
    if (!_itemsReady()) return;
    final notifier = _notifier;
    final usage = catalogUsage;
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    final invoice = await ChargeSheet.show(
      this.context,
      items: _items,
      promotions: _promotionLines,
      receiverName: _receiver!.name,
      rate: context.exchangeRate,
      reference: _reference(context).rate,
      initial: _choice,
      onBiometrics: notifier.confirmBiometrics,
      onSign: (choice, key) async {
        final current = _latest(context);
        // La moneda que muestra la hoja se quedo sin tasa: se avisa en vez de
        // firmar con otra moneda que no se vio.
        if (_fallbackNotice(current) case final notice?) {
          if (mounted) setState(() {});
          return SignFailed(notice);
        }
        return notifier.signInvoice(_request(current, choice), key);
      },
      requiresKey: !device,
    );
    if (invoice != null) recordCatalogUsage(usage);
    // La factura cita la guia: se registra en ella sin esperar (si falla,
    // la guia queda pendiente para registrarla a mano).
    if (invoice != null && _citesGuide) {
      unawaited(
        ref.read(guideInvoiceLinkerProvider)(
          guideId: _guide!.id,
          invoiceId: invoice.id,
        ),
      );
    }
    if (invoice != null) _clearSavedDraft();
    if (invoice != null && mounted) setState(() => _done = invoice);
  }

  Future<void> _save(DraftContext context) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await _notifier.saveProforma(_request(context));
    if (!mounted) return;
    setState(() {
      _saving = false;
      switch (result) {
        case Success(:final value):
          _done = value;
        case Error(:final failure):
          _error = failure.message;
      }
    });
    if (result is Success) _clearSavedDraft();
  }

  void _another() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    for (final promotion in _promotions) {
      promotion.dispose();
    }
    _notifier.resetPending();
    setState(() {
      _drafts = [_newDraft()];
      _promotions.clear();
      // La guia de «Facturar esta guía» ya quedo facturada: otra factura
      // empieza sin ella.
      if (widget.fromGuide != null) _guide = null;
      _receiver = null;
      _receiverAddress.clear();
      _addressError = null;
      _kind = _ClientKind.personalized;
      _manualClient = false;
      _rif.clear();
      _foreignPaid.clear();
      _place.text = defaultPlace;
      _form = PaymentForm.bolivares;
      _condition = PaymentCondition.cash;
      _days = defaultCreditDays;
      _validity = defaultValidityDays;
      _step = 1;
      _showErrors = false;
      _confirmed = false;
      _error = null;
      _done = null;
    });
  }

  ContingencyTotals get _totals =>
      computeTotals(_items, promotions: _promotionLines);

  // ─── armado ──────────────────────────────────────────────────────────────

  ProcessScaffold _frame({
    required List<Widget> children,
    String? title,
    String? subtitle,
    int step = 1,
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
    final async = ref.watch(documentDraftProvider(_proforma));
    return switch (async) {
      AsyncData(:final value) => _body(value),
      AsyncError(:final error) => _frame(
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos preparar $_doc',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('draft_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(documentDraftProvider(_proforma)),
          ),
        ],
      ),
      _ => _frame(
        children: const [
          Center(
            key: Key('draft_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      ),
    };
  }

  Widget _body(DraftContext context) {
    if (!context.certificateActive) return _noCertificate(context);
    final checksLocalKey =
        !_proforma &&
        context.deviceCertificateStatus == CertificateStatus.active;
    final missingDeviceKey =
        checksLocalKey &&
        switch (ref.watch(deviceSigningKeyProvider)) {
          AsyncData(:final value) => value == null,
          _ => false,
        };
    if (missingDeviceKey) return _missingDeviceKey();
    if (_done case final done?) return _result(done);
    return _frame(
      step: _step,
      title: _heading.$1,
      subtitle: _heading.$2,
      onBack: _back,
      children: switch (_step) {
        1 => _client(context),
        2 => _itemsStep(context),
        _ => _proforma ? _review(context) : _itemsStep(context),
      },
    );
  }

  /// Certificado del telefono activo en el servidor pero sin llave local en el
  /// Keystore (reinstalacion o telefono nuevo): frena antes de llenar la
  /// factura y lleva a Certificado de facturacion.
  Widget _missingDeviceKey() => _frame(
    title: 'Falta la llave en este teléfono',
    subtitle:
        'Tu certificado está activo en tu cuenta, pero este teléfono no tiene '
        'la llave para firmar. Revócalo en Certificado de facturación y '
        'solicítalo de nuevo desde aquí.',
    showsStepLabel: false,
    children: [
      AppButton.primary(
        key: const Key('draft_missing_device_key_certificate'),
        label: 'Ver certificado',
        icon: LucideIcons.shieldCheck,
        onPressed: widget.onCertificate,
      ),
    ],
  );

  /// Sin certificado activo: los textos de la pantalla del prototipo, los
  /// mismos de «Facturar con QR» (`certificateGateTexts`).
  Widget _noCertificate(DraftContext context) {
    final texts = certificateGateTexts(context, proforma: _proforma);
    return _frame(
      title: texts.title,
      subtitle: texts.subtitle,
      showsStepLabel: false,
      children: [
        AppButton.primary(
          key: const Key('draft_certificate'),
          label: texts.button,
          icon: LucideIcons.shieldCheck,
          onPressed: widget.onCertificate,
        ),
      ],
    );
  }

  (String, String?) get _heading => switch (_step) {
    1 => (
      _proforma ? '¿Para quién es la proforma?' : '¿A quién le facturas?',
      switch (_kind) {
        _ClientKind.general =>
          'Factura general: no necesitas los datos del '
              'cliente.',
        _ClientKind.personalized when widget.onScanClient == null =>
          'Escribe la Cédula o el RIF de tu cliente.',
        _ClientKind.personalized =>
          'Escribe la Cédula o el RIF de tu cliente, o escanea su código.',
      },
    ),
    2 => (
      _proforma ? '¿Qué incluye?' : '¿Qué le facturas?',
      'Escribe los precios sin IVA. El IVA se suma al final.',
    ),
    _ =>
      _proforma
          ? ('Revisa la proforma', 'Guárdala para que tu cliente la apruebe.')
          : ('Revisa y firma', 'Confirma que todo esté bien antes de firmar.'),
  };

  // ─── 1, cliente ──────────────────────────────────────────────────────────

  List<Widget> _client(DraftContext context) {
    final receiver = _receiver;
    final issuer = context.issuer;
    final addressOk = hasAddress(issuer);
    return [
      if (!_proforma && _citesGuide) _guideNotice(),
      if (_savedDraft != null && !_hasWork) _savedDraftBanner(),
      if (_proforma && receiver == null)
        const InfoBanner.info(
          title: 'Una proforma no es una factura',
          message:
              'No tiene valor fiscal ni número de control. Tu cliente la '
              'aprueba o paga antes de facturar.',
        ),
      _kindChoice(),
      if (_kind == _ClientKind.general)
        const InfoBanner.info(
          key: Key('draft_general_info'),
          title: 'Sale a nombre de «Cliente»',
          message:
              'No necesitas los datos del cliente. Si te los pide, elige '
              'Personalizada.',
        )
      else if (receiver == null)
        ..._searchFields()
      else ...[
        _clientCard(receiver),
        if (isLegalEntityRif(receiver.taxId))
          ReceiverAddressField(
            key: const Key('draft_client_address'),
            controller: _receiverAddress,
            errorText: _addressError,
            onChanged: (_) {
              if (_addressError != null) setState(() => _addressError = null);
            },
          ),
      ],
      // El emisor y el lugar de emision salen cuando ya hay cliente.
      if (receiver != null) ...[
        DataList.widgets(
          rows: [
            (
              _isCompany(issuer.taxId) ? 'Emisor' : 'Emites tú',
              _NameAndRif(name: issuer.name, taxId: issuer.taxId),
            ),
          ],
        ),
        if (!addressOk)
          const InfoBanner.error(
            key: Key('draft_issuer_address'),
            message:
                'Tu domicilio fiscal no está registrado: sin él no se puede '
                'facturar.',
          ),
        AppTextField(
          key: const Key('draft_place'),
          label: 'Lugar de emisión',
          controller: _place,
          helperText: 'Ciudad donde se emite.',
          onChanged: (_) => setState(() {}),
        ),
        AppButton.primary(
          key: const Key('draft_continue'),
          label: 'Continuar',
          showArrow: true,
          onPressed: addressOk ? _continue : null,
        ),
      ],
    ];
  }

  /// General o Personalizada, con lo que significa cada una debajo.
  Widget _kindChoice() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      Text(
        _proforma ? 'Tipo de proforma' : 'Tipo de factura',
        style: AppTypography.fieldLabel,
      ),
      SegmentedChoice<_ClientKind>(
        options: const [
          (_ClientKind.general, 'General'),
          (_ClientKind.personalized, 'Personalizada'),
        ],
        selected: _kind,
        keyOf: (kind) => 'draft_kind_${kind.name}',
        onSelected: _selectKind,
      ),
    ],
  );

  static String _noDashes(String rif) =>
      rif.replaceAll(RegExp(r'[-\s]'), '').toUpperCase();

  /// Si el RIF es de una empresa o ente (J, G o C).
  static bool _isCompany(String rif) => isLegalEntityRif(rif);

  void _clearLookup() => setState(() {
    _rifError = null;
    _lookupFailure = null;
    _manualRif = null;
  });

  /// El RIF escrito primero (pedido del 28/11: sin la pantalla intermedia del
  /// escaner) y, si hay camara, el enlace que abre el escaner directo.
  List<Widget> _searchFields() => [
    ..._typedFields(),
    if (widget.onScanClient != null) _scanLink(),
  ];

  /// «Prefiero escanear su código»: vuelve al bloque de escaneo.
  Widget _scanLink() => Center(
    child: AppTextLink(
      key: const Key('draft_client_scan'),
      label: 'Prefiero escanear su código',
      icon: LucideIcons.scanLine,
      onPressed: _scanning || _searching
          ? null
          : () {
              _clearLookup();
              unawaited(_scan());
            },
    ),
  );

  List<Widget> _typedFields() => [
    DocumentNumberField(
      typeKey: const Key('draft_client_rif_type'),
      numberKey: const Key('draft_client_rif'),
      label: 'RIF o cédula del cliente',
      type: _rifType,
      types: const ['V', 'E', 'J', 'P', 'G', 'C'],
      hint: '123456789',
      helperText: 'El RIF con sus 9 dígitos, o la cédula (V o E).',
      controller: _rif,
      // Mientras consulta no se edita: lo escrito es lo que se esta buscando.
      enabled: !_searching,
      errorText: _rifError,
      textInputAction: TextInputAction.search,
      onTypeChanged: (type) {
        setState(() => _rifType = type);
        _clearLookup();
      },
      onChanged: (_) => _clearLookup(),
      onSubmitted: (_) => unawaited(_search()),
    ),
    // Con internet lento el spinner del boton no basta: un aviso a la vista
    // dice que se esta consultando y, si tarda, que sigue en eso.
    if (_searching)
      LookupProgress(
        key: const Key('draft_client_progress'),
        subject: _fullRif,
      ),
    if (_lookupFailure case final failure?)
      InfoBanner.error(
        key: const Key('draft_client_error'),
        title: 'No pudimos buscar el RIF',
        message: failure.message,
      ),
    if (_manualRif case final rif?) ...[
      InfoBanner.info(
        key: const Key('draft_client_manual'),
        message:
            'No pudimos consultar los datos del RIF $rif. Escribe el nombre '
            'o la razón social de tu cliente para seguir.',
      ),
      AppTextField(
        key: const Key('draft_client_manual_name'),
        label: 'Nombre o razón social del receptor',
        controller: _manualName,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [LengthLimitingTextInputFormatter(150)],
        onChanged: (_) => setState(() {}),
      ),
      AppButton.secondary(
        key: const Key('draft_client_manual_use'),
        label: 'Usar estos datos',
        onPressed: _manualName.text.trim().isEmpty ? null : _useManualClient,
      ),
    ],
    AppButton.primary(
      key: const Key('draft_client_search'),
      label: 'Buscar',
      icon: LucideIcons.search,
      isLoading: _searching,
      onPressed: _searching ? null : () => unawaited(_search()),
    ),
  ];

  /// La tarjeta del cliente (`BuscarReceptor` del prototipo): el icono, el
  /// nombre completo o la razon social con su RIF o cedula debajo,
  /// «Cambiar» y, si salen del directorio del SENIAT, la etiqueta verde.
  ///
  /// Sin telefono ni correo (07/12). El domicilio fiscal de la persona
  /// juridica (08/12) va debajo, en su propio campo.
  Widget _clientCard(FiscalParty client) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: DecoratedBox(
            key: const Key('draft_client_card'),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(AppRadius.xl),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _clientHeader(client),
                if (!_manualClient)
                  ColoredBox(
                    color: AppColors.successSurface,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      child: Row(
                        key: const Key('draft_client_registry'),
                        spacing: AppSpacing.xs,
                        children: [
                          const AppIcon(
                            LucideIcons.circleCheck,
                            size: 16,
                            color: AppColors.success,
                          ),
                          Flexible(
                            child: Text(
                              'Datos del registro del SENIAT',
                              style: AppTypography.tagLabel.copyWith(
                                color: AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Text(
          'Recibirá $_doc en la app y por correo.',
          style: AppTypography.cardDescription,
        ),
      ],
    );
  }

  Widget _clientHeader(FiscalParty client) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        AppIconBadge(
          key: const Key('draft_client_icon'),
          icon: _isCompany(client.taxId)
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
                _noDashes(client.taxId),
                style: AppTypography.dataLabel,
              ),
              if (client.special ?? false)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.xs),
                  child: StatusTag(label: 'Contribuyente especial'),
                ),
            ],
          ),
        ),
        AppTextLink(
          key: const Key('draft_client_change'),
          label: 'Cambiar',
          onPressed: _changeClient,
        ),
      ],
    ),
  );

  // ─── 2, ítems ────────────────────────────────────────────────────────────

  /// Los items y, debajo, «Cobrar» con el total (la factura) o «Continuar»
  /// a la revision (la proforma).
  List<Widget> _itemsStep(DraftContext context) => [
    if (!_proforma && _citesGuide) _guideNotice(),
    ContingencyItemsEditor(
      items: _drafts,
      doubtful: const {},
      showErrors: _showErrors,
      addLabel: 'Otro producto',
      documentStyle: true,
      suggestVat: true,
      fixedLines: _fixedLines,
      catalog: watchItemsCatalog(),
      onChanged: (_) => setState(() {}),
      onAdd: () => setState(() => _drafts.add(_newDraft())),
      onRemove: (id) => setState(() {
        final index = _drafts.indexWhere((d) => d.id == id);
        if (index < 0 || _drafts.length < 2) return;
        _drafts.removeAt(index).dispose();
        // La promocion de un item que ya no esta se va con el.
        for (final promotion in [..._promotions]) {
          if (promotion.itemId == id) {
            _promotions.remove(promotion);
            promotion.dispose();
          }
        }
      }),
    ),
    // Las promociones cambian las lineas: con las del despacho fijas, no.
    if (!_fixedLines)
      PromotionsEditor(
        items: _drafts,
        promotions: _promotions,
        showErrors: _showErrors,
        onChanged: () => setState(() {}),
        onAdd: _addPromotion,
        onRemove: _removePromotion,
      ),
    if (!_fixedLines && _hasWork) ...[
      AppButton.secondary(
        key: const Key('draft_save_local'),
        label: 'Guardar como borrador',
        icon: LucideIcons.fileText,
        onPressed: () => unawaited(_saveLocalDraft()),
      ),
      if (_draftNotice case final notice?)
        InfoBanner.success(
          key: const Key('draft_saved_notice'),
          message: notice,
        ),
    ],
    if (_proforma)
      AppButton.primary(
        key: const Key('draft_continue'),
        label: 'Continuar',
        showArrow: true,
        onPressed: _continue,
      )
    else ...[
      // El resumen con el total y la moneda de referencia, antes de
      // «Cobrar»: el equivalente se ve y se cambia sin abrir la hoja.
      DocumentSummaryCard(
        key: const Key('draft_items_summary'),
        items: _items,
        promotions: _promotionLines,
        form: PaymentForm.bolivares,
        bcvRate: context.exchangeRate?.rate,
        reference: _reference(context).rate,
        referenceControl: _referenceControl(context),
      ),
      AppButton.primary(
        key: const Key('draft_charge'),
        label: 'Cobrar ${formatCents(_totals.totalCents)}',
        icon: LucideIcons.fingerprint,
        onPressed: () => unawaited(_signing.run(() => _charge(context))),
      ),
      _switchCard(),
    ],
  ];

  // ─── 3, revisión de la proforma ──────────────────────────────────────────

  /// Forma y condicion de pago, el plazo, la validez, el resumen y el total
  /// de la proforma, sin medio de pago ni banco.
  List<Widget> _payment(DraftContext context) {
    final totals = _totals;
    final choice = _choice;
    final rate = context.exchangeRate;
    final paid = choice.foreignPaidCents;
    final igtf = igtfCents(
      totals.totalCents,
      _form,
      foreignBolivarCents: paid != null && rate != null
          ? bolivarCentsOfUsd(paid, rate.rate)
          : 0,
    );
    final toPay = totals.totalCents + igtf;
    final reference = _reference(context).rate;
    return [
      PaymentTermsFields(
        keyPrefix: 'draft',
        form: _form,
        condition: _condition,
        creditDays: _days,
        toPayCents: toPay,
        totalCents: totals.totalCents,
        rate: rate,
        foreignPaid: _foreignPaid,
        onForeignPaid: () => setState(() {}),
        onForm: (v) => setState(() => _form = v),
        onCondition: (v) => setState(() => _condition = v),
        onCreditDays: (v) => setState(() => _days = v),
      ),
      if (_proforma)
        OptionSelectField(
          fieldKey: 'draft_validity',
          label: 'Validez de la proforma',
          placeholder: 'Selecciona la validez',
          options: [for (final d in validities) '$d días'],
          value: '$_validity días',
          onChanged: (v) =>
              setState(() => _validity = int.parse(v.split(' ')[0])),
        ),
      if (_proforma) _guideField(),
      DocumentSummaryCard(
        items: _items,
        promotions: _promotionLines,
        form: _form,
        bcvRate: rate?.rate,
        foreignPaidCents: paid,
        reference: reference,
        referenceControl: _referenceControl(context),
      ),
      DataList.widgets(
        rows: [
          if (igtf > 0) ...[
            ('Total', Text(formatCents(totals.totalCents), style: _value)),
            (
              _form == PaymentForm.mixed
                  ? 'IGTF 3 % (parte en divisas)'
                  : 'IGTF 3 %',
              Text(formatCents(igtf), style: _value),
            ),
          ],
          (
            'Total a pagar',
            BolivaresAmount(
              key: const Key('draft_total_to_pay'),
              cents: toPay,
              style: AppTypography.cardTitle,
            ),
          ),
        ],
      ),
      // La tasa del dolar solo va aparte si el resumen no muestra ya la
      // de la moneda de referencia: una sola mencion de la tasa.
      if (rate == null || reference == null)
        Text(
          rate == null
              ? 'Hoy no hay tasa BCV publicada: por ahora solo puedes '
                    'facturar en bolívares.'
              : 'Tasa BCV: Bs. ${formatExchangeRate(rate.rate)} por US\$ '
                    '(fecha valor ${rate.valueDateText}).',
          key: const Key('draft_rate'),
          style: AppTypography.cardDescription,
        ),
    ];
  }

  List<Widget> _review(DraftContext context) {
    final request = _request(context);
    final totals = _totals;
    // La tasa pudo desaparecer con la divisa ya elegida (se vencio o se
    // releyo), o el monto del mixto no sirve: no se guarda hasta corregirlo.
    final blocked = PaymentTermsFields.blocked(
      form: _form,
      rate: context.exchangeRate,
      foreignPaidText: _foreignPaid.text,
      totalCents: totals.totalCents,
    );
    return [
      ..._payment(context),
      _preview(request),
      _switchCard(),
      AppCheckbox(
        key: const Key('draft_confirm'),
        value: _confirmed,
        onChanged: (value) => setState(() => _confirmed = value),
        label: 'Confirmo que el cliente, los ítems y los montos son correctos.',
      ),
      if (_error case final error?)
        InfoBanner.error(key: const Key('draft_error'), message: error),
      AppButton.primary(
        key: const Key('draft_save'),
        label: 'Guardar la proforma',
        isLoading: _saving,
        onPressed: _confirmed && !_saving && !blocked
            ? () => unawaited(_save(context))
            : null,
      ),
    ];
  }

  /// La vista previa es el mismo PDF que se descarga (03/12/2026): la
  /// etiqueta dice si es proforma o factura sin firmar, y debajo va el PDF.
  Widget _preview(ProformaRequest request) => Column(
    key: const Key('draft_preview'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      // Wrap y no Row: con texto grande en 320px la etiqueta baja de linea.
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            _proforma ? 'Proforma' : 'Factura',
            style: AppTypography.sectionTitle,
          ),
          StatusTag(
            label: _proforma ? 'Sin valor fiscal' : 'Sin firmar',
            tone: _proforma ? StatusTone.info : StatusTone.warning,
            dot: false,
          ),
        ],
      ),
      InvoicePdfView(
        key: const Key('draft_pdf'),
        document: draftDocument(request, proforma: _proforma, now: _previewAt),
      ),
    ],
  );

  /// El enlace entre factura y proforma: cambia el tipo de documento sin
  /// perder nada de lo escrito.
  Widget _switchCard() => AppCard(
    key: const Key('draft_switch_card'),
    showBorder: true,
    showShadow: false,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(
          _proforma
              ? '¿Ya se concretó la venta?'
              : '¿Aún no es momento de '
                    'facturar?',
          style: AppTypography.cardTitle,
        ),
        Text(
          _proforma
              ? 'Emite la factura con estos mismos datos.'
              : 'Haz una proforma con estos datos. No tiene valor fiscal y '
                    'luego la conviertes en factura.',
          style: AppTypography.cardDescription,
        ),
        AppTextLink(
          key: const Key('draft_switch_mode'),
          label: _proforma ? 'Emitir como factura' : 'Hacer una proforma',
          icon: LucideIcons.fileText,
          contentAlignment: Alignment.centerLeft,
          onPressed: _switchMode,
        ),
      ],
    ),
  );

  // ─── resultado ───────────────────────────────────────────────────────────

  Widget _result(FiscalDocument done) {
    final client = nameForSentence(done.receiver.name);
    final expires = done.expiresAt;
    final home = AppButton.ghost(
      key: const Key('draft_home'),
      label: 'Volver a facturación',
      onPressed: widget.onHome,
    );
    if (_proforma) {
      return InvoicingResultView(
        processName: _name,
        totalSteps: _totalSteps,
        onClose: widget.onHome,
        title: 'Proforma guardada',
        amountCents: done.totals.total,
        message:
            'Cuando tu cliente la apruebe, conviértela en factura desde su '
            'detalle.',
        actions: [
          AppButton.primary(
            key: const Key('draft_view'),
            label: 'Ver la proforma',
            onPressed: () => widget.onDocument?.call(done.id),
          ),
          AppButton.secondary(
            key: const Key('draft_another'),
            label: 'Hacer otra proforma',
            icon: LucideIcons.plus,
            onPressed: _another,
          ),
          home,
        ],
        children: [
          DataList(
            rows: [
              ('Proforma', 'Nº ${done.number}'),
              ('Cliente', client),
              if (expires != null) ('Válida hasta', formatShortDate(expires)),
              ('Total estimado', formatCents(done.totals.total)),
            ],
          ),
        ],
      );
    }
    return InvoicingResultView(
      processName: _name,
      totalSteps: _totalSteps,
      onClose: widget.onHome,
      title: 'Factura emitida',
      amountCents: done.totals.totalToPay,
      message: 'La firmamos y se la enviamos a $client.',
      actions: [
        AppButton.primary(
          key: const Key('draft_view'),
          label: 'Ver la factura',
          onPressed: () => widget.onDocument?.call(done.id),
        ),
        AppButton.secondary(
          key: const Key('draft_another'),
          label: 'Emitir otra factura',
          icon: LucideIcons.plus,
          onPressed: _another,
        ),
        home,
      ],
      children: [
        ReceiverNoticeBanner(document: done),
        DataList(
          rows: [
            ('Factura', 'Nº ${done.number}'),
            ('Nº de control', done.controlNumber ?? ''),
            ('Total', formatCents(done.totals.total)),
            if (done.totals.igtf > 0)
              ('Total con IGTF', formatCents(done.totals.totalToPay)),
          ],
        ),
      ],
    );
  }
}

/// Estilo del valor de una fila de datos.
const TextStyle _value = AppTypography.dataValue;

/// El nombre de una parte y, debajo, su RIF chico y gris (`NombreRif`).
class _NameAndRif extends StatelessWidget {
  const _NameAndRif({required this.name, required this.taxId});

  final String name;
  final String taxId;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(nameForSentence(name), style: _value, textAlign: TextAlign.end),
      Text(
        _DocumentWizardState._noDashes(taxId),
        style: AppTypography.cardDescription,
      ),
    ],
  );
}

/// Factura general (a nombre de «Cliente», RIF -1) o personalizada.
enum _ClientKind { general, personalized }
