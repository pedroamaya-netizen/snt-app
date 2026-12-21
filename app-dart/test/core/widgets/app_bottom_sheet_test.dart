import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';

void main() {
  Future<void> open(WidgetTester tester, {bool reduceMotion = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(
                showAppBottomSheet<void>(
                  context,
                  title: 'Empresa',
                  child: const Text('Contenido'),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pump();
  }

  AnimationController controllerOf(WidgetTester tester) =>
      tester.widget<BottomSheet>(find.byType(BottomSheet)).animationController!;

  testWidgets('sube en 320 ms y baja en 240 ms, como el kit', (tester) async {
    await open(tester);

    final controller = controllerOf(tester);
    expect(controller.duration, const Duration(milliseconds: 320));
    expect(controller.reverseDuration, const Duration(milliseconds: 240));

    await tester.pump(const Duration(milliseconds: 330));
    expect(controller.isCompleted, isTrue);
    expect(find.text('Contenido'), findsOneWidget);
  });

  testWidgets('con «reducir movimiento», sin viaje', (tester) async {
    await open(tester, reduceMotion: true);

    expect(controllerOf(tester).duration, Duration.zero);
  });

  group('con el teclado abierto', () {
    const screen = Size(390, 844);
    const keyboard = 336.0;

    Future<void> openWithField(
      WidgetTester tester, {
      Widget? footer,
    }) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => unawaited(
                  showAppBottomSheet<void>(
                    context,
                    title: 'Confirma tu clave',
                    footer: footer,
                    child: const TextField(key: Key('campo')),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('el campo queda por encima del teclado', (tester) async {
      await openWithField(tester);

      final field = tester.getRect(find.byKey(const Key('campo')));
      expect(field.bottom, lessThanOrEqualTo(screen.height - keyboard));
    });

    testWidgets('el pie tambien queda por encima del teclado', (tester) async {
      await openWithField(
        tester,
        footer: const SizedBox(key: Key('pie'), height: 48),
      );

      final footer = tester.getRect(find.byKey(const Key('pie')));
      expect(footer.bottom, lessThanOrEqualTo(screen.height - keyboard));
    });
  });

  group('montada directo, con el teclado en el MediaQuery', () {
    const field = Key('sheet_field');
    const keyboard = 300.0;
    const screen = Size(400, 800);

    Future<void> pumpSheet(WidgetTester tester, {bool fixedHeight = false}) {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      return tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: screen,
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Material(
                child: AppBottomSheet(
                  title: 'Firmar',
                  fixedHeight: fixedHeight,
                  footer: const Text('Confirmar'),
                  child: const TextField(key: field),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('una hoja con un campo sube por encima del teclado', (
      tester,
    ) async {
      await pumpSheet(tester);

      final top = screen.height - keyboard;
      expect(tester.getBottomLeft(find.byKey(field)).dy, lessThan(top));
      expect(tester.getBottomLeft(find.text('Confirmar')).dy, lessThan(top));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'la hoja de alto fijo no se levanta: suma el teclado al cuerpo',
      (tester) async {
        await pumpSheet(tester, fixedHeight: true);

        expect(
          tester.getBottomLeft(find.text('Confirmar')).dy,
          greaterThan(screen.height - keyboard),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
