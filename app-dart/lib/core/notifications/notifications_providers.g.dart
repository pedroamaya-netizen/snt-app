// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notifications_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Cliente REST de notificaciones sobre el cliente HTTP principal.

@ProviderFor(notificationsApi)
final notificationsApiProvider = NotificationsApiProvider._();

/// Cliente REST de notificaciones sobre el cliente HTTP principal.

final class NotificationsApiProvider
    extends
        $FunctionalProvider<
          NotificationsApi,
          NotificationsApi,
          NotificationsApi
        >
    with $Provider<NotificationsApi> {
  /// Cliente REST de notificaciones sobre el cliente HTTP principal.
  NotificationsApiProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsApiProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsApiHash();

  @$internal
  @override
  $ProviderElement<NotificationsApi> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NotificationsApi create(Ref ref) {
    return notificationsApi(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationsApi value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationsApi>(value),
    );
  }
}

String _$notificationsApiHash() => r'9387759666d15a0c290143d9ff525a7982316b92';

/// Fuente de la bandeja: la real, o una vacia con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que la
/// fuente vacia no puede colarse fuera de `dev`.

@ProviderFor(notificationsSource)
final notificationsSourceProvider = NotificationsSourceProvider._();

/// Fuente de la bandeja: la real, o una vacia con `USE_FAKE_AUTH`.
///
/// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que la
/// fuente vacia no puede colarse fuera de `dev`.

final class NotificationsSourceProvider
    extends
        $FunctionalProvider<
          NotificationsSource,
          NotificationsSource,
          NotificationsSource
        >
    with $Provider<NotificationsSource> {
  /// Fuente de la bandeja: la real, o una vacia con `USE_FAKE_AUTH`.
  ///
  /// `AppConfig.useFakeAuth` ya cruza la bandera con el flavor, asi que la
  /// fuente vacia no puede colarse fuera de `dev`.
  NotificationsSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsSourceHash();

  @$internal
  @override
  $ProviderElement<NotificationsSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationsSource create(Ref ref) {
    return notificationsSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationsSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationsSource>(value),
    );
  }
}

String _$notificationsSourceHash() =>
    r'b2b3a7f2da0bc85bd09e8429bd95cc28cee1f942';

/// Stream en tiempo real, o `null` con `USE_FAKE_AUTH`: con el login falso no
/// hay un token que el backend acepte.

@ProviderFor(notificationsStream)
final notificationsStreamProvider = NotificationsStreamProvider._();

/// Stream en tiempo real, o `null` con `USE_FAKE_AUTH`: con el login falso no
/// hay un token que el backend acepte.

final class NotificationsStreamProvider
    extends
        $FunctionalProvider<
          NotificationsStream?,
          NotificationsStream?,
          NotificationsStream?
        >
    with $Provider<NotificationsStream?> {
  /// Stream en tiempo real, o `null` con `USE_FAKE_AUTH`: con el login falso no
  /// hay un token que el backend acepte.
  NotificationsStreamProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsStreamProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsStreamHash();

  @$internal
  @override
  $ProviderElement<NotificationsStream?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationsStream? create(Ref ref) {
    return notificationsStream(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationsStream? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationsStream?>(value),
    );
  }
}

String _$notificationsStreamHash() =>
    r'c02497e9714be52ea91dd021398bcbb0bbc78792';

/// El canal de [LiveArrivals] de la app.

@ProviderFor(liveArrivals)
final liveArrivalsProvider = LiveArrivalsProvider._();

/// El canal de [LiveArrivals] de la app.

final class LiveArrivalsProvider
    extends $FunctionalProvider<LiveArrivals, LiveArrivals, LiveArrivals>
    with $Provider<LiveArrivals> {
  /// El canal de [LiveArrivals] de la app.
  LiveArrivalsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveArrivalsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveArrivalsHash();

  @$internal
  @override
  $ProviderElement<LiveArrivals> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveArrivals create(Ref ref) {
    return liveArrivals(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveArrivals value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveArrivals>(value),
    );
  }
}

String _$liveArrivalsHash() => r'4d4a345a5d1dc7a699a0cf25c09b342115d3a44f';

/// Cuantos avisos quedan sin ver (`GET /api/notifications/unread-count`).
///
/// Lo leen la campana del Inicio y el encabezado del Centro, que tienen que
/// decir lo mismo. **Observa la identidad de la sesion**: la bandeja es la del
/// token, asi que cambiar de perfil o cerrar la sesion lo vuelve a pedir.

@ProviderFor(UnreadNotificationCount)
final unreadNotificationCountProvider = UnreadNotificationCountProvider._();

/// Cuantos avisos quedan sin ver (`GET /api/notifications/unread-count`).
///
/// Lo leen la campana del Inicio y el encabezado del Centro, que tienen que
/// decir lo mismo. **Observa la identidad de la sesion**: la bandeja es la del
/// token, asi que cambiar de perfil o cerrar la sesion lo vuelve a pedir.
final class UnreadNotificationCountProvider
    extends $AsyncNotifierProvider<UnreadNotificationCount, int> {
  /// Cuantos avisos quedan sin ver (`GET /api/notifications/unread-count`).
  ///
  /// Lo leen la campana del Inicio y el encabezado del Centro, que tienen que
  /// decir lo mismo. **Observa la identidad de la sesion**: la bandeja es la del
  /// token, asi que cambiar de perfil o cerrar la sesion lo vuelve a pedir.
  UnreadNotificationCountProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noAutoRetry,
        name: r'unreadNotificationCountProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unreadNotificationCountHash();

  @$internal
  @override
  UnreadNotificationCount create() => UnreadNotificationCount();
}

String _$unreadNotificationCountHash() =>
    r'f9a6f63d3889664f9ee10d5308d609a40c927079';

/// Cuantos avisos quedan sin ver (`GET /api/notifications/unread-count`).
///
/// Lo leen la campana del Inicio y el encabezado del Centro, que tienen que
/// decir lo mismo. **Observa la identidad de la sesion**: la bandeja es la del
/// token, asi que cambiar de perfil o cerrar la sesion lo vuelve a pedir.

abstract class _$UnreadNotificationCount extends $AsyncNotifier<int> {
  FutureOr<int> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<int>, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<int>, int>,
              AsyncValue<int>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// El contador para pintar: lo ultimo que se supo, o cero si todavia no se
/// sabe o fallo (por ejemplo, contra el mock de auth-service, que no tiene
/// `unread-count`).

@ProviderFor(unreadNotifications)
final unreadNotificationsProvider = UnreadNotificationsProvider._();

/// El contador para pintar: lo ultimo que se supo, o cero si todavia no se
/// sabe o fallo (por ejemplo, contra el mock de auth-service, que no tiene
/// `unread-count`).

final class UnreadNotificationsProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// El contador para pintar: lo ultimo que se supo, o cero si todavia no se
  /// sabe o fallo (por ejemplo, contra el mock de auth-service, que no tiene
  /// `unread-count`).
  UnreadNotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unreadNotificationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unreadNotificationsHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return unreadNotifications(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$unreadNotificationsHash() =>
    r'4bfac0432855443160d47b30fcfcf9fb3b7ec6a9';

/// Una bandeja paginada del Centro, con sus filtros.
///
/// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
/// construir y las siguientes con [loadMore]. Los avisos que llegan por el
/// stream se suman arriba si pasan el filtro.

@ProviderFor(NotificationInbox)
final notificationInboxProvider = NotificationInboxFamily._();

/// Una bandeja paginada del Centro, con sus filtros.
///
/// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
/// construir y las siguientes con [loadMore]. Los avisos que llegan por el
/// stream se suman arriba si pasan el filtro.
final class NotificationInboxProvider
    extends $AsyncNotifierProvider<NotificationInbox, InboxPage> {
  /// Una bandeja paginada del Centro, con sus filtros.
  ///
  /// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
  /// construir y las siguientes con [loadMore]. Los avisos que llegan por el
  /// stream se suman arriba si pasan el filtro.
  NotificationInboxProvider._({
    required NotificationInboxFamily super.from,
    required InboxFilter super.argument,
  }) : super(
         retry: _noAutoRetry,
         name: r'notificationInboxProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$notificationInboxHash();

  @override
  String toString() {
    return r'notificationInboxProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  NotificationInbox create() => NotificationInbox();

  @override
  bool operator ==(Object other) {
    return other is NotificationInboxProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$notificationInboxHash() => r'db7255e941998432ea70d287c48f6077fc0a468f';

/// Una bandeja paginada del Centro, con sus filtros.
///
/// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
/// construir y las siguientes con [loadMore]. Los avisos que llegan por el
/// stream se suman arriba si pasan el filtro.

final class NotificationInboxFamily extends $Family
    with
        $ClassFamilyOverride<
          NotificationInbox,
          AsyncValue<InboxPage>,
          InboxPage,
          FutureOr<InboxPage>,
          InboxFilter
        > {
  NotificationInboxFamily._()
    : super(
        retry: _noAutoRetry,
        name: r'notificationInboxProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Una bandeja paginada del Centro, con sus filtros.
  ///
  /// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
  /// construir y las siguientes con [loadMore]. Los avisos que llegan por el
  /// stream se suman arriba si pasan el filtro.

  NotificationInboxProvider call(InboxFilter filter) =>
      NotificationInboxProvider._(argument: filter, from: this);

  @override
  String toString() => r'notificationInboxProvider';
}

/// Una bandeja paginada del Centro, con sus filtros.
///
/// Se pide por paginas de [NotificationsSource.pageSize]: la primera al
/// construir y las siguientes con [loadMore]. Los avisos que llegan por el
/// stream se suman arriba si pasan el filtro.

abstract class _$NotificationInbox extends $AsyncNotifier<InboxPage> {
  late final _$args = ref.$arg as InboxFilter;
  InboxFilter get filter => _$args;

  FutureOr<InboxPage> build(InboxFilter filter);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<InboxPage>, InboxPage>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<InboxPage>, InboxPage>,
              AsyncValue<InboxPage>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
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

@ProviderFor(NotificationsLive)
final notificationsLiveProvider = NotificationsLiveProvider._();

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
final class NotificationsLiveProvider
    extends $NotifierProvider<NotificationsLive, LiveStatus> {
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
  NotificationsLiveProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsLiveProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsLiveHash();

  @$internal
  @override
  NotificationsLive create() => NotificationsLive();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveStatus>(value),
    );
  }
}

String _$notificationsLiveHash() => r'5440cac5f1a13421274e605a083bc30bf410020c';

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

abstract class _$NotificationsLive extends $Notifier<LiveStatus> {
  LiveStatus build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<LiveStatus, LiveStatus>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LiveStatus, LiveStatus>,
              LiveStatus,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
