import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('el fondo ocupa la pantalla completa', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onFinished: () {})),
    );

    expect(
      tester.getSize(find.byKey(const Key('splash_background'))),
      const Size(390, 844),
    );
  });

  testWidgets('avisa una sola vez, antes de que la puerta se abra', (
    tester,
  ) async {
    var finishes = 0;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onFinished: () => finishes++)),
    );

    await tester.pump(
      SplashScreen.displayDuration - const Duration(milliseconds: 1),
    );
    expect(finishes, 0);

    await tester.pump(const Duration(milliseconds: 1));
    expect(finishes, 1);

    await tester.pump(const Duration(seconds: 3));
    expect(finishes, 1);
  });

  testWidgets('con movimiento reducido avisa de una vez', (tester) async {
    var finishes = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: SplashScreen(onFinished: () => finishes++),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1));
    expect(finishes, 1);
  });
}
