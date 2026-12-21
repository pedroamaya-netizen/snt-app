import 'package:go_router/go_router.dart';

/// Nombre con el que se mide la pantalla visible, o `null` si no hay una que
/// medir (todavia no hay rutas, o go_router muestra su pantalla de error).
///
/// Es el **patron** de la ruta (`/empresa/personas/:id`) y no la URL: hay
/// rutas con un id en el camino y con el RIF en la query
/// (`/empresa/sin-activar?rif=...`), y eso no puede llegar a Google. El
/// patron sale de las rutas declaradas, asi que nunca trae un dato del
/// usuario, y no lleva la query.
///
/// Si la pantalla visible se apilo con `push`, cuenta la apilada y no la de
/// abajo: es la que el usuario esta viendo.
String? analyticsScreenName(RouteMatchList configuration) {
  if (configuration.isEmpty || configuration.isError) return null;
  final last = configuration.last;
  if (last is ImperativeRouteMatch) return analyticsScreenName(last.matches);
  final path = configuration.fullPath;
  return path.isEmpty ? null : path;
}
