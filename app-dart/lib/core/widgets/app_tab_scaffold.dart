import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/app_logo.dart';

/// Raiz de una pestaña: la `PantallaPestana` del kit v3.
///
/// Encabezado de 60 con el logo sintesis y [actions] a la derecha; al
/// desplazarse mas de 8 px pasa a blanco translucido. Debajo, [children] con
/// 20 de margen y 20 entre cada uno. Un hijo envuelto en [TabBleed] va a todo
/// el ancho, como el carrusel.
///
/// Con [onRefresh], tirar hacia abajo desde arriba recarga la pestaña, aunque
/// el contenido sea corto.
class AppTabScaffold extends StatefulWidget {
  /// Crea la raiz.
  const AppTabScaffold({
    required this.actions,
    required this.children,
    super.key,
    this.scrollKey,
    this.onRefresh,
  });

  /// Botones del encabezado: la campana y el avatar.
  final List<Widget> actions;

  /// Contenido.
  final List<Widget> children;

  /// Clave del desplazable, para los tests.
  final Key? scrollKey;

  /// Recarga la pestaña al tirar hacia abajo. Sin el, no se puede tirar.
  final Future<void> Function()? onRefresh;

  @override
  State<AppTabScaffold> createState() => _AppTabScaffoldState();
}

class _AppTabScaffoldState extends State<AppTabScaffold> {
  bool _elevated = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final elevated = notification.metrics.pixels > 8;
    if (elevated != _elevated) setState(() => _elevated = elevated);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.neutral50,
      child: Column(
        children: [
          AnimatedContainer(
            key: const Key('tab_header'),
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: _elevated
                  ? AppColors.surfaceWhite.withValues(alpha: 0.85)
                  : AppColors.neutral50,
              boxShadow: _elevated
                  ? const [
                      BoxShadow(color: Color(0x141A1F53), offset: Offset(0, 1)),
                    ]
                  : null,
            ),
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 60,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const AppSynthesisLogo(),
                      const Spacer(),
                      for (final (index, action) in widget.actions.indexed) ...[
                        if (index > 0) const SizedBox(width: AppSpacing.xs),
                        action,
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: _refreshable(
                SingleChildScrollView(
                  key: widget.scrollKey,
                  // Sin esto, con el contenido corto no hay nada que tirar.
                  physics: widget.onRefresh == null
                      ? null
                      : const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 12, bottom: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, child) in widget.children.indexed) ...[
                        if (index > 0) const SizedBox(height: 20),
                        if (child is TabBleed)
                          child
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: child,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _refreshable(Widget scroll) => switch (widget.onRefresh) {
    final onRefresh? => RefreshIndicator(
      color: AppColors.brand900,
      backgroundColor: AppColors.surfaceWhite,
      onRefresh: onRefresh,
      child: scroll,
    ),
    null => scroll,
  };
}

/// Marca un hijo de [AppTabScaffold] que va a todo el ancho, sin el margen.
class TabBleed extends StatelessWidget {
  /// Envuelve [child].
  const TabBleed({required this.child, super.key});

  /// Contenido a todo el ancho.
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Seccion de una raiz de pestaña: el `Seccion` del kit v3.
///
/// Titulo de 17 y, a 12 debajo, el contenido. Con [actionLabel], el enlace a
/// la derecha del titulo.
class TabSection extends StatelessWidget {
  /// Crea la seccion.
  const TabSection({
    required this.title,
    required this.child,
    super.key,
    this.actionLabel,
    this.onAction,
    this.trailing,
  });

  /// Titulo.
  final String title;

  /// Dato a la derecha del titulo cuando no hay enlace ("05/08/2026").
  final Widget? trailing;

  /// Contenido.
  final Widget child;

  /// Enlace a la derecha del titulo.
  final String? actionLabel;

  /// Lo que hace el enlace.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // El titulo se queda con lo que el dato o el enlace no usan, y estos
        // van pegados a la derecha. Antes los dos se repartian el ancho a
        // medias (`Expanded` + `Flexible`): «Aprende en un minuto» bajaba de
        // linea y «Ver todos» quedaba a mitad de fila (2026-11-23).
        LayoutBuilder(
          builder: (context, constraints) {
            // Con la letra grande en un telefono chico, un dato largo
            // («Bs. 22.373.610,79») o «Ver todas (12)» bajan de linea en vez
            // de desbordar: nunca pasan de la mitad de la fila.
            final side = BoxConstraints(maxWidth: constraints.maxWidth / 2);
            return Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: AppTypography.tabSectionTitle),
                  ),
                ),
                if (trailing case final widget? when actionLabel == null) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(constraints: side, child: widget),
                ],
                if (actionLabel case final label?) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: side,
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: onAction,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(label, style: AppTypography.link),
                              ),
                              const AppIcon(
                                LucideIcons.chevronRight,
                                size: 16,
                                color: AppColors.brand700,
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
          },
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

/// Boton redondo blanco del encabezado de las pestañas: el `BotonEncabezado`
/// del kit v3, con la burbuja de no leidos.
class TabHeaderButton extends StatelessWidget {
  /// Crea el boton.
  const TabHeaderButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
    this.count = 0,
  });

  /// Icono.
  final AppIconData icon;

  /// Lo que anuncia el lector de pantalla.
  final String label;

  /// Accion.
  final VoidCallback onPressed;

  /// No leidos. Con 0 no hay burbuja.
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: count > 0 ? '$label, $count sin leer' : label,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: AppColors.surfaceWhite,
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              highlightColor: AppColors.brand50,
              onTap: onPressed,
              child: SizedBox.square(
                dimension: 40,
                child: Center(
                  child: AppIcon(icon, size: 20, color: AppColors.brand900),
                ),
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              top: -4,
              right: -4,
              child: IgnorePointer(
                child: Container(
                  key: const Key('tab_header_badge'),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: AppColors.red600,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(color: AppColors.surfaceWhite, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    count > 9 ? '9+' : '$count',
                    style: AppTypography.badgeCount,
                    textScaler: TextScaler.noScaling,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Avatar del perfil activo: el `AvatarPerfil` del kit v3.
///
/// Iniciales sobre el degradado de marca; la empresa lleva un edificio en la
/// esquina.
class ProfileAvatarButton extends StatelessWidget {
  /// Crea el avatar.
  const ProfileAvatarButton({
    required this.initials,
    required this.onPressed,
    super.key,
    this.isCompany = false,
    this.semanticLabel = 'Cambiar de perfil',
  });

  /// Iniciales.
  final String initials;

  /// Accion.
  final VoidCallback onPressed;

  /// `true` en el perfil de empresa.
  final bool isCompany;

  /// Lo que anuncia el lector de pantalla.
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPressed,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1A1F53), Color(0xFF2549A8)],
                ),
                border: Border.all(color: AppColors.surfaceWhite, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x731A1F53),
                    blurRadius: 12,
                    spreadRadius: -4,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: AppTypography.avatarInitials,
                textScaler: TextScaler.noScaling,
              ),
            ),
            if (isCompany)
              Positioned(
                right: -4,
                bottom: -4,
                child: Container(
                  key: const Key('profile_avatar_company'),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceWhite,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: const AppIcon(
                    LucideIcons.building2,
                    size: 14,
                    color: AppColors.brand900,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
