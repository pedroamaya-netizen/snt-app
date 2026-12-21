/// Desenlace de «Salir de esta empresa»
/// (`relationships/me/companies/{rif}/leave`, B-06).
///
/// Dart puro: lo usan la fuente de `core` y el dominio del perfil.
enum LeaveCompanyOutcome {
  /// Termino sus relaciones con la empresa.
  left,

  /// Ya no tenia una relacion vigente con ella (404
  /// `RELATIONSHIP_LEAVE_NOT_FOUND`): para quien la ve, ya salio.
  notLinked,

  /// Es su unico representante legal vigente (409
  /// `RELATIONSHIP_LEAVE_LAST_LEGAL_REPRESENTATIVE`): tiene que quedar otro
  /// antes de salir.
  onlyLegalRepresentative,
}
