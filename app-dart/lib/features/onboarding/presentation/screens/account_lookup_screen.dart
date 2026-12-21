import 'dart:async';

import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_icon_badge.dart';
import 'package:seniat/core/widgets/seniat_loader.dart';

/// Consulta de la cuenta despues del login de una cuenta previa.
///
/// Mientras corre la animacion se pide la identidad real con [onLoad]. El
/// resultado ("Cuenta reconocida") recien se muestra cuando las dos cosas
/// terminaron: la animacion no afirma algo que la request todavia no confirmo.
/// Si [onLoad] falla, la pantalla lo dice y ofrece reintentar.
///
/// No decide el siguiente destino: al terminar informa al router mediante
/// [onFinished]. Los textos de identidad llegan desde el estado del flujo, y
/// son `null` hasta que la identidad llega.
///
/// **Sin RIF** (Ezequiel, 2026-11-26): ninguna pantalla de carga muestra el
/// RIF de la persona. Debajo del cargador va el nombre y el usuario.
class AccountLookupScreen extends StatefulWidget {
  /// Crea la consulta.
  const AccountLookupScreen({
    required this.onFinished,
    super.key,
    this.fullName,
    this.username,
    this.onLoad,
    this.onBack,
  });

  /// Nombre asociado a la cuenta, cuando ya se conoce.
  final String? fullName;

  /// Usuario SENIAT recuperado, cuando ya se conoce.
  final String? username;

  /// Pide la identidad. Devuelve `null` si salio bien, o el mensaje de error.
  ///
  /// Sin el, la pantalla solo anima, como en la demo.
  final Future<String?> Function()? onLoad;

  /// Se ejecuta al mostrar el resultado reconocido.
  final VoidCallback onFinished;

  /// Accion de volver, ofrecida junto al error.
  final VoidCallback? onBack;

  @override
  State<AccountLookupScreen> createState() => _AccountLookupScreenState();
}

class _AccountLookupScreenState extends State<AccountLookupScreen> {
  static const _messages = [
    'Verificando tus credenciales…',
    'Recuperando tu cuenta SENIAT…',
    'Consultando el estado de tu cuenta…',
  ];

  /// Cuanto se ve "Cuenta reconocida" antes de seguir.
  static const _resultFor = Duration(seconds: 1);

  Timer? _timer;
  Timer? _finish;
  int _phase = 0;

  /// `true` cuando la identidad ya llego.
  bool _loaded = false;

  /// Mensaje del fallo de [AccountLookupScreen.onLoad], si lo hubo.
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _phase = 0;
    _error = null;
    _loaded = widget.onLoad == null;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 900), _advance);
    if (_loaded) return;
    // Despues del frame y no aca mismo: `onLoad` modifica el estado del flujo,
    // y Riverpod rechaza eso mientras el arbol se construye. La excepcion se
    // perderia en el `unawaited` y la pantalla quedaria esperando para siempre.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    final error = await widget.onLoad!();
    if (!mounted) return;

    if (error != null) {
      _timer?.cancel();
      setState(() => _error = error);
      return;
    }
    // Sin setState: el proximo tick de la animacion lo toma.
    _loaded = true;
  }

  void _advance(Timer timer) {
    if (!mounted) return;
    // La ultima fase de carga se sostiene mientras la identidad no llegue.
    final waiting = _phase == _messages.length - 1 && !_loaded;
    if (waiting) return;
    setState(() => _phase++);
    if (_phase < _messages.length) return;
    timer.cancel();
    _finish = Timer(_resultFor, () {
      if (mounted) widget.onFinished();
    });
  }

  void _retry() => setState(_start);

  @override
  void dispose() {
    _timer?.cancel();
    _finish?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return _LookupError(
        message: error,
        onRetry: _retry,
        onBack: widget.onBack,
      );
    }

    final theme = Theme.of(context);
    final result = _phase == _messages.length;
    final fullName = widget.fullName;
    final username = widget.username;
    final whoIsIt = [
      if (fullName != null && fullName.isNotEmpty) fullName,
      if (username != null && username.isNotEmpty) username,
    ].join(', ');

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: Center(
          // Scroll por si la tipografia grande no deja entrar el texto.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: result
                      ? const AppIconBadge(
                          key: ValueKey('lookup_result'),
                          icon: LucideIcons.shieldCheck,
                          background: AppColors.brand50,
                          foreground: AppColors.brand700,
                          size: 80,
                          borderRadius: AppRadius.pill,
                        )
                      : const SizedBox(
                          key: ValueKey('lookup_loading'),
                          height: 80,
                          child: Center(child: SeniatLoader(width: 84)),
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    result ? 'Cuenta reconocida' : _messages[_phase],
                    key: ValueKey(_phase),
                    textAlign: TextAlign.center,
                    style: result
                        ? theme.textTheme.headlineSmall
                        : theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  result ? 'Actualizaremos tu identidad digital.' : whoIsIt,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.neutral500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// La cuenta no se pudo recuperar.
class _LookupError extends StatelessWidget {
  const _LookupError({
    required this.message,
    required this.onRetry,
    this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: SafeArea(
        child: Center(
          // Scroll por si la tipografia grande no deja entrar el mensaje.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppIcon(
                  LucideIcons.cloudOff,
                  size: 48,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'No pudimos recuperar tu cuenta',
                  key: const Key('lookup_error_title'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton.primary(
                  key: const Key('lookup_retry'),
                  label: 'Intentar de nuevo',
                  onPressed: onRetry,
                ),
                if (onBack != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.secondary(label: 'Volver', onPressed: onBack),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
