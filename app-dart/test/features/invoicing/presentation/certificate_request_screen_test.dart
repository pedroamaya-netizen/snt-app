import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/device/camera_facade.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_app_request.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_application.dart';
import 'package:seniat/features/invoicing/domain/entities/certificate_enrollment.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness.dart';
import 'package:seniat/features/invoicing/presentation/screens/certificate_request_screen.dart';

const _waiting = CertificateAppRequest(
  id: 'sol-1',
  taxId: 'V-12345678-9',
  holderName: 'MARIANA ALEJANDRA SALAS ROJAS',
  status: CertificateAppRequestStatus.waitingForApp,
);

const _enrollment = CertificateEnrollment(
  taxId: 'V123456789',
  status: CertificateEnrollmentStatus.inProcess,
  customerId: '6f40c48b-0942-494b-8207-71f99114a1ed',
);

const _pin = 'Fact#2026x';

void main() {
  late List<CertificateApplication> submitted;
  late Result<CertificateEnrollment> answer;
  late int done;
  late CameraFailure? cameraFailure;
  late List<String> livenessFor;
  late List<LivenessResult> livenessAnswers;

  setUp(() {
    submitted = [];
    answer = const Success(_enrollment);
    done = 0;
    cameraFailure = null;
    livenessFor = [];
    livenessAnswers = [const LivenessResult(LivenessOutcome.verified)];
  });

  Future<void> pump(
    WidgetTester tester, {
    AsyncValue<CertificateAppRequest> request = const AsyncData(_waiting),
    Size size = const Size(390, 2400),
    double textScale = 1,
    bool livenessAvailable = true,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: CertificateRequestScreen(
          request: request,
          livenessAvailable: livenessAvailable,
          cameraFactory: () =>
              FakeCameraFacade(failOnInitialize: cameraFailure),
          onSubmit: (application) async {
            submitted.add(application);
            return answer;
          },
          onStartLiveness: (customerId) async {
            livenessFor.add(customerId);
            return livenessAnswers.removeAt(0);
          },
          onDone: () => done++,
        ),
      ),
    );
  }

  Finder byKey(String key) => find.byKey(Key(key));

  bool enabled(WidgetTester tester, String key) => tester
      .widget<ButtonStyleButton>(
        find.descendant(
          of: byKey(key),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      )
      .enabled;

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  /// Abre la camara del paso, espera que arranque y toma la foto.
  Future<void> shoot(WidgetTester tester, String openKey, String label) async {
    await tap(tester, openKey);
    // La camara falsa arranca en un microtask: un pump la deja lista.
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, String pin, [String? again]) async {
    await tester.enterText(byKey('certificate_request_pin'), pin);
    await tester.enterText(
      byKey('certificate_request_pin_confirmation'),
      again ?? pin,
    );
    await tester.pump();
  }

  /// Llega al paso de la clave con la cedula tomada.
  Future<void> toPin(WidgetTester tester) async {
    await shoot(tester, 'certificate_request_id_take', 'Tomar la foto');
    await tap(tester, 'certificate_request_id_next');
  }

  /// Llega a la fe de vida: cedula, clave, custodia y envio.
  Future<void> toLiveness(WidgetTester tester) async {
    await toPin(tester);
    await fill(tester, _pin);
    await tap(tester, 'certificate_request_custody');
    await tap(tester, 'certificate_request_submit');
  }

  testWidgets('el orden es cedula, clave y biometría', (tester) async {
    await pump(tester);

    expect(
      find.text('Para MARIANA ALEJANDRA SALAS ROJAS · V-12345678-9'),
      findsOneWidget,
    );
    expect(byKey('certificate_request_step_1'), findsOneWidget);
    expect(byKey('certificate_request_pin'), findsNothing);

    await toPin(tester);
    expect(byKey('certificate_request_step_2'), findsOneWidget);
    expect(find.text('Identificación biométrica validada'), findsOneWidget);
    expect(find.text('Guarda bien tu clave'), findsOneWidget);

    await fill(tester, _pin);
    await tap(tester, 'certificate_request_custody');
    await tap(tester, 'certificate_request_submit');

    expect(byKey('certificate_request_step_3'), findsOneWidget);
    expect(find.text('Solicitud registrada'), findsOneWidget);
  });

  testWidgets('la custodia nombra el módulo interno, no la infraestructura', (
    tester,
  ) async {
    await pump(tester);
    await toPin(tester);

    expect(
      find.textContaining('quede guardada en el módulo interno del SENIAT'),
      findsOneWidget,
    );
    expect(find.textContaining('HSM'), findsNothing);
    expect(find.textContaining('módulo de seguridad'), findsNothing);
  });

  testWidgets('sin biometría son 2 pasos y enviar termina la solicitud', (
    tester,
  ) async {
    await pump(tester, livenessAvailable: false);

    expect(find.text('Paso 1 de 2'), findsOneWidget);
    await toPin(tester);
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.textContaining('de 3'), findsNothing);

    await fill(tester, _pin);
    await tap(tester, 'certificate_request_custody');
    await tap(tester, 'certificate_request_submit');

    expect(submitted, hasLength(1));
    expect(livenessFor, isEmpty);
    expect(byKey('certificate_request_selfie_take'), findsNothing);
    expect(byKey('certificate_request_step_3'), findsNothing);
    expect(byKey('certificate_request_outcome'), findsOneWidget);
    expect(find.text('Solicitud enviada'), findsOneWidget);
    await tester.tap(byKey('certificate_request_done'));
    expect(done, 1);
  });

  testWidgets('manda la cedula, la clave y la custodia', (tester) async {
    await pump(tester);
    await toLiveness(tester);

    expect(submitted, hasLength(1));
    expect(submitted.single.idDocument, isNotEmpty);
    expect(submitted.single.pin, _pin);
    expect(submitted.single.acceptsCustody, isTrue);
  });

  testWidgets('no deja enviar sin una clave valida, igual y la custodia', (
    tester,
  ) async {
    await pump(tester);
    await toPin(tester);
    const submit = 'certificate_request_submit';
    expect(enabled(tester, submit), isFalse);

    await fill(tester, 'Faaact#20x');
    await tap(tester, 'certificate_request_custody');
    expect(enabled(tester, submit), isFalse, reason: 'repeticion');

    await fill(tester, 'Fact#1234x');
    expect(enabled(tester, submit), isFalse, reason: 'secuencia');

    await fill(tester, 'Fa1#bcd');
    expect(enabled(tester, submit), isFalse, reason: 'corto');

    await fill(tester, _pin, 'Fact#2026y');
    expect(enabled(tester, submit), isFalse, reason: 'no coinciden');

    await fill(tester, _pin);
    expect(enabled(tester, submit), isTrue);

    await tap(tester, 'certificate_request_custody');
    expect(enabled(tester, submit), isFalse, reason: 'sin custodia');
  });

  testWidgets('la clave admite letras y símbolos, hasta 64', (tester) async {
    await pump(tester);
    await toPin(tester);
    Future<String> enter(String text) async {
      await tester.enterText(byKey('certificate_request_pin'), text);
      await tester.pump();
      return tester
          .widget<EditableText>(
            find.descendant(
              of: byKey('certificate_request_pin'),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;
    }

    expect(await enter('Fact#2026x'), 'Fact#2026x');
    final long = 'Fact#2026x' * 7;
    expect(long.length, 70);
    expect(await enter(long), long.substring(0, 64));
  });

  testWidgets('volver desde la clave conserva la foto', (tester) async {
    await pump(tester);
    await toPin(tester);

    await tester.tap(find.bySemanticsLabel('Volver').first);
    await tester.pumpAndSettle();
    expect(byKey('certificate_request_step_1'), findsOneWidget);
    expect(byKey('certificate_request_id_preview'), findsOneWidget);
  });

  testWidgets('un rechazo del core se muestra y se descarta al editar', (
    tester,
  ) async {
    answer = const Error(
      ValidationFailure(message: 'El RIF ya tiene un certificado en trámite.'),
    );
    await pump(tester);
    await toPin(tester);
    await fill(tester, _pin);
    await tap(tester, 'certificate_request_custody');
    await tap(tester, 'certificate_request_submit');

    expect(
      find.text('El RIF ya tiene un certificado en trámite.'),
      findsOneWidget,
    );
    expect(byKey('certificate_request_step_2'), findsOneWidget);

    await fill(tester, 'Fact#2027x');
    expect(
      find.text('El RIF ya tiene un certificado en trámite.'),
      findsNothing,
    );
  });

  testWidgets('la biometría termina la solicitud y ofrece ir al inicio', (
    tester,
  ) async {
    await pump(tester);
    await toLiveness(tester);

    await tap(tester, 'certificate_request_selfie_take');

    expect(livenessFor, ['6f40c48b-0942-494b-8207-71f99114a1ed']);
    expect(find.text('Solicitud enviada'), findsOneWidget);
    await tester.tap(byKey('certificate_request_done'));
    expect(done, 1);
  });

  testWidgets('una biometría rechazada se explica y se puede repetir', (
    tester,
  ) async {
    livenessAnswers = [
      const LivenessResult(
        LivenessOutcome.rejected,
        message: 'No pudimos verificar tu biometría.',
      ),
      const LivenessResult(LivenessOutcome.verified),
    ];
    await pump(tester);
    await toLiveness(tester);

    await tap(tester, 'certificate_request_selfie_take');
    expect(find.text('No pudimos verificar tu biometría.'), findsOneWidget);
    expect(find.text('Intentar de nuevo'), findsOneWidget);
    expect(byKey('certificate_request_step_3'), findsOneWidget);

    await tap(tester, 'certificate_request_selfie_take');
    expect(livenessFor, hasLength(2));
    expect(find.text('Solicitud enviada'), findsOneWidget);
  });

  testWidgets('cancelar la biometría deja el paso como estaba', (
    tester,
  ) async {
    livenessAnswers = [const LivenessResult(LivenessOutcome.canceled)];
    await pump(tester);
    await toLiveness(tester);

    await tap(tester, 'certificate_request_selfie_take');
    expect(byKey('certificate_request_step_3'), findsOneWidget);
    expect(byKey('certificate_request_liveness_error'), findsNothing);
    expect(find.text('Verificar identidad'), findsOneWidget);
  });

  testWidgets('sin SDK ni simulacion avisa que no esta disponible', (
    tester,
  ) async {
    livenessAnswers = [const LivenessResult(LivenessOutcome.unavailable)];
    await pump(tester);
    await toLiveness(tester);

    await tap(tester, 'certificate_request_selfie_take');
    expect(find.textContaining('todavía no está disponible'), findsOneWidget);
  });

  testWidgets('en debug muestra el customerId que recibira la SDK', (
    tester,
  ) async {
    await pump(tester);
    await toLiveness(tester);

    expect(
      find.text('Registro en Apacuana: 6f40c48b-0942-494b-8207-71f99114a1ed'),
      findsOneWidget,
    );
  });

  testWidgets('sin permiso de camara lo explica', (tester) async {
    cameraFailure = CameraFailure.permissionDenied;
    await pump(tester);
    await tap(tester, 'certificate_request_id_take');

    expect(find.textContaining('No tenemos permiso'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(byKey('certificate_request_step_1'), findsOneWidget);
  });

  testWidgets('una solicitud ya enviada no vuelve a pedir nada', (
    tester,
  ) async {
    await pump(
      tester,
      request: const AsyncData(
        CertificateAppRequest(
          id: 'sol-1',
          taxId: 'V-12345678-9',
          status: CertificateAppRequestStatus.inReview,
        ),
      ),
    );

    expect(find.text('Esta solicitud ya se envió'), findsOneWidget);
    expect(byKey('certificate_request_id_take'), findsNothing);
  });

  testWidgets('un QR que no existe muestra el error y deja reintentar', (
    tester,
  ) async {
    await pump(
      tester,
      request: const AsyncError(
        FailureException(
          NotFoundFailure(message: 'La solicitud no existe.'),
        ),
        StackTrace.empty,
      ),
    );

    expect(find.text('La solicitud no existe.'), findsOneWidget);
    expect(byKey('certificate_request_retry'), findsOneWidget);
  });

  testWidgets('aguanta 320 px con la tipografia al 160 % en cada paso', (
    tester,
  ) async {
    await pump(tester, size: const Size(320, 640), textScale: 1.6);
    expect(tester.takeException(), isNull);
    await toPin(tester);
    expect(tester.takeException(), isNull);
    await fill(tester, _pin);
    await tap(tester, 'certificate_request_custody');
    await tap(tester, 'certificate_request_submit');
    expect(tester.takeException(), isNull);
  });
}
