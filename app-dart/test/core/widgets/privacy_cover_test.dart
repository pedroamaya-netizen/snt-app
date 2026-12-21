import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/privacy_cover.dart';

void main() {
  final cover = find.byKey(PrivacyCover.coverKey);

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    const MaterialApp(
      home: PrivacyCover(child: Text('saldo: 1.234,56')),
    ),
  );

  Future<void> goTo(WidgetTester tester, AppLifecycleState state) async {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }

  tearDown(() {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('en primer plano no tapa nada', (tester) async {
    await pumpApp(tester);

    expect(cover, findsNothing);
    expect(find.text('saldo: 1.234,56'), findsOneWidget);
  });

  testWidgets('al dejar de estar activa tapa la app, antes de que el sistema '
      'saque la miniatura de recientes', (tester) async {
    await pumpApp(tester);

    await goTo(tester, AppLifecycleState.inactive);

    expect(cover, findsOneWidget);
  });

  testWidgets('sigue tapada en segundo plano', (tester) async {
    await pumpApp(tester);

    await goTo(tester, AppLifecycleState.inactive);
    await goTo(tester, AppLifecycleState.hidden);
    await goTo(tester, AppLifecycleState.paused);

    expect(cover, findsOneWidget);
  });

  testWidgets('al volver se destapa', (tester) async {
    await pumpApp(tester);
    await goTo(tester, AppLifecycleState.inactive);
    await goTo(tester, AppLifecycleState.hidden);
    await goTo(tester, AppLifecycleState.paused);

    await goTo(tester, AppLifecycleState.hidden);
    await goTo(tester, AppLifecycleState.inactive);
    await goTo(tester, AppLifecycleState.resumed);

    expect(cover, findsNothing);
  });

  testWidgets('la cubierta no deja tocar lo que hay debajo', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PrivacyCover(
          child: Center(
            child: TextButton(
              onPressed: () => taps++,
              child: const Text('Firmar'),
            ),
          ),
        ),
      ),
    );
    await goTo(tester, AppLifecycleState.inactive);

    await tester.tap(find.text('Firmar'), warnIfMissed: false);

    expect(taps, 0);
  });
}
