import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// En que va una pieza de la pantalla: el `Estado` de `BienvenidaV5.tsx`.
enum WelcomePieceState {
  /// En su lugar, oculta: se ve la captura de abajo.
  hidden,

  /// Al frente, legible.
  front,

  /// Volviendo a la pantalla.
  returning,

  /// Pegada en su lugar.
  landed,

  /// Apagandose al frente (solo con «reducir movimiento»).
  fading,
}

/// Como se ve una pieza en un instante. Todo lo que cambia con el tiempo,
/// ya calculado: el widget solo pinta.
@immutable
class WelcomePieceFrame {
  /// Crea el cuadro.
  const WelcomePieceFrame({
    required this.state,
    required this.travel,
    required this.opacity,
    required this.hole,
    required this.shadow,
    required this.clip,
    this.landingScale = 1,
    this.flash = 0,
    this.sinceFront = 0,
  });

  /// Estado de la secuencia.
  final WelcomePieceState state;

  /// 0 en su lugar, 1 al frente.
  final double travel;

  /// Opacidad de la pieza.
  final double opacity;

  /// Opacidad del hueco que deja en la pantalla.
  final double hole;

  /// Cuanto de su sombra lleva (0 a 1).
  final double shadow;

  /// Cuanto del recorte contra el borde de la pantalla lleva (0 a 1): una
  /// pieza que sigue debajo del borde sale entera y, al volver, se recorta.
  final double clip;

  /// El microrrebote al pegarse (1,02 a 1).
  final double landingScale;

  /// El destello al pegarse (1 a 0).
  final double flash;

  /// Milisegundos desde que salio al frente: la clave que se escribe.
  final double sinceFront;
}

/// Linea de tiempo de las piezas y fichas de una lamina: la funcion
/// `tiempos` del diseno, en milisegundos desde que la lamina se activa.
///
/// **Juntas:** las piezas salen cada 220 ms, se leen 1,6 s y vuelven cada
/// 200 ms (900 ms de viaje). **En cascada** (laminas 2, 4 y 5): cada pieza
/// sale, se lee y vuelve, y la siguiente sale cuando la anterior ya va de
/// regreso. Despues entran las fichas, cada 220 ms.
@immutable
class WelcomeTimeline {
  /// Calcula la linea de tiempo de [pieces] piezas.
  factory WelcomeTimeline({
    required int pieces,
    required int chips,
    required bool reduced,
    bool cascade = false,
    int extraMs = 0,
  }) {
    final arrive = reduced ? 150 : 1000;
    final out = <int>[];
    final back = <int>[];
    for (var k = 0; k < pieces; k++) {
      if (cascade) {
        out.add(arrive + k * (reduced ? 900 : 1500));
        back.add(out[k] + (reduced ? 700 : 1300));
      } else {
        out.add(arrive + k * 220);
        back.add(
          arrive +
              (pieces - 1) * 220 +
              2300 +
              (reduced ? 0 : extraMs) +
              k * 200,
        );
      }
    }
    final chipsAt = pieces == 0 ? arrive : back.last + (reduced ? 420 : 1000);
    return WelcomeTimeline._(out, back, chipsAt, chips, reduced: reduced);
  }

  const WelcomeTimeline._(
    this.out,
    this.back,
    this.chipsAt,
    this.chips, {
    required this.reduced,
  });

  /// Cuando sale al frente cada pieza.
  final List<int> out;

  /// Cuando empieza a volver cada pieza.
  final List<int> back;

  /// Cuando entra la primera ficha.
  final int chipsAt;

  /// Cuantas fichas hay.
  final int chips;

  /// Con «reducir movimiento»: sin viajes, solo fundidos.
  final bool reduced;

  /// Viaje al frente.
  static const toFront = 800.0;

  /// Viaje de vuelta.
  static const toScreen = 900.0;

  /// Fundido con «reducir movimiento».
  static const fade = 200.0;

  /// Lo que tarda en apagarse el hueco cuando la pieza se pega.
  static const holeFade = 250.0;

  /// Lo que tarda en apagarse la sombra cuando la pieza se pega.
  static const shadowFade = 500.0;

  /// Microrrebote al pegarse.
  static const landing = 320.0;

  /// Destello al pegarse.
  static const flashFade = 400.0;

  /// Entre una ficha y la siguiente.
  static const chipGap = 220.0;

  /// Lo que tarda una ficha en llegar.
  static const chipTravel = 700.0;

  /// Lo que tarda una ficha en aparecer.
  static const chipFade = 450.0;

  /// Lo que sube una ficha al entrar.
  static const chipRise = 12.0;

  /// Salida al frente: `cubic-bezier(0.22, 1, 0.36, 1)`.
  static const outCurve = Cubic(0.22, 1, 0.36, 1);

  /// Vuelta y rebote: `cubic-bezier(0.2, 0.8, 0.2, 1)`.
  static const backCurve = Cubic(0.2, 0.8, 0.2, 1);

  /// Hasta donde hay algo que animar. Despues solo flotan las fichas.
  Duration get total {
    var end = chipsAt + (chips - 1).clamp(0, chips) * chipGap + chipTravel;
    if (back.isNotEmpty) {
      end = [end, back.last + toScreen + shadowFade].reduce(
        (a, b) => a > b ? a : b,
      );
    }
    return Duration(milliseconds: end.ceil());
  }

  /// Cuando se pega cada pieza: ahi va la vibracion corta.
  List<double> get landings => [
    for (final start in back) start + (reduced ? fade + 20 : toScreen),
  ];

  static double _part(double elapsed, double length) =>
      length <= 0 ? 1 : (elapsed / length).clamp(0, 1);

  /// Como se ve la pieza [k] a los [ms] milisegundos.
  WelcomePieceFrame piece(int k, double ms) {
    final out = this.out[k].toDouble();
    final back = this.back[k].toDouble();
    if (ms < out) {
      return const WelcomePieceFrame(
        state: WelcomePieceState.hidden,
        travel: 0,
        opacity: 0,
        hole: 0,
        shadow: 0,
        clip: 0,
      );
    }
    if (reduced) return _reducedPiece(ms, out, back);
    if (ms < back) {
      return WelcomePieceFrame(
        state: WelcomePieceState.front,
        travel: outCurve.transform(_part(ms - out, toFront)),
        opacity: 1,
        hole: 1,
        shadow: _part(ms - out, shadowFade),
        clip: 0,
        sinceFront: ms - out,
      );
    }
    if (ms < back + toScreen) {
      final p = backCurve.transform(_part(ms - back, toScreen));
      return WelcomePieceFrame(
        state: WelcomePieceState.returning,
        travel: 1 - p,
        opacity: 1,
        hole: 1,
        shadow: 1,
        clip: p,
        sinceFront: ms - out,
      );
    }
    final since = ms - back - toScreen;
    return WelcomePieceFrame(
      state: WelcomePieceState.landed,
      travel: 0,
      opacity: 1,
      hole: 1 - Curves.easeOut.transform(_part(since, holeFade)),
      shadow: 1 - _part(since, shadowFade),
      clip: 1,
      landingScale: 1.02 - 0.02 * backCurve.transform(_part(since, landing)),
      flash: 1 - Curves.easeOut.transform(_part(since, flashFade)),
      sinceFront: ms - out,
    );
  }

  /// Con «reducir movimiento»: aparece al frente, se apaga ahi y reaparece
  /// en su lugar, sin viaje, sin rebote ni destello.
  WelcomePieceFrame _reducedPiece(double ms, double out, double back) {
    if (ms < back) {
      return WelcomePieceFrame(
        state: WelcomePieceState.front,
        travel: 1,
        opacity: Curves.easeOut.transform(_part(ms - out, fade)),
        hole: 1,
        shadow: 1,
        clip: 0,
        sinceFront: ms - out,
      );
    }
    if (ms < back + fade + 20) {
      return WelcomePieceFrame(
        state: WelcomePieceState.fading,
        travel: 1,
        opacity: 1 - Curves.easeOut.transform(_part(ms - back, fade)),
        hole: 1,
        shadow: 1,
        clip: 0,
        sinceFront: ms - out,
      );
    }
    final since = ms - back - fade - 20;
    return WelcomePieceFrame(
      state: WelcomePieceState.landed,
      travel: 0,
      opacity: 1,
      hole: 1 - Curves.easeOut.transform(_part(since, holeFade)),
      shadow: 0,
      clip: 1,
      sinceFront: ms - out,
    );
  }

  /// Opacidad y subida pendiente de la ficha [k] a los [ms] milisegundos.
  (double opacity, double rise) chip(int k, double ms) {
    final since = ms - (chipsAt + k * chipGap);
    if (since < 0) return (0, reduced ? 0 : chipRise);
    if (reduced) return (Curves.easeOut.transform(_part(since, fade)), 0);
    return (
      Curves.easeOut.transform(_part(since, chipFade)),
      chipRise * (1 - outCurve.transform(_part(since, chipTravel))),
    );
  }

  /// Cuantos puntos de la clave van escritos a los [sinceFront] milisegundos
  /// de salir la pieza: el primero a los 380 ms y despues uno cada 105 ms.
  static int typed(double sinceFront, int total) {
    if (sinceFront < 380 + 105) return 0;
    return ((sinceFront - 380) ~/ 105).clamp(0, total);
  }
}
