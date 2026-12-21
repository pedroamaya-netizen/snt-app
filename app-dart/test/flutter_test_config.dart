import 'dart:async';

import 'package:seniat/core/widgets/app_toast.dart';
import 'package:seniat/core/widgets/featured_card.dart';
import 'package:seniat/features/welcome/presentation/widgets/welcome_scenes.dart';

/// Configuracion que `flutter test` aplica a todos los tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // El reflejo de la tarjeta destacada no termina nunca y no dejaria
  // asentarse a ninguna pantalla que la muestre.
  FeaturedCard.debugFreeze = true;
  // Las fichas de la bienvenida flotan sin fin, por lo mismo.
  WelcomePhoneScene.debugFreeze = true;
  // La linea de tiempo del aviso emergente dura 6 s: el aviso se queda a la
  // vista y la pantalla se asienta. `app_toast_test.dart` la deja correr.
  debugHoldAppToasts = true;
  await testMain();
}
