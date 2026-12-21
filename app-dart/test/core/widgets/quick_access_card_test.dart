import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/quick_access_card.dart';

void main() {
  testWidgets('QuickAccessCard llama onTap y limita la bajada a 2 lineas', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: QuickAccessCard(
              icon: LucideIcons.user,
              title: 'Persona natural',
              description:
                  'Tus obligaciones y datos personales. Cédula, correo, '
                  'teléfono y domicilio.',
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );

    final description = tester.widget<Text>(
      find.textContaining('Tus obligaciones'),
    );
    expect(description.maxLines, 2);

    await tester.tap(find.text('Persona natural'));
    expect(taps, 1);
  });

  testWidgets('QuickAccessCard sin onTap queda atenuada y sin chevron', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SizedBox(
            width: 300,
            child: QuickAccessCard(
              icon: LucideIcons.building2,
              title: 'Persona jurídica',
            ),
          ),
        ),
      ),
    );

    final opacity = tester.widget<Opacity>(
      find.ancestor(
        of: find.text('Persona jurídica'),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.5);
    expect(
      tester.widget<InkWell>(find.byType(InkWell)).onTap,
      isNull,
    );
    expect(find.byType(Positioned), findsNothing);
  });
}
