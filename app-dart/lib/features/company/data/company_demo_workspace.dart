import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/features/company/domain/entities/company_organisation.dart';
import 'package:seniat/features/company/domain/entities/company_work.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';

/// Datos de demostracion del espacio de empresa.
///
/// **Es el unico archivo de la feature con datos inventados.** Los valores
/// coinciden con los que ya usan `HomeDemoSource`, `PortfolioDemoSource` y
/// `DocumentsDemoSource`: la licencia municipal vence el 10/08/2026, hay tres
/// obligaciones pendientes y un accionista con onboarding pendiente. Las
/// features no se importan entre si —CLAUDE.md lo prohibe—, asi que el dato se
/// repite a conciencia.
///
/// La fecha de referencia es el **28/07/2026**.
///
/// Nada de lo que hay aca es un dato real.
abstract final class CompanyDemoWorkspace {
  /// RIF de la empresa de la demo.
  static const rif = 'J000000022';

  /// Razon social.
  static const legalName = 'Inversiones Orinoco Digital, C.A.';

  /// El espacio de trabajo, con el rol de accionista como punto de partida.
  ///
  /// El accionista es el rol con el que la demo entra —es Mariana Salas, la
  /// misma que inicia sesion— y ademas el mas restringido, asi que es el que
  /// mejor deja ver el sistema de permisos apenas se abre la app.
  static const workspace = CompanyWorkspace(
    legalName: legalName,
    taxId: rif,
    role: CompanyRole.shareholder,
    tasks: _tasks,
    activity: _activity,
    structure: _structure,
  );

  /// Las tareas del prototipo (`TAREAS` de `datos/empresa.ts`) que siguen en
  /// el diseno del 21/11 (PJ-25): sin firmar, autorizar pagos, preparar
  /// declaraciones ni facturacion, que la app no hace.
  static const _tasks = <CompanyTask>[
    CompanyTask(
      title: 'Registro pendiente de Andrés León',
      module: 'Personas',
      author: 'Sistema',
      deadline: 'Sin fecha',
      status: 'Pendiente',
      priority: WorkPriority.medium,
      visibleTo: {CompanyRole.shareholder},
    ),
    CompanyTask(
      title: 'Retenciones de IVA de julio 2026',
      module: 'Retenciones',
      author: 'Sistema',
      deadline: '15/08/2026',
      status: 'Pendiente',
      priority: WorkPriority.medium,
      visibleTo: {CompanyRole.accountant, CompanyRole.legalRepresentative},
    ),
    CompanyTask(
      title: 'Licencia municipal por renovar',
      module: 'Cartelera',
      author: 'Cartelera fiscal',
      deadline: '10/08/2026',
      status: 'Por renovar',
      priority: WorkPriority.medium,
      visibleTo: {
        CompanyRole.accountant,
        CompanyRole.legalRepresentative,
        CompanyRole.shareholder,
      },
    ),
  ];

  /// Actividad y auditoria: los `REGISTROS` del prototipo, sin facturacion.
  static const _activity = <CompanyActivityEntry>[
    CompanyActivityEntry(
      person: 'Ana Pérez',
      role: 'Autorizada',
      action: 'Preparó el borrador de la declaración de IVA de julio 2026',
      module: 'Declaraciones',
      time: '28/07/2026, 14:30',
      outcome: 'Borrador guardado',
    ),
    CompanyActivityEntry(
      person: 'Mariana Salas',
      role: 'Accionista',
      action: 'Consultó el estado general de la empresa',
      module: 'Inicio',
      time: '28/07/2026, 10:45',
      outcome: 'Consulta realizada',
    ),
    CompanyActivityEntry(
      person: 'Carlos Rivas',
      role: 'Representante legal',
      action: 'Vinculó su identidad y activó la empresa',
      module: 'Registro',
      time: '28/07/2026, 10:20',
      outcome: 'Empresa activada',
    ),
    CompanyActivityEntry(
      person: 'Ana Pérez',
      role: 'Autorizada',
      action: 'Envió la declaración de IVA de junio a revisión',
      module: 'Declaraciones',
      time: '05/07/2026, 16:12',
      outcome: 'En revisión',
    ),
  ];

  static const _structure = CompanyStructure(
    beneficialOwnersUpdatedAt: '28/07/2026',
    shareholders: [
      CompanyShareholder(
        name: 'Mariana Salas',
        document: 'V-00.000.001',
        share: '55%',
        isBeneficialOwner: true,
        accountStatus: 'Activa',
      ),
      CompanyShareholder(
        name: 'Andrés León',
        document: 'V-00.000.003',
        share: '45%',
        isBeneficialOwner: true,
        accountStatus: 'Onboarding pendiente',
      ),
    ],
    representatives: [
      CompanyRepresentative(
        name: 'Carlos Rivas',
        document: 'V-00.000.002',
        position: 'Representante Legal',
        term: 'Indefinido',
        accountStatus: 'Activa',
      ),
    ],
  );
}
