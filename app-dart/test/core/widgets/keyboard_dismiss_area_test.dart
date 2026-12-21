import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/widgets/keyboard_dismiss_area.dart';

void main() {
  testWidgets('tocar fuera del campo cierra el teclado', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: KeyboardDismissArea(
          child: Scaffold(
            body: Column(
              children: [
                TextField(),
                Expanded(child: SizedBox(key: Key('empty_area'))),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tapAt(const Offset(200, 300));
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
  });
}
