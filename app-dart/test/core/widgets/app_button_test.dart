import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';

import '../../support/app_icon_finder.dart';

/// Monta [child] en un scaffold con el tema de la app.
///
/// [settle] queda en `false` cuando hay un spinner en pantalla: un
/// `CircularProgressIndicator` anima para siempre y `pumpAndSettle` nunca
/// termina.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool settle = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  group('AppButton', () {
    testWidgets('showArrow pone la flecha despues del texto', (tester) async {
      await _pump(
        tester,
        AppButton.primary(
          label: 'Continuar',
          showArrow: true,
          onPressed: () {},
        ),
      );

      final arrow = tester.getCenter(findAppIcon(LucideIcons.arrowRight));
      final text = tester.getCenter(find.text('Continuar'));
      expect(arrow.dx, greaterThan(text.dx));
    });

    testWidgets('los tamanos sm, md y lg miden 36, 44 y 48', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            AppButton.primary(
              key: const Key('sm'),
              label: 'A',
              size: AppButtonSize.sm,
              onPressed: () {},
            ),
            AppButton.primary(
              key: const Key('md'),
              label: 'B',
              size: AppButtonSize.md,
              onPressed: () {},
            ),
            AppButton.primary(
              key: const Key('lg'),
              label: 'C',
              onPressed: () {},
            ),
          ],
        ),
      );

      expect(tester.getSize(find.byKey(const Key('sm'))).height, 36);
      expect(tester.getSize(find.byKey(const Key('md'))).height, 44);
      expect(tester.getSize(find.byKey(const Key('lg'))).height, 48);
    });

    testWidgets('primary dispara onPressed', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppButton.primary(label: 'Entrar', onPressed: () => taps++),
      );

      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();

      expect(taps, 1);
    });

    testWidgets('con onPressed null queda deshabilitado', (tester) async {
      await _pump(
        tester,
        const AppButton.primary(label: 'Entrar', onPressed: null),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('isLoading muestra spinner y bloquea el tap', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        AppButton.primary(
          label: 'Entrar',
          isLoading: true,
          onPressed: () => taps++,
        ),
        settle: false,
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Un momento…'), findsOneWidget);
      expect(find.text('Entrar'), findsNothing);

      await tester.tap(find.byType(AppButton));
      await tester.pump();

      expect(taps, 0, reason: 'un boton cargando no debe poder re-enviarse');
    });

    testWidgets('cada variante usa su widget de Material', (tester) async {
      await _pump(
        tester,
        Column(
          children: [
            AppButton.primary(label: 'A', onPressed: () {}),
            AppButton.secondary(label: 'B', onPressed: () {}),
            AppButton.ghost(label: 'C', onPressed: () {}),
          ],
        ),
      );

      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('muestra el icono cuando se le pasa uno', (tester) async {
      await _pump(
        tester,
        AppButton.primary(
          label: 'Entrar',
          icon: LucideIcons.lock,
          onPressed: () {},
        ),
      );

      expect(findAppIcon(LucideIcons.lock), findsOneWidget);
    });

    testWidgets('un label largo con icono no desborda', (tester) async {
      // El caso real: "Crear o activar mi cuenta digital" en una pantalla
      // angosta. El texto se recorta, no rompe el layout.
      tester.view.physicalSize =
          const Size(320, 640) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        AppButton.secondary(
          label: 'Crear o activar mi cuenta digital ahora mismo por favor',
          icon: LucideIcons.plus,
          onPressed: () {},
        ),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('expanded true ocupa todo el ancho disponible', (tester) async {
      await _pump(tester, AppButton.primary(label: 'A', onPressed: () {}));

      // 800 de viewport menos 16 de padding a cada lado.
      expect(tester.getSize(find.byType(AppButton)).width, 768);
    });

    testWidgets('expanded false se ajusta al contenido', (tester) async {
      // Regresion: con `minimumSize: Size.fromHeight(...)` el ancho minimo era
      // infinito y el boton se expandia igual, ignorando la bandera.
      await _pump(
        tester,
        Row(
          children: [
            AppButton.secondary(
              label: 'Volver',
              onPressed: () {},
              expanded: false,
            ),
          ],
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(AppButton)).width,
        lessThan(300),
        reason: 'debe medir lo que ocupa "Volver", no el ancho del Row',
      );
    });
  });
}
