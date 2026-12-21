import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/verified_seal.dart';

import '../../support/app_icon_finder.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el exito usa el sello y el titulo', (tester) async {
    await _pump(
      tester,
      const OutcomeView(
        title: 'Contraseña actualizada',
        message: 'Ya puede iniciar sesión con su nueva clave.',
      ),
    );

    expect(find.byType(VerifiedSeal), findsOneWidget);
    expect(
      tester.getSize(find.byType(VerifiedSeal)),
      const Size(88, 88),
    );
    expect(find.text('Contraseña actualizada'), findsOneWidget);
    expect(
      find.text('Ya puede iniciar sesión con su nueva clave.'),
      findsOneWidget,
    );
  });

  testWidgets('el error es una X roja en un circulo de 80', (tester) async {
    await _pump(
      tester,
      const OutcomeView(tone: OutcomeTone.error, title: 'Cuenta bloqueada'),
    );

    final icon = tester.widget<AppIcon>(findAppIcon(LucideIcons.x));
    expect(icon.color, AppColors.red600);
    expect(icon.size, 36);
    expect(
      tester.getSize(find.byKey(const Key('outcome-piece'))),
      const Size(80, 80),
    );
  });
}
