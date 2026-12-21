import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_pieces.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_scenes.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_stage.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_timeline.dart';

import '../../../support/load_app_fonts.dart';

/// Llamadas que hizo la pantalla.
class _Calls {
  int activate = 0;
  int haveAccount = 0;
  int seen = 0;
}

Future<_Calls> _pump(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: child!,
      ),
      home: WelcomeScreen(
        onActivate: () => calls.activate++,
        onHaveAccount: () => calls.haveAccount++,
        onSeen: () => calls.seen++,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return calls;
}

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('welcome_next')));
  await tester.pumpAndSettle();
}

/// Opacidad del escenario de la lamina [index] (el primero, si hay dos).
double _stageOpacity(WidgetTester tester, int index) {
  final stage = find.byWidgetPredicate(
    (widget) => widget is WelcomeStage && widget.index == index,
  );
  return tester
      .widget<Opacity>(
        find.descendant(of: stage.first, matching: find.byType(Opacity)).first,
      )
      .opacity;
}

void main() {
  setUpAll(loadAppFonts);

  group('laminas', () {
    testWidgets('abre en la primera, con sus tres salidas', (tester) async {
      await _pump(tester);

      expect(find.text('Nuevo: SeniatApp'), findsOneWidget);
      expect(find.byKey(const Key('welcome_next')), findsOneWidget);
      expect(find.byKey(const Key('welcome_activate_now')), findsOneWidget);
      expect(find.byKey(const Key('welcome_have_account')), findsOneWidget);
    });

    testWidgets('«Siguiente» avanza y la ultima ofrece activar', (
      tester,
    ) async {
      final calls = await _pump(tester);

      await _next(tester);
      expect(find.text('Paso a paso'), findsOneWidget);
      expect(
        find.byKey(const Key('welcome_activate_now')),
        findsNothing,
        reason: '«Activar ahora» solo va en la primera',
      );

      await _next(tester);
      await _next(tester);
      await _next(tester);

      expect(find.text('Y después'), findsOneWidget);
      expect(find.byKey(const Key('welcome_next')), findsNothing);
      await tester.tap(find.byKey(const Key('welcome_activate_account')));
      expect(calls.activate, 1);
    });

    testWidgets('las salidas avisan sin navegar', (tester) async {
      final calls = await _pump(tester);

      await tester.tap(find.byKey(const Key('welcome_activate_now')));
      await tester.tap(find.byKey(const Key('welcome_have_account')));

      expect(calls.activate, 1);
      expect(calls.haveAccount, 1);
    });

    testWidgets('se avanza deslizando el dedo', (tester) async {
      await _pump(tester);

      await tester.fling(
        find.byKey(const Key('welcome_pages')),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();

      expect(find.text('Paso a paso'), findsOneWidget);
    });

    testWidgets('llegar a la ultima cuenta como vista, una sola vez', (
      tester,
    ) async {
      final calls = await _pump(tester);

      for (var i = 0; i < 3; i++) {
        await _next(tester);
      }
      expect(calls.seen, 0);
      await _next(tester);
      expect(calls.seen, 1);

      // Volver y llegar de nuevo no la marca otra vez.
      await tester.fling(
        find.byKey(const Key('welcome_pages')),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      await _next(tester);
      expect(calls.seen, 1);
    });

    testWidgets('anuncia la lamina y deja cada salida como su propio nodo', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester);
      await _next(tester);

      final nodes = <String, SemanticsData>{};
      void visit(SemanticsNode node) {
        if (node.label.isNotEmpty) nodes[node.label] = node.getSemanticsData();
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(tester.getSemantics(find.byType(Scaffold)));

      // El `aria-live` del diseno: el numero y el titulo de la lamina.
      final announced = nodes['2 de 5: Tu cédula te lleva al paso que te toca'];
      expect(announced?.flagsCollection.isLiveRegion, isTrue);
      // Si el contenedor se los tragara, el lector no podria tocarlos.
      expect(nodes.keys, containsAll(['Siguiente', 'Ya tengo mi cuenta']));
      // La hora del telefono dibujado no se lee.
      expect(nodes.keys, isNot(contains('9:41')));
      semantics.dispose();
    });
  });

  group('escena', () {
    testWidgets('la lamina 2 muestra la captura de Activa tu cuenta', (
      tester,
    ) async {
      await _pump(tester);
      await _next(tester);

      final capture = find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == WelcomeImages.activate,
      );
      expect(capture, findsWidgets);
      expect(find.text('Escribe tu cédula'), findsOneWidget);
      expect(find.text('Un solo dato'), findsOneWidget);
      expect(find.text('Confirmas que eres tú'), findsOneWidget);
      expect(find.text('Con tu rostro'), findsOneWidget);
    });

    testWidgets('el telefono de la lamina sube al llegar y baja al irse', (
      tester,
    ) async {
      await _pump(tester);
      expect(_stageOpacity(tester, 0), 1);

      // Con el dedo todavia apoyado pasada la mitad: la lamina ya cambio y las
      // dos siguen armadas.
      final gesture = await tester.startGesture(const Offset(300, 300));
      await gesture.moveBy(const Offset(-130, 0));
      await gesture.moveBy(const Offset(-130, 0));
      // Un cuadro para arrancar la subida y otro para terminarla.
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));

      expect(_stageOpacity(tester, 1), 1);
      expect(_stageOpacity(tester, 0), 0);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testWidgets('con «reducir movimiento» llega igual, sin viaje', (
      tester,
    ) async {
      await _pump(tester, reduceMotion: true);

      expect(_stageOpacity(tester, 0), 1);
      await _next(tester);
      expect(find.text('Paso a paso'), findsOneWidget);
      expect(_stageOpacity(tester, 1), 1);
    });
  });

  group('piezas y fichas', () {
    /// Monta la pantalla sin esperar a que todo termine.
    Future<void> mount(WidgetTester tester, {bool reduceMotion = false}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: WelcomeScreen(
            onActivate: () {},
            onHaveAccount: () {},
            onSeen: () {},
          ),
        ),
      );
      // Hasta que la lamina se activa, y un cuadro mas para que arranque su
      // reloj: desde aca corre la secuencia.
      bool active() => tester
          .widgetList<WelcomePhoneScene>(find.byType(WelcomePhoneScene))
          .any((scene) => scene.active);
      for (var i = 0; i < 30 && !active(); i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(active(), isTrue);
      await tester.pump();
    }

    testWidgets('la pieza sale al frente, deja su hueco y vuelve', (
      tester,
    ) async {
      await mount(tester);
      expect(find.byType(WelcomePieceView), findsNothing);

      await tester.pump(const Duration(milliseconds: 1800));
      final front = tester.widget<WelcomePieceView>(
        find.byType(WelcomePieceView),
      );
      expect(front.frame.state, WelcomePieceState.front);
      expect(
        tester
            .widget<WelcomeHoles>(find.byType(WelcomeHoles))
            .frames
            .single
            .hole,
        1,
      );
      expect(find.byType(WelcomeChipView), findsNothing);

      // A los 4250 ms: pegada (4200) y antes de las fichas (4300).
      await tester.pump(const Duration(milliseconds: 2450));
      final landed = tester.widget<WelcomePieceView>(
        find.byType(WelcomePieceView),
      );
      expect(landed.frame.state, WelcomePieceState.landed);
      expect(find.byType(WelcomeChipView), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('Activa tu cuenta'), findsOneWidget);
      expect(find.text('Pocos minutos'), findsOneWidget);
    });

    testWidgets('vibra corto al pegarse cada pieza', (tester) async {
      var impacts = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate' &&
              call.arguments == 'HapticFeedbackType.lightImpact') {
            impacts++;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await mount(tester);

      await tester.pumpAndSettle();

      expect(impacts, 1, reason: 'la lamina 1 tiene una pieza');
    });

    testWidgets('con «reducir movimiento» no vibra', (tester) async {
      var impacts = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate' &&
              call.arguments == 'HapticFeedbackType.lightImpact') {
            impacts++;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await mount(tester, reduceMotion: true);

      await tester.pumpAndSettle();

      expect(impacts, 0);
      expect(find.text('Activa tu cuenta'), findsOneWidget);
    });

    testWidgets('cambiar de lamina a mitad corta la secuencia limpia', (
      tester,
    ) async {
      await mount(tester);
      await tester.pump(const Duration(milliseconds: 1800));
      expect(find.byType(WelcomePieceView), findsOneWidget);

      // A la lamina 2 y de vuelta a la 1, sin dejar terminar nada.
      await tester.tap(find.byKey(const Key('welcome_next')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.fling(
        find.byKey(const Key('welcome_pages')),
        const Offset(300, 0),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      // Volvio a empezar: la pieza de la lamina 1 todavia no salio.
      final firstScene = find.byWidgetPredicate(
        (widget) => widget is WelcomePhoneScene && widget.index == 0,
      );
      final holes = tester.widget<WelcomeHoles>(
        find.descendant(of: firstScene, matching: find.byType(WelcomeHoles)),
      );
      expect(holes.frames.single.state, WelcomePieceState.hidden);
      await tester.pumpAndSettle();
    });

    testWidgets('en la lamina 3 la clave se escribe con el campo enfocado', (
      tester,
    ) async {
      await mount(tester);
      await tester.pumpAndSettle();
      await _next(tester);
      await tester.tap(find.byKey(const Key('welcome_next')));
      // Un cuadro para arrancar el desplazamiento, el desplazamiento, el que
      // activa la lamina y el que arranca su reloj. La pieza sale al segundo
      // y la clave empieza a escribirse.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1900));

      final field = find.byWidgetPredicate(
        (widget) => widget is WelcomePieceView && widget.piece.typing != null,
      );
      final frame = tester.widget<WelcomePieceView>(field).frame;
      expect(frame.state, WelcomePieceState.front);
      final typed = WelcomeTimeline.typed(frame.sinceFront, 11);
      expect(typed, inExclusiveRange(0, 11), reason: 'a mitad de escribir');

      await tester.pumpAndSettle();
      expect(
        tester.widget<WelcomePieceView>(field).frame.state,
        WelcomePieceState.landed,
      );
      expect(find.text('App y web'), findsOneWidget);
    });
  });

  group('responsive', () {
    for (final (name, size) in [
      ('iPhone SE', const Size(320, 568)),
      ('telefono bajo', const Size(360, 640)),
    ]) {
      testWidgets('$name con letra al 160 % no desborda', (tester) async {
        await _pump(tester, size: size, textScale: 1.6);

        for (var i = 0; i < 4; i++) {
          expect(tester.takeException(), isNull, reason: 'lamina ${i + 1}');
          await _next(tester);
        }
        expect(tester.takeException(), isNull, reason: 'lamina 5');
        // Los botones siguen dentro de la pantalla.
        final button = tester.getRect(
          find.byKey(const Key('welcome_activate_account')),
        );
        expect(button.bottom, lessThanOrEqualTo(size.height));
      });
    }

    testWidgets('en una pantalla baja la escena se achica y no tapa el texto', (
      tester,
    ) async {
      await _pump(tester, size: const Size(320, 568));

      final title = tester.getRect(
        find.text('Lo primero: activa tu cuenta'),
      );
      final scene = tester.getRect(find.byType(FittedBox).first);
      expect(scene.bottom, lessThanOrEqualTo(title.top));
    });
  });
}
