import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/profile/domain/entities/user_profile.dart';

/// Mapeo del perfil del padron a la identidad que muestra Perfil.
extension TaxpayerUserProfileMapper on TaxpayerProfileDto {
  /// Devuelve el [UserProfile] de este contribuyente.
  ///
  /// Lo que el contrato modela y no vino se muestra como "No registrado":
  /// es un hecho real sobre el contribuyente. Lo que el contrato **no**
  /// modela —el certificado, la cantidad de empresas, el ultimo cambio de
  /// clave— queda ausente: nada se rellena con datos de ejemplo, ni en dev
  /// (decision de Ezequiel, 2026-11-23). «Identidad verificada» no sale de
  /// aca: la decide Perfil con el claim `onboarding` de la sesion.
  UserProfile toUserProfile() {
    final first = TaxpayerFormat.clean(firstName);
    final last = TaxpayerFormat.clean(lastName);

    return UserProfile(
      fullName: TaxpayerFormat.name(this),
      taxId: TaxpayerFormat.rif(rif),
      email: TaxpayerFormat.clean(email) ?? TaxpayerFormat.notRegistered,
      phone:
          TaxpayerFormat.clean(fiscalAddress?.primaryPhone) ??
          TaxpayerFormat.notRegistered,
      // La fila de Domicilios va toda en mayusculas, tambien sin dato.
      address:
          TaxpayerFormat.shortAddress(fiscalAddress) ??
          TaxpayerFormat.notRegistered.toUpperCase(),
      // Una empresa trae la razon social en `lastName` y nada en
      // `firstName` (ver `TaxpayerFormat.name`).
      givenNames: first ?? last,
      surnames: first == null ? null : last,
      fiscalYearEnd: TaxpayerFormat.fiscalYearEnd(fiscalYearEnd),
    );
  }
}
