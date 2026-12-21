import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/company_invitations.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/session/login_username.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';
import 'package:seniat/features/onboarding/data/company_demo_source.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/company_operator_check.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_session.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';
import 'package:seniat/features/onboarding/presentation/company_onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/legal_onboarding_providers.dart';
import 'package:seniat/features/onboarding/presentation/onboarding_notifier.dart';
import 'package:seniat/features/onboarding/presentation/requestable_roles_provider.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_access_request_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_account_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_activated_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_credentials_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_form_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_link_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_not_activated_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_panel_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_rif_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_session_check_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/onboarding_login_screen.dart';
import 'package:seniat/features/recovery/domain/entities/recovered_person.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';

/// Rutas del flujo "Crear o activar mi cuenta digital" para persona juridica.
///
/// Mismo criterio que en persona natural: **una ruta por paso**, las pantallas
/// no navegan y el destino se decide aca. La diferencia es que los dos caminos
/// —empresa con usuario y activacion por RIF— comparten menos: solo convergen
/// al final, en la identificacion de la persona.
///
/// Ese tramo compartido esta parametrizado por `:situation`, y como en persona
/// natural [pathFor] es la unica forma admitida de construir una URL.
abstract final class CompanyRoutes {
  /// Raiz del flujo de persona juridica.
  static const String base = '${Routes.activate}/juridica';

  static const _flow = '$base/:situation';

  /// Camino A: acceso con la credencial empresarial.
  static const login = '$_flow/login';

  /// Panel de la empresa en modo limitado, donde se pide la cedula.
  ///
  /// **Lo usan los dos caminos.** En el A se llega tras el acceso empresarial
  /// y en el B tras encontrar la empresa por su RIF; la pantalla es la misma
  /// porque la pregunta es la misma. En el B muestra solo el RIF: escribirlo
  /// no revela nada.
  static const panel = '$_flow/panel';

  /// Tramo compartido: la persona que escribio su cedula en el panel inicia
  /// sesion con su propio usuario.
  static const operatorLogin = '$_flow/acceso-personal';

  /// Camino B: buscar la empresa por su RIF.
  static const rif = '$_flow/rif';

  /// Tramo compartido: estado de la cuenta de quien no pertenece a la empresa.
  /// El caso va en [accountCheckParam].
  static const accountCheck = '$_flow/su-cuenta';

  /// RIF que queda escrito en [operatorLogin] (personal) o [rif] (empresa).
  static const rifParam = 'rif';

  /// Parametro de [accountCheck]: el nombre de un `CompanyAccountCheck`.
  static const accountCheckParam = 'caso';

  /// Tramo compartido: solicitud de acceso de quien no pertenece a la empresa.
  static const accessRequest = '$_flow/solicitud';

  /// Tramo compartido: su solicitud de acceso esta pendiente.
  static const requestPending = '$_flow/solicitud/pendiente';

  /// Tramo compartido: su solicitud de acceso fue rechazada.
  static const requestRejected = '$_flow/solicitud/rechazada';

  /// La empresa invito a la persona: la acepta o la rechaza (2026-11-18).
  /// Lleva el cargo y el id de la invitacion en la consulta.
  static const invitation = '$_flow/invitacion';

  /// Camino A, tras el login personal: consulta si la persona esta vinculada
  /// a la empresa o tiene una solicitud.
  static const accessStanding = '$_flow/solicitud/estado';

  /// Activacion: vincula a la persona y activa la empresa.
  static const activation = '$_flow/activacion';

  /// Camino B: datos de la empresa nueva.
  static const companyData = '$_flow/empresa/datos';

  /// Activacion: la empresa quedo activa.
  static const activated = '$_flow/activada';

  /// Camino A: la identificacion de la empresa vencio; se pide solo la clave.
  static const companyPassword = '$_flow/acceso-empresa/clave';

  /// Camino B: direccion fiscal de la empresa nueva.
  static const companyAddress = '$_flow/empresa/direccion';

  /// Camino B: actividad economica de la empresa nueva.
  static const companyActivity = '$_flow/empresa/actividad';

  /// Camino B: resumen antes de inscribir.
  static const companySummary = '$_flow/empresa/resumen';

  /// Camino B: la empresa ya esta en el padron; se ofrece el camino A.
  static const alreadyRegistered = '$_flow/empresa/inscrita';

  /// Camino B: espera mientras se inscribe la empresa.
  static const inscription = '$_flow/empresa/inscripcion';

  /// La empresa elegida en «Cambiar de perfil» no esta activada. Fuera de
  /// [base]: exige sesion. Lleva el RIF crudo en [rifParam].
  static const notActivated = '/empresa/sin-activar';

  /// [notActivated] para la empresa con este [rif].
  static String notActivatedPath(String rif) => Uri(
    path: notActivated,
    queryParameters: {rifParam: rawRif(rif)},
  ).toString();

  /// Al reabrir la app dentro de una empresa, comprueba que este activada.
  /// Solo la abre el guard (`OnboardingRequirement.companyActivation`).
  static const sessionCheck = '/empresa/comprobando';

  /// Parametro de las pantallas del formulario cuando se abren desde el
  /// resumen para corregir: al continuar vuelven al resumen.
  static const fromSummaryParam = 'desdeResumen';

  /// Resuelve un patron a una URL concreta.
  ///
  /// Igual que en persona natural, termina con un `assert`: un patron con un
  /// parametro sin resolver igual matchea la ruta y el flujo sigue por el
  /// camino equivocado sin dar ningun error.
  static String pathFor(String pattern, CompanySituation forSituation) {
    final path = pattern.replaceFirst(':situation', forSituation.urlSegment);

    assert(
      !path.contains(':'),
      'La ruta "$path" quedó con un parámetro sin resolver. '
      'Todo patrón de este flujo se resuelve con la situación.',
    );
    return path;
  }

  /// Arma las rutas del flujo.
  static List<RouteBase> build() => [
    GoRoute(path: login, builder: _loginScreen),
    GoRoute(path: panel, builder: _panelScreen),
    GoRoute(path: operatorLogin, builder: _operatorLoginScreen),
    GoRoute(path: rif, builder: _rifScreen),
    GoRoute(path: accountCheck, builder: _accountCheckScreen),
    GoRoute(path: accessRequest, builder: _accessRequestScreen),
    GoRoute(path: requestPending, builder: _requestPendingScreen),
    GoRoute(path: requestRejected, builder: _requestRejectedScreen),
    GoRoute(path: invitation, builder: _invitationScreen),
    GoRoute(path: accessStanding, builder: _accessStandingScreen),
    GoRoute(path: activation, builder: _activationScreen),
    GoRoute(path: activated, builder: _activatedScreen),
    GoRoute(path: companyPassword, builder: _companyPasswordScreen),
    GoRoute(path: companyData, builder: _companyDataScreen),
    GoRoute(path: companyAddress, builder: _companyAddressScreen),
    GoRoute(path: companyActivity, builder: _companyActivityScreen),
    GoRoute(path: companySummary, builder: _companySummaryScreen),
    GoRoute(path: alreadyRegistered, builder: _alreadyRegisteredScreen),
    GoRoute(path: inscription, builder: _inscriptionScreen),
    GoRoute(path: sessionCheck, builder: _sessionCheckScreen),
    GoRoute(
      path: notActivated,
      // Sin RIF no hay empresa que activar.
      redirect: (_, state) =>
          (state.uri.queryParameters[rifParam] ?? '').isEmpty
          ? Routes.home
          : null,
      builder: _notActivatedScreen,
    ),
  ];
}

/// Empresa de la sesion, si el guard la trajo al onboarding obligatorio.
///
/// Razon social y RIF son los de la sesion, que es lo unico que el panel
/// muestra. El resto del expediente va vacio: no hay endpoint que lo
/// devuelva y no se rellena con datos de ejemplo.
CompanyProfile? _pendingSessionCompany(WidgetRef ref) {
  final session = ref.read(sessionControllerProvider);
  if (session.onboarding != OnboardingRequirement.company) return null;

  final identity = ref.read(sessionTaxpayerProvider);
  if (identity == null) return null;

  return sessionCompanyProfile(
    legalName: identity.displayName,
    rif: formatRif(identity.rif),
  );
}

/// Usuario con que se abrio la sesion actual, o `null` si `/me` no
/// respondio o esta en curso (`.value` seria el de la cuenta anterior).
String? _sessionUsername(WidgetRef ref) {
  final auth = ref.read(authProvider);
  if (auth.hasError || auth.isLoading) return null;
  return switch (auth.value) {
    AuthAuthenticated(:final user) => user.username,
    _ => null,
  };
}

/// Situacion del camino actual, leida del parametro de ruta.
CompanySituation _situationOf(GoRouterState state) =>
    CompanySituation.fromUrlSegment(state.pathParameters['situation']);

/// Resuelve un patron conservando el camino actual.
String _route(GoRouterState state, String pattern) =>
    CompanyRoutes.pathFor(pattern, _situationOf(state));

VoidCallback? _pop(BuildContext context) =>
    context.canPop() ? context.pop : null;

/// Arranca el camino de empresa [situation] desde «¿Cómo has usado el
/// SENIAT hasta hoy?»: con el usuario de la empresa (A) o por RIF (B).
///
/// Empezar un camino empieza de cero: lo de un recorrido abandonado (una
/// empresa, su token) no le corresponde a este.
void startCompanyPath(
  BuildContext context,
  WidgetRef ref,
  CompanySituation situation,
) {
  ref.read(companyOnboardingProvider.notifier)
    ..reset()
    ..selectSituation(situation);
  final destination = switch (situation) {
    CompanySituation.existingUser => CompanyRoutes.login,
    CompanySituation.newRif => CompanyRoutes.rif,
  };
  unawaited(context.push(CompanyRoutes.pathFor(destination, situation)));
}

/// Arranca el camino de empresa [situation] desde dentro de la app, con la
/// sesion personal abierta («Activar mi empresa», 2026-11-23).
///
/// Es el mismo recorrido que desde la bienvenida menos el panel y el login
/// personal: la persona ya inicio sesion y ya hizo su onboarding, asi que la
/// que se vincula es la de la sesion, con la cedula de la sesion. Devuelve
/// `false` sin arrancar nada si la sesion no es la de una persona con su
/// cedula conocida (una sesion de empresa, `/me` en curso o fallido): no hay
/// a quien vincular. [rif] es la empresa elegida: en el A solo vale su
/// usuario, y en el B precarga el campo, sin buscar. Con [replace] no deja
/// nada debajo: lo apilado era de otra identidad.
bool startSessionCompanyPath(
  BuildContext context,
  WidgetRef ref,
  CompanySituation situation, {
  String? rif,
  bool replace = false,
}) {
  if (_sessionPerson(ref) == null) return false;
  ref
      .read(companyOnboardingProvider.notifier)
      .startFromPersonalSession(
        situation,
        expectedRif: situation == CompanySituation.existingUser ? rif : null,
      );
  final destination = switch (situation) {
    CompanySituation.existingUser => CompanyRoutes.login,
    CompanySituation.newRif => CompanyRoutes.rif,
  };
  final path = CompanyRoutes.pathFor(destination, situation);
  final location = situation == CompanySituation.newRif && rif != null
      ? Uri(
          path: path,
          queryParameters: {CompanyRoutes.rifParam: rawRif(rif)},
        ).toString()
      : path;
  if (replace) {
    context.go(location);
  } else {
    unawaited(context.push(location));
  }
  return true;
}

/// Consulta `company-activation` para elegir la entrada desde la sesion:
/// registrada sin activar va al A; cualquier otro resultado va al B con el
/// RIF escrito. Una empresa de la sesion esta en el padron y el B la rechaza:
/// va al A aunque no este en la base nueva o no se sepa. Si no se identifica
/// a la persona, avisa sin abrir el flujo.
Future<void> activateCompanyFromSession(
  BuildContext context,
  WidgetRef ref,
  String rif,
) async {
  final registration = await ref
      .read(legalOnboardingRepositoryProvider)
      .companyRegistration(rawRif(rif));
  if (!context.mounted) return;
  final ownCompany = ref
      .read(sessionLinksProvider)
      .companies
      .any((company) => rawRif(company.rif) == rawRif(rif));
  final situation = switch (registration) {
    Success(value: CompanyRegistration.registered) =>
      CompanySituation.existingUser,
    Success(value: CompanyRegistration.notRegistered) ||
    Error() when ownCompany => CompanySituation.existingUser,
    // Los controles del B resuelven una empresa ya activada o una consulta
    // fallida: esta entrada solo decide por donde empezar.
    Success() || Error() => CompanySituation.newRif,
  };
  if (!startSessionCompanyPath(context, ref, situation, rif: rif)) {
    _showUnknownPerson(context);
  }
}

void _showUnknownPerson(BuildContext context) => showAppToast(
  context,
  'No pudimos identificar tu cuenta',
  text: 'Vuelve a tu perfil personal e intenta de nuevo.',
);

/// Abre el A para la empresa [rif] elegida en el cambio de perfil. Desde otra
/// empresa vuelve antes a la cuenta personal: activar usa su cedula.
Future<void> _activateChosen(
  BuildContext context,
  WidgetRef ref,
  String rif,
) async {
  final switched = ref.read(sessionLinksProvider).isSwitched;
  if (switched) {
    final left = await ref.read(profileSwitchProvider.notifier).leaveCompany();
    if (!left || !context.mounted) return;
  }
  if (!startSessionCompanyPath(
    context,
    ref,
    CompanySituation.existingUser,
    rif: rif,
    replace: switched,
  )) {
    _showUnknownPerson(context);
  }
}

/// Comprueba la empresa de una sesion restaurada.
///
/// Activada, levanta el requisito y el guard sigue al Inicio. Sin activar,
/// vuelve a la cuenta personal y muestra «Esta empresa no está activada».
/// Devuelve por que no se pudo, o `null` si ya navego.
Future<String?> _checkSessionCompany(
  BuildContext context,
  WidgetRef ref,
) async {
  final session = ref.read(sessionControllerProvider);
  final switcher = ref.read(profileSwitchProvider.notifier);
  final router = GoRouter.of(context);
  // Se espera a auth y no se lee la identidad: el guard abre esta pantalla
  // justo antes de que se publique.
  final AuthState auth;
  try {
    auth = await ref.read(authProvider.future);
  } on FailureException catch (error) {
    return error.failure.message;
  }
  final rif = switch (auth) {
    AuthAuthenticated(:final user) => rawRif(user.taxpayer?.rif ?? ''),
    _ => '',
  };
  if (rif.isEmpty) return const UnknownFailure().message;

  switch (await switcher.checkActivated(rif)) {
    case Success(value: true):
      session.updateOnboarding(OnboardingRequirement.none);
      return null;
    case Success():
      if (!await switcher.leaveCompany()) {
        return 'No pudimos volver a tu perfil personal. Intenta de nuevo.';
      }
      router.go(CompanyRoutes.notActivatedPath(rif));
      return null;
    case Error(:final failure):
      return failure.message;
  }
}

Widget _sessionCheckScreen(BuildContext context, GoRouterState state) =>
    Consumer(
      builder: (context, ref, _) => CompanySessionCheckScreen(
        run: () => _checkSessionCompany(context, ref),
        onBackToProfile: () => unawaited(
          ref
              .read(profileSwitchProvider.notifier)
              .select(const PersonalProfile()),
        ),
        onLogout: () => unawaited(ref.read(authProvider.notifier).logout()),
      ),
    );

/// «Esta empresa no está activada», en vez de entrar a ella.
///
/// Activa siempre por el A: las empresas del cambio de perfil estan en el
/// padron y el B las rechaza.
Widget _notActivatedScreen(BuildContext context, GoRouterState state) {
  final rif = state.uri.queryParameters[CompanyRoutes.rifParam] ?? '';
  return Consumer(
    builder: (context, ref, _) => CompanyNotActivatedScreen(
      rif: formatRif(rif),
      legalName: ref.read(sessionLinksProvider).nameOf(rawRif(rif)),
      onActivate: () => unawaited(_activateChosen(context, ref, rif)),
      onRecoverPassword: () {
        ref.read(passwordRecoveryFlowProvider.notifier).start(forCompany: true);
        unawaited(context.push<String>(Routes.forgotPassword));
      },
      onBackToProfile: () {
        // Desde otra empresa hay que volver de verdad a la cuenta personal;
        // al terminar, el cambio ya lleva al Inicio.
        if (ref.read(sessionLinksProvider).isSwitched) {
          unawaited(
            ref
                .read(profileSwitchProvider.notifier)
                .select(const PersonalProfile()),
          );
          return;
        }
        context.go(Routes.home);
      },
    ),
  );
}

/// RIF de persona natural: letra, cedula a ocho digitos y verificador.
final _personalRif = RegExp(r'^([VE])(\d{8})\d$');

/// La persona de la sesion personal abierta, o `null` si no se sabe quien
/// es: sin `/me` (en curso o fallido, `.value` seria el de la cuenta
/// anterior), con la sesion de una empresa o sin un RIF personal del que
/// sacar la nacionalidad.
///
/// El numero es el de `documentoIdentidad` y, si no vino, el que lleva el
/// RIF. Va sin ceros a la izquierda, como lo escribe el panel.
AuthorizedPerson? _sessionPerson(WidgetRef ref) {
  final auth = ref.read(authProvider);
  if (auth.hasError || auth.isLoading) return null;
  final user = switch (auth.value) {
    AuthAuthenticated(:final user) => user,
    _ => null,
  };
  final taxpayer = user?.taxpayer;
  if (user == null || taxpayer == null || taxpayer.isLegalEntity) return null;
  final rif = _personalRif.firstMatch(rawRif(taxpayer.rif));
  if (rif == null) return null;
  final digits = user.idNumber?.replaceAll(RegExp('[^0-9]'), '');
  final number = int.tryParse(
    digits == null || digits.isEmpty ? rif.group(2)! : digits,
  );
  if (number == null || number == 0) return null;
  final nationality = rif.group(1)!;
  return AuthorizedPerson(
    id: '$nationality-$number',
    fullName: taxpayer.displayName,
    role: '',
    source: AuthorizedPersonSource.seniat,
    idNumber: '$number',
    nationality: nationality,
  );
}

/// `true` si [nationality] y [number] son los de [person], sin mirar los
/// ceros a la izquierda: la cedula de la sesion y la de SAREN pueden venir
/// escritas distinto.
bool _sameDocument(AuthorizedPerson person, String nationality, String number) {
  final a = int.tryParse(person.idNumber.trim());
  return person.nationality == nationality &&
      a != null &&
      a == int.tryParse(number.trim());
}

/// Sigue con la persona de la sesion donde el recorrido desde la bienvenida
/// pediria la cedula en el panel y despues el login personal.
///
/// Elige a la persona como el panel ([_identifyPerson]), pero con la cedula
/// de la sesion: en el B, la de SAREN si figura en la empresa (si no, no le
/// pertenece y termina solicitando acceso); en el A, la de la identificacion
/// de la empresa si la trae. Despues sigue como tras el login personal, sin
/// onboarding pendiente: con sesion, el guard ya lo habria exigido.
Future<void> _continueAsSessionPerson(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final session = _sessionPerson(ref);
  if (session == null) {
    _leaveCompanyFlow(context, ref);
    return;
  }
  final notifier = ref.read(companyOnboardingProvider.notifier);
  final data = ref.read(companyOnboardingProvider);
  final nationality = session.nationality;
  final number = session.idNumber;

  if (_situationOf(state) == CompanySituation.newRif) {
    final listed = data.sarenCompany?.people
        .where((person) => _sameDocument(person, nationality, number))
        .firstOrNull;
    notifier.selectPerson(listed ?? session);
    if (listed == null) notifier.markUnlisted();
  } else {
    final identification = data.legalIdentification;
    final listed = identification?.people
        .where((person) => _sameDocument(person, nationality, number))
        .firstOrNull;
    final linked = identification?.linked
        ?.where(
          (person) =>
              _sameDocument(person.toAuthorizedPerson(), nationality, number),
        )
        .firstOrNull;
    notifier.selectPerson(listed ?? linked?.toAuthorizedPerson() ?? session);
  }
  await _afterOperatorLogin(context, ref, state, OnboardingRequirement.none);
}

/// Vuelta al principio cuando un paso del flujo no tiene nada debajo (se
/// llego con `go`): con sesion, sale del flujo; sin sesion, a «¿Cómo has
/// usado el SENIAT hasta hoy?», que tiene los dos caminos de empresa.
void _backToStart(BuildContext context, WidgetRef ref) {
  if (ref.read(sessionControllerProvider).status ==
      SessionStatus.authenticated) {
    _leaveCompanyFlow(context, ref);
    return;
  }
  context.go(OnboardingRoutes.profile);
}

/// Acceso de la empresa del camino A: su usuario y su clave del portal.
///
/// No abre sesion (2026-10-29): `identification-company` identifica la
/// empresa y devuelve el token con que despues se vincula a la persona y se
/// activa. Quien opera todavia no dijo quien es; eso viene en el panel.
Widget _loginScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CompanyCredentialsScreen(
      process: companyAccessProcess,
      onBack: _pop(context) ?? () => _backToStart(context, ref),
      onForgotPassword: () {
        ref.read(passwordRecoveryFlowProvider.notifier).start(forCompany: true);
        return context.push<String>(Routes.forgotPassword);
      },
      onSubmit: (username, password) async {
        final result = await ref
            .read(companyOnboardingProvider.notifier)
            .identifyCompany(username: username, password: password);
        switch (result) {
          case Success():
            if (!context.mounted) return null;
            // Desde dentro de la app no hay panel: la persona es la de la
            // sesion.
            if (ref.read(companyOnboardingProvider).fromPersonalSession) {
              await _continueAsSessionPerson(context, ref, state);
              return null;
            }
            unawaited(context.push(_route(state, CompanyRoutes.panel)));
            return null;
          case Error(:final failure):
            return CompanyOnboarding.companyAccessMessage(failure);
        }
      },
    ),
  );
}

Widget _panelScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      // Con la sesion de una empresa abierta, el panel es el del login con
      // su usuario: la empresa es la de la sesion y nunca es una activacion,
      // aunque el flujo conserve lo de un recorrido abandonado. Se arma con
      // los datos de la sesion y se abre recien cuando el usuario se
      // identifica: escribir el provider durante el build no esta permitido.
      final sessionCompany = _pendingSessionCompany(ref);
      final company =
          sessionCompany ?? ref.watch(companyOnboardingProvider).company;
      if (company == null) return const _CompanyFallback();

      final situation = _situationOf(state);
      final isNewRif = situation == CompanySituation.newRif;
      final activating =
          sessionCompany == null &&
          ref.read(companyOnboardingProvider).legalIdentification != null;

      return CompanyPanelScreen(
        process: companyProcessFor(situation, 2, 1),
        showsStepLabel: !isNewRif,
        rif: company.rif,
        // En el B la empresa no se muestra hasta validar a la persona: con
        // solo escribir un RIF nadie ve sus datos (2026-10-29).
        legalName: isNewRif ? null : company.legalName,
        onBack: activating && !isNewRif
            ? _pop(context)
            : _pop(context) ?? leavePendingOnboarding(context, ref),
        onDocument: (nationality, number) => _identifyPerson(
          context,
          ref,
          state,
          nationality: nationality,
          number: number,
          sessionCompany: sessionCompany,
        ),
      );
    },
  );
}

/// A donde lleva la cedula del panel. Ver la tabla del plan de la fase 4.
///
/// Una cedula de prueba decide solo estados simulados y no sale al backend.
/// Cualquier otra sigue el camino real: en el B, una que SAREN no tiene en la
/// empresa no pertenece a ella y termina solicitando acceso.
Future<void> _identifyPerson(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state, {
  required String nationality,
  required String number,
  required CompanyProfile? sessionCompany,
}) async {
  final notifier = ref.read(companyOnboardingProvider.notifier);
  final situation = _situationOf(state);
  if (sessionCompany != null) {
    // Se descarta lo que hubiera de otro recorrido: el login de la persona
    // tiene que validar contra esta empresa.
    notifier
      ..reset()
      ..openSessionCompany(
        company: sessionCompany,
        username: _sessionUsername(ref),
      );
  }
  notifier.selectSituation(situation);

  final typed = AuthorizedPerson(
    id: '$nationality-$number',
    fullName: '',
    role: '',
    source: AuthorizedPersonSource.saren,
    idNumber: number,
    nationality: nationality,
  );

  void open(String pattern) => unawaited(context.push(_route(state, pattern)));
  void openCheck(CompanyAccountCheck check) => unawaited(
    context.push(
      Uri(
        path: _route(state, CompanyRoutes.accountCheck),
        queryParameters: {CompanyRoutes.accountCheckParam: check.name},
      ).toString(),
    ),
  );

  final standing = ref
      .read(companyAccessRepositoryProvider)
      .standingFor(number);
  if (standing != null) {
    notifier.selectTestPerson(typed, standing);
    switch (standing) {
      // Quien ya hizo su onboarding inicia sesion antes de ver el estado de
      // su solicitud (reunion del 05/11).
      case CompanyAccessStanding.linked:
      case CompanyAccessStanding.requestPending:
      case CompanyAccessStanding.requestRejected:
      // Ninguna cedula de prueba la tiene; si la tuviera, la ve tras el login.
      case CompanyAccessStanding.invitationPending:
        open(CompanyRoutes.operatorLogin);
      case CompanyAccessStanding.unlinked:
        openCheck(CompanyAccountCheck.signIn);
      // Sin la cuenta personal lista, «Recuperar mis datos» en modo empresa
      // sin pantallas intermedias (reunion del 05/11).
      case CompanyAccessStanding.linkedWithoutPassword:
      case CompanyAccessStanding.unlinkedPending:
        final demo = ref
            .read(companyAccessRepositoryProvider)
            .testPersonFor(number);
        final rif = _testPersonRif(nationality, number);
        await _activatePersonalAccount(
          context,
          ref,
          state,
          nationality: nationality,
          number: number,
          holderName: demo?.fullName ?? '',
          rif: rif,
          simulated: RecoveredPerson(
            fullName: demo?.fullName ?? '',
            rif: rif,
            email: demo?.email ?? '',
            phone: demo?.phone ?? '',
          ),
        );
    }
    return;
  }

  final data = ref.read(companyOnboardingProvider);
  if (situation == CompanySituation.newRif) {
    final listed = data.sarenCompany?.people
        .where((person) => person.matches(nationality, number))
        .firstOrNull;
    notifier.selectPerson(listed ?? typed);
    await notifier.checkPersonRegistration();
    if (!context.mounted) return;
    if (listed == null) {
      notifier.markUnlisted();
      final registered = ref.read(companyOnboardingProvider).personRegistered;
      openCheck(
        registered == false
            ? CompanyAccountCheck.unknown
            : CompanyAccountCheck.signIn,
      );
      return;
    }
    open(CompanyRoutes.operatorLogin);
    return;
  }

  // En la activacion del A, la identificacion solo elige la pantalla
  // intermedia: quien no esta vinculado ve antes «Inicia sesion con tu
  // cuenta personal». No da acceso: el vinculo lo responde el backend
  // despues del login (`accessStanding`). Sin activacion es el login con el
  // usuario de la empresa, y quien valida es el login de la persona.
  //
  // Vinculado es tener la relacion aprobada en la base nueva (`vinculadas`
  // con `authorized`, backend `aea250aa`). Si la identificacion no la trae
  // (`null`: base nueva caida o ambiente viejo), se decide como antes, con
  // las personas de SAREN.
  final identification = data.legalIdentification;
  final listed = identification?.people
      .where((person) => person.matches(nationality, number))
      .firstOrNull;
  final linkedPeople = identification?.linked;
  final linked = linkedPeople
      ?.where((person) => person.matches(nationality, number))
      .firstOrNull;
  final isLinked = linkedPeople != null
      ? linked?.authorized ?? false
      : listed != null;
  notifier.selectPerson(
    identification != null
        ? listed ?? linked?.toAuthorizedPerson() ?? typed
        : AppConfig.useFakeAuth
        ? CompanyDemoSource.authorizedPeople
                  .where((person) => person.matches(nationality, number))
                  .firstOrNull ??
              CompanyDemoSource.operatorForLiveness(
                nationality: nationality,
                idNumber: number,
                source: AuthorizedPersonSource.seniat,
              )
        : typed,
  );
  // Si ya paso por SAIME no vuelve a la camara: lo usa el paso 1 de su
  // onboarding. Y, con la empresa identificada, por donde sigue la persona
  // sin iniciar sesion (`person-status`). Ningun fallo frena el panel.
  final (_, nextStep) = await (
    notifier.checkPersonRegistration(),
    notifier.personNextStep(),
  ).wait;
  if (!context.mounted) return;
  switch (nextStep) {
    case CompanyPersonNextStep.newPerson:
      openCheck(CompanyAccountCheck.unknown);
      return;
    case CompanyPersonNextStep.openProcess:
      await _activatePendingAccount(context, ref, state);
      return;
    case CompanyPersonNextStep.signIn || null:
      break;
  }
  if (identification != null && !isLinked) {
    openCheck(CompanyAccountCheck.signIn);
    return;
  }
  open(CompanyRoutes.operatorLogin);
}

/// Quien tiene su cuenta personal por activar (`OPEN_PROCESS`) la activa
/// enseguida, sin pantallas intermedias (casos 2222 y 4444 del diseno,
/// reunion del 05/11): la reactivacion de «Ya tenía usuario», abierta con el
/// token de la empresa y sin captcha. Al terminar vuelve al login de la
/// persona con su RIF, y de ahi a la consulta de su vinculo.
Future<void> _activatePendingAccount(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final company = ref.read(companyOnboardingProvider.notifier)
    ..markReturnsToCompany(value: true);
  ref
      .read(accountRecoveryFlowProvider.notifier)
      .start(
        reactivating: true,
        companySessionToken: ref
            .read(companyOnboardingProvider)
            .legalIdentification
            ?.token,
      );
  final rif = await context.push<String>(Routes.forgotInfo);
  company.markReturnsToCompany(value: false);
  if (rif == null || !context.mounted) return;
  unawaited(
    context.push(
      Uri(
        path: _route(state, CompanyRoutes.operatorLogin),
        queryParameters: {CompanyRoutes.rifParam: rif},
      ).toString(),
    ),
  );
}

/// Estado de la cuenta de quien no pertenece a la empresa.
Widget _accountCheckScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final company = ref.read(companyOnboardingProvider).company;
      final check =
          CompanyAccountCheck.values.asNameMap()[state
              .uri
              .queryParameters[CompanyRoutes.accountCheckParam]];
      if (company == null || check == null) return const _CompanyFallback();

      final situation = _situationOf(state);
      final isNewRif = situation == CompanySituation.newRif;
      void backToPanel() => context.canPop()
          ? context.pop()
          : context.go(_route(state, CompanyRoutes.panel));

      return CompanyAccountCheckScreen(
        process: companyProcessFor(situation, 3, 1),
        showsStepLabel: !isNewRif,
        check: check,
        rif: company.rif,
        legalName: isNewRif ? null : company.legalName,
        onBack: backToPanel,
        onContinue: check == CompanyAccountCheck.unknown
            ? backToPanel
            : () => unawaited(
                context.push(_route(state, CompanyRoutes.operatorLogin)),
              ),
      );
    },
  );
}

/// Rol de quien ya tenia una solicitud pendiente: el backend no da el dato.
const _defaultRequestRole = 'Autorizado';

/// Parametro de [CompanyRoutes.requestPending]: el rol solicitado.
const _requestRoleParam = 'rol';

/// Razon social de la empresa, o `null` en el camino B, donde no se muestra
/// hasta validar a la persona.
String? _legalNameOf(CompanyOnboardingData data) =>
    data.situation == CompanySituation.newRif ? null : data.company?.legalName;

/// Cedula del panel, o `''` si no hay.
String _personDocument(CompanyOnboardingData data) {
  final person = data.person;
  return person == null ? '' : '${person.nationality}-${person.idNumber}';
}

/// Sale del flujo de empresa: limpia los dos flujos y va al Inicio, o al login
/// si la persona todavia no entro con su cuenta.
void _leaveCompanyFlow(BuildContext context, WidgetRef ref) {
  // Con la sesion de una empresa pendiente, el guard devolveria al panel.
  final session = ref.read(sessionControllerProvider);
  if (session.onboarding == OnboardingRequirement.company) {
    leavePendingOnboarding(context, ref)?.call();
    return;
  }
  final signedIn =
      ref.read(sessionControllerProvider).status == SessionStatus.authenticated;
  ref.read(onboardingProvider.notifier).reset();
  ref.read(companyOnboardingProvider.notifier).reset();
  context.go(signedIn ? Routes.home : Routes.login);
}

/// A donde va quien no pertenece a la empresa, en vez de abrir la solicitud
/// de acceso directo.
///
/// Que la cedula no figure en SAREN (`markUnlisted`) no dice nada de lo que
/// el backend ya sabe: la persona puede tener una solicitud pendiente o
/// rechazada, o la relacion aprobada. Por eso la cedula real pasa por
/// [CompanyRoutes.accessStanding], que consulta `relationships/me` y
/// `relationship-requests/me` y reparte; antes iba directo a solicitar y
/// dejaba pedir otra vez con una pendiente (2026-11-12). Una cedula de
/// prueba trae su estado simulado y no sale al backend.
String requestAccessPath(CompanyOnboardingData data) => CompanyRoutes.pathFor(
  data.isTestPerson
      ? CompanyRoutes.accessRequest
      : CompanyRoutes.accessStanding,
  data.situation ?? CompanySituation.existingUser,
);

/// Solicitud de acceso de quien no pertenece a la empresa.
Widget _accessRequestScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      // `read`: salir limpia el flujo, y observandolo se montaria el respaldo.
      final data = ref.read(companyOnboardingProvider);
      final company = data.company;
      if (company == null) return const _CompanyFallback();
      final document = _personDocument(data);
      return CompanyAccessRequestScreen(
        process: companyAccessProcess.at(4),
        rif: company.rif,
        legalName: _legalNameOf(data),
        document: document,
        onBack: _pop(context) ?? () => _leaveCompanyFlow(context, ref),
        roles: ref.watch(requestableRolesProvider),
        onRetryRoles: () => ref.invalidate(requestableRolesProvider),
        onSubmit: (role) async {
          final result = await ref
              .read(companyAccessRepositoryProvider)
              .requestAccess(companyRif: company.rif, role: role);
          switch (result) {
            case Success(:final value):
              switch (value) {
                case AccessRequestSent(:final role):
                  ref
                      .read(pendingCompanyRequestsProvider.notifier)
                      .record(
                        PendingCompanyRequest(
                          rif: company.rif,
                          legalName: _legalNameOf(data),
                          document: document,
                          role: role,
                        ),
                      );
                  if (context.mounted) {
                    context.go(
                      Uri(
                        path: _route(state, CompanyRoutes.requestPending),
                        queryParameters: {_requestRoleParam: role},
                      ).toString(),
                    );
                  }
                case AccessRequestAlreadyPending() ||
                    AccessRequestAlreadyAuthorized():
                  // Ya existia: se vuelve a resolver el estado real.
                  if (context.mounted) {
                    context.go(_route(state, CompanyRoutes.accessStanding));
                  }
              }
              return null;
            case Error(:final failure):
              return failure.message;
          }
        },
      );
    },
  );
}

/// Solicitud esperando respuesta: recien enviada o de una visita anterior.
Widget _requestPendingScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.read(companyOnboardingProvider);
      final company = data.company;
      if (company == null) return const _CompanyFallback();
      return CompanyRequestPendingScreen(
        process: companyRequestPendingProcess,
        rif: company.rif,
        legalName: _legalNameOf(data),
        document: _personDocument(data),
        role:
            state.uri.queryParameters[_requestRoleParam] ?? _defaultRequestRole,
        alreadySent:
            data.accessStanding == CompanyAccessStanding.requestPending,
        onGoHome: () => _leaveCompanyFlow(context, ref),
      );
    },
  );
}

/// Parametro de [CompanyRoutes.invitation]: el id de la invitacion.
const _invitationIdParam = 'id';

/// Invitacion de la empresa por responder.
///
/// Aceptada, o ya respondida, se vuelve a consultar el estado: aceptada es
/// `linked` y sigue como una solicitud aprobada (activacion o entrada a la
/// empresa); cancelada por la empresa, lo que haya. Rechazada, sale al
/// Inicio. **No renueva la sesion**: el flujo sigue con un `signin-switch`,
/// y una renovacion en paralelo podria pisar el token de la empresa.
Widget _invitationScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.read(companyOnboardingProvider);
      final company = data.company;
      final id = int.tryParse(
        state.uri.queryParameters[_invitationIdParam] ?? '',
      );
      if (company == null) return const _CompanyFallback();
      Future<String?> answer({required bool accept}) async {
        // Sin id no se puede responder: se vuelve a consultar, que lo trae.
        if (id == null) {
          context.go(_route(state, CompanyRoutes.accessStanding));
          return null;
        }
        final result = await ref
            .read(companyAccessRepositoryProvider)
            .answerInvitation(id, accept: accept);
        switch (result) {
          case Error(:final failure):
            return failure.message;
          case Success(:final value):
            // La lista de Mis empresas ya no la debe mostrar pendiente.
            unawaited(ref.read(companyInvitationsProvider.notifier).refresh());
            if (!context.mounted) return null;
            if (accept || value == InvitationAnswer.noLongerPending) {
              context.go(_route(state, CompanyRoutes.accessStanding));
            } else {
              showAppToast(
                context,
                'Invitación rechazada',
                text: 'No se habilitó acceso a la empresa.',
              );
              _leaveCompanyFlow(context, ref);
            }
            return null;
        }
      }

      return CompanyInvitationScreen(
        rif: company.rif,
        legalName: _legalNameOf(data),
        document: _personDocument(data),
        role:
            state.uri.queryParameters[_requestRoleParam] ?? _defaultRequestRole,
        onAccept: () => answer(accept: true),
        onReject: () => answer(accept: false),
        onGoHome: () => _leaveCompanyFlow(context, ref),
      );
    },
  );
}

/// Solicitud rechazada.
Widget _requestRejectedScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.read(companyOnboardingProvider);
      final company = data.company;
      if (company == null) return const _CompanyFallback();
      return CompanyRequestRejectedScreen(
        rif: company.rif,
        legalName: _legalNameOf(data),
        document: _personDocument(data),
        onGoHome: () => _leaveCompanyFlow(context, ref),
      );
    },
  );
}

/// Textos del login de quien opera la empresa (`login-pn-pj`).
/// Sin `stepLabel`: el encabezado dice el paso del proceso, como el diseno
/// («Paso 3 de 4», PRO-12).
const _operatorLoginTexts = OnboardingCompanyLoginTexts(
  title: 'Usa tu cuenta de persona natural',
  subtitle: 'Ingresa tu usuario personal y tu clave, no los de la empresa.',
  button: 'Iniciar sesión',
  userLabel: 'Usuario personal',
);

/// Los mismos textos en el camino B: la barra en 1, sin «Paso 1 de 5».
const _operatorLoginTextsB = OnboardingCompanyLoginTexts(
  title: 'Usa tu cuenta de persona natural',
  subtitle: 'Ingresa tu usuario personal y tu clave, no los de la empresa.',
  button: 'Iniciar sesión',
  userLabel: 'Usuario personal',
  showsStepLabel: false,
);

/// Login de la persona que opera la empresa, despues de escribir su cedula en
/// el panel. Lo usan los dos caminos.
///
/// Es el login de persona natural —su usuario, su clave, su captcha—. En el
/// camino A se abre **encima** de la sesion de la empresa: si el filtro
/// rechaza la cuenta, la sesion de la empresa queda como estaba, y si la
/// acepta, la reemplaza la de la persona. En el B no hay sesion previa.
///
/// Con una cedula de prueba la cuenta real no tiene por que ser esa cedula:
/// el filtro solo rechaza la cuenta de una empresa.
Widget _operatorLoginScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      // `read` y no `watch`: el panel dejo la empresa y la persona antes de
      // abrir esta ruta, y al entrar a la empresa los dos flujos se limpian.
      // Observandolos, esa limpieza montaria el respaldo, que navega por su
      // cuenta, en el mismo instante en que se va al Inicio.
      final data = ref.read(companyOnboardingProvider);
      final company = data.company;
      final person = data.person;
      if (company == null || person == null) {
        return const _CompanyFallback();
      }
      final companyRif = rawRif(company.rif);
      final situation = _situationOf(state);
      final companyIsRegistered = situation == CompanySituation.existingUser;
      // Activacion por `onboarding/legal`: la asociacion no existe todavia,
      // la crea `join-person` despues de su onboarding.
      final activating = data.legalIdentification != null;
      final document = _personDocument(data);

      // Al volver de «Recuperar mis datos» llega con su RIF, que ya no es el
      // usuario: no se escribe (`LoginUsername`). La clave del widget lo
      // vuelve a armar si la pagina seguia en la pila.
      final rif = state.uri.queryParameters[CompanyRoutes.rifParam];

      return OnboardingFlowLogin(
        key: ValueKey(rif),
        initialUsername: LoginUsername.prefillable(rif),
        process: companyProcessFor(situation, 3, 1),
        companyTexts: companyIsRegistered
            ? _operatorLoginTexts
            : _operatorLoginTextsB,
        companySessionToken: data.legalIdentification?.token,
        onBack:
            _pop(context) ??
            () => context.go(_route(state, CompanyRoutes.panel)),
        gate: (user, _) {
          final isLegalEntity = user.taxpayer?.isLegalEntity ?? false;
          final check = data.isTestPerson
              ? null
              : CompanyOperatorCheck.evaluate(
                  idNumber: person.idNumber,
                  accountIdNumber: user.idNumber,
                  accountRif: user.taxpayer?.rif,
                  accountIsLegalEntity: isLegalEntity,
                  associatedCompanyRifs: [
                    for (final linked in user.links.companies) linked.rif,
                  ],
                  companyRif: companyRif,
                  // Con la sesion de la empresa tampoco: el vinculo se
                  // consulta despues del login, como en el camino A.
                  requireAssociation:
                      companyIsRegistered &&
                      !activating &&
                      !data.fromCompanySession,
                );
          final message = data.isTestPerson
              ? isLegalEntity
                    ? CompanyOnboarding.operatorRejectionMessage(
                        CompanyOperatorCheck.legalEntityAccount,
                        companyName: company.legalName,
                        document: document,
                      )
                    : null
              : CompanyOnboarding.operatorRejectionMessage(
                  check!,
                  companyName: company.legalName,
                  document: document,
                );
          if (message == null) return null;
          // Otra persona: el error es del usuario escrito y va bajo su campo.
          return ValidationFailure(
            message: message,
            fieldErrors: check == CompanyOperatorCheck.otherPerson
                ? {
                    OnboardingLoginScreen.usernameField: [message],
                  }
                : const {},
          );
        },
        onAuthenticated: (onboarding) => unawaited(
          _afterOperatorLogin(context, ref, state, onboarding),
        ),
        // Quien todavia no tiene cuenta personal la activa desde aca; al
        // terminar vuelve a la empresa (`retomar` de SeniatApp 2).
        onActivateAccount: () async {
          final company = ref.read(companyOnboardingProvider.notifier)
            ..markReturnsToCompany(value: true);
          final rif = await context.push<String>(OnboardingRoutes.situation);
          company.markReturnsToCompany(value: false);
          return rif;
        },
      );
    },
  );
}

/// A donde sigue la persona tras su login: la tabla del plan de la fase 4.
///
/// Con estado simulado nunca se vincula ni se activa nada: la persona entra a
/// la empresa si ya esta vinculada, o solicita acceso. Con onboarding
/// pendiente lo hace primero, y la cedula de prueba no viaja a el.
///
/// Sin estado es el camino real. Activar una empresa (A tras su usuario y
/// clave, B siempre): la persona hace su onboarding si le falta y despues
/// sigue con la empresa. Sin activacion, es el login con el usuario de la
/// empresa: entra a operarla.
Future<void> _afterOperatorLogin(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  OnboardingRequirement onboarding,
) async {
  final data = ref.read(companyOnboardingProvider);
  final companyRif = rawRif(data.company?.rif ?? '');
  final standing = data.accessStanding;
  final situation = _situationOf(state);

  if (standing == null &&
      (data.legalIdentification != null ||
          data.fromCompanySession ||
          situation == CompanySituation.newRif)) {
    await _continueActivation(context, ref, state, onboarding);
    return;
  }

  // El estado de una solicitud se ve despues de iniciar sesion, y lo deja en
  // el aviso de su Inicio.
  final document = _personDocument(data);
  switch (standing) {
    case CompanyAccessStanding.requestPending:
      ref
          .read(pendingCompanyRequestsProvider.notifier)
          .record(
            PendingCompanyRequest(
              rif: data.company?.rif ?? '',
              legalName: _legalNameOf(data),
              document: document,
              role: _defaultRequestRole,
            ),
          );
      context.go(_route(state, CompanyRoutes.requestPending));
      return;
    case CompanyAccessStanding.requestRejected:
      // El aviso es uno solo y puede ser de otra empresa.
      ref
          .read(pendingCompanyRequestsProvider.notifier)
          .clearFor(data.company?.rif ?? '');
      context.go(_route(state, CompanyRoutes.requestRejected));
      return;
    case _:
      break;
  }

  final entersCompany = !data.opensRequest;
  if (onboarding == OnboardingRequirement.none || data.personalAccountReady) {
    if (entersCompany) {
      await enterCompanyHome(context, ref, companyRif);
    } else {
      context.go(requestAccessPath(data));
    }
    return;
  }

  // `company` no llega: el filtro rechaza la cuenta de una empresa. Y
  // `unknown` tampoco, porque el login solo abre sesion despues de que `/me`
  // respondio. Su onboarding es el de cualquier persona con la sesion
  // abierta: el recorrido de la reactivacion, contra el proceso real. Lo que
  // queda de la empresa lo retoma su final (`finishPendingOnboarding`).
  ref
      .read(onboardingProvider.notifier)
      .startAsCompanyOperator(
        companyRif: entersCompany ? companyRif : null,
      );
  // `go`: con la sesion de la persona, volver al panel o a este login —que
  // son de la empresa— no tiene sentido. La flecha de la intro es la salida
  // del onboarding pendiente.
  context.go(AccountRecoveryRoutes.pendingLookup);
}

/// RIF personal de una cedula de prueba, como lo arma el prototipo
/// (`rifDeCedula`): `V-22222222` es `V222222222`.
String _testPersonRif(String nationality, String number) {
  final digits = number.padLeft(8, '0');
  return '$nationality$digits${digits[digits.length - 1]}';
}

/// «Recuperar mis datos» en modo empresa (casos 2222 y 4444 de SeniatApp 2):
/// la persona activa su cuenta personal con la cedula del panel y al
/// terminar sigue con la empresa.
///
/// Con sesion, sigue directo como tras su login. Sin sesion —una cedula de
/// prueba, que entra sin login—, vuelve al login personal con su RIF
/// escrito: el recorrido simulado no abre sesion, y esa la da el login real.
Future<void> _activatePersonalAccount(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state, {
  required String nationality,
  required String number,
  required String holderName,
  required String rif,
  RecoveredPerson? simulated,
}) async {
  final data = ref.read(companyOnboardingProvider);
  ref
      .read(accountRecoveryFlowProvider.notifier)
      .startForCompany(
        letter: nationality,
        number: number,
        company: RecoveryForCompany(
          holderName: holderName,
          rif: rif,
          linked: !data.opensRequest,
          simulatedPerson: simulated,
        ),
      );
  final result = await context.push<String>(Routes.forgotInfo);
  if (result == null || !context.mounted) return;
  ref.read(companyOnboardingProvider.notifier).markPersonalAccountReady();

  final session = ref.read(sessionControllerProvider);
  if (session.status == SessionStatus.authenticated) {
    await _afterOperatorLogin(
      context,
      ref,
      state,
      OnboardingRequirement.none,
    );
    return;
  }
  unawaited(
    context.push(
      Uri(
        path: _route(state, CompanyRoutes.operatorLogin),
        queryParameters: {CompanyRoutes.rifParam: result},
      ).toString(),
    ),
  );
}

/// Sigue con la empresa despues de que la persona activo o recupero su
/// cuenta personal (`seguirConLaEmpresa` de SeniatApp 2), ya con su sesion.
///
/// Con una cedula real en la activacion del A, pregunta antes al backend por
/// su vinculo (`accessStanding`). Con una de prueba, entra a la empresa si
/// esta vinculada, o solicita acceso.
Future<void> continueWithCompany(BuildContext context, WidgetRef ref) async {
  final data = ref.read(companyOnboardingProvider);
  if (!data.isTestPerson &&
      (data.legalIdentification != null || data.fromCompanySession)) {
    context.go(
      CompanyRoutes.pathFor(
        CompanyRoutes.accessStanding,
        data.situation ?? CompanySituation.existingUser,
      ),
    );
    return;
  }
  final linked = switch (data.accessStanding) {
    CompanyAccessStanding.linked ||
    CompanyAccessStanding.linkedWithoutPassword => true,
    _ => false,
  };
  if (linked) {
    await enterCompanyHome(context, ref, rawRif(data.company?.rif ?? ''));
    return;
  }
  context.go(requestAccessPath(data));
}

/// Sigue una activacion de empresa despues del login de la persona.
///
/// En el B pregunta antes si la empresa ya esta en el padron: inscribirla
/// responderia «la empresa existe» recien al final, despues del onboarding
/// de la persona y del formulario. Con su onboarding hecho, la persona sigue
/// con la empresa (en el A, la consulta de su vinculo; en el B, sus datos);
/// pendiente, lo hace primero y la pantalla de exito la trae de vuelta.
Future<void> _continueActivation(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
  OnboardingRequirement onboarding,
) async {
  final situation = _situationOf(state);
  if (situation == CompanySituation.newRif) {
    // Ya se sabe quien es la persona: ahora, si la empresa ya esta en la
    // base nueva (`company-activation`). Sin respuesta se sigue, y el
    // rechazo de la inscripcion hace de respaldo.
    final registration = await ref
        .read(companyOnboardingProvider.notifier)
        .companyRegistration();
    if (!context.mounted) return;
    switch (registration) {
      case CompanyRegistration.activated:
        context.go(_route(state, CompanyRoutes.alreadyRegistered));
        return;
      case CompanyRegistration.registered:
        context.go(_alreadyRegisteredNotActivatedPath(state));
        return;
      case CompanyRegistration.notRegistered || null:
        break;
    }
  }

  if (onboarding == OnboardingRequirement.none ||
      ref.read(companyOnboardingProvider).personalAccountReady) {
    context.go(
      _route(
        state,
        situation == CompanySituation.existingUser
            ? CompanyRoutes.accessStanding
            : CompanyRoutes.companyData,
      ),
    );
    return;
  }
  // Su onboarding primero, por el recorrido de la reactivacion; su final
  // vuelve a esta activacion.
  ref
      .read(onboardingProvider.notifier)
      .startAsCompanyOperator(
        companyRif: null,
        companyActivation: situation,
      );
  context.go(AccountRecoveryRoutes.pendingLookup);
}

Widget _rifScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CompanyRifScreen(
      process: companyActivationProcess,
      initialRif: state.uri.queryParameters[CompanyRoutes.rifParam],
      // «Volver» de «Esta cuenta ya está activa» llega con `go` y deja el
      // RIF solo en la pila: sin este respaldo no habia flecha ni salida.
      onBack: _pop(context) ?? () => _backToStart(context, ref),
      onFound: (found) async {
        final notifier = ref.read(companyOnboardingProvider.notifier)
          ..loadCompanyFromSaren(found);
        // Una empresa ya activada se dice al buscar el RIF, antes de
        // identificar a nadie (PRO-02). Sin respuesta se sigue: el control
        // despues del login hace de respaldo.
        final registration = await notifier.companyRegistration();
        if (!context.mounted) return;
        if (registration == CompanyRegistration.activated) {
          unawaited(context.push(_alreadyActivatedOnSearchPath(state)));
          return;
        }
        // Desde dentro de la app la persona ya se valido: sin panel.
        if (ref.read(companyOnboardingProvider).fromPersonalSession) {
          await _continueAsSessionPerson(context, ref, state);
          return;
        }
        // Sin pantalla intermedia que confirme la empresa: sus datos no se
        // muestran hasta que la persona inicio sesion.
        unawaited(context.push(_route(state, CompanyRoutes.panel)));
      },
    ),
  );
}

/// Consulta el vinculo de la persona con la empresa del A, tras su login, y
/// sigue segun la respuesta. Solo con la relacion aprobada se vincula y se
/// activa; un fallo se queda en la pantalla con «Reintentar».
Widget _accessStandingScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CompanyAccessStandingScreen(
      onExit: () => _leaveCompanyFlow(context, ref),
      run: () {
        // La cuenta que tiene la sesion, como en `_activateSessionAccount`.
        // Con `/me` fallido o en curso, `.value` puede ser el de la cuenta
        // anterior: entonces no se sabe quien es, y no se consulta.
        final auth = ref.read(authProvider);
        final user = auth.hasError || auth.isLoading
            ? null
            : switch (auth.value) {
                AuthAuthenticated(:final user) => user,
                _ => null,
              };
        return ref
            .read(companyOnboardingProvider.notifier)
            .resolveAccessStanding(
              accountIdNumber: user?.idNumber,
              accountRif: user?.taxpayer?.rif,
              accountIsLegalEntity: user?.taxpayer?.isLegalEntity ?? false,
            );
      },
      onResolved: (resolved) {
        final data = ref.read(companyOnboardingProvider);
        switch (resolved.standing) {
          case CompanyAccessStanding.linked:
            // Fuera de la activacion del A (el B, o el login con el usuario
            // de la empresa) no hay token que vincular.
            if (data.legalIdentification == null) {
              unawaited(_enterOrActivate(context, ref, state));
              return;
            }
            // Pendiente de backend: tras la aprobacion quiza `join-person` ya
            // no haga falta en el A. Ver el punto 11 del flujo 7 en
            // docs/backend-pendientes.md.
            context.go(_route(state, CompanyRoutes.activation));
          case CompanyAccessStanding.requestPending:
            final role = resolved.role ?? _defaultRequestRole;
            ref
                .read(pendingCompanyRequestsProvider.notifier)
                .record(
                  PendingCompanyRequest(
                    rif: data.company?.rif ?? '',
                    legalName: _legalNameOf(data),
                    document: _personDocument(data),
                    role: role,
                  ),
                );
            context.go(
              Uri(
                path: _route(state, CompanyRoutes.requestPending),
                queryParameters: {_requestRoleParam: role},
              ).toString(),
            );
          case CompanyAccessStanding.requestRejected:
            // El aviso es uno solo y puede ser de otra empresa.
            ref
                .read(pendingCompanyRequestsProvider.notifier)
                .clearFor(data.company?.rif ?? '');
            context.go(_route(state, CompanyRoutes.requestRejected));
          case CompanyAccessStanding.invitationPending:
            context.go(
              Uri(
                path: _route(state, CompanyRoutes.invitation),
                queryParameters: {
                  _requestRoleParam: resolved.role ?? _defaultRequestRole,
                  _invitationIdParam: '${resolved.requestId ?? ''}',
                },
              ).toString(),
            );
          case CompanyAccessStanding.unlinked:
          case CompanyAccessStanding.linkedWithoutPassword:
          case CompanyAccessStanding.unlinkedPending:
            // Los dos ultimos solo los dan las cedulas de prueba; por las
            // dudas, sin vinculo aprobado se solicita.
            context.go(_route(state, CompanyRoutes.accessRequest));
        }
      },
    ),
  );
}

/// La persona vinculada, fuera de una activacion, entra a la empresa.
///
/// Con la sesion de la empresa (login con su usuario), antes pregunta si
/// esta activada: si no, se activa como en el A, con el token que da su
/// clave. Sin respuesta de `company-activation` intenta entrar. Mientras
/// tanto sigue a la vista «Consultando tu acceso».
Future<void> _enterOrActivate(
  BuildContext context,
  WidgetRef ref,
  GoRouterState state,
) async {
  final data = ref.read(companyOnboardingProvider);
  final companyRif = rawRif(data.company?.rif ?? '');
  if (data.fromCompanySession) {
    final registration = await ref
        .read(companyOnboardingProvider.notifier)
        .companyRegistration();
    if (!context.mounted) return;
    if (registration == CompanyRegistration.registered ||
        registration == CompanyRegistration.notRegistered) {
      context.go(
        Uri(
          path: _route(state, CompanyRoutes.companyPassword),
          queryParameters: const {_toActivateParam: 'true'},
        ).toString(),
      );
      return;
    }
  }
  await enterCompanyHome(context, ref, companyRif);
}

/// Vincula a la persona, activa la empresa y, si quedo activa, relee `/me`
/// antes de seguir (fase 3, 2026-11-23).
///
/// Sin releerlo, la recien activada no aparece en Mis empresas ni en
/// «Cambiar de perfil» hasta la proxima lectura, y si el `signin-switch` de
/// «Ir a la empresa» falla la persona no tiene por donde volver a entrar.
/// Se espera aca, mientras la pantalla sigue en «Activando», y no junto al
/// cambio: con la sesion ya en la empresa, `reloadUser` descarta la lectura
/// de la persona. Un fallo no corta nada: la empresa ya esta activa y llega
/// con la proxima lectura.
Future<ActivationOutcome> _activateAndRenew(
  BuildContext context,
  WidgetRef ref,
) async {
  final outcome = await ref
      .read(companyOnboardingProvider.notifier)
      .linkAndActivate();
  if (outcome is ActivationDone && context.mounted) {
    await ref.read(sessionLinksReloadProvider)();
  }
  return outcome;
}

/// Vincula a la persona y activa la empresa; el resultado decide a donde ir.
Widget _activationScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CompanyActivationScreen(
      onExit: () => _leaveCompanyFlow(context, ref),
      run: () => _activateAndRenew(context, ref),
      onOutcome: (outcome) {
        final situation = _situationOf(state);
        switch (outcome) {
          case ActivationDone():
            context.go(_route(state, CompanyRoutes.activated));
          case ActivationNeedsContacts(:final session):
            // Los contactos que le falten se confirman con las pantallas del
            // onboarding natural, sobre la sesion que abrio `join-person`, y
            // al terminar vuelven aca.
            ref.read(onboardingProvider.notifier).adoptLegalSession(session);
            context.go(
              OnboardingRoutes.companyContactPath(
                session.nextStep == OnboardingNextStep.confirmPhone
                    ? OnboardingRoutes.phone
                    : OnboardingRoutes.email,
                situation,
              ),
            );
          case ActivationTokenExpired()
              when situation == CompanySituation.existingUser:
            // En el A la empresa se identifica otra vez con su clave.
            context.go(_route(state, CompanyRoutes.companyPassword));
          case ActivationTokenExpired():
            // En el B el token es el de la inscripcion: se inscribe de nuevo
            // desde el resumen, con los datos como estaban.
            ref.read(companyOnboardingProvider.notifier).expireInscription();
            context.go(_route(state, CompanyRoutes.companySummary));
          case ActivationFailed():
            // La pantalla se queda con el motivo y "Reintentar".
            break;
        }
      },
    ),
  );
}

/// "¡Empresa activada!". La persona ya tiene su sesion: va a su Inicio y se
/// cambia a la empresa, sin volver al login.
Widget _activatedScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      // `read`: entrar a la empresa limpia los flujos, y observandolos se
      // montaria el respaldo en el mismo instante en que se va al Inicio.
      final identification = ref
          .read(companyOnboardingProvider)
          .legalIdentification;
      if (identification == null) return const _CompanyFallback();
      final person = ref.read(companyOnboardingProvider).person;
      final activatedBy =
          ref.read(sessionTaxpayerProvider)?.displayName ??
          person?.fullName ??
          '';
      return CompanyActivatedScreen(
        process: companyProcessFor(_situationOf(state), 5, 6),
        legalName: identification.legalName,
        rif: formatRif(identification.rif),
        activatedBy: activatedBy,
        activatedAt: DateTime.now(),
        onContinue: () =>
            unawaited(enterCompanyHome(context, ref, identification.rif)),
      );
    },
  );
}

/// Parametro de [CompanyRoutes.companyPassword]: la clave se pide para
/// activar la empresa del login con su usuario, no porque vencio el token.
const _toActivateParam = 'activar';

/// Solo la clave de la empresa, con el usuario que ya se conoce: su
/// identificacion vencio a mitad del recorrido, o hay que activarla despues
/// de entrar con su usuario en el login ([_toActivateParam]).
Widget _companyPasswordScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final username = ref.read(companyOnboardingProvider).companyUsername;
      if (username == null) return const _CompanyFallback();
      final toActivate = state.uri.queryParameters[_toActivateParam] == 'true';
      return CompanyCredentialsScreen(
        process: companyAccessProcess,
        fixedUsername: username,
        toActivate: toActivate,
        // Se llega con `go`: sin nada debajo, la salida es el Inicio de la
        // persona, que ya inicio sesion.
        onBack: toActivate ? () => _leaveCompanyFlow(context, ref) : null,
        onSubmit: (_, password) async {
          final result = await ref
              .read(companyOnboardingProvider.notifier)
              .reidentifyCompany(password);
          switch (result) {
            case Success():
              if (context.mounted) {
                context.go(_route(state, CompanyRoutes.activation));
              }
              return null;
            case Error(:final failure):
              return CompanyOnboarding.companyAccessMessage(failure);
          }
        },
      );
    },
  );
}

/// `true` si la pantalla del formulario se abrio desde el resumen.
bool _editingFromSummary(GoRouterState state) =>
    state.uri.queryParameters[CompanyRoutes.fromSummaryParam] == '1';

/// URL de una seccion del formulario abierta desde el resumen.
String _editPath(GoRouterState state, String pattern) => Uri(
  path: _route(state, pattern),
  queryParameters: const {CompanyRoutes.fromSummaryParam: '1'},
).toString();

/// Despues de guardar una seccion: vuelve al resumen si se edito desde ahi,
/// o sigue a [next].
void _afterSection(BuildContext context, GoRouterState state, String next) {
  if (_editingFromSummary(state) && context.canPop()) {
    context.pop();
    return;
  }
  unawaited(context.push(_route(state, next)));
}

/// Datos de la empresa nueva. Es la primera pantalla del B que muestra la
/// empresa: la persona ya se valido.
Widget _companyDataScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final application = ref.read(companyOnboardingProvider).application;
      if (application == null) return const _CompanyFallback();
      return CompanyDataScreen(
        process: companyActivationProcess.at(2),
        application: application,
        catalogs: ref.read(companyCatalogRepositoryProvider),
        onBack: _pop(context),
        onNext: (edited) {
          ref
              .read(companyOnboardingProvider.notifier)
              .updateApplication((_) => edited);
          _afterSection(context, state, CompanyRoutes.companyAddress);
        },
      );
    },
  );
}

/// Direccion fiscal de la empresa nueva, con el formulario de domicilio.
Widget _companyAddressScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final application = ref.read(companyOnboardingProvider).application;
      if (application == null) return const _CompanyFallback();
      return AddressFormScreen(
        process: companyActivationProcess.at(3),
        title: 'Dirección fiscal de la empresa',
        subtitle: 'Será el domicilio fiscal de la empresa.',
        address: application.address,
        catalogs: ref.read(addressCatalogRepositoryProvider),
        onBack: _pop(context),
        onReview: (_) {},
        onConfirm: (address) async {
          ref
              .read(companyOnboardingProvider.notifier)
              .updateApplication((a) => a.copyWith(address: address));
          return null;
        },
        onConfirmed: () {
          _afterSection(context, state, CompanyRoutes.companyActivity);
        },
      );
    },
  );
}

/// Actividad economica de la empresa nueva.
Widget _companyActivityScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final application = ref.read(companyOnboardingProvider).application;
      if (application == null) return const _CompanyFallback();
      return CompanyActivityScreen(
        process: companyActivationProcess.at(4),
        application: application,
        catalogs: ref.read(companyCatalogRepositoryProvider),
        onBack: _pop(context),
        onNext: (edited) {
          ref
              .read(companyOnboardingProvider.notifier)
              .updateApplication((_) => edited);
          _afterSection(context, state, CompanyRoutes.companySummary);
        },
      );
    },
  );
}

/// Resumen de la empresa nueva antes de inscribirla.
Widget _companySummaryScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final data = ref.watch(companyOnboardingProvider);
      final application = data.application;
      if (application == null) return const _CompanyFallback();
      return CompanySummaryScreen(
        process: companyActivationProcess.at(5),
        application: application,
        activatedBy:
            ref.read(sessionTaxpayerProvider)?.displayName ??
            data.person?.fullName ??
            '',
        people: data.sarenCompany?.people ?? const [],
        onBack: _pop(context),
        onEditData: () => unawaited(
          context.push(_editPath(state, CompanyRoutes.companyData)),
        ),
        onEditAddress: () => unawaited(
          context.push(_editPath(state, CompanyRoutes.companyAddress)),
        ),
        onEditActivity: () => unawaited(
          context.push(_editPath(state, CompanyRoutes.companyActivity)),
        ),
        errorMessage: data.inscriptionError,
        onSubmit: () =>
            unawaited(context.push(_route(state, CompanyRoutes.inscription))),
      );
    },
  );
}

/// Inscribe la empresa nueva y espera; el resultado decide a donde ir.
Widget _inscriptionScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) => CompanyInscriptionScreen(
      run: ref.read(companyOnboardingProvider.notifier).inscribeCompany,
      onOutcome: (outcome) {
        switch (outcome) {
          case InscriptionDone():
            // Inscrita: la persona se asocia y la empresa se activa, como en
            // el A, sin preguntar (2026-10-29).
            context.go(_route(state, CompanyRoutes.activation));
          case InscriptionBackToSummary():
            // El resumen esta debajo y muestra el motivo desde el estado.
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(_route(state, CompanyRoutes.companySummary));
            }
          // «La empresa existe, para vincular personas dirijase al flujo de
          // personas juridicas existentes»: no dice si esta activada, y lo
          // que corresponde es el acceso con el usuario de la empresa.
          case InscriptionCompanyExists():
            context.go(_alreadyRegisteredNotActivatedPath(state));
        }
      },
    ),
  );
}

/// Parametro de [CompanyRoutes.alreadyRegistered]: la empresa esta
/// registrada pero sin activar.
const _notActivatedParam = 'sinActivar';

/// La empresa ya activada se detecto al buscar el RIF, antes del login de la
/// persona: la salida es iniciar sesion con el usuario de la empresa.
const _onSearchParam = 'alBuscar';

String _alreadyActivatedOnSearchPath(GoRouterState state) => Uri(
  path: _route(state, CompanyRoutes.alreadyRegistered),
  queryParameters: {_onSearchParam: 'true'},
).toString();

/// [CompanyRoutes.alreadyRegistered] para una empresa registrada sin activar.
String _alreadyRegisteredNotActivatedPath(GoRouterState state) => Uri(
  path: _route(state, CompanyRoutes.alreadyRegistered),
  queryParameters: {_notActivatedParam: 'true'},
).toString();

/// La empresa del B ya esta en la base nueva. Activada, no hay nada que
/// hacer; sin activar, se activa por el camino A.
Widget _alreadyRegisteredScreen(BuildContext context, GoRouterState state) {
  return Consumer(
    builder: (context, ref, _) {
      final notActivated =
          state.uri.queryParameters[_notActivatedParam] == 'true';
      final onSearch = state.uri.queryParameters[_onSearchParam] == 'true';
      final company = ref.read(companyOnboardingProvider).company;
      final fromPersonalSession = ref
          .read(companyOnboardingProvider)
          .fromPersonalSession;
      void toCompanyAccess() {
        final notifier = ref.read(companyOnboardingProvider.notifier);
        // Desde dentro de la app el A sigue sin panel ni login personal.
        if (fromPersonalSession) {
          notifier.startFromPersonalSession(CompanySituation.existingUser);
        } else {
          notifier
            ..reset()
            ..selectSituation(CompanySituation.existingUser);
        }
        context.go(
          CompanyRoutes.pathFor(
            CompanyRoutes.login,
            CompanySituation.existingUser,
          ),
        );
      }

      return CompanyAlreadyRegisteredScreen(
        rif: company?.rif ?? '',
        // Al buscar el RIF nadie inicio sesion todavia: se entra con el
        // usuario de la empresa (diseno `empresa-ya-activa`). Desde dentro
        // de la app ya hay sesion, y la salida es el Inicio.
        onSignIn: onSearch && !fromPersonalSession ? toCompanyAccess : null,
        // Se llega con `go`: el RIF queda solo en la pila, y su flecha vuelve
        // a la situacion (ver `_rifScreen`).
        onBack: onSearch && context.canPop()
            ? context.pop
            : () => context.go(_route(state, CompanyRoutes.rif)),
        // La persona ya inicio sesion en este recorrido: va al Inicio de la
        // app, no al login de la empresa.
        onGoHome: () => _leaveCompanyFlow(context, ref),
        // Empieza el camino A de cero, como si lo eligiera en la situacion.
        onGoToCompanyAccess: notActivated ? toCompanyAccess : null,
      );
    },
  );
}

/// Se muestra si alguien abre una ruta del flujo sin empresa cargada.
///
/// Pasa solo al entrar por una URL directa. Devuelve al inicio del flujo en
/// vez de reventar con un `null`.
class _CompanyFallback extends ConsumerStatefulWidget {
  const _CompanyFallback();

  @override
  ConsumerState<_CompanyFallback> createState() => _CompanyFallbackState();
}

class _CompanyFallbackState extends ConsumerState<_CompanyFallback> {
  @override
  void initState() {
    super.initState();
    // Diferido: navegar durante el build de una ruta es un error de framework.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _backToStart(context, ref);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
