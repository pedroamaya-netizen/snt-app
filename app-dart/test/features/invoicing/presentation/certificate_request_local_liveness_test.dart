import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/data/certificate_request_repository_impl.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/screens/certificate_request_screen.dart';

const _waiting = CertificateAppRequest(
  id: 'rif:V123456789',
  taxId: 'V123456789',
  status: CertificateAppRequestStatus.waitingForApp,
);

const _enrollment = CertificateEnrollment(
  taxId: 'V123456789',
  status: CertificateEnrollmentStatus.inProcess,
);

const _pin = 'Fact#2026x';

/// Camara cuya foto pesa lo que se le pida.
class _SizedCamera extends FakeCameraFacade {
  _SizedCamera(this.size);

  final int size;

  @override
  Future<Uint8List> takePicture() async {
    // Un PNG valido con relleno detras: la vista previa lo decodifica y el
    // peso es el pedido.
    final png = await FakeCameraFacade().takePicture();
    return Uint8List(size)..setRange(0, png.length, png);
  }
}

void main() {
  late List<CertificateApplication> submitted;
  late List<String> events;
  late int cameraBytes;

  setUp(() {
    submitted = [];
    events = [];
    cameraBytes = 100;
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: CertificateRequestScreen(
          request: const AsyncData(_waiting),
          livenessBeforeSubmit: true,
          cameraFactory: () => _SizedCamera(cameraBytes),
          onSubmit: (application) async {
            events.add('submit');
            submitted.add(application);
            return const Success(_enrollment);
          },
          onStartLiveness: (customerId) async {
            events.add('liveness:$customerId');
            return const LivenessResult(LivenessOutcome.verified);
          },
        ),
      ),
    );
  }

  Finder byKey(String key) => find.byKey(Key(key));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester) async {
    await tap(tester, 'certificate_request_id_take');
    await tester.pump();
    await tester.tap(find.text('Tomar la foto'));
    await tester.pumpAndSettle();
  }

  testWidgets('el orden es cedula, clave, biometría y un solo envio', (
    tester,
  ) async {
    await pump(tester);
    expect(byKey('certificate_request_step_1'), findsOneWidget);
    await shoot(tester);
    await tap(tester, 'certificate_request_id_next');

    expect(byKey('certificate_request_step_2'), findsOneWidget);
    await tester.enterText(byKey('certificate_request_pin'), _pin);
    await tester.enterText(
      byKey('certificate_request_pin_confirmation'),
      _pin,
    );
    await tester.pump();
    await tap(tester, 'certificate_request_custody');
    // Con la fe de vida antes, la clave no envia nada: continua.
    expect(byKey('certificate_request_submit'), findsNothing);
    await tap(tester, 'certificate_request_pin_next');

    expect(byKey('certificate_request_step_3'), findsOneWidget);
    expect(submitted, isEmpty);
    await tap(tester, 'certificate_request_selfie_take');

    expect(events, ['liveness:']);
    expect(submitted, isEmpty);
    // La foto se descarta: no hay vista previa y la pantalla no la guarda.
    expect(byKey('certificate_request_liveness_preview'), findsNothing);
    expect(byKey('certificate_request_liveness_ok'), findsOneWidget);
    await tap(tester, 'certificate_request_submit');

    expect(events, ['liveness:', 'submit']);
    expect(submitted, hasLength(1));
    // La solicitud va sin fe de vida: la entidad no lleva ninguna foto.
    expect(submitted.single.idDocument, isNotEmpty);
    expect(
      CertificateRequestRepositoryImpl.applicationForm(
        submitted.single,
      ).files.map((f) => f.key),
      unorderedEquals(['datos', 'cedula']),
    );
    expect(submitted.single.pin, _pin);
    expect(byKey('certificate_request_outcome'), findsOneWidget);
  });

  testWidgets('una cedula de 4 MB o mas no se acepta ni se envia', (
    tester,
  ) async {
    cameraBytes = CertificateApplication.maxIdDocumentBytes;
    await pump(tester);
    await shoot(tester);

    expect(byKey('certificate_request_id_error'), findsOneWidget);
    expect(byKey('certificate_request_id_preview'), findsNothing);
    expect(byKey('certificate_request_id_next'), findsNothing);
    expect(submitted, isEmpty);
  });

  testWidgets('una cedula justo por debajo de 4 MB si se acepta', (
    tester,
  ) async {
    cameraBytes = CertificateApplication.maxIdDocumentBytes - 1;
    await pump(tester);
    await shoot(tester);

    expect(byKey('certificate_request_id_error'), findsNothing);
    expect(byKey('certificate_request_id_preview'), findsOneWidget);
  });
}
