import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/choice_radio_card.dart';

void main() {
  testWidgets('ChoiceRadioCard expone checked y llama onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: ChoiceRadioCard(
            title: 'Por correo',
            description: 'm***a@gmail.com',
            selected: true,
            onTap: () => taps++,
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.byType(ChoiceRadioCard)),
      matchesSemantics(
        label: 'Por correo\nm***a@gmail.com',
        isChecked: true,
        hasCheckedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );

    await tester.tap(find.text('Por correo'));
    expect(taps, 1);
  });
}
