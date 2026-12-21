import 'dart:async';

import 'package:seniat/core/app_update/update_policy.dart';
import 'package:seniat/core/app_update/update_policy_source.dart';

/// [UpdatePolicySource] en memoria: [cachedPolicy] es lo que el telefono ya
/// tiene y [remotePolicy] lo que devolveria la consola.
class FakeUpdatePolicySource implements UpdatePolicySource {
  /// Crea la fuente.
  FakeUpdatePolicySource({
    this.cachedPolicy = UpdatePolicy.none,
    this.remotePolicy = UpdatePolicy.none,
  });

  /// Lo que devuelve [cached].
  UpdatePolicy cachedPolicy;

  /// Lo que devuelve [fetch].
  UpdatePolicy remotePolicy;

  /// Si no es `null`, [fetch] lanza esto.
  Exception? fetchError;

  /// Si no es `null`, [fetch] espera a que se complete.
  Completer<void>? fetchGate;

  /// Cuantas veces se llamo a [fetch].
  int fetches = 0;

  @override
  Future<UpdatePolicy> cached() async => cachedPolicy;

  @override
  Future<UpdatePolicy> fetch() async {
    fetches++;
    await fetchGate?.future;
    final error = fetchError;
    if (error != null) throw error;
    return remotePolicy;
  }
}
