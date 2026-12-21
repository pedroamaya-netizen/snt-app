import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_entry_detail_screen.dart';
import 'package:seniat/features/account_statement/presentation/screens/account_statement_screen.dart';

/// Rutas del Estado de cuenta (antes «Mis pagos»).
///
/// Una sola ruta para la persona y la empresa: la cuenta tributaria sale del
/// token, y la pantalla suma No conciliados cuando el perfil activo es una
/// empresa. Se empuja sobre el navigator raiz, como las demas pantallas de
/// detalle: no es una pestaña.
abstract final class AccountStatementRoutes {
  /// Estado de cuenta, en Transacciones.
  static const screen = '/estado-cuenta';

  /// Parametro de la vista de entrada (`StatementView.param`).
  static const viewParam = 'vista';

  /// Estado de cuenta en Compromisos.
  static const commitments = '$screen?$viewParam=compromisos';

  /// Estado de cuenta en No conciliados (solo empresa; la persona cae en
  /// Transacciones).
  static const unreconciled = '$screen?$viewParam=no-conciliados';

  /// Detalle de una fila. Viaja como `extra` (`AccountEntryDetail`).
  static const detail = '$screen/detalle';

  /// Construye las rutas.
  static List<RouteBase> build() => [
    GoRoute(
      path: screen,
      builder: (context, state) => AccountStatementScreen(
        onBack: context.canPop() ? context.pop : null,
        initialView:
            StatementView.fromParam(state.uri.queryParameters[viewParam]) ??
            StatementView.transactions,
        onOpenDetail: (detail) => unawaited(
          context.push(AccountStatementRoutes.detail, extra: detail),
        ),
      ),
      routes: [
        GoRoute(
          path: 'detalle',
          // Sin el detalle en `extra` (una restauracion de estado) no hay
          // nada que mostrar: vuelve al Estado de cuenta.
          redirect: (context, state) =>
              state.extra is AccountEntryDetail ? null : screen,
          builder: (context, state) => AccountEntryDetailScreen(
            detail: state.extra! as AccountEntryDetail,
            onBack: context.canPop() ? context.pop : null,
          ),
        ),
      ],
    ),
  ];
}
