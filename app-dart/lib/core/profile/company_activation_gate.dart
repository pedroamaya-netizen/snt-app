import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';

part 'company_activation_gate.g.dart';

/// Dice si una empresa ya hizo su onboarding (2026-11-25).
///
/// El cambio de perfil lo pregunta antes de `signin-switch`: nadie entra a
/// una empresa sin activar. **`core` declara, onboarding implementa** (regla
/// 7 de CLAUDE.md): `bootstrap.dart` sobreescribe
/// [companyActivationGateProvider].
///
/// No sirve el `onboarding` del token ni el de `empresas`: es la verificacion
/// facial de una persona y en una empresa siempre es `false`.
// Interfaz de un metodo a proposito: la implementa una feature.
// ignore: one_member_abstracts
abstract interface class CompanyActivationGate {
  /// `true` si la empresa con este RIF crudo (`J401084400`) esta activada.
  /// Un `Error` es «no se sabe», nunca «sin activar».
  Future<Result<bool>> isActivated(String rif);
}

/// Implementacion por defecto, sin cablear.
///
/// Falla en vez de dejar pasar: un arranque que se olvide del override tiene
/// que notarlo.
class UnwiredCompanyActivationGate implements CompanyActivationGate {
  /// Crea la implementacion sin cablear.
  const UnwiredCompanyActivationGate();

  @override
  Future<Result<bool>> isActivated(String rif) async => const Error(
    UnknownFailure(
      message: 'No es posible cambiar de perfil en este momento.',
    ),
  );
}

/// Quien dice si una empresa esta activada.
@Riverpod(keepAlive: true)
CompanyActivationGate companyActivationGate(Ref ref) =>
    const UnwiredCompanyActivationGate();
