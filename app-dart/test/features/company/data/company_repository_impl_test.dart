import 'package:flutter_test/flutter_test.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/company_role.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/features/company/data/company_demo_workspace.dart';
import 'package:seniat/features/company/data/company_repository_impl.dart';
import 'package:seniat/features/company/domain/entities/company_workspace.dart';

const _repository = DemoCompanyRepository(latency: Duration.zero);
const CompanyWorkspace _workspace = CompanyDemoWorkspace.workspace;

const _special = TaxpayerIdentity(
  rif: 'J000000035',
  displayName: 'EMPRESA ESPECIAL DE PRUEBA C.A',
  personhood: Personhood.legal,
  regimeCode: '10',
);

void main() {
  test('un RIF ajeno devuelve Error', () async {
    expect(
      await _repository.workspace('J999999999'),
      isA<Error<CompanyWorkspace>>(),
    );
  });

  test('el RIF de la demo devuelve el espacio de trabajo', () async {
    final result = await _repository.workspace(CompanyDemoWorkspace.rif);

    expect(
      (result as Success<CompanyWorkspace>).value.legalName,
      'Inversiones Orinoco Digital, C.A.',
    );
  });

  group('permisos por rol', () {
    test('el representante legal puede todo', () {
      const role = CompanyRole.legalRepresentative;

      for (final permission in CompanyPermission.values) {
        expect(
          role.can(permission),
          isTrue,
          reason: 'el representante deberia poder ${permission.name}',
        );
      }
    });

    test('la contadora prepara pero no firma ni paga', () {
      const role = CompanyRole.accountant;

      expect(role.can(CompanyPermission.file), isTrue);
      expect(role.can(CompanyPermission.sign), isFalse);
      expect(role.can(CompanyPermission.pay), isFalse);
    });

    test('la operadora de facturación solo factura', () {
      const role = CompanyRole.invoicingOperator;

      expect(role.can(CompanyPermission.invoice), isTrue);
      expect(role.can(CompanyPermission.file), isFalse);
      expect(role.can(CompanyPermission.sign), isFalse);
    });

    test('el accionista solo consulta y ve la estructura', () {
      const role = CompanyRole.shareholder;

      expect(role.permissions, {
        CompanyPermission.consult,
        CompanyPermission.structure,
      });
    });

    test('quien autoriza es siempre el representante legal', () {
      // La pantalla de accion restringida apunta a el, asi que tiene que ser
      // el unico con todos los permisos.
      expect(CompanyRole.authoriser, CompanyRole.legalRepresentative);
      expect(
        CompanyRole.authoriser.permissions.length,
        CompanyPermission.values.length,
      );
    });
  });

  group('tareas por rol', () {
    test('cada rol ve solo lo suyo', () {
      // Una tarea de facturacion no le sirve a la contadora, y mostrarsela para
      // que descubra que no puede hacer nada es peor que no mostrarsela.
      for (final role in CompanyRole.values) {
        final tasks = _workspace.withRole(role).tasksForRole;

        for (final task in tasks) {
          expect(
            task.visibleTo,
            contains(role),
            reason: '${role.name} no deberia ver "${task.title}"',
          );
        }
      }
    });

    test('el registro pendiente es solo del accionista (PJ-25)', () {
      List<String> titles(CompanyRole role) => [
        for (final task in _workspace.withRole(role).tasksForRole) task.title,
      ];

      expect(
        titles(CompanyRole.shareholder),
        contains('Registro pendiente de Andrés León'),
      );
      expect(
        titles(CompanyRole.legalRepresentative),
        isNot(contains('Registro pendiente de Andrés León')),
      );
    });

    test('sin firmar, autorizar pagos ni preparar declaraciones', () {
      for (final task in _workspace.tasks) {
        expect(task.title, isNot(startsWith('Firmar')));
        expect(task.title, isNot(startsWith('Autorizar')));
        expect(task.title, isNot(startsWith('Preparar')));
      }
    });

    test('ninguna tarea queda sin rol que la vea', () {
      // Una tarea invisible para los cuatro roles no la resuelve nadie.
      for (final task in _workspace.tasks) {
        expect(
          task.visibleTo,
          isNotEmpty,
          reason: '"${task.title}" no la ve ningún rol',
        );
      }
    });
  });

  group('campos derivados', () {
    test('withRole cambia el rol y nada más', () {
      final updated = _workspace.withRole(CompanyRole.accountant);

      expect(updated.role, CompanyRole.accountant);
      expect(updated.legalName, _workspace.legalName);
      expect(updated.tasks, _workspace.tasks);
    });

    test('la estructura detecta el accionista sin onboarding', () {
      // Es el mismo "1 accionista con onboarding pendiente" del Inicio.
      expect(_workspace.structure.allShareholdersOnboarded, isFalse);
      expect(_workspace.structure.beneficialOwners, hasLength(2));
    });

    test('la participación accionaria suma 100%', () {
      final total = _workspace.structure.shareholders
          .map((s) => int.parse(s.share.replaceAll('%', '')))
          .reduce((a, b) => a + b);

      expect(total, 100);
    });
  });

  group('CompanyRepositoryImpl', () {
    test('la empresa propia: su nombre y nada de la demo', () async {
      const repo = CompanyRepositoryImpl(identity: _special);

      final workspace = (await repo.workspace(
        'J000000035',
      ) as Success<CompanyWorkspace>).value;

      expect(workspace.legalName, 'EMPRESA ESPECIAL DE PRUEBA C.A');
      expect(workspace.taxId, 'J000000035');
      // Sin backend para tareas por rol ni estructura: vacias, no inventadas.
      expect(workspace.tasks, isEmpty);
      expect(workspace.activity, isEmpty);
      expect(workspace.structure.shareholders, isEmpty);
      expect(workspace.structure.representatives, isEmpty);
    });

    test('otro RIF es un error, no la demo', () async {
      const repo = CompanyRepositoryImpl(identity: _special);

      final result = await repo.workspace('J999999999');

      expect(result.failureOrNull, isNotNull);
    });

    test('sin identidad es un error, no la demo', () async {
      const repo = CompanyRepositoryImpl(identity: null);

      final result = await repo.workspace(CompanyDemoWorkspace.rif);

      expect(result.failureOrNull, isNotNull);
    });
  });
}
