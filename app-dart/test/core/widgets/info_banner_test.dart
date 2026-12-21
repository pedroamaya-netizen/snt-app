import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/info_banner.dart';

import '../../support/app_icon_finder.dart';

Future<void> _pump(WidgetTester tester, Widget banner) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: banner),
  ),
);

/// La caja exterior: la que lleva el lavado y el borde.
BoxDecoration _card(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(InfoBanner),
          matching: find.byType(Container),
        )
        .first,
  );
  return box.decoration! as BoxDecoration;
}

/// La pieza solida que rodea al icono.
BoxDecoration _piece(WidgetTester tester, AppIconData icon) {
  final box = tester.widget<Container>(
    find
        .ancestor(of: findAppIcon(icon), matching: find.byType(Container))
        .first,
  );
  return box.decoration! as BoxDecoration;
}

void main() {
  group('InfoBanner con el diseño del Alert del portal (14/12)', () {
    final cases =
        <
          (
            String,
            InfoBanner,
            AppIconData,
            Color piece,
            Color ink,
            Color wash,
            Color border,
          )
        >[
          (
            'info',
            const InfoBanner.info(message: 'm'),
            LucideIcons.info,
            AppColors.brand900,
            AppColors.surfaceWhite,
            AppColors.brand50,
            AppColors.infoBorder,
          ),
          (
            'éxito',
            const InfoBanner.success(message: 'm'),
            LucideIcons.check,
            AppColors.green700,
            AppColors.surfaceWhite,
            AppColors.green50,
            AppColors.successAlertBorder,
          ),
          (
            'aviso',
            const InfoBanner.warning(message: 'm'),
            LucideIcons.triangleAlert,
            AppColors.yellow,
            AppColors.brand950,
            AppColors.warningWash,
            AppColors.warningAlertBorder,
          ),
          (
            'error',
            const InfoBanner.error(message: 'm'),
            LucideIcons.x,
            AppColors.red600,
            AppColors.surfaceWhite,
            AppColors.red50,
            AppColors.errorAlertBorder,
          ),
        ];

    for (final (name, banner, icon, piece, ink, wash, border) in cases) {
      testWidgets('$name: pieza sólida, lavado desde la izquierda y borde', (
        tester,
      ) async {
        await _pump(tester, banner);

        final appIcon = tester.widget<AppIcon>(findAppIcon(icon));
        expect(appIcon.color, ink);
        expect(appIcon.size, 18);

        final pieceBox = _piece(tester, icon);
        expect(pieceBox.color, piece);
        expect(pieceBox.borderRadius, BorderRadius.circular(12));

        final card = _card(tester);
        expect(card.color, isNull);
        final gradient = card.gradient! as LinearGradient;
        expect(gradient.colors, [wash, AppColors.surfaceWhite]);
        expect(gradient.stops, [0, 0.7]);
        expect(card.borderRadius, BorderRadius.circular(16));
        expect((card.border! as Border).top.color, border);
      });
    }

    testWidgets('el texto no se tiñe: título oscuro y cuerpo gris', (
      tester,
    ) async {
      await _pump(
        tester,
        const InfoBanner.error(title: 'Título', message: 'Cuerpo'),
      );

      final title = tester.widget<Text>(find.text('Título'));
      expect(title.style?.color, AppColors.neutral900);
      expect(title.style?.fontWeight, FontWeight.w600);

      final body = tester.widget<RichText>(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText() == 'Cuerpo',
        ),
      );
      expect(body.text.style?.color, AppColors.neutral600);
    });

    testWidgets('un icono propio va en la pieza del tono', (tester) async {
      await _pump(
        tester,
        const InfoBanner.info(message: 'm', icon: LucideIcons.lock),
      );

      expect(_piece(tester, LucideIcons.lock).color, AppColors.brand900);
    });

    testWidgets('sin icono no hay pieza', (tester) async {
      await _pump(tester, const InfoBanner.warning(message: 'm', icon: null));

      expect(find.byType(AppIcon), findsNothing);
      expect(find.text('m'), findsOneWidget);
    });
  });
}
