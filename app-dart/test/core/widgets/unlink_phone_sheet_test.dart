import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/unlink_phone_sheet.dart';

Future<bool?> _open(
  WidgetTester tester, {
  required bool fromLogin,
  required Future<UnlinkSheetResult> Function() unlink,
}) async {
  bool? result;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await showUnlinkPhoneSheet(
              context,
              fromLogin: fromLogin,
              unlink: unlink,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return result;
}

void main() {
  testWidgets('explica que se borra y confirma con el sello desde el login', (
    tester,
  ) async {
    await _open(
      tester,
      fromLogin: true,
      unlink: () async => const UnlinkSheetDone(),
    );
    expect(find.text('Desvincular este teléfono'), findsOneWidget);
    expect(
      find.textContaining('se borra tu credencial del RIF'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('unlink_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Teléfono desvinculado'), findsOneWidget);
    expect(find.text('Ir al inicio de sesión'), findsOneWidget);
  });

  testWidgets('desde Perfil el boton del sello dice Listo', (tester) async {
    await _open(
      tester,
      fromLogin: false,
      unlink: () async => const UnlinkSheetDone(),
    );

    await tester.tap(find.byKey(const Key('unlink_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Teléfono desvinculado'), findsOneWidget);
    expect(find.text('Listo'), findsOneWidget);
  });

  testWidgets('un error deja la hoja abierta con el mensaje', (tester) async {
    await _open(
      tester,
      fromLogin: false,
      unlink: () async => const UnlinkSheetError('Sin conexión'),
    );
    await tester.tap(find.byKey(const Key('unlink_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('Desvincular'), findsOneWidget);
    expect(find.text('Teléfono desvinculado'), findsNothing);
  });

  testWidgets('cancelar la biometria no cierra ni muestra error', (
    tester,
  ) async {
    await _open(
      tester,
      fromLogin: false,
      unlink: () async => const UnlinkSheetCancelled(),
    );
    await tester.tap(find.byKey(const Key('unlink_confirm')));
    await tester.pumpAndSettle();

    expect(find.text('Desvincular'), findsOneWidget);
    expect(find.text('Teléfono desvinculado'), findsNothing);
  });

  testWidgets('cerrar tocando fuera tras el sello sigue devolviendo true', (
    tester,
  ) async {
    bool? outcome;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => outcome = await showUnlinkPhoneSheet(
                context,
                fromLogin: true,
                unlink: () async => const UnlinkSheetDone(),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unlink_confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Teléfono desvinculado'), findsOneWidget);

    // Tocar la barrera superior cierra el modal sin tocar el boton Listo.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(outcome, isTrue);
  });
}
