import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/app_update/update_gate.dart';
import 'package:seniat/core/app_update/update_providers.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/device/environment_signal.dart';
import 'package:seniat/core/device/runtime_environment_service.dart';
import 'package:seniat/core/diagnostics/debug_log.dart';
import 'package:seniat/core/preferences/app_preferences.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/cancel_pending_request_sheet.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/pending_company_request.dart';
import 'package:seniat/core/profile/profile_switch_notifier.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/push/push_message.dart';
import 'package:seniat/core/push/push_providers.dart';
import 'package:seniat/core/router/account_recovery_routes.dart';
import 'package:seniat/core/router/account_statement_routes.dart';
import 'package:seniat/core/router/company_processes.dart';
import 'package:seniat/core/router/company_routes.dart';
import 'package:seniat/core/router/company_workspace_routes.dart';
import 'package:seniat/core/router/credentials_routes.dart';
import 'package:seniat/core/router/home_entry_tracker.dart';
import 'package:seniat/core/router/invoicing_routes.dart';
import 'package:seniat/core/router/notifications_routes.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/pending_deep_link.dart';
import 'package:seniat/core/router/portfolio_routes.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/core/router/recovery_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/router/support_routes.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/splash_door.dart';
import 'package:seniat/features/app_update/presentation/screens/update_required_screen.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/screens/link_phone_screen.dart';
import 'package:seniat/features/auth/presentation/screens/login_screen.dart';
import 'package:seniat/features/auth/presentation/screens/unofficial_app_screen.dart';
import 'package:seniat/features/auth/presentation/screens/unsafe_environment_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_more_screen.dart';
import 'package:seniat/features/company/presentation/screens/company_tasks_screen.dart';
import 'package:seniat/features/company/presentation/widgets/company_tasks_preview.dart';
import 'package:seniat/features/credentials/presentation/screens/linked_tax_id_screen.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/screens/home_screen.dart';
import 'package:seniat/features/home/presentation/screens/services_screen.dart';
import 'package:seniat/features/home/presentation/widgets/home_account_actions.dart';
import 'package:seniat/features/home/presentation/widgets/home_shell.dart';
import 'package:seniat/features/home/presentation/widgets/profile_switch_sheet.dart';
import 'package:seniat/features/invoicing/presentation/certificate_request_notifier.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_http_provider.dart';
import 'package:seniat/features/invoicing/presentation/invoicing_notifier.dart';
import 'package:seniat/features/invoicing/presentation/liveness/face_liveness_provider.dart';
import 'package:seniat/features/invoicing/presentation/liveness/registry_liveness_flow.dart';
import 'package:seniat/features/invoicing/presentation/screens/certificate_request_screen.dart';
import 'package:seniat/features/notifications/presentation/screens/notification_setup_screen.dart';
import 'package:seniat/features/onboarding/domain/entities/company.dart';
import 'package:seniat/features/onboarding/presentation/screens/company_access_request_screens.dart';
import 'package:seniat/features/portfolio/presentation/screens/calendar_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/portfolio_screen.dart';
import 'package:seniat/features/profile/presentation/profile_notifier.dart';
import 'package:seniat/features/profile/presentation/screens/profile_screen.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/password_recovery_flow_notifier.dart';
import 'package:seniat/features/support/domain/entities/assistant_message.dart';
import 'package:seniat/features/welcome/presentation/screens/splash_screen.dart';
import 'package:seniat/features/welcome/presentation/screens/welcome_screen.dart';

part 'app_router.g.dart';

/// Router de la app, con el guard de autenticacion.
///
/// El guard vive en un unico `redirect` global en vez de repartirse por ruta:
/// una sola funcion decide siempre, y agregar una pantalla nueva no obliga a
/// acordarse de protegerla. Lo que define el acceso es
/// [Routes.publicRoutes]: todo lo que no este ahi requiere sesion.
///
/// `refreshListenable` toma el [SessionController], que es un `ChangeNotifier`.
/// Cuando la sesion cambia — login, logout, o el `AuthInterceptor` expulsando
/// al usuario porque el refresh fallo — el router re-evalua el redirect y la
/// navegacion se corrige sola. Ninguna pantalla tiene que navegar a `/login` a
/// mano al recibir un 401.
@Riverpod(keepAlive: true)
GoRouter goRouter(Ref ref) {
  final session = ref.watch(sessionControllerProvider);
  final preferences = ref.watch(appPreferencesProvider);
  final updates = ref.watch(updateGateProvider);

  // Tres listenables y no uno: el guard decide con la sesion, con el flag de
  // notificaciones y con la version minima, asi que tiene que re-evaluarse
  // cuando cambia cualquiera. `Listenable.merge` es lo que permite que
  // responder la pantalla de notificaciones, o que la consola suba el minimo,
  // mueva al usuario sin que ninguna pantalla navegue.
  final listenable = Listenable.merge([session, preferences, updates]);

  // Arranca auth junto con el router. Al reabrir la app, `GET /api/auth/me`
  // corre mientras se ve el splash y el requisito de onboarding llega antes de
  // salir de ahi; si esperara a que el Inicio pida la identidad, el usuario
  // veria el Inicio un instante antes de ser llevado al onboarding.
  ref.listen(authProvider, (_, _) {});

  // Nullable y no `late final`: el guard lo consulta, y asi no depende de que
  // go_router nunca evalue un redirect antes de terminar de construirse.
  GoRouter? router;

  // El enlace del QR del certificado, si llego sin sesion.
  final pendingLink = PendingDeepLink();

  // Una sola entrada sensible del login a la vez (ver `_EntryCheck`).
  final entryCheck = _EntryCheck();

  // Ya esta resuelto antes de `runApp` y no cambia en la sesion de la app:
  // por eso se lee una vez y no entra al `refreshListenable`.
  final signature = ref.read(appSignatureProvider);

  router = GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: listenable,
    redirect: (context, state) => _guard(
      session,
      preferences,
      state,
      updates: updates,
      visibleLocation: _visibleLocation(router),
      pendingLink: pendingLink,
      signature: signature,
      // `read` dentro del redirect y no `watch` en este provider: un bloqueo
      // detectado en una operacion no reconstruye el router, se aplica en la
      // siguiente navegacion.
      environment: () => ref.read(environmentCheckProvider),
    ),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => SplashScreen(
          onFinished: () {
            final destination = switch (session.status) {
              SessionStatus.unknown => null,
              // Sin sesion, la bienvenida una vez por telefono. El enlace y
              // el registro a medias del orden del diseno no tienen caso
              // aca: los avisos solo se abren con sesion, y el unico
              // registro que se retoma es el onboarding pendiente, que
              // tambien la necesita.
              SessionStatus.unauthenticated =>
                preferences.hasSeenWelcome ? Routes.login : Routes.welcome,
              SessionStatus.authenticated =>
                preferences.hasAnsweredNotifications
                    ? Routes.home
                    : Routes.notificationSetup,
            };
            if (destination != null && context.mounted) {
              context.go(
                destination,
                extra:
                    destination == Routes.login || destination == Routes.welcome
                    ? _fromSplash
                    : null,
              );
              // La notificacion que abrio la app desde cerrada se abre recien
              // aca: antes de este punto no se sabia si habia sesion. Se
              // consume aunque no se pueda abrir: si la sesion habia vencido,
              // abrirla despues del login, cuando el usuario ya esta en otra
              // cosa, seria una navegacion que nadie pidio.
              //
              // Un navegador armado aca y no `pushNavigatorProvider`: ese
              // depende del router, y leerlo desde el router es un ciclo.
              final launch = ref.read(pushLaunchProvider.notifier).take();
              if (launch != null && router != null) {
                PushNavigator(
                  router: router,
                  session: session,
                  preferences: preferences,
                ).open(launch);
              }
            }
          },
        ),
      ),
      GoRoute(
        path: Routes.welcome,
        pageBuilder: (context, state) {
          // Desde el splash se ve la puerta abriendose sobre ella; vista de
          // nuevo desde la Ayuda, entra como cualquier pantalla.
          final fromSplash = state.extra == _fromSplash;
          final child = _welcome(
            session,
            preferences,
            afterDoor: fromSplash,
          );
          return fromSplash
              ? NoTransitionPage<void>(key: state.pageKey, child: child)
              : MaterialPage<void>(key: state.pageKey, child: child);
        },
      ),
      GoRoute(
        path: Routes.login,
        // Sin transicion cuando viene del splash: lo que se ve es la puerta
        // abriendose sobre el login. Tampoco cuando viene de «Activar» en la
        // bienvenida: lo que entra es la activacion, encima del login.
        pageBuilder: (context, state) {
          final openActivation = state.extra is _OpenActivation;
          final child = _login(
            pendingLink: pendingLink,
            entryCheck: entryCheck,
            openActivation: openActivation ? state.extra : null,
          );
          return state.extra == _fromSplash || openActivation
              ? NoTransitionPage<void>(key: state.pageKey, child: child)
              : MaterialPage<void>(key: state.pageKey, child: child);
        },
      ),
      GoRoute(
        path: Routes.updateRequired,
        builder: (context, state) => ListenableBuilder(
          listenable: updates,
          builder: (context, _) {
            final url = updates.updateUrl;
            return UpdateRequiredScreen(
              onUpdate: url == null
                  ? null
                  : () => unawaited(
                      ref.read(externalLinkServiceProvider).open(url),
                    ),
            );
          },
        ),
      ),
      GoRoute(
        path: Routes.unofficialApp,
        builder: (context, state) => UnofficialAppScreen(
          onBack: context.canPop()
              ? context.pop
              : () => context.go(Routes.login),
        ),
      ),
      GoRoute(
        path: Routes.unsafeEnvironment,
        // Sin bloqueo no hay nada que explicar: el bloqueo no baja en la
        // ejecucion, asi que solo se llega aca a mano.
        redirect: (context, state) =>
            ref.read(environmentCheckProvider).blocks ? null : Routes.login,
        builder: (context, state) => UnsafeEnvironmentScreen(
          verdict:
              ref.read(environmentCheckProvider).verdict as EnvironmentBlocked,
          onBack: context.canPop()
              ? context.pop
              : () => context.go(Routes.login),
        ),
      ),
      GoRoute(
        path: Routes.savedRif,
        builder: (context, state) => LinkedTaxIdScreen(
          onBack: () =>
              context.canPop() ? context.pop() : context.go(Routes.login),
          onOpenReceipt: (saved) =>
              unawaited(context.push(Routes.savedRifReceipt, extra: saved)),
        ),
        routes: [
          GoRoute(
            path: 'comprobante',
            redirect: (context, state) =>
                state.extra is SavedTaxIdReceipt ? null : Routes.savedRif,
            builder: (context, state) {
              final saved = state.extra! as SavedTaxIdReceipt;
              return TaxIdReceiptScreen(
                offlineReceipt: saved.receipt,
                savedAt: saved.savedAt,
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go(Routes.savedRif),
              );
            },
          ),
        ],
      ),
      // Flujo de activacion de la cuenta digital: 26 rutas. Viven en su
      // propio archivo para que este siga siendo legible de un vistazo.
      ...OnboardingRoutes.build(),
      // Flujo de persona juridica: empresa con usuario y activacion por RIF.
      ...CompanyRoutes.build(),
      // Detalles de la Cartelera. Se empujan sobre el navigator raiz, asi que
      // van fuera del shell y no llevan barra inferior.
      ...PortfolioRoutes.build(),
      ...AccountStatementRoutes.build(),
      ...CredentialsRoutes.build(),
      // "Olvidé mi contraseña" y "Recuperar mis datos", sin sesion.
      ...RecoveryRoutes.build(),
      ...AccountRecoveryRoutes.build(),
      ...SupportRoutes.build(onAssistantAction: _openAssistantAction),
      ...NotificationsRoutes.build(
        profile: () => ref.read(activeProfileProvider),
        open: _openRoute,
      ),
      ...CompanyWorkspaceRoutes.build(
        onActivateCompany: activateCompanyFromSession,
        onDestination: _openCompanyDestination,
        onTask: _openTaskDestination,
        onLinkRequests: (context) =>
            unawaited(context.push(ProfileRoutes.companyRequests)),
        // Volver desde el paso 1 de Vincular regresa a Perfil (DECISIONES
        // §4), venga de donde venga.
        onLinkBack: (context) => context.go(Routes.homeProfile),
        onEnterCompany: (rif) => unawaited(
          ref
              .read(profileSwitchProvider.notifier)
              .select(CompanyProfileSelection(rif)),
        ),
        onBackToProfiles: (context) => _openProfileSheetAtHome(router!),
      ),
      ...ProfileRoutes.build(
        onSwitchProfile: (rif) => unawaited(
          ref
              .read(profileSwitchProvider.notifier)
              .select(CompanyProfileSelection(rif)),
        ),
      ),
      GoRoute(
        path: Routes.notificationSetup,
        pageBuilder: (context, state) => NoTransitionPage<void>(
          key: state.pageKey,
          child: NotificationSetupScreen(
            onConfigure: () => context.push(NotificationsRoutes.preferences),
          ),
        ),
      ),
      GoRoute(
        path: Routes.linkPhone,
        builder: (context, state) => LinkPhoneScreen(
          otherDevice: state.extra == true,
          invoicingEnabled: AppConfig.invoicingEnabled,
          onFinished: () {
            ref
              ..invalidate(biometricAccessProvider)
              ..invalidate(biometricInviteProvider);
            context.go(Routes.home);
          },
        ),
      ),
      // Facturacion: oculta detras del interruptor, fuera de la barra. El
      // 2026-11-23 se ataba ademas a `USE_FAKE_AUTH` porque no tenia
      // backend; ya lo tiene (core-facturador por el gateway), asi que solo
      // depende de `FACTURACION`. Pendiente de confirmar con Ezequiel.
      if (AppConfig.invoicingEnabled) ...InvoicingRoutes.build(),
      // Crear la clave del certificado: la abre el enlace del QR de la web.
      if (AppConfig.invoicingEnabled)
        GoRoute(
          path: Routes.certificateRequest,
          builder: (context, state) {
            // `solicitud=<id>` (mock local) o `rif=<RIF>` (demo, core real):
            // la familia distingue ambos por la clave.
            final query = state.uri.queryParameters;
            final solicitud = query[Routes.certificateRequestParam] ?? '';
            final rif = query[Routes.certificateRequestRifParam];
            // Sin parametros: se pide desde la app, con la cuenta de la sesion.
            final requestId = solicitud.isNotEmpty
                ? solicitud
                : rif != null
                ? CertificateRequestFlow.keyForRif(rif)
                : CertificateRequestFlow.sessionKey;
            return Consumer(
              builder: (context, ref, _) {
                final provider = certificateRequestFlowProvider(requestId);
                return CertificateRequestScreen(
                  // El id como clave: otro QR es otra solicitud y otro estado.
                  key: ValueKey(requestId),
                  request: ref.watch(provider),
                  onRetry: () => ref.invalidate(provider),
                  onSubmit: (application) =>
                      ref.read(provider.notifier).apply(application),
                  cameraFactory: ref.read(cameraFacadeFactoryProvider),
                  // Con la fe de vida despues del alta, una por registro
                  // (facturacion y telefono), retomando la que falte.
                  onStartLiveness: (customerId) {
                    final launcher = ref.read(faceLivenessLauncherProvider);
                    if (launcher.capturesBeforeSubmit) {
                      return launcher.start(context, customerId: customerId);
                    }
                    return RegistryLivenessFlow(
                      launcher: launcher,
                      repository: ref.read(fiscalDocumentsRepositoryProvider),
                    ).run(context);
                  },
                  livenessAvailable: ref
                      .read(faceLivenessLauncherProvider)
                      .isAvailable,
                  livenessBeforeSubmit: ref
                      .read(faceLivenessLauncherProvider)
                      .capturesBeforeSubmit,
                  onDone: () => context.go(Routes.home),
                  onViewStatus: () {
                    context.go(Routes.home);
                    unawaited(context.push(InvoicingRoutes.certificate));
                  },
                );
              },
            );
          },
        ),
      // La solicitud de acceso pendiente: la misma pantalla del acceso
      // empresarial. Solo con una: sin ninguna, o con varias, va a
      // Solicitudes, que las lista todas (o dice que no hay ninguna).
      GoRoute(
        path: Routes.accessRequestStatus,
        redirect: (context, state) =>
            ref.read(pendingCompanyRequestsProvider).length == 1
            ? null
            : ProfileRoutes.companyRequests,
        builder: (context, state) => Consumer(
          builder: (context, ref, _) {
            final requests = ref.watch(pendingCompanyRequestsProvider);
            if (requests.length != 1) return const SizedBox.shrink();
            final request = requests.single;
            return CompanyRequestPendingScreen(
              process: companyRequestPendingProcess,
              rif: request.rif,
              document: request.document,
              role: request.role,
              alreadySent: true,
              onGoHome: () => context.go(Routes.home),
              onCancel: request.canCancel
                  ? () async {
                      final done = await showCancelPendingRequestSheet(
                        context,
                        ref,
                        request,
                      );
                      // Ya no hay solicitud que mirar: el redirect llevaria a
                      // Solicitudes, vacia. Mejor el Inicio.
                      if (done && context.mounted) context.go(Routes.home);
                    }
                  : null,
            );
          },
        ),
      ),
      // El Inicio no es una ruta sino un shell de siete ramas, cada una con
      // su propia pila de navegacion. La barra inferior decide cuales se ven;
      // ver `HomeShell` para el mapeo perfil -> pestañas visibles. Las ramas 1
      // y 2 son compartidas: cambian de contenido segun el perfil activo. El
      // orden de esta lista **es** el indice de rama.
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, navigationShell) =>
            NoTransitionPage<void>(
              key: state.pageKey,
              child: HomeShell(navigationShell: navigationShell),
            ),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => HomeScreen(
                  onLogout: () => ref.read(authProvider.notifier).logout(),
                  onDestination: (destination) =>
                      _openDestination(context, destination),
                  onRequirePhoneLink: (otherDevice) =>
                      context.go(Routes.linkPhone, extra: otherDevice),
                  companyTasks: CompanyTasksPreview(
                    onOpenTasks: () =>
                        _openDestination(context, HomeDestination.tasks),
                    onOpenPeople: () => _openDestination(
                      context,
                      HomeDestination.companyPeople,
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homePortfolio,
                builder: (context, state) => PortfolioScreen(
                  actions: [
                    HomeAccountActions(
                      onDestination: (destination) =>
                          _openDestination(context, destination),
                    ),
                  ],
                  onObligation: (id) =>
                      context.push(PortfolioRoutes.obligationPath(id)),
                  // Pagadas abre el Estado de cuenta en Transacciones.
                  onAccountStatement: () =>
                      _openRoute(context, AccountStatementRoutes.screen),
                  // `go` y no `push`: es otra rama del shell. Ver _openRoute.
                  onCalendar: () => context.go(Routes.homeCalendar),
                ),
                // Mi Cartelera Fiscal cuelga de la pestaña y no de la raiz:
                // asi se dibuja dentro del shell y la barra inferior sigue
                // marcando Cartelera. Desde el diseño del 12/11 la Cartelera
                // ya no la enlaza; se llega desde el asesor tributario,
                // oculto desde el 2026-11-17 (ServicesScreen
                // .helpSectionEnabled). Sus requerimientos no tienen
                // backend: solo existe con `USE_FAKE_AUTH`, para no mostrar
                // datos de ejemplo (decision de Ezequiel, 2026-11-23).
                routes: [
                  if (AppConfig.useFakeAuth)
                    PortfolioRoutes.requirementsRoute(),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeCalendar,
                // Una sola pantalla para los dos perfiles: lee las mismas
                // obligaciones que la Cartelera, del perfil activo.
                builder: (context, state) => CalendarScreen(
                  onOpenPortfolio: () => context.go(Routes.homePortfolio),
                  actions: [
                    HomeAccountActions(
                      onDestination: (destination) =>
                          _openDestination(context, destination),
                    ),
                  ],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeServices,
                // La misma pestaña para los dos perfiles: la persona ve sus
                // servicios y la empresa su menu.
                builder: (context, state) => Consumer(
                  builder: (context, ref, _) {
                    final actions = [
                      HomeAccountActions(
                        onDestination: (destination) =>
                            _openDestination(context, destination),
                      ),
                    ];
                    return switch (ref.watch(activeProfileProvider)) {
                      PersonalProfile() => ServicesScreen(
                        actions: actions,
                        // Solo el agente de retención tiene estados de
                        // retención: a las demás cuentas el core las rechaza.
                        showWithholdings:
                            AppConfig.invoicingEnabled &&
                            (ref
                                    .watch(invoicingHomeProvider)
                                    .asData
                                    ?.value
                                    .withholding
                                    .isNotEmpty ??
                                false),
                        onDestination: (destination) =>
                            _openServicesDestination(context, destination),
                      ),
                      CompanyProfileSelection() => CompanyMoreScreen(
                        actions: actions,
                        onDestination: (destination) =>
                            _openCompanyDestination(context, destination),
                      ),
                    };
                  },
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.homeProfile,
                builder: (context, state) => ProfileScreen(
                  actions: [
                    HomeAccountActions(
                      onDestination: (destination) =>
                          _openDestination(context, destination),
                    ),
                  ],
                  onLogout: () => ref.read(authProvider.notifier).logout(),
                  onEdit: () => unawaited(context.push(ProfileRoutes.edit)),
                  onDestination: (destination) =>
                      _openProfileDestination(context, ref, destination),
                  onOpenVideo: (id) =>
                      unawaited(context.push(SupportRoutes.videoPath(id))),
                  onSwitchCompany: (rif) => unawaited(
                    ref
                        .read(profileSwitchProvider.notifier)
                        .select(CompanyProfileSelection(rif)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );

  // «Preparando su inicio»: se anuncia al llegar al Inicio desde el login o
  // el alta. Escucha al delegate porque los `go` del guard no pasan por
  // ninguna pantalla.
  String? last;
  void trackEntry() {
    final now = _visibleLocation(router);
    if (now == null) return;
    if (HomeEntryTracker.isEntry(from: last, to: now)) {
      ref.read(homeEntryProvider.notifier).announce();
    }
    last = now;
  }

  router.routerDelegate.addListener(trackEntry);
  ref.onDispose(() => router?.routerDelegate.removeListener(trackEntry));
  return router;
}

/// Abre el destino que pidio el Inicio.
///
/// Enumerados uno por uno y sin `default`: sumar un destino rompe la
/// compilacion hasta que alguien decida a donde va.
void _openDestination(BuildContext context, HomeDestination destination) {
  // «Cambiar de perfil» es solo una hoja (diseño del 21/11), no una ruta.
  if (destination == HomeDestination.profileSelector) {
    unawaited(
      showProfileSwitchSheet(
        context,
        onRequests: () =>
            unawaited(context.push(ProfileRoutes.companyRequests)),
        onLinkCompany: () =>
            unawaited(context.push(CompanyWorkspaceRoutes.link)),
      ),
    );
    return;
  }
  final route = switch (destination) {
    HomeDestination.taxId => CredentialsRoutes.taxId,
    HomeDestination.portfolio => Routes.homePortfolio,
    HomeDestination.obligations => Routes.homePortfolio,
    HomeDestination.profile => Routes.homeProfile,
    HomeDestination.notifications => NotificationsRoutes.center,
    HomeDestination.tasks => CompanyWorkspaceRoutes.tasks,
    HomeDestination.companyDetails => CompanyWorkspaceRoutes.corporateFile,
    HomeDestination.calendar => Routes.homeCalendar,
    // Los dos perfiles abren la misma pantalla: la cuenta sale del token.
    HomeDestination.accountStatement ||
    HomeDestination.companyAccountStatement => AccountStatementRoutes.screen,
    HomeDestination.accountStatementCommitments =>
      AccountStatementRoutes.commitments,
    HomeDestination.accountStatementUnreconciled =>
      AccountStatementRoutes.unreconciled,
    HomeDestination.requestStatus => Routes.accessRequestStatus,
    HomeDestination.companyPeople => CompanyWorkspaceRoutes.people,
    HomeDestination.companyActivity => CompanyWorkspaceRoutes.activity,
    HomeDestination.companyStructure => CompanyWorkspaceRoutes.structure,
    HomeDestination.profileSelector => Routes.home,
    HomeDestination.profileCompanies => ProfileRoutes.companies,
    HomeDestination.taxIdUpdate => ProfileRoutes.rifUpdate,
    HomeDestination.notificationPreferences => NotificationsRoutes.preferences,
    HomeDestination.profileEdit => ProfileRoutes.edit,
    HomeDestination.profileAddress => ProfileRoutes.address,
    // La seguridad vive en la seccion Seguridad de Perfil.
    HomeDestination.profileSecurity => Routes.homeProfile,
    HomeDestination.biometricAccess => ProfileRoutes.biometric,
    HomeDestination.invoicing => Routes.invoices,
    HomeDestination.invoicingQrReader => InvoicingRoutes.qrReader,
  };

  _openRoute(context, route);
}

/// **Volver a Cambiar de perfil** (resultado de Vincular): el Inicio
/// personal con la hoja ya abierta, como `abrirCambiarPerfil` del diseño.
///
/// La hoja se abre un cuadro despues del `go`, con el contexto del navegador
/// raiz: la pagina de Vincular ya no esta.
void _openProfileSheetAtHome(GoRouter router) {
  router.go(Routes.home);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final context = router.routerDelegate.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    _openDestination(context, HomeDestination.profileSelector);
  });
}

/// Abre [route] con el verbo que le corresponde.
///
/// Las rutas que cuelgan de `Routes.home` viven dentro del shell y se abren con
/// `go`; el resto se apila encima con `push`. Distinguirlas por el prefijo
/// evita repetir la lista de ramas en cada menu.
///
/// **La diferencia no es cosmetica.** `push` sobre una ruta del shell la dibuja
/// con la barra inferior puesta, pero deja activa la pestaña anterior: se veria
/// "Mi Cartelera Fiscal" con Inicio marcado abajo. `go` es lo que mueve la rama
/// y hace que la barra diga la verdad.
void _openRoute(BuildContext context, String route) {
  if (route.startsWith(Routes.home)) {
    context.go(route);
  } else {
    unawaited(context.push(route));
  }
}

/// Abre el destino que pidio el menu de Perfil.
///
/// Enumerados uno por uno y sin `default`, igual que [_openDestination]: sumar
/// un destino rompe la compilacion hasta que alguien decida a donde va.
void _openProfileDestination(
  BuildContext context,
  Ref ref,
  ProfileDestination destination,
) {
  switch (destination) {
    // `unawaited` porque `push` devuelve el resultado de la pantalla y aca no
    // interesa: la navegacion se dispara y el menu no espera nada de vuelta.
    // Directo al formulario: la pantalla intermedia «Seguridad y
    // privacidad» del prototipo repetia las filas de Perfil (QA 2026-12-02).
    case ProfileDestination.changePassword:
      unawaited(context.push(ProfileRoutes.changePassword));
    case ProfileDestination.biometric:
      unawaited(context.push(ProfileRoutes.biometric));
    case ProfileDestination.sessions:
      unawaited(context.push(ProfileRoutes.sessions));
    case ProfileDestination.myCompanies:
      unawaited(context.push(ProfileRoutes.myCompanies));
    case ProfileDestination.companyRequests:
      unawaited(context.push(ProfileRoutes.companyRequests));
    case ProfileDestination.linkCompany:
      unawaited(context.push(CompanyWorkspaceRoutes.link));
    case ProfileDestination.taxId:
      unawaited(context.push(CredentialsRoutes.taxId));
    case ProfileDestination.address:
      unawaited(context.push(ProfileRoutes.address));
    case ProfileDestination.help:
      unawaited(context.push(Routes.help));
    case ProfileDestination.helpVideos:
      unawaited(context.push(SupportRoutes.videos));
    case ProfileDestination.notifications:
      unawaited(context.push(NotificationsRoutes.preferences));
    case ProfileDestination.support:
      unawaited(context.push(SupportRoutes.contact));
    case ProfileDestination.terms:
      unawaited(context.push(Routes.privacy));
  }
}

/// Abre el destino que pidio Servicios de la empresa.
///
/// Enumerados uno por uno y sin `default`: sumar un destino rompe la
/// compilacion hasta que alguien decida a donde va.
void _openCompanyDestination(
  BuildContext context,
  CompanyDestination destination,
) {
  final route = switch (destination) {
    CompanyDestination.taxId => CredentialsRoutes.taxId,
    CompanyDestination.accountStatement => AccountStatementRoutes.screen,
    CompanyDestination.portfolio => Routes.homePortfolio,
    CompanyDestination.corporateRecord => CompanyWorkspaceRoutes.corporateFile,
    CompanyDestination.people => CompanyWorkspaceRoutes.people,
    CompanyDestination.structure => CompanyWorkspaceRoutes.structure,
    CompanyDestination.establishments => CompanyWorkspaceRoutes.establishments,
    CompanyDestination.activity => CompanyWorkspaceRoutes.activity,
    CompanyDestination.assistant => SupportRoutes.assistant,
  };

  _openRoute(context, route);
}

/// Abre el modulo de una tarea de la empresa.
void _openTaskDestination(
  BuildContext context,
  CompanyTaskDestination destination,
) {
  switch (destination) {
    case CompanyTaskDestination.people:
      _openRoute(context, CompanyWorkspaceRoutes.people);
    case CompanyTaskDestination.portfolio:
      _openRoute(context, Routes.homePortfolio);
    case CompanyTaskDestination.accountStatement:
      _openRoute(context, AccountStatementRoutes.screen);
    case CompanyTaskDestination.home:
      context.go(Routes.home);
    case CompanyTaskDestination.newBranch:
      _openRoute(context, CompanyWorkspaceRoutes.newBranch);
  }
}

/// Abre el destino que pidio la pestaña Servicios de la persona.
void _openServicesDestination(
  BuildContext context,
  ServicesDestination destination,
) {
  _openRoute(context, switch (destination) {
    ServicesDestination.taxId => CredentialsRoutes.taxId,
    ServicesDestination.accountStatement => AccountStatementRoutes.screen,
    ServicesDestination.portfolio => Routes.homePortfolio,
    ServicesDestination.assistant => SupportRoutes.assistant,
    ServicesDestination.invoicing => Routes.invoices,
    ServicesDestination.dispatches => InvoicingRoutes.dispatches,
    ServicesDestination.withholdings => InvoicingRoutes.withholdingBatch,
    ServicesDestination.books => InvoicingRoutes.books,
    ServicesDestination.catalog => InvoicingRoutes.catalog,
  });
}

/// Abre el destino que sugiere una respuesta del asistente.
void _openAssistantAction(BuildContext context, AssistantAction action) {
  _openRoute(context, switch (action) {
    AssistantAction.portfolio => PortfolioRoutes.requirements,
    AssistantAction.taxId => CredentialsRoutes.taxId,
  });
}

/// Lleva al usuario al aviso de una notificacion push que toco.
///
/// Vive en el router porque decidir a donde lleva una notificacion es una
/// decision de navegacion, igual que el guard. Lo usan los tres caminos por los
/// que se abre un aviso: tocar la notificacion con la app en segundo plano,
/// abrir la app desde cerrada tocandola, y el "Ver" del aviso que se muestra
/// con la app abierta.
class PushNavigator {
  /// Crea el navegador.
  PushNavigator({
    required this._router,
    required this._session,
    required this._preferences,
  });

  final GoRouter _router;
  final SessionController _session;
  final AppPreferences _preferences;

  /// Abre el aviso de [message], o el Centro si no apunta a ninguno.
  ///
  /// Se apila con `push` sobre donde este el usuario, para que "atras" lo
  /// devuelva ahi y no lo saque de la app.
  ///
  /// Sin una sesion lista no abre nada: el guard mandaria al usuario al
  /// login —o al onboarding, o al alta de avisos— y lo sacaria de donde
  /// estaba, por ejemplo a mitad de escribir su clave. El aviso no se pierde:
  /// sigue en el Centro.
  void open(PushMessage message) {
    if (!canOpen) {
      debugLog('push', 'notificacion tocada sin sesion lista; no se abre');
      return;
    }
    final id = message.notificationId;
    unawaited(
      _router.push<void>(
        id == null
            ? NotificationsRoutes.center
            : NotificationsRoutes.detailPath(id),
      ),
    );
  }

  /// Si hay una sesion lista para abrir avisos: iniciada, con el onboarding
  /// terminado y el alta de avisos respondida. Fuera de eso, [open] no hace
  /// nada, y quien ofrezca abrir un aviso deberia no ofrecerlo.
  bool get canOpen =>
      _session.status == SessionStatus.authenticated &&
      !_session.onboarding.isPending &&
      _preferences.hasAnsweredNotifications;
}

/// Navegador de notificaciones push, ya escuchando los toques.
///
/// `keepAlive` porque la suscripcion tiene que vivir lo que vive la app: una
/// notificacion tocada mientras el provider no existe se perderia.
@Riverpod(keepAlive: true)
PushNavigator pushNavigator(Ref ref) {
  final navigator = PushNavigator(
    router: ref.watch(goRouterProvider),
    session: ref.watch(sessionControllerProvider),
    preferences: ref.watch(appPreferencesProvider),
  );

  final subscription = ref
      .watch(pushServiceProvider)
      .openedMessages
      .listen(navigator.open);
  ref.onDispose(subscription.cancel);

  return navigator;
}

/// Decide a donde mandar al usuario segun el estado de sesion.
///
/// Devolver `null` significa "dejalo donde esta".
/// Ruta de la pantalla que se esta viendo, con las apiladas por `push`.
///
/// No es lo mismo que `state.matchedLocation`: cuando la sesion cambia,
/// go_router re-evalua el guard con la URI de la ultima navegacion
/// **declarativa**, que ignora lo empujado encima. Con el flujo de activacion
/// apilado sobre el login, esa URI es `/login`.
String? _visibleLocation(GoRouter? router) {
  final configuration = router?.routerDelegate.currentConfiguration;
  if (configuration == null || configuration.isEmpty) return null;
  return configuration.last.matchedLocation;
}

String? _guard(
  SessionController session,
  AppPreferences preferences,
  GoRouterState state, {
  required AppSignatureStatus signature,
  required EnvironmentStatus Function() environment,
  UpdateGate? updates,
  String? visibleLocation,
  PendingDeepLink? pendingLink,
}) {
  final location = state.matchedLocation;
  final isPublic = Routes.isPublic(location);

  // Una version que la consola ya no admite no pasa de aca, con sesion o sin
  // ella. El splash termina su animacion primero: su callback navega y ese
  // destino cae aca.
  if (updates != null && updates.updateRequired) {
    if (location == Routes.splash || location == Routes.updateRequired) {
      return null;
    }
    return Routes.updateRequired;
  }
  // La consola bajo el minimo con la pantalla abierta: se sigue como en
  // cualquier entrada, y el guard vuelve a decidir sobre ese destino.
  if (location == Routes.updateRequired) {
    return session.status == SessionStatus.authenticated
        ? Routes.home
        : Routes.login;
  }

  // Un enlace (el QR del certificado) que llega sin sesion abierta: el guard
  // va a mandar al splash o al login, asi que se guarda para despues.
  if (session.status != SessionStatus.authenticated) {
    pendingLink?.remember(state.uri);
  }

  // El splash tiene una duracion visual minima. Su callback decide el destino
  // una vez terminada la animacion; el guard no debe saltearsela aunque la
  // sesion ya se haya restaurado antes de construir la app.
  if (location == Routes.splash) return null;

  return switch (session.status) {
    // Todavia no se leyo el almacenamiento seguro: se queda en el splash. Sin
    // este estado intermedio, alguien con sesion valida veria un parpadeo de la
    // login mientras se resuelve la lectura del Keychain.
    SessionStatus.unknown => location == Routes.splash ? null : Routes.splash,

    // Con sesion, el splash y las pantallas de entrada ya no tienen sentido. El
    // resto de las publicas (ayuda, privacidad) siguen siendo alcanzables:
    // hacen falta igual con la sesion abierta.
    SessionStatus.authenticated => _authenticatedDestination(
      preferences,
      location,
      onboarding: session.onboarding,
      visibleLocation: visibleLocation,
      pendingLink: pendingLink,
    ),

    // Sin sesion: cualquier destino protegido va al login, que es la
    // pantalla de entrada de la app.
    // La firma gana sobre el entorno: si los dos bloquean, se explica la
    // copia no oficial.
    SessionStatus.unauthenticated =>
      !signature.allowsSensitive && _isSensitiveEntry(location)
          ? Routes.unofficialApp
          : _isSensitiveEntry(location) && environment().blocks
          ? Routes.unsafeEnvironment
          : isPublic
          ? null
          : Routes.login,
  };
}

/// `true` si [location] es la activacion o una de las dos recuperaciones de
/// datos, o cuelga de ellas. Se compara con la barra incluida para no tomar
/// por suya una ruta que solo empieza igual.
bool _isSensitiveEntry(String location) => const [
  Routes.activate,
  Routes.forgotPassword,
  Routes.forgotInfo,
].any((base) => location == base || location.startsWith('$base/'));

/// A donde va un usuario con sesion abierta, o `null` para dejarlo donde esta.
///
/// El alta de notificaciones se decide aca y no en la propia pantalla porque es
/// una decision de navegacion, y en este proyecto las pantallas no navegan.
/// Mientras el usuario no haya respondido, cualquier destino con sesion cae en
/// esa pantalla; una vez respondida, quedarse en ella no tiene sentido y se lo
/// manda al Inicio.
String? _authenticatedDestination(
  AppPreferences preferences,
  String location, {
  required OnboardingRequirement onboarding,
  String? visibleLocation,
  PendingDeepLink? pendingLink,
}) {
  // La comprobacion de la empresa al reabrir la app: solo mientras hace
  // falta. Terminada, sigue como cualquier entrada.
  if (location == CompanyRoutes.sessionCheck) {
    if (onboarding == OnboardingRequirement.companyActivation) return null;
    if (!onboarding.isPending) return Routes.home;
  }

  // El flujo de activacion puede abrir sesion a mitad de camino —el login de
  // "ya tengo cuenta"— y tiene que poder terminarse. El alta de avisos llega
  // igual al salir de el, cuando va al Inicio.
  if (_isActivation(location)) return null;

  final isEntryScreen = location == Routes.login;

  // El flujo se apila con `push` sobre el login, asi que al abrirse la
  // sesion el guard recibe `/login` aunque lo visible sea el login del
  // flujo. Tratarlo como pantalla de entrada mandaba al Inicio y cortaba la
  // activacion. Solo se exime ese caso: una navegacion a otro destino —el
  // `go` al Inicio del final del flujo— sigue pasando por el alta de avisos.
  // «Recuperar mis datos» y la reactivacion abren la sesion al guardar la
  // clave y siguen con su confirmacion, el domicilio y la huella: mismo caso.
  if (isEntryScreen &&
      (_isActivation(visibleLocation) || _isDataRecovery(visibleLocation))) {
    return null;
  }

  // Onboarding pendiente: es obligatorio. Cualquier destino fuera del flujo
  // de activacion vuelve a su entrada —tras el login, al reabrir la app, al
  // entrar con huella—. Va antes que el alta de avisos, que llega igual
  // cuando el flujo termina en el Inicio. Las publicas que no son de entrada
  // (ayuda, privacidad) se dejan pasar.
  if (onboarding.isPending) {
    if (Routes.isPublic(location) && !isEntryScreen) return null;
    return pendingOnboardingEntry(onboarding);
  }

  if (!preferences.hasAnsweredNotifications) {
    if (location == Routes.notificationSetup) return null;
    // "Configurar que recibir" lleva a las preferencias, como el prototipo;
    // elegir ahi guarda la respuesta del alta.
    if (location == NotificationsRoutes.preferences) return null;
    // Las publicas se dejan pasar: abrir "Privacidad" desde el pie no deberia
    // desviar a nadie al alta de notificaciones.
    if (Routes.isPublic(location) && !isEntryScreen) return null;
    return Routes.notificationSetup;
  }

  // Elegir en las preferencias abiertas desde el alta cuenta como respuesta,
  // y el guard vuelve a correr con `/notifications/setup`, que es la URI
  // declarativa debajo. Se deja a la persona en las preferencias.
  if (location == Routes.notificationSetup &&
      visibleLocation == NotificationsRoutes.preferences) {
    return null;
  }

  // Con la sesion lista y el onboarding y el alta de avisos resueltos, el
  // enlace que llego sin sesion gana sobre el destino de siempre. Una vez.
  if (pendingLink != null && pendingLink.hasPending) {
    final pending = pendingLink.take();
    if (pending != null && pending != location) return pending;
  }

  return isEntryScreen || location == Routes.notificationSetup
      ? Routes.home
      : null;
}

/// Primera pantalla del onboarding obligatorio para [onboarding].
///
/// Salta el login de cada flujo porque la sesion ya esta abierta: persona
/// natural arranca en "Recuperando su cuenta", que carga su identidad del
/// padron y sigue con el recorrido de la reactivacion (el mismo proceso,
/// decision de Ezequiel del 2026-11-11); una empresa, en su panel, donde se
/// identifica quien la opera; una sesion restaurada dentro de una empresa, en
/// la comprobacion de que este activada.
@visibleForTesting
String pendingOnboardingEntry(OnboardingRequirement onboarding) =>
    switch (onboarding) {
      OnboardingRequirement.company => CompanyRoutes.pathFor(
        CompanyRoutes.panel,
        CompanySituation.existingUser,
      ),
      OnboardingRequirement.companyActivation => CompanyRoutes.sessionCheck,
      _ => AccountRecoveryRoutes.pendingLookup,
    };

/// `true` si [location] es una pantalla del flujo de activacion.
bool _isActivation(String? location) =>
    location != null && location.startsWith('${Routes.activate}/');

/// `true` dentro de «Recuperar mis datos» (tambien la reactivacion).
bool _isDataRecovery(String? location) =>
    location != null && location.startsWith('${Routes.forgotInfo}/');

/// Lo que lleva el `extra` del `go` al login o a la bienvenida cuando viene
/// del splash.
const _fromSplash = #fromSplash;

/// Lo que lleva el `extra` del `go` al login para que abra la activacion.
///
/// Uno nuevo en cada `go` (ver `LoginScreen.openActivationRequest`): por eso
/// es una clase sin constructor `const` y no un simbolo.
final class _OpenActivation {}

/// La bienvenida con sus salidas.
///
/// Las dos salidas la marcan como vista y van al login, que queda de base:
/// «Activar» abre ahi mismo la activacion, asi «atras» vuelve al login y no
/// a la bienvenida (decision de Ezequiel del 2026-11-20). Vista de nuevo con
/// la sesion abierta —desde la Ayuda— no hay a donde ir: se cierra.
///
/// Desde el splash, el primer telefono espera a que la puerta se abra: el
/// splash cede la ruta a los 1,4 s y la puerta se abre a los 1,94 s.
Widget _welcome(
  SessionController session,
  AppPreferences preferences, {
  required bool afterDoor,
}) => Builder(
  builder: (context) {
    void leave({required bool activate}) {
      unawaited(preferences.markWelcomeSeen());
      if (session.status == SessionStatus.authenticated) {
        if (context.canPop()) context.pop();
        return;
      }
      context.go(
        Routes.login,
        extra: activate ? _OpenActivation() : null,
      );
    }

    final doorOpens =
        Duration(
          milliseconds:
              ((SplashDoorTimeline.pause + SplashDoorTimeline.opensAt) * 1000)
                  .round(),
        ) -
        SplashScreen.displayDuration;
    return WelcomeScreen(
      entranceDelay: afterDoor && !MediaQuery.disableAnimationsOf(context)
          ? doorOpens
          : WelcomeScreen.defaultEntranceDelay,
      onSeen: () => unawaited(preferences.markWelcomeSeen()),
      onActivate: () => leave(activate: true),
      onHaveAccount: () => leave(activate: false),
    );
  },
);

/// El login con sus destinos. Es la entrada de la app una vez vista la
/// bienvenida.
Widget _login({
  required PendingDeepLink pendingLink,
  required _EntryCheck entryCheck,
  Object? openActivation,
}) => Consumer(
  builder: (context, ref, _) => LoginScreen(
    openActivationRequest: openActivation,
    // Devuelve el RIF de una cuenta reactivada ("Ya tenía usuario").
    onCreateAccount: () async {
      if (!await entryCheck.allows(ref) || !context.mounted) return null;
      return context.push<String>(Routes.activate);
    },

    // El flujo se reinicia aca y no en la ruta: modificar un provider
    // mientras se construye un widget lo rechaza Riverpod.
    onForgotPassword: () async {
      if (!await entryCheck.allows(ref) || !context.mounted) return null;
      ref.read(passwordRecoveryFlowProvider.notifier).start();
      return context.push<String>(Routes.forgotPassword);
    },
    onForgotInfo: () async {
      if (!await entryCheck.allows(ref) || !context.mounted) return null;
      ref.read(accountRecoveryFlowProvider.notifier).start();
      return context.push<String>(Routes.forgotInfo);
    },
    onOpenSavedRif: () => _openSavedRif(context, ref),
    onQuickRifWithPassword: () =>
        pendingLink.remember(Uri.parse(CredentialsRoutes.taxId)),
    onQuickInvoice: AppConfig.invoicingEnabled
        ? () => pendingLink.remember(Uri.parse(InvoicingRoutes.newInvoice))
        : null,
    onCancelQuickInvoice: pendingLink.clear,
  ),
);

/// Consulta el entorno antes de abrir la activacion o una recuperacion desde
/// el login, una entrada a la vez.
///
/// Mientras dura la consulta (una vuelta al lado nativo y, si hace falta, la
/// hoja) un segundo toque no hace nada: sin esto, los dos toques compartirian
/// la consulta y empujarian dos veces el flujo. El candado se suelta antes
/// del `push`, no cuando el flujo vuelve: un `go` que reemplace la pila
/// dejaria ese futuro sin completar y el login sin entradas.
final class _EntryCheck {
  bool _checking = false;

  /// `true` si se puede abrir la entrada. `false` si el entorno la frena (la
  /// hoja ya se mostro) o si ya hay otra consulta en curso.
  ///
  /// Con la firma no oficial no se consulta: el guard manda al aviso de la
  /// copia, que gana sobre el del entorno.
  Future<bool> allows(WidgetRef ref) async {
    if (_checking) return false;
    if (!ref.read(appSignatureProvider).allowsSensitive) return true;
    _checking = true;
    try {
      return await ref
          .read(environmentCheckProvider.notifier)
          .checkBeforeSensitive();
    } finally {
      _checking = false;
    }
  }
}

/// Abre «Mi RIF» desde el ingreso vinculado exigiendo siempre biometria
/// (datos sensibles, Daniel 27/11). Funciona sin senal.
Future<void> _openSavedRif(BuildContext context, WidgetRef ref) async {
  final check = await ref
      .read(biometricServiceProvider)
      .authenticate(reason: 'Confirma para ver tu RIF');
  if (!context.mounted) return;
  if (!check.confirmed) {
    // Un bloqueo por intentos se explica; callado, el enlace parece muerto.
    if (check.message case final message?) {
      showAppToast(context, message, tone: AppToastTone.error);
    }
    return;
  }
  unawaited(context.push(Routes.savedRif));
}
