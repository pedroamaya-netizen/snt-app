import 'dart:async';
import 'dart:math' as math;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/lifecycle/app_foreground.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/inbox_page.dart';
import 'package:seniat/core/notifications/notifications_api.dart';
import 'package:seniat/core/notifications/notifications_source.dart';
import 'package:seniat/core/notifications/notifications_stream.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';

part 'notifications_providers.g.dart';

/// Desactiva el reintento automatico de Riverpod.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Cliente REST de notificaciones sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
NotificationsApi notificationsApi(Ref ref) =>
    NotificationsApi(ref.watch(dioProvider));

/// Fuente de la bandeja: la real, o una vacia con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que la
/// fuente vacia no puede colarse fuera de `dev`.
@Riverpod(keepAlive: true)
NotificationsSource notificationsSource(Ref ref) => AppConfig.useFakeAuth
    ? const EmptyNotificationsSource()
    : ApiNotificationsSource(ref.watch(notificationsApiProvider));

/// Stream en tiempo real, o `null` con `USE_FAKE_AUTH`: con el login falso no
/// hay un token que el backend acepte.
@Riverpod(keepAlive: true)
NotificationsStream? notificationsStream(Ref ref) => AppConfig.useFakeAuth
    ? null
    : DioNotificationsStream(ref.watch(dioProvider));

/// Avisos que llegan por el stream, para las bandejas abiertas.
///
/// Es un canal aparte y no un metodo de [NotificationsLive] para que las
/// bandejas no dependan del stream: [NotificationsLive] las invalida en un
/// `resync`, y Riverpod 3 no deja que un provider toque a otro que depende de
/// el.
class LiveArrivals {
  final _controller = StreamController<InboxNotification>.broadcast();

  /// Los avisos nuevos.
  Stream<InboxNotification> get stream => _controller.stream;

  /// Publica [notification].
  void add(InboxNotification notification) => _controller.add(notification);

  /// Cierra el canal.
  Future<void> close() => _controller.close();
}

/// El canal de [LiveArrivals] de la app.
@Riverpod(keepAlive: true)
LiveArrivals liveArrivals(Ref ref) {
  final arrivals = LiveArrivals();
  ref.onDispose(arrivals.close);
  return arrivals;
}

/// `true` si hay una sesion iniciada.
bool _authenticated(Ref ref) =>
    ref.read(sessionControllerProvider).status == SessionStatus.authenticated;

/// Cuantos avisos quedan sin ver (`GET /api/notifications/unread-count`).
///
/// Lo leen la campana del Inicio y el encabezado del Centro, que tienen que
/// decir lo mismo. **Observa la identidad de la sesion**: la bandeja es la del
/// token, asi que cambiar de perfil o cerrar la sesion lo vuelve a pedir.
@Riverpod(keepAlive: true, retry: _noAutoRetry)
class UnreadNotificationCount extends _$UnreadNotificationCount {
  /// Pide el contador.
  @override
  Future<int> build() async {
    ref.watch(sessionTaxpayerProvider);
    if (!_authenticated(ref)) return 0;
    return switch (await ref.watch(notificationsSourceProvider).unreadCount()) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Suma [delta] a lo que se sabe, sin bajar de cero. Es lo que hace la app
  /// al marcar un aviso, sin volver a preguntar.
  void adjust(int delta) {
    final current = state.value;
    if (current == null || state.isLoading) return;
    state = AsyncData(math.max(0, current + delta));
  }

  /// Deja el contador en cero: se marco la bandeja entera.
  void clear() => state = const AsyncData(0);
}

/// El contador para pintar: lo ultimo que se supo, o cero si todavia no se
/// sabe o fallo (por ejemplo, contra el mock de auth-service, que no tiene
/// `unread-count`).
@riverpod
int unreadNotifications(Ref ref) =>
    ref.watch(unreadNotificationCountProvider).value ?? 0;

/// Una bandeja paginada del Centro, con sus filtros.
///
/// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
/// construir y las siguientes con [loadMore]. Los avisos que llegan por el
/// stream se suman arriba si pasan el filtro.
@Riverpod(retry: _noAutoRetry)
class NotificationInbox extends _$NotificationInbox {
  /// Carga la primera pagina de la bandeja con [filter].
  @override
  Future<InboxPage> build(InboxFilter filter) async {
    ref.watch(sessionTaxpayerProvider);
    final arrivals = ref.watch(liveArrivalsProvider).stream.listen(_arrived);
    ref.onDispose(arrivals.cancel);
    if (!_authenticated(ref)) {
      return const InboxPage(items: [], nextPage: 0, hasMore: false);
    }
    final source = ref.watch(notificationsSourceProvider);
    return switch (await source.page(filter, page: 0)) {
      Success(:final value) => InboxPage(
        items: value,
        nextPage: 1,
        hasMore: value.length >= NotificationsSource.pageSize,
      ),
      Error(:final failure) => throw FailureException(failure),
    };
  }

  /// Pide la pagina siguiente, si la hay y no se esta pidiendo ya.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    state = AsyncData(
      current.copyWith(loadingMore: true, moreError: () => null),
    );
    final result = await ref
        .read(notificationsSourceProvider)
        .page(filter, page: current.nextPage);
    // Una recarga (resync, otro perfil) en el medio manda sobre esta pagina.
    if (!ref.mounted || state.isLoading) return;
    final latest = state.value ?? current;
    state = AsyncData(switch (result) {
      Success(:final value) => latest.copyWith(
        items: _merge(latest.items, value),
        nextPage: current.nextPage + 1,
        hasMore: value.length >= NotificationsSource.pageSize,
        loadingMore: false,
      ),
      Error(:final failure) => latest.copyWith(
        loadingMore: false,
        moreError: () => failure,
      ),
    });
  }

  /// Marca como visto el aviso [id]. Se ve leido enseguida; si el servidor
  /// no lo acepta, vuelve a verse sin leer.
  Future<void> markViewed(String id) async {
    final current = state.value;
    final notification = current?.items.where((n) => n.id == id).firstOrNull;
    if (notification == null || notification.isRead) return;

    _replace(id, (n) => n.copyWith(viewedAt: DateTime.now().toUtc()));
    final result = await ref.read(notificationsSourceProvider).markViewed(id);
    if (!ref.mounted) return;
    switch (result) {
      case Success():
        ref.read(unreadNotificationCountProvider.notifier).adjust(-1);
      case Error():
        _replace(id, (n) => n.copyWith(viewedAt: null));
    }
  }

  /// Marca como vistos todos los avisos. Devuelve el fallo, o `null` si salio
  /// bien, para que la pantalla lo diga.
  Future<Failure?> markAllViewed() async {
    final result = await ref.read(notificationsSourceProvider).markAllViewed();
    if (!ref.mounted) return null;
    switch (result) {
      case Success():
        ref.read(unreadNotificationCountProvider.notifier).clear();
        if (filter.unreadOnly) {
          ref.invalidateSelf();
        } else if (state.value case final current?) {
          final now = DateTime.now().toUtc();
          state = AsyncData(
            current.copyWith(
              items: [
                for (final n in current.items)
                  n.copyWith(viewedAt: n.viewedAt ?? now),
              ],
            ),
          );
        }
        return null;
      case Error(:final failure):
        return failure;
    }
  }

  void _arrived(InboxNotification notification) {
    final current = state.value;
    if (current == null || state.isLoading) return;
    final known = current.items.any((n) => n.id == notification.id);
    if (!known && !filter.matches(notification)) return;
    state = AsyncData(
      current.copyWith(items: _merge([notification], current.items)),
    );
  }

  void _replace(
    String id,
    InboxNotification Function(InboxNotification) change,
  ) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        items: current.items
            .map((n) => n.id == id ? change(n) : n)
            .toList(growable: false),
      ),
    );
  }

  /// [first] y [second] sin repetidos (gana el de [first]), mas nuevos
  /// primero. Una pagina puede repetir avisos de la anterior si llegaron
  /// otros en el medio.
  static List<InboxNotification> _merge(
    List<InboxNotification> first,
    List<InboxNotification> second,
  ) {
    final seen = <String>{};
    return List<InboxNotification>.unmodifiable(
      <InboxNotification>[
        for (final n in [...first, ...second])
          if (seen.add(n.id)) n,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }
}

/// En que esta la conexion en tiempo real.
enum LiveStatus {
  /// Sin conexion porque no corresponde: sin sesion, en segundo plano o con
  /// `USE_FAKE_AUTH`.
  idle,

  /// Conectando.
  connecting,

  /// Conectada.
  open,

  /// Esperando para reconectar.
  waiting,

  /// El servidor cerro la sesion (`session-closed`). No se reconecta.
  closed,

  /// Otro stream de la misma sesion desalojo a este (`replaced`). Se
  /// reconecta solo por una accion de la persona: [NotificationsLive.resume].
  replaced,

  /// El servidor rechazo el token (401 o 403). Reintentar no lo arregla.
  failed,
}

/// Mantiene abierto el stream de la bandeja mientras haya sesion y la app
/// este en primer plano (`docs/notificaciones-mobile.md`, «Stream en tiempo
/// real»).
///
/// - Cada cambio de sesion, de identidad o de primer plano vuelve a construir
///   el provider: se corta la conexion y se abre otra, sin `Last-Event-ID`.
///   El servidor responde con `resync` y la bandeja se recarga por REST.
/// - Reconecta solo cuando el servidor cierra (a los 30 minutos) o la red
///   falla, con `Last-Event-ID` y la espera que sugiere `retry`, mas larga
///   tras fallos seguidos.
/// - Descarta los avisos repetidos por `id`: el servidor reenvia algunos al
///   reconectar.
@Riverpod(keepAlive: true)
class NotificationsLive extends _$NotificationsLive {
  /// Espera antes de reconectar si el servidor no sugirio otra.
  static const defaultRetry = Duration(seconds: 5);

  /// Espera maxima entre intentos fallidos.
  static const maxBackoff = Duration(minutes: 5);

  /// Cuantos `id` recientes se recuerdan para descartar repetidos.
  static const seenLimit = 500;

  /// Espera antes de volver a pedir el contador tras avisos nuevos: un
  /// reenvio trae varios seguidos y basta una sola consulta.
  static const countDebounce = Duration(milliseconds: 500);

  NotificationsStream? _client;
  StreamSubscription<LiveSignal>? _subscription;
  Timer? _reconnect;
  Timer? _countRefresh;
  String? _lastEventId;
  final _seen = <String>{};
  Duration _retry = defaultRetry;
  int _failures = 0;
  bool _active = false;
  bool _disposed = false;

  /// Decide si conectar.
  @override
  LiveStatus build() {
    final session = ref.watch(sessionControllerProvider);
    final status = session.status;
    final epoch = session.identityEpoch;
    void onSession() {
      if (session.status != status || session.identityEpoch != epoch) {
        ref.invalidateSelf();
      }
    }

    session.addListener(onSession);
    ref.onDispose(() {
      _disposed = true;
      session.removeListener(onSession);
      _cancel();
    });

    _disposed = false;
    _lastEventId = null;
    _seen.clear();
    _retry = defaultRetry;
    _failures = 0;
    _client = ref.watch(notificationsStreamProvider);
    _active =
        _client != null &&
        ref.watch(appForegroundProvider) &&
        status == SessionStatus.authenticated;
    if (!_active) return LiveStatus.idle;

    // No se puede cambiar `state` dentro de `build`.
    _reconnect = Timer(Duration.zero, _connect);
    return LiveStatus.connecting;
  }

  /// Vuelve a conectar tras un `replaced` o un rechazo, por una accion de la
  /// persona (abrir el Centro). En cualquier otro estado no hace nada.
  void resume() {
    if (!_active ||
        (state != LiveStatus.replaced && state != LiveStatus.failed)) {
      return;
    }
    _failures = 0;
    _connect();
  }

  void _connect() {
    final client = _client;
    if (_disposed || client == null) return;
    _cancel();
    state = LiveStatus.connecting;
    _subscription = client
        .connect(lastEventId: _lastEventId)
        .listen(
          _onSignal,
          onError: _onError,
          onDone: _onDone,
          cancelOnError: true,
        );
  }

  void _onSignal(LiveSignal signal) {
    if (_disposed) return;
    if (state != LiveStatus.open) state = LiveStatus.open;
    _failures = 0;
    switch (signal) {
      case LiveRetry(:final delay):
        _retry = delay;
      case LiveResync():
        ref
          ..invalidate(unreadNotificationCountProvider)
          ..invalidate(notificationInboxProvider);
      case LiveNotification(:final notification, :final eventId):
        _lastEventId = eventId ?? notification.id;
        if (!_seen.add(notification.id)) return;
        if (_seen.length > seenLimit) _seen.remove(_seen.first);
        ref.read(liveArrivalsProvider).add(notification);
        _countRefresh?.cancel();
        _countRefresh = Timer(
          countDebounce,
          () => ref.invalidate(unreadNotificationCountProvider),
        );
      case LiveSessionClosed():
        _stop(LiveStatus.closed);
      case LiveReplaced():
        _stop(LiveStatus.replaced);
    }
  }

  void _onError(Object error) {
    if (_disposed) return;
    _subscription = null;
    if (failureOf(error) is UnauthorizedFailure) {
      _stop(LiveStatus.failed);
      return;
    }
    _failures++;
    final backoff = defaultRetry * math.pow(2, _failures - 1).toInt();
    _schedule(
      backoff > maxBackoff ? maxBackoff : (backoff > _retry ? backoff : _retry),
    );
  }

  void _onDone() {
    if (_disposed) return;
    _subscription = null;
    // Un `session-closed` o `replaced` cierra la conexion despues de avisar:
    // no se reconecta.
    if (state == LiveStatus.closed || state == LiveStatus.replaced) return;
    _schedule(_retry);
  }

  void _schedule(Duration delay) {
    _reconnect?.cancel();
    state = LiveStatus.waiting;
    _reconnect = Timer(delay, _connect);
  }

  void _stop(LiveStatus status) {
    _cancel();
    state = status;
  }

  void _cancel() {
    _reconnect?.cancel();
    _reconnect = null;
    _countRefresh?.cancel();
    _countRefresh = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}
