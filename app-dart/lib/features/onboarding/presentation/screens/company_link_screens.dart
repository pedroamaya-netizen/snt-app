import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/outcome_view.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/onboarding/domain/entities/company_access.dart';
import 'package:seniat/features/onboarding/domain/entities/legal_onboarding.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_card.dart';
import 'package:seniat/features/onboarding/presentation/widgets/company_centered_result.dart';

/// Vincula a la persona y activa la empresa, y dice como termino.
///
/// Arranca sola al montarse. Un [ActivationFailed] se queda en pantalla con
/// el motivo, "Reintentar" y la salida [onExit]; cualquier otro resultado lo
/// resuelve el router con [onOutcome].
class CompanyActivationScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyActivationScreen({
    required this.run,
    required this.onOutcome,
    super.key,
    this.onExit,
  });

  /// Vincula y activa.
  final Future<ActivationOutcome> Function() run;

  /// Recibe todo resultado que no sea un fallo reintentable.
  final ValueChanged<ActivationOutcome> onOutcome;

  /// Sale del flujo desde un fallo. La ruta se abre con `go`, sin pila ni
  /// flecha: sin esto, un fallo que no se arregla reintentando (el acceso
  /// sin aprobar) deja a la persona sin salida.
  final VoidCallback? onExit;

  @override
  State<CompanyActivationScreen> createState() =>
      _CompanyActivationScreenState();
}

class _CompanyActivationScreenState extends State<CompanyActivationScreen> {
  String? _failure;

  @override
  void initState() {
    super.initState();
    // Despues del primer frame: [CompanyActivationScreen.run] escribe en el
    // estado del flujo, y Riverpod no deja modificar un provider mientras
    // el arbol se construye.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    setState(() => _failure = null);
    final outcome = await widget.run();
    if (!mounted) return;
    if (outcome case ActivationFailed(:final failure)) {
      setState(() => _failure = failure.message);
      return;
    }
    widget.onOutcome(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    if (failure == null) {
      return const PopScope(
        canPop: false,
        child: SeniatLoadingView(
          title: 'Activando la empresa',
          message: 'Asociándote a la empresa y activándola ante el SENIAT…',
          fullScreen: true,
        ),
      );
    }
    return CompanyCenteredResult(
      children: [
        InfoBanner.error(message: failure),
        AppButton.primary(
          key: const Key('company_activation_retry'),
          label: 'Reintentar',
          onPressed: _start,
        ),
        if (widget.onExit case final onExit?)
          AppButton.ghost(
            key: const Key('company_activation_exit'),
            label: 'Ir a mi inicio',
            onPressed: onExit,
          ),
      ],
    );
  }
}

/// Pregunta como esta la persona respecto a la empresa, despues de su login
/// en el camino A.
///
/// Arranca sola al montarse. Un fallo se queda en pantalla con el motivo,
/// "Reintentar" y la salida [onExit]: nunca se resuelve como "sin vinculo",
/// que mandaria a solicitar acceso por error. La respuesta la decide el
/// router con [onResolved]. Sin `PopScope`: es una consulta, irse no deja
/// nada a medias.
class CompanyAccessStandingScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyAccessStandingScreen({
    required this.run,
    required this.onResolved,
    super.key,
    this.onExit,
  });

  /// Consulta el vinculo.
  final Future<Result<CompanyStanding>> Function() run;

  /// Recibe la respuesta.
  final ValueChanged<CompanyStanding> onResolved;

  /// Sale del flujo desde un fallo. La ruta se abre con `go`, sin pila ni
  /// flecha: sin esto, un fallo que no se arregla reintentando (la cuenta
  /// de otra persona, una red caida) deja a la persona sin salida.
  final VoidCallback? onExit;

  @override
  State<CompanyAccessStandingScreen> createState() =>
      _CompanyAccessStandingScreenState();
}

class _CompanyAccessStandingScreenState
    extends State<CompanyAccessStandingScreen> {
  String? _failure;

  @override
  void initState() {
    super.initState();
    // Despues del primer frame: [CompanyAccessStandingScreen.run] escribe en
    // el estado del flujo, y Riverpod no deja modificar un provider mientras
    // el arbol se construye.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    setState(() => _failure = null);
    final result = await widget.run();
    if (!mounted) return;
    switch (result) {
      case Success(:final value):
        widget.onResolved(value);
      case Error(:final failure):
        setState(() => _failure = failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    if (failure == null) {
      return const SeniatLoadingView(
        title: 'Consultando tu acceso',
        message: 'Revisando tu vínculo con la empresa…',
        fullScreen: true,
      );
    }
    return CompanyCenteredResult(
      children: [
        InfoBanner.error(message: failure),
        AppButton.primary(
          key: const Key('company_access_standing_retry'),
          label: 'Reintentar',
          onPressed: _start,
        ),
        if (widget.onExit case final onExit?)
          AppButton.ghost(
            key: const Key('company_access_standing_exit'),
            label: 'Ir a mi inicio',
            onPressed: onExit,
          ),
      ],
    );
  }
}

/// La empresa del camino B ya esta en la base nueva: no se puede inscribir
/// de nuevo.
///
/// - Activada (`empresa-ya-activa` del prototipo v3): no hay nada que
///   hacer. La persona ya inicio sesion en este recorrido, asi que la salida
///   es el Inicio de la app, no otro login.
/// - Registrada sin activar ([onGoToCompanyAccess] no nulo): se activa con
///   el usuario y la clave de la empresa, por el camino A. La inscripcion la
///   rechazaria con «La empresa existe» (decision de Ezequiel, 2026-11-17).
class CompanyAlreadyRegisteredScreen extends StatelessWidget {
  /// Crea la pantalla.
  const CompanyAlreadyRegisteredScreen({
    required this.rif,
    required this.onGoHome,
    super.key,
    this.onBack,
    this.onGoToCompanyAccess,
    this.onSignIn,
  });

  /// RIF escrito. La razon social no se muestra: la persona no probo que
  /// pertenezca a la empresa.
  final String rif;

  /// Sale del flujo al Inicio de la app.
  final VoidCallback onGoHome;

  /// Vuelve a buscar otro RIF.
  final VoidCallback? onBack;

  /// Lleva al acceso con el usuario de la empresa (camino A). Con valor, la
  /// pantalla dice que la empresa esta registrada pero sin activar.
  final VoidCallback? onGoToCompanyAccess;

  /// Con valor, la empresa activada se detecto al buscar el RIF (PRO-02),
  /// antes de que nadie inicie sesion: la salida es **Iniciar sesión** con
  /// el usuario de la empresa, no el Inicio de la app.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final toCompanyAccess = onGoToCompanyAccess;
    final signIn = onSignIn;
    if (signIn != null) {
      return CompanyCenteredResult(
        children: [
          const OutcomeView(
            tone: OutcomeTone.info,
            icon: LucideIcons.building2,
            title: 'Esta cuenta ya está activa',
            message:
                'La empresa ya fue activada en SeniatApp. No necesitas '
                'activarla de nuevo: inicia sesión con el usuario y la clave '
                'de la empresa.',
          ),
          CompanyCard(rif: rif),
          AppButton.primary(
            key: const Key('company_already_registered_sign_in'),
            label: 'Iniciar sesión',
            showArrow: true,
            onPressed: signIn,
          ),
          if (onBack != null)
            AppButton.ghost(
              key: const Key('company_already_registered_back'),
              label: 'Volver',
              onPressed: onBack,
            ),
        ],
      );
    }
    return CompanyCenteredResult(
      children: [
        if (toCompanyAccess == null)
          const OutcomeView(
            tone: OutcomeTone.info,
            icon: LucideIcons.building2,
            title: 'Esta cuenta ya está activa',
            message:
                // Sin «inicia sesión»: la persona ya entro en este recorrido
                // y la salida es el Inicio de la app.
                'La empresa ya fue activada en SeniatApp. No necesitas '
                'activarla de nuevo.',
          )
        else
          const OutcomeView(
            tone: OutcomeTone.info,
            icon: LucideIcons.building2,
            title: 'Esta empresa ya está registrada en el SENIAT',
            message:
                'Para activarla en SeniatApp, ingresa con el usuario y la '
                'clave de la empresa.',
          ),
        CompanyCard(rif: rif),
        if (toCompanyAccess != null) ...[
          AppButton.primary(
            key: const Key('company_already_registered_company_access'),
            label: 'Ingresar con el usuario de la empresa',
            showArrow: true,
            onPressed: toCompanyAccess,
          ),
          AppButton.secondary(
            key: const Key('company_already_registered_home'),
            label: 'Ir al inicio',
            onPressed: onGoHome,
          ),
        ] else
          AppButton.primary(
            key: const Key('company_already_registered_home'),
            label: 'Ir al inicio',
            showArrow: true,
            onPressed: onGoHome,
          ),
        if (onBack != null)
          AppButton.ghost(
            key: const Key('company_already_registered_back'),
            label: 'Volver',
            onPressed: onBack,
          ),
      ],
    );
  }
}

/// Espera mientras el backend inscribe la empresa nueva.
///
/// La inscripcion tarda varias decenas de segundos. Arranca sola al
/// montarse y le pasa el resultado al router. No tiene flecha atras: irse no
/// cancela la inscripcion, y reenviarla mientras corre da el aviso de que ya
/// hay una en curso. No bloquea el gesto con `PopScope`: tambien bloquearia
/// el `pop` del router que vuelve al resumen.
class CompanyInscriptionScreen extends StatefulWidget {
  /// Crea la pantalla.
  const CompanyInscriptionScreen({
    required this.run,
    required this.onOutcome,
    super.key,
  });

  /// Inscribe y espera.
  final Future<InscriptionOutcome> Function() run;

  /// Recibe el resultado.
  final ValueChanged<InscriptionOutcome> onOutcome;

  @override
  State<CompanyInscriptionScreen> createState() =>
      _CompanyInscriptionScreenState();
}

class _CompanyInscriptionScreenState extends State<CompanyInscriptionScreen> {
  @override
  void initState() {
    super.initState();
    // Despues del primer frame: la inscripcion limpia el error anterior del
    // estado antes de su primer `await`, y Riverpod no deja modificar un
    // provider mientras el arbol se construye.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    final outcome = await widget.run();
    if (mounted) widget.onOutcome(outcome);
  }

  @override
  Widget build(BuildContext context) => const SeniatLoadingView(
    title: 'Inscribiendo la empresa…',
    message: 'Puede tardar hasta un minuto. No cierres la app.',
    fullScreen: true,
  );
}
