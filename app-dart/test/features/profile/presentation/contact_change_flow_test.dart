import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/auth_tokens.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/token_store.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/profile/data/profile_demo_source.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/domain/profile_repository.dart';
import 'package:seniat/features/profile/presentation/contact_change_flow.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

import '../../../support/fake_runtime_environment.dart';
import '../../../support/in_memory_secure_storage.dart';

class _MockContacts extends Mock implements ContactChangeRepository {}

class _MockProfiles extends Mock implements ProfileRepository {}

class _MockSource extends Mock implements TaxpayerProfileSource {}

const _sent = ContactChangeOk<ContactCodeRequest>(
  ContactCodeSent(
    verificationId: '3401',
    maskedDestination: '***********@example.com',
  ),
);

const _unchanged = ContactChangeOk<ContactCodeRequest>(ContactUnchanged());

void main() {
  setUpAll(() => registerFallbackValue(ContactKind.email));

  late _MockContacts contacts;
  late _MockProfiles profiles;
  late _MockSource source;
  late SessionController session;
  late FakeRuntimeEnvironment runtime;
  late FakeEnvironmentPrompter prompter;

  setUp(() {
    contacts = _MockContacts();
    profiles = _MockProfiles();
    source = _MockSource();
    session = SessionController(TokenStore(InMemorySecureStorage()));
    runtime = FakeRuntimeEnvironment();
    prompter = FakeEnvironmentPrompter();
    when(contacts.contact).thenAnswer(
      (_) async => const Success(
        AccountContact(email: 'a@b.com', primaryPhone: '+584140516499'),
      ),
    );
    when(profiles.profile).thenAnswer(
      (_) async => const Success(ProfileDemoSource.profile),
    );
    when(
      contacts.availability,
    ).thenAnswer((_) async => const Success(ContactChangeAvailability.open));
    when(source.invalidate).thenReturn(null);
  });

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(InMemorySecureStorage()),
        contactChangeRepositoryProvider.overrideWithValue(contacts),
        profileRepositoryProvider.overrideWithValue(profiles),
        taxpayerProfileSourceProvider.overrideWithValue(source),
        sessionControllerProvider.overrideWithValue(session),
        runtimeEnvironmentServiceProvider.overrideWithValue(runtime),
        environmentPrompterProvider.overrideWithValue(prompter),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  ContactChangeFlow flowOf(ProviderContainer c, ContactKind kind) =>
      c.read(contactChangeFlowProvider.notifier)..start(kind);

  void whenSave(ContactChangeReply<void> reply) {
    when(
      () => contacts.save(
        any(),
        any(),
        verificationId: any(named: 'verificationId'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async => reply);
  }

  void verifyNoSave() => verifyNever(
    () => contacts.save(
      any(),
      any(),
      verificationId: any(named: 'verificationId'),
      code: any(named: 'code'),
    ),
  );

  group('entorno', () {
    const stopped = ContactChangeStay(environmentStoppedMessage);

    void whenRequest() {
      when(
        () => contacts.requestCode(any(), any()),
      ).thenAnswer((_) async => _sent);
    }

    test('submitValue con entorno bloqueado no pide el codigo', () async {
      runtime.signals = {EnvironmentSignal.hooking};
      final outcome = await flowOf(
        container(),
        ContactKind.email,
      ).submitValue('nuevo@correo.com');

      expect((outcome as ContactChangeStay).message, stopped.message);
      verifyNever(() => contacts.requestCode(any(), any()));
    });

    test('resend con entorno bloqueado no pide el codigo', () async {
      whenRequest();
      final flow = flowOf(container(), ContactKind.email);
      await flow.submitValue('nuevo@correo.com');
      clearInteractions(contacts);
      runtime.signals = {EnvironmentSignal.hooking};

      final outcome = await flow.resend();

      expect((outcome as ContactChangeStay).message, stopped.message);
      verifyNever(() => contacts.requestCode(any(), any()));
    });

    test('el mismo secundario no consulta el entorno', () async {
      when(contacts.contact).thenAnswer(
        (_) async => const Success(
          AccountContact(
            email: 'a@b.com',
            primaryPhone: '+584140516499',
            secondaryPhone: '+584241112233',
          ),
        ),
      );
      runtime.signals = {EnvironmentSignal.hooking};

      final outcome = await flowOf(
        container(),
        ContactKind.secondaryPhone,
      ).submitValue('0424 111 2233');

      expect(
        (outcome as ContactChangeStay).message,
        sameSecondaryPhoneMessage,
      );
      expect(runtime.calls, 0);
      verifyNever(() => contacts.requestCode(any(), any()));
    });

    test('con entorno limpio pide el codigo', () async {
      whenRequest();
      final outcome = await flowOf(
        container(),
        ContactKind.email,
      ).submitValue('nuevo@correo.com');

      expect(outcome, isA<ContactChangeAskCode>());
      verify(
        () => contacts.requestCode(ContactKind.email, 'nuevo@correo.com'),
      ).called(1);
    });
  });

  group('submitValue', () {
    test('correo enviado pide el codigo y guarda el envio', () async {
      when(
        () => contacts.requestCode(ContactKind.email, 'n@b.com'),
      ).thenAnswer((_) async => _sent);
      final c = container();

      final outcome = await flowOf(c, ContactKind.email).submitValue('n@b.com');

      expect(outcome, isA<ContactChangeAskCode>());
      final state = c.read(contactChangeFlowProvider);
      expect(state.value, 'n@b.com');
      expect(state.verificationId, '3401');
      expect(state.maskedDestination, '***********@example.com');
    });

    test('correo sin cambio no guarda', () async {
      when(
        () => contacts.requestCode(ContactKind.email, 'a@b.com'),
      ).thenAnswer((_) async => _unchanged);
      final c = container();

      final outcome = await flowOf(c, ContactKind.email).submitValue('a@b.com');

      expect(
        (outcome as ContactChangeStay).message,
        'Ese ya es tu correo actual.',
      );
      verifyNoSave();
    });

    test('el telefono principal sin cambio no guarda', () async {
      when(
        () => contacts.requestCode(ContactKind.phone, '04140516499'),
      ).thenAnswer((_) async => _unchanged);
      final c = container();

      final outcome = await flowOf(
        c,
        ContactKind.phone,
      ).submitValue('04140516499');

      expect(
        (outcome as ContactChangeStay).message,
        'Ese ya es tu teléfono actual.',
      );
      verifyNoSave();
    });

    test('un telefono sin cambio que no es el principal se guarda sin '
        'codigo', () async {
      when(
        () => contacts.requestCode(ContactKind.phone, '04241112233'),
      ).thenAnswer((_) async => _unchanged);
      when(
        () => contacts.save(ContactKind.phone, '04241112233'),
      ).thenAnswer((_) async => const ContactChangeOk(null));
      final c = container();

      final outcome = await flowOf(
        c,
        ContactKind.phone,
      ).submitValue('04241112233');

      expect(outcome, isA<ContactChangeSaved>());
      verify(() => contacts.save(ContactKind.phone, '04241112233')).called(1);
    });

    test(
      'sin el contacto actual, un telefono sin cambio no se guarda',
      () async {
        // Guardarlo abriria la ventana de 48 h por un numero que tal vez ya
        // era el principal.
        when(contacts.contact).thenAnswer(
          (_) async => const Error(ServerFailure(statusCode: 503)),
        );
        when(
          () => contacts.requestCode(ContactKind.phone, '04140516499'),
        ).thenAnswer((_) async => _unchanged);
        final c = container();

        final outcome = await flowOf(
          c,
          ContactKind.phone,
        ).submitValue('04140516499');

        expect(
          (outcome as ContactChangeStay).message,
          unknownPhoneMessage,
        );
        verifyNoSave();
      },
    );

    group('telefono secundario', () {
      setUp(() {
        when(contacts.contact).thenAnswer(
          (_) async => const Success(
            AccountContact(
              email: 'a@b.com',
              primaryPhone: '+584140516499',
              secondaryPhone: '+584241112233',
            ),
          ),
        );
      });

      test('el mismo secundario no pide codigo', () async {
        // El `otp` solo reconoce "sin cambio" para el destino de los SMS:
        // pediria un SMS para no escribir nada.
        final outcome = await flowOf(
          container(),
          ContactKind.secondaryPhone,
        ).submitValue('0424 111 2233');

        expect(
          (outcome as ContactChangeStay).message,
          sameSecondaryPhoneMessage,
        );
        verifyNever(() => contacts.requestCode(any(), any()));
      });

      test('el principal como secundario no pide codigo', () async {
        final outcome = await flowOf(
          container(),
          ContactKind.secondaryPhone,
        ).submitValue('04140516499');

        expect(
          (outcome as ContactChangeStay).message,
          primaryAsSecondaryMessage,
        );
        verifyNever(() => contacts.requestCode(any(), any()));
      });

      test('uno nuevo pide el codigo y se guarda como secundario', () async {
        when(
          () => contacts.requestCode(ContactKind.secondaryPhone, '04121234567'),
        ).thenAnswer((_) async => _sent);
        whenSave(const ContactChangeOk(null));
        final flow = flowOf(container(), ContactKind.secondaryPhone);

        expect(
          await flow.submitValue('04121234567'),
          isA<ContactChangeAskCode>(),
        );
        expect(await flow.submitCode('123456'), isA<ContactChangeSaved>());

        verify(
          () => contacts.save(
            ContactKind.secondaryPhone,
            '04121234567',
            verificationId: '3401',
            code: '123456',
          ),
        ).called(1);
      });

      test('el destino de los SMS que no es el principal se guarda sin '
          'codigo', () async {
        when(
          () => contacts.requestCode(ContactKind.secondaryPhone, '04121234567'),
        ).thenAnswer((_) async => _unchanged);
        when(
          () => contacts.save(ContactKind.secondaryPhone, '04121234567'),
        ).thenAnswer((_) async => const ContactChangeOk(null));

        final outcome = await flowOf(
          container(),
          ContactKind.secondaryPhone,
        ).submitValue('04121234567');

        expect(outcome, isA<ContactChangeSaved>());
      });

      test('sin el contacto actual decide el servidor', () async {
        when(contacts.contact).thenAnswer(
          (_) async => const Error(ServerFailure(statusCode: 503)),
        );
        when(
          () => contacts.requestCode(ContactKind.secondaryPhone, '04121234567'),
        ).thenAnswer((_) async => _sent);

        final outcome = await flowOf(
          container(),
          ContactKind.secondaryPhone,
        ).submitValue('04121234567');

        expect(outcome, isA<ContactChangeAskCode>());
      });
    });

    test('un rechazo se queda con el texto del servidor', () async {
      const message =
          'Su tipo de cuenta no puede cambiar los datos de contacto.';
      when(() => contacts.requestCode(any(), any())).thenAnswer(
        (_) async => const ContactChangeRejected(
          ContactChangeRejection.invalid,
          message,
        ),
      );
      final c = container();

      final outcome = await flowOf(c, ContactKind.email).submitValue('n@b.com');

      expect((outcome as ContactChangeStay).message, message);
    });
  });

  group('submitCode', () {
    Future<ContactChangeFlow> sentFlow(ProviderContainer c) async {
      when(
        () => contacts.requestCode(ContactKind.email, 'n@b.com'),
      ).thenAnswer((_) async => _sent);
      final flow = flowOf(c, ContactKind.email);
      await flow.submitValue('n@b.com');
      return flow;
    }

    test('guarda con el id y el codigo e invalida el perfil', () async {
      whenSave(const ContactChangeOk(null));
      // Con oyentes, como en la pantalla: sin ellos los providers se
      // descartan solos y la segunda lectura volveria a pedir aunque nada se
      // hubiera invalidado.
      final c = container()
        ..listen(accountContactProvider, (_, _) {})
        ..listen(contactChangeAvailabilityProvider, (_, _) {})
        ..listen(profileProvider, (_, _) {});
      await c.read(accountContactProvider.future);
      await c.read(contactChangeAvailabilityProvider.future);
      await c.read(profileProvider.future);
      final flow = await sentFlow(c);

      final outcome = await flow.submitCode('123456');

      expect(outcome, isA<ContactChangeSaved>());
      verify(
        () => contacts.save(
          ContactKind.email,
          'n@b.com',
          verificationId: '3401',
          code: '123456',
        ),
      ).called(1);
      verify(source.invalidate).called(1);
      await c.read(accountContactProvider.future);
      await c.read(contactChangeAvailabilityProvider.future);
      await c.read(profileProvider.future);
      verify(contacts.contact).called(2);
      // La ventana del dato recien cambiado se abre: Editar perfil la pide
      // de nuevo para mostrarlo cerrado.
      verify(contacts.availability).called(2);
      verify(profiles.profile).called(2);
    });

    final cases = <(ContactChangeReply<void>, Matcher)>[
      (
        const ContactChangeRejected(ContactChangeRejection.retryCode, 'm'),
        isA<ContactChangeStay>()
            .having((o) => o.message, 'message', 'm')
            .having((o) => o.needsNewCode, 'needsNewCode', false),
      ),
      (
        const ContactChangeRejected(ContactChangeRejection.newCode, 'm'),
        isA<ContactChangeStay>().having(
          (o) => o.needsNewCode,
          'needsNewCode',
          true,
        ),
      ),
      (
        const ContactChangeRejected(ContactChangeRejection.retrySave, 'm'),
        isA<ContactChangeRetry>().having((o) => o.message, 'message', 'm'),
      ),
      (
        const ContactChangeRejected(ContactChangeRejection.stop, 'm'),
        isA<ContactChangeStop>().having((o) => o.message, 'message', 'm'),
      ),
      (
        const ContactChangeRejected(ContactChangeRejection.invalid, 'm'),
        isA<ContactChangeStay>().having(
          (o) => o.needsNewCode,
          'needsNewCode',
          false,
        ),
      ),
      (
        const ContactChangeFailed(NetworkFailure(message: 'sin red')),
        isA<ContactChangeRetry>().having(
          (o) => o.message,
          'message',
          'sin red',
        ),
      ),
    ];
    for (final (reply, matcher) in cases) {
      test('$reply se traduce', () async {
        whenSave(reply);
        final flow = await sentFlow(container());

        expect(await flow.submitCode('123456'), matcher);
        verifyNever(source.invalidate);
      });
    }
  });

  test('un cambio sin salida guarda el texto hasta el proximo start', () async {
    when(
      () => contacts.requestCode(ContactKind.email, 'n@b.com'),
    ).thenAnswer((_) async => _sent);
    whenSave(
      const ContactChangeRejected(ContactChangeRejection.stop, 'Ventana.'),
    );
    final c = container()..listen(contactChangeAvailabilityProvider, (_, _) {});
    await c.read(contactChangeAvailabilityProvider.future);
    final flow = flowOf(c, ContactKind.email);
    await flow.submitValue('n@b.com');

    await flow.submitCode('123456');
    expect(c.read(contactChangeFlowProvider).stopMessage, 'Ventana.');
    // Una ventana que la consulta no vio: se vuelve a pedir.
    await c.read(contactChangeAvailabilityProvider.future);
    verify(contacts.availability).called(2);

    flow.start(ContactKind.phone);
    expect(c.read(contactChangeFlowProvider).stopMessage, isNull);
  });

  test('cerrar la sesion borra el intento y su error', () async {
    // Es keepAlive: sin esto, la proxima cuenta veria el error de esta.
    await session.onAuthenticated(const AuthTokens(accessToken: 'jwt'));
    when(
      () => contacts.requestCode(ContactKind.email, 'n@b.com'),
    ).thenAnswer((_) async => _sent);
    whenSave(
      const ContactChangeRejected(ContactChangeRejection.stop, 'Ventana.'),
    );
    final c = container();
    final flow = flowOf(c, ContactKind.email);
    await flow.submitValue('n@b.com');
    await flow.submitCode('123456');

    await session.logout();

    final state = c.read(contactChangeFlowProvider);
    expect(state.stopMessage, isNull);
    expect(state.verificationId, isNull);
  });

  test('nationalPhone completa el 0 de un celular de 10 digitos', () {
    expect(nationalPhone('4140516499'), '04140516499');
    expect(nationalPhone('+584140516499'), '04140516499');
    expect(nationalPhone('0212-1234567'), '02121234567');
  });

  group('resend', () {
    test('pide otro codigo para el mismo valor y guarda el envio', () async {
      final c = container();
      when(
        () => contacts.requestCode(ContactKind.email, 'n@b.com'),
      ).thenAnswer((_) async => _sent);
      final flow = flowOf(c, ContactKind.email);
      await flow.submitValue('n@b.com');
      when(() => contacts.requestCode(ContactKind.email, 'n@b.com')).thenAnswer(
        (_) async => const ContactChangeOk(
          ContactCodeSent(verificationId: '3402', maskedDestination: 'x'),
        ),
      );

      expect(await flow.resend(), isA<ContactChangeAskCode>());
      expect(c.read(contactChangeFlowProvider).verificationId, '3402');
    });

    test('un rechazo se queda con el texto', () async {
      final c = container();
      when(
        () => contacts.requestCode(ContactKind.email, 'n@b.com'),
      ).thenAnswer((_) async => _sent);
      final flow = flowOf(c, ContactKind.email);
      await flow.submitValue('n@b.com');
      when(() => contacts.requestCode(ContactKind.email, 'n@b.com')).thenAnswer(
        (_) async => const ContactChangeRejected(
          ContactChangeRejection.newCode,
          'Espere un momento antes de solicitar otro código.',
        ),
      );

      final outcome = await flow.resend();

      expect(
        (outcome as ContactChangeStay).message,
        'Espere un momento antes de solicitar otro código.',
      );
    });
  });

  test('accountContact es null si contact/me falla', () async {
    when(contacts.contact).thenAnswer(
      (_) async => const Error(ServerFailure(statusCode: 503)),
    );

    expect(await container().read(accountContactProvider.future), isNull);
  });

  test('si availability falla, todo se puede cambiar', () async {
    when(contacts.availability).thenAnswer(
      (_) async => const Error(ServerFailure(statusCode: 503)),
    );

    final availability = await container().read(
      contactChangeAvailabilityProvider.future,
    );

    expect(availability.retryAt(ContactKind.email), isNull);
    expect(availability.retryAt(ContactKind.phone), isNull);
  });
}
