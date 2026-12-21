import 'package:seniat/features/profile/domain/entities/linked_company_detail.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';

/// Datos de demostracion de Perfil.
///
/// **Es el unico archivo de la feature con datos inventados.** Los valores son
/// los mismos que ya usa `HomeDemoSource` para Mariana Salas: correo, telefono
/// y certificado. El domicilio y la cantidad de empresas no se simulan: sin
/// un dato del padron se muestran como no registrados. No se importa aquella
/// clase —CLAUDE.md prohibe que una feature dependa de otra—, asi que el resto
/// del dato se repite a conciencia.
///
/// Nada de lo que hay aca es un dato real.
abstract final class ProfileDemoSource {
  /// Identidad digital de la persona que inicia sesion en la demo.
  static const profile = UserProfile(
    fullName: 'Mariana Salas',
    taxId: 'V123456789',
    givenNames: 'Mariana',
    surnames: 'Salas',
    email: 'mariana.salas@ejemplo.test',
    phone: '0412-000-0001',
    address: 'NO REGISTRADO',
    fiscalYearEnd: '31/Diciembre',
    certificate: 'Vigente · vence 10/01/2027',
  );

  /// Empresas vinculadas.
  ///
  /// Es una sola, la misma del selector de perfiles del Inicio.
  static const companies = <LinkedCompanyDetail>[
    LinkedCompanyDetail(
      legalName: 'Inversiones Orinoco Digital, C.A.',
      rif: 'J000000022',
      status: 'Activo',
      role: 'Accionista',
    ),
  ];

  /// Desde cuando la persona esta en cada empresa de [companies].
  static final companiesSince = {'J000000022': DateTime(2025, 6, 15)};
}
