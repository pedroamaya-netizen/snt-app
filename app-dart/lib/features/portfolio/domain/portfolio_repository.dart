import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';

/// Datos de la Cartelera, para el perfil que este operando.
///
/// Es Dart puro: no conoce `dio`, ni DTOs, ni Flutter.
///
/// **Nunca lanza.** Todo camino de error viaja como `Error<Failure>` dentro del
/// [Result], igual que `HomeRepository`.
///
/// **Los dos metodos reciben el [ActiveProfile] y no un RIF suelto.** La v10
/// prohibe mezclar obligaciones y documentos entre el espacio personal y el
/// empresarial, y esa separacion se hace aca: si la firma tomara un `String`,
/// nada impediria que una pantalla personal pidiera la cartelera de una empresa
/// y la mostrara con rotulos personales.
///
/// Fuentes:
///
/// | Que | Perfil personal | Perfil de empresa |
/// |---|---|---|
/// | [billboard] | `GET /api/obligaciones/cartelera` (real) | real la de la sesion; demo la vinculada |
/// | [schedule] | `GET /api/obligaciones/calendario` (real) | real la de la sesion; demo la vinculada |
/// | [portfolio] | demo | demo |
abstract interface class PortfolioRepository {
  /// La Cartelera del perfil: lo que vence o vencio en 30 dias sin pagar y
  /// lo pagado en los ultimos 30.
  Future<Result<TaxBillboard>> billboard(ActiveProfile profile);

  /// Calendario del perfil: lo que vence de hoy a 12 meses. En el personal y
  /// en la empresa de la sesion, `GET /api/obligaciones/calendario`.
  Future<Result<ObligationSchedule>> schedule(ActiveProfile profile);

  /// Cartelera Fiscal del perfil, con sus requerimientos y soportes.
  Future<Result<TaxPortfolio>> portfolio(ActiveProfile profile);
}
