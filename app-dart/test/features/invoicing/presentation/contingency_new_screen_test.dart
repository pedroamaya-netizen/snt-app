import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/contingency_notifier.dart';
import 'package:seniat/features/invoicing/presentation/contingency_registration_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/screens/contingency_new_screen.dart';

import '../../../support/tiny_png.dart';
import '../contingency_test_support.dart';

class _Biometrics implements BiometricService {
  bool ok = true;
  int asked = 0;

  @override
  Future<BiometricAvailability> availability() async =>
      BiometricAvailability.available;

  @override
  Future<BiometricAuthResult> authenticate({required String reason}) async {
    asked++;
    return ok ? const BiometricConfirmed() : const BiometricCancelled();
  }
}

void main() {
  late FakeContingencyRepository repository;
  late _Biometrics biometrics;
  late ProviderContainer container;
  late List<String> viewed;
  late List<String> registered;
  late int backs;

  setUp(() {
    repository = FakeContingencyRepository();
    biometrics = _Biometrics();
    viewed = [];
    registered = [];
    backs = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    bool demo = false,
    Size size = const Size(400, 4000),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        contingencyRepositoryProvider.overrideWithValue(repository),
        biometricServiceProvider.overrideWithValue(biometrics),
        demoHelpersEnabledProvider.overrideWithValue(demo),
        invoicingAccountProvider.overrideWithValue(contingencyAccount),
        cameraFacadeFactoryProvider.overrideWithValue(FakeCameraFacade.new),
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
          home: ContingencyNewScreen(
            now: () => DateTime(2026, 11, 16, 10),
            onBack: () => backs++,
            onDocument: viewed.add,
            onRegistered: registered.add,
          ),
        ),
      ),
    );
  }

  Finder key(String k) => find.byKey(Key(k));

  Future<void> tap(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.tap(key(k));
    await tester.pump();
  }

  /// Deja correr las tres etapas de la lectura (un segundo cada una).
  Future<void> finishReading(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
  }

  /// Elige una foto y la lee: queda en la revision.
  Future<void> toReview(WidgetTester tester) async {
    await container
        .read(contingencyRegistrationProvider.notifier)
        .usePhoto(bytes: kTinyPng, name: 'hoja.jpg');
    await tester.pump();
    await tap(tester, 'contingency_read');
    await finishReading(tester);
  }

  Future<void> type(WidgetTester tester, String k, String text) async {
    await tester.enterText(key(k), text);
    await tester.pump();
  }

  group('foto', () {
    testWidgets('pide la foto y no ofrece muestras sin la demo', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Toma la foto de la factura'), findsOneWidget);
      expect(find.text('Paso 1 de 3'), findsOneWidget);
      expect(key('contingency_take_photo'), findsOneWidget);
      expect(find.text('Demo:'), findsNothing);
      expect(key('contingency_sample_clear'), findsNothing);
      expect(key('contingency_sample_hard'), findsNothing);
      expect(key('contingency_sample_registered'), findsNothing);
    });

    testWidgets('con la demo encendida ofrece las tres muestras', (
      tester,
    ) async {
      await pump(tester, demo: true);

      expect(find.text('Demo:'), findsOneWidget);
      expect(find.text('Foto clara'), findsOneWidget);
      expect(find.text('Con letra difícil'), findsOneWidget);
      expect(find.text('Una que ya registré'), findsOneWidget);
    });

    testWidgets('la camara toma la foto y se puede leer', (tester) async {
      await pump(tester);

      await tap(tester, 'contingency_take_photo');
      // La camara falsa arranca en un microtask: un pump la deja lista.
      await tester.pump();
      await tester.tap(find.text('Tomar la foto'));
      await tester.pumpAndSettle();

      expect(key('contingency_read'), findsOneWidget);
      expect(key('contingency_photo_image'), findsOneWidget);
    });

    testWidgets('la muestra demo se dibuja con su svg', (tester) async {
      await pump(tester, demo: true);

      await tap(tester, 'contingency_sample_hard');
      await tester.pump();

      expect(key('contingency_photo_image'), findsOneWidget);
      expect(key('contingency_read'), findsOneWidget);
    });
  });

  group('lectura', () {
    testWidgets('muestra las tres etapas, una por segundo', (tester) async {
      await pump(tester);
      await container
          .read(contingencyRegistrationProvider.notifier)
          .usePhoto(bytes: kTinyPng, name: 'hoja.jpg');
      await tester.pump();

      await tap(tester, 'contingency_read');

      expect(find.text('Leyendo tu factura…'), findsOneWidget);
      for (final stage in contingencyReadingStages) {
        expect(find.text(stage), findsOneWidget);
      }
      expect(
        container.read(contingencyRegistrationProvider).stage,
        0,
      );
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(contingencyRegistrationProvider).stage, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(container.read(contingencyRegistrationProvider).stage, 2);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Leyendo tu factura…'), findsNothing);
      expect(find.text('Revisa los datos del papel'), findsOneWidget);
    });

    testWidgets('una foto ya registrada muestra el aviso y no se lee', (
      tester,
    ) async {
      repository.readResult = Success(
        PaperReadingResult(
          reading: cleanReading(),
          duplicate: const ContingencyDuplicate(
            reason: DuplicateReason.photo,
            documentId: 'doc-450',
            number: '000450',
          ),
        ),
      );
      await pump(tester);
      await container
          .read(contingencyRegistrationProvider.notifier)
          .usePhoto(bytes: kTinyPng, name: 'hoja.jpg');
      await tester.pump();
      await tap(tester, 'contingency_read');
      await finishReading(tester);

      expect(find.text('Esa factura ya está registrada'), findsOneWidget);
      expect(
        find.textContaining('Esa foto ya está registrada'),
        findsOneWidget,
      );
      expect(key('contingency_read'), findsNothing);

      await tap(tester, 'contingency_duplicate_view');
      expect(viewed, ['doc-450']);
    });
  });

  group('revision', () {
    testWidgets('una lectura limpia no marca nada', (tester) async {
      await pump(tester);
      await toReview(tester);

      expect(find.text('Paso 2 de 3'), findsOneWidget);
      expect(find.text('Leímos la factura sin dudas'), findsOneWidget);
      expect(find.textContaining('Revisa este dato'), findsNothing);
      expect(find.text('Cuadra con la suma de los ítems.'), findsOneWidget);
      expect(key('contingency_total_mismatch'), findsNothing);
    });

    testWidgets(
      'marca lo dudoso, avisa que no cuadra y se limpia al corregir',
      (
        tester,
      ) async {
        repository.readResult = Success(
          PaperReadingResult(reading: hardSample().reading),
        );
        await pump(tester);
        await toReview(tester);

        expect(find.text('Revisa los datos marcados'), findsOneWidget);
        expect(key('contingency_mark_control'), findsOneWidget);
        expect(key('contingency_mark_date'), findsOneWidget);
        expect(key('contingency_mark_receiver'), findsOneWidget);
        expect(key('contingency_mark_item'), findsOneWidget);
        // Numero (0,91) y total (0,93) pasan el umbral.
        expect(key('contingency_mark_number'), findsNothing);
        expect(key('contingency_mark_total'), findsNothing);
        // El precio mal leido hace que no cuadre.
        expect(key('contingency_total_mismatch'), findsOneWidget);
        expect(find.textContaining('No cuadra'), findsOneWidget);

        await type(tester, 'contingency_control', '453');
        expect(key('contingency_mark_control'), findsNothing);

        await type(tester, 'contingency_item_price_1', '5420000');
        expect(key('contingency_mark_item'), findsNothing);
        expect(key('contingency_total_mismatch'), findsNothing);
        expect(find.text('Cuadra con la suma de los ítems.'), findsOneWidget);
      },
    );

    testWidgets('con un total que no cuadra no deja continuar', (tester) async {
      repository.readResult = Success(
        PaperReadingResult(reading: hardSample().reading),
      );
      await pump(tester);
      await toReview(tester);

      await tap(tester, 'contingency_review_next');

      expect(find.text('Paso 2 de 3'), findsOneWidget);
      expect(find.text('Confirma el registro'), findsNothing);
      expect(find.textContaining('No cuadra'), findsOneWidget);
    });

    testWidgets('el campo de monto pone los decimales solo', (tester) async {
      await pump(tester);
      await toReview(tester);

      await type(tester, 'contingency_paper_total', '150000');

      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: key('contingency_paper_total'),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        '1.500,00',
      );
    });

    testWidgets('normaliza numero y control al salir del campo', (
      tester,
    ) async {
      await pump(tester);
      await toReview(tester);

      await type(tester, 'contingency_number', '452');
      await type(tester, 'contingency_control', '452');
      await tester.tap(key('contingency_receiver_name'));
      await tester.pump();

      expect(find.text('000452'), findsOneWidget);
      expect(find.text('00-000452'), findsOneWidget);
    });

    testWidgets('una foto ilegible deja todo vacio para escribir', (
      tester,
    ) async {
      repository.readResult = const Success(
        PaperReadingResult(reading: PaperReading.illegible()),
      );
      await pump(tester);
      await toReview(tester);

      expect(find.text('No pudimos leer esta foto'), findsOneWidget);
      expect(find.textContaining('Revisa este dato'), findsNothing);
      expect(key('contingency_photo_image'), findsOneWidget);
      await tap(tester, 'contingency_review_next');
      expect(find.text('Escribe el número de la factura.'), findsOneWidget);
      expect(find.text('Escribe el número de control.'), findsOneWidget);
      expect(find.text('Indica la fecha de emisión.'), findsOneWidget);
    });

    testWidgets('los items se agregan y se quitan', (tester) async {
      await pump(tester);
      await toReview(tester);

      await tap(tester, 'contingency_item_add');
      expect(find.text('Ítem 3'), findsOneWidget);
      await tap(tester, 'contingency_item_remove_2');
      expect(find.text('Ítem 3'), findsNothing);
    });
  });

  group('confirmacion y firma', () {
    Future<void> toConfirm(WidgetTester tester) async {
      await toReview(tester);
      await tap(tester, 'contingency_review_next');
    }

    testWidgets('resume la factura y exige confirmar para firmar', (
      tester,
    ) async {
      await pump(tester);
      await toConfirm(tester);

      expect(find.text('Paso 3 de 3'), findsOneWidget);
      expect(find.text('Confirma el registro'), findsOneWidget);
      expect(find.text('00-000451'), findsOneWidget);
      expect(find.text('Bs. 127.600,00'), findsOneWidget);
      final sign = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: key('contingency_sign'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(sign.enabled, isFalse);
    });

    testWidgets('firma con biometria y clave y llega a «Factura registrada»', (
      tester,
    ) async {
      await pump(tester);
      await toConfirm(tester);

      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      expect(find.text('Firmar y registrar'), findsWidgets);

      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();
      expect(biometrics.asked, 1);
      expect(key('contingency_sign_pin'), findsOneWidget);

      await type(tester, 'contingency_sign_pin', 'Fact#2026x');
      await tap(tester, 'contingency_sign_confirm');
      await tester.pumpAndSettle();

      expect(repository.pins, ['Fact#2026x']);
      expect(find.text('Factura registrada'), findsOneWidget);
      expect(find.text('Completado'), findsOneWidget);
      expect(find.text('000451'), findsOneWidget);

      await tap(tester, 'contingency_done_view');
      expect(registered, ['doc-451']);
      await tap(tester, 'contingency_done_back');
      expect(backs, 1);
    });

    testWidgets('la solicitud lleva los datos revisados y la huella', (
      tester,
    ) async {
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      final request = repository.signatures.single;
      expect(request.issuerTaxId, 'J000000022');
      expect(request.number, '000451');
      expect(request.control, '00-000451');
      expect(request.receiverTaxId, 'J401234567');
      expect(request.paperTotalCents, 12760000);
      expect(request.corrected, 0);
      expect(request.photo.name, 'hoja.jpg');
      expect(request.photo.size, kTinyPng.length);
    });

    testWidgets('firma con una clave alfanumérica', (tester) async {
      await pump(tester);
      await toConfirm(tester);

      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      bool confirmEnabled() => tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: key('contingency_sign_confirm'),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .enabled;
      expect(confirmEnabled(), isFalse);

      await type(tester, 'contingency_sign_pin', 'Fact#2026x');
      expect(confirmEnabled(), isTrue);
      final field = tester.widget<EditableText>(
        find.descendant(
          of: key('contingency_sign_pin'),
          matching: find.byType(EditableText),
        ),
      );
      expect(field.controller.text, 'Fact#2026x');

      await tap(tester, 'contingency_sign_confirm');
      await tester.pumpAndSettle();

      expect(repository.pins, ['Fact#2026x']);
      expect(find.text('Factura registrada'), findsOneWidget);
    });

    testWidgets('si se cancela la biometria no se pide la clave', (
      tester,
    ) async {
      biometrics.ok = false;
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();

      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      expect(key('contingency_sign_error'), findsOneWidget);
      expect(key('contingency_sign_pin'), findsNothing);
      expect(repository.signatures, isEmpty);
    });

    testWidgets('una clave equivocada dice cuantos intentos quedan', (
      tester,
    ) async {
      repository.confirmResult = Error(
        detailedFailure(
          'PIN_INVALIDO',
          const ContingencyErrorDetail(attemptsLeft: 3),
        ),
      );
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      await type(tester, 'contingency_sign_pin', 'Wrong#2026x');
      await tap(tester, 'contingency_sign_confirm');
      await tester.pumpAndSettle();

      expect(
        find.text('La clave no es correcta. Te quedan 3 intentos.'),
        findsOneWidget,
      );
      expect(find.text('Factura registrada'), findsNothing);
    });

    testWidgets('con un solo intento lo dice en singular', (tester) async {
      repository.confirmResult = Error(
        detailedFailure(
          'PIN_INVALIDO',
          const ContingencyErrorDetail(attemptsLeft: 1),
        ),
      );
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      await type(tester, 'contingency_sign_pin', 'Wrong#2026x');
      await tap(tester, 'contingency_sign_confirm');
      await tester.pumpAndSettle();

      expect(
        find.text('La clave no es correcta. Te queda 1 intento.'),
        findsOneWidget,
      );
    });

    testWidgets('con la firma bloqueada dice hasta que hora', (tester) async {
      repository.confirmResult = Error(
        detailedFailure(
          'PIN_BLOQUEADO',
          ContingencyErrorDetail(
            lockedUntil: DateTime.parse('2026-11-16T15:45:00-04:00'),
          ),
        ),
      );
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();
      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      await type(tester, 'contingency_sign_pin', 'Wrong#2026x');
      await tap(tester, 'contingency_sign_confirm');
      await tester.pumpAndSettle();

      expect(
        find.textContaining('3:45 p. m. (hora de Caracas)'),
        findsOneWidget,
      );
      final confirm = tester.widget<ButtonStyleButton>(
        find.descendant(
          of: key('contingency_sign_confirm'),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(confirm.enabled, isFalse);
    });

    testWidgets('un duplicado al firmar vuelve a la revision con el aviso', (
      tester,
    ) async {
      repository.signatureResult = Error(
        detailedFailure(
          'CONTINGENCIA_DUPLICADA',
          const ContingencyErrorDetail(
            duplicate: ContingencyDuplicate(
              reason: DuplicateReason.control,
              documentId: 'doc-450',
            ),
          ),
        ),
      );
      await pump(tester);
      await toConfirm(tester);
      await tap(tester, 'contingency_confirm');
      await tap(tester, 'contingency_sign');
      await tester.pumpAndSettle();

      await tap(tester, 'contingency_sign_start');
      await tester.pumpAndSettle();

      expect(find.text('Paso 2 de 3'), findsOneWidget);
      expect(
        find.textContaining('Ese número de control ya está registrado'),
        findsOneWidget,
      );
      await tap(tester, 'contingency_duplicate_view');
      expect(viewed, ['doc-450']);
    });
  });

  group('responsive', () {
    testWidgets('la revision entra en 320px con tipografia al 160%', (
      tester,
    ) async {
      repository.readResult = Success(
        PaperReadingResult(reading: hardSample().reading),
      );
      await pump(
        tester,
        size: const Size(320, 9000),
        textScale: 1.6,
      );
      await toReview(tester);

      expect(find.text('Revisa los datos marcados'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('la foto y la lectura entran en 320px al 160%', (
      tester,
    ) async {
      await pump(
        tester,
        demo: true,
        size: const Size(320, 3000),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
      await container
          .read(contingencyRegistrationProvider.notifier)
          .usePhoto(bytes: kTinyPng, name: 'hoja.jpg');
      await tester.pump();
      await tap(tester, 'contingency_read');
      expect(find.text('Leyendo tu factura…'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finishReading(tester);
    });
  });
}
