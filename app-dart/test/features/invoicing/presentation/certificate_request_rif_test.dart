import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/router/pending_deep_link.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/certificate_request_repository.dart';
import 'package:seniat/features/invoicing/presentation/certificate_request_notifier.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/screens/certificate_request_screen.dart';

class _MockRepository extends Mock implements CertificateRequestRepository {}

const _identity = TaxpayerIdentity(
  rif: 'V-12345678-9',
  displayName: 'MARIANA SALAS',
  personhood: Personhood.natural,
);

void main() {
  late _MockRepository repository;

  setUp(() => repository = _MockRepository());

  Future<void> pump(WidgetTester tester, String rif, {String? key}) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        certificateRequestRepositoryProvider.overrideWithValue(repository),
        sessionTaxpayerProvider.overrideWithValue(_identity),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: Consumer(
            builder: (context, ref, _) {
              final provider = certificateRequestFlowProvider(
                key ?? CertificateRequestFlow.keyForRif(rif),
              );
              return CertificateRequestScreen(
                request: ref.watch(provider),
                onRetry: () => ref.invalidate(provider),
                onSubmit: (a) => ref.read(provider.notifier).apply(a),
                cameraFactory: FakeCameraFacade.new,
                onStartLiveness: (_) async =>
                    const LivenessResult(LivenessOutcome.canceled),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final rif in ['V123456789', 'v-12345678-9']) {
    testWidgets('el QR con rif "$rif" de la sesion abre el paso 1 sin red', (
      tester,
    ) async {
      await pump(tester, rif);

      expect(find.byKey(const Key('certificate_request_step_1')), findsOne);
      expect(find.text('Para MARIANA SALAS · V123456789'), findsOneWidget);
      verifyZeroInteractions(repository);
    });
  }

  testWidgets('desde la app, sin QR, abre el paso 1 con la cuenta de la '
      'sesion y sin red', (tester) async {
    await pump(tester, '', key: CertificateRequestFlow.sessionKey);

    expect(find.byKey(const Key('certificate_request_step_1')), findsOne);
    expect(find.text('Para MARIANA SALAS · V123456789'), findsOneWidget);
    verifyZeroInteractions(repository);
  });

  testWidgets('el QR con el rif de otra cuenta muestra el error', (
    tester,
  ) async {
    await pump(tester, 'J000000011');

    expect(find.textContaining('Este código es de otra cuenta'), findsOne);
    expect(find.textContaining('J000000011'), findsOneWidget);
    expect(find.byKey(const Key('certificate_request_step_1')), findsNothing);
    verifyZeroInteractions(repository);
  });

  testWidgets('el QR con un rif mal formado muestra que no es valido', (
    tester,
  ) async {
    await pump(tester, 'X12');

    expect(find.textContaining('El código QR no es válido'), findsOne);
    verifyZeroInteractions(repository);
  });

  test('el enlace pendiente recuerda /certificado con el parametro rif', () {
    final link = PendingDeepLink()
      ..remember(
        Uri.parse(
          '/certificado?${Routes.certificateRequestRifParam}=V123456789',
        ),
      );

    expect(link.take(), '/certificado?rif=V123456789');
  });
}
