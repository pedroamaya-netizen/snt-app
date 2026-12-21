import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/credential_card.dart';

Widget _host(double width) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: width,
        child: const CredentialCard(value: 'mariana.salas2026'),
      ),
    ),
  ),
);

void main() {
  testWidgets('copia el valor y muestra "Copiado" durante 2 s', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(_host(400));
    expect(find.text('Tu usuario para ingresar'), findsOneWidget);
    expect(find.text('Copiar'), findsOneWidget);

    await tester.tap(find.text('Copiar'));
    await tester.pump();
    expect(copied, 'mariana.salas2026');
    expect(find.text('Copiado'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Copiado'), findsNothing);
    expect(find.text('Copiar'), findsOneWidget);
  });

  testWidgets('a 320 solo queda el icono y el valor en una linea', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(320));

    expect(find.text('Copiar'), findsNothing);
    // KIT-09: dice que copia.
    expect(find.bySemanticsLabel('Copiar el usuario'), findsOneWidget);
    final value = tester.widget<Text>(find.text('mariana.salas2026'));
    expect(value.maxLines, 1);
    expect(value.softWrap, isFalse);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
