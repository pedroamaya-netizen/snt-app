import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_devices.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_pieces.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_stage.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_timeline.dart';

/// Capturas de la app y del portal que van dentro de los objetos. Son las del
/// paquete del disenador (`public/bienvenida/`), tomadas a 600 px de ancho.
abstract final class WelcomeImages {
  static const _dir = 'assets/welcome';

  /// El login: lamina 1.
  static const login = '$_dir/app-login.webp';

  /// «Activa tu cuenta», con la cedula: lamina 2.
  static const activate = '$_dir/app-activar.webp';

  /// La clave nueva ya escrita: lamina 3.
  static const password = '$_dir/app-ingreso-lleno.webp';

  /// Usuarios autorizados de la empresa: lamina 4.
  static const people = '$_dir/app-personas.webp';

  /// El Inicio: lamina 5.
  static const home = '$_dir/app-inicio-2.webp';

  /// El portal web en la laptop: lamina 3.
  static const portal = '$_dir/portal-ingreso.webp';
}

/// Caja de una escena: el telefono en perspectiva y lo que flota alrededor.
/// En pantallas bajas se escala entera (`EscenaEscalada` del diseno).
const welcomeSceneSize = Size(360, 520);

/// Escena de la lamina [index]: lo que va arriba del texto.
class WelcomeScene extends StatelessWidget {
  /// Crea la escena.
  const WelcomeScene({
    required this.index,
    required this.active,
    required this.page,
    super.key,
  });

  /// Lamina, de 0 a 4.
  final int index;

  /// Si es la lamina que se ve y ya se monto: los objetos suben.
  final bool active;

  /// Progreso continuo del carrusel.
  final ValueListenable<double> page;

  /// Lo que flota en cada lamina: las cajas son recortes medidos sobre las
  /// capturas (px de 390), con las medidas de `BienvenidaV5.tsx` del 16/11.
  static final scenes = <int, WelcomePhoneSetup>{
    0: const WelcomePhoneSetup(
      image: WelcomeImages.login,
      tilt: WelcomeTilt.right,
      lightStatusBar: true,
      pieces: [
        WelcomePiece(
          crop: Rect.fromLTWH(22.5, 284.5, 345, 61),
          front: Offset(98, 150),
          radius: 16,
        ),
      ],
      chips: [
        WelcomeChip(
          front: Offset(-19, 96),
          icon: LucideIcons.userPlus,
          top: 'Primer paso',
          bottom: 'Activa tu cuenta',
        ),
        WelcomeChip(
          front: Offset(137, 214),
          icon: LucideIcons.clock,
          top: 'Toma',
          bottom: 'Pocos minutos',
        ),
      ],
    ),
    // «Activa tu cuenta»: el titulo y las tres filas salen y vuelven una
    // tras otra. La captura lleva el margen de la barra de estado (44 px):
    // el titulo queda debajo de la camara, no encima.
    1: const WelcomePhoneSetup(
      image: WelcomeImages.activate,
      tilt: WelcomeTilt.left,
      cascade: true,
      pieces: [
        WelcomePiece(
          crop: Rect.fromLTWH(20, 184, 350, 100),
          front: Offset(98, 150),
          radius: 16,
        ),
        WelcomePiece(
          crop: Rect.fromLTWH(24, 299, 342, 70),
          front: Offset(98, 160),
          radius: 18,
        ),
        WelcomePiece(
          crop: Rect.fromLTWH(24, 369, 342, 70),
          front: Offset(98, 170),
          radius: 18,
        ),
        WelcomePiece(
          crop: Rect.fromLTWH(24, 439, 342, 87),
          front: Offset(98, 180),
          radius: 18,
        ),
      ],
      chips: [
        WelcomeChip(
          front: Offset(58, 132),
          icon: LucideIcons.user,
          top: 'Escribe tu cédula',
          bottom: 'Un solo dato',
        ),
        WelcomeChip(
          front: Offset(196, 300),
          icon: LucideIcons.scanFace,
          tone: WelcomeChipTone.green,
          top: 'Confirmas que eres tú',
          bottom: 'Con tu rostro',
        ),
      ],
    ),
    // El telefono de la lamina 3, junto a la laptop: sale el campo de la
    // contrasena y la clave se escribe.
    2: const WelcomePhoneSetup(
      image: WelcomeImages.password,
      tilt: WelcomeTilt(10, -22, 4),
      lightStatusBar: true,
      view: 0.6,
      extraMs: 800,
      pieces: [
        WelcomePiece(
          crop: Rect.fromLTWH(36, 556, 318, 82),
          front: Offset(-70, 250),
          scale: 1.05,
          typing: WelcomeTyping(
            field: Rect.fromLTWH(40, 591, 310, 43),
            dots: Offset(83.5, 613.7),
            cover: Rect.fromLTWH(74, 598, 232, 30),
            count: 11,
          ),
        ),
      ],
      chips: [
        WelcomeChip(
          front: Offset(-150, 330),
          icon: LucideIcons.keyRound,
          top: 'Clave',
          bottom: 'App y web',
        ),
      ],
    ),
    // Primero «Invitar usuario» y despues la fila de Mariana con su rol.
    3: const WelcomePhoneSetup(
      image: WelcomeImages.people,
      tilt: WelcomeTilt.right,
      cascade: true,
      pieces: [
        WelcomePiece(
          crop: Rect.fromLTWH(23, 249, 343, 49),
          front: Offset(98, 170),
          radius: 12,
        ),
        WelcomePiece(
          crop: Rect.fromLTWH(25, 494, 340, 70),
          front: Offset(98, 230),
        ),
      ],
      chips: [
        WelcomeChip(
          front: Offset(-5, 110),
          icon: LucideIcons.users,
          top: 'Cada persona',
          bottom: 'Su propio usuario',
        ),
        WelcomeChip(
          front: Offset(137, 250),
          icon: LucideIcons.shieldCheck,
          tone: WelcomeChipTone.green,
          top: 'Rol',
          bottom: 'Autorizada',
        ),
      ],
    ),
    // El aviso verde de acceso aprobado y el acceso rapido «Mi RIF».
    4: const WelcomePhoneSetup(
      image: WelcomeImages.home,
      tilt: WelcomeTilt.left,
      cascade: true,
      pieces: [
        WelcomePiece(
          crop: Rect.fromLTWH(20, 219, 338, 285),
          front: Offset(98, 190),
          radius: 20,
          scale: 0.66,
        ),
        WelcomePiece(
          crop: Rect.fromLTWH(20, 559, 169, 148),
          front: Offset(98, 220),
          radius: 18,
          scale: 0.9,
        ),
      ],
      chips: [
        WelcomeChip(
          front: Offset(74, 96),
          icon: LucideIcons.qrCode,
          top: 'Mi RIF',
          bottom: 'Comprobante digital',
        ),
        WelcomeChip(
          front: Offset(218, 250),
          icon: LucideIcons.badgeCheck,
          tone: WelcomeChipTone.green,
          top: 'Tu empresa',
          bottom: 'Acceso aprobado',
        ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: welcomeSceneSize,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: index == 2 ? _passwordScene() : _phoneScene(),
    ),
  );

  /// Laminas 1, 2, 4 y 5: un telefono al centro con su sombra.
  List<Widget> _phoneScene() => [
    Positioned(
      bottom: -4,
      left: 0,
      right: 0,
      child: Center(child: WelcomeFloor(active: active)),
    ),
    WelcomePhoneScene(
      setup: scenes[index]!,
      page: page,
      index: index,
      active: active,
    ),
  ];

  /// Lamina 3: el portal en la laptop y la app en un telefono mas chico, que
  /// llega un poco despues.
  List<Widget> _passwordScene() => [
    Positioned(
      bottom: 150,
      left: 0,
      right: 0,
      child: Center(
        child: WelcomeFloor(active: active, width: 340, opacity: 0.22),
      ),
    ),
    Positioned(
      left: welcomeSceneSize.width / 2 - 187,
      top: 70,
      child: WelcomeStage(
        page: page,
        index: index,
        active: active,
        tilt: const WelcomeTilt(6, -14, 0),
        size: WelcomeLaptopGeometry.size,
        builder: (context, layer) =>
            layer.atDepth(0, const WelcomeLaptop(image: WelcomeImages.portal)),
      ),
    ),
    Positioned(
      right: -6,
      top: 176,
      child: Transform.scale(
        scale: 0.6,
        alignment: Alignment.topRight,
        child: WelcomePhoneScene(
          setup: scenes[index]!,
          page: page,
          index: index,
          active: active,
          delay: const Duration(milliseconds: 250),
        ),
      ),
    ),
  ];
}

/// Un telefono de la bienvenida con lo que sale de el.
@immutable
class WelcomePhoneSetup {
  /// Crea el armado.
  const WelcomePhoneSetup({
    required this.image,
    required this.tilt,
    required this.pieces,
    required this.chips,
    this.lightStatusBar = false,
    this.cascade = false,
    this.view = 1.18,
    this.extraMs = 0,
  });

  /// Captura de la app.
  final String image;

  /// Giro del telefono.
  final WelcomeTilt tilt;

  /// Piezas que salen al frente.
  final List<WelcomePiece> pieces;

  /// Fichas que flotan alrededor.
  final List<WelcomeChip> chips;

  /// Barra de estado en blanco.
  final bool lightStatusBar;

  /// Las piezas salen una tras otra.
  final bool cascade;

  /// Escala con la que se ve el telefono: las piezas y fichas la
  /// compensan para leerse a su tamano.
  final double view;

  /// Tiempo de mas al frente (la clave que se escribe).
  final int extraMs;
}

/// Telefono en perspectiva con sus piezas y fichas (`TelefonoConFichas`).
///
/// La secuencia es una sola animacion de la lamina, en milisegundos, y cada
/// pieza y ficha se calcula de ese reloj con [WelcomeTimeline]: cambiar de
/// lamina a mitad la corta limpia (se vuelve a cero) y al volver se repite.
/// Lo que flota despues va con otro reloj, sin fin.
class WelcomePhoneScene extends StatefulWidget {
  /// Crea la escena.
  const WelcomePhoneScene({
    required this.setup,
    required this.page,
    required this.index,
    required this.active,
    super.key,
    this.delay = Duration.zero,
  });

  /// El armado.
  final WelcomePhoneSetup setup;

  /// Progreso continuo del carrusel.
  final ValueListenable<double> page;

  /// Lamina.
  final int index;

  /// Si es la lamina que se ve.
  final bool active;

  /// Espera antes de que el telefono suba.
  final Duration delay;

  /// Las fichas flotan sin fin, y eso no deja terminar a `pumpAndSettle`.
  /// Mismo recurso que `FeaturedCard.debugFreeze`.
  @visibleForTesting
  static bool debugFreeze = false;

  @override
  State<WelcomePhoneScene> createState() => _WelcomePhoneSceneState();
}

class _WelcomePhoneSceneState extends State<WelcomePhoneScene>
    with TickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this)
    ..addListener(_onTick);
  late final Ticker _floatTicker = createTicker(
    (elapsed) => _float.value = elapsed.inMicroseconds / 1e6,
  );
  final _float = ValueNotifier<double>(0);
  late WelcomeTimeline _timeline;
  bool _reduced = false;
  bool _initialized = false;
  double _lastMs = 0;

  WelcomePhoneSetup get _setup => widget.setup;

  double get _ms => _clock.value * _timeline.total.inMilliseconds;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    _timeline = WelcomeTimeline(
      pieces: _setup.pieces.length,
      chips: _setup.chips.length,
      reduced: _reduced,
      cascade: _setup.cascade,
      extraMs: _setup.extraMs,
    );
    _clock.duration = _timeline.total;
    if (!_initialized) {
      _initialized = true;
      _sync();
    }
  }

  @override
  void didUpdateWidget(WelcomePhoneScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    _lastMs = 0;
    if (widget.active) {
      _clock.forward(from: 0);
      if (!WelcomePhoneScene.debugFreeze && !_reduced) {
        if (!_floatTicker.isActive) _floatTicker.start();
      }
    } else {
      // Sin transicion: todo vuelve a su lugar al instante.
      _clock.reset();
      _floatTicker.stop();
      _float.value = 0;
    }
  }

  /// La vibracion corta al pegarse cada pieza.
  void _onTick() {
    final ms = _ms;
    if (!_reduced) {
      for (final landing in _timeline.landings) {
        if (_lastMs < landing && ms >= landing) {
          unawaited(HapticFeedback.lightImpact());
        }
      }
    }
    _lastMs = ms;
  }

  @override
  void dispose() {
    _clock.dispose();
    _floatTicker.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WelcomeStage(
    page: widget.page,
    index: widget.index,
    active: widget.active,
    tilt: _setup.tilt,
    size: WelcomePhoneGeometry.size,
    // En la lamina 3 la escala (0,6) va por fuera de la perspectiva, como en
    // el diseno; en las demas, la de 1,18 va por dentro.
    scale: _setup.view > 1 ? _setup.view : 1,
    delay: widget.delay,
    builder: (context, layer) => AnimatedBuilder(
      animation: Listenable.merge([_clock, _float]),
      builder: (context, _) {
        final ms = _ms;
        final frames = [
          for (var k = 0; k < _setup.pieces.length; k++) _timeline.piece(k, ms),
        ];
        return WelcomePhone(
          layer: layer,
          image: _setup.image,
          lightStatusBar: _setup.lightStatusBar,
          screenOverlay: WelcomeHoles(pieces: _setup.pieces, frames: frames),
          above: [
            for (var k = 0; k < _setup.pieces.length; k++)
              if (frames[k].opacity > 0) _piece(layer, k, frames[k]),
            for (var k = 0; k < _setup.chips.length; k++) ?_chip(layer, k, ms),
          ],
        );
      },
    ),
  );

  Widget _piece(WelcomeLayerTransform layer, int k, WelcomePieceFrame frame) {
    final piece = _setup.pieces[k];
    final floating = frame.state == WelcomePieceState.front && !_reduced;
    return layer(
      welcomePieceMatrix(
        piece,
        tilt: _setup.tilt,
        view: _setup.view,
        travel: frame.travel,
        lift: floating ? welcomeFloat(frame.sinceFront / 1000) : 0,
        landingScale: frame.landingScale,
      ),
      welcomeCentered(
        WelcomePieceView(
          piece: piece,
          image: _setup.image,
          frame: frame,
          reduced: _reduced,
        ),
      ),
    );
  }

  Widget? _chip(WelcomeLayerTransform layer, int k, double ms) {
    final (opacity, rise) = _timeline.chip(k, ms);
    if (opacity <= 0) return null;
    final chip = _setup.chips[k];
    // Cada ficha flota desfasada 1,1 s de la anterior.
    final lift = _floatTicker.isActive
        ? welcomeFloat(_float.value + k * 1.1)
        : 0.0;
    return layer(
      welcomeChipMatrix(
        chip,
        tilt: _setup.tilt,
        view: _setup.view,
        rise: rise,
        lift: lift,
      ),
      welcomeCentered(
        Opacity(
          opacity: opacity,
          child: WelcomeChipView(chip: chip),
        ),
      ),
    );
  }
}
