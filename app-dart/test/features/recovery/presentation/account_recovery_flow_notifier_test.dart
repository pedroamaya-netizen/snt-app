import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/captcha/captcha_challenge.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/captcha/captcha_notifier.dart';
import 'package:seniat/core/captcha/captcha_providers.dart';
import 'package:seniat/core/captcha/captcha_repository.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity/person_company.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/taxpayer/taxpayer_update_repository.dart';
import 'package:seniat/features/recovery/data/simulated_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/activation_entry.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/recovery_identify_step.dart';
import 'package:seniat/features/recovery/presentation/recovery_providers.dart';

import '../../../support/fake_activation_entry_repository.dart';
import '../../../support/fake_process_address_repository.dart';
import '../../../support/fake_reactivation_repository.dart';
import '../../../support/tiny_png.dart';

class _Repository extends SimulatedAccountRecoveryRepository {
  _Repository() : super(delay: Duration.zero);

  String? lastSerial;
  String? lastCaptchaToken;

  @override
  Future<RecoveryReply<void>> start({
    required String serial,
    String? captchaToken,
  }) {
    lastSerial = serial;
    lastCaptchaToken = captchaToken;
    return super.start(serial: serial, captchaToken: captchaToken);
  }
}

class _Captcha extends Captcha {
  int refreshes = 0;

  @override
  Future<CaptchaChallenge> build() async =>
      CaptchaChallenge(token: 'captcha-1', image: kTinyPng);

  @override
  Future<void> refresh() async => refreshes++;
}

class _CaptchaRepository extends Mock implements CaptchaRepository {
  bool accepts = true;

  /// Cuantas veces se verifico un captcha.
  int checks = 0;

  @override
  Future<Result<bool>> verifyCaptcha({
    required String token,
    required String code,
  }) async {
    checks++;
    return Success(accepts);
  }
}

/// Registra las escrituras sobre la cuenta.
class _Updates implements TaxpayerUpdateRepository {
  final List<String> calls = [];

  /// Con valor, la escritura del domicilio falla con el.
  Failure? addressFailure;

  @override
  Future<Result<FiscalAddress?>> fiscalAddress() async => const Success(null);

  @override
  Future<Result<void>> updateFiscalAddress(FiscalAddress address) async {
    calls.add('address');
    final failure = addressFailure;
    return failure == null ? const Success(null) : Error(failure);
  }
}

void main() {
  const code = SimulatedAccountRecoveryRepository.demoCode;
  late ProviderContainer container;
  late _Repository repository;
  late _Captcha captcha;
  late _CaptchaRepository captchaRepository;
  late FakeReactivationRepository reactivation;
  late _Updates updates;
  late FakeProcessAddressRepository processAddress;

  AccountRecoveryFlow flow() =>
      container.read(accountRecoveryFlowProvider.notifier);
  AccountRecoveryState state() => container.read(accountRecoveryFlowProvider);

  setUp(() async {
    reactivation = FakeReactivationRepository();
    updates = _Updates();
    processAddress = FakeProcessAddressRepository();
    repository = _Repository();
    captcha = _Captcha();
    captchaRepository = _CaptchaRepository();
    container = ProviderContainer(
      overrides: [
        identityRecoveryRepositoryProvider.overrideWithValue(null),
        accountRecoveryRepositoryProvider.overrideWithValue(repository),
        captchaProvider.overrideWith(() => captcha),
        captchaRepositoryProvider.overrideWithValue(captchaRepository),
        reactivationRepositoryProvider.overrideWithValue(reactivation),
        pendingOnboardingRepositoryProvider.overrideWithValue(
          FakePendingOnboardingRepository(reactivation),
        ),
        taxpayerUpdateRepositoryProvider.overrideWithValue(updates),
        processAddressRepositoryProvider.overrideWithValue(processAddress),
      ],
    );
    addTearDown(container.dispose);
    // Con el aviso encendido, como si el backend ya hubiera pedido el
    // captcha: casi todos estos tests abren con el. El camino sin aviso tiene
    // su grupo.
    container.read(captchaGateProvider.notifier).require();
    // En la app lo mantiene vivo el campo del captcha.
    container.listen(captchaProvider, (_, _) {});
    await container.read(captchaProvider.future);
    await flow().open('V', '12345678', 'GYQ8JZ');
    await flow().findPerson();
  });

  group('pending onboarding with the login session', () {
    void startPending() => flow().startPending(
      letter: 'V',
      number: '26848693',
      pending: const RecoveryForPending(
        holderName: 'Ana Perez',
        username: 'aperez',
      ),
    );

    test('opens without captcha and closes without a password', () async {
      startPending();
      reactivation.calls.clear();

      expect(flow().closesWithSession, isTrue);
      expect(await flow().openWithSession(), isNull);
      expect(await flow().closeWithSession(), isNull);

      expect(reactivation.calls, ['openPending', 'completePending:process-1']);
      expect(flow().takeSession(), FakeReactivationRepository.tokens);
      // Un cierre hecho no se repite.
      expect(await flow().closeWithSession(), isNull);
      expect(reactivation.calls, hasLength(2));
    });

    test('a new pending process forgets the saved address', () async {
      startPending();
      expect(await flow().openWithSession(), isNull);
      expect(await flow().saveAddress(const FiscalAddress()), isNull);
      expect(flow().addressSaved, isTrue);

      // La sesion del proceso vencio y la tarjeta abre otro: su cierre tiene
      // que pasar otra vez por el domicilio.
      expect(await flow().openWithSession(), isNull);
      expect(flow().addressSaved, isFalse);
    });

    test('a rejected open keeps its reason for the router', () async {
      reactivation.openReply = const RecoveryRejected(
        RecoveryRejection.cannotStart,
        'Esta sesión no puede completar la inscripción.',
      );
      startPending();

      expect(
        await flow().openWithSession(),
        'Esta sesión no puede completar la inscripción.',
      );
      expect(flow().openRejection, RecoveryRejection.cannotStart);
    });

    test('closing without an open process says so and calls nothing', () async {
      startPending();
      reactivation.calls.clear();

      expect(await flow().closeWithSession(), isNotNull);
      expect(reactivation.calls, isEmpty);
    });

    test('outside the pending onboarding it does not close with the '
        'session', () {
      flow().start(reactivating: true);

      expect(flow().closesWithSession, isFalse);
    });
  });

  group('opening from an identified company (backend fde0049d)', () {
    test('opens with the company session and no captcha', () async {
      flow().start(reactivating: true, companySessionToken: 'legal-1');
      reactivation.calls.clear();
      final captchaChecks = captchaRepository.checks;

      expect(flow().opensWithCompany, isTrue);
      expect(await flow().openForCompany('V', '17855550'), isNull);

      expect(reactivation.calls, ['openForCompany:V-17855550:legal-1']);
      expect(captchaRepository.checks, captchaChecks);
      expect(state().serial, 'V-17855550');
      expect(state().companySessionToken, 'legal-1');
      // Los pasos siguientes son los de siempre.
      expect(await flow().startFaceCheck(), isA<Success<String>>());
    });

    test('a session the server no longer accepts falls back to the '
        'captcha', () async {
      reactivation.openForCompanyReply = const RecoveryRejected(
        RecoveryRejection.companySession,
        'Esta identificación de la empresa ya no admite más personas.',
      );
      flow().start(reactivating: true, companySessionToken: 'legal-1');

      expect(
        await flow().openForCompany('V', '17855550'),
        AccountRecoveryFlow.companySessionMessage,
      );
      expect(flow().opensWithCompany, isFalse);
      expect(state().companySessionToken, isNull);
      expect(flow().openRejection, isNull);
      expect(state().reactivating, isTrue);

      reactivation.calls.clear();
      expect(await flow().open('V', '17855550', 'GYQ8JZ'), isNull);
      expect(reactivation.calls.single, startsWith('open:V-17855550:'));
    });

    test('other rejections keep their reason for the router', () async {
      reactivation.openForCompanyReply = const RecoveryRejected(
        RecoveryRejection.alreadyActive,
        'Usted ya completó este proceso.',
      );
      flow().start(reactivating: true, companySessionToken: 'legal-1');

      await flow().openForCompany('V', '17855550');

      expect(flow().openRejection, RecoveryRejection.alreadyActive);
      expect(flow().opensWithCompany, isTrue);
    });

    test('an expired process does not ask for a captcha it will not '
        'show', () {
      flow().start(reactivating: true, companySessionToken: 'legal-1');
      expect(flow().expiredText, isNot(contains('captcha')));

      flow().start(reactivating: true);
      expect(flow().expiredText, AccountRecoveryFlow.expiredMessage);
    });

    test('without a session token it opens as always', () {
      flow().start(reactivating: true);

      expect(flow().opensWithCompany, isFalse);
    });
  });

  group('company mode', () {
    const bruno = RecoveredPerson(
      fullName: 'Bruno Salcedo',
      rif: 'V222222222',
      email: 'bruno.salcedo@correo.com',
      phone: '0412 222 2222',
    );

    test('starts with the panel cedula and no captcha', () {
      repository.lastSerial = null;
      flow().startForCompany(
        letter: 'V',
        number: '22222222',
        company: const RecoveryForCompany(
          holderName: 'Bruno Salcedo',
          rif: 'V222222222',
          linked: true,
          simulatedPerson: bruno,
        ),
      );

      expect(state().serial, 'V-22222222');
      expect(state().company?.linked, isTrue);
      expect(state().person, isNull);
      expect(repository.lastSerial, isNull, reason: 'no abre nada');
    });

    test('a test cedula finds its demo person without the backend', () async {
      flow().startForCompany(
        letter: 'V',
        number: '22222222',
        company: const RecoveryForCompany(
          holderName: 'Bruno Salcedo',
          rif: 'V222222222',
          linked: true,
          simulatedPerson: bruno,
        ),
      );

      expect(await flow().findPerson(), PersonLookup.found);
      expect(state().person, bruno);
    });
  });

  group('open', () {
    test('verifica el captcha, lo consume y renueva el desafio', () async {
      expect(repository.lastCaptchaToken, 'captcha-1');
      expect(repository.lastSerial, 'V-12345678');
      expect(captcha.refreshes, 1);
    });

    test('un captcha errado no abre nada ni cambia el desafio', () async {
      flow().reset();
      repository.lastCaptchaToken = null;
      captchaRepository.accepts = false;

      final error = await flow().open('V', '99999999', 'XXXXXX');

      expect(error, RecoveryIdentifyStep.wrongCaptchaMessage);
      expect(repository.lastCaptchaToken, isNull);
      expect(state().number, isEmpty);
      expect(captcha.refreshes, 1);
    });
  });

  test('arma el serial con la letra y encuentra a la persona', () {
    expect(state().serial, 'V-12345678');
    expect(state().person, SimulatedAccountRecoveryRepository.demoPerson);
  });

  test('el orden es correo, telefono y despues nada', () async {
    expect(state().nextChannel, RecoveryChannel.email);

    await flow().verifyCode(RecoveryChannel.email, code);
    expect(state().nextChannel, RecoveryChannel.sms);

    await flow().verifyCode(RecoveryChannel.sms, code);
    expect(state().nextChannel, isNull);
  });

  test('confirmar el dato registrado no lo marca como cambiado', () async {
    await flow().verifyCode(RecoveryChannel.email, code);

    expect(state().verified, {RecoveryChannel.email});
    expect(state().changed, isEmpty);
    expect(
      state().person?.email,
      SimulatedAccountRecoveryRepository.demoEmail,
    );
  });

  test('un dato nuevo reemplaza al registrado y queda cambiado', () async {
    await flow().sendCode(RecoveryChannel.sms, newDestination: '0412 000 0000');
    await flow().verifyCode(RecoveryChannel.sms, code, isNewDestination: true);

    expect(state().person?.phone, '0412 000 0000');
    expect(state().changed, {RecoveryChannel.sms});
    expect(state().verified, {RecoveryChannel.sms});
  });

  test('un codigo errado devuelve el mensaje y no confirma', () async {
    final error = await flow().verifyCode(RecoveryChannel.email, '000000');

    expect(error, SimulatedAccountRecoveryRepository.wrongCodeMessage);
    expect(state().verified, isEmpty);
  });

  test('reset olvida todo, tambien la verificacion del SAIME', () {
    flow()
      ..saimeVerified = true
      ..reset();

    expect(state(), const AccountRecoveryState());
    expect(flow().saimeVerified, isFalse);
  });

  group('reactivation process', () {
    Future<void> openProcess() async {
      flow().start(reactivating: true);
      expect(flow().usesProcess, isTrue);
      expect(await flow().open('V', '17855550', 'GYQ8JZ'), isNull);
    }

    test('opens with the captcha and keeps the ticket', () async {
      await openProcess();

      expect(reactivation.calls, ['open:V-17855550:captcha-1']);
      expect(repository.lastSerial, isNot('V-17855550'));
      expect(state().serial, 'V-17855550');
      expect(captcha.refreshes, greaterThan(0));
    });

    test('a rejected open keeps the reason for the router', () async {
      reactivation.openReply = const RecoveryRejected(
        RecoveryRejection.alreadyActive,
        'Usted ya completó este proceso.',
      );
      flow().start(reactivating: true);

      expect(
        await flow().open('V', '17855550', 'GYQ8JZ'),
        'Usted ya completó este proceso.',
      );
      expect(flow().openRejection, RecoveryRejection.alreadyActive);
    });

    test('the face check uses the process reference', () async {
      await openProcess();

      expect(
        await flow().startFaceCheck(),
        isA<Success<String>>().having((s) => s.value, 'value', 'bcs-code'),
      );
      expect(reactivation.calls.last, 'face:V-17855550:N-ref-1');
    });

    test('a confirmed identity stores the person', () async {
      await openProcess();
      flow().saimeVerified = true;

      final check = await flow().checkIdentity();

      expect(check, isA<Success<IdentityCheck>>());
      expect(state().person, FakeReactivationRepository.person);
      expect(await flow().findPerson(), PersonLookup.found);
    });

    test('repeated identity keeps the companies', () async {
      const companies = PersonCompanies([
        PersonCompany(
          rif: 'J313371661',
          legalName: 'INVERSIONES ACME, C.A.',
          role: 'REPRESENTANTE LEGAL',
          activated: true,
        ),
      ]);
      reactivation.identityReplies = [
        RecoveryOk(
          IdentityConfirmed(
            FakeReactivationRepository.person.copyWith(companies: companies),
          ),
        ),
        // Repetida con la identidad ya confirmada: el servidor ya no las lee.
        const RecoveryOk(IdentityConfirmed(FakeReactivationRepository.person)),
      ];
      await openProcess();

      await flow().checkIdentity();
      await flow().checkIdentity();

      expect(state().person?.companies, companies);
    });

    test('a pending identity is a failed lookup without a camera', () async {
      reactivation.identityReplies = const [RecoveryOk(IdentityPending())];
      await openProcess();

      expect(await flow().findPerson(), PersonLookup.failed);
      expect(flow().lookupError, contains('verificación de identidad'));
    });

    test('codes go to the process with their verification id', () async {
      await openProcess();
      await flow().findPerson();

      expect(await flow().sendCode(RecoveryChannel.email), isNull);
      expect(await flow().verifyCode(RecoveryChannel.email, '654321'), isNull);

      expect(reactivation.calls.sublist(2), [
        'otp:email:ana@dominio.com',
        'validate:verification-email:654321',
      ]);
      expect(state().verified, {RecoveryChannel.email});
    });

    test('the cap of sends turns resending off until it sends again', () async {
      // `OTP_TOO_MANY_SENDS` (2026-11-30): quinto pedido del mismo canal.
      await openProcess();
      await flow().findPerson();
      reactivation.sendReply = const RecoveryRejected(
        RecoveryRejection.tooManyCodes,
        'Ya solicitó el máximo de códigos para este dato de contacto.',
      );

      expect(await flow().sendCode(RecoveryChannel.email), isNotNull);
      expect(flow().sendsExhausted, isTrue);

      reactivation.sendReply = null;
      expect(await flow().sendCode(RecoveryChannel.sms), isNull);
      expect(flow().sendsExhausted, isFalse);
    });

    test('a wrong code keeps the same verification while attempts '
        'remain', () async {
      reactivation.verifyReply = const RecoveryRejected(
        RecoveryRejection.wrongCode,
        'El código es incorrecto. Te quedan 2 intentos.',
        remainingAttempts: 2,
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      expect(flow().sentCode(RecoveryChannel.email)?.attemptsLeft, 3);

      await flow().verifyCode(RecoveryChannel.email, '000000');
      expect(flow().codeWasWrong, isTrue);
      expect(flow().canRetryCode(RecoveryChannel.email), isTrue);
      expect(flow().sentCode(RecoveryChannel.email)?.attemptsLeft, 2);

      reactivation.verifyReply = const RecoveryOk(null);
      expect(await flow().verifyCode(RecoveryChannel.email, '654321'), isNull);
      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        [
          'validate:verification-email:000000',
          'validate:verification-email:654321',
        ],
      );
      expect(flow().codeWasWrong, isFalse);
      expect(flow().canRetryCode(RecoveryChannel.email), isFalse);
    });

    test(
      'without remainingAttempts it can be retried, count unknown',
      () async {
        reactivation.verifyReply = const RecoveryRejected(
          RecoveryRejection.wrongCode,
          'El código es incorrecto.',
        );
        await openProcess();
        await flow().findPerson();
        await flow().sendCode(RecoveryChannel.email);
        await flow().verifyCode(RecoveryChannel.email, '000000');

        expect(flow().canRetryCode(RecoveryChannel.email), isTrue);
        expect(flow().sentCode(RecoveryChannel.email)?.attemptsLeft, isNull);
      },
    );

    test('an expired code asks for a new one', () async {
      reactivation.verifyReply = const RecoveryRejected(
        RecoveryRejection.codeExpired,
        'El código venció. Solicite uno nuevo.',
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '000000');

      expect(flow().codeWasWrong, isFalse);
      expect(flow().canRetryCode(RecoveryChannel.email), isFalse);
    });

    // Antes cualquier respuesta que no fuera un corte de red lo tiraba.
    test('the 503 of the attempt counter keeps the code', () async {
      reactivation.verifyReply = const RecoveryFailed(
        ServerFailure(
          statusCode: 503,
          message: ContactOtp.unavailableMessage,
          code: ContactOtp.unavailableCode,
        ),
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);

      expect(
        await flow().verifyCode(RecoveryChannel.email, '654321'),
        ContactOtp.unavailableMessage,
      );
      expect(flow().codeWasWrong, isFalse);
      expect(flow().canRetryCode(RecoveryChannel.email), isTrue);
      expect(flow().sentCode(RecoveryChannel.email)?.attemptsLeft, 3);
    });

    // Sin el `verificationId` del ultimo envio, el codigo ya se gasto: darlo
    // por bueno dejaba el canal confirmado solo en la app, y el cierre
    // respondia 409 «Confirme su correo y su teléfono antes de crear su
    // clave».
    test('a second code after a spent one asks for a new code', () async {
      reactivation.verifyReply = const RecoveryRejected(
        RecoveryRejection.wrongCode,
        'El código es incorrecto.',
        remainingAttempts: 0,
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '000000');

      expect(
        await flow().verifyCode(RecoveryChannel.email, '111111'),
        AccountRecoveryFlow.spentCodeMessage,
      );
      expect(state().verified, isEmpty);
      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        hasLength(1),
      );
    });

    // Sin respuesta del servidor no se sabe si el codigo se gasto: se deja
    // reintentar con el mismo, como en «Soy nuevo».
    test('a code without a server reply can be retried', () async {
      reactivation.verifyReply = const RecoveryFailed(
        NetworkFailure(message: 'Sin conexión.'),
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '654321');
      expect(flow().canRetryCode(RecoveryChannel.email), isTrue);

      reactivation.verifyReply = const RecoveryOk(null);
      expect(await flow().verifyCode(RecoveryChannel.email, '654321'), isNull);

      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        hasLength(2),
      );
      expect(state().verified, {RecoveryChannel.email});
      expect(flow().canRetryCode(RecoveryChannel.email), isFalse);
    });

    test('a resent code is validated with its own verification', () async {
      reactivation.verifyReply = const RecoveryRejected(
        RecoveryRejection.wrongCode,
        'El código es incorrecto.',
      );
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '000000');

      reactivation.verifyReply = const RecoveryOk(null);
      expect(await flow().sendCode(RecoveryChannel.email), isNull);
      expect(await flow().verifyCode(RecoveryChannel.email, '654321'), isNull);

      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        [
          'validate:verification-email:000000',
          'validate:verification-email:654321',
        ],
      );
      expect(state().verified, {RecoveryChannel.email});
    });

    test('a contact the process already confirmed needs no code', () async {
      reactivation.confirmedChannels = {RecoveryChannel.email};
      await openProcess();
      await flow().findPerson();

      expect(await flow().sendCode(RecoveryChannel.email), isNull);
      // Queda confirmado con la respuesta del envio: no hay codigo que
      // escribir.
      expect(state().verified, {RecoveryChannel.email});
      expect(state().nextChannel, RecoveryChannel.sms);
      expect(await flow().verifyCode(RecoveryChannel.email, '123456'), isNull);

      expect(state().verified, {RecoveryChannel.email});
      expect(
        reactivation.calls.where((call) => call.startsWith('validate')),
        isEmpty,
      );
    });

    // El cierre es quien sabe que contactos tiene confirmados el proceso.
    // Si responde que falta uno, la app olvida lo suyo y la secuencia los
    // vuelve a recorrer: el envio dira cuales ya estan confirmados.
    test('a close without both contacts asks for them again', () async {
      reactivation.completeReply = const RecoveryRejected(
        RecoveryRejection.contactsPending,
        'Confirma tu correo y su teléfono antes de crear su clave.',
      );
      await openProcess();
      await flow().findPerson();
      for (final channel in RecoveryChannel.values) {
        await flow().sendCode(channel);
        await flow().verifyCode(channel, '654321');
      }
      expect(state().nextChannel, isNull);

      expect(
        await flow().savePassword('Abc_1235'),
        'Confirma tu correo y su teléfono antes de crear su clave.',
      );

      expect(state().verified, isEmpty);
      expect(state().nextChannel, RecoveryChannel.email);
      expect(flow().passwordSaved, isFalse);
    });

    // El servidor baja el canal a 'N' en cuanto manda un codigo a otro
    // destino: si la persona vuelve atras sin validarlo, el canal tiene que
    // pedirse de nuevo.
    test('a code to a new destination unconfirms that channel', () async {
      await openProcess();
      await flow().findPerson();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '654321');

      expect(
        await flow().sendCode(
          RecoveryChannel.email,
          newDestination: 'otro@dominio.com',
        ),
        isNull,
      );

      expect(state().verified, isEmpty);
      expect(state().nextChannel, RecoveryChannel.email);
      expect(state().person!.email, 'ana@dominio.com');
    });

    // La sesion del proceso dura 30 minutos. Vencida, el token no sirve y
    // hay que abrir otra con un captcha nuevo: el router vuelve a la cedula.
    test('an expired session is noted and its token dropped', () async {
      await openProcess();
      await flow().findPerson();
      reactivation.sendReply = const RecoveryRejected(
        RecoveryRejection.sessionExpired,
        'Su sesión venció. Comience de nuevo con su cédula.',
      );

      expect(
        await flow().sendCode(RecoveryChannel.email),
        'Su sesión venció. Comience de nuevo con su cédula.',
      );
      expect(flow().sessionExpired, isTrue);

      // Sin token no se llama: hay que abrir otra.
      reactivation.sendReply = null;
      final before = reactivation.calls.length;
      expect(await flow().sendCode(RecoveryChannel.email), isNotNull);
      expect(reactivation.calls, hasLength(before));

      // Abrir otra la deja atras.
      await flow().open('V', '17855550', 'GYQ8JZ');
      expect(flow().sessionExpired, isFalse);
    });

    test('an expired session at the close is noted too', () async {
      reactivation.completeReply = const RecoveryRejected(
        RecoveryRejection.sessionExpired,
        'La inscripción no es válida o ya venció. Comience de nuevo.',
      );
      await openProcess();
      await flow().findPerson();

      await flow().savePassword('Abc_1235');

      expect(flow().sessionExpired, isTrue);
      expect(flow().passwordSaved, isFalse);
    });

    test(
      'the password closes the process once and hands the session',
      () async {
        await openProcess();
        await flow().findPerson();

        expect(await flow().savePassword('Abc_1235'), isNull);
        expect(await flow().savePassword('Abc_1235'), isNull);

        expect(
          reactivation.calls.where((call) => call.startsWith('complete')),
          hasLength(1),
        );
        expect(flow().passwordSaved, isTrue);
        expect(flow().takeSession(), FakeReactivationRepository.tokens);
        expect(flow().takeSession(), isNull);
      },
    );

    test('savesAddressInProcess in the reactivation only', () async {
      await openProcess();
      expect(flow().savesAddressInProcess, isTrue);

      flow().start();
      expect(flow().savesAddressInProcess, isFalse, reason: 'recuperacion');
    });

    test('the address is saved in the process', () async {
      await openProcess();
      const address = FiscalAddress(roadName: 'MIRANDA');

      expect(await flow().saveAddress(address), isNull);

      expect(processAddress.calls, ['address:save:process-1']);
      expect(processAddress.saved, address);
      expect(updates.calls, isEmpty, reason: 'ya no se escribe con el JWT');
      expect(flow().addressSaved, isTrue);

      flow().start(reactivating: true);
      expect(flow().addressSaved, isFalse, reason: 'un recorrido nuevo');
    });

    test('loadAddress prefills the form once', () async {
      processAddress.current = const FiscalAddress(roadName: 'MIRANDA');
      await openProcess();

      await flow().loadAddress();
      expect(state().address.roadName, 'MIRANDA');

      // Lo que la persona ya escribio no se pisa.
      flow().setAddress(const FiscalAddress(roadName: 'BOLIVAR'));
      await flow().loadAddress();
      expect(state().address.roadName, 'BOLIVAR');
      expect(processAddress.calls, ['address:load:process-1']);
    });

    test('a failed prefill leaves the form empty', () async {
      processAddress.loadReply = const RecoveryFailed(NetworkFailure());
      await openProcess();

      await flow().loadAddress();
      expect(state().address, const FiscalAddress());
      expect(flow().sessionExpired, isFalse);
    });

    test(
      'confirming the saved address again after the close does nothing',
      () async {
        const address = FiscalAddress(roadName: 'MIRANDA');
        await openProcess();
        expect(await flow().saveAddress(address), isNull);
        expect(await flow().savePassword('Abc_1235'), isNull);

        // Volver al domicilio tras el cierre: el mismo no llama a nada.
        expect(await flow().saveAddress(address), isNull);
        expect(processAddress.calls, ['address:save:process-1']);

        // Otro domicilio ya no se puede guardar en el proceso cerrado.
        expect(
          await flow().saveAddress(const FiscalAddress(roadName: 'BOLIVAR')),
          AccountRecoveryFlow.addressAlreadySavedMessage,
        );
      },
    );

    test('prefill marks the address as loading while it waits', () async {
      final answer = Completer<RecoveryReply<FiscalAddress?>>();
      processAddress.loadGate = answer;
      await openProcess();

      final loading = flow().loadAddress();
      expect(state().prefillingAddress, isTrue);

      answer.complete(const RecoveryOk(FiscalAddress(roadName: 'MIRANDA')));
      await loading;
      expect(state().prefillingAddress, isFalse);
      expect(state().address.roadName, 'MIRANDA');
    });

    test('expired session on address marks the flow', () async {
      const expired = RecoveryRejected<Never>(
        RecoveryRejection.sessionExpired,
        'La inscripción no es válida o ya venció. Comience de nuevo.',
      );
      processAddress.loadReply = const RecoveryRejected(
        RecoveryRejection.sessionExpired,
        'La inscripción no es válida o ya venció. Comience de nuevo.',
      );
      await openProcess();
      await flow().loadAddress();
      expect(flow().sessionExpired, isTrue);

      await openProcess();
      processAddress.saveReplies = [
        RecoveryRejected(expired.reason, expired.message),
      ];
      expect(
        await flow().saveAddress(const FiscalAddress()),
        isNotNull,
      );
      expect(flow().sessionExpired, isTrue);
    });

    test('address rejection returns the server message', () async {
      const message = 'Indique el tipo de edificación.';
      processAddress.saveReplies = [
        const RecoveryRejected(RecoveryRejection.addressRejected, message),
      ];
      await openProcess();

      expect(await flow().saveAddress(const FiscalAddress()), message);
      expect(flow().sessionExpired, isFalse);
      expect(flow().addressSaved, isFalse);
    });

    test('without the fake auth repository it stays simulated', () async {
      container.updateOverrides([
        accountRecoveryRepositoryProvider.overrideWithValue(repository),
        captchaProvider.overrideWith(() => captcha),
        captchaRepositoryProvider.overrideWithValue(captchaRepository),
        reactivationRepositoryProvider.overrideWithValue(null),
        identityRecoveryRepositoryProvider.overrideWithValue(null),
        pendingOnboardingRepositoryProvider.overrideWithValue(null),
        taxpayerUpdateRepositoryProvider.overrideWithValue(updates),
        processAddressRepositoryProvider.overrideWithValue(processAddress),
      ]);
      flow().start(reactivating: true);

      expect(flow().usesProcess, isFalse);
    });
  });

  group('identity recovery process', () {
    late FakeReactivationRepository recovery;

    setUp(() {
      recovery = FakeReactivationRepository();
      container.updateOverrides([
        accountRecoveryRepositoryProvider.overrideWithValue(repository),
        captchaProvider.overrideWith(() => captcha),
        captchaRepositoryProvider.overrideWithValue(captchaRepository),
        reactivationRepositoryProvider.overrideWithValue(reactivation),
        identityRecoveryRepositoryProvider.overrideWithValue(recovery),
        pendingOnboardingRepositoryProvider.overrideWithValue(null),
        taxpayerUpdateRepositoryProvider.overrideWithValue(updates),
        processAddressRepositoryProvider.overrideWithValue(processAddress),
      ]);
    });

    Future<void> openRecovery() async {
      flow().start();
      expect(await flow().open('V', '17855550', 'GYQ8JZ'), isNull);
      await flow().findPerson();
    }

    test('recovery mode opens /api/recovery, not the reactivation', () async {
      flow().start();
      expect(flow().usesProcess, isTrue);

      expect(await flow().open('V', '17855550', 'GYQ8JZ'), isNull);

      expect(recovery.calls, ['open:V-17855550:captcha-1']);
      expect(reactivation.calls, isEmpty);
    });

    test('the company mode stays simulated', () {
      flow().startForCompany(
        letter: 'V',
        number: '22222222',
        company: const RecoveryForCompany(
          holderName: 'Ana Perez',
          rif: 'V222222222',
          linked: true,
        ),
      );
      expect(flow().usesProcess, isFalse);
    });

    test('a rejected open keeps needsReactivation for the router', () async {
      recovery.openReply = const RecoveryRejected(
        RecoveryRejection.needsReactivation,
        'Para recuperar sus datos primero debe completar la inscripción.',
      );
      flow().start();

      await flow().open('V', '17855550', 'GYQ8JZ');

      expect(flow().openRejection, RecoveryRejection.needsReactivation);
    });

    // La recuperacion comparte el notifier con la reactivacion: su codigo
    // tambien se gasta con el tercer error.
    test('a second code after a spent one asks for a new code', () async {
      recovery.verifyReply = const RecoveryRejected(
        RecoveryRejection.wrongCode,
        'El código es incorrecto.',
        remainingAttempts: 0,
      );
      await openRecovery();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '000000');

      expect(
        await flow().verifyCode(RecoveryChannel.email, '111111'),
        AccountRecoveryFlow.spentCodeMessage,
      );
      expect(state().verified, isEmpty);
      expect(
        recovery.calls.where((call) => call.startsWith('validate')),
        hasLength(1),
      );
    });

    test('a code to a new destination unconfirms that channel', () async {
      await openRecovery();
      await flow().sendCode(RecoveryChannel.email);
      await flow().verifyCode(RecoveryChannel.email, '654321');

      await flow().sendCode(
        RecoveryChannel.email,
        newDestination: 'otro@dominio.com',
      );

      expect(state().nextChannel, RecoveryChannel.email);
    });

    test('a close without both contacts asks for them again', () async {
      recovery.completeReply = const RecoveryRejected(
        RecoveryRejection.contactsPending,
        'Confirma tu correo electrónico y su teléfono antes de cambiar la '
        'clave.',
      );
      await openRecovery();
      for (final channel in RecoveryChannel.values) {
        await flow().sendCode(channel);
        await flow().verifyCode(channel, '654321');
      }

      await flow().savePassword('Abc_1235');

      expect(state().verified, isEmpty);
      expect(flow().passwordSaved, isFalse);
    });

    test('the password closes the recovery and hands the session', () async {
      await openRecovery();

      expect(await flow().savePassword('Abc_1235'), isNull);

      expect(
        recovery.calls.where((call) => call.startsWith('complete')),
        hasLength(1),
      );
      expect(flow().takeSession(), FakeReactivationRepository.tokens);
    });
  });

  group('activation entry (B-34)', () {
    late ProviderContainer entryContainer;
    late FakeActivationEntryRepository entry;
    late FakeReactivationRepository process;
    late _Captcha entryCaptcha;

    setUp(() {
      entry = FakeActivationEntryRepository();
      process = FakeReactivationRepository();
      entryCaptcha = _Captcha();
      captchaRepository.checks = 0;
      entryContainer = ProviderContainer(
        overrides: [
          identityRecoveryRepositoryProvider.overrideWithValue(null),
          accountRecoveryRepositoryProvider.overrideWithValue(repository),
          captchaProvider.overrideWith(() => entryCaptcha),
          captchaRepositoryProvider.overrideWithValue(captchaRepository),
          reactivationRepositoryProvider.overrideWithValue(process),
          activationEntryRepositoryProvider.overrideWithValue(entry),
          pendingOnboardingRepositoryProvider.overrideWithValue(null),
          taxpayerUpdateRepositoryProvider.overrideWithValue(updates),
          processAddressRepositoryProvider.overrideWithValue(processAddress),
        ],
      );
      addTearDown(entryContainer.dispose);
    });

    AccountRecoveryFlow entryFlow() =>
        entryContainer.read(accountRecoveryFlowProvider.notifier);

    test('openActivation stores the portal ticket', () async {
      entryFlow().start(reactivating: true);
      expect(entryFlow().usesActivationEntry, isTrue);

      expect(await entryFlow().openActivation('V', '17855550', ''), isNull);

      expect(entry.calls, ['entry:V-17855550:null']);
      expect(process.calls, isEmpty, reason: 'no abre /process aparte');
      expect(entryFlow().activationEntry, isA<ActivationPortalAccount>());
      expect(
        entryContainer.read(accountRecoveryFlowProvider).serial,
        'V-17855550',
      );
      expect(
        await entryFlow().startFaceCheck(),
        isA<Success<String>>(),
      );
      expect(process.calls.last, 'face:V-17855550:N-ref-1');
    });

    test('openActivation leaves new person entry for the router', () async {
      entry.reply = FakeActivationEntryRepository.newPerson;
      entryFlow().start(reactivating: true);

      expect(await entryFlow().openActivation('V', '30111222', ''), isNull);

      expect(
        entryFlow().activationEntry,
        isA<ActivationNewPerson>().having(
          (e) => e.referenceCode,
          'referenceCode',
          'N-NP-ref-1',
        ),
      );
      // El ticket de la reactivacion no queda: su rostro no aplica.
      expect(
        await entryFlow().startFaceCheck(),
        isA<Error<String>>(),
      );
    });

    test('openActivation sends the captcha only when the gate asks', () async {
      entryFlow().start(reactivating: true);
      await entryFlow().openActivation('V', '17855550', '');
      expect(entry.calls.single, 'entry:V-17855550:null');
      expect(captchaRepository.checks, 0);
      expect(entryCaptcha.refreshes, 0);

      entryContainer.listen(captchaProvider, (_, _) {});
      await entryContainer.read(captchaProvider.future);
      entryContainer.read(captchaGateProvider.notifier).require();
      entryFlow().start(reactivating: true);

      expect(
        await entryFlow().openActivation('V', '17855550', 'GYQ8JZ'),
        isNull,
      );
      expect(entry.calls.last, 'entry:V-17855550:captcha-1');
      expect(captchaRepository.checks, 1);
      expect(entryCaptcha.refreshes, 1);
    });

    test('a rejected entry returns the server message', () async {
      entry.reply = const RecoveryRejected(
        RecoveryRejection.processBusy,
        'Hay una inscripción en curso para esta cédula.',
      );
      entryFlow().start(reactivating: true);

      expect(
        await entryFlow().openActivation('V', '17855550', ''),
        'Hay una inscripción en curso para esta cédula.',
      );
      expect(entryFlow().activationEntry, isNull);
    });

    test('CAPTCHA_REQUIRED turns the gate on', () async {
      entry.reply = const RecoveryRejected(
        RecoveryRejection.captchaRequired,
        'Por seguridad, debe completar el captcha para continuar.',
        captchaRequired: true,
      );
      entryFlow().start(reactivating: true);

      expect(
        await entryFlow().openActivation('V', '17855550', ''),
        RiskCaptcha.requiredMessage,
      );
      expect(entryContainer.read(captchaGateProvider), isTrue);
    });

    test('recovery and pending do not use the entry', () {
      entryFlow().start();
      expect(entryFlow().usesActivationEntry, isFalse);
    });
  });

  group('captcha por riesgo (2026-11-23)', () {
    late ProviderContainer plain;
    late FakeReactivationRepository recovery;
    late _Captcha plainCaptcha;

    setUp(() async {
      recovery = FakeReactivationRepository();
      plainCaptcha = _Captcha();
      captchaRepository.checks = 0;
      reactivation.calls.clear();
      // Sin el aviso encendido: el camino por defecto.
      plain = ProviderContainer(
        overrides: [
          identityRecoveryRepositoryProvider.overrideWithValue(recovery),
          accountRecoveryRepositoryProvider.overrideWithValue(repository),
          captchaProvider.overrideWith(() => plainCaptcha),
          captchaRepositoryProvider.overrideWithValue(captchaRepository),
          reactivationRepositoryProvider.overrideWithValue(reactivation),
          pendingOnboardingRepositoryProvider.overrideWithValue(null),
          taxpayerUpdateRepositoryProvider.overrideWithValue(updates),
          processAddressRepositoryProvider.overrideWithValue(processAddress),
        ],
      );
      addTearDown(plain.dispose);
    });

    AccountRecoveryFlow plainFlow() =>
        plain.read(accountRecoveryFlowProvider.notifier);

    test('the reactivation opens without a captcha', () async {
      plainFlow().start(reactivating: true);

      expect(await plainFlow().open('V', '17855550', ''), isNull);

      expect(reactivation.calls, ['open:V-17855550:null']);
      expect(captchaRepository.checks, 0);
      expect(plainCaptcha.refreshes, 0);
    });

    // Captcha por riesgo en los restantes (2026-11-24): `recovery/open` ya
    // no lo pide de entrada.
    test('«Recuperar mis datos» opens without a captcha too', () async {
      plainFlow().start();

      expect(await plainFlow().open('V', '17855550', ''), isNull);

      expect(recovery.calls, ['open:V-17855550:null']);
      expect(captchaRepository.checks, 0);
      expect(plainCaptcha.refreshes, 0);
    });

    test('«Recuperar mis datos» sends it once the gate is on', () async {
      plain.listen(captchaProvider, (_, _) {});
      await plain.read(captchaProvider.future);
      plain.read(captchaGateProvider.notifier).require();
      plainFlow().start();

      expect(await plainFlow().open('V', '17855550', 'GYQ8JZ'), isNull);

      expect(recovery.calls, ['open:V-17855550:captcha-1']);
      expect(captchaRepository.checks, 1);
      expect(plainCaptcha.refreshes, 1);
    });

    test(
      'CAPTCHA_REQUIRED in «Recuperar mis datos» turns the gate on',
      () async {
        recovery.openReply = const RecoveryRejected(
          RecoveryRejection.captchaRequired,
          'Por seguridad, debe completar el captcha para continuar.',
          captchaRequired: true,
        );
        plainFlow().start();

        expect(
          await plainFlow().open('V', '17855550', ''),
          RiskCaptcha.requiredMessage,
        );
        expect(plain.read(captchaGateProvider), isTrue);
        expect(plainFlow().expiredText, contains('captcha'));
      },
    );

    test('a rejection with captchaRequired turns the gate on', () async {
      reactivation.openReply = const RecoveryRejected(
        RecoveryRejection.alreadyActive,
        'Usted ya completó este proceso.',
        captchaRequired: true,
      );
      plainFlow().start(reactivating: true);

      await plainFlow().open('V', '17855550', '');

      expect(plain.read(captchaGateProvider), isTrue);
      expect(plainFlow().openRejection, RecoveryRejection.alreadyActive);
    });

    test('the texts of the reactivation do not name a captcha that is not '
        'shown', () async {
      plainFlow().start(reactivating: true, companySessionToken: 'legal-1');
      reactivation.openForCompanyReply = const RecoveryRejected(
        RecoveryRejection.companySession,
        'Esta identificación de la empresa ya no admite más personas.',
      );

      final fallback = await plainFlow().openForCompany('V', '17855550');

      expect(fallback, isNot(contains('captcha')));
      expect(plainFlow().expiredText, isNot(contains('captcha')));

      // Con el aviso encendido, si se muestra.
      plain.read(captchaGateProvider.notifier).require();
      expect(plainFlow().expiredText, contains('captcha'));
    });

    test('«Recuperar mis datos» names the captcha only when shown', () {
      plainFlow().start();
      expect(plainFlow().expiredText, isNot(contains('captcha')));

      plain.read(captchaGateProvider.notifier).require();
      expect(plainFlow().expiredText, contains('captcha'));
    });

    test('CAPTCHA_REQUIRED shows the app text', () async {
      reactivation.openReply = const RecoveryRejected(
        RecoveryRejection.captchaRequired,
        'Por seguridad, debe completar el captcha para continuar.',
        captchaRequired: true,
      );
      plainFlow().start(reactivating: true);

      expect(
        await plainFlow().open('V', '17855550', ''),
        RiskCaptcha.requiredMessage,
      );
      expect(plain.read(captchaGateProvider), isTrue);
    });
  });
}
