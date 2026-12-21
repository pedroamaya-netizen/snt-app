import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Alto de la barra de navegacion de Android que simulan los tests.
const navigationBarHeight = 48.0;

/// Simula la barra de navegacion de Android 15, que se dibuja encima de la
/// app y llega como padding inferior.
///
/// Va antes de montar la pantalla.
void simulateNavigationBar(WidgetTester tester) {
  tester.view.padding = const FakeViewPadding(bottom: navigationBarHeight);
  tester.view.viewPadding = const FakeViewPadding(bottom: navigationBarHeight);
  addTearDown(tester.view.reset);
}

/// Verifica que ninguna lista vertical se meta debajo de la barra.
///
/// Mira el borde del `Scrollable` y no el del ultimo elemento: asi sirve para
/// cualquier pantalla, tenga o no contenido suficiente para scrollear. Una
/// pantalla con `ListView(padding: ...)` explicito y sin `SafeArea` inferior
/// llega hasta el borde de la pantalla y su final queda tapado.
void expectListsClearNavigationBar(WidgetTester tester) {
  final screenHeight =
      tester.view.physicalSize.height / tester.view.devicePixelRatio;
  final lists = find.byWidgetPredicate(
    (widget) =>
        widget is Scrollable &&
        axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
  );

  expect(lists, findsWidgets, reason: 'la pantalla no tiene lista vertical');
  for (var i = 0; i < lists.evaluate().length; i++) {
    expect(
      tester.getRect(lists.at(i)).bottom,
      lessThanOrEqualTo(screenHeight - navigationBarHeight),
      reason: 'la lista $i queda debajo de la barra de navegación',
    );
  }
}
