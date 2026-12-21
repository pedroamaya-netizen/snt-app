import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/widgets/show_more_button.dart';

void main() {
  test('nunca promete mas de una pagina', () {
    expect(ShowMoreButton.labelFor(3, 15), 'Ver 3 más');
    expect(ShowMoreButton.labelFor(15, 15), 'Ver 15 más');
    expect(ShowMoreButton.labelFor(40, 15), 'Ver 15 más');
  });

  testWidgets('al tocarlo pide la pagina siguiente', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ShowMoreButton(
            remaining: 7,
            pageSize: 20,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Ver 7 más'));

    expect(taps, 1);
  });
}
