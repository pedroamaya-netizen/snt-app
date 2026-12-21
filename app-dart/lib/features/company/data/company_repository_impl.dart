import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/domain/company_repository.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';

/// Implementacion de demostracion de [CompanyRepository].
class DemoCompanyRepository implements CompanyRepository {
  /// Crea el repositorio.
  const DemoCompanyRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  @override
  Future<Result<CompanyWorkspace>> workspace(String rif) async {
    await Future<void>.delayed(latency);

    if (rif != CompanyDemoWorkspace.rif) {
      return const Error(
        UnknownFailure(
          message: 'No encontramos esa empresa entre tus perfiles.',
        ),
      );
    }

    return const Success(CompanyDemoWorkspace.workspace);
  }
}

/// Implementacion de [CompanyRepository] con la identidad de la sesion.
///
/// **Sin datos de demostracion** (decision de Ezequiel, 2026-11-23): no hay
/// endpoint para tareas por rol ni la estructura de este espacio, asi
/// que van vacias y cada pantalla muestra lo real que tiene (las tareas de
/// `companies/me/tasks`, la estructura de `companies/me/relationships`). Lo
/// que es real aca es de quien es la empresa: razon social y RIF.
///
/// Solo existe la empresa de la sesion: otro RIF, o sin identidad, es un
/// error, no una plantilla.
class CompanyRepositoryImpl implements CompanyRepository {
  /// Crea el repositorio.
  const CompanyRepositoryImpl({required this._identity});

  final TaxpayerIdentity? _identity;

  @override
  Future<Result<CompanyWorkspace>> workspace(String rif) async {
    final identity = _identity;
    if (identity == null || rif != identity.displayRif) {
      return const Error(
        UnknownFailure(
          message: 'No encontramos esa empresa entre tus perfiles.',
        ),
      );
    }
    return Success(
      CompanyWorkspace(
        legalName: identity.displayName,
        taxId: identity.displayRif,
        // El rol real llega con B-01; el que decide permisos en la vista es
        // el del notifier (`withRole`).
        role: CompanyRole.administrator,
        tasks: const [],
        activity: const [],
        structure: const CompanyStructure(
          shareholders: [],
          representatives: [],
          beneficialOwnersUpdatedAt: '',
        ),
        isOwnAccount: true,
      ),
    );
  }
}
