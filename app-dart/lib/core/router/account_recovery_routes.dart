import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/biometric/biometric_providers.dart';
import 'package:seniat/core/biometric/biometric_signin.dart';
import 'package:seniat/core/biometric/enroll_biometrics.dart';
import 'package:seniat/core/captcha/captcha_gate.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/device/device_providers.dart';
import 'package:seniat/core/device/environment_check.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/identity_bypass/identity_bypass_providers.dart';
import 'package:seniat/core/preferences/preferences_providers.dart';
import 'package:seniat/core/router/onboarding_routes.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/taxpayer_providers.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/widgets/activation_case_view.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/auth/presentation/auth_notifier.dart';
import 'package:seniat/features/auth/presentation/auth_state.dart';
import 'package:seniat/features/onboarding/data/account_identity_mapper.dart';
import 'package:seniat/features/onboarding/domain/entities/account_choice.dart';
import 'package:seniat/features/onboarding/domain/entities/face_verification.dart';
import 'package:seniat/features/onboarding/domain/entities/identity_document.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';
import 'package:seniat/features/onboarding/domain/identity_verification_repository.dart';
import 'package:seniat/features/onboarding/presentation/identity_check_feedback.dart';
import 'package:seniat/features/onboarding/presentation/otp_check.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_already_active_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/account_lookup_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/address_form_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/biometrics_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/cedula_without_rif_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/contact_verification_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/identity_card_screen.dart';
import 'package:seniat/features/onboarding/presentation/screens/liveness_screens.dart';
import 'package:seniat/features/onboarding/presentation/screens/step_result_screen.dart';
import 'package:seniat/features/recovery/data/simulated_account_recovery_repository.dart';
import 'package:seniat/features/recovery/domain/entities/recovery_channel.dart';
import 'package:seniat/features/recovery/domain/reactivation_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';
import 'package:seniat/features/recovery/domain/recovery_rules.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_notifier.dart';
import 'package:seniat/features/recovery/presentation/account_recovery_flow_state.dart';
import 'package:seniat/features/recovery/presentation/screens/cedula_scan_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recover_data_done_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recover_data_intro_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovered_data_screen.dart';
import 'package:seniat/features/recovery/presentation/screens/recovery_new_password_screen.dart';

/// Rutas de "Recuperar mis datos": cedula, rostro, sus datos, correo, telefono,
/// clave, biometria y final. La reactivacion y el modo empresa piden ademas
/// el domicilio despues de la clave (ver `_asksAddress`).
///
/// Es tambien la reactivacion de "Ya tenía usuario del SENIAT": el diseno usa
/// el mismo recorrido y solo cambia el nombre del proceso, la intro y la
/// salida. El modo lo fija `AccountRecoveryFlow.start` al entrar.
///
/// Y es el onboarding pendiente de quien inicia sesion con `onboarding:
/// false` (decision de Ezequiel, 2026-11-11): entra por [pendingLookup], que
/// carga su cuenta del padron, y su cedula no se escanea: la muestra fija
/// [card] y pide el captcha. Termina en el Inicio con la sesion abierta.
///
/// Son planas y publicas, como "Olvidé mi contraseña". La prueba de vida, los
/// contactos, el domicilio y la biometria son las pantallas del onboarding,
/// compuestas aca: el router puede conocer varias features.
///
/// La reactivacion (`/api/onboarding/process`) y la recuperacion
/// (`/api/recovery`) son reales, ver `AccountRecoveryFlow.usesProcess`: el
/// rostro va con la referencia del proceso, el cierre de la clave abre la
/// sesion y "Ir al inicio" entra con ella. Con `USE_FAKE_AUTH` y en el modo
/// empresa siguen simulados en el repositorio del flujo
/// (`AccountRecoveryRepository`), y por eso vuelven al login con el RIF
/// escrito.
///
/// Abrir puede mandar de un modo al otro: quien recupera sin haber hecho la
/// inscripcion con identidad va a reactivar, y quien reactiva una cuenta ya
/// activa puede ir a recuperar.
abstract final class AccountRecoveryRoutes {
  /// Antes de empezar.
  static const String root = Routes.forgotInfo;

  /// Cedula.
  static const scan = '$root/scan';

  /// Explicacion de la prueba de vida.
  static const liveness = '$root/liveness';

  /// Captura en vivo.
  static const livenessCapture = '$root/liveness/capture';

  /// Fallo del rostro. Patron: usar [livenessResultPath].
  static const livenessResult = '$root/liveness/result/:outcome';

  /// La cedula no tiene cuenta.
  static const noAccount = '$root/no-account';

  /// La reactivacion ya se hizo.
  static const alreadyActive = '$root/already-active';

  /// La cedula esta en el padron sin RIF (`IN_REGISTRY_WITHOUT_RIF` de la
  /// entrada unica): solo se informa.
  static const withoutRif = '$root/without-rif';

  /// Quiere recuperar sin haber hecho la inscripcion con identidad.
  static const needsReactivation = '$root/needs-reactivation';

  /// Sus datos.
  static const data = '$root/data';

  /// Confirmar el dato registrado. Patron: usar [confirmPath].
  static const confirm = '$root/confirm/:channel';

  /// Dato nuevo. Patron: usar [contactPath].
  static const contact = '$root/contact/:channel';

  /// Codigo del dato nuevo. Patron: usar [contactCodePath].
  static const contactCode = '$root/contact/:channel/code';

  /// Clave nueva.
  static const password = '$root/password';

  /// Domicilio.
  static const address = '$root/address';

  /// Biometria.
  static const biometrics = '$root/biometrics';

  /// Final.
  static const done = '$root/done';

  /// Entrada del onboarding pendiente: carga la cuenta de la sesion
  /// ("Recuperando su cuenta") y sigue a la intro.
  static const pendingLookup = '$root/pending';

  /// «Su cédula asociada a la cuenta» del onboarding pendiente: la cedula
  /// fija y el captcha.
  static const card = '$root/card';

  /// Parametro que dice que el cambio se abrio desde "Cambiar" en sus datos.
  static const fromDataParam = 'fromData';

  /// Nota del codigo simulado, solo en los recorridos sin proceso real (modo
  /// empresa y `USE_FAKE_AUTH`). Va detras de `AppConfig.demoCodeIncluded`
  /// para que no llegue al binario de release (SEG-MOV-006-01).
  static const _demoNote =
      'Demo: use ${SimulatedAccountRecoveryRepository.demoCode}.';

  /// Sin domicilio (ver [_asksAddress]): la clave es el ultimo paso.
  static const _recoverProcess = ProcessStep(
    name: 'Recuperación de datos',
    step: 1,
    total: 5,
  );

  /// El mismo recorrido para quien tenia usuario del portal: «Activa tu
  /// cuenta» del diseno del 26/11 (`act-*` de `grupos/activar.tsx`). Cinco
  /// pasos: el rostro y «Tu cuenta» (1), correo (2), telefono (3), domicilio
  /// (4, guardado con el proceso, B-36) y clave (5). Con `USE_FAKE_AUTH` el
  /// domicilio sigue despues de la clave. Ver [_at], [_addressStep] y
  /// [_passwordStep].
  static const _reactivateProcess = ProcessStep(
    name: 'Activa tu cuenta',
    step: 1,
    total: 5,
  );

  /// El onboarding pendiente que cierra con la clave (sin la sesion de
  /// cierre): el recorrido de la reactivacion de antes de «Activa tu cuenta»,
  /// con su intro, su escaneo y sus seis pasos.
  static const _pendingProcess = ProcessStep(
    name: 'Reactivación de cuenta',
    step: 1,
    total: 6,
  );

  /// El onboarding pendiente con la sesion del login: sin el paso de la
  /// clave, asi que el domicilio es el 5.
  static const _pendingWithSessionProcess = ProcessStep(
    name: 'Reactivación de cuenta',
    step: 1,
    total: 5,
  );

  /// El mismo recorrido para quien entra por una empresa (`ACTIVAR_PJ`).
  static const _companyProcess = ProcessStep(
    name: 'Acceso empresarial',
    step: 1,
    total: 6,
  );

  /// `true` si el recorrido es «Activa tu cuenta» de quien tenia usuario
  /// del portal: la reactivacion sin empresa y sin sesion.
  static bool _activates(WidgetRef ref) =>
      identical(_processOf(ref), _reactivateProcess);

  /// Punto [step] del proceso, o [activation] en «Activa tu cuenta», que
  /// numera distinto: el rostro y «Tu cuenta» son su paso 1.
  static ProcessStep _at(WidgetRef ref, int step, int activation) =>
      _processOf(ref).at(_activates(ref) ? activation : step);

  /// Proceso del recorrido en curso. Se lee una vez: las pantallas que
  /// siguen a la intro no viven un cambio de modo, porque [_restartAs] las
  /// saca de la pila antes.
  static ProcessStep _processOf(WidgetRef ref) {
    final flow = ref.read(accountRecoveryFlowProvider);
    if (flow.company != null) return _companyProcess;
    if (_flow(ref).closesWithSession) return _pendingWithSessionProcess;
    if (flow.pending != null) return _pendingProcess;
    return flow.reactivating ? _reactivateProcess : _recoverProcess;
  }

  /// `true` si el recorrido pide el domicilio: la reactivacion (tambien la
  /// del onboarding pendiente) y el modo empresa.
  ///
  /// La recuperacion no lo pide: `/api/recovery` solo abre para quien ya
  /// completo el onboarding (409 `IDENTITY_RECOVERY_NOT_ONBOARDED`, que
  /// lleva a reactivar), asi que su domicilio ya esta en el expediente. El
  /// modo empresa lo conserva porque quien activa por una empresa puede no
  /// haber hecho el onboarding.
  static bool _asksAddress(WidgetRef ref) {
    final flow = ref.read(accountRecoveryFlowProvider);
    return flow.reactivating || flow.company != null;
  }

  /// Paso del domicilio: el ultimo, o el anterior a la clave cuando se
  /// guarda con el proceso (B-36) y el recorrido tiene clave.
  static ProcessStep _addressStep(WidgetRef ref) {
    final process = _processOf(ref);
    final flow = _flow(ref);
    final beforePassword =
        flow.savesAddressInProcess && !flow.closesWithSession;
    return process.at(beforePassword ? process.total - 1 : process.total);
  }

  /// Paso de la clave: el ultimo si no hay domicilio o si el domicilio va
  /// antes (B-36); si no, el anterior al domicilio.
  static ProcessStep _passwordStep(WidgetRef ref) {
    final process = _processOf(ref);
    final last = !_asksAddress(ref) || _flow(ref).savesAddressInProcess;
    return process.at(last ? process.total : process.total - 1);
  }

  /// URL del fallo con [outcome].
  static String livenessResultPath(LivenessOutcome outcome) =>
      livenessResult.replaceFirst(':outcome', outcome.name);

  /// URL de confirmar [channel].
  static String confirmPath(RecoveryChannel channel) =>
      confirm.replaceFirst(':channel', channel.name);

  /// URL del dato nuevo de [channel].
  static String contactPath(
    RecoveryChannel channel, {
    required bool fromData,
  }) => Uri(
    path: contact.replaceFirst(':channel', channel.name),
    queryParameters: {if (fromData) fromDataParam: '1'},
  ).toString();

  /// URL del codigo del dato nuevo de [channel].
  static String contactCodePath(
    RecoveryChannel channel, {
    required bool fromData,
  }) => Uri(
    path: contactCode.replaceFirst(':channel', channel.name),
    queryParameters: {if (fromData) fromDataParam: '1'},
  ).toString();

  /// Construye las rutas.
  static List<RouteBase> build() => [
    GoRoute(path: root, builder: _introScreen),
    GoRoute(path: scan, builder: _scanScreen),
    GoRoute(path: pendingLookup, builder: _pendingLookupScreen),
    GoRoute(path: card, builder: _pendingCardScreen),
    GoRoute(path: liveness, builder: _consentScreen),
    GoRoute(path: livenessCapture, builder: _captureScreen),
    GoRoute(path: livenessResult, builder: _failureScreen),
    GoRoute(path: noAccount, builder: _noAccountScreen),
    GoRoute(path: alreadyActive, builder: _alreadyActiveScreen),
    GoRoute(path: withoutRif, builder: _withoutRifScreen),
    GoRoute(path: needsReactivation, builder: _needsReactivationScreen),
    GoRoute(path: data, builder: _dataScreen),
    GoRoute(path: confirm, builder: _confirmScreen),
    GoRoute(path: contact, builder: _contactScreen),
    GoRoute(path: contactCode, builder: _contactCodeScreen),
    GoRoute(path: password, builder: _passwordScreen),
    GoRoute(path: address, builder: _addressScreen),
    GoRoute(path: biometrics, builder: _biometricsScreen),
    GoRoute(path: done, builder: _doneScreen),
  ];

  static AccountRecoveryFlow _flow(WidgetRef ref) =>
      ref.read(accountRecoveryFlowProvider.notifier);

  static RecoveryChannel _channelOf(GoRouterState state) =>
      state.pathParameters['channel'] == RecoveryChannel.sms.name
      ? RecoveryChannel.sms
      : RecoveryChannel.email;

  static bool _fromData(GoRouterState state) =>
      state.uri.queryParameters[fromDataParam] == '1';

  /// Paso del encabezado de [channel]: el correo es parte de sus datos.
  static int _stepOf(RecoveryChannel channel) =>
      channel == RecoveryChannel.email ? 3 : 4;

  static ContactChannel _contactChannel(RecoveryChannel channel) =>
      channel == RecoveryChannel.email
      ? ContactChannel.email
      : ContactChannel.phone;

  /// La intro sigue en la pila cuando abrir manda de un modo al otro, y
  /// tiene que redibujarse con el modo nuevo: ver [_CurrentFlowBuilder].
  static Widget _introScreen(BuildContext context, GoRouterState state) =>
      _CurrentFlowBuilder(
        builder: (context, ref, flow) {
          final company = flow.company;
          if (company != null) {
            return _companyIdentityScreen(context, ref, flow, company);
          }
          if (flow.pending != null) {
            return RecoverDataIntroScreen(
              process: _processOf(ref),
              reactivating: true,
              pending: true,
              asksPassword: !_flow(ref).closesWithSession,
              asksAddress: _asksAddress(ref),
              // Su flecha es la salida del onboarding obligatorio: cierra la
              // sesion.
              onBack: leavePendingOnboarding(context, ref),
              onStart: () => unawaited(context.push(card)),
            );
          }
          return _recoverIntroScreen(context, ref, flow);
        },
      );

  /// Paso 1 de quien entra por una empresa (`rd-identidad-pj`): la cedula
  /// ya esta escrita, asi que no se pide ni se escanea, y sus datos van
  /// enmascarados hasta validar el rostro.
  static Widget _companyIdentityScreen(
    BuildContext context,
    WidgetRef ref,
    AccountRecoveryState flow,
    RecoveryForCompany company,
  ) => IdentityCardScreen(
    process: _companyProcess,
    requiresCaptcha: false,
    identity: IdentitySummary(
      fullName: maskName(company.holderName),
      username: maskRif(company.rif),
      nationality: flow.letter == 'E' ? 'Extranjera' : 'Venezolana',
      maskedIdNumber: maskIdNumber(flow.letter, flow.number),
      fullIdNumber: flow.serial,
      source: 'SENIAT',
      accountStatus: 'Activa',
    ),
    onBack: () => _leave(context, ref),
    // Sin «Reportar una discrepancia» mientras no haya servicio que reciba
    // el reporte: daba un numero de caso inventado.
    onSubmit: (_) async {
      unawaited(context.push(liveness));
      return null;
    },
  );

  /// Carga la cuenta de quien inicio sesion con el onboarding pendiente y
  /// arranca el flujo con su cedula.
  ///
  /// La identidad sale del padron (`GET /api/taxpayers/profile/me`), como en
  /// el onboarding de antes. La pagina no queda en la pila: la intro la
  /// reemplaza con `go`, y su flecha es la salida.
  static Widget _pendingLookupScreen(
    BuildContext context,
    GoRouterState state,
  ) => Consumer(
    builder: (context, ref, _) {
      final pending = ref.watch(accountRecoveryFlowProvider).pending;
      return AccountLookupScreen(
        fullName: pending?.holderName,
        username: pending?.username,
        onBack: leavePendingOnboarding(context, ref),
        onLoad: () => _loadPendingAccount(ref),
        onFinished: () => context.go(root),
      );
    },
  );

  /// Lee la cuenta del padron y arranca el modo pendiente. Devuelve el
  /// mensaje a mostrar si fallo.
  static Future<String?> _loadPendingAccount(WidgetRef ref) async {
    final username = switch (ref.read(authProvider).value) {
      AuthAuthenticated(:final user) => user.username,
      _ => '',
    };
    final profile = await ref.read(taxpayerProfileSourceProvider).me();
    final IdentitySummary? identity;
    switch (profile) {
      case Error(:final failure):
        return failure.message;
      case Success(:final value):
        identity = value.toIdentitySummary(username: username);
    }
    final document = identity == null
        ? null
        : IdentityDocument.tryParse(identity.fullIdNumber);
    if (identity == null || document == null || !document.isValid) {
      return _missingIdMessage;
    }
    final dash = document.serial.indexOf('-');
    _flow(ref).startPending(
      letter: document.serial.substring(0, dash),
      number: document.serial.substring(dash + 1),
      pending: RecoveryForPending(
        holderName: identity.fullName,
        username: username,
      ),
    );
    return null;
  }

  static const _missingIdMessage =
      'Tu cuenta no tiene una cédula registrada. Dirígete al canal asistido '
      'del SENIAT.';

  /// «Su cédula asociada a la cuenta» del onboarding pendiente: la cedula de
  /// la sesion, fija. Abre el proceso con la sesion, sin captcha (backend
  /// `8c9c4e8d`); con `USE_FAKE_AUTH`, con el captcha del recorrido simulado.
  ///
  /// Los rechazos de abrir se muestran aca y no en las pantallas de la
  /// reactivacion: quien tiene la sesion abierta no tiene a donde ir con
  /// "Volver al inicio de sesión".
  static Widget _pendingCardScreen(
    BuildContext context,
    GoRouterState state,
  ) => Consumer(
    builder: (context, ref, _) {
      final flow = ref.watch(accountRecoveryFlowProvider);
      final pending = flow.pending;
      // Solo pasa si el flujo se reinicio con esta pagina en la pila.
      if (pending == null) return const SizedBox.shrink();
      final withSession = _flow(ref).closesWithSession;
      return IdentityCardScreen(
        process: _processOf(ref),
        // El pendiente es una reactivacion: captcha por riesgo.
        requiresCaptcha: !withSession && ref.watch(captchaGateProvider),
        identity: IdentitySummary(
          fullName: pending.holderName,
          username: pending.username,
          nationality: flow.letter == 'E' ? 'Extranjera' : 'Venezolana',
          maskedIdNumber: maskIdNumber(flow.letter, flow.number),
          fullIdNumber: flow.serial,
          source: 'SENIAT',
          // El padron no informa el estado de la cuenta. Que el login haya
          // funcionado es lo que dice que esta activa.
          accountStatus: 'Activa',
        ),
        onBack: context.pop,
        // Sin «Reportar una discrepancia»: ver arriba.
        onSubmit: (captchaCode) async {
          final error = withSession
              ? await _flow(ref).openWithSession()
              : await _flow(ref).open(flow.letter, flow.number, captchaCode);
          if (error != null) return BannerFeedback(error);
          if (context.mounted) unawaited(context.push(liveness));
          return null;
        },
      );
    },
  );

  static Widget _recoverIntroScreen(
    BuildContext context,
    WidgetRef ref,
    AccountRecoveryState flow,
  ) => RecoverDataIntroScreen(
    process: _processOf(ref),
    reactivating: flow.reactivating,
    asksAddress: _asksAddress(ref),
    onBack: () => _leave(context, ref),
    onStart: () => unawaited(context.push(scan)),
  );

  static Widget _scanScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) {
          // Se observa el token: si el servidor deja de aceptarlo, la
          // pantalla vuelve a pedir el captcha con el aviso.
          ref.watch(
            accountRecoveryFlowProvider.select(
              (flow) => flow.companySessionToken,
            ),
          );
          final withCompany = _flow(ref).opensWithCompany;
          return CedulaScanScreen(
            process: _processOf(ref),
            onBack: context.pop,
            // La reactivacion y «Recuperar mis datos» lo piden solo cuando el
            // backend lo exige (`CaptchaGate`, captcha por riesgo).
            requiresCaptcha: !withCompany && ref.watch(captchaGateProvider),
            onContinue: (letter, number, captchaCode) async {
              final flow = _flow(ref);
              final error = withCompany
                  ? await flow.openForCompany(letter, number)
                  : await flow.open(letter, number, captchaCode);
              if (!context.mounted) return error;
              // Sin RIF o sin titular, o ya reactivada: no hay nada que
              // corregir en la cedula.
              final elsewhere = switch (flow.openRejection) {
                RecoveryRejection.documentNotFound => noAccount,
                RecoveryRejection.alreadyActive => alreadyActive,
                RecoveryRejection.needsReactivation => needsReactivation,
                _ => null,
              };
              if (elsewhere != null) {
                unawaited(context.push(elsewhere));
                return null;
              }
              if (error != null) return error;
              unawaited(context.push(liveness));
              return null;
            },
          );
        },
      );

  static Widget _consentScreen(
    BuildContext context,
    GoRouterState state,
  ) => Consumer(
    builder: (context, ref, _) => LivenessConsentScreen(
      process: _at(ref, 2, 1),
      title: _activates(ref) ? 'Confirma que eres tú' : 'Confirmación de datos',
      subtitle: _activates(ref)
          ? 'Con la cámara frontal comparamos tu rostro con el de tu '
                'cédula.'
          : 'Con la cámara frontal validaremos tu rostro con la cédula '
                'de identidad.',
      onBack: context.pop,
      // Una cedula de prueba del modo empresa no va al SAIME: el rostro
      // se da por validado y sigue con los datos de la demo.
      onStart: () =>
          ref.read(accountRecoveryFlowProvider).company?.simulatedPerson == null
          ? unawaited(context.push(livenessCapture))
          : unawaited(
              _afterLiveness(context, ref, LivenessOutcome.success),
            ),
      onSkipVerification:
          AppConfig.identityBypassIncluded && _flow(ref).usesProcess
          ? () => _skipLiveness(context, ref)
          : null,
    ),
  );

  /// "Saltar verificación" del flavor dev, en la reactivacion y en
  /// "Recuperar mis datos": fuerza la identidad del proceso y sigue igual que
  /// tras una captura aprobada.
  static Future<String?> _skipLiveness(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final error = await _flow(
      ref,
    ).forceIdentity(ref.read(identityBypassProvider));
    if (error != null || !context.mounted) return error;
    await _afterLiveness(context, ref, LivenessOutcome.success);
    return null;
  }

  static Widget _captureScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) {
          final flow = ref.read(accountRecoveryFlowProvider);
          return LivenessCaptureScreen(
            process: _at(ref, 2, 1),
            document: IdentityDocument.fromParts(
              nationality: flow.letter,
              number: flow.number,
            ),
            onBack: context.pop,
            onOpenSettings: () =>
                ref.read(permissionServiceProvider).openSystemSettings(),
            onVerified: (_) => _flow(ref).saimeVerified = true,
            verifier: _flow(ref).usesProcess
                ? _ProcessFaceVerifier(_flow(ref))
                : null,
            onOutcome: (outcome) =>
                unawaited(_afterLiveness(context, ref, outcome)),
          );
        },
      );

  /// El rostro aprobado busca a la persona. `pushReplacement`: la flecha no
  /// vuelve a una captura gastada.
  static Future<void> _afterLiveness(
    BuildContext context,
    WidgetRef ref,
    LivenessOutcome outcome,
  ) async {
    if (_restartIfExpired(context)) return;
    if (outcome != LivenessOutcome.success) {
      context.pushReplacement(livenessResultPath(outcome));
      return;
    }
    final lookup = await _flow(ref).findPerson();
    if (!context.mounted || _restartIfExpired(context)) return;
    context.pushReplacement(switch (lookup) {
      PersonLookup.found => data,
      PersonLookup.noAccount => noAccount,
      PersonLookup.failed => livenessResultPath(LivenessOutcome.unavailable),
    });
  }

  static Widget _failureScreen(BuildContext context, GoRouterState state) {
    final outcome = LivenessOutcome.values.firstWhere(
      (o) => o.name == state.pathParameters['outcome'],
      orElse: () => LivenessOutcome.failed,
    );
    return Consumer(
      builder: (context, ref, _) => LivenessFailureView(
        process: _at(ref, 2, 1),
        outcome: outcome,
        // En el proceso, un rostro rechazado o vencido cierra la referencia:
        // se vuelve a la cedula, que pide un captcha nuevo y reabre.
        onRetry: () =>
            _flow(ref).usesProcess && outcome == LivenessOutcome.failed
            ? Navigator.of(context).popUntil(_isCedula)
            : context.pushReplacement(livenessCapture),
        // Sin «Generar un reclamo» mientras no haya servicio que lo reciba:
        // daba un numero de caso inventado.
      ),
    );
  }

  static Widget _noAccountScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) {
          // Quien reactiva vuelve a lo de abajo («Recuperar mis datos» o la
          // cedula de «Activa tu cuenta», que crea la cuenta), y quien entra
          // por una empresa, a ella.
          final flow = ref.read(accountRecoveryFlowProvider);
          final reactivating = flow.reactivating || flow.company != null;
          return StepResultScreen.failure(
            process: _processOf(ref).completed,
            title: 'No encontramos tu cuenta',
            // En la recuperacion el servidor junta en este rechazo la cedula
            // sin cuenta, la de un funcionario y la cuenta inhabilitada.
            message: reactivating
                ? 'Esta cédula no tiene una cuenta digital. Créala con '
                      '**Activa tu cuenta**.'
                : 'No pudimos iniciar la recuperación con esta cédula. '
                      'Verifícala o dirígete al canal asistido.',
            actionLabel: reactivating ? 'Volver' : 'Volver al inicio de sesión',
            onAction: () => _leave(context, ref),
          );
        },
      );

  static Widget _alreadyActiveScreen(
    BuildContext context,
    GoRouterState state,
  ) => Consumer(
    builder: (context, ref, _) => AccountAlreadyActiveScreen(
      onSignIn: () => _leaveToLogin(context, ref),
      onRecoverAccess: () => _restartAs(context, ref, reactivating: false),
    ),
  );

  static Widget _withoutRifScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) =>
            CedulaWithoutRifScreen(onDone: () => _leaveToLogin(context, ref)),
      );

  static Widget _needsReactivationScreen(
    BuildContext context,
    GoRouterState state,
  ) => Consumer(
    builder: (context, ref, _) => StepResultScreen.failure(
      process: _processOf(ref).completed,
      title: 'Primero reactiva tu cuenta',
      message:
          'Para recuperar tus datos primero debes completar la inscripción '
          'con verificación de identidad.',
      actionLabel: 'Reactivar mi cuenta',
      // Desde una empresa el proceso abre con su sesion: sigue la intro de
      // ese modo. Si no, «Activa tu cuenta», como desde el login.
      onAction: () =>
          ref.read(accountRecoveryFlowProvider).companySessionToken != null
          ? _restartAs(context, ref, reactivating: true)
          : _toActivate(context, ref),
      secondaryActionLabel: 'Volver al inicio de sesión',
      onSecondaryAction: () => _leave(context, ref),
    ),
  );

  /// Deja «Recuperar mis datos» y abre «Activa tu cuenta» (SeniatApp 3), que
  /// decide el caso con la cedula: sin la intro ni el escaneo viejos de la
  /// reactivacion. Si ya estaba debajo, vuelve a ella.
  static void _toActivate(BuildContext context, WidgetRef ref) {
    final flow = _flow(ref);
    // El contexto es de una pagina que sale: el router se toma antes.
    final router = GoRouter.of(context);
    String? reached;
    Navigator.of(context).popUntil((route) {
      reached = route.settings.name;
      return reached == Routes.login ||
          reached == Routes.activate ||
          route.isFirst;
    });
    flow.reset();
    if (reached != Routes.activate) unawaited(router.push(Routes.activate));
  }

  /// Vuelve a la intro y empieza de cero en el otro modo. La intro sigue en
  /// la pila y se redibuja porque observa el flujo; el flujo se reinicia
  /// **despues** de sacarla al frente, que es cuando la intro acepta el
  /// estado nuevo ([_CurrentFlowBuilder]). Las paginas que salen leen el
  /// flujo con `read` y no se redibujan.
  static void _restartAs(
    BuildContext context,
    WidgetRef ref, {
    required bool reactivating,
  }) {
    final flow = _flow(ref);
    // El otro modo sigue entrando desde la misma empresa.
    final companySessionToken = ref
        .read(accountRecoveryFlowProvider)
        .companySessionToken;
    // El contexto es de una pagina que sale: el router y el navegador se
    // toman antes.
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    String? reached;
    navigator.popUntil((route) {
      reached = route.settings.name;
      return reached == root || reached == Routes.activate || route.isFirst;
    });
    flow.start(
      reactivating: reactivating,
      companySessionToken: companySessionToken,
    );
    if (reached == root) return;
    // Desde «Activa tu cuenta» no hay intro debajo: se abre la del otro modo.
    // Si termina con el usuario, cierra tambien la cedula para que llegue al
    // login, que es quien espera la respuesta de `/activate`.
    unawaited(
      router.push<String>(root).then((result) {
        if (result != null &&
            reached == Routes.activate &&
            navigator.mounted &&
            navigator.canPop()) {
          navigator.pop(result);
        }
      }),
    );
  }

  static Widget _dataScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) {
          final flow = ref.watch(accountRecoveryFlowProvider);
          final person = flow.person;
          // Solo pasa si el flujo se reinicio con esta pagina en la pila.
          if (person == null) return const SizedBox.shrink();
          // «Activa tu cuenta»: el caso, sin «Cambiar»; cada contacto se
          // cambia en su paso con «Uso otro correo/teléfono».
          if (_activates(ref)) {
            return ActivationCaseView(
              process: _processOf(ref).at(1),
              existingAccount: true,
              firstName: person.fullName,
              username: person.username,
              companies: person.companies,
              // Como el diseno (`nav.atras("activar")`): vuelve a la cedula,
              // no al rostro, que ya se gasto.
              onBack: () => Navigator.of(context).popUntil(_isCedula),
              onContinue: () => _continueSequence(context),
            );
          }
          return RecoveredDataScreen(
            process: _processOf(ref).at(3),
            person: person,
            verified: flow.verified,
            changed: flow.changed,
            onBack: context.pop,
            onChange: (channel) => unawaited(
              context.push(contactPath(channel, fromData: true)),
            ),
            onContinue: () => _continueSequence(context),
          );
        },
      );

  /// Sigue con el primer contacto sin confirmar, con el domicilio o con la
  /// clave.
  ///
  /// Con el domicilio del proceso (B-36) y los dos contactos confirmados va
  /// al domicilio, precargado; el onboarding pendiente con sesion cierra al
  /// confirmarlo ([_confirmAddress]). Si el domicilio ya quedo guardado (el
  /// cierre pidio otro contacto), sigue a la clave o cierra aca
  /// ([_closeWithSession]) y va a la huella.
  ///
  /// Toma el router y el contenedor antes de esperar la red: quien la llama
  /// puede ser la pantalla del codigo que se esta cerrando, y su `context` y
  /// su `ref` dejan de servir apenas termina la transicion. Un envio que
  /// respondia despues dejaba a la persona en "Sus datos" sin seguir.
  ///
  /// Un contacto que el proceso ya tiene confirmado no abre la pantalla del
  /// codigo: el envio lo marca y se sigue con el proximo.
  static Future<String?> _continueSequence(BuildContext context) async {
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    final container = ProviderScope.containerOf(context, listen: false);
    final flow = container.read(accountRecoveryFlowProvider.notifier);
    // El cierre que dice que falta un contacto se reintenta una sola vez,
    // despues de volver a pedirlos: si el proceso los da por confirmados y
    // el cierre insiste, no hay que girar para siempre.
    var closeRetried = false;
    for (;;) {
      final next = container.read(accountRecoveryFlowProvider).nextChannel;
      // B-36: el domicilio va antes de la clave y del cierre, precargado.
      // Ya guardado (el cierre pidio otro contacto), se sigue de largo.
      if (next == null && flow.savesAddressInProcess && !flow.addressSaved) {
        // La ruta muestra un cargador mientras precarga: `loadAddress` marca
        // el estado antes de su primera espera.
        final loading = flow.loadAddress();
        unawaited(router.push(address));
        await loading;
        if (flow.sessionExpired) {
          _backToCedula(navigator, overlay, flow.expiredText);
        }
        return null;
      }
      if (next == null && flow.closesWithSession) {
        final error = await _closeWithSession(container);
        if (flow.sessionExpired) {
          _backToCedula(navigator, overlay, flow.expiredText);
          return null;
        }
        if (error == null) {
          // Con el domicilio ya guardado en el proceso, sigue la huella.
          unawaited(
            router.push(flow.savesAddressInProcess ? biometrics : address),
          );
          return null;
        }
        final missing = container.read(accountRecoveryFlowProvider).nextChannel;
        if (missing == null || closeRetried) return error;
        closeRetried = true;
        continue;
      }
      if (next == null) {
        unawaited(router.push(password));
        return null;
      }
      // El padron no tiene ese dato: se escribe uno.
      if (flow.destinationOf(next).isEmpty) {
        unawaited(router.push(contactPath(next, fromData: false)));
        return null;
      }
      final error = await flow.sendCode(next);
      if (flow.sessionExpired) {
        _backToCedula(navigator, overlay, flow.expiredText);
        return null;
      }
      if (error != null) return error;
      final state = container.read(accountRecoveryFlowProvider);
      if (state.verified.contains(next)) continue;
      unawaited(router.push(confirmPath(next)));
      return null;
    }
  }

  /// Un contacto quedo confirmado: vuelve a sus datos y, si venia de la
  /// secuencia, sigue con lo que falte.
  static void _afterVerified(BuildContext context, {required bool fromData}) {
    final overlay = Overlay.of(context, rootOverlay: true);
    Navigator.of(context).popUntil(
      (route) => route.settings.name == data || route.isFirst,
    );
    if (fromData) return;
    // Sin pantalla que lo muestre, un error de la secuencia (el envio del
    // proximo codigo o el cierre) sale en un aviso: si no, la persona quedaba
    // en "Sus datos" sin saber por que no seguia.
    unawaited(() async {
      final error = await _continueSequence(context);
      if (error != null) {
        showAppToastIn(overlay, error, tone: AppToastTone.error);
      }
    }());
  }

  /// Cierra el onboarding pendiente sin clave y adopta la sesion nueva.
  ///
  /// Es lo de [_savePassword] sin la clave, sobre el contenedor: lo llama la
  /// secuencia, que no puede depender de un `ref` que se desmonta.
  static Future<String?> _closeWithSession(ProviderContainer container) async {
    final flow = container.read(accountRecoveryFlowProvider.notifier);
    final error = await flow.closeWithSession();
    if (error != null) return error;
    final person = container.read(accountRecoveryFlowProvider).person;
    if (person != null && person.rif.isNotEmpty) {
      // Sin esta marca, el login la mandaria a la actualizacion de datos.
      await container
          .read(appPreferencesProvider)
          .saveOnboardingCompleted(person.rif);
    }
    if (flow.takeSession() case final session?) {
      // Sigue siendo la misma cuenta, con la misma clave: el usuario que
      // recordaba el login no se olvida.
      await container
          .read(authProvider.notifier)
          .adoptSession(session, keepRemembered: true);
    }
    // Ya tenia la sesion del login: si el cierre no emitio una nueva, o no se
    // pudo adoptar, se sigue con esa.
    flow.hasSession = true;
    return null;
  }

  /// Si la sesion del proceso vencio, vuelve a la cedula con el aviso y
  /// devuelve `true`. Ahi el captcha abre otra: el token vencido no sirve para
  /// ningun paso, y quedarse mostrando el error dejaba a la persona sin salida
  /// a la vista.
  static bool _restartIfExpired(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);
    if (!container.read(accountRecoveryFlowProvider.notifier).sessionExpired) {
      return false;
    }
    _backToCedula(
      Navigator.of(context),
      Overlay.of(context, rootOverlay: true),
      container.read(accountRecoveryFlowProvider.notifier).expiredText,
    );
    return true;
  }

  /// La pagina donde se escribe la cedula: la del escaneo, la del
  /// onboarding pendiente o «Activa tu cuenta», que abre la reactivacion
  /// sin intro ni escaneo.
  static bool _isCedula(Route<dynamic> route) =>
      route.settings.name == scan ||
      route.settings.name == card ||
      route.settings.name == Routes.activate ||
      route.isFirst;

  /// Saca todo hasta la cedula —la del recorrido, o la fija del onboarding
  /// pendiente— y avisa por que.
  static void _backToCedula(
    NavigatorState navigator,
    OverlayState overlay,
    String message,
  ) {
    navigator.popUntil(_isCedula);
    showAppToastIn(overlay, message, tone: AppToastTone.warning);
  }

  static Future<OtpCheck> _checkCode(
    BuildContext context,
    WidgetRef ref,
    RecoveryChannel channel,
    String code, {
    bool isNewDestination = false,
  }) async {
    final flow = _flow(ref);
    final error = await flow.verifyCode(
      channel,
      code,
      isNewDestination: isNewDestination,
    );
    if (error == null) return const OtpAccepted();
    if (context.mounted && _restartIfExpired(context)) {
      return OtpRejected(error);
    }
    // En el proceso, con intentos por delante o sin respuesta del servidor
    // sirve el mismo codigo; si no, hay que pedir otro.
    return OtpRejected(
      error,
      needsNewCode: flow.usesProcess && !flow.canRetryCode(channel),
      retype: flow.usesProcess && flow.codeWasWrong,
      attemptsLeft: flow.sentCode(channel)?.attemptsLeft,
    );
  }

  /// Resultado de pedir otro codigo, con lo que dijo el servidor.
  static OtpResend _resent(
    AccountRecoveryFlow flow,
    RecoveryChannel channel,
    String? error,
  ) {
    if (error != null) {
      return OtpResendFailed(error, exhausted: flow.sendsExhausted);
    }
    final sent = flow.sentCode(channel);
    return OtpResent(
      expiresAt: sent?.expiresAt,
      attemptsLeft: sent?.attemptsLeft,
    );
  }

  /// Espera minima entre envios: el servidor responde 429 antes del minuto.
  /// El recorrido simulado no la tiene.
  static Duration _resendCooldown(WidgetRef ref) =>
      _flow(ref).usesProcess ? const Duration(seconds: 60) : Duration.zero;

  static Widget _confirmScreen(BuildContext context, GoRouterState state) {
    final channel = _channelOf(state);
    final isEmail = channel == RecoveryChannel.email;
    return Consumer(
      builder: (context, ref, _) {
        final destination = _flow(ref).destinationOf(channel);
        return OtpVerificationScreen(
          process: _at(ref, _stepOf(channel), _stepOf(channel) - 1),
          channel: _contactChannel(channel),
          destination: destination,
          verifiedValue: destination,
          title: isEmail ? 'Confirma tu correo' : 'Confirma tu teléfono',
          subtitle: isEmail
              ? 'Te enviamos un código a tu correo registrado $destination.'
              : 'Te enviamos un código por SMS a tu teléfono registrado '
                    '$destination.',
          resendLabel: 'Reenviar',
          changeLabel: isEmail ? 'Uso otro correo' : 'Uso otro teléfono',
          note: AppConfig.demoCodeIncluded && !_flow(ref).usesProcess
              ? _demoNote
              : null,
          attemptsLeft: _flow(ref).sentCode(channel)?.attemptsLeft,
          expiresAt: _flow(ref).sentCode(channel)?.expiresAt,
          resendCooldown: _resendCooldown(ref),
          onBack: context.pop,
          onChangeDestination: () => unawaited(
            context.push(contactPath(channel, fromData: false)),
          ),
          onResend: () async {
            final flow = _flow(ref);
            final error = await flow.sendCode(channel);
            if (error != null && context.mounted) _restartIfExpired(context);
            return _resent(flow, channel, error);
          },
          onSubmitCode: (code) => _checkCode(context, ref, channel, code),
          onVerified: () => _afterVerified(context, fromData: false),
        );
      },
    );
  }

  static Widget _contactScreen(BuildContext context, GoRouterState state) {
    final channel = _channelOf(state);
    final fromData = _fromData(state);
    return Consumer(
      builder: (context, ref, _) => ContactInputScreen(
        process: _at(ref, _stepOf(channel), _stepOf(channel) - 1),
        channel: _contactChannel(channel),
        onBack: context.pop,
        onSubmit: (value) async {
          final flow = _flow(ref);
          final error = await flow.sendCode(channel, newDestination: value);
          if (!context.mounted || _restartIfExpired(context)) return error;
          if (error != null) return error;
          // El proceso ya tiene ese dato confirmado: no se envio codigo.
          if (ref
              .read(accountRecoveryFlowProvider)
              .verified
              .contains(channel)) {
            _afterVerified(context, fromData: fromData);
            return null;
          }
          unawaited(context.push(contactCodePath(channel, fromData: fromData)));
          return null;
        },
      ),
    );
  }

  static Widget _contactCodeScreen(BuildContext context, GoRouterState state) {
    final channel = _channelOf(state);
    final fromData = _fromData(state);
    return Consumer(
      builder: (context, ref, _) {
        final destination =
            ref.watch(accountRecoveryFlowProvider).pendingDestination ?? '';
        return OtpVerificationScreen(
          process: _at(ref, _stepOf(channel), _stepOf(channel) - 1),
          channel: _contactChannel(channel),
          destination: destination,
          verifiedValue: destination,
          note: AppConfig.demoCodeIncluded && !_flow(ref).usesProcess
              ? _demoNote
              : null,
          attemptsLeft: _flow(ref).sentCode(channel)?.attemptsLeft,
          expiresAt: _flow(ref).sentCode(channel)?.expiresAt,
          resendCooldown: _resendCooldown(ref),
          onBack: context.pop,
          onChangeDestination: context.pop,
          onResend: () async {
            final flow = _flow(ref);
            final error = await flow.sendCode(
              channel,
              newDestination: destination,
            );
            if (error != null && context.mounted) _restartIfExpired(context);
            return _resent(flow, channel, error);
          },
          onSubmitCode: (code) => _checkCode(
            context,
            ref,
            channel,
            code,
            isNewDestination: true,
          ),
          onVerified: () => _afterVerified(context, fromData: fromData),
        );
      },
    );
  }

  static Widget _passwordScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) => RecoveryNewPasswordScreen(
          process: _passwordStep(ref),
          // Su usuario de siempre: lo trae la identidad (contrato propuesto),
          // nunca el RIF.
          username: ref.watch(accountRecoveryFlowProvider).person?.username,
          title: 'Crea tu clave nueva',
          subtitle: _activates(ref)
              ? 'Desde ahora entras con ella en la app y en el portal web.'
              : null,
          passwordLabel: 'Clave',
          actionLabel: _activates(ref) ? 'Guardar mi clave' : 'Guardar clave',
          // En el modo empresa la persona puede no haber tenido clave.
          previousStopsWorking:
              ref.watch(accountRecoveryFlowProvider).company == null,
          onBack: context.pop,
          onSubmit: (value) => _savePassword(context, ref, value),
          // Sin sesion no se puede escribir el domicilio ni guardar la
          // huella: la persona entra desde el login con su clave nueva. La
          // recuperacion no pide el domicilio: ver [_asksAddress].
          onSaved: () => unawaited(
            context.push(switch (_flow(ref)) {
              // El domicilio ya quedo guardado antes de la clave (B-36).
              final flow when flow.savesAddressInProcess =>
                flow.hasSession ? biometrics : done,
              final flow when flow.usesProcess && !flow.hasSession => done,
              _ when _asksAddress(ref) => address,
              _ => biometrics,
            }),
          ),
        ),
      );

  static Widget _addressScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) =>
            ref.watch(
              accountRecoveryFlowProvider.select(
                (flow) => flow.prefillingAddress,
              ),
            )
            ? const Scaffold(
                backgroundColor: AppColors.neutral50,
                body: Center(
                  child: SeniatLoadingView(
                    key: Key('address_prefilling'),
                    title: 'Buscando tu domicilio',
                    message: 'Un momento, por favor.',
                  ),
                ),
              )
            // El formulario lee el domicilio al montarse: se monta despues
            // de la precarga, ya con el.
            : AddressFormScreen(
                process: _addressStep(ref),
                address: ref.watch(accountRecoveryFlowProvider).address,
                catalogs: ref.read(addressCatalogRepositoryProvider),
                onBack: context.pop,
                onReview: _flow(ref).setAddress,
                onConfirm: (value) => _confirmAddress(context, value),
                onConfirmed: () => unawaited(
                  context.push(switch (_flow(ref)) {
                    // B-36: la reactivacion sigue con la clave; el pendiente ya
                    // cerro aca.
                    final flow
                        when flow.savesAddressInProcess &&
                            !flow.closesWithSession =>
                      password,
                    _ => biometrics,
                  }),
                ),
              ),
      );

  /// Guarda el domicilio y, en el onboarding pendiente con proceso, cierra
  /// despues: el cierre tiene que ver el domicilio ya guardado (B-36).
  /// Devuelve el error a mostrar en el formulario, o `null`.
  ///
  /// Si el cierre falla despues de guardar, reintentar vuelve a guardar el
  /// mismo domicilio, que es inocuo, y cierra otra vez. Con la sesion
  /// vencida vuelve a la cedula.
  static Future<String?> _confirmAddress(
    BuildContext context,
    FiscalAddress value,
  ) async {
    final navigator = Navigator.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    final container = ProviderScope.containerOf(context, listen: false);
    final flow = container.read(accountRecoveryFlowProvider.notifier);
    var error = await flow.saveAddress(value);
    if (error == null &&
        flow.savesAddressInProcess &&
        flow.closesWithSession &&
        !flow.hasSession) {
      error = await _closeWithSession(container);
      // El cierre pidio otra vez un contacto: reintentar el formulario no
      // lo arregla. Se vuelve a pedirlo y, como el domicilio ya quedo
      // guardado, la secuencia cierra sin pasar otra vez por aca.
      final missing = container.read(accountRecoveryFlowProvider).nextChannel;
      if (error != null &&
          !flow.sessionExpired &&
          missing != null &&
          context.mounted) {
        _afterVerified(context, fromData: false);
        return error;
      }
    }
    if (flow.sessionExpired) {
      _backToCedula(navigator, overlay, flow.expiredText);
      return flow.expiredText;
    }
    return error;
  }

  /// Usuario de la sesion abierta, duenio de la biometria que se registra.
  /// Espera a que auth lo resuelva; si no llega, el de la persona del flujo.
  static Future<String> _sessionUsername(WidgetRef ref) async {
    final fallback = ref.read(accountRecoveryFlowProvider).person?.username;
    try {
      return switch (await ref.read(authProvider.future)) {
        AuthAuthenticated(:final user) => user.username,
        _ => fallback ?? '',
      };
    } on Object {
      return fallback ?? '';
    }
  }

  static Widget _biometricsScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) => BiometricsScreen(
          // Con la clave que se acaba de guardar si la hay; la reactivacion
          // del onboarding pendiente cierra sin clave y la pide en la hoja.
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
            if (context.mounted) context.pushReplacement(done);
          }()),
        ),
      );

  static Widget _doneScreen(BuildContext context, GoRouterState state) =>
      Consumer(
        builder: (context, ref, _) {
          final flow = ref.watch(accountRecoveryFlowProvider);
          final person = flow.person;
          // Solo pasa si el flujo se reinicio con esta pagina en la pila.
          if (person == null) return const SizedBox.shrink();
          if (flow.pending != null) {
            return RecoverDataDoneScreen(
              process: _processOf(ref).completed,
              person: person,
              changed: flow.changed,
              createdPassword: !_flow(ref).closesWithSession,
              confirmedAddress: _asksAddress(ref),
              actionLabel: pendingOnboardingFinishLabel(ref),
              onFinish: () => unawaited(_finishPending(context, ref)),
            );
          }
          return RecoverDataDoneScreen(
            process: _processOf(ref).completed,
            person: person,
            changed: flow.changed,
            createdPassword: !_flow(ref).closesWithSession,
            // Sin sesion el proceso cierra en la clave y no pasa por el
            // domicilio: no se lo da por confirmado.
            confirmedAddress:
                _asksAddress(ref) &&
                (_flow(ref).savesAddressInProcess ||
                    !(_flow(ref).usesProcess && !_flow(ref).hasSession)),
            activation: _activates(ref),
            actionLabel: switch (flow.company?.linked) {
              true => 'Entrar a la empresa',
              false => 'Seguir con mi solicitud de acceso',
              null => 'Ir al inicio',
            },
            onFinish: () => _flow(ref).hasSession
                ? _enterHome(context, ref)
                : _leave(context, ref, result: person.username ?? person.rif),
          );
        },
      );

  /// Cierra el proceso con la clave y adopta la sesion que devuelve. Un
  /// reintento tras un fallo posterior no repite lo que ya se hizo.
  ///
  /// Los contactos que la persona cambio no se escriben aca: el cierre del
  /// proceso ya guarda los verificados (backend, 2026-11-09), y las rutas de
  /// tax-payer que los reescribian se retiraron el 2026-11-11.
  static Future<String?> _savePassword(
    BuildContext context,
    WidgetRef ref,
    String value,
  ) async {
    final flow = _flow(ref);
    final error = await flow.savePassword(value);
    if (context.mounted && _restartIfExpired(context)) return error;
    if (error != null &&
        flow.usesProcess &&
        ref.read(accountRecoveryFlowProvider).nextChannel != null &&
        context.mounted) {
      // El cierre dijo que falta un contacto y el flujo olvido los que creia
      // confirmados: se vuelven a pedir desde "Sus datos". Los que el proceso
      // ya tiene pasan sin codigo.
      _afterVerified(context, fromData: false);
      return error;
    }
    if (error != null || !flow.usesProcess) return error;

    final person = ref.read(accountRecoveryFlowProvider).person;
    // "Recuperar mis datos" no trae el RIF y no necesita la marca: solo
    // recupera quien ya completo la inscripcion, y su JWT ya lo dice.
    if (person != null && person.rif.isNotEmpty) {
      // Sin esta marca, el login la mandaria a la actualizacion de datos.
      await ref
          .read(appPreferencesProvider)
          .saveOnboardingCompleted(person.rif);
    }
    if (flow.takeSession() case final session?) {
      final failure = await ref
          .read(authProvider.notifier)
          .adoptSession(
            session,
          );
      flow.hasSession = failure == null;
    }
    // El onboarding pendiente ya tenia la sesion del login: si el cierre no
    // emitio una nueva, o no se pudo adoptar, se sigue con esa.
    if (ref.read(accountRecoveryFlowProvider).pending != null) {
      flow.hasSession = true;
    }
    // La clave nueva desactivo en el backend el equipo biometrico de la
    // cuenta: la llave de este telefono, si es suya, ya no abre nada. Se
    // olvida ahora y no solo si la persona vuelve a activarla.
    await ref.read(phoneLinkServiceProvider).forgetFor(
      switch (ref.read(authProvider).value) {
        AuthAuthenticated(:final user) => user.username,
        _ => person?.username,
      },
    );
    // La clave recien guardada es la de la cuenta de la sesion: registra la
    // biometria del ultimo paso sin pedirla otra vez (D1). Solo en memoria.
    if (flow.hasSession) {
      ref.read(pendingBiometricPasswordProvider).hold(value);
    }
    return null;
  }

  /// Termina con la sesion abierta: al Inicio, que pasa por el alta de
  /// avisos si hace falta. El flujo se limpia despues de salir.
  static void _enterHome(BuildContext context, WidgetRef ref) {
    final flow = _flow(ref);
    context.go(Routes.home);
    flow.reset();
  }

  /// Termina el onboarding pendiente con la misma salida que el wizard de
  /// antes: lo da por cumplido y va al Inicio, o vuelve a la empresa por la
  /// que entro. El flujo se limpia despues de salir.
  static Future<void> _finishPending(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final flow = _flow(ref);
    await finishPendingOnboarding(context, ref);
    flow.reset();
  }

  /// Sale del recorrido hasta el login, sin devolver nada.
  static void _leaveToLogin(BuildContext context, WidgetRef ref) {
    final flow = _flow(ref);
    Navigator.of(context).popUntil(
      (route) => route.settings.name == Routes.login || route.isFirst,
    );
    flow.reset();
  }

  /// Sale a lo que esta debajo de la raiz y le devuelve [result]. El flujo se
  /// limpia **despues** de sacar las paginas. Las que salen siguen dibujandose
  /// durante la animacion: las que leen el flujo con `read` no se enteran, y
  /// la intro ignora el reinicio porque ya no esta al frente.
  ///
  /// La reactivacion que se abrio desde «Activa tu cuenta» no tiene intro:
  /// vuelve a la cedula y, si termino con [result], cierra tambien la cedula
  /// para devolverselo al login.
  static void _leave(BuildContext context, WidgetRef ref, {String? result}) {
    final navigator = Navigator.of(context);
    final flow = _flow(ref);
    String? reached;
    navigator.popUntil((route) {
      reached = route.settings.name;
      return reached == root || reached == Routes.activate || route.isFirst;
    });
    final closesActivation = reached == Routes.activate && result != null;
    if (reached == root || closesActivation) {
      if (navigator.canPop()) navigator.pop(result);
    }
    flow.reset();
  }
}

/// La prueba de vida de la reactivacion: la transaccion se crea con la
/// referencia del proceso y el desenlace lo dice el proceso, no el SAIME.
///
/// Traduce las respuestas del proceso al modelo que entiende la captura. Un
/// rostro rechazado sale como `NotVerified`; los 409 de "aun no decide",
/// como una transaccion abierta, para que la captura siga preguntando.
class _ProcessFaceVerifier implements IdentityVerificationRepository {
  _ProcessFaceVerifier(this._flow);

  final AccountRecoveryFlow _flow;

  @override
  Future<Result<FaceVerification>> start(IdentityDocument document) async =>
      switch (await _flow.startFaceCheck()) {
        Success(:final value) => Success(
          _face(value, FaceVerificationStatus.created, 'Created', 'None'),
        ),
        Error(:final failure) => Error(failure),
      };

  @override
  Future<Result<FaceVerification>> status(String code) async =>
      switch (await _flow.checkIdentity()) {
        Success(value: IdentityConfirmed()) => Success(
          _face(code, FaceVerificationStatus.closed, 'Closed', 'Verified'),
        ),
        // Con `retakeResult` el proveedor pide otra captura: la pantalla la
        // ofrece enseguida, sobre la misma transaccion.
        Success(value: IdentityPending(:final retakeResult)) => Success(
          _face(
            code,
            FaceVerificationStatus.inProgress,
            'InProgress',
            retakeResult ?? 'None',
          ),
        ),
        Success(value: IdentityRejected()) => Success(
          _face(code, FaceVerificationStatus.closed, 'Closed', 'NotVerified'),
        ),
        Error(:final failure) => Error(failure),
      };

  static FaceVerification _face(
    String code,
    FaceVerificationStatus status,
    String rawStatus,
    String rawResult,
  ) => FaceVerification(
    code: code,
    status: status,
    result: FaceVerificationResult.fromName(rawResult),
    rawStatus: rawStatus,
    rawResult: rawResult,
  );
}

/// Construye con el estado del flujo **mientras la ruta esta al frente**.
///
/// La intro observa el flujo para cambiar de modo sin salir del recorrido
/// (`_restartAs`). Pero al salir, el flujo se reinicia mientras la pagina
/// todavia se anima hacia afuera, y redibujarla con el estado vacio la
/// mostraria por un instante en otro modo. Fuera del frente conserva lo
/// ultimo que mostro.
class _CurrentFlowBuilder extends ConsumerStatefulWidget {
  const _CurrentFlowBuilder({required this.builder});

  final Widget Function(
    BuildContext context,
    WidgetRef ref,
    AccountRecoveryState flow,
  )
  builder;

  @override
  ConsumerState<_CurrentFlowBuilder> createState() =>
      _CurrentFlowBuilderState();
}

class _CurrentFlowBuilderState extends ConsumerState<_CurrentFlowBuilder> {
  AccountRecoveryState? _shown;

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(accountRecoveryFlowProvider);
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    final shown = current || _shown == null ? flow : _shown!;
    _shown = shown;
    return widget.builder(context, ref, shown);
  }
}
