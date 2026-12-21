import 'package:seniat/core/widgets/today_carousel.dart';
import 'package:seniat/features/home/domain/entities/home_card.dart';

/// El tono del carrusel que le toca a cada estatus de tarjeta: los colores
/// que dio diseno para cada `type` del backend.
extension HomeCardTone on HomeCardStatus {
  /// Tono de la tarjeta.
  TodayNoticeTone get tone => switch (this) {
    HomeCardStatus.risk => TodayNoticeTone.risk,
    HomeCardStatus.due => TodayNoticeTone.due,
    HomeCardStatus.achievement => TodayNoticeTone.achievement,
    HomeCardStatus.info => TodayNoticeTone.info,
  };
}
