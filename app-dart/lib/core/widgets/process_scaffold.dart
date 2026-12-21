import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_back_button.dart';
import 'package:seniat/core/widgets/task_title.dart';
import 'package:seniat/core/widgets/triple_s_mark.dart';

/// En que punto de un proceso esta una pantalla.
///
/// La arma el router, que sabe por que camino se llego: la misma pantalla
/// puede ser el paso 2 de un flujo y el 3 de otro.
@immutable
class ProcessStep {
  /// Crea el punto.
  const ProcessStep({
    required this.name,
    required this.step,
    required this.total,
  });

  /// Nombre del proceso ("Olvidé mi contraseña").
  final String name;

  /// Paso actual, desde 1. Mayor que [total] es "Completado".
  final int step;

  /// Cantidad de pasos.
  final int total;

  /// El mismo proceso en el paso [step].
  ProcessStep at(int step) => ProcessStep(name: name, step: step, total: total);

  /// El mismo proceso, ya completado.
  ProcessStep get completed => at(total + 1);
}

/// Pantalla de un proceso por pasos: la `PantallaProceso` del kit v3.
///
/// Arriba, el encabezado azul a todo el ancho (tambien detras de la barra de
/// estado) con las tres S, la flecha, "Paso X de N", el nombre del proceso y
/// la barra de segmentos. Debajo, una hoja clara de esquinas redondeadas con
/// el [TaskTitle] y los [children]. El encabezado queda fijo y solo la hoja
/// se desplaza: el paso y el proceso siguen a la vista en una pantalla larga.
///
/// Con [onBack], el atras del sistema y el gesto de borde de iOS llaman a lo
/// mismo que la flecha, para que un proceso vuelva al paso anterior y no
/// saque al usuario del flujo.
class ProcessScaffold extends StatelessWidget {
  /// Crea la pantalla.
  const ProcessScaffold({
    required this.processName,
    required this.step,
    required this.totalSteps,
    required this.children,
    super.key,
    this.title,
    this.onBack,
    this.closeIcon = false,
    this.subtitle,
    this.footer,
    this.help,
    this.showsStepLabel = true,
    this.stepLabel,
    this.scrollController,
  });

  /// Crea la pantalla con el punto del proceso de [process].
  ProcessScaffold.at(
    ProcessStep process, {
    required List<Widget> children,
    Key? key,
    VoidCallback? onBack,
    bool closeIcon = false,
    String? title,
    String? subtitle,
    Widget? footer,
    Widget? help,
    bool showsStepLabel = true,
    String? stepLabel,
    ScrollController? scrollController,
  }) : this(
         key: key,
         processName: process.name,
         step: process.step,
         totalSteps: process.total,
         onBack: onBack,
         closeIcon: closeIcon,
         title: title,
         subtitle: subtitle,
         footer: footer,
         help: help,
         showsStepLabel: showsStepLabel,
         stepLabel: stepLabel,
         scrollController: scrollController,
         children: children,
       );

  /// Nombre del proceso ("Olvidé mi contraseña").
  final String processName;

  /// Paso actual, desde 1. Con un valor mayor que [totalSteps] el
  /// encabezado dice "Completado".
  final int step;

  /// Cantidad de pasos.
  final int totalSteps;

  /// Flecha de volver; tambien el atras del sistema.
  final VoidCallback? onBack;

  /// Usa una X en vez de la flecha.
  final bool closeIcon;

  /// Titulo de la tarea. Sin el, el contenido empieza arriba: lo usan los
  /// resultados, que traen su propio titulo.
  final String? title;

  /// Bajada del titulo.
  final String? subtitle;

  /// Contenido, separado de a 20.
  final List<Widget> children;

  /// Pie fijo, blanco, con el margen del sistema.
  final Widget? footer;

  /// Pie de ayuda al final del contenido ("¿Tiene problemas…?").
  final Widget? help;

  /// `false` oculta "Paso X de N" y deja la barra (`pasoTexto={false}`): la
  /// intro y los resultados hablan del proceso, no de un paso.
  final bool showsStepLabel;

  /// Texto propio en vez de "Paso X de N" (`pasoTexto` con texto): la
  /// pantalla pertenece al proceso, pero no es uno de sus pasos.
  final String? stepLabel;

  /// Controla el desplazamiento de la hoja: lo usa una pantalla que tiene
  /// que volver arriba para mostrar un resultado.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final header = _Header(
      processName: processName,
      step: step,
      totalSteps: totalSteps,
      onBack: onBack,
      closeIcon: closeIcon,
      showsStepLabel: showsStepLabel,
      stepLabel: stepLabel,
    );
    // La hoja "sube" 20 sobre el encabezado: el azul sigue detras de sus
    // esquinas redondeadas, que quedan fijas mientras el contenido pasa por
    // debajo. Un scroll simple y no un SliverFillRemaining: ese calcula
    // medidas intrinsecas, y varias piezas (el captcha) usan LayoutBuilder,
    // que no las admite.
    final body = ColoredBox(
      color: AppColors.processHeader,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.headerCurve),
        ),
        child: ColoredBox(
          color: AppColors.neutral50,
          child: SingleChildScrollView(
            controller: scrollController,
            physics: const ClampingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl + (footer == null ? bottom : 0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                if (title != null) TaskTitle(title: title!, subtitle: subtitle),
                ...children,
                if (help != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  help!,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return PopScope(
      canPop: onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: Scaffold(
        backgroundColor: AppColors.neutral50,
        body: Column(
          children: [
            header,
            Expanded(child: body),
            if (footer != null)
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceWhite,
                  border: Border(top: BorderSide(color: AppColors.neutral100)),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    bottom > AppSpacing.md ? bottom : AppSpacing.md,
                  ),
                  child: footer,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.processName,
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.closeIcon,
    required this.showsStepLabel,
    required this.stepLabel,
  });

  final String processName;
  final int step;
  final int totalSteps;
  final VoidCallback? onBack;
  final bool closeIcon;
  final bool showsStepLabel;
  final String? stepLabel;

  bool get _done => step > totalSteps;

  String get _label =>
      stepLabel ?? (_done ? 'Completado' : 'Paso $step de $totalSteps');

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRect(
      child: DecoratedBox(
        decoration: const BoxDecoration(color: AppColors.processHeader),
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.processLight),
              ),
            ),
            Positioned(
              right: -140,
              bottom: -70,
              child: Opacity(
                opacity: 0.9,
                child: TripleSMark(
                  tones: AppColors.processMarkTones,
                  width: 400,
                ),
              ),
            ),
            Padding(
              // 48 abajo en el kit, menos los 20 que la hoja sube encima.
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                top + AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl - 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 40),
                    child: Row(
                      children: [
                        if (onBack != null) ...[
                          AppBackButton(
                            onPressed: onBack!,
                            tone: AppBackButtonTone.dark,
                            close: closeIcon,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (showsStepLabel)
                                Text(
                                  _label,
                                  style: AppTypography.processStep,
                                ),
                              Text(
                                processName,
                                style: AppTypography.processName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    label: processName,
                    value: showsStepLabel ? _label : null,
                    child: ExcludeSemantics(child: _Segments(this)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segments extends StatelessWidget {
  const _Segments(this.header);

  final _Header header;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Row(
      spacing: 6,
      children: [
        for (var i = 1; i <= header.totalSteps; i++)
          Expanded(child: _segment(i, reduceMotion)),
      ],
    );
  }

  Widget _segment(int index, bool reduceMotion) {
    const shape = BorderRadius.all(Radius.circular(AppRadius.pill));
    Widget bar(Color color) => SizedBox(
      height: 5,
      child: DecoratedBox(
        key: const Key('process-segment'),
        decoration: BoxDecoration(color: color, borderRadius: shape),
      ),
    );

    if (header._done || index < header.step) return bar(AppColors.yellow);
    if (index > header.step) {
      return bar(AppColors.surfaceWhite.withValues(alpha: 0.25));
    }
    // El tramo actual se llena de izquierda a derecha sobre su pista. El
    // Stack va en `expand`: con restricciones sueltas, la pista y el relleno
    // medirian 0 de ancho y el primer tramo desapareceria.
    return SizedBox(
      height: 5,
      child: Stack(
        fit: StackFit.expand,
        children: [
          SizedBox(
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceWhite.withValues(alpha: 0.25),
                borderRadius: shape,
              ),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: const Cubic(0.22, 1, 0.36, 1),
            builder: (context, value, child) => Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.diagonal3Values(value, 1, 1),
              child: child,
            ),
            child: bar(AppColors.surfaceWhite),
          ),
        ],
      ),
    );
  }
}
