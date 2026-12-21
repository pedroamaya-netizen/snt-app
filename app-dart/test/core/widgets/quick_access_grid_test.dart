import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/quick_access_grid.dart';

void main() {
  List<QuickAccessItem> items(void Function(String) onTap) => [
    for (final title in ['Mi RIF', 'Mis pagos', 'Documentos', 'Cartelera'])
      QuickAccessItem(
        icon: LucideIcons.qrCode,
        title: title,
        description: title == 'Mis pagos'
            ? 'Una bajada bastante larga para que ocupe dos lineas o mas'
            : 'Corta',
        onTap: () => onTap(title),
      ),
  ];

  Future<void> pump(WidgetTester tester, void Function(String) onTap) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: QuickAccessGrid(items: items(onTap)),
              ),
            ),
          ),
        ),
      );

  testWidgets('van dos por fila, con alto minimo de 148', (tester) async {
    await pump(tester, (_) {});

    final first = find.byKey(const Key('quick_access_0'));
    final second = find.byKey(const Key('quick_access_1'));
    final third = find.byKey(const Key('quick_access_2'));

    expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
    expect(
      tester.getTopLeft(third).dy,
      greaterThan(tester.getTopLeft(first).dy),
    );
    expect(tester.getSize(third).height, greaterThanOrEqualTo(148));
    expect(tester.getSize(first).height, tester.getSize(second).height);
    expect(tester.getTopLeft(second).dx - tester.getTopRight(first).dx, 12);
  });

  testWidgets('cada acceso hace su accion', (tester) async {
    final taps = <String>[];
    await pump(tester, taps.add);

    await tester.tap(find.text('Cartelera'));

    expect(taps, ['Cartelera']);
  });

  group('funcion destacada', () {
    Future<void> pumpFeatured(
      WidgetTester tester,
      List<String> taps, {
      required bool withFeatured,
      double width = 390,
      double textScale = 1,
    }) async {
      tester.view
        ..physicalSize = Size(width, 1200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: QuickAccessGrid(
                  items: items(taps.add),
                  featured: withFeatured
                      ? QuickAccessItem(
                          icon: LucideIcons.receipt,
                          title: 'Facturación electrónica',
                          description: 'Emite y recibe facturas',
                          onTap: () => taps.add('destacado'),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('se ve a todo el ancho bajo la grilla y hace su accion', (
      tester,
    ) async {
      final taps = <String>[];
      await pumpFeatured(tester, taps, withFeatured: true);

      expect(find.text('Facturación electrónica'), findsOneWidget);
      expect(find.text('Emite y recibe facturas'), findsOneWidget);
      final featured = find.byKey(const Key('quick_access_featured'));
      final last = find.byKey(const Key('quick_access_3'));
      expect(
        tester.getTopLeft(featured).dy,
        greaterThan(tester.getBottomLeft(last).dy),
      );
      // Ancho completo: de la primera tarjeta al borde de la segunda.
      expect(
        tester.getSize(featured).width,
        tester.getTopRight(find.byKey(const Key('quick_access_1'))).dx -
            tester.getTopLeft(find.byKey(const Key('quick_access_0'))).dx,
      );

      await tester.tap(find.text('Emite y recibe facturas'));
      expect(taps, ['destacado']);
    });

    testWidgets('sin ella no se dibuja nada mas', (tester) async {
      await pumpFeatured(tester, [], withFeatured: false);

      expect(find.byKey(const Key('quick_access_featured')), findsNothing);
      expect(find.text('Facturación electrónica'), findsNothing);
    });

    testWidgets('entra en 320 px con la letra al 160 %', (tester) async {
      await pumpFeatured(
        tester,
        [],
        withFeatured: true,
        width: 320,
        textScale: 1.6,
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Facturación electrónica'), findsOneWidget);
    });
  });
}
