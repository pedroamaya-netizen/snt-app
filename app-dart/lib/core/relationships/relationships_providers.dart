import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/core/relationships/relationships_api.dart';
import 'package:seniat/core/relationships/relationships_source.dart';

part 'relationships_providers.g.dart';

/// Cliente REST de relaciones sobre el cliente HTTP principal.
@Riverpod(keepAlive: true)
RelationshipsApi relationshipsApi(Ref ref) =>
    RelationshipsApi(ref.watch(dioProvider));

/// Fuente de relaciones. Siempre la real: los fakes viven en los
/// repositorios demo de cada feature.
@Riverpod(keepAlive: true)
RelationshipsSource relationshipsSource(Ref ref) =>
    ApiRelationshipsSource(ref.watch(relationshipsApiProvider));
