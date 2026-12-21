import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_foreground.g.dart';

/// Si la app esta en primer plano.
///
/// Lo escribe un widget con `AppLifecycleListener` (Riverpod no ve el ciclo de
/// vida de Flutter) y lo leen las conexiones que no deben quedar abiertas en
/// segundo plano, como el stream de notificaciones. Arranca en `true`: la app
/// se abre en primer plano.
@Riverpod(keepAlive: true)
class AppForeground extends _$AppForeground {
  @override
  bool build() => true;

  /// Si la app esta en primer plano.
  bool get foreground => state;

  /// Registra el cambio. Repetir el mismo valor no notifica a nadie.
  set foreground(bool value) => state = value;
}
