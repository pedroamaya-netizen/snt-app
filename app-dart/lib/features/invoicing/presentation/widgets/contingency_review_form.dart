import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/invoicing/domain/contingency_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/presentation/widgets/bolivares_amount.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';

/// Los datos de la factura de papel ya revisados y validados.
class ContingencyDraft {
  /// Crea el borrador.
  const ContingencyDraft({
    required this.number,
    required this.control,
    required this.date,
    required this.receiverTaxId,
    required this.receiverName,
    required this.items,
    required this.paperTotalCents,
    required this.reason,
  });

  /// Numero normalizado a 6 digitos.
  final String number;

  /// Control normalizado, `00-000451`.
  final String control;

  /// Fecha `AAAA-MM-DD`.
  final String date;

  /// RIF del receptor, sin guiones.
  final String receiverTaxId;

  /// Nombre del receptor.
  final String receiverName;

  /// Items.
  final List<ContingencyItem> items;

  /// Total que dice el papel, en centimos.
  final int paperTotalCents;

  /// Motivo de la contingencia.
  final ContingencyReason reason;
}

/// Revision de lo que leyo el OCR: todos los campos son editables.
///
/// Los datos que el OCR leyo con confianza por debajo del umbral llevan una
/// marca «Revisa este dato con la foto» hasta que la persona los cambia. Con
/// una lectura ilegible el formulario arranca vacio para escribir los datos
/// mirando la foto. Numero y control se normalizan al salir del campo; la
/// fecha no puede ser futura; el total del papel debe cuadrar con el de los
/// items.
class ContingencyReviewForm extends StatefulWidget {
  /// Crea el formulario.
  const ContingencyReviewForm({
    required this.reading,
    required this.onSubmit,
    super.key,
    this.now = DateTime.now,
  });

  /// Lo que leyo el OCR.
  final PaperReading reading;

  /// Se llama con el borrador cuando todo esta en orden.
  final ValueChanged<ContingencyDraft> onSubmit;

  /// El reloj: decide cual es «hoy». Los tests lo fijan.
  final DateTime Function() now;

  @override
  State<ContingencyReviewForm> createState() => _ContingencyReviewFormState();
}

class _ContingencyReviewFormState extends State<ContingencyReviewForm> {
  final _number = TextEditingController();
  final _control = TextEditingController();
  final _date = TextEditingController();
  final _taxId = TextEditingController();
  final _name = TextEditingController();
  final _paper = TextEditingController();
  final _numberFocus = FocusNode();
  final _controlFocus = FocusNode();
  final _items = <ContingencyItemDraft>[];
  final _doubts = <String>{};
  final _itemDoubts = <int>{};
  String _dateIso = '';
  ContingencyReason _reason = ContingencyReason.noPower;
  bool _attempted = false;
  int _nextId = 0;

  PaperReading get _reading => widget.reading;

  @override
  void initState() {
    super.initState();
    final r = _reading;
    if (r.legible) {
      _number.text = r.number.value;
      _control.text = r.control.value;
      _dateIso = r.date.value;
      _date.text = _display(_dateIso);
      _taxId.text = r.receiverTaxId.value;
      _name.text = r.receiverName.value;
      _paper.text = textOfCents(r.paperTotal.value);
      for (final item in r.items) {
        _items.add(ContingencyItemDraft.read(item, id: _nextId++));
      }
      bool doubt(double c) =>
          isDoubtful(c, legible: r.legible, threshold: r.threshold);
      if (doubt(r.number.confidence)) _doubts.add('number');
      if (doubt(r.control.confidence)) _doubts.add('control');
      if (doubt(r.date.confidence)) _doubts.add('date');
      if (doubt(r.paperTotal.confidence)) _doubts.add('total');
      if (doubt(r.receiverTaxId.confidence)) _doubts.add('receiver');
      for (var i = 0; i < r.items.length; i++) {
        if (doubt(r.items[i].confidence)) _itemDoubts.add(_items[i].id);
      }
    }
    if (_items.isEmpty) _items.add(ContingencyItemDraft(id: _nextId++));
    _numberFocus.addListener(() {
      if (!_numberFocus.hasFocus) _normalizeNumberField();
    });
    _controlFocus.addListener(() {
      if (!_controlFocus.hasFocus) _normalizeControlField();
    });
  }

  @override
  void dispose() {
    for (final c in [_number, _control, _date, _taxId, _name, _paper]) {
      c.dispose();
    }
    _numberFocus.dispose();
    _controlFocus.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  static String _display(String iso) =>
      iso.isEmpty ? '' : iso.split('-').reversed.join('/');

  String get _today {
    final n = widget.now();
    return '${n.year.toString().padLeft(4, '0')}-'
        '${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  void _normalizeNumberField() {
    final normalized = normalizeNumber(_number.text);
    if (normalized != _number.text) setState(() => _number.text = normalized);
  }

  void _normalizeControlField() {
    final normalized = normalizeControl(_control.text);
    if (normalized != _control.text) {
      setState(() => _control.text = normalized);
    }
  }

  void _clear(String key) => setState(() {
    _doubts.remove(key);
  });

  ContingencyTotals get _totals =>
      computeTotals([for (final i in _items) i.toItem()]);

  int get _paperCents => centsOfText(_paper.text);

  String? get _numberError => normalizeNumber(_number.text).isEmpty
      ? 'Escribe el número de la factura.'
      : null;

  String? get _controlError {
    if (_control.text.trim().isEmpty) return 'Escribe el número de control.';
    return isValidControl(normalizeControl(_control.text))
        ? null
        : 'Escríbelo completo, por ejemplo 00-000451.';
  }

  String? get _dateError {
    if (_dateIso.isEmpty) return 'Indica la fecha de emisión.';
    return _dateIso.compareTo(_today) > 0
        ? 'La fecha no puede ser futura.'
        : null;
  }

  String? get _taxIdError => isValidTaxId(_taxId.text)
      ? null
      : 'Revisa el RIF. Empieza con V, E, J, G, P o C, '
            'por ejemplo J401234567.';

  String? get _nameError =>
      _name.text.trim().isEmpty ? 'Escribe el nombre del receptor.' : null;

  bool get _totalMatches => totalMatches(_totals, _paperCents);

  String? get _totalError {
    if (_paperCents <= 0) return 'Escribe el total que dice el papel.';
    if (!_totalMatches) {
      return 'No cuadra. Los ítems suman ${formatCents(_totals.totalCents)} '
          'y el papel dice ${formatCents(_paperCents)}.';
    }
    return null;
  }

  bool get _valid =>
      _numberError == null &&
      _controlError == null &&
      _dateError == null &&
      _taxIdError == null &&
      _nameError == null &&
      _items.every((i) => i.isValid) &&
      _totalError == null;

  Future<void> _pickDate() async {
    final now = widget.now();
    final initial = DateTime.tryParse(_dateIso) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateIso =
          '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
      _date.text = _display(_dateIso);
      _doubts.remove('date');
    });
  }

  void _submit() {
    _normalizeNumberField();
    _normalizeControlField();
    setState(() => _attempted = true);
    if (!_valid) return;
    widget.onSubmit(
      ContingencyDraft(
        number: normalizeNumber(_number.text),
        control: normalizeControl(_control.text),
        date: _dateIso,
        receiverTaxId: normalizeTaxId(_taxId.text),
        receiverName: _name.text.trim(),
        items: [for (final i in _items) i.toItem()],
        paperTotalCents: _paperCents,
        reason: _reason,
      ),
    );
  }

  Widget _mark(String key, bool visible, {String? text}) => visible
      ? Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Align(
            alignment: Alignment.centerLeft,
            child: StatusTag(
              key: Key('contingency_mark_$key'),
              label: text ?? 'Revisa este dato con la foto',
              tone: StatusTone.warning,
              dot: false,
            ),
          ),
        )
      : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final r = _reading;
    final totals = _totals;
    final paper = _paperCents;
    final matches = paper > 0 && _totalMatches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        if (!r.legible)
          const InfoBanner.warning(
            key: Key('contingency_illegible'),
            title: 'No pudimos leer esta foto',
            message:
                'Escribe los datos mirándola. Con más luz y la hoja '
                'completa, suele funcionar.',
          )
        else if (_doubts.isNotEmpty || _itemDoubts.isNotEmpty)
          const InfoBanner.warning(
            key: Key('contingency_doubts'),
            title: 'Revisa los datos marcados',
            message: 'No quedamos seguros de algunos. Compáralos con la foto.',
          )
        else
          const InfoBanner.success(
            key: Key('contingency_no_doubts'),
            title: 'Leímos la factura sin dudas',
            message: 'Igual compáralos con la foto.',
          ),
        const Text(
          '¿Por qué la emitiste a mano?',
          style: AppTypography.cardTitle,
        ),
        for (final reason in ContingencyReason.values)
          ChoiceRadioCard(
            key: Key('contingency_reason_${reason.code}'),
            title: reason.label,
            selected: _reason == reason,
            onTap: () => setState(() => _reason = reason),
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              key: const Key('contingency_number'),
              label: 'Nº de factura',
              controller: _number,
              focusNode: _numberFocus,
              keyboardType: TextInputType.number,
              errorText: _attempted ? _numberError : null,
              onChanged: (_) => _clear('number'),
            ),
            _mark('number', _doubts.contains('number')),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              key: const Key('contingency_control'),
              label: 'Nº de control',
              hint: '00-000451',
              controller: _control,
              focusNode: _controlFocus,
              keyboardType: TextInputType.number,
              errorText: _attempted ? _controlError : null,
              onChanged: (_) => _clear('control'),
            ),
            _mark(
              'control',
              _doubts.contains('control'),
              text: 'Compáralo con el número rojo',
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              key: const Key('contingency_date'),
              label: 'Fecha de emisión',
              hint: 'dd/mm/aaaa',
              controller: _date,
              keyboardType: TextInputType.none,
              errorText: _attempted ? _dateError : null,
              onTap: _pickDate,
            ),
            _mark('date', _doubts.contains('date')),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              key: const Key('contingency_tax_id'),
              label: 'RIF del receptor',
              hint: 'J401234567',
              controller: _taxId,
              textCapitalization: TextCapitalization.characters,
              errorText: _attempted ? _taxIdError : null,
              onChanged: (_) => _clear('receiver'),
            ),
            _mark(
              'receiver',
              _doubts.contains('receiver'),
              text: 'Dudamos de algún número: compáralo con la foto',
            ),
          ],
        ),
        AppTextField(
          key: const Key('contingency_receiver_name'),
          label: 'Nombre o razón social del receptor',
          controller: _name,
          textCapitalization: TextCapitalization.characters,
          errorText: _attempted ? _nameError : null,
          onChanged: (_) => setState(() {}),
        ),
        const Text('Ítems del papel', style: AppTypography.cardTitle),
        const Text(
          'Tal como están en el papel, con el precio sin IVA.',
          style: AppTypography.paragraph,
        ),
        ContingencyItemsEditor(
          items: _items,
          doubtful: _itemDoubts,
          showErrors: _attempted,
          onChanged: (id) => setState(() => _itemDoubts.remove(id)),
          onAdd: () => setState(
            () => _items.add(ContingencyItemDraft(id: _nextId++)),
          ),
          onRemove: (id) => setState(() {
            _items.removeWhere((i) {
              final match = i.id == id;
              if (match) i.dispose();
              return match;
            });
            _itemDoubts.remove(id);
          }),
        ),
        _TotalsCard(totals: totals),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            ContingencyMoneyField(
              key: const Key('contingency_paper_total'),
              label: 'Total que dice el papel',
              controller: _paper,
              onChanged: (_) => setState(() => _clear('total')),
            ),
            _mark('total', _doubts.contains('total')),
            if (matches)
              const Text(
                'Cuadra con la suma de los ítems.',
                key: Key('contingency_total_ok'),
                style: AppTypography.fieldMessage,
              )
            else if (paper > 0 || _attempted)
              Text(
                _totalError ?? '',
                key: const Key('contingency_total_mismatch'),
                style: AppTypography.fieldMessage.copyWith(
                  color: AppColors.error,
                ),
              )
            else
              const Text(
                'Escribe el total que aparece al pie del papel.',
                style: AppTypography.fieldMessage,
              ),
          ],
        ),
        AppButton.primary(
          key: const Key('contingency_review_next'),
          label: 'Continuar',
          showArrow: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals});

  final ContingencyTotals totals;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppColors.surfaceWhite,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      border: Border.all(color: AppColors.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          const Text('Lo que calculamos', style: AppTypography.cardTitle),
          _Line('Base imponible', totals.baseCents),
          _Line('IVA', totals.vatCents),
          _Line('Total a pagar', totals.totalCents, strong: true),
        ],
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.cents, {this.strong = false});

  final String label;
  final int cents;
  final bool strong;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    spacing: AppSpacing.sm,
    children: [
      Flexible(child: Text(label, style: AppTypography.cardDescription)),
      Flexible(
        child: BolivaresAmount(
          cents: cents,
          style: strong ? AppTypography.cardTitle : AppTypography.dataValue,
        ),
      ),
    ],
  );
}
