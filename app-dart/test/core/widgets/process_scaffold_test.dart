import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

import '../../support/load_app_fonts.dart';

Widget _app(Widget home) => MaterialApp(theme: AppTheme.light, home: home);

List<Color?> _segmentColors(WidgetTester tester) => tester
    .widgetList<DecoratedBox>(find.byKey(const Key('process-segment')))
    .map((box) => (box.decoration as BoxDecoration).color)
    .toList();

void main() {
  setUpAll(loadAppFonts);

  group('ProcessScaffold', () {
    testWidgets('stepLabel reemplaza el texto del paso', (tester) async {
      await tester.pumpWidget(
        _app(
          const ProcessScaffold(
            processName: 'Acceso empresarial',
            step: 3,
            totalSteps: 4,
            stepLabel: 'Cuenta de persona natural',
            children: [Text('contenido')],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Cuenta de persona natural'), findsOneWidget);
      expect(find.text('Paso 3 de 4'), findsNothing);
    });

    testWidgets('muestra "Paso 2 de 4", el proceso y el titulo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ProcessScaffold(
            processName: 'Olvidé mi contraseña',
            step: 2,
            totalSteps: 4,
            onBack: () {},
            title: '¿Dónde recibe el código?',
            subtitle: 'Elija su correo o su teléfono registrado.',
            children: const [Text('contenido')],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Paso 2 de 4'), findsOneWidget);
      expect(find.text('Olvidé mi contraseña'), findsOneWidget);
      expect(find.text('¿Dónde recibe el código?'), findsOneWidget);
      expect(find.text('contenido'), findsOneWidget);

      final colors = _segmentColors(tester);
      expect(colors.length, 4);
      expect(colors[0], AppColors.yellow);
      expect(colors[1], AppColors.surfaceWhite);
      expect(colors[2], AppColors.surfaceWhite.withValues(alpha: 0.25));
    });

    testWidgets(
      'showsStepLabel en false oculta "Paso X de N" y deja la barra',
      (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          _app(
            ProcessScaffold.at(
              const ProcessStep(name: 'Proceso', step: 1, total: 7),
              showsStepLabel: false,
              children: const [Text('contenido')],
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(find.textContaining('Paso'), findsNothing);
        expect(find.text('Proceso'), findsOneWidget);
        expect(find.byKey(const Key('process-segment')), findsNWidgets(7));
        expect(
          find.bySemanticsLabel(RegExp('Paso')),
          findsNothing,
        );
        semantics.dispose();
      },
    );

    testWidgets('la flecha se puede activar con el lector de pantalla', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          ProcessScaffold(
            processName: 'Proceso',
            step: 1,
            totalSteps: 2,
            onBack: () {},
            title: 'Uno',
            children: const [],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final data = tester
          .getSemantics(find.bySemanticsLabel('Volver'))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      semantics.dispose();
    });

    testWidgets('los segmentos empiezan bajo la flecha y miden lo mismo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          ProcessScaffold(
            processName: 'Olvidé mi información',
            step: 1,
            totalSteps: 6,
            onBack: () {},
            title: 'Identifíquese',
            children: const [],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final segments = find.byKey(const Key('process-segment'));
      final rects = [
        for (var i = 0; i < 6; i++) tester.getRect(segments.at(i)),
      ];
      final back = tester.getRect(find.bySemanticsLabel('Volver'));

      expect(rects.first.width, greaterThan(0), reason: 'el paso actual');
      for (final rect in rects) {
        expect(rect.width, closeTo(rects.last.width, 0.5));
      }
      expect(rects.first.left, lessThanOrEqualTo(back.left + 2));
    });

    testWidgets('con step > total dice "Completado" y todo amarillo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const ProcessScaffold(
            processName: 'Olvidé mi contraseña',
            step: 5,
            totalSteps: 4,
            title: 'Listo',
            children: [],
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Completado'), findsOneWidget);
      expect(_segmentColors(tester), everyElement(AppColors.yellow));
    });

    testWidgets('la flecha y el atras del sistema llaman a onBack', (
      tester,
    ) async {
      var backs = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: Text('anterior')),
          routes: {
            '/proceso': (_) => ProcessScaffold(
              processName: 'Proceso',
              step: 1,
              totalSteps: 2,
              onBack: () => backs++,
              title: 'Paso uno',
              children: const [],
            ),
          },
        ),
      );
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .pushNamed('/proceso');
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pumpAndSettle();
      expect(backs, 1);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(backs, 2);
      expect(find.text('Paso uno'), findsOneWidget);
    });

    testWidgets('a 320px y texto al 160 % no desborda', (tester) async {
      tester.view.physicalSize =
          const Size(320, 640) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.6),
          ),
          child: _app(
            ProcessScaffold(
              processName: 'Recuperación de acceso con nombre largo',
              step: 3,
              totalSteps: 5,
              onBack: () {},
              title: 'Cree su nueva clave de acceso',
              subtitle: 'La usará desde ahora para ingresar a la app.',
              children: List.generate(6, (i) => Text('Fila $i')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
    });

    testWidgets('al desplazar, el encabezado queda fijo', (tester) async {
      // Lo pidio Ezequiel al probar el onboarding: solo se mueve la hoja
      // clara, el paso y el proceso siguen a la vista.
      await tester.pumpWidget(
        _app(
          ProcessScaffold(
            processName: 'Crear cuenta',
            step: 2,
            totalSteps: 5,
            onBack: () {},
            title: 'Domicilio',
            children: List.generate(
              30,
              (i) => SizedBox(height: 60, child: Text('Fila $i')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final step = tester.getTopLeft(find.text('Paso 2 de 5'));
      final title = tester.getTopLeft(find.text('Domicilio'));
      await tester.drag(find.text('Fila 3'), const Offset(0, -400));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.text('Paso 2 de 5')), step);
      expect(
        tester.getTopLeft(find.text('Domicilio')).dy,
        lessThan(title.dy),
      );
    });

    testWidgets('scrollController mueve la hoja', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          ProcessScaffold(
            processName: 'Crear cuenta',
            step: 2,
            totalSteps: 5,
            scrollController: controller,
            children: List.generate(
              30,
              (i) => SizedBox(height: 60, child: Text('Fila $i')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      controller.jumpTo(300);
      await tester.pump();

      expect(controller.offset, 300);
    });
  });
}
