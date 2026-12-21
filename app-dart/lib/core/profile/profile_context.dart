import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';

/// Como se rotula el perfil activo en el encabezado de estas pantallas.
///
/// La v10 exige que toda pantalla diga desde que perfil se esta operando. Lo
/// que se puede decir **sin cargar nada** sale del propio [ActiveProfile]: la
/// etiqueta del espacio y, en empresa, el RIF, que es la clave de la seleccion.
///
/// El nombre del titular no esta aca a proposito. Vive en los datos que carga
/// cada pantalla (`TaxPortfolio.ownerName`, por ejemplo), y hacerlo viajar en
/// el perfil obligaria a que `core/profile` conociera un directorio de
/// contribuyentes. Cuando el indicador de contexto se generalice a toda la app
/// —y necesite el nombre en pantallas que no cargan al titular— la forma
/// correcta es una abstraccion `ProfileDirectory` declarada en `core` e
/// inyectada desde `bootstrap.dart`, igual que se hace con `SessionRevoker`.
String profileContextLabel(ActiveProfile profile) => switch (profile) {
  PersonalProfile() => 'Perfil personal',
  CompanyProfileSelection(:final rif) => 'Perfil empresa · $rif',
};

/// Como se rotula el perfil **propio** de la cuenta, en el encabezado de
/// Perfil.
///
/// Distinto de [profileContextLabel], que habla del perfil activo: una empresa
/// que entra con su propia cuenta no tiene "perfil personal", y rotularla asi
/// seria decirle que es una persona.
String ownProfileLabel(TaxpayerIdentity? identity) => switch (identity) {
  TaxpayerIdentity(isLegalEntity: true, isSpecial: true) =>
    'Contribuyente especial',
  TaxpayerIdentity(isLegalEntity: true) => 'Persona jurídica',
  _ => 'Perfil personal',
};

/// `true` si la cuenta tributaria de la sesion es la de [profile].
///
/// Los servicios de cuenta tributaria sacan al contribuyente del token y no
/// aceptan otro RIF. "Propio" es el perfil personal, o la empresa con el RIF
/// de la sesion; una empresa ajena —o cualquier empresa sin [identity]— no:
/// con el token de la persona, el backend devolveria lo personal rotulado como
/// de la empresa. La Cartelera, el Inicio y Mis declaraciones la usan para
/// decidir si consultan o se quedan en la demo.
bool isSessionAccount(ActiveProfile profile, TaxpayerIdentity? identity) =>
    switch (profile) {
      PersonalProfile() => true,
      CompanyProfileSelection(:final rif) => rif == identity?.displayRif,
    };
