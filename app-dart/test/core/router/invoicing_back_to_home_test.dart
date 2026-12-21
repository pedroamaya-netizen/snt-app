import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/router/invoicing_routes.dart';

/// `backToHome` regresa al Inicio de Facturacion sin dejarlo solo en la pila:
/// con un `go`, la pantalla perdia la flecha que vuelve al Inicio de la app.
void main() {
  Widget page(String name) => Builder(
    builder: (context) => Scaffold(
      body: Column(
        children: [
          Text(name),
          TextButton(
            onPressed: () => InvoicingRoutes.backToHome(context),
            child: const Text('Volver a facturación'),
          ),
        ],
      ),
    ),
  );

  Future<GoRouter> pump(WidgetTester tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page('Inicio de la app')),
        GoRoute(
          path: InvoicingRoutes.home,
          builder: (_, _) => page('Facturación'),
        ),
        GoRoute(
          path: InvoicingRoutes.newInvoice,
          builder: (_, _) => page('Nueva factura'),
        ),
        GoRoute(
          path: InvoicingRoutes.quickCharge,
          builder: (_, _) => page('Facturar con QR'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('desde la factura vuelve a la Facturación que ya estaba, con '
      'su flecha', (tester) async {
    final router = await pump(tester);
    unawaited(router.push(InvoicingRoutes.home));
    await tester.pumpAndSettle();
    unawaited(router.push(InvoicingRoutes.newInvoice));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Volver a facturación'));
    await tester.pumpAndSettle();

    expect(find.text('Facturación'), findsOneWidget);
    expect(find.text('Nueva factura'), findsNothing);
    // Debajo sigue el Inicio de la app: la flecha tiene a donde volver.
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Inicio de la app'), findsOneWidget);
  });

  testWidgets('sin Facturación en la pila la abre sobre el Inicio de la app', (
    tester,
  ) async {
    final router = await pump(tester);
    unawaited(router.push(InvoicingRoutes.quickCharge));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Volver a facturación'));
    await tester.pumpAndSettle();

    expect(find.text('Facturación'), findsOneWidget);
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Inicio de la app'), findsOneWidget);
  });
}
