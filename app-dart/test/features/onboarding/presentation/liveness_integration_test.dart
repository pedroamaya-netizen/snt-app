import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/bcs_liveness_service.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/app_theme.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/verified_seal.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/saime_identity.dart';
import 'package:seniat/features/onboarding/domain/entities/sex.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_verification_providers.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';

import '../../../support/fake_runtime_environment.dart';

class _MockRepository extends Mock implements IdentityVerificationRepository {}

class _FakeBcsLivenessService implements BcsLivenessService {
  _FakeBcsLivenessService(this.result);

  final BcsVerificationResult result;
  int verifyCalls = 0;
  String? receivedCode;

  @override
  Future<void> setColors(Color primary, Color onPrimary) async {}

  @override
  Future<BcsVerificationResult> verify(String transactionCode) async {
    verifyCalls++;
    receivedCode = transactionCode;
    return result;
  }
}

final _documento = IdentityDocument.fromParts(
  nationality: 'V',
  number: '13615115',
);

/// Arma la verificacion con los valores crudos que devuelve el proveedor.
FaceVerification _verificacion({
  String status = 'Created',
  String result = '',
  SaimeIdentity? identity,
}) => FaceVerification(
  code: 'saime-code',
  status: FaceVerificationStatus.fromName(status),
  result: FaceVerificationResult.fromName(result),
  rawStatus: status,
  rawResult: result,
  identity: identity,
);

/// Avanza el reloj hasta que el flujo termine.
///
/// **No se usa `pumpAndSettle`**: la pantalla muestra un
/// `CircularProgressIndicator`, que anima indefinidamente, asi que nunca queda
/// "en reposo" y `pumpAndSettle` agota su tiempo. Avanzar a pasos fijos ademas
/// deja correr los `Future.delayed` entre consulta y consulta del resultado.
Future<void> _run(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

const _process = ProcessStep(
  name: 'Registro de persona natural',
  step: 1,
  total: 7,
);

void main() {
  setUpAll(() => registerFallbackValue(_documento));

  late _MockRepository repository;
  late FakeRuntimeEnvironment runtime;
  late FakeEnvironmentPrompter prompter;

  setUp(() {
    runtime = FakeRuntimeEnvironment();
    prompter = FakeEnvironmentPrompter();
    repository = _MockRepository();
    when(() => repository.start(any())).thenAnswer(
      (_) async => Success(_verificacion()),
    );
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required BcsLivenessService bcs,
    required ValueChanged<LivenessOutcome> onOutcome,
    ValueChanged<FaceVerification>? onVerified,
    IdentityDocument? document,
    // Indicador explicito: con `document ?? _documento` no habria forma de
    // pedir el caso "sin documento", porque pasar null daria el de por defecto.
    bool omitDocument = false,
    VoidCallback? onBack,
    ProcessStep process = _process,
    bool run = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bcsLivenessServiceProvider.overrideWithValue(bcs),
          runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
          environmentPrompterProvider.overrideWithValue(prompter),
          identityVerificationRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: LivenessCaptureScreen(
            document: omitDocument ? null : (document ?? _documento),
            onOutcome: onOutcome,
            onVerified: onVerified,
            onBack: onBack,
            process: process,
          ),
        ),
      ),
    );
    if (run) await _run(tester);
  }

  group('exito en el lugar', () {
    // Captura terminada y SAIME aprobo en la primera consulta. Los dobles
    // responden al instante: unos `pump()` sin tiempo alcanzan para llegar al
    // sello, y desde ahi se cronometra la espera.
    setUp(() {
      when(() => repository.status(any())).thenAnswer(
        (_) async =>
            Success(_verificacion(status: 'Closed', result: 'Verified')),
      );
    });

    Future<void> untilVerified(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump();
      }
    }

    testWidgets('muestra "Identidad validada" y avisa a los 2 s', (
      tester,
    ) async {
      LivenessOutcome? outcome;
      await pumpScreen(
        tester,
        bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
        onOutcome: (value) => outcome = value,
        run: false,
      );
      await untilVerified(tester);

      expect(find.text('Identidad validada'), findsOneWidget);
      expect(find.text('Tu rostro coincide con tu cédula.'), findsOneWidget);
      expect(find.byType(VerifiedSeal), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1900));
      expect(outcome, isNull);
      await tester.pump(const Duration(milliseconds: 200));
      expect(outcome, LivenessOutcome.success);
    });

    testWidgets('salir durante la espera no avisa', (tester) async {
      LivenessOutcome? outcome;
      await pumpScreen(
        tester,
        bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
        onOutcome: (value) => outcome = value,
        run: false,
      );
      await untilVerified(tester);
      expect(find.text('Identidad validada'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
      expect(outcome, isNull);
    });
  });

  testWidgets('le pasa al SDK el codigo que emitio SAIME', (tester) async {
    // Es el corazon de la integracion: el codigo no sale de la configuracion
    // sino de la transaccion que acaba de crear el backend.
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(_verificacion(status: 'Closed', result: 'Verified')),
    );
    final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: bcs,
      onOutcome: (value) => outcome = value,
    );

    expect(bcs.verifyCalls, 1);
    expect(bcs.receivedCode, 'saime-code');
    expect(outcome, LivenessOutcome.success);
  });

  testWidgets('debug abre BCS sin interponer una pantalla de diagnostico', (
    tester,
  ) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(_verificacion(status: 'Closed', result: 'Verified')),
    );
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (value) => outcome = value,
    );

    expect(find.text('Respuesta del backend'), findsNothing);
    expect(outcome, LivenessOutcome.success);
  });

  testWidgets('manda el documento normalizado al crear la transaccion', (
    tester,
  ) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(_verificacion(status: 'Closed', result: 'Verified')),
    );

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      document: IdentityDocument.tryParse('V-00.000.001'),
      onOutcome: (_) {},
    );

    final capturado =
        verify(() => repository.start(captureAny())).captured.single
            as IdentityDocument;
    expect(capturado.serial, 'V-00000001');
  });

  testWidgets('el estado de carga queda centrado en la pantalla', (
    tester,
  ) async {
    // Regresion: sin botones, la Column medía lo que su texto mas ancho y
    // quedaba pegada a la izquierda. Se congela en "Preparando la
    // verificacion" con una creacion de transaccion que no termina nunca.
    when(
      () => repository.start(any()),
    ).thenAnswer((_) => Completer<Result<FaceVerification>>().future);

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (_) {},
    );

    final screenCenter = tester.getCenter(find.byType(Scaffold)).dx;
    for (final text in [
      'Preparando la verificación',
      'Estamos registrando tu solicitud ante el SAIME.',
    ]) {
      expect(
        tester.getCenter(find.text(text)).dx,
        moreOrLessEquals(screenCenter, epsilon: 0.5),
        reason: '"$text" tiene que quedar centrado',
      );
    }
  });

  testWidgets('sin documento no crea transaccion ni abre BCS', (tester) async {
    final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

    await pumpScreen(
      tester,
      bcs: bcs,
      omitDocument: true,
      onOutcome: (_) {},
    );

    expect(bcs.verifyCalls, 0);
    verifyNever(() => repository.start(any()));
    expect(find.text('Falta tu documento de identidad'), findsOneWidget);
  });

  testWidgets('si no se puede crear la transaccion, no abre la camara', (
    tester,
  ) async {
    when(() => repository.start(any())).thenAnswer(
      (_) async => const Error(
        ServerFailure(statusCode: 500, message: 'SAIME no responde'),
      ),
    );
    final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

    await pumpScreen(
      tester,
      bcs: bcs,
      onOutcome: (_) {},
    );

    expect(bcs.verifyCalls, 0);
    expect(find.text('No pudimos iniciar la verificación'), findsOneWidget);
    expect(find.text('SAIME no responde'), findsOneWidget);
  });

  testWidgets('DONE no alcanza: consulta el resultado antes de decidir', (
    tester,
  ) async {
    // `DONE` solo dice que la captura termino. Darlo por aprobado seria dejar
    // pasar a cualquiera que ponga la cara frente a la camara.
    when(() => repository.status(any())).thenAnswer(
      (_) async =>
          Success(_verificacion(status: 'Closed', result: 'NotVerified')),
    );
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (value) => outcome = value,
    );

    verify(() => repository.status('saime-code')).called(1);
    expect(outcome, LivenessOutcome.failed);
  });

  testWidgets('un estado desconocido NO se toma como aprobado', (tester) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async =>
          Success(_verificacion(status: 'Closed', result: 'AlgoNuevo')),
    );
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (value) => outcome = value,
    );

    expect(outcome, LivenessOutcome.failed);
  });

  testWidgets('insiste mientras SAIME responda PENDING', (tester) async {
    var consultas = 0;
    when(() => repository.status(any())).thenAnswer((_) async {
      consultas++;
      return Success(
        consultas < 3
            ? _verificacion(status: 'InProgress')
            : _verificacion(status: 'Closed', result: 'Verified'),
      );
    });
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (value) => outcome = value,
    );

    expect(consultas, 3);
    expect(outcome, LivenessOutcome.success);
  });

  testWidgets('PoorQuality ofrece repetir la captura, no falla', (
    tester,
  ) async {
    // El proveedor deja la transaccion en `InProgress` justamente para que se
    // pueda repetir. Tratarlo como rechazo expulsaria a alguien por tener mala
    // luz.
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'InProgress', result: 'PoorQuality'),
      ),
    );
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (value) => outcome = value,
    );

    expect(outcome, isNull, reason: 'no es un desenlace: es otro intento');
    expect(find.text('Repitamos la captura'), findsOneWidget);
    expect(find.textContaining('buena luz'), findsOneWidget);
  });

  testWidgets('NotVerifiable explica como corregir, no habla de luz', (
    tester,
  ) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'InProgress', result: 'NotVerifiable'),
      ),
    );

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (_) {},
    );

    expect(find.textContaining('dentro del marco'), findsOneWidget);
  });

  testWidgets('repetir reusa la transaccion, no crea otra', (tester) async {
    // Crear una transaccion nueva desperdiciaria los intentos que la anterior
    // todavia tiene disponibles.
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'InProgress', result: 'PoorQuality'),
      ),
    );
    final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

    await pumpScreen(
      tester,
      bcs: bcs,
      onOutcome: (_) {},
    );

    await tester.ensureVisible(find.text('Intentar de nuevo'));
    await tester.tap(find.text('Intentar de nuevo'));
    await _run(tester);

    verify(() => repository.start(any())).called(1);
    expect(bcs.verifyCalls, 2);
    expect(bcs.receivedCode, 'saime-code');
  });

  testWidgets('tras tres capturas deja de ofrecer reintento', (tester) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'InProgress', result: 'PoorQuality'),
      ),
    );

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onOutcome: (_) {},
    );

    // Primera captura hecha por el pump; quedan dos reintentos.
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Intentar de nuevo'));
      await tester.tap(find.text('Intentar de nuevo'));
      await _run(tester);
    }

    expect(find.text('Agotamos los intentos de captura'), findsOneWidget);
    expect(find.text('Intentar de nuevo'), findsNothing);
  });

  testWidgets('error de conexion conserva el desenlace no disponible', (
    tester,
  ) async {
    LivenessOutcome? outcome;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.connectionError),
      onOutcome: (value) => outcome = value,
    );

    expect(outcome, LivenessOutcome.unavailable);
  });

  testWidgets('la verificacion aprobada se entrega antes del desenlace', (
    tester,
  ) async {
    const identity = SaimeIdentity(givenNames: 'PEDRO', sex: Sex.male);
    when(() => repository.status(any())).thenAnswer(
      (_) async => Success(
        _verificacion(status: 'Closed', result: 'Verified', identity: identity),
      ),
    );
    final events = <String>[];
    FaceVerification? received;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onVerified: (verification) {
        received = verification;
        events.add('verified');
      },
      onOutcome: (value) => events.add('outcome:${value.name}'),
    );

    expect(events, ['verified', 'outcome:success']);
    expect(received?.identity, identity);
  });

  testWidgets('una verificacion rechazada no se entrega', (tester) async {
    when(() => repository.status(any())).thenAnswer(
      (_) async =>
          Success(_verificacion(status: 'Closed', result: 'NotVerified')),
    );
    FaceVerification? received;

    await pumpScreen(
      tester,
      bcs: _FakeBcsLivenessService(BcsVerificationResult.done),
      onVerified: (verification) => received = verification,
      onOutcome: (_) {},
    );

    expect(received, isNull);
  });

  group('entorno de ejecucion', () {
    testWidgets('con hooking no crea la transaccion ni abre el SDK', (
      tester,
    ) async {
      runtime.signals = {EnvironmentSignal.hooking};
      final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

      await pumpScreen(tester, bcs: bcs, onOutcome: (_) {});

      verifyNever(() => repository.start(any()));
      expect(bcs.verifyCalls, 0);
      expect(find.text(environmentStoppedMessage), findsOneWidget);
      expect(prompter.blocked, hasLength(1));
    });

    testWidgets('con root aceptado crea la transaccion como siempre', (
      tester,
    ) async {
      runtime.signals = {EnvironmentSignal.root};
      prompter.rootAnswer = true;
      when(() => repository.status(any())).thenAnswer(
        (_) async =>
            Success(_verificacion(status: 'Closed', result: 'Verified')),
      );
      final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);
      LivenessOutcome? outcome;

      await pumpScreen(
        tester,
        bcs: bcs,
        onOutcome: (value) => outcome = value,
      );

      verify(() => repository.start(any())).called(1);
      expect(prompter.rootCalls, 1);
      expect(bcs.verifyCalls, 1);
      expect(outcome, LivenessOutcome.success);
    });

    testWidgets('un reintento pedido por SAIME vuelve a mirar el entorno', (
      tester,
    ) async {
      when(() => repository.status(any())).thenAnswer(
        (_) async => Success(
          _verificacion(status: 'InProgress', result: 'PoorQuality'),
        ),
      );
      final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

      await pumpScreen(tester, bcs: bcs, onOutcome: (_) {});
      expect(bcs.verifyCalls, 1);
      expect(runtime.calls, 1);

      // La herramienta aparece entre el primer intento y el reintento.
      runtime.signals = {EnvironmentSignal.hooking};
      await tester.ensureVisible(find.text('Intentar de nuevo'));
      await tester.tap(find.text('Intentar de nuevo'));
      await _run(tester);

      expect(runtime.calls, 2);
      expect(bcs.verifyCalls, 1);
      expect(find.text(environmentStoppedMessage), findsOneWidget);
    });

    testWidgets('un doble toque en "Intentar de nuevo" abre el SDK una vez', (
      tester,
    ) async {
      when(() => repository.status(any())).thenAnswer(
        (_) async => Success(
          _verificacion(status: 'InProgress', result: 'PoorQuality'),
        ),
      );
      final bcs = _FakeBcsLivenessService(BcsVerificationResult.done);

      await pumpScreen(tester, bcs: bcs, onOutcome: (_) {});
      expect(bcs.verifyCalls, 1);

      // El nativo tarda en responder: el boton sigue a la vista.
      final gate = runtime.gate = Completer<void>();
      await tester.ensureVisible(find.text('Intentar de nuevo'));
      await tester.tap(find.text('Intentar de nuevo'));
      await tester.pump();
      await tester.tap(find.text('Intentar de nuevo'), warnIfMissed: false);
      await tester.pump();

      gate.complete();
      runtime.gate = null;
      await _run(tester);

      expect(bcs.verifyCalls, 2);
    });
  });
}
