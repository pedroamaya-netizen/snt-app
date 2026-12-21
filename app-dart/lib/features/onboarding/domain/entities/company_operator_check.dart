/// Si la cuenta con que inicio sesion la persona puede seguir desde el panel
/// de la empresa, en cualquiera de los dos caminos de persona juridica.
///
/// El panel de la empresa pide la cedula de quien entra, y despues esa
/// persona inicia sesion con **su propio** usuario. Escribir una cedula no
/// prueba nada; lo que se comprueba aca es que la cuenta que entro sea la de
/// esa cedula y, en el camino A ("la empresa ya tiene usuario SENIAT"), que
/// el backend la tenga asociada a la empresa.
///
/// Dart puro: lo usa el router para armar el filtro del login. Las entradas
/// son valores planos y no un `User`, porque `onboarding` no puede importar
/// `auth`.
enum CompanyOperatorCheck {
  /// La cuenta es de la persona de la cedula y esta asociada a la empresa.
  accepted,

  /// Entro con la cuenta de una empresa, no con la suya.
  legalEntityAccount,

  /// La cuenta es de otra persona, o no trae RIF con que comparar.
  otherPerson,

  /// Es la persona de la cedula, pero la empresa no figura entre las suyas.
  notAssociated;

  /// Evalua la cuenta que entro contra la cedula escrita en el panel.
  ///
  /// Se compara **solo el numero**, como numero (los ceros de relleno no
  /// cuentan), y no la nacionalidad. [accountIdNumber] es el
  /// `documentoIdentidad` de `/api/auth/me`. Si no vino, se saca de
  /// [accountRif] (`V123456784`), que en una persona natural suele llevar la
  /// cedula rellena a ocho digitos. "Suele": hay RIF que no la contienen, y
  /// por eso se pidio el campo. [associatedCompanyRifs] son los RIF de las
  /// empresas a las que la cuenta puede cambiarse.
  ///
  /// La cedula se mira **antes** que la asociacion: quien entra con la cuenta
  /// de otro socio tiene que leer que esa cuenta no es la suya, no que no
  /// esta asociado, que seria falso.
  ///
  /// Con [requireAssociation] en `false` la asociacion no se mira. Es el
  /// camino B ("activar una empresa nueva con RIF asignado"): la empresa
  /// recien sale de SAREN, no esta inscrita en el SENIAT y nadie puede
  /// figurar asociado a ella.
  static CompanyOperatorCheck evaluate({
    required String idNumber,
    required String? accountIdNumber,
    required String? accountRif,
    required bool accountIsLegalEntity,
    required Iterable<String> associatedCompanyRifs,
    required String companyRif,
    bool requireAssociation = true,
  }) {
    if (accountIsLegalEntity) return legalEntityAccount;

    final typed = _number(idNumber);
    final account = _number(accountIdNumber) ?? _numberInRif(accountRif);
    if (typed == null || account == null || typed != account) {
      return otherPerson;
    }
    if (!requireAssociation) return accepted;

    final company = _raw(companyRif);
    return associatedCompanyRifs.any((rif) => _raw(rif) == company)
        ? accepted
        : notAssociated;
  }
}

/// RIF de persona natural: letra, cedula a ocho digitos y verificador.
final _personRif = RegExp(r'^[VE](\d{8})\d$');

/// El numero de [value] sin lo que no sea digito, o `null` si no tiene.
int? _number(String? value) =>
    int.tryParse(value?.replaceAll(RegExp('[^0-9]'), '') ?? '');

/// La cedula que lleva un RIF de persona natural, o `null`.
int? _numberInRif(String? rif) =>
    _number(_personRif.firstMatch(_raw(rif ?? ''))?.group(1));

String _raw(String rif) => rif.replaceAll('-', '').trim().toUpperCase();
