import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/profile/active_profile.dart';

part 'saved_rif_fetcher.g.dart';

/// Baja el comprobante del RIF de [profile] como JSON opaco, para guardarlo en
/// el telefono. Lo implementa `features/credentials` y lo cablea
/// `bootstrap.dart`: `core` no conoce la entidad (CLAUDE.md §3, regla 7).
typedef SavedRifFetcher = Future<Result<Map<String, Object?>>> Function(
  ActiveProfile profile,
);

/// Default inofensivo: sin el override de `bootstrap.dart` no se guarda nada y
/// la vinculacion funciona igual.
@Riverpod(keepAlive: true)
SavedRifFetcher savedRifFetcher(Ref ref) =>
    (_) async => const Error(
      UnknownFailure(message: 'No pudimos guardar tu RIF en este teléfono.'),
    );
