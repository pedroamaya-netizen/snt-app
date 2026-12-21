import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/features/invoicing/domain/entities/document_tracking.dart';
import 'package:seniat/features/invoicing/domain/fiscal_documents_repository.dart';
import 'package:seniat/features/invoicing/presentation/document_tracking_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';

class _MockRepository extends Mock implements FiscalDocumentsRepository {}

DocumentTracking _with(DocumentTrackingState notice) => DocumentTracking(
  documentId: 'doc-1',
  events: [
    const DocumentTrackingEvent(
      type: DocumentTrackingType.issued,
      state: DocumentTrackingState.done,
    ),
    DocumentTrackingEvent(
      type: DocumentTrackingType.receiverNotice,
      state: notice,
    ),
  ],
);

const _tick = Duration(milliseconds: 10);

void main() {
  late _MockRepository repository;

  setUp(() => repository = _MockRepository());

  ProviderContainer container({int maxRefreshes = 12}) {
    final c = ProviderContainer(
      overrides: [
        fiscalDocumentsRepositoryProvider.overrideWithValue(repository),
        trackingRefreshPolicyProvider.overrideWithValue(
          TrackingRefreshPolicy(interval: _tick, maxRefreshes: maxRefreshes),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('a 404 gives null: the screen says nothing', () async {
    when(() => repository.tracking('doc-1')).thenAnswer(
      (_) async => const Error(NotFoundFailure(code: 'NO_ENCONTRADO')),
    );
    final c = container();
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});
    addTearDown(sub.close);

    expect(await c.read(documentTrackingProvider('doc-1').future), isNull);
  });

  test('while the notice is pending it refreshes until it is sent', () async {
    final answers = [
      _with(DocumentTrackingState.pending),
      _with(DocumentTrackingState.pending),
      _with(DocumentTrackingState.sent),
    ];
    when(
      () => repository.tracking('doc-1'),
    ).thenAnswer((_) async => Success(answers.removeAt(0)));
    final c = container();
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});
    addTearDown(sub.close);

    await c.read(documentTrackingProvider('doc-1').future);
    await Future<void>.delayed(_tick * 10);

    final state = c.read(documentTrackingProvider('doc-1')).value!;
    expect(
      state.eventOf(DocumentTrackingType.receiverNotice)!.state,
      DocumentTrackingState.sent,
    );
    verify(() => repository.tracking('doc-1')).called(3);
  });

  test('it stops after the maximum of refreshes', () async {
    when(() => repository.tracking('doc-1')).thenAnswer(
      (_) async => Success(_with(DocumentTrackingState.pending)),
    );
    final c = container(maxRefreshes: 2);
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});
    addTearDown(sub.close);

    await c.read(documentTrackingProvider('doc-1').future);
    await Future<void>.delayed(_tick * 10);

    // La primera consulta y dos refrescos.
    verify(() => repository.tracking('doc-1')).called(3);
  });

  test('a failed refresh keeps what was shown', () async {
    final answers = <Result<DocumentTracking>>[
      Success(_with(DocumentTrackingState.pending)),
      const Error(NetworkFailure()),
    ];
    when(
      () => repository.tracking('doc-1'),
    ).thenAnswer((_) async => answers.removeAt(0));
    final c = container(maxRefreshes: 1);
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});
    addTearDown(sub.close);

    await c.read(documentTrackingProvider('doc-1').future);
    await Future<void>.delayed(_tick * 5);

    expect(c.read(documentTrackingProvider('doc-1')).value, isNotNull);
  });

  test('leaving the screen stops the refresh', () async {
    when(() => repository.tracking('doc-1')).thenAnswer(
      (_) async => Success(_with(DocumentTrackingState.pending)),
    );
    final c = container();
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});

    await c.read(documentTrackingProvider('doc-1').future);
    sub.close();
    // El provider es autoDispose: sin oyentes se descarta y cancela el timer.
    await Future<void>.delayed(_tick * 10);

    verify(() => repository.tracking('doc-1')).called(1);
  });

  test('a sent notice does not refresh', () async {
    when(() => repository.tracking('doc-1')).thenAnswer(
      (_) async => Success(_with(DocumentTrackingState.sent)),
    );
    final c = container();
    final sub = c.listen(documentTrackingProvider('doc-1'), (_, _) {});
    addTearDown(sub.close);

    await c.read(documentTrackingProvider('doc-1').future);
    await Future<void>.delayed(_tick * 5);

    verify(() => repository.tracking('doc-1')).called(1);
  });
}
