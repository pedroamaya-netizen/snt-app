import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_activation_gate.dart';
import 'package:seniat/core/profile/profile_switcher.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';

part 'profile_switch_notifier.g.dart';

/// En que punto esta un cambio de perfil.
sealed class ProfileSwitchState {
  /// Constructor base.
  const ProfileSwitchState();
}

/// Nada en curso.
@immutable
final class ProfileSwitchIdle extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchIdle();

  @override
  bool operator ==(Object other) => other is ProfileSwitchIdle;

  @override
  int get hashCode => (ProfileSwitchIdle).hashCode;

  @override
  String toString() => 'ProfileSwitchIdle()';
}

/// Cambio en vuelo: la pantalla de paso «Cambiando a …» del kit v3.
@immutable
final class ProfileSwitchInProgress extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchInProgress(this.title, {this.detail});

  /// "Cambiando a EXICOL C.A" o "Preparando el inicio de la empresa".
  final String title;

  /// Una linea debajo del titulo. Desde el diseño del 21/11 el cambio de
  /// perfil no la usa: «Cambiando a…» lleva solo el nombre.
  final String? detail;

  @override
  bool operator ==(Object other) =>
      other is ProfileSwitchInProgress &&
      other.title == title &&
      other.detail == detail;

  @override
  int get hashCode => Object.hash(title, detail);

  @override
  String toString() => 'ProfileSwitchInProgress($title, $detail)';
}

/// El cambio termino bien. El overlay navega al Inicio y vuelve a
/// [ProfileSwitchIdle] con `dismiss`.
@immutable
final class ProfileSwitchSucceeded extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchSucceeded();

  @override
  bool operator ==(Object other) => other is ProfileSwitchSucceeded;

  @override
  int get hashCode => (ProfileSwitchSucceeded).hashCode;

  @override
  String toString() => 'ProfileSwitchSucceeded()';
}

/// El cambio fallo y **no cambio nada**: el usuario sigue donde estaba.
final class ProfileSwitchFailed extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchFailed(
    this.failure,
    this.target, {
    this.atActivationCheck = false,
  });

  /// Por que fallo. Su `message` es lo que se muestra.
  final Failure failure;

  /// A donde se queria ir, para reintentar.
  final ActiveProfile target;

  /// `true` si lo que fallo es saber si la empresa esta activada: todavia no
  /// se pidio el cambio.
  final bool atActivationCheck;

  /// Reintentar un cambio solo tiene sentido si el problema fue de red o del
  /// servidor: un "empresa no asociada" va a dar lo mismo. La consulta de la
  /// activacion se puede repetir siempre, y sin ella no se entra.
  bool get canRetry =>
      atActivationCheck ||
      failure is NetworkFailure ||
      failure is ServerFailure;

  @override
  String toString() => 'ProfileSwitchFailed(${failure.message}, $target)';
}

/// La empresa elegida no esta activada y **no cambio nada**. El overlay abre
/// su pantalla y vuelve a [ProfileSwitchIdle] con `dismiss`.
@immutable
final class ProfileSwitchNeedsActivation extends ProfileSwitchState {
  /// Crea el estado.
  const ProfileSwitchNeedsActivation(this.rif);

  /// RIF crudo de la empresa.
  final String rif;

  @override
  bool operator ==(Object other) =>
      other is ProfileSwitchNeedsActivation && other.rif == rif;

  @override
  int get hashCode => rif.hashCode;

  @override
  String toString() => 'ProfileSwitchNeedsActivation()';
}

/// Cuanto se queda a la vista «Cambiando a …» cuando el cambio sale bien:
/// 1,6 s, como en el prototipo. Los tests lo bajan a cero.
@Riverpod(keepAlive: true)
Duration profileSwitchPause(Ref ref) => const Duration(milliseconds: 1600);

/// «Preparando el inicio de la empresa» dura 1,4 s, 200 ms menos que el
/// cambio de perfil.
const _enteringShortfall = Duration(milliseconds: 200);

/// Orquesta el cambio de perfil desde cualquier punto de la app.
///
/// Es el **unico** camino para cambiar de perfil: el selector del Inicio, el
/// Perfil, el Centro de notificaciones y el fin del onboarding llaman a
/// [select]. El perfil activo no se elige, se deriva de la identidad: este
/// notifier pide la identidad nueva y `activeProfileProvider` la refleja solo.
@Riverpod(keepAlive: true)
class ProfileSwitchNotifier extends _$ProfileSwitchNotifier {
  /// Empresas que ya se supo activadas en esta sesion: activar no se deshace,
  /// asi que no se vuelve a preguntar.
  final _activated = <String>{};

  @override
  ProfileSwitchState build() {
    ref.listen(sessionTaxpayerStatusProvider, (_, status) {
      if (status == SessionTaxpayerStatus.signedOut) _activated.clear();
    });
    return const ProfileSwitchIdle();
  }

  /// Lleva la sesion a [target].
  ///
  /// - Si [target] es el perfil actual, no hace nada.
  /// - Si [target] es la cuenta de origen —el perfil personal, o el RIF de
  ///   una cuenta juridica de origen—, pide `signin-back`.
  /// - Si es otra empresa, pregunta si esta activada y pide `signin-switch`.
  ///   Sin activar termina en [ProfileSwitchNeedsActivation], y si no se sabe,
  ///   en [ProfileSwitchFailed]: en los dos casos no entra (2026-11-25).
  ///
  /// Devuelve `true` si al terminar la sesion esta en [target]. Mientras hay
  /// un cambio en vuelo, ignora pedidos nuevos y devuelve `false`.
  ///
  /// Con [entering] la pantalla de paso dice «Preparando el inicio de la
  /// empresa», como al terminar un acceso empresarial.
  ///
  /// Si sale bien, la pantalla de paso se queda [profileSwitchPauseProvider]
  /// antes de terminar, como en el prototipo. Si falla, avisa enseguida.
  Future<bool> select(ActiveProfile target, {bool entering = false}) async {
    if (state is ProfileSwitchInProgress) return false;
    if (target == ref.read(activeProfileProvider)) return true;

    final identity = ref.read(sessionTaxpayerProvider);
    final links = ref.read(sessionLinksProvider);
    final origin = links.origin;
    final homeRif = origin?.rif ?? identity?.rif;

    final goesHome = switch (target) {
      PersonalProfile() => true,
      CompanyProfileSelection(:final rif) => rawRif(rif) == homeRif,
    };
    if (goesHome && origin == null) return true;

    final switcher = ref.read(profileSwitcherProvider);
    final Future<Result<void>> Function() action;
    String? companyRif;
    final Duration pause;
    if (entering) {
      pause = ref.read(profileSwitchPauseProvider) - _enteringShortfall;
    } else {
      pause = ref.read(profileSwitchPauseProvider);
    }
    if (goesHome) {
      final home = origin!;
      // Solo el nombre (diseño del 21/11): sin «RIF …, perfil personal».
      state = ProfileSwitchInProgress('Cambiando a ${home.label}');
      action = switcher.back;
    } else {
      final rif = rawRif((target as CompanyProfileSelection).rif);
      // Sin RIF en una pantalla de carga (Ezequiel, 2026-11-26): si no se
      // conoce el nombre, «Cambiando a la empresa».
      final name = links.nameOf(rif);
      state = entering
          ? const ProfileSwitchInProgress('Preparando el inicio de la empresa')
          : ProfileSwitchInProgress(
              name == null ? 'Cambiando a la empresa' : 'Cambiando a $name',
            );
      action = () => switcher.switchTo(rif);
      companyRif = rif;
    }

    final started = DateTime.now();
    if (companyRif != null) {
      final stopped = await _stoppedByActivation(companyRif, target);
      if (stopped != null) {
        state = stopped;
        return false;
      }
    }
    final result = await action();
    switch (result) {
      case Success():
        // La pausa cuenta desde que empezo el cambio: si el backend tardo,
        // no se suma otra espera.
        final left = pause - DateTime.now().difference(started);
        if (left > Duration.zero) await Future<void>.delayed(left);
        state = const ProfileSwitchSucceeded();
        return true;
      case Error(:final failure):
        _fail(failure, target);
        return false;
    }
  }

  /// Vuelve a la cuenta personal sin ir al Inicio, para seguir con la
  /// activacion de una empresa: activar usa la cedula de la persona. Devuelve
  /// `true` si al terminar la sesion es la personal.
  Future<bool> leaveCompany() async {
    if (state is ProfileSwitchInProgress) return false;
    final origin = ref.read(sessionLinksProvider).origin;
    if (origin == null) return true;

    state = ProfileSwitchInProgress('Cambiando a ${origin.label}');
    switch (await ref.read(profileSwitcherProvider).back()) {
      case Success():
        state = const ProfileSwitchIdle();
        return true;
      case Error(:final failure):
        _fail(failure, const PersonalProfile());
        return false;
    }
  }

  void _fail(Failure failure, ActiveProfile target) {
    switch (failure) {
      case UnauthorizedFailure()
          when ref.read(sessionControllerProvider).status !=
              SessionStatus.authenticated:
        // Un 401: el AuthInterceptor ya cerro la sesion y el router va al
        // login, un aviso encima seria ruido. Un 403 tambien llega como
        // UnauthorizedFailure, pero deja la sesion viva y si se muestra.
        state = const ProfileSwitchIdle();
      case _:
        state = ProfileSwitchFailed(failure, target);
    }
  }

  /// Donde se queda el cambio a la empresa [rif] si no puede entrar, o `null`
  /// si esta activada.
  Future<ProfileSwitchState?> _stoppedByActivation(
    String rif,
    ActiveProfile target,
  ) async {
    final result = await checkActivated(rif);
    // La sesion se pudo cerrar mientras se consultaba: el router ya va al
    // login.
    if (ref.read(sessionControllerProvider).status !=
        SessionStatus.authenticated) {
      return const ProfileSwitchIdle();
    }
    switch (result) {
      case Success(value: true):
        return null;
      case Success():
        return ProfileSwitchNeedsActivation(rif);
      case Error(:final failure):
        return ProfileSwitchFailed(failure, target, atActivationCheck: true);
    }
  }

  /// Si la empresa con este [rif] crudo esta activada. Una activada se
  /// recuerda en la sesion.
  Future<Result<bool>> checkActivated(String rif) async {
    if (_activated.contains(rif)) return const Success(true);
    final result = await ref
        .read(companyActivationGateProvider)
        .isActivated(rif);
    if (result case Success(value: true)) _activated.add(rif);
    return result;
  }

  /// Repite el ultimo cambio que fallo.
  Future<bool> retry() async {
    final current = state;
    if (current is! ProfileSwitchFailed) return false;
    state = const ProfileSwitchIdle();
    return select(current.target);
  }

  /// Vuelve a [ProfileSwitchIdle] (cerrar el aviso o tras navegar).
  void dismiss() => state = const ProfileSwitchIdle();
}
