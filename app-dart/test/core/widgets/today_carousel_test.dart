import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/brand_panel.dart';
import 'package:seniat/core/widgets/today_carousel.dart';

void main() {
  List<TodayNotice> notices(int count, {VoidCallback? onAction}) => [
    for (var i = 0; i < count; i++)
      TodayNotice(
        tone: TodayNoticeTone.values[i % TodayNoticeTone.values.length],
        title: 'Aviso $i',
        // Largos distintos: la altura comun sale del mas alto.
        text: 'Texto del aviso. ' * (i + 1),
        actionLabel: 'Ver $i',
        onAction: onAction ?? () {},
      ),
  ];

  Future<void> pump(
    WidgetTester tester, {
    int count = 3,
    bool disableAnimations = false,
    double textScale = 1,
    VoidCallback? onAction,
  }) {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(390, 844),
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: SingleChildScrollView(
              child: TodayCarousel(
                label: 'De interés',
                notices: notices(count, onAction: onAction),
              ),
            ),
          ),
        ),
      ),
    );
  }

  double dotWidth(WidgetTester tester, int index) => tester
      .getSize(
        find.descendant(
          of: find.byKey(Key('today_carousel_dot_$index')),
          matching: find.byType(AnimatedContainer),
        ),
      )
      .width;

  double offset(WidgetTester tester) => tester
      .widget<SingleChildScrollView>(
        find.byKey(const Key('today_carousel_track')),
      )
      .controller!
      .offset;

  testWidgets('gira al aviso siguiente cada 5,2 s', (tester) async {
    await pump(tester);
    expect(dotWidth(tester, 0), 40);

    await tester.pump(const Duration(milliseconds: 5200));
    await tester.pumpAndSettle();

    expect(dotWidth(tester, 1), 40);
    expect(dotWidth(tester, 0), 24);
  });

  testWidgets('despues del ultimo vuelve al primero', (tester) async {
    await pump(tester, count: 2);
    await tester.pump(const Duration(milliseconds: 5200));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 5200));
    await tester.pumpAndSettle();

    expect(dotWidth(tester, 0), 40);
  });

  testWidgets('tocarlo lo pausa 8 s', (tester) async {
    await pump(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Aviso 0')),
    );
    await gesture.up();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(dotWidth(tester, 0), 40);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(dotWidth(tester, 1), 40);
  });

  testWidgets('deslizarlo lleva al aviso siguiente y se queda ahi', (
    tester,
  ) async {
    await pump(tester);

    await tester.drag(
      find.byKey(const Key('today_carousel_track')),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();

    expect(dotWidth(tester, 1), 40);
    expect(offset(tester), 390 - 52 + 12);
  });

  testWidgets('un punto salta a su aviso', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('today_carousel_dot_2')));
    await tester.pumpAndSettle();

    expect(dotWidth(tester, 2), 40);
  });

  testWidgets('con un aviso no hay puntos ni giro', (tester) async {
    await pump(tester, count: 1);
    await tester.pump(const Duration(seconds: 12));

    expect(find.byKey(const Key('today_carousel_dot_0')), findsNothing);
    expect(offset(tester), 0);
  });

  testWidgets('con animaciones reducidas no gira', (tester) async {
    await pump(tester, disableAnimations: true);
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();

    expect(dotWidth(tester, 0), 40);
    expect(offset(tester), 0);
  });

  testWidgets('todos los avisos miden lo mismo que el mas alto', (
    tester,
  ) async {
    await pump(tester);

    final first = tester.getSize(find.byKey(const Key('today_notice_0')));
    final last = tester.getSize(find.byKey(const Key('today_notice_2')));

    expect(first.height, last.height);
    expect(first.width, 390 - 52);
  });

  testWidgets('el boton de cada aviso hace su accion', (tester) async {
    var taps = 0;
    await pump(tester, onAction: () => taps++);

    await tester.tap(find.text('Ver 0'));

    expect(taps, 1);
  });

  testWidgets('todos los avisos van en azul; el estatus lo pinta la pildora', (
    tester,
  ) async {
    await pump(tester, count: 4);

    for (final (i, tone) in TodayNoticeTone.values.indexed) {
      final card = find.byKey(Key('today_notice_$i'));
      final panel = tester.widget<BrandPanel>(
        find.descendant(of: card, matching: find.byType(BrandPanel)),
      );
      expect(panel.tone, BrandPanelTone.brand);
      final tag = find.descendant(
        of: card,
        matching: find.byKey(const Key('today_notice_tag')),
      );
      final pill = tester.widget<Container>(tag);
      expect((pill.decoration! as BoxDecoration).color, tone.pill);
      final label = tester.widget<Text>(
        find.descendant(of: tag, matching: find.text(tone.label)),
      );
      expect(label.style?.color, tone.pillText);
      final action = tester.widget<Text>(
        find.descendant(of: card, matching: find.text('Ver $i')),
      );
      expect(action.style?.color, AppColors.brand900);
    }
    expect(
      TodayNoticeTone.values.map((t) => t.label),
      ['Atención', 'Por vencer', 'Buenas noticias', 'Para tu información'],
    );
  });

  testWidgets('la pildora puede decir otra cosa que el tono', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TodayCarousel(
            label: 'De interés',
            notices: [
              TodayNotice(
                tone: TodayNoticeTone.due,
                tag: 'Recomendado',
                title: 'Entra con tu huella',
                text: 'Sin escribir tu clave.',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Recomendado'), findsOneWidget);
    expect(find.text('Por vencer'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^1 de 1, Recomendado')), findsWidgets);
    handle.dispose();
  });

  testWidgets('el lector de pantalla oye la posicion y el estatus', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, count: 2);

    expect(find.bySemanticsLabel(RegExp('^1 de 2, Atención')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('^2 de 2, Por vencer')), findsWidgets);
    handle.dispose();
  });

  testWidgets('aguanta la letra al 200 %', (tester) async {
    await pump(tester, textScale: 2);

    expect(tester.takeException(), isNull);
  });

  testWidgets('no deja timers vivos al desmontar', (tester) async {
    await pump(tester);
    await tester.pumpWidget(const SizedBox());
    // Si quedara un timer, el binding de pruebas falla al terminar.
  });

  testWidgets('un aviso sin enlace no lleva botón y mide lo mismo', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayCarousel(
              label: 'De interés',
              notices: [
                TodayNotice(
                  tone: TodayNoticeTone.due,
                  title: 'Obligación por vencer',
                  text: 'Su obligación vence el 16/11/2026.',
                  actionLabel: 'Ver calendario',
                  onAction: () {},
                ),
                const TodayNotice(
                  tone: TodayNoticeTone.achievement,
                  title: 'Está al día',
                  text: 'No tiene pendientes registrados.',
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ver calendario'), findsOneWidget);
    expect(find.byType(InkWell), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('today_notice_1'))).height,
      tester.getSize(find.byKey(const Key('today_notice_0'))).height,
    );
    expect(tester.takeException(), isNull);
  });
}
