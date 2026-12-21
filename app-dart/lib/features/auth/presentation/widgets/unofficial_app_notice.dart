import 'package:flutter/material.dart';
import 'package:seniat/core/widgets/info_banner.dart';

/// Aviso de que esta copia de SeniatApp no es la oficial.
///
/// Lo muestra la pantalla propia y, dentro del login, el lugar donde iria el
/// formulario. No navega ni tiene botones: quien lo usa pone la salida.
class UnofficialAppNotice extends StatelessWidget {
  /// Crea el aviso.
  const UnofficialAppNotice({super.key});

  /// Titulo del aviso.
  static const title = 'Esta copia de SeniatApp no es oficial';

  /// Cuerpo del aviso.
  static const body =
      'Por tu seguridad, no puedes iniciar sesión, activar tu cuenta ni '
      'recuperar tus datos desde aquí. Descarga SeniatApp desde la tienda '
      'oficial.';

  @override
  Widget build(BuildContext context) {
    return const InfoBanner.error(
      key: Key('unofficial_app_notice'),
      title: title,
      message: body,
    );
  }
}
