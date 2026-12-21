import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_bottom_sheet.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/app_text_link.dart';
import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/profile/domain/entities/active_session.dart';
import 'package:seniat/features/profile/presentation/active_sessions_notifier.dart';

/// «Dispositivos y sesiones»: el `perfil-sesiones` del diseño, con lo que da
/// el backend (`docs/sessions-devices-mobile.md`).
///
/// Arriba, los avisos de dispositivo nuevo sin responder («¿Fuiste tú?»);
/// debajo, las sesiones abiertas con «Actual» o «Cerrar». Sin la ciudad ni
/// «Últimos accesos» del diseño: el backend no los da (decision de Ezequiel,
/// 2026-11-26).
///
/// «No soy yo» en el aviso de este mismo telefono pide confirmar y cierra la
/// sesion actual: entonces llama a [onSignedOut].
class ActiveSessionsScreen extends ConsumerStatefulWidget {
  /// Crea la pantalla.
  const ActiveSessionsScreen({
    super.key,
    this.onBack,
    this.onChangePassword,
    this.onSignedOut,
    this.clock = DateTime.now,
  });

  /// Vuelve atras.
  final VoidCallback? onBack;

  /// Abre el cambio de clave.
  final VoidCallback? onChangePassword;

  /// El servidor cerro la sesion de este telefono: hay que volver al login.
  final VoidCallback? onSignedOut;

  /// De donde sale "hoy" para las fechas. Los tests lo fijan.
  final DateTime Function() clock;

  /// Texto de la alerta: hay a lo sumo una sesion por canal.
  static const oneSessionPerChannel =
      'Tu cuenta puede tener una sesión abierta en la app y una en la web. '
      'Si inicias sesión en otro teléfono o navegador, la anterior se cierra.';

  @override
  ConsumerState<ActiveSessionsScreen> createState() =>
      _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends ConsumerState<ActiveSessionsScreen> {
  /// `sid` con una accion en curso: sus botones esperan.
  String? _busy;

  ActiveSessions get _notifier => ref.read(activeSessionsProvider.notifier);

  Future<void> _close(ActiveSession session) async {
    setState(() => _busy = session.sid);
    final error = await _notifier.close(session.sid);
    if (!mounted) return;
    setState(() => _busy = null);
    if (error == null) {
      showAppToast(context, 'Sesión cerrada');
    } else {
      showAppToast(context, error, tone: AppToastTone.error);
    }
  }

  Future<void> _answer(SessionNotice notice, {required bool recognized}) async {
    final overview = ref.read(activeSessionsProvider).value;
    final thisPhone = overview?.isThisPhone(notice) ?? false;
    if (!recognized && thisPhone && !await _confirmThisPhone()) return;
    if (!mounted) return;

    setState(() => _busy = notice.sid);
    final answer = await _notifier.answer(notice, recognized: recognized);
    if (!mounted) return;
    setState(() => _busy = null);
    switch (answer) {
      case NoticeFailed(:final message):
        showAppToast(context, message, tone: AppToastTone.error);
      case NoticeAnswered(closedThisPhone: true):
        widget.onSignedOut?.call();
      case NoticeAnswered() when recognized:
        showAppToast(
          context,
          'Gracias por confirmar',
          text: 'El inicio de sesión queda como reconocido.',
        );
      case NoticeAnswered():
        showAppToast(
          context,
          'Cerramos ese inicio de sesión',
          text: 'Cambia tu clave para que nadie más pueda entrar.',
          tone: AppToastTone.warning,
        );
        widget.onChangePassword?.call();
    }
  }

  Future<bool> _confirmThisPhone() async {
    final confirmed = await showAppBottomSheet<bool>(
      context,
      title: '¿Cerrar la sesión en este teléfono?',
      footer: Builder(
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.error(
              key: const Key('sessions_confirm_sign_out'),
              label: 'Cerrar sesión',
              onPressed: () => Navigator.of(sheet).pop(true),
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.secondary(
              key: const Key('sessions_cancel_sign_out'),
              label: 'Cancelar',
              onPressed: () => Navigator.of(sheet).pop(false),
            ),
          ],
        ),
      ),
      child: const Text(
        'Este aviso es del inicio de sesión de este mismo teléfono. Si no '
        'fuiste tú, cerraremos la sesión aquí y tendrás que entrar otra vez. '
        'Después cambia tu clave.',
        style: AppTypography.cardDescription,
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(activeSessionsProvider);
    final now = widget.clock();

    return InternalScaffold(
      title: 'Dispositivos y sesiones',
      subtitle: 'Dónde está abierta tu cuenta.',
      onBack: widget.onBack,
      children: switch (state) {
        AsyncValue(:final value?) => [
          if (state.hasError)
            InfoBanner.error(message: failureOf(state.error!).message),
          if (value.notices.isNotEmpty)
            TabSection(
              key: const Key('sessions_notices'),
              title: '¿Fuiste tú?',
              child: Column(
                children: [
                  for (final notice in value.notices) ...[
                    _NoticeCard(
                      notice: notice,
                      thisPhone: value.isThisPhone(notice),
                      now: now,
                      busy: _busy == notice.sid,
                      enabled: _busy == null,
                      onAnswer: (recognized) => unawaited(
                        _answer(notice, recognized: recognized),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          TabSection(
            key: const Key('sessions_active'),
            title: 'Sesiones activas',
            child: GroupedList(
              rows: [
                for (final session in value.sessions)
                  ListRow(
                    key: Key('sessions_row_${session.sid}'),
                    icon: _iconOf(session.channel),
                    title: session.device?.name ?? 'Dispositivo desconocido',
                    description: _describe(
                      os: session.device?.os,
                      channel: session.channel,
                      at: session.signedInAt,
                      now: now,
                    ),
                    trailing: session.current
                        ? const StatusTag(
                            label: 'Actual',
                            tone: StatusTone.success,
                          )
                        : AppButton.destructiveGhost(
                            key: Key('sessions_close_${session.sid}'),
                            label: 'Cerrar',
                            expanded: false,
                            size: AppButtonSize.sm,
                            isLoading: _busy == session.sid,
                            onPressed: _busy == null
                                ? () => unawaited(_close(session))
                                : null,
                          ),
                  ),
              ],
            ),
          ),
          const InfoBanner.info(
            message: ActiveSessionsScreen.oneSessionPerChannel,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                '¿No reconoces un acceso?',
                style: AppTypography.cardDescription,
              ),
              AppTextLink(
                key: const Key('sessions_change_password'),
                label: 'Cambia tu clave',
                onPressed: widget.onChangePassword,
              ),
            ],
          ),
        ],
        AsyncError(:final error) => [
          InfoBanner.error(
            title: 'No pudimos cargar tus sesiones',
            message: failureOf(error).message,
          ),
          AppButton.secondary(
            key: const Key('sessions_retry'),
            label: 'Reintentar',
            icon: LucideIcons.refreshCw,
            onPressed: () => ref.invalidate(activeSessionsProvider),
          ),
        ],
        _ => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
            child: Center(child: SeniatLoader(width: 72)),
          ),
        ],
      },
    );
  }
}

/// Un aviso sin responder, con «Sí, soy yo» y «No soy yo».
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.notice,
    required this.thisPhone,
    required this.now,
    required this.busy,
    required this.enabled,
    required this.onAnswer,
  });

  final SessionNotice notice;
  final bool thisPhone;
  final DateTime now;
  final bool busy;
  final bool enabled;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: Key('sessions_notice_${notice.sid}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                _iconOf(notice.channel),
                size: 22,
                color: AppColors.brand700,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Inicio de sesión desde ${notice.device.name}',
                      style: AppTypography.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _describe(
                        os: notice.device.os,
                        channel: notice.channel,
                        at: notice.signedInAt,
                        now: now,
                      ),
                      style: AppTypography.cardDescription,
                    ),
                    if (thisPhone || !notice.sessionActive) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (thisPhone)
                            const StatusTag(
                              key: Key('sessions_notice_this_phone'),
                              label: 'Este teléfono',
                            ),
                          if (!notice.sessionActive)
                            const StatusTag(
                              label: 'Sesión ya cerrada',
                              tone: StatusTone.neutral,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.primary(
            key: Key('sessions_recognize_${notice.sid}'),
            label: 'Sí, soy yo',
            size: AppButtonSize.md,
            isLoading: busy,
            onPressed: enabled ? () => onAnswer(true) : null,
          ),
          const SizedBox(height: AppSpacing.xs),
          AppButton.secondary(
            key: Key('sessions_reject_${notice.sid}'),
            label: 'No soy yo',
            size: AppButtonSize.md,
            onPressed: enabled ? () => onAnswer(false) : null,
          ),
        ],
      ),
    );
  }
}

AppIconData _iconOf(SessionChannel channel) => switch (channel) {
  SessionChannel.mobile => LucideIcons.smartphone,
  SessionChannel.webTaxpayer ||
  SessionChannel.webOfficial ||
  SessionChannel.unknown => LucideIcons.laptop,
};

/// Nombre del canal como lo dice el diseño: «App» o «Web».
String sessionChannelLabel(SessionChannel channel) => switch (channel) {
  SessionChannel.mobile => 'App',
  SessionChannel.webTaxpayer => 'Web',
  SessionChannel.webOfficial => 'Web de funcionarios',
  SessionChannel.unknown => 'Otro canal',
};

/// «Android 15, App. Hoy, 8:42 a. m.»: lo que falte no se nombra.
String _describe({
  required String? os,
  required SessionChannel channel,
  required DateTime? at,
  required DateTime now,
}) {
  final where = [?os, sessionChannelLabel(channel)].join(', ');
  return switch (at) {
    final instant? => '$where. ${sessionTimeLabel(instant, now)}',
    null => where,
  };
}

/// «Hoy, 8:42 a. m.», «Ayer, 6:41 p. m.» o «04/11/2026, 3:15 p. m.», como
/// el diseño. [at] ya en la hora del telefono.
String sessionTimeLabel(DateTime at, DateTime now) {
  final day = DateTime(at.year, at.month, at.day);
  final today = DateTime(now.year, now.month, now.day);
  final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final minute = at.minute.toString().padLeft(2, '0');
  final time = '$hour:$minute ${at.hour < 12 ? 'a. m.' : 'p. m.'}';
  final days = today.difference(day).inDays;
  if (days == 0) return 'Hoy, $time';
  if (days == 1) return 'Ayer, $time';
  final date =
      '${at.day.toString().padLeft(2, '0')}/'
      '${at.month.toString().padLeft(2, '0')}/${at.year}';
  return '$date, $time';
}
