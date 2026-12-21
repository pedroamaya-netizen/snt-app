import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';

import '../../support/load_app_fonts.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );

  Color headerColor(WidgetTester tester) {
    final box = tester.widget<AnimatedContainer>(
      find.byKey(const Key('tab_header')),
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  testWidgets('el encabezado se vuelve translucido al pasar 8 px', (
    tester,
  ) async {
    await pump(
      tester,
      AppTabScaffold(
        scrollKey: const Key('scroll'),
        actions: const [],
        children: [for (var i = 0; i < 30; i++) const SizedBox(height: 80)],
      ),
    );
    expect(headerColor(tester), AppColors.neutral50);

    await tester.drag(find.byKey(const Key('scroll')), const Offset(0, -40));
    await tester.pumpAndSettle();

    expect(headerColor(tester), AppColors.surfaceWhite.withValues(alpha: 0.85));
  });

  testWidgets('sin onRefresh no se puede tirar para recargar', (tester) async {
    await pump(
      tester,
      const AppTabScaffold(actions: [], children: [SizedBox(height: 80)]),
    );

    expect(find.byType(RefreshIndicator), findsNothing);
  });

  testWidgets('con onRefresh, tirar hacia abajo lo llama aunque el '
      'contenido sea corto', (tester) async {
    var calls = 0;
    await pump(
      tester,
      AppTabScaffold(
        scrollKey: const Key('scroll'),
        actions: const [],
        onRefresh: () async => calls++,
        children: const [SizedBox(height: 80)],
      ),
    );

    await tester.fling(
      find.byKey(const Key('scroll')),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(calls, 1);
  });

  testWidgets('TabBleed queda sin el margen de 20', (tester) async {
    await pump(
      tester,
      const AppTabScaffold(
        actions: [],
        children: [
          SizedBox(key: Key('normal'), height: 10),
          TabBleed(child: SizedBox(key: Key('bleed'), height: 10)),
        ],
      ),
    );

    expect(tester.getTopLeft(find.byKey(const Key('normal'))).dx, 20);
    expect(tester.getTopLeft(find.byKey(const Key('bleed'))).dx, 0);
  });

  testWidgets('la campana muestra 9+ y anuncia los no leidos', (tester) async {
    await pump(
      tester,
      TabHeaderButton(
        icon: LucideIcons.bell,
        label: 'Notificaciones',
        count: 12,
        onPressed: () {},
      ),
    );

    expect(find.text('9+'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Notificaciones, 12 sin leer'),
      findsOneWidget,
    );
  });

  testWidgets('sin no leidos no hay globo', (tester) async {
    await pump(
      tester,
      TabHeaderButton(
        icon: LucideIcons.bell,
        label: 'Notificaciones',
        onPressed: () {},
      ),
    );

    expect(find.bySemanticsLabel('Notificaciones'), findsOneWidget);
    expect(find.byKey(const Key('tab_header_badge')), findsNothing);
  });

  testWidgets('el avatar de empresa lleva el edificio', (tester) async {
    await pump(
      tester,
      Row(
        children: [
          ProfileAvatarButton(initials: 'MS', onPressed: () {}),
          ProfileAvatarButton(
            initials: 'EX',
            isCompany: true,
            onPressed: () {},
          ),
        ],
      ),
    );

    expect(find.byKey(const Key('profile_avatar_company')), findsOneWidget);
    expect(find.bySemanticsLabel('Cambiar de perfil'), findsNWidgets(2));
  });

  group('TabSection', () {
    // Con la fuente real: la de los tests mide cada letra como un cuadrado.
    setUpAll(loadAppFonts);

    Future<void> pumpSection(WidgetTester tester, Widget section) async {
      tester.view.physicalSize = const Size(393, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(
        tester,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [section]),
        ),
      );
    }

    testWidgets('el enlace va a la derecha y el titulo no se parte', (
      tester,
    ) async {
      await pumpSection(
        tester,
        TabSection(
          title: 'Aprende en un minuto',
          actionLabel: 'Ver todos',
          onAction: () {},
          child: const SizedBox(height: 10),
        ),
      );

      final title = tester.getRect(find.text('Aprende en un minuto'));
      final link = find.ancestor(
        of: find.text('Ver todos'),
        matching: find.byType(InkWell),
      );
      // Una sola linea de 17 (antes bajaba a dos: le tocaba media fila).
      expect(title.height, lessThan(30));
      // Pegado al borde derecho (393 - 20) y centrado con el titulo.
      expect(tester.getRect(link).right, 373);
      expect(
        tester.getCenter(link).dy,
        moreOrLessEquals(title.center.dy, epsilon: 1),
      );
    });

    testWidgets('el dato tambien va pegado a la derecha', (tester) async {
      await pumpSection(
        tester,
        const TabSection(
          title: 'Tu cuenta',
          trailing: Text('8 videos'),
          child: SizedBox(height: 10),
        ),
      );

      expect(tester.getRect(find.text('8 videos')).right, 373);
    });
  });
}
