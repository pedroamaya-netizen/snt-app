import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

void main() {
  testWidgets('la carga muestra el titulo y el isotipo animado', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: SeniatLoadingView(
            title: 'Verificando sus datos',
            message: 'Un momento.',
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Verificando sus datos'), findsOneWidget);
    expect(find.text('Un momento.'), findsOneWidget);
    expect(find.byType(SeniatLoader), findsOneWidget);
    expect(tester.getSize(find.byType(SeniatLoader)).width, 84);
  });

  testWidgets('con animaciones apagadas queda quieto y pumpAndSettle termina', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Center(child: SeniatLoader())),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(SeniatLoader), findsOneWidget);
  });
}
