import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/catalog_select_field.dart';
import 'package:seniat/core/widgets/fiscal_address_fields.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';
import 'package:seniat/features/profile/presentation/screens/rif_update_screen.dart';

import '../../../support/fake_address_catalogs.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockProfile extends Mock implements ProfileRepository {}

/// Escrituras en memoria: registra cada una y puede fallar por dato.
class _Writes implements TaxpayerUpdateRepository {
  // La parroquia 10 se llama distinto que en el catalogo falso: asi se ve
  // que un rotulo distinto no cuenta como cambio de domicilio.
  FiscalAddress? saved = const FiscalAddress(
    state: CatalogOption(code: '01', label: 'DISTRITO CAPITAL'),
    municipality: CatalogOption(code: '01', label: 'LIBERTADOR'),
    parish: CatalogOption(code: '10', label: 'LA CANDELARIA'),
    city: CatalogOption(code: '001', label: 'CIUDAD 01'),
    postalZone: CatalogOption(code: '1001', label: '1001'),
    sectorType: CatalogOption(code: '01', label: 'URBANIZACION'),
    sectorName: 'LOS JARDINES',
    roadType: CatalogOption(code: '01', label: 'CALLE'),
    roadName: '9 CORTA',
    buildingType: CatalogOption(code: '04', label: 'CASA'),
    buildingName: 'NRO 278',
    premisesType: CatalogOption.premisesNotApplicable,
  );

  final addresses = <FiscalAddress>[];
  Failure? addressFailure;

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => Success(saved);

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    addresses.add(address);
    final failure = addressFailure;
    return failure == null ? const Success(null) : Error(failure);
  }
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required _Writes writes,
  UserProfile profile = ProfileDemoSource.profile,
  double textScale = 1,
  Size? surfaceSize,
  bool startWithAddress = false,
  String? blockedMessage,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final repository = _MockProfile();
  when(repository.profile).thenAnswer((_) async => Success(profile));

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      profileRepositoryProvider.overrideWithValue(repository),
      profileAddressRepositoryProvider.overrideWithValue(writes),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: RifUpdateScreen(
          catalogs: FakeAddressCatalogs(),
          startWithAddress: startWithAddress,
          blockedMessage: blockedMessage,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _continue(WidgetTester tester) async {
  final button = find.byKey(const Key('rif_update_continue'));
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester) async {
  final button = find.byKey(const Key('rif_update_send'));
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(TextFormField),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

void main() {
  testWidgets('con blockedMessage muestra el motivo y no el asistente', (
    tester,
  ) async {
    const message =
        'Tu cargo en la empresa no permite cambiar sus datos ni registrar '
        'sucursales.';
    await _pump(tester, writes: _Writes(), blockedMessage: message);

    expect(find.byKey(const Key('rif_update_blocked')), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    expect(find.text('Paso 1 de 3'), findsNothing);
    expect(find.byKey(const Key('rif_update_continue')), findsNothing);
  });

  testWidgets('paso 1: datos fiscales y domicilio actuales, de solo lectura', (
    tester,
  ) async {
    await _pump(tester, writes: _Writes());

    expect(find.text('Actualizar RIF'), findsOneWidget);
    expect(find.text('Paso 1 de 3'), findsOneWidget);
    expect(find.text('Datos actuales'), findsOneWidget);
    expect(find.text('Información fiscal'), findsOneWidget);
    expect(find.text('Dirección fiscal'), findsOneWidget);
    expect(find.text('maria***@ejemplo.test'), findsOneWidget);
    expect(find.text('31/Diciembre'), findsOneWidget);
    expect(find.text('Cargas familiares'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    // Textos y filas del diseno del 21/11 (INI-27).
    expect(find.text('Presiona para actualizar algún dato.'), findsOneWidget);
    expect(find.text('Nombre(s)'), findsOneWidget);
    expect(find.text('Mariana'), findsOneWidget);
    expect(find.text('Apellido(s)'), findsOneWidget);
    expect(find.text('Salas'), findsOneWidget);
    expect(find.text('Ciudad y estado'), findsOneWidget);
    expect(find.text('CIUDAD 01, DISTRITO CAPITAL'), findsOneWidget);
  });

  testWidgets('paso 1: un correo no registrado se muestra tal cual', (
    tester,
  ) async {
    await _pump(
      tester,
      writes: _Writes(),
      profile: ProfileDemoSource.profile.copyWith(email: 'No registrado'),
    );

    expect(find.text('No registrado'), findsOneWidget);
  });

  testWidgets('paso 2: solo ofrece la direccion fiscal', (tester) async {
    // El correo y el telefono no se cambian sin un codigo que confirme el dato
    // nuevo, y el backend no lo pide.
    await _pump(tester, writes: _Writes());
    await _continue(tester);

    expect(find.text('Paso 2 de 3'), findsOneWidget);
    expect(find.byType(FiscalAddressFields), findsOneWidget);
    expect(find.byKey(const Key('rif_update_email_field')), findsNothing);
    expect(find.byKey(const Key('rif_update_phone_field')), findsNothing);
  });

  testWidgets('paso 2: el mismo domicilio con otro rotulo no es un cambio', (
    tester,
  ) async {
    final writes = _Writes();
    await _pump(tester, writes: writes);
    await _continue(tester);
    await _continue(tester);

    expect(
      find.text(
        'Modifica al menos un dato de la dirección fiscal para continuar.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cambios solicitados'), findsNothing);
  });

  testWidgets('desde Domicilios llega directo al paso 2', (tester) async {
    await _pump(tester, writes: _Writes(), startWithAddress: true);

    expect(find.text('Paso 2 de 3'), findsOneWidget);
    expect(find.byType(FiscalAddressFields), findsOneWidget);
  });

  testWidgets('paso 3: cada cambio con Valor anterior y Valor nuevo', (
    tester,
  ) async {
    final writes = _Writes();
    await _pump(tester, writes: writes);
    await _continue(tester);
    await _enter(tester, 'address_field_roadName', '10 CORTA');
    await _continue(tester);

    expect(find.text('Paso 3 de 3'), findsOneWidget);
    expect(find.text('Confirmación'), findsOneWidget);
    expect(find.text('Revisa los cambios antes de confirmar'), findsOneWidget);
    expect(find.text('Vialidad'), findsOneWidget);
    expect(find.text('Valor anterior'), findsOneWidget);
    expect(find.text('CALLE 9 CORTA'), findsOneWidget);
    expect(find.text('CALLE 10 CORTA'), findsOneWidget);
    // Confirmar es el paso que escribe, no el de llegar aqui.
    expect(writes.addresses, isEmpty);
  });

  testWidgets('un fallo al enviar muestra el error y el boton dice '
      'Reintentar', (tester) async {
    final writes = _Writes()
      ..addressFailure = const ServerFailure(statusCode: 503, message: 'caido');
    await _pump(tester, writes: writes);
    await _continue(tester);
    await _enter(tester, 'address_field_roadName', '10 CORTA');
    await _continue(tester);
    await _send(tester);

    expect(find.text('No fue posible enviar la solicitud'), findsOneWidget);
    expect(find.text('Cambios solicitados'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    writes.addressFailure = null;
    await _send(tester);

    expect(writes.addresses, hasLength(2));
    expect(find.text('Actualización enviada'), findsOneWidget);
  });

  testWidgets('todo guardado: Actualización enviada con Volver al inicio', (
    tester,
  ) async {
    final writes = _Writes();
    await _pump(tester, writes: writes);
    await _continue(tester);
    await _enter(tester, 'address_field_roadName', '10 CORTA');
    await _continue(tester);
    await _send(tester);

    expect(writes.addresses.single.roadName, '10 CORTA');
    expect(find.text('Actualización enviada'), findsOneWidget);
    expect(find.text('Volver al inicio'), findsOneWidget);
    expect(find.textContaining('N.º de solicitud'), findsNothing);
  });

  for (final step in [1, 2]) {
    testWidgets('paso $step entra en 320px con tipografía al 160%', (
      tester,
    ) async {
      await _pump(
        tester,
        writes: _Writes(),
        textScale: 1.6,
        surfaceSize: const Size(320, 900),
      );
      if (step == 2) await _continue(tester);

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('paso 1: sin domicilio fiscal lo dice y deja seguir', (
    tester,
  ) async {
    await _pump(tester, writes: _Writes()..saved = null);

    expect(find.byKey(const Key('rif_update_no_address')), findsOneWidget);
    final next = tester.widget<AppButton>(
      find.byKey(const Key('rif_update_continue')),
    );
    expect(next.onPressed, isNotNull);
  });

  testWidgets('sin domicilio: el paso 2 arranca vacio y no deja seguir '
      'sin completarlo', (tester) async {
    final writes = _Writes()..saved = null;
    await _pump(tester, writes: writes, startWithAddress: true);

    expect(find.text('Paso 2 de 3'), findsOneWidget);
    expect(
      find.text('Escribe la dirección de tu domicilio fiscal.'),
      findsOneWidget,
    );
    await _continue(tester);

    expect(find.text('Paso 2 de 3'), findsOneWidget);
    expect(find.text('Cambios solicitados'), findsNothing);
    expect(writes.addresses, isEmpty);
  });

  testWidgets('sin domicilio: lo registra con No registrado como valor '
      'anterior', (tester) async {
    final writes = _Writes()..saved = null;
    await _pump(tester, writes: writes, startWithAddress: true);
    await _fillAddress(tester);
    await _continue(tester);

    expect(find.text('Paso 3 de 3'), findsOneWidget);
    expect(find.text('No registrado'), findsWidgets);
    await _send(tester);

    expect(writes.addresses.single.roadName, 'LIBERTADOR');
    expect(find.text('Actualización enviada'), findsOneWidget);
  });
}

/// Elige la primera opcion del selector [name] del domicilio (la ultima en
/// el local, que asi aplica).
Future<void> _choose(WidgetTester tester, String name) async {
  final select = tester
      .widgetList<CatalogSelectField>(find.byType(CatalogSelectField))
      .firstWhere((field) => field.fieldKey == 'address_select_$name');
  final options = select.options!;
  select.onChanged!(name == 'premisesType' ? options.last : options.first);
  await tester.pumpAndSettle();
}

/// Llena el domicilio entero, desde el formulario vacio.
Future<void> _fillAddress(WidgetTester tester) async {
  for (final name in [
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
    await _choose(tester, name);
  }
  await _enter(tester, 'address_field_sectorName', 'EL RECREO');
  await _enter(tester, 'address_field_roadName', 'LIBERTADOR');
  await _enter(tester, 'address_field_buildingName', 'TORRE B');
  await _enter(tester, 'address_field_premisesName', 'OFICINA 4-B');
}
