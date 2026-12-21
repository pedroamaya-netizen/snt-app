import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:seniat/features/support/data/support_repository_impl.dart';
import 'package:seniat/features/support/domain/support_repository.dart';

part 'support_providers.g.dart';

/// Repositorio de atencion al contribuyente.
///
/// `keepAlive` **y con estado**: el repositorio de demostracion guarda las
/// respuestas a las consultas en memoria, asi que recrearlo perderia lo que el
/// usuario acaba de responder.
@Riverpod(keepAlive: true)
SupportRepository supportRepository(Ref ref) => DemoSupportRepository();
