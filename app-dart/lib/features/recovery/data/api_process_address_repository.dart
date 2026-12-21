import 'package:dio/dio.dart';
import 'package:seniat/core/taxpayer/address_catalog_repository.dart';
import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/core/taxpayer/fiscal_address_codes.dart';
import 'package:seniat/features/recovery/data/reactivation_api.dart';
import 'package:seniat/features/recovery/data/recovery_call_guard.dart';
import 'package:seniat/features/recovery/domain/process_address_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// [ProcessAddressRepository] contra `GET` y `PUT
/// /api/onboarding/process/address`.
///
/// El `GET` trae solo codigos: los textos salen de [_catalogs], los mismos
/// del formulario. El `PUT` manda los campos del padron sin `piso` ni
/// `etiquetaPiso`: la app no tiene campo de piso, y el nombre de la
/// edificacion que llego ya lo trae compuesto.
class ApiProcessAddressRepository implements ProcessAddressRepository {
  /// Crea el repositorio.
  const ApiProcessAddressRepository(this._api, this._catalogs);

  final ReactivationApi _api;
  final AddressCatalogRepository _catalogs;

  /// El gateway le da 30 s al `PUT`.
  static const saveTimeout = Duration(seconds: 35);

  @override
  Future<RecoveryReply<FiscalAddress?>> load(String sessionToken) async {
    final reply = await guardRecoveryCall(() => _api.address(sessionToken));
    switch (reply) {
      case RecoveryOk(:final value):
        final direccion = value is Map ? value['direccion'] : null;
        if (direccion is! Map) return const RecoveryOk(null);
        final address = await resolveFiscalAddress(
          _catalogs,
          FiscalAddressCodes.fromJson(Map<String, Object?>.from(direccion)),
        );
        return RecoveryOk(address);
      case RecoveryRejected(:final reason, :final message):
        return RecoveryRejected(reason, message);
      case RecoveryFailed(:final failure):
        return RecoveryFailed(failure);
    }
  }

  @override
  Future<RecoveryReply<void>> save({
    required String sessionToken,
    required FiscalAddress address,
  }) async {
    final reply = await guardRecoveryCall(
      () => _api.saveAddress(
        {
          'sessionToken': sessionToken,
          'direccion': padronAddressFields(address),
        },
        Options(receiveTimeout: saveTimeout),
      ),
    );
    return switch (reply) {
      RecoveryOk() => const RecoveryOk(null),
      RecoveryRejected(:final reason, :final message) => RecoveryRejected(
        reason,
        message,
      ),
      RecoveryFailed(:final failure) => RecoveryFailed(failure),
    };
  }
}
