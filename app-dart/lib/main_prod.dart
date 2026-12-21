import 'package:seniat/bootstrap.dart';

/// Entrypoint del flavor `prod`.
///
/// Se ejecuta con:
/// `fvm flutter run --flavor prod -t lib/main_prod.dart
/// --dart-define-from-file config/prod.json`
Future<void> main() => bootstrap();
