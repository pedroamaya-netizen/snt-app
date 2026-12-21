import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/theme/app_colors.dart';
import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_icon.dart';
import 'package:seniat/core/widgets/tab_title.dart';
import 'package:seniat/features/home/presentation/home_notifier.dart';

/// Una pestaña de la barra inferior.
class HomeTab {
  /// Crea la pestaña.
  const HomeTab({required this.icon, required this.label});

  /// Icono de la pestaña.
  final AppIconData icon;

  /// Texto debajo del icono.
  final String label;
}

/// Esqueleto del Inicio: contenido de la rama activa y la barra inferior de
/// cinco pestañas del prototipo v3.
///
/// La barra es la misma para los dos perfiles; lo que cambia es el contenido
/// de Inicio, Calendario y Servicios. Cada pestaña es la rama del mismo
/// indice:
///
/// | Rama | Pestaña |
/// |---|---|
/// | 0 | Inicio |
/// | 1 | Cartelera |
/// | 2 | Calendario |
/// | 3 | Servicios |
/// | 4 | Perfil |
///
/// Volver a Inicio desde otra pestaña vuelve a pedir el carrusel: la rama
/// sigue montada y su provider vivo, y el contrato pide tarjetas frescas en
/// cada entrada (cambian con los pagos y con el dia).
///
/// Al cambiar de pestaña con la barra, el titulo de la nueva lleva la flecha
/// «Volver a donde estaba» (`TabTitle`, INI-11), que lleva a la anterior. Se
/// olvida al usarla, al salir de esa pestaña o al cambiar de perfil.
class HomeShell extends ConsumerStatefulWidget {
  /// Crea el shell.
  const HomeShell({required this.navigationShell, super.key});

  /// Shell que `go_router` inyecta, con el estado de cada rama.
  final StatefulNavigationShell navigationShell;

  /// Pestañas de la barra, en el orden de las ramas.
  static const tabs = <HomeTab>[
    HomeTab(icon: LucideIcons.house, label: 'Inicio'),
    HomeTab(icon: LucideIcons.folderOpen, label: 'Cartelera'),
    HomeTab(icon: LucideIcons.calendar, label: 'Calendario'),
    HomeTab(icon: LucideIcons.layoutGrid, label: 'Servicios'),
    HomeTab(icon: LucideIcons.user, label: 'Perfil'),
  ];

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  /// De que pestaña vino el usuario y a cual llego con la barra.
  ({int from, int to})? _visit;

  void _goBranch(int index) {
    final shell = widget.navigationShell;
    final current = shell.currentIndex;
    if (index == 0 && current != 0) ref.invalidate(homeCarouselProvider);
    setState(
      () => _visit = index == current ? null : (from: current, to: index),
    );
    shell.goBranch(
      index,
      // Volver a tocar la pestaña activa la reinicia a su raiz.
      initialLocation: index == current,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Otro perfil es otro espacio: «donde estaba» ya no existe.
    ref.listen(activeProfileProvider, (_, _) => setState(() => _visit = null));
    final shell = widget.navigationShell;
    final current = shell.currentIndex;
    final visit = _visit;
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: TabReturnScope(
        onReturn: visit != null && visit.to == current
            ? () {
                final from = visit.from;
                setState(() => _visit = null);
                if (from == 0) ref.invalidate(homeCarouselProvider);
                shell.goBranch(from);
              }
            : null,
        child: shell,
      ),
      bottomNavigationBar: _NavBar(
        selectedIndex: current,
        onSelected: _goBranch,
      ),
    );
  }
}

/// La `BarraPestanas` del kit v3: blanca, con un borde arriba y la pastilla
/// azul suave en la activa.
class _NavBar extends StatelessWidget {
  const _NavBar({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceWhite,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              for (final (index, tab) in HomeShell.tabs.indexed)
                Expanded(
                  child: _NavItem(
                    key: Key('home_tab_${tab.label.toLowerCase()}'),
                    tab: tab,
                    isSelected: index == selectedIndex,
                    onTap: () => onSelected(index),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final HomeTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppColors.brand900 : AppColors.neutral500;
    return Semantics(
      button: true,
      selected: isSelected,
      label: tab.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 56,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.brand50 : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: AppIcon(
                  tab.icon,
                  size: 21,
                  color: color,
                  strokeWidth: isSelected ? 2.1 : 1.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tabLabel.copyWith(
                  color: color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
