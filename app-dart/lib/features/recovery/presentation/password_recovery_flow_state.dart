import 'package:flutter/foundation.dart';
import 'package:seniat/features/recovery/domain/entities/code_delivery.dart';

/// Lo que "Olvidé mi contraseña" ya sabe.
///
/// Escrito a mano, con un [copyWith] que no sirve para volver un campo a
/// `null`: eso se hace empezando de nuevo.
@immutable
class PasswordRecoveryFlowState {
  /// Crea el estado. Sin argumentos es una recuperacion que no empezo.
  const PasswordRecoveryFlowState({
    this.account,
    this.duringOnboarding = false,
    this.forCompany = false,
    this.companySessionToken,
    this.token,
    this.maskedEmail,
    this.maskedPhone,
    this.delivery,
    this.resetToken,
    this.username,
  });

  /// Usuario de quien inicio sesion, si el flujo se abrio con la sesion
  /// abierta para cambiar la clave. La identificacion queda fija en el y el
  /// flujo termina en el Perfil, no en el login. `null` es "Olvidé mi
  /// contraseña".
  final String? account;

  /// `true` si es el cambio de clave desde el Perfil, con la sesion abierta.
  bool get fromSession => account != null;

  /// `true` si el cambio de clave sale del proceso de actualizacion de datos,
  /// al que se vuelve al terminar en vez de al Perfil.
  final bool duringOnboarding;

  /// `true` si es «Recupera la clave de la empresa», desde el acceso
  /// empresarial: se identifica con el usuario de la empresa y se vuelve a
  /// ese acceso al terminar.
  final bool forCompany;

  /// `legalSessionToken` de la empresa desde cuyo acceso personal se pidio
  /// recuperar la clave, o `null`. Si la persona sigue a «Recuperar mis
  /// datos», lo abre sin captcha. No se imprime.
  final String? companySessionToken;

  /// Token de la sesion, despues del paso 1.
  final String? token;

  /// Correo enmascarado del paso 1, o `null` si no hay.
  final String? maskedEmail;

  /// Celular enmascarado del paso 1, o `null` si no hay.
  final String? maskedPhone;

  /// Ultimo codigo enviado. Se valida con su canal.
  final CodeDelivery? delivery;

  /// Permiso de cambio del paso 3. Vive 5 minutos.
  final String? resetToken;

  /// Usuario cuya clave se cambia: el que se escribio en el paso 1 y, despues,
  /// el que confirma el paso 3. Es lo que recibe el login al terminar.
  final String? username;

  /// Copia con los campos indicados. No sirve para volver un campo a `null`:
  /// para eso esta empezar de nuevo.
  PasswordRecoveryFlowState copyWith({
    String? token,
    String? maskedEmail,
    String? maskedPhone,
    CodeDelivery? delivery,
    String? resetToken,
    String? username,
  }) => PasswordRecoveryFlowState(
    account: account,
    duringOnboarding: duringOnboarding,
    forCompany: forCompany,
    companySessionToken: companySessionToken,
    token: token ?? this.token,
    maskedEmail: maskedEmail ?? this.maskedEmail,
    maskedPhone: maskedPhone ?? this.maskedPhone,
    delivery: delivery ?? this.delivery,
    resetToken: resetToken ?? this.resetToken,
    username: username ?? this.username,
  );

  @override
  bool operator ==(Object other) =>
      other is PasswordRecoveryFlowState &&
      other.account == account &&
      other.duringOnboarding == duringOnboarding &&
      other.forCompany == forCompany &&
      other.companySessionToken == companySessionToken &&
      other.token == token &&
      other.maskedEmail == maskedEmail &&
      other.maskedPhone == maskedPhone &&
      other.delivery == delivery &&
      other.resetToken == resetToken &&
      other.username == username;

  @override
  int get hashCode => Object.hash(
    account,
    duringOnboarding,
    forCompany,
    companySessionToken,
    token,
    maskedEmail,
    maskedPhone,
    delivery,
    resetToken,
    username,
  );
}
