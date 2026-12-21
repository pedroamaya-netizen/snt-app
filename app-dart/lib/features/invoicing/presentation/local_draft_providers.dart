import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/invoicing/data/local_draft_store.dart';

/// El almacen del borrador local de factura y proforma.
final localDraftStoreProvider = Provider<LocalDraftStore>(
  (ref) => LocalDraftStore(ref.watch(secureStorageProvider)),
);
