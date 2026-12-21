import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_text_field.dart';

import '../../support/app_icon_finder.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    ),
  );
  await tester.pumpAndSettle();
}

TextField _innerField(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

void main() {
  group('AppTextField', () {
    testWidgets('por defecto la etiqueta va arriba y el campo mide 44', (
      tester,
    ) async {
      await _pump(
        tester,
        const Padding(
          padding: EdgeInsets.all(16),
          child: AppTextField(label: 'Contraseña', hint: 'Su contraseña'),
        ),
      );

      final label = tester.getRect(find.text('Contraseña'));
      final field = tester.getRect(find.byType(TextField));
      expect(label.bottom, lessThanOrEqualTo(field.top));
      expect(field.height, 44);
      expect(_innerField(tester).decoration?.labelText, isNull);
    });

    testWidgets('el error va debajo del campo con circle-alert', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppTextField(label: 'RIF', errorText: 'RIF o clave incorrectos'),
      );

      final error = tester.getRect(find.text('RIF o clave incorrectos'));
      final icon = tester.getRect(findAppIcon(LucideIcons.circleAlert));
      final input = tester.getRect(find.byType(EditableText));
      expect(error.top, greaterThan(input.bottom));
      expect(icon.center.dy, closeTo(error.center.dy, 4));
    });

    testWidgets('el generico no oculta el texto', (tester) async {
      await _pump(tester, const AppTextField(label: 'Nombre'));

      expect(_innerField(tester).obscureText, isFalse);
      expect(find.text('Nombre'), findsOneWidget);
    });

    testWidgets('con la etiqueta dentro, la pista se ve sin enfocar', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppTextField(
          label: 'Cédula',
          hint: '12345678',
          labelAbove: false,
        ),
      );

      expect(
        _innerField(tester).decoration?.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
    });

    testWidgets('sin pista, la etiqueta dentro se comporta como siempre', (
      tester,
    ) async {
      await _pump(
        tester,
        const AppTextField(label: 'Cédula', labelAbove: false),
      );

      // Sin pista no se fuerza nada: decide el tema.
      expect(
        _innerField(tester).decoration?.floatingLabelBehavior,
        isNot(FloatingLabelBehavior.always),
      );
    });

    testWidgets('email configura teclado y autofill', (tester) async {
      await _pump(tester, const AppTextField.email(label: 'Correo'));

      final field = _innerField(tester);
      expect(field.keyboardType, TextInputType.emailAddress);
      expect(field.autofillHints, contains(AutofillHints.email));
      expect(field.obscureText, isFalse);
    });

    testWidgets('password oculta el texto y ofrece alternarlo', (tester) async {
      await _pump(tester, const AppTextField.password(label: 'Contraseña'));

      expect(_innerField(tester).obscureText, isTrue);

      await tester.tap(find.byTooltip('Mostrar contraseña'));
      await tester.pumpAndSettle();

      expect(_innerField(tester).obscureText, isFalse);
      expect(find.byTooltip('Ocultar contraseña'), findsOneWidget);
    });

    testWidgets('muestra el errorText que le pasan', (tester) async {
      await _pump(
        tester,
        const AppTextField.email(
          label: 'Correo',
          errorText: 'Ese correo no esta registrado',
        ),
      );

      expect(find.text('Ese correo no esta registrado'), findsOneWidget);
    });

    testWidgets('el validator del Form corre al validar', (tester) async {
      final formKey = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: formKey,
          child: AppTextField(
            label: 'Nombre',
            validator: (value) =>
                (value == null || value.isEmpty) ? 'Requerido' : null,
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();

      expect(find.text('Requerido'), findsOneWidget);
    });

    testWidgets('el error externo lleva icono', (tester) async {
      await _pump(
        tester,
        const AppTextField(
          label: 'Usuario SENIAT',
          errorText: 'Usuario o clave incorrectos.',
        ),
      );

      expect(find.text('Usuario o clave incorrectos.'), findsOneWidget);
      final icon = tester.widget<AppIcon>(
        findAppIcon(LucideIcons.circleAlert),
      );
      expect(icon.color, AppColors.error);
    });

    testWidgets('el error del validator lleva el mismo icono', (tester) async {
      final formKey = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: formKey,
          child: AppTextField(
            label: 'Usuario SENIAT',
            validator: (value) => (value == null || value.isEmpty)
                ? 'Ingresa tu usuario SENIAT'
                : null,
          ),
        ),
      );

      expect(findAppIcon(LucideIcons.circleAlert), findsNothing);

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();

      expect(find.text('Ingresa tu usuario SENIAT'), findsOneWidget);
      expect(findAppIcon(LucideIcons.circleAlert), findsOneWidget);
    });

    testWidgets('el error externo gana sobre el validator', (tester) async {
      // Es el caso del login: el 401 del backend no debe quedar tapado por una
      // validacion local que ya paso.
      final formKey = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: formKey,
          child: AppTextField(
            label: 'Usuario SENIAT',
            errorText: 'Usuario o clave incorrectos.',
            validator: (value) => 'Nunca deberia verse',
          ),
        ),
      );

      expect(formKey.currentState!.validate(), isFalse);
      await tester.pumpAndSettle();

      expect(find.text('Usuario o clave incorrectos.'), findsOneWidget);
      expect(find.text('Nunca deberia verse'), findsNothing);
    });

    testWidgets('enabled false bloquea la edicion', (tester) async {
      await _pump(
        tester,
        const AppTextField(label: 'Nombre', enabled: false),
      );

      expect(_innerField(tester).enabled, isFalse);
    });
  });
}
