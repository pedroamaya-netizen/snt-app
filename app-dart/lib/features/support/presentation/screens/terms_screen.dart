import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/features/support/presentation/widgets/faq_accordion.dart';

/// Texto del prototipo. Es de ejemplo: lo tiene que aprobar el area legal (ver
/// `docs/redesign-v3-backend-gaps.md`).
const _sections = <(String, String)>[
  (
    'Términos de uso',
    'SeniatApp es el canal móvil del SENIAT para consultar tu información '
        'fiscal y hacer trámites. Al usarla, te comprometes a dar datos '
        'verdaderos y a cuidar tu clave, que es personal e intransferible.',
  ),
  (
    'Privacidad de tus datos',
    'Usamos tus datos solo para prestarte los servicios tributarios. No los '
        'compartimos con terceros fuera de los casos que la ley establece.',
  ),
  (
    'Verificación de identidad y biometría',
    'La prueba de vida se compara en vivo con el SAIME y la imagen no se '
        'guarda. La huella o el rostro quedan en tu teléfono; el SENIAT nunca '
        'los recibe.',
  ),
  (
    'Expediente digital',
    'Los documentos que cargas y los que el SENIAT te emite forman tu '
        'expediente digital, que puedes consultar y descargar cuando quieras.',
  ),
  (
    'Notificaciones',
    'Las notificaciones de la app tienen valor informativo. Las notificaciones '
        'oficiales se publican también en tu buzón tributario.',
  ),
];

/// Terminos y privacidad: el `Terminos` del prototipo v3.
class TermsScreen extends StatelessWidget {
  /// Crea la pantalla.
  const TermsScreen({super.key, this.onBack});

  /// Vuelve a la pantalla anterior.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return InternalScaffold(
      title: 'Términos y privacidad',
      subtitle: 'Actualizados el 01/10/2026.',
      onBack: onBack,
      children: const [FaqAccordion(items: _sections, initialOpen: 0)],
    );
  }
}
