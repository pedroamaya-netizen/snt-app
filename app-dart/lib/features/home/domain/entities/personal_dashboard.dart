import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:seniat/features/home/domain/entities/dashboard_shared.dart';

/// Datos completos del Inicio de persona natural.
///
/// **Escrita a mano y no con freezed.** `freezed` 3.2.5 genera codigo que no
/// compila cuando una clase tiene un campo de coleccion: emite
/// `_X({required final List<T> xs}) : _xs = xs;` y el compilador rechaza ese
/// `final`. El analyzer no lo marca, asi que el error aparece recien al correr
/// los tests. Las entities sin colecciones —`LinkedCompany`,
/// `DashboardTask`— si usan freezed. Ver la seccion de trampas de CLAUDE.md.
///
/// No define `==`: es un agregado de solo lectura que se reemplaza completo en
/// cada carga, nunca se compara con otro, y una igualdad profunda a mano seria
/// codigo que hay que mantener sin que nadie lo use. Los tests afirman sobre
/// los campos.
///
/// **Trae el nombre del usuario a proposito.** Podria salir de `authProvider`,
/// pero eso obligaria a `features/home` a importar `features/auth`, y CLAUDE.md
/// lo prohibe. Ademas es lo realista: un endpoint de dashboard devuelve el
/// nombre para mostrar junto al resto del panel.
@immutable
class PersonalDashboard {
  /// Crea el dashboard.
  const PersonalDashboard({
    required this.firstName,
    required this.fullName,
    required this.taxId,
    required this.email,
    required this.phone,
    required this.companies,
    this.isRifInactive = false,
  });

  /// Nombre de pila, para el saludo ("Hola, Mariana").
  final String firstName;

  /// Nombre completo, para la tarjeta de identidad.
  final String fullName;

  /// RIF del contribuyente, ya formateado.
  final String taxId;

  /// Correo verificado.
  final String email;

  /// Telefono verificado.
  final String phone;

  /// Empresas que este perfil puede abrir desde el selector.
  final List<LinkedCompany> companies;

  /// `true` solo si `profile/me` dice que el RIF no esta activo
  /// (`rifActive: false`). Si el backend no lo informa queda en `false`, para
  /// no acusar a nadie de tener el RIF inactivo por un despliegue atrasado.
  ///
  /// No trae la situacion del padron: es un control interno y el aviso no la
  /// muestra (QA, 2026-12-07).
  final bool isRifInactive;
}
