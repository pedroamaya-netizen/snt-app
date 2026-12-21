import 'package:flutter/material.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/company_row.dart';
import 'package:seniat/core/widgets/quick_access_grid.dart';
import 'package:seniat/core/widgets/tab_title.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/presentation/widgets/home_account_actions.dart';

/// Inicio de la empresa: el `home-empresa` del prototipo v3.
///
/// La razon social, el RIF, los avisos del carrusel y las tareas son reales.
/// El acceso rapido que cambia segun quien mira —Personas y accesos o la
/// Cartelera fiscal— lo decide [canManagePeople], que sale de los permisos
/// de `/companies/me/session` (T1).
///
/// **No navega ni lee providers.** Recibe datos y callbacks; quien los cablea
/// es `HomeScreen`.
class CompanyHomeView extends StatelessWidget {
  /// Crea la vista.
  const CompanyHomeView({
    required this.data,
    required this.canManagePeople,
    required this.notices,
    required this.onDestination,
    this.loadingNotices = false,
    this.tasks,
    super.key,
    this.invoicingEnabled = AppConfig.invoicingEnabled,
  });

  /// Si se ve el «Lector QR» y la tarjeta «Facturación electrónica» (por
  /// defecto, el interruptor `FACTURACION`). Inyectable para las pruebas.
  final bool invoicingEnabled;

  /// Las dos primeras tareas de Mis tareas, ya armadas por el router. Sin
  /// ellas la seccion queda solo con **Ver todo**.
  final Widget? tasks;

  /// Panel de la empresa.
  final CompanyDashboard data;

  /// `true` si quien mira puede aprobar solicitudes o invitar: ve Personas y
  /// accesos; si no, la Cartelera fiscal (diseño del 21/11).
  final bool canManagePeople;

  /// Avisos del carrusel: las tarjetas del backend para la empresa.
  final List<TodayNotice> notices;

  /// Destino pedido.
  final ValueChanged<HomeDestination> onDestination;

  /// Si los avisos del carrusel todavia no llegan: en su lugar va
  /// `TodayCarouselSkeleton`, para que al llegar no empujen el resto.
  final bool loadingNotices;

  @override
  Widget build(BuildContext context) {
    return AppTabScaffold(
      scrollKey: const Key('company_home_scroll'),
      actions: homeAccountButtons(
        initials: companyInitials(data.legalName),
        isCompany: true,
        onDestination: onDestination,
        invoicingEnabled: invoicingEnabled,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabTitle(
              child: Text(data.legalName, style: AppTypography.taskTitle),
            ),
            const SizedBox(height: AppSpacing.xxs),
            // Sin el nombre, el rol ni el % de quien entro: eso va en
            // Cambiar de perfil (diseno del 21/11).
            Text('RIF ${data.rif}, activa', style: AppTypography.tabSubtitle),
          ],
        ),
        if (notices.isNotEmpty)
          TabBleed(
            child: TodayCarousel(
              label: 'Tu empresa hoy',
              notices: notices,
            ),
          )
        else if (loadingNotices)
          const TabBleed(child: TodayCarouselSkeleton()),
        TabSection(
          title: 'Mis tareas en esta empresa',
          actionLabel: 'Ver todo',
          onAction: () => onDestination(HomeDestination.tasks),
          child: tasks ?? const SizedBox.shrink(),
        ),
        TabSection(
          title: 'Accesos rápidos',
          child: QuickAccessGrid(
            featured: invoicingEnabled
                ? QuickAccessItem(
                    icon: LucideIcons.receipt,
                    title: 'Facturación electrónica',
                    description: 'Emite y recibe facturas',
                    onTap: () => onDestination(HomeDestination.invoicing),
                  )
                : null,
            items: [
              QuickAccessItem(
                icon: LucideIcons.qrCode,
                title: 'Mi RIF',
                description: 'Comprobante y datos',
                onTap: () => onDestination(HomeDestination.taxId),
              ),
              QuickAccessItem(
                icon: LucideIcons.wallet,
                title: 'Estado de cuenta',
                description: 'Transacciones y compromisos',
                onTap: () =>
                    onDestination(HomeDestination.companyAccountStatement),
              ),
              // Quien gestiona los accesos ve Personas y accesos; los demas,
              // la Cartelera fiscal (diseño del 21/11).
              if (canManagePeople)
                QuickAccessItem(
                  icon: LucideIcons.user,
                  title: 'Personas y accesos',
                  description: 'Solicitudes y usuarios',
                  onTap: () => onDestination(HomeDestination.companyPeople),
                )
              else
                QuickAccessItem(
                  icon: LucideIcons.folderOpen,
                  title: 'Cartelera fiscal',
                  description: 'Declaradas y pagadas',
                  onTap: () => onDestination(HomeDestination.portfolio),
                ),
              QuickAccessItem(
                icon: LucideIcons.briefcase,
                title: 'Mi expediente',
                description: 'Actas y documentos del SAREN',
                onTap: () => onDestination(HomeDestination.companyDetails),
              ),
            ],
            // Con facturacion encendida, la tarjeta destacada la reemplaza.
            comingSoon: invoicingEnabled
                ? null
                : const QuickAccessComingSoon(
                    icon: LucideIcons.receipt,
                    title: 'Facturación electrónica',
                  ),
          ),
        ),
      ],
    );
  }
}
