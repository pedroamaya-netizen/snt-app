import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/markup_text.dart';

/// Tono de un aviso emergente: decide la pieza de la izquierda.
enum AppToastTone {
  /// Informacion: pieza azul de marca.
  info,

  /// Exito: pieza verde con el check.
  success,

  /// Advertencia: pieza amarilla.
  warning,

  /// Error: pieza roja con la X.
  error,
}

/// Boton opcional de un aviso («Ver», «Ir a la empresa»).
@immutable
class AppToastAction {
  /// Crea la accion.
  const AppToastAction({required this.label, required this.onPressed});

  /// Rotulo del boton.
  final String label;

  /// Lo que hace. El aviso se cierra despues.
  final VoidCallback onPressed;
}

/// Muestra un aviso emergente: la `TarjetaAviso` del kit del 21/11
/// (DECISIONES §8, KIT-01).
///
/// Sale arriba, bajo la zona segura, con la pieza del [tone], el titulo, el
/// [text] y, si hay, la [action]. Dura 6 s, o 9 s con accion; la linea
/// amarilla del pie se vacia mientras dura y se detiene mientras se toca. El
/// mas reciente va encima y quedan dos como maximo. Entra deslizando desde
/// arriba y sale hacia arriba; con «reducir movimiento», sin viaje.
///
/// Se dibuja en el `Overlay` raiz y no como `SnackBar`, asi sobrevive a una
/// navegacion. [title] y [text] aceptan la marca `**…**`.
void showAppToast(
  BuildContext context,
  String title, {
  String? text,
  AppToastTone tone = AppToastTone.success,
  AppToastAction? action,
}) {
  showAppToastIn(
    Overlay.of(context, rootOverlay: true),
    title,
    text: text,
    tone: tone,
    action: action,
  );
}

/// [showAppToast] sobre un [overlay] dado: para quien vive por encima del
/// `Navigator` (el `builder` de `MaterialApp`) y no tiene uno arriba.
void showAppToastIn(
  OverlayState overlay,
  String title, {
  String? text,
  AppToastTone tone = AppToastTone.success,
  AppToastAction? action,
}) {
  (_stacks[overlay] ??= _ToastStack(overlay)).add(
    _Toast(title: title, text: text, tone: tone, action: action),
  );
}

/// Solo para los tests: con `true`, el aviso entra pero no corre su tiempo
/// y queda a la vista hasta que se cierre. La linea del pie es una animacion
/// de 6 s y no dejaria asentarse (`pumpAndSettle`) a ninguna pantalla que
/// muestre un aviso. Como `FeaturedCard.debugFreeze`, se fija en
/// `flutter_test_config.dart`; los tests del aviso la apagan.
@visibleForTesting
bool debugHoldAppToasts = false;

/// Cuanto dura un aviso sin accion.
const appToastDuration = Duration(seconds: 6);

/// Cuanto dura un aviso con accion: hay que alcanzar a leerlo y tocarla.
const appToastDurationWithAction = Duration(seconds: 9);

final _stacks = Expando<_ToastStack>('toasts');

class _Toast {
  _Toast({
    required this.title,
    required this.tone,
    this.text,
    this.action,
  });

  final String title;
  final String? text;
  final AppToastTone tone;
  final AppToastAction? action;

  /// Solo titulo: la pieza, el titulo y la X van centrados en vertical.
  bool get simple => text == null && action == null;

  Duration get duration =>
      action == null ? appToastDuration : appToastDurationWithAction;
}

class _ToastStack {
  _ToastStack(this.overlay);

  final OverlayState overlay;
  final toasts = ValueNotifier<List<_Toast>>(const []);
  OverlayEntry? _entry;

  void add(_Toast toast) {
    final current = toasts.value;
    // Dos como maximo: el mas viejo se va sin animacion.
    final kept = current.length > 1
        ? current.sublist(current.length - 1)
        : current;
    toasts.value = [...kept, toast];
    if (_entry == null) {
      _entry = OverlayEntry(builder: (_) => _ToastLayer(stack: this));
      overlay.insert(_entry!);
    }
  }

  void remove(_Toast toast) {
    toasts.value = [...toasts.value.where((t) => t != toast)];
    if (toasts.value.isEmpty) {
      _entry?.remove();
      _entry = null;
      _stacks[overlay] = null;
    }
  }
}

class _ToastLayer extends StatelessWidget {
  const _ToastLayer({required this.stack});

  final _ToastStack stack;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 12,
      right: 12,
      top: MediaQuery.paddingOf(context).top + 10,
      child: Material(
        type: MaterialType.transparency,
        child: ValueListenableBuilder<List<_Toast>>(
          valueListenable: stack.toasts,
          builder: (context, toasts, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // El mas reciente encima.
              for (final (index, toast) in toasts.reversed.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpacing.xs),
                _ToastCard(
                  key: ObjectKey(toast),
                  toast: toast,
                  onGone: () => stack.remove(toast),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({required this.toast, required this.onGone, super.key});

  final _Toast toast;
  final VoidCallback onGone;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> with TickerProviderStateMixin {
  /// El tiempo que le queda, de 1 a 0: la linea del pie.
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: widget.toast.duration,
  );

  /// Entrada (300 ms) y salida (200 ms).
  late final AnimationController _presence = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 200),
  );

  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _life.addStatusListener((status) {
      if (status == AnimationStatus.completed) unawaited(_close());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_presence.isDismissed && !_closing) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _presence.value = 1;
      } else {
        _presence.forward();
      }
      if (!debugHoldAppToasts) _life.forward();
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _presence.dispose();
    super.dispose();
  }

  void _pause() {
    if (!_closing) _life.stop();
  }

  void _resume() {
    if (!_closing && !_life.isCompleted && !debugHoldAppToasts) {
      _life.forward();
    }
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _life.stop();
    if (MediaQuery.disableAnimationsOf(context)) {
      _presence.value = 0;
    } else {
      await _presence.reverse();
    }
    widget.onGone();
  }

  @override
  Widget build(BuildContext context) {
    final toast = widget.toast;
    final radius = BorderRadius.circular(AppRadius.xl);
    final (pieceColor, iconColor, icon) = switch (toast.tone) {
      AppToastTone.info => (
        AppColors.brand900,
        AppColors.surfaceWhite,
        LucideIcons.info,
      ),
      AppToastTone.success => (
        AppColors.green700,
        AppColors.surfaceWhite,
        LucideIcons.check,
      ),
      AppToastTone.warning => (
        AppColors.yellow,
        AppColors.brand950,
        LucideIcons.triangleAlert,
      ),
      AppToastTone.error => (
        AppColors.red600,
        AppColors.surfaceWhite,
        LucideIcons.x,
      ),
    };

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppColors.toastShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: radius,
            border: Border.all(color: AppColors.toastRing),
          ),
          child: Stack(
            children: [
              Padding(
                // A la derecha, el lugar de la X.
                padding: const EdgeInsets.fromLTRB(16, 16, 44, 16),
                child: Row(
                  crossAxisAlignment: toast.simple
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    _Piece(color: pieceColor, iconColor: iconColor, icon: icon),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _Body(toast: toast, onAction: _act),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 10,
                top: toast.simple ? 0 : 10,
                bottom: toast.simple ? 0 : null,
                child: Center(child: _CloseButton(onTap: _close)),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3,
                child: AnimatedBuilder(
                  animation: _life,
                  builder: (context, _) => FractionallySizedBox(
                    key: const Key('app_toast_time'),
                    alignment: Alignment.centerLeft,
                    widthFactor: 1 - _life.value,
                    child: const ColoredBox(color: AppColors.yellow),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: Listener(
        // Tocarlo detiene el tiempo; soltarlo lo deja seguir.
        onPointerDown: (_) => _pause(),
        onPointerUp: (_) => _resume(),
        onPointerCancel: (_) => _resume(),
        child: AnimatedBuilder(
          animation: _presence,
          builder: (context, child) {
            final t = Curves.easeOutCubic.transform(_presence.value);
            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, -12 * (1 - t)),
                child: child,
              ),
            );
          },
          child: card,
        ),
      ),
    );
  }

  void _act() {
    widget.toast.action?.onPressed();
    unawaited(_close());
  }
}

class _Piece extends StatelessWidget {
  const _Piece({
    required this.color,
    required this.iconColor,
    required this.icon,
  });

  final Color color;
  final Color iconColor;
  final AppIconData icon;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 40,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Center(
        child: AppIcon(icon, size: 20, strokeWidth: 1.9, color: iconColor),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  const _Body({required this.toast, required this.onAction});

  final _Toast toast;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final action = toast.action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        MarkupText(toast.title, style: AppTypography.toastTitle),
        if (toast.text case final text?) ...[
          const SizedBox(height: AppSpacing.xxs),
          MarkupText(text, style: AppTypography.toastText),
        ],
        if (action != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: AppColors.brand900,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: InkWell(
              key: const Key('app_toast_action'),
              onTap: onAction,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          action.label,
                          style: AppTypography.toastAction,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const AppIcon(
                        LucideIcons.chevronRight,
                        size: 16,
                        strokeWidth: 2.25,
                        color: AppColors.surfaceWhite,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Cerrar aviso',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: const SizedBox.square(
        dimension: 32,
        child: Center(
          child: AppIcon(
            LucideIcons.x,
            size: 16,
            color: AppColors.neutral400,
          ),
        ),
      ),
    ),
  );
}
