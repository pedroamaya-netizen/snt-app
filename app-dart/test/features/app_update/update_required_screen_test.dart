import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/app_update/presentation/screens/update_required_screen.dart';

Widget _screen({VoidCallback? onUpdate}) => MaterialApp(
  theme: AppTheme.light,
  home: UpdateRequiredScreen(onUpdate: onUpdate),
);

void main() {
  testWidgets('con pagina, muestra el mensaje y «Actualizar» la abre', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(_screen(onUpdate: () => calls++));

    expect(find.text('Actualiza la app'), findsOneWidget);
    expect(find.text(UpdateRequiredScreen.title), findsOneWidget);
    expect(find.text(UpdateRequiredScreen.messageWithLink), findsOneWidget);

    await tester.tap(find.byKey(const Key('update_required_open')));

    expect(calls, 1);
  });

  testWidgets('sin pagina, no hay boton y manda a la tienda', (tester) async {
    await tester.pumpWidget(_screen());

    expect(find.byKey(const Key('update_required_open')), findsNothing);
    expect(find.text(UpdateRequiredScreen.messageWithoutLink), findsOneWidget);
  });

  testWidgets('el gesto de volver no la cierra', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const UpdateRequiredScreen(),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
  });

  testWidgets('entra en 320x640 con texto al 160 % sin overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.6),
        ),
        child: _screen(onUpdate: () {}),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Actualizar'), findsOneWidget);
  });
}
