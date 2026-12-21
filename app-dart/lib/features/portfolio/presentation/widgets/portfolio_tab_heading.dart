import 'package:flutter/material.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/widgets/tab_title.dart';

/// Encabezado de las pestañas Cartelera y Calendario: el `Encabezado` de
/// `servicios.tsx`.
///
/// Titulo de 28, la bajada debajo y, en el perfil de empresa, su nombre y su
/// RIF en una linea mas.
class PortfolioTabHeading extends StatelessWidget {
  /// Crea el encabezado.
  const PortfolioTabHeading({
    required this.title,
    super.key,
    this.subtitle,
    this.extra,
  });

  /// "Cartelera fiscal".
  final String title;

  /// "Noviembre 2026, 3 pendientes". `null` mientras carga.
  final String? subtitle;

  /// Razon social y RIF de la empresa.
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TabTitle(child: Text(title, style: AppTypography.taskTitle)),
        if (subtitle case final subtitle?) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: AppTypography.tabSubtitle),
        ],
        if (extra case final extra?)
          Text(extra, style: AppTypography.cardDescription),
      ],
    );
  }
}
