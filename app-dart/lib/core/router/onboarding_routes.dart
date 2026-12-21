import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/enroll_biometrics.dart';
import 'package:seniat/core/captcha/captcha_field.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass_providers.dart';
import 'package:seniat/core/otp/contact_otp.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/activation_routes.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/sign_in_lockout.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/phone_mask_formatter.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';
import 'package:seniat/features/auth/presentation/widgets/active_session_sheet.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/domain/new_person_repository.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/contact_verification_messages.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';
import 'package:seniat/features/onboarding/presentation/inscription_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/process_face_verifier.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_situation_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/create_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/information_review_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/nationality_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/new_account_intro_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_success_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/personal_data_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/step_result_screen.dart';
import 'package:seniat/features/onboarding/presentation/widgets/new_file_messages.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/screens/cedula_scan_screen.dart';

/// Rutas del flujo "Crear o activar mi cuenta digital".
///
/// Viven en su propio archivo y no dentro de `app_router.dart` para que el
/// router principal siga siendo legible: son mas de veinte rutas y ahogarian
/// las seis de la app.
///
/// Cada paso es **una ruta propia**. Eso hace que el boton atras del sistema y
/// el gesto de deslizar en iOS funcionen sin escribir una linea, y que cada
/// pantalla se pueda abrir sola en un test. La alternativa —un `PageView` con
/// el paso guardado en el estado— obliga a interceptar el retroceso paso por
/// paso y rompe el gesto nativo.
///
/// Las pantallas **no navegan**: reciben callbacks y aca se decide el destino.
abstract final class OnboardingRoutes {
  /// Prefijo de todo el flujo.
  static const String base = Routes.activate;

  /// «Activa tu cuenta»: la entrada de la activacion, con la cedula sola
  /// (diseno del 26/11, ver `activation_routes.dart`).
  static const String profile = base;

  /// «¿Cuál es tu situación?» de persona natural. Ya no es un paso de la
  /// entrada: la abre quien activa su cuenta desde el recorrido de una
  /// empresa (ver `AccountSituationScreen`).
  static const situation = '$base/natural';

  /// Patron de las rutas del wizard, con la situacion como parametro.
  ///
  /// Los dos caminos —"ya tengo usuario" y "soy nuevo"— comparten diecinueve
  /// de sus rutas y solo difieren en los pasos 1 y 8. Declararlas una vez con
  /// `:situation` evita el problema real de duplicarlas: que una correccion se
  /// aplique en una copia y no en la otra.
  static const _existing = '$base/natural/:situation';

  /// Inicio de sesion del flujo.
  static const login = '$_existing/login';

  /// Paso 2: correo.
  static const email = '$_existing/email';

  /// Paso 2: codigo del correo.
  static const emailOtp = '$_existing/email/otp';

  /// Paso 3: consentimiento.
  static const liveness = '$_existing/liveness';

  /// Paso 3: captura en vivo.
  static const livenessCapture = '$_existing/liveness/capture';

  /// Paso 3: desenlace. Toma el resultado como parametro de ruta.
  static const livenessResult = '$_existing/liveness/result/:outcome';

  /// Paso 4: telefono.
  static const phone = '$_existing/phone';

  /// Paso 4: codigo del telefono.
  static const phoneOtp = '$_existing/phone/otp';

  /// Paso 7: formulario del domicilio.
  static const addressForm = '$_existing/address/form';

  /// Resumen editable de la informacion reunida.
  static const review = '$_existing/review';

  /// Paso 9: biometria.
  static const biometrics = '$_existing/biometrics';

  /// Cierre del flujo.
  static const done = '$_existing/done';

  /// "Antes de empezar" del camino "soy nuevo".
  static const newAccountIntro = '$_existing/start';

  /// Paso 1 del camino "soy nuevo": la cedula, escaneada o escrita, con el
  /// captcha.
  static const idNumber = '$_existing/cedula';

  /// Paso 6 del camino "soy nuevo": la clave, que cierra el expediente.
  static const credentials = '$_existing/credentials';

  /// "Sus datos personales": solo en "soy nuevo", despues del telefono. El
  /// registro los exige si SAIME no los trajo; el diseno no la tiene.
  static const personalData = '$_existing/personal-data';

  /// «Tu cuenta» de «Soy nuevo»: el caso, recien despues del rostro (diseno
  /// del 26/11, `act-cuenta`).
  static const account = '$_existing/account';

  /// "Soy nuevo" con una cedula que ya tiene cuenta: ofrece reactivarla.
  static const hasAccount = '$_existing/has-account';

  /// "Soy nuevo" que la app todavia no puede inscribir (nacido antes de
  /// 1980).
  static const registrationUnavailable = '$_existing/unavailable';

  /// Nacionalidad de una cedula `E` en "soy nuevo", antes del domicilio.
  static const nationality = '$_existing/nationality';

  /// URL de una pantalla de apertura para volver a intentar.
  ///
  /// go_router identifica cada pagina por su patron: volver con `go` a la
  /// apertura que sigue en la pila reutiliza esa pagina **con su estado**, y
  /// la pantalla se quedaria mostrando "Correo en uso" sin volver a abrir.
  /// Un `retry` distinto le da una clave nueva (ver [attemptKey]) y la
  /// pantalla vuelve a empezar.
  static String retryPath(String path) => Uri(
    path: path,
    queryParameters: {'retry': '${DateTime.now().microsecondsSinceEpoch}'},
  ).toString();

  /// Clave de la pantalla de apertura para el intento de [state].
  static Key attemptKey(GoRouterState state) =>
      ValueKey('file-attempt-${state.uri.queryParameters['retry']}');

  /// Resuelve un patron de ruta a una URL concreta.
  ///
  /// Es la **unica** forma admitida de construir una URL del wizard. Armarla
  /// por interpolacion no es equivalente y ya rompio una vez: un patron con
  /// `:situation` sin reemplazar igual matchea la ruta, y el parametro toma el
  /// valor literal `":situation"`. La navegacion sigue funcionando pero por el
  /// camino equivocado — un fallo silencioso que se manifiesta cinco pantallas
  /// despues.
  ///
  /// Por eso [assert] al final: en debug, un parametro sin resolver corta ahi
  /// mismo en vez de dejar que el flujo siga por el camino que no es.
  static String pathFor(
    String pattern,
    AccountSituation forSituation, {
    Map<String, String> params = const {},
  }) {
    var path = pattern.replaceFirst(':situation', forSituation.urlSegment);
    for (final entry in params.entries) {
      path = path.replaceFirst(':${entry.key}', entry.value);
    }

    assert(
      !path.contains(':'),
      'La ruta "$path" quedó con un parámetro sin resolver. '
      'Pasalo en `params` en vez de interpolar el patrón a mano.',
    );
    return path;
  }

  /// Parametro de las pantallas de correo y celular cuando confirman los
  /// contactos que `join-person` pide al activar una empresa. Su valor es el
  /// `urlSegment` del camino de empresa al que se vuelve.
  static const companyActivationParam = 'activacionEmpresa';

  /// URL de [pattern] (correo o celular) para terminar de confirmar los
  /// contactos de quien activa una empresa por el camino [activation].
  static String companyContactPath(
    String pattern,
    CompanySituation activation,
  ) => Uri(
    path: pathFor(pattern, AccountSituation.existingUser),
    queryParameters: {companyActivationParam: activation.urlSegment},
  ).toString();

  /// URL del resultado de la prueba de vida, con camino y desenlace resueltos.
  ///
  /// Existe como metodo propio porque es la unica ruta del flujo con dos
  /// parametros, y es justamente donde se habia perdido el camino.
  static String livenessResultPath(
    AccountSituation forSituation,
    LivenessOutcome outcome,
  ) => pathFor(
    livenessResult,
    forSituation,
    params: {'outcome': outcome.name},
  );

  /// Arma las rutas del flujo.
  static List<RouteBase> build() => [
    GoRoute(path: profile, builder: activateAccountScreen),
    GoRoute(path: situation, builder: _situationScreen),
    GoRoute(path: login, builder: _loginScreen),
    GoRoute(path: newAccountIntro, builder: _newAccountIntroScreen),
    GoRoute(path: idNumber, builder: _idNumberScreen),
    GoRoute(path: hasAccount, builder: _hasAccountScreen),
    GoRoute(path: email, builder: _emailScreen),
    GoRoute(path: emailOtp, builder: _emailOtpScreen),
    GoRoute(path: liveness, builder: _livenessConsentScreen),
    GoRoute(path: livenessCapture, builder: _livenessCaptureScreen),
    GoRoute(path: livenessResult, builder: _livenessResultScreen),
    GoRoute(path: nationality, builder: _nationalityScreen),
    GoRoute(path: personalData, builder: _personalDataScreen),
    GoRoute(path: account, builder: _accountScreen),
    GoRoute(path: phone, builder: _phoneScreen),
    GoRoute(path: phoneOtp, builder: _phoneOtpScreen),
    GoRoute(path: addressForm, builder: _addressFormScreen),
    GoRoute(path: review, builder: _informationReviewScreen),
    GoRoute(path: credentials, builder: _createCredentialsScreen),
    GoRoute(path: biometrics, builder: _biometricsScreen),
    GoRoute(path: done, builder: _successScreen),
  ];
}

// -----------------------------------------------------------------------------
// Constructores de pantalla.
//
// Cada uno envuelve la pantalla en un `Consumer` en vez de recibir el `Ref` del
// provider del router: asi la pantalla se reconstruye cuando cambia el estado
// del flujo, sin que el router entero se rearme.
// -----------------------------------------------------------------------------

/// Proceso de «Soy nuevo» dentro de «Activa tu cuenta» (diseno del 26/11,
/// `act-*` de `grupos/activar.tsx`): el rostro y «Tu cuenta» (1), correo
/// (2), telefono (3), domicilio, con la nacionalidad o los datos personales
/// si hacen falta (4), y la clave (5). "Completado" al crear la cuenta.
const _newAccountProcess = ProcessStep(
  name: 'Activa tu cuenta',
  step: 1,
  total: 5,
);

bool _isNewUser(GoRouterState state) =>
    _situationOf(state) == AccountSituation.newUser;

/// Punto de la prueba de vida: el paso 1 de los dos caminos.
ProcessStep _livenessStep(GoRouterState state) =>
    _isNewUser(state) ? _newAccountProcess.at(1) : _updateProcess.at(1);

/// Proceso de "ya tengo usuario" en el rediseno v3 (`ACTUALIZA` de
/// `procesos.tsx`). Las escrituras van en cada paso, sobre la ficha real.
const _updateProcess = ProcessStep(
  name: 'Actualización de datos',
  step: 1,
  total: 7,
);

/// Punto del proceso de [state] en el paso [step]. Los contactos de la
/// activacion de una empresa van en el ultimo paso del proceso de esa empresa:
/// esa persona no esta actualizando sus datos.
ProcessStep _processFor(GoRouterState state, int step) =>
    switch (_situationOf(state)) {
      AccountSituation.newUser => _newAccountProcess.at(step),
      AccountSituation.existingUser => switch (_companyActivationOf(state)) {
        final activation? => companyProcessFor(activation, 4, 5),
        null => _updateProcess.at(step),
      },
    };

/// Cuanto se ve el sello de un contacto confirmado antes de seguir: 1,9 s
/// en `PasoContacto`.
const _contactVerifiedDelay = Duration(milliseconds: 1900);

/// Situacion del camino actual, leida del parametro de ruta.
AccountSituation _situationOf(GoRouterState state) =>
    AccountSituation.fromUrlSegment(state.pathParameters['situation']);

/// Pantalla a la que vuelve un tramo de edicion (`returnTo`): la revision.
const _returnToReview = 'review';

String? _returnTo(GoRouterState state) {
  final value = state.uri.queryParameters['returnTo'];
  return value == _returnToReview ? value : null;
}

/// Camino de empresa al que vuelven las pantallas de contacto, o `null` si
/// no confirman contactos para activar una empresa.
CompanySituation? _companyActivationOf(GoRouterState state) {
  final segment =
      state.uri.queryParameters[OnboardingRoutes.companyActivationParam];
  return segment == null ? null : CompanySituation.fromUrlSegment(segment);
}

/// Resuelve un patron de ruta del wizard conservando el camino actual.
///
/// Todas las navegaciones internas pasan por aca: asi es imposible saltar sin
/// querer del camino "soy nuevo" al del usuario existente a mitad del flujo,
/// que era el riesgo real de tener las rutas parametrizadas. Tambien propaga
/// `returnTo`, para que el tramo de edicion sepa adonde volver al terminar.
String _route(GoRouterState state, String pattern) {
  final path = OnboardingRoutes.pathFor(pattern, _situationOf(state));
  if (_companyActivationOf(state) case final activation?) {
    return OnboardingRoutes.companyContactPath(pattern, activation);
  }
  final returnTo = _returnTo(state);
  if (returnTo == null || pattern == OnboardingRoutes.review) {
    return path;
  }
  return Uri(path: path, queryParameters: {'returnTo': returnTo}).toString();
}

bool _returnsToReview(GoRouterState state) =>
    _returnTo(state) == _returnToReview;

/// Salida de "soy nuevo" desde una pantalla a la que se llego con `go`.
///
/// Sin nada detras, un bloqueo sin salida deja a la persona encerrada en el
/// flujo. Limpia lo reunido para que volver a entrar empiece de cero.
VoidCallback _leaveNewUserFlow(BuildContext context, WidgetRef ref) => () {
  ref.read(onboardingProvider.notifier).reset();
  context.go(Routes.login);
};

/// Salida del login de "soy nuevo", que solo se abre con la cuenta ya creada
/// (el cierre la creo pero no devolvio la sesion).
///
/// No vuelve a las credenciales ni a ningun paso anterior: el usuario ya
/// existe, y repetir el cierre solo daria «ya existe». Va al Inicio y el
/// guard decide: sin sesion, el login; con la sesion que abrio este
/// login (se volvio desde la biometria), el Inicio. Ir directo al login
/// dejaria esa sesion abierta en una pantalla de entrada, porque el guard
/// exime el login mientras lo visible es el flujo.
VoidCallback _leaveAfterAccountCreated(BuildContext context, WidgetRef ref) =>
    () {
      ref.read(onboardingProvider.notifier).reset();
      context.go(Routes.home);
    };

String _reviewPath(GoRouterState state) =>
    OnboardingRoutes.pathFor(OnboardingRoutes.review, _situationOf(state));

String _reviewEditPath(GoRouterState state, String pattern) => Uri(
  path: OnboardingRoutes.pathFor(pattern, _situationOf(state)),
  queryParameters: const {'returnTo': _returnToReview},
).toString();

/// Vuelve a la revision al terminar de corregir un paso.
///
/// Vuelve a la que ya esta en la pila, sacando lo que se apilo encima: un
/// `go` dejaria la revision sola, sin flecha, y el atras de Android cerraria
/// la app con todo lo reunido, que vive en memoria. Si no esta en la pila (se
/// entro directo, o la sesion vencio), va con `go`.
void _goToReview(BuildContext context, GoRouterState state) {
  final review = _reviewPath(state);
  final router = GoRouter.of(context);
  final matches = router.routerDelegate.currentConfiguration.matches;
  final index = matches.lastIndexWhere((m) => m.matchedLocation == review);
  if (index == -1) {
    context.go(review);
    return;
  }
  for (var i = matches.length - 1; i > index; i--) {
    router.pop();
  }
}

VoidCallback? _pop(BuildContext context) =>
    context.canPop() ? context.pop : null;

/// Salida de la primera pantalla del onboarding obligatorio, o `null` si el
/// onboarding no es obligatorio para esta sesion.
///
/// El guard llega a esas pantallas con `go`, asi que no hay nada detras a lo
/// que volver, y sin salida el usuario quedaria encerrado. La flecha hace lo
/// que significa "volver" en ese punto: en una sesion de empresa
/// (`signin-switch`), regresar a la cuenta personal e ir a su Inicio; en
/// cualquier otra, cerrar la sesion e ir al login.
///
/// **Navega a mano, y tiene que hacerlo.** Las rutas de `/activate` son
/// publicas, asi que el guard no saca de ahi a nadie al cerrar la sesion ni al
/// cambiar de identidad: sin el `go`, el usuario seguiria en el flujo. Si la
/// cuenta personal tambien tiene el onboarding pendiente, el guard la desvia
/// desde el Inicio.
///
/// Al salir limpia los dos flujos: el de persona natural puede llevar la
/// empresa del camino A a la que cambiarse al terminar, y un recorrido
/// posterior en este telefono —de otra persona, incluso— la heredaria.
VoidCallback? leavePendingOnboarding(BuildContext context, WidgetRef ref) {
  if (!ref.read(sessionControllerProvider).onboarding.isPending) return null;

  void forgetFlows() {
    ref.read(onboardingProvider.notifier).reset();
    ref.read(companyOnboardingProvider.notifier).reset();
  }

  if (ref.read(sessionLinksProvider).isSwitched) {
    return () => unawaited(() async {
      forgetFlows();
      final back = await ref
          .read(profileSwitchProvider.notifier)
          .select(const PersonalProfile());
      if (back && context.mounted) context.go(Routes.home);
    }());
  }
  return () => unawaited(() async {
    forgetFlows();
    await ref.read(authProvider.notifier).logout();
    if (context.mounted) context.go(Routes.login);
  }());
}

/// Deja a la persona operando la empresa [companyRif] (RIF crudo), en su
/// Inicio.
///
/// Es el final de los dos caminos de empresa y del login con el usuario de
/// la empresa, tanto si la persona ya tenia su onboarding hecho como si lo
/// acaba de terminar. No deja marca local: la sesion de switch ya entra
/// directo (ver `AuthNotifier._onboardingOf`). Si el cambio falla —la
/// empresa no tiene usuario habilitado, o el backend no ve el vinculo—, el
/// overlay del cambio lo explica y la persona queda en su Inicio.
///
/// Limpia los dos flujos: sin esto, volver a entrar mostraria los datos de
/// la vez anterior.
Future<void> enterCompanyHome(
  BuildContext context,
  WidgetRef ref,
  String companyRif,
) async {
  ref.read(onboardingProvider.notifier).reset();
  ref.read(companyOnboardingProvider.notifier).reset();
  // Se toma antes del `go`: despues, la pantalla que pidio el cambio ya no
  // esta montada.
  // El cambio arranca antes del `go`: asi la entrada al Inicio ve el cambio
  // en curso y no muestra una segunda pantalla de paso.
  final switcher = ref.read(profileSwitchProvider.notifier);
  unawaited(
    switcher.select(
      CompanyProfileSelection(formatRif(companyRif)),
      entering: true,
    ),
  );
  context.go(Routes.home);
}

Widget _situationScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => AccountSituationScreen(
      onBack: _pop(context),
      onSelectSituation: (situation) {
        // "Ya tenía usuario del SENIAT" no entra al wizard: el diseno lo
        // reactiva con el recorrido de "Recuperar mis datos" (`rd.modo =
        // reactivar`), sin el usuario ni la clave viejos.
        if (situation == AccountSituation.existingUser) {
          unawaited(_reactivateAccount(context, ref));
          return;
        }
        ref.read(onboardingProvider.notifier).selectSituation(situation);
        // Esta ruta esta *antes* del tramo parametrizado, asi que el destino se
        // resuelve con la situacion recien elegida y no con la del parametro.
        unawaited(
          context.push(
            OnboardingRoutes.pathFor(
              OnboardingRoutes.newAccountIntro,
              situation,
            ),
          ),
        );
      },
    ),
  );
}

/// Reactiva la cuenta de quien ya tenia usuario. Si termina con un RIF, sale
/// de la eleccion que la abrio y se lo devuelve a quien estaba debajo: el
/// login, desde «¿Cómo has usado el SENIAT hasta hoy?», o el login de quien
/// opera una empresa (`retomar` de SeniatApp 2), desde «¿Cuál es tu
/// situación?». Los dos lo dejan escrito.
///
/// Desde el login de quien opera una empresa ya identificada, la cedula abre
/// el proceso con la sesion de la empresa, sin captcha (backend `fde0049d`).
Future<void> _reactivateAccount(BuildContext context, WidgetRef ref) async {
  final company = ref.read(companyOnboardingProvider);
  ref
      .read(accountRecoveryFlowProvider.notifier)
      .start(
        reactivating: true,
        companySessionToken: company.returnsToCompany
            ? company.legalIdentification?.token
            : null,
      );
  final rif = await context.push<String>(Routes.forgotInfo);
  if (rif == null || !context.mounted) return;
  // La primera eleccion desde arriba: con la de persona natural encima de
  // la de la entrada (el recorrido de una empresa), vuelve a la de arriba.
  final navigator = Navigator.of(context)
    ..popUntil(
      (route) =>
          route.settings.name == OnboardingRoutes.situation ||
          route.settings.name == OnboardingRoutes.profile ||
          route.isFirst,
    );
  if (navigator.canPop()) navigator.pop(rif);
}

/// Login del camino "ya tengo cuenta" de persona natural.
///
/// El guard deja seguir el flujo con la sesion ya abierta (ver
/// `_authenticatedDestination`).
Widget _loginScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final isNewUser = _situationOf(state) == AccountSituation.newUser;
      // En "soy nuevo" la cuenta ya esta creada: la flecha y el atras del
      // sistema salen del flujo, haya o no algo detras.
      final leave = isNewUser ? _leaveAfterAccountCreated(context, ref) : null;
      final login = OnboardingFlowLogin(
        process: isNewUser ? _newAccountProcess.at(5) : null,
        // Desde "ya inscrito" se llega con `go` y no hay nada detras: la
        // flecha vuelve a la eleccion de camino en vez de desaparecer.
        onBack:
            leave ??
            _pop(context) ??
            () => context.go(OnboardingRoutes.profile),
        initialUsername: isNewUser
            ? ref.read(onboardingProvider).createdUsername
            : null,
        // Solo se arma si la build puede llevar codigo demo: en release sin
        // login falso, el texto con la clave no llega al binario.
        demoHint: AppConfig.demoCodeIncluded
            ? 'Demo: usuario ${FakeAuthRemoteDataSource.demoUsername}, clave '
                  '${FakeAuthRemoteDataSource.demoPassword} y cualquier código.'
            : null,
        // En "soy nuevo" la clave escrita aca se retiene para registrar la
        // biometria del paso siguiente sin pedirla otra vez (D1).
        onPassword: isNewUser
            ? ref.read(pendingBiometricPasswordProvider).hold
            : null,
        // Login de persona: la biometria del telefono queda para quien entra.
        claimsDevice: true,
        onAuthenticated: (onboarding) {
          if (isNewUser &&
              onboarding == OnboardingRequirement.none &&
              _isCreatedAccount(ref)) {
            // Recien creado: ya hizo todo el onboarding. Sigue la biometria.
            unawaited(
              context.push(_route(state, OnboardingRoutes.biometrics)),
            );
            return;
          }
          // Cualquier otro destino no pasa por la biometria: la clave
          // retenida no se queda en memoria.
          ref.read(pendingBiometricPasswordProvider).clear();
          // Cualquier otra cuenta sigue como en el login general, por su
          // requisito: «Tu cuenta está lista» y la salida del onboarding
          // pendiente la darian por inscrita (QA, 23/11, v0.15.0+25).

          // El login ya dejo el requisito en la sesion. Quien completo el
          // onboarding no tiene nada que hacer aca, y una empresa se
          // identifica en su panel, no en el flujo de persona natural. Se usa
          // `go` porque las rutas de `/activate` son publicas: el guard no
          // saca de aca a nadie.
          switch (onboarding) {
            case OnboardingRequirement.none:
              ref.read(onboardingProvider.notifier).reset();
              context.go(Routes.home);
              return;
            case OnboardingRequirement.company:
              context.go(
                CompanyRoutes.pathFor(
                  CompanyRoutes.panel,
                  CompanySituation.existingUser,
                ),
              );
              return;
            case OnboardingRequirement.companyActivation:
              // Un login no abre una sesion ya cambiada a una empresa.
              context.go(CompanyRoutes.sessionCheck);
              return;
            case OnboardingRequirement.personal:
            case OnboardingRequirement.unknown:
              break;
          }

          // El onboarding pendiente es el recorrido de la reactivacion
          // (decision del 2026-11-11). La identidad no se pide aca: su
          // busqueda de cuenta la carga, y si falla la reintenta ella, sin
          // volver a iniciar sesion.
          context.go(AccountRecoveryRoutes.pendingLookup);
        },
      );
      // En "soy nuevo" el atras del sistema sale del flujo: lo atiende el
      // `PopScope` de `ProcessScaffold`, que llama a la misma salida que la
      // flecha. Sin eso, el atras de Android con nada detras cerraria la app.
      return login;
    },
  );
}

/// `true` si la sesion recien abierta es la cuenta que este "soy nuevo"
/// acaba de crear.
///
/// Solo esa sigue a la biometria y a «Tu cuenta está lista». Quien entra con
/// una cuenta que ya tenia (el cierre fallo y uso el enlace del login) no
/// creo nada aca, y su onboarding lo decide su sesion. El servidor guarda el
/// usuario en minusculas.
bool _isCreatedAccount(WidgetRef ref) {
  final created = ref.read(onboardingProvider).createdUsername;
  if (created == null || created.isEmpty) return false;
  final auth = ref.read(authProvider);
  if (auth.hasError || auth.isLoading) return false;
  return switch (auth.value) {
    AuthAuthenticated(:final user) =>
      user.username.toLowerCase() == created.toLowerCase(),
    _ => false,
  };
}

/// Login de los caminos "ya tengo usuario", sobre el mismo `AuthNotifier`
/// que la pantalla general: captcha, `signin` y sesion abierta.
///
/// Lo usan persona natural y empresa ("la empresa ya tiene usuario SENIAT"),
/// que solo difieren en los textos ([companyTexts]), en que cuentas aceptan
/// ([gate]) y en a donde siguen ([onAuthenticated]). Se cablea en el router
/// porque `onboarding` no puede importar `auth`.
class OnboardingFlowLogin extends ConsumerWidget {
  /// Crea el login del flujo.
  const OnboardingFlowLogin({
    required this.onBack,
    required this.onAuthenticated,
    super.key,
    this.initialUsername,
    this.demoHint,
    this.gate,
    this.process,
    this.companyTexts,
    this.onActivateAccount,
    this.companySessionToken,
    this.onPassword,
    this.claimsDevice = false,
  });

  /// Punto del proceso, para la vista v3 (el login de "soy nuevo" despues
  /// de crear su cuenta, o el de quien opera una empresa).
  final ProcessStep? process;

  /// Textos del login de quien opera una empresa.
  final OnboardingCompanyLoginTexts? companyTexts;

  /// `legalSessionToken` de la empresa cuyo acceso personal es este login, o
  /// `null`. Pasa a «Recuperar mis datos» para abrirlo sin captcha.
  final String? companySessionToken;

  /// Accion de volver.
  final VoidCallback onBack;

  /// Se llama con la sesion ya abierta y su requisito de onboarding, que es
  /// lo que decide el destino. Con el login fallido no se llama: el error ya
  /// lo pinta la pantalla.
  final void Function(OnboardingRequirement onboarding) onAuthenticated;

  /// Usuario con el que arranca el campo.
  final String? initialUsername;

  /// Ayuda con el acceso de demostracion. Solo se muestra en modo demo.
  final String? demoHint;

  /// Filtro de cuentas del camino. Ver `AuthNotifier.login`.
  final LoginGate? gate;

  /// «Activar mi cuenta como persona natural», en el login de quien opera
  /// una empresa. Devuelve el RIF de la cuenta activada, si termino.
  final Future<String?> Function()? onActivateAccount;

  /// Recibe la clave con la que se abrio la sesion, antes de
  /// [onAuthenticated]. Solo «Soy nuevo» la usa, para la biometria (D1).
  final void Function(String password)? onPassword;

  /// Si quien entra reclama la biometria del telefono (D3): la de otra
  /// cuenta se olvida. Solo los logins de persona; el de la empresa o de
  /// quien la opera no, para que nadie pierda su biometria por entrar con
  /// el usuario de la empresa.
  final bool claimsDevice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final failure = auth.hasError ? failureOf(auth.error!) : null;
    // Con el captcha en pantalla (ver `CaptchaGate`), el codigo que no
    // coincide con la imagen, el captcha vencido y el `CAPTCHA_REQUIRED` se
    // pintan bajo el; el resto de los fallos, en el banner.
    final showCaptcha = ref.watch(captchaGateProvider);
    final wrongCaptcha =
        showCaptcha &&
        (failure?.message == AuthNotifier.wrongCaptchaMessage ||
            (failure is ValidationFailure &&
                failure.fieldErrors.containsKey('captcha')));
    // Un rechazo del filtro que es del usuario (no corresponde a la cedula)
    // va bajo ese campo, como el diseno (PRO-12).
    final userError = switch (failure) {
      ValidationFailure(:final fieldErrors) =>
        fieldErrors[OnboardingLoginScreen.usernameField]?.firstOrNull,
      _ => null,
    };

    return OnboardingLoginScreen(
      process: process,
      companyTexts: companyTexts,
      onBack: onBack,
      initialUsername: initialUsername,
      onRecoverAccess: () {
        ref
            .read(passwordRecoveryFlowProvider.notifier)
            .start(companySessionToken: companySessionToken);
        return context.push<String>(Routes.forgotPassword);
      },
      onActivateAccount: onActivateAccount,
      onNeedHelp: () => unawaited(context.push(Routes.help)),
      isSubmitting: auth.isLoading,
      // El 423 tiene su aviso, que sigue al bloqueo y no al error.
      errorMessage:
          wrongCaptcha ||
              userError != null ||
              failure?.code == SignInLockoutCodes.locked
          ? null
          : failure?.message,
      userErrorMessage: userError,
      captchaErrorMessage: wrongCaptcha ? failure?.message : null,
      credentialsRejected: failure is UnauthorizedFailure,
      signInLock: ref.watch(signInLockoutProvider),
      showCaptcha: showCaptcha,
      attemptStopped: () =>
          !ref.read(environmentCheckProvider).allowsAutoPrompt,
      demoHint:
          AppConfig.demoCodeIncluded && ref.watch(demoHelpersEnabledProvider)
          ? demoHint
          : null,
      onDismissError: () => ref.read(authProvider.notifier).dismissError(),
      captchaBuilder:
          ({
            required controller,
            required focusNode,
            required enabled,
            required onChanged,
            required onSubmitted,
            errorText,
          }) => CaptchaField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            errorText: errorText,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
          ),
      onSubmit: (credentials) async {
        final opened = await ref
            .read(authProvider.notifier)
            .login(
              username: credentials.username,
              password: credentials.password,
              captchaCode: credentials.captchaCode,
              rememberUser: credentials.rememberSession,
              gate: gate,
              confirmReplace: () => confirmActiveSessionReplace(context),
              claimsDevice: claimsDevice,
            );
        // El error ya lo pinta la pantalla; solo se avanza si este intento
        // abrio la sesion. El estado no alcanza para saberlo: con otra sesion
        // ya abierta —la de la empresa, cuando entra quien la opera— sigue
        // autenticado tras un login fallido (Riverpod 3 conserva el valor en
        // un `AsyncError`) y tras cancelar el aviso de sesion abierta.
        if (!opened || !context.mounted) return;
        onPassword?.call(credentials.password);
        onAuthenticated(ref.read(sessionControllerProvider).onboarding);
      },
    );
  }
}

Widget _livenessConsentScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => LivenessConsentScreen(
      process: _livenessStep(state),
      onBack: _pop(context),
      onStart: () => unawaited(
        context.push(_route(state, OnboardingRoutes.livenessCapture)),
      ),
      onSkipVerification: AppConfig.identityBypassIncluded
          ? () => _skipLiveness(context, ref, state)
          : null,
    ),
  );
}

/// "Saltar verificación" del flavor dev: fuerza la identidad del proceso
/// abierto en el servidor y sigue igual que tras una captura aprobada.
///
/// Despues de forzar, la confirmacion de [_afterProcessLiveness] responde con
/// los datos del padron aunque SAIME no tenga ninguna certificacion: con la
/// fila ya verificada, el servidor no lee el veredicto del proveedor.
Future<String?> _skipLiveness(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final document = _livenessDocument(ref);
  if (document == null) return 'No tenemos tu cédula para validarla.';
  final forced = await ref
      .read(identityBypassProvider)
      .forceVerified(document.serial);
  if (forced case Error(:final failure)) return failure.message;
  if (!context.mounted) return null;
  await _afterProcessLiveness(context, ref, state);
  return null;
}

/// Arma el documento con el que se pide la verificacion facial.
///
/// Los dos caminos del flujo guardan la cedula de forma distinta, y aca se
/// unifican: el de "soy nuevo" tiene la nacionalidad y el numero por separado,
/// tal como los escribio la persona; el del usuario existente la trae dentro
/// del perfil y formateada con puntos (`V-00.000.001`).
///
/// Devuelve `null` si no hay nada utilizable, y la pantalla lo dice. Deducirlo
/// aca y no dentro de la pantalla es lo que permite montarla en un test sin
/// arrastrar el flujo entero.
IdentityDocument? _livenessDocument(WidgetRef ref) {
  final data = ref.read(onboardingProvider);

  if (data.idNumber.trim().isNotEmpty) {
    return IdentityDocument.fromParts(
      nationality: data.nationality,
      number: data.idNumber,
    );
  }

  final identity = data.identity;
  return identity == null
      ? null
      : IdentityDocument.tryParse(identity.fullIdNumber);
}

Widget _livenessCaptureScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => LivenessCaptureScreen(
      document: _livenessDocument(ref),
      onBack: _pop(context),
      onOpenSettings: () =>
          ref.read(permissionServiceProvider).openSystemSettings(),
      process: _livenessStep(state),
      onVerified: (verification) => ref
          .read(onboardingProvider.notifier)
          .setSaimeVerification(verification),
      // Los dos caminos validan el rostro contra su proceso, con la
      // referencia que devolvio abrirlo.
      verifier: ProcessFaceVerifier(ref.read(onboardingProvider.notifier)),
      onOutcome: (outcome) {
        if (outcome == LivenessOutcome.success) {
          unawaited(_afterProcessLiveness(context, ref, state));
          return;
        }
        context.pushReplacement(
          OnboardingRoutes.livenessResultPath(_situationOf(state), outcome),
        );
      },
    ),
  );
}

/// Despues del rostro aprobado: confirma la identidad contra el proceso del
/// camino y sigue al correo.
///
/// Con la captura real la identidad ya llego confirmada; repetir la consulta
/// no escribe nada en el servidor. Tras "Saltar verificación" tampoco: la
/// fila ya quedo verificada y el servidor responde con los datos del padron.
/// Un rechazo es definitivo para el proceso: vuelve a la cedula.
/// `pushReplacement`: la flecha no vuelve a una captura gastada.
Future<void> _afterProcessLiveness(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final checked = await ref
      .read(onboardingProvider.notifier)
      .checkProcessIdentity();
  if (!context.mounted) return;
  final outcome = switch (checked) {
    Success(value: ProcessIdentityConfirmed()) => null,
    Success(value: ProcessIdentityRejected()) => LivenessOutcome.failed,
    Success(value: ProcessIdentityPending()) ||
    Error() => LivenessOutcome.unavailable,
  };
  if (outcome != null) {
    context.pushReplacement(
      OnboardingRoutes.livenessResultPath(_situationOf(state), outcome),
    );
    return;
  }
  // «Soy nuevo» muestra antes su caso («Tu cuenta»); los contactos de una
  // empresa siguen directo al correo.
  context.pushReplacement(
    _route(
      state,
      _isNewUser(state) ? OnboardingRoutes.account : OnboardingRoutes.email,
    ),
  );
}

/// «Tu cuenta» de «Soy nuevo»: la cuenta se crea, con el nombre que trajo el
/// SAIME. Sigue con el correo.
Widget _accountScreen(BuildContext context, GoRouterState state) => Consumer(
  builder: (context, ref, _) => ActivationCaseView(
    process: _newAccountProcess.at(1),
    existingAccount: false,
    firstName: ref.watch(onboardingProvider).identity?.fullName,
    companies: ref.watch(onboardingProvider).companies,
    onBack: _pop(context),
    onContinue: () async {
      unawaited(context.push(_route(state, OnboardingRoutes.email)));
      return null;
    },
  ),
);

/// "Sus datos personales" de "Soy nuevo". Sigue con el domicilio; una
/// cedula `E`, antes con su nacionalidad, que el registro exige.
Widget _personalDataScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      return PersonalDataScreen(
        process: _newAccountProcess.at(4),
        initial: data.personalData,
        saimeName: data.identity?.fullName,
        onBack: _pop(context),
        onContinue: (personal) async {
          // Antes de guardarlos: si cambian, bajan la confirmacion.
          final registered = ref.read(onboardingProvider).addressConfirmed;
          final notifier = ref.read(onboardingProvider.notifier)
            ..setPersonalData(personal);
          // Vino del domicilio porque al SAIME le falto un dato: se reenvia
          // el mismo domicilio con los datos y sigue a la clave. Tambien si
          // ya se reenvio y vuelve a tocar «Continuar»: sin reabrir la
          // nacionalidad ni el domicilio (los mismos datos no se reenvian).
          if (notifier.needsPersonalData || registered) {
            return _resubmitWithPersonalData(context, ref, state);
          }
          final next = ref.read(onboardingProvider).nationality == 'E'
              ? OnboardingRoutes.nationality
              : OnboardingRoutes.addressForm;
          unawaited(context.push(_route(state, next)));
          return null;
        },
      );
    },
  );
}

/// Reenvia el domicilio de «Soy nuevo» con los datos personales que el
/// SAIME no trajo y sigue a la clave. Devuelve el error a mostrar en los
/// datos personales, que esperan la respuesta con el boton cargando.
Future<String?> _resubmitWithPersonalData(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final router = GoRouter.of(context);
  final notifier = ref.read(onboardingProvider.notifier);
  final result = await notifier.submitAddress();
  if (result.failureOrNull case final failure?) {
    if (context.mounted) _restartIfIdentityInvalid(context, state, failure);
    return failure.message;
  }
  if (notifier.needsPersonalData) return _missingPersonalDataMessage;
  unawaited(router.push(_route(state, OnboardingRoutes.credentials)));
  return null;
}

/// El registro sigue pidiendo un dato personal despues del reenvio.
const _missingPersonalDataMessage =
    'Revisa tus datos personales: todavía falta uno para crear tu cuenta.';

/// Nacionalidad de una cedula `E`, antes del domicilio.
Widget _nationalityScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => NationalityScreen(
      process: _newAccountProcess.at(4),
      initial: ref.watch(onboardingProvider).nationalityCountry,
      loadCountries: ref.read(countryCatalogProvider).countries,
      onBack: _pop(context),
      onContinue: (country) {
        ref.read(onboardingProvider.notifier).setNationalityCountry(country);
        unawaited(context.push(_route(state, OnboardingRoutes.addressForm)));
      },
    ),
  );
}

Widget _livenessResultScreen(BuildContext context, GoRouterState state) {
  final outcome = LivenessOutcome.values.firstWhere(
    (o) => o.name == state.pathParameters['outcome'],
    orElse: () => LivenessOutcome.failed,
  );
  void retry() =>
      context.pushReplacement(_route(state, OnboardingRoutes.livenessCapture));

  // El exito no pasa por aca (se confirma en la captura). Si alguien llega
  // con `success` por URL, se trata como cualquier otro desenlace: reintentar.
  final isUpdate = _situationOf(state) == AccountSituation.existingUser;
  return LivenessFailureView(
    process: _livenessStep(state),
    outcome: outcome,
    forUpdate: isUpdate,
    onRetry: retry,
    onBack: () =>
        context.pushReplacement(_route(state, OnboardingRoutes.liveness)),
    // El diseno ofrece «Generar un reclamo» en "Soy nuevo", pero no hay
    // servicio que lo reciba y daba un numero de caso inventado: se oculta
    // hasta que backend lo tenga (decision del 2026-11-21).
  );
}

/// Mensaje cuando no hay una cedula con la que abrir la sesion. Lo usa
/// tambien «Activa tu cuenta» (`activation_routes.dart`).
const missingDocumentMessage =
    'No encontramos tu cédula. Vuelve a iniciar el proceso.';

/// Lleva a reabrir la sesion cuando no existe o vencio.
///
/// Vuelve al paso 1 de cada camino, que tiene el captcha junto a la cedula o
/// la identidad: una pantalla con solo el captcha no le explica a la persona
/// por que volvio.
void _reopenSession(BuildContext context, GoRouterState state) {
  // La sesion de los contactos de una empresa la abre `join-person`, sin
  // captcha. Reabrirla por aca gastaria uno y reemplazaria la que el backend
  // mira al activar: se vuelve a la activacion, que al ver los contactos sin
  // confirmar vincula de nuevo y trae una sesion nueva.
  if (_companyActivationOf(state) case final activation?) {
    context.go(CompanyRoutes.pathFor(CompanyRoutes.activation, activation));
    return;
  }
  context.go(_reopenSessionPath(state));
}

/// "Soy nuevo" vuelve a «Activa tu cuenta»: la cedula vieja de "Soy nuevo"
/// ya no tiene entrada, y llegar a ella con `go` la dejaba sin flecha. El
/// reintento pasa otra vez por la entrada unica, que abre un proceso nuevo
/// de `new-person` con una sola apertura. Quien ya tenia cuenta hace su
/// onboarding por la reactivacion (`AccountRecoveryRoutes`), que empieza en
/// su busqueda de cuenta.
String _reopenSessionPath(GoRouterState state) =>
    _isNewUser(state) ? Routes.activate : AccountRecoveryRoutes.pendingLookup;

/// Lo que lee la persona cuando el registro de «Soy nuevo» rechaza la
/// identidad ([identityDataInvalidCode]), con el tuteo de la app.
const identityDataInvalidMessage =
    'No pudimos leer tus datos de la verificación de identidad. Empieza de '
    'nuevo o comunícate con soporte.';

/// Si [failure] es el rechazo de la identidad del registro de «Soy nuevo»
/// (PRE y produccion desde el 2026-11-30), vuelve al inicio como una sesion
/// vencida ([_reopenSession]) y lo avisa: el proceso ya no tiene arreglo y
/// reintentar fallaria igual.
///
/// La pantalla que llama igual recibe el mensaje y no sigue: queda debajo,
/// fuera de la pila.
void _restartIfIdentityInvalid(
  BuildContext context,
  GoRouterState state,
  Failure failure,
) {
  if (!isIdentityDataInvalid(failure)) return;
  final overlay = Overlay.of(context, rootOverlay: true);
  _reopenSession(context, state);
  showAppToastIn(
    overlay,
    identityDataInvalidMessage,
    tone: AppToastTone.error,
  );
}

/// Espera entre reenvios que impone el servidor.
const _resendCooldown = Duration(seconds: 60);

Future<String?> _availabilityMessage(
  WidgetRef ref,
  VerificationChannel channel,
  String value,
) async {
  final result = await ref
      .read(onboardingProvider.notifier)
      .checkContactAvailability(channel, value);
  return switch (result) {
    Success(value: ContactAvailability(:final reason?)) =>
      contactUnavailableMessage(reason, channel),
    // Disponible, o la consulta fallo: es un aviso temprano, no la guarda.
    _ => null,
  };
}

Future<String?> _requestCode(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  VerificationChannel channel,
  String value,
  String otpRoute,
) async {
  if (ref.read(onboardingProvider).onboardingSession == null) {
    _reopenSession(context, state);
    return null;
  }
  final result = await ref
      .read(onboardingProvider.notifier)
      .requestContactCode(channel, value);
  if (!context.mounted) return null;
  switch (result) {
    case Success():
      unawaited(context.push(_route(state, otpRoute)));
      return null;
    case Error(:final failure) when isExpiredSession(failure):
      _reopenSession(context, state);
      return null;
    case Error(:final failure):
      return failure.message;
  }
}

Future<OtpCheck> _checkCode(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state, {
  required VerificationChannel channel,
  required String code,
  required Future<Result<void>> Function() save,
}) async {
  final notifier = ref.read(onboardingProvider.notifier);
  final data = ref.read(onboardingProvider);
  final contact = channel == VerificationChannel.email
      ? data.email
      : data.phone;

  // Con el codigo ya aceptado, reintentar solo vuelve a guardar: validar de
  // nuevo daria «La verificacion ya no esta activa».
  if (!contact.codeAccepted) {
    final validation = await notifier.validateContactCode(channel, code);
    if (validation.failureOrNull case final failure?) {
      if (isExpiredSession(failure) && context.mounted) {
        _reopenSession(context, state);
      }
      // Con intentos por delante sirve el mismo codigo; otro 400 lo gasto. Sin
      // red o con el servidor caido se puede volver a enviar.
      final retype = ContactOtp.canRetry(failure);
      return OtpRejected(
        failure.message,
        needsNewCode: failure is ValidationFailure && !retype,
        retype: retype,
        attemptsLeft: failure is ValidationFailure
            ? failure.remainingAttempts
            : null,
      );
    }
  }

  final saved = await save();
  if (saved.failureOrNull case final failure?) {
    return OtpSaveFailed(failure.message);
  }
  // No navega: la pantalla muestra el aviso verde y sigue con `onVerified`.
  return const OtpAccepted();
}

Future<OtpResend> _resendCode(
  WidgetRef ref,
  VerificationChannel channel,
) async {
  final data = ref.read(onboardingProvider);
  final value = channel == VerificationChannel.email
      ? data.email.value
      : data.phone.value;
  final result = await ref
      .read(onboardingProvider.notifier)
      .requestContactCode(channel, value);
  return switch (result) {
    Success(value: final challenge) => OtpResent(
      destination: challenge.maskedDestination,
      expiresAt: challenge.expiresAt,
      attemptsLeft: challenge.attemptsLeft,
    ),
    Error(:final failure) => OtpResendFailed(
      failure.message,
      exhausted: ContactOtp.exhaustsResends(failure),
    ),
  };
}

Widget _emailScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      return ContactInputScreen(
        process: _processFor(state, 2),
        channel: ContactChannel.email,
        // El del padron en "ya tengo usuario", o lo que ya escribio la
        // persona. Nunca un ejemplo: ese va en el hint.
        initialValue: ref.watch(onboardingProvider).email.value,
        onBack: _pop(context),
        onCheckAvailability: (value) =>
            _availabilityMessage(ref, VerificationChannel.email, value),
        onSubmit: (value) => _requestCode(
          context,
          ref,
          state,
          VerificationChannel.email,
          value,
          OnboardingRoutes.emailOtp,
        ),
      );
    },
  );
}

Widget _emailOtpScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      final notifier = ref.read(onboardingProvider.notifier);
      return OtpVerificationScreen(
        process: _processFor(state, 2),
        verifiedValue: data.email.value,
        verifiedDelay: _contactVerifiedDelay,
        channel: ContactChannel.email,
        destination: data.emailChallenge?.maskedDestination ?? data.email.value,
        expiresAt: data.emailChallenge?.expiresAt,
        resendCooldown: _resendCooldown,
        attemptsLeft: data.emailChallenge?.attemptsLeft,
        onBack: _pop(context),
        onChangeDestination: context.pop,
        onResend: () => _resendCode(ref, VerificationChannel.email),
        onSubmitCode: (code) => _checkCode(
          context,
          ref,
          state,
          channel: VerificationChannel.email,
          code: code,
          save: notifier.confirmEmail,
        ),
        onVerified: () => _afterEmailVerified(context, state),
      );
    },
  );
}

/// Siguiente paso tras confirmar el correo.
///
/// Era la accion de la pantalla "Correo verificado", que se quito: ahora el
/// OTP muestra el aviso verde y llama a esto. Cada `returnTo` vuelve a donde
/// se pidio cambiar el correo.
void _afterEmailVerified(BuildContext context, GoRouterState state) {
  // "Soy nuevo" corrige cada contacto por separado desde su revision.
  if (_returnsToReview(state) &&
      _situationOf(state) == AccountSituation.newUser) {
    _goToReview(context, state);
    return;
  }
  if (_returnsToReview(state)) {
    unawaited(context.push(_route(state, OnboardingRoutes.phone)));
    return;
  }
  // Los dos caminos ya pasaron por SAIME antes del correo.
  unawaited(context.push(_route(state, OnboardingRoutes.phone)));
}

Widget _phoneScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      return ContactInputScreen(
        process: _processFor(state, 3),
        channel: ContactChannel.phone,
        // El del padron en "ya tengo usuario", o lo que ya escribio la
        // persona. Nunca un ejemplo: ese va en el hint.
        initialValue: ref.watch(onboardingProvider).phone.value,
        onBack: _pop(context),
        onCheckAvailability: (value) =>
            _availabilityMessage(ref, VerificationChannel.sms, value),
        onSubmit: (value) => _requestCode(
          context,
          ref,
          state,
          VerificationChannel.sms,
          value,
          OnboardingRoutes.phoneOtp,
        ),
      );
    },
  );
}

Widget _phoneOtpScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      final notifier = ref.read(onboardingProvider.notifier);
      return OtpVerificationScreen(
        process: _processFor(state, 3),
        verifiedValue: PhoneMaskFormatter.mask(data.phone.value),
        verifiedDelay: _contactVerifiedDelay,
        channel: ContactChannel.phone,
        destination: data.phoneChallenge?.maskedDestination ?? data.phone.value,
        expiresAt: data.phoneChallenge?.expiresAt,
        resendCooldown: _resendCooldown,
        attemptsLeft: data.phoneChallenge?.attemptsLeft,
        onBack: _pop(context),
        onChangeDestination: context.pop,
        onResend: () => _resendCode(ref, VerificationChannel.sms),
        onSubmitCode: (code) => _checkCode(
          context,
          ref,
          state,
          channel: VerificationChannel.sms,
          code: code,
          save: notifier.confirmPhone,
        ),
        onVerified: () => _afterPhoneVerified(context, ref, state),
      );
    },
  );
}

/// Siguiente paso tras confirmar el telefono.
///
/// Era la accion de la pantalla "Telefono verificado", que se quito: ahora el
/// OTP muestra el aviso verde y llama a esto.
void _afterPhoneVerified(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) {
  // Contactos que pidio `join-person`: con los dos confirmados se vuelve a
  // activar la empresa.
  if (_companyActivationOf(state) case final activation?) {
    context.go(CompanyRoutes.pathFor(CompanyRoutes.activation, activation));
    return;
  }
  if (_returnsToReview(state)) {
    _goToReview(context, state);
    return;
  }
  // "Soy nuevo" sigue con el domicilio; una cedula `E`, antes con su
  // nacionalidad, que el registro exige. Los datos personales solo se piden
  // si el registro dice que al SAIME le falto alguno. Es el unico camino que
  // queda aca: quien ya tenia cuenta hace su onboarding por la reactivacion,
  // y los contactos de una empresa ya salieron arriba.
  final foreign = ref.read(onboardingProvider).nationality == 'E';
  unawaited(
    context.push(
      _route(
        state,
        foreign ? OnboardingRoutes.nationality : OnboardingRoutes.addressForm,
      ),
    ),
  );
}

Widget _addressFormScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      return AddressFormScreen(
        process: _processFor(state, _isNewUser(state) ? 4 : 6),
        address: ref.watch(onboardingProvider).address,
        catalogs: ref.read(addressCatalogRepositoryProvider),
        onBack: _pop(context),
        onReview: ref.read(onboardingProvider.notifier).setAddress,
        // "Soy nuevo" lo guarda en su expediente, abierto tras el telefono;
        // "ya tengo usuario", en su ficha.
        onConfirm: (_) async {
          final result = await ref
              .read(onboardingProvider.notifier)
              .submitAddress();
          final failure = result.failureOrNull;
          if (failure != null && context.mounted) {
            _restartIfIdentityInvalid(context, state, failure);
          }
          return failure?.message;
        },
        onConfirmed: () {
          final notifier = ref.read(onboardingProvider.notifier);
          // Al SAIME le falto un dato personal: se pide y se reenvia el
          // mismo domicilio.
          if (notifier.needsPersonalData) {
            unawaited(
              context.push(_route(state, OnboardingRoutes.personalData)),
            );
            return;
          }
          // El registro informo un RIF ya asignado sin cuenta: no hay nada
          // que revisar, la cuenta se crea con la clave (`completion`).
          if (notifier.hasRifWithoutAccount) {
            unawaited(
              context.push(_route(state, OnboardingRoutes.credentials)),
            );
            return;
          }
          if (_returnsToReview(state)) {
            _goToReview(context, state);
            return;
          }
          // «Activa tu cuenta» va del domicilio a la clave, sin revision.
          unawaited(
            context.push(
              _route(
                state,
                _isNewUser(state)
                    ? OnboardingRoutes.credentials
                    : OnboardingRoutes.review,
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _informationReviewScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);
      void edit(String pattern) =>
          unawaited(context.push(_reviewEditPath(state, pattern)));

      // Solo "Soy nuevo": quien ya tenia cuenta hace su onboarding por la
      // reactivacion, que no tiene revision. Cada fila se corrige y vuelve
      // aca (`returnTo=review`): el codigo nuevo reemplaza el contacto en el
      // expediente y el domicilio se reemplaza con `PUT`.
      return InformationReviewScreen(
        process: _newAccountProcess.at(6),
        data: data,
        onBack: _pop(context),
        onEditEmail: () => edit(OnboardingRoutes.email),
        onEditPhone: () => edit(OnboardingRoutes.phone),
        onEditAddress: () => edit(OnboardingRoutes.addressForm),
        onContinue: () => unawaited(
          context.push(_route(state, OnboardingRoutes.credentials)),
        ),
      );
    },
  );
}

/// `true` si quien hace este onboarding no pertenece a la empresa del flujo
/// que lo arranco: termina solicitando acceso.
bool _opensRequest(WidgetRef ref, OnboardingData data) =>
    data.startedFromCompany && ref.read(companyOnboardingProvider).opensRequest;

/// Usuario de la sesion abierta, duenio de la biometria que se registra.
/// Espera a que auth lo resuelva; en «Soy nuevo», si no llega, el que se
/// acaba de crear.
Future<String> _sessionUsername(WidgetRef ref) async {
  final fallback = ref.read(onboardingProvider).createdUsername ?? '';
  try {
    return switch (await ref.read(authProvider.future)) {
      AuthAuthenticated(:final user) => user.username,
      _ => fallback,
    };
  } on Object {
    return fallback;
  }
}

Widget _biometricsScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => BiometricsScreen(
      activate: () async {
        final username = await _sessionUsername(ref);
        if (!context.mounted) return const BiometricEnrollCancelled();
        return enrollBiometrics(
          context,
          signin: ref.read(biometricSigninProvider),
          held: ref.read(pendingBiometricPasswordProvider),
          username: username,
          checkEnvironment: ref
              .read(environmentCheckProvider.notifier)
              .checkBeforeSensitive,
        );
      },
      onFinished: (enabled) => unawaited(() async {
        // Active o no, la clave retenida ya no hace falta.
        ref.read(pendingBiometricPasswordProvider).clear();
        ref
            .read(onboardingProvider.notifier)
            .setBiometricsEnabled(enabled: enabled);
        if (!context.mounted) return;
        unawaited(context.push(_route(state, OnboardingRoutes.done)));
      }()),
    ),
  );
}

Widget _successScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(onboardingProvider);

      return OnboardingSuccessScreen(
        process: _situationOf(state) == AccountSituation.newUser
            ? _newAccountProcess.completed
            : _updateProcess.completed,
        data: data,
        activation: _isNewUser(state),
        actionLabel: pendingOnboardingFinishLabel(ref),
        onGoHome: () => finishPendingOnboarding(context, ref),
      );
    },
  );
}

/// Texto del boton final del onboarding de quien ya tenia cuenta: solicitar
/// acceso a la empresa por la que entro, o ir al Inicio.
String pendingOnboardingFinishLabel(WidgetRef ref) {
  if (!_opensRequest(ref, ref.read(onboardingProvider))) return 'Ir al inicio';
  // Con una invitacion de la empresa no se solicita: se responde.
  return ref.read(companyOnboardingProvider).accessStanding ==
          CompanyAccessStanding.invitationPending
      ? 'Ver la invitación de la empresa'
      : 'Solicitar acceso a la empresa';
}

/// Salida del onboarding de quien ya tenia cuenta, con su sesion abierta.
///
/// La comparten el wizard y el recorrido de la reactivacion que lo
/// reemplaza (`AccountRecoveryRoutes`, modo pendiente): da el onboarding por
/// cumplido y sigue con la empresa por la que entro, si entro por una, o va
/// al Inicio. Lo que una empresa dejo para despues lo guardo
/// `Onboarding.startAsCompanyOperator`.
Future<void> finishPendingOnboarding(
  BuildContext context,
  WidgetRef ref,
) async {
  final data = ref.read(onboardingProvider);
  final session = ref.read(sessionControllerProvider);

  // Onboarding obligatorio cumplido. El token sigue diciendo que no lo
  // hizo hasta el proximo login, asi que se deja una marca local para
  // que reabrir la app no lo traiga de vuelta. Va antes del `go`: con
  // el requisito todavia pendiente, el guard lo devolveria al flujo.
  if (session.onboarding.isPending) {
    final rif = ref.read(sessionTaxpayerProvider)?.rif;
    if (rif != null) {
      await ref.read(appPreferencesProvider).saveOnboardingCompleted(rif);
    }
    session.updateOnboarding(OnboardingRequirement.none);
  }

  // Activacion de una empresa: con su onboarding hecho, la persona
  // sigue con la empresa. En el A se consulta su vinculo, y solo con
  // la relacion aprobada se asocia y la activa; en el B, la inscribe.
  final activation = data.companyActivation;
  if (activation != null && session.status == SessionStatus.authenticated) {
    if (!context.mounted) return;
    context.go(
      CompanyRoutes.pathFor(
        activation == CompanySituation.existingUser
            ? CompanyRoutes.accessStanding
            : CompanyRoutes.companyData,
        activation,
      ),
    );
    return;
  }

  // Activo su cuenta personal desde el login de una empresa
  // (`retomar` de SeniatApp 2): sigue con ella, ya con su sesion.
  final company = ref.read(companyOnboardingProvider);
  if (company.returnsToCompany &&
      session.status == SessionStatus.authenticated) {
    ref
        .read(companyOnboardingProvider.notifier)
        .markReturnsToCompany(value: false);
    ref.read(onboardingProvider.notifier).reset();
    if (!context.mounted) return;
    await continueWithCompany(context, ref);
    return;
  }

  // No pertenece a la empresa: con su cuenta al dia, solicita acceso.
  if (_opensRequest(ref, data) &&
      session.status == SessionStatus.authenticated) {
    if (!context.mounted) return;
    // Antes de solicitar, lo que el backend ya sabe de su acceso.
    context.go(requestAccessPath(ref.read(companyOnboardingProvider)));
    return;
  }

  // La persona hizo su onboarding con su propia sesion para operar
  // una empresa a la que ya puede entrar, y ahora entra a ella.
  final switchTo = data.switchToCompanyRif;
  if (switchTo != null && session.status == SessionStatus.authenticated) {
    if (context.mounted) await enterCompanyHome(context, ref, switchTo);
    return;
  }

  if (session.status != SessionStatus.authenticated) {
    // Sin sesion real no hay Inicio al que ir: "soy nuevo" ya inicia
    // sesion antes de llegar aca. No se siembra un token de demo.
    ref.read(onboardingProvider.notifier).reset();
    if (context.mounted) context.go(Routes.login);
    return;
  }
  if (!context.mounted) return;

  // Se limpian los dos flujos al salir: sin esto, volver a entrar
  // mostraria el correo, las fotos y el domicilio de la vez anterior,
  // y la empresa del panel seguiria abierta en el estado de la vez
  // pasada. Quien llego desde el camino B termina aca, en su Inicio
  // personal: la empresa todavia no esta inscrita.
  ref.read(onboardingProvider.notifier).reset();
  ref.read(companyOnboardingProvider.notifier).reset();
  context.go(Routes.home);
}

Widget _newAccountIntroScreen(BuildContext context, GoRouterState state) =>
    NewAccountIntroScreen(
      process: _newAccountProcess,
      onBack: _pop(context),
      onStart: () =>
          unawaited(context.push(_route(state, OnboardingRoutes.idNumber))),
    );

/// Paso 1 de "soy nuevo": la cedula con el OCR de "Recuperar mis datos" y,
/// si el backend lo pidio (`CaptchaGate`), el captcha, que
/// `process/new-person` consume al abrir la inscripcion.
Widget _idNumberScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CedulaScanScreen(
      process: _newAccountProcess,
      onBack: _pop(context),
      requiresCaptcha: ref.watch(captchaGateProvider),
      onContinue: (nationality, idNumber, captchaCode) async {
        final notifier = ref.read(onboardingProvider.notifier)
          ..setValidatedIdNumber(nationality: nationality, idNumber: idNumber);
        final outcome = await notifier.startNewAccount(
          document: IdentityDocument.fromParts(
            nationality: nationality,
            number: idNumber,
          ),
          captchaCode: captchaCode,
        );
        if (!context.mounted) return null;
        switch (outcome) {
          case SessionOpened():
            // La prueba de vida va siempre: es la que ata el rostro a esta
            // inscripcion.
            unawaited(
              context.push(_route(state, OnboardingRoutes.liveness)),
            );
            return null;
          case SessionAlreadyRegistered():
            unawaited(
              context.push(_route(state, OnboardingRoutes.hasAccount)),
            );
            return null;
          case SessionOpeningWrongCaptcha():
            return Onboarding.wrongCaptchaMessage;
          case SessionNotVerified():
            return missingDocumentMessage;
          case SessionOpeningFailed(:final failure):
            return failure.message;
        }
      },
    ),
  );
}

/// La cedula ya tiene RIF y cuenta (409 `already_completed` al abrir): la
/// guia de backend dice "iniciar sesion" (2026-11-11), asi que sale del
/// flujo al login. Antes llevaba a reactivar la cuenta.
Widget _hasAccountScreen(BuildContext context, GoRouterState state) => Consumer(
  builder: (context, ref, _) => StepResultScreen(
    process: _newAccountProcess.completed,
    title: 'Ya tienes una cuenta',
    message: hasAccountMessage,
    actionLabel: 'Iniciar sesión',
    onAction: _leaveNewUserFlow(context, ref),
  ),
);

Widget _createCredentialsScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CreateCredentialsScreen(
      process: _newAccountProcess.at(5),
      // El usuario no puede contener la cedula ni el RIF. El RIF se asigna al
      // cerrar: antes solo se conoce si el registro informo uno sin cuenta.
      documentNumbers: [
        ref.watch(onboardingProvider).idNumber.replaceAll(RegExp(r'\D'), ''),
        rawRif(
          ref.watch(onboardingProvider).assignedRif ??
              ref.watch(onboardingProvider).pendingRif ??
              '',
        ).replaceAll(RegExp(r'\D'), ''),
      ],
      // El usuario que quedo en la cuenta, para la confirmacion.
      createdUsername: ref.watch(onboardingProvider).createdUsername,
      // «Continuar» de la clave guardada, con la sesion abierta: biometria.
      onCreated: () =>
          unawaited(context.push(_route(state, OnboardingRoutes.biometrics))),
      onBack: _pop(context),
      onCheckUsername: ref.read(onboardingProvider.notifier).checkUsername,
      onSubmit: (password, username) =>
          _createAccount(context, ref, state, password, username),
      // Respaldo si el cierre no devolvio la sesion: el login del flujo,
      // con el usuario escrito.
      onGoToLogin: () => context.go(_route(state, OnboardingRoutes.login)),
    ),
  );
}

/// Cierra "Soy nuevo" con la clave: el servidor asigna el RIF, crea la
/// cuenta y devuelve la sesion, con la que la app entra sin pasar por el
/// login (SeniatApp 2).
///
/// Vive en el router porque `onboarding` no puede importar `auth`.
Future<IdentityCheckFeedback?> _createAccount(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  String password,
  String chosenUsername,
) async {
  final notifier = ref.read(onboardingProvider.notifier);
  final outcome = await notifier.completeNewAccount(
    password: password,
    username: chosenUsername,
  );
  switch (outcome) {
    case NewPersonUsernameTaken(:final suggestions):
      return UsernameTakenFeedback(suggestions: suggestions);
    case NewPersonUsernameInvalid():
      return const UsernameInvalidFeedback();
    case NewPersonCompleted(:final rif, :final session, :final username):
      // El usuario que confirmo el servidor, tal como quedo guardado: el
      // login de respaldo lo recibe escrito y la pantalla final lo muestra.
      // Si no lo manda, el elegido en minusculas, que es como lo guarda
      // (`signin` ya no acepta el RIF).
      notifier.setCreatedUsername(username ?? chosenUsername.toLowerCase());
      if (rif != null) {
        // Sin esta marca, el login la mandaria al onboarding del usuario
        // existente.
        await ref.read(appPreferencesProvider).saveOnboardingCompleted(rif);
      }
      // Sin sesion, la salida es el login del flujo: solo este aviso lo
      // ofrece en la pantalla.
      if (session == null) {
        return const AlreadyRegisteredFeedback(_accountWithoutSessionMessage);
      }
      final failure = await ref
          .read(authProvider.notifier)
          .adoptSession(session);
      if (failure != null) {
        return const AlreadyRegisteredFeedback(_accountWithoutSessionMessage);
      }
      // La clave recien creada registra la biometria del paso siguiente sin
      // pedirla otra vez (D1). Solo en memoria.
      ref.read(pendingBiometricPasswordProvider).hold(password);
      // La pantalla confirma la clave y sigue con «Continuar» (`onCreated`).
      return null;
    case NewPersonAddressStale(:final message):
    case NewPersonCompletionUncertain(:final message):
      return BannerFeedback(message);
    case NewPersonCompletionFailed(:final failure):
      return BannerFeedback(failure.message);
  }
}

/// Cuenta creada, pero sin sesion: la persona entra con el boton del login.
const _accountWithoutSessionMessage =
    'Tu cuenta quedó creada. Inicia sesión con tu usuario y la clave que '
    'acabas de crear.';

/// Redirige apenas se monta. Para rutas abiertas fuera de orden.
class _RedirectTo extends StatefulWidget {
  const _RedirectTo({required this.location});

  final String location;

  @override
  State<_RedirectTo> createState() => _RedirectToState();
}

class _RedirectToState extends State<_RedirectTo> {
  @override
  void initState() {
    super.initState();
    // El redirect se difiere: navegar durante el build de una ruta es un error
    // de framework, porque el Navigator todavia esta construyendose.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pushReplacement(widget.location);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Formatea un momento como `17 de agosto de 2026 · 02:22 p. m.`.
///
/// Se escribe a mano en vez de usar `intl`: ese paquete entra solo como
/// dependencia transitiva de `local_auth`, y apoyarse en algo que no esta
/// declarado en `pubspec.yaml` significa que el dia que `local_auth` deje de
/// traerlo, esto deja de compilar sin motivo aparente.
String formatSignatureTimestamp(DateTime moment) {
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  final hour24 = moment.hour;
  final isAfternoon = hour24 >= 12;
  final hour12 = switch (hour24 % 12) {
    0 => 12,
    final h => h,
  };
  final minute = moment.minute.toString().padLeft(2, '0');
  final suffix = isAfternoon ? 'p. m.' : 'a. m.';

  return '${moment.day} de ${months[moment.month - 1]} de ${moment.year} · '
      '${hour12.toString().padLeft(2, '0')}:$minute $suffix';
}
