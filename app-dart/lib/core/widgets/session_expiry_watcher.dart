import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/session/session_end.dart';
import 'package:seniat/core/session/session_expiry.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/idle_warning_sheet.dart';
import 'package:seniat/core/widgets/session_closing_overlay.dart';

/// Avisa antes de que la sesion venza, la cierra al vencer y explica por que
/// se cerro (fase 4 del token opaco, Ezequiel 2026-12-04).
///
/// Mira el reloj contra [SessionExpiry]:
/// - **«¿Sigues ahí?»** [SessionExpiry.idleWarningBefore] antes de vencer por
///   inactividad, con «Seguir conectado» (`GET /api/auth/session/status`) y
///   «Cerrar sesión». No aparece cuando la inactividad ya esta acotada por el
///   tope de 8 horas: renovarla no serviria.
/// - **Aviso del tope** [SessionExpiry.absoluteWarningBefore] antes de las 8
///   horas, una vez por sesion.
/// - **Cierre al vencer**, sin esperar a que una request reciba 401: con
///   [SessionController.expire] y el motivo.
/// - **El motivo** de un cierre que la persona no eligio, como aviso
///   emergente sobre el login, cuando termina «Cerrando sesión».
///
/// En segundo plano no corre nada: los temporizadores no son confiables ahi.
/// Al volver a primer plano compara el reloj y, si ya vencio, cierra sin
/// pedir nada a la red.
///
/// Va **una sola vez**, en el `builder` de `MaterialApp`, por encima del
/// `Navigator`: [navigator] le da donde abrir la hoja y el aviso.
class SessionExpiryWatcher extends ConsumerStatefulWidget {
  /// Crea el vigilante sobre [child].
  const SessionExpiryWatcher({
    required this.navigator,
    required this.child,
    this.now,
    super.key,
  });

  /// El `Navigator` raiz de la app, o `null` si todavia no existe.
  final NavigatorState? Function() navigator;

  /// La app.
  final Widget child;

  /// Reloj. Solo para los tests.
  final DateTime Function()? now;

  @override
  ConsumerState<SessionExpiryWatcher> createState() =>
      _SessionExpiryWatcherState();
}

class _SessionExpiryWatcherState extends ConsumerState<SessionExpiryWatcher> {
  late final SessionController _session;
  late final SessionExpiry _expiry;
  late final Listenable _changes;
  Timer? _timer;
  bool _sheetOpen = false;
  bool _absoluteWarned = false;
  bool _wasAuthenticated = false;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _session = ref.read(sessionControllerProvider)..addListener(_onSession);
    _expiry = ref.read(sessionExpiryProvider)..addListener(_evaluate);
    _changes = Listenable.merge([_session, _expiry]);
    _wasAuthenticated = _session.status == SessionStatus.authenticated;
    ref.listenManual(appForegroundProvider, (_, _) => _evaluate());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _session.removeListener(_onSession);
    _expiry.removeListener(_evaluate);
    super.dispose();
  }

  void _onSession() {
    final authenticated = _session.status == SessionStatus.authenticated;
    if (_wasAuthenticated && !authenticated) {
      if (_session.takeLastEnd() case final end?) _announce(end);
    }
    _wasAuthenticated = authenticated;
    _evaluate();
  }

  /// Decide que corresponde ahora y programa la proxima revision.
  void _evaluate() {
    _timer?.cancel();
    _timer = null;
    if (!mounted) return;
    final deadlines = _expiry.deadlines;
    if (deadlines == null) _absoluteWarned = false;
    if (deadlines == null ||
        _session.status != SessionStatus.authenticated ||
        _session.isClosing ||
        !ref.read(appForegroundProvider)) {
      return;
    }

    final now = _now();
    if (!now.isBefore(deadlines.idleAt)) {
      unawaited(_session.expire(deadlines.endReason));
      return;
    }

    final absoluteWarnAt = deadlines.absoluteAt.subtract(
      SessionExpiry.absoluteWarningBefore,
    );
    if (!_absoluteWarned && !now.isBefore(absoluteWarnAt)) {
      _absoluteWarned = true;
      _warnTimeLimit(deadlines.absoluteAt.difference(now));
    }

    final idleWarnAt = deadlines.idleAt.subtract(
      SessionExpiry.idleWarningBefore,
    );
    if (_inIdleWarning(now)) _openSheet();

    final upcoming = [
      idleWarnAt,
      deadlines.idleAt,
      absoluteWarnAt,
    ].where((at) => at.isAfter(now));
    final next = upcoming.reduce((a, b) => a.isBefore(b) ? a : b);
    _timer = Timer(next.difference(now), _evaluate);
  }

  /// `true` si corresponde «¿Sigues ahí?» en [now].
  bool _inIdleWarning(DateTime now) {
    final deadlines = _expiry.deadlines;
    if (deadlines == null || !deadlines.idleExtendable) return false;
    if (_session.status != SessionStatus.authenticated || _session.isClosing) {
      return false;
    }
    final left = deadlines.idleAt.difference(now);
    return left > Duration.zero && left <= SessionExpiry.idleWarningBefore;
  }

  void _openSheet() {
    if (_sheetOpen) return;
    final context = widget.navigator()?.overlay?.context;
    if (context == null) return;
    _sheetOpen = true;
    unawaited(
      showIdleWarningSheet(
        context,
        remaining: () {
          final idleAt = _expiry.deadlines?.idleAt;
          return idleAt == null ? Duration.zero : idleAt.difference(_now());
        },
        stillWarning: () => _inIdleWarning(_now()),
        changes: _changes,
        onStay: ref.read(sessionKeepAliveProvider),
        onLeave: () => unawaited(_session.logout()),
      ).whenComplete(() => _sheetOpen = false),
    );
  }

  void _warnTimeLimit(Duration left) {
    final overlay = widget.navigator()?.overlay;
    if (overlay == null) return;
    final minutes = (left.inSeconds / 60).ceil();
    showAppToastIn(
      overlay,
      'Tu sesión se cerrará pronto',
      text:
          'Llega a su límite de 8 horas en $minutes min. Guarda lo que '
          'estés haciendo.',
      tone: AppToastTone.warning,
    );
  }

  /// Muestra el motivo cuando ya se fue «Cerrando sesión»: antes quedaria
  /// tapado.
  void _announce(SessionEnd end) {
    unawaited(
      Future<void>.delayed(SessionClosingOverlay.exit, () {
        final overlay = widget.navigator()?.overlay;
        if (!mounted || overlay == null) return;
        showAppToastIn(
          overlay,
          end.title,
          text: end.message,
          tone: AppToastTone.warning,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
