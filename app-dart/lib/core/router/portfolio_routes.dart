import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/router/routes.dart';
import 'package:seniat/features/portfolio/presentation/screens/compliance_certificate_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/obligation_detail_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/requirement_detail_screen.dart';
import 'package:seniat/features/portfolio/presentation/screens/tax_portfolio_screen.dart';

/// Rutas de la Cartelera que no son la pestaña.
///
/// Se reparten en dos grupos, y el criterio es la barra inferior:
///
/// - **Mi Cartelera Fiscal cuelga de la pestaña** ([requirementsRoute]), asi
///   que se dibuja dentro del shell y la barra sigue marcando Cartelera. Antes
///   vivia en la raiz y la barra desaparecia entera: estando ahi no habia forma
///   de saber en que pestaña estabas parado ni de cambiar a otra.
/// - **Los dos detalles se empujan sobre el navigator raiz** ([build]), sin
///   barra, como el resto de las pantallas de detalle de la app.
///
/// **Las URL con parametro se arman con [pathFor] y nunca a mano.** Una ruta
/// con un `:id` sin resolver igual matchea, y el parametro toma el valor
/// literal `":id"`: no hay error ni pantalla en blanco, la app sigue andando
/// por el camino equivocado. Ya paso en el onboarding y el sintoma aparecio
/// cinco pantallas despues.
abstract final class PortfolioRoutes {
  /// Mi Cartelera Fiscal, con los requerimientos obligatorios.
  ///
  /// Cuelga de la pestaña, asi que empujarla desde donde sea —el menu de la
  /// empresa, un aviso, el asistente— activa la rama Cartelera y la barra lo
  /// refleja.
  static const requirements = '${Routes.homePortfolio}/$_requirementsSegment';

  /// Segmento de [requirements] relativo a la pestaña.
  static const _requirementsSegment = 'requerimientos';

  /// Detalle de un requerimiento. Patron, no URL: usar [requirementPath].
  static const requirementPattern = '/cartelera/requisito/:id';

  /// Detalle de una obligacion. Patron, no URL: usar [obligationPath].
  static const obligationPattern = '/obligacion/:id';

  /// Certificado de cumplimiento.
  static const certificate = '/cartelera/certificado';

  /// URL del detalle del requerimiento [id].
  static String requirementPath(String id) => pathFor(requirementPattern, id);

  /// URL del detalle de la obligacion [id].
  static String obligationPath(String id) => pathFor(obligationPattern, id);

  /// Reemplaza el unico parametro de [pattern] por [id].
  ///
  /// El `assert` final es el punto del ejercicio: si alguien agrega un patron
  /// con dos parametros y lo pasa por aca, la app falla en debug en vez de
  /// navegar a una ruta con un `:algo` literal adentro.
  @visibleForTesting
  static String pathFor(String pattern, String id) {
    final path = pattern.replaceFirst(':id', Uri.encodeComponent(id));
    assert(
      !path.contains(':'),
      'La ruta $path quedo con un parametro sin resolver',
    );
    return path;
  }

  /// Ruta de Mi Cartelera Fiscal, para colgar de la rama Cartelera del shell.
  ///
  /// Es la unica ruta de este archivo que **no** va en la raiz: se declara como
  /// hija de `Routes.homePortfolio` para conservar la barra inferior.
  static GoRoute requirementsRoute() => GoRoute(
    path: _requirementsSegment,
    builder: (context, state) => TaxPortfolioScreen(
      onBack: context.canPop() ? context.pop : null,
      onRequirement: (id) => context.push(requirementPath(id)),
      onCertificate: () => context.push(certificate),
    ),
  );

  /// Construye las rutas de detalle, que van sobre el navigator raiz.
  ///
  /// El certificado y el detalle de un requerimiento son de Mi Cartelera
  /// Fiscal, que no tiene backend: solo con `USE_FAKE_AUTH`.
  static List<RouteBase> build() => [
    if (AppConfig.useFakeAuth) ...[
      GoRoute(
        path: certificate,
        builder: (context, state) => ComplianceCertificateScreen(
          onBack: context.canPop() ? context.pop : null,
        ),
      ),
      GoRoute(
        path: requirementPattern,
        builder: (context, state) => RequirementDetailScreen(
          requirementId: state.pathParameters['id'] ?? '',
          onBack: context.canPop() ? context.pop : null,
        ),
      ),
    ],
    GoRoute(
      path: obligationPattern,
      builder: (context, state) => ObligationDetailScreen(
        obligationId: state.pathParameters['id'] ?? '',
        onBack: context.canPop() ? context.pop : null,
      ),
    ),
  ];
}
