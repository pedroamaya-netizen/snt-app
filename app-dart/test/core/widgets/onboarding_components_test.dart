import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/marker_list.dart';
import 'package:seniat/core/widgets/option_card.dart';
import 'package:seniat/core/widgets/otp_field.dart';
import 'package:seniat/core/widgets/result_panel.dart';

import '../../support/app_icon_finder.dart';
import '../../support/load_app_fonts.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('AppInitialsAvatar', () {
    test('toma el primer nombre y el primer apellido', () {
      expect(
        const AppInitialsAvatar(fullName: 'Mariana Salas').initials,
        'MS',
      );
      expect(
        const AppInitialsAvatar(fullName: 'María José Salas Pérez').initials,
        'MS',
      );
    });

    test('con un solo termino no inventa una segunda inicial', () {
      // "MM" para "Mariana" seria inventarle un apellido.
      expect(const AppInitialsAvatar(fullName: 'Mariana').initials, 'M');
    });

    test('tolera espacios de mas y cadenas vacias', () {
      expect(
        const AppInitialsAvatar(fullName: '  Mariana   Salas  ').initials,
        'MS',
      );
      expect(const AppInitialsAvatar(fullName: '   ').initials, '');
    });
  });

  group('OtpField', () {
    testWidgets('acepta solo digitos y corta en la longitud pedida', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await _pump(tester, OtpField(controller: controller));

      await tester.enterText(find.byType(TextField), 'a1b2c3d4e5f6g7');
      await tester.pump();

      expect(controller.text, '1234567'.substring(0, 6));
    });

    testWidgets('avisa cuando se completaron los seis digitos', (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? completed;

      await _pump(
        tester,
        OtpField(
          controller: controller,
          onCompleted: (value) => completed = value,
        ),
      );

      await tester.enterText(find.byType(TextField), '12345');
      await tester.pump();
      expect(completed, isNull, reason: 'cinco digitos no completan el codigo');

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(completed, '123456');
    });
  });

  group('OptionCard', () {
    testWidgets('sin onTap no responde y se ve apagada', (tester) async {
      await _pump(
        tester,
        const OptionCard(
          icon: LucideIcons.user,
          iconBackground: Colors.blue,
          iconForeground: Colors.white,
          title: 'Persona natural',
          subtitle: 'Para gestionar tus obligaciones',
          onTap: null,
        ),
      );

      final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
      expect(opacity.opacity, lessThan(1));
    });

    testWidgets('dispara onTap al tocar la tarjeta', (tester) async {
      var tapped = false;
      await _pump(
        tester,
        OptionCard(
          icon: LucideIcons.user,
          iconBackground: Colors.blue,
          iconForeground: Colors.white,
          title: 'Persona natural',
          subtitle: 'Para gestionar tus obligaciones',
          durationLabel: '~15 min',
          meta: 'Cédula · Correo',
          onTap: () => tapped = true,
        ),
      );

      expect(find.text('~15 min'), findsOneWidget);
      expect(find.text('Cédula · Correo'), findsOneWidget);

      await tester.tap(find.text('Persona natural'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('alinea duracion e informacion con las columnas superiores', (
      tester,
    ) async {
      await _pump(
        tester,
        OptionCard(
          icon: LucideIcons.user,
          iconBackground: Colors.blue,
          iconForeground: Colors.white,
          title: 'Persona natural',
          subtitle: 'Para gestionar tus obligaciones',
          durationLabel: '~8 min',
          meta: 'Cédula · Correo · Teléfono · Domicilio',
          onTap: () {},
        ),
      );

      final iconRect = tester.getRect(find.byType(AppIconBadge));
      final durationRect = tester.getRect(find.text('~8 min'));
      final titleRect = tester.getRect(find.text('Persona natural'));
      final metaRect = tester.getRect(
        find.text('Cédula · Correo · Teléfono · Domicilio'),
      );

      expect(durationRect.center.dx, closeTo(iconRect.center.dx, 0.5));
      expect(metaRect.left, closeTo(titleRect.left, 0.5));
      expect(tester.widget<Text>(find.text('~8 min')).style?.fontSize, 10);
    });
  });

  group('MarkerList', () {
    testWidgets('dibuja una linea por item con el marcador pedido', (
      tester,
    ) async {
      await _pump(
        tester,
        const MarkerList(
          style: MarkerStyle.check,
          items: ['Uno', 'Dos', 'Tres'],
        ),
      );

      expect(find.text('Uno'), findsOneWidget);
      expect(find.text('Tres'), findsOneWidget);
      expect(findAppIcon(LucideIcons.check), findsNWidgets(3));
    });
  });

  group('InfoBanner', () {
    testWidgets('muestra titulo y mensaje', (tester) async {
      await _pump(
        tester,
        const InfoBanner.success(
          title: 'Identidad ya verificada con SAIME',
          message: 'Solo necesitamos una copia del documento.',
        ),
      );

      expect(find.text('Identidad ya verificada con SAIME'), findsOneWidget);
      expect(
        find.text('Solo necesitamos una copia del documento.'),
        findsOneWidget,
      );
    });

    testWidgets('admite un hijo en lugar del mensaje', (tester) async {
      await _pump(
        tester,
        const InfoBanner.info(
          title: '¿Cómo funciona?',
          child: MarkerList(
            style: MarkerStyle.check,
            items: ['La prueba ocurre en vivo'],
          ),
        ),
      );

      expect(find.text('La prueba ocurre en vivo'), findsOneWidget);
    });
  });

  group('ResultPanel', () {
    testWidgets('muestra titulo, mensaje e hijo', (tester) async {
      await _pump(
        tester,
        const ResultPanel(
          title: 'Correo verificado',
          message: 'mariana.salas@ejemplo.test',
          child: Text('extra'),
        ),
      );

      expect(find.text('Correo verificado'), findsOneWidget);
      expect(find.text('mariana.salas@ejemplo.test'), findsOneWidget);
      expect(find.text('extra'), findsOneWidget);
    });
  });

  group('BottomActionBar', () {
    testWidgets('es un pie blanco con borde arriba, como el prototipo', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: BottomActionBar(children: [SizedBox(height: 40)]),
          ),
        ),
      );

      final surface = tester.widget<DecoratedBox>(
        find.byKey(const Key('bottom_action_surface')),
      );
      final decoration = surface.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceWhite);
      expect(
        (decoration.border! as Border).top.color,
        AppColors.neutral200,
      );
    });

    testWidgets('lado a lado reparte el ancho en partes iguales', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: BottomActionBar(
              layout: BottomActionLayout.side,
              children: [
                SizedBox(key: Key('a'), height: 40),
                SizedBox(key: Key('b'), height: 40),
              ],
            ),
          ),
        ),
      );

      final a = tester.getSize(find.byKey(const Key('a')));
      final b = tester.getSize(find.byKey(const Key('b')));
      expect(a.width, b.width);
    });
  });
}
