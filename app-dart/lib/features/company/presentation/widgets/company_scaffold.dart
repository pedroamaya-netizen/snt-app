import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/profile/identity_retry.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';
import 'package:seniat/features/company/presentation/company_notifier.dart';

/// Esqueleto comun de las pantallas del espacio de empresa.
///
/// Las pantallas repiten exactamente lo mismo: el encabezado con la razon
/// social y el rol activo, y los tres estados del provider. Sin este componente
/// la que se escriba apurada va a olvidarse del estado de error o del indicador
/// de contexto. Va sobre [InternalScaffold], la `PantallaInterna` del kit v3.
///
/// **El indicador de contexto no es opcional.** La v10 exige que toda pantalla
/// del espacio empresarial diga desde que empresa y con que rol se esta
/// operando; centralizarlo aca es lo que garantiza que ninguna se lo saltee.
class CompanyScaffold extends ConsumerWidget {
  /// Crea el esqueleto.
  const CompanyScaffold({
    required this.title,
    required this.childrenBuilder,
    super.key,
    this.onBack,
    this.action,
    this.footer,
  });

  /// Titulo de la pantalla.
  final String title;

  /// Contenido, ya con el espacio de trabajo cargado.
  final List<Widget> Function(BuildContext context, CompanyWorkspace workspace)
  childrenBuilder;

  /// Que hacer al volver. Sin callback no se dibuja la flecha.
  final VoidCallback? onBack;

  /// Accion a la derecha del titulo.
  final Widget? action;

  /// Pie blanco fijo abajo, con el boton principal. Solo se muestra con el
  /// espacio de trabajo cargado.
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(companyWorkspaceProvider);

    return InternalScaffold(
      title: title,
      // Solo la razon social: la persona y el rol que habia aca eran de la
      // demo, y con sesion real decian «Administrador PJ Demo».
      subtitle: switch (workspace) {
        AsyncData(:final value) => value.legalName,
        _ => null,
      },
      onBack: onBack,
      action: action,
      footer: workspace.hasValue && !workspace.hasError ? footer : null,
      children: switch (workspace) {
        AsyncLoading() => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
        AsyncError(:final error) => [
          EmptyStateView(
            icon: LucideIcons.building2,
            iconColor: AppColors.error,
            title: 'No pudimos cargar la empresa',
            message: failureOf(error).message,
          ),
          AppButton.primary(
            key: const Key('company_retry_button'),
            label: 'Reintentar',
            onPressed: () {
              retryFailedIdentity(ref);
              ref.invalidate(companyWorkspaceProvider);
            },
          ),
        ],
        AsyncData(:final value) => childrenBuilder(context, value),
      },
    );
  }
}
