import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/widgets/environment_notice.dart';

const _hooking = EnvironmentBlocked(EnvironmentSignal.hooking);
const _emulator = EnvironmentBlocked(EnvironmentSignal.emulator);

Widget _host(Widget child, {double scale = 1}) => MaterialApp(
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: app!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void _viewSize(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Boton que abre una hoja con [open].
class _Opener extends StatelessWidget {
  const _Opener(this.open);
  final Future<Object?> Function(BuildContext) open;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => open(context),
    child: const Text('abrir'),
  );
}

void main() {
  group('EnvironmentBlockedNotice', () {
    testWidgets('hooking muestra los textos y SEG-01', (tester) async {
      await tester.pumpWidget(_host(const EnvironmentBlockedNotice(_hooking)));
      expect(find.text('No podemos continuar en este teléfono'), findsOne);
      expect(
        find.text(
          'Detectamos una herramienta que puede alterar SeniatApp mientras '
          'la usas. Por tu seguridad, esta operación no está disponible. '
          'Cierra esa herramienta y vuelve a abrir la app.',
        ),
        findsOne,
      );
      expect(find.text('Código: SEG-01'), findsOne);
    });

    testWidgets('emulador muestra sus textos y SEG-03', (tester) async {
      await tester.pumpWidget(
        _host(const EnvironmentBlockedNotice(_emulator)),
      );
      expect(find.text('SeniatApp no funciona en emuladores'), findsOne);
      expect(
        find.text(
          'Para iniciar sesión y hacer operaciones sensibles, usa SeniatApp '
          'en un teléfono.',
        ),
        findsOne,
      );
      expect(find.text('Código: SEG-03'), findsOne);
    });
  });

  group('showRootWarningSheet', () {
    Future<bool?> run(
      WidgetTester tester,
      Future<void> Function() act,
    ) async {
      _viewSize(tester, 400);
      bool? result;
      await tester.pumpWidget(
        _host(
          _Opener((c) async => result = await showRootWarningSheet(c)),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await act();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      return result;
    }

    testWidgets('Entendido, continuar devuelve true', (tester) async {
      final r = await run(tester, () async {
        expect(
          find.text('Tu teléfono tiene permisos de administrador'),
          findsOne,
        );
        await tester.tap(find.text('Entendido, continuar'));
      });
      expect(r, isTrue);
    });

    testWidgets('Cancelar devuelve false', (tester) async {
      final r = await run(tester, () async {
        await tester.tap(find.text('Cancelar'));
      });
      expect(r, isFalse);
    });

    testWidgets('cerrar arrastrando devuelve false', (tester) async {
      final r = await run(tester, () async {
        await tester.drag(
          find.text('Cancelar'),
          const Offset(0, 700),
          warnIfMissed: false,
        );
      });
      expect(r, isFalse);
    });
  });

  testWidgets('la hoja de bloqueo se cierra con Entendido', (tester) async {
    _viewSize(tester, 400);
    await tester.pumpWidget(
      _host(_Opener((c) => showEnvironmentBlockedSheet(c, _hooking))),
    );
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Código: SEG-01'), findsOne);
    await tester.tap(find.text('Entendido'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Código: SEG-01'), findsNothing);
  });

  group('responsive', () {
    testWidgets('el aviso aguanta 1.6x y 320 px', (tester) async {
      _viewSize(tester, 320);
      await tester.pumpWidget(
        _host(
          const EnvironmentBlockedNotice(_hooking),
          scale: 1.6,
        ),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('las dos hojas aguantan 1.6x y 320 px', (tester) async {
      _viewSize(tester, 320);

      await tester.pumpWidget(
        _host(
          _Opener((c) => showEnvironmentBlockedSheet(c, _emulator)),
          scale: 1.6,
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Entendido'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.pumpWidget(
        _host(
          const _Opener(showRootWarningSheet),
          scale: 1.6,
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });
  });
}
