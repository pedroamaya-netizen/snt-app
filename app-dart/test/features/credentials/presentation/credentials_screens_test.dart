import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/file_share_service.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/data/credentials_repository_impl.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';
import 'package:seniat/features/credentials/presentation/credentials_providers.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';

import '../../../support/in_memory_secure_storage.dart';
import '../../../support/navigation_bar.dart';

const String _companyRif = DemoCredentialsRepository.knownCompanyRif;

Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  ActiveProfile profile = const PersonalProfile(),
  double textScale = 1,
  Size? surfaceSize,
  CredentialsRepository? repository,
  FileShareService? shareService,
  bool settle = true,
}) async {
  if (surfaceSize != null) {
    tester.view.physicalSize = surfaceSize;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  final container = ProviderContainer(
    overrides: [
      secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
      credentialsRepositoryProvider.overrideWithValue(
        repository ?? const DemoCredentialsRepository(latency: Duration.zero),
      ),
      fileShareServiceProvider.overrideWithValue(
        shareService ?? _RecordingShareService(),
      ),
    ],
  );
  addTearDown(container.dispose);

  if (profile is CompanyProfileSelection) {
    container.read(activeProfileProvider.notifier).debugProfile =
        CompanyProfileSelection(profile.rif);
  }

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
        home: screen,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();

  return container;
}

/// Comprobante con numero y firma: lleva QR.
final TaxIdReceipt _signedReceipt = CredentialsDemoSource.personalReceipt
    .copyWith(authorizedSignature: '1268486930-NVF');

/// Devuelve siempre [receipt].
class _FixedRepository implements CredentialsRepository {
  const _FixedRepository(this.receipt);

  final TaxIdReceipt receipt;

  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async =>
      Success(receipt);
}

/// Cuenta las cargas del comprobante y puede fallar a pedido.
class _CountingRepository implements CredentialsRepository {
  int receiptCalls = 0;
  Failure? failure;

  static const _demo = DemoCredentialsRepository(latency: Duration.zero);

  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    receiptCalls++;
    final failure = this.failure;
    if (failure != null) return Error(failure);
    return _demo.taxIdReceipt(profile);
  }
}

/// Registra lo que se manda a la hoja de compartir. Si [pending] esta puesto,
/// no termina hasta que se complete; si [failure] esta puesto, falla con eso.
class _RecordingShareService implements FileShareService {
  final calls = <({Uint8List bytes, String fileName, String mimeType})>[];
  final origins = <Rect>[];
  Completer<void>? pending;
  Exception? failure;

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    required Rect origin,
  }) async {
    calls.add((bytes: bytes, fileName: fileName, mimeType: mimeType));
    origins.add(origin);
    final failure = this.failure;
    if (failure != null) throw failure;
    await pending?.future;
  }

  @override
  Future<void> shareText({
    required String title,
    required String text,
    Rect? origin,
  }) async {}
}

/// Toca "Descargar" y espera, en tiempo real, a que el PDF llegue a la hoja
/// de compartir: dibujar el documento y decodificar el logo no corren en el
/// reloj falso de los tests.
Future<void> _download(
  WidgetTester tester,
  _RecordingShareService share, {
  int expectedCalls = 1,
}) async {
  await tester.runAsync(() async {
    await tester.tap(find.byKey(const Key('tax_id_download_button')));
    for (var i = 0; i < 100 && share.calls.length < expectedCalls; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  });
  await tester.pump();
}

void main() {
  group('TaxIdReceiptScreen', () {
    testWidgets('el titulo es Datos personales y RIF, con Actualizar RIF y '
        'Descargar', (tester) async {
      await pumpScreen(tester, const TaxIdReceiptScreen());

      expect(find.text('Datos personales y RIF'), findsOneWidget);
      expect(find.text('Actualizar RIF'), findsOneWidget);
      expect(find.text('Descargar'), findsOneWidget);
      expect(find.byKey(const Key('tax_id_update_notice')), findsNothing);
    });

    testWidgets('mientras carga, los dos botones quedan apagados', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(onUpdate: () async => null),
        repository: const DemoCredentialsRepository(
          latency: Duration(seconds: 1),
        ),
        settle: false,
      );
      await tester.pump();

      expect(find.text('Cargando información del RIF'), findsOneWidget);
      for (final key in ['tax_id_update_button', 'tax_id_download_button']) {
        expect(
          tester.widget<AppButton>(find.byKey(Key(key))).onPressed,
          isNull,
        );
      }
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('la gerencia regional sale como la unidad de adscripcion '
        'del PDF: unidad / sede', (tester) async {
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        repository: _FixedRepository(
          _signedReceipt.copyWith(
            regionalOffice: 'GERENCIA REGIONAL DE TRIBUTOS INTERNOS',
            regionalHeadquarters: 'SEDE CARACAS',
          ),
        ),
        surfaceSize: const Size(400, 2400),
      );

      expect(
        find.text('GERENCIA REGIONAL DE TRIBUTOS INTERNOS / SEDE CARACAS'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('la credencial lleva el RIF, el nombre, el comprobante y el '
        'QR', (tester) async {
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        repository: _FixedRepository(
          _signedReceipt.copyWith(taxId: 'V-26799188-6'),
        ),
      );

      final credential = find.byKey(const Key('tax_id_credential'));
      Finder inside(String text) =>
          find.descendant(of: credential, matching: find.text(text));
      expect(inside('Registro de Información Fiscal'), findsOneWidget);
      expect(inside('V267991886'), findsOneWidget);
      expect(inside('V-26799188-6'), findsNothing);
      expect(inside('Mariana Salas'), findsOneWidget);
      expect(
        inside('Comprobante de RIF, emitido el 12/03/2024'),
        findsOneWidget,
      );
      expect(inside('N.º RIF-PN-2026-001234'), findsOneWidget);
      expect(
        find.descendant(
          of: credential,
          matching: find.bySemanticsLabel(
            'Código QR de verificación del comprobante',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sin firma la credencial no lleva QR', (tester) async {
      await pumpScreen(tester, const TaxIdReceiptScreen());

      expect(
        find.bySemanticsLabel('Código QR de verificación del comprobante'),
        findsNothing,
      );
    });

    testWidgets('muestra datos fiscales, domicilio, actividad CIIU y la nota '
        'de autenticidad', (tester) async {
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        surfaceSize: const Size(400, 2400),
      );

      for (final (label, value) in [
        ('Cédula de identidad', 'V00000001'),
        ('Tipo de contribuyente', 'CONTRIBUYENTE ORDINARIO'),
        ('Clase IVA', 'Contribuyente Ordinario del IVA'),
        ('Estado civil', 'Soltera'),
        ('Cierre fiscal', '31/Diciembre'),
      ]) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(value), findsWidgets);
      }
      expect(find.text('Domicilio fiscal'), findsOneWidget);
      expect(find.text('CARACAS, MUNICIPIO LIBERTADOR'), findsOneWidget);
      expect(
        find.text('Actividad económica principal (CIIU)'),
        findsOneWidget,
      );
      expect(
        find.text(
          '4719 — Comercio al por menor en establecimientos no '
          'especializados',
        ),
        findsOneWidget,
      );
      expect(find.text('Nota de autenticidad'), findsOneWidget);
      // La frase del diseno (INI-23), no la del PDF.
      expect(
        find.textContaining(
          'Este comprobante es informativo. Su validez se verifica con el '
          'código QR',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('en empresa vinculada: datos de la empresa y sin actualizar', (
      tester,
    ) async {
      var opened = 0;
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(
          onUpdate: () async {
            opened++;
            return null;
          },
        ),
        profile: const CompanyProfileSelection(_companyRif),
      );

      expect(find.text('Datos de la empresa y RIF'), findsOneWidget);
      expect(find.text('Inversiones Orinoco Digital, C.A.'), findsOneWidget);
      expect(find.text('J000000022'), findsOneWidget);
      expect(find.text('J-00000002-2'), findsNothing);
      expect(find.text('Registro mercantil'), findsOneWidget);
      expect(find.textContaining('Mariana'), findsNothing);
      // La empresa de demo no tiene clase IVA: no se inventa ni se rotula.
      expect(find.text('Clase IVA'), findsNothing);
      expect(find.byKey(const Key('tax_id_update_notice')), findsOneWidget);

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();
      expect(opened, 0);
    });

    testWidgets('al volver de actualizar con exito, recarga', (tester) async {
      final repository = _CountingRepository();
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(onUpdate: () async => true),
        repository: repository,
      );
      expect(repository.receiptCalls, 1);

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();

      expect(repository.receiptCalls, 2);
    });

    testWidgets('al volver sin cambios, no recarga', (tester) async {
      final repository = _CountingRepository();
      await pumpScreen(
        tester,
        TaxIdReceiptScreen(onUpdate: () async => null),
        repository: repository,
      );

      await tester.tap(find.byKey(const Key('tax_id_update_button')));
      await tester.pumpAndSettle();

      expect(repository.receiptCalls, 1);
    });

    testWidgets('descargar comparte el comprobante en PDF', (tester) async {
      final share = _RecordingShareService();
      await pumpScreen(tester, const TaxIdReceiptScreen(), shareService: share);

      await _download(tester, share);

      expect(share.calls, hasLength(1));
      final call = share.calls.single;
      expect(call.fileName, 'comprobante-rif-V000000010.pdf');
      expect(call.mimeType, 'application/pdf');
      expect(latin1.decode(call.bytes.sublist(0, 5)), '%PDF-');
      // En iPad la hoja sale del boton: sin origen, la app se cae.
      final button = tester.getRect(
        find.byKey(const Key('tax_id_download_button')),
      );
      expect(share.origins.single, button);
    });

    testWidgets('dos toques seguidos arman un solo PDF', (tester) async {
      // El segundo toque llega antes de que el boton se redibuje
      // deshabilitado: la pantalla tiene que ignorarlo igual.
      final share = _RecordingShareService();
      await pumpScreen(tester, const TaxIdReceiptScreen(), shareService: share);
      final button = find.byKey(const Key('tax_id_download_button'));

      await tester.runAsync(() async {
        await tester.tap(button);
        await tester.tap(button);
        await Future<void>.delayed(const Duration(seconds: 1));
      });

      expect(share.calls, hasLength(1));
    });

    testWidgets('con la hoja abierta, el boton ya no espera', (tester) async {
      // En iPad la hoja es un popover al lado del boton: un spinner ahi
      // parece que la app sigue trabajando.
      final share = _RecordingShareService()..pending = Completer<void>();
      await pumpScreen(tester, const TaxIdReceiptScreen(), shareService: share);

      await _download(tester, share);

      expect(share.calls, hasLength(1));
      expect(
        find.descendant(
          of: find.byKey(const Key('tax_id_download_button')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      share.pending!.complete();
    });

    testWidgets('si no se puede compartir, lo dice y lo reporta', (
      tester,
    ) async {
      final share = _RecordingShareService()
        ..failure = PlatformException(code: 'unavailable');
      await pumpScreen(tester, const TaxIdReceiptScreen(), shareService: share);

      await _download(tester, share);

      expect(tester.takeException(), isA<PlatformException>());
      expect(find.text('No fue posible generar el PDF'), findsOneWidget);
      expect(find.text('Intenta de nuevo.'), findsOneWidget);
    });

    testWidgets('un error del servicio dice lo que paso', (tester) async {
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        repository: _CountingRepository()
          ..failure = const UnknownFailure(message: 'El padrón no respondió.'),
      );

      expect(find.text('El padrón no respondió.'), findsOneWidget);
      expect(
        find.text('Verifica tu conexión e intenta nuevamente.'),
        findsNothing,
      );
    });

    testWidgets('un error ofrece reintentar', (tester) async {
      final repository = _CountingRepository()
        ..failure = const NetworkFailure();
      await pumpScreen(
        tester,
        const TaxIdReceiptScreen(),
        repository: repository,
      );

      expect(
        find.text('No fue posible cargar la información del RIF'),
        findsOneWidget,
      );
      // Sin red, el texto del diseno (INI-24).
      expect(
        find.text('Verifica tu conexión e intenta nuevamente.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppButton>(find.byKey(const Key('tax_id_download_button')))
            .onPressed,
        isNull,
      );

      repository.failure = null;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tax_id_credential')), findsOneWidget);
    });
  });

  group('responsive', () {
    const cases = <String, (Widget, ActiveProfile)>{
      'Comprobante personal': (TaxIdReceiptScreen(), PersonalProfile()),
      'Comprobante de empresa': (
        TaxIdReceiptScreen(),
        CompanyProfileSelection(_companyRif),
      ),
    };

    for (final entry in cases.entries) {
      testWidgets('${entry.key} entra en 320px con tipografía al 160%', (
        tester,
      ) async {
        await pumpScreen(
          tester,
          entry.value.$1,
          profile: entry.value.$2,
          textScale: 1.6,
          surfaceSize: const Size(320, 900),
        );

        expect(tester.takeException(), isNull);
      });
    }

    for (final entry in cases.entries) {
      testWidgets('${entry.key} no queda bajo la barra de navegación', (
        tester,
      ) async {
        simulateNavigationBar(tester);
        await pumpScreen(
          tester,
          entry.value.$1,
          profile: entry.value.$2,
          surfaceSize: const Size(360, 640),
        );

        expectListsClearNavigationBar(tester);
      });
    }
  });
}
