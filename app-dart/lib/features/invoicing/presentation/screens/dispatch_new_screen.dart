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
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_checkbox.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/document_number_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/upper_case_formatter.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/dispatch_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/dispatch.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/invoice_draft_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/dispatch_wizard_notifier.dart';
import 'package:seniat/features/invoicing/presentation/widgets/dispatch_widgets.dart';
import 'package:seniat/features/invoicing/presentation/widgets/invoicing_result_view.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// El asistente de una orden de entrega o guia de despacho (flujo unico,
/// las mismas reglas para las dos), en dos pasos: el tipo, el motivo y los
/// datos del traslado y del transporte; y la mercancia con su precio y su
/// peso (en el despacho de una factura, cuanto sale de cada linea, sin
/// pasar de lo pendiente). Se firma con la hoja compartida [SignSheet],
/// como las notas.
///
/// [type] es el tipo con que arranca (se cambia en el paso 1) e
/// [invoiceId] la factura de la que nace (orden o guia); sin ella el motivo
/// es obligatorio. El precio va segun el motivo (`dispatchPriceMode`) y el
/// peso segun la unidad (`dispatchWeightRequired`).
///
/// No navega: [onBack] vuelve, [onDispatch] abre el despacho emitido y
/// [onCertificate] lleva al certificado.
class DispatchNewScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const DispatchNewScreen({
    required this.type,
    super.key,
    this.invoiceId,
    this.onBack,
    this.onDispatch,
    this.onCertificate,
    this.today = DateTime.now,
  });

  /// El tipo con que arranca: orden o guia.
  final DispatchType type;

  /// La factura de la que nace; `null` sin factura.
  final String? invoiceId;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Abre un despacho, con su id (el recien emitido).
  final ValueChanged<String>? onDispatch;

  /// Lleva al certificado de facturacion.
  final VoidCallback? onCertificate;

  /// El reloj del minimo de la fecha del traslado; los tests lo fijan.
  final DateTime Function() today;

  Widget _frame(List<Widget> children) => ProcessScaffold(
    processName: type.label,
    step: 1,
    totalSteps: 2,
    title: type.label,
    onBack: onBack,
    children: children,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = dispatchWizardProvider(invoiceId);
    final async = ref.watch(provider);
    return switch (async) {
      AsyncData(:final value) when !value.certificateActive => _frame([
        const InfoBanner.info(
          key: Key('dispatch_new_no_certificate'),
          title: 'Necesitas tu certificado de facturación',
          message:
              'El despacho se firma con el certificado, igual que una '
              'factura. Cuando lo tengas activo, vuelve aquí.',
        ),
        AppButton.primary(
          key: const Key('dispatch_new_certificate'),
          label: 'Ver el certificado',
          icon: LucideIcons.shieldCheck,
          onPressed: onCertificate,
        ),
      ]),
      AsyncData(:final value)
          when value.issued == null &&
              type == DispatchType.dispatchGuide &&
              value.deliveries != null &&
              activeGuideOf(value.deliveries!) != null =>
        _frame([
          EmptyStateView(
            key: const Key('dispatch_new_has_guide'),
            icon: LucideIcons.fileText,
            title: 'Esta factura ya tiene su guía',
            message:
                'Por ahora cada factura lleva una sola guía de despacho '
                '(Nº ${activeGuideOf(value.deliveries!)!.number}). Si te '
                'equivocaste, anúlala y emite otra.',
          ),
          if (onDispatch != null)
            AppButton.primary(
              key: const Key('dispatch_new_open_guide'),
              label: 'Ver la guía',
              onPressed: () =>
                  onDispatch!(activeGuideOf(value.deliveries!)!.id),
            ),
          if (onBack != null)
            AppButton.secondary(
              key: const Key('dispatch_new_back'),
              label: 'Volver',
              onPressed: onBack,
            ),
        ]),
      AsyncData(:final value)
          when value.issued == null &&
              value.deliveries != null &&
              value.deliveries!.lines.every((l) => l.pending <= 0) =>
        _frame([
          const EmptyStateView(
            key: Key('dispatch_new_complete'),
            icon: LucideIcons.circleCheck,
            title: 'Toda la mercancía ya salió',
            message:
                'Las órdenes y guías anteriores ya cubren todo lo '
                'facturado.',
          ),
          if (onBack != null)
            AppButton.secondary(
              key: const Key('dispatch_new_back'),
              label: 'Volver',
              onPressed: onBack,
            ),
        ]),
      AsyncData(:final value) => _DispatchForm(
        key: ValueKey('${type.code}_$invoiceId'),
        initialType: type,
        invoiceId: invoiceId,
        data: value,
        today: today,
        onBack: onBack,
        onDispatch: onDispatch,
      ),
      AsyncError(:final error) => _frame([
        EmptyStateView(
          icon: LucideIcons.cloudOff,
          iconColor: AppColors.error,
          title: 'No pudimos preparar el despacho',
          message: failureOf(error).message,
        ),
        AppButton.primary(
          key: const Key('dispatch_new_retry'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(provider),
        ),
      ]),
      _ => _frame(const [
        Center(
          key: Key('dispatch_new_loading'),
          child: CircularProgressIndicator(),
        ),
      ]),
    };
  }
}

/// Lo escrito de una linea: cantidad, unidad, (sin factura) descripcion y
/// precio, y los pesos.
class _LineDraft {
  _LineDraft({this.invoiceLine})
    : quantity = TextEditingController(),
      description = TextEditingController(),
      price = TextEditingController(),
      unitWeight = TextEditingController(),
      totalWeight = TextEditingController() {
    _applyPreset(null);
  }

  final int? invoiceLine;
  final TextEditingController quantity;
  final TextEditingController description;
  final TextEditingController price;
  final TextEditingController unitWeight;
  final TextEditingController totalWeight;

  /// El codigo de la unidad elegida (`dispatchUnits`).
  String unit = dispatchDefaultUnit;

  /// El peso unitario que se precargo por la unidad, si no se toco.
  String? _preset;

  /// Cambia la unidad y, si el peso unitario no se escribio a mano,
  /// precarga el de la nueva (1 kg por KG, 1000 por TON).
  void changeUnit(String code) {
    final previous = _preset;
    unit = code;
    if (unitWeight.text.isEmpty || unitWeight.text == previous) {
      _applyPreset(previous);
    }
  }

  void _applyPreset(String? previous) {
    final grams = dispatchUnitWeightPreset(unit);
    final text = grams == null ? '' : weightFieldText(grams);
    _preset = grams == null ? null : text;
    if (totalWeight.text.isEmpty &&
        (unitWeight.text.isEmpty || unitWeight.text == previous)) {
      unitWeight.text = text;
    }
  }

  void dispose() {
    quantity.dispose();
    description.dispose();
    price.dispose();
    unitWeight.dispose();
    totalWeight.dispose();
  }
}

class _DispatchForm extends ConsumerStatefulWidget {
  const _DispatchForm({
    required this.initialType,
    required this.invoiceId,
    required this.data,
    required this.today,
    required this.onBack,
    required this.onDispatch,
    super.key,
  });

  final DispatchType initialType;
  final String? invoiceId;
  final DispatchWizardData data;
  final DateTime Function() today;
  final VoidCallback? onBack;
  final ValueChanged<String>? onDispatch;

  @override
  ConsumerState<_DispatchForm> createState() => _DispatchFormState();
}

class _DispatchFormState extends ConsumerState<_DispatchForm> {
  static const _totalSteps = 2;

  final SingleFlight _signing = SingleFlight();
  final GlobalKey<FormState> _firstForm = GlobalKey<FormState>();
  final GlobalKey<FormState> _linesForm = GlobalKey<FormState>();

  final _recipientRif = TextEditingController();
  final _recipientName = TextEditingController();
  final _destination = TextEditingController();
  final _reasonText = TextEditingController();
  final _plate = TextEditingController();
  final _vehicle = TextEditingController();
  final _vehicleBrand = TextEditingController();
  final _vehicleModel = TextEditingController();
  final _transportNumber = TextEditingController();
  final _driverId = TextEditingController();
  final _driverName = TextEditingController();
  final _driverContact = TextEditingController();
  final _transferDateText = TextEditingController();

  late DispatchType _type = widget.initialType;

  /// Las letras del documento, en el orden de Facturacion.
  static const _documentTypes = ['V', 'E', 'J', 'P', 'G', 'C'];

  /// La letra del RIF o la cedula del destinatario y del conductor.
  String _recipientType = 'V';
  String _driverType = 'V';
  String? _recipientRifError;
  String? _driverIdError;

  /// El tipo de vehiculo: de el sale la licencia que se exige.
  VehicleType? _vehicleType;
  String? _vehicleTypeError;

  /// Con factura es la venta. Sin factura, la orden y la guia arrancan sin
  /// motivo: se elige (flujo unico, como en la web).
  late DispatchReason? _reason = _withInvoice ? DispatchReason.sale : null;
  String? _reasonError;

  /// «Incluir precios» con los motivos en que es opcional.
  bool _pricesChosen = false;

  /// `AAAA-MM-DD`; `null` es hoy (no viaja y el core pone la de hoy).
  String? _transferDate;

  /// Las lineas: en el despacho de una factura, una por linea con
  /// pendiente; sin factura, las que se agregan.
  late final List<_LineDraft> _lines = _initialLines();

  int _step = 1;
  bool _confirmed = false;
  String? _linesError;

  bool get _withInvoice => widget.invoiceId != null;
  InvoiceDeliveries? get _deliveries => widget.data.deliveries;

  DispatchPriceMode get _priceMode =>
      dispatchPriceMode(_reason, withInvoice: _withInvoice);

  /// Si las lineas llevan precio escrito (sin factura).
  bool get _withPrices => switch (_priceMode) {
    DispatchPriceMode.required => true,
    DispatchPriceMode.optional => _pricesChosen,
    DispatchPriceMode.none || DispatchPriceMode.fromInvoice => false,
  };

  bool get _asksRecipient =>
      dispatchAsksRecipient(_reason, withInvoice: _withInvoice);

  String get _title =>
      _type == DispatchType.deliveryOrder &&
          !_withInvoice &&
          _reason == DispatchReason.warehouseTransfer
      ? 'Traslado interno'
      : _type.label;

  List<_LineDraft> _initialLines() {
    final deliveries = _deliveries;
    if (deliveries == null) return [_LineDraft()];
    return [
      for (final line in deliveries.lines)
        if (line.pending > 0) _LineDraft(invoiceLine: line.line),
    ];
  }

  InvoiceDeliveryLine? _deliveryLine(int? invoiceLine) {
    for (final line in _deliveries?.lines ?? const <InvoiceDeliveryLine>[]) {
      if (line.line == invoiceLine) return line;
    }
    return null;
  }

  @override
  void dispose() {
    for (final c in [
      _recipientRif,
      _recipientName,
      _destination,
      _reasonText,
      _plate,
      _vehicle,
      _vehicleBrand,
      _vehicleModel,
      _transportNumber,
      _driverId,
      _driverName,
      _driverContact,
      _transferDateText,
    ]) {
      c.dispose();
    }
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  static final _noControl = FilteringTextInputFormatter.deny(
    dispatchControlChars,
  );
  static final _code = FilteringTextInputFormatter.allow(
    RegExp('[A-Za-z0-9]'),
  );
  static final _decimal = FilteringTextInputFormatter.allow(
    RegExp('[0-9.,]'),
  );

  /// La solicitud con lo escrito. Los textos van recortados y lo vacio no
  /// viaja: el mismo valor entra al cuerpo y al texto que se firma.
  DispatchRequest _request() {
    final issuer = widget.data.issuer;
    final withPrices = _withPrices;
    return DispatchRequest(
      type: _type,
      invoiceId: widget.invoiceId,
      issuer: !_withInvoice && issuer != null
          ? DispatchParty(
              taxId: issuer.taxId,
              name: issuer.name,
              address: issuer.address,
            )
          : null,
      recipient: _asksRecipient
          ? DispatchParty(
              taxId: clientTaxIdOf(_recipientType, _recipientRif.text),
              name: _recipientName.text.trim(),
            )
          : null,
      destination: _destination.text.trim(),
      reason: _reason,
      reasonDescription: _reason == DispatchReason.other
          ? optionalText(_reasonText.text)
          : null,
      transferDate: _transferDate,
      // Con factura el precio lo copia el core: no se declara.
      withPrices: _priceMode == DispatchPriceMode.fromInvoice
          ? null
          : withPrices,
      transport: DispatchTransport(
        plate: _plate.text.trim(),
        vehicle: optionalText(_vehicle.text),
        vehicleType: _vehicleType,
        vehicleBrand: optionalText(_vehicleBrand.text),
        vehicleModel: optionalText(_vehicleModel.text),
        transportNumber: optionalText(_transportNumber.text),
        driverId: normalizeTaxId('$_driverType${_driverId.text.trim()}'),
        driverName: _driverName.text.trim(),
        driverContact: optionalText(_driverContact.text),
      ),
      lines: [
        for (final line in _lines)
          if (parseQuantity(line.quantity.text) case final quantity?)
            _requestLine(line, quantity, withPrices: withPrices),
      ],
    );
  }

  DispatchRequestLine _requestLine(
    _LineDraft line,
    QuantityMicros quantity, {
    required bool withPrices,
  }) {
    final total = parseWeight(line.totalWeight.text);
    return DispatchRequestLine(
      invoiceLine: line.invoiceLine,
      quantity: quantity,
      unit: optionalText(line.unit),
      description: line.invoiceLine == null
          ? optionalText(line.description.text)
          : null,
      unitPriceCents: withPrices ? parseDispatchPrice(line.price.text) : null,
      // El total escrito manda: el unitario no viaja con el.
      unitWeightGrams: total == null ? parseWeight(line.unitWeight.text) : null,
      totalWeightGrams: total,
    );
  }

  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();
    final now = caracasDate(widget.today());
    final first = DateTime(now.year, now.month, now.day);
    final selected = await showDatePicker(
      context: context,
      initialDate: first,
      firstDate: first,
      lastDate: DateTime(first.year + 1, first.month, first.day),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Fecha del traslado',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _transferDate = isoDate(selected);
      _transferDateText.text = formatIsoDate(_transferDate!);
    });
  }

  /// Lo que falta o sobra en el RIF o la cedula del destinatario, o `null`.
  String? _recipientProblem() {
    if (!_asksRecipient) return null;
    if (_recipientRif.text.trim().isEmpty) {
      return 'Escribe el RIF o la cédula del destinatario.';
    }
    return isValidTaxId(clientTaxIdOf(_recipientType, _recipientRif.text))
        ? null
        : 'Revisa el RIF (la letra y los nueve dígitos) o la cédula.';
  }

  /// Lo que falta o sobra en la cedula del conductor, o `null`.
  String? _driverProblem() {
    final digits = _driverId.text.trim();
    if (digits.isEmpty) return 'Escribe la cédula del conductor.';
    return digits.length > 9
        ? 'Revisa la cédula del conductor: la letra y hasta nueve dígitos.'
        : null;
  }

  void _continue() {
    final fieldsValid = _firstForm.currentState?.validate() ?? false;
    final reasonMissing = _reason == null;
    final recipientProblem = _recipientProblem();
    final driverProblem = _driverProblem();
    final vehicleMissing = _vehicleType == null;
    setState(() {
      _reasonError = reasonMissing ? 'Elige el motivo del traslado.' : null;
      _recipientRifError = recipientProblem;
      _driverIdError = driverProblem;
      _vehicleTypeError = vehicleMissing ? 'Elige el tipo de vehículo.' : null;
    });
    if (!fieldsValid ||
        reasonMissing ||
        recipientProblem != null ||
        driverProblem != null ||
        vehicleMissing) {
      return;
    }
    setState(() => _step = 2);
  }

  bool _validateLines() {
    final fieldsValid = _linesForm.currentState?.validate() ?? false;
    final any = _lines.any((l) => parseQuantity(l.quantity.text) != null);
    setState(
      () => _linesError = any
          ? null
          : _withInvoice
          ? 'Escribe cuánto sale de al menos una línea.'
          : 'Agrega al menos una línea con lo que se traslada.',
    );
    return fieldsValid && any;
  }

  Future<void> _sign() async {
    if (!_validateLines()) return;
    final request = _request();
    final notifier = ref.read(
      dispatchWizardProvider(widget.invoiceId).notifier,
    );
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la ${_type.label.toLowerCase()}',
      rows: [
        ('Documento', _title),
        if (_deliveries case final d?) ('Factura', 'Nº ${d.number}'),
        if (request.recipient case final r?) ('Destinatario', r.name),
        ('Destino', request.destination),
        ('Mercancía', linesCountText(request.lines.length)),
        ...dispatchRequestTotalsFacts(request),
      ],
      onBiometrics: () => notifier.confirmBiometrics(_type),
      onSign: (key) => notifier.issue(request, key: key),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.issued case final issued?) return _done(issued);
    return ProcessScaffold(
      processName: _title,
      step: _step,
      totalSteps: _totalSteps,
      title: _title,
      subtitle: switch (_deliveries) {
        final d? => 'Sobre la factura Nº ${d.number}',
        null => null,
      },
      onBack: _step == 2
          ? () => setState(() {
              _step = 1;
              _confirmed = false;
            })
          : widget.onBack,
      children: _step == 1 ? _first() : _second(),
    );
  }

  // ─── 1, tipo, motivo, traslado y transporte ─────────────────────────────

  Widget _text(
    String key,
    String label,
    TextEditingController controller, {
    required int maxLength,
    String? requiredMessage,
    String? hint,
    String? helper,
    bool code = false,
    int maxLines = 1,
  }) => AppTextField(
    key: Key(key),
    label: label,
    hint: hint,
    helperText: helper,
    controller: controller,
    isRequired: requiredMessage != null,
    maxLength: maxLength,
    maxLines: maxLines,
    textCapitalization: code
        ? TextCapitalization.characters
        : TextCapitalization.sentences,
    inputFormatters: [
      if (code) ...[_code, const UpperCaseFormatter()],
      _noControl,
    ],
    validator: requiredMessage == null
        ? null
        : (value) => requiredTextError(value ?? '', requiredMessage),
  );

  List<Widget> _first() => [
    Form(
      key: _firstForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            _withInvoice
                ? 'Ampara la mercancía de la factura que sale ahora: toda o '
                      'una parte.'
                : 'Ampara mercancía que sale sin factura: una venta que se '
                      'facturará después o un traslado sin venta.',
            style: AppTypography.paragraph,
          ),
          // Orden y guia siguen las mismas reglas (15/12): el tipo solo
          // cambia el nombre que se imprime y la serie del numero.
          const Text('Documento', style: AppTypography.fieldLabel),
          SegmentedChoice<DispatchType>(
            options: [for (final t in DispatchType.values) (t, t.label)],
            selected: _type,
            keyOf: (t) => 'dispatch_type_${t.code}',
            onSelected: (t) => setState(() => _type = t),
          ),
          const Text('Motivo', style: AppTypography.sectionTitle),
          if (_withInvoice)
            const Text(
              'Venta: la mercancía de la factura.',
              key: Key('dispatch_reason_sale'),
              style: AppTypography.cardDescription,
            )
          else ...[
            CatalogSelectField(
              fieldKey: 'dispatch_reason',
              label: 'Motivo del traslado',
              placeholder: 'Elige el motivo',
              options: [
                for (final r in dispatchReasonsFor(withInvoice: false))
                  CatalogOption(code: r.code, label: r.label),
              ],
              value: switch (_reason) {
                final r? => CatalogOption(code: r.code, label: r.label),
                null => null,
              },
              onChanged: (option) => setState(() {
                _reason = DispatchReason.fromCode(option.code);
                _reasonError = null;
              }),
              onRetry: () {},
            ),
            if (_reasonError case final error?)
              Text(
                error,
                key: const Key('dispatch_reason_error'),
                style: AppTypography.cardDescription.copyWith(
                  color: AppColors.error,
                ),
              ),
            if (_reason == DispatchReason.other)
              _text(
                'dispatch_reason_text',
                'Descripción del motivo',
                _reasonText,
                maxLength: dispatchLongTextMax,
                requiredMessage: 'Describe el motivo del traslado.',
                helper: otherReasonHint,
              ),
          ],
          if (_asksRecipient) ...[
            const Text('Destinatario', style: AppTypography.sectionTitle),
            DocumentNumberField(
              typeKey: const Key('dispatch_recipient_rif_type'),
              numberKey: const Key('dispatch_recipient_rif'),
              label: 'RIF o cédula',
              type: _recipientType,
              types: _documentTypes,
              hint: '123456789',
              helperText: 'El RIF con sus 9 dígitos, o la cédula (V o E).',
              controller: _recipientRif,
              errorText: _recipientRifError,
              onTypeChanged: (type) => setState(() {
                _recipientType = type;
                _recipientRifError = null;
              }),
              onChanged: (_) {
                if (_recipientRifError != null) {
                  setState(() => _recipientRifError = null);
                }
              },
            ),
            _text(
              'dispatch_recipient_name',
              'Nombre o razón social',
              _recipientName,
              maxLength: dispatchNameMax,
              requiredMessage: 'Escribe el nombre del destinatario.',
            ),
          ],
          const Text('Traslado', style: AppTypography.sectionTitle),
          _text(
            'dispatch_destination',
            'Dirección de destino',
            _destination,
            maxLength: dispatchLongTextMax,
            maxLines: 2,
            requiredMessage: 'Escribe la dirección de destino.',
          ),
          AppTextField(
            key: const Key('dispatch_transfer_date'),
            label: 'Fecha del traslado',
            hint: 'Hoy',
            controller: _transferDateText,
            suffixIcon: LucideIcons.calendar,
            helperText: 'Si no la eliges, es hoy. No puede ser anterior.',
            onTap: () => unawaited(_pickDate()),
          ),
          const Text('Vehículo', style: AppTypography.sectionTitle),
          CatalogSelectField(
            fieldKey: 'dispatch_vehicle_type',
            label: 'Tipo de vehículo',
            placeholder: 'Elige el tipo',
            options: [
              for (final t in VehicleType.values)
                CatalogOption(code: t.code, label: t.label),
            ],
            value: switch (_vehicleType) {
              final t? => CatalogOption(code: t.code, label: t.label),
              null => null,
            },
            onChanged: (option) => setState(() {
              _vehicleType = VehicleType.fromCode(option.code);
              _vehicleTypeError = null;
            }),
            onRetry: () {},
          ),
          if (_vehicleTypeError case final error?)
            Text(
              error,
              key: const Key('dispatch_vehicle_type_error'),
              style: AppTypography.cardDescription.copyWith(
                color: AppColors.error,
              ),
            ),
          InfoBanner.info(
            key: const Key('dispatch_vehicle_license'),
            icon: LucideIcons.idCard,
            child: Text.rich(
              TextSpan(
                children: switch (_vehicleType) {
                  final t? => [
                    const TextSpan(text: 'Licencia requerida: '),
                    TextSpan(
                      text: dispatchLicenseText(t.license),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const TextSpan(text: ' · según el tipo de vehículo'),
                  ],
                  null => [
                    const TextSpan(
                      text:
                          'La licencia se determina según el tipo de vehículo.',
                    ),
                  ],
                },
              ),
              style: AppTypography.cardDescription,
            ),
          ),
          _text(
            'dispatch_vehicle',
            'Vehículo (opcional)',
            _vehicle,
            hint: 'Camión NPR blanco',
            maxLength: dispatchVehicleMax,
          ),
          _text(
            'dispatch_vehicle_brand',
            'Marca (opcional)',
            _vehicleBrand,
            hint: 'Chevrolet',
            maxLength: dispatchTransportFieldMax,
          ),
          _text(
            'dispatch_vehicle_model',
            'Modelo (opcional)',
            _vehicleModel,
            hint: 'NPR',
            maxLength: dispatchTransportFieldMax,
          ),
          _text(
            'dispatch_plate',
            'Placa',
            _plate,
            code: true,
            maxLength: dispatchShortCodeMax,
            requiredMessage: 'Escribe la placa del vehículo.',
          ),
          _text(
            'dispatch_transport_number',
            'Nº de transporte (opcional)',
            _transportNumber,
            code: true,
            maxLength: dispatchTransportFieldMax,
          ),
          const Text('Conductor', style: AppTypography.sectionTitle),
          _text(
            'dispatch_driver_name',
            'Nombre del conductor',
            _driverName,
            maxLength: dispatchNameMax,
            requiredMessage: 'Escribe el nombre del conductor.',
          ),
          DocumentNumberField(
            typeKey: const Key('dispatch_driver_id_type'),
            numberKey: const Key('dispatch_driver_id'),
            label: 'Cédula del conductor',
            type: _driverType,
            types: _documentTypes,
            controller: _driverId,
            errorText: _driverIdError,
            onTypeChanged: (type) => setState(() {
              _driverType = type;
              _driverIdError = null;
            }),
            onChanged: (_) {
              if (_driverIdError != null) {
                setState(() => _driverIdError = null);
              }
            },
          ),
          _text(
            'dispatch_driver_contact',
            'Nro. de contacto (opcional)',
            _driverContact,
            hint: '0414-1234567',
            maxLength: dispatchTransportFieldMax,
          ),
        ],
      ),
    ),
    AppButton.primary(
      key: const Key('dispatch_continue'),
      label: 'Continuar',
      showArrow: true,
      onPressed: _continue,
    ),
  ];

  // ─── 2, mercancía, revisión y firma ─────────────────────────────────────

  /// «Incluir precios» segun el motivo: fijo en la venta, oculto en el
  /// traslado entre almacenes y libre en los demas; con factura los copia
  /// el core.
  List<Widget> _pricesControl() => switch (_priceMode) {
    DispatchPriceMode.none => const [],
    DispatchPriceMode.fromInvoice => const [
      InfoBanner.info(
        key: Key('dispatch_prices_from_invoice'),
        message:
            'Los precios se copian de la factura: referenciales, sin IVA. '
            'No se escriben aquí.',
      ),
    ],
    DispatchPriceMode.required => const [
      AppCheckbox(
        key: Key('dispatch_with_prices'),
        value: true,
        onChanged: null,
        label: 'Incluir precios (obligatorio en una venta)',
      ),
    ],
    DispatchPriceMode.optional => [
      AppCheckbox(
        key: const Key('dispatch_with_prices'),
        value: _pricesChosen,
        onChanged: (value) => setState(() {
          _pricesChosen = value;
          _confirmed = false;
        }),
        label: 'Incluir precios',
      ),
    ],
  };

  List<Widget> _second() => [
    Text(
      _withInvoice
          ? 'Escribe cuánto sale de cada línea y su peso. Deja en blanco las '
                'que no salen ahora; no puede pasar de lo pendiente.'
          : 'Escribe lo que se traslada: cantidad, unidad, descripción y '
                'peso. Con unidades que no son de medida (UND, CAJA…) el '
                'peso es obligatorio.',
      style: AppTypography.paragraph,
    ),
    ..._pricesControl(),
    Form(
      key: _linesForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          for (final (index, line) in _lines.indexed) _lineCard(index, line),
        ],
      ),
    ),
    if (!_withInvoice && _lines.length < dispatchMaxLines)
      AppButton.ghost(
        key: const Key('dispatch_add_line'),
        label: 'Agregar línea',
        icon: LucideIcons.plus,
        onPressed: () => setState(() => _lines.add(_LineDraft())),
      ),
    if (_linesError case final error?)
      InfoBanner.error(key: const Key('dispatch_lines_error'), message: error),
    const Text('Resumen', style: AppTypography.sectionTitle),
    NoteFacts(key: const Key('dispatch_summary'), _summary()),
    AppCheckbox(
      key: const Key('dispatch_confirm'),
      value: _confirmed,
      onChanged: (value) => setState(() => _confirmed = value),
      label:
          'Confirmo que los datos del traslado y la mercancía son correctos.',
    ),
    AppButton.primary(
      key: const Key('dispatch_sign'),
      label: 'Firmar y emitir',
      icon: LucideIcons.shieldCheck,
      onPressed: _confirmed ? () => unawaited(_signing.run(_sign)) : null,
    ),
  ];

  List<(String, String)> _summary() {
    final request = _request();
    return [
      ('Documento', _title),
      if (request.recipient case final r?)
        ('Destinatario', r.name.isEmpty ? '—' : r.name),
      if (request.reason case final r?) ('Motivo', r.label),
      ('Destino', request.destination),
      (
        'Fecha del traslado',
        request.transferDate == null
            ? 'Hoy'
            : formatIsoDate(request.transferDate!),
      ),
      ('Placa', request.transport.plate),
      ('Conductor', request.transport.driverName),
      ...dispatchRequestTotalsFacts(request),
    ];
  }

  /// Si la linea se valida: sin factura todas; con factura, las que salen.
  bool _counts(_LineDraft line, {required bool free}) =>
      free || line.quantity.text.trim().isNotEmpty;

  Widget _lineCard(int index, _LineDraft line) {
    final delivery = _deliveryLine(line.invoiceLine);
    final free = line.invoiceLine == null;
    return AppCard(
      key: Key('dispatch_line_card_$index'),
      showBorder: true,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          if (delivery != null) ...[
            Text(delivery.description, style: AppTypography.cardTitle),
            Text(
              'Facturado ${formatDispatchQuantity(delivery.invoiced)} · '
              'entregado ${formatDispatchQuantity(delivery.delivered)} · '
              'pendiente ${formatDispatchQuantity(delivery.pending)}',
              key: Key('dispatch_line_pending_${delivery.line}'),
              style: AppTypography.cardDescription,
            ),
          ] else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Línea ${index + 1}', style: AppTypography.cardTitle),
                if (_lines.length > 1)
                  AppButton.destructiveGhost(
                    key: Key('dispatch_remove_line_$index'),
                    label: 'Quitar',
                    icon: LucideIcons.trash2,
                    size: AppButtonSize.sm,
                    onPressed: () => setState(() {
                      _lines.removeAt(index).dispose();
                    }),
                  ),
              ],
            ),
          if (free)
            AppTextField(
              key: Key('dispatch_line_description_$index'),
              label: 'Descripción',
              controller: line.description,
              isRequired: true,
              maxLength: dispatchDescriptionMax,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [_noControl],
              validator: (value) => requiredTextError(
                value ?? '',
                'Escribe la descripción.',
              ),
            ),
          AppTextField(
            key: Key('dispatch_line_quantity_$index'),
            label: 'Cantidad',
            hint: delivery == null
                ? '1'
                : formatDispatchQuantity(delivery.pending),
            controller: line.quantity,
            isRequired: free,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_decimal],
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final text = value ?? '';
              // En el despacho de una factura, una linea en blanco no sale.
              if (!free && text.trim().isEmpty) return null;
              return dispatchQuantityError(text, pending: delivery?.pending);
            },
          ),
          // La unidad se elige de la lista (14/12); el core la exige de
          // ella. Una que no este en la lista se conserva como opcion.
          CatalogSelectField(
            fieldKey: 'dispatch_line_unit_$index',
            label: 'Unidad',
            placeholder: 'Elige la unidad',
            options: [
              for (final (code, label) in dispatchUnitOptions(line.unit))
                CatalogOption(code: code, label: label),
            ],
            value: CatalogOption(code: line.unit, label: line.unit),
            onChanged: (option) => setState(() => line.changeUnit(option.code)),
            onRetry: () {},
          ),
          if (_withPrices && free)
            AppTextField(
              key: Key('dispatch_line_price_$index'),
              label: 'Precio unitario (Bs.)',
              helperText: 'Referencial, sin IVA.',
              controller: line.price,
              isRequired: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [_decimal],
              onChanged: (_) => setState(() {}),
              validator: (value) => _counts(line, free: free)
                  ? dispatchPriceError(value ?? '')
                  : null,
            ),
          AppTextField(
            key: Key('dispatch_line_unit_weight_$index'),
            label: 'Peso unitario (kg)',
            controller: line.unitWeight,
            isRequired: dispatchWeightRequired(line.unit),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_decimal],
            onChanged: (_) => setState(() {}),
            validator: (value) =>
                _counts(line, free: free) &&
                    (value ?? '').trim().isNotEmpty &&
                    parseWeight(value!) == null
                ? 'Escribe un peso mayor que cero, con hasta 3 decimales.'
                : null,
          ),
          AppTextField(
            key: Key('dispatch_line_total_weight_$index'),
            label: 'Peso total de la línea (kg)',
            helperText: 'Si lo pesaste en báscula. Si lo escribes, manda.',
            controller: line.totalWeight,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_decimal],
            onChanged: (value) => setState(() {
              if (value.trim().isNotEmpty) line.unitWeight.clear();
            }),
            validator: (value) => _counts(line, free: free)
                ? dispatchWeightError(
                    unit: line.unit,
                    unitWeight: line.unitWeight.text,
                    totalWeight: value ?? '',
                  )
                : null,
          ),
        ],
      ),
    );
  }

  // ─── resultado ───────────────────────────────────────────────────────────

  Widget _done(Dispatch issued) => InvoicingResultView(
    processName: _title,
    totalSteps: _totalSteps,
    onClose: widget.onBack,
    title: '${issued.type.label} emitida',
    message:
        'La firmamos con tu certificado. Llévala con la mercancía durante el '
        'traslado.',
    actions: [
      AppButton.primary(
        key: const Key('dispatch_view'),
        label: 'Ver el despacho',
        onPressed: () => widget.onDispatch?.call(issued.id),
      ),
      AppButton.secondary(
        key: const Key('dispatch_done_back'),
        label: 'Volver',
        onPressed: widget.onBack,
      ),
    ],
    children: [
      NoteFacts([
        ('${issued.type.label} Nº', issued.number),
        ('Nº de control', issued.controlNumber ?? ''),
        ('Estado', dispatchStateLabel(issued)),
        ('Mercancía', linesCountText(issued.lines.length)),
        ...dispatchTotalsFacts(issued),
      ]),
    ],
  );
}
