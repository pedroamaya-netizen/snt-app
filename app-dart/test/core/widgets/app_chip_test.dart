import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';

import '../../support/app_icon_finder.dart';
import '../../support/load_app_fonts.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        // Fondo azul: las variantes onDark solo se leen sobre el gradiente.
        backgroundColor: AppColors.navy,
        body: Center(child: child),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('AppChip', () {
    testWidgets('sin icono no dibuja ningun Icon', (tester) async {
      await _pump(tester, const AppChip(label: '~8 min'));

      expect(find.text('~8 min'), findsOneWidget);
      expect(find.byType(AppIcon), findsNothing);
    });

    testWidgets('con icono lo dibuja junto a la etiqueta', (tester) async {
      await _pump(
        tester,
        const AppChip(label: 'Conexión protegida', icon: LucideIcons.lock),
      );

      expect(find.text('Conexión protegida'), findsOneWidget);
      expect(findAppIcon(LucideIcons.lock), findsOneWidget);
    });

    testWidgets('onDark usa el blanco translucido del sistema', (tester) async {
      await _pump(
        tester,
        const AppChip.onDark(
          label: 'Datos validados de forma segura',
          icon: LucideIcons.check,
        ),
      );

      final decorated = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(AppChip),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = decorated.decoration! as BoxDecoration;

      expect(decoration.color, AppColors.onDarkSurface);
      expect(
        tester
            .widget<Text>(find.text('Datos validados de forma segura'))
            .style
            ?.color,
        AppColors.textOnDark,
      );
    });
  });

  group('AppIconBadge', () {
    testWidgets('onDark toma el token y no un literal', (tester) async {
      await _pump(
        tester,
        const AppIconBadge.onDark(icon: LucideIcons.bell),
      );

      final badge = tester.widget<AppIconBadge>(find.byType(AppIconBadge));
      expect(badge.background, AppColors.onDarkSurface);
    });
  });
}
