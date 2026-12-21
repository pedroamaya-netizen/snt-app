import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_typography.dart';

/// «Versión 0.22.0» al pie del ingreso: el formulario y las dos vistas del
/// telefono vinculado (pedido de Ezequiel, 2026-11-30). El diseno de
/// SeniatApp 3 no la trae.
///
/// Solo el numero que se ve en la tienda, sin el build. Sin [version] no
/// dibuja nada: si `package_info_plus` no respondio, no se inventa un numero.
class AppVersionLabel extends StatelessWidget {
  /// Crea el pie con la version.
  const AppVersionLabel({
    required this.version,
    super.key,
    this.onDark = false,
  });

  /// Version de la app («0.22.0»), o `null` si no se pudo leer.
  final String? version;

  /// Si va sobre el azul del ingreso vinculado («Ingresar como …»).
  final bool onDark;

  /// Texto que se muestra para [version].
  static String textFor(String version) => 'Versión $version';

  @override
  Widget build(BuildContext context) {
    final current = version;
    if (current == null) return const SizedBox.shrink();
    return Text(
      textFor(current),
      key: const Key('app_version_label'),
      textAlign: TextAlign.center,
      style: onDark
          ? AppTypography.appVersion.copyWith(color: AppColors.textOnDarkMuted)
          : AppTypography.appVersion,
    );
  }
}
