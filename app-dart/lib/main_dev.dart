import 'package:seniat/bootstrap.dart';

/// Entrypoint del flavor `dev`.
///
/// Se ejecuta con:
/// `fvm flutter run --flavor dev -t lib/main_dev.dart
/// --dart-define-from-file config/dev.json`
Future<void> main() => bootstrap();
