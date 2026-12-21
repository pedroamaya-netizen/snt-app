import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/auth/presentation/screens/unofficial_app_screen.dart';

Widget _screen({VoidCallback? onBack}) => MaterialApp(
  theme: AppTheme.light,
  home: UnofficialAppScreen(onBack: onBack ?? () {}),
);

void main() {
  testWidgets('muestra el titulo y el cuerpo exactos', (tester) async {
    await tester.pumpWidget(_screen());

    expect(find.text('Esta copia de SeniatApp no es oficial'), findsOneWidget);
    expect(
      find.text(
        'Por tu seguridad, no puedes iniciar sesión, activar tu cuenta ni '
        'recuperar tus datos desde aquí. Descarga SeniatApp desde la tienda '
        'oficial.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('«Volver» llama a onBack', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_screen(onBack: () => calls++));

    await tester.tap(find.text('Volver'));

    expect(calls, 1);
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
        child: _screen(),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Volver'), findsOneWidget);
  });
}
