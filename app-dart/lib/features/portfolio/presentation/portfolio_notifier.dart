import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/presentation/portfolio_providers.dart';

part 'portfolio_notifier.g.dart';

/// Desactiva el reintento automatico de Riverpod para estos providers.
///
/// Mismo motivo que en `HomeNotifier`: el default de Riverpod 3 son reintentos
/// ilimitados ante cualquier fallo, y sobre un `build()` que pega a la red eso
/// significa golpear la red para siempre en segundo plano. La recuperacion es
/// explicita, con el boton "Reintentar" de la pantalla.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// La Cartelera del perfil activo: por pagar y pagadas.
///
/// **Observa `activeProfileProvider`**, asi que cambiar de perfil recarga la
/// lista. Es lo que se quiere: la v10 prohibe que una obligacion empresarial
/// aparezca en el espacio personal, ni siquiera por un frame.
///
/// Sin `keepAlive`: la respuesta es `no-store`, y la guia pide volver a
/// consultar al abrir la pantalla.
@Riverpod(retry: _noAutoRetry)
class BillboardNotifier extends _$BillboardNotifier {
  /// Carga la cartelera del perfil activo.
  @override
  Future<TaxBillboard> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(portfolioRepositoryProvider);

    return switch (await repository.billboard(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}

/// Calendario del perfil activo: la pestaña Calendario.
///
/// Aparte de [BillboardNotifier] porque son dos fuentes: la Cartelera mira
/// 30 dias para atras y para adelante (`/api/obligaciones/cartelera`) y el
/// Calendario lo que vence de hoy a 12 meses (`/api/obligaciones/calendario`).
@Riverpod(retry: _noAutoRetry)
class ObligationScheduleNotifier extends _$ObligationScheduleNotifier {
  /// Carga el calendario del perfil activo.
  @override
  Future<ObligationSchedule> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(portfolioRepositoryProvider);

    return switch (await repository.schedule(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}

/// Cartelera Fiscal del perfil activo.
///
/// Es un provider aparte y no un campo del anterior porque son dos pantallas
/// distintas: quien abre la Cartelera no necesariamente entra a Mi Cartelera
/// Fiscal, y cargar los requerimientos y sus soportes para todo el que mira la
/// lista de obligaciones seria trabajo tirado.
@Riverpod(retry: _noAutoRetry)
class TaxPortfolioNotifier extends _$TaxPortfolioNotifier {
  /// Carga la cartelera del perfil activo.
  @override
  Future<TaxPortfolio> build() async {
    final profile = ref.watch(activeProfileProvider);
    final repository = ref.watch(portfolioRepositoryProvider);

    return switch (await repository.portfolio(profile)) {
      Success(:final value) => value,
      Error(:final failure) => throw FailureException(failure),
    };
  }
}
