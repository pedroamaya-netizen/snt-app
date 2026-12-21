import 'package:flutter/material.dart';
import 'package:seniat/core/theme/lucide_icons.g.dart';
import 'package:seniat/core/widgets/app_button.dart';
import 'package:seniat/core/widgets/info_banner.dart';
import 'package:seniat/core/widgets/list_row.dart';
import 'package:seniat/core/widgets/process_scaffold.dart';

/// Antes de empezar "Recuperar mis datos" (`recuperar-datos`): lo que va a
/// necesitar.
///
/// Con [reactivating] es la misma pantalla de "Ya tenía usuario del SENIAT"
/// (`rd.modo = reactivar`): solo cambian el titulo y la bajada. Con
/// [pending] es la de quien inicio sesion con el onboarding pendiente: la
/// cuenta ya esta reconocida y la cedula sale de ella.
class RecoverDataIntroScreen extends StatelessWidget {
  /// Crea la pantalla.
  const RecoverDataIntroScreen({
    required this.process,
    required this.onStart,
    super.key,
    this.onBack,
    this.reactivating = false,
    this.pending = false,
    this.asksPassword = true,
    this.asksAddress = false,
  });

  /// Punto del proceso.
  final ProcessStep process;

  /// `true` si reactiva la cuenta en vez de recuperar sus datos.
  final bool reactivating;

  /// `true` si ya inicio sesion y le falta el onboarding: la cedula no se
  /// escanea.
  final bool pending;

  /// `false` si el recorrido no pide clave nueva: el onboarding pendiente se
  /// cierra con la sesion del login (backend `8c9c4e8d`).
  final bool asksPassword;

  /// `true` si el recorrido pide el domicilio fiscal: la reactivacion y el
  /// onboarding pendiente. Recuperar mis datos no lo pide desde el
  /// 2026-11-18, y anunciarlo era prometer un paso que no existe.
  final bool asksAddress;

  /// Sigue a la cedula.
  final VoidCallback onStart;

  /// Accion de volver.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => ProcessScaffold.at(
    process,
    onBack: onBack,
    title: reactivating
        ? 'Reactiva tu cuenta digital'
        : 'Recupera tus datos de acceso',
    subtitle: pending
        ? 'Ya reconocimos tu cuenta. La validamos con tu cédula y tu rostro.'
        : reactivating
        ? 'No necesitas recordar tu usuario ni tu clave: te identificamos con '
              'tu cédula y tu rostro, y te mostramos tu usuario.'
        : 'Sin fechas ni números de certificado, lo validaremos con tu cédula '
              'y tu rostro.',
    footer: AppButton.primary(
      key: const Key('recover_data_start'),
      label: 'Empezar',
      showArrow: true,
      onPressed: onStart,
    ),
    children: [
      GroupedList(
        rows: [
          ListRow(
            icon: LucideIcons.idCard,
            title: 'Cédula',
            description: pending
                ? 'La tomamos de tu cuenta'
                : 'Escanea con la cámara o escribe el número',
          ),
          const ListRow(
            icon: LucideIcons.scanFace,
            title: 'Rostro',
            description: 'Verificamos con el SAIME',
          ),
          const ListRow(
            icon: LucideIcons.mail,
            title: 'Correo y teléfono',
            description: 'Verifica con el código enviado',
          ),
          if (asksPassword)
            const ListRow(
              icon: LucideIcons.keyRound,
              title: 'Clave',
              description: 'Crea una clave nueva',
            ),
          if (asksAddress)
            const ListRow(
              icon: LucideIcons.mapPin,
              title: 'Domicilio fiscal',
              description: 'Confírmalo o corrígelo',
            ),
        ],
      ),
      const InfoBanner.info(
        message:
            'Al culminar el proceso, tu cuenta queda registrada e ingresas '
            'directo.',
      ),
    ],
  );
}
