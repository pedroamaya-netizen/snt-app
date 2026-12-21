import 'package:flutter/material.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/format/count_in_words.dart';
import 'package:seniat/core/format/person_initials.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_tab_scaffold.dart';
import 'package:seniat/core/widgets/quick_access_grid.dart';
import 'package:seniat/core/widgets/tab_title.dart';
import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/home_destination.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';
import 'package:seniat/features/home/presentation/widgets/home_account_actions.dart';

/// Inicio de persona natural: el `home` del prototipo v3.
///
/// Saludo con el RIF, el carrusel «De interés» y cuatro accesos rapidos
/// que no repiten la barra. Las fechas viven en Calendario, las declaraciones
/// en Servicios y las empresas en Perfil.
///
/// **No navega ni lee providers.** Recibe los datos y pide cada destino con
/// [onDestination]; quien lo cablea es `HomeScreen`.
class PersonalHomeView extends StatelessWidget {
  /// Crea la vista.
  const PersonalHomeView({
    required this.data,
    required this.notices,
    required this.onDestination,
    this.loadingNotices = false,
    super.key,
    this.invoicingEnabled = AppConfig.invoicingEnabled,
  });

  /// Panel personal real.
  final PersonalDashboard data;

  /// Avisos del carrusel: las tarjetas del backend. Vacio, no hay carrusel.
  final List<TodayNotice> notices;

  /// Destino pedido.
  final ValueChanged<HomeDestination> onDestination;

  /// Si se ve el «Lector QR» y la tarjeta «Facturación electrónica» (por
  /// defecto, el interruptor `FACTURACION`). Inyectable para las pruebas.
  final bool invoicingEnabled;

  /// Si los avisos del carrusel todavia no llegan: en su lugar va
  /// `TodayCarouselSkeleton`, para que al llegar no empujen el resto.
  final bool loadingNotices;

  String get _companies => switch (data.companies.length) {
    0 => 'sin empresas vinculadas',
    1 => 'una empresa vinculada',
    final count =>
      '${countInWords(count, feminine: true, capitalized: false)} empresas '
          'vinculadas',
  };

  @override
  Widget build(BuildContext context) {
    return AppTabScaffold(
      scrollKey: const Key('personal_home_scroll'),
      actions: homeAccountButtons(
        initials: personInitials(data.fullName),
        isCompany: false,
        onDestination: onDestination,
        invoicingEnabled: invoicingEnabled,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Perfil personal', style: AppTypography.tabEyebrow),
            const SizedBox(height: 2),
            TabTitle(
              child: Text(
                'Hola, ${data.firstName}',
                style: AppTypography.taskTitle,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'RIF ${data.taxId}, $_companies',
              style: AppTypography.tabSubtitle,
            ),
          ],
        ),
        if (notices.isNotEmpty)
          TabBleed(
            child: TodayCarousel(
              label: 'De interés',
              notices: notices,
            ),
          )
        else if (loadingNotices)
          const TabBleed(child: TodayCarouselSkeleton()),
        TabSection(
          title: 'Accesos rápidos',
          child: QuickAccessGrid(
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
                onTap: () => onDestination(HomeDestination.accountStatement),
              ),
              // Sin Cartelera, que repite la pestaña (diseño del 21/11). Mis
              // empresas solo con empresas.
              if (data.companies.isNotEmpty)
                QuickAccessItem(
                  icon: LucideIcons.building2,
                  title: 'Mis empresas',
                  description: 'Accesos y solicitudes',
                  onTap: () => onDestination(HomeDestination.profileCompanies),
                ),
              // Con facturacion encendida va en la cuadricula, como un acceso
              // mas: los cuatro entran sin hacer scroll (diseño del 30/11).
              if (invoicingEnabled)
                QuickAccessItem(
                  icon: LucideIcons.receipt,
                  title: 'Facturación electrónica',
                  description: 'Emite y recibe facturas',
                  onTap: () => onDestination(HomeDestination.invoicing),
                ),
            ],
            // Apagada, queda su lugar con «Próximamente».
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
