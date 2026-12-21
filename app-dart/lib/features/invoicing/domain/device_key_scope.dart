/// De quien es la llave del telefono: el RIF de la cuenta. Es la base de los
/// alias del AndroidKeyStore; las claves del almacen seguro van por el mismo
/// RIF (ver `DeviceCertificateStore`).
///
/// Forma: `seniat_invoicing_<RIF>`, con el RIF sin guiones y en mayusculas.
/// Es, ademas, el alias exacto de la llave que creaba la version anterior de
/// la app (commit 1b19a92): una llave con ese alias es la "llave heredada" y
/// se usa tal cual, sin pedir el certificado de nuevo (ver
/// `resolveDeviceKeyAlias`). Ese alias nunca se crea, pisa ni borra.
///
/// Brecha conocida: el alcance es el RIF, no la persona. En un telefono
/// COMPARTIDO, otra persona de la misma cuenta podria firmar con la llave
/// usando su propia biometria registrada en el telefono. Arreglo propuesto:
/// alcance por persona y RIF cuando el core vuelva a dejar pedir solo el
/// certificado del telefono; la migracion adopta la llave por RIF en el
/// alcance de la persona la primera vez que se use.
String deviceKeyScope(String rif) => 'seniat_invoicing_$rif';

/// El alias de una llave nueva de [scope]. Cada solicitud crea la suya y la
/// cuenta solo la adopta cuando el core acepta la solicitud (202): asi nunca
/// se pisa la llave de un certificado que ya existe, ni la heredada.
String newDeviceKeyAlias(String scope, DateTime now) =>
    '${scope}_${now.microsecondsSinceEpoch.toRadixString(36)}';

/// Si [rif] (sin guiones, en mayusculas) es de una persona juridica o de un
/// ente (J, G o C). Esas cuentas todavia no tienen certificado del telefono:
/// el core responde `PERSONA_JURIDICA_NO_DISPONIBLE`.
bool isCompanyRif(String rif) => RegExp('^[JGC]').hasMatch(rif);
