import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/profile_context.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/tax_account/tax_account_source.dart';
import 'package:seniat/features/portfolio/data/billboard_mapper.dart';
import 'package:seniat/features/portfolio/data/calendar_obligation_mapper.dart';
import 'package:seniat/features/portfolio/data/portfolio_demo_source.dart';
import 'package:seniat/features/portfolio/domain/entities/calendar_day.dart';
import 'package:seniat/features/portfolio/domain/entities/obligation_schedule.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_billboard.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_obligation.dart';
import 'package:seniat/features/portfolio/domain/entities/tax_portfolio.dart';
import 'package:seniat/features/portfolio/domain/portfolio_repository.dart';

/// Implementacion de demostracion de [PortfolioRepository].
///
/// Sirve los datos de [PortfolioDemoSource] con una latencia simulada, para que
/// el estado de carga de la pantalla se vea al recorrer la app en vez de
/// aparecer solo en produccion.
///
/// **Aca es donde se separan los dos espacios.** El perfil entra como
/// [ActiveProfile] y el `switch` decide que conjunto devolver; ninguna pantalla
/// recibe datos del otro perfil ni tiene que filtrarlos.
class DemoPortfolioRepository implements PortfolioRepository {
  /// Crea el repositorio.
  ///
  /// [latency] es cero en los tests: `pumpAndSettle` se cuelga esperando un
  /// timer real.
  const DemoPortfolioRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada de cada consulta.
  final Duration latency;

  /// RIF de la unica empresa que la demo reconoce.
  static const knownCompanyRif = 'J000000022';

  /// La Cartelera de la demo son sus obligaciones pendientes, sin pagos ni
  /// fecha de cobertura: no es la cartelera oficial.
  @override
  Future<Result<TaxBillboard>> billboard(ActiveProfile profile) async {
    return switch (await _obligations(profile)) {
      Success(:final value) => Success(
        TaxBillboard(
          due: [
            for (final obligation in value)
              if (obligation.status != ObligationStatus.completed) obligation,
          ],
          paid: const [],
        ),
      ),
      Error(:final failure) => Error<TaxBillboard>(failure),
    };
  }

  Future<Result<List<TaxObligation>>> _obligations(
    ActiveProfile profile,
  ) async {
    await Future<void>.delayed(latency);

    return switch (profile) {
      PersonalProfile() => const Success(
        PortfolioDemoSource.personalObligations,
      ),
      CompanyProfileSelection(:final rif) =>
        rif == knownCompanyRif
            ? const Success(PortfolioDemoSource.companyObligations)
            : const Error(_unknownCompany),
    };
  }

  /// El calendario de la demo son sus obligaciones con fecha, sin decir
  /// hasta donde llega: no es un calendario oficial.
  @override
  Future<Result<ObligationSchedule>> schedule(ActiveProfile profile) async {
    return switch (await _obligations(profile)) {
      Success(:final value) => Success(
        ObligationSchedule(
          obligations: [
            for (final obligation in value)
              if (obligation.dueDate != null) obligation,
          ],
        ),
      ),
      Error(:final failure) => Error<ObligationSchedule>(failure),
    };
  }

  @override
  Future<Result<TaxPortfolio>> portfolio(ActiveProfile profile) async {
    await Future<void>.delayed(latency);

    return switch (profile) {
      PersonalProfile() => const Success(
        PortfolioDemoSource.personalPortfolio,
      ),
      CompanyProfileSelection(:final rif) =>
        rif == knownCompanyRif
            ? const Success(PortfolioDemoSource.companyPortfolio)
            : const Error(_unknownCompany),
    };
  }

  /// Que se devuelve cuando piden el RIF de una empresa no vinculada.
  ///
  /// Es el mismo criterio y el mismo texto que usa `DemoHomeRepository`: la app
  /// puede pedir cualquier RIF y el servidor lo rechaza. La autorizacion la
  /// valida el backend, nunca el cliente.
  static const _unknownCompany = UnknownFailure(
    message: 'No encontramos esa empresa entre tus perfiles.',
  );
}

/// Implementacion de [PortfolioRepository] con la identidad de la sesion.
///
/// **Las obligaciones del contribuyente de la sesion son reales**: la
/// cartelera de `GET /api/obligaciones/cartelera` y el calendario de
/// `GET /api/obligaciones/calendario`, que el backend resuelve con el token.
/// Aplica tanto a una persona como a una empresa que inicio sesion o entro
/// con `signin-switch`.
///
/// **Sin datos de demostracion** (decision de Ezequiel, 2026-11-23): una
/// empresa que no es la de la sesion es un error (consultar a otro
/// contribuyente responde 403), y Mi Cartelera Fiscal va sin requerimientos,
/// que el servicio no tiene. La plantilla del prototipo ([demo]) solo existe
/// con `USE_FAKE_AUTH`.
class PortfolioRepositoryImpl implements PortfolioRepository {
  /// Crea el repositorio.
  const PortfolioRepositoryImpl({
    required this._identity,
    required this._taxAccount,
    this.demo,
    this.clock = DateTime.now,
  });

  final TaxpayerIdentity? _identity;
  final TaxAccountSource _taxAccount;

  /// De donde sale "hoy" para el `desde` del calendario. Los tests lo fijan.
  final DateTime Function() clock;

  /// Cuantos meses atras pide el calendario, contando desde el dia 1 del
  /// mes actual. El backend acepta hasta 24; 12 deja margen para un reloj
  /// del telefono atrasado, que con 24 justos daria
  /// `CALENDAR_FROM_OUT_OF_RANGE`.
  static const calendarLookbackMonths = 12;

  /// La plantilla del prototipo, solo con `USE_FAKE_AUTH`.
  final PortfolioRepository? demo;

  static const _notOwn = UnknownFailure(
    message: 'No encontramos esa empresa entre tus perfiles.',
  );

  /// Los errores salen con el texto del servicio, completado donde el
  /// servicio no dice nada ([billboardFailure]).
  @override
  Future<Result<TaxBillboard>> billboard(ActiveProfile profile) async {
    if (profile is CompanyProfileSelection &&
        !isSessionAccount(profile, _identity)) {
      return demo?.billboard(_templateFor(profile)) ??
          Future.value(const Error(_notOwn));
    }

    return switch (await _taxAccount.billboard()) {
      Success(:final value) => Success(value.toBillboard()),
      Error(:final failure) => Error<TaxBillboard>(billboardFailure(failure)),
    };
  }

  /// El de la sesion es real; una empresa vinculada sigue en la demo, por la
  /// misma razon que [billboard]. Se pide desde el dia 1 del mes de hace
  /// [calendarLookbackMonths] meses, para que se vean las vencidas.
  @override
  Future<Result<ObligationSchedule>> schedule(ActiveProfile profile) async {
    if (profile is CompanyProfileSelection &&
        !isSessionAccount(profile, _identity)) {
      return demo?.schedule(_templateFor(profile)) ??
          Future.value(const Error(_notOwn));
    }

    final from = CalendarDay.of(
      clock(),
    ).monthStart(offset: -calendarLookbackMonths);
    final result = await _taxAccount.obligationCalendar(
      from: DateTime(from.year, from.month, from.day),
    );
    return switch (result) {
      Success(:final value) => Success(value.toSchedule(coveredFrom: from)),
      Error(:final failure) => Error<ObligationSchedule>(failure),
    };
  }

  @override
  Future<Result<TaxPortfolio>> portfolio(ActiveProfile profile) async {
    final demo = this.demo;
    if (demo != null) return demo.portfolio(_templateFor(profile));
    final identity = _identity;
    if (identity == null) {
      return const Error(
        UnknownFailure(message: sessionTaxpayerUnavailableMessage),
      );
    }
    if (!isSessionAccount(profile, identity)) return const Error(_notOwn);
    return Success(
      TaxPortfolio(
        ownerName: identity.displayName,
        ownerTaxId: identity.displayRif,
        requirements: const [],
      ),
    );
  }

  /// Perfil que se le pide a la demo: su empresa conocida si es la propia.
  ActiveProfile _templateFor(ActiveProfile profile) {
    final identity = _identity;
    return switch (profile) {
      CompanyProfileSelection() when isSessionAccount(profile, identity) =>
        const CompanyProfileSelection(DemoPortfolioRepository.knownCompanyRif),
      _ => profile,
    };
  }
}
