import 'package:dio/dio.dart';
import 'package:seniat/core/error/failure.dart';
import 'package:seniat/core/error/result.dart';
import 'package:seniat/core/network/error_interceptor.dart';
import 'package:seniat/features/auth/data/auth_remote_data_source.dart';
import 'package:seniat/features/profile/data/password_change_api.dart';
import 'package:seniat/features/profile/domain/password_change_repository.dart';

/// Cambio de clave real (`PUT /api/user/password`).
///
/// Los mensajes del servidor llegan en espanol y se muestran tal cual: clave
/// actual incorrecta (400), demasiados intentos (429), sesion cambiada a una
/// empresa (403), confirmacion distinta, igual a la actual o fuera de las
/// reglas (400).
class ApiPasswordChangeRepository implements PasswordChangeRepository {
  /// Crea el repositorio.
  const ApiPasswordChangeRepository(this._api);

  final PasswordChangeApi _api;

  @override
  Future<Result<void>> change({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _api.change(
        ChangePasswordRequestDto(
          currentPassword: currentPassword,
          newPassword: newPassword,
          confirmation: newPassword,
        ),
      );
      return const Success(null);
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    }
  }

  @override
  Future<Result<DateTime?>> lastChangedAt() async {
    try {
      final json = await _api.security();
      if (json is! Map<String, dynamic>) {
        throw const FormatException('La respuesta no es un objeto.');
      }
      return Success(switch (json['passwordChangedAt']) {
        final String at => DateTime.tryParse(at)?.toLocal(),
        _ => null,
      });
    } on DioException catch (exception) {
      return Error(failureFrom(exception));
    } on Object catch (error, stackTrace) {
      return Error(
        UnknownFailure(
          message: 'La respuesta del servidor no tiene el formato esperado.',
          cause: (error, stackTrace),
        ),
      );
    }
  }
}

/// Cambio de clave de `USE_FAKE_AUTH`: el token falso no existe en dev.
///
/// Acepta como clave actual la de la cuenta demo.
class DemoPasswordChangeRepository implements PasswordChangeRepository {
  /// Crea el repositorio.
  const DemoPasswordChangeRepository({
    this.latency = const Duration(milliseconds: 600),
  });

  /// Espera simulada.
  final Duration latency;

  /// El mismo texto del servidor para una clave actual incorrecta.
  static const wrongCurrentMessage =
      'Clave incorrecta, verifica e intenta de nuevo.';

  @override
  Future<Result<void>> change({
    required String currentPassword,
    required String newPassword,
  }) async {
    await Future<void>.delayed(latency);
    if (currentPassword != FakeAuthRemoteDataSource.demoPassword) {
      return const Error(ValidationFailure(message: wrongCurrentMessage));
    }
    return const Success(null);
  }

  /// La demo no sabe cuando se cambio: sin «Última vez».
  @override
  Future<Result<DateTime?>> lastChangedAt() async => const Success(null);
}
