import 'package:seniat/core/theme/app_icon_data.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/status_tag.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';

/// Etiqueta de un requerimiento: el `etiquetaReq` del prototipo v3.
///
/// **El RIF no vence:** el requerimiento del grupo 1 dice "Disponible" donde
/// los demas dicen "Vigente".
({StatusTone tone, String label}) requirementTag(
  PortfolioRequirement requirement,
) => switch (requirement.status) {
  RequirementStatus.valid when requirement.isTaxId => (
    tone: StatusTone.success,
    label: 'Disponible',
  ),
  final status => statusTag(status),
};

/// Etiqueta de un estado, sin la regla del RIF: la de un documento.
({StatusTone tone, String label}) statusTag(RequirementStatus status) =>
    switch (status) {
      RequirementStatus.valid => (tone: StatusTone.success, label: 'Vigente'),
      RequirementStatus.expiringSoon => (
        tone: StatusTone.warning,
        label: 'Vence pronto',
      ),
      RequirementStatus.pending => (
        tone: StatusTone.error,
        label: 'Pendiente',
      ),
      RequirementStatus.notApplicable => (
        tone: StatusTone.neutral,
        label: 'No aplica',
      ),
    };

/// Icono de la pieza de un requerimiento.
AppIconData requirementIcon(RequirementStatus status) => switch (status) {
  RequirementStatus.valid => LucideIcons.circleCheck,
  RequirementStatus.expiringSoon => LucideIcons.triangleAlert,
  RequirementStatus.pending => LucideIcons.circleAlert,
  RequirementStatus.notApplicable => LucideIcons.circleMinus,
};
