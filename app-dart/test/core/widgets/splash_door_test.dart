import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/splash_door.dart';

const _door = Key('splash_door');
const _content = Key('content');

double _appliedScale(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find
        .ancestor(of: find.byKey(_content), matching: find.byType(Transform))
        .first,
  );
  return transform.transform.getMaxScaleOnAxis();
}

/// Corre la puerta hasta el final. El primer cuadro solo arranca el reloj.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(SplashDoorTimeline.total + const Duration(milliseconds: 1));
  await tester.pump();
}

void main() {
  group('SplashDoorTimeline', () {
    test('dura 2 segundos mas la pausa', () {
      expect(SplashDoorTimeline.pause + SplashDoorTimeline.duration, 2.6);
      expect(
        SplashDoorTimeline.total.inMilliseconds,
        ((SplashDoorTimeline.pause + SplashDoorTimeline.duration) * 1000)
            .round(),
      );
    });

    test('la cubierta se encoge a 0,9 y se abre hasta 34 veces', () {
      expect(SplashDoorTimeline.coverScale(0), 1);
      expect(SplashDoorTimeline.coverScale(SplashDoorTimeline.opensAt), 0.9);
      expect(SplashDoorTimeline.coverScale(2), 34);
    });

    test('el logo se va antes de terminar', () {
      expect(SplashDoorTimeline.isotypeOpacity(1), 1);
      expect(SplashDoorTimeline.isotypeOpacity(1.47), 0);
      expect(SplashDoorTimeline.wordOpacity(1), 1);
      expect(SplashDoorTimeline.wordOpacity(1.3), 0);
    });

    test('las letras suben en orden y las estrellas pasan de largo', () {
      expect(SplashDoorTimeline.letterOffset(0.34, 0), 52);
      expect(
        SplashDoorTimeline.letterOffset(0.5, 0),
        lessThan(SplashDoorTimeline.letterOffset(0.5, 5)),
      );
      expect(SplashDoorTimeline.letterOffset(2, 5), 0);
      final scales = [
        for (var t = 0.66; t < 1.06; t += 0.01)
          SplashDoorTimeline.starScale(t, 0),
      ];
      expect(scales.reduce((a, b) => a > b ? a : b), greaterThan(1));
      expect(SplashDoorTimeline.starScale(2, 7), 1);
    });

    test('el destino se asienta de 1,08 a 1', () {
      expect(
        SplashDoorTimeline.destinationScale(SplashDoorTimeline.opensAt),
        1.08,
      );
      expect(SplashDoorTimeline.destinationScale(2), 1);
    });
  });

  group('SplashDoor', () {
    Widget app({bool reduced = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: const SplashDoor(child: SizedBox.expand(key: _content)),
      ),
    );

    testWidgets('cubre el contenido y se quita al terminar', (tester) async {
      await tester.pumpWidget(app());
      expect(find.byKey(_door), findsOneWidget);
      expect(find.byKey(_content), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);
      expect(_appliedScale(tester), 1.08);

      await _finish(tester);
      expect(find.byKey(_door), findsNothing);
      expect(_appliedScale(tester), 1);
    });

    testWidgets('pinta sin errores cada tramo', (tester) async {
      await tester.pumpWidget(app());
      for (var i = 0; i < 28; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('no vuelve a montar el contenido al terminar', (tester) async {
      await tester.pumpWidget(app());
      final before = tester.element(find.byKey(_content));

      await _finish(tester);

      expect(tester.element(find.byKey(_content)), same(before));
    });

    testWidgets('no deja tocar lo de abajo mientras cubre', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: SplashDoor(
            child: GestureDetector(
              key: _content,
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      await tester.tapAt(const Offset(100, 100));
      expect(taps, 0);

      await _finish(tester);
      await tester.tapAt(const Offset(100, 100));
      expect(taps, 1);
    });

    testWidgets('con movimiento reducido no aparece', (tester) async {
      await tester.pumpWidget(app(reduced: true));

      expect(find.byKey(_door), findsNothing);
      expect(_appliedScale(tester), 1);
    });
  });
}
