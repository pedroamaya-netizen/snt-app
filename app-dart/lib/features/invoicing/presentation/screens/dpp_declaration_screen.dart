import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/async/single_flight.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/books_logic.dart';
import 'package:seniat/features/invoicing/domain/entities/book.dart';
import 'package:seniat/features/invoicing/domain/entities/dpp_declaration.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/vat_declaration_logic.dart';
import 'package:seniat/features/invoicing/presentation/certificate_module_notifier.dart';
import 'package:seniat/features/invoicing/presentation/declarations_notifier.dart';
import 'package:seniat/features/invoicing/presentation/device_signer.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/book_period_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_money_field.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';
import 'package:seniat/features/invoicing/presentation/widgets/sign_sheet.dart';

/// Aporte DPP (forma 99019, Impuesto para la Proteccion de las Pensiones):
/// se elige el mes, se escribe el numero de empleados (y, si se quiere, los
/// sueldos declarados), la pantalla muestra el calculo que devuelve el core
/// (base minima, base imponible, alicuota e impuesto) y «Presentar la
/// declaración» firma con la hoja compartida ([SignSheet]).
///
/// La app no calcula nada ni decide si el mes se puede declarar: lo dice el
/// core. Sin servicio lo explica en vez de ofrecer nada.
///
/// No navega: [onBack] vuelve.
class DppDeclarationScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const DppDeclarationScreen({
    super.key,
    this.onBack,
    this.now = DateTime.now,
  });

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// El reloj: decide cuales meses se ofrecen. Los tests lo fijan.
  final DateTime Function() now;

  @override
  ConsumerState<DppDeclarationScreen> createState() =>
      _DppDeclarationScreenState();
}

class _DppDeclarationScreenState extends ConsumerState<DppDeclarationScreen> {
  /// Evita abrir dos hojas de firma con un doble toque.
  final SingleFlight _signing = SingleFlight();

  final TextEditingController _employees = TextEditingController();
  final TextEditingController _salaries = TextEditingController();

  late String _period = dppPeriods(widget.now()).first;
  int? _salariesCents;

  /// Lo que se pidio calcular (empleados y sueldos), o `null` si se edito
  /// algo despues y hay que calcular otra vez.
  ({int employees, int? salaries})? _query;

  @override
  void dispose() {
    _employees.dispose();
    _salaries.dispose();
    super.dispose();
  }

  int? get _employeeCount => int.tryParse(_employees.text.trim());

  void _calculate() {
    final employees = _employeeCount;
    if (employees == null || employees <= 0) return;
    setState(() => _query = (employees: employees, salaries: _salariesCents));
  }

  Future<void> _present(DppCalculation calculation) async {
    final notifier = ref.read(dppDeclarationProvider(_period).notifier);
    final device = await settleHasDeviceCertificate(
      ref.read(hasDeviceCertificateProvider.future),
    );
    if (!mounted) return;
    await SignSheet.show(
      context,
      requiresKey: !device,
      title: 'Firmar la declaración del aporte DPP',
      rows: [
        ('Declaración', 'Aporte DPP · forma 99019'),
        ('Mes', periodName(_period)),
        ('Empleados', '${calculation.employees}'),
        ('Base imponible', formatCents(calculation.taxableBaseCents)),
        ('Impuesto a pagar', formatCents(calculation.taxCents)),
      ],
      onBiometrics: notifier.confirmBiometrics,
      onSign: (key) => notifier.present(
        employees: calculation.employees,
        declaredSalariesCents: calculation.declaredSalariesCents,
        taxCents: calculation.taxCents,
        key: key,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(dppDeclarationProvider(_period));
    return withholdingFrame(
      onBack: widget.onBack,
      processName: 'Aporte DPP',
      title: 'Aporte DPP',
      subtitle: 'Forma 99019 · Protección de las pensiones',
      children: [
        BookPeriodField(
          options: [
            for (final period in dppPeriods(widget.now()))
              BookPeriodOption(
                period: period,
                state: PeriodState.open,
                ended: true,
              ),
          ],
          selected: _period,
          onChanged: (value) => setState(() {
            _period = value;
            _query = null;
          }),
        ),
        ...switch (async) {
          AsyncData(:final value) when value != null => _body(value),
          AsyncData() => const [
            EmptyStateView(
              key: Key('dpp_unavailable'),
              icon: LucideIcons.cloudOff,
              iconColor: AppColors.neutral500,
              title: 'Todavía no disponible',
              message: 'El aporte DPP aún no está habilitado en tu cuenta.',
            ),
          ],
          AsyncError(:final error) => [
            EmptyStateView(
              icon: LucideIcons.cloudOff,
              iconColor: AppColors.error,
              title: 'No pudimos cargar el mes',
              message: failureOf(error).message,
            ),
            AppButton.primary(
              key: const Key('dpp_retry'),
              label: 'Reintentar',
              onPressed: () => ref.invalidate(dppDeclarationProvider(_period)),
            ),
          ],
          _ => const [
            Center(key: Key('dpp_loading'), child: CircularProgressIndicator()),
          ],
        },
      ],
    );
  }

  List<Widget> _body(DppDeclarationState state) {
    final declaration = state.declaration;
    if (declaration != null) {
      return [
        if (state.justPresented)
          const InfoBanner.success(
            key: Key('dpp_presented'),
            title: 'Declaración presentada',
            message: 'La firmamos con tu certificado y quedó registrada.',
          ),
        NoteFacts(
          key: const Key('dpp_facts'),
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
    if (!state.canPresent) {
      return [
        InfoBanner.info(
          key: const Key('dpp_reason'),
          title: 'Todavía no se puede presentar',
          message: state.reason ?? 'El core no permite declarar este mes.',
        ),
      ];
    }
    final query = _query;
    return [
      if (state.late)
        const InfoBanner.warning(
          key: Key('dpp_late'),
          title: 'Declaración extemporánea',
          message:
              'El plazo de este mes ya pasó. El SENIAT lo registra como '
              'extemporánea.',
        ),
      AppTextField(
        key: const Key('dpp_employees'),
        label: 'Número de empleados',
        controller: _employees,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        onChanged: (_) => setState(() => _query = null),
      ),
      ContingencyMoneyField(
        key: const Key('dpp_salaries'),
        label: 'Sueldos declarados (opcional)',
        helperText: 'Si lo dejas vacío, se usa la base mínima.',
        controller: _salaries,
        onChanged: (cents) => setState(() {
          _salariesCents = cents == 0 ? null : cents;
          _query = null;
        }),
      ),
      AppButton.secondary(
        key: const Key('dpp_calculate'),
        label: 'Calcular el aporte',
        icon: LucideIcons.fileText,
        onPressed: (_employeeCount ?? 0) > 0 ? _calculate : null,
      ),
      if (query != null)
        _Calculation(
          period: _period,
          employees: query.employees,
          salaries: query.salaries,
          onPresent: (calculation) =>
              unawaited(_signing.run(() => _present(calculation))),
        ),
    ];
  }
}

class _Calculation extends ConsumerWidget {
  const _Calculation({
    required this.period,
    required this.employees,
    required this.salaries,
    required this.onPresent,
  });

  final String period;
  final int employees;
  final int? salaries;
  final ValueChanged<DppCalculation> onPresent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(
      dppCalculationProvider(period, employees, salaries),
    );
    return switch (async) {
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          const Text('Cómo se calcula', style: AppTypography.sectionTitle),
          NoteFacts(
            key: const Key('dpp_calculation'),
            [
              (
                'Salario mínimo',
                '${value.currency} ${_number(value.minimumWageForeign)}',
              ),
              ('Tasa de cambio', 'Bs. ${_number(value.exchangeRate)}'),
              ('Empleados', '${value.employees}'),
              ('Base mínima', formatCents(value.minimumBaseCents)),
              (
                'Sueldos declarados',
                value.declaredSalariesCents == null
                    ? 'Igual a la base mínima'
                    : formatCents(value.declaredSalariesCents!),
              ),
              (
                'Base imponible (la mayor)',
                formatCents(value.taxableBaseCents),
              ),
              ('Alícuota', '${_number(value.ratePercent)} %'),
              ('Impuesto a pagar', formatCents(value.taxCents)),
            ],
            strongLast: true,
          ),
          if (value.reason case final reason?)
            InfoBanner.warning(
              key: const Key('dpp_calculation_reason'),
              title: 'No se puede presentar',
              message: reason,
            )
          else
            AppButton.primary(
              key: const Key('dpp_present'),
              label: 'Presentar la declaración',
              icon: LucideIcons.shieldCheck,
              onPressed: () => onPresent(value),
            ),
        ],
      ),
      AsyncError(:final error) => InfoBanner.error(
        key: const Key('dpp_calculation_error'),
        title: 'No pudimos calcular',
        message: failureOf(error).message,
      ),
      _ => const Center(
        key: Key('dpp_calculating'),
        child: CircularProgressIndicator(),
      ),
    };
  }

  /// `3` es «3»; `0.5`, «0,5».
  static String _number(num value) =>
      (value % 1 == 0 ? '${value.toInt()}' : '$value').replaceAll('.', ',');
}
