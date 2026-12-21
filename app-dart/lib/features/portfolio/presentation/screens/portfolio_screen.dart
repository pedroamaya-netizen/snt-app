import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';
import 'package:seniat/features/portfolio/presentation/widgets/portfolio_error_view.dart';
import 'package:seniat/features/portfolio/presentation/widgets/portfolio_tab_heading.dart';
import 'package:seniat/features/portfolio/presentation/widgets/section_empty_card.dart';

/// Rama Cartelera del shell: la `Cartelera` del diseño del 12/11, sobre
/// `GET /api/obligaciones/cartelera`.
///
/// Las mismas dos secciones para persona y empresa (decision de Ezequiel,
/// 2026-11-15): **Por pagar** —lo que vence en 30 dias o vencio en los
/// ultimos 30— y **Pagadas** —lo pagado en los ultimos 30—. El diseño llama
/// «Declaradas» a la primera, pero el servicio trae ahi obligaciones sin
/// pagar, incluso sin declarar. Al final, el acceso al Calendario.
///
/// **No navega.** Recibe los callbacks y el router decide los destinos, que
/// es la regla 4 del design system.
class PortfolioScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const PortfolioScreen({
    required this.actions,
    super.key,
    this.onObligation,
    this.onAccountStatement,
    this.onCalendar,
    this.today,
  });

  /// Campana y avatar del encabezado.
  final List<Widget> actions;

  /// Abre el detalle de una obligacion por pagar, por id.
  final ValueChanged<String>? onObligation;

  /// Abre el Estado de cuenta, desde una fila de Pagadas.
  final VoidCallback? onAccountStatement;

  /// Abre la pestaña Calendario.
  final VoidCallback? onCalendar;

  /// Hoy, para decidir si el calendario oficial cubre la ventana. `null` es
  /// el dia del telefono; los tests lo fijan.
  final CalendarDay? today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(activeProfileProvider);
    final identity = ref.watch(sessionTaxpayerProvider);
    final billboard = ref.watch(billboardProvider);
    final isCompany = profile is CompanyProfileSelection;

    return AppTabScaffold(
      scrollKey: const Key('portfolio_scroll'),
      actions: actions,
      children: [
        PortfolioTabHeading(
          title: 'Cartelera fiscal',
          subtitle: isCompany
              ? 'Lo que tu empresa tiene por pagar en los próximos 30 días '
                    'y lo que pagó en los últimos 30.'
              : 'Lo que tienes por pagar en los próximos 30 días y lo que '
                    'pagaste en los últimos 30.',
          extra: switch (profile) {
            CompanyProfileSelection()
                when identity != null && isSessionAccount(profile, identity) =>
              '${identity.displayName}, ${identity.displayRif}',
            CompanyProfileSelection(:final rif) => rif,
            PersonalProfile() => null,
          },
        ),
        ...switch (billboard) {
          AsyncLoading() => const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Center(child: SeniatLoader(width: 72)),
            ),
          ],
          AsyncError(:final error) => [
            PortfolioErrorView(
              failure: failureOf(error),
              title: 'No pudimos cargar tu Cartelera',
            ),
          ],
          AsyncData(:final value) => _sections(value),
        },
        TabSection(
          title: 'Calendario',
          child: ListRow(
            key: const Key('portfolio_calendar_row'),
            icon: LucideIcons.calendarDays,
            title: 'Obligaciones del período',
            description: '¿Qué debo declarar y cuándo?',
            onTap: onCalendar,
          ),
        ),
      ],
    );
  }

  List<Widget> _sections(TaxBillboard billboard) {
    final today = this.today ?? CalendarDay.of(DateTime.now());
    return [
      if (billboard.isIncompleteFrom(today))
        InfoBanner.info(
          key: const Key('portfolio_coverage_notice'),
          message: switch (billboard.coveredUntilLabel) {
            final date? =>
              'El calendario oficial tiene fechas hasta el $date. Lo que '
                  'venza después todavía no aparece aquí.',
            null =>
              'El calendario oficial todavía no tiene fechas cargadas. '
                  'Puede haber obligaciones que no aparezcan aquí.',
          },
        ),
      TabSection(
        title: 'Por pagar',
        child: billboard.due.isEmpty
            ? const SectionEmptyCard(
                key: Key('portfolio_due_empty'),
                text: 'No tienes nada por pagar en los próximos 30 días.',
              )
            : GroupedList(
                rows: [
                  for (final obligation in billboard.due)
                    _DueRow(
                      key: Key('portfolio_due_${obligation.id}'),
                      obligation: obligation,
                      onTap: onObligation == null
                          ? null
                          : () => onObligation!(obligation.id),
                    ),
                ],
              ),
      ),
      TabSection(
        title: 'Pagadas',
        child: billboard.paid.isEmpty
            ? const SectionEmptyCard(
                key: Key('portfolio_paid_empty'),
                text: 'No hay pagos en los últimos 30 días.',
              )
            : GroupedList(
                rows: [
                  for (final (index, paid) in billboard.paid.indexed)
                    ListRow(
                      key: Key('portfolio_paid_$index'),
                      icon: paid.isDeclaration
                          ? LucideIcons.fileText
                          : LucideIcons.receipt,
                      tone: IconTone.success,
                      title: paid.title,
                      description: paid.summary,
                      trailing: StatusTag(
                        label: paid.isDeclaration ? 'Declarada' : 'Pagado',
                        tone: StatusTone.success,
                      ),
                      onTap: onAccountStatement,
                    ),
                ],
              ),
      ),
    ];
  }
}

/// Una obligacion por pagar: vencida en rojo; proxima con su prioridad,
/// como en el Calendario (`ALTA` «Próxima»; `MEDIA` y `BAJA`, «Pendiente»).
class _DueRow extends StatelessWidget {
  const _DueRow({required this.obligation, super.key, this.onTap});

  final TaxObligation obligation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (tone, label) = switch (obligation) {
      TaxObligation(status: ObligationStatus.overdue) => (
        StatusTone.error,
        'Vencida',
      ),
      TaxObligation(priority: ObligationPriority.high) => (
        StatusTone.info,
        'Próxima',
      ),
      _ => (StatusTone.warning, 'Pendiente'),
    };
    final due = obligation.dueLine;
    final amount = obligation.amount;
    return ListRow(
      icon: LucideIcons.fileText,
      tone: switch (tone) {
        StatusTone.error => IconTone.error,
        StatusTone.warning => IconTone.warning,
        _ => IconTone.brand,
      },
      title: obligation.title,
      description: [
        ?due,
        if (amount != null) '$amount por pagar',
      ].join('\n'),
      trailing: StatusTag(label: label, tone: tone),
      onTap: onTap,
    );
  }
}
