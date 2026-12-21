import 'package:seniat/core/taxpayer/taxpayer_format.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_dto.dart';
import 'package:seniat/features/onboarding/domain/entities/onboarding_data.dart';

/// Identidad del camino "ya tengo usuario", a partir del perfil del padron.
///
/// El perfil sale de `GET /api/taxpayers/profile/me`, que toma al
/// contribuyente del token: es la cuenta que acaba de iniciar sesion.
extension AccountIdentityMapper on TaxpayerProfileDto {
  /// Devuelve el correo del padron pendiente de verificacion.
  ///
  /// Que el perfil ya conozca la direccion solo permite precargarla; el paso
  /// de OTP sigue siendo quien demuestra que la persona tiene acceso a ella.
  VerifiedContact toUnverifiedEmail() => VerifiedContact(
    value: email?.trim() ?? '',
  );

  /// Devuelve el telefono principal del padron pendiente de verificacion.
  ///
  /// Los centinelas del backend, como `NO INDICA`, se tratan como ausencia
  /// para que la persona pueda escribir un numero real en vez de editarlos.
  VerifiedContact toUnverifiedPhone() => VerifiedContact(
    value: TaxpayerFormat.clean(fiscalAddress?.primaryPhone) ?? '',
  );

  /// Devuelve la identidad, o `null` si el perfil no trae cedula.
  ///
  /// Sin cedula no hay identidad que validar con SAIME: es el caso de una
  /// persona juridica, cuyo perfil no trae `nationalId`. Se devuelve `null` y
  /// no una identidad a medias, porque la prueba de vida crea la transaccion
  /// con el `fullIdNumber` de esta identidad.
  ///
  /// [username] llega aparte porque el padron no lo conoce: es el usuario con
  /// el que se inicio sesion.
  IdentitySummary? toIdentitySummary({required String username}) {
    final idNumber = TaxpayerFormat.nationalId(nationalId, rif: rif);
    if (idNumber == null) return null;

    final letter = idNumber.substring(0, 1);

    return IdentitySummary(
      fullName: TaxpayerFormat.name(this),
      username: username,
      nationality: switch (letter) {
        'V' => 'Venezolana',
        'E' => 'Extranjera',
        _ => TaxpayerFormat.notRegistered,
      },
      maskedIdNumber: _mask(idNumber),
      fullIdNumber: idNumber,
      source: 'SENIAT',
      // El padron no informa el estado de la cuenta. Que el login haya
      // funcionado es lo que dice que esta activa.
      accountStatus: 'Activa',
    );
  }
}

/// Oculta los grupos del medio: `V-26.848.693` queda `V-26.•••.693`.
///
/// Se ven el principio y el final, que es lo que la persona reconoce como su
/// cedula de un vistazo. Con menos de tres grupos no hay medio que ocultar.
String _mask(String idNumber) {
  final dash = idNumber.indexOf('-');
  final prefix = idNumber.substring(0, dash + 1);
  final groups = idNumber.substring(dash + 1).split('.');
  if (groups.length < 3) return idNumber;
  return '$prefix${groups.first}.•••.${groups.last}';
}
