import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/featured_card.dart';
import 'package:seniat/core/widgets/splash_door.dart';

void main() {
  tearDown(() => FeaturedCard.debugFreeze = true);

  Widget card({VoidCallback? onTap}) => FeaturedCard(
    semanticLabel: 'Activa tu cuenta',
    onTap: onTap,
    arrow: LucideIcons.arrowRight,
    leading: const SizedBox.square(dimension: 36),
    title: const Text('Activa tu cuenta'),
    subtitle: const Text('Con tu cédula, en pocos minutos'),
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: MaterialApp(
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );

  double opacityOf(WidgetTester tester) => tester
      .widget<Opacity>(
        find
            .ancestor(
              of: find.byKey(const Key('featured_card')),
              matching: find.byType(Opacity),
            )
            .first,
      )
      .opacity;

  testWidgets('entra subiendo y aparece despues de 350 ms', (tester) async {
    FeaturedCard.debugFreeze = false;
    await pump(tester, card());

    expect(opacityOf(tester), 0);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacityOf(tester), 1);

    // Sin fin: se desmonta para no dejar el ticker vivo.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('espera a que se abra el splash para entrar', (tester) async {
    FeaturedCard.debugFreeze = false;
    await tester.pumpWidget(
      MaterialApp(
        home: SplashDoor(
          child: Scaffold(body: Center(child: card())),
        ),
      ),
    );

    // Mientras la puerta tapa el login, la tarjeta no empezo a entrar.
    await tester.pump(const Duration(milliseconds: 1500));
    expect(opacityOf(tester), 0);

    await tester.pump(SplashDoorTimeline.total);
    await tester.pump(const Duration(milliseconds: 1100));
    expect(opacityOf(tester), 1);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('con el movimiento reducido queda quieta y visible', (
    tester,
  ) async {
    FeaturedCard.debugFreeze = false;
    await pump(tester, card(), disableAnimations: true);

    expect(opacityOf(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('se toca y el lector de pantalla tambien la activa', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pump(tester, card(onTap: () => taps++));

    await tester.tap(find.byKey(const Key('featured_card')));
    await tester.pumpAndSettle();
    expect(taps, 1);

    final data = tester
        .getSemantics(
          find.bySemanticsLabel('Activa tu cuenta'),
        )
        .getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    semantics.dispose();
  });
}
