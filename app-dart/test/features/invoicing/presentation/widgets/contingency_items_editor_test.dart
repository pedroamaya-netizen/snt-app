import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/presentation/widgets/contingency_items_editor.dart';

Future<void> _pump(
  WidgetTester tester, {
  bool quickStyle = false,
}) async {
  final item = ContingencyItemDraft(id: 0);
  addTearDown(item.dispose);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ContingencyItemsEditor(
            items: [item],
            doubtful: const {},
            showErrors: false,
            quickStyle: quickStyle,
            onChanged: (_) {},
            onAdd: () {},
            onRemove: (_) {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the contingency does not offer the additional rate A', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byKey(const Key('contingency_item_0_vat_G')), findsOneWidget);
    expect(find.byKey(const Key('contingency_item_0_vat_A')), findsNothing);
    // Sin catalogo no hay nada de Mi catalogo.
    expect(find.byKey(const Key('catalog_browse')), findsNothing);
  });

  testWidgets('the quick charge offers 16 %, 8 %, 31 % and exempt', (
    tester,
  ) async {
    await _pump(tester, quickStyle: true);

    for (final code in ['G', 'R', 'A', 'E']) {
      expect(
        find.byKey(Key('contingency_item_0_vat_$code')),
        findsOneWidget,
        reason: code,
      );
    }
  });
}
