import 'package:seniat/core/storage/secure_storage.dart';
import 'package:seniat/features/invoicing/domain/local_invoice_draft.dart';

/// Donde se guarda el borrador local de la factura o la proforma: el
/// almacenamiento seguro del telefono, una entrada por cuenta y por tipo
/// (factura o proforma). Nunca sale del telefono.
///
/// Un fallo del almacenamiento no rompe el asistente: leer devuelve `null`
/// y escribir devuelve `false`.
class LocalDraftStore {
  /// Crea el almacen sobre [SecureStorage].
  const LocalDraftStore(this._storage);

  final SecureStorage _storage;

  String _key(String taxId, {required bool proforma}) =>
      'invoicing.draft.v1.$taxId.${proforma ? 'proforma' : 'factura'}';

  /// El borrador guardado de [taxId], o `null` si no hay (o esta dañado).
  Future<LocalInvoiceDraft?> read(
    String taxId, {
    required bool proforma,
  }) async {
    try {
      return LocalInvoiceDraft.decode(
        await _storage.read(_key(taxId, proforma: proforma)),
      );
    } on Object {
      return null;
    }
  }

  /// Guarda [draft]; `false` si no se pudo.
  Future<bool> write(String taxId, LocalInvoiceDraft draft) async {
    try {
      await _storage.write(
        _key(taxId, proforma: draft.proforma),
        draft.encode(),
      );
      return true;
    } on Object {
      return false;
    }
  }

  /// Borra el borrador de [taxId].
  Future<void> delete(String taxId, {required bool proforma}) async {
    try {
      await _storage.delete(_key(taxId, proforma: proforma));
    } on Object {
      // Sin almacenamiento no hay nada que borrar.
    }
  }
}
