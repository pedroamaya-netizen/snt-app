import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/result_panel.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_header.dart';
import 'package:seniat/features/onboarding/presentation/widgets/onboarding_scaffold.dart';

/// Pantalla que confirma que un tramo del flujo termino.
///
/// Cinco pantallas del diseno son esta misma: identidad validada, correo
/// verificado, telefono verificado, domicilio actualizado y biometria
/// activada. Tenerlas como cinco archivos distintos garantizaba que en algun
/// momento una quedara con el circulo dos pixeles mas chico.
///
/// El encabezado es opcional porque el diseno lo usa en unas y no en otras: la
/// de identidad validada ocupa la pantalla entera sin barra azul.
class StepResultScreen extends StatelessWidget {
  /// Resultado exitoso.
  const StepResultScreen({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    super.key,
    this.header,
    this.message,
    this.bannerMessage,
    this.child,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.process,
  }) : _isFailure = false;

  /// Resultado fallido. Cambia el icono, el color y el tono del banner.
  const StepResultScreen.failure({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    super.key,
    this.header,
    this.message,
    this.bannerMessage,
    this.child,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.process,
  }) : _isFailure = true;

  /// Encabezado azul. Sin el, la pantalla es solo el panel sobre fondo claro.
  final OnboardingHeader? header;

  /// Titulo del panel.
  final String title;

  /// Detalle debajo del titulo.
  final String? message;

  /// Mensaje del banner, si corresponde.
  final String? bannerMessage;

  /// Contenido extra debajo del banner.
  final Widget? child;

  /// Texto de la accion principal.
  final String actionLabel;

  /// Accion principal.
  final VoidCallback onAction;

  /// Texto de la accion secundaria.
  final String? secondaryActionLabel;

  /// Accion secundaria.
  final VoidCallback? onSecondaryAction;

  /// Proceso del rediseno v3 al que pertenece el resultado. Con el, la
  /// pantalla es la `Resultado` del kit dentro del proceso por pasos y el
  /// encabezado del onboarding no se usa.
  final ProcessStep? process;

  final bool _isFailure;

  Widget _processScreen(ProcessStep process) {
    return ProcessScaffold.at(
      process,
      children: [
        OutcomeView(
          tone: _isFailure ? OutcomeTone.error : OutcomeTone.success,
          title: title,
          message: message,
        ),
        if (bannerMessage case final banner? when _isFailure)
          InfoBanner.error(message: banner)
        else if (bannerMessage case final banner?)
          InfoBanner.success(message: banner),
        ?child,
        AppButton.primary(
          key: const Key('step_result_action'),
          label: actionLabel,
          showArrow: true,
          onPressed: onAction,
        ),
        if (secondaryActionLabel case final label?
            when onSecondaryAction != null)
          AppButton.ghost(
            label: label,
            expanded: true,
            onPressed: onSecondaryAction,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (process case final process?) return _processScreen(process);

    final panel = ResultPanel(
      title: title,
      message: message,
      icon: _isFailure ? LucideIcons.circleAlert : LucideIcons.circleCheck,
      iconBackground: _isFailure ? AppColors.error : AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bannerMessage != null && _isFailure)
            InfoBanner.error(
              message: bannerMessage,
            )
          else if (bannerMessage != null)
            InfoBanner.success(message: bannerMessage),
          if (child != null) ...[
            if (bannerMessage != null) const SizedBox(height: AppSpacing.md),
            child!,
          ],
        ],
      ),
    );

    final actions = BottomActionBar(
      children: [
        if (_isFailure)
          AppButton.primary(
            key: const Key('step_result_action'),
            label: actionLabel,
            onPressed: onAction,
          )
        else
          AppButton.success(
            key: const Key('step_result_action'),
            label: actionLabel,
            onPressed: onAction,
          ),
        if (secondaryActionLabel != null && onSecondaryAction != null)
          AppButton.secondary(
            label: secondaryActionLabel!,
            onPressed: onSecondaryAction,
          ),
      ],
    );

    // Sin encabezado la pantalla no puede usar OnboardingScaffold, que lo
    // exige: se arma un Scaffold equivalente, con el mismo scroll y el mismo
    // pie fijo, para que las dos variantes se comporten igual.
    if (header == null) {
      // Fondo claro: la barra de estado va oscura. Sin esto hereda el estilo
      // claro de la pantalla anterior, que tenia encabezado de color, y la
      // hora queda blanca sobre blanco.
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: Column(
            children: [
              Expanded(
                child: SafeArea(
                  bottom: false,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.screenHorizontal,
                              vertical: AppSpacing.xxl,
                            ),
                            // Con contenido corto, el panel ocupa el centro
                            // del espacio entre la barra de estado y las
                            // acciones. Si crece mas que ese espacio, el
                            // ConstrainedBox se expande y el scroll sigue
                            // funcionando.
                            child: Center(child: panel),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              actions,
            ],
          ),
        ),
      );
    }

    return OnboardingScaffold(
      header: header!,
      bottomBar: actions,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: AppSpacing.xxl,
      ),
      children: [panel],
    );
  }
}
