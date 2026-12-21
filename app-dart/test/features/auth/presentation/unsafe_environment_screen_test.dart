import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/environment_notice.dart';
import 'package:seniat/features/auth/presentation/screens/unsafe_environment_screen.dart';

import '../../../support/navigation_bar.dart';

const _hooking = EnvironmentBlocked(EnvironmentSignal.hooking);
const _emulator = EnvironmentBlocked(EnvironmentSignal.emulator);

Widget _screen({
  EnvironmentBlocked verdict = _hooking,
  VoidCallback? onBack,
}) => MaterialApp(
  theme: AppTheme.light,
  home: UnsafeEnvironmentScreen(verdict: verdict, onBack: onBack ?? () {}),
);

void main() {
  testWidgets('con inyeccion muestra el aviso y el codigo SEG-01', (
    tester,
  ) async {
    await tester.pumpWidget(_screen());

    expect(find.byType(EnvironmentBlockedNotice), findsOneWidget);
    expect(find.text('No podemos continuar en este teléfono'), findsOneWidget);
    expect(find.text('Código: SEG-01'), findsOneWidget);
    // La pantalla usa «Volver», no el «Entendido» de la hoja.
    expect(find.text('Entendido'), findsNothing);
  });

  testWidgets('con emulador muestra su aviso y el codigo SEG-03', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(verdict: _emulator));

    expect(find.text('SeniatApp no funciona en emuladores'), findsOneWidget);
    expect(find.text('Código: SEG-03'), findsOneWidget);
  });

  testWidgets('«Volver» llama a onBack', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_screen(onBack: () => calls++));

    await tester.tap(find.byKey(const Key('unsafe_environment_back')));

    expect(calls, 1);
  });

  group('responsive', () {
    testWidgets('entra en 320x640 con texto al 160 % sin overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.6,
            maxScaleFactor: 1.6,
            child: child!,
          ),
          home: UnsafeEnvironmentScreen(verdict: _hooking, onBack: () {}),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Volver'), findsOneWidget);
    });

    testWidgets('no queda bajo la barra de navegación', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      simulateNavigationBar(tester);
      await tester.pumpWidget(_screen());

      expectListsClearNavigationBar(tester);
    });
  });
}
