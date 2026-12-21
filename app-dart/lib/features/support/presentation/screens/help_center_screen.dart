import 'package:flutter/material.dart';
import 'package:seniat/core/help/help_videos.dart';
import 'package:seniat/core/theme/app_spacing.dart';
import 'package:seniat/core/theme/app_typography.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/app_card.dart';
import 'package:seniat/core/widgets/app_text_field.dart';
import 'package:seniat/core/widgets/help_video_rail.dart';
import 'package:seniat/core/widgets/internal_scaffold.dart';
import 'package:seniat/core/widgets/markup_text.dart';
import 'package:seniat/features/support/presentation/widgets/faq_accordion.dart';

/// Preguntas frecuentes del diseno del 21/11 (PER-22). La de fiscalizacion
/// no esta: la funcion esta apagada. Tres respuestas dicen lo que hace la
/// app y no lo del diseno: la cartelera de la persona es «Por pagar /
/// Pagadas» (decision de Ezequiel del 2026-11-22); una solicitud la aprueba
/// la empresa, solo si ya esta activada en SeniatApp; y los roles de una
/// invitacion los da el servicio.
const _questions = <(String, String)>[
  (
    '¿Cuál es mi usuario para ingresar?',
    'Si ya tenías cuenta en el SENIAT, es tu usuario de siempre. Si eres '
        'nuevo, lo creas al registrarte, junto con tu clave. Si no lo '
        'recuerdas, usa **Recuperar mis datos**.',
  ),
  (
    '¿Mi clave de la app sirve en la web?',
    'Sí. Tu usuario y tu clave son los mismos en SeniatApp y en el portal web '
        'del SENIAT. Si cambias la clave en uno, cambia en los dos. Al activar '
        'tu cuenta en la app creas tu clave nueva para los dos.',
  ),
  (
    'Olvidé mi contraseña, ¿qué hago?',
    'En el inicio de sesión presiona **¿Olvidaste tu contraseña?**, escribe '
        'tu usuario y elige recibir el código por correo o por SMS. Luego crea '
        'una clave nueva de 8 a 16 caracteres.',
  ),
  (
    'No recuerdo mi usuario, mi correo ni mi teléfono',
    'En el inicio de sesión presiona **Recuperar mis datos**. Validamos tu '
        'identidad con la cédula y el rostro, te mostramos tu usuario y de una '
        'vez queda lista la cuenta.',
  ),
  (
    'Ya tenía usuario del SENIAT, ¿cómo entro?',
    'En el inicio de sesión presiona **Activa tu cuenta** y escribe tu '
        'cédula. Te identificamos con tu rostro y te mostramos tu usuario de '
        'siempre; luego creas tu clave nueva, que sirve para la app y el '
        'portal web.',
  ),
  (
    '¿Cómo activo el ingreso con huella o rostro?',
    'Ve a Perfil, Autenticación biométrica, y presiona **Activar '
        'biometría**. Tu teléfono pedirá confirmar la huella o el rostro.',
  ),
  (
    '¿Cómo descargo mi RIF?',
    'En Inicio o en Servicios presiona **Mi RIF** y luego **Descargar**. Es el '
        'mismo comprobante que obtienes en el portal web.',
  ),
  (
    '¿Qué es la cartelera fiscal?',
    'Es donde consultas lo que tienes por pagar y lo que ya pagaste. En una '
        'empresa, también las obligaciones que ya declaró y pagó.',
  ),
  (
    '¿Dónde veo mis obligaciones por vencer?',
    'En Calendario están las obligaciones del período y el día que te toca '
        'cada una. En Inicio, el carrusel te muestra lo más urgente.',
  ),
  (
    '¿Cómo pido acceso a una empresa?',
    'En Perfil, en Mis empresas, presiona **Vincular otra empresa**. Puedes '
        'pedir el rol de autorizado o de representante legal. La empresa debe '
        'aprobar tu solicitud, y solo puedes pedirla a una empresa que ya esté '
        'activada en SeniatApp.',
  ),
  (
    '¿Cómo le doy acceso a mi contador u otra persona?',
    'Si administras los accesos de la empresa, ve a Servicios, Personas y '
        'accesos, y presiona **Invitar usuario**. Escribe su cédula y elige su '
        'rol en la empresa.',
  ),
  (
    'Olvidé la clave de la empresa, ¿qué hago?',
    'En el acceso empresarial presiona **¿Olvidaste la clave de la '
        'empresa?** y recibe un código en el correo o el teléfono registrados '
        'de la empresa. Si ya no tienes ninguno, un socio o directivo debe '
        'activar su cuenta como persona natural: la empresa le aparecerá en su '
        'perfil.',
  ),
  (
    '¿Mis datos están seguros?',
    'Sí. La app usa cifrado y verifica tu identidad. Las imágenes de tu '
        'rostro y de tu cédula solo se usan para validar que eres tú.',
  ),
];

/// Centro de ayuda: el `CentroAyuda` del diseno del 21/11.
///
/// Es publico: se llega tambien desde el onboarding, sin sesion. Arriba, los
/// «Videos cortos» (PER-21); sin «Ver de nuevo qué cambia», que el diseno
/// deja solo en la bienvenida.
class HelpCenterScreen extends StatefulWidget {
  /// Crea la pantalla.
  const HelpCenterScreen({
    super.key,
    this.onBack,
    this.onContactSupport,
    this.onOpenVideo,
    this.onAllVideos,
  });

  /// Vuelve a la pantalla anterior.
  final VoidCallback? onBack;

  /// Abre Ayuda y soporte.
  final VoidCallback? onContactSupport;

  /// Abre un video de ayuda, por id.
  final ValueChanged<String>? onOpenVideo;

  /// Abre «Videos de ayuda».
  final VoidCallback? onAllVideos;

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  var _query = '';

  /// Busca sin acentos ni marcas de negrita: quien escribe en el telefono no
  /// pone acentos, y `**` no es parte del texto que lee.
  static String _fold(String text) =>
      stripBoldMarkup(text)
          .toLowerCase()
          .replaceAll('á', 'a')
          .replaceAll('é', 'e')
          .replaceAll('í', 'i')
          .replaceAll('ó', 'o')
          .replaceAll('ú', 'u');

  @override
  Widget build(BuildContext context) {
    final query = _fold(_query.trim());
    final shown = _questions
        .where((item) => _fold('${item.$1} ${item.$2}').contains(query))
        .toList();

    return InternalScaffold(
      title: 'Centro de ayuda',
      subtitle: 'Respuestas rápidas a lo que más nos preguntan.',
      onBack: widget.onBack,
      children: [
        // Solo si hay algun video de verdad que ver.
        if (availableHelpVideos.isNotEmpty)
          HelpVideoRail(
            title: 'Videos cortos',
            bleed: AppSpacing.xl,
            onOpen: (id) => widget.onOpenVideo?.call(id),
            onSeeAll: () => widget.onAllVideos?.call(),
          ),
        AppTextField(
          key: const Key('help_search'),
          label: 'Buscar en la ayuda',
          hint: 'Buscar en la ayuda',
          hideLabel: true,
          prefixIcon: LucideIcons.search,
          onChanged: (value) => setState(() => _query = value),
        ),
        if (shown.isEmpty)
          const AppCard(
            child: Text(
              'No encontramos respuestas. Escríbenos desde Ayuda y soporte.',
              textAlign: TextAlign.center,
              style: AppTypography.cardDescription,
            ),
          )
        else
          FaqAccordion(items: shown),
        AppButton.secondary(
          key: const Key('help_contact_support'),
          label: 'Contactar soporte',
          icon: LucideIcons.headphones,
          onPressed: widget.onContactSupport,
        ),
      ],
    );
  }
}
