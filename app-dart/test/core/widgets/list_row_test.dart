import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/status_tag.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(body: SizedBox(width: 360, child: child)),
);

void main() {
  testWidgets(
    'el chevron va contra el borde: el titulo se queda con el resto',
    (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(390, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: ListRow(
              icon: LucideIcons.mail,
              title: 'Datos y comprobante del RIF',
              onTap: () {},
            ),
          ),
        ),
      );

      final chevron = find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == LucideIcons.chevronRight,
      );
      expect(tester.getTopRight(chevron).dx, 390 - 16);
    },
  );

  testWidgets('una etiqueta larga al final no saca la fila de la pantalla', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.6,
          maxScaleFactor: 1.6,
          child: child!,
        ),
        home: const Scaffold(
          body: ListRow(
            icon: LucideIcons.mail,
            title: 'Cédula validada con el SAIME',
            trailing: StatusTag(label: 'Vence pronto'),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('ListRow con onTap muestra el chevron y responde al toque', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        ListRow(
          icon: LucideIcons.mail,
          title: 'Correo',
          description: 'mariana@correo.com',
          onTap: () => taps++,
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == LucideIcons.chevronRight,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Correo'));
    expect(taps, 1);
  });

  testWidgets('ListRow sin onTap no tiene chevron ni semantica de boton', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const ListRow(icon: LucideIcons.idCard, title: 'Mariana Salas')),
    );

    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == LucideIcons.chevronRight,
      ),
      findsNothing,
    );
    expect(
      tester.getSemantics(find.text('Mariana Salas')),
      isNot(matchesSemantics(isButton: true)),
    );
    handle.dispose();
  });

  testWidgets('GroupedList dibuja las filas sin borde y con separadores', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const GroupedList(
          rows: [
            ListRow(title: 'Uno'),
            ListRow(title: 'Dos'),
            ListRow(title: 'Tres'),
          ],
        ),
      ),
    );

    final rows = tester.widgetList<ListRow>(find.byType(ListRow));
    expect(rows.every((row) => !row.bordered), isTrue);
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets('una pieza propia gana sobre el icono', (tester) async {
    await tester.pumpWidget(
      _host(
        const ListRow(
          icon: LucideIcons.user,
          leading: SizedBox(key: Key('pieza'), width: 40, height: 40),
          title: 'Mariana Salas',
        ),
      ),
    );

    expect(find.byKey(const Key('pieza')), findsOneWidget);
    expect(find.byType(IconTile), findsNothing);
  });
}
