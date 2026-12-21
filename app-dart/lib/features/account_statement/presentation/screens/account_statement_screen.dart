import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/tax_account/tax_account_format.dart';
import 'package:seniat/core/tax_account/tax_declaration_rules.dart';
import 'package:seniat/core/tax_account/tax_group.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/segmented_choice.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/account_statement/domain/entities/account_entries.dart';
import 'package:seniat/features/account_statement/domain/statement_filters.dart';
import 'package:seniat/features/account_statement/presentation/account_statement_providers.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_entry_detail_screen.dart';
import 'package:seniat/features/account_statement/presentation/widgets/pay_online_sheet.dart';
import 'package:seniat/features/account_statement/presentation/widgets/statement_filter_sheet.dart';
import 'package:seniat/features/account_statement/presentation/widgets/statement_widgets.dart';

/// Las vistas del Estado de cuenta, como en el portal.
enum StatementView {
  /// Movimientos de la cuenta, por mes.
  transactions('transacciones', 'Transacciones'),

  /// Lo que hay por pagar, por vencimiento.
  commitments('compromisos', 'Compromisos'),

  /// Pagos que el banco registro y aun no se concilian. Solo empresa.
  unreconciled('no-conciliados', 'No conciliados');

  const StatementView(this.param, this.label);

  /// Valor de `?vista=` en la ruta.
  final String param;

  /// Rotulo del segmento.
  final String label;

  /// La vista de `?vista=`, o `null` si no se reconoce.
  static StatementView? fromParam(String? value) =>
      values.where((view) => view.param == value).firstOrNull;
}

/// Estado de cuenta: «Consultas › Estado de cuenta» del portal llevado a la
/// app (`estado-cuenta.tsx` del diseño del 21/11). Reemplaza a «Mis pagos».
///
/// - Persona: Transacciones y Compromisos. Empresa: ademas No conciliados.
/// - Arriba, el resumen de la vista; las transacciones van por mes con su
///   total y los compromisos por vencimiento, con la urgencia en color.
/// - Impuesto en chips (y, en la empresa, la lista completa del portal en la
///   hoja de filtros); periodo de 3, 6 o 12 meses o fechas de hasta un año.
///   El periodo solo filtra las transacciones.
///
/// La busqueda y los filtros de impuesto se aplican en la app sobre lo que
/// ya llego: el periodo es lo unico que vuelve a consultar.
///
/// **No navega**: recibe [onBack] y [onOpenDetail] y el router decide.
class AccountStatementScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const AccountStatementScreen({
    super.key,
    this.onBack,
    this.onOpenDetail,
    this.initialView = StatementView.transactions,
    this.now,
  });

  /// Vuelve a la pantalla anterior.
  final VoidCallback? onBack;

  /// Abre el detalle de una fila.
  final ValueChanged<AccountEntryDetail>? onOpenDetail;

  /// La vista de entrada (`?vista=`). No conciliados solo en la empresa.
  final StatementView initialView;

  /// Reloj, para los tests. Por defecto, la hora del telefono.
  final DateTime Function()? now;

  @override
  ConsumerState<AccountStatementScreen> createState() =>
      _AccountStatementScreenState();
}

class _AccountStatementScreenState
    extends ConsumerState<AccountStatementScreen> {
  late final DateTime _today = (widget.now ?? DateTime.now)();
  late StatementView _view = widget.initialView;
  late final ValueNotifier<StatementFilters> _filters = ValueNotifier(
    StatementFilters.initial(_today),
  );
  final _search = TextEditingController();
  var _query = '';

  @override
  void dispose() {
    _filters.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _isCompany =>
      ref.read(activeProfileProvider) is CompanyProfileSelection;

  ({DateTime from, DateTime to}) get _unreconciledWindow =>
      lastYearWindow(_today);

  void _clearAll() {
    _search.clear();
    setState(() => _query = '');
    _filters.value = _filters.value.cleared();
  }

  /// Las filas de cada vista que pasan los filtros y la busqueda.
  List<AccountTransaction> _transactions(
    List<AccountTransaction> all,
    StatementFilters filters,
  ) => [
    for (final row in all)
      if (filters.matchesTax(row.group, row.taxCode) &&
          matchesStatementQuery(_query, [
            row.title,
            row.documentNumber,
            row.documentType,
            row.concept,
          ]))
        row,
  ];

  List<PaymentCommitment> _commitments(
    List<PaymentCommitment> all,
    StatementFilters filters,
  ) => [
    for (final row in all)
      if (filters.matchesTax(row.group, row.taxCode) &&
          matchesStatementQuery(_query, [
            row.title,
            row.originDocument,
            row.documentType,
            row.concept,
          ]))
        row,
  ];

  List<UnreconciledPayment> _unreconciled(
    List<UnreconciledPayment> all,
    StatementFilters filters,
  ) => [
    for (final row in all)
      if (filters.matchesTax(row.group, row.taxCode) &&
          matchesStatementQuery(_query, [row.title, row.documentNumber]))
        row,
  ];

  /// Cuantas filas quedan en la vista con [filters], o `null` si la vista
  /// todavia no cargo. Lo usan la linea de resultados y «Ver N resultados».
  int? _countFor(WidgetRef ref, StatementFilters filters) {
    switch (_view) {
      case StatementView.transactions:
        final window = filters.window(_today);
        final rows = ref
            .watch(
              accountTransactionsProvider(from: window.from, to: window.to),
            )
            .value;
        return rows == null ? null : _transactions(rows, filters).length;
      case StatementView.commitments:
        final rows = ref.watch(paymentCommitmentsProvider).value;
        return rows == null ? null : _commitments(rows, filters).length;
      case StatementView.unreconciled:
        final window = _unreconciledWindow;
        final rows = ref
            .watch(
              unreconciledPaymentsProvider(from: window.from, to: window.to),
            )
            .value;
        return rows == null ? null : _unreconciled(rows, filters).length;
    }
  }

  Future<void> _openFilters() => showStatementFilterSheet(
    context,
    filters: _filters,
    isCompany: _isCompany,
    today: _today,
    countFor: _countFor,
  );

  /// Titular en dos filas del detalle (nombre y RIF): asi nada se aprieta.
  List<(String, String)> _holderRows() {
    final identity = ref.read(sessionTaxpayerProvider);
    if (identity == null) return const [];
    return [
      (_isCompany ? 'Empresa' : 'Contribuyente', identity.displayName),
      ('RIF', identity.displayRif),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final identity = ref.watch(sessionTaxpayerProvider);
    final isCompany =
        ref.watch(activeProfileProvider) is CompanyProfileSelection;
    final views = [
      StatementView.transactions,
      StatementView.commitments,
      if (isCompany) StatementView.unreconciled,
    ];
    final view = views.contains(_view) ? _view : StatementView.transactions;

    return ValueListenableBuilder<StatementFilters>(
      valueListenable: _filters,
      builder: (context, filters, _) {
        final filtered = filters.activeCount > 0 || _query.trim().isNotEmpty;
        return InternalScaffold(
          title: 'Estado de cuenta',
          subtitle: identity == null
              ? null
              : '${identity.displayName}, RIF ${identity.displayRif}',
          onBack: widget.onBack,
          children: [
            SegmentedChoice<StatementView>(
              options: [for (final v in views) (v, v.label)],
              selected: view,
              onSelected: (value) => setState(() => _view = value),
              keyOf: (value) => 'statement_view_${value.param}',
            ),
            AppSearchBar(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              fieldKey: 'statement_search',
              activeFilters: filters.activeCount,
              onFilters: _openFilters,
            ),
            QuickFilterRow(
              keyPrefix: 'statement_tax_',
              label: 'Impuesto',
              options: [
                for (final group in TaxGroup.filterable)
                  (
                    key: group.name,
                    label: group.label,
                    selected: filters.groups.contains(group),
                  ),
              ],
              onTap: (key) => _filters.value = filters.toggle(
                TaxGroup.values.byName(key),
              ),
            ),
            if (filtered)
              ResultsLine(count: _countFor(ref, filters), onClear: _clearAll),
            ...switch (view) {
              StatementView.transactions => _transactionsView(
                filters,
                filtered,
              ),
              StatementView.commitments => _commitmentsView(
                filters,
                filtered,
              ),
              StatementView.unreconciled => _unreconciledView(
                filters,
                filtered,
              ),
            },
          ],
        );
      },
    );
  }

  List<Widget> _transactionsView(StatementFilters filters, bool filtered) {
    final window = filters.window(_today);
    final provider = accountTransactionsProvider(
      from: window.from,
      to: window.to,
    );
    return _async(ref.watch(provider), () => ref.invalidate(provider), (all) {
      final rows = _transactions(all, filters);
      if (rows.isEmpty) {
        return [
          if (filtered)
            _NoResults(onClear: _clearAll)
          else
            const EmptyStateView(
              key: Key('statement_empty'),
              icon: LucideIcons.fileText,
              title: 'Sin transacciones en este período',
              message:
                  'Cambia el período en los filtros para ver otras '
                  'fechas.',
            ),
        ];
      }
      final total = rows.fold<num>(0, (sum, row) => sum + (row.amount ?? 0));
      return [
        StatementSummary(
          label: filters.usesCustomDates
              ? 'Del ${shortDate(window.from)} al ${shortDate(window.to)}'
              : 'Últimos ${filters.period.months ?? 12} meses',
          amount: total,
          detail: rows.length == 1
              ? '1 transacción'
              : '${rows.length} transacciones',
        ),
        for (final (month, monthRows) in _byMonth(rows))
          TabSection(
            title: month,
            trailing: Text(
              formatBolivaresAmount(
                monthRows.fold<num>(0, (sum, row) => sum + (row.amount ?? 0)),
              ),
              style: AppTypography.cardDescription.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            child: GroupedList(
              rows: [
                for (final row in monthRows)
                  StatementRow(
                    key: Key('statement_row_${row.id}'),
                    leading: IconTile(icon: _iconFor(row)),
                    title: row.title,
                    meta: [
                      row.documentType ?? row.taxLabel,
                      if (row.date case final date?) shortDate(date),
                    ].join(', '),
                    amount: row.amount,
                    onTap: () => widget.onOpenDetail?.call(_detailOf(row)),
                  ),
              ],
            ),
          ),
      ];
    });
  }

  List<Widget> _commitmentsView(StatementFilters filters, bool filtered) {
    final provider = paymentCommitmentsProvider;
    return _async(ref.watch(provider), () => ref.invalidate(provider), (all) {
      final rows = _commitments(all, filters);
      if (rows.isEmpty) {
        return [
          if (filtered)
            _NoResults(onClear: _clearAll)
          else
            const EmptyStateView(
              key: Key('statement_empty'),
              icon: LucideIcons.circleCheck,
              title: 'Estás al día',
              message:
                  'Cuando tengas un compromiso por pagar, aparecerá '
                  'aquí.',
            ),
        ];
      }
      final overdue = rows
          .where(
            (row) => row.dueDate != null && daysUntil(row.dueDate!, _today) < 0,
          )
          .length;
      return [
        StatementSummary(
          label: 'Por pagar',
          amount: rows.fold<num>(0, (sum, row) => sum + (row.amount ?? 0)),
          detail: rows.length == 1
              ? '1 compromiso'
              : '${rows.length} compromisos',
          alert: switch (overdue) {
            0 => null,
            1 => '1 vencido',
            _ => '$overdue vencidos',
          },
        ),
        GroupedList(
          rows: [
            for (final row in rows) _commitmentRow(row),
          ],
        ),
        InfoBanner.info(
          key: const Key('statement_commitments_note'),
          message: ref.watch(canPayOnlineProvider)
              ? 'Págalos por internet: abre uno y toca «Pagar por internet». '
                    'Al conciliarse, pasan a Transacciones.'
              : 'Los paga por internet el representante legal. Al '
                    'conciliarse, pasan a Transacciones.',
        ),
      ];
    });
  }

  Widget _commitmentRow(PaymentCommitment row) {
    final due = row.dueDate;
    final days = due == null ? null : daysUntil(due, _today);
    final urgency = days == null ? null : DueUrgency.of(days);
    return StatementRow(
      key: Key('statement_row_${row.id}'),
      leading: due == null || urgency == null
          ? const IconTile(icon: LucideIcons.fileText)
          : DueDateBlock(date: due, urgency: urgency),
      title: row.title,
      meta: days == null ? row.documentType ?? row.taxLabel : dueText(days),
      metaColor: urgency == null || urgency == DueUrgency.normal
          ? null
          : urgency.foreground,
      amount: row.amount,
      onTap: () => widget.onOpenDetail?.call(_commitmentDetail(row)),
    );
  }

  List<Widget> _unreconciledView(StatementFilters filters, bool filtered) {
    final window = _unreconciledWindow;
    final provider = unreconciledPaymentsProvider(
      from: window.from,
      to: window.to,
    );
    return _async(ref.watch(provider), () => ref.invalidate(provider), (all) {
      final rows = _unreconciled(all, filters);
      if (rows.isEmpty) {
        return [
          if (filtered)
            _NoResults(onClear: _clearAll)
          else
            const EmptyStateView(
              key: Key('statement_empty'),
              icon: LucideIcons.circleCheck,
              title: 'Todos tus pagos están conciliados',
              message:
                  'Aquí verás los pagos que el banco registró y que aún '
                  'se están asociando a una declaración.',
            ),
        ];
      }
      return [
        StatementSummary(
          label: 'Por conciliar',
          amount: rows.fold<num>(0, (sum, row) => sum + (row.amount ?? 0)),
          detail: rows.length == 1 ? '1 pago' : '${rows.length} pagos',
        ),
        GroupedList(
          rows: [
            for (final row in rows)
              StatementRow(
                key: Key('statement_row_${row.id}'),
                leading: const IconTile(
                  icon: LucideIcons.banknote,
                  tone: IconTone.warning,
                ),
                title: row.title,
                meta: switch ((row.paymentDate, row.bank)) {
                  (final date?, final bank?) =>
                    'Pagado el ${shortDate(date)}, $bank',
                  (final date?, null) => 'Pagado el ${shortDate(date)}',
                  (null, final bank?) => bank,
                  (null, null) => row.taxLabel,
                },
                amount: row.amount,
                onTap: () =>
                    widget.onOpenDetail?.call(_unreconciledDetail(row)),
              ),
          ],
        ),
      ];
    });
  }

  /// Carga, error con «Reintentar» o las filas de [data].
  List<Widget> _async<T>(
    AsyncValue<T> value,
    VoidCallback retry,
    List<Widget> Function(T data) data,
  ) => switch (value) {
    AsyncData(:final value) => data(value),
    AsyncError(:final error) => [
      InfoBanner.error(
        key: const Key('statement_error'),
        title: 'No pudimos cargar tu estado de cuenta',
        message: failureOf(error).message,
      ),
      AppButton.secondary(
        key: const Key('statement_retry'),
        label: 'Reintentar',
        icon: LucideIcons.refreshCw,
        onPressed: retry,
      ),
    ],
    _ => const [
      Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: SeniatLoader(width: 72)),
      ),
    ],
  };

  static AppIconData _iconFor(AccountTransaction row) {
    final type = row.documentType?.toLowerCase() ?? '';
    if (type.contains('retenci')) return LucideIcons.receipt;
    if (type.contains('anticipo')) return LucideIcons.wallet;
    return LucideIcons.fileText;
  }

  /// Las transacciones por mes de operacion («Octubre 2026»), en el orden en
  /// que llegan. Las que no traen fecha van juntas al final.
  static List<(String, List<AccountTransaction>)> _byMonth(
    List<AccountTransaction> rows,
  ) {
    final groups = <String, List<AccountTransaction>>{};
    for (final row in rows) {
      final date = row.date;
      final key = date == null
          ? 'Sin fecha de operación'
          : _capitalized(
              formatFiscalPeriod(
                '${date.month.toString().padLeft(2, '0')}/${date.year}',
              )!,
            );
      groups.putIfAbsent(key, () => []).add(row);
    }
    return [for (final entry in groups.entries) (entry.key, entry.value)];
  }

  static String _capitalized(String text) =>
      '${text[0].toUpperCase()}${text.substring(1)}';

  static List<(String, String)> _present(List<(String, String?)> rows) => [
    for (final (label, value) in rows)
      if (value != null && value.isNotEmpty) (label, value),
  ];

  static String? _amount(num? amount) =>
      amount == null ? null : formatBolivaresAmount(amount);

  AccountEntryDetail _detailOf(AccountTransaction row) => AccountEntryDetail(
    title: row.title,
    subtitle: [
      row.documentType ?? row.taxLabel,
      if (row.date case final date?) shortDate(date),
    ].join(', '),
    rows: [
      ..._holderRows(),
      ..._present([
        ('Impuesto', row.taxLabel),
        ('Tipo de documento', row.documentType),
        ('Número de documento', row.documentNumber),
        ('Concepto contable', row.concept),
        ('Período', row.period),
        ('Fecha de operación', row.date == null ? null : shortDate(row.date!)),
        ('Monto', _amount(row.amount)),
        ('Origen', row.origin),
      ]),
    ],
  );

  AccountEntryDetail _commitmentDetail(PaymentCommitment row) {
    final due = row.dueDate;
    final overdue = due != null && daysUntil(due, _today) < 0;
    // La lista ya lo observa (la nota de Compromisos): aqui basta leerlo.
    final canPay = ref.read(canPayOnlineProvider);
    final id = row.commitmentId;
    return AccountEntryDetail(
      title: row.title,
      subtitle: due == null ? null : 'Vence el ${shortDate(due)}',
      tag: overdue ? 'Vencido' : 'Por pagar',
      tagTone: overdue ? StatusTone.error : StatusTone.info,
      rows: [
        ..._holderRows(),
        ..._present([
          ('Impuesto', row.taxLabel),
          ('Tipo de documento', row.documentType),
          ('Documento de origen', row.originDocument),
          ('Concepto contable', row.concept),
          ('Período', row.period),
          ('Vence', due == null ? null : shortDate(due)),
          ('Monto', _amount(row.amount)),
          ('Origen', row.origin),
        ]),
      ],
      note: canPay
          ? 'Toca «Pagar por internet», elige tu banco y paga desde su banca '
                'en línea. Cuando el banco reporte el pago, aparecerá en '
                'Transacciones.'
          : 'Lo paga por internet el representante legal, desde la banca en '
                'línea de la empresa. Cuando el banco reporte el pago, '
                'aparecerá en Transacciones.',
      payment: canPay && id != null
          ? CommitmentPayment(
              commitmentId: id,
              concept: row.title,
              amount: row.amount,
            )
          : null,
    );
  }

  AccountEntryDetail _unreconciledDetail(UnreconciledPayment row) {
    final paid = row.paymentDate;
    return AccountEntryDetail(
      title: row.title,
      subtitle: paid == null ? null : 'Pagado el ${shortDate(paid)}',
      tag: 'Por conciliar',
      tagTone: StatusTone.warning,
      rows: [
        ..._holderRows(),
        ..._present([
          ('Impuesto', row.taxLabel),
          ('Período', row.period),
          ('Fecha de pago', paid == null ? null : shortDate(paid)),
          ('Banco', row.bank),
          ('Referencia', row.documentNumber),
          ('Monto', _amount(row.amount)),
        ]),
      ],
      note:
          'El banco registró este pago y el SENIAT lo asocia a su '
          'declaración al conciliarlo.',
    );
  }
}

/// Sin resultados con los filtros puestos: «Prueba con otros filtros» y
/// **Limpiar filtros**.
class _NoResults extends StatelessWidget {
  const _NoResults({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('statement_no_results'),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          const IconTile(
            icon: LucideIcons.search,
            tone: IconTone.neutral,
            size: 48,
          ),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Prueba con otros filtros',
            textAlign: TextAlign.center,
            style: AppTypography.emptyTitle,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('statement_no_results_clear'),
            label: 'Limpiar filtros',
            expanded: false,
            size: AppButtonSize.md,
            onPressed: onClear,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
