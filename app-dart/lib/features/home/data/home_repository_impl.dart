import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/session_links.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/home/data/contributor_types_source.dart';
import 'package:seniat/features/home/data/home_demo_source.dart';
import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';
import 'package:seniat/features/home/domain/home_repository.dart';

/// Implementacion de [HomeRepository] sobre los datos de demostracion.
///
/// **No hay backend todavia.** Cuando exista, se agrega un
/// `ApiHomeRepository` junto a esta clase y el provider elige segun
/// `AppConfig.useFakeAuth`, igual que hace `authRemoteDataSource`. Ninguna
/// pantalla cambia: todas hablan con la interfaz.
class DemoHomeRepository implements HomeRepository {
  /// Crea el repositorio.
  ///
  /// [latency] simula la demora de red para que los estados de carga se vean de
  /// verdad durante el desarrollo. Un repositorio instantaneo esconde spinners
  /// que nunca se pintan y carreras que si existen en produccion.
  const DemoHomeRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada de cada consulta.
  final Duration latency;

  @override
  Future<Result<PersonalDashboard>> personalDashboard() async {
    await Future<void>.delayed(latency);
    return const Success(HomeDemoSource.personal);
  }

  @override
  Future<Result<CompanyDashboard>> companyDashboard(String rif) async {
    await Future<void>.delayed(latency);

    if (rif == HomeDemoSource.existingCompanyRif) {
      return const Success(HomeDemoSource.existingCompany);
    }

    // Se valida el RIF aunque los datos sean de demo: el camino "esa empresa no
    // es tuya" tiene que existir y ser alcanzable, porque es el que la pantalla
    // tiene que saber pintar cuando el backend real lo devuelva.
    if (rif != HomeDemoSource.companyRif) {
      return const Error(
        UnknownFailure(
          message: 'No encontramos esa empresa entre tus perfiles.',
        ),
      );
    }

    return const Success(HomeDemoSource.company);
  }

  @override
  List<LinkedCompany> linkedCompanies() => HomeDemoSource.personal.companies;
}

/// Implementacion de [HomeRepository] con la identidad de la sesion.
///
/// **Sin datos de demostracion** (decision de Ezequiel, 2026-11-23): el panel
/// es de quien es —nombre, RIF, correo y telefono— y sus empresas, que salen
/// del claim `empresas` de `/api/auth/me`. Lo demas del Inicio (carrusel,
/// tareas de la empresa, calendario) lo traen sus propios providers. Los
/// panel lleva solo eso: los contadores y avisos del prototipo se borraron
/// porque ninguna vista los pintaba.
///
/// **El Inicio no depende de `tax-payer` para aparecer.** Si esa consulta
/// falla, el nombre y el RIF salen de la identidad de sesion, y correo y
/// telefono quedan "No registrado".
///
/// Sin identidad de sesion no hay panel: es un error, no una plantilla.
class HomeRepositoryImpl implements HomeRepository {
  /// Crea el repositorio.
  const HomeRepositoryImpl({
    required this._identity,
    required this._taxpayer,
    required this._contributorTypes,
    this._links = SessionLinks.none,
  });

  /// Rotulo de la pastilla cuando el catalogo no responde.
  static const specialFallbackLabel = 'Contribuyente especial';

  final TaxpayerIdentity? _identity;
  final TaxpayerProfileSource _taxpayer;
  final ContributorTypesSource _contributorTypes;

  /// Empresas y origen de la sesion.
  final SessionLinks _links;

  static const _noIdentity = UnknownFailure(
    message: sessionTaxpayerUnavailableMessage,
  );

  @override
  Future<Result<PersonalDashboard>> personalDashboard() async {
    final identity = _identity;
    if (identity == null) return const Error(_noIdentity);
    final profile = (await _taxpayer.me()).valueOrNull;

    final taxId = identity.displayRif;
    final fullName = profile == null
        ? identity.displayName
        : TaxpayerFormat.name(profile);

    return Success(
      PersonalDashboard(
        firstName:
            TaxpayerFormat.givenName(profile?.firstName) ??
            TaxpayerFormat.givenName(identity.displayName) ??
            fullName,
        fullName: fullName,
        taxId: taxId,
        email:
            TaxpayerFormat.clean(profile?.email) ??
            TaxpayerFormat.notRegistered,
        phone:
            TaxpayerFormat.clean(profile?.fiscalAddress?.primaryPhone) ??
            TaxpayerFormat.notRegistered,
        companies: linkedCompanies(),
        isRifInactive: _isRifInactive(profile),
      ),
    );
  }

  @override
  Future<Result<CompanyDashboard>> companyDashboard(String rif) async {
    final identity = _identity;
    if (identity == null || rif != identity.displayRif) {
      return const Error(
        UnknownFailure(
          message: 'No encontramos esa empresa entre tus perfiles.',
        ),
      );
    }

    // Con la sesion de la empresa, `profile/me` es el de la empresa. Si no
    // responde, el panel sale igual: solo falta el aviso.
    final profile = (await _taxpayer.me()).valueOrNull;

    return Success(
      CompanyDashboard(
        legalName: identity.displayName,
        rif: identity.displayRif,
        personName: null,
        personRole: null,
        isSpecial: identity.isSpecial,
        regimeLabel: identity.isSpecial ? await _regimeLabel(identity) : null,
        isWithholdingAgent: identity.withholdingAgent,
        isRifInactive: _isRifInactive(profile),
      ),
    );
  }

  /// El RIF no esta activo, solo si `profile/me` lo dice (`rifActive:
  /// false`). La situacion del padron (`situation`) no se lee: es un control
  /// interno y no se le muestra al contribuyente (QA, 2026-12-07).
  static bool _isRifInactive(TaxpayerProfileDto? profile) =>
      profile?.rifActive == false;

  /// Empresas de la sesion, sin la cuenta a la que se vuelve.
  ///
  /// La "cuenta de casa" es el origen del switch o, sin switch, la propia
  /// identidad: ofrecerla como empresa a la que cambiarse seria ofrecer el
  /// lugar donde ya esta (o el que tiene su propio boton de volver).
  @override
  List<LinkedCompany> linkedCompanies() {
    final identity = _identity;
    if (identity == null) return const [];
    final homeRif = _links.origin?.rif ?? identity.rif;
    return [
      for (final company in _links.selectable(homeRif: homeRif))
        LinkedCompany(
          rif: company.displayRif,
          legalName: company.legalName,
          status: 'Vinculada',
          personRole: company.roleLabel,
        ),
    ];
  }

  /// Rotulo de la pastilla, con mayuscula inicial.
  ///
  /// El catalogo manda "CONTRIBUYENTE ESPECIAL"; la pastilla es un rotulo de
  /// la app, no un dato de documento, y va como "Contribuyente especial".
  Future<String> _regimeLabel(TaxpayerIdentity identity) async {
    final code = identity.regimeCode;
    final description = code == null
        ? null
        : await _contributorTypes.descriptionFor(code);
    if (description == null || description.trim().isEmpty) {
      return specialFallbackLabel;
    }
    final lower = description.trim().toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }
}
