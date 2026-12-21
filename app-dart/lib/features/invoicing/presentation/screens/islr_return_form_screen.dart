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
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/islr_return_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// La planilla de renta de un ejercicio y forma: los apartados y casillas
/// que manda el core. Las casillas que se escriben son campos de monto; las
/// demas, filas de solo lectura. «Calcular» manda lo escrito y el core
/// devuelve todo recalculado; «Presentar la declaración» firma con la hoja
/// compartida ([SignSheet]) y solo se habilita con lo ya calculado.
///
/// La app no suma, no aplica tarifas ni decide que casilla va: el core manda
/// la planilla entera y la recalcula. No navega: [onBack] vuelve.
class IslrReturnFormScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla del ejercicio [year] y la forma [form].
  const IslrReturnFormScreen({
    required this.year,
    required this.form,
    super.key,
    this.onBack,
  });

  /// El ejercicio.
  final int year;

  /// Definitiva o estimada.
  final IslrReturnForm form;

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  @override
  ConsumerState<IslrReturnFormScreen> createState() =>
      _IslrReturnFormScreenState();
}

class _IslrReturnFormScreenState extends ConsumerState<IslrReturnFormScreen> {
  /// Evita abrir dos hojas de firma o dos calculos con un doble toque.
  final SingleFlight _signing = SingleFlight();
  final SingleFlight _saving = SingleFlight();

  /// Un controlador por casilla que se escribe.
  final Map<String, TextEditingController> _controllers = {};

  /// Los centimos escritos, por casilla.
  final Map<String, int> _values = {};

  /// Si se escribio algo desde el ultimo calculo.
  bool _dirty = false;

  /// El fallo del ultimo calculo, si lo hubo.
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Crea los controladores que falten con los valores del borrador.
  void _sync(IslrReturnDraft draft) {
    for (final casilla in draft.editableCasillas.values) {
      _controllers.putIfAbsent(casilla.number, () {
        _values[casilla.number] = casilla.valueCents;
        return TextEditingController(text: textOfCents(casilla.valueCents));
      });
    }
  }

  Future<void> _calculate(IslrReturnNotifier notifier) async {
    final error = await notifier.save(Map.of(_values));
    if (!mounted) return;
    setState(() {
      _error = error;
      if (error == null) _dirty = false;
    });
  }

  Future<void> _present(
    IslrReturnNotifier notifier,
    IslrReturnDraft draft,
  ) async {
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la declaración de renta',
      rows: [
        ('Declaración', 'Renta ${draft.form.label.toLowerCase()}'),
        ('Ejercicio', '${draft.year}'),
        ('Impuesto a pagar', formatCents(draft.payableCents)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) =>
          notifier.present(totalCents: draft.payableCents, key: key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = islrReturnProvider(widget.year, widget.form);
    final async = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    return withholdingFrame(
      onBack: widget.onBack,
      processName: 'Renta (ISLR)',
      title: 'Renta ${widget.form.label.toLowerCase()} ${widget.year}',
      subtitle: 'Planilla de declaración del ISLR',
      children: switch (async) {
        AsyncData(:final value) => _body(value, notifier),
        AsyncError(:final error) => [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos abrir la declaración',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('islr_form_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(provider),
          ),
        ],
        _ => const [
          Center(
            key: Key('islr_form_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      },
    );
  }

  List<Widget> _body(IslrReturnDraft draft, IslrReturnNotifier notifier) {
    final declaration = draft.declaration;
    if (declaration != null) {
      return [
        const InfoBanner.success(
          key: Key('islr_presented'),
          title: 'Declaración presentada',
          message: 'La firmamos con tu certificado y quedó registrada.',
        ),
        NoteFacts(
          key: const Key('islr_facts'),
          [
            ('Estado', declaration.status.label),
            if (declaration.formNumber case final number?)
              ('Planilla Nº', number),
            ('Presentada', formatShortDate(declaration.submittedAt)),
            ('Impuesto a pagar', formatCents(declaration.amountCents)),
          ],
          strongLast: true,
        ),
      ];
    }
    _sync(draft);
    return [
      for (final section in draft.sections) ..._section(section),
      NoteFacts(
        key: const Key('islr_totals'),
        [
          if (draft.creditCents > 0)
            ('Crédito del ejercicio', formatCents(draft.creditCents)),
          ('Impuesto a pagar', formatCents(draft.payableCents)),
        ],
        strongLast: true,
      ),
      if (_error != null)
        InfoBanner.error(
          key: const Key('islr_error'),
          title: 'No pudimos calcular',
          message: _error,
        ),
      if (_dirty)
        const InfoBanner.info(
          key: Key('islr_dirty'),
          title: 'Hay cambios sin calcular',
          message: 'Calcula de nuevo para ver el impuesto con tus cifras.',
        )
      else if (draft.reason case final reason? when !draft.canRegister)
        InfoBanner.info(
          key: const Key('islr_reason'),
          title: 'Todavía no se puede presentar',
          message: reason,
        ),
      AppButton.secondary(
        key: const Key('islr_calculate'),
        label: 'Calcular',
        icon: LucideIcons.fileText,
        onPressed: _dirty
            ? () => unawaited(_saving.run(() => _calculate(notifier)))
            : null,
      ),
      AppButton.primary(
        key: const Key('islr_present'),
        label: 'Presentar la declaración',
        icon: LucideIcons.shieldCheck,
        onPressed: !_dirty && draft.canRegister
            ? () => unawaited(_signing.run(() => _present(notifier, draft)))
            : null,
      ),
    ];
  }

  List<Widget> _section(IslrReturnSection section) {
    final widgets = <Widget>[
      Text(
        section.title,
        key: Key('islr_section_${section.id}'),
        style: AppTypography.sectionTitle,
      ),
    ];
    var readOnly = <(String, String)>[];
    void flush() {
      if (readOnly.isEmpty) return;
      widgets.add(NoteFacts(readOnly));
      readOnly = [];
    }

    for (final casilla in section.casillas) {
      if (casilla.editable) {
        flush();
        widgets.add(
          ContingencyMoneyField(
            key: Key('islr_casilla_${casilla.number}'),
            label: '${casilla.number}. ${casilla.label}',
            helperText: casilla.help,
            controller: _controllers[casilla.number]!,
            onChanged: (cents) => setState(() {
              _values[casilla.number] = cents;
              _dirty = true;
              _error = null;
            }),
          ),
        );
      } else {
        readOnly.add((
          '${casilla.number}. ${casilla.label}',
          formatCents(casilla.valueCents),
        ));
      }
    }
    flush();
    return widgets;
  }
}
