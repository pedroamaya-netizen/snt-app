import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/taxpayer/catalog_option.dart';
import 'package:seniat/features/onboarding/presentation/company_access_providers.dart';

part 'requestable_roles_provider.g.dart';

/// Desactiva el reintento automatico de Riverpod: pega a la red y la
/// recuperacion es explicita, con el boton "Reintentar" de la pantalla.
Duration? _noAutoRetry(int retryCount, Object error) => null;

/// Cargos que la persona puede solicitar en una empresa (01 a 09).
///
/// Es `autoDispose`: al salir de la pantalla se descarta, y al volver se
/// pide de nuevo.
@Riverpod(retry: _noAutoRetry)
Future<List<CatalogOption>> requestableRoles(Ref ref) async {
  final result = await ref
      .read(companyAccessRepositoryProvider)
      .requestableRoles();
  return switch (result) {
    Success(:final value) => value,
    Error(:final failure) => throw FailureException(failure),
  };
}
