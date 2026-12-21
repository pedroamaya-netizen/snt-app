import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_timeline.dart';

void main() {
  group('tiempos del diseno', () {
    test('juntas: salen cada 220 ms, se leen y vuelven cada 200 ms', () {
      final timeline = WelcomeTimeline(pieces: 2, chips: 2, reduced: false);

      expect(timeline.out, [1000, 1220]);
      // 1000 + 220 + 2300, y la segunda 200 ms despues.
      expect(timeline.back, [3520, 3720]);
      expect(timeline.chipsAt, 4720);
    });

    test('en cascada: cada 1,5 s, y vuelve a los 1,3 s de salir', () {
      final timeline = WelcomeTimeline(
        pieces: 4,
        chips: 2,
        reduced: false,
        cascade: true,
      );

      expect(timeline.out, [1000, 2500, 4000, 5500]);
      expect(timeline.back, [2300, 3800, 5300, 6800]);
      expect(timeline.chipsAt, 7800);
    });

    test('la clave que se escribe se queda 800 ms mas al frente', () {
      final timeline = WelcomeTimeline(
        pieces: 1,
        chips: 1,
        reduced: false,
        extraMs: 800,
      );

      expect(timeline.back, [4100]);
      expect(timeline.chipsAt, 5100);
    });

    test('con «reducir movimiento» es mas corta y sin tiempo de mas', () {
      final timeline = WelcomeTimeline(
        pieces: 1,
        chips: 1,
        reduced: true,
        extraMs: 800,
      );

      expect(timeline.out, [150]);
      expect(timeline.back, [2450]);
      expect(timeline.chipsAt, 2870);
    });

    test('el total alcanza para que entre la ultima ficha', () {
      final timeline = WelcomeTimeline(pieces: 1, chips: 2, reduced: false);

      expect(
        timeline.total.inMilliseconds,
        greaterThanOrEqualTo(timeline.chipsAt + 220 + 700),
      );
    });
  });

  group('una pieza en el tiempo', () {
    final timeline = WelcomeTimeline(pieces: 1, chips: 0, reduced: false);

    test('antes de salir, oculta y sin hueco', () {
      final frame = timeline.piece(0, 999);

      expect(frame.state, WelcomePieceState.hidden);
      expect(frame.opacity, 0);
      expect(frame.hole, 0);
    });

    test('sale al frente en 800 ms y deja su hueco', () {
      expect(timeline.piece(0, 1400).travel, inExclusiveRange(0, 1));
      final front = timeline.piece(0, 1800);

      expect(front.state, WelcomePieceState.front);
      expect(front.travel, 1);
      expect(front.hole, 1);
    });

    test('vuelve en 900 ms, recortandose contra el borde', () {
      final returning = timeline.piece(0, 3300 + 450);

      expect(returning.state, WelcomePieceState.returning);
      expect(returning.travel, inExclusiveRange(0, 1));
      expect(returning.clip, inExclusiveRange(0, 1));
    });

    test('se pega con rebote y destello, y el hueco se apaga', () {
      final landed = timeline.piece(0, 4200);
      expect(landed.state, WelcomePieceState.landed);
      expect(landed.landingScale, closeTo(1.02, 0.001));
      expect(landed.flash, 1);

      final settled = timeline.piece(0, 4200 + 600);
      expect(settled.landingScale, 1);
      expect(settled.flash, 0);
      expect(settled.hole, 0);
      expect(timeline.landings, [4200]);
    });
  });

  group('con «reducir movimiento»', () {
    final timeline = WelcomeTimeline(pieces: 1, chips: 1, reduced: true);

    test('aparece al frente sin viaje y se apaga ahi', () {
      final appearing = timeline.piece(0, 250);
      expect(appearing.travel, 1);
      expect(appearing.opacity, inExclusiveRange(0, 1));

      final fading = timeline.piece(0, timeline.back.first + 100);
      expect(fading.state, WelcomePieceState.fading);
      expect(fading.travel, 1);
    });

    test('reaparece en su lugar sin rebote ni destello', () {
      final landed = timeline.piece(0, timeline.back.first + 300);

      expect(landed.state, WelcomePieceState.landed);
      expect(landed.travel, 0);
      expect(landed.landingScale, 1);
      expect(landed.flash, 0);
    });

    test('las fichas solo se funden, no suben', () {
      final (_, rise) = timeline.chip(0, timeline.chipsAt.toDouble());

      expect(rise, 0);
    });
  });

  group('fichas', () {
    final timeline = WelcomeTimeline(pieces: 1, chips: 2, reduced: false);

    test('entran una tras otra, subiendo 12 px', () {
      final at = timeline.chipsAt.toDouble();

      expect(timeline.chip(0, at - 1).$1, 0);
      expect(timeline.chip(0, at).$2, 12);
      expect(
        timeline.chip(1, at + 100).$1,
        0,
        reason: 'la segunda, 220 ms despues',
      );
      final (opacity, rise) = timeline.chip(0, at + 700);
      expect(opacity, 1);
      expect(rise, 0);
    });
  });

  test('la clave: el primer punto a los 485 ms y uno cada 105', () {
    expect(WelcomeTimeline.typed(484, 11), 0);
    expect(WelcomeTimeline.typed(485, 11), 1);
    expect(WelcomeTimeline.typed(590, 11), 2);
    expect(WelcomeTimeline.typed(5000, 11), 11);
  });
}
