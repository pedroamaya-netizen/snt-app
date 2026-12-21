import 'dart:async';

import 'package:seniat/core/taxpayer/fiscal_address.dart';
import 'package:seniat/features/recovery/domain/process_address_repository.dart';
import 'package:seniat/features/recovery/domain/recovery_reply.dart';

/// Domicilio del proceso (`/process/address`) en memoria, con respuestas
/// configurables y registro de lo que se le pidio.
class FakeProcessAddressRepository implements ProcessAddressRepository {
  /// Crea el fake. Con [log], anota ahi tambien sus llamadas (la de
  /// `FakeReactivationRepository`), para ver el orden contra el cierre.
  FakeProcessAddressRepository({List<String>? log}) : calls = log ?? [];

  /// Domicilio que devuelve [load].
  FiscalAddress? current;

  /// Respuesta de [load] en lugar de [current], si no es `null`.
  RecoveryReply<FiscalAddress?>? loadReply;

  /// Si no es `null`, [load] espera a que el test lo complete: asi se ve
  /// lo que muestra la app mientras precarga.
  Completer<RecoveryReply<FiscalAddress?>>? loadGate;

  /// Respuestas de [save], en orden; despues, exito.
  List<RecoveryReply<void>> saveReplies = [];

  /// Lo que se pidio: `address:load:<token>` y `address:save:<token>`.
  final List<String> calls;

  /// Ultimo domicilio guardado.
  FiscalAddress? saved;

  @override
  Future<RecoveryReply<FiscalAddress?>> load(String sessionToken) async {
    calls.add('address:load:$sessionToken');
    final gate = loadGate;
    if (gate != null) return gate.future;
    return loadReply ?? RecoveryOk(current);
  }

  @override
  Future<RecoveryReply<void>> save({
    required String sessionToken,
    required FiscalAddress address,
  }) async {
    calls.add('address:save:$sessionToken');
    if (saveReplies.isNotEmpty) return saveReplies.removeAt(0);
    saved = address;
    return const RecoveryOk(null);
  }
}
