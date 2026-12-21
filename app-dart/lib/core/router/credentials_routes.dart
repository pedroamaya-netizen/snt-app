import 'package:go_router/go_router.dart';
import 'package:seniat/core/router/profile_routes.dart';
import 'package:seniat/features/credentials/presentation/screens/tax_id_receipt_screen.dart';

/// Rutas de las credenciales del perfil activo.
///
/// Se empujan sobre el navigator raiz y se alcanzan desde el Inicio, desde
/// Perfil y desde el menu Más de la empresa. Ninguna lleva parametro: **la
/// credencial que muestran es la del perfil activo**, no una que se pase por
/// URL. Poner el RIF en la ruta permitiria abrir la credencial de una empresa
/// desde el espacio personal con solo escribir la direccion.
abstract final class CredentialsRoutes {
  /// Comprobante de RIF ("Datos personales y RIF").
  static const taxId = '/rif';

  /// Construye las rutas.
  static List<RouteBase> build() => [
    GoRoute(
      path: taxId,
      builder: (context, state) => TaxIdReceiptScreen(
        onBack: context.canPop() ? context.pop : null,
        onUpdate: () => context.push<bool>(ProfileRoutes.rifUpdate),
      ),
    ),
  ];
}
