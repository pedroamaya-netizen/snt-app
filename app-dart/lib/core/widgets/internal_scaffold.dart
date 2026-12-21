import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_back_button.dart';

/// Pantalla interna de la sesion: la `PantallaInterna` del kit v3.
///
/// Flecha y titulo de 28 en la misma fila, la bajada debajo y el contenido
/// con 20 entre cada pieza. Con [footer], un pie blanco fijo abajo.
///
/// El antetitulo y la fila del titulo quedan fijos arriba; la bajada y el
/// contenido se desplazan, como la hoja de un proceso bajo su encabezado azul.
/// Con algo desplazado aparece una linea bajo el titulo, para que el contenido
/// no parezca cortado.
///
/// Con [InternalScaffold.slivers] el contenido son slivers: para una lista
/// larga que se construye a demanda o con algo fijo al desplazar, como el
/// buscador de Mis empresas (`PinnedHeaderSliver`).
class InternalScaffold extends StatefulWidget {
  /// Crea la pantalla.
  const InternalScaffold({
    required this.title,
    required this.children,
    super.key,
    this.subtitle,
    this.eyebrow,
    this.onBack,
    this.action,
    this.footer,
  }) : slivers = null;

  /// Crea la pantalla con el contenido en [slivers]. La bajada va arriba de
  /// ellos; el espacio entre piezas lo pone quien los arma.
  const InternalScaffold.slivers({
    required this.title,
    required List<Widget> this.slivers,
    super.key,
    this.subtitle,
    this.eyebrow,
    this.onBack,
    this.action,
    this.footer,
  }) : children = const [];

  /// Titulo.
  final String title;

  /// Bajada de 16.
  final String? subtitle;

  /// Antetitulo de 12 en azul, sobre la fila del titulo ("Grupo 2").
  final String? eyebrow;

  /// Volver. Sin el no hay flecha.
  final VoidCallback? onBack;

  /// Accion a la derecha del titulo ("Marcar todas", buscar).
  final Widget? action;

  /// Contenido.
  final List<Widget> children;

  /// Contenido en slivers, en vez de [children].
  final List<Widget>? slivers;

  /// Pie fijo.
  final Widget? footer;

  @override
  State<InternalScaffold> createState() => _InternalScaffoldState();
}

class _InternalScaffoldState extends State<InternalScaffold> {
  /// `true` con el contenido desplazado: se ve la linea bajo el titulo.
  bool _scrolled = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final scrolled = notification.metrics.pixels > 0;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final widget = this.widget;
    final titleText = Semantics(
      header: true,
      child: Text(widget.title, style: AppTypography.taskTitle),
    );
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.eyebrow case final text?) ...[
            Text(text, style: AppTypography.stepLabel),
            const SizedBox(height: 8),
          ],
          if (widget.onBack != null || widget.action != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.onBack case final back?) ...[
                  AppBackButton(onPressed: back),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: titleText,
                  ),
                ),
                if (widget.action case final trailing?) ...[
                  const SizedBox(width: 12),
                  trailing,
                ],
              ],
            )
          else
            titleText,
        ],
      ),
    );
    final subtitle = widget.subtitle;

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        bottom: widget.footer == null,
        child: Column(
          children: [
            header,
            // La linea va siempre y solo cambia de color: asi el contenido no
            // salta un pixel al aparecer.
            ColoredBox(
              key: const Key('internal_scaffold_divider'),
              color: _scrolled ? AppColors.neutral100 : AppColors.neutral50,
              child: const SizedBox(height: 1, width: double.infinity),
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: switch (widget.slivers) {
                  final slivers? => CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          subtitle == null ? 19 : 7,
                          24,
                          24,
                        ),
                        sliver: SliverMainAxisGroup(
                          slivers: [
                            if (subtitle != null)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 20),
                                  child: Text(
                                    subtitle,
                                    style: AppTypography.taskSubtitle,
                                  ),
                                ),
                              ),
                            ...slivers,
                          ],
                        ),
                      ),
                    ],
                  ),
                  null => SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      subtitle == null ? 19 : 7,
                      24,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (subtitle != null)
                          Text(subtitle, style: AppTypography.taskSubtitle),
                        for (final (index, child)
                            in widget.children.indexed) ...[
                          if (index > 0 || subtitle != null)
                            const SizedBox(height: 20),
                          child,
                        ],
                      ],
                    ),
                  ),
                },
              ),
            ),
            if (widget.footer case final pie?)
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surfaceWhite,
                  border: Border(top: BorderSide(color: AppColors.neutral100)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                    child: pie,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
