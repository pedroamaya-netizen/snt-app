import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_toast.dart';

void main() {
  // Aca si corre el tiempo de cada aviso.
  setUp(() => debugHoldAppToasts = false);
  tearDown(() => debugHoldAppToasts = true);

  Future<BuildContext> pump(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    return captured;
  }

  /// Deja terminar la entrada (300 ms) sin esperar a que se cierre: la barra
  /// de tiempo es una animacion y `pumpAndSettle` esperaria los 6 s.
  Future<void> settleIn(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Color pieceOf(WidgetTester tester) {
    final box = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .firstWhere(
          (d) =>
              d.borderRadius == const BorderRadius.all(Radius.circular(12)) &&
              d.color != null,
        );
    return box.color!;
  }

  testWidgets('dura 6 s y después se va', (tester) async {
    final context = await pump(tester);

    showAppToast(context, 'Tarea revisada', text: 'Quedó marcada');
    await settleIn(tester);
    expect(find.text('Tarea revisada'), findsOneWidget);
    expect(find.text('Quedó marcada'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 5000));
    expect(find.text('Tarea revisada'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
    expect(find.text('Tarea revisada'), findsNothing);
  });

  testWidgets('con acción dura 9 s, y la acción lo cierra', (tester) async {
    final context = await pump(tester);
    var opened = 0;

    showAppToast(
      context,
      'Nuevo aviso',
      tone: AppToastTone.info,
      action: AppToastAction(label: 'Ver', onPressed: () => opened++),
    );
    await settleIn(tester);
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Nuevo aviso'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_toast_action')));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(find.text('Nuevo aviso'), findsNothing);
  });

  testWidgets('mientras se toca, el tiempo se detiene', (tester) async {
    final context = await pump(tester);

    showAppToast(context, 'Tarea revisada', text: 'Quedó marcada');
    await settleIn(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Quedó marcada')),
    );
    await tester.pump(const Duration(seconds: 10));
    // Un cuadro mas: si el tiempo hubiera seguido, ya estaria saliendo.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tarea revisada'), findsOneWidget);

    await gesture.up();
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Tarea revisada'), findsNothing);
  });

  testWidgets('cada tono lleva su color', (tester) async {
    final context = await pump(tester);

    for (final (tone, color) in [
      (AppToastTone.success, AppColors.green700),
      (AppToastTone.error, AppColors.red600),
      (AppToastTone.warning, AppColors.yellow),
      (AppToastTone.info, AppColors.brand900),
    ]) {
      showAppToast(context, tone.name, tone: tone);
      await settleIn(tester);
      expect(pieceOf(tester), color, reason: tone.name);
      await tester.tap(find.bySemanticsLabel('Cerrar aviso'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('se puede cerrar antes', (tester) async {
    final context = await pump(tester);

    showAppToast(context, 'Tarea revisada');
    await settleIn(tester);
    await tester.tap(find.bySemanticsLabel('Cerrar aviso'));
    await tester.pumpAndSettle();

    expect(find.text('Tarea revisada'), findsNothing);
  });

  testWidgets('dos a la vez como máximo, el más reciente encima', (
    tester,
  ) async {
    final context = await pump(tester);

    showAppToast(context, 'Uno');
    showAppToast(context, 'Dos');
    showAppToast(context, 'Tres');
    await settleIn(tester);

    expect(find.text('Uno'), findsNothing);
    expect(find.text('Dos'), findsOneWidget);
    expect(find.text('Tres'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Tres')).dy,
      lessThan(tester.getTopLeft(find.text('Dos')).dy),
    );
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
  });
}
