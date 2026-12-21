import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/liveness/registry_liveness_flow.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

/// Devuelve los resultados en orden y anota los `customerId` que recibio.
class _ScriptedLauncher implements FaceLivenessLauncher {
  _ScriptedLauncher(this.results);

  final List<LivenessOutcome> results;
  final started = <String>[];

  @override
  bool get capturesBeforeSubmit => false;

  @override
  bool get isAvailable => true;

  @override
  Future<LivenessResult> start(
    BuildContext context, {
    required String customerId,
  }) async {
    started.add(customerId);
    return LivenessResult(results.removeAt(0));
  }
}

CertificateEnrollment _enrollment(RegistryLiveness server) =>
    CertificateEnrollment(
      taxId: 'V987088008',
      status: CertificateEnrollmentStatus.inProcess,
      customerId: 'srv-1',
      review: RegistryReview(liveness: server),
      device: const DeviceCertificate(
        status: CertificateEnrollmentStatus.inProcess,
        customerId: 'dev-1',
        review: RegistryReview(liveness: RegistryLiveness.pending),
      ),
    );

void main() {
  late _MockRepository repository;

  setUpAll(() => registerFallbackValue(RegistryUse.server));

  setUp(() {
    repository = _MockRepository();
    when(() => repository.markLiveness(any())).thenAnswer(
      (_) async => Success(_enrollment(RegistryLiveness.sent)),
    );
  });

  Future<(LivenessResult, List<String>)> run(
    WidgetTester tester,
    _ScriptedLauncher launcher,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    );
    final progress = <String>[];
    final result = await RegistryLivenessFlow(
      launcher: launcher,
      repository: repository,
    ).run(context, onProgress: (done, total) => progress.add('$done/$total'));
    return (result, progress);
  }

  testWidgets('hace solo la biometría del telefono, con su customerId, y '
      'la avisa al core', (tester) async {
    when(() => repository.certificate()).thenAnswer(
      (_) async => Success(_enrollment(RegistryLiveness.notRequired)),
    );
    final launcher = _ScriptedLauncher([LivenessOutcome.verified]);

    final (result, progress) = await run(tester, launcher);

    expect(result.outcome, LivenessOutcome.verified);
    expect(launcher.started, ['dev-1']);
    expect(progress, ['0/1']);
    verify(() => repository.markLiveness(RegistryUse.device)).called(1);
    verifyNever(() => repository.markLiveness(RegistryUse.server));
  });

  testWidgets('si la captura se corta no avisa nada y sigue pendiente', (
    tester,
  ) async {
    when(() => repository.certificate()).thenAnswer(
      (_) async => Success(_enrollment(RegistryLiveness.notRequired)),
    );
    final launcher = _ScriptedLauncher([LivenessOutcome.canceled]);

    final (result, _) = await run(tester, launcher);

    expect(result.outcome, LivenessOutcome.canceled);
    verifyNever(() => repository.markLiveness(any()));
  });

  testWidgets('si no puede leer el alta no abre ninguna captura', (
    tester,
  ) async {
    when(() => repository.certificate()).thenAnswer(
      (_) async => const Error(NetworkFailure()),
    );
    final launcher = _ScriptedLauncher([]);

    final (result, _) = await run(tester, launcher);

    expect(result.outcome, LivenessOutcome.failed);
    expect(launcher.started, isEmpty);
  });
}
