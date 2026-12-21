import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';
import 'package:seniat/core/profile/session_taxpayer.dart';
import 'package:seniat/core/profile/taxpayer_identity.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/address_type_names.dart';
import 'package:seniat/core/taxpayer/taxpayer_profile_source.dart';
import 'package:seniat/features/credentials/data/credentials_demo_source.dart';
import 'package:seniat/features/credentials/data/taxpayer_tax_id_receipt_mapper.dart';
import 'package:seniat/features/credentials/domain/credentials_repository.dart';
import 'package:seniat/features/credentials/domain/entities/tax_id_receipt.dart';

/// Implementacion de demostracion de [CredentialsRepository].
class DemoCredentialsRepository implements CredentialsRepository {
  /// Crea el repositorio.
  const DemoCredentialsRepository({
    this.latency = const Duration(milliseconds: 400),
  });

  /// Demora simulada. Cero en los tests.
  final Duration latency;

  /// RIF de la unica empresa que la demo reconoce.
  static const knownCompanyRif = 'J000000022';

  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    await Future<void>.delayed(latency);

    return switch (profile) {
      PersonalProfile() => const Success(
        CredentialsDemoSource.personalReceipt,
      ),
      CompanyProfileSelection(:final rif) =>
        rif == knownCompanyRif
            ? const Success(CredentialsDemoSource.companyReceipt)
            : const Error(_unknownCompany),
    };
  }

  static const _unknownCompany = UnknownFailure(
    message: 'No encontramos esa empresa entre tus perfiles.',
  );
}

/// Implementacion de [CredentialsRepository] sobre el padron.
///
/// El RIF del **perfil propio** —el personal de una persona natural, o la
/// empresa de una cuenta de empresa— sale de `GET /api/taxpayers/profile/me`.
/// El de otra empresa es un error: el endpoint para terceros es solo de
/// funcionarios.
///
/// **Sin datos de demostracion** (decision de Ezequiel, 2026-11-23): la
/// plantilla del prototipo ([demo]) solo existe con `USE_FAKE_AUTH`.
class CredentialsRepositoryImpl implements CredentialsRepository {
  /// Crea el repositorio.
  CredentialsRepositoryImpl({
    required this._source,
    required this._identity,
    this._catalogs,
    this.demo,
  });

  final TaxpayerProfileSource _source;
  final TaxpayerIdentity? _identity;

  /// Los catalogos de los tipos del domicilio impreso. Sin ellos, el
  /// domicilio sale solo con los nombres.
  final AddressCatalogRepository? _catalogs;

  /// La plantilla del prototipo, solo con `USE_FAKE_AUTH`.
  final CredentialsRepository? demo;

  static const _unavailable = UnknownFailure(
    message: sessionTaxpayerUnavailableMessage,
  );

  static const _notOwn = UnknownFailure(
    message: 'No encontramos esa empresa entre tus perfiles.',
  );

  @override
  Future<Result<TaxIdReceipt>> taxIdReceipt(ActiveProfile profile) async {
    final identity = _identity;
    if (identity == null || !_isOwn(profile, identity)) {
      return demo?.taxIdReceipt(profile) ??
          Future.value(
            Error(identity == null ? _unavailable : _notOwn),
          );
    }

    // Propio: es el unico expediente que los endpoints `me` pueden escribir.
    // Los catalogos se piden a la vez que el perfil.
    final catalogs = _catalogs;
    final (own, addressTypes) = await (
      _source.me(),
      catalogs == null
          ? Future.value(AddressTypeNames.none)
          : AddressTypeNames.load(catalogs),
    ).wait;
    return switch (own) {
      Success(:final value) => Success(
        value.toTaxIdReceipt(
          regimeCode: identity.regimeCode,
          canUpdate: true,
          addressTypes: addressTypes,
        ),
      ),
      Error(:final failure) => Error<TaxIdReceipt>(failure),
    };
  }

  bool _isOwn(ActiveProfile profile, TaxpayerIdentity identity) =>
      switch (profile) {
        PersonalProfile() => true,
        CompanyProfileSelection(:final rif) => rif == identity.displayRif,
      };
}
