import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/company_session/company_session_providers.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Aviso de que no se pudieron leer los permisos de la empresa, con
/// Reintentar.
///
/// Va en lugar de los textos de «tu cargo no permite»: un fallo de red no
/// es falta de permiso, y decirselo a un representante legal seria falso.
/// Mientras tanto la pantalla no ofrece acciones de administracion.
class CompanySessionUnavailable extends ConsumerWidget {
  /// Crea el aviso.
  const CompanySessionUnavailable({super.key});

  /// Titulo del aviso.
  static const title = 'No pudimos revisar tus permisos en la empresa';

  /// Texto del aviso.
  static const message = 'Revisa tu conexión e intenta de nuevo.';

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.xs,
    children: [
      const InfoBanner.error(title: title, message: message),
      AppButton.secondary(
        key: const Key('company_session_retry'),
        label: 'Reintentar',
        icon: LucideIcons.refreshCw,
        onPressed: () => ref.invalidate(companySessionProvider),
      ),
    ],
  );
}
