import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/biometric_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/contingency.dart';
import 'package:seniat/features/invoicing/presentation/contingency_notifier.dart';
import 'package:seniat/features/invoicing/presentation/contingency_registration_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';

import '../contingency_test_support.dart';

class _MockBiometrics extends Mock implements BiometricService {}

const _request = ContingencyRequest(
  issuerTaxId: 'J000000022',
  number: '000451',
  control: '00-000451',
  date: '2026-10-26',
  receiverTaxId: 'J401234567',
  receiverName: 'COMERCIAL LOS ANDES C.A.',
  items: [
    ContingencyItem(
      description: 'Honorarios',
      quantity: 1,
      priceCents: 100,
      vat: VatRate.general,
    ),
  ],
  photo: clearPhoto,
  paperTotalCents: 116,
  corrected: 0,
  reason: ContingencyReason.noPower,
);

void main() {
  late FakeContingencyRepository repository;
  late _MockBiometrics biometrics;

  ProviderContainer build({bool demo = false}) {
    final container = ProviderContainer(
      overrides: [
        contingencyRepositoryProvider.overrideWithValue(repository),
        biometricServiceProvider.overrideWithValue(biometrics),
        demoHelpersEnabledProvider.overrideWithValue(demo),
        contingencyStageDelayProvider.overrideWithValue(Duration.zero),
        invoicingAccountProvider.overrideWithValue(contingencyAccount),
      ],
    );
    addTearDown(container.dispose);
    container.listen(contingencyRegistrationProvider, (_, _) {});
    return container;
  }

  void biometricsAnswer({
    BiometricAvailability availability = BiometricAvailability.available,
    bool ok = true,
  }) {
    when(biometrics.availability).thenAnswer((_) async => availability);
    when(
      () => biometrics.authenticate(reason: any(named: 'reason')),
    ).thenAnswer(
      (_) async => ok ? const BiometricConfirmed() : const BiometricCancelled(),
    );
  }

  setUp(() {
    repository = FakeContingencyRepository();
    biometrics = _MockBiometrics();
  });

  test(
    'camino feliz: foto, lectura, firma con clave y factura registrada',
    () async {
      final container = build();
      biometricsAnswer();
      final flow = container.read(contingencyRegistrationProvider.notifier);
      final bytes = Uint8List.fromList([1, 2, 3]);

      await flow.usePhoto(bytes: bytes, name: 'hoja.jpg');
      final photo = container.read(contingencyRegistrationProvider).photo!;
      expect(photo.name, 'hoja.jpg');
      expect(photo.size, 3);
      expect(photo.sha256, sha256.convert(bytes).toString());

      await flow.read();
      var state = container.read(contingencyRegistrationProvider);
      expect(state.phase, ContingencyPhase.review);
      expect(state.reading!.number.value, '000451');
      // Al facturador solo llegan nombre, tamano y huella.
      expect(repository.reads.single.sha256, photo.sha256);
      expect(repository.readSamples.single, isNull);

      final start = await flow.startSigning(_request);
      expect(start, isA<SignReady>());
      expect(repository.signatures.single.photo, same(clearPhoto));

      final pin = await flow.confirmPin('Fact#2026x');
      expect(pin, isA<PinAccepted>());
      expect(repository.pins, ['Fact#2026x']);
      state = container.read(contingencyRegistrationProvider);
      expect(state.phase, ContingencyPhase.done);
      expect(state.registered!.documentId, 'doc-451');
    },
  );

  test('la huella de una foto grande se calcula en otro isolate y es la '
      'misma', () async {
    final big = Uint8List.fromList(
      List.generate(photoHashIsolateThreshold + 10, (i) => i % 251),
    );

    expect(await photoSha256(big), sha256.convert(big).toString());
  });

  test('si se eligen dos fotos seguidas, queda la ultima', () async {
    final container = build();
    final flow = container.read(contingencyRegistrationProvider.notifier);
    final big = Uint8List.fromList(
      List.filled(photoHashIsolateThreshold + 10, 7),
    );
    final small = Uint8List.fromList([1, 2]);

    // La grande termina despues (isolate) y no debe pisar a la chica.
    await Future.wait([
      flow.usePhoto(bytes: big, name: 'grande.jpg'),
      flow.usePhoto(bytes: small, name: 'chica.jpg'),
    ]);

    final photo = container.read(contingencyRegistrationProvider).photo!;
    expect(photo.name, 'chica.jpg');
    expect(photo.sha256, sha256.convert(small).toString());
  });

  test('pasa por las tres etapas de la lectura', () async {
    final container = build();
    final stages = <int>[];
    container.listen(contingencyRegistrationProvider, (_, next) {
      if (next.phase == ContingencyPhase.reading) stages.add(next.stage);
    });
    final flow = container.read(contingencyRegistrationProvider.notifier);
    await flow.usePhoto(bytes: Uint8List.fromList([1]), name: 'a.jpg');

    await flow.read();

    expect(stages, containsAllInOrder([0, 1, 2]));
    expect(contingencyReadingStages, hasLength(3));
  });

  test(
    'una foto ilegible deja el formulario vacio para escribir a mano',
    () async {
      final container = build();
      repository.readResult = const Success(
        PaperReadingResult(reading: PaperReading.illegible()),
      );
      final flow = container.read(contingencyRegistrationProvider.notifier);
      await flow.usePhoto(bytes: Uint8List.fromList([9]), name: 'a.jpg');

      await flow.read();

      final state = container.read(contingencyRegistrationProvider);
      expect(state.phase, ContingencyPhase.review);
      expect(state.reading!.legible, isFalse);
      expect(state.reading!.number.value, isEmpty);
      expect(state.reading!.items, isEmpty);
    },
  );

  test('una foto ya registrada vuelve a la foto con el aviso', () async {
    final container = build();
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
    final flow = container.read(contingencyRegistrationProvider.notifier);
    await flow.usePhoto(bytes: Uint8List.fromList([9]), name: 'a.jpg');

    await flow.read();

    final state = container.read(contingencyRegistrationProvider);
    expect(state.phase, ContingencyPhase.photo);
    expect(state.duplicate!.documentId, 'doc-450');
    expect(state.reading, isNull);
  });

  test('un fallo al leer vuelve a la foto con el mensaje', () async {
    final container = build();
    repository.readResult = const Error(NetworkFailure());
    final flow = container.read(contingencyRegistrationProvider.notifier);
    await flow.usePhoto(bytes: Uint8List.fromList([9]), name: 'a.jpg');

    await flow.read();

    final state = container.read(contingencyRegistrationProvider);
    expect(state.phase, ContingencyPhase.photo);
    expect(state.error, contains('conectarnos'));
  });

  test('un duplicado al registrar vuelve a la revision con el aviso', () async {
    final container = build();
    biometricsAnswer();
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
    final flow = container.read(contingencyRegistrationProvider.notifier);

    final start = await flow.startSigning(_request);

    expect(start, isA<SignDuplicate>());
    expect(
      container.read(contingencyRegistrationProvider).duplicate!.documentId,
      'doc-450',
    );
  });

  group('biometria', () {
    test('si se cancela no se abre la firma', () async {
      final container = build();
      biometricsAnswer(ok: false);

      final start = await container
          .read(contingencyRegistrationProvider.notifier)
          .startSigning(_request);

      expect(start, isA<SignRefused>());
      expect((start as SignRefused).message, contains('biometría'));
      expect(repository.signatures, isEmpty);
    });

    test('sin huella registrada, fuera de la demo, no deja seguir', () async {
      final container = build();
      biometricsAnswer(availability: BiometricAvailability.notEnrolled);

      final start = await container
          .read(contingencyRegistrationProvider.notifier)
          .startSigning(_request);

      expect((start as SignRefused).message, contains('Registra tu huella'));
      expect(repository.signatures, isEmpty);
    });

    test('en la demo un emulador sin huella puede seguir', () async {
      final container = build(demo: true);
      biometricsAnswer(availability: BiometricAvailability.notEnrolled);

      final start = await container
          .read(contingencyRegistrationProvider.notifier)
          .startSigning(_request);

      expect(start, isA<SignReady>());
    });
  });

  group('clave', () {
    Future<ContingencyRegistration> opened(ProviderContainer c) async {
      biometricsAnswer();
      final flow = c.read(contingencyRegistrationProvider.notifier);
      await flow.startSigning(_request);
      return flow;
    }

    test('una clave equivocada dice cuantos intentos quedan', () async {
      final container = build();
      final flow = await opened(container);
      repository.confirmResult = Error(
        detailedFailure(
          'PIN_INVALIDO',
          const ContingencyErrorDetail(attemptsLeft: 3),
        ),
      );

      final result = await flow.confirmPin('Wrong#2026x');

      expect(result, isA<PinWrong>());
      expect((result as PinWrong).attemptsLeft, 3);
      expect(
        container.read(contingencyRegistrationProvider).phase,
        isNot(ContingencyPhase.done),
      );
    });

    test('firma bloqueada trae hasta cuando', () async {
      final container = build();
      final flow = await opened(container);
      final until = DateTime.parse('2026-11-16T15:45:00-04:00');
      repository.confirmResult = Error(
        detailedFailure(
          'PIN_BLOQUEADO',
          ContingencyErrorDetail(lockedUntil: until),
        ),
      );

      final result = await flow.confirmPin('Wrong#2026x');

      expect(result, isA<PinLocked>());
      expect((result as PinLocked).until, until);
    });

    test('otro fallo vuelve con su mensaje', () async {
      final container = build();
      final flow = await opened(container);
      repository.confirmResult = const Error(NetworkFailure());

      final result = await flow.confirmPin('Wrong#2026x');

      expect(result, isA<PinFailed>());
    });

    test('sin firma abierta no llama al facturador', () async {
      final container = build();

      final result = await container
          .read(contingencyRegistrationProvider.notifier)
          .confirmPin('Fact#2026x');

      expect(result, isA<PinFailed>());
      expect(repository.pins, isEmpty);
    });
  });

  group('fotos de ejemplo (demo)', () {
    test('con la demo encendida se piden y se leen con su muestra', () async {
      final container = build(demo: true);
      final flow = container.read(contingencyRegistrationProvider.notifier);

      await flow.useSample('dificil');
      final state = container.read(contingencyRegistrationProvider);
      expect(repository.samples, ['dificil']);
      expect(state.sampleSvg, startsWith('<svg'));
      expect(state.photo!.sha256, hasLength(64));

      await flow.read();
      expect(repository.readSamples.single, 'dificil');
    });

    test('«Una que ya registré» lee la foto de la ultima registrada', () async {
      final container = build(demo: true);
      final flow = container.read(contingencyRegistrationProvider.notifier);

      await flow.useRegisteredSample();
      await flow.read();

      expect(repository.reads.single.sha256, 'dc34');
      expect(repository.readSamples.single, isNull);
    });

    test('con los ayudantes de demo apagados no hacen nada', () async {
      final container = build();
      final flow = container.read(contingencyRegistrationProvider.notifier);

      await flow.useSample('clara');
      await flow.useRegisteredSample();

      expect(repository.samples, isEmpty);
      expect(container.read(contingencyRegistrationProvider).photo, isNull);
    });
  });
}
