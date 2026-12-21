import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/profile/home_entry.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/app_logo.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

/// «Preparando su inicio…»: la pantalla de paso al Inicio del kit v3.
///
/// Fondo blanco con el logo y el cargador, 1,4 s, y se desvanece en 380 ms.
/// Va una vez, en el `builder` de `MaterialApp`, por encima de todo. Con las
/// animaciones reducidas del sistema no se muestra.
class HomeEntryOverlay extends ConsumerStatefulWidget {
  /// Crea la capa sobre [child].
  const HomeEntryOverlay({required this.child, super.key});

  /// La app.
  final Widget child;

  @override
  ConsumerState<HomeEntryOverlay> createState() => _HomeEntryOverlayState();
}

class _HomeEntryOverlayState extends ConsumerState<HomeEntryOverlay> {
  static const _visible = Duration(milliseconds: 1400);
  static const _fade = Duration(milliseconds: 380);

  Timer? _timer;
  bool _leaving = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _leaving = false;
    if (MediaQuery.disableAnimationsOf(context)) {
      // El aviso llega durante un build: se borra en el frame siguiente.
      scheduleMicrotask(() {
        if (mounted) ref.read(homeEntryProvider.notifier).done();
      });
      return;
    }
    _timer = Timer(_visible, () {
      if (!mounted) return;
      setState(() => _leaving = true);
      _timer = Timer(_fade, () {
        if (mounted) ref.read(homeEntryProvider.notifier).done();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeEntryProvider, (previous, next) {
      if (next && previous != true) _start();
    });
    final shows =
        ref.watch(homeEntryProvider) &&
        !MediaQuery.disableAnimationsOf(context);
    // Se observa la identidad y no se fija al anunciar: tras el login, el
    // nombre llega un instante despues.
    final text = homeEntryText(ref.watch(sessionTaxpayerProvider));

    return Stack(
      children: [
        widget.child,
        if (shows)
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _leaving ? 0 : 1,
              duration: const Duration(milliseconds: 300),
              child: Material(
                color: AppColors.surfaceWhite,
                child: Semantics(
                  liveRegion: true,
                  label: text,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const AppSynthesisLogo(height: 56),
                      const SizedBox(height: 32),
                      const SeniatLoader(width: 56),
                      const SizedBox(height: 12),
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: AppTypography.tabSubtitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.neutral600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
