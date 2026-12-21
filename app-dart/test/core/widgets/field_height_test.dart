import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/document_number_field.dart';

/// En el navegador de escritorio (el mockup) Material usa la densidad
/// compacta y achicaba los campos ~8 px: el selector de la letra del RIF
/// (44 fijos) quedaba más alto que el campo del número. En el teléfono no.
void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.windows]) {
    testWidgets('selector, número y texto miden lo mismo en $platform', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DocumentNumberField(
                    label: 'RIF o cédula del cliente',
                    type: 'V',
                    onTypeChanged: (_) {},
                    controller: TextEditingController(),
                    typeKey: const Key('selector'),
                    numberKey: const Key('numero'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Nombre',
                    controller: TextEditingController(),
                    key: const Key('nombre'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      double height(String key, Type type) => tester
          .getSize(
            find.descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(type),
            ),
          )
          .height;

      expect(height('selector', Container), AppSizes.field);
      expect(height('numero', InputDecorator), AppSizes.field);
      expect(height('nombre', InputDecorator), AppSizes.field);
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
