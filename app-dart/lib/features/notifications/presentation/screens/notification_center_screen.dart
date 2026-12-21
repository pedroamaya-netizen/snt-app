import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/format/count_in_words.dart';
import 'package:seniat/core/notifications/inbox_filter.dart';
import 'package:seniat/core/notifications/inbox_notification.dart';
import 'package:seniat/core/notifications/inbox_page.dart';
import 'package:seniat/core/notifications/notification_target.dart';
import 'package:seniat/core/notifications/notifications_providers.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/session/session_controller.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/empty_state_view.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/search_filters.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/features/notifications/presentation/notification_format.dart';
import 'package:seniat/features/notifications/presentation/widgets/notification_sheet.dart';

/// El Centro de notificaciones: las `Notificaciones` del prototipo v3, sobre
/// la bandeja de `notifications-service`.
///
/// - El buscador y los filtros («Sin leer» y las categorias del diseño) los
///   aplica el servidor: cada cambio pide otra bandeja, por paginas que se
///   cargan al llegar al final de la lista.
/// - Abrir un aviso lo marca como visto; «Marcar todas» marca la bandeja
///   entera. Los avisos que llegan por el stream aparecen arriba solos.
/// - «Ir a la pantalla» sale del `target` del aviso, si la app tiene esa
///   pantalla para el perfil activo ([canOpenTarget]).
///
/// Una notificacion push llega con [initialNotificationId], que abre su hoja
/// si esta en la primera pagina.
class NotificationCenterScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const NotificationCenterScreen({
    super.key,
    this.onBack,
    this.initialNotificationId,
    this.clock,
    this.onTarget,
    this.canOpenTarget,
  });

  /// Vuelve a donde estaba.
  final VoidCallback? onBack;

  /// Aviso que se abre al terminar de cargar.
  final String? initialNotificationId;

  /// Hora actual, para agrupar por fecha. `DateTime.now` si es `null`; los
  /// tests la fijan.
  final DateTime Function()? clock;

  /// Abre la pantalla de un aviso. El router decide la ruta.
  final ValueChanged<NotificationTarget>? onTarget;

  /// Si hay pantalla para [NotificationTarget] con el perfil activo. Sin
  /// esto, ningun aviso ofrece «Ir a la pantalla».
  final bool Function(NotificationTarget)? canOpenTarget;

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  /// Espera tras la ultima tecla antes de buscar: una consulta por palabra,
  /// no por letra.
  static const _searchDebounce = Duration(milliseconds: 400);

  /// Cuanto falta para el final de la lista cuando se pide la pagina
  /// siguiente.
  static const _loadMoreExtent = 400.0;

  final _search = TextEditingController();
  Timer? _debounce;
  InboxFilter _filter = InboxFilter.none;

  /// Si ya se atendio [NotificationCenterScreen.initialNotificationId]: cada
  /// cambio de datos reconstruye la pantalla y no debe apilar otra hoja.
  bool _openedInitial = false;

  /// Si el aviso pedido no esta en la lista: sin decirlo, quien toco la
  /// notificacion veria avisos que no son los que toco.
  bool _initialMissing = false;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    // La campana pudo contar hace rato. Al entrar se pregunta de nuevo, y si
    // el stream estaba detenido por otro dispositivo (`replaced`), entrar al
    // Centro es la accion de la persona que lo reabre.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(unreadNotificationCountProvider);
      if (ref.exists(notificationsLiveProvider)) {
        ref.read(notificationsLiveProvider.notifier).resume();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  NotificationInbox get _inbox =>
      ref.read(notificationInboxProvider(_filter).notifier);

  void _setFilter(InboxFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      _searchDebounce,
      () => _setFilter(_filter.copyWith(query: text)),
    );
  }

  void _onQuickFilter(String key) {
    if (key == 'unread') {
      _setFilter(_filter.copyWith(unreadOnly: !_filter.unreadOnly));
    } else {
      _setFilter(
        _filter.copyWith(category: () => _filter.category == key ? null : key),
      );
    }
  }

  void _clearFilters() {
    _debounce?.cancel();
    _search.clear();
    _setFilter(InboxFilter.none);
  }

  Future<void> _markAll() async {
    final failure = await _inbox.markAllViewed();
    if (failure == null || !mounted) return;
    showAppToast(
      context,
      'No pudimos marcar tus notificaciones',
      text: failure.message,
      tone: AppToastTone.error,
    );
  }

  NotificationTarget? _targetOf(InboxNotification notification) {
    final target = NotificationTarget.fromCode(notification.target);
    if (target == null || widget.onTarget == null) return null;
    return (widget.canOpenTarget?.call(target) ?? false) ? target : null;
  }

  Future<void> _open(InboxNotification notification) {
    unawaited(_inbox.markViewed(notification.id));
    final target = _targetOf(notification);
    return showNotificationSheet(
      context,
      notification: notification,
      onTarget: target == null ? null : () => widget.onTarget!(target),
    );
  }

  void _openInitial(List<InboxNotification> all) {
    final id = widget.initialNotificationId;
    if (id == null || _openedInitial) return;
    _openedInitial = true;
    final notification = all.where((n) => n.id == id).firstOrNull;
    _initialMissing = notification == null;
    if (notification == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_open(notification));
    });
  }

  bool _onScroll(ScrollNotification notification, InboxPage? page) {
    if (page != null &&
        page.hasMore &&
        !page.loadingMore &&
        page.moreError == null &&
        notification.metrics.axis == Axis.vertical &&
        notification.metrics.extentAfter < _loadMoreExtent) {
      unawaited(_inbox.loadMore());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(notificationInboxProvider(_filter));
    final unread = ref.watch(unreadNotificationCountProvider).value;

    // Un error solo se muestra si no hay una recarga en curso; mientras
    // recarga se sigue viendo lo ultimo que se supo (Riverpod 3 conserva el
    // valor anterior incluso en el AsyncError).
    final failed = inbox.hasError && !inbox.isLoading;
    final page = failed ? null : inbox.value;

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) => _onScroll(notification, page),
      child: InternalScaffold(
        title: 'Notificaciones',
        subtitle: unread == null
            ? null
            : '${countInWords(unread, feminine: true)} sin leer',
        onBack: widget.onBack,
        // Con tope de ancho: con la letra grande en un telefono chico el
        // enlace pasa a dos lineas en vez de empujar al titulo fuera.
        action: (unread ?? 0) > 0
            ? ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: AppTextLink(
                  key: const Key('notifications_mark_all'),
                  label: 'Marcar todas',
                  onPressed: () => unawaited(_markAll()),
                ),
              )
            : null,
        children: [
          AppSearchBar(
            controller: _search,
            onChanged: _onSearch,
            fieldKey: 'notifications_search',
            hint: 'Buscar notificaciones',
          ),
          QuickFilterRow(
            keyPrefix: 'notifications_filter_',
            options: [
              (key: 'unread', label: 'Sin leer', selected: _filter.unreadOnly),
              for (final category in notificationFilterCategories)
                (
                  key: category,
                  label: notificationCategoryLabel(category),
                  selected: _filter.category == category,
                ),
            ],
            onTap: _onQuickFilter,
          ),
          if (!_filter.isEmpty)
            ResultsLine(
              count: page == null || page.hasMore ? null : page.items.length,
              onClear: _clearFilters,
              clearKey: const Key('notifications_clear_filters'),
            ),
          ...switch ((failed, page)) {
            (true, _) => _error(inbox.error!),
            (_, null) => const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                child: Center(child: SeniatLoader(width: 72)),
              ),
            ],
            (_, final InboxPage page) => _list(page),
          },
        ],
      ),
    );
  }

  List<Widget> _error(Object error) {
    final failure = failureOf(error);
    // Un 401 ya cerro la sesion en el interceptor. Lo que llega aqui como
    // `UnauthorizedFailure` con la sesion abierta es un 403: el token no
    // tiene permiso para leer avisos, y reintentar no lo arregla.
    final forbidden =
        failure is UnauthorizedFailure &&
        ref.read(sessionControllerProvider).status ==
            SessionStatus.authenticated;
    return [
      EmptyStateView(
        icon: LucideIcons.cloudOff,
        iconColor: AppColors.error,
        title: 'No pudimos cargar tus notificaciones',
        message: forbidden
            ? 'Tu sesión no tiene acceso a las notificaciones. Inicia '
                  'sesión de nuevo.'
            : failure.message,
      ),
      if (forbidden)
        AppButton.primary(
          key: const Key('notifications_sign_in_button'),
          label: 'Iniciar sesión de nuevo',
          onPressed: () =>
              unawaited(ref.read(sessionControllerProvider).forceLogout()),
        )
      else
        AppButton.primary(
          key: const Key('notifications_retry_button'),
          label: 'Reintentar',
          onPressed: () => ref.invalidate(notificationInboxProvider(_filter)),
        ),
    ];
  }

  List<Widget> _list(InboxPage page) {
    final all = page.items;
    if (_filter.isEmpty) _openInitial(all);
    final now = _now;

    return [
      if (_initialMissing)
        const InfoBanner.info(
          key: Key('notification_not_found'),
          title: 'No encontramos ese aviso.',
          message: 'Puede que ya no esté disponible.',
        ),
      for (final period in NotificationPeriod.values)
        if (all
                .where((n) => NotificationPeriod.of(n.createdAt, now) == period)
                .toList()
            case final group when group.isNotEmpty)
          TabSection(
            title: period.label,
            child: GroupedList(
              rows: [
                for (final notification in group)
                  _NotificationRow(
                    key: Key('notification_card_${notification.id}'),
                    notification: notification,
                    time: notificationTime(notification.createdAt, now),
                    onTap: () => unawaited(_open(notification)),
                  ),
              ],
            ),
          ),
      if (page.loadingMore)
        const Padding(
          key: Key('notifications_loading_more'),
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: SeniatLoader(width: 48)),
        )
      else if (page.moreError case final failure?) ...[
        InfoBanner.error(
          key: const Key('notifications_more_error'),
          title: 'No pudimos cargar más notificaciones.',
          message: failure.message,
        ),
        AppButton.secondary(
          key: const Key('notifications_more_retry'),
          label: 'Reintentar',
          onPressed: () => unawaited(_inbox.loadMore()),
        ),
      ],
      if (all.isEmpty)
        if (_filter.isEmpty)
          const EmptyStateView(
            icon: LucideIcons.bell,
            iconColor: AppColors.textSecondary,
            title: 'Sin notificaciones',
            message: 'No hay mensajes en esta categoría.',
          )
        else ...[
          const EmptyStateView(
            icon: LucideIcons.search,
            iconColor: AppColors.textSecondary,
            title: 'No hay notificaciones con estos filtros',
          ),
          AppButton.secondary(
            key: const Key('notifications_clear_empty'),
            label: 'Limpiar filtros',
            onPressed: _clearFilters,
          ),
        ],
    ];
  }
}

/// Fila de un aviso: icono, titulo en negrita si no se ha leido, hora a la
/// derecha y punto rojo de «Sin leer».
class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.notification,
    required this.time,
    required this.onTap,
    super.key,
  });

  final InboxNotification notification;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final read = notification.isRead;

    return Material(
      color: AppColors.surfaceWhite,
      child: InkWell(
        onTap: onTap,
        highlightColor: AppColors.neutral50,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: notificationBadgeIcon(notification),
                solid: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          notification.title,
                          style: AppTypography.optionTitle.copyWith(
                            fontWeight: read
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                        Text(time, style: AppTypography.cardDescription),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardDescription,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  label: read ? null : 'Sin leer',
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: read ? Colors.transparent : AppColors.error,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox.square(dimension: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
