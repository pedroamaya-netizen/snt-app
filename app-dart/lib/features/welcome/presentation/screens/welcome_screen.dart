import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/markup_text.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_scenes.dart';

/// Texto de una lamina. Lo que va entre `**` sale en negrita: los nombres de
/// botones y opciones, nunca entre comillas (regla del diseno).
@immutable
class WelcomeSlide {
  /// Crea la lamina.
  const WelcomeSlide({
    required this.eyebrow,
    required this.title,
    required this.body,
  });

  /// Antetitulo.
  final String eyebrow;

  /// Titulo. Un `\n` corta la linea.
  final String title;

  /// Bajada, con las negritas entre `**`.
  final String body;
}

/// Bienvenida v5 «En perspectiva»: cinco laminas con un telefono en
/// perspectiva y una captura real de la app en cada una.
///
/// Es el `BienvenidaPerspectiva` del diseno del 16/11
/// (`diseños/seniatapp-bienvenida-v5`). Cuando se muestra lo decide el
/// router, no ella: ver `docs/features/welcome.md`.
///
/// No navega: avisa con [onActivate] y [onHaveAccount], y con [onSeen] cuando
/// llega a la ultima lamina, que ya cuenta como vista aunque no toque nada.
class WelcomeScreen extends StatefulWidget {
  /// Crea la pantalla.
  const WelcomeScreen({
    required this.onActivate,
    required this.onHaveAccount,
    required this.onSeen,
    super.key,
    this.entranceDelay = defaultEntranceDelay,
  });

  /// «Activar ahora» (lamina 1) y «Activar mi cuenta» (lamina 5).
  final VoidCallback onActivate;

  /// «Ya tengo mi cuenta».
  final VoidCallback onHaveAccount;

  /// Se llama una vez, al llegar a la ultima lamina.
  final VoidCallback onSeen;

  /// Espera antes de que suba el primer telefono. Desde el splash es mas
  /// larga: el telefono sube cuando la puerta ya se abrio.
  final Duration entranceDelay;

  /// Espera al montarse, la del diseno.
  static const defaultEntranceDelay = Duration(milliseconds: 120);

  /// Las cinco laminas, con el texto del diseno.
  static const slides = [
    WelcomeSlide(
      eyebrow: 'Nuevo: SeniatApp',
      title: 'Lo primero: activa tu cuenta',
      body:
          'Al abrir la app, toca **Activa tu cuenta** y escribe tu cédula. '
          'Toma pocos minutos.',
    ),
    WelcomeSlide(
      eyebrow: 'Paso a paso',
      title: 'Tu cédula te lleva al paso que te toca',
      body:
          'Si ya tenías usuario en el portal, lo conservas. Si es tu primera '
          'vez, lo creas.',
    ),
    WelcomeSlide(
      eyebrow: 'Tu clave',
      title: 'Una sola clave para la app y el portal web',
      body:
          'Al activar tu cuenta creas tu clave nueva. Desde ese momento entras '
          'con ella en los dos.',
    ),
    WelcomeSlide(
      eyebrow: 'Si tienes empresa',
      title: 'Cada usuario tendrá un rol',
      body:
          'Ya no compartirás el usuario, ahora cada quien ingresa con el suyo '
          'y la empresa asigna un rol.',
    ),
    WelcomeSlide(
      eyebrow: 'Y después',
      title: 'SeniatApp\nLa llave de tu formalización',
      body: 'Tu RIF, pagos, cartelera fiscal y mucho más en tus manos.',
    ),
  ];

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  final _controller = PageController();

  /// Progreso continuo (0 a 4): lo mueve el dedo. Lo leen los objetos, el
  /// avance de arriba y los textos.
  final _page = ValueNotifier<double>(0);

  /// La espera antes de que suba el primer telefono, como una animacion y no
  /// un `Timer`: asi `pumpAndSettle` la ve.
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: widget.entranceDelay,
  );

  int _index = 0;
  bool _mounted = false;
  bool _seen = false;

  static final int _last = WelcomeScreen.slides.length - 1;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
    _entrance.addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _mounted = true);
    });
    _entrance.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _page.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _onScroll() {
    final page = _controller.page;
    if (page == null) return;
    _page.value = page;
    final index = page.round().clamp(0, _last);
    if (index == _index) return;
    setState(() => _index = index);
    unawaited(HapticFeedback.selectionClick());
    if (index == _last && !_seen) {
      _seen = true;
      widget.onSeen();
    }
  }

  void _next() {
    final target = math.min(_index + 1, _last);
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(target);
      return;
    }
    _controller.animateToPage(
      target,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final slide = WelcomeScreen.slides[_index];
    final last = _index == _last;
    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      // `explicitChildNodes`: sin eso los enlaces y el anuncio se funden en
      // el nodo de la etiqueta y el lector de pantalla no los puede tocar.
      body: Semantics(
        container: true,
        explicitChildNodes: true,
        label: 'Bienvenida a SeniatApp',
        child: Stack(
          children: [
            const Positioned.fill(child: _Backdrop()),
            Positioned.fill(
              child: PageView.builder(
                key: const Key('welcome_pages'),
                controller: _controller,
                physics: const PageScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                itemCount: WelcomeScreen.slides.length,
                itemBuilder: (context, i) => ExcludeSemantics(
                  excluding: i != _index,
                  child: _SlideView(
                    index: i,
                    slide: WelcomeScreen.slides[i],
                    active: _mounted && i == _index,
                    page: _page,
                    padding: padding,
                  ),
                ),
              ),
            ),
            Positioned(
              top: padding.top + _WelcomeLayout.progressTop,
              left: 0,
              right: 0,
              child: ExcludeSemantics(child: _Progress(page: _page)),
            ),
            Positioned(
              left: AppSpacing.xl,
              right: AppSpacing.xl,
              bottom: padding.bottom + _WelcomeLayout.actionsBottom,
              child: _Actions(
                first: _index == 0,
                last: last,
                onNext: _next,
                onActivate: widget.onActivate,
                onHaveAccount: widget.onHaveAccount,
              ),
            ),
            // Anuncia la lamina al cambiar, como el `aria-live` del diseno.
            // Posicionado: un hijo sin posicion le pasaria al Stack su
            // tamano. De 1x1 y no de cero, como el `sr-only` de la web:
            // Flutter descarta los nodos de semantica sin area.
            Positioned(
              left: 0,
              top: 0,
              child: Semantics(
                container: true,
                liveRegion: true,
                label:
                    '${_index + 1} de ${WelcomeScreen.slides.length}: '
                    '${slide.title.replaceAll('\n', ' ')}',
                child: const SizedBox.square(dimension: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Medidas del armado de la bienvenida, en px del diseno.
abstract final class _WelcomeLayout {
  /// Del borde seguro de arriba al avance.
  static const progressTop = 26.0;

  /// Del borde seguro de arriba a la escena.
  static const sceneTop = 50.0;

  /// Lo que se reserva abajo para los botones.
  static const actionsReserve = 128.0;

  /// Del borde seguro de abajo a los botones.
  static const actionsBottom = 18.0;

  /// Alto minimo de la escena aunque el texto sea enorme: por debajo de esto
  /// el texto pasa a deslizarse.
  static const minScene = 160.0;

  /// Ancho maximo del titulo.
  static const titleMaxWidth = 330.0;

  /// Ancho maximo de la bajada.
  static const bodyMaxWidth = 320.0;

  /// Margen lateral del texto (`px-7`).
  static const textHorizontal = 28.0;
}

/// Fondo de estudio: blanco con una luz azul muy suave detras de la escena.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.welcomeBackdropTop, AppColors.surfaceWhite],
        stops: [0, 0.62],
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.4),
          radius: 0.9,
          colors: [AppColors.welcomeGlow, Color(0x005C73E5)],
          stops: [0, 0.7],
        ),
      ),
    ),
  );
}

/// Una lamina: la escena arriba, escalada si no cabe, y el texto abajo.
class _SlideView extends StatelessWidget {
  const _SlideView({
    required this.index,
    required this.slide,
    required this.active,
    required this.page,
    required this.padding,
  });

  final int index;
  final WelcomeSlide slide;
  final bool active;
  final ValueListenable<double> page;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final top = padding.top + _WelcomeLayout.sceneTop;
        final bottom = padding.bottom + _WelcomeLayout.actionsReserve;
        final textMax = math.max(
          0,
          constraints.maxHeight - top - bottom - _WelcomeLayout.minScene,
        );
        return Column(
          children: [
            SizedBox(height: top),
            Expanded(
              child: Center(
                // La escena es dibujo (`aria-hidden` en el diseno): lo que
                // dice lo dice el texto de abajo.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ExcludeSemantics(
                    child: WelcomeScene(
                      index: index,
                      active: active,
                      page: page,
                    ),
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: textMax.toDouble()),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: _SlideText(index: index, slide: slide, page: page),
              ),
            ),
            SizedBox(height: bottom),
          ],
        );
      },
    ),
  );
}

/// Antetitulo, titulo y bajada. Siguen al dedo a distinta velocidad y se
/// apagan al alejarse de su lamina.
class _SlideText extends StatelessWidget {
  const _SlideText({
    required this.index,
    required this.slide,
    required this.page,
  });

  final int index;
  final WelcomeSlide slide;
  final ValueListenable<double> page;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    Widget drift(double factor, Widget child) => ValueListenableBuilder(
      valueListenable: page,
      builder: (context, value, child) {
        final distance = index - value;
        return Opacity(
          opacity: (1 - distance.abs() * 1.5).clamp(0, 1),
          child: Transform.translate(
            offset: Offset(distance * width * factor, 0),
            child: child,
          ),
        );
      },
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _WelcomeLayout.textHorizontal,
      ),
      child: Column(
        children: [
          drift(
            0.08,
            Text(
              slide.eyebrow,
              textAlign: TextAlign.center,
              style: AppTypography.welcomeEyebrow,
            ),
          ),
          const SizedBox(height: 6),
          drift(
            0.16,
            ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: _WelcomeLayout.titleMaxWidth,
              ),
              child: _BalancedText(
                TextSpan(text: slide.title, style: AppTypography.welcomeTitle),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          drift(
            0.26,
            ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: _WelcomeLayout.bodyMaxWidth,
              ),
              child: _BalancedText(
                TextSpan(
                  style: AppTypography.welcomeBody,
                  children: boldMarkupSpans(
                    slide.body,
                    strongStyle: AppTypography.welcomeBodyStrong,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Texto centrado con las lineas parejas, como `text-wrap: balance` del
/// diseno: dos lineas de largo parecido, no una larga y una palabra suelta
/// abajo. Flutter no lo trae.
///
/// Busca el ancho mas angosto que conserva la misma cantidad de lineas que el
/// ancho disponible: con eso las lineas quedan del mismo largo, que es lo que
/// hace el navegador.
class _BalancedText extends StatelessWidget {
  const _BalancedText(this.text);

  final TextSpan text;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final max = constraints.maxWidth;
        final painter = TextPainter(
          text: text,
          textAlign: TextAlign.center,
          textDirection: Directionality.of(context),
          textScaler: scaler,
        );
        int linesAt(double width) {
          painter.layout(maxWidth: width);
          return painter.computeLineMetrics().length;
        }

        var width = max;
        if (max.isFinite) {
          final lines = linesAt(max);
          if (lines > 1) {
            var low = max / 2;
            var high = max;
            // Diez pasos: el ancho queda a menos de medio pixel.
            for (var i = 0; i < 10; i++) {
              final mid = (low + high) / 2;
              if (linesAt(mid) > lines) {
                low = mid;
              } else {
                high = mid;
              }
            }
            width = high.ceilToDouble();
          }
        }
        painter.dispose();
        return SizedBox(
          width: max.isFinite ? max : null,
          child: Center(
            child: SizedBox(
              width: width.isFinite ? width : null,
              child: Text.rich(text, textAlign: TextAlign.center),
            ),
          ),
        );
      },
    );
  }
}

/// Avance de arriba: un segmento por lamina, que se estira y se enciende al
/// acercarse.
class _Progress extends StatelessWidget {
  const _Progress({required this.page});

  final ValueListenable<double> page;

  static const _height = 5.0;
  static const _gap = 6.0;
  static const _rest = 14.0;
  static const _stretch = 22.0;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: page,
    builder: (context, value, _) => Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < WelcomeScreen.slides.length; i++) ...[
          if (i > 0) const SizedBox(width: _gap),
          Builder(
            builder: (context) {
              final near = math.max(0, 1 - (value - i).abs());
              return Opacity(
                opacity: 0.22 + 0.78 * near,
                child: Container(
                  width: _rest + _stretch * near,
                  height: _height,
                  decoration: const ShapeDecoration(
                    color: AppColors.brand900,
                    shape: StadiumBorder(),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    ),
  );
}

/// Botones de abajo: «Siguiente» (o «Activar mi cuenta» en la ultima) y «Ya
/// tengo mi cuenta»; en la primera, ademas, «Activar ahora».
class _Actions extends StatelessWidget {
  const _Actions({
    required this.first,
    required this.last,
    required this.onNext,
    required this.onActivate,
    required this.onHaveAccount,
  });

  final bool first;
  final bool last;
  final VoidCallback onNext;
  final VoidCallback onActivate;
  final VoidCallback onHaveAccount;

  @override
  Widget build(BuildContext context) {
    final haveAccount = AppTextLink(
      key: const Key('welcome_have_account'),
      label: 'Ya tengo mi cuenta',
      onPressed: onHaveAccount,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (last)
          AppButton.primary(
            key: const Key('welcome_activate_account'),
            label: 'Activar mi cuenta',
            showArrow: true,
            onPressed: onActivate,
          )
        else
          AppButton.primary(
            key: const Key('welcome_next'),
            label: 'Siguiente',
            showArrow: true,
            onPressed: onNext,
          ),
        const SizedBox(height: AppSpacing.xs),
        if (first)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  AppTextLink(
                    key: const Key('welcome_activate_now'),
                    label: 'Activar ahora',
                    onPressed: onActivate,
                  ),
                  haveAccount,
                ],
              ),
            ),
          )
        else
          haveAccount,
      ],
    );
  }
}
