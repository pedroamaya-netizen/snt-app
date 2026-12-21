import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/features/profile/domain/contact_change.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/profile_providers.dart';

part 'contact_change_flow.g.dart';

/// Que hacer despues de un paso del cambio de contacto. El router lo
/// traduce a navegacion y a lo que muestran las pantallas.
sealed class ContactChangeOutcome {
  const ContactChangeOutcome();
}

/// Se envio un codigo: ir (o quedarse) en el paso del codigo.
final class ContactChangeAskCode extends ContactChangeOutcome {
  /// Crea el resultado.
  const ContactChangeAskCode();
}

/// El dato quedo guardado: volver a Editar perfil.
final class ContactChangeSaved extends ContactChangeOutcome {
  /// Crea el resultado.
  const ContactChangeSaved();
}

/// Quedarse en la pantalla con [message].
final class ContactChangeStay extends ContactChangeOutcome {
  /// Crea el resultado.
  const ContactChangeStay(this.message, {this.needsNewCode = false});

  /// Texto a mostrar.
  final String message;

  /// `true` si el codigo ya no sirve y hay que pedir otro.
  final bool needsNewCode;
}

/// Reintentar el guardado con el mismo codigo.
final class ContactChangeRetry extends ContactChangeOutcome {
  /// Crea el resultado.
  const ContactChangeRetry(this.message);

  /// Por que fallo.
  final String message;
}

/// Sin salida desde aca: volver a Editar perfil con [message].
final class ContactChangeStop extends ContactChangeOutcome {
  /// Crea el resultado.
  const ContactChangeStop(this.message);

  /// Texto del servidor.
  final String message;
}

/// Lo que el flujo recuerda entre el paso del dato y el del codigo.
@immutable
final class ContactChangeState {
  /// Crea el estado.
  const ContactChangeState({
    this.kind,
    this.value,
    this.verificationId,
    this.maskedDestination,
    this.expiresAt,
    this.stopMessage,
  });

  /// Que dato se cambia.
  final ContactKind? kind;

  /// El dato nuevo, tal como se envio.
  final String? value;

  /// El del ultimo envio.
  final String? verificationId;

  /// A donde llego el ultimo codigo.
  final String? maskedDestination;

  /// Vencimiento del ultimo codigo.
  final DateTime? expiresAt;

  /// Por que el ultimo intento termino sin salida. Lo muestra Editar perfil
  /// hasta el proximo [ContactChangeFlow.start] o [ContactChangeFlow.reset].
  final String? stopMessage;
}

/// Texto cuando el correo nuevo es el actual.
const sameEmailMessage = 'Ese ya es tu correo actual.';

/// Texto cuando el telefono nuevo es el principal actual.
const samePhoneMessage = 'Ese ya es tu teléfono actual.';

/// Texto cuando el telefono secundario nuevo es el secundario actual.
const sameSecondaryPhoneMessage = 'Ese ya es tu teléfono secundario.';

/// Texto cuando el telefono secundario nuevo es el principal.
const primaryAsSecondaryMessage =
    'Ese es tu teléfono principal. Escribe otro número.';

/// Texto cuando no se pudo leer el telefono actual para compararlo.
const unknownPhoneMessage =
    'No pudimos comprobar tu teléfono actual. Intenta de nuevo.';

/// Cambio de correo o de un telefono en dos pasos: el dato nuevo y el
/// codigo que llega a ese dato.
///
/// `keepAlive` porque vive entre dos rutas: [start] lo reinicia al entrar, y
/// se vacia solo al cerrar la sesion o cambiar de identidad, para que la
/// proxima cuenta no vea el intento ni el error de esta.
///
/// El `UNCHANGED` del telefono significa "ya es el destino de los SMS", que
/// no siempre es el principal que se muestra. Si coincide con el principal,
/// no hay nada que hacer; si no, se guarda sin codigo, que el backend acepta
/// para ese caso (spec 2026-11-11).
@Riverpod(keepAlive: true)
class ContactChangeFlow extends _$ContactChangeFlow {
  /// Arranca vacio.
  @override
  ContactChangeState build() {
    final session = ref.watch(sessionControllerProvider);
    void onSession() {
      if (session.status != SessionStatus.authenticated) reset();
    }

    session.addListener(onSession);
    ref
      ..onDispose(() => session.removeListener(onSession))
      // `listen` y no `watch`: cambiar de identidad vacia el estado, no
      // reconstruye el notifier.
      ..listen(sessionTaxpayerProvider, (_, _) => reset());
    return const ContactChangeState();
  }

  /// Empieza el cambio de [kind] desde cero.
  void start(ContactKind kind) => state = ContactChangeState(kind: kind);

  /// Olvida todo, tambien el error que muestra Editar perfil.
  void reset() => state = const ContactChangeState();

  ContactChangeRepository get _repository =>
      ref.read(contactChangeRepositoryProvider);

  /// Mira el entorno antes de pedir un codigo al dato nuevo: con una
  /// herramienta de inyeccion el codigo se podria leer o desviar.
  Future<bool> _environmentAllows() =>
      ref.read(environmentCheckProvider.notifier).checkBeforeSensitive();

  /// Pide el codigo para [value].
  ///
  /// El secundario se compara antes con el contacto actual: el `otp` solo
  /// reconoce "sin cambio" para el destino de los SMS, asi que el mismo
  /// secundario de hoy recibiria un SMS para no escribir nada. Si el
  /// contacto no se pudo leer, decide el servidor.
  Future<ContactChangeOutcome> submitValue(String value) async {
    final kind = state.kind!;
    state = ContactChangeState(kind: kind, value: value);
    if (kind == ContactKind.secondaryPhone) {
      final current = await ref.read(accountContactProvider.future);
      if (_samePhone(current?.secondaryPhone, value)) {
        return const ContactChangeStay(sameSecondaryPhoneMessage);
      }
      if (_samePhone(current?.primaryPhone, value)) {
        return const ContactChangeStay(primaryAsSecondaryMessage);
      }
    }
    if (!await _environmentAllows()) {
      return const ContactChangeStay(environmentStoppedMessage);
    }
    final reply = await _repository.requestCode(kind, value);
    return switch (reply) {
      ContactChangeOk(value: ContactCodeSent() && final sent) => _sent(sent),
      ContactChangeOk(value: ContactUnchanged()) => _unchanged(kind, value),
      ContactChangeRejected(:final message) => ContactChangeStay(message),
      ContactChangeFailed(:final failure) => ContactChangeStay(
        failure.message,
      ),
    };
  }

  /// Guarda el dato con [code].
  Future<ContactChangeOutcome> submitCode(String code) => _save(
    verificationId: state.verificationId,
    code: code,
  );

  /// Pide otro codigo para el mismo dato.
  Future<ContactChangeOutcome> resend() async {
    if (!await _environmentAllows()) {
      return const ContactChangeStay(environmentStoppedMessage);
    }
    final reply = await _repository.requestCode(state.kind!, state.value!);
    return switch (reply) {
      ContactChangeOk(value: ContactCodeSent() && final sent) => _sent(sent),
      // El dato no cambio entre un envio y otro: no deberia pasar.
      ContactChangeOk(value: ContactUnchanged()) => const ContactChangeStay(
        'No se pudo enviar otro código. Vuelve a escribir el dato.',
      ),
      ContactChangeRejected(:final message) => ContactChangeStay(message),
      ContactChangeFailed(:final failure) => ContactChangeStay(
        failure.message,
      ),
    };
  }

  ContactChangeOutcome _sent(ContactCodeSent sent) {
    state = ContactChangeState(
      kind: state.kind,
      value: state.value,
      verificationId: sent.verificationId,
      maskedDestination: sent.maskedDestination,
      expiresAt: sent.expiresAt,
    );
    return const ContactChangeAskCode();
  }

  ContactChangeOutcome _stop(String message) {
    // Una ventana de 48 h que la consulta no vio: Editar perfil la vuelve a
    // pedir para mostrar el dato cerrado.
    ref.invalidate(contactChangeAvailabilityProvider);
    state = ContactChangeState(kind: state.kind, stopMessage: message);
    return ContactChangeStop(message);
  }

  Future<ContactChangeOutcome> _unchanged(
    ContactKind kind,
    String value,
  ) async {
    if (kind == ContactKind.email) {
      return const ContactChangeStay(sameEmailMessage);
    }
    final current = await ref.read(accountContactProvider.future);
    // Sin el contacto actual no se sabe si ya es el principal, y guardarlo
    // abriria la ventana de 48 h por un dato que tal vez no cambia.
    if (current == null) return const ContactChangeStay(unknownPhoneMessage);
    if (_samePhone(current.primaryPhone, value)) {
      return ContactChangeStay(
        kind == ContactKind.phone
            ? samePhoneMessage
            : primaryAsSecondaryMessage,
      );
    }
    // Es el destino de los SMS sin ser el principal que se muestra: el
    // servidor lo acepta sin codigo, en los dos telefonos.
    return _save();
  }

  Future<ContactChangeOutcome> _save({
    String? verificationId,
    String? code,
  }) async {
    final reply = await _repository.save(
      state.kind!,
      state.value!,
      verificationId: verificationId,
      code: code,
    );
    switch (reply) {
      case ContactChangeOk():
        ref.read(taxpayerProfileSourceProvider).invalidate();
        ref
          ..invalidate(accountContactProvider)
          ..invalidate(contactChangeAvailabilityProvider)
          ..invalidate(profileProvider);
        return const ContactChangeSaved();
      case ContactChangeRejected(:final reason, :final message):
        return switch (reason) {
          ContactChangeRejection.retryCode ||
          ContactChangeRejection.invalid => ContactChangeStay(message),
          ContactChangeRejection.newCode => ContactChangeStay(
            message,
            needsNewCode: true,
          ),
          ContactChangeRejection.retrySave => ContactChangeRetry(message),
          ContactChangeRejection.stop => _stop(message),
        };
      case ContactChangeFailed(:final failure):
        return ContactChangeRetry(failure.message);
    }
  }
}

/// Compara dos telefonos venezolanos sin importar el formato.
bool _samePhone(String? a, String b) =>
    a != null && nationalPhone(a) == nationalPhone(b);
