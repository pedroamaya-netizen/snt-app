import 'package:seniat/features/onboarding/domain/entities/company_access.dart';

/// Datos de prueba del acceso a una empresa: anexo C de la spec del rediseno.
abstract final class CompanyAccessDemoSource {
  /// Estado de cada cedula de prueba, por su numero.
  static const standings = <int, CompanyAccessStanding>{
    11111111: CompanyAccessStanding.linked,
    22222222: CompanyAccessStanding.linkedWithoutPassword,
    33333333: CompanyAccessStanding.unlinked,
    44444444: CompanyAccessStanding.unlinkedPending,
    55555555: CompanyAccessStanding.requestPending,
    66666666: CompanyAccessStanding.requestRejected,
  };

  /// Nombre y contactos de cada cedula de prueba (`PERSONAS` de SeniatApp 2).
  static const people = <int, CompanyTestPerson>{
    11111111: CompanyTestPerson(
      fullName: 'Andrea Méndez',
      email: 'andrea.mendez@correo.com',
      phone: '0414 111 1111',
    ),
    22222222: CompanyTestPerson(
      fullName: 'Bruno Salcedo',
      email: 'bruno.salcedo@correo.com',
      phone: '0412 222 2222',
    ),
    33333333: CompanyTestPerson(
      fullName: 'Carla Villarroel',
      email: 'carla.villarroel@correo.com',
      phone: '0424 333 3333',
    ),
    44444444: CompanyTestPerson(
      fullName: 'Diego Zamora',
      email: 'diego.zamora@correo.com',
      phone: '0416 444 4444',
    ),
    55555555: CompanyTestPerson(
      fullName: 'Elena Suárez',
      email: 'elena.suarez@correo.com',
      phone: '0414 555 5555',
    ),
    66666666: CompanyTestPerson(
      fullName: 'Fabio Contreras',
      email: 'fabio.contreras@correo.com',
      phone: '0412 666 6666',
    ),
  };
}
