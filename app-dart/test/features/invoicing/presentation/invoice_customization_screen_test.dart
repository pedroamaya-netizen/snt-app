import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/image_picker_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/invoice_logo.dart';
import 'package:seniat/features/invoicing/domain/entities/invoicing_module.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_logic.dart';
import 'package:seniat/features/invoicing/domain/invoice_logo_repository.dart';
import 'package:seniat/features/invoicing/presentation/invoice_logo_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/invoice_customization_screen.dart';

import '../../../support/logo_bytes.dart';
import '../../../support/navigation_bar.dart';
import '../../../support/tiny_png.dart';

class _MockLogos extends Mock implements InvoiceLogoRepository {}

class _MockDocuments extends Mock implements FiscalDocumentsRepository {}

class _FakePicker implements ImagePickerService {
  PickedImage? next;
  int calls = 0;

  @override
  Future<PickedImage?> pickImage() async {
    calls++;
    return next;
  }
}

late _MockLogos _logos;
late _MockDocuments _documents;
late _FakePicker _picker;

/// Los logos que la revision falsa da por muy claros, y los que reviso.
late Set<Uint8List> _lightLogos;
late List<Uint8List> _probed;

Future<bool> _fakeProbe(Uint8List bytes) async {
  _probed.add(bytes);
  return _lightLogos.contains(bytes);
}

final _stored = InvoiceLogo(bytes: kTinyPng, contentType: 'image/png');

Future<void> _pump(
  WidgetTester tester, {
  bool hasLogo = true,
  Size size = const Size(400, 1200),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  when(() => _documents.module()).thenAnswer(
    (_) async => Success(
      InvoicingModule(
        taxId: 'J403456789',
        certificateStatus: CertificateStatus.active,
        actions: const {},
        hasLogo: hasLogo,
      ),
    ),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        invoiceLogoRepositoryProvider.overrideWithValue(_logos),
        fiscalDocumentsRepositoryProvider.overrideWithValue(_documents),
        imagePickerServiceProvider.overrideWithValue(_picker),
        invoicingAccountProvider.overrideWithValue(
          const InvoicingAccount(taxId: 'J403456789', name: 'Ana'),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: child!,
        ),
        home: const InvoiceCustomizationScreen(
          onBack: _noop,
          lightnessProbe: _fakeProbe,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _noop() {}

/// Deja vencer el aviso emergente para que no quede un timer.
Future<void> _settleToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(Uint8List(0)));

  setUp(() {
    _logos = _MockLogos();
    _documents = _MockDocuments();
    _picker = _FakePicker();
    _lightLogos = Set.identity();
    _probed = [];
    when(() => _logos.logo()).thenAnswer((_) async => Success(_stored));
  });

  testWidgets('without logo explains it and offers to choose one', (
    tester,
  ) async {
    await _pump(tester, hasLogo: false);

    expect(find.text('Personalización de la factura'), findsOneWidget);
    expect(find.byKey(const Key('customization_empty')), findsOneWidget);
    expect(find.text('Elegir imagen'), findsOneWidget);
    expect(find.byKey(const Key('customization_remove')), findsNothing);
    verifyNever(() => _logos.logo());
  });

  testWidgets('with logo shows the preview, replace and remove', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byKey(const Key('customization_preview')), findsOneWidget);
    expect(find.byKey(const Key('customization_image')), findsOneWidget);
    expect(find.text('Reemplazar el logo'), findsOneWidget);
    expect(find.byKey(const Key('customization_remove')), findsOneWidget);
  });

  testWidgets('choosing an image uploads it and shows it', (tester) async {
    await _pump(tester, hasLogo: false);
    _picker.next = PickedImage(bytes: kTinyPng, name: 'logo.png');
    when(() => _logos.upload(any())).thenAnswer((_) async => Success(_stored));

    await tester.tap(find.byKey(const Key('customization_pick')));
    await tester.pumpAndSettle();

    verify(() => _logos.upload(kTinyPng)).called(1);
    expect(find.byKey(const Key('customization_preview')), findsOneWidget);
    expect(find.text('Logo guardado'), findsOneWidget);
    await _settleToast(tester);
  });

  testWidgets('closing the picker does nothing', (tester) async {
    await _pump(tester, hasLogo: false);

    await tester.tap(find.byKey(const Key('customization_pick')));
    await tester.pumpAndSettle();

    expect(_picker.calls, 1);
    verifyNever(() => _logos.upload(any()));
  });

  testWidgets('a file that is too wide is refused without uploading', (
    tester,
  ) async {
    await _pump(tester, hasLogo: false);
    _picker.next = PickedImage(bytes: pngHeader(5000, 10), name: 'x.png');

    await tester.tap(find.byKey(const Key('customization_pick')));
    await tester.pumpAndSettle();

    expect(find.text(logoTooWideMessage), findsOneWidget);
    verifyNever(() => _logos.upload(any()));
  });

  testWidgets('a rejection of the core is shown', (tester) async {
    await _pump(tester, hasLogo: false);
    _picker.next = PickedImage(bytes: kTinyPng, name: 'logo.png');
    when(() => _logos.upload(any())).thenAnswer(
      (_) async => const Error(
        ValidationFailure(message: 'Muy grande', code: logoTooLargeCode),
      ),
    );

    await tester.tap(find.byKey(const Key('customization_pick')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('customization_error')), findsOneWidget);
    expect(find.text('Muy grande'), findsOneWidget);
  });

  testWidgets('remove asks first; cancel keeps the logo', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('customization_remove')));
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar tu logo?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('customization_remove_cancel')));
    await tester.pumpAndSettle();

    verifyNever(() => _logos.delete());
    expect(find.byKey(const Key('customization_preview')), findsOneWidget);
  });

  testWidgets('confirming removes the logo', (tester) async {
    await _pump(tester);
    when(() => _logos.delete()).thenAnswer((_) async => const Success(null));

    await tester.tap(find.byKey(const Key('customization_remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customization_remove_confirm')));
    await tester.pumpAndSettle();

    verify(() => _logos.delete()).called(1);
    expect(find.byKey(const Key('customization_empty')), findsOneWidget);
    expect(find.text('Logo quitado'), findsOneWidget);
    await _settleToast(tester);
  });

  testWidgets('a failed removal stays in the sheet with its error', (
    tester,
  ) async {
    await _pump(tester);
    when(
      () => _logos.delete(),
    ).thenAnswer((_) async => const Error(NetworkFailure()));

    await tester.tap(find.byKey(const Key('customization_remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('customization_remove_confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('customization_remove_error')), findsOneWidget);
  });

  testWidgets('a load error offers to retry', (tester) async {
    when(
      () => _logos.logo(),
    ).thenAnswer((_) async => const Error(NetworkFailure()));
    await _pump(tester);

    expect(find.byKey(const Key('customization_load_error')), findsOneWidget);
    when(() => _logos.logo()).thenAnswer((_) async => Success(_stored));
    await tester.tap(find.byKey(const Key('customization_retry')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('customization_preview')), findsOneWidget);
  });

  group('logo muy claro', () {
    final white = Uint8List.fromList([...kTinyPng]);
    final whiteLogo = InvoiceLogo(bytes: white, contentType: 'image/png');

    Finder warning() => find.byKey(const Key('customization_too_light'));

    testWidgets('a dark logo shows both backgrounds and no warning', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Así sale en tu factura'), findsOneWidget);
      expect(find.text('Sobre fondo oscuro'), findsOneWidget);
      expect(find.byKey(const Key('customization_image')), findsOneWidget);
      expect(find.byKey(const Key('customization_image_dark')), findsOneWidget);
      expect(_probed, [kTinyPng]);
      expect(warning(), findsNothing);
    });

    testWidgets('a saved light logo warns when the screen opens', (
      tester,
    ) async {
      _lightLogos.add(white);
      when(() => _logos.logo()).thenAnswer((_) async => Success(whiteLogo));
      await _pump(tester);

      expect(warning(), findsOneWidget);
      expect(find.text(logoTooLightMessage), findsOneWidget);
      expect(
        logoTooLightMessage,
        'Tu logo es muy claro: sobre el papel blanco de la factura casi no '
        'se verá. Usa una versión oscura o con fondo de color.',
      );
    });

    testWidgets('choosing a light logo warns and still uploads it', (
      tester,
    ) async {
      _lightLogos.add(white);
      await _pump(tester);
      expect(warning(), findsNothing);
      _picker.next = PickedImage(bytes: white, name: 'blanco.png');
      when(
        () => _logos.upload(any()),
      ).thenAnswer((_) async => Success(whiteLogo));

      await tester.tap(find.byKey(const Key('customization_pick')));
      await tester.pumpAndSettle();

      verify(() => _logos.upload(white)).called(1);
      expect(warning(), findsOneWidget);
      await _settleToast(tester);
    });

    testWidgets('replacing it with a dark logo removes the warning', (
      tester,
    ) async {
      _lightLogos.add(white);
      when(() => _logos.logo()).thenAnswer((_) async => Success(whiteLogo));
      await _pump(tester);
      _picker.next = PickedImage(bytes: kTinyPng, name: 'logo.png');
      when(
        () => _logos.upload(any()),
      ).thenAnswer((_) async => Success(_stored));

      await tester.tap(find.byKey(const Key('customization_pick')));
      await tester.pumpAndSettle();

      expect(warning(), findsNothing);
      await _settleToast(tester);
    });

    testWidgets('a rejected light logo does not leave the warning', (
      tester,
    ) async {
      _lightLogos.add(white);
      await _pump(tester);
      _picker.next = PickedImage(bytes: white, name: 'blanco.png');
      when(() => _logos.upload(any())).thenAnswer(
        (_) async => const Error(
          ValidationFailure(message: 'Muy grande', code: logoTooLargeCode),
        ),
      );

      await tester.tap(find.byKey(const Key('customization_pick')));
      await tester.pumpAndSettle();

      expect(find.text('Muy grande'), findsOneWidget);
      expect(warning(), findsNothing);
    });

    testWidgets('on a narrow screen the backgrounds stack', (tester) async {
      await _pump(tester, size: const Size(320, 900), textScale: 1.6);

      final light = tester.getTopLeft(
        find.byKey(const Key('customization_preview_light')),
      );
      final dark = tester.getTopLeft(
        find.byKey(const Key('customization_preview_dark')),
      );
      expect(dark.dy, greaterThan(light.dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('on a wide screen they go side by side', (tester) async {
      await _pump(tester);

      final light = tester.getTopLeft(
        find.byKey(const Key('customization_preview_light')),
      );
      final dark = tester.getTopLeft(
        find.byKey(const Key('customization_preview_dark')),
      );
      expect(dark.dy, light.dy);
      expect(dark.dx, greaterThan(light.dx));
    });
  });

  group('responsive', () {
    testWidgets('320px and text at 160% clear the navigation bar', (
      tester,
    ) async {
      simulateNavigationBar(tester);
      await _pump(tester, size: const Size(320, 640), textScale: 1.6);

      expect(tester.takeException(), isNull);
      expectListsClearNavigationBar(tester);
    });
  });
}
