import 'package:seniat/bootstrap.dart';

/// Entrypoint del flavor `staging`.
///
/// Se ejecuta con:
/// `fvm flutter run --flavor staging -t lib/main_staging.dart
/// --dart-define-from-file config/staging.json`
Future<void> main() => bootstrap();
