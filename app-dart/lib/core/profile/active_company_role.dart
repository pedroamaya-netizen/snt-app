import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/profile/active_profile_notifier.dart';
import 'package:seniat/core/profile/company_role.dart';

part 'active_company_role.g.dart';

/// Rol simulado con el que se ve la empresa activa, **solo con
/// `USE_FAKE_AUTH`**.
///
/// Con sesion real lo que la persona puede hacer sale de
/// `/companies/me/session` (`companySessionProvider`); este rol solo arma la
/// sesion de la demo (`CompanySession.fromDemoRole`) y filtra sus tareas de
/// ejemplo (`CompanyWorkspace.tasksForRole`). Los tests lo cambian con
/// [select].
///
/// Observa el perfil activo: cambiar de empresa, o volver al perfil
/// personal, lo devuelve a administrador.
@Riverpod(keepAlive: true)
class ActiveCompanyRole extends _$ActiveCompanyRole {
  @override
  CompanyRole build() {
    ref.watch(activeProfileProvider);
    return CompanyRole.administrator;
  }

  /// Ve la empresa como [role].
  // Un metodo y no un setter: se llama desde la hoja, como accion.
  // ignore: use_setters_to_change_properties
  void select(CompanyRole role) => state = role;
}
