import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_notifier.dart';

/// Error al cargar las obligaciones, con su "Reintentar".
///
/// Lo comparten la Cartelera y el Calendario. Cada una lee su fuente
/// (`billboardProvider` y `obligationScheduleProvider`), y [retry] dice cual
/// recargar.
///
/// "Reintentar" solo aparece si reintentar puede servir: un fallo de red o
/// del servidor. Sin permiso (403), sin datos en el registro (404) o con datos
/// faltantes (422) la respuesta va a ser la misma.
class PortfolioErrorView extends ConsumerWidget {
  /// Crea el mensaje.
  const PortfolioErrorView({
    required this.failure,
    required this.title,
    super.key,
    this.retry,
  });

  /// Provider que recarga "Reintentar". Sin el, la Cartelera.
  final ProviderOrFamily? retry;

  /// Que fallo. Su mensaje va debajo del titular.
  final Failure failure;

  /// Titular ("No pudimos cargar tu Cartelera").
  final String title;

  bool get _canRetry => switch (failure) {
    NetworkFailure() || ServerFailure() || UnknownFailure() => true,
    UnauthorizedFailure() ||
    ValidationFailure() ||
    NotFoundFailure() ||
    RateLimitedFailure() ||
    DeviceKeyFailure() => false,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          EmptyStateView(
            icon: LucideIcons.cloudOff,
            iconColor: AppColors.error,
            title: title,
            message: failure.message,
          ),
          if (_canRetry)
            AppButton.primary(
              key: const Key('portfolio_retry_button'),
              label: 'Reintentar',
              onPressed: () => ref.invalidate(retry ?? billboardProvider),
            ),
        ],
      ),
    );
  }
}
