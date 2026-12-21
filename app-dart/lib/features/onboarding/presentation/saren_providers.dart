import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/core/config/app_config.dart';
import 'package:seniat/core/providers.dart';
import 'package:seniat/features/onboarding/data/saren_api.dart';
import 'package:seniat/features/onboarding/data/saren_repository_impl.dart';
import 'package:seniat/features/onboarding/domain/saren_repository.dart';

part 'saren_providers.g.dart';

/// Cliente REST de la consulta a SAREN.
@Riverpod(keepAlive: true)
SarenApi sarenApi(Ref ref) => SarenApi(ref.watch(dioProvider));

/// Consulta a SAREN, real o de demo segun el flavor.
@Riverpod(keepAlive: true)
SarenRepository sarenRepository(Ref ref) => AppConfig.useFakeAuth
    ? const FakeSarenRepository()
    : ApiSarenRepository(ref.watch(sarenApiProvider));
