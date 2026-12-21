import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/features/invoicing/domain/entities/fiscal_document.dart';
import 'package:seniat/features/invoicing/domain/entities/islr_return.dart';
import 'package:seniat/features/invoicing/presentation/islr_return_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/withholding_screen.dart';
import 'package:seniat/features/invoicing/presentation/widgets/note_facts.dart';

/// Renta (ISLR): las declaraciones que el core ofrece, por ejercicio y forma
/// (definitiva o estimada). Cada una se inicia o se retoma ([onOpen]) o, si ya
/// se presento, muestra su planilla y su estado.
///
/// La app no decide que ejercicio se declara ni cuando: lo dice el core. Sin
/// servicio lo explica en vez de ofrecer nada.
///
/// No navega: [onBack] vuelve y [onOpen] abre el borrador de una opcion.
class IslrReturnScreen extends ConsumerWidget {
  /// Crea la pantalla.
  const IslrReturnScreen({super.key, this.onBack, this.onOpen});

  /// Que hacer al volver. Sin callback, no se dibuja el boton.
  final VoidCallback? onBack;

  /// Que hacer al abrir la declaracion de un ejercicio y forma.
  final void Function(int year, IslrReturnForm form)? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(islrReturnOptionsProvider);
    return withholdingFrame(
      onBack: onBack,
      processName: 'Renta (ISLR)',
      title: 'Renta (ISLR)',
      subtitle: 'Declaración definitiva y estimada',
      children: switch (async) {
        AsyncData(:final value) when value != null && value.isNotEmpty => [
          for (final option in value)
            _OptionCard(option: option, onOpen: onOpen),
        ],
        AsyncData() => const [
          EmptyStateView(
            key: Key('islr_unavailable'),
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.neutral500,
            title: 'Nada que declarar por ahora',
            message: 'El SENIAT todavía no te ofrece una declaración de renta.',
          ),
        ],
        AsyncError(:final error) => [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: 'No pudimos cargar tus declaraciones',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('islr_retry'),
            label: 'Reintentar',
            onPressed: () => ref.invalidate(islrReturnOptionsProvider),
          ),
        ],
        _ => const [
          Center(
            key: Key('islr_loading'),
            child: CircularProgressIndicator(),
          ),
        ],
      },
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({required this.option, required this.onOpen});

  final IslrReturnOption option;
  final void Function(int year, IslrReturnForm form)? onOpen;

  @override
  Widget build(BuildContext context) {
    final declaration = option.declaration;
    return AppCard(
      key: Key('islr_option_${option.year}_${option.form.code}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            'Declaración ${option.form.label.toLowerCase()} · ${option.year}',
            style: AppTypography.cardTitle,
          ),
          if (declaration != null)
            NoteFacts([
              ('Estado', declaration.status.label),
              if (declaration.formNumber case final number?)
                ('Planilla Nº', number),
              ('Presentada', formatShortDate(declaration.submittedAt)),
              ('Impuesto a pagar', formatCents(declaration.amountCents)),
            ])
          else if (option.canStart) ...[
            if (option.late)
              const InfoBanner.warning(
                title: 'Declaración extemporánea',
                message:
                    'El plazo ya pasó. El SENIAT la registra como '
                    'extemporánea.',
              ),
            AppButton.primary(
              key: Key('islr_start_${option.year}_${option.form.code}'),
              label: 'Iniciar o continuar',
              onPressed: onOpen == null
                  ? null
                  : () => onOpen!(option.year, option.form),
            ),
          ] else
            Text(
              option.reason ?? 'Todavía no se puede declarar.',
              key: Key('islr_reason_${option.year}_${option.form.code}'),
              style: AppTypography.dataLabel,
            ),
        ],
      ),
    );
  }
}
