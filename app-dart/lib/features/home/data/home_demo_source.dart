import 'package:seniat/features/home/domain/entities/company_dashboard.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';
import 'package:seniat/features/home/domain/entities/personal_dashboard.dart';

/// Datos de demostracion del Inicio.
///
/// **Es el unico archivo de la feature con datos inventados**, y es a
/// proposito: cuando exista el backend se reemplaza por un datasource remoto y
/// ninguna pantalla se entera, porque reciben estos valores por el notifier.
///
/// Los valores son literalmente los que muestran las maquetas
/// (`design seniat/Home/`), y la empresa es la misma que usa
/// `CompanyDemoSource` del onboarding —Inversiones Orinoco Digital, C.A.— para
/// que las dos features cuenten la misma historia. No se importa esa clase:
/// CLAUDE.md prohibe que una feature dependa de otra, asi que el dato se repite
/// a conciencia.
///
/// Nada de lo que hay aca es un dato real.
abstract final class HomeDemoSource {
  /// RIF de la empresa que ya tenia usuario SENIAT en el onboarding.
  static const existingCompanyRif = 'J000000011';

  /// RIF de la empresa vinculada. Es la clave del selector de perfil.
  static const companyRif = 'J000000022';

  /// Panel de Mariana Salas, como en `1.Home Persona Natural.png`.
  static const personal = PersonalDashboard(
    firstName: 'Mariana',
    fullName: 'Mariana Salas',
    taxId: 'V123456789',
    email: 'mariana.salas@ejemplo.test',
    phone: '0412-000-0001',
    companies: [
      LinkedCompany(
        rif: companyRif,
        legalName: 'Inversiones Orinoco Digital, C.A.',
        status: 'Activa',
        personRole: 'Accionista',
        pendingTasks: 3,
      ),
    ],
  );

  /// Panel de la empresa, como en el rediseño del Inicio de empresa.
  static const company = CompanyDashboard(
    legalName: 'Inversiones Orinoco Digital, C.A.',
    rif: companyRif,
    personName: 'Mariana',
    personRole: 'Accionista',
  );

  /// Panel demo de la empresa que entro con su usuario SENIAT anterior.
  static const existingCompany = CompanyDashboard(
    legalName: 'Comercializadora Horizonte, C.A.',
    rif: existingCompanyRif,
    personName: 'Carlos',
    personRole: 'Representante Legal',
  );
}
