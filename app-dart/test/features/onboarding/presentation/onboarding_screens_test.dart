import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/bottom_action_bar.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/result_panel.dart';
import 'package:seniat/features/onboarding/data/onboarding_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_situation_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/step_result_screen.dart';
import 'package:seniat/features/onboarding/presentation/widgets/address_confirmed_card.dart';

import '../../../support/catalog_select.dart';
import '../../../support/demo_otp_check.dart';
import '../../../support/fake_address_catalogs.dart';
import '../../../support/load_app_fonts.dart';

/// Monta una pantalla con el tema real y las ayudas de demo apagadas.
///
/// Se apagan a proposito: son de flavor dev y no deben influir en lo que los
/// tests verifican del comportamiento comun.
Future<void> _pump(
  WidgetTester tester,
  Widget screen, {
  bool demoHelpers = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        demoHelpersEnabledProvider.overrideWithValue(demoHelpers),
      ],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

/// `true` si el boton con esa clave esta habilitado.
bool _isEnabled(WidgetTester tester, Key key) {
  final button = tester.widget<AppButton>(find.byKey(key));
  return button.onPressed != null && !button.isLoading;
}

/// Domicilio completo, con la forma del contrato de direcciones.
void main() {
  setUpAll(loadAppFonts);

  group('Elecciones v3', () {
    Future<void> expectNoOverflowAtSmallSize(
      WidgetTester tester,
      Widget screen,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.6,
              maxScaleFactor: 1.6,
              child: child!,
            ),
            home: screen,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    testWidgets('situacion de la persona: textos v3 y las dos tarjetas', (
      tester,
    ) async {
      AccountSituation? chosen;
      await _pump(
        tester,
        AccountSituationScreen(onSelectSituation: (s) => chosen = s),
      );

      const long3 = 'Reactivar la cuenta con mi cédula y mi rostro.';
      const long4 =
          'Crear la cuenta con mi cédula. Necesitas correo y teléfono.';
      for (final text in [
        '¿Cuál es tu situación?',
        'Persona natural.',
        'Ya tenía usuario',
        long3,
        'Soy nuevo, no tengo cuenta',
        long4,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await tester.tap(find.byKey(const Key('situation_new_card')));
      expect(chosen, AccountSituation.newUser);
      await tester.tap(find.byKey(const Key('situation_existing_card')));
      expect(chosen, AccountSituation.existingUser);
    });

    testWidgets('situacion de la persona entra en 320px al 160 %', (
      tester,
    ) async {
      await expectNoOverflowAtSmallSize(
        tester,
        AccountSituationScreen(onSelectSituation: (_) {}),
      );
    });
  });

  group('StepResultScreen', () {
    testWidgets('centra el resultado sin header en el espacio disponible', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await _pump(
        tester,
        StepResultScreen(
          title: 'Identidad validada',
          message: 'La prueba de vida fue procesada exitosamente por SAIME.',
          actionLabel: 'Continuar',
          onAction: () {},
        ),
      );

      final panelCenter = tester.getRect(find.byType(ResultPanel)).center.dy;
      final actionsTop = tester.getRect(find.byType(BottomActionBar)).top;

      expect(panelCenter, closeTo(actionsTop / 2, 1));
    });

    testWidgets('sin header, la barra de estado va oscura sobre el fondo', (
      tester,
    ) async {
      // La pantalla anterior tenia encabezado de color y dejo la barra en
      // claro: sin pedir la oscura, la hora queda blanca sobre blanco.
      await _pump(
        tester,
        StepResultScreen(
          title: 'Identidad validada',
          actionLabel: 'Continuar',
          onAction: () {},
        ),
      );

      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(region.value.statusBarIconBrightness, Brightness.dark);
      expect(region.value.statusBarBrightness, Brightness.light);
    });
  });

  group('OtpVerificationScreen', () {
    Widget screen({required Future<String?> Function() onVerified}) =>
        OtpVerificationScreen(
          channel: ContactChannel.phone,
          destination: '0412-000-0001',
          onSubmitCode: demoOtpCheck(onVerified),
        );

    testWidgets('fuera del onboarding no muestra el paso', (tester) async {
      await _pump(
        tester,
        OtpVerificationScreen(
          channel: ContactChannel.email,
          destination: 'persona@ejemplo.test',
          showsStep: false,
          onSubmitCode: demoOtpCheck(() async => null),
        ),
      );

      expect(find.textContaining('Paso'), findsNothing);
    });

    testWidgets('el boton no se habilita hasta los seis digitos', (
      tester,
    ) async {
      await _pump(tester, screen(onVerified: () async => null));

      const verify = Key('otp_verify_button');
      expect(_isEnabled(tester, verify), isFalse);

      await tester.enterText(find.byKey(const Key('otp_field')), '12345');
      await tester.pump();
      expect(_isEnabled(tester, verify), isFalse);

      await tester.enterText(find.byKey(const Key('otp_field')), '123456');
      await tester.pump();
      expect(_isEnabled(tester, verify), isTrue);
    });

    testWidgets('un codigo incorrecto muestra el error y no verifica', (
      tester,
    ) async {
      var verified = false;
      await _pump(
        tester,
        screen(
          onVerified: () async {
            verified = true;
            return null;
          },
        ),
      );

      await tester.enterText(find.byKey(const Key('otp_field')), '654321');
      await tester.pump();
      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();

      // Es el estado que el diseno dibuja en la variante 9.2.
      expect(
        find.text('Código incorrecto — verifica e intenta de nuevo'),
        findsOneWidget,
      );
      expect(verified, isFalse);
    });

    testWidgets('el codigo correcto verifica y limpia el error previo', (
      tester,
    ) async {
      var verified = false;
      await _pump(
        tester,
        screen(
          onVerified: () async {
            verified = true;
            return null;
          },
        ),
      );

      await tester.enterText(find.byKey(const Key('otp_field')), '000000');
      await tester.pump();
      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Código incorrecto'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('otp_field')),
        OnboardingDemoSource.demoOtp,
      );
      await tester.pump();
      // Escribir de nuevo tiene que borrar el error anterior: dejarlo visible
      // mientras el usuario corrige el codigo es decirle que se equivoco antes
      // de que termine.
      expect(find.textContaining('Código incorrecto'), findsNothing);

      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();
      expect(verified, isTrue);
    });

    testWidgets('la ayuda de demo solo aparece con las ayudas activas', (
      tester,
    ) async {
      await _pump(tester, screen(onVerified: () async => null));
      expect(find.textContaining('Demo: use'), findsNothing);

      await _pump(
        tester,
        screen(onVerified: () async => null),
        demoHelpers: true,
      );
      expect(find.textContaining('Demo: use'), findsOneWidget);
    });

    testWidgets('si no se pudo guardar, lo dice sin culpar al codigo', (
      tester,
    ) async {
      // El codigo era correcto: fallo el padron. Decir "codigo incorrecto"
      // mandaria a la persona a reescribir algo que estaba bien.
      var attempts = 0;
      await _pump(
        tester,
        screen(
          onVerified: () async {
            attempts++;
            return attempts == 1 ? 'El padrón no respondió.' : null;
          },
        ),
      );

      await tester.enterText(
        find.byKey(const Key('otp_field')),
        OnboardingDemoSource.demoOtp,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();

      expect(find.text('El padrón no respondió.'), findsOneWidget);
      expect(find.textContaining('Código incorrecto'), findsNothing);
      expect(
        _isEnabled(tester, const Key('otp_verify_button')),
        isTrue,
        reason: 'el mismo boton reintenta el guardado',
      );

      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pumpAndSettle();

      expect(attempts, 2);
      expect(find.byKey(const Key('otp_save_error')), findsNothing);
    });

    testWidgets('mientras guarda, el boton sigue cargando', (tester) async {
      final saving = Completer<String?>();
      await _pump(tester, screen(onVerified: () => saving.future));

      await tester.enterText(
        find.byKey(const Key('otp_field')),
        OnboardingDemoSource.demoOtp,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('otp_verify_button')));
      await tester.pump(const Duration(milliseconds: 500));

      // Sin esto, un segundo toque mandaria otra escritura al padron.
      expect(_isEnabled(tester, const Key('otp_verify_button')), isFalse);

      saving.complete(null);
      await tester.pumpAndSettle();
    });
  });

  group('AddressFormScreen', () {
    late FakeAddressCatalogs catalogs;

    setUp(() => catalogs = FakeAddressCatalogs());

    Future<void> pumpForm(
      WidgetTester tester, {
      FiscalAddress address = const FiscalAddress(),
      ValueChanged<FiscalAddress>? onReview,
      bool showsStep = true,
      ProcessStep? process,
      VoidCallback? onConfirmed,
    }) => _pump(
      tester,
      AddressFormScreen(
        address: address,
        catalogs: catalogs,
        onReview: onReview ?? (_) {},
        showsStep: showsStep,
        process: process,
        onConfirmed: onConfirmed,
      ),
    );

    Future<void> choose(WidgetTester tester, String field, String label) =>
        chooseCatalogOption(tester, 'address_select_$field', label);

    String? selected(WidgetTester tester, String field) =>
        selectedCatalogCode(tester, 'address_select_$field');

    const step6 = ProcessStep(
      name: 'Registro de persona natural',
      step: 6,
      total: 7,
    );

    Future<void> fillAll(WidgetTester tester) async {
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'municipality', 'LIBERTADOR');
      await choose(tester, 'parish', 'PARROQUIA 01');
      await choose(tester, 'city', 'CIUDAD 01');
      await choose(tester, 'postalZone', '1001');
      await choose(tester, 'sectorType', 'URBANIZACION');
      await choose(tester, 'roadType', 'CALLE');
      await choose(tester, 'buildingType', 'CASA');
      await choose(tester, 'premisesType', 'NO APLICA');
      for (final (field, text) in const [
        ('sectorName', 'Los Jardines'),
        ('roadName', '9 Corta'),
        ('buildingName', 'Nro 278'),
      ]) {
        final finder = find.byKey(Key('address_field_$field'));
        await tester.ensureVisible(finder);
        await tester.enterText(
          find.descendant(of: finder, matching: find.byType(TextFormField)),
          text,
        );
      }
      await tester.pump();
    }

    testWidgets('v3: "¿Dónde vive?" y Continuar espera lo obligatorio', (
      tester,
    ) async {
      await pumpForm(tester, process: step6);

      expect(find.text('Paso 6 de 7'), findsOneWidget);
      expect(find.text('Domicilio'), findsOneWidget);
      expect(find.text('Será tu domicilio fiscal.'), findsOneWidget);
      final button = tester.widget<AppButton>(
        find.byKey(const Key('address_form_review')),
      );
      expect(button.label, 'Continuar');
      expect(button.onPressed, isNull);
    });

    testWidgets('v3: estado y municipio comparten fila desde 360 de ancho', (
      tester,
    ) async {
      await pumpForm(tester, process: step6);
      final state = tester.getTopLeft(
        find.byKey(const Key('address_select_state')),
      );
      final municipality = tester.getTopLeft(
        find.byKey(const Key('address_select_municipality')),
      );
      expect(state.dy, municipality.dy);
    });

    testWidgets('v3: Continuar confirma en el lugar y avisa a los 1,8 s', (
      tester,
    ) async {
      // Alto de sobra: el formulario completo entra entero y el boton queda
      // a la vista sin depender de las animaciones de desplazamiento.
      tester.view
        ..physicalSize = const Size(800, 2000)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      FiscalAddress? reviewed;
      var confirmed = 0;
      await pumpForm(
        tester,
        process: step6,
        onReview: (address) => reviewed = address,
        onConfirmed: () => confirmed++,
      );
      await fillAll(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pump();

      expect(reviewed?.hasRequiredFields, isTrue);
      expect(find.byType(AddressConfirmedCard), findsOneWidget);
      expect(find.text('Domicilio confirmado'), findsOneWidget);
      expect(
        tester
            .widget<IgnorePointer>(find.byKey(const Key('address_form_locked')))
            .ignoring,
        isTrue,
      );
      await tester.pump(const Duration(milliseconds: 1700));
      expect(confirmed, 0);
      await tester.pump(const Duration(milliseconds: 200));
      expect(confirmed, 1);
      await tester.pump(const Duration(seconds: 2));

      // Al volver con el atras, el formulario responde de nuevo.
      expect(find.byType(AddressConfirmedCard), findsNothing);
      expect(
        tester
            .widget<IgnorePointer>(find.byKey(const Key('address_form_locked')))
            .ignoring,
        isFalse,
      );
      expect(find.byKey(const Key('address_form_review')), findsOneWidget);
    });

    testWidgets('v3: al confirmar sube para mostrar el aviso', (tester) async {
      // Lo pidio Ezequiel: el boton queda al final, y el aviso verde aparece
      // arriba, fuera de la vista.
      await pumpForm(tester, process: step6, onConfirmed: () {});
      await fillAll(tester);
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('address_form_review'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(scroll.pixels, greaterThan(0));

      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(scroll.pixels, 0);
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('v3 a 320 con texto al 160 %: una columna y sin desbordes', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 640)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: AddressFormScreen(
            address: const FiscalAddress(),
            catalogs: catalogs,
            onReview: (_) {},
            process: step6,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final state = tester.getTopLeft(
        find.byKey(const Key('address_select_state')),
      );
      final municipality = tester.getTopLeft(
        find.byKey(const Key('address_select_municipality')),
      );
      expect(municipality.dy, greaterThan(state.dy));
    });

    testWidgets('los selectores arrancan vacios', (tester) async {
      await pumpForm(tester);

      for (final field in const [
        'state',
        'municipality',
        'parish',
        'city',
        'postalZone',
        'sectorType',
        'roadType',
        'buildingType',
        'premisesType',
      ]) {
        expect(selected(tester, field), isNull, reason: field);
      }
    });

    testWidgets('sin estado, municipio no se puede abrir', (tester) async {
      await pumpForm(tester);

      expect(
        catalogSelectEnabled(tester, 'address_select_municipality'),
        isFalse,
      );
      expect(catalogs.calls['municipios'], isNull);
    });

    testWidgets('cambiar el estado vacia todo lo que depende de el', (
      tester,
    ) async {
      await pumpForm(tester);
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'municipality', 'LIBERTADOR');
      await choose(tester, 'parish', 'PARROQUIA 01');
      await choose(tester, 'city', 'CIUDAD 01');
      await choose(tester, 'postalZone', '1001');

      await choose(tester, 'state', 'MIRANDA');

      expect(selected(tester, 'state'), '15');
      for (final field in const [
        'municipality',
        'parish',
        'city',
        'postalZone',
      ]) {
        expect(selected(tester, field), isNull, reason: field);
      }
      // Y las listas nuevas son las de Miranda.
      await openCatalogSelect(tester, 'address_select_municipality');
      expect(find.text('CHACAO'), findsWidgets);
      expect(find.text('LIBERTADOR'), findsNothing);
    });

    testWidgets('una respuesta tardia del estado viejo se descarta', (
      tester,
    ) async {
      await pumpForm(tester);
      catalogs.hold.add('municipios');

      // Mientras municipios esta retenido, su selector muestra un spinner y
      // `pumpAndSettle` no terminaria nunca: se avanza a pasos fijos.
      Future<void> pickState(String label) => chooseCatalogOption(
        tester,
        'address_select_state',
        label,
        settle: false,
      );

      await pickState('DISTRITO CAPITAL');
      await pickState('MIRANDA');

      // Llegan las dos respuestas, y la de Distrito Capital —la vieja— al
      // final: si se aceptara, pisaria la lista de Miranda.
      catalogs.release('municipios', newestFirst: true);
      await tester.pumpAndSettle();

      await openCatalogSelect(tester, 'address_select_municipality');
      expect(find.text('LIBERTADOR'), findsNothing);
      expect(find.text('CHACAO'), findsWidgets);
    });

    testWidgets('un catalogo caido ofrece reintentar y no bloquea el resto', (
      tester,
    ) async {
      catalogs.failing.add('tipos-vialidad');
      await pumpForm(tester);

      final retry = find.byKey(const Key('address_select_roadType_retry'));
      expect(retry, findsOneWidget);
      // El resto sigue usable.
      await choose(tester, 'state', 'DISTRITO CAPITAL');
      expect(selected(tester, 'state'), '01');

      catalogs.failing.remove('tipos-vialidad');
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(retry, findsNothing);
      await choose(tester, 'roadType', 'CALLE');
      expect(selected(tester, 'roadType'), '01');
    });

    testWidgets('no avanza sin los obligatorios', (tester) async {
      FiscalAddress? reviewed;
      await pumpForm(tester, onReview: (address) => reviewed = address);

      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pumpAndSettle();

      expect(reviewed, isNull);
      expect(find.text('Selecciona una opción.'), findsWidgets);
    });

    testWidgets('con "No aplica" no pide el nombre del local', (tester) async {
      await pumpForm(tester);

      await choose(tester, 'premisesType', 'NO APLICA');
      expect(find.byKey(const Key('address_field_premisesName')), findsNothing);

      await choose(tester, 'premisesType', 'APARTAMENTO');
      expect(
        find.byKey(const Key('address_field_premisesName')),
        findsOneWidget,
      );
    });

    testWidgets('al volver a editar conserva lo elegido y sus listas', (
      tester,
    ) async {
      const address = FiscalAddress(
        state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
        municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
        parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
        city: CatalogOption(code: '001', label: 'CIUDAD 01'),
        postalZone: CatalogOption(code: '1001', label: '1001'),
        roadName: '9 Corta',
      );
      await pumpForm(tester, address: address);

      expect(selected(tester, 'state'), '01');
      expect(selected(tester, 'municipality'), '01');
      expect(selected(tester, 'parish'), '10');
      expect(selected(tester, 'city'), '001');
      expect(selected(tester, 'postalZone'), '1001');
      // Lo precargado tambien se muestra en mayusculas.
      expect(find.text('9 CORTA'), findsOneWidget);
    });

    testWidgets('desde Perfil no muestra el paso del onboarding', (
      tester,
    ) async {
      await pumpForm(tester, showsStep: false);

      expect(find.textContaining('Paso 7'), findsNothing);
      expect(find.text('Datos del domicilio'), findsOneWidget);
    });

    testWidgets('lo precargado toma el texto del catalogo al enviarse', (
      tester,
    ) async {
      // Perfil precarga con el texto de la fila del padron; la revision tiene
      // que mostrar el del selector.
      FiscalAddress? reviewed;
      await pumpForm(
        tester,
        onReview: (address) => reviewed = address,
        address: const FiscalAddress(
          state: CatalogOption(code: '01', label: 'DTTO. CAPITAL'),
          municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
          parish: CatalogOption(code: '10', label: 'PARROQUIA 01'),
          city: CatalogOption(code: '001', label: 'CIUDAD 01'),
          postalZone: CatalogOption(code: '1001', label: '1001'),
          sectorType: CatalogOption(code: '01', label: '01'),
          sectorName: 'LOS JARDINES',
          roadType: CatalogOption(code: '01', label: 'CALLE'),
          roadName: '9 CORTA',
          buildingType: CatalogOption(code: '04', label: 'CASA'),
          buildingName: 'NRO 278',
          premisesType: CatalogOption.premisesNotApplicable,
        ),
      );

      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pumpAndSettle();

      expect(
        reviewed?.state,
        const CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
      );
      expect(
        reviewed?.sectorType,
        const CatalogOption(code: '01', label: 'URBANIZACION'),
      );
      expect(reviewed?.roadName, '9 CORTA');
    });

    testWidgets('completo, entrega el domicilio con codigos', (tester) async {
      FiscalAddress? reviewed;
      await pumpForm(tester, onReview: (address) => reviewed = address);

      await choose(tester, 'state', 'DISTRITO CAPITAL');
      await choose(tester, 'municipality', 'LIBERTADOR');
      await choose(tester, 'parish', 'PARROQUIA 01');
      await choose(tester, 'city', 'CIUDAD 01');
      await choose(tester, 'postalZone', '1001');
      await choose(tester, 'sectorType', 'URBANIZACION');
      await choose(tester, 'roadType', 'CALLE');
      await choose(tester, 'buildingType', 'CASA');
      await choose(tester, 'premisesType', 'NO APLICA');
      for (final (field, text) in const [
        ('sectorName', 'Los Jardines'),
        ('roadName', '9 Corta'),
        ('buildingName', 'Nro 278'),
      ]) {
        final finder = find.byKey(Key('address_field_$field'));
        await tester.ensureVisible(finder);
        await tester.enterText(
          find.descendant(of: finder, matching: find.byType(TextFormField)),
          text,
        );
      }
      await tester.tap(find.byKey(const Key('address_form_review')));
      await tester.pumpAndSettle();

      expect(reviewed?.hasRequiredFields, isTrue);
      expect(reviewed?.city?.code, '001');
      expect(reviewed?.postalZone?.code, '1001');
      // Lo tecleado en minusculas se entrega en mayusculas.
      expect(reviewed?.sectorName, 'LOS JARDINES');
      expect(reviewed?.roadName, '9 CORTA');
      expect(reviewed?.buildingName, 'NRO 278');
    });
  });
}
