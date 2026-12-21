import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/brand_panel.dart';
import 'package:seniat/core/widgets/skeleton.dart';

/// Tono de un aviso del carrusel: lo decide el estatus del aviso, no su
/// contenido (`PILDORA` en `v3/kit.tsx`).
///
/// Desde el 29/11 todos los avisos van en el panel azul de marca («mucho color
/// para ser del SENIAT»): el estatus lo dice solo la pildora, solida y en su
/// color, con el icono en un circulo, asi no depende solo del color.
enum TodayNoticeTone {
  /// «Atención»: riesgo, algo vencido. Rojo SENIAT.
  risk(
    label: 'Atención',
    icon: LucideIcons.triangleAlert,
    pill: AppColors.red600,
    pillText: AppColors.textOnDark,
    pillCircle: Color(0x33FFFFFF),
  ),

  /// «Por vencer» (y «Recomendado»). Amarillo SENIAT.
  due(
    label: 'Por vencer',
    icon: LucideIcons.clock,
    pill: AppColors.yellow,
    pillText: AppColors.brand900,
    pillCircle: Color(0x1F1A1F53),
  ),

  /// «Buenas noticias»: aprobado o completado. Verde lima con texto bosque.
  achievement(
    label: 'Buenas noticias',
    icon: LucideIcons.circleCheck,
    pill: Color(0xFF9FE870),
    pillText: Color(0xFF163300),
    pillCircle: Color(0x1F163300),
  ),

  /// «Para tu información». Azul claro de marca.
  info(
    label: 'Para tu información',
    icon: LucideIcons.info,
    pill: Color(0xFFDCE2FF),
    pillText: AppColors.brand900,
    pillCircle: Color(0x1A1A1F53),
  );

  const TodayNoticeTone({
    required this.label,
    required this.icon,
    required this.pill,
    required this.pillText,
    required this.pillCircle,
  });

  /// Nombre del estatus, en la pildora.
  final String label;

  /// Icono de la pildora.
  final AppIconData icon;

  /// Fondo de la pildora.
  final Color pill;

  /// Texto e icono de la pildora.
  final Color pillText;

  /// Circulo detras del icono de la pildora.
  final Color pillCircle;
}

/// Un aviso del carrusel de Inicio.
@immutable
class TodayNotice {
  /// Crea el aviso.
  const TodayNotice({
    required this.tone,
    required this.title,
    required this.text,
    this.tag,
    this.actionLabel,
    this.onAction,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'El boton lleva texto y accion, o ninguno de los dos.',
       );

  /// Tono del aviso, segun su estatus.
  final TodayNoticeTone tone;

  /// Titulo de 22.
  final String title;

  /// Linea de apoyo.
  final String text;

  /// Texto de la pildora cuando no es el del [tone] («Recomendado»), o
  /// `null` para el del tono.
  final String? tag;

  /// Lo que dice la pildora.
  String get tagLabel => tag ?? tone.label;

  /// Texto del boton blanco, o `null` si el aviso no lleva boton.
  final String? actionLabel;

  /// Lo que hace el boton, o `null` si el aviso no lleva boton.
  final VoidCallback? onAction;
}

/// Carrusel de avisos del dia: el `CarruselHoy` del kit v3.
///
/// Un aviso por vista y el siguiente asoma 12 px. Gira solo cada 5,2 s, se
/// detiene al tocarlo y retoma 8 s despues de la ultima interaccion. Con un
/// solo aviso, o con las animaciones reducidas del sistema, no gira. Todos los
/// avisos miden lo que el mas alto, para que los botones queden alineados.
///
/// Va a todo el ancho de la pantalla: dentro de `AppTabScaffold`, envuelto en
/// `TabBleed`. El margen de 20 lo pone el propio carrusel.
class TodayCarousel extends StatefulWidget {
  /// Crea el carrusel.
  const TodayCarousel({required this.label, required this.notices, super.key});

  /// Nombre del carrusel para el lector de pantalla ("De interés").
  final String label;

  /// Avisos, en orden.
  final List<TodayNotice> notices;

  @override
  State<TodayCarousel> createState() => _TodayCarouselState();
}

class _TodayCarouselState extends State<TodayCarousel> {
  static const _rotation = Duration(milliseconds: 5200);
  static const _pauseAfterTouch = Duration(seconds: 8);
  static const _gap = 12.0;
  static const _inset = 20.0;

  final _controller = ScrollController();
  final _origin = _DragOrigin();
  Timer? _timer;
  int _index = 0;
  double _step = 1;

  bool get _rotates =>
      widget.notices.length > 1 && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer == null || !_rotates) _schedule(_rotation);
  }

  @override
  void didUpdateWidget(TodayCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notices.length != widget.notices.length) {
      _index = _index.clamp(0, widget.notices.length - 1);
      _schedule(_rotation);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Programa el proximo giro, o lo apaga si no corresponde girar.
  void _schedule(Duration delay) {
    _timer?.cancel();
    _timer = _rotates ? Timer(delay, _advance) : null;
  }

  void _advance() {
    _goTo((_index + 1) % widget.notices.length);
    _schedule(_rotation);
  }

  void _goTo(int index) {
    if (!_controller.hasClients) return;
    _controller.animateTo(
      index * _step,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  void _onTouch() => _timer?.cancel();

  void _onRelease() => _schedule(_pauseAfterTouch);

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    switch (notification) {
      case ScrollStartNotification(dragDetails: _?):
        _origin.pixels = notification.metrics.pixels;
      case ScrollEndNotification():
        _origin.pixels = null;
      default:
        break;
    }
    final index = (notification.metrics.pixels / _step).round().clamp(
      0,
      widget.notices.length - 1,
    );
    if (index != _index) setState(() => _index = index);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final notices = widget.notices;
    return Semantics(
      container: true,
      label: widget.label,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final cardWidth = width - _inset * 2 - _gap;
          _step = cardWidth + _gap;
          return Stack(
            children: [
              Listener(
                onPointerDown: (_) => _onTouch(),
                onPointerUp: (_) => _onRelease(),
                onPointerCancel: (_) => _onRelease(),
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: SingleChildScrollView(
                    key: const Key('today_carousel_track'),
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    physics: _SnapPhysics(step: _step, origin: _origin),
                    // A la derecha sobra lo justo para que el ultimo aviso
                    // quede alineado a la izquierda como los demas.
                    padding: const EdgeInsets.only(
                      left: _inset,
                      right: _inset + _gap,
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (k, notice) in notices.indexed) ...[
                            if (k > 0) const SizedBox(width: _gap),
                            SizedBox(
                              key: Key('today_notice_$k'),
                              width: cardWidth,
                              child: Semantics(
                                container: true,
                                label:
                                    '${k + 1} de ${notices.length}, '
                                    '${notice.tagLabel}',
                                child: _NoticeCard(
                                  notice: notice,
                                  textInset: math.max(0, cardWidth - 40 - 270),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (notices.length > 1)
                Positioned(
                  left: _inset + AppSpacing.lg,
                  bottom: AppSpacing.md - 6,
                  child: Row(
                    children: [
                      for (var k = 0; k < notices.length; k++)
                        _Dot(
                          key: Key('today_carousel_dot_$k'),
                          index: k,
                          isActive: k == _index,
                          onTap: () {
                            _goTo(k);
                            _schedule(_pauseAfterTouch);
                          },
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// El [TodayCarousel] mientras cargan sus avisos: una tarjeta con la forma
/// de un aviso (etiqueta, titulo, texto y boton) y la siguiente asomando.
///
/// Ocupa el mismo lugar que el carrusel, con los mismos margenes y casi la
/// misma altura, para que al llegar los avisos el Inicio no salte. Va igual
/// que el carrusel: a todo el ancho, dentro de `TabBleed`.
class TodayCarouselSkeleton extends StatelessWidget {
  /// Crea el esqueleto.
  const TodayCarouselSkeleton({super.key});

  static const double _gap = _TodayCarouselState._gap;
  static const double _inset = _TodayCarouselState._inset;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      key: const Key('today_carousel_skeleton'),
      label: 'Cargando avisos',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = constraints.maxWidth - _inset * 2 - _gap;
          // Como el carrusel: una fila horizontal, sin dejar arrastrarla, de
          // la que asoma el borde de la segunda tarjeta.
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.only(left: _inset),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: cardWidth, child: const _CardSkeleton()),
                  const SizedBox(width: _gap),
                  SizedBox(width: cardWidth, child: const _CardSkeleton()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// La forma de un aviso: los mismos margenes que [_NoticeCard], con bloques
/// del alto de cada linea.
class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  /// Ancho maximo del texto de un aviso (ver `textInset`).
  static const _textWidth = 270.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.neutral100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBlock(width: 96, height: 24, radius: AppRadius.pill),
            SizedBox(height: 14),
            SkeletonLine(
              style: AppTypography.carouselTitle,
              fraction: 0.85,
              maxWidth: _textWidth,
            ),
            SkeletonLine(
              style: AppTypography.carouselTitle,
              fraction: 0.5,
              maxWidth: _textWidth,
            ),
            SizedBox(height: 6),
            SkeletonLine(
              style: AppTypography.carouselText,
              maxWidth: _textWidth,
            ),
            SkeletonLine(
              style: AppTypography.carouselText,
              fraction: 0.7,
              maxWidth: _textWidth,
            ),
            SizedBox(height: AppSpacing.md),
            SkeletonBlock(width: 128, height: 44, radius: AppRadius.md),
          ],
        ),
      ),
    );
  }
}

/// Donde empezo el arrastre en curso, para decidir a que aviso ir al soltar.
class _DragOrigin {
  double? pixels;
}

/// Imán de un aviso por vista.
///
/// Un arrastre de mas de 40 px ya pasa al aviso siguiente o al anterior, como
/// en el prototipo; uno mas corto vuelve al de partida.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics({required this.step, required this.origin, super.parent});

  final double step;
  final _DragOrigin origin;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapPhysics(step: step, origin: origin, parent: buildParent(ancestor));

  double _target(ScrollMetrics position, double velocity, Tolerance tolerance) {
    final start = origin.pixels;
    double page;
    if (start != null) {
      final from = (start / step).roundToDouble();
      final moved = position.pixels - start;
      page = moved.abs() > 40 ? from + moved.sign : from;
      if (velocity.abs() > tolerance.velocity * 40) {
        page = from + velocity.sign;
      }
    } else {
      page = (position.pixels / step).roundToDouble();
    }
    return (page * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    final target = _target(position, velocity, tolerance);
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.textInset});

  final TodayNotice notice;

  /// Margen derecho de titulo y texto, para que no pasen de 270. Va como
  /// margen y no como tope: la altura comun se mide con las intrinsecas, y ni
  /// un tope ni un ancho fijo llegan a ellas; un margen si.
  final double textInset;

  /// Blanco al 75 %, como el `text-white/75` del aviso.
  static const _textColor = Color(0xBFFFFFFF);

  @override
  Widget build(BuildContext context) {
    return BrandPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ToneTag(tone: notice.tone, label: notice.tagLabel),
            const SizedBox(height: 14),
            Padding(
              padding: EdgeInsets.only(right: textInset),
              child: Text(notice.title, style: AppTypography.carouselTitle),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: EdgeInsets.only(right: textInset),
              child: Text(
                notice.text,
                style: AppTypography.carouselText.copyWith(color: _textColor),
              ),
            ),
            // El boton queda abajo: asi todos los avisos alinean su boton
            // aunque el texto sea mas corto. Sin boton, el aviso conserva la
            // altura comun y el espacio de los puntos.
            const SizedBox(height: AppSpacing.md),
            const Spacer(),
            if (notice case TodayNotice(
              :final actionLabel?,
              :final onAction?,
            ))
              Material(
                color: AppColors.surfaceWhite,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: InkWell(
                  onTap: onAction,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              actionLabel,
                              style: AppTypography.carouselAction.copyWith(
                                color: AppColors.brand900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const AppIcon(
                            LucideIcons.chevronRight,
                            size: 18,
                            color: AppColors.brand900,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Pildora del estatus: solida, del color del [tone], con el icono en un
/// circulo. Un borde de luz arriba y una sombra la despegan del azul.
class _ToneTag extends StatelessWidget {
  const _ToneTag({required this.tone, required this.label});

  final TodayNoticeTone tone;
  final String label;

  static const _highlight = Color(0x59FFFFFF);
  static const _shadow = Color(0x8C000000);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);
    return Container(
      key: const Key('today_notice_tag'),
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
      decoration: BoxDecoration(
        color: tone.pill,
        borderRadius: radius,
        border: const Border(top: BorderSide(color: _highlight)),
        boxShadow: const [
          BoxShadow(
            color: _shadow,
            offset: Offset(0, 6),
            blurRadius: 16,
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: tone.pillCircle,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppIcon(
                tone.icon,
                size: 12,
                strokeWidth: 2.5,
                color: tone.pillText,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: AppTypography.carouselTag.copyWith(color: tone.pillText),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.index,
    required this.isActive,
    required this.onTap,
    super.key,
  });

  final int index;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isActive,
      label: 'Aviso ${index + 1}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: SizedBox(
            height: 20,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: isActive ? 40 : 24,
                height: 4,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.yellow : const Color(0x4DFFFFFF),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
